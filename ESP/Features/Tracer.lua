--[[
    ESP Feature - Tracer
    
    Similar to snaplines but with a different visual style.
    Draws a line from screen bottom/center to the target with optional
    fading or thickness variation based on distance.
]]

local Tracer = {}
Tracer.__index = Tracer

local Renderer = require(script.Parent.Parent.Core.Renderer)
local Utils = _G.Anihilation and _G.Anihilation.Utils

export type TracerConfig = {
    Enabled: boolean,
    Color: Color3,
    Thickness: number,
    Transparency: number,
    Origin: "Bottom" | "Center" | "Mouse",
    FadeWithDistance: boolean,
    MaxFadeDistance: number,
    UseTeamColor: boolean,
    EnemyColor: Color3,
    TeamColor: Color3,
}

local DEFAULT_CONFIG: TracerConfig = {
    Enabled = true,
    Color = Color3.fromRGB(255, 255, 255),
    Thickness = 1,
    Transparency = 0,
    Origin = "Bottom",
    FadeWithDistance = false,
    MaxFadeDistance = 500,
    UseTeamColor = false,
    EnemyColor = Color3.fromRGB(255, 50, 50),
    TeamColor = Color3.fromRGB(50, 255, 50),
}

function Tracer.new(parent: any, config: TracerConfig?): Tracer
    local self = setmetatable({}, Tracer)
    
    self.Parent = parent
    self.Config = config or table.clone(DEFAULT_CONFIG)
    self.Enabled = self.Config.Enabled
    
    self.Line = Renderer.Get("Line")
    
    return self
end

--[[
    Get the screen origin point based on config.
]]
local function GetOrigin(originType: string): Vector2
    local camera = workspace.CurrentCamera
    local viewport = camera.ViewportSize
    
    if originType == "Center" then
        return Vector2.new(viewport.X / 2, viewport.Y / 2)
    elseif originType == "Mouse" then
        if Utils and Utils.Input.GetMousePosition then
            return Utils.Input.GetMousePosition()
        else
            return Vector2.new(viewport.X / 2, viewport.Y / 2)
        end
    else -- Bottom
        return Vector2.new(viewport.X / 2, viewport.Y)
    end
end

function Tracer:Update(data)
    if not self.Enabled or not data or not data.OnScreen then
        self.Line.Visible = false
        return
    end
    
    local rootPart = data.RootPart
    if not rootPart then
        self.Line.Visible = false
        return
    end
    
    local camera = workspace.CurrentCamera
    local screenPos = camera:WorldToViewportPoint(rootPart.Position)
    
    if screenPos.Z <= 0 then
        self.Line.Visible = false
        return
    end
    
    local origin = GetOrigin(self.Config.Origin)
    local targetPos = Vector2.new(screenPos.X, screenPos.Y)
    
    local color = self.Config.Color
    if self.Config.UseTeamColor then
        color = data.IsEnemy and self.Config.EnemyColor or self.Config.TeamColor
    end
    
    local transparency = self.Config.Transparency
    local thickness = self.Config.Thickness
    
    -- Optional distance fade
    if self.Config.FadeWithDistance then
        local distance = data.Distance
        local maxDist = self.Config.MaxFadeDistance
        if distance > maxDist then
            self.Line.Visible = false
            return
        end
        local fade = distance / maxDist
        transparency = Utils and Utils.Lerp(transparency, 1, fade) or (transparency + (1 - transparency) * fade)
        thickness = math.max(1, thickness * (1 - fade * 0.5))
    end
    
    self.Line.From = origin
    self.Line.To = targetPos
    self.Line.Color = color
    self.Line.Thickness = thickness
    self.Line.Transparency = transparency
    self.Line.Visible = true
end

function Tracer:SetEnabled(enabled: boolean)
    self.Enabled = enabled
    if not enabled then
        self.Line.Visible = false
    end
end

function Tracer:SetColor(color: Color3)
    self.Config.Color = color
end

function Tracer:SetThickness(thickness: number)
    self.Config.Thickness = thickness
end

function Tracer:SetTransparency(transparency: number)
    self.Config.Transparency = transparency
end

function Tracer:SetOrigin(origin: "Bottom" | "Center" | "Mouse")
    self.Config.Origin = origin
end

function Tracer:Destroy()
    Renderer.Release(self.Line)
    table.clear(self)
end

return Tracer
