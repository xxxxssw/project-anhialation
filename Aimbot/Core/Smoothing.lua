--[[
    Anihilation Framework - Aimbot Core: Smoothing
    
    Smooth aim movement with configurable easing styles.
    Supports separate X/Y smoothing, multiple easing functions,
    and custom bezier curves for natural movement paths.
]]

local RunService = game:GetService("RunService")
local Utils = require(script.Parent.Parent.Parent.Utils)
local Types = require(script.Parent.Parent.Parent.Types)

local Smoothing = {}
Smoothing.__index = Smoothing

export type Smoothing = typeof(setmetatable({} :: {
    Config: Types.AimbotConfig,
    CurrentSmoothFactor: number,
    TargetPosition: Vector2?,
    StartPosition: Vector2?,
    SmoothStartTime: number,
    SmoothDuration: number,
    BezierControlPoints: { Vector2 }?,
}, Smoothing))

function Smoothing.new(config: Types.AimbotConfig?): Smoothing
    local self = setmetatable({}, Smoothing)
    self.Config = config or {
        Smoothness = 0.15,
        SmoothingX = 0.15,
        SmoothingY = 0.15,
        SmoothingStyle = "Linear",
        CurveEasing = false,
    } :: Types.AimbotConfig
    self.CurrentSmoothFactor = 0
    self.TargetPosition = nil
    self.StartPosition = nil
    self.SmoothStartTime = 0
    self.SmoothDuration = 0
    self.BezierControlPoints = nil
    return self
end

--[[
    Easing function dispatch. Maps config style to easing function.
]]
function Smoothing.GetEasingFunction(self: Smoothing, style: string): (number) -> number
    if style == "Linear" then
        return Utils.Easing.Linear
    elseif style == "Exponential" then
        return Utils.Easing.QuadInOut
    elseif style == "Elastic" then
        return Utils.Easing.Elastic
    else
        return Utils.Easing.Linear
    end
end

--[[
    Calculates the smoothed position for a single axis.
    Uses separate X/Y smoothness values when available.
]]
function Smoothing.SmoothAxis(self: Smoothing, current: number, target: number, axis: string, deltaTime: number?): number
    local dt = deltaTime or 1 / 60 -- Assume 60fps if not provided
    local smoothness = axis == "X" and self.Config.SmoothingX or self.Config.SmoothingY

    -- Convert smoothness (0-1) to a rate suitable for lerp
    -- Lower smoothness = slower movement (smaller lerp factor)
    local rate = smoothness * 15 * dt -- Scale to feel responsive
    rate = math.clamp(rate, 0, 1)

    local easing = self:GetEasingFunction(self.Config.SmoothingStyle)
    local easedRate = easing(rate)

    return Utils.Lerp(current, target, easedRate)
end

--[[
    Standard 2D smoothing with separate X/Y control.
]]
function Smoothing.SmoothVector2(self: Smoothing, current: Vector2, target: Vector2, deltaTime: number?): Vector2
    local dt = deltaTime or 1 / 60

    local smoothX = self.Config.SmoothingX
    local smoothY = self.Config.SmoothingY

    -- Rate scales with smoothness and deltaTime for FPS independence
    local rateX = smoothX * 15 * dt
    local rateY = smoothY * 15 * dt

    rateX = math.clamp(rateX, 0.001, 1)
    rateY = math.clamp(rateY, 0.001, 1)

    local easing = self:GetEasingFunction(self.Config.SmoothingStyle)
    local easedX = easing(rateX)
    local easedY = easing(rateY)

    return Vector2.new(
        Utils.Lerp(current.X, target.X, easedX),
        Utils.Lerp(current.Y, target.Y, easedY)
    )
end

--[[
    Smooths a Vector3 using the same approach.
]]
function Smoothing.SmoothVector3(self: Smoothing, current: Vector3, target: Vector3, deltaTime: number?): Vector3
    local dt = deltaTime or 1 / 60
    local smoothness = self.Config.Smoothness
    local rate = smoothness * 15 * dt
    rate = math.clamp(rate, 0.001, 1)

    local easing = self:GetEasingFunction(self.Config.SmoothingStyle)
    local easedRate = easing(rate)

    return Utils.LerpVector3(current, target, easedRate)
end

--[[
    Initializes a bezier curve for curved easing paths.
    Creates control points between start and target for natural curves.
]]
function Smoothing.InitBezierPath(self: Smoothing, startPos: Vector2, targetPos: Vector2, curveAmount: number)
    local mid = (startPos + targetPos) / 2
    local offset = Utils.RandomVector2(curveAmount)

    -- Quadratic bezier with one control point
    self.BezierControlPoints = {
        startPos,
        mid + offset,
        targetPos,
    }
    self.StartPosition = startPos
    self.TargetPosition = targetPos
    self.SmoothStartTime = tick()
    self.SmoothDuration = self.Config.Smoothness * 0.5 + 0.1
end

--[[
    Gets position along a bezier curve for the current time.
]]
function Smoothing.GetBezierPosition(self: Smoothing): Vector2?
    if not self.BezierControlPoints or not self.StartPosition or not self.TargetPosition then
        return nil
    end

    local elapsed = tick() - self.SmoothStartTime
    local progress = math.clamp(elapsed / self.SmoothDuration, 0, 1)

    local p0, p1, p2 = self.BezierControlPoints[1], self.BezierControlPoints[2], self.BezierControlPoints[3]

    -- Quadratic bezier
    local l1 = p0:Lerp(p1, progress)
    local l2 = p1:Lerp(p2, progress)
    return l1:Lerp(l2, progress)
end

--[[
    Checks if a bezier path is still in progress.
]]
function Smoothing.IsBezierActive(self: Smoothing): boolean
    if not self.SmoothStartTime or self.SmoothDuration == 0 then
        return false
    end
    return (tick() - self.SmoothStartTime) < self.SmoothDuration
end

--[[
    Main smoothing entry point. Handles both standard and curve easing.
]]
function Smoothing.Smooth(self: Smoothing, current: Vector2, target: Vector2, useCurve: boolean?, deltaTime: number?): Vector2
    local useBezier = useCurve or self.Config.CurveEasing

    if useBezier then
        -- Check if we need to initialize a new bezier path
        if not self:IsBezierActive() or not self.TargetPosition or (self.TargetPosition - target).Magnitude > 50 then
            self:InitBezierPath(current, target, self.Config.Randomization * 10)
        end

        local bezierPos = self:GetBezierPosition()
        if bezierPos then
            -- Mix bezier with standard smoothing for stability
            local smoothed = self:SmoothVector2(current, bezierPos, deltaTime)
            return smoothed
        end
    end

    return self:SmoothVector2(current, target, deltaTime)
end

--[[
    Calculates how "close" we are to the target (0 = far, 1 = on target).
    Useful for humanization features that scale with proximity.
]]
function Smoothing.GetProximity(self: Smoothing, current: Vector2, target: Vector2): number
    local dist = Utils.Distance2D(current, target)
    return math.clamp(1 - (dist / 500), 0, 1)
end

--[[
    Resets smoothing state.
]]
function Smoothing.Reset(self: Smoothing)
    self.CurrentSmoothFactor = 0
    self.TargetPosition = nil
    self.StartPosition = nil
    self.SmoothStartTime = 0
    self.SmoothDuration = 0
    self.BezierControlPoints = nil
end

--[[
    Updates configuration at runtime.
]]
function Smoothing.SetConfig(self: Smoothing, config: Types.AimbotConfig)
    self.Config = config
end

return Smoothing
