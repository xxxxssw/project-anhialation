--[[
    Anihilation Framework - Aimbot Feature: FOVCircle
    
    Visual FOV circle drawn around the crosshair using the Drawing API.
    Configurable size, color, filled/unfilled, transparency.
    Supports dynamic FOV that changes based on player movement/aiming.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

local Utils = require(script.Parent.Parent.Parent.Utils)
local Types = require(script.Parent.Parent.Parent.Types)

local FOVCircle = {}
FOVCircle.__index = FOVCircle

export type FOVCircle = typeof(setmetatable({} :: {
    Config: Types.AimbotConfig,
    Enabled: boolean,
    Connection: RBXScriptConnection?,
    Circle: any?, -- Drawing object
    FillCircle: any?, -- Drawing object for fill
}, FOVCircle))

function FOVCircle.new(config: Types.AimbotConfig?): FOVCircle
    local self = setmetatable({}, FOVCircle)
    self.Config = config or {} :: Types.AimbotConfig
    self.Enabled = false
    self.Connection = nil
    self.Circle = nil
    self.FillCircle = nil
    return self
end

--[[
    Creates the Drawing circle objects.
]]
function FOVCircle.CreateDrawing(self: FOVCircle)
    if self.Circle then
        self.Circle:Remove()
        self.Circle = nil
    end
    if self.FillCircle then
        self.FillCircle:Remove()
        self.FillCircle = nil
    end

    self.Circle = Utils.Drawing.New("Circle")
    self.Circle.Visible = false
    self.Circle.Thickness = self.Config.FOVThickness or 1
    self.Circle.Color = self.Config.FOVColor or Color3.fromRGB(255, 255, 255)
    self.Circle.Transparency = self.Config.FOVTransparency or 0.5
    self.Circle.Filled = false
    self.Circle.NumSides = 64

    if self.Config.FOVFilled then
        self.FillCircle = Utils.Drawing.New("Circle")
        self.FillCircle.Visible = false
        self.FillCircle.Thickness = 0
        self.FillCircle.Color = self.Config.FOVFillColor or self.Config.FOVColor or Color3.fromRGB(255, 255, 255)
        self.FillCircle.Transparency = self.Config.FOVFillTransparency or 0.9
        self.FillCircle.Filled = true
        self.FillCircle.NumSides = 64
    end
end

--[[
    Removes Drawing objects.
]]
function FOVCircle.DestroyDrawing(self: FOVCircle)
    if self.Circle then
        self.Circle:Remove()
        self.Circle = nil
    end
    if self.FillCircle then
        self.FillCircle:Remove()
        self.FillCircle = nil
    end
end

--[[
    Enables the FOV circle visualization.
]]
function FOVCircle.Enable(self: FOVCircle)
    if self.Enabled then return end
    self.Enabled = true

    self:CreateDrawing()

    self.Connection = RunService.RenderStepped:Connect(function()
        self:Update()
    end)
end

--[[
    Disables the FOV circle visualization.
]]
function FOVCircle.Disable(self: FOVCircle)
    self.Enabled = false

    if self.Connection then
        self.Connection:Disconnect()
        self.Connection = nil
    end

    self:DestroyDrawing()
end

--[[
    Destroys the module.
]]
function FOVCircle.Destroy(self: FOVCircle)
    self:Disable()
end

--[[
    Calculates the dynamic FOV size based on player state.
    Increases FOV when moving/aiming for better target acquisition.
]]
function FOVCircle.GetDynamicSize(self: FOVCircle): number
    local baseSize = self.Config.FOVSize or 150

    if not self.Config.DynamicFOV then
        return baseSize
    end

    local character = Utils.Player.GetCharacter(LocalPlayer)
    if not character then return baseSize end

    local humanoid = Utils.Player.GetHumanoid(character)
    if not humanoid then return baseSize end

    local walkSpeed = humanoid.WalkSpeed
    local state = humanoid:GetState()

    -- Scale FOV based on movement state
    local multiplier = 1.0

    if state == Enum.HumanoidStateType.Running then
        multiplier = 1.2
    elseif state == Enum.HumanoidStateType.Jumping then
        multiplier = 1.3
    elseif state == Enum.HumanoidStateType.Freefall then
        multiplier = 1.4
    end

    -- Additional scale based on walk speed ratio
    local speedRatio = walkSpeed / 16 -- 16 is default walkspeed
    multiplier += (speedRatio - 1) * 0.3

    return baseSize * multiplier
end

--[[
    Main update loop. Positions and sizes the circle.
]]
function FOVCircle.Update(self: FOVCircle)
    if not self.Enabled or not self.Circle then return end

    local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    local size = self:GetDynamicSize()

    -- Update main circle
    self.Circle.Position = center
    self.Circle.Radius = size
    self.Circle.Visible = true
    self.Circle.Color = self.Config.FOVColor or Color3.fromRGB(255, 255, 255)
    self.Circle.Thickness = self.Config.FOVThickness or 1
    self.Circle.Transparency = self.Config.FOVTransparency or 0.5

    -- Update fill circle
    if self.FillCircle and self.Config.FOVFilled then
        self.FillCircle.Position = center
        self.FillCircle.Radius = size
        self.FillCircle.Visible = true
        self.FillCircle.Color = self.Config.FOVFillColor or self.Config.FOVColor or Color3.fromRGB(255, 255, 255)
        self.FillCircle.Transparency = self.Config.FOVFillTransparency or 0.9
    elseif self.FillCircle then
        self.FillCircle.Visible = false
    end
end

--[[
    Updates configuration at runtime.
]]
function FOVCircle.SetConfig(self: FOVCircle, config: Types.AimbotConfig)
    self.Config = config
    -- Recreate drawings if fill setting changed
    if self.Enabled then
        self:DestroyDrawing()
        self:CreateDrawing()
    end
end

return FOVCircle
