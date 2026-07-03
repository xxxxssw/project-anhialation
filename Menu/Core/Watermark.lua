--[[
    Anihilation Menu - Watermark
    Floating watermark with FPS/Ping/Time
    Top-right corner, draggable
]]

local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Styles = require(script.Parent.Parent.Theme.Styles)
local Colors = require(script.Parent.Parent.Theme.Colors)

local Watermark = {}
Watermark.__index = Watermark

function Watermark.new(config: { [string]: any })
    local self = setmetatable({}, Watermark)
    
    self.Theme = config.Theme or Colors.Get("Dark")
    self.Title = config.Title or "Anihilation"
    self.Version = config.Version or "v1.0"
    self.ShowFPS = config.ShowFPS ~= false
    self.ShowPing = config.ShowPing ~= false
    self.ShowTime = config.ShowTime ~= false
    self.Visible = true
    
    self.Connections = {}
    self.Objects = {}
    self.IsDragging = false
    
    self:Build()
    self:StartUpdateLoop()
    
    return self
end

function Watermark:Build()
    local theme = self.Theme
    
    self.ScreenGui = Instance.new("ScreenGui")
    self.ScreenGui.Name = "AnihilationWatermark"
    self.ScreenGui.ResetOnSpawn = false
    self.ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    self.ScreenGui.DisplayOrder = Styles.ZIndex.Watermark
    
    -- Try CoreGui, fall back to PlayerGui
    local success = pcall(function()
        self.ScreenGui.Parent = game:GetService("CoreGui")
    end)
    if not success then
        self.ScreenGui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
    end
    
    -- Main frame
    self.Frame = Instance.new("Frame")
    self.Frame.Name = "Watermark"
    self.Frame.Size = UDim2.new(0, 280, 0, 28)
    self.Frame.Position = UDim2.new(1, -300, 0, 12)
    self.Frame.BackgroundColor3 = theme.BackgroundSecondary
    self.Frame.BackgroundTransparency = Styles.Transparency.Heavy
    self.Frame.BorderSizePixel = 0
    self.Frame.Parent = self.ScreenGui
    
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, Styles.CornerRadius.Small)
    corner.Parent = self.Frame
    
    local stroke = Instance.new("UIStroke")
    stroke.Color = theme.Border
    stroke.Transparency = 0.6
    stroke.Thickness = 1
    stroke.Parent = self.Frame
    
    -- Accent line on left
    local accentLine = Instance.new("Frame")
    accentLine.Name = "AccentLine"
    accentLine.Size = UDim2.new(0, 2, 1, 0)
    accentLine.Position = UDim2.new(0, 0, 0, 0)
    accentLine.BackgroundColor3 = theme.Accent
    accentLine.BorderSizePixel = 0
    accentLine.Parent = self.Frame
    
    local accentCorner = Instance.new("UICorner")
    accentCorner.CornerRadius = UDim.new(0, 1)
    accentCorner.Parent = accentLine
    
    -- Text label
    self.TextLabel = Instance.new("TextLabel")
    self.TextLabel.Name = "Text"
    self.TextLabel.Size = UDim2.new(1, -12, 1, 0)
    self.TextLabel.Position = UDim2.new(0, 8, 0, 0)
    self.TextLabel.BackgroundTransparency = 1
    self.TextLabel.Text = self:BuildText()
    self.TextLabel.TextColor3 = theme.Foreground
    self.TextLabel.Font = theme.Font
    self.TextLabel.TextSize = Styles.FontSize.Small
    self.TextLabel.TextXAlignment = Enum.TextXAlignment.Left
    self.TextLabel.Parent = self.Frame
    
    table.insert(self.Objects, self.ScreenGui)
    table.insert(self.Objects, self.Frame)
    table.insert(self.Objects, self.TextLabel)
    
    -- Enable dragging
    self:EnableDragging()
end

function Watermark:BuildText(): string
    local parts = {self.Title, self.Version}
    
    if self.ShowFPS then
        local fps = math.floor(1 / (game:GetService("RunService").RenderStepped:Wait() or 0.016) + 0.5)
        -- Use a rolling average approach via cached value
        table.insert(parts, "FPS: " .. (self.LastFPS or "--"))
    end
    
    if self.ShowPing then
        local ping = math.floor(Players.LocalPlayer:GetNetworkPing() * 1000)
        table.insert(parts, "Ping: " .. ping .. "ms")
    end
    
    if self.ShowTime then
        table.insert(parts, os.date("%H:%M"))
    end
    
    return table.concat(parts, " | ")
end

function Watermark:StartUpdateLoop()
    local frameCount = 0
    local lastTick = tick()
    
    local updateConn = RunService.RenderStepped:Connect(function()
        frameCount += 1
        local now = tick()
        if now - lastTick >= 1 then
            self.LastFPS = frameCount
            frameCount = 0
            lastTick = now
        end
        
        -- Update text every ~0.5s to avoid flicker
        if now % 0.5 < 0.02 then
            self.TextLabel.Text = self:BuildText()
        end
    end)
    
    table.insert(self.Connections, updateConn)
end

function Watermark:EnableDragging()
    local inputService = game:GetService("UserInputService")
    
    local dragStartConn = self.Frame.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            self.IsDragging = true
            self.DragStart = input.Position
            self.StartPos = self.Frame.Position
        end
    end)
    
    local dragMoveConn = inputService.InputChanged:Connect(function(input)
        if self.IsDragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local delta = input.Position - self.DragStart
            self.Frame.Position = UDim2.new(
                self.StartPos.X.Scale, self.StartPos.X.Offset + delta.X,
                self.StartPos.Y.Scale, self.StartPos.Y.Offset + delta.Y
            )
        end
    end)
    
    local dragEndConn = inputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            self.IsDragging = false
        end
    end)
    
    table.insert(self.Connections, dragStartConn)
    table.insert(self.Connections, dragMoveConn)
    table.insert(self.Connections, dragEndConn)
end

function Watermark:SetVisible(visible: boolean)
    self.Visible = visible
    self.ScreenGui.Enabled = visible
end

function Watermark:Destroy()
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
    
    if self.ScreenGui then
        self.ScreenGui:Destroy()
    end
end

return Watermark
