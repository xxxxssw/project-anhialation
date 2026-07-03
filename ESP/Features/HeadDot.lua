--[[
    ESP Feature - HeadDot
    
    Small circle/dot drawn on the player's head position.
    Supports filled/unfilled and distance-based radius scaling.
]]

local HeadDot = {}
HeadDot.__index = HeadDot

local Renderer = require(script.Parent.Parent.Core.Renderer)
local Utils = _G.Anihilation and _G.Anihilation.Utils

export type HeadDotConfig = {
    Enabled: boolean,
    Color: Color3,
    Filled: boolean,
    Radius: number,
    Thickness: number,
    Transparency: number,
    ScaleWithDistance: boolean,
    BaseDistance: number,
    UseTeamColor: boolean,
    EnemyColor: Color3,
    TeamColor: Color3,
}

local DEFAULT_CONFIG: HeadDotConfig = {
    Enabled = true,
    Color = Color3.fromRGB(255, 255, 255),
    Filled = true,
    Radius = 4,
    Thickness = 1,
    Transparency = 0,
    ScaleWithDistance = true,
    BaseDistance = 50,
    UseTeamColor = false,
    EnemyColor = Color3.fromRGB(255, 50, 50),
    TeamColor = Color3.fromRGB(50, 255, 50),
}

function HeadDot.new(parent: any, config: HeadDotConfig?): HeadDot
    local self = setmetatable({}, HeadDot)
    
    self.Parent = parent
    self.Config = config or table.clone(DEFAULT_CONFIG)
    self.Enabled = self.Config.Enabled
    
    self.Circle = Renderer.Get("Circle")
    self.Circle.NumSides = 12
    
    return self
end

function HeadDot:Update(data)
    if not self.Enabled or not data or not data.OnScreen then
        self.Circle.Visible = false
        return
    end
    
    local head = data.Head
    if not head then
        self.Circle.Visible = false
        return
    end
    
    local camera = workspace.CurrentCamera
    local screenPos = camera:WorldToViewportPoint(head.Position)
    
    if screenPos.Z <= 0 then
        self.Circle.Visible = false
        return
    end
    
    local color = self.Config.Color
    if self.Config.UseTeamColor then
        color = data.IsEnemy and self.Config.EnemyColor or self.Config.TeamColor
    end
    
    local radius = self.Config.Radius
    
    -- Scale radius with distance for consistent screen size
    if self.Config.ScaleWithDistance then
        local distance = math.max(data.Distance, 1)
        local baseDist = self.Config.BaseDistance
        radius = radius * (baseDist / distance)
        radius = math.clamp(radius, 2, 20)
    end
    
    self.Circle.Position = Vector2.new(screenPos.X, screenPos.Y)
    self.Circle.Radius = radius
    self.Circle.Color = color
    self.Circle.Thickness = self.Config.Thickness
    self.Circle.Transparency = self.Config.Transparency
    self.Circle.Filled = self.Config.Filled
    self.Circle.Visible = true
end

function HeadDot:SetEnabled(enabled: boolean)
    self.Enabled = enabled
    if not enabled then
        self.Circle.Visible = false
    end
end

function HeadDot:SetColor(color: Color3)
    self.Config.Color = color
end

function HeadDot:SetFilled(filled: boolean)
    self.Config.Filled = filled
end

function HeadDot:SetRadius(radius: number)
    self.Config.Radius = radius
end

function HeadDot:SetThickness(thickness: number)
    self.Config.Thickness = thickness
end

function HeadDot:Destroy()
    Renderer.Release(self.Circle)
    table.clear(self)
end

return HeadDot
