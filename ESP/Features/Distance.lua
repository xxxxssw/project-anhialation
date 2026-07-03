--[[
    ESP Feature - Distance
    
    Shows the distance to a target in studs, updating every frame.
    Positioned near the name tag or bottom of the box.
]]

local Distance = {}
Distance.__index = Distance

local Renderer = require(script.Parent.Parent.Core.Renderer)

export type DistanceConfig = {
    Enabled: boolean,
    Color: Color3,
    Font: number,
    Size: number,
    Outline: boolean,
    OutlineColor: Color3,
    Position: "Bottom" | "Top" | "Right" | "Left",
    Offset: number,
    Suffix: string,
}

local DEFAULT_CONFIG: DistanceConfig = {
    Enabled = true,
    Color = Color3.fromRGB(200, 200, 200),
    Font = 2,
    Size = 11,
    Outline = true,
    OutlineColor = Color3.fromRGB(0, 0, 0),
    Position = "Bottom",
    Offset = 2,
    Suffix = " studs",
}

function Distance.new(parent: any, config: DistanceConfig?): Distance
    local self = setmetatable({}, Distance)
    
    self.Parent = parent
    self.Config = config or table.clone(DEFAULT_CONFIG)
    self.Enabled = self.Config.Enabled
    
    self.Text = Renderer.Get("Text")
    
    return self
end

function Distance:Update(data)
    if not self.Enabled or not data or not data.OnScreen then
        self.Text.Visible = false
        return
    end
    
    local rootPart = data.RootPart
    if not rootPart then
        self.Text.Visible = false
        return
    end
    
    local camera = workspace.CurrentCamera
    local screenPos = camera:WorldToViewportPoint(rootPart.Position)
    
    if screenPos.Z <= 0 then
        self.Text.Visible = false
        return
    end
    
    local position = self.Config.Position
    local offset = self.Config.Offset
    local posX, posY = screenPos.X, screenPos.Y
    
    if position == "Bottom" then
        posY = posY + 20
    elseif position == "Top" then
        posY = posY - offset - 10
    elseif position == "Right" then
        posX = posX + offset + 20
    elseif position == "Left" then
        posX = posX - offset - 20
    end
    
    local distanceText = string.format("%.0f%s", data.Distance, self.Config.Suffix)
    
    self.Text.Text = distanceText
    self.Text.Position = Vector2.new(posX, posY)
    self.Text.Size = self.Config.Size
    self.Text.Font = self.Config.Font
    self.Text.Color = self.Config.Color
    self.Text.Center = true
    self.Text.Outline = self.Config.Outline
    self.Text.OutlineColor = self.Config.OutlineColor
    self.Text.Visible = true
end

function Distance:SetEnabled(enabled: boolean)
    self.Enabled = enabled
    if not enabled then
        self.Text.Visible = false
    end
end

function Distance:SetColor(color: Color3)
    self.Config.Color = color
end

function Distance:SetFont(font: number)
    self.Config.Font = font
end

function Distance:SetSize(size: number)
    self.Config.Size = size
end

function Distance:Destroy()
    Renderer.Release(self.Text)
    table.clear(self)
end

return Distance
