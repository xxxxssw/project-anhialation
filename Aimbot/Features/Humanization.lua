--[[
    Anihilation Framework - Aimbot Feature: Humanization
    
    Adds human-like behavior to aimbot movement.
    Features: jitter, randomization, curve easing, reaction delay, shake.
    Designed to make aimbot movement look more natural and less robotic.
]]

local RunService = game:GetService("RunService")
local Utils = require(script.Parent.Parent.Parent.Utils)
local Types = require(script.Parent.Parent.Parent.Types)

local Humanization = {}
Humanization.__index = Humanization

export type Humanization = typeof(setmetatable({} :: {
    Config: Types.AimbotConfig,
    Enabled: boolean,
    JitterOffset: Vector2,
    JitterTime: number,
    ShakeOffset: Vector2,
    ShakeTime: number,
    RandomSeed: number,
    CurveControlPoints: { Vector2 },
    ReactionDelayEnd: number,
}, Humanization))

function Humanization.new(config: Types.AimbotConfig?): Humanization
    local self = setmetatable({}, Humanization)
    self.Config = config or {} :: Types.AimbotConfig
    self.Enabled = false
    self.JitterOffset = Vector2.zero
    self.JitterTime = 0
    self.ShakeOffset = Vector2.zero
    self.ShakeTime = 0
    self.RandomSeed = tick()
    self.CurveControlPoints = {}
    self.ReactionDelayEnd = 0
    return self
end

--[[
    Generates a new random jitter offset based on config.
    Jitter is a random displacement applied to the aim position.
]]
function Humanization.GenerateJitter(self: Humanization, deltaTime: number): Vector2
    if not self.Config.HumanizationEnabled then
        return Vector2.zero
    end

    local amount = self.Config.JitterAmount or 0
    if amount <= 0 then
        return Vector2.zero
    end

    -- Update jitter periodically based on jitter speed
    local speed = self.Config.JitterSpeed or 5
    self.JitterTime += deltaTime * speed

    if self.JitterTime >= 1 then
        self.JitterTime = 0
        -- Generate new random offset within jitter amount
        local halfAmount = amount / 2
        self.JitterOffset = Vector2.new(
            Utils.RandomRange(-halfAmount, halfAmount),
            Utils.RandomRange(-halfAmount, halfAmount)
        )
    end

    -- Smooth the jitter transition
    return self.JitterOffset
end

--[[
    Generates shake offset - subtle random movement when on target.
    Different from jitter: shake is faster and smaller, simulating
    hand tremor when holding aim on target.
]]
function Humanization.GenerateShake(self: Humanization, deltaTime: number): Vector2
    if not self.Config.HumanizationEnabled then
        return Vector2.zero
    end

    local amount = self.Config.ShakeAmount or 0
    if amount <= 0 then
        return Vector2.zero
    end

    self.ShakeTime += deltaTime * 15 -- Shake is faster than jitter

    -- Perlin-ish noise using sin/cos for smooth but random movement
    local noiseX = math.sin(self.ShakeTime * 7.3 + self.RandomSeed) * amount
    local noiseY = math.cos(self.ShakeTime * 5.7 + self.RandomSeed + 1) * amount

    return Vector2.new(noiseX, noiseY)
end

--[[
    Generates randomization offset - per-aim random variation.
    Applied once per new target acquisition for consistent randomness.
]]
function Humanization.GenerateRandomization(self: Humanization): Vector2
    if not self.Config.HumanizationEnabled then
        return Vector2.zero
    end

    local amount = self.Config.Randomization or 0
    if amount <= 0 then
        return Vector2.zero
    end

    return Vector2.new(
        Utils.RandomRange(-amount, amount),
        Utils.RandomRange(-amount, amount)
    )
end

--[[
    Initializes a curved path for easing.
    Creates control points for bezier curve movement.
]]
function Humanization.InitCurve(self: Humanization, startPos: Vector2, targetPos: Vector2)
    if not self.Config.CurveEasing then
        return
    end

    local mid = (startPos + targetPos) / 2
    local offset = Utils.RandomVector2(20)

    self.CurveControlPoints = {
        startPos,
        mid + offset,
        targetPos,
    }
end

--[[
    Gets position along curve for current progress.
]]
function Humanization.GetCurvePosition(self: Humanization, progress: number): Vector2?
    if #self.CurveControlPoints < 3 then
        return nil
    end

    local p0, p1, p2 = self.CurveControlPoints[1], self.CurveControlPoints[2], self.CurveControlPoints[3]

    -- Quadratic bezier
    local l1 = p0:Lerp(p1, progress)
    local l2 = p1:Lerp(p2, progress)
    return l1:Lerp(l2, progress)
end

--[[
    Applies all humanization effects to a target screen position.
    Returns the humanized position.
]]
function Humanization.Apply(self: Humanization, targetPos: Vector2, currentPos: Vector2, deltaTime: number): Vector2
    if not self.Config.HumanizationEnabled then
        return targetPos
    end

    local result = targetPos

    -- Apply jitter
    local jitter = self:GenerateJitter(deltaTime)
    result += jitter

    -- Apply shake (only when close to target)
    local dist = Utils.Distance2D(currentPos, targetPos)
    if dist < 50 then
        local shake = self:GenerateShake(deltaTime)
        result += shake
    end

    -- Apply randomization
    local random = self:GenerateRandomization()
    result += random

    return result
end

--[[
    Checks if reaction delay is active.
    Returns true if we should wait before aiming.
]]
function Humanization.IsInReactionDelay(self: Humanization): boolean
    if self.Config.ReactionDelay <= 0 then
        return false
    end

    return tick() < self.ReactionDelayEnd
end

--[[
    Starts the reaction delay timer.
]]
function Humanization.StartReactionDelay(self: Humanization)
    self.ReactionDelayEnd = tick() + self.Config.ReactionDelay
end

--[[
    Resets all humanization state.
]]
function Humanization.Reset(self: Humanization)
    self.JitterOffset = Vector2.zero
    self.JitterTime = 0
    self.ShakeOffset = Vector2.zero
    self.ShakeTime = 0
    self.CurveControlPoints = {}
    self.ReactionDelayEnd = 0
    self.RandomSeed = tick()
end

--[[
    Updates configuration at runtime.
]]
function Humanization.SetConfig(self: Humanization, config: Types.AimbotConfig)
    self.Config = config
    self.Enabled = config.HumanizationEnabled == true
end

return Humanization
