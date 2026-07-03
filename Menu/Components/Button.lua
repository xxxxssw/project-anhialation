--[[
    Anihilation Menu - Button Component
    Premium button with hover/toggle states
]]

local TweenService = game:GetService("TweenService")
local Styles = require(script.Parent.Parent.Theme.Styles)
local Colors = require(script.Parent.Parent.Theme.Colors)

local Button = {}
Button.__index = Button

function Button.new(parent: GuiObject, config: { [string]: any })
    local self = setmetatable({}, Button)
    
    self.Theme = config.Theme or Colors.Get("Dark")
    self.Text = config.Text or "Button"
    self.Callback = config.Callback or function() end
    self.Toggle = config.Toggle or false
    self.Toggled = config.Default or false
    self.Width = config.Width or UDim.new(1, 0)
    self.Height = config.Height or UDim.new(0, Styles.Size.ButtonHeight)
    
    self.Objects = {}
    self.Connections = {}
    
    self:Build(parent)
    
    return self
end

function Button:Build(parent: GuiObject)
    local theme = self.Theme
    
    self.Frame = Instance.new("Frame")
    self.Frame.Name = "Button"
    self.Frame.Size = UDim2.new(self.Width.Scale, self.Width.Offset, self.Height.Scale, self.Height.Offset)
    self.Frame.BackgroundColor3 = theme.BackgroundTertiary
    self.Frame.BackgroundTransparency = Styles.Transparency.Light
    self.Frame.BorderSizePixel = 0
    self.Frame.Parent = parent
    
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, Styles.CornerRadius.Small)
    corner.Parent = self.Frame
    
    local stroke = Instance.new("UIStroke")
    stroke.Color = theme.Border
    stroke.Transparency = 0.6
    stroke.Thickness = 1
    stroke.Parent = self.Frame
    
    -- Hover glow frame (behind)
    self.GlowFrame = Instance.new("Frame")
    self.GlowFrame.Name = "Glow"
    self.GlowFrame.Size = UDim2.new(1, 4, 1, 4)
    self.GlowFrame.Position = UDim2.new(0, -2, 0, -2)
    self.GlowFrame.BackgroundColor3 = theme.Accent
    self.GlowFrame.BackgroundTransparency = 1
    self.GlowFrame.BorderSizePixel = 0
    self.GlowFrame.ZIndex = self.Frame.ZIndex - 1
    self.GlowFrame.Parent = self.Frame
    
    local glowCorner = Instance.new("UICorner")
    glowCorner.CornerRadius = UDim.new(0, Styles.CornerRadius.Small + 2)
    glowCorner.Parent = self.GlowFrame
    
    -- Button text
    self.Label = Instance.new("TextButton")
    self.Label.Name = "Label"
    self.Label.Size = UDim2.new(1, 0, 1, 0)
    self.Label.BackgroundTransparency = 1
    self.Label.Text = self.Text
    self.Label.TextColor3 = theme.Foreground
    self.Label.Font = theme.FontBold
    self.Label.TextSize = Styles.FontSize.Normal
    self.Label.Parent = self.Frame
    
    -- Subtle gradient overlay
    local gradient = Instance.new("UIGradient")
    gradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
        ColorSequenceKeypoint.new(1, Color3.new(0.9, 0.9, 0.9)),
    })
    gradient.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.95),
        NumberSequenceKeypoint.new(1, 1),
    })
    gradient.Rotation = -90
    gradient.Parent = self.Frame
    
    table.insert(self.Objects, self.Frame)
    
    -- Events
    self.Label.MouseEnter:Connect(function()
        self:OnHover()
    end)
    
    self.Label.MouseLeave:Connect(function()
        self:OnLeave()
    end)
    
    self.Label.MouseButton1Down:Connect(function()
        self:OnPress()
    end)
    
    self.Label.MouseButton1Up:Connect(function()
        self:OnRelease()
    end)
    
    self.Label.MouseButton1Click:Connect(function()
        self:OnClick()
    end)
    
    -- Set initial toggle state
    if self.Toggle then
        self:SetToggled(self.Toggled)
    end
