--[[
    ESP Module - Init
    
    Main ESP class that orchestrates all features:
    - ObjectManager for player tracking
    - Per-player feature instances (Box, HealthBar, NameTag, etc.)
    - Global features (Radar)
    - Central RenderStepped update loop
    - Configuration loading and hot-reloading
    
    Usage:
        local ESP = Anihilation.ESP.new({
            BoxEnabled = true,
            BoxColor = Color3.fromRGB(255, 0, 0),
            -- ...
        })
        ESP:Enable()
        ESP:Disable()
]]

local ESP = {}
ESP.__index = ESP

-- Services
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer

-- Core
local ObjectManager = require(script.Parent.Core.ObjectManager)
local Renderer = require(script.Parent.Core.Renderer)

-- Features
local Box = require(script.Parent.Features.Box)
local CornerBox = require(script.Parent.Features.CornerBox)
local Skeleton = require(script.Parent.Features.Skeleton)
local HealthBar = require(script.Parent.Features.HealthBar)
local NameTag = require(script.Parent.Features.NameTag)
local Snapline = require(script.Parent.Features.Snapline)
local Tracer = require(script.Parent.Features.Tracer)
local HeadDot = require(script.Parent.Features.HeadDot)
local Chams = require(script.Parent.Features.Chams)
local OOFArrows = require(script.Parent.Features.OOFArrows)
local Radar = require(script.Parent.Features.Radar)
local Distance = require(script.Parent.Features.Distance)
local Weapon = require(script.Parent.Features.Weapon)

-- Utils
local Utils = _G.Anihilation and _G.Anihilation.Utils

