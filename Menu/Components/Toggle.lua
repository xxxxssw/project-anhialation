--[[
    Anihilation Menu - Toggle Component
    Animated toggle switch with color transitions
]]

local TweenService = game:GetService("TweenService")
local Styles = require(script.Parent.Parent.Theme.Styles)
local Colors = require(script.Parent.Parent.Theme.Colors)

local Toggle = {}
Toggle.__index = Toggle

function Toggle.new(parent: GuiObject, config: { [string]: any })
    local self = setmetatable({}, Toggle)
    
    self.Theme = config.Theme or Colors.Get("Dark")
    self.Name = config.Name or "Toggle"
    self.Description = config.Description or ""
    self.Value = config.Default or false
    self.Callback = config.Callback or function() end
    self.Flag = config.Flag or ""
    
    self.Objects = {}
    self.Connections = {}
    
    self:Build(parent)
    self:SetValue(self.Value, true)
    
    return self
end

function Toggle:Build(parent: GuiObject)
    local theme = self.Theme
    
    self.Frame = Instance.new("Frame")
    self.Frame.Name = "Toggle_" .. self.Name
    self.Frame.Size = UDim2.new(1, 0, 0, self.Description ~= "" and 48 or 32)
    self.Frame.BackgroundTransparency = 1
    self.Frame.BorderSizePixel = 0
    self.Frame.Parent = parent
    
    -- Name label
    self.NameLabel = Instance.new("TextLabel")
    self.NameLabel.Name = "Name"
    self.NameLabel.Size = UDim2.new(1, -70, 0, 18)
    self.NameLabel.Position = UDim2.new(0, 0, 0, self.Description ~= "" and 4 or 7)
    self.NameLabel.BackgroundTransparency = 1
    self.NameLabel.Text = self.Name
    self.NameLabel.TextColor3 = theme.Foreground
    self.NameLabel.Font = theme.Font
    self.NameLabel.TextSize = Styles.FontSize.Normal
    self.NameLabel.TextXAlignment = Enum.TextXAlignment.Left
    self.NameLabel.Parent = self.Frame
    
    -- Description label
    if self.Description ~= "" then
        self.DescLabel = Instance.new("TextLabel")
        self.DescLabel.Name = "Description"
        self.DescLabel.Size = UDim2.new(1, -70, 0, 14)
        self.DescLabel.Position = UDim2.new(0, 0, 0, 24)
        self.DescLabel.BackgroundTransparency = 1
        self.DescLabel.Text = self.Description
        self.DescLabel.TextColor3 = theme.ForegroundMuted
        self.DescLabel.Font = theme.Font
        self.DescLabel.TextSize = Styles.FontSize.Small
        self.DescLabel.TextXAlignment = Enum.TextXAlignment.Left
        self.DescLabel.Parent = self.Frame
    end
    
    -- Toggle track (background)
    self.Track = Instance.new("Frame")
    self.Track.Name = "Track"
    self.Track.Size = UDim2.new(0, 44, 0, 22)
    self.Track.Position = UDim2.new(1, -50, 0, self.Description ~= "" and 13 or 5)
    self.Track.BackgroundColor3 = theme.BackgroundTertiary
    self.Track.BorderSizePixel = 0
    self.Track.Parent = self.Frame
    
    local trackCorner = Instance.new("UICorner")
    trackCorner.CornerRadius = UDim.new(1, 0)
    trackCorner.Parent = self.Track
    
    local trackStroke = Instance.new("UIStroke")
    trackStroke.Color = theme.Border
    trackStroke.Transparency = 0.5
    trackStroke.Thickness = 1
    trackStroke.Parent = self.Track
    
    -- Toggle knob (circle)
    self.Knob = Instance.new("Frame")
    self.Knob.Name = "Knob"
    self.Knob.Size = UDim2.new(0, 18, 0, 18)
    self.Knob.Position = UDim2.new(0, 2, 0.5, -9)
    self.Knob.BackgroundColor3 = Color3.new(1, 1, 1)
    self.Knob.BorderSizePixel = 0
    self.Knob.Parent = self.Track
    
    local knobCorner = Instance.new("UICorner")
    knobCorner.CornerRadius = UDim.new(1, 0)
    knobCorner.Parent = self.Knob
    
    local knobShadow = Instance.new("UIStroke")
    knobShadow.Color = Color3.new(0, 0, 0)
    knobShadow.Transparency = 0.8
    knobShadow.Thickness = 1
    knobShadow.Parent = self.Knob
    
    -- Click target (invisible button over entire component)
    self.ClickTarget = Instance.new("TextButton")
    self.ClickTarget.Name = "ClickTarget"
    self.ClickTarget.Size = UDim2.new(1, 0, 1, 0)
    self.ClickTarget.BackgroundTransparency = 1
    self.ClickTarget.Text = ""
    self.ClickTarget.Parent = self.Frame
    
    -- Events
    self.ClickTarget.MouseEnter:Connect(function()
        self:OnHover()
    end)
    
    self.ClickTarget.MouseLeave:Connect(function()
        self:OnLeave()
    end)
    
    self.ClickTarget.MouseButton1Click:Connect(function()
        self:SetValue(not self.Value)
    end)
end

function Toggle:OnHover()
    TweenService:Create(self.Track, Styles.TweenInfo("Fast"), {
        BackgroundTransparency = self.Value and 0 or Styles.Transparency.Light,
    }):Play()
end

function Toggle:OnLeave()
    TweenService:Create(self.Track, Styles.TweenInfo("Fast"), {
        BackgroundTransparency = 0,
    }):Play()
end

function Toggle:SetValue(value: boolean, instant: boolean?)
    self.Value = value
    local theme = self.Theme
    local info = instant and TweenInfo.new(0) or Styles.TweenInfo("Normal", "Smooth")
    
    if value then
        -- ON state: track fills with accent, knob slides right
        TweenService:Create(self.Track, info, {
            BackgroundColor3 = theme.Accent,
        }):Play()
        TweenService:Create(self.Track:FindFirstChildOfClass("UIStroke"), info, {
            Color = theme.AccentHover,
            Transparency = 0.3,
        }):Play()
        TweenService:Create(self.Knob, info, {
            Position = UDim2.new(0, 24, 0.5, -9),
            BackgroundColor3 = Color3.new(1, 1, 1),
        }):Play()
    else
        -- OFF state: track goes dark, knob slides left
        TweenService:Create(self.Track, info, {
            BackgroundColor3 = theme.BackgroundTertiary,
        }):Play()
        TweenService:Create(self.Track:FindFirstChildOfClass("UIStroke"), info, {
            Color = theme.Border,
            Transparency = 0.5,
        }):Play()
        TweenService:Create(self.Knob, info, {
            Position = UDim2.new(0, 2, 0.5, -9),
            BackgroundColor3 = Color3.fromRGB(200, 200, 200),
        }):Play()
    end
    
    self.Callback(value)
end

function Toggle:GetValue(): boolean
    return self.Value
end

function Toggle:Destroy()
    for _, conn in ipairs(self.Connections) do
        if conn then conn:Disconnect() end
    end
    self.Connections = {}
    
    if self.Frame then
        self.Frame:Destroy()
    end
end

return Toggle
