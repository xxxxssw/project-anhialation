--[[
    Anihilation Menu - TextBox Component
    Styled text input with validation
]]

local TweenService = game:GetService("TweenService")
local Styles = require(script.Parent.Parent.Theme.Styles)
local Colors = require(script.Parent.Parent.Theme.Colors)

local TextBox = {}
TextBox.__index = TextBox

function TextBox.new(parent: GuiObject, config: { [string]: any })
    local self = setmetatable({}, TextBox)
    
    self.Theme = config.Theme or Colors.Get("Dark")
    self.Name = config.Name or "TextBox"
    self.Placeholder = config.Placeholder or ""
    self.Default = config.Default or ""
    self.Validation = config.Validation or nil -- function(text) -> boolean, errorMessage
    self.Callback = config.Callback or function() end
    self.Flag = config.Flag or ""
    
    self.Objects = {}
    self.Connections = {}
    
    self:Build(parent)
    self:SetText(self.Default, true)
    
    return self
end

function TextBox:Build(parent: GuiObject)
    local theme = self.Theme
    
    self.Frame = Instance.new("Frame")
    self.Frame.Name = "TextBox_" .. self.Name
    self.Frame.Size = UDim2.new(1, 0, 0, 56)
    self.Frame.BackgroundTransparency = 1
    self.Frame.BorderSizePixel = 0
    self.Frame.Parent = parent
    
    -- Name label
    self.NameLabel = Instance.new("TextLabel")
    self.NameLabel.Name = "Name"
    self.NameLabel.Size = UDim2.new(1, 0, 0, 18)
    self.NameLabel.Position = UDim2.new(0, 0, 0, 0)
    self.NameLabel.BackgroundTransparency = 1
    self.NameLabel.Text = self.Name
    self.NameLabel.TextColor3 = theme.Foreground
    self.NameLabel.Font = theme.Font
    self.NameLabel.TextSize = Styles.FontSize.Normal
    self.NameLabel.TextXAlignment = Enum.TextXAlignment.Left
    self.NameLabel.Parent = self.Frame
    
    -- Input container
    self.InputFrame = Instance.new("Frame")
    self.InputFrame.Name = "Input"
    self.InputFrame.Size = UDim2.new(1, 0, 0, 32)
    self.InputFrame.Position = UDim2.new(0, 0, 0, 22)
    self.InputFrame.BackgroundColor3 = theme.BackgroundTertiary
    self.InputFrame.BackgroundTransparency = Styles.Transparency.Light
    self.InputFrame.BorderSizePixel = 0
    self.InputFrame.Parent = self.Frame
    
    local inputCorner = Instance.new("UICorner")
    inputCorner.CornerRadius = UDim.new(0, Styles.CornerRadius.Small)
    inputCorner.Parent = self.InputFrame
    
    self.InputStroke = Instance.new("UIStroke")
    self.InputStroke.Color = theme.Border
    self.InputStroke.Transparency = 0.6
    self.InputStroke.Thickness = 1
    self.InputStroke.Parent = self.InputFrame
    
    -- TextBox
    self.TextInput = Instance.new("TextBox")
    self.TextInput.Name = "TextInput"
    self.TextInput.Size = UDim2.new(1, -16, 1, 0)
    self.TextInput.Position = UDim2.new(0, 8, 0, 0)
    self.TextInput.BackgroundTransparency = 1
    self.TextInput.Text = ""
    self.TextInput.PlaceholderText = self.Placeholder
    self.TextInput.TextColor3 = theme.Foreground
    self.TextInput.PlaceholderColor3 = theme.ForegroundMuted
    self.TextInput.Font = theme.Font
    self.TextInput.TextSize = Styles.FontSize.Normal
    self.TextInput.TextXAlignment = Enum.TextXAlignment.Left
    self.TextInput.ClearTextOnFocus = false
    self.TextInput.Parent = self.InputFrame
    
    -- Validation indicator
    self.ValidIndicator = Instance.new("Frame")
    self.ValidIndicator.Name = "Indicator"
    self.ValidIndicator.Size = UDim2.new(0, 3, 0, 16)
    self.ValidIndicator.Position = UDim2.new(0, 0, 0.5, -8)
    self.ValidIndicator.BackgroundColor3 = theme.Accent
    self.ValidIndicator.BorderSizePixel = 0
    self.ValidIndicator.Visible = false
    self.ValidIndicator.Parent = self.InputFrame
    
    local indCorner = Instance.new("UICorner")
    indCorner.CornerRadius = UDim.new(0, 1)
    indCorner.Parent = self.ValidIndicator
    
    -- Error tooltip
    self.ErrorLabel = Instance.new("TextLabel")
    self.ErrorLabel.Name = "Error"
    self.ErrorLabel.Size = UDim2.new(1, 0, 0, 14)
    self.ErrorLabel.Position = UDim2.new(0, 0, 0, 56)
    self.ErrorLabel.BackgroundTransparency = 1
    self.ErrorLabel.Text = ""
    self.ErrorLabel.TextColor3 = theme.Error
    self.ErrorLabel.Font = theme.Font
    self.ErrorLabel.TextSize = Styles.FontSize.Tiny
    self.ErrorLabel.TextXAlignment = Enum.TextXAlignment.Left
    self.ErrorLabel.Visible = false
    self.ErrorLabel.Parent = self.Frame
    
    -- Events
    self.TextInput.Focused:Connect(function()
        self:OnFocus()
    end)
    
    self.TextInput.FocusLost:Connect(function()
        self:OnFocusLost()
    end)
    
    self.TextInput:GetPropertyChangedSignal("Text"):Connect(function()
        self:OnTextChanged()
    end)
    
    self.InputFrame.MouseEnter:Connect(function()
        if not self.TextInput:IsFocused() then
            TweenService:Create(self.InputFrame, Styles.TweenInfo("Fast"), {
                BackgroundTransparency = 0,
            }):Play()
        end
    end)
    
    self.InputFrame.MouseLeave:Connect(function()
        if not self.TextInput:IsFocused() then
            TweenService:Create(self.InputFrame, Styles.TweenInfo("Fast"), {
                BackgroundTransparency = Styles.Transparency.Light,
            }):Play()
        end
    end)
