--[[
    Anihilation Menu - Section Component
    Collapsible section container with animation
]]

local TweenService = game:GetService("TweenService")
local Styles = require(script.Parent.Parent.Theme.Styles)
local Colors = require(script.Parent.Parent.Theme.Colors)

local Section = {}
Section.__index = Section

function Section.new(parent: GuiObject, config: { [string]: any })
    local self = setmetatable({}, Section)
    
    self.Theme = config.Theme or Colors.Get("Dark")
    self.Title = config.Title or "Section"
    self.Description = config.Description or ""
    self.Collapsed = config.Collapsed or false
    self.Icon = config.Icon or ""
    
    self.Objects = {}
    self.Connections = {}
    self.Components = {}
    self.ActualHeight = 0
    
    self:Build(parent)
    
    return self
end

function Section:Build(parent: GuiObject)
    local theme = self.Theme
    
    self.Frame = Instance.new("Frame")
    self.Frame.Name = "Section_" .. self.Title
    self.Frame.Size = UDim2.new(1, 0, 0, 0)
    self.Frame.BackgroundColor3 = theme.BackgroundSecondary
    self.Frame.BackgroundTransparency = Styles.Transparency.Light
    self.Frame.BorderSizePixel = 0
    self.Frame.AutomaticSize = Enum.AutomaticSize.Y
    self.Frame.Parent = parent
    
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, Styles.CornerRadius.Medium)
    corner.Parent = self.Frame
    
    local stroke = Instance.new("UIStroke")
    stroke.Color = theme.Border
    stroke.Transparency = 0.6
    stroke.Thickness = 1
    stroke.Parent = self.Frame
    
    -- Header
    self.Header = Instance.new("Frame")
    self.Header.Name = "Header"
    self.Header.Size = UDim2.new(1, 0, 0, self.Description ~= "" and 44 or 36)
    self.Header.BackgroundTransparency = 1
    self.Header.BorderSizePixel = 0
    self.Header.Parent = self.Frame
    
    -- Accent bar on left of header
    local accentBar = Instance.new("Frame")
    accentBar.Name = "AccentBar"
    accentBar.Size = UDim2.new(0, 3, 0, 20)
    accentBar.Position = UDim2.new(0, 0, 0.5, -10)
    accentBar.BackgroundColor3 = theme.Accent
    accentBar.BorderSizePixel = 0
    accentBar.Parent = self.Header
    
    local abCorner = Instance.new("UICorner")
    abCorner.CornerRadius = UDim.new(0, 1)
    abCorner.Parent = accentBar
    
    -- Icon
    if self.Icon ~= "" then
        self.IconLabel = Instance.new("ImageLabel")
        self.IconLabel.Name = "Icon"
        self.IconLabel.Size = UDim2.new(0, 18, 0, 18)
        self.IconLabel.Position = UDim2.new(0, 12, 0.5, -9)
        self.IconLabel.BackgroundTransparency = 1
        self.IconLabel.Image = self.Icon
        self.IconLabel.ImageColor3 = theme.Accent
        self.IconLabel.Parent = self.Header
    end
    
    -- Title
    self.TitleLabel = Instance.new("TextLabel")
    self.TitleLabel.Name = "Title"
    self.TitleLabel.Size = UDim2.new(1, -80, 0, 20)
    self.TitleLabel.Position = UDim2.new(0, self.Icon ~= "" and 34 or 12, 0, self.Description ~= "" and 4 or 8)
    self.TitleLabel.BackgroundTransparency = 1
    self.TitleLabel.Text = self.Title
    self.TitleLabel.TextColor3 = theme.Foreground
    self.TitleLabel.Font = theme.FontBold
    self.TitleLabel.TextSize = Styles.FontSize.Normal
    self.TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
    self.TitleLabel.Parent = self.Header
    
    -- Description
    if self.Description ~= "" then
        self.DescLabel = Instance.new("TextLabel")
        self.DescLabel.Name = "Description"
        self.DescLabel.Size = UDim2.new(1, -80, 0, 14)
        self.DescLabel.Position = UDim2.new(0, self.Icon ~= "" and 34 or 12, 0, 24)
        self.DescLabel.BackgroundTransparency = 1
        self.DescLabel.Text = self.Description
        self.DescLabel.TextColor3 = theme.ForegroundMuted
        self.DescLabel.Font = theme.Font
        self.DescLabel.TextSize = Styles.FontSize.Small
        self.DescLabel.TextXAlignment = Enum.TextXAlignment.Left
        self.DescLabel.Parent = self.Header
    end
    
    -- Collapse arrow
    self.Arrow = Instance.new("TextLabel")
    self.Arrow.Name = "Arrow"
    self.Arrow.Size = UDim2.new(0, 24, 0, 24)
    self.Arrow.Position = UDim2.new(1, -32, 0.5, -12)
    self.Arrow.BackgroundTransparency = 1
    self.Arrow.Text = "V"
    self.Arrow.TextColor3 = theme.ForegroundMuted
    self.Arrow.Font = theme.FontBold
    self.Arrow.TextSize = 12
    self.Arrow.Parent = self.Header
    
    -- Content container
    self.Content = Instance.new("Frame")
    self.Content.Name = "Content"
    self.Content.Size = UDim2.new(1, -16, 0, 0)
    self.Content.Position = UDim2.new(0, 8, 0, self.Description ~= "" and 48 or 40)
    self.Content.BackgroundTransparency = 1
    self.Content.BorderSizePixel = 0
    self.Content.ClipsDescendants = true
    self.Content.Parent = self.Frame
    
    local listLayout = Instance.new("UIListLayout")
    listLayout.SortOrder = Enum.SortOrder.LayoutOrder
    listLayout.Padding = UDim.new(0, Styles.Spacing.Small)
    listLayout.Parent = self.Content
    
    listLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        self:UpdateSize()
    end)
    
    -- Header click to collapse
    local headerBtn = Instance.new("TextButton")
    headerBtn.Name = "HeaderBtn"
    headerBtn.Size = UDim2.new(1, 0, 1, 0)
    headerBtn.BackgroundTransparency = 1
    headerBtn.Text = ""
    headerBtn.Parent = self.Header
    
    headerBtn.MouseEnter:Connect(function()
        TweenService:Create(self.Header, Styles.TweenInfo("Fast"), {
            BackgroundTransparency = Styles.Transparency.Light,
        }):Play()
    end)
    
    headerBtn.MouseLeave:Connect(function()
        TweenService:Create(self.Header, Styles.TweenInfo("Fast"), {
            BackgroundTransparency = 1,
        }):Play()
    end)
    
    headerBtn.MouseButton1Click:Connect(function()
        self:ToggleCollapse()
    end)
    
    -- Initial collapse state
    if self.Collapsed then
        self.Arrow.Rotation = -90
        self.Content.Visible = false
    end
    
    self:UpdateSize()
