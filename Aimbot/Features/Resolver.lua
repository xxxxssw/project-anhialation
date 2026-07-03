--[[
    Anihilation Framework - Aimbot Feature: Resolver
    
    Anti-exploit resolver for velocity manipulation detection and correction.
    Detects abnormal velocity changes (desync, speed hacking, velocity spoofing)
    and attempts to predict the real position.
    
    Modes:
    - Standard: Basic velocity smoothing
    - Advanced: History-based prediction with statistical analysis
    - Custom: User-defined resolver function
]]

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Utils = require(script.Parent.Parent.Parent.Utils)
local Types = require(script.Parent.Parent.Parent.Types)

local Resolver = {}
Resolver.__index = Resolver

export type Resolver = typeof(setmetatable({} :: {
    Config: Types.AimbotConfig,
    Enabled: boolean,
    VelocityHistory: { [Player]: { { Velocity: Vector3, Position: Vector3, Time: number } } },
    ResolvedVelocities: { [Player]: Vector3 },
    LastUpdate: { [Player]: number },
    CustomResolver: ((Player, Vector3, { { Velocity: Vector3, Position: Vector3, Time: number } }) -> Vector3)?,
}, Resolver))

-- Thresholds for detecting velocity manipulation
local DESYNC_THRESHOLD = 100 -- studs/sec sudden change
local MAX_REASONABLE_VELOCITY = 500 -- studs/sec
local HISTORY_SIZE = 20 -- frames of history to keep

function Resolver.new(config: Types.AimbotConfig?): Resolver
    local self = setmetatable({}, Resolver)
    self.Config = config or {} :: Types.AimbotConfig
    self.Enabled = false
    self.VelocityHistory = {}
    self.ResolvedVelocities = {}
    self.LastUpdate = {}
    self.CustomResolver = nil
    return self
end

--[[
    Records a new position/velocity sample for a player.
]]
function Resolver.RecordSample(self: Resolver, player: Player)
    local character = Utils.Player.GetCharacter(player)
    if not character then return end

    local rootPart = Utils.Player.GetRootPart(character)
    if not rootPart then return end

    local currentTime = tick()
    local position = rootPart.Position
    local velocity = rootPart.Velocity

    -- Initialize history
    if not self.VelocityHistory[player] then
        self.VelocityHistory[player] = {}
    end

    local history = self.VelocityHistory[player]

    -- Add new sample
    table.insert(history, 1, {
        Velocity = velocity,
        Position = position,
        Time = currentTime,
    })

    -- Trim history
    while #history > HISTORY_SIZE do
        table.remove(history)
    end

    self.LastUpdate[player] = currentTime
end

