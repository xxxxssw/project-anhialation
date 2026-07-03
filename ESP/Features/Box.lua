--[[
    ESP Feature - Box
    
    2D bounding box ESP with filled/unfilled options and outline.
    Calculates 2D bounds from the character's world bounding box.
]]

local Box = {}
Box.__index = Box

local Renderer = require(script.Parent.Parent.Core.Renderer)
local Utils = _G.Anihilation and _G.Anihilation.Utils

export type BoxConfig = {
    Enabled: boolean,
    Color: Color3,
    Filled: boolean,
    FillColor: Color3,
    FillTransparency: number,
    Thickness: number,
    Transparency: number,
    UseTeamColor: boolean,
    EnemyColor: Color3,
    TeamColor: Color3,
}

local DEFAULT_CONFIG: BoxConfig = {
    Enabled = true,
    Color = Color3.fromRGB(255, 255, 255),
    Filled = false,
    FillColor = Color3.fromRGB(255, 255, 255),
    FillTransparency = 0.5,
    Thickness = 1,
    Transparency = 0,
    UseTeamColor = false,
    EnemyColor = Color3.fromRGB(255, 50, 50),
    TeamColor = Color3.fromRGB(50, 255, 50),
}

--[[
    Create a new Box ESP feature.
]]
function Box.new(parent: any, config: BoxConfig?): Box
    local self = setmetatable({}, Box)
    
    self.Parent = parent
    self.Config = config or table.clone(DEFAULT_CONFIG)
    self.Enabled = self.Config.Enabled
    
    -- Drawing objects: 4 lines for outline, 1 square for fill
    self.Lines = {
        Top = Renderer.Get("Line"),
        Bottom = Renderer.Get("Line"),
        Left = Renderer.Get("Line"),
        Right = Renderer.Get("Line"),
    }
    
    self.Fill = Renderer.Get("Square")
    self.Fill.Filled = true
    
    return self
end

--[[
    Calculate 2D screen bounds from a PlayerData table.
    Returns topLeft, bottomRight, width, height, or nil if off-screen.
]]
local function Get2DBounds(data): (Vector2?, Vector2?, number?, number?)
    local character = data.Character
    if not character then return nil end
    
    local minPos, maxPos
    if Utils and Utils.Player.GetBoundingBox then
        minPos, maxPos = Utils.Player.GetBoundingBox(character)
    else
        -- Fallback: iterate parts manually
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
    
    -- Cull if completely off-screen
    local viewportSize = workspace.CurrentCamera.ViewportSize
    if bottomRight.X < 0 or topLeft.X > viewportSize.X or bottomRight.Y < 0 or topLeft.Y > viewportSize.Y then
        return nil
    end
    
    return topLeft, bottomRight, width, height
end

--[[
    Update the box for the given PlayerData.
]]
function Box:Update(data)
    if not self.Enabled or not data or not data.OnScreen then
        Renderer.BatchSetVisible({self.Lines.Top, self.Lines.Bottom, self.Lines.Left, self.Lines.Right, self.Fill}, false)
        return
    end
    
    local topLeft, bottomRight, width, height = Get2DBounds(data)
    if not topLeft then
        Renderer.BatchSetVisible({self.Lines.Top, self.Lines.Bottom, self.Lines.Left, self.Lines.Right, self.Fill}, false)
        return
    end
    
    -- Determine color
    local color = self.Config.Color
    if self.Config.UseTeamColor then
        color = data.IsEnemy and self.Config.EnemyColor or self.Config.TeamColor
    end
    
    local thickness = self.Config.Thickness
    local transparency = self.Config.Transparency
    
    -- Top line
    self.Lines.Top.From = topLeft
    self.Lines.Top.To = Vector2.new(bottomRight.X, topLeft.Y)
    self.Lines.Top.Color = color
    self.Lines.Top.Thickness = thickness
    self.Lines.Top.Transparency = transparency
    self.Lines.Top.Visible = true
    
    -- Bottom line
    self.Lines.Bottom.From = Vector2.new(topLeft.X, bottomRight.Y)
    self.Lines.Bottom.To = bottomRight
    self.Lines.Bottom.Color = color
    self.Lines.Bottom.Thickness = thickness
    self.Lines.Bottom.Transparency = transparency
    self.Lines.Bottom.Visible = true
    
    -- Left line
    self.Lines.Left.From = topLeft
    self.Lines.Left.To = Vector2.new(topLeft.X, bottomRight.Y)
    self.Lines.Left.Color = color
    self.Lines.Left.Thickness = thickness
    self.Lines.Left.Transparency = transparency
    self.Lines.Left.Visible = true
    
    -- Right line
    self.Lines.Right.From = Vector2.new(bottomRight.X, topLeft.Y)
    self.Lines.Right.To = bottomRight
    self.Lines.Right.Color = color
    self.Lines.Right.Thickness = thickness
    self.Lines.Right.Transparency = transparency
    self.Lines.Right.Visible = true
    
    -- Fill
    if self.Config.Filled then
        self.Fill.Position = topLeft
        self.Fill.Size = Vector2.new(width, height)
        self.Fill.Color = self.Config.FillColor
        self.Fill.Transparency = self.Config.FillTransparency
        self.Fill.Visible = true
    else
        self.Fill.Visible = false
    end
end

function Box:SetEnabled(enabled: boolean)
    self.Enabled = enabled
    if not enabled then
        Renderer.BatchSetVisible({self.Lines.Top, self.Lines.Bottom, self.Lines.Left, self.Lines.Right, self.Fill}, false)
    end
end

function Box:SetColor(color: Color3)
    self.Config.Color = color
end

function Box:SetFilled(filled: boolean)
    self.Config.Filled = filled
end

function Box:SetThickness(thickness: number)
    self.Config.Thickness = thickness
end

function Box:SetTransparency(transparency: number)
    self.Config.Transparency = transparency
end

function Box:Destroy()
    Renderer.Release(self.Lines.Top)
    Renderer.Release(self.Lines.Bottom)
    Renderer.Release(self.Lines.Left)
    Renderer.Release(self.Lines.Right)
    Renderer.Release(self.Fill)
    table.clear(self)
end

return Box