end

function TextBox:OnFocus()
    local theme = self.Theme
    TweenService:Create(self.InputFrame, Styles.TweenInfo("Fast"), {
        BackgroundTransparency = 0,
    }):Play()
    TweenService:Create(self.InputStroke, Styles.TweenInfo("Fast"), {
        Color = theme.Accent,
        Transparency = 0.3,
    }):Play()
    self.ValidIndicator.Visible = true
    self.ValidIndicator.BackgroundColor3 = theme.Accent
end

function TextBox:OnFocusLost()
    local theme = self.Theme
    TweenService:Create(self.InputFrame, Styles.TweenInfo("Fast"), {
        BackgroundTransparency = Styles.Transparency.Light,
    }):Play()
    TweenService:Create(self.InputStroke, Styles.TweenInfo("Fast"), {
        Color = theme.Border,
        Transparency = 0.6,
    }):Play()
    self.ValidIndicator.Visible = false
    self.ErrorLabel.Visible = false
    self.Frame.Size = UDim2.new(1, 0, 0, 56)
    
    -- Validate on focus lost
    if self.Validation then
        local valid, err = self.Validation(self.TextInput.Text)
        if not valid then
            self:ShowError(err or "Invalid input")
        else
            self.Callback(self.TextInput.Text)
        end
    else
        self.Callback(self.TextInput.Text)
    end
end

function TextBox:OnTextChanged()
    self.ErrorLabel.Visible = false
    self.Frame.Size = UDim2.new(1, 0, 0, 56)
    
    if self.Validation then
        local valid = self.Validation(self.TextInput.Text)
        self.ValidIndicator.BackgroundColor3 = valid and self.Theme.Accent or self.Theme.Error
    end
end

function TextBox:ShowError(message: string)
    self.ErrorLabel.Text = message
    self.ErrorLabel.Visible = true
    self.Frame.Size = UDim2.new(1, 0, 0, 72)
    
    TweenService:Create(self.InputStroke, Styles.TweenInfo("Fast"), {
        Color = self.Theme.Error,
        Transparency = 0.3,
    }):Play()
end

function TextBox:SetText(text: string, silent: boolean?)
    self.TextInput.Text = text
    if not silent then
        self.Callback(text)
    end
end

function TextBox:GetText(): string
    return self.TextInput.Text
end

function TextBox:Destroy()
    for _, conn in ipairs(self.Connections) do
        if conn then conn:Disconnect() end
    end
    self.Connections = {}
    
    if self.Frame then
        self.Frame:Destroy()
    end
end

return TextBox
