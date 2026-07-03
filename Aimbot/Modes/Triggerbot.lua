--[[
    Anihilation Framework - Aimbot Mode: Triggerbot
    
    Auto-fire when crosshair is on a valid target.
    Configurable delay, burst fire, and head-only mode.
    Works with any gun that uses click-to-fire.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

local Utils = require(script.Parent.Parent.Parent.Utils)
local Types = require(script.Parent.Parent.Parent.Types)
local TargetSelector = require(script.Parent.Parent.Core.TargetSelector)
local VisibilityCheck = require(script.Parent.Parent.Features.VisibilityCheck)

local Triggerbot = {}
Triggerbot.__index = Triggerbot

export type Triggerbot = typeof(setmetatable({} :: {
    Config: Types.AimbotConfig,
    Enabled: boolean,
    Active: boolean,
    Connection: RBXScriptConnection?,
    TargetSelector: TargetSelector.TargetSelector,
    VisibilityCheck: VisibilityCheck.VisibilityCheck,
    TriggerStartTime: number,
    ShotsFired: number,
    LastShotTime: number,
    ToggleState: boolean,
    _wasKeyDown: boolean,
    IsTriggering: boolean,
}, Triggerbot))

function Triggerbot.new(config: Types.AimbotConfig?): Triggerbot
    local self = setmetatable({}, Triggerbot)
    self.Config = config or {} :: Types.AimbotConfig
    self.Enabled = false
    self.Active = false
    self.Connection = nil
    self.TargetSelector = TargetSelector.new(self.Config)
    self.VisibilityCheck = VisibilityCheck.new(self.Config)
    self.TriggerStartTime = 0
    self.ShotsFired = 0
    self.LastShotTime = 0
    self.ToggleState = false
    self._wasKeyDown = false
    self.IsTriggering = false
    return self
end

--[[
    Enables the triggerbot mode.
]]
function Triggerbot.Enable(self: Triggerbot)
    if self.Enabled then return end
    self.Enabled = true

    self.Connection = RunService.RenderStepped:Connect(function()
        self:Update()
    end)
end

--[[
    Disables the triggerbot mode.
]]
function Triggerbot.Disable(self: Triggerbot)
    self.Enabled = false
    self.Active = false
    self.IsTriggering = false
    self._wasKeyDown = false

    if self.Connection then
        self.Connection:Disconnect()
        self.Connection = nil
    end

    self.TargetSelector:ClearTarget()
end

--[[
    Destroys the module.
]]
function Triggerbot.Destroy(self: Triggerbot)
    self:Disable()
    self.TargetSelector = nil :: any
    self.VisibilityCheck = nil :: any
end

--[[
    Checks if the trigger key is active.
]]
function Triggerbot.IsKeyActive(self: Triggerbot): boolean
    if not self.Config.Keybind then return true end -- Triggerbot can work without keybind (always on)

    if self.Config.Toggle then
        -- Track key state to only toggle on press, not hold
        local isDown = UserInputService:IsKeyDown(self.Config.Keybind)
        if isDown and not self._wasKeyDown then
            self.ToggleState = not self.ToggleState
        end
        self._wasKeyDown = isDown
        return self.ToggleState
    else
        return UserInputService:IsKeyDown(self.Config.Keybind)
    end
end

--[[
    Checks if the crosshair is currently over a valid target.
    Uses raycast from camera center to determine what's under crosshair.
]]
function Triggerbot.IsCrosshairOnTarget(self: Triggerbot): (boolean, Types.PlayerData?, BasePart?)
    local mousePos = Utils.Input.GetMousePosition()
    local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)

    -- For triggerbot, we check if mouse is near center (crosshair)
    -- and if there's a valid target there
    local ray = Camera:ViewportPointToRay(center.X, center.Y)
    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Blacklist
    rayParams.FilterDescendantsInstances = { LocalPlayer.Character }

    local result = workspace:Raycast(ray.Origin, ray.Direction * self.Config.MaxDistance, rayParams)
    if not result then
        return false, nil, nil
    end

    -- Check if hit part belongs to a player
    local hitPart = result.Instance
    if not hitPart then
        return false, nil, nil
    end

    -- Find which player owns this part
    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end

        local character = Utils.Player.GetCharacter(player)
        if not character then continue end

        if hitPart:IsDescendantOf(character) then
            -- Build player data
            local playerData = self.TargetSelector:BuildPlayerData(player)
            if not playerData then continue end

            -- Validate target
            if not self.TargetSelector:IsValidTarget(playerData) then
                return false, nil, nil
            end

            -- Head only check
            if self.Config.TriggerHeadOnly then
                if hitPart.Name ~= "Head" then
                    return false, nil, nil
                end
            end

            return true, playerData, hitPart
        end
    end

    return false, nil, nil
end

--[[
    Simulates a mouse click (fire).
    Wrapped in pcall for executor compatibility.
]]
function Triggerbot.Fire(self: Triggerbot)
    pcall(function()
        mouse1press()
        task.wait(0.01) -- Minimal hold time
        mouse1release()
    end)
end

--[[
    Main update loop. Handles trigger delay and burst logic.
]]
function Triggerbot.Update(self: Triggerbot)
    if not self.Enabled then return end

    -- Check if trigger key is active (if bound)
    if self.Config.Keybind and not self:IsKeyActive() then
        self.IsTriggering = false
        self.TriggerStartTime = 0
        return
    end

    local onTarget, targetData, hitPart = self:IsCrosshairOnTarget()

    if not onTarget or not targetData then
        self.IsTriggering = false
        self.TriggerStartTime = 0
        self.ShotsFired = 0
        return
    end

    self.Active = true

    -- Handle trigger delay
    if not self.IsTriggering then
        self.IsTriggering = true
        self.TriggerStartTime = tick()
        self.ShotsFired = 0
    end

    local elapsed = tick() - self.TriggerStartTime
    if elapsed < self.Config.TriggerDelay then
        return -- Wait for delay
    end

    -- Handle burst fire
    local burst = self.Config.TriggerBurst or 1
    if self.ShotsFired >= burst then
        -- Reset after burst cooldown (scale with burst size)
        local cooldown = self.Config.TriggerDelay + (burst * 0.05)
        if tick() - self.LastShotTime >= cooldown then
            self.ShotsFired = 0
            self.TriggerStartTime = tick()
        end
        return
    end

    -- Fire
    self:Fire()
    self.ShotsFired += 1
    self.LastShotTime = tick()
end

--[[
    Updates configuration at runtime.
]]
function Triggerbot.SetConfig(self: Triggerbot, config: Types.AimbotConfig)
    self.Config = config
    self.TargetSelector:SetConfig(config)
    self.VisibilityCheck:SetConfig(config)
end

return Triggerbot
