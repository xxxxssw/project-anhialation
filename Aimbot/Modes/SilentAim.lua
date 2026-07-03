--[[
    Anihilation Framework - Aimbot Mode: SilentAim
    
    Silent aim mode that spoofs camera CFrame so bullets hit target
    without visible cursor movement. Uses getrawmetatable hook.
    Works entirely locally - no server interaction required.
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

local SilentAim = {}
SilentAim.__index = SilentAim

export type SilentAim = typeof(setmetatable({} :: {
    Config: Types.AimbotConfig,
    Enabled: boolean,
    Active: boolean,
    Connection: RBXScriptConnection?,
    TargetSelector: TargetSelector.TargetSelector,
    Prediction: Prediction.Prediction,
    VisibilityCheck: VisibilityCheck.VisibilityCheck,
    OriginalIndex: any,
    ToggleState: boolean,
    _wasKeyDown: boolean,
    LastTarget: Types.PlayerData?,
}, SilentAim))

function SilentAim.new(config: Types.AimbotConfig?): SilentAim
    local self = setmetatable({}, SilentAim)
    self.Config = config or {} :: Types.AimbotConfig
    self.Enabled = false
    self.Active = false
    self.Connection = nil
    self.TargetSelector = TargetSelector.new(self.Config)
    self.Prediction = Prediction.new(self.Config)
    self.VisibilityCheck = VisibilityCheck.new(self.Config)
    self.OriginalIndex = nil
    self.ToggleState = false
    self._wasKeyDown = false
    self.LastTarget = nil
    return self
end

--[[
    Hooks the __index metamethod on game to spoof Camera.CFrame.
    This makes the server think we're looking at the target while
    our actual mouse/camera remains unchanged visually.
    
    Uses pcall and newcclosure for executor compatibility (Solara, Wave, Fluxus).
]]
function SilentAim.HookCamera(self: SilentAim)
    local success, result = pcall(function()
        local mt = getrawmetatable(game)
        if not mt then return false end

        -- Save original
        self.OriginalIndex = mt.__index

        -- Make writable
        setreadonly(mt, false)

        -- Create hook function - use newcclosure if available for security
        local hookFunc = newcclosure or function(f) return f end

        mt.__index = hookFunc(function(t, k)
            if t == Camera and k == "CFrame" and self.Active and self.LastTarget then
                -- Return spoofed CFrame pointing at target
                local hitbox = self.TargetSelector:GetTargetHitbox(self.LastTarget)
                if hitbox then
                    local aimPos = hitbox.Position
                    aimPos = self.Prediction:Predict(self.LastTarget, aimPos)
                    return CFrame.new(Camera.CFrame.Position, aimPos)
                end
            end
            return self.OriginalIndex(t, k)
        end)

        setreadonly(mt, true)
        return true
    end)

    return success and result
end

--[[
    Unhooks the camera CFrame spoof, restoring original behavior.
]]
function SilentAim.UnhookCamera(self: SilentAim)
    if not self.OriginalIndex then return end

    local success = pcall(function()
        local mt = getrawmetatable(game)
        setreadonly(mt, false)
        mt.__index = self.OriginalIndex
        setreadonly(mt, true)
    end)

    if success then
        self.OriginalIndex = nil
    end
end

--[[
    Enables silent aim mode.
]]
function SilentAim.Enable(self: SilentAim)
    if self.Enabled then return end
    self.Enabled = true

    -- Hook camera
    self:HookCamera()

    self.Connection = RunService.RenderStepped:Connect(function()
        self:Update()
    end)
end

--[[
    Disables silent aim mode.
]]
function SilentAim.Disable(self: SilentAim)
    self.Enabled = false
    self.Active = false
    self._wasKeyDown = false

    if self.Connection then
        self.Connection:Disconnect()
        self.Connection = nil
    end

    self:UnhookCamera()
    self.TargetSelector:ClearTarget()
    self.LastTarget = nil
end

--[[
    Destroys the module.
]]
function SilentAim.Destroy(self: SilentAim)
    self:Disable()
    self.TargetSelector = nil :: any
    self.Prediction = nil :: any
    self.VisibilityCheck = nil :: any
end

--[[
    Checks if the aim key is active.
]]
function SilentAim.IsKeyActive(self: SilentAim): boolean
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
    Main update loop. Finds target and activates spoof when appropriate.
]]
function SilentAim.Update(self: SilentAim)
    if not self.Enabled then return end

    if not self:IsKeyActive() then
        self.Active = false
        self.LastTarget = nil
        return
    end

    local target, hitbox = self.TargetSelector:SelectTarget()
    if not target or not hitbox then
        self.Active = false
        self.LastTarget = nil
        return
    end

    self.Active = true
    self.LastTarget = target
end

--[[
    Updates configuration at runtime.
]]
function SilentAim.SetConfig(self: SilentAim, config: Types.AimbotConfig)
    self.Config = config
    self.TargetSelector:SetConfig(config)
    self.Prediction:SetConfig(config)
    self.VisibilityCheck:SetConfig(config)
end

return SilentAim
