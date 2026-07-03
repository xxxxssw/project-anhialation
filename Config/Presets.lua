--[[
    Anihilation Framework - Config Presets
    
    Defines default presets for different gameplay styles.
    Each preset is a partial or full config table that can be
    merged with the default config.
]]

local Presets = {}

-- Services
local HttpService = game:GetService("HttpService")

--[[
    Default Preset - Balanced settings suitable for general use.
    This serves as the base configuration that all other presets
    build upon or deviate from.
]]
Presets.Default = {
    Version = "1.0.0",
    Menu = {
        Theme = "Dark",
        Accent = Color3.fromRGB(0, 170, 255),
        Position = UDim2.new(0.5, -300, 0.1, 0),
        Size = UDim2.new(0, 600, 0, 400),
        Draggable = true,
        WatermarkEnabled = true,
        Keybind = Enum.KeyCode.Insert,
        AnimationsEnabled = true,
        BlurEnabled = true,
        SaveKey = "Default",
    },
    ESP = {
        Enabled = false,
        TeamCheck = true,
        EnemyOnly = true,
        MaxDistance = 1000,
        BoxEnabled = true,
        BoxType = "2D",
        BoxColor = Color3.fromRGB(255, 0, 0),
        BoxFilled = false,
        BoxFillColor = Color3.fromRGB(255, 0, 0),
        BoxFillTransparency = 0.5,
        BoxThickness = 1,
        BoxTransparency = 0,
        HealthBarEnabled = true,
        HealthBarPosition = "Left",
        HealthBarColor = Color3.fromRGB(0, 255, 0),
        HealthBarWidth = 2,
        HealthBarOutline = true,
        NameEnabled = true,
        NameColor = Color3.fromRGB(255, 255, 255),
        NameFont = 2,
        NameSize = 13,
        NameOutline = true,
        NameOutlineColor = Color3.fromRGB(0, 0, 0),
        DistanceEnabled = true,
        DistanceColor = Color3.fromRGB(200, 200, 200),
        DistanceFont = 2,
        DistanceSize = 12,
        WeaponEnabled = false,
        WeaponColor = Color3.fromRGB(200, 200, 200),
        WeaponFont = 2,
        WeaponSize = 12,
        SnaplinesEnabled = false,
        SnaplinesColor = Color3.fromRGB(255, 255, 255),
        SnaplinesThickness = 1,
        SnaplinesTransparency = 0.5,
        SnaplinesOrigin = "Center",
        TracerEnabled = false,
        TracerColor = Color3.fromRGB(255, 255, 255),
        TracerThickness = 1,
        TracerTransparency = 0.5,
        TracerOrigin = "Bottom",
        HeadDotEnabled = false,
        HeadDotColor = Color3.fromRGB(255, 0, 0),
        HeadDotFilled = false,
        HeadDotRadius = 4,
        HeadDotThickness = 1,
        SkeletonEnabled = false,
        SkeletonColor = Color3.fromRGB(255, 255, 255),
        SkeletonThickness = 1,
        SkeletonTransparency = 0,
        ChamsEnabled = false,
        ChamsColor = Color3.fromRGB(255, 0, 0),
        ChamsTransparency = 0.5,
        ChamsOutlineColor = Color3.fromRGB(0, 0, 0),
        ChamsOutlineTransparency = 0,
        OOFArrowsEnabled = false,
        OOFArrowsColor = Color3.fromRGB(255, 0, 0),
        OOFArrowsSize = 16,
        OOFArrowsRadius = 50,
        RadarEnabled = false,
        RadarPosition = UDim2.new(0.85, 0, 0.7, 0),
        RadarSize = 150,
        RadarRange = 500,
        RadarBackgroundColor = Color3.fromRGB(20, 20, 20),
        RadarBorderColor = Color3.fromRGB(0, 170, 255),
        RadarEnemyColor = Color3.fromRGB(255, 50, 50),
        RadarTeamColor = Color3.fromRGB(50, 255, 50),
        WorldEnabled = false,
        WorldItems = {},
        WorldItemColor = Color3.fromRGB(255, 255, 0),
    },
    Aimbot = {
        Enabled = false,
        Mode = "Legit",
        Keybind = Enum.KeyCode.LeftShift,
        Toggle = false,
        TeamCheck = true,
        EnemyOnly = true,
        VisibilityCheck = true,
        MaxDistance = 1000,
        TargetPriority = "Crosshair",
        Hitbox = "Head",
        HitboxPriority = {"Head", "Torso", "Body"},
        FOVEnabled = true,
        FOVColor = Color3.fromRGB(255, 255, 255),
        FOVFilled = false,
        FOVFillColor = Color3.fromRGB(255, 255, 255),
        FOVFillTransparency = 0.9,
        FOVThickness = 1,
        FOVSize = 150,
        FOVTransparency = 0,
        DynamicFOV = false,
        Smoothness = 0.15,
        SmoothingX = 0.15,
        SmoothingY = 0.15,
        SmoothingStyle = "Linear",
        HumanizationEnabled = false,
        JitterAmount = 0.5,
        JitterSpeed = 1,
        Randomization = 0.2,
        CurveEasing = false,
        ReactionDelay = 0,
        ShakeAmount = 0,
        PredictionEnabled = false,
        PredictionFactor = 1,
        PredictionMethod = "Velocity",
        AutoWallEnabled = false,
        AutoWallValue = 10,
        WallMaterialCheck = false,
        ResolverEnabled = false,
        ResolverMethod = "Standard",
        TriggerDelay = 0,
        TriggerBurst = 1,
        TriggerHeadOnly = false,
        MemoryEnabled = false,
        MemoryPoints = 5,
        MemoryFOV = 100,
    }
}

