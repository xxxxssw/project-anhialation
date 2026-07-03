--[[
    ESP Feature - Radar
    
    2D top-down minimap radar showing player positions relative to the local player.
    Uses ScreenGui + Frame instances for the radar background and dots.
    Rotates with the camera yaw.
]]

local Radar = {}
Radar.__index = Radar

local Utils = _G.Anihilation and _G.Anihilation.Utils

export type RadarConfig = {
    Enabled: boolean,
    Position: UDim2,
    Size: number,
    Range: number,
    BackgroundColor: Color3,
    BorderColor: Color3,
    EnemyColor: Color3,
    TeamColor: Color3,
    LocalPlayerColor: Color3,
    DotSize: number,
    ShowNames: boolean,
    BorderThickness: number,
    BackgroundTransparency: number,
}

local DEFAULT_CONFIG: RadarConfig = {
    Enabled = true,
    Position = UDim2.new(0, 20, 0, 20),
    Size = 200,
    Range = 400,
    BackgroundColor = Color3.fromRGB(20, 20, 20),
    BorderColor = Color3.fromRGB(100, 100, 100),
    EnemyColor = Color3.fromRGB(255, 50, 50),
    TeamColor = Color3.fromRGB(50, 255, 50),
    LocalPlayerColor = Color3.fromRGB(255, 255, 255),
    DotSize = 6,
    ShowNames = false,
    BorderThickness = 2,
    BackgroundTransparency = 0.3,
}

function Radar.new(parent: any, config: RadarConfig?): Radar
    local self = setmetatable({}, Radar)
    
    self.Parent = parent
    self.Config = config or table.clone(DEFAULT_CONFIG)
    self.Enabled = self.Config.Enabled
    
    -- Create ScreenGui for radar
    self.ScreenGui = Instance.new("ScreenGui")
    self.ScreenGui.Name = "ESP_Radar"
    self.ScreenGui.ResetOnSpawn = false
    self.ScreenGui.IgnoreGuiInset = true
    
    -- Main radar frame
    self.Frame = Instance.new("Frame")
    self.Frame.Name = "RadarFrame"
    self.Frame.Size = UDim2.new(0, self.Config.Size, 0, self.Config.Size)
    self.Frame.Position = self.Config.Position
    self.Frame.BackgroundColor3 = self.Config.BackgroundColor
    self.Frame.BackgroundTransparency = self.Config.BackgroundTransparency
    self.Frame.BorderSizePixel = 0
    self.Frame.Parent = self.ScreenGui
    
    -- Border
    local border = Instance.new("UIStroke")
    border.Color = self.Config.BorderColor
    border.Thickness = self.Config.BorderThickness
    border.Parent = self.Frame
    
    -- Corner radius
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 4)
    corner.Parent = self.Frame
    
    -- Center crosshair
    local crossX = Instance.new("Frame")
    crossX.Size = UDim2.new(1, 0, 0, 1)
    crossX.Position = UDim2.new(0, 0, 0.5, 0)
    crossX.BackgroundColor3 = Color3.fromRGB(100, 100, 100)
    crossX.BackgroundTransparency = 0.7
    crossX.BorderSizePixel = 0
    crossX.Parent = self.Frame
    
    local crossY = Instance.new("Frame")
    crossY.Size = UDim2.new(0, 1, 1, 0)
    crossY.Position = UDim2.new(0.5, 0, 0, 0)
    crossY.BackgroundColor3 = Color3.fromRGB(100, 100, 100)
    crossY.BackgroundTransparency = 0.7
    crossY.BorderSizePixel = 0
    crossY.Parent = self.Frame
    
    -- Local player arrow (center)
    self.LocalArrow = Instance.new("Frame")
    self.LocalArrow.Size = UDim2.new(0, self.Config.DotSize + 2, 0, self.Config.DotSize + 2)
    self.LocalArrow.BackgroundColor3 = self.Config.LocalPlayerColor
    self.LocalArrow.BorderSizePixel = 0
    self.LocalArrow.AnchorPoint = Vector2.new(0.5, 0.5)
    self.LocalArrow.Position = UDim2.new(0.5, 0, 0.5, 0)
    local arrowCorner = Instance.new("UICorner")
    arrowCorner.CornerRadius = UDim.new(1, 0)
    arrowCorner.Parent = self.LocalArrow
    self.LocalArrow.Parent = self.Frame
    
    -- Pool of dot frames for players
    self.Dots = {} :: { Frame }
    self.DotPool = {} :: { Frame }
    self.Names = {} :: { TextLabel }
    
    -- Parent ScreenGui
    local coreGui = game:GetService("CoreGui")
    local success, _ = pcall(function()
        self.ScreenGui.Parent = coreGui
    end)
    if not success then
        self.ScreenGui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
    end
    
    return self
end

--[[
    Get a dot frame from the pool or create a new one.
]]
function Radar:GetDot(): Frame
    if #self.DotPool > 0 then
        local dot = table.remove(self.DotPool)
        dot.Visible = true
        return dot
    end
    
    local dot = Instance.new("Frame")
    dot.Size = UDim2.new(0, self.Config.DotSize, 0, self.Config.DotSize)
    dot.BorderSizePixel = 0
    dot.AnchorPoint = Vector2.new(0.5, 0.5)
    
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = dot
    
    dot.Parent = self.Frame
    return dot
