--[[
    ESP Feature - HealthBar
    
    Dynamic health bar with color transitions (green -> yellow -> red).
    Supports Left/Right/Bottom/Top positioning relative to the box.
    Optional numeric HP text display.
]]

local HealthBar = {}
HealthBar.__index = HealthBar

local Renderer = require(script.Parent.Parent.Core.Renderer)
local Utils = _G.Anihilation and _G.Anihilation.Utils

export type HealthBarConfig = {
    Enabled: boolean,
    Position: "Left" | "Right" | "Bottom" | "Top",
    Color: Color3,
    Width: number,
    Outline: boolean,
    OutlineColor: Color3,
    ShowNumeric: boolean,
    NumericColor: Color3,
    NumericFont: number,
    NumericSize: number,
}

local DEFAULT_CONFIG: HealthBarConfig = {
    Enabled = true,
    Position = "Left",
    Color = Color3.fromRGB(0, 255, 0),
    Width = 4,
    Outline = true,
    OutlineColor = Color3.fromRGB(0, 0, 0),
    ShowNumeric = false,
    NumericColor = Color3.fromRGB(255, 255, 255),
    NumericFont = 2,
    NumericSize = 12,
}

function HealthBar.new(parent: any, config: HealthBarConfig?): HealthBar
    local self = setmetatable({}, HealthBar)
    
    self.Parent = parent
    self.Config = config or table.clone(DEFAULT_CONFIG)
    self.Enabled = self.Config.Enabled
    
    -- Main bar fill
    self.Bar = Renderer.Get("Square")
    self.Bar.Filled = true
    
    -- Background / outline bar
    self.Outline = Renderer.Get("Square")
    self.Outline.Filled = true
    
    -- Numeric text
    self.Text = Renderer.Get("Text")
    
    return self
end

--[[
    Get dynamic health color: green (full) -> yellow (half) -> red (empty).
]]
local function GetHealthColor(health: number, maxHealth: number): Color3
    if Utils and Utils.Color.FromHealth then
        return Utils.Color.FromHealth(health, maxHealth)
    end
    
    local ratio = math.clamp(health / maxHealth, 0, 1)
    return Color3.fromRGB(
        math.floor(255 * (1 - ratio)),
        math.floor(255 * ratio),
        0
    )
end

--[[
    Calculate 2D screen bounds from a PlayerData table.
]]
local function Get2DBounds(data): (Vector2?, Vector2?, number?, number?)
    local character = data.Character
    if not character then return nil end
    
    local minPos, maxPos
    if Utils and Utils.Player.GetBoundingBox then
        minPos, maxPos = Utils.Player.GetBoundingBox(character)
    else
        local parts = {}
        for _, part in ipairs(character:GetDescendants()) do
            if part:IsA("BasePart") then
                table.insert(parts, part)
            end
        end
        
        if #parts == 0 then return nil end
        
        minPos = Vector3.new(math.huge, math.huge, math.huge)
        maxPos = Vector3.new(-math.huge, -math.huge, -math.huge)
        
        local camera = workspace.CurrentCamera
        for _, part in ipairs(parts) do
            local cframe = part.CFrame
            local size = part.Size
            for dx = -1, 1, 2 do
                for dy = -1, 1, 2 do
                    for dz = -1, 1, 2 do
                        local corner = cframe * CFrame.new(size.X/2 * dx, size.Y/2 * dy, size.Z/2 * dz)
                        local screenPos = camera:WorldToViewportPoint(corner.Position)
                        minPos = Vector3.new(
                            math.min(minPos.X, screenPos.X),
                            math.min(minPos.Y, screenPos.Y),
                            0
                        )
                        maxPos = Vector3.new(
                            math.max(maxPos.X, screenPos.X),
                            math.max(maxPos.Y, screenPos.Y),
                            0
                        )
                    end
                end
            end
        end
    end
    
    if not minPos or not maxPos then return nil end
    
    local topLeft = Vector2.new(minPos.X, minPos.Y)
    local bottomRight = Vector2.new(maxPos.X, maxPos.Y)
    local width = bottomRight.X - topLeft.X
    local height = bottomRight.Y - topLeft.Y
    
    local viewportSize = workspace.CurrentCamera.ViewportSize
    if bottomRight.X < 0 or topLeft.X > viewportSize.X or bottomRight.Y < 0 or topLeft.Y > viewportSize.Y then
        return nil
    end
    
    return topLeft, bottomRight, width, height
