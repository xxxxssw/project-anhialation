--[[
    Anihilation Framework - Shared Types & Contracts
    
    This file defines all shared types, interfaces, and constants
    used across the framework. All modules should reference these
    for type safety and consistency.
]]

export type Vector2 = { X: number, Y: number }
export type Vector3 = { X: number, Y: number, Z: number }

-- Theme System
export type Theme = {
    Name: string,
    Background: Color3,
    BackgroundSecondary: Color3,
    BackgroundTertiary: Color3,
    Foreground: Color3,
    ForegroundMuted: Color3,
    Accent: Color3,
    AccentHover: Color3,
    Success: Color3,
    Warning: Color3,
    Error: Color3,
    Border: Color3,
    Shadow: Color3,
    GradientStart: Color3,
    GradientEnd: Color3,
    Font: Enum.Font,
    FontSize: number,
    CornerRadius: number,
    Padding: number,
    AnimationSpeed: number,
}

-- Menu Configuration
export type MenuConfig = {
    Title: string,
    Theme: string,
    Accent: Color3,
    Position: UDim2,
    Size: UDim2,
    Draggable: boolean,
    WatermarkEnabled: boolean,
    Keybind: Enum.KeyCode,
    AnimationsEnabled: boolean,
    BlurEnabled: boolean,
    SaveKey: string,
}

-- Component Configuration Base
export type ComponentConfig = {
    Name: string,
    Description: string,
    Default: any,
    Callback: (value: any) -> (),
    Flag: string,
}

-- ESP Configuration
export type ESPConfig = {
    Enabled: boolean,
    TeamCheck: boolean,
    EnemyOnly: boolean,
    MaxDistance: number,
    
    -- Box ESP
    BoxEnabled: boolean,
    BoxType: "2D" | "3D" | "Corner",
    BoxColor: Color3,
    BoxFilled: boolean,
    BoxFillColor: Color3,
    BoxFillTransparency: number,
    BoxThickness: number,
    BoxTransparency: number,
    
    -- Health Bar
    HealthBarEnabled: boolean,
    HealthBarPosition: "Left" | "Right" | "Bottom" | "Top",
    HealthBarColor: Color3,
    HealthBarWidth: number,
    HealthBarOutline: boolean,
    
    -- Name ESP
    NameEnabled: boolean,
    NameColor: Color3,
    NameFont: number,
    NameSize: number,
    NameOutline: boolean,
    NameOutlineColor: Color3,
    
    -- Distance ESP
    DistanceEnabled: boolean,
    DistanceColor: Color3,
    DistanceFont: number,
    DistanceSize: number,
    
    -- Weapon ESP
    WeaponEnabled: boolean,
    WeaponColor: Color3,
    WeaponFont: number,
    WeaponSize: number,
    
    -- Snaplines
    SnaplinesEnabled: boolean,
    SnaplinesColor: Color3,
    SnaplinesThickness: number,
    SnaplinesTransparency: number,
    SnaplinesOrigin: "Center" | "Bottom" | "Mouse",
    
    -- Tracers
    TracerEnabled: boolean,
    TracerColor: Color3,
    TracerThickness: number,
    TracerTransparency: number,
    TracerOrigin: "Bottom" | "Center" | "Mouse",
    
    -- Head Dot
    HeadDotEnabled: boolean,
    HeadDotColor: Color3,
    HeadDotFilled: boolean,
    HeadDotRadius: number,
    HeadDotThickness: number,
    
    -- Skeleton
    SkeletonEnabled: boolean,
    SkeletonColor: Color3,
    SkeletonThickness: number,
    SkeletonTransparency: number,
    
    -- Chams
    ChamsEnabled: boolean,
    ChamsColor: Color3,
    ChamsTransparency: number,
    ChamsOutlineColor: Color3,
    ChamsOutlineTransparency: number,
    
    -- OOF Arrows
    OOFArrowsEnabled: boolean,
    OOFArrowsColor: Color3,
    OOFArrowsSize: number,
    OOFArrowsRadius: number,
    
    -- Radar
    RadarEnabled: boolean,
    RadarPosition: UDim2,
    RadarSize: number,
    RadarRange: number,
    RadarBackgroundColor: Color3,
    RadarBorderColor: Color3,
    RadarEnemyColor: Color3,
    RadarTeamColor: Color3,
    
    -- World ESP
    WorldEnabled: boolean,
    WorldItems: { [string]: boolean },
    WorldItemColor: Color3,
}

