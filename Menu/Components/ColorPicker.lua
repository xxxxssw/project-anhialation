--[[
    Anihilation Menu - ColorPicker Component
    HSV color picker with RGB input and presets
]]

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Styles = require(script.Parent.Parent.Theme.Styles)
local Colors = require(script.Parent.Parent.Theme.Colors)

local ColorPicker = {}
ColorPicker.__index = ColorPicker

function ColorPicker.new(parent: GuiObject, config: { [string]: any })
    local self = setmetatable({}, ColorPicker)
    
    self.Theme = config.Theme or Colors.Get("Dark")
    self.Name = config.Name or "Color"
    self.Default = config.Default or Color3.fromRGB(255, 255, 255)
    self.Value = self.Default
    self.Callback = config.Callback or function() end
    self.Flag = config.Flag or ""
    
    self.Open = false
    self.HSV = {H = 0, S = 1, V = 1}
    self.Objects = {}
    self.Connections = {}
    
    self:Build(parent)
    self:SetValue(self.Default, true)
    
    return self
end

function ColorPicker:Build(parent: GuiObject)
    local theme = self.Theme
    
    self.Frame = Instance.new("Frame")
    self.Frame.Name = "ColorPicker_" .. self.Name
    self.Frame.Size = UDim2.new(1, 0, 0, 32)
    self.Frame.BackgroundTransparency = 1
    self.Frame.BorderSizePixel = 0
    self.Frame.ClipsDescendants = false
    self.Frame.Parent = parent
    
    -- Name label
    self.NameLabel = Instance.new("TextLabel")
    self.NameLabel.Name = "Name"
    self.NameLabel.Size = UDim2.new(0.6, 0, 1, 0)
    self.NameLabel.BackgroundTransparency = 1
    self.NameLabel.Text = self.Name
    self.NameLabel.TextColor3 = theme.Foreground
    self.NameLabel.Font = theme.Font
    self.NameLabel.TextSize = Styles.FontSize.Normal
    self.NameLabel.TextXAlignment = Enum.TextXAlignment.Left
    self.NameLabel.Parent = self.Frame
    
    -- Color preview button
    self.PreviewBtn = Instance.new("TextButton")
    self.PreviewBtn.Name = "Preview"
    self.PreviewBtn.Size = UDim2.new(0, 50, 0, 22)
    self.PreviewBtn.Position = UDim2.new(1, -55, 0.5, -11)
    self.PreviewBtn.BackgroundColor3 = self.Value
    self.PreviewBtn.Text = ""
    self.PreviewBtn.AutoButtonColor = false
    self.PreviewBtn.Parent = self.Frame
    
    local previewCorner = Instance.new("UICorner")
    previewCorner.CornerRadius = UDim.new(0, Styles.CornerRadius.Tiny)
    previewCorner.Parent = self.PreviewBtn
    
    local previewStroke = Instance.new("UIStroke")
    previewStroke.Color = theme.Border
    previewStroke.Transparency = 0.5
    previewStroke.Thickness = 1
    previewStroke.Parent = self.PreviewBtn
    
    -- Hex display
    self.HexLabel = Instance.new("TextLabel")
    self.HexLabel.Name = "Hex"
    self.HexLabel.Size = UDim2.new(0, 60, 1, 0)
    self.HexLabel.Position = UDim2.new(1, -120, 0, 0)
    self.HexLabel.BackgroundTransparency = 1
    self.HexLabel.Text = "#FFFFFF"
    self.HexLabel.TextColor3 = theme.ForegroundMuted
    self.HexLabel.Font = theme.Font
    self.HexLabel.TextSize = Styles.FontSize.Small
    self.HexLabel.TextXAlignment = Enum.TextXAlignment.Right
    self.HexLabel.Parent = self.Frame
    
    -- Picker panel (hidden by default)
    self.PickerPanel = Instance.new("Frame")
    self.PickerPanel.Name = "PickerPanel"
    self.PickerPanel.Size = UDim2.new(1, 0, 0, 0)
    self.PickerPanel.Position = UDim2.new(0, 0, 0, 34)
    self.PickerPanel.BackgroundColor3 = theme.BackgroundSecondary
    self.PickerPanel.BackgroundTransparency = 0
    self.PickerPanel.BorderSizePixel = 0
    self.PickerPanel.ClipsDescendants = true
    self.PickerPanel.Visible = false
    self.PickerPanel.ZIndex = Styles.ZIndex.Modal
    self.PickerPanel.Parent = self.Frame
    
    local panelCorner = Instance.new("UICorner")
    panelCorner.CornerRadius = UDim.new(0, Styles.CornerRadius.Small)
    panelCorner.Parent = self.PickerPanel
    
    local panelStroke = Instance.new("UIStroke")
    panelStroke.Color = theme.Border
    panelStroke.Transparency = 0.5
    panelStroke.Thickness = 1
    panelStroke.Parent = self.PickerPanel
    
    -- Saturation/Value square
    self.SVFrame = Instance.new("Frame")
    self.SVFrame.Name = "SV"
    self.SVFrame.Size = UDim2.new(0, 140, 0, 100)
    self.SVFrame.Position = UDim2.new(0, 8, 0, 8)
    self.SVFrame.BackgroundColor3 = Color3.new(1, 1, 1)
    self.SVFrame.BorderSizePixel = 0
    self.SVFrame.ZIndex = Styles.ZIndex.Modal + 1
    self.SVFrame.Parent = self.PickerPanel
    
    local svCorner = Instance.new("UICorner")
    svCorner.CornerRadius = UDim.new(0, Styles.CornerRadius.Tiny)
    svCorner.Parent = self.SVFrame
    
    -- SV gradient overlay (saturation)
    local svSatGradient = Instance.new("UIGradient")
    svSatGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
        ColorSequenceKeypoint.new(1, Color3.new(1, 0, 0)),
    })
    svSatGradient.Parent = self.SVFrame
    
    -- SV gradient overlay (value, black overlay)
    local svValOverlay = Instance.new("Frame")
    svValOverlay.Name = "ValOverlay"
    svValOverlay.Size = UDim2.new(1, 0, 1, 0)
    svValOverlay.BackgroundTransparency = 0
    svValOverlay.BackgroundColor3 = Color3.new(0, 0, 0)
    svValOverlay.BorderSizePixel = 0
    svValOverlay.ZIndex = Styles.ZIndex.Modal + 2
    svValOverlay.Parent = self.SVFrame
    
    local valGradient = Instance.new("UIGradient")
    valGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
        ColorSequenceKeypoint.new(1, Color3.new(0, 0, 0)),
    })
    valGradient.Rotation = 90
    valGradient.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0),
        NumberSequenceKeypoint.new(1, 0.5),
    })
    valGradient.Parent = svValOverlay
    
    -- SV cursor
    self.SVCursor = Instance.new("Frame")
    self.SVCursor.Name = "Cursor"
    self.SVCursor.Size = UDim2.new(0, 8, 0, 8)
    self.SVCursor.BackgroundColor3 = Color3.new(1, 1, 1)
    self.SVCursor.BorderSizePixel = 2
    self.SVCursor.BorderColor3 = Color3.new(0, 0, 0)
    self.SVCursor.ZIndex = Styles.ZIndex.Modal + 5
    self.SVCursor.Parent = self.SVFrame
    
    -- Hue slider
    self.HueFrame = Instance.new("Frame")
    self.HueFrame.Name = "Hue"
    self.HueFrame.Size = UDim2.new(0, 16, 0, 100)
    self.HueFrame.Position = UDim2.new(0, 154, 0, 8)
    self.HueFrame.BorderSizePixel = 0
    self.HueFrame.ZIndex = Styles.ZIndex.Modal + 1
    self.HueFrame.Parent = self.PickerPanel
    
    local hueCorner = Instance.new("UICorner")
    hueCorner.CornerRadius = UDim.new(0, Styles.CornerRadius.Tiny)
    hueCorner.Parent = self.HueFrame
    
    local hueGradient = Instance.new("UIGradient")
    hueGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
        ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 255, 0)),
        ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 255, 0)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(0, 255, 255)),
        ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 0, 255)),
        ColorSequenceKeypoint.new(0.83, Color3.fromRGB(255, 0, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0)),
    })
    hueGradient.Rotation = 90
    hueGradient.Parent = self.HueFrame
    
    -- Hue cursor
    self.HueCursor = Instance.new("Frame")
    self.HueCursor.Name = "Cursor"
    self.HueCursor.Size = UDim2.new(1, 4, 0, 4)
    self.HueCursor.Position = UDim2.new(0, -2, 0, 0)
    self.HueCursor.BackgroundColor3 = Color3.new(1, 1, 1)
    self.HueCursor.BorderSizePixel = 1
    self.HueCursor.BorderColor3 = Color3.new(0, 0, 0)
    self.HueCursor.ZIndex = Styles.ZIndex.Modal + 5
    self.HueCursor.Parent = self.HueFrame
    
    -- RGB inputs row
    self.RGBFrame = Instance.new("Frame")
    self.RGBFrame.Name = "RGB"
    self.RGBFrame.Size = UDim2.new(1, -16, 0, 22)
    self.RGBFrame.Position = UDim2.new(0, 8, 0, 116)
    self.RGBFrame.BackgroundTransparency = 1
    self.RGBFrame.ZIndex = Styles.ZIndex.Modal + 1
    self.RGBFrame.Parent = self.PickerPanel
    
    local rgbLayout = Instance.new("UIListLayout")
    rgbLayout.FillDirection = Enum.FillDirection.Horizontal
    rgbLayout.Padding = UDim.new(0, 6)
    rgbLayout.Parent = self.RGBFrame
    
    self.RInput = self:CreateRGBInput("R", theme.Error)
    self.GInput = self:CreateRGBInput("G", theme.Success)
    self.BInput = self:CreateRGBInput("B", theme.Accent)
    
    self.RInput.Parent = self.RGBFrame
    self.GInput.Parent = self.RGBFrame
    self.BInput.Parent = self.RGBFrame
    
    -- Presets
    self.PresetsFrame = Instance.new("Frame")
    self.PresetsFrame.Name = "Presets"
    self.PresetsFrame.Size = UDim2.new(1, -16, 0, 22)
    self.PresetsFrame.Position = UDim2.new(0, 8, 0, 144)
    self.PresetsFrame.BackgroundTransparency = 1
    self.PresetsFrame.ZIndex = Styles.ZIndex.Modal + 1
    self.PresetsFrame.Parent = self.PickerPanel
    
    local presets = {
        Color3.fromRGB(255, 255, 255),
        Color3.fromRGB(0, 0, 0),
        Color3.fromRGB(255, 0, 0),
        Color3.fromRGB(0, 255, 0),
        Color3.fromRGB(0, 170, 255),
        Color3.fromRGB(255, 0, 255),
        Color3.fromRGB(255, 170, 0),
        Color3.fromRGB(138, 43, 226),
    }
    
    for i, preset in ipairs(presets) do
        local presetBtn = Instance.new("TextButton")
        presetBtn.Name = "Preset" .. i
        presetBtn.Size = UDim2.new(0, 18, 0, 18)
        presetBtn.BackgroundColor3 = preset
        presetBtn.Text = ""
        presetBtn.AutoButtonColor = false
        presetBtn.ZIndex = Styles.ZIndex.Modal + 2
        presetBtn.Parent = self.PresetsFrame
        
        local pCorner = Instance.new("UICorner")
        pCorner.CornerRadius = UDim.new(0, 3)
        pCorner.Parent = presetBtn
        
        local pStroke = Instance.new("UIStroke")
        pStroke.Color = theme.Border
        pStroke.Thickness = 1
        pStroke.Parent = presetBtn
        
        presetBtn.MouseButton1Click:Connect(function()
            self:SetValue(preset)
        end)
    end
    
    -- Events
    self.PreviewBtn.MouseButton1Click:Connect(function()
        self:Toggle()
    end)
    
    -- SV drag
    self:SetupSVDrag()
    -- Hue drag
    self:SetupHueDrag()
    
    -- RGB input events
    self:SetupRGBInput(self.RInput, "R")
    self:SetupRGBInput(self.GInput, "G")
    self:SetupRGBInput(self.BInput, "B")
