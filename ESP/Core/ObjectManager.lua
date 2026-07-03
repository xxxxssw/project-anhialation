--[[
    ESP Core - ObjectManager
    
    Manages player objects and updates PlayerData every frame.
    Handles character spawning/despawning, team changes, and visibility.
]]

local ObjectManager = {}
ObjectManager.__index = ObjectManager

-- Services
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

-- Utils
local Utils

-- Types
export type PlayerData = {
    Player: Player,
    Character: Model,
    Humanoid: Humanoid,
    RootPart: BasePart,
    Head: BasePart,
    Team: Team,
    Health: number,
    MaxHealth: number,
    Distance: number,
    IsVisible: boolean,
    IsEnemy: boolean,
    ScreenPosition: Vector2,
    OnScreen: boolean,
    Bones: { [string]: Vector3 },
    ToolName: string,
}

export type ObjectManagerConfig = {
    TeamCheck: boolean,
    EnemyOnly: boolean,
    MaxDistance: number,
    VisibilityCheck: boolean,
    OnUpdate: (({ [Player]: PlayerData }) -> ())?,
}

--[[
    Create a new ObjectManager.
]]
function ObjectManager.new(config: ObjectManagerConfig): ObjectManager
    local self = setmetatable({}, ObjectManager)
    
    self.Config = config or {}
    self.Players = {} :: { [Player]: PlayerData }
    self.Connections = {}
    self.Running = false
    
    -- Cache utils reference
    Utils = Utils or _G.Anihilation and _G.Anihilation.Utils
    
    return self
end

