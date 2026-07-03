--[[
    ESP Feature - Skeleton
    
    Skeleton ESP showing all bone connections.
    Supports R15 and R6 rig types via the bone mapping in Types.lua.
]]

local Skeleton = {}
Skeleton.__index = Skeleton

local Renderer = require(script.Parent.Parent.Core.Renderer)
local Utils = _G.Anihilation and _G.Anihilation.Utils

export type SkeletonConfig = {
    Enabled: boolean,
    Color: Color3,
    Thickness: number,
    Transparency: number,
    UseTeamColor: boolean,
    EnemyColor: Color3,
    TeamColor: Color3,
}

local DEFAULT_CONFIG: SkeletonConfig = {
    Enabled = true,
    Color = Color3.fromRGB(255, 255, 255),
    Thickness = 1,
    Transparency = 0,
    UseTeamColor = false,
    EnemyColor = Color3.fromRGB(255, 50, 50),
    TeamColor = Color3.fromRGB(50, 255, 50),
}

-- R15 bone connections
local R15Connections = {
    {"Head", "UpperTorso"},
    {"UpperTorso", "LowerTorso"},
    {"UpperTorso", "LeftUpperArm"},
    {"LeftUpperArm", "LeftLowerArm"},
    {"LeftLowerArm", "LeftHand"},
    {"UpperTorso", "RightUpperArm"},
    {"RightUpperArm", "RightLowerArm"},
    {"RightLowerArm", "RightHand"},
    {"LowerTorso", "LeftUpperLeg"},
    {"LeftUpperLeg", "LeftLowerLeg"},
    {"LeftLowerLeg", "LeftFoot"},
    {"LowerTorso", "RightUpperLeg"},
    {"RightUpperLeg", "RightLowerLeg"},
    {"RightLowerLeg", "RightFoot"},
}

-- R6 bone connections
local R6Connections = {
    {"Head", "Torso"},
    {"Torso", "Left Arm"},
    {"Torso", "Right Arm"},
    {"Torso", "Left Leg"},
    {"Torso", "Right Leg"},
}

-- We pool a fixed max number of lines (14 for R15)
local MAX_LINES = 14

function Skeleton.new(parent: any, config: SkeletonConfig?): Skeleton
    local self = setmetatable({}, Skeleton)
    
    self.Parent = parent
    self.Config = config or table.clone(DEFAULT_CONFIG)
    self.Enabled = self.Config.Enabled
    
    self.Lines = {}
    for i = 1, MAX_LINES do
        self.Lines[i] = Renderer.Get("Line")
    end
    
    return self
end

function Skeleton:Update(data)
    if not self.Enabled or not data or not data.OnScreen then
        Renderer.BatchSetVisible(self.Lines, false)
        return
    end
    
    local bones = data.Bones
    if not bones or next(bones) == nil then
        Renderer.BatchSetVisible(self.Lines, false)
        return
    end
    
    -- Determine rig type
    local connections = R15Connections
    if bones["Torso"] and not bones["UpperTorso"] then
        connections = R6Connections
    end
    
    local color = self.Config.Color
    if self.Config.UseTeamColor then
        color = data.IsEnemy and self.Config.EnemyColor or self.Config.TeamColor
    end
    
    local camera = workspace.CurrentCamera
    local lineIndex = 1
    
    for _, connection in ipairs(connections) do
        local fromBone = bones[connection[1]]
        local toBone = bones[connection[2]]
        
        if fromBone and toBone and lineIndex <= MAX_LINES then
            local fromScreen = camera:WorldToViewportPoint(fromBone)
            local toScreen = camera:WorldToViewportPoint(toBone)
            
            if fromScreen.Z > 0 and toScreen.Z > 0 then
                local line = self.Lines[lineIndex]
                line.From = Vector2.new(fromScreen.X, fromScreen.Y)
                line.To = Vector2.new(toScreen.X, toScreen.Y)
                line.Color = color
                line.Thickness = self.Config.Thickness
                line.Transparency = self.Config.Transparency
                line.Visible = true
                lineIndex += 1
            end
        end
    end
    
    -- Hide unused lines
    for i = lineIndex, MAX_LINES do
        self.Lines[i].Visible = false
    end
end

function Skeleton:SetEnabled(enabled: boolean)
    self.Enabled = enabled
    if not enabled then
        Renderer.BatchSetVisible(self.Lines, false)
    end
end

function Skeleton:SetColor(color: Color3)
    self.Config.Color = color
end

function Skeleton:SetThickness(thickness: number)
    self.Config.Thickness = thickness
end

function Skeleton:SetTransparency(transparency: number)
    self.Config.Transparency = transparency
end

function Skeleton:Destroy()
    for _, line in ipairs(self.Lines) do
        Renderer.Release(line)
    end
    table.clear(self)
end

return Skeleton