end

function Section:UpdateSize()
    local contentHeight = 0
    for _, child in ipairs(self.Content:GetChildren()) do
        if child:IsA("GuiObject") then
            contentHeight += child.AbsoluteSize.Y + Styles.Spacing.Small
        end
    end
    contentHeight = math.max(0, contentHeight - Styles.Spacing.Small)
    self.ActualHeight = contentHeight
    
    if not self.Collapsed then
        self.Content.Size = UDim2.new(1, -16, 0, contentHeight)
    end
end

function Section:ToggleCollapse()
    self.Collapsed = not self.Collapsed
    
    if self.Collapsed then
        TweenService:Create(self.Arrow, Styles.TweenInfo("Normal", "Smooth"), {
            Rotation = -90,
        }):Play()
        TweenService:Create(self.Content, Styles.TweenInfo("Normal", "Smooth"), {
            Size = UDim2.new(1, -16, 0, 0),
        }):Play()
        task.delay(0.25, function()
            if self.Collapsed then
                self.Content.Visible = false
            end
        end)
    else
        self.Content.Visible = true
        TweenService:Create(self.Arrow, Styles.TweenInfo("Normal", "Smooth"), {
            Rotation = 0,
        }):Play()
        TweenService:Create(self.Content, Styles.TweenInfo("Normal", "Smooth"), {
            Size = UDim2.new(1, -16, 0, self.ActualHeight),
        }):Play()
    end
end

function Section:GetContentFrame(): Frame
    return self.Content
end

function Section:AddComponent(component: any)
    table.insert(self.Components, component)
    self:UpdateSize()
end

function Section:Destroy()
    for _, conn in ipairs(self.Connections) do
        if conn then conn:Disconnect() end
    end
    self.Connections = {}
    
    for _, comp in ipairs(self.Components) do
        if comp.Destroy then
            comp:Destroy()
        end
    end
    self.Components = {}
    
    if self.Frame then
        self.Frame:Destroy()
    end
end

return Section
