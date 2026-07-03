--[[
    Anihilation Framework - Aimbot Mode: FOVAim
    
    FOV-based snap aim. When a valid target enters the FOV circle,
    the aimbot snaps to them with configurable snap speed.
    Good for hybrid legit/rage playstyles.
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
local VisibilityCheck = require(script.Parent.Parent.Features.VisibilityCheck)

local FOVAim = {}
FOVAim.__index = FOVAim

export type FOVAim = typeof(setmetatable({} :: {
    Config: Types.AimbotConfig,
    Enabled: boolean,
    Active: boolean,
    Connection: RBXScriptConnection?,
    TargetSelector: TargetSelector.TargetSelector,
    Prediction: Prediction.Prediction,
    VisibilityCheck: VisibilityCheck.VisibilityCheck,
    ToggleState: boolean,
    _wasKeyDown: boolean,
    SnapSpeed: number,
}, FOVAim))

function FOVAim.new(config: Types.AimbotConfig?): FOVAim
    local self = setmetatable({}, FOVAim)
    self.Config = config or {} :: Types.AimbotConfig
    self.Enabled = false
    self.Active = false
    self.Connection = nil
    self.TargetSelector = TargetSelector.new(self.Config)
    self.Prediction = Prediction.new(self.Config)
    self.VisibilityCheck = VisibilityCheck.new(self.Config)
    self.ToggleState = false
    self._wasKeyDown = false
    self.SnapSpeed = 0.5 -- Default snap speed (instant = 1, slow = 0.01)
    return self
end

--[[
    Enables FOV aim mode.
]]
function FOVAim.Enable(self: FOVAim)
    if self.Enabled then return end
    self.Enabled = true

    self.Connection = RunService.RenderStepped:Connect(function(deltaTime)
        self:Update(deltaTime)
    end)
end

--[[
    Disables FOV aim mode.
]]
function FOVAim.Disable(self: FOVAim)
    self.Enabled = false
    self.Active = false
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
function FOVAim.Destroy(self: FOVAim)
    self:Disable()
    self.TargetSelector = nil :: any
    self.Prediction = nil :: any
    self.VisibilityCheck = nil :: any
end

--[[
    Checks if the aim key is active.
]]
function FOVAim.IsKeyActive(self: FOVAim): boolean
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
    Main update loop. Selects target within FOV and snaps to it.
]]
function FOVAim.Update(self: FOVAim, deltaTime: number)
    if not self.Enabled then return end

    if not self:IsKeyActive() then
        self.Active = false
        self.TargetSelector:ClearTarget()
        return
    end

    local target, hitbox = self.TargetSelector:SelectTarget()
    if not target or not hitbox then
        self.Active = false
        return
    end

    self.Active = true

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

    -- Calculate snap (instant or smooth)
    local snapSpeed = self.SnapSpeed
    local finalPos: Vector2

    if snapSpeed >= 0.99 then
        -- Instant snap
        finalPos = targetScreenPos
    else
        -- Smooth snap
        local rate = snapSpeed * 30 * deltaTime
        rate = math.clamp(rate, 0, 1)
        finalPos = currentPos:Lerp(targetScreenPos, rate)
    end

    -- Move mouse (pcall for executor compatibility)
    local delta = finalPos - currentPos
    pcall(function()
        mousemoverel(delta.X, delta.Y)
    end)
end

--[[
    Sets the snap speed (0-1). Higher = faster snap.
]]
function FOVAim.SetSnapSpeed(self: FOVAim, speed: number)
    self.SnapSpeed = math.clamp(speed, 0.01, 1)
end

--[[
    Updates configuration at runtime.
]]
function FOVAim.SetConfig(self: FOVAim, config: Types.AimbotConfig)
    self.Config = config
    self.TargetSelector:SetConfig(config)
    self.Prediction:SetConfig(config)
    self.VisibilityCheck:SetConfig(config)
end

return FOVAim
