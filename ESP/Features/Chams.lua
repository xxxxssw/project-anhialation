--[[
    ESP Feature - Chams
    
    Uses Highlight instances for full-body glow/outline on characters.
    Creates a Highlight instance parented to each character.
]]

local Chams = {}
Chams.__index = Chams

local Utils = _G.Anihilation and _G.Anihilation.Utils

export type ChamsConfig = {
    Enabled: boolean,
    FillColor: Color3,
    FillTransparency: number,
    OutlineColor: Color3,
    OutlineTransparency: number,
    DepthMode: Enum.HighlightDepthMode,
    UseTeamColor: boolean,
    EnemyFillColor: Color3,
    EnemyOutlineColor: Color3,
    TeamFillColor: Color3,
    TeamOutlineColor: Color3,
}

local DEFAULT_CONFIG: ChamsConfig = {
    Enabled = true,
    FillColor = Color3.fromRGB(255, 0, 0),
    FillTransparency = 0.5,
    OutlineColor = Color3.fromRGB(255, 255, 255),
    OutlineTransparency = 0,
    DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
    UseTeamColor = true,
    EnemyFillColor = Color3.fromRGB(255, 50, 50),
    EnemyOutlineColor = Color3.fromRGB(255, 255, 255),
    TeamFillColor = Color3.fromRGB(50, 255, 50),
    TeamOutlineColor = Color3.fromRGB(255, 255, 255),
}

function Chams.new(parent: any, config: ChamsConfig?): Chams
    local self = setmetatable({}, Chams)
    
    self.Parent = parent
    self.Config = config or table.clone(DEFAULT_CONFIG)
    self.Enabled = self.Config.Enabled
    
    -- Map of Player -> Highlight instance
    self.Highlights = {} :: { [Player]: Highlight }
    
    return self
end

function Chams:GetOrCreateHighlight(player: Player): Highlight
    if self.Highlights[player] then
        return self.Highlights[player]
    end
    
    local highlight = Instance.new("Highlight")
    highlight.Name = "ESP_Cham_" .. player.Name
    highlight.DepthMode = self.Config.DepthMode
    self.Highlights[player] = highlight
    
    return highlight
end

function Chams:Update(data)
    if not self.Enabled or not data then
        if self.Highlights[data and data.Player] then
            self.Highlights[data.Player].Enabled = false
        end
        return
    end
    
    local player = data.Player
    local character = data.Character
    
    if not character then
        if self.Highlights[player] then
            self.Highlights[player].Enabled = false
        end
        return
    end
    
    local highlight = self:GetOrCreateHighlight(player)
    
    -- Determine colors
    local fillColor = self.Config.FillColor
    local outlineColor = self.Config.OutlineColor
    
    if self.Config.UseTeamColor then
        if data.IsEnemy then
            fillColor = self.Config.EnemyFillColor
            outlineColor = self.Config.EnemyOutlineColor
        else
            fillColor = self.Config.TeamFillColor
            outlineColor = self.Config.TeamOutlineColor
        end
    end
    
    -- Update highlight properties
    highlight.FillColor = fillColor
    highlight.FillTransparency = self.Config.FillTransparency
    highlight.OutlineColor = outlineColor
    highlight.OutlineTransparency = self.Config.OutlineTransparency
    highlight.DepthMode = self.Config.DepthMode
    highlight.Enabled = true
    
    -- Parent to character if not already
    if highlight.Parent ~= character then
        highlight.Parent = character
    end
end

function Chams:SetEnabled(enabled: boolean)
    self.Enabled = enabled
    
    for _, highlight in pairs(self.Highlights) do
        highlight.Enabled = enabled
    end
end

function Chams:SetFillColor(color: Color3)
    self.Config.FillColor = color
end

function Chams:SetOutlineColor(color: Color3)
    self.Config.OutlineColor = color
end

function Chams:SetFillTransparency(transparency: number)
    self.Config.FillTransparency = transparency
end

function Chams:SetOutlineTransparency(transparency: number)
    self.Config.OutlineTransparency = transparency
end

function Chams:Destroy()
    for _, highlight in pairs(self.Highlights) do
        pcall(function()
            highlight:Destroy()
        end)
    end
    
    table.clear(self.Highlights)
    table.clear(self)
end

return Chams
