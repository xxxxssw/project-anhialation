--[[
    Anihilation Framework - Aimbot Core: TargetSelector
    
    Smart target selection engine with multiple priority modes,
    hitbox filtering, and target locking capabilities.
]]

local Players = game:GetService("Players")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

local Utils = require(script.Parent.Parent.Parent.Utils)
local Types = require(script.Parent.Parent.Parent.Types)

local TargetSelector = {}
TargetSelector.__index = TargetSelector

export type TargetSelector = typeof(setmetatable({} :: {
    Config: Types.AimbotConfig,
    CurrentTarget: Types.PlayerData?,
    LockStartTime: number,
    TargetHistory: { Types.PlayerData },
}, TargetSelector))

-- Default configuration
local DEFAULT_CONFIG: Types.AimbotConfig = {
    Enabled = true,
    Mode = "Legit",
    Keybind = Enum.KeyCode.E,
    Toggle = false,
    TeamCheck = true,
    EnemyOnly = true,
    VisibilityCheck = true,
    MaxDistance = 1000,
    TargetPriority = "Crosshair",
    Hitbox = "Head",
    HitboxPriority = { "Head", "UpperTorso", "Torso", "LowerTorso" },
    FOVEnabled = true,
    FOVColor = Color3.fromRGB(255, 255, 255),
    FOVFilled = false,
    FOVFillColor = Color3.fromRGB(255, 255, 255),
    FOVFillTransparency = 0.9,
    FOVThickness = 1,
    FOVSize = 150,
    FOVTransparency = 0.5,
    DynamicFOV = false,
    Smoothness = 0.15,
    SmoothingX = 0.15,
    SmoothingY = 0.15,
    SmoothingStyle = "Linear",
    HumanizationEnabled = false,
    JitterAmount = 2,
    JitterSpeed = 5,
    Randomization = 1,
    CurveEasing = false,
    ReactionDelay = 0,
    ShakeAmount = 1,
    PredictionEnabled = false,
    PredictionFactor = 1,
    PredictionMethod = "Velocity",
    AutoWallEnabled = false,
    AutoWallValue = 50,
    WallMaterialCheck = false,
    ResolverEnabled = false,
    ResolverMethod = "Standard",
    TriggerDelay = 0,
    TriggerBurst = 1,
    TriggerHeadOnly = false,
    MemoryEnabled = false,
    MemoryPoints = 10,
    MemoryFOV = 50,
}

function TargetSelector.new(config: Types.AimbotConfig?): TargetSelector
    local self = setmetatable({}, TargetSelector)
    self.Config = config or DEFAULT_CONFIG
    self.CurrentTarget = nil
    self.LockStartTime = 0
    self.TargetHistory = {}
    return self
end

--[[
    Validates whether a player is a viable target based on current config.
    Checks: alive, has character, team, distance, visibility.
]]
function TargetSelector.IsValidTarget(self: TargetSelector, playerData: Types.PlayerData): boolean
    if not playerData then return false end
    if not playerData.Player or not playerData.Character then return false end
    if not playerData.Humanoid or playerData.Humanoid.Health <= 0 then return false end
    if not playerData.RootPart then return false end

    -- Team check
    if self.Config.TeamCheck and not playerData.IsEnemy then
        return false
    end

    -- Enemy only check
    if self.Config.EnemyOnly and not playerData.IsEnemy then
        return false
    end

    -- Max distance check
    if playerData.Distance > self.Config.MaxDistance then
        return false
    end

    -- Visibility check
    if self.Config.VisibilityCheck and not playerData.IsVisible then
        return false
    end

    return true
end

--[[
    Builds a PlayerData object from a Player instance.
    Gathers all relevant info: character, health, distance, visibility, screen pos.
]]
function TargetSelector.BuildPlayerData(self: TargetSelector, player: Player): Types.PlayerData?
    local character = Utils.Player.GetCharacter(player)
    if not character then return nil end

    local humanoid = Utils.Player.GetHumanoid(character)
    if not humanoid or humanoid.Health <= 0 then return nil end

    local rootPart = Utils.Player.GetRootPart(character)
    local head = Utils.Player.GetHead(character)
    if not rootPart or not head then return nil end

    local distance = Utils.Player.GetDistance(character)
    local isEnemy = Utils.Player.IsEnemy(player)
    local screenPos, onScreen = Utils.Player.GetScreenPosition(rootPart.Position)
    local isVisible = Utils.Visibility.IsVisible(head, Camera.CFrame.Position)

    -- Build bones map for skeleton/resolver use
    local bones = Utils.Player.GetSkeletonPoints(character)

    return {
        Player = player,
        Character = character,
        Humanoid = humanoid,
        RootPart = rootPart,
        Head = head,
        Team = player.Team,
        Health = humanoid.Health,
        MaxHealth = humanoid.MaxHealth,
        Distance = distance,
        IsVisible = isVisible,
        IsEnemy = isEnemy,
        ScreenPosition = screenPos,
        OnScreen = onScreen,
        Bones = bones,
    }
end