-- Default ESP configuration merges with Types.ESPConfig
local DEFAULT_CONFIG = {
    Enabled = true,
    TeamCheck = false,
    EnemyOnly = false,
    MaxDistance = 2000,
    VisibilityCheck = false,
    
    -- Box
    BoxEnabled = true,
    BoxType = "2D",
    BoxColor = Color3.fromRGB(255, 255, 255),
    BoxFilled = false,
    BoxFillColor = Color3.fromRGB(255, 255, 255),
    BoxFillTransparency = 0.5,
    BoxThickness = 1,
    BoxTransparency = 0,
    BoxUseTeamColor = false,
    BoxEnemyColor = Color3.fromRGB(255, 50, 50),
    BoxTeamColor = Color3.fromRGB(50, 255, 50),
    
    -- CornerBox
    CornerBoxEnabled = false,
    CornerBoxColor = Color3.fromRGB(255, 255, 255),
    CornerBoxThickness = 1,
    CornerBoxTransparency = 0,
    CornerBoxLength = 0.25,
    CornerBoxUseTeamColor = false,
    CornerBoxEnemyColor = Color3.fromRGB(255, 50, 50),
    CornerBoxTeamColor = Color3.fromRGB(50, 255, 50),
    
    -- HealthBar
    HealthBarEnabled = true,
    HealthBarPosition = "Left",
    HealthBarColor = Color3.fromRGB(0, 255, 0),
    HealthBarWidth = 4,
    HealthBarOutline = true,
    HealthBarOutlineColor = Color3.fromRGB(0, 0, 0),
    HealthBarShowNumeric = false,
    HealthBarNumericColor = Color3.fromRGB(255, 255, 255),
    HealthBarNumericFont = 2,
    HealthBarNumericSize = 12,
    
    -- NameTag
    NameEnabled = true,
    NameColor = Color3.fromRGB(255, 255, 255),
    NameFont = 2,
    NameSize = 13,
    NameOutline = true,
    NameOutlineColor = Color3.fromRGB(0, 0, 0),
    NameUseTeamColor = false,
    NameEnemyColor = Color3.fromRGB(255, 50, 50),
    NameTeamColor = Color3.fromRGB(50, 255, 50),
    NameShowDisplayName = true,
    
    -- Distance
    DistanceEnabled = true,
    DistanceColor = Color3.fromRGB(200, 200, 200),
    DistanceFont = 2,
    DistanceSize = 11,
    DistanceOutline = true,
    DistanceOutlineColor = Color3.fromRGB(0, 0, 0),
    DistancePosition = "Bottom",
    DistanceOffset = 2,
    DistanceSuffix = " studs",
    
    -- Weapon
    WeaponEnabled = true,
    WeaponColor = Color3.fromRGB(255, 200, 100),
    WeaponFont = 2,
    WeaponSize = 11,
    WeaponOutline = true,
    WeaponOutlineColor = Color3.fromRGB(0, 0, 0),
    WeaponPosition = "Bottom",
    WeaponOffset = 14,
    WeaponPrefix = "[",
    WeaponSuffix = "]",
    
    -- Snaplines
    SnaplinesEnabled = false,
    SnaplinesColor = Color3.fromRGB(255, 255, 255),
    SnaplinesThickness = 1,
    SnaplinesTransparency = 0,
    SnaplinesOrigin = "Bottom",
    SnaplinesUseTeamColor = false,
    SnaplinesEnemyColor = Color3.fromRGB(255, 50, 50),
    SnaplinesTeamColor = Color3.fromRGB(50, 255, 50),
    
    -- Tracers
    TracerEnabled = false,
    TracerColor = Color3.fromRGB(255, 255, 255),
    TracerThickness = 1,
    TracerTransparency = 0,
    TracerOrigin = "Bottom",
    TracerFadeWithDistance = false,
    TracerMaxFadeDistance = 500,
    TracerUseTeamColor = false,
    TracerEnemyColor = Color3.fromRGB(255, 50, 50),
    TracerTeamColor = Color3.fromRGB(50, 255, 50),
    
    -- HeadDot
    HeadDotEnabled = false,
    HeadDotColor = Color3.fromRGB(255, 255, 255),
    HeadDotFilled = true,
    HeadDotRadius = 4,
    HeadDotThickness = 1,
    HeadDotTransparency = 0,
    HeadDotScaleWithDistance = true,
    HeadDotBaseDistance = 50,
    HeadDotUseTeamColor = false,
    HeadDotEnemyColor = Color3.fromRGB(255, 50, 50),
    HeadDotTeamColor = Color3.fromRGB(50, 255, 50),
    
    -- Skeleton
    SkeletonEnabled = false,
    SkeletonColor = Color3.fromRGB(255, 255, 255),
    SkeletonThickness = 1,
    SkeletonTransparency = 0,
    SkeletonUseTeamColor = false,
    SkeletonEnemyColor = Color3.fromRGB(255, 50, 50),
    SkeletonTeamColor = Color3.fromRGB(50, 255, 50),
    
    -- Chams
    ChamsEnabled = false,
    ChamsFillColor = Color3.fromRGB(255, 0, 0),
    ChamsFillTransparency = 0.5,
    ChamsOutlineColor = Color3.fromRGB(255, 255, 255),
    ChamsOutlineTransparency = 0,
    ChamsDepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
    ChamsUseTeamColor = true,
    ChamsEnemyFillColor = Color3.fromRGB(255, 50, 50),
    ChamsEnemyOutlineColor = Color3.fromRGB(255, 255, 255),
    ChamsTeamFillColor = Color3.fromRGB(50, 255, 50),
    ChamsTeamOutlineColor = Color3.fromRGB(255, 255, 255),
    
    -- OOF Arrows
    OOFArrowsEnabled = false,
    OOFArrowsColor = Color3.fromRGB(255, 255, 255),
    OOFArrowsSize = 12,
    OOFArrowsRadius = 80,
    OOFArrowsThickness = 2,
    OOFArrowsTransparency = 0,
    OOFArrowsShowDistance = false,
    OOFArrowsDistanceColor = Color3.fromRGB(200, 200, 200),
    OOFArrowsDistanceSize = 10,
    OOFArrowsUseTeamColor = false,
    OOFArrowsEnemyColor = Color3.fromRGB(255, 50, 50),
    OOFArrowsTeamColor = Color3.fromRGB(50, 255, 50),
    
    -- Radar
    RadarEnabled = false,
    RadarPosition = UDim2.new(0, 20, 0, 20),
    RadarSize = 200,
    RadarRange = 400,
    RadarBackgroundColor = Color3.fromRGB(20, 20, 20),
    RadarBorderColor = Color3.fromRGB(100, 100, 100),
    RadarEnemyColor = Color3.fromRGB(255, 50, 50),
    RadarTeamColor = Color3.fromRGB(50, 255, 50),
    RadarLocalPlayerColor = Color3.fromRGB(255, 255, 255),
    RadarDotSize = 6,
    RadarShowNames = false,
    RadarBorderThickness = 2,
    RadarBackgroundTransparency = 0.3,
}

