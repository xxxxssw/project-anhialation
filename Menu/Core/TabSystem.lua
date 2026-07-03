--[[
    Anihilation Menu - TabSystem
    Tab bar + subtab navigation with smooth indicator animation
]]

local TweenService = game:GetService("TweenService")
local Styles = require(script.Parent.Parent.Theme.Styles)
local Colors = require(script.Parent.Parent.Theme.Colors)

local TabSystem = {}
TabSystem.__index = TabSystem

function TabSystem.new(parent: Frame, theme: { [string]: any })
    local self = setmetatable({}, TabSystem)
    
    self.Theme = theme or Colors.Get("Dark")
    self.Tabs = {}
    self.ActiveTab = nil
    self.ActiveSubtab = nil
    self.Connections = {}
    
    self:Build(parent)
    
    return self
end

function TabSystem:Build(parent: Frame)
    local theme = self.Theme
    
    -- Tab bar container (horizontal, top)
    self.TabBar = Instance.new("Frame")
    self.TabBar.Name = "TabBar"
    self.TabBar.Size = UDim2.new(1, 0, 0, Styles.Size.TabBarHeight)
    self.TabBar.Position = UDim2.new(0, 0, 0, 0)
    self.TabBar.BackgroundColor3 = theme.BackgroundSecondary
    self.TabBar.BackgroundTransparency = Styles.Transparency.Medium
    self.TabBar.BorderSizePixel = 0
    self.TabBar.Parent = parent
    
    -- Subtle bottom border
    local tabBorder = Instance.new("Frame")
    tabBorder.Name = "Border"
    tabBorder.Size = UDim2.new(1, 0, 0, 1)
    tabBorder.Position = UDim2.new(0, 0, 1, -1)
    tabBorder.BackgroundColor3 = theme.Border
    tabBorder.BackgroundTransparency = 0.5
    tabBorder.BorderSizePixel = 0
    tabBorder.ZIndex = self.TabBar.ZIndex + 1
    tabBorder.Parent = self.TabBar
    
    -- Tab container (holds tab buttons)
    self.TabContainer = Instance.new("Frame")
    self.TabContainer.Name = "TabContainer"
    self.TabContainer.Size = UDim2.new(1, 0, 1, 0)
    self.TabContainer.BackgroundTransparency = 1
    self.TabContainer.Parent = self.TabBar
    
    -- Sliding indicator
    self.Indicator = Instance.new("Frame")
    self.Indicator.Name = "Indicator"
    self.Indicator.Size = UDim2.new(0, 0, 0, 3)
    self.Indicator.Position = UDim2.new(0, 0, 1, -3)
    self.Indicator.BackgroundColor3 = theme.Accent
    self.Indicator.BorderSizePixel = 0
    self.Indicator.ZIndex = self.TabBar.ZIndex + 2
    self.Indicator.Parent = self.TabBar
    
    -- Indicator glow
    local indicatorGlow = Instance.new("UIGradient")
    indicatorGlow.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, theme.Accent),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 0, 0)),
    })
    indicatorGlow.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0),
        NumberSequenceKeypoint.new(1, 1),
    })
    indicatorGlow.Parent = self.Indicator
    
    -- Content area (switches based on tab)
    self.ContentArea = Instance.new("Frame")
    self.ContentArea.Name = "ContentArea"
    self.ContentArea.Size = UDim2.new(1, 0, 1, -Styles.Size.TabBarHeight)
    self.ContentArea.Position = UDim2.new(0, 0, 0, Styles.Size.TabBarHeight)
    self.ContentArea.BackgroundTransparency = 1
    self.ContentArea.Parent = parent
end

