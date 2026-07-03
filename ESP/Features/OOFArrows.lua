--[[
    ESP Feature - OOFArrows
    
    Off-screen arrows that appear at the screen edge pointing toward
    targets that are outside the camera view. Arrow size can scale
    with distance.
]]

local OOFArrows = {}
OOFArrows.__index = OOFArrows

local Renderer = require(script.Parent.Parent.Core.Renderer)
local Utils = _G.Anihilation and _G.Anihilation.Utils

export type OOFArrowsConfig = {
    Enabled: boolean,
    Color: Color3,
    Size: number,
    Radius: number,
    Thickness: number,
    Transparency: number,
    ShowDistance: boolean,
    DistanceColor: Color3,
    DistanceSize: number,
    UseTeamColor: boolean,
    EnemyColor: Color3,
    TeamColor: Color3,
}

local DEFAULT_CONFIG: OOFArrowsConfig = {
    Enabled = true,
    Color = Color3.fromRGB(255, 255, 255),
    Size = 12,
    Radius = 80,
    Thickness = 2,
    Transparency = 0,
    ShowDistance = false,
    DistanceColor = Color3.fromRGB(200, 200, 200),
    DistanceSize = 10,
    UseTeamColor = false,
    EnemyColor = Color3.fromRGB(255, 50, 50),
    TeamColor = Color3.fromRGB(50, 255, 50),
}

function OOFArrows.new(parent: any, config: OOFArrowsConfig?): OOFArrows
    local self = setmetatable({}, OOFArrows)
    
    self.Parent = parent
    self.Config = config or table.clone(DEFAULT_CONFIG)
    self.Enabled = self.Config.Enabled
    
    -- 3 lines forming an arrowhead
    self.Lines = {
        Renderer.Get("Line"),
        Renderer.Get("Line"),
        Renderer.Get("Line"),
    }
    
    self.Text = Renderer.Get("Text")
    
    return self
end

--[[
    Calculate the screen-edge position and angle for an off-screen target.
    Returns: screenPos (Vector2), angle (number in radians), onScreen (boolean)
]]
local function GetArrowData(targetPos: Vector3): (Vector2, number, boolean)
    local camera = workspace.CurrentCamera
    local viewport = camera.ViewportSize
    local center = Vector2.new(viewport.X / 2, viewport.Y / 2)
    
    local screenPos, onScreen = camera:WorldToViewportPoint(targetPos)
    local screenV2 = Vector2.new(screenPos.X, screenPos.Y)
    
    if onScreen then
        return screenV2, 0, true
    end
    
    -- Direction from center to target on screen
    local dir = screenV2 - center
    local angle = math.atan2(dir.Y, dir.X)
    
    -- Clamp to screen edge using the radius
    local edgeX = math.clamp(screenV2.X, 0, viewport.X)
    local edgeY = math.clamp(screenV2.Y, 0, viewport.Y)
    
    return Vector2.new(edgeX, edgeY), angle, false
end

function OOFArrows:Update(data)
    if not self.Enabled or not data then
        Renderer.BatchSetVisible(self.Lines, false)
        self.Text.Visible = false
        return
    end
    
    local rootPart = data.RootPart
    if not rootPart then
        Renderer.BatchSetVisible(self.Lines, false)
        self.Text.Visible = false
        return
    end
    
    local arrowPos, angle, onScreen = GetArrowData(rootPart.Position)
    
    -- Only show when OFF screen
    if onScreen then
        Renderer.BatchSetVisible(self.Lines, false)
        self.Text.Visible = false
        return
    end
    
    local color = self.Config.Color
    if self.Config.UseTeamColor then
        color = data.IsEnemy and self.Config.EnemyColor or self.Config.TeamColor
    end
    
    local size = self.Config.Size
    local radius = self.Config.Radius
    local thickness = self.Config.Thickness
    local transparency = self.Config.Transparency
    
    -- Calculate arrowhead points (triangle pointing toward target)
    local tip = arrowPos + Vector2.new(math.cos(angle), math.sin(angle)) * size
    local baseLeft = arrowPos + Vector2.new(math.cos(angle + 2.5), math.sin(angle + 2.5)) * (size * 0.6)
    local baseRight = arrowPos + Vector2.new(math.cos(angle - 2.5), math.sin(angle - 2.5)) * (size * 0.6)
    
    self.Lines[1].From = tip
    self.Lines[1].To = baseLeft
    self.Lines[1].Color = color
    self.Lines[1].Thickness = thickness
    self.Lines[1].Transparency = transparency
    self.Lines[1].Visible = true
    
    self.Lines[2].From = tip
    self.Lines[2].To = baseRight
    self.Lines[2].Color = color
    self.Lines[2].Thickness = thickness
    self.Lines[2].Transparency = transparency
    self.Lines[2].Visible = true
    
    self.Lines[3].From = baseLeft
    self.Lines[3].To = baseRight
    self.Lines[3].Color = color
    self.Lines[3].Thickness = thickness
    self.Lines[3].Transparency = transparency
    self.Lines[3].Visible = true
    
    -- Distance text
    if self.Config.ShowDistance then
        self.Text.Text = string.format("%.0f", data.Distance)
        self.Text.Position = arrowPos + Vector2.new(0, size + 2)
        self.Text.Color = self.Config.DistanceColor
        self.Text.Size = self.Config.DistanceSize
        self.Text.Font = 2
        self.Text.Center = true
        self.Text.Outline = true
        self.Text.Visible = true
    else
        self.Text.Visible = false
    end
end

function OOFArrows:SetEnabled(enabled: boolean)
    self.Enabled = enabled
    if not enabled then
        Renderer.BatchSetVisible(self.Lines, false)
        self.Text.Visible = false
    end
end

function OOFArrows:SetColor(color: Color3)
    self.Config.Color = color
end

function OOFArrows:SetSize(size: number)
    self.Config.Size = size
end

function OOFArrows:SetRadius(radius: number)
    self.Config.Radius = radius
end

function OOFArrows:Destroy()
    for _, line in ipairs(self.Lines) do
        Renderer.Release(line)
    end
    Renderer.Release(self.Text)
    table.clear(self)
end

return OOFArrows