end

function HealthBar:Update(data)
    if not self.Enabled or not data or not data.OnScreen then
        self.Bar.Visible = false
        self.Outline.Visible = false
        self.Text.Visible = false
        return
    end
    
    local topLeft, bottomRight, width, height = Get2DBounds(data)
    if not topLeft then
        self.Bar.Visible = false
        self.Outline.Visible = false
        self.Text.Visible = false
        return
    end
    
    local health = data.Health
    local maxHealth = data.MaxHealth
    local ratio = math.clamp(health / maxHealth, 0, 1)
    local barColor = GetHealthColor(health, maxHealth)
    
    local position = self.Config.Position
    local barWidth = self.Config.Width
    local padding = 2
    
    local barX, barY, barW, barH
    
    if position == "Left" then
        barX = topLeft.X - barWidth - padding
        barY = topLeft.Y
        barW = barWidth
        barH = height
        
        -- Fill from bottom to top
        local fillHeight = math.max(barH * ratio, 1)
        self.Bar.Position = Vector2.new(barX, barY + (barH - fillHeight))
        self.Bar.Size = Vector2.new(barW, fillHeight)
        
    elseif position == "Right" then
        barX = bottomRight.X + padding
        barY = topLeft.Y
        barW = barWidth
        barH = height
        
        local fillHeight = math.max(barH * ratio, 1)
        self.Bar.Position = Vector2.new(barX, barY + (barH - fillHeight))
        self.Bar.Size = Vector2.new(barW, fillHeight)
        
    elseif position == "Bottom" then
        barX = topLeft.X
        barY = bottomRight.Y + padding
        barW = width
        barH = barWidth
        
        local fillWidth = math.max(barW * ratio, 1)
        self.Bar.Position = Vector2.new(barX, barY)
        self.Bar.Size = Vector2.new(fillWidth, barH)
        
    else -- Top
        barX = topLeft.X
        barY = topLeft.Y - barWidth - padding
        barW = width
        barH = barWidth
        
        local fillWidth = math.max(barW * ratio, 1)
        self.Bar.Position = Vector2.new(barX, barY)
        self.Bar.Size = Vector2.new(fillWidth, barH)
    end
    
    self.Bar.Color = barColor
    self.Bar.Transparency = 0
    self.Bar.Visible = true
    
    -- Outline / background
    if self.Config.Outline then
        self.Outline.Position = Vector2.new(barX - 1, barY - 1)
        self.Outline.Size = Vector2.new(barW + 2, barH + 2)
        self.Outline.Color = self.Config.OutlineColor
        self.Outline.Transparency = 0.5
        self.Outline.Visible = true
    else
        self.Outline.Visible = false
    end
    
    -- Numeric text
    if self.Config.ShowNumeric then
        local text = string.format("%d", math.floor(health))
        self.Text.Text = text
        self.Text.Color = self.Config.NumericColor
        self.Text.Size = self.Config.NumericSize
        self.Text.Font = self.Config.NumericFont
        self.Text.Outline = true
        self.Text.Center = true
        
        if position == "Left" then
            self.Text.Position = Vector2.new(barX + barW / 2, barY - 12)
        elseif position == "Right" then
            self.Text.Position = Vector2.new(barX + barW / 2, barY - 12)
        elseif position == "Bottom" then
            self.Text.Position = Vector2.new(barX + barW / 2, barY + barH + 2)
        else
            self.Text.Position = Vector2.new(barX + barW / 2, barY - 14)
        end
        
        self.Text.Visible = true
    else
        self.Text.Visible = false
    end
end

function HealthBar:SetEnabled(enabled: boolean)
    self.Enabled = enabled
    if not enabled then
        self.Bar.Visible = false
        self.Outline.Visible = false
        self.Text.Visible = false
    end
end

function HealthBar:SetColor(color: Color3)
    self.Config.Color = color
end

function HealthBar:SetWidth(width: number)
    self.Config.Width = width
end

function HealthBar:SetShowNumeric(show: boolean)
    self.Config.ShowNumeric = show
end

function HealthBar:Destroy()
    Renderer.Release(self.Bar)
    Renderer.Release(self.Outline)
    Renderer.Release(self.Text)
    table.clear(self)
end

return HealthBar