function TabSystem:AddTab(name: string, icon: string?): Frame
    local theme = self.Theme
    local index = #self.Tabs + 1
    
    local tabBtn = Instance.new("TextButton")
    tabBtn.Name = name .. "Tab"
    tabBtn.Size = UDim2.new(0, 100, 1, 0)
    tabBtn.Position = UDim2.new(0, (index - 1) * 100, 0, 0)
    tabBtn.BackgroundTransparency = 1
    tabBtn.Text = ""
    tabBtn.AutoButtonColor = false
    tabBtn.Parent = self.TabContainer
    
    -- Tab icon
    if icon then
        local tabIcon = Instance.new("ImageLabel")
        tabIcon.Name = "Icon"
        tabIcon.Size = UDim2.new(0, 18, 0, 18)
        tabIcon.Position = UDim2.new(0, 12, 0.5, -9)
        tabIcon.BackgroundTransparency = 1
        tabIcon.Image = icon
        tabIcon.ImageColor3 = theme.ForegroundMuted
        tabIcon.Parent = tabBtn
    end
    
    -- Tab text
    local tabText = Instance.new("TextLabel")
    tabText.Name = "Label"
    tabText.Size = UDim2.new(1, -20, 1, 0)
    tabText.Position = UDim2.new(0, icon and 32 or 10, 0, 0)
    tabText.BackgroundTransparency = 1
    tabText.Text = name
    tabText.TextColor3 = theme.ForegroundMuted
    tabText.Font = theme.Font
    tabText.TextSize = Styles.FontSize.Normal
    tabText.TextXAlignment = Enum.TextXAlignment.Left
    tabText.Parent = tabBtn
    
    -- Content frame for this tab
    local tabContent = Instance.new("Frame")
    tabContent.Name = name .. "Content"
    tabContent.Size = UDim2.new(1, 0, 1, 0)
    tabContent.BackgroundTransparency = 1
    tabContent.Visible = false
    tabContent.Parent = self.ContentArea
    
    -- Sidebar for subtabs
    local sidebar = Instance.new("Frame")
    sidebar.Name = "Sidebar"
    sidebar.Size = UDim2.new(0, Styles.Size.SidebarWidth, 1, 0)
    sidebar.Position = UDim2.new(0, 0, 0, 0)
    sidebar.BackgroundColor3 = theme.BackgroundSecondary
    sidebar.BackgroundTransparency = Styles.Transparency.Light
    sidebar.BorderSizePixel = 0
    sidebar.Parent = tabContent
    
    local sidebarCorner = Instance.new("UICorner")
    sidebarCorner.CornerRadius = UDim.new(0, Styles.CornerRadius.Medium)
    sidebarCorner.Parent = sidebar
    
    local sidebarStroke = Instance.new("UIStroke")
    sidebarStroke.Color = theme.Border
    sidebarStroke.Transparency = 0.7
    sidebarStroke.Thickness = 1
    sidebarStroke.Parent = sidebar
    
    -- Main area for components
    local mainArea = Instance.new("ScrollingFrame")
    mainArea.Name = "MainArea"
    mainArea.Size = UDim2.new(1, -Styles.Size.SidebarWidth - Styles.Spacing.Medium, 1, -Styles.Spacing.Medium)
    mainArea.Position = UDim2.new(0, Styles.Size.SidebarWidth + Styles.Spacing.Small, 0, Styles.Spacing.Small)
    mainArea.BackgroundTransparency = 1
    mainArea.BorderSizePixel = 0
    mainArea.ScrollBarThickness = 4
    mainArea.ScrollBarImageColor3 = theme.Accent
    mainArea.ScrollBarImageTransparency = 0.5
    mainArea.CanvasSize = UDim2.new(0, 0, 0, 0)
    mainArea.AutomaticCanvasSize = Enum.AutomaticSize.Y
    mainArea.Parent = tabContent
    
    local listLayout = Instance.new("UIListLayout")
    listLayout.SortOrder = Enum.SortOrder.LayoutOrder
    listLayout.Padding = UDim.new(0, Styles.Spacing.Medium)
    listLayout.Parent = mainArea
    
    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, Styles.Spacing.Small)
    pad.PaddingRight = UDim.new(0, Styles.Spacing.Small)
    pad.PaddingTop = UDim.new(0, Styles.Spacing.Small)
    pad.PaddingBottom = UDim.new(0, Styles.Spacing.Small)
    pad.Parent = mainArea
    
    -- Tab data
    local tabData = {
        Name = name,
        Button = tabBtn,
        Content = tabContent,
        Sidebar = sidebar,
        MainArea = mainArea,
        Subtabs = {},
        ActiveSubtab = nil,
    }
    table.insert(self.Tabs, tabData)
    
    -- Hover effect
    tabBtn.MouseEnter:Connect(function()
        if self.ActiveTab ~= tabData then
            TweenService:Create(tabText, Styles.TweenInfo("Fast"), {TextColor3 = theme.Foreground}):Play()
        end
    end)
    
    tabBtn.MouseLeave:Connect(function()
        if self.ActiveTab ~= tabData then
            TweenService:Create(tabText, Styles.TweenInfo("Fast"), {TextColor3 = theme.ForegroundMuted}):Play()
        end
    end)
    
    -- Click handler
    local clickConn = tabBtn.MouseButton1Click:Connect(function()
        self:SwitchTab(tabData)
    end)
    table.insert(self.Connections, clickConn)
    
    -- Auto-select first tab
    if index == 1 then
        self:SwitchTab(tabData)
    end
    
    return mainArea, sidebar
end

function TabSystem:SwitchTab(tabData: { [string]: any })
    if self.ActiveTab == tabData then return end
    
    local theme = self.Theme
    
    -- Deactivate previous tab
    if self.ActiveTab then
        self.ActiveTab.Content.Visible = false
        TweenService:Create(self.ActiveTab.Button.Label, Styles.TweenInfo("Normal"), {
            TextColor3 = theme.ForegroundMuted,
        }):Play()
        if self.ActiveTab.Button:FindFirstChild("Icon") then
            TweenService:Create(self.ActiveTab.Button.Icon, Styles.TweenInfo("Normal"), {
                ImageColor3 = theme.ForegroundMuted,
            }):Play()
        end
    end
    
    -- Activate new tab
    self.ActiveTab = tabData
    tabData.Content.Visible = true
    
    TweenService:Create(tabData.Button.Label, Styles.TweenInfo("Normal"), {
        TextColor3 = theme.Accent,
    }):Play()
    if tabData.Button:FindFirstChild("Icon") then
        TweenService:Create(tabData.Button.Icon, Styles.TweenInfo("Normal"), {
            ImageColor3 = theme.Accent,
        }):Play()
    end
    
    -- Animate indicator
    local btnPos = tabData.Button.Position
    local btnSize = tabData.Button.Size
    TweenService:Create(self.Indicator, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Position = UDim2.new(0, btnPos.X.Offset + 10, 1, -3),
        Size = UDim2.new(0, btnSize.X.Offset - 20, 0, 3),
    }):Play()
