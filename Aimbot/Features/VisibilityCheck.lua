--[[
    Anihilation Framework - Aimbot Feature: VisibilityCheck
    
    Wall/visibility checking for targets.
    Uses raycasting to determine if a target is visible from the camera.
    Supports custom origin points and blacklist filtering.
]]

local Players = game:GetService("Players")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

local Utils = require(script.Parent.Parent.Parent.Utils)
local Types = require(script.Parent.Parent.Parent.Types)

local VisibilityCheck = {}
VisibilityCheck.__index = VisibilityCheck

export type VisibilityCheck = typeof(setmetatable({} :: {
    Config: Types.AimbotConfig,
    Enabled: boolean,
    RaycastParams: RaycastParams?,
}, VisibilityCheck))

function VisibilityCheck.new(config: Types.AimbotConfig?): VisibilityCheck
    local self = setmetatable({}, VisibilityCheck)
    self.Config = config or {} :: Types.AimbotConfig
    self.Enabled = true
    self.RaycastParams = nil
    self:SetupRaycastParams()
    return self
end

--[[
    Sets up the RaycastParams used for visibility checks.
    Blacklists the local player's character.
]]
function VisibilityCheck.SetupRaycastParams(self: VisibilityCheck)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Blacklist
    params.FilterDescendantsInstances = { LocalPlayer.Character }
    params.IgnoreWater = true
    self.RaycastParams = params
end

--[[
    Checks if a target part is visible from the given origin.
    Uses a raycast from origin to target position.
    Returns true if no opaque geometry blocks the view.
]]
function VisibilityCheck.IsVisible(self: VisibilityCheck, target: BasePart, origin: Vector3?): boolean
    if not self.Enabled then
        return true -- If visibility check is disabled, everything is "visible"
    end

    origin = origin or Camera.CFrame.Position

    local direction = target.Position - origin
    local distance = direction.Magnitude
    direction = direction.Unit

    -- Use existing utils if available
    if Utils.Visibility and Utils.Visibility.IsVisible then
        return Utils.Visibility.IsVisible(target, origin)
    end

    -- Fallback raycast
    local params = self.RaycastParams
    if not params then
        self:SetupRaycastParams()
        params = self.RaycastParams
    end

    local result = workspace:Raycast(origin, direction * distance, params)
    if not result then
        -- No hit means clear line of sight
        return true
    end

    -- Check if the hit instance is part of the target character
    return result.Instance:IsDescendantOf(target.Parent)
end

--[[
    Checks visibility for multiple parts of a character.
    Returns the first visible part found, or nil if none.
    Useful for hitbox selection fallback.
]]
function VisibilityCheck.GetFirstVisiblePart(self: VisibilityCheck, character: Model, partNames: { string }, origin: Vector3?): BasePart?
    for _, partName in ipairs(partNames) do
        local part = character:FindFirstChild(partName)
        if part and part:IsA("BasePart") and self:IsVisible(part, origin) then
            return part
        end
    end
    return nil
end

--[[
    Checks if ANY part of the character is visible.
    Useful for quick visibility checks before detailed processing.
]]
function VisibilityCheck.IsCharacterVisible(self: VisibilityCheck, character: Model, origin: Vector3?): boolean
    local partsToCheck = { "Head", "UpperTorso", "Torso", "LowerTorso", "HumanoidRootPart" }

    for _, partName in ipairs(partsToCheck) do
        local part = character:FindFirstChild(partName)
        if part and part:IsA("BasePart") and self:IsVisible(part, origin) then
            return true
        end
    end

    return false
end

--[[
    Gets the visibility percentage of a target.
    Checks multiple points on the target and returns ratio of visible points.
]]
function VisibilityCheck.GetVisibilityPercent(self: VisibilityCheck, character: Model, origin: Vector3?): number
    local checkPoints: { BasePart } = {}

    for _, part in ipairs(character:GetDescendants()) do
        if part:IsA("BasePart") then
            table.insert(checkPoints, part)
        end
    end

    if #checkPoints == 0 then return 0 end

    local visibleCount = 0
    for _, part in ipairs(checkPoints) do
        if self:IsVisible(part, origin) then
            visibleCount += 1
        end
    end

    return visibleCount / #checkPoints
end

--[[
    Updates the character blacklist. Call when local character respawns.
]]
function VisibilityCheck.UpdateBlacklist(self: VisibilityCheck)
    self:SetupRaycastParams()
end

--[[
    Updates configuration at runtime.
]]
function VisibilityCheck.SetConfig(self: VisibilityCheck, config: Types.AimbotConfig)
    self.Config = config
    self.Enabled = config.VisibilityCheck ~= false
end

return VisibilityCheck
