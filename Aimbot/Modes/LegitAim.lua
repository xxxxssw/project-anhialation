--[[
    Anihilation Framework - Aimbot Mode: LegitAim
    
    Legitimate-style aimbot with smooth movement toward target.
    Includes humanization: jitter, randomization, curve easing, reaction delay, shake.
    Designed to mimic human aim behavior.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

local Utils = require(script.Parent.Parent.Parent.Utils)
local Types = require(script.Parent.Parent.Parent.Types)
local TargetSelector = require(script.Parent.Parent.Core.TargetSelector)
local Prediction = require(script.Parent.Parent.Core.Prediction)
local Smoothing = require(script.Parent.Parent.Core.Smoothing)
local Humanization = require(script.Parent.Parent.Features.Humanization)
local VisibilityCheck = require(script.Parent.Parent.Features.VisibilityCheck)

local LegitAim = {}
LegitAim.__index = LegitAim

export type LegitAim = typeof(setmetatable({} :: {
    Config: Types.AimbotConfig,
    Enabled: boolean,
    Active: boolean,
    Connection: RBXScriptConnection?,
    TargetSelector: TargetSelector.TargetSelector,
    Prediction: Prediction.Prediction,
    Smoothing: Smoothing.Smoothing,
    Humanization: Humanization.Humanization,
    VisibilityCheck: VisibilityCheck.VisibilityCheck,
    ReactionDelayStart: number,
    LastAimTime: number,
    IsReacting: boolean,
    ToggleState: boolean,
    _wasKeyDown: boolean,
}, LegitAim))

function LegitAim.new(config: Types.AimbotConfig?): LegitAim
    local self = setmetatable({}, LegitAim)
    self.Config = config or {} :: Types.AimbotConfig
    self.Enabled = false
    self.Active = false
    self.Connection = nil
    self.TargetSelector = TargetSelector.new(self.Config)
    self.Prediction = Prediction.new(self.Config)
    self.Smoothing = Smoothing.new(self.Config)
    self.Humanization = Humanization.new(self.Config)
    self.VisibilityCheck = VisibilityCheck.new(self.Config)
    self.ReactionDelayStart = 0
    self.LastAimTime = 0
    self.IsReacting = false
    self.ToggleState = false
    self._wasKeyDown = false
    return self
end

--[[
    Enables the legit aim mode. Starts the RenderStepped loop.
]]
function LegitAim.Enable(self: LegitAim)
    if self.Enabled then return end
    self.Enabled = true

    self.Connection = RunService.RenderStepped:Connect(function(deltaTime)
        self:Update(deltaTime)
    end)
end

--[[
    Disables the legit aim mode. Stops all movement and cleans up.
]]
function LegitAim.Disable(self: LegitAim)
    self.Enabled = false
    self.Active = false
    self.IsReacting = false
    self._wasKeyDown = false

    if self.Connection then
        self.Connection:Disconnect()
        self.Connection = nil
    end

    self.TargetSelector:ClearTarget()
    self.Smoothing:Reset()
    self.Humanization:Reset()
end

--[[
    Destroys the module and all sub-components.
]]
function LegitAim.Destroy(self: LegitAim)
    self:Disable()
    self.TargetSelector = nil :: any
    self.Prediction = nil :: any
    self.Smoothing = nil :: any
    self.Humanization = nil :: any
    self.VisibilityCheck = nil :: any
end

--[[
    Checks if the aim key is active (held or toggled).
]]
function LegitAim.IsKeyActive(self: LegitAim): boolean
    if not self.Config.Keybind then return false end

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
    Main update loop called every RenderStepped.
    Handles target selection, reaction delay, prediction, smoothing, and humanization.
]]
function LegitAim.Update(self: LegitAim, deltaTime: number)
    if not self.Enabled then return end

    -- Check if aim key is active
    if not self:IsKeyActive() then
        self.Active = false
        self.IsReacting = false
        self.ReactionDelayStart = 0
        self.TargetSelector:ClearTarget()
        self.Smoothing:Reset()
        self.Humanization:Reset()
        return
    end

    -- Select target
    local target, hitbox = self.TargetSelector:SelectTarget()
    if not target or not hitbox then
        self.Active = false
        self.IsReacting = false
        self.ReactionDelayStart = 0
        return
    end

    self.Active = true

    -- Handle reaction delay
    if self.Config.ReactionDelay > 0 and not self.IsReacting then
        if self.ReactionDelayStart == 0 then
            self.ReactionDelayStart = tick()
        end
        local elapsed = tick() - self.ReactionDelayStart
        if elapsed < self.Config.ReactionDelay then
            return -- Wait for reaction delay
        end
        self.IsReacting = true
    end

    -- Get aim position
    local aimPosition = hitbox.Position

    -- Apply prediction
    aimPosition = self.Prediction:Predict(target, aimPosition)

    -- Convert to screen space
    local targetScreenPos, onScreen = Utils.Player.GetScreenPosition(aimPosition)
    if not onScreen then
        return
    end

    -- Get current mouse position
    local currentPos = Utils.Input.GetMousePosition()

    -- Apply humanization (jitter, randomization)
    local humanizedPos = self.Humanization:Apply(targetScreenPos, currentPos, deltaTime)

    -- Apply smoothing
    local smoothedPos = self.Smoothing:Smooth(currentPos, humanizedPos, self.Config.CurveEasing, deltaTime)

    -- Move mouse to smoothed position (pcall for executor compatibility)
    local delta = smoothedPos - currentPos
    pcall(function()
        mousemoverel(delta.X, delta.Y)
    end)

    self.LastAimTime = tick()
end

--[[
    Updates configuration at runtime.
]]
function LegitAim.SetConfig(self: LegitAim, config: Types.AimbotConfig)
    self.Config = config
    self.TargetSelector:SetConfig(config)
    self.Prediction:SetConfig(config)
    self.Smoothing:SetConfig(config)
    self.Humanization:SetConfig(config)
    self.VisibilityCheck:SetConfig(config)
end

return LegitAim