end

function TabSystem:AddSubtab(tabName: string, subtabName: string): Frame?
    local tab = nil
    for _, t in ipairs(self.Tabs) do
        if t.Name == tabName then
            tab = t
            break
        end
    end
    if not tab then return nil end
    
    local theme = self.Theme
    local index = #tab.Subtabs + 1
    
    local subBtn = Instance.new("TextButton")
    subBtn.Name = subtabName
    subBtn.Size = UDim2.new(1, -16, 0, 34)
    subBtn.Position = UDim2.new(0, 8, 0, (index - 1) * 38 + 8)
    subBtn.BackgroundColor3 = theme.BackgroundTertiary
    subBtn.BackgroundTransparency = 1
    subBtn.Text = ""
    subBtn.AutoButtonColor = false
    subBtn.Parent = tab.Sidebar
    
    local subCorner = Instance.new("UICorner")
    subCorner.CornerRadius = UDim.new(0, Styles.CornerRadius.Small)
    subCorner.Parent = subBtn
    
    local subText = Instance.new("TextLabel")
    subText.Name = "Label"
    subText.Size = UDim2.new(1, -16, 1, 0)
    subText.Position = UDim2.new(0, 12, 0, 0)
    subText.BackgroundTransparency = 1
    subText.Text = subtabName
    subText.TextColor3 = theme.ForegroundMuted
    subText.Font = theme.Font
    subText.TextSize = Styles.FontSize.Normal
    subText.TextXAlignment = Enum.TextXAlignment.Left
    subText.Parent = subBtn
    
    -- Subtab content frame
    local subContent = Instance.new("Frame")
    subContent.Name = subtabName .. "Content"
    subContent.Size = UDim2.new(1, 0, 1, 0)
    subContent.BackgroundTransparency = 1
    subContent.Visible = false
    subContent.Parent = tab.MainArea
    
    local subList = Instance.new("UIListLayout")
    subList.SortOrder = Enum.SortOrder.LayoutOrder
    subList.Padding = UDim.new(0, Styles.Spacing.Medium)
    subList.Parent = subContent
    
    local subData = {
        Name = subtabName,
        Button = subBtn,
        Content = subContent,
    }
    table.insert(tab.Subtabs, subData)
    
    subBtn.MouseEnter:Connect(function()
        if tab.ActiveSubtab ~= subData then
            TweenService:Create(subBtn, Styles.TweenInfo("Fast"), {
                BackgroundTransparency = Styles.Transparency.Medium,
            }):Play()
        end
    end)
    
    subBtn.MouseLeave:Connect(function()
        if tab.ActiveSubtab ~= subData then
            TweenService:Create(subBtn, Styles.TweenInfo("Fast"), {
                BackgroundTransparency = 1,
            }):Play()
        end
    end)
    
    subBtn.MouseButton1Click:Connect(function()
        self:SwitchSubtab(tab, subData)
    end)
    
    -- Auto-select first subtab
    if index == 1 then
        self:SwitchSubtab(tab, subData)
    end
    
    return subContent
end

function TabSystem:SwitchSubtab(tab: { [string]: any }, subtab: { [string]: any })
    if tab.ActiveSubtab == subtab then return end
    
    local theme = self.Theme
    
    if tab.ActiveSubtab then
        tab.ActiveSubtab.Content.Visible = false
        TweenService:Create(tab.ActiveSubtab.Button, Styles.TweenInfo("Fast"), {
            BackgroundTransparency = 1,
        }):Play()
        TweenService:Create(tab.ActiveSubtab.Button.Label, Styles.TweenInfo("Fast"), {
            TextColor3 = theme.ForegroundMuted,
        }):Play()
    end
    
    tab.ActiveSubtab = subtab
    subtab.Content.Visible = true
    
    TweenService:Create(subtab.Button, Styles.TweenInfo("Normal"), {
        BackgroundTransparency = Styles.Transparency.Light,
    }):Play()
    TweenService:Create(subtab.Button.Label, Styles.TweenInfo("Normal"), {
        TextColor3 = theme.Accent,
    }):Play()
end

function TabSystem:Destroy()
    for _, conn in ipairs(self.Connections) do
        if conn then conn:Disconnect() end
    end
    self.Connections = {}
    
    for _, tab in ipairs(self.Tabs) do
        tab.Content:Destroy()
    end
    self.Tabs = {}
    
    if self.TabBar then
        self.TabBar:Destroy()
    end
end

return TabSystem
