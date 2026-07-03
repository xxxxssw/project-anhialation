--[[
    ESP Feature - Weapon
    
    Shows the currently held tool/weapon name for a player.
    Positioned near the name tag or bottom of the box.
]]

local Weapon = {}
Weapon.__index = Weapon

local Renderer = require(script.Parent.Parent.Core.Renderer)

export type WeaponConfig = {
    Enabled: boolean,
    Color: Color3,
    Font: number,
    Size: number,
    Outline: boolean,
    OutlineColor: Color3,
    Position: string,
    Offset: number,
    Prefix: string,
    Suffix: string,
}

local DEFAULT_CONFIG: WeaponConfig = {
    Enabled = true,
    Color = Color3.fromRGB(255, 200, 100),
    Font = 2,
    Size = 11,
    Outline = true,
    OutlineColor = Color3.fromRGB(0, 0, 0),
    Position = "Bottom",
    Offset = 14,
    Prefix = "[",
    Suffix = "]",
}

function Weapon.new(parent: any, config: WeaponConfig?): Weapon
    local self = setmetatable({}, Weapon)
    
    self.Parent = parent
    self.Config = config or table.clone(DEFAULT_CONFIG)
    self.Enabled = self.Config.Enabled
    
    self.Text = Renderer.Get("Text")
    
    return self
end

function Weapon:Update(data)
    if not self.Enabled or not data or not data.OnScreen then
        self.Text.Visible = false
        return
    end
    
    local toolName = data.ToolName
    if not toolName or toolName == "" then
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
        posY = posY + offset
    elseif position == "Top" then
        posY = posY - offset - 10
    elseif position == "Right" then
        posX = posX + offset + 20
    elseif position == "Left" then
        posX = posX - offset - 20
    end
    
    local prefix = self.Config.Prefix or ""
    local suffix = self.Config.Suffix or "]"
    local weaponText = prefix .. toolName .. suffix
    
    self.Text.Text = weaponText
    self.Text.Position = Vector2.new(posX, posY)
    self.Text.Size = self.Config.Size
    self.Text.Font = self.Config.Font
    self.Text.Color = self.Config.Color
    self.Text.Center = true
    self.Text.Outline = self.Config.Outline
    self.Text.OutlineColor = self.Config.OutlineColor
    self.Text.Visible = true
end

function Weapon:SetEnabled(enabled: boolean)
    self.Enabled = enabled
    if not enabled then
        self.Text.Visible = false
    end
end

function Weapon:SetColor(color: Color3)
    self.Config.Color = color
end

function Weapon:SetFont(font: number)
    self.Config.Font = font
end

function Weapon:SetSize(size: number)
    self.Config.Size = size
end

function Weapon:Destroy()
    Renderer.Release(self.Text)
    table.clear(self)
end

return Weapon