--[[
    Standard resolver: Basic velocity smoothing.
    Uses moving average to filter out sudden velocity spikes.
]]
function Resolver.ResolveStandard(self: Resolver, player: Player): Vector3?
    local history = self.VelocityHistory[player]
    if not history or #history < 3 then
        return nil
    end

    -- Simple moving average of last 5 frames
    local windowSize = math.min(5, #history)
    local totalVelocity = Vector3.zero

    for i = 1, windowSize do
        totalVelocity += history[i].Velocity
    end

    local avgVelocity = totalVelocity / windowSize

    -- Clamp to reasonable values
    if avgVelocity.Magnitude > MAX_REASONABLE_VELOCITY then
        avgVelocity = avgVelocity.Unit * MAX_REASONABLE_VELOCITY
    end

    self.ResolvedVelocities[player] = avgVelocity
    return avgVelocity
end

--[[
    Advanced resolver: History-based prediction with statistical analysis.
    Detects desync patterns and attempts to extrapolate real position.
]]
function Resolver.ResolveAdvanced(self: Resolver, player: Player): Vector3?
    local history = self.VelocityHistory[player]
    if not history or #history < 5 then
        return self:ResolveStandard(player)
    end

    -- Calculate velocity variance to detect manipulation
    local velocities: { Vector3 } = {}
    for i = 1, math.min(10, #history) do
        table.insert(velocities, history[i].Velocity)
    end

    -- Calculate mean velocity
    local meanVel = Vector3.zero
    for _, v in ipairs(velocities) do
        meanVel += v
    end
    meanVel = meanVel / #velocities

    -- Calculate variance (simplified - using magnitude difference)
    local variance = 0
    for _, v in ipairs(velocities) do
        variance += (v - meanVel).Magnitude
    end
    variance = variance / #velocities

    -- High variance suggests manipulation
    if variance > DESYNC_THRESHOLD then
        -- Likely desync/velocity manipulation
        -- Use position extrapolation instead of velocity
        local recentPos = history[1].Position
        local olderPos = history[math.min(5, #history)].Position
        local dt = history[1].Time - history[math.min(5, #history)].Time

        if dt > 0 then
            local extrapolatedVel = (recentPos - olderPos) / dt
            -- Smooth with mean
            local resolved = meanVel:Lerp(extrapolatedVel, 0.7)

            if resolved.Magnitude > MAX_REASONABLE_VELOCITY then
                resolved = resolved.Unit * MAX_REASONABLE_VELOCITY
            end

            self.ResolvedVelocities[player] = resolved
            return resolved
        end
    end

    -- Low variance - use standard smoothing
    return self:ResolveStandard(player)
end

--[[
    Custom resolver: Uses user-defined resolver function.
]]
function Resolver.ResolveCustom(self: Resolver, player: Player): Vector3?
    if not self.CustomResolver then
        return self:ResolveAdvanced(player)
    end

    local history = self.VelocityHistory[player]
    if not history then
        return nil
    end

    local currentPos = history[1] and history[1].Position
    if not currentPos then
        return nil
    end

    local resolved = self.CustomResolver(player, currentPos, history)
    if resolved then
        self.ResolvedVelocities[player] = resolved
    end
    return resolved
end

--[[
    Main resolver entry point. Dispatches to the appropriate method.
]]
function Resolver.Resolve(self: Resolver, player: Player): Vector3?
    if not self.Enabled then
        return nil
    end

    -- Record current sample first
    self:RecordSample(player)

    local method = self.Config.ResolverMethod or "Standard"

    if method == "Standard" then
        return self:ResolveStandard(player)
    elseif method == "Advanced" then
        return self:ResolveAdvanced(player)
    elseif method == "Custom" then
        return self:ResolveCustom(player)
    end

    return nil
end

--[[
    Gets the last resolved velocity for a player.
]]
function Resolver.GetResolvedVelocity(self: Resolver, player: Player): Vector3?
    return self.ResolvedVelocities[player]
end

--[[
    Checks if a player's velocity appears manipulated.
]]
function Resolver.IsVelocityManipulated(self: Resolver, player: Player): boolean
    local history = self.VelocityHistory[player]
    if not history or #history < 3 then
        return false
    end

    -- Check for sudden velocity changes
    for i = 1, math.min(5, #history - 1) do
        local v1 = history[i].Velocity
        local v2 = history[i + 1].Velocity
        local change = (v1 - v2).Magnitude

        if change > DESYNC_THRESHOLD then
            return true
        end
    end

    return false
end

--[[
    Clears all stored data for a player.
]]
function Resolver.ClearPlayer(self: Resolver, player: Player)
    self.VelocityHistory[player] = nil
    self.ResolvedVelocities[player] = nil
    self.LastUpdate[player] = nil
end

--[[
    Clears all resolver data.
]]
function Resolver.ClearAll(self: Resolver)
    self.VelocityHistory = {}
    self.ResolvedVelocities = {}
    self.LastUpdate = {}
end

--[[
    Sets a custom resolver function.
    Signature: (player: Player, currentPos: Vector3, history: table) -> Vector3
]]
function Resolver.SetCustomResolver(self: Resolver, resolver: (Player, Vector3, { { Velocity: Vector3, Position: Vector3, Time: number } }) -> Vector3)
    self.CustomResolver = resolver
end

--[[
    Updates configuration at runtime.
]]
function Resolver.SetConfig(self: Resolver, config: Types.AimbotConfig)
    self.Config = config
    self.Enabled = config.ResolverEnabled == true
end

return Resolver
