--[[
    Anihilation Menu - Window
    Main window frame with drag, resize, minimize, close
]]

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Styles = require(script.Parent.Parent.Theme.Styles)
local Colors = require(script.Parent.Parent.Theme.Colors)

local Window = {}
Window.__index = Window

--[[
    Create a new Window
    @param config table: Window configuration
    @return Window
]]
function Window.new(config: { [string]: any })
    local self = setmetatable({}, Window)
    
    self.Config = config
    self.Theme = config.Theme or Colors.Get("Dark")
    self.Title = config.Title or "Anihilation"
    self.Size = config.Size or Styles.Size.Window
    self.Position = config.Position or UDim2.new(0.5, -400, 0.5, -275)
    self.Draggable = config.Draggable ~= false
    self.Resizable = config.Resizable or false
    self.Minimized = false
    self.Visible = true
    
    self.Connections = {}
    self.Objects = {}
    self.IsDragging = false
    self.DragStart = nil
    self.StartPos = nil
    
    self:Build()
    self:EnableDragging()
    
    return self
end

function Window:Build()
    local theme = self.Theme
    
    -- ScreenGui
    self.ScreenGui = Instance.new("ScreenGui")
    self.ScreenGui.Name = "AnihilationMenu"
    self.ScreenGui.ResetOnSpawn = false
    self.ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    self.ScreenGui.DisplayOrder = 100
    
    -- Shadow frame (creates depth)
    self.ShadowFrame = Instance.new("Frame")
    self.ShadowFrame.Name = "Shadow"
    self.ShadowFrame.Size = UDim2.new(1, 24, 1, 24)
    self.ShadowFrame.Position = UDim2.new(0, -12, 0, -12)
    self.ShadowFrame.BackgroundTransparency = 1
    self.ShadowFrame.ZIndex = Styles.ZIndex.Background
    self.ShadowFrame.Parent = self.ScreenGui
    
    -- Shadow gradient
    local shadowGradient = Instance.new("UIGradient")
    shadowGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, theme.Shadow),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 0, 0)),
    })
    shadowGradient.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.7),
        NumberSequenceKeypoint.new(0.5, 0.85),
        NumberSequenceKeypoint.new(1, 1),
    })
    shadowGradient.Rotation = 90
    shadowGradient.Parent = self.ShadowFrame
    
    -- Main container
    self.Container = Instance.new("Frame")
    self.Container.Name = "Window"
    self.Container.Size = self.Size
    self.Container.Position = self.Position
    self.Container.BackgroundColor3 = theme.Background
    self.Container.BackgroundTransparency = Styles.Transparency.Light
    self.Container.BorderSizePixel = 0
    self.Container.ClipsDescendants = true
    self.Container.ZIndex = Styles.ZIndex.Content
    self.Container.Parent = self.ScreenGui
    
    -- Corner
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, Styles.CornerRadius.Large)
    corner.Parent = self.Container
    
    -- Stroke (border)
    local stroke = Instance.new("UIStroke")
    stroke.Color = theme.Border
    stroke.Transparency = 0.7
    stroke.Thickness = 1
    stroke.Parent = self.Container
    
    -- Title bar
    self.TitleBar = Instance.new("Frame")
    self.TitleBar.Name = "TitleBar"
    self.TitleBar.Size = UDim2.new(1, 0, 0, 42)
    self.TitleBar.BackgroundColor3 = theme.BackgroundSecondary
    self.TitleBar.BackgroundTransparency = Styles.Transparency.Medium
    self.TitleBar.BorderSizePixel = 0
    self.TitleBar.ZIndex = Styles.ZIndex.Content + 1
    self.TitleBar.Parent = self.Container
    
    -- Title bar gradient (subtle)
    local titleGradient = Instance.new("UIGradient")
    titleGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, theme.Accent),
        ColorSequenceKeypoint.new(0.03, theme.BackgroundSecondary),
        ColorSequenceKeypoint.new(1, theme.BackgroundSecondary),
    })
    titleGradient.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.4),
        NumberSequenceKeypoint.new(0.03, 1),
        NumberSequenceKeypoint.new(1, 1),
    })
    titleGradient.Parent = self.TitleBar
    
    -- Title text
    self.TitleLabel = Instance.new("TextLabel")
    self.TitleLabel.Name = "Title"
    self.TitleLabel.Size = UDim2.new(1, -120, 1, 0)
    self.TitleLabel.Position = UDim2.new(0, 16, 0, 0)
    self.TitleLabel.BackgroundTransparency = 1
    self.TitleLabel.Text = self.Title
    self.TitleLabel.TextColor3 = theme.Foreground
    self.TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
    self.TitleLabel.Font = theme.FontBold
    self.TitleLabel.TextSize = Styles.FontSize.Medium
    self.TitleLabel.ZIndex = Styles.ZIndex.Content + 2
    self.TitleLabel.Parent = self.TitleBar
    
    -- Version label
    self.VersionLabel = Instance.new("TextLabel")
    self.VersionLabel.Name = "Version"
    self.VersionLabel.Size = UDim2.new(0, 60, 1, 0)
    self.VersionLabel.Position = UDim2.new(1, -180, 0, 0)
    self.VersionLabel.BackgroundTransparency = 1
    self.VersionLabel.Text = "v1.0"
    self.VersionLabel.TextColor3 = theme.ForegroundMuted
    self.VersionLabel.TextXAlignment = Enum.TextXAlignment.Right
    self.VersionLabel.Font = theme.Font
    self.VersionLabel.TextSize = Styles.FontSize.Small
    self.VersionLabel.ZIndex = Styles.ZIndex.Content + 2
    self.VersionLabel.Parent = self.TitleBar
    
    -- Minimize button
    self.MinimizeBtn = Instance.new("TextButton")
    self.MinimizeBtn.Name = "Minimize"
    self.MinimizeBtn.Size = UDim2.new(0, 36, 0, 36)
    self.MinimizeBtn.Position = UDim2.new(1, -80, 0, 3)
    self.MinimizeBtn.BackgroundTransparency = 1
    self.MinimizeBtn.Text = "-"
    self.MinimizeBtn.TextColor3 = theme.ForegroundMuted
    self.MinimizeBtn.Font = theme.FontBold
    self.MinimizeBtn.TextSize = 24
    self.MinimizeBtn.ZIndex = Styles.ZIndex.Content + 2
    self.MinimizeBtn.Parent = self.TitleBar
    
    -- Close button
    self.CloseBtn = Instance.new("TextButton")
    self.CloseBtn.Name = "Close"
    self.CloseBtn.Size = UDim2.new(0, 36, 0, 36)
    self.CloseBtn.Position = UDim2.new(1, -40, 0, 3)
    self.CloseBtn.BackgroundTransparency = 1
    self.CloseBtn.Text = "X"
    self.CloseBtn.TextColor3 = theme.ForegroundMuted
    self.CloseBtn.Font = theme.FontBold
    self.CloseBtn.TextSize = 18
    self.CloseBtn.ZIndex = Styles.ZIndex.Content + 2
    self.CloseBtn.Parent = self.TitleBar
    
    -- Content area
    self.ContentFrame = Instance.new("Frame")
    self.ContentFrame.Name = "Content"
    self.ContentFrame.Size = UDim2.new(1, 0, 1, -42)
    self.ContentFrame.Position = UDim2.new(0, 0, 0, 42)
    self.ContentFrame.BackgroundTransparency = 1
    self.ContentFrame.BorderSizePixel = 0
    self.ContentFrame.ZIndex = Styles.ZIndex.Content
    self.ContentFrame.Parent = self.Container
    
    -- Store references
    table.insert(self.Objects, self.ScreenGui)
    table.insert(self.Objects, self.ShadowFrame)
    table.insert(self.Objects, self.Container)
    table.insert(self.Objects, self.TitleBar)
    table.insert(self.Objects, self.TitleLabel)
    table.insert(self.Objects, self.VersionLabel)
    table.insert(self.Objects, self.MinimizeBtn)
    table.insert(self.Objects, self.CloseBtn)
    table.insert(self.Objects, self.ContentFrame)
    
    -- Button events
    self.MinimizeBtn.MouseEnter:Connect(function()
        TweenService:Create(self.MinimizeBtn, Styles.TweenInfo("Fast"), {TextColor3 = theme.Accent}):Play()
    end)
    self.MinimizeBtn.MouseLeave:Connect(function()
        TweenService:Create(self.MinimizeBtn, Styles.TweenInfo("Fast"), {TextColor3 = theme.ForegroundMuted}):Play()
    end)
    self.MinimizeBtn.MouseButton1Click:Connect(function()
        self:ToggleMinimize()
    end)
    
    self.CloseBtn.MouseEnter:Connect(function()
        TweenService:Create(self.CloseBtn, Styles.TweenInfo("Fast"), {TextColor3 = theme.Error}):Play()
    end)
    self.CloseBtn.MouseLeave:Connect(function()
        TweenService:Create(self.CloseBtn, Styles.TweenInfo("Fast"), {TextColor3 = theme.ForegroundMuted}):Play()
    end)
    self.CloseBtn.MouseButton1Click:Connect(function()
        self:Close()
    end)
