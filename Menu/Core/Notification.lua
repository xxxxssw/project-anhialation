--[[
    Anihilation Menu - Notification System
    Toast notifications: Info, Success, Warning, Error
    Slide in from top-right, auto-dismiss with progress bar
]]

local TweenService = game:GetService("TweenService")
local Styles = require(script.Parent.Parent.Theme.Styles)
local Colors = require(script.Parent.Parent.Theme.Colors)

local Notification = {}
Notification.__index = Notification

-- Static container (shared across all notifications)
Notification.Container = nil
Notification.ActiveNotifications = {}

function Notification.GetContainer()
    if Notification.Container then return Notification.Container end
    
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "AnihilationNotifications"
    screenGui.ResetOnSpawn = false
    screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screenGui.DisplayOrder = 1000
    
    -- Parent to CoreGui if possible, else PlayerGui
    local success = pcall(function()
        screenGui.Parent = game:GetService("CoreGui")
    end)
    if not success then
        screenGui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
    end
    
    local container = Instance.new("Frame")
    container.Name = "Container"
    container.Size = UDim2.new(0, 320, 1, 0)
    container.Position = UDim2.new(1, -340, 0, 20)
    container.BackgroundTransparency = 1
    container.Parent = screenGui
    
    local listLayout = Instance.new("UIListLayout")
    listLayout.SortOrder = Enum.SortOrder.LayoutOrder
    listLayout.Padding = UDim.new(0, Styles.Spacing.Medium)
    listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
    listLayout.Parent = container
    
    Notification.Container = container
    return container
end

function Notification.new(config: { [string]: any })
    local self = setmetatable({}, Notification)
    
    self.Title = config.Title or "Notification"
    self.Message = config.Message or ""
    self.Type = config.Type or "Info"
    self.Duration = config.Duration or 3
    self.Icon = config.Icon or ""
    self.Theme = config.Theme or Colors.Get("Dark")
    
    self.Objects = {}
    self.Connections = {}
    
    self:Build()
    self:AnimateIn()
    self:StartDismissTimer()
    
    table.insert(Notification.ActiveNotifications, self)
    
    return self
end

function Notification:GetTypeColor(): Color3
    local colors = {
        Info = self.Theme.Accent,
        Success = self.Theme.Success,
        Warning = self.Theme.Warning,
        Error = self.Theme.Error,
    }
    return colors[self.Type] or self.Theme.Accent
end

