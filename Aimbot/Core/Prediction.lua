--[[
    Anihilation Framework - Aimbot Core: Prediction
    
    Bullet/physics prediction for moving targets.
    Supports velocity-based, acceleration-based, and custom prediction methods.
    Includes ping compensation for online play.
]]

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

local Utils = require(script.Parent.Parent.Parent.Utils)
local Types = require(script.Parent.Parent.Parent.Types)

local Prediction = {}
Prediction.__index = Prediction

export type Prediction = typeof(setmetatable({} :: {
    Config: Types.AimbotConfig,
    VelocityHistory: { [Player]: { { Velocity: Vector3, Time: number } } },
    LastPositions: { [Player]: Vector3 },
    LastVelocities: { [Player]: Vector3 },
}, Prediction))

function Prediction.new(config: Types.AimbotConfig?): Prediction
    local self = setmetatable({}, Prediction)
    self.Config = config or {
        PredictionEnabled = false,
        PredictionFactor = 1,
        PredictionMethod = "Velocity",
    } :: Types.AimbotConfig
    self.VelocityHistory = {}
    self.LastPositions = {}
    self.LastVelocities = {}
    return self
end

--[[
    Calculates bullet travel time from origin to target position.
    Uses basic distance / bulletSpeed approximation.
]]
function Prediction.CalculateTravelTime(self: Prediction, origin: Vector3, targetPos: Vector3, bulletSpeed: number?): number
    local speed = bulletSpeed or 2000 -- Default approx bullet speed (studs/sec)
    local distance = (targetPos - origin).Magnitude
    return distance / speed
end

--[[
    Records velocity history for a player to enable acceleration-based prediction.
]]
function Prediction.RecordVelocity(self: Prediction, player: Player)
    local character = Utils.Player.GetCharacter(player)
    if not character then return end

    local rootPart = Utils.Player.GetRootPart(character)
    if not rootPart then return end

    local currentPos = rootPart.Position
    local currentTime = tick()
    local lastPos = self.LastPositions[player]

    if lastPos then
        local velocity = (currentPos - lastPos) / RunService.RenderStepped:Wait()
        -- Cap to reasonable values
        if velocity.Magnitude < 500 then
            self.LastVelocities[player] = velocity

            if not self.VelocityHistory[player] then
                self.VelocityHistory[player] = {}
            end

            table.insert(self.VelocityHistory[player], 1, {
                Velocity = velocity,
                Time = currentTime,
            })

            -- Keep last 30 frames
            while #self.VelocityHistory[player] > 30 do
                table.remove(self.VelocityHistory[player])
            end
        end
    end

    self.LastPositions[player] = currentPos
end

--[[
    Velocity-based prediction: target.Position + target.Velocity * travelTime
]]
function Prediction.PredictVelocity(self: Prediction, target: Types.PlayerData, aimPosition: Vector3, bulletSpeed: number?): Vector3
    local character = target.Character
    local rootPart = Utils.Player.GetRootPart(character)
    if not rootPart then return aimPosition end

    -- Get current velocity
    local velocity = rootPart.Velocity

    -- If resolver is active, we might use resolved velocity instead
    if self.Config.ResolverEnabled and self.LastVelocities[target.Player] then
        velocity = self.LastVelocities[target.Player]
    end

    local travelTime = self:CalculateTravelTime(Camera.CFrame.Position, aimPosition, bulletSpeed)
    local ping = Utils.Perf.GetPing() / 1000 -- Convert ms to seconds

    -- Apply prediction factor and ping compensation
    local factor = self.Config.PredictionFactor
    local predictedPos = aimPosition + velocity * (travelTime + ping) * factor

    return predictedPos
end

--[[
    Acceleration-based prediction: accounts for change in velocity over time.
    Uses recorded velocity history to estimate acceleration.
]]
function Prediction.PredictAcceleration(self: Prediction, target: Types.PlayerData, aimPosition: Vector3, bulletSpeed: number?): Vector3
    local history = self.VelocityHistory[target.Player]
    if not history or #history < 3 then
        -- Fall back to velocity-based if not enough history
        return self:PredictVelocity(target, aimPosition, bulletSpeed)
    end

    -- Calculate average acceleration from recent history
    local totalAccel = Vector3.zero
    local sampleCount = 0

    for i = 1, math.min(5, #history - 1) do
        local v1 = history[i].Velocity
        local v2 = history[i + 1].Velocity
        local dt = history[i].Time - history[i + 1].Time

        if dt > 0 then
            totalAccel += (v1 - v2) / dt
            sampleCount += 1
        end
    end

    local avgAcceleration = sampleCount > 0 and totalAccel / sampleCount or Vector3.zero

    -- Cap acceleration magnitude to prevent wild predictions
    if avgAcceleration.Magnitude > 500 then
        avgAcceleration = avgAcceleration.Unit * 500
    end

    local travelTime = self:CalculateTravelTime(Camera.CFrame.Position, aimPosition, bulletSpeed)
    local ping = Utils.Perf.GetPing() / 1000
    local factor = self.Config.PredictionFactor
    local totalTime = (travelTime + ping) * factor

    -- Position = p0 + v0*t + 0.5*a*t^2
    local velocity = self.LastVelocities[target.Player] or Vector3.zero
    local predictedPos = aimPosition + velocity * totalTime + 0.5 * avgAcceleration * totalTime * totalTime

    return predictedPos
end

--[[
    Custom prediction: user-defined prediction factor applied to velocity.
]]
function Prediction.PredictCustom(self: Prediction, target: Types.PlayerData, aimPosition: Vector3, bulletSpeed: number?): Vector3
    local factor = self.Config.PredictionFactor
    local travelTime = self:CalculateTravelTime(Camera.CFrame.Position, aimPosition, bulletSpeed)
    local ping = Utils.Perf.GetPing() / 1000

    local character = target.Character
    local rootPart = Utils.Player.GetRootPart(character)
    if not rootPart then return aimPosition end

    local velocity = rootPart.Velocity
    if self.Config.ResolverEnabled and self.LastVelocities[target.Player] then
        velocity = self.LastVelocities[target.Player]
    end

    return aimPosition + velocity * (travelTime + ping) * factor
end

--[[
    Main prediction entry point. Dispatches to the appropriate method.
]]
function Prediction.Predict(self: Prediction, target: Types.PlayerData, aimPosition: Vector3, bulletSpeed: number?): Vector3
    if not self.Config.PredictionEnabled then
        return aimPosition
    end

    -- Record velocity for this frame
    self:RecordVelocity(target.Player)

    local method = self.Config.PredictionMethod
    if method == "Velocity" then
        return self:PredictVelocity(target, aimPosition, bulletSpeed)
    elseif method == "Acceleration" then
        return self:PredictAcceleration(target, aimPosition, bulletSpeed)
    elseif method == "Custom" then
        return self:PredictCustom(target, aimPosition, bulletSpeed)
    end

    return aimPosition
end

--[[
    Clears all stored velocity data for a player.
]]
function Prediction.ClearPlayerData(self: Prediction, player: Player)
    self.VelocityHistory[player] = nil
    self.LastPositions[player] = nil
    self.LastVelocities[player] = nil
end

--[[
    Clears all prediction data.
]]
function Prediction.ClearAll(self: Prediction)
    self.VelocityHistory = {}
    self.LastPositions = {}
    self.LastVelocities = {}
end

--[[
    Updates configuration at runtime.
]]
function Prediction.SetConfig(self: Prediction, config: Types.AimbotConfig)
    self.Config = config
end

return Prediction