--[[
    Deep merge two tables.
]]
local function MergeConfig(base, override)
    local result = table.clone(base)
    if override then
        for k, v in pairs(override) do
            result[k] = v
        end
    end
    return result
end

--[[
    Create a new ESP instance.
]]
function ESP.new(config: {[string]: any}?): ESP
    local self = setmetatable({}, ESP)
    
    self.Config = MergeConfig(DEFAULT_CONFIG, config)
    self.Enabled = false
    
    -- ObjectManager for player tracking (manually updated by ESP loop)
    self.ObjectManager = ObjectManager.new({
        TeamCheck = self.Config.TeamCheck,
        EnemyOnly = self.Config.EnemyOnly,
        MaxDistance = self.Config.MaxDistance,
        VisibilityCheck = self.Config.VisibilityCheck,
    })
    
    -- Per-player feature containers
    -- { [Player] = { Box = Box, HealthBar = HealthBar, ... } }
    self.PlayerFeatures = {}
    
    -- Global features
    self.Radar = Radar.new(self, {
        Enabled = self.Config.RadarEnabled,
        Position = self.Config.RadarPosition,
        Size = self.Config.RadarSize,
        Range = self.Config.RadarRange,
        BackgroundColor = self.Config.RadarBackgroundColor,
        BorderColor = self.Config.RadarBorderColor,
        EnemyColor = self.Config.RadarEnemyColor,
        TeamColor = self.Config.RadarTeamColor,
        LocalPlayerColor = self.Config.RadarLocalPlayerColor,
        DotSize = self.Config.RadarDotSize,
        ShowNames = self.Config.RadarShowNames,
        BorderThickness = self.Config.RadarBorderThickness,
        BackgroundTransparency = self.Config.RadarBackgroundTransparency,
    })
    
    self.RenderConnection = nil
    
    -- Setup ObjectManager player events
    self:_SetupPlayerEvents()
    
    return self
end

--[[
    Setup ObjectManager to track players without starting its own loop.
]]
function ESP:_SetupPlayerEvents()
    -- Track existing players
    for _, player in ipairs(Players:GetPlayers()) do
        self.ObjectManager:AddPlayer(player)
    end
    
    -- Track new players
    self.ObjectManager.Connections = self.ObjectManager.Connections or {}
    table.insert(self.ObjectManager.Connections, Players.PlayerAdded:Connect(function(player)
        self.ObjectManager:AddPlayer(player)
    end))
    
    table.insert(self.ObjectManager.Connections, Players.PlayerRemoving:Connect(function(player)
        self.ObjectManager:RemovePlayer(player)
        self:_DestroyPlayerFeatures(player)
    end))
end