-- Aimbot Configuration
export type AimbotConfig = {
    Enabled: boolean,
    Mode: "Legit" | "Silent" | "Triggerbot" | "FOV",
    Keybind: Enum.KeyCode,
    Toggle: boolean,
    
    -- Targeting
    TeamCheck: boolean,
    EnemyOnly: boolean,
    VisibilityCheck: boolean,
    MaxDistance: number,
    TargetPriority: "Crosshair" | "Distance" | "Health" | "Threat",
    Hitbox: "Head" | "Torso" | "Body" | "Random" | "Closest",
    HitboxPriority: { string },
    
    -- FOV
    FOVEnabled: boolean,
    FOVColor: Color3,
    FOVFilled: boolean,
    FOVFillColor: Color3,
    FOVFillTransparency: number,
    FOVThickness: number,
    FOVSize: number,
    FOVTransparency: number,
    DynamicFOV: boolean,
    
    -- Smoothing
    Smoothness: number,
    SmoothingX: number,
    SmoothingY: number,
    SmoothingStyle: "Linear" | "Exponential" | "Elastic",
    
    -- Humanization
    HumanizationEnabled: boolean,
    JitterAmount: number,
    JitterSpeed: number,
    Randomization: number,
    CurveEasing: boolean,
    ReactionDelay: number,
    ShakeAmount: number,
    
    -- Prediction
    PredictionEnabled: boolean,
    PredictionFactor: number,
    PredictionMethod: "Velocity" | "Acceleration" | "Custom",
    
    -- AutoWall
    AutoWallEnabled: boolean,
    AutoWallValue: number,
    WallMaterialCheck: boolean,
    
    -- Resolver
    ResolverEnabled: boolean,
    ResolverMethod: "Standard" | "Advanced" | "Custom",
    
    -- Triggerbot
    TriggerDelay: number,
    TriggerBurst: number,
    TriggerHeadOnly: boolean,
    
    -- Memory
    MemoryEnabled: boolean,
    MemoryPoints: number,
    MemoryFOV: number,
}

-- Player Data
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
}

-- Notification Types
export type NotificationType = "Info" | "Success" | "Warning" | "Error"

export type NotificationConfig = {
    Title: string,
    Message: string,
    Type: NotificationType,
    Duration: number,
    Icon: string,
}

-- Event System
export type Event = {
    Connect: (self: Event, callback: (...any) -> ()) -> ({ Disconnect: () -> () }),
    Fire: (self: Event, ...any) -> (),
    DisconnectAll: (self: Event) -> (),
}

-- Drawing Object Wrapper
export type DrawingObject = {
    Visible: boolean,
    Color: Color3,
    Transparency: number,
    Thickness: number,
    Position: Vector2,
    Size: Vector2,
    Text: string,
    Font: number,
    Remove: (self: DrawingObject) -> (),
}

-- Constants
local Constants = {
    VERSION = "1.0.0",
    
    -- Drawing Font IDs
    Fonts = {
        UI = 0,
        System = 1,
        Plex = 2,
        Monospace = 3,
    },
    
    -- Animation Durations
    Animations = {
        Fast = 0.15,
        Normal = 0.25,
        Slow = 0.4,
        VerySlow = 0.6,
    },
    
    -- Default Colors
    Colors = {
        Primary = Color3.fromRGB(0, 170, 255),
        Secondary = Color3.fromRGB(138, 43, 226),
        Success = Color3.fromRGB(0, 255, 128),
        Warning = Color3.fromRGB(255, 170, 0),
        Error = Color3.fromRGB(255, 50, 50),
        Background = Color3.fromRGB(15, 15, 20),
        Surface = Color3.fromRGB(25, 25, 30),
        SurfaceLight = Color3.fromRGB(35, 35, 42),
        Text = Color3.fromRGB(255, 255, 255),
        TextMuted = Color3.fromRGB(150, 150, 160),
    },
    
    -- Skeleton Bone Connections
    SkeletonBones = {
        {"Head", "UpperTorso"},
        {"UpperTorso", "LowerTorso"},
        {"UpperTorso", "LeftUpperArm"},
        {"LeftUpperArm", "LeftLowerArm"},
        {"LeftLowerArm", "LeftHand"},
        {"UpperTorso", "RightUpperArm"},
        {"RightUpperArm", "RightLowerArm"},
        {"RightLowerArm", "RightHand"},
        {"LowerTorso", "LeftUpperLeg"},
        {"LeftUpperLeg", "LeftLowerLeg"},
        {"LeftLowerLeg", "LeftFoot"},
        {"LowerTorso", "RightUpperLeg"},
        {"RightUpperLeg", "RightLowerLeg"},
        {"RightLowerLeg", "RightFoot"},
    },
    
    -- R15 Body Parts
    R15Parts = {
        "Head",
        "UpperTorso", "LowerTorso",
        "LeftUpperArm", "LeftLowerArm", "LeftHand",
        "RightUpperArm", "RightLowerArm", "RightHand",
        "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
        "RightUpperLeg", "RightLowerLeg", "RightFoot",
    },
    
    -- R6 Body Parts
    R6Parts = {
        "Head", "Torso",
        "Left Arm", "Right Arm",
        "Left Leg", "Right Leg",
    },
}

return Constants
