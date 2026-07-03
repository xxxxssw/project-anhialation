--[[
    Anihilation Framework - Aimbot Main Module
    
    Orchestrates all aimbot components: targeting, prediction, smoothing,
    modes, and features. Provides a unified API for configuration and control.
    
    Usage:
        local Aimbot = Anihilation.Aimbot.new(config)
        Aimbot:Enable()
        Aimbot:SetMode("Legit")
        Aimbot:SetFOV(150)
        -- etc
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

local Utils = require(script.Parent.Parent.Utils)
local Types = require(script.Parent.Parent.Types)

-- Core components
local TargetSelector = require(script.Core.TargetSelector)
local Prediction = require(script.Core.Prediction)
local Smoothing = require(script.Core.Smoothing)

-- Modes
local LegitAim = require(script.Modes.LegitAim)
local SilentAim = require(script.Modes.SilentAim)
local Triggerbot = require(script.Modes.Triggerbot)
local FOVAim = require(script.Modes.FOVAim)

-- Features
local FOVCircle = require(script.Features.FOVCircle)
local VisibilityCheck = require(script.Features.VisibilityCheck)
local AutoWall = require(script.Features.AutoWall)
local Humanization = require(script.Features.Humanization)
local Resolver = require(script.Features.Resolver)

local Aimbot = {}
Aimbot.__index = Aimbot

export type Aimbot = typeof(setmetatable({} :: {
    Config: Types.AimbotConfig,
    Enabled: boolean,
    CurrentMode: string,
    -- Sub-modules
    TargetSelector: TargetSelector.TargetSelector,
    Prediction: Prediction.Prediction,
    Smoothing: Smoothing.Smoothing,
    LegitAim: LegitAim.LegitAim,
    SilentAim: SilentAim.SilentAim,
    Triggerbot: Triggerbot.Triggerbot,
    FOVAim: FOVAim.FOVAim,
    FOVCircle: FOVCircle.FOVCircle,
    VisibilityCheck: VisibilityCheck.VisibilityCheck,
    AutoWall: AutoWall.AutoWall,
    Humanization: Humanization.Humanization,
    Resolver: Resolver.Resolver,
    -- State
    Connections: { RBXScriptConnection },
}, Aimbot))

-- Default configuration
local DEFAULT_CONFIG: Types.AimbotConfig = {
    Enabled = false,
    Mode = "Legit",
    Keybind = Enum.KeyCode.E,
    Toggle = false,
    
    -- Targeting
    TeamCheck = true,
    EnemyOnly = true,
    VisibilityCheck = true,
    MaxDistance = 1000,
    TargetPriority = "Crosshair",
    Hitbox = "Head",
    HitboxPriority = { "Head", "UpperTorso", "Torso", "LowerTorso" },
    
    -- FOV
    FOVEnabled = true,
    FOVColor = Color3.fromRGB(255, 255, 255),
    FOVFilled = false,
    FOVFillColor = Color3.fromRGB(255, 255, 255),
    FOVFillTransparency = 0.9,
    FOVThickness = 1,
    FOVSize = 150,
    FOVTransparency = 0.5,
    DynamicFOV = false,
    
    -- Smoothing
    Smoothness = 0.15,
    SmoothingX = 0.15,
    SmoothingY = 0.15,
    SmoothingStyle = "Linear",
    
    -- Humanization
    HumanizationEnabled = false,
    JitterAmount = 2,
    JitterSpeed = 5,
    Randomization = 1,
    CurveEasing = false,
    ReactionDelay = 0,
    ShakeAmount = 1,
    
    -- Prediction
    PredictionEnabled = false,
    PredictionFactor = 1,
    PredictionMethod = "Velocity",
    
    -- AutoWall
    AutoWallEnabled = false,
    AutoWallValue = 50,
    WallMaterialCheck = false,
    
    -- Resolver
    ResolverEnabled = false,
    ResolverMethod = "Standard",
    
    -- Triggerbot
    TriggerDelay = 0,
    TriggerBurst = 1,
    TriggerHeadOnly = false,
    
    -- Memory
    MemoryEnabled = false,
    MemoryPoints = 10,
    MemoryFOV = 50,
}

function Aimbot.new(config: Types.AimbotConfig?): Aimbot
    local self = setmetatable({}, Aimbot)
    self.Config = Utils.Table.Merge(DEFAULT_CONFIG, config or {})
    self.Enabled = false
    self.CurrentMode = self.Config.Mode
    self.Connections = {}

    -- Initialize core components
    self.TargetSelector = TargetSelector.new(self.Config)
    self.Prediction = Prediction.new(self.Config)
    self.Smoothing = Smoothing.new(self.Config)

    -- Initialize modes
    self.LegitAim = LegitAim.new(self.Config)
    self.SilentAim = SilentAim.new(self.Config)
    self.Triggerbot = Triggerbot.new(self.Config)
    self.FOVAim = FOVAim.new(self.Config)

    -- Initialize features
    self.FOVCircle = FOVCircle.new(self.Config)
    self.VisibilityCheck = VisibilityCheck.new(self.Config)
    self.AutoWall = AutoWall.new(self.Config)
    self.Humanization = Humanization.new(self.Config)
    self.Resolver = Resolver.new(self.Config)

    return self
end

-- ==================== LIFECYCLE ====================

--[[
    Enables the aimbot system.
    Activates the current mode and FOV circle.
]]
function Aimbot.Enable(self: Aimbot)
    if self.Enabled then return end
    self.Enabled = true
    self.Config.Enabled = true

    -- Enable FOV circle if configured
    if self.Config.FOVEnabled then
        self.FOVCircle:Enable()
    end

    -- Enable current mode
    self:EnableCurrentMode()

    -- Listen for character respawns to update visibility blacklist
    table.insert(self.Connections, LocalPlayer.CharacterAdded:Connect(function()
        self.VisibilityCheck:UpdateBlacklist()
    end))

    Utils.Console.Info("Aimbot enabled (Mode: " .. self.CurrentMode .. ")")
end

--[[
    Disables the aimbot system.
    Deactivates all modes and features.
]]
function Aimbot.Disable(self: Aimbot)
    self.Enabled = false
    self.Config.Enabled = false

    -- Disable all modes
    self.LegitAim:Disable()
    self.SilentAim:Disable()
    self.Triggerbot:Disable()
    self.FOVAim:Disable()

    -- Disable FOV circle
    self.FOVCircle:Disable()

    -- Disconnect all connections
    for _, connection in ipairs(self.Connections) do
        if connection then
            connection:Disconnect()
        end
    end
    self.Connections = {}

    -- Clear target
    self.TargetSelector:ClearTarget()

    Utils.Console.Info("Aimbot disabled")
end

--[[
    Completely destroys the aimbot and all sub-components.
]]
function Aimbot.Destroy(self: Aimbot)
    self:Disable()

    self.LegitAim:Destroy()
    self.SilentAim:Destroy()
    self.Triggerbot:Destroy()
    self.FOVAim:Destroy()
    self.FOVCircle:Destroy()

    -- Clear all data
    self.Prediction:ClearAll()
    self.Resolver:ClearAll()
    self.Humanization:Reset()

    Utils.Console.Info("Aimbot destroyed")
end

-- ==================== MODE MANAGEMENT ====================

--[[
    Enables the currently selected mode and disables all others.
]]
function Aimbot.EnableCurrentMode(self: Aimbot)
    -- Disable all modes first
    self.LegitAim:Disable()
    self.SilentAim:Disable()
    self.Triggerbot:Disable()
    self.FOVAim:Disable()

    -- Enable current mode
    if self.CurrentMode == "Legit" then
        self.LegitAim:Enable()
    elseif self.CurrentMode == "Silent" then
        self.SilentAim:Enable()
    elseif self.CurrentMode == "Triggerbot" then
        self.Triggerbot:Enable()
    elseif self.CurrentMode == "FOV" then
        self.FOVAim:Enable()
    end
end

--[[
    Sets the aim mode. Can be changed at runtime.
    Valid modes: "Legit", "Silent", "Triggerbot", "FOV"
]]
function Aimbot.SetMode(self: Aimbot, mode: string)
    local validModes = { Legit = true, Silent = true, Triggerbot = true, FOV = true }
    if not validModes[mode] then
        Utils.Console.Warn("Invalid aim mode: " .. tostring(mode))
        return
    end

    self.CurrentMode = mode
    self.Config.Mode = mode

    if self.Enabled then
        self:EnableCurrentMode()
    end

    Utils.Console.Info("Aim mode set to: " .. mode)
end

-- ==================== CONFIGURATION API ====================

--[[
    Sets the aim keybind.
]]
function Aimbot.SetKeybind(self: Aimbot, key: Enum.KeyCode)
    self.Config.Keybind = key
    self:SyncConfigToModes()
end

--[[
    Sets smoothness value (0-1, lower = slower).
]]
function Aimbot.SetSmoothness(self: Aimbot, value: number)
    self.Config.Smoothness = math.clamp(value, 0.001, 1)
    self.Smoothing:SetConfig(self.Config)
    self:SyncConfigToModes()
end

--[[
    Sets FOV size in pixels.
]]
function Aimbot.SetFOV(self: Aimbot, size: number)
    self.Config.FOVSize = math.clamp(size, 10, 1000)
    self.FOVCircle:SetConfig(self.Config)
    self:SyncConfigToModes()
end

--[[
    Sets target hitbox.
]]
function Aimbot.SetHitbox(self: Aimbot, hitbox: string)
    self.Config.Hitbox = hitbox
    self:SyncConfigToModes()
end

--[[
    Enables/disables humanization features.
]]
function Aimbot.SetHumanization(self: Aimbot, enabled: boolean)
    self.Config.HumanizationEnabled = enabled
    self.Humanization:SetConfig(self.Config)
    self:SyncConfigToModes()
end

--[[
    Sets target priority mode.
]]
function Aimbot.SetTargetPriority(self: Aimbot, priority: string)
    self.Config.TargetPriority = priority
    self:SyncConfigToModes()
end

--[[
    Sets max targeting distance.
]]
function Aimbot.SetMaxDistance(self: Aimbot, distance: number)
    self.Config.MaxDistance = math.max(50, distance)
    self:SyncConfigToModes()
end

--[[
    Enables/disables team check.
]]
function Aimbot.SetTeamCheck(self: Aimbot, enabled: boolean)
    self.Config.TeamCheck = enabled
    self:SyncConfigToModes()
end

--[[
    Enables/disables visibility check.
]]
function Aimbot.SetVisibilityCheck(self: Aimbot, enabled: boolean)
    self.Config.VisibilityCheck = enabled
    self.VisibilityCheck:SetConfig(self.Config)
    self:SyncConfigToModes()
end

--[[
    Enables/disables prediction.
]]
function Aimbot.SetPrediction(self: Aimbot, enabled: boolean)
    self.Config.PredictionEnabled = enabled
    self.Prediction:SetConfig(self.Config)
    self:SyncConfigToModes()
end

--[[
    Sets prediction method.
]]
function Aimbot.SetPredictionMethod(self: Aimbot, method: string)
    self.Config.PredictionMethod = method
    self.Prediction:SetConfig(self.Config)
    self:SyncConfigToModes()
end

--[[
    Enables/disables AutoWall.
]]
function Aimbot.SetAutoWall(self: Aimbot, enabled: boolean)
    self.Config.AutoWallEnabled = enabled
    self.AutoWall:SetConfig(self.Config)
    self:SyncConfigToModes()
end

--[[
    Enables/disables resolver.
]]
function Aimbot.SetResolver(self: Aimbot, enabled: boolean)
    self.Config.ResolverEnabled = enabled
    self.Resolver:SetConfig(self.Config)
    self:SyncConfigToModes()
end

--[[
    Enables/disables FOV circle.
]]
function Aimbot.SetFOVEnabled(self: Aimbot, enabled: boolean)
    self.Config.FOVEnabled = enabled
    if enabled and self.Enabled then
        self.FOVCircle:Enable()
    else
        self.FOVCircle:Disable()
    end
    self:SyncConfigToModes()
end

--[[
    Sets FOV circle color.
]]
function Aimbot.SetFOVColor(self: Aimbot, color: Color3)
    self.Config.FOVColor = color
    self.FOVCircle:SetConfig(self.Config)
end

--[[
    Sets triggerbot delay.
]]
function Aimbot.SetTriggerDelay(self: Aimbot, delay: number)
    self.Config.TriggerDelay = math.max(0, delay)
    self:SyncConfigToModes()
end

--[[
    Sets triggerbot burst.
]]
function Aimbot.SetTriggerBurst(self: Aimbot, burst: number)
    self.Config.TriggerBurst = math.max(1, burst)
    self:SyncConfigToModes()
end

-- ==================== CONFIG LOADING ====================

--[[
    Loads a full configuration table.
    Merges with defaults and applies to all sub-modules.
]]
function Aimbot.LoadConfig(self: Aimbot, config: { [string]: any })
    self.Config = Utils.Table.Merge(DEFAULT_CONFIG, config)
    self.CurrentMode = self.Config.Mode

    -- Apply to all sub-modules
    self:SyncConfigToModes()

    -- Handle FOV circle visibility
    if self.Enabled then
        if self.Config.FOVEnabled then
            self.FOVCircle:Enable()
        else
            self.FOVCircle:Disable()
        end
        self:EnableCurrentMode()
    end

    Utils.Console.Info("Aimbot config loaded")
end

--[[
    Syncs the current config to all sub-modules.
]]
function Aimbot.SyncConfigToModes(self: Aimbot)
    self.TargetSelector:SetConfig(self.Config)
    self.Prediction:SetConfig(self.Config)
    self.Smoothing:SetConfig(self.Config)
    self.Humanization:SetConfig(self.Config)
    self.VisibilityCheck:SetConfig(self.Config)
    self.AutoWall:SetConfig(self.Config)
    self.Resolver:SetConfig(self.Config)

    self.LegitAim:SetConfig(self.Config)
    self.SilentAim:SetConfig(self.Config)
    self.Triggerbot:SetConfig(self.Config)
    self.FOVAim:SetConfig(self.Config)
    self.FOVCircle:SetConfig(self.Config)
end

-- ==================== UTILITY ====================

--[[
    Returns the current target if one exists.
]]
function Aimbot.GetCurrentTarget(self: Aimbot): Types.PlayerData?
    return self.TargetSelector.CurrentTarget
end

--[[
    Returns whether the aimbot is currently active (aiming at someone).
]]
function Aimbot.IsAiming(self: Aimbot): boolean
    if self.CurrentMode == "Legit" then
        return self.LegitAim.Active
    elseif self.CurrentMode == "Silent" then
        return self.SilentAim.Active
    elseif self.CurrentMode == "Triggerbot" then
        return self.Triggerbot.Active
    elseif self.CurrentMode == "FOV" then
        return self.FOVAim.Active
    end
    return false
end

--[[
    Returns the current configuration.
]]
function Aimbot.GetConfig(self: Aimbot): Types.AimbotConfig
    return Utils.Table.DeepCopy(self.Config)
end

return Aimbot