--[[
    Create feature instances for a player.
]]
function ESP:_CreatePlayerFeatures(player: Player)
    if self.PlayerFeatures[player] then return end
    
    local cfg = self.Config
    
    local features = {
        Box = Box.new(self, {
            Enabled = cfg.BoxEnabled,
            Color = cfg.BoxColor,
            Filled = cfg.BoxFilled,
            FillColor = cfg.BoxFillColor,
            FillTransparency = cfg.BoxFillTransparency,
            Thickness = cfg.BoxThickness,
            Transparency = cfg.BoxTransparency,
            UseTeamColor = cfg.BoxUseTeamColor,
            EnemyColor = cfg.BoxEnemyColor,
            TeamColor = cfg.BoxTeamColor,
        }),
        CornerBox = CornerBox.new(self, {
            Enabled = cfg.CornerBoxEnabled,
            Color = cfg.CornerBoxColor,
            Thickness = cfg.CornerBoxThickness,
            Transparency = cfg.CornerBoxTransparency,
            CornerLength = cfg.CornerBoxLength,
            UseTeamColor = cfg.CornerBoxUseTeamColor,
            EnemyColor = cfg.CornerBoxEnemyColor,
            TeamColor = cfg.CornerBoxTeamColor,
        }),
        Skeleton = Skeleton.new(self, {
            Enabled = cfg.SkeletonEnabled,
            Color = cfg.SkeletonColor,
            Thickness = cfg.SkeletonThickness,
            Transparency = cfg.SkeletonTransparency,
            UseTeamColor = cfg.SkeletonUseTeamColor,
            EnemyColor = cfg.SkeletonEnemyColor,
            TeamColor = cfg.SkeletonTeamColor,
        }),
        HealthBar = HealthBar.new(self, {
            Enabled = cfg.HealthBarEnabled,
            Position = cfg.HealthBarPosition,
            Color = cfg.HealthBarColor,
            Width = cfg.HealthBarWidth,
            Outline = cfg.HealthBarOutline,
            OutlineColor = cfg.HealthBarOutlineColor,
            ShowNumeric = cfg.HealthBarShowNumeric,
            NumericColor = cfg.HealthBarNumericColor,
            NumericFont = cfg.HealthBarNumericFont,
            NumericSize = cfg.HealthBarNumericSize,
        }),
        NameTag = NameTag.new(self, {
            Enabled = cfg.NameEnabled,
            Color = cfg.NameColor,
            Font = cfg.NameFont,
            Size = cfg.NameSize,
            Outline = cfg.NameOutline,
            OutlineColor = cfg.NameOutlineColor,
            UseTeamColor = cfg.NameUseTeamColor,
            EnemyColor = cfg.NameEnemyColor,
            TeamColor = cfg.NameTeamColor,
            ShowDisplayName = cfg.NameShowDisplayName,
        }),
        Snapline = Snapline.new(self, {
            Enabled = cfg.SnaplinesEnabled,
            Color = cfg.SnaplinesColor,
            Thickness = cfg.SnaplinesThickness,
            Transparency = cfg.SnaplinesTransparency,
            Origin = cfg.SnaplinesOrigin,
            UseTeamColor = cfg.SnaplinesUseTeamColor,
            EnemyColor = cfg.SnaplinesEnemyColor,
            TeamColor = cfg.SnaplinesTeamColor,
        }),
        Tracer = Tracer.new(self, {
            Enabled = cfg.TracerEnabled,
            Color = cfg.TracerColor,
            Thickness = cfg.TracerThickness,
            Transparency = cfg.TracerTransparency,
            Origin = cfg.TracerOrigin,
            FadeWithDistance = cfg.TracerFadeWithDistance,
            MaxFadeDistance = cfg.TracerMaxFadeDistance,
            UseTeamColor = cfg.TracerUseTeamColor,
            EnemyColor = cfg.TracerEnemyColor,
            TeamColor = cfg.TracerTeamColor,
        }),
        HeadDot = HeadDot.new(self, {
            Enabled = cfg.HeadDotEnabled,
            Color = cfg.HeadDotColor,
            Filled = cfg.HeadDotFilled,
            Radius = cfg.HeadDotRadius,
            Thickness = cfg.HeadDotThickness,
            Transparency = cfg.HeadDotTransparency,
            ScaleWithDistance = cfg.HeadDotScaleWithDistance,
            BaseDistance = cfg.HeadDotBaseDistance,
            UseTeamColor = cfg.HeadDotUseTeamColor,
            EnemyColor = cfg.HeadDotEnemyColor,
            TeamColor = cfg.HeadDotTeamColor,
        }),
        Chams = Chams.new(self, {
            Enabled = cfg.ChamsEnabled,
            FillColor = cfg.ChamsFillColor,
            FillTransparency = cfg.ChamsFillTransparency,
            OutlineColor = cfg.ChamsOutlineColor,
            OutlineTransparency = cfg.ChamsOutlineTransparency,
            DepthMode = cfg.ChamsDepthMode,
            UseTeamColor = cfg.ChamsUseTeamColor,
            EnemyFillColor = cfg.ChamsEnemyFillColor,
            EnemyOutlineColor = cfg.ChamsEnemyOutlineColor,
            TeamFillColor = cfg.ChamsTeamFillColor,
            TeamOutlineColor = cfg.ChamsTeamOutlineColor,
        }),
        OOFArrows = OOFArrows.new(self, {
            Enabled = cfg.OOFArrowsEnabled,
            Color = cfg.OOFArrowsColor,
            Size = cfg.OOFArrowsSize,
            Radius = cfg.OOFArrowsRadius,
            Thickness = cfg.OOFArrowsThickness,
            Transparency = cfg.OOFArrowsTransparency,
            ShowDistance = cfg.OOFArrowsShowDistance,
            DistanceColor = cfg.OOFArrowsDistanceColor,
            DistanceSize = cfg.OOFArrowsDistanceSize,
            UseTeamColor = cfg.OOFArrowsUseTeamColor,
            EnemyColor = cfg.OOFArrowsEnemyColor,
            TeamColor = cfg.OOFArrowsTeamColor,
        }),
        Distance = Distance.new(self, {
            Enabled = cfg.DistanceEnabled,
            Color = cfg.DistanceColor,
            Font = cfg.DistanceFont,
            Size = cfg.DistanceSize,
            Outline = cfg.DistanceOutline,
            OutlineColor = cfg.DistanceOutlineColor,
            Position = cfg.DistancePosition,
            Offset = cfg.DistanceOffset,
            Suffix = cfg.DistanceSuffix,
        }),
        Weapon = Weapon.new(self, {
            Enabled = cfg.WeaponEnabled,
            Color = cfg.WeaponColor,
            Font = cfg.WeaponFont,
            Size = cfg.WeaponSize,
            Outline = cfg.WeaponOutline,
            OutlineColor = cfg.WeaponOutlineColor,
            Position = cfg.WeaponPosition,
            Offset = cfg.WeaponOffset,
            Prefix = cfg.WeaponPrefix,
            Suffix = cfg.WeaponSuffix,
        }),
    }
    
    self.PlayerFeatures[player] = features