end

function Window:EnableDragging()
    if not self.Draggable then return end
    
    local dragConn1 = self.TitleBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            self.IsDragging = true
            self.DragStart = input.Position
            self.StartPos = self.Container.Position
        end
    end)
    
    local dragConn2 = UserInputService.InputChanged:Connect(function(input)
        if self.IsDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - self.DragStart
            local newPos = UDim2.new(
                self.StartPos.X.Scale, self.StartPos.X.Offset + delta.X,
                self.StartPos.Y.Scale, self.StartPos.Y.Offset + delta.Y
            )
            self.Container.Position = newPos
            -- Also update stored position
            self.Position = newPos
        end
    end)
    
    local dragConn3 = UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            self.IsDragging = false
        end
    end)
    
    table.insert(self.Connections, dragConn1)
    table.insert(self.Connections, dragConn2)
    table.insert(self.Connections, dragConn3)
end

function Window:ToggleMinimize()
    self.Minimized = not self.Minimized
    
    if self.Minimized then
        self.LastSize = self.Container.Size
        self.LastContentVisible = self.ContentFrame.Visible
        
        TweenService:Create(self.Container, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
            Size = UDim2.new(0, 300, 0, 42)
        }):Play()
        self.ContentFrame.Visible = false
        self.MinimizeBtn.Text = "+"
    else
        TweenService:Create(self.Container, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Size = self.LastSize or self.Size
        }):Play()
        self.ContentFrame.Visible = self.LastContentVisible ~= false
        self.MinimizeBtn.Text = "-"
    end
end

function Window:SetVisible(visible: boolean)
    self.Visible = visible
    self.ScreenGui.Enabled = visible
end

function Window:Close()
    TweenService:Create(self.Container, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
        Size = UDim2.new(0, self.Container.Size.X.Offset, 0, 0),
        BackgroundTransparency = 1,
    }):Play()
    
    task.delay(0.2, function()
        self:SetVisible(false)
    end)
end

function Window:Destroy()
    for _, conn in ipairs(self.Connections) do
        if conn then conn:Disconnect() end
    end
    self.Connections = {}
    
    for _, obj in ipairs(self.Objects) do
        if obj and obj.Parent then
            obj:Destroy()
        end
    end
    self.Objects = {}
    
    if self.ScreenGui and self.ScreenGui.Parent then
        self.ScreenGui:Destroy()
    end
end

return Window
