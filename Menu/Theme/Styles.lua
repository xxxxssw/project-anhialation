--[[
    Anihilation Menu - Theme Styles
    Style definitions: corner radius, padding, fonts, shadows, transparency values
]]

local Styles = {}

-- Corner radius values for different element sizes
Styles.CornerRadius = {
    Large = 10,      -- Main window, cards
    Medium = 8,      -- Buttons, sections
    Small = 6,       -- Inputs, toggles
    Tiny = 4,        -- Small badges, tags
}

-- Standard spacing values
Styles.Spacing = {
    None = 0,
    XSmall = 4,
    Small = 6,
    Medium = 8,
    Large = 12,
    XLarge = 16,
    XXLarge = 20,
    Huge = 24,
}

-- Font sizes
Styles.FontSize = {
    Tiny = 10,
    Small = 12,
    Normal = 14,
    Medium = 16,
    Large = 18,
    XLarge = 20,
    Huge = 24,
    Title = 28,
}

-- Transparency values for glassmorphism
Styles.Transparency = {
    Solid = 0,
    SemiOpaque = 0.05,
    Light = 0.1,
    Medium = 0.2,
    Heavy = 0.3,
    VeryHeavy = 0.5,
    Ghost = 0.7,
    Invisible = 1,
}

-- Shadow configurations
Styles.Shadow = {
    Soft = {
        Offset = UDim2.new(0, 0, 0, 4),
        Transparency = 0.85,
        Blur = 8,
    },
    Medium = {
        Offset = UDim2.new(0, 0, 0, 6),
        Transparency = 0.8,
        Blur = 12,
    },
    Hard = {
        Offset = UDim2.new(0, 0, 0, 8),
        Transparency = 0.75,
        Blur = 16,
    },
    Glow = {
        Offset = UDim2.new(0, 0, 0, 0),
        Transparency = 0.6,
        Blur = 20,
    },
}

-- Animation configurations
Styles.Animation = {
    Duration = {
        Instant = 0.1,
        Fast = 0.15,
        Normal = 0.25,
        Slow = 0.4,
        VerySlow = 0.6,
    },
    Easing = {
        Default = Enum.EasingStyle.Quad,
        Bounce = Enum.EasingStyle.Back,
        Smooth = Enum.EasingStyle.Cubic,
        Elastic = Enum.EasingStyle.Elastic,
    },
    Direction = {
        In = Enum.EasingDirection.In,
        Out = Enum.EasingDirection.Out,
        InOut = Enum.EasingDirection.InOut,
    },
}

-- Standard TweenInfo presets
function Styles.TweenInfo(speed: string?, easing: string?, direction: string?): TweenInfo
    local dur = Styles.Animation.Duration[speed or "Normal"]
    local ease = Styles.Animation.Easing[easing or "Default"]
    local dir = Styles.Animation.Direction[direction or "Out"]
    return TweenInfo.new(dur, ease, dir)
end

-- Z-index layers
Styles.ZIndex = {
    Background = 1,
    Content = 10,
    Overlay = 50,
    Dropdown = 100,
    Modal = 200,
    Tooltip = 300,
    Notification = 400,
    Watermark = 500,
}

-- Component size presets
Styles.Size = {
    Window = UDim2.new(0, 800, 0, 550),
    WindowMin = UDim2.new(0, 600, 0, 400),
    TabBarHeight = 48,
    SidebarWidth = 160,
    SectionHeaderHeight = 36,
    ComponentHeight = 34,
    ButtonHeight = 36,
    ToggleHeight = 28,
    SliderHeight = 40,
    DropdownHeight = 36,
    TextBoxHeight = 34,
    KeybindHeight = 34,
}

return Styles
