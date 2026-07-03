--[[
    ESP Feature - Snapline
    
    Lines from a configurable screen origin to the target center.
    Origin options: Bottom, Center, Mouse.
]]

local Snapline = {}
Snapline.__index = Snapline

local Renderer = require(script.Parent.Parent.Core.Renderer)
local Utils = _G.Anihilation and _G.Anihilation.Utils

export type SnaplineConfig = {
    Enabled: boolean,
    Color: Color3,
    Thickness: number,
    Transparency: number,
    Origin: "Bottom" | "Center" | "Mouse",
    UseTeamColor: boolean,
    EnemyColor: Color3,
    TeamColor: Color3,
}

local DEFAULT_CONFIG: SnaplineConfig = {
    Enabled = true,
    Color = Color3.fromRGB(255, 255, 255),
    Thickness = 1,
    Transparency = 0,
    Origin = "Bottom",
    UseTeamColor = false,
    EnemyColor = Color3.fromRGB(255, 50, 50),
    TeamColor = Color3.fromRGB(50, 255, 50),
}

function Snapline.new(parent: any, config: SnaplineConfig?): Snapline
    local self = setmetatable({}, Snapline)
    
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

function Snapline:Update(data)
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
    
    self.Line.From = origin
    self.Line.To = targetPos
    self.Line.Color = color
    self.Line.Thickness = self.Config.Thickness
    self.Line.Transparency = self.Config.Transparency
    self.Line.Visible = true
end

function Snapline:SetEnabled(enabled: boolean)
    self.Enabled = enabled
    if not enabled then
        self.Line.Visible = false
    end
end

function Snapline:SetColor(color: Color3)
    self.Config.Color = color
end

function Snapline:SetThickness(thickness: number)
    self.Config.Thickness = thickness
end

function Snapline:SetTransparency(transparency: number)
    self.Config.Transparency = transparency
end

function Snapline:SetOrigin(origin: "Bottom" | "Center" | "Mouse")
    self.Config.Origin = origin
end

function Snapline:Destroy()
    Renderer.Release(self.Line)
    table.clear(self)
end

return Snapline
