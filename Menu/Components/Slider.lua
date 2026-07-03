--[[
    Anihilation Menu - Slider Component
    Smooth slider with value display and tooltip
]]

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Styles = require(script.Parent.Parent.Theme.Styles)
local Colors = require(script.Parent.Parent.Theme.Colors)

local Slider = {}
Slider.__index = Slider

function Slider.new(parent: GuiObject, config: { [string]: any })
    local self = setmetatable({}, Slider)
    
    self.Theme = config.Theme or Colors.Get("Dark")
    self.Name = config.Name or "Slider"
    self.Min = config.Min or 0
    self.Max = config.Max or 100
    self.Default = config.Default or self.Min
    self.Value = self.Default
    self.Decimals = config.Decimals or 0
    self.Suffix = config.Suffix or ""
    self.Callback = config.Callback or function() end
    self.Flag = config.Flag or ""
    
    self.Dragging = false
    self.Objects = {}
    self.Connections = {}
    
    self:Build(parent)
    self:SetValue(self.Default, true)
    
    return self
end

function Slider:Build(parent: GuiObject)
    local theme = self.Theme
    
    self.Frame = Instance.new("Frame")
    self.Frame.Name = "Slider_" .. self.Name
    self.Frame.Size = UDim2.new(1, 0, 0, 50)
    self.Frame.BackgroundTransparency = 1
    self.Frame.BorderSizePixel = 0
    self.Frame.Parent = parent
    
    -- Name label (left)
    self.NameLabel = Instance.new("TextLabel")
    self.NameLabel.Name = "Name"
    self.NameLabel.Size = UDim2.new(0.6, 0, 0, 18)
    self.NameLabel.Position = UDim2.new(0, 0, 0, 2)
    self.NameLabel.BackgroundTransparency = 1
    self.NameLabel.Text = self.Name
    self.NameLabel.TextColor3 = theme.Foreground
    self.NameLabel.Font = theme.Font
    self.NameLabel.TextSize = Styles.FontSize.Normal
    self.NameLabel.TextXAlignment = Enum.TextXAlignment.Left
    self.NameLabel.Parent = self.Frame
    
    -- Value label (right)
    self.ValueLabel = Instance.new("TextLabel")
    self.ValueLabel.Name = "Value"
    self.ValueLabel.Size = UDim2.new(0.4, 0, 0, 18)
    self.ValueLabel.Position = UDim2.new(0.6, 0, 0, 2)
    self.ValueLabel.BackgroundTransparency = 1
    self.ValueLabel.Text = self:FormatValue(self.Value)
    self.ValueLabel.TextColor3 = theme.Accent
    self.ValueLabel.Font = theme.FontBold
    self.ValueLabel.TextSize = Styles.FontSize.Normal
    self.ValueLabel.TextXAlignment = Enum.TextXAlignment.Right
    self.ValueLabel.Parent = self.Frame
    
    -- Track background
    self.Track = Instance.new("Frame")
    self.Track.Name = "Track"
    self.Track.Size = UDim2.new(1, 0, 0, 6)
    self.Track.Position = UDim2.new(0, 0, 0, 30)
    self.Track.BackgroundColor3 = theme.BackgroundTertiary
    self.Track.BorderSizePixel = 0
    self.Track.Parent = self.Frame
    
    local trackCorner = Instance.new("UICorner")
    trackCorner.CornerRadius = UDim.new(1, 0)
    trackCorner.Parent = self.Track
    
    -- Fill bar
    self.Fill = Instance.new("Frame")
    self.Fill.Name = "Fill"
    self.Fill.Size = UDim2.new(0, 0, 1, 0)
    self.Fill.Position = UDim2.new(0, 0, 0, 0)
    self.Fill.BackgroundColor3 = theme.Accent
    self.Fill.BorderSizePixel = 0
    self.Fill.Parent = self.Track
    
    local fillCorner = Instance.new("UICorner")
    fillCorner.CornerRadius = UDim.new(1, 0)
    fillCorner.Parent = self.Fill
    
    -- Fill gradient
    local fillGradient = Instance.new("UIGradient")
    fillGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, theme.Accent),
        ColorSequenceKeypoint.new(1, theme.AccentHover),
    })
    fillGradient.Parent = self.Fill
    
    -- Handle (knob)
    self.Handle = Instance.new("Frame")
    self.Handle.Name = "Handle"
    self.Handle.Size = UDim2.new(0, 14, 0, 14)
    self.Handle.Position = UDim2.new(0, -7, 0.5, -7)
    self.Handle.BackgroundColor3 = Color3.new(1, 1, 1)
    self.Handle.BorderSizePixel = 0
    self.Handle.ZIndex = 5
    self.Handle.Parent = self.Fill
    
    local handleCorner = Instance.new("UICorner")
    handleCorner.CornerRadius = UDim.new(1, 0)
    handleCorner.Parent = self.Handle
    
    local handleStroke = Instance.new("UIStroke")
    handleStroke.Color = theme.Accent
    handleStroke.Thickness = 2
    handleStroke.Parent = self.Handle
    
    -- Glow behind handle
    self.HandleGlow = Instance.new("Frame")
    self.HandleGlow.Name = "Glow"
    self.HandleGlow.Size = UDim2.new(0, 28, 0, 28)
    self.HandleGlow.Position = UDim2.new(0.5, -14, 0.5, -14)
    self.HandleGlow.BackgroundColor3 = theme.Accent
    self.HandleGlow.BackgroundTransparency = 1
    self.HandleGlow.BorderSizePixel = 0
    self.HandleGlow.ZIndex = 4
    self.HandleGlow.Parent = self.Handle
    
    local glowCorner = Instance.new("UICorner")
    glowCorner.CornerRadius = UDim.new(1, 0)
    glowCorner.Parent = self.HandleGlow
    
    -- Invisible click area for easier grabbing
    self.ClickArea = Instance.new("TextButton")
    self.ClickArea.Name = "ClickArea"
    self.ClickArea.Size = UDim2.new(1, 0, 0, 24)
    self.ClickArea.Position = UDim2.new(0, 0, 0, 22)
    self.ClickArea.BackgroundTransparency = 1
    self.ClickArea.Text = ""
    self.ClickArea.Parent = self.Frame
    
    -- Min/Max labels
    self.MinLabel = Instance.new("TextLabel")
    self.MinLabel.Name = "Min"
    self.MinLabel.Size = UDim2.new(0, 30, 0, 12)
    self.MinLabel.Position = UDim2.new(0, 0, 0, 38)
    self.MinLabel.BackgroundTransparency = 1
    self.MinLabel.Text = tostring(self.Min)
    self.MinLabel.TextColor3 = theme.ForegroundMuted
    self.MinLabel.Font = theme.Font
    self.MinLabel.TextSize = Styles.FontSize.Tiny
    self.MinLabel.TextXAlignment = Enum.TextXAlignment.Left
    self.MinLabel.Parent = self.Frame
    
    self.MaxLabel = Instance.new("TextLabel")
    self.MaxLabel.Name = "Max"
    self.MaxLabel.Size = UDim2.new(0, 30, 0, 12)
    self.MaxLabel.Position = UDim2.new(1, -30, 0, 38)
    self.MaxLabel.BackgroundTransparency = 1
    self.MaxLabel.Text = tostring(self.Max)
    self.MaxLabel.TextColor3 = theme.ForegroundMuted
    self.MaxLabel.Font = theme.Font
    self.MaxLabel.TextSize = Styles.FontSize.Tiny
    self.MaxLabel.TextXAlignment = Enum.TextXAlignment.Right
    self.MaxLabel.Parent = self.Frame
    
    -- Event connections
    self.ClickArea.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            self.Dragging = true
            self:UpdateFromPosition(input.Position.X)
        end
    end)
    
    local inputChanged = UserInputService.InputChanged:Connect(function(input)
        if self.Dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            self:UpdateFromPosition(input.Position.X)
        end
    end)
    table.insert(self.Connections, inputChanged)
    
    local inputEnded = UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            self.Dragging = false
        end
    end)
    table.insert(self.Connections, inputEnded)
    
    -- Hover glow on handle
    self.ClickArea.MouseEnter:Connect(function()
        TweenService:Create(self.HandleGlow, Styles.TweenInfo("Fast"), {
            BackgroundTransparency = 0.85,
        }):Play()
    end)
    
    self.ClickArea.MouseLeave:Connect(function()
        TweenService:Create(self.HandleGlow, Styles.TweenInfo("Fast"), {
            BackgroundTransparency = 1,
        }):Play()
    end)