end

--[[
    Destroy all feature instances for a player.
]]
function ESP:_DestroyPlayerFeatures(player: Player)
    local features = self.PlayerFeatures[player]
    if not features then return end
    
    for name, feature in pairs(features) do
        if feature and feature.Destroy then
            feature:Destroy()
        end
    end
    
    self.PlayerFeatures[player] = nil
end

--[[
    Main update loop. Called every RenderStepped.
]]
function ESP:_Update()
    if not self.Enabled then return end
    
    -- Update player data
    self.ObjectManager:UpdateAll()
    
    local allData = self.ObjectManager:GetAllPlayerData()
    
    -- Update per-player features
    for player, data in pairs(allData) do
        -- Create features if this is a new tracked player
        if not self.PlayerFeatures[player] then
            self:_CreatePlayerFeatures(player)
        end
        
        local features = self.PlayerFeatures[player]
        if features then
            features.Box:Update(data)
            features.CornerBox:Update(data)
            features.Skeleton:Update(data)
            features.HealthBar:Update(data)
            features.NameTag:Update(data)
            features.Snapline:Update(data)
            features.Tracer:Update(data)
            features.HeadDot:Update(data)
            features.Chams:Update(data)
            features.OOFArrows:Update(data)
            features.Distance:Update(data)
            features.Weapon:Update(data)
        end
    end
    
    -- Cleanup features for players no longer tracked
    for player, _ in pairs(self.PlayerFeatures) do
        if not allData[player] then
            self:_DestroyPlayerFeatures(player)
        end
    end
    
    -- Update global radar
    self.Radar:UpdateAll(allData)
end

--[[
    Enable the ESP system.
]]
function ESP:Enable()
    if self.Enabled then return end
    self.Enabled = true
    
    self.RenderConnection = RunService.RenderStepped:Connect(function()
        self:_Update()
    end)
    
    self.Radar:SetEnabled(self.Config.RadarEnabled)