--[[
    Legit Preset - Minimal, human-like aimbot with subtle ESP.
    Designed to look as natural as possible and avoid detection.
]]
Presets.Legit = {
    Version = "1.0.0",
    Menu = {
        Theme = "Dark",
        Accent = Color3.fromRGB(100, 200, 255),
        WatermarkEnabled = false,
    },
    ESP = {
        Enabled = true,
        BoxEnabled = true,
        BoxType = "Corner",
        BoxColor = Color3.fromRGB(200, 200, 200),
        BoxFilled = false,
        BoxThickness = 1,
        HealthBarEnabled = true,
        HealthBarPosition = "Left",
        HealthBarOutline = true,
        NameEnabled = true,
        NameColor = Color3.fromRGB(220, 220, 220),
        NameSize = 12,
        NameOutline = true,
        DistanceEnabled = false,
        WeaponEnabled = false,
        SnaplinesEnabled = false,
        TracerEnabled = false,
        HeadDotEnabled = false,
        SkeletonEnabled = false,
        ChamsEnabled = false,
        OOFArrowsEnabled = false,
        RadarEnabled = false,
        WorldEnabled = false,
    },
    Aimbot = {
        Enabled = true,
        Mode = "Legit",
        Toggle = false,
        VisibilityCheck = true,
        MaxDistance = 800,
        TargetPriority = "Crosshair",
        Hitbox = "Head",
        FOVEnabled = false,
        FOVSize = 80,
        DynamicFOV = false,
        Smoothness = 0.35,
        SmoothingX = 0.35,
        SmoothingY = 0.35,
        SmoothingStyle = "Exponential",
        HumanizationEnabled = true,
        JitterAmount = 0.3,
        JitterSpeed = 0.8,
        Randomization = 0.3,
        CurveEasing = true,
        ReactionDelay = 50,
        ShakeAmount = 0.5,
        PredictionEnabled = false,
        AutoWallEnabled = false,
        ResolverEnabled = false,
        MemoryEnabled = false,
    }
}

