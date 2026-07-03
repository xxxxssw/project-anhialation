--[[
    ESP Feature - CornerBox
    
    Corner-only ESP using L-shaped corners for a cleaner look.
    Each corner consists of two short lines (horizontal + vertical).
]]

local CornerBox = {}
CornerBox.__index = CornerBox

local Renderer = require(script.Parent.Parent.Core.Renderer)
local Utils = _G.Anihilation and _G.Anihilation.Utils

export type CornerBoxConfig = {
    Enabled: boolean,
    Color: Color3,
    Thickness: number,
    Transparency: number,
    CornerLength: number, -- Percentage of edge length (0-1)
    UseTeamColor: boolean,
    EnemyColor: Color3,
    TeamColor: Color3,
}

local DEFAULT_CONFIG: CornerBoxConfig = {
    Enabled = true,
    Color = Color3.fromRGB(255, 255, 255),
    Thickness = 1,
    Transparency = 0,
    CornerLength = 0.25,
    UseTeamColor = false,
    EnemyColor = Color3.fromRGB(255, 50, 50),
    TeamColor = Color3.fromRGB(50, 255, 50),
}

function CornerBox.new(parent: any, config: CornerBoxConfig?): CornerBox
    local self = setmetatable({}, CornerBox)
    
    self.Parent = parent
    self.Config = config or table.clone(DEFAULT_CONFIG)
    self.Enabled = self.Config.Enabled
    
    -- 8 lines: 2 per corner (horizontal + vertical)
    self.Lines = {}
    for i = 1, 8 do
        self.Lines[i] = Renderer.Get("Line")
    end
    
    return self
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

function CornerBox:Update(data)
    if not self.Enabled or not data or not data.OnScreen then
        Renderer.BatchSetVisible(self.Lines, false)
        return
    end
    
    local topLeft, bottomRight, width, height = Get2DBounds(data)
    if not topLeft then
        Renderer.BatchSetVisible(self.Lines, false)
        return
    end
    
    local color = self.Config.Color
    if self.Config.UseTeamColor then
        color = data.IsEnemy and self.Config.EnemyColor or self.Config.TeamColor
    end
    
    local thickness = self.Config.Thickness
    local transparency = self.Config.Transparency
    local cornerLength = math.clamp(self.Config.CornerLength, 0.05, 1)
    
    local hLen = math.max(width * cornerLength, 5)
    local vLen = math.max(height * cornerLength, 5)
    
    -- Top-left corner
    self.Lines[1].From = topLeft
    self.Lines[1].To = Vector2.new(topLeft.X + hLen, topLeft.Y)
    self.Lines[2].From = topLeft
    self.Lines[2].To = Vector2.new(topLeft.X, topLeft.Y + vLen)
    
    -- Top-right corner
    self.Lines[3].From = Vector2.new(bottomRight.X - hLen, topLeft.Y)
    self.Lines[3].To = Vector2.new(bottomRight.X, topLeft.Y)
    self.Lines[4].From = Vector2.new(bottomRight.X, topLeft.Y)
    self.Lines[4].To = Vector2.new(bottomRight.X, topLeft.Y + vLen)
    
    -- Bottom-left corner
    self.Lines[5].From = Vector2.new(topLeft.X, bottomRight.Y - vLen)
    self.Lines[5].To = Vector2.new(topLeft.X, bottomRight.Y)
    self.Lines[6].From = Vector2.new(topLeft.X, bottomRight.Y)
    self.Lines[6].To = Vector2.new(topLeft.X + hLen, bottomRight.Y)
    
    -- Bottom-right corner
    self.Lines[7].From = Vector2.new(bottomRight.X - hLen, bottomRight.Y)
    self.Lines[7].To = bottomRight
    self.Lines[8].From = Vector2.new(bottomRight.X, bottomRight.Y - vLen)
    self.Lines[8].To = Vector2.new(bottomRight.X, bottomRight.Y)
    
    -- Apply shared properties
    for _, line in ipairs(self.Lines) do
        line.Color = color
        line.Thickness = thickness
        line.Transparency = transparency
        line.Visible = true
    end
end

function CornerBox:SetEnabled(enabled: boolean)
    self.Enabled = enabled
    if not enabled then
        Renderer.BatchSetVisible(self.Lines, false)
    end
end

function CornerBox:SetColor(color: Color3)
    self.Config.Color = color
end

function CornerBox:SetThickness(thickness: number)
    self.Config.Thickness = thickness
end

function CornerBox:SetTransparency(transparency: number)
    self.Config.Transparency = transparency
end

function CornerBox:Destroy()
    for _, line in ipairs(self.Lines) do
        Renderer.Release(line)
    end
    table.clear(self)
end

return CornerBox