end

function Slider:UpdateFromPosition(screenX: number)
    local trackPos = self.Track.AbsolutePosition.X
    local trackWidth = self.Track.AbsoluteSize.X
    local relativeX = math.clamp((screenX - trackPos) / trackWidth, 0, 1)
    
    local rawValue = self.Min + (self.Max - self.Min) * relativeX
    local value = self:Round(rawValue)
    
    self:SetValue(value)
end

function Slider:Round(value: number): number
    local mult = 10 ^ self.Decimals
    return math.floor(value * mult + 0.5) / mult
end

function Slider:FormatValue(value: number): string
    if self.Decimals > 0 then
        return string.format("%." .. self.Decimals .. "f", value) .. self.Suffix
    end
    return tostring(math.floor(value)) .. self.Suffix
end

function Slider:SetValue(value: number, instant: boolean?)
    value = math.clamp(self:Round(value), self.Min, self.Max)
    self.Value = value
    
    local ratio = (value - self.Min) / (self.Max - self.Min)
    
    self.ValueLabel.Text = self:FormatValue(value)
    
    if instant then
        self.Fill.Size = UDim2.new(ratio, 0, 1, 0)
    else
        TweenService:Create(self.Fill, Styles.TweenInfo("Fast"), {
            Size = UDim2.new(ratio, 0, 1, 0),
        }):Play()
    end
    
    self.Callback(value)
end

function Slider:GetValue(): number
    return self.Value
end

function Slider:Destroy()
    for _, conn in ipairs(self.Connections) do
        if conn then conn:Disconnect() end
    end
    self.Connections = {}
    
    if self.Frame then
        self.Frame:Destroy()
    end
end

return Slider