--[[
    Rage Preset - Maximum settings with silent aim.
    Aggressive configuration for HvH or when blatant
    cheating is acceptable.
]]
Presets.Rage = {
    Version = "1.0.0",
    Menu = {
        Theme = "Dark",
        Accent = Color3.fromRGB(255, 50, 50),
        WatermarkEnabled = true,
    },
    ESP = {
        Enabled = true,
        BoxEnabled = true,
        BoxType = "3D",
        BoxColor = Color3.fromRGB(255, 0, 0),
        BoxFilled = true,
        BoxFillColor = Color3.fromRGB(255, 0, 0),
        BoxFillTransparency = 0.7,
        BoxThickness = 1,
        HealthBarEnabled = true,
        HealthBarPosition = "Left",
        HealthBarOutline = true,
        NameEnabled = true,
        NameColor = Color3.fromRGB(255, 255, 255),
        NameSize = 14,
        NameOutline = true,
        DistanceEnabled = true,
        WeaponEnabled = true,
        SnaplinesEnabled = true,
        SnaplinesColor = Color3.fromRGB(255, 0, 0),
        TracerEnabled = true,
        TracerColor = Color3.fromRGB(255, 0, 0),
        TracerOrigin = "Bottom",
        HeadDotEnabled = true,
        HeadDotColor = Color3.fromRGB(255, 0, 0),
        HeadDotFilled = true,
        SkeletonEnabled = true,
        SkeletonColor = Color3.fromRGB(255, 255, 255),
        ChamsEnabled = true,
        ChamsColor = Color3.fromRGB(255, 0, 0),
        ChamsTransparency = 0.4,
        OOFArrowsEnabled = true,
        OOFArrowsColor = Color3.fromRGB(255, 0, 0),
        RadarEnabled = true,
        WorldEnabled = false,
    },
    Aimbot = {
        Enabled = true,
        Mode = "Silent",
        Toggle = true,
        VisibilityCheck = false,
        MaxDistance = 2000,
        TargetPriority = "Distance",
        Hitbox = "Closest",
        HitboxPriority = {"Head", "Torso", "Body"},
        FOVEnabled = true,
        FOVColor = Color3.fromRGB(255, 0, 0),
        FOVFilled = true,
        FOVFillColor = Color3.fromRGB(255, 0, 0),
        FOVFillTransparency = 0.85,
        FOVSize = 400,
        DynamicFOV = true,
        Smoothness = 0.02,
        SmoothingX = 0.02,
        SmoothingY = 0.02,
        SmoothingStyle = "Linear",
        HumanizationEnabled = false,
        PredictionEnabled = true,
        PredictionFactor = 1.2,
        PredictionMethod = "Velocity",
        AutoWallEnabled = true,
        AutoWallValue = 50,
        WallMaterialCheck = true,
        ResolverEnabled = true,
        ResolverMethod = "Advanced",
        MemoryEnabled = true,
        MemoryPoints = 10,
        MemoryFOV = 150,
    }
}

--[[
    Custom Preset - Placeholder for user-defined settings.
    Initially empty; populated when the user saves a custom preset.
]]
Presets.Custom = {
    Version = "1.0.0",
    Menu = {},
    ESP = {},
    Aimbot = {},
}

--[[
    Get a preset by name.
    Returns a deep copy so modifications don't affect the original.
    
    @param name string - Preset name ("Default", "Legit", "Rage", "Custom")
    @return table|nil - Deep copy of the preset, or nil if not found
]]
function Presets.Get(name: string): { [string]: any }?
    local preset = Presets[name]
    if not preset then
        return nil
    end
    
    -- Perform a deep copy to prevent mutation of the original preset
    local function deepCopy(t: { [string]: any }): { [string]: any }
        local copy = {}
        for k, v in pairs(t) do
            if type(v) == "table" then
                copy[k] = deepCopy(v)
            else
                copy[k] = v
            end
        end
        return copy
    end
    
    return deepCopy(preset)
end

--[[
    List all available preset names.
    
    @return { string } - Array of preset names
]]
function Presets.List(): { string }
    return {"Default", "Legit", "Rage", "Custom"}
end

--[[
    Register a new custom preset.
    
    @param name string - Preset name
    @param data table - Preset data
]]
function Presets.Register(name: string, data: { [string]: any })
    Presets[name] = data
end

return Presets