end

function ColorPicker:CreateRGBInput(label: string, accent: Color3): Frame
    local theme = self.Theme
    
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, 50, 1, 0)
    frame.BackgroundTransparency = 1
    
    local box = Instance.new("TextBox")
    box.Name = "Box"
    box.Size = UDim2.new(1, 0, 1, 0)
    box.BackgroundColor3 = theme.BackgroundTertiary
    box.BackgroundTransparency = Styles.Transparency.Light
    box.Text = "255"
    box.TextColor3 = theme.Foreground
    box.PlaceholderColor3 = theme.ForegroundMuted
    box.Font = theme.Font
    box.TextSize = Styles.FontSize.Small
    box.ClearTextOnFocus = false
    
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, Styles.CornerRadius.Tiny)
    corner.Parent = box
    
    local stroke = Instance.new("UIStroke")
    stroke.Color = accent
    stroke.Transparency = 0.5
    stroke.Thickness = 1
    stroke.Parent = box
    
    box.Parent = frame
    
    return frame
end

function ColorPicker:SetupRGBInput(frame: Frame, channel: string)
    local box = frame:FindFirstChild("Box")
    if not box then return end
    
    box.FocusLost:Connect(function()
        local val = tonumber(box.Text) or 0
        val = math.clamp(math.floor(val), 0, 255)
        box.Text = tostring(val)
        
        local r, g, b = self.Value.R * 255, self.Value.G * 255, self.Value.B * 255
        if channel == "R" then r = val
        elseif channel == "G" then g = val
        elseif channel == "B" then b = val end
        
        self:SetValue(Color3.fromRGB(r, g, b))
    end)