end

function Button:OnHover()
    local theme = self.Theme
    TweenService:Create(self.Frame, Styles.TweenInfo("Fast"), {
        BackgroundColor3 = theme.BackgroundTertiary,
        BackgroundTransparency = 0,
    }):Play()
    TweenService:Create(self.GlowFrame, Styles.TweenInfo("Fast"), {
        BackgroundTransparency = 0.85,
    }):Play()
    TweenService:Create(self.Frame:FindFirstChildOfClass("UIStroke"), Styles.TweenInfo("Fast"), {
        Color = theme.Accent,
        Transparency = 0.4,
    }):Play()
end

function Button:OnLeave()
    local theme = self.Theme
    TweenService:Create(self.Frame, Styles.TweenInfo("Fast"), {
        BackgroundColor3 = theme.BackgroundTertiary,
        BackgroundTransparency = Styles.Transparency.Light,
    }):Play()
    TweenService:Create(self.GlowFrame, Styles.TweenInfo("Fast"), {
        BackgroundTransparency = 1,
    }):Play()
    
    local strokeColor = self.Toggle and self.Toggled and theme.Accent or theme.Border
    local strokeTrans = self.Toggle and self.Toggled and 0.3 or 0.6
    TweenService:Create(self.Frame:FindFirstChildOfClass("UIStroke"), Styles.TweenInfo("Fast"), {
        Color = strokeColor,
        Transparency = strokeTrans,
    }):Play()
end

function Button:OnPress()
    TweenService:Create(self.Frame, Styles.TweenInfo("Instant"), {
        Size = UDim2.new(self.Width.Scale, self.Width.Offset, 0, self.Height.Offset - 2),
    }):Play()
end

function Button:OnRelease()
    TweenService:Create(self.Frame, Styles.TweenInfo("Fast", "Bounce"), {
        Size = UDim2.new(self.Width.Scale, self.Width.Offset, 0, self.Height.Offset),
    }):Play()
end

function Button:OnClick()
    if self.Toggle then
        self.Toggled = not self.Toggled
        self:SetToggled(self.Toggled)
    end
    self.Callback(self.Toggled)
end

function Button:SetToggled(state: boolean)
    self.Toggled = state
    local theme = self.Theme
    
    if state then
        TweenService:Create(self.Frame, Styles.TweenInfo("Normal"), {
            BackgroundColor3 = theme.Accent,
            BackgroundTransparency = 0.3,
        }):Play()
        TweenService:Create(self.Label, Styles.TweenInfo("Normal"), {
            TextColor3 = Color3.new(1, 1, 1),
        }):Play()
        TweenService:Create(self.Frame:FindFirstChildOfClass("UIStroke"), Styles.TweenInfo("Normal"), {
            Color = theme.AccentHover,
            Transparency = 0.2,
        }):Play()
    else
        TweenService:Create(self.Frame, Styles.TweenInfo("Normal"), {
            BackgroundColor3 = theme.BackgroundTertiary,
            BackgroundTransparency = Styles.Transparency.Light,
        }):Play()
        TweenService:Create(self.Label, Styles.TweenInfo("Normal"), {
            TextColor3 = theme.Foreground,
        }):Play()
        TweenService:Create(self.Frame:FindFirstChildOfClass("UIStroke"), Styles.TweenInfo("Normal"), {
            Color = theme.Border,
            Transparency = 0.6,
        }):Play()
    end
end

function Button:SetText(text: string)
    self.Text = text
    self.Label.Text = text
end

function Button:Destroy()
    for _, conn in ipairs(self.Connections) do
        if conn then conn:Disconnect() end
    end
    self.Connections = {}
    
    if self.Frame then
        self.Frame:Destroy()
    end
end

return Button