end

--[[
    Return a dot frame to the pool.
]]
function Radar:ReleaseDot(dot: Frame)
    dot.Visible = false
    table.insert(self.DotPool, dot)
end

--[[
    Get a name label from the pool or create a new one.
]]
function Radar:GetNameLabel(): TextLabel
    for _, label in ipairs(self.Names) do
        if not label.Visible then
            label.Visible = true
            return label
        end
    end
    
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(0, 60, 0, 12)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.SourceSans
    label.TextSize = 10
    label.TextStrokeTransparency = 0.5
    label.AnchorPoint = Vector2.new(0.5, 0)
    label.Parent = self.Frame
    
    table.insert(self.Names, label)
    return label
end

function Radar:Update(data)
    -- Radar updates are handled in batch via UpdateAll for efficiency
end

--[[
    Update the radar with all player data. Called from the main ESP loop.
]]
function Radar:UpdateAll(allPlayerData: { [Player]: any })
    if not self.Enabled then
        self.ScreenGui.Enabled = false
        return
    end
    
    self.ScreenGui.Enabled = true
    
    local camera = workspace.CurrentCamera
    local localPlayer = game:GetService("Players").LocalPlayer
    local localChar = localPlayer and localPlayer.Character
    local localRoot = localChar and (localChar:FindFirstChild("HumanoidRootPart") or localChar:FindFirstChild("Torso"))
    
    if not localRoot then
        -- Hide all dots if no local character
        for _, dot in ipairs(self.Dots) do
            self:ReleaseDot(dot)
        end
        table.clear(self.Dots)
        for _, label in ipairs(self.Names) do
            label.Visible = false
        end
        return
    end
    
    local localPos = localRoot.Position
    local localYaw = math.atan2(camera.CFrame.LookVector.X, camera.CFrame.LookVector.Z)
    local range = self.Config.Range
    local halfSize = self.Config.Size / 2
    
    -- Active dots tracker
    local activeDots = {}
    local dotIndex = 1
    
    for player, data in pairs(allPlayerData) do
        if player == localPlayer then continue end
        
        local rootPart = data.RootPart
        if not rootPart then continue end
        
        -- Relative position from local player
        local relative = rootPart.Position - localPos
        local dist = math.sqrt(relative.X * relative.X + relative.Z * relative.Z)
        
        if dist > range then continue end
        
        -- Rotate relative to camera yaw
        local angle = math.atan2(relative.X, relative.Z) - localYaw
        local screenDist = (dist / range) * halfSize
        
        local radarX = math.sin(angle) * screenDist
        local radarY = -math.cos(angle) * screenDist
        
        -- Clamp to radar bounds
        radarX = math.clamp(radarX, -halfSize + 5, halfSize - 5)
        radarY = math.clamp(radarY, -halfSize + 5, halfSize - 5)
        
        local dot = self.Dots[dotIndex]
        if not dot then
            dot = self:GetDot()
            self.Dots[dotIndex] = dot
        end
        
        dot.Position = UDim2.new(0.5, radarX, 0.5, radarY)
        dot.BackgroundColor3 = data.IsEnemy and self.Config.EnemyColor or self.Config.TeamColor
        dot.Visible = true
        
        if self.Config.ShowNames then
            local label = self:GetNameLabel()
            label.Text = player.Name
            label.Position = UDim2.new(0.5, radarX, 0.5, radarY + self.Config.DotSize)
            label.TextColor3 = data.IsEnemy and self.Config.EnemyColor or self.Config.TeamColor
            label.Visible = true
        end
        
        dotIndex += 1
    end
    
    -- Hide unused dots
    for i = dotIndex, #self.Dots do
        self:ReleaseDot(self.Dots[i])
        self.Dots[i] = nil
    end
    
    -- Hide unused names
    if not self.Config.ShowNames then
        for _, label in ipairs(self.Names) do
            label.Visible = false
        end
    else
        -- Only hide names beyond what we need
        local nameIndex = 1
        for _, data in pairs(allPlayerData) do
            if nameIndex >= dotIndex then
                -- Hide extra
                for i = nameIndex, #self.Names do
                    if self.Names[i] then
                        self.Names[i].Visible = false
                    end
                end
                break
            end
            nameIndex += 1
        end
    end
end

function Radar:SetEnabled(enabled: boolean)
    self.Enabled = enabled
    self.ScreenGui.Enabled = enabled
end

function Radar:SetPosition(position: UDim2)
    self.Config.Position = position
    self.Frame.Position = position
end

function Radar:SetSize(size: number)
    self.Config.Size = size
    self.Frame.Size = UDim2.new(0, size, 0, size)
end

function Radar:SetRange(range: number)
    self.Config.Range = range
end

function Radar:Destroy()
    self.ScreenGui:Destroy()
    table.clear(self)
end

return Radar