end

function ColorPicker:SetupSVDrag()
    local dragging = false
    
    self.SVFrame.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            self:UpdateSVFromPosition(input.Position)
        end
    end)
    
    local moveConn = UserInputService.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            self:UpdateSVFromPosition(input.Position)
        end
    end)
    table.insert(self.Connections, moveConn)
    
    local endConn = UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)
    table.insert(self.Connections, endConn)
end

function ColorPicker:UpdateSVFromPosition(position: Vector2)
    local absPos = self.SVFrame.AbsolutePosition
    local absSize = self.SVFrame.AbsoluteSize
    
    local x = math.clamp((position.X - absPos.X) / absSize.X, 0, 1)
    local y = math.clamp((position.Y - absPos.Y) / absSize.Y, 0, 1)
    
    self.HSV.S = x
    self.HSV.V = 1 - y
    
    self:UpdateColorFromHSV()
end

function ColorPicker:SetupHueDrag()
    local dragging = false
    
    self.HueFrame.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            self:UpdateHueFromPosition(input.Position)
        end
    end)
    
    local moveConn = UserInputService.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            self:UpdateHueFromPosition(input.Position)
        end
    end)
    table.insert(self.Connections, moveConn)
    
    local endConn = UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)
    table.insert(self.Connections, endConn)
