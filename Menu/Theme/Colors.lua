--[[
    Anihilation Menu - Theme Colors
    Premium color palettes: Dark, Light, Midnight, Custom
]]

local Types = require(script.Parent.Parent.Parent.Types)

local Colors = {}

-- Base palettes
Colors.Palettes = {
    Dark = {
        Name = "Dark",
        Background = Color3.fromRGB(15, 15, 20),
        BackgroundSecondary = Color3.fromRGB(25, 25, 30),
        BackgroundTertiary = Color3.fromRGB(35, 35, 42),
        Foreground = Color3.fromRGB(255, 255, 255),
        ForegroundMuted = Color3.fromRGB(150, 150, 160),
        Accent = Color3.fromRGB(0, 170, 255),
        AccentHover = Color3.fromRGB(0, 200, 255),
        Success = Color3.fromRGB(0, 255, 128),
        Warning = Color3.fromRGB(255, 170, 0),
        Error = Color3.fromRGB(255, 50, 50),
        Border = Color3.fromRGB(45, 45, 55),
        Shadow = Color3.fromRGB(0, 0, 0),
        GradientStart = Color3.fromRGB(0, 170, 255),
        GradientEnd = Color3.fromRGB(138, 43, 226),
        Font = Enum.Font.Gotham,
        FontBold = Enum.Font.GothamBold,
        FontSize = 14,
        CornerRadius = 6,
        Padding = 8,
        AnimationSpeed = 0.25,
    },
    
    Light = {
        Name = "Light",
        Background = Color3.fromRGB(245, 245, 250),
        BackgroundSecondary = Color3.fromRGB(235, 235, 240),
        BackgroundTertiary = Color3.fromRGB(225, 225, 230),
        Foreground = Color3.fromRGB(30, 30, 35),
        ForegroundMuted = Color3.fromRGB(120, 120, 130),
        Accent = Color3.fromRGB(0, 140, 230),
        AccentHover = Color3.fromRGB(0, 170, 255),
        Success = Color3.fromRGB(0, 200, 100),
        Warning = Color3.fromRGB(230, 150, 0),
        Error = Color3.fromRGB(220, 40, 40),
        Border = Color3.fromRGB(200, 200, 210),
        Shadow = Color3.fromRGB(180, 180, 190),
        GradientStart = Color3.fromRGB(0, 140, 230),
        GradientEnd = Color3.fromRGB(120, 30, 200),
        Font = Enum.Font.Gotham,
        FontBold = Enum.Font.GothamBold,
        FontSize = 14,
        CornerRadius = 6,
        Padding = 8,
        AnimationSpeed = 0.25,
    },
    
    Midnight = {
        Name = "Midnight",
        Background = Color3.fromRGB(10, 10, 18),
        BackgroundSecondary = Color3.fromRGB(18, 18, 28),
        BackgroundTertiary = Color3.fromRGB(28, 28, 40),
        Foreground = Color3.fromRGB(230, 230, 240),
        ForegroundMuted = Color3.fromRGB(130, 130, 150),
        Accent = Color3.fromRGB(138, 43, 226),
        AccentHover = Color3.fromRGB(160, 70, 255),
        Success = Color3.fromRGB(0, 230, 150),
        Warning = Color3.fromRGB(255, 160, 30),
        Error = Color3.fromRGB(255, 60, 60),
        Border = Color3.fromRGB(40, 40, 55),
        Shadow = Color3.fromRGB(5, 5, 10),
        GradientStart = Color3.fromRGB(138, 43, 226),
        GradientEnd = Color3.fromRGB(0, 170, 255),
        Font = Enum.Font.Gotham,
        FontBold = Enum.Font.GothamBold,
        FontSize = 14,
        CornerRadius = 6,
        Padding = 8,
        AnimationSpeed = 0.25,
    },
    
    Custom = {
        Name = "Custom",
        Background = Color3.fromRGB(15, 15, 20),
        BackgroundSecondary = Color3.fromRGB(25, 25, 30),
        BackgroundTertiary = Color3.fromRGB(35, 35, 42),
        Foreground = Color3.fromRGB(255, 255, 255),
        ForegroundMuted = Color3.fromRGB(150, 150, 160),
        Accent = Color3.fromRGB(0, 170, 255),
        AccentHover = Color3.fromRGB(0, 200, 255),
        Success = Color3.fromRGB(0, 255, 128),
        Warning = Color3.fromRGB(255, 170, 0),
        Error = Color3.fromRGB(255, 50, 50),
        Border = Color3.fromRGB(45, 45, 55),
        Shadow = Color3.fromRGB(0, 0, 0),
        GradientStart = Color3.fromRGB(0, 170, 255),
        GradientEnd = Color3.fromRGB(138, 43, 226),
        Font = Enum.Font.Gotham,
        FontBold = Enum.Font.GothamBold,
        FontSize = 14,
        CornerRadius = 6,
        Padding = 8,
        AnimationSpeed = 0.25,
    }
}

--[[
    Get a color palette by name
    @param name string: Palette name
    @return table: Color palette table
]]
function Colors.Get(name: string): { [string]: any }
    return Colors.Palettes[name] or Colors.Palettes.Dark
end

--[[
    Create a custom palette from a base with overrides
    @param baseName string: Base palette name
    @param overrides table: Table of override values
    @return table: New palette
]]
function Colors.Customize(baseName: string, overrides: { [string]: any }): { [string]: any }
    local base = Colors.Get(baseName)
    local custom = {}
    for k, v in pairs(base) do
        custom[k] = v
    end
    for k, v in pairs(overrides) do
        custom[k] = v
    end
    custom.Name = "Custom"
    return custom
end

--[[
    Set the accent color for a palette
    @param palette table: Palette to modify
    @param accent Color3: New accent color
]]
function Colors.SetAccent(palette: { [string]: any }, accent: Color3)
    palette.Accent = accent
    palette.AccentHover = Color3.fromHSV(
        Color3.toHSV(accent),
        math.min(select(2, Color3.toHSV(accent)) * 0.9, 1),
        math.min(select(3, Color3.toHSV(accent)) * 1.15, 1)
    )
    palette.GradientStart = accent
end

return Colors