function Notification:Build()
    local theme = self.Theme
    local typeColor = self:GetTypeColor()
    local container = Notification.GetContainer()
    
    -- Main card
    self.Card = Instance.new("Frame")
    self.Card.Name = "Notification"
    self.Card.Size = UDim2.new(1, 0, 0, 72)
    self.Card.BackgroundColor3 = theme.BackgroundSecondary
    self.Card.BackgroundTransparency = Styles.Transparency.Light
    self.Card.BorderSizePixel = 0
    self.Card.ClipsDescendants = true
    self.Card.Parent = container
    
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, Styles.CornerRadius.Medium)
    corner.Parent = self.Card
    
    local stroke = Instance.new("UIStroke")
    stroke.Color = theme.Border
    stroke.Transparency = 0.6
    stroke.Thickness = 1
    stroke.Parent = self.Card
    
    -- Left accent bar
    self.AccentBar = Instance.new("Frame")
    self.AccentBar.Name = "AccentBar"
    self.AccentBar.Size = UDim2.new(0, 3, 1, 0)
    self.AccentBar.Position = UDim2.new(0, 0, 0, 0)
    self.AccentBar.BackgroundColor3 = typeColor
    self.AccentBar.BorderSizePixel = 0
    self.AccentBar.Parent = self.Card
    
    -- Icon area
    self.IconLabel = Instance.new("TextLabel")
    self.IconLabel.Name = "Icon"
    self.IconLabel.Size = UDim2.new(0, 24, 0, 24)
    self.IconLabel.Position = UDim2.new(0, 14, 0, 14)
    self.IconLabel.BackgroundTransparency = 1
    self.IconLabel.Text = self:GetTypeIcon()
    self.IconLabel.TextColor3 = typeColor
    self.IconLabel.Font = theme.FontBold
    self.IconLabel.TextSize = 20
    self.IconLabel.Parent = self.Card
    
    -- Title
    self.TitleLabel = Instance.new("TextLabel")
    self.TitleLabel.Name = "Title"
    self.TitleLabel.Size = UDim2.new(1, -60, 0, 20)
    self.TitleLabel.Position = UDim2.new(0, 44, 0, 10)
    self.TitleLabel.BackgroundTransparency = 1
    self.TitleLabel.Text = self.Title
    self.TitleLabel.TextColor3 = theme.Foreground
    self.TitleLabel.Font = theme.FontBold
    self.TitleLabel.TextSize = Styles.FontSize.Normal
    self.TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
    self.TitleLabel.Parent = self.Card
    
    -- Message
    self.MessageLabel = Instance.new("TextLabel")
    self.MessageLabel.Name = "Message"
    self.MessageLabel.Size = UDim2.new(1, -60, 0, 34)
    self.MessageLabel.Position = UDim2.new(0, 44, 0, 30)
    self.MessageLabel.BackgroundTransparency = 1
    self.MessageLabel.Text = self.Message
    self.MessageLabel.TextColor3 = theme.ForegroundMuted
    self.MessageLabel.Font = theme.Font
    self.MessageLabel.TextSize = Styles.FontSize.Small
    self.MessageLabel.TextXAlignment = Enum.TextXAlignment.Left
    self.MessageLabel.TextYAlignment = Enum.TextYAlignment.Top
    self.MessageLabel.TextWrapped = true
    self.MessageLabel.Parent = self.Card
    
    -- Close button
    self.CloseBtn = Instance.new("TextButton")
    self.CloseBtn.Name = "Close"
    self.CloseBtn.Size = UDim2.new(0, 24, 0, 24)
    self.CloseBtn.Position = UDim2.new(1, -28, 0, 8)
    self.CloseBtn.BackgroundTransparency = 1
    self.CloseBtn.Text = "X"
    self.CloseBtn.TextColor3 = theme.ForegroundMuted
    self.CloseBtn.Font = theme.FontBold
    self.CloseBtn.TextSize = 14
    self.CloseBtn.Parent = self.Card
    
    -- Progress bar (auto-dismiss indicator)
    self.ProgressBar = Instance.new("Frame")
    self.ProgressBar.Name = "Progress"
    self.ProgressBar.Size = UDim2.new(1, 0, 0, 2)
    self.ProgressBar.Position = UDim2.new(0, 0, 1, -2)
    self.ProgressBar.BackgroundColor3 = typeColor
    self.ProgressBar.BorderSizePixel = 0
    self.ProgressBar.Parent = self.Card
    
    -- Store objects
    table.insert(self.Objects, self.Card)
    
    -- Close button event
    local closeConn = self.CloseBtn.MouseButton1Click:Connect(function()
        self:Dismiss()
    end)
    table.insert(self.Connections, closeConn)
    
    -- Hover effects
    self.Card.MouseEnter:Connect(function()
        TweenService:Create(self.Card, Styles.TweenInfo("Fast"), {
            BackgroundTransparency = 0,
        }):Play()
    end)
    self.Card.MouseLeave:Connect(function()
        TweenService:Create(self.Card, Styles.TweenInfo("Fast"), {
            BackgroundTransparency = Styles.Transparency.Light,
        }):Play()
    end)
end

function Notification:GetTypeIcon(): string
    local icons = {
        Info = "i",
        Success = "Y",
        Warning = "!",
        Error = "X",
    }
    return icons[self.Type] or "i"
end

function Notification:AnimateIn()
    self.Card.Position = UDim2.new(1, 0, 0, 0)
    TweenService:Create(self.Card, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Position = UDim2.new(0, 0, 0, 0),
    }):Play()
end

function Notification:StartDismissTimer()
    -- Animate progress bar
    TweenService:Create(self.ProgressBar, TweenInfo.new(self.Duration, Enum.EasingStyle.Linear), {
        Size = UDim2.new(0, 0, 0, 2),
    }):Play()
    
    task.delay(self.Duration, function()
        self:Dismiss()
    end)
end

function Notification:Dismiss()
    if self.Dismissing then return end
    self.Dismissing = true
    
    TweenService:Create(self.Card, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
        Position = UDim2.new(1, 50, 0, 0),
        BackgroundTransparency = 1,
    }):Play()
    
    task.delay(0.3, function()
        self:Destroy()
    end)
end

function Notification:Destroy()
    for _, conn in ipairs(self.Connections) do
        if conn then conn:Disconnect() end
    end
    self.Connections = {}
    
    if self.Card then
        self.Card:Destroy()
    end
    
    -- Remove from active list
    for i, notif in ipairs(Notification.ActiveNotifications) do
        if notif == self then
            table.remove(Notification.ActiveNotifications, i)
            break
        end
    end
end

-- Static methods for convenience
function Notification.Show(config: { [string]: any })
    return Notification.new(config)
end

function Notification.Info(title: string, message: string, duration: number?)
    return Notification.new({
        Title = title,
        Message = message,
        Type = "Info",
        Duration = duration or 3,
    })
end

function Notification.Success(title: string, message: string, duration: number?)
    return Notification.new({
        Title = title,
        Message = message,
        Type = "Success",
        Duration = duration or 3,
    })
end

function Notification.Warning(title: string, message: string, duration: number?)
    return Notification.new({
        Title = title,
        Message = message,
        Type = "Warning",
        Duration = duration or 4,
    })
end

function Notification.Error(title: string, message: string, duration: number?)
    return Notification.new({
        Title = title,
        Message = message,
        Type = "Error",
        Duration = duration or 5,
    })
end

return Notification