--[[
    Determines the best hitbox part to aim at based on config.
    Supports: Head, Torso, Body (closest), Random, Custom priority list.
]]
function TargetSelector.GetTargetHitbox(self: TargetSelector, playerData: Types.PlayerData): BasePart?
    local character = playerData.Character
    local hitboxMode = self.Config.Hitbox

    if hitboxMode == "Head" then
        return Utils.Player.GetHead(character)
    elseif hitboxMode == "Torso" then
        return character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
    elseif hitboxMode == "Body" or hitboxMode == "Closest" then
        -- Find the body part closest to crosshair
        local mousePos = Utils.Input.GetMousePosition()
        local closestPart: BasePart? = nil
        local closestDist = math.huge

        for _, part in ipairs(character:GetDescendants()) do
            if part:IsA("BasePart") then
                local screenPos, onScreen = Utils.Player.GetScreenPosition(part.Position)
                if onScreen then
                    local dist = Utils.Distance2D(mousePos, screenPos)
                    if dist < closestDist then
                        closestDist = dist
                        closestPart = part
                    end
                end
            end
        end

        return closestPart or playerData.Head
    elseif hitboxMode == "Random" then
        -- Pick a random body part
        local parts = {}
        for _, part in ipairs(character:GetDescendants()) do
            if part:IsA("BasePart") then
                table.insert(parts, part)
            end
        end
        if #parts > 0 then
            return parts[math.random(1, #parts)]
        end
        return playerData.Head
    else
        -- Custom priority list
        for _, partName in ipairs(self.Config.HitboxPriority) do
            local part = character:FindFirstChild(partName)
            if part and part:IsA("BasePart") then
                return part
            end
        end
        return playerData.Head
    end
end

--[[
    Calculates the priority score for a target based on the selected priority mode.
    Lower score = higher priority.
]]
function TargetSelector.CalculatePriority(self: TargetSelector, playerData: Types.PlayerData): number
    local priorityMode = self.Config.TargetPriority
    local mousePos = Utils.Input.GetMousePosition()

    if priorityMode == "Crosshair" then
        -- Closest to crosshair
        return Utils.Distance2D(mousePos, playerData.ScreenPosition)
    elseif priorityMode == "Distance" then
        -- Closest physical distance
        return playerData.Distance
    elseif priorityMode == "Health" then
        -- Lowest HP (most vulnerable)
        return playerData.Health
    elseif priorityMode == "Threat" then
        -- Highest threat: closer + lower HP = more threat
        local distFactor = playerData.Distance / self.Config.MaxDistance
        local healthFactor = playerData.Health / playerData.MaxHealth
        return (distFactor * 0.5 + healthFactor * 0.5)
    end

    return math.huge
end

--[[
    Main target selection loop. Returns the best valid target.
    Supports target locking: if current target is still valid, stay locked.
]]
function TargetSelector.SelectTarget(self: TargetSelector): (Types.PlayerData?, BasePart?)
    -- If target lock is active and target still valid, keep it
    if self.CurrentTarget then
        local updatedData = self:BuildPlayerData(self.CurrentTarget.Player)
        if updatedData and self:IsValidTarget(updatedData) then
            -- Check if still within FOV if applicable
            if self.Config.FOVEnabled then
                local mousePos = Utils.Input.GetMousePosition()
                local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
                local fovSize = self.Config.DynamicFOV
                    and self.Config.FOVSize * (1 + (LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid") and LocalPlayer.Character:FindFirstChildOfClass("Humanoid").WalkSpeed or 16) / 100)
                    or self.Config.FOVSize

                local distFromCenter = Utils.Distance2D(mousePos, updatedData.ScreenPosition)
                if distFromCenter <= fovSize then
                    self.CurrentTarget = updatedData
                    local hitbox = self:GetTargetHitbox(updatedData)
                    return updatedData, hitbox
                end
            else
                self.CurrentTarget = updatedData
                local hitbox = self:GetTargetHitbox(updatedData)
                return updatedData, hitbox
            end
        end
    end

    -- Gather all valid targets
    local validTargets: { { Data: Types.PlayerData, Priority: number } } = {}

    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end

        local playerData = self:BuildPlayerData(player)
        if playerData and self:IsValidTarget(playerData) then
            local priority = self:CalculatePriority(playerData)

            -- FOV filter: only consider targets within FOV circle
            if self.Config.FOVEnabled then
                local mousePos = Utils.Input.GetMousePosition()
                local fovSize = self.Config.DynamicFOV
                    and self.Config.FOVSize * (1 + (LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid") and LocalPlayer.Character:FindFirstChildOfClass("Humanoid").WalkSpeed or 16) / 100)
                    or self.Config.FOVSize

                local distFromCenter = Utils.Distance2D(mousePos, playerData.ScreenPosition)
                if distFromCenter > fovSize then
                    continue
                end
            end

            table.insert(validTargets, {
                Data = playerData,
                Priority = priority,
            })
        end
    end

    -- Sort by priority (ascending = best first)
    table.sort(validTargets, function(a, b)
        return a.Priority < b.Priority
    end)

    if #validTargets > 0 then
        local bestTarget = validTargets[1].Data
        self.CurrentTarget = bestTarget
        self.LockStartTime = tick()
        table.insert(self.TargetHistory, 1, bestTarget)
        -- Trim history
        while #self.TargetHistory > 20 do
            table.remove(self.TargetHistory)
        end

        local hitbox = self:GetTargetHitbox(bestTarget)
        return bestTarget, hitbox
    end

    self.CurrentTarget = nil
    return nil, nil
end

--[[
    Clears the current target and history.
]]
function TargetSelector.ClearTarget(self: TargetSelector)
    self.CurrentTarget = nil
    self.LockStartTime = 0
    self.TargetHistory = {}
end

--[[
    Updates configuration at runtime.
]]
function TargetSelector.SetConfig(self: TargetSelector, config: Types.AimbotConfig)
    self.Config = config
end

return TargetSelector
