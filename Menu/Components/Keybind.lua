--[[
    Anihilation Menu - Keybind Component
    Key capture component with visual key display
]]

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Styles = require(script.Parent.Parent.Theme.Styles)
local Colors = require(script.Parent.Parent.Theme.Colors)

local Keybind = {}
Keybind.__index = Keybind

function Keybind.new(parent: GuiObject, config: { [string]: any })
    local self = setmetatable({}, Keybind)
    
    self.Theme = config.Theme or Colors.Get("Dark")
    self.Name = config.Name or "Keybind"
    self.Default = config.Default or Enum.KeyCode.Unknown
    self.Value = self.Default
    self.Callback = config.Callback or function() end
    self.Flag = config.Flag or ""
    self.Listening = false
    
    self.Objects = {}
    self.Connections = {}
    
    self:Build(parent)
    self:SetValue(self.Default, true)
    
    return self
end

function Keybind:Build(parent: GuiObject)
    local theme = self.Theme
    
    self.Frame = Instance.new("Frame")
    self.Frame.Name = "Keybind_" .. self.Name
    self.Frame.Size = UDim2.new(1, 0, 0, 32)
    self.Frame.BackgroundTransparency = 1
    self.Frame.BorderSizePixel = 0
    self.Frame.Parent = parent
    
    -- Name label
    self.NameLabel = Instance.new("TextLabel")
    self.NameLabel.Name = "Name"
    self.NameLabel.Size = UDim2.new(0.55, 0, 1, 0)
    self.NameLabel.BackgroundTransparency = 1
    self.NameLabel.Text = self.Name
    self.NameLabel.TextColor3 = theme.Foreground
    self.NameLabel.Font = theme.Font
    self.NameLabel.TextSize = Styles.FontSize.Normal
    self.NameLabel.TextXAlignment = Enum.TextXAlignment.Left
    self.NameLabel.Parent = self.Frame
    
    -- Key display button
    self.KeyButton = Instance.new("TextButton")
    self.KeyButton.Name = "KeyButton"
    self.KeyButton.Size = UDim2.new(0, 80, 0, 26)
    self.KeyButton.Position = UDim2.new(1, -85, 0.5, -13)
    self.KeyButton.BackgroundColor3 = theme.BackgroundTertiary
    self.KeyButton.BackgroundTransparency = Styles.Transparency.Light
    self.KeyButton.Text = "None"
    self.KeyButton.TextColor3 = theme.ForegroundMuted
    self.KeyButton.Font = theme.FontBold
    self.KeyButton.TextSize = Styles.FontSize.Small
    self.KeyButton.AutoButtonColor = false
    self.KeyButton.Parent = self.Frame
    
    local btnCorner = Instance.new("UICorner")
    btnCorner.CornerRadius = UDim.new(0, Styles.CornerRadius.Tiny)
    btnCorner.Parent = self.KeyButton
    
    local btnStroke = Instance.new("UIStroke")
    btnStroke.Color = theme.Border
    btnStroke.Transparency = 0.6
    btnStroke.Thickness = 1
    btnStroke.Parent = self.KeyButton
    
    -- Events
    self.KeyButton.MouseEnter:Connect(function()
        if not self.Listening then
            TweenService:Create(self.KeyButton, Styles.TweenInfo("Fast"), {
                BackgroundTransparency = 0,
            }):Play()
            TweenService:Create(btnStroke, Styles.TweenInfo("Fast"), {
                Color = theme.Accent,
                Transparency = 0.4,
            }):Play()
        end
    end)
    
    self.KeyButton.MouseLeave:Connect(function()
        if not self.Listening then
            TweenService:Create(self.KeyButton, Styles.TweenInfo("Fast"), {
                BackgroundTransparency = Styles.Transparency.Light,
            }):Play()
            TweenService:Create(btnStroke, Styles.TweenInfo("Fast"), {
                Color = theme.Border,
                Transparency = 0.6,
            }):Play()
        end
    end)
    
    self.KeyButton.MouseButton1Click:Connect(function()
        self:StartListening()
    end)
end

function Keybind:StartListening()
    if self.Listening then return end
    self.Listening = true
    
    local theme = self.Theme
    self.KeyButton.Text = "..."
    self.KeyButton.TextColor3 = theme.Accent
    
    TweenService:Create(self.KeyButton, Styles.TweenInfo("Fast"), {
        BackgroundColor3 = theme.Accent,
        BackgroundTransparency = 0.7,
    }):Play()
    TweenService:Create(self.KeyButton:FindFirstChildOfClass("UIStroke"), Styles.TweenInfo("Fast"), {
        Color = theme.AccentHover,
        Transparency = 0.2,
    }):Play()
    
    local inputConn
    inputConn = UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then return end
        
        if input.KeyCode == Enum.KeyCode.Delete or input.KeyCode == Enum.KeyCode.Backspace then
            self:SetValue(Enum.KeyCode.Unknown)
            inputConn:Disconnect()
            self.Listening = false
            return
        end
        
        if input.KeyCode ~= Enum.KeyCode.Unknown then
            self:SetValue(input.KeyCode)
            inputConn:Disconnect()
            self.Listening = false
        end
    end)
    
    table.insert(self.Connections, inputConn)
    
    -- Timeout after 5 seconds
    task.delay(5, function()
        if self.Listening then
            self.Listening = false
            self:SetValue(self.Value)
            if inputConn then
                inputConn:Disconnect()
            end
        end
    end)
end

function Keybind:KeyToString(key: Enum.KeyCode): string
    if key == Enum.KeyCode.Unknown then
        return "None"
    end
    local name = key.Name
    -- Shorten common names
    name = name:gsub("Left", "L")
    name = name:gsub("Right", "R")
    name = name:gsub("MouseButton", "MB")
    name = name:gsub("Thumbstick", "TS")
    return name
end

function Keybind:SetValue(key: Enum.KeyCode, silent: boolean?)
    self.Value = key
    local theme = self.Theme
    local text = self:KeyToString(key)
    
    self.KeyButton.Text = text
    
    if key == Enum.KeyCode.Unknown then
        self.KeyButton.TextColor3 = theme.ForegroundMuted
        TweenService:Create(self.KeyButton, Styles.TweenInfo("Normal"), {
            BackgroundColor3 = theme.BackgroundTertiary,
            BackgroundTransparency = Styles.Transparency.Light,
        }):Play()
        TweenService:Create(self.KeyButton:FindFirstChildOfClass("UIStroke"), Styles.TweenInfo("Normal"), {
            Color = theme.Border,
            Transparency = 0.6,
        }):Play()
    else
        self.KeyButton.TextColor3 = theme.Accent
        TweenService:Create(self.KeyButton, Styles.TweenInfo("Normal"), {
            BackgroundColor3 = theme.BackgroundTertiary,
            BackgroundTransparency = Styles.Transparency.Light,
        }):Play()
        TweenService:Create(self.KeyButton:FindFirstChildOfClass("UIStroke"), Styles.TweenInfo("Normal"), {
            Color = theme.Accent,
            Transparency = 0.4,
        }):Play()
    end
    
    if not silent then
        self.Callback(key)
    end
end

function Keybind:GetValue(): Enum.KeyCode
    return self.Value
end

function Keybind:Destroy()
    for _, conn in ipairs(self.Connections) do
        if conn then conn:Disconnect() end
    end
    self.Connections = {}
    
    if self.Frame then
        self.Frame:Destroy()
    end
end

return Keybind
