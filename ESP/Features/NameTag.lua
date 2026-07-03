--[[
    ESP Feature - NameTag
    
    Player name display with outline above the character's head.
    Option to show DisplayName vs Username.
]]

local NameTag = {}
NameTag.__index = NameTag

local Renderer = require(script.Parent.Parent.Core.Renderer)
local Utils = _G.Anihilation and _G.Anihilation.Utils

export type NameTagConfig = {
    Enabled: boolean,
    Color: Color3,
    Font: number,
    Size: number,
    Outline: boolean,
    OutlineColor: Color3,
    UseTeamColor: boolean,
    EnemyColor: Color3,
    TeamColor: Color3,
    ShowDisplayName: boolean,
}

local DEFAULT_CONFIG: NameTagConfig = {
    Enabled = true,
    Color = Color3.fromRGB(255, 255, 255),
    Font = 2,
    Size = 13,
    Outline = true,
    OutlineColor = Color3.fromRGB(0, 0, 0),
    UseTeamColor = false,
    EnemyColor = Color3.fromRGB(255, 50, 50),
    TeamColor = Color3.fromRGB(50, 255, 50),
    ShowDisplayName = true,
}

function NameTag.new(parent: any, config: NameTagConfig?): NameTag
    local self = setmetatable({}, NameTag)
    
    self.Parent = parent
    self.Config = config or table.clone(DEFAULT_CONFIG)
    self.Enabled = self.Config.Enabled
    
    self.Text = Renderer.Get("Text")
    
    return self
end

function NameTag:Update(data)
    if not self.Enabled or not data or not data.OnScreen then
        self.Text.Visible = false
        return
    end
    
    local head = data.Head
    if not head then
        self.Text.Visible = false
        return
    end
    
    local camera = workspace.CurrentCamera
    local screenPos = camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.5, 0))
    
    if screenPos.Z <= 0 then
        self.Text.Visible = false
        return
    end
    
    local nameText = self.Config.ShowDisplayName and data.Player.DisplayName or data.Player.Name
    
    local color = self.Config.Color
    if self.Config.UseTeamColor then
        color = data.IsEnemy and self.Config.EnemyColor or self.Config.TeamColor
    end
    
    self.Text.Text = nameText
    self.Text.Position = Vector2.new(screenPos.X, screenPos.Y)
    self.Text.Size = self.Config.Size
    self.Text.Font = self.Config.Font
    self.Text.Color = color
    self.Text.Center = true
    self.Text.Outline = self.Config.Outline
    self.Text.OutlineColor = self.Config.OutlineColor
    self.Text.Visible = true
end

function NameTag:SetEnabled(enabled: boolean)
    self.Enabled = enabled
    if not enabled then
        self.Text.Visible = false
    end
end

function NameTag:SetColor(color: Color3)
    self.Config.Color = color
end

function NameTag:SetFont(font: number)
    self.Config.Font = font
end

function NameTag:SetSize(size: number)
    self.Config.Size = size
end

function NameTag:SetShowDisplayName(show: boolean)
    self.Config.ShowDisplayName = show
end

function NameTag:Destroy()
    Renderer.Release(self.Text)
    table.clear(self)
end

return NameTag