--[[
    Build PlayerData for a given player. Returns nil if invalid.
]]
function ObjectManager:BuildPlayerData(player: Player): PlayerData?
    if player == LocalPlayer then return nil end
    
    local character = Utils and Utils.Player.GetCharacter(player) or player.Character
    if not character then return nil end
    
    local humanoid = Utils and Utils.Player.GetHumanoid(character) or character:FindFirstChildOfClass("Humanoid")
    local rootPart = Utils and Utils.Player.GetRootPart(character) or (character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Torso"))
    local head = Utils and Utils.Player.GetHead(character) or character:FindFirstChild("Head")
    
    if not humanoid or not rootPart then return nil end
    
    local health = humanoid.Health
    local maxHealth = humanoid.MaxHealth
    local distance = Utils and Utils.Player.GetDistance(character) or (rootPart.Position - Camera.CFrame.Position).Magnitude
    local isEnemy = Utils and Utils.Player.IsEnemy(player) or (player.Team ~= LocalPlayer.Team)
    
    -- Team filtering
    if self.Config.TeamCheck and not isEnemy then
        return nil
    end
    
    if self.Config.EnemyOnly and not isEnemy then
        return nil
    end
    
    -- Max distance check
    if self.Config.MaxDistance and distance > self.Config.MaxDistance then
        return nil
    end
    
    -- Visibility
    local isVisible = true
    if self.Config.VisibilityCheck and head then
        isVisible = Utils and Utils.Visibility.IsVisible(head) or true
    end
    
    -- Screen position
    local worldPos = head and head.Position or rootPart.Position
    local screenPos, onScreen
    if Utils then
        screenPos, onScreen = Utils.Player.GetScreenPosition(worldPos)
    else
        local sp = Camera:WorldToViewportPoint(worldPos)
        screenPos = Vector2.new(sp.X, sp.Y)
        onScreen = sp.Z > 0
    end
    
    -- Skeleton bones
    local bones = Utils and Utils.Player.GetSkeletonPoints(character) or {}
    
    -- Tool / Weapon
    local toolName = ""
    for _, child in ipairs(character:GetChildren()) do
        if child:IsA("Tool") then
            toolName = child.Name
            break
        end
    end
    if toolName == "" then
        -- Check backpack (may not replicate to client, but worth trying)
        local backpack = player:FindFirstChildOfClass("Backpack")
        if backpack then
            for _, child in ipairs(backpack:GetChildren()) do
                if child:IsA("Tool") then
                    -- Only show if also in hand on server; client-side we can't know for sure
                    break
                end
            end
        end
    end
    
    return {
        Player = player,
        Character = character,
        Humanoid = humanoid,
        RootPart = rootPart,
        Head = head,
        Team = player.Team,
        Health = health,
        MaxHealth = maxHealth,
        Distance = distance,
        IsVisible = isVisible,
        IsEnemy = isEnemy,
        ScreenPosition = screenPos,
        OnScreen = onScreen,
        Bones = bones,
        ToolName = toolName,
    } :: PlayerData
end

--[[
    Add a player to tracking.
]]
function ObjectManager:AddPlayer(player: Player)
    if player == LocalPlayer then return end
    
    -- Character added
    local charConn = player.CharacterAdded:Connect(function(character)
        -- Wait for humanoid
        task.delay(0.1, function()
            self:UpdatePlayerData(player)
        end)
    end)
    
    -- Character removing
    local charRemConn = player.CharacterRemoving:Connect(function()
        self.Players[player] = nil
    end)
    
    self.Connections[player] = { charConn, charRemConn }
    
    -- Initial data build if character already exists
    if player.Character then
        self:UpdatePlayerData(player)
    end
end

--[[
    Remove a player from tracking.
]]
function ObjectManager:RemovePlayer(player: Player)
    self.Players[player] = nil
    
    if self.Connections[player] then
        for _, conn in ipairs(self.Connections[player]) do
            conn:Disconnect()
        end
        self.Connections[player] = nil
    end
end

--[[
    Update a single player's data.
]]
function ObjectManager:UpdatePlayerData(player: Player)
    local data = self:BuildPlayerData(player)
    if data then
        self.Players[player] = data
    else
        self.Players[player] = nil
    end
end

--[[
    Update all tracked player data. Call every frame.
]]
function ObjectManager:UpdateAll()
    for player, _ in pairs(self.Connections) do
        self:UpdatePlayerData(player)
    end
    
    -- Fire callback if provided
    if self.Config.OnUpdate then
        self.Config.OnUpdate(self.Players)
    end
end

--[[
    Start tracking all players and begin frame updates.
]]
function ObjectManager:Start()
    if self.Running then return end
    self.Running = true
    
    -- Track existing players
    for _, player in ipairs(Players:GetPlayers()) do
        self:AddPlayer(player)
    end
    
    -- Track new players
    table.insert(self.Connections, Players.PlayerAdded:Connect(function(player)
        self:AddPlayer(player)
    end))
    
    -- Remove leaving players
    table.insert(self.Connections, Players.PlayerRemoving:Connect(function(player)
        self:RemovePlayer(player)
    end))
    
    -- Frame update
    self.UpdateConnection = RunService.RenderStepped:Connect(function()
        self:UpdateAll()
    end)
end

--[[
    Stop tracking and clean up connections.
]]
function ObjectManager:Stop()
    self.Running = false
    
    if self.UpdateConnection then
        self.UpdateConnection:Disconnect()
        self.UpdateConnection = nil
    end
    
    for player, conns in pairs(self.Connections) do
        if typeof(player) == "Instance" and player:IsA("Player") then
            for _, conn in ipairs(conns) do
                conn:Disconnect()
            end
        else
            -- Global connections (PlayerAdded/PlayerRemoving)
            conns:Disconnect()
        end
    end
    
    table.clear(self.Connections)
    table.clear(self.Players)
end

--[[
    Get all currently tracked player data.
]]
function ObjectManager:GetAllPlayerData(): { [Player]: PlayerData }
    return self.Players
end

--[[
    Get data for a specific player.
]]
function ObjectManager:GetPlayerData(player: Player): PlayerData?
    return self.Players[player]
end

--[[
    Destroy the ObjectManager.
]]
function ObjectManager:Destroy()
    self:Stop()
    table.clear(self)
end

return ObjectManager
