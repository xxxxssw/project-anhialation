--[[
    Anihilation Framework - Aimbot Feature: AutoWall
    
    Penetration calculation for wallbangs (shooting through walls).
    Uses material-based penetration values and tracks max penetrations.
    Estimates damage after penetration.
]]

local Players = game:GetService("Players")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

local Utils = require(script.Parent.Parent.Parent.Utils)
local Types = require(script.Parent.Parent.Parent.Types)

local AutoWall = {}
AutoWall.__index = AutoWall

export type AutoWall = typeof(setmetatable({} :: {
    Config: Types.AimbotConfig,
    Enabled: boolean,
    MaterialPenetration: { [Enum.Material]: number },
    MaxPenetrations: number,
}, AutoWall))

-- Material penetration values (studs the bullet can penetrate)
-- Higher = easier to shoot through
local DEFAULT_MATERIAL_PENETRATION: { [Enum.Material]: number } = {
    [Enum.Material.Air] = math.huge,
    [Enum.Material.Fabric] = 10,
    [Enum.Material.Wood] = 8,
    [Enum.Material.WoodPlanks] = 6,
    [Enum.Material.Plastic] = 5,
    [Enum.Material.Glass] = 5,
    [Enum.Material.Ice] = 4,
    [Enum.Material.Metal] = 2,
    [Enum.Material.DiamondPlate] = 1.5,
    [Enum.Material.CorrodedMetal] = 1.5,
    [Enum.Material.Concrete] = 1,
    [Enum.Material.Brick] = 1,
    [Enum.Material.Cobblestone] = 0.8,
    [Enum.Material.Rock] = 0.5,
    [Enum.Material.Basalt] = 0.5,
    [Enum.Material.Granite] = 0.3,
    [Enum.Material.ForceField] = 0,
}

function AutoWall.new(config: Types.AimbotConfig?): AutoWall
    local self = setmetatable({}, AutoWall)
    self.Config = config or {} :: Types.AimbotConfig
    self.Enabled = false
    self.MaterialPenetration = DEFAULT_MATERIAL_PENETRATION
    self.MaxPenetrations = 4
    return self
end

--[[
    Gets the penetration depth for a given material.
    Returns 0 for unknown/undepictable materials.
]]
function AutoWall.GetMaterialPenetration(self: AutoWall, material: Enum.Material): number
    return self.MaterialPenetration[material] or 0
end

--[[
    Checks if a bullet can penetrate from origin to target.
    Returns: canPenetrate (boolean), penetrations (number), damageMultiplier (number)
]]
function AutoWall.CanPenetrate(self: AutoWall, target: BasePart, origin: Vector3?): (boolean, number, number)
    if not self.Enabled then
        return false, 0, 0
    end

    origin = origin or Camera.CFrame.Position
    local targetPos = target.Position
    local direction = (targetPos - origin).Unit
    local totalDistance = (targetPos - origin).Magnitude

    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Blacklist
    rayParams.FilterDescendantsInstances = { LocalPlayer.Character }

    local penetrations = 0
    local currentPos = origin
    local remainingPenetration = self.MaxPenetrations
    local damageMultiplier = 1.0

    -- Use utils penetration if available
    if Utils.Visibility and Utils.Visibility.GetPenetration then
        local canPenetrate, penCount = Utils.Visibility.GetPenetration(target, origin)
        if canPenetrate then
            -- Estimate damage based on penetrations
            damageMultiplier = math.max(0.1, 1 - (penCount * 0.2))
            return true, penCount, damageMultiplier
        end
        return false, 0, 0
    end

    -- Manual penetration check
    while remainingPenetration > 0 do
        local result = workspace:Raycast(currentPos, direction * totalDistance, rayParams)

        if not result then
            -- No obstacles - clear shot or penetrated through everything
            return true, penetrations, damageMultiplier
        end

        -- Check if we hit the target
        if result.Instance:IsDescendantOf(target.Parent) then
            return true, penetrations, damageMultiplier
        end

        -- Check material penetration
        local material = result.Material or Enum.Material.Plastic
        local penDepth = self:GetMaterialPenetration(material)

        if penDepth <= 0 then
            -- Cannot penetrate this material
            return false, penetrations, 0
        end

        penetrations += 1
        remainingPenetration -= 1
        damageMultiplier *= 0.8 -- 20% damage loss per penetration

        -- Move past the hit point
        currentPos = result.Position + direction * (penDepth + 0.1)

        -- Add hit instance to blacklist so we don't hit it again
        table.insert(rayParams.FilterDescendantsInstances, result.Instance)
    end

    -- Max penetrations reached without hitting target
    return false, penetrations, 0
end

--[[
    Calculates the damage that would be dealt after penetration.
    BaseDamage: typical weapon damage.
]]
function AutoWall.CalculatePenetrationDamage(self: AutoWall, target: BasePart, baseDamage: number, origin: Vector3?): number
    local canPenetrate, penetrations, multiplier = self:CanPenetrate(target, origin)

    if not canPenetrate then
        return 0
    end

    return baseDamage * multiplier
end

--[[
    Sets a custom material penetration table.
]]
function AutoWall.SetMaterialPenetration(self: AutoWall, materials: { [Enum.Material]: number })
    self.MaterialPenetration = materials
end

--[[
    Sets the maximum number of penetrations allowed.
]]
function AutoWall.SetMaxPenetrations(self: AutoWall, max: number)
    self.MaxPenetrations = math.clamp(max, 1, 10)
end

--[[
    Updates configuration at runtime.
]]
function AutoWall.SetConfig(self: AutoWall, config: Types.AimbotConfig)
    self.Config = config
    self.Enabled = config.AutoWallEnabled == true
end

return AutoWall