end

--[[
    Disable the ESP system.
]]
function ESP:Disable()
    if not self.Enabled then return end
    self.Enabled = false
    
    if self.RenderConnection then
        self.RenderConnection:Disconnect()
        self.RenderConnection = nil
    end
    
    -- Hide all features
    for player, features in pairs(self.PlayerFeatures) do
        for _, feature in pairs(features) do
            if feature.SetEnabled then
                feature:SetEnabled(false)
            end
        end
    end
    
    self.Radar:SetEnabled(false)
end

--[[
    Toggle the ESP system on/off.
]]
function ESP:Toggle()
    if self.Enabled then
        self:Disable()
    else
        self:Enable()
    end
end

--[[
    Load a new configuration table.
    Updates existing feature instances where possible.
]]
function ESP:LoadConfig(newConfig: {[string]: any})
    for k, v in pairs(newConfig) do
        self.Config[k] = v
    end
    
    -- Update ObjectManager settings
    self.ObjectManager.Config.TeamCheck = self.Config.TeamCheck
    self.ObjectManager.Config.EnemyOnly = self.Config.EnemyOnly
    self.ObjectManager.Config.MaxDistance = self.Config.MaxDistance
    self.ObjectManager.Config.VisibilityCheck = self.Config.VisibilityCheck
    
    -- Update global features
    self.Radar:SetEnabled(self.Config.RadarEnabled)
    self.Radar:SetPosition(self.Config.RadarPosition)
    self.Radar:SetSize(self.Config.RadarSize)
    self.Radar:SetRange(self.Config.RadarRange)
    
    -- Update per-player feature configs (will apply on next Update)
    for _, features in pairs(self.PlayerFeatures) do
        if features.Box then
            features.Box:SetEnabled(self.Config.BoxEnabled)
            features.Box:SetColor(self.Config.BoxColor)
            features.Box:SetFilled(self.Config.BoxFilled)
        end
        if features.CornerBox then
            features.CornerBox:SetEnabled(self.Config.CornerBoxEnabled)
        end
        if features.Skeleton then
            features.Skeleton:SetEnabled(self.Config.SkeletonEnabled)
        end
        if features.HealthBar then
            features.HealthBar:SetEnabled(self.Config.HealthBarEnabled)
        end
        if features.NameTag then
            features.NameTag:SetEnabled(self.Config.NameEnabled)
        end
        if features.Snapline then
            features.Snapline:SetEnabled(self.Config.SnaplinesEnabled)
        end
        if features.Tracer then
            features.Tracer:SetEnabled(self.Config.TracerEnabled)
        end
        if features.HeadDot then
            features.HeadDot:SetEnabled(self.Config.HeadDotEnabled)
        end
        if features.Chams then
            features.Chams:SetEnabled(self.Config.ChamsEnabled)
        end
        if features.OOFArrows then
            features.OOFArrows:SetEnabled(self.Config.OOFArrowsEnabled)
        end
        if features.Distance then
            features.Distance:SetEnabled(self.Config.DistanceEnabled)
        end
        if features.Weapon then
            features.Weapon:SetEnabled(self.Config.WeaponEnabled)
        end
    end
end

--[[
    Get the current configuration.
]]
function ESP:GetConfig(): {[string]: any}
    return table.clone(self.Config)
end

--[[
    Destroy the ESP instance and clean up all resources.
]]
function ESP:Destroy()
    self:Disable()
    
    -- Destroy all player features
    for player, _ in pairs(self.PlayerFeatures) do
        self:_DestroyPlayerFeatures(player)
    end
    
    -- Destroy global features
    if self.Radar then
        self.Radar:Destroy()
        self.Radar = nil
    end
    
    -- Destroy ObjectManager
    if self.ObjectManager then
        self.ObjectManager:Destroy()
        self.ObjectManager = nil
    end
    
    -- Clear renderer pools
    Renderer.Clear()
    
    table.clear(self)
end

-- Register with Anihilation framework if available
if _G.Anihilation then
    _G.Anihilation.RegisterModule("ESP", ESP)
end

return ESP