end

function ColorPicker:UpdateHueFromPosition(position: Vector2)
    local absPos = self.HueFrame.AbsolutePosition
    local absSize = self.HueFrame.AbsoluteSize
    
    local y = math.clamp((position.Y - absPos.Y) / absSize.Y, 0, 1)
    self.HSV.H = y
    
    self:UpdateColorFromHSV()
end

function ColorPicker:UpdateColorFromHSV()
    local color = Color3.fromHSV(self.HSV.H, self.HSV.S, self.HSV.V)
    self:SetValue(color)
end

function ColorPicker:Toggle()
    self.Open = not self.Open
    
    if self.Open then
        self.PickerPanel.Visible = true
        TweenService:Create(self.PickerPanel, Styles.TweenInfo("Normal", "Smooth"), {
            Size = UDim2.new(1, 0, 0, 172),
        }):Play()
        self.Frame.Size = UDim2.new(1, 0, 0, 210)
    else
        TweenService:Create(self.PickerPanel, Styles.TweenInfo("Normal", "Smooth"), {
            Size = UDim2.new(1, 0, 0, 0),
        }):Play()
        task.delay(0.25, function()
            if not self.Open then
                self.PickerPanel.Visible = false
            end
        end)
        self.Frame.Size = UDim2.new(1, 0, 0, 32)
    end
end

function ColorPicker:SetValue(color: Color3, silent: boolean?)
    self.Value = color
    local r, g, b = math.floor(color.R * 255), math.floor(color.G * 255), math.floor(color.B * 255)
    
    self.PreviewBtn.BackgroundColor3 = color
    self.HexLabel.Text = string.format("#%02X%02X%02X", r, g, b)
    
    -- Update HSV
    local h, s, v = Color3.toHSV(color)
    self.HSV.H = h
    self.HSV.S = s
    self.HSV.V = v
    
    -- Update cursors
    self.SVCursor.Position = UDim2.new(s, -4, 1 - v, -4)
    self.HueCursor.Position = UDim2.new(0, -2, h, -2)
    
    -- Update SV base color (hue)
    self.SVFrame:FindFirstChildOfClass("UIGradient").Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
        ColorSequenceKeypoint.new(1, Color3.fromHSV(h, 1, 1)),
    })
    
    -- Update RGB inputs
    self.RInput:FindFirstChild("Box").Text = tostring(r)
    self.GInput:FindFirstChild("Box").Text = tostring(g)
    self.BInput:FindFirstChild("Box").Text = tostring(b)
    
    if not silent then
        self.Callback(color)
    end
end

function ColorPicker:GetValue(): Color3
    return self.Value
end

function ColorPicker:Destroy()
    for _, conn in ipairs(self.Connections) do
        if conn then conn:Disconnect() end
    end
    self.Connections = {}
    
    if self.Frame then
        self.Frame:Destroy()
    end
end

return ColorPicker
