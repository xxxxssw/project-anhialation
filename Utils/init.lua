--[[
    Anihilation Framework - Utils Module
    Shared utilities used across all framework modules.
]]

local Utils = {}

-- Services
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

-- Math Utilities

function Utils.Lerp(a: number, b: number, t: number): number
    return a + (b - a) * math.clamp(t, 0, 1)
end

function Utils.LerpVector2(a: Vector2, b: Vector2, t: number): Vector2
    return Vector2.new(
        Utils.Lerp(a.X, b.X, t),
        Utils.Lerp(a.Y, b.Y, t)
    )
end

function Utils.LerpVector3(a: Vector3, b: Vector3, t: number): Vector3
    return Vector3.new(
        Utils.Lerp(a.X, b.X, t),
        Utils.Lerp(a.Y, b.Y, t),
        Utils.Lerp(a.Z, b.Z, t)
    )
end

function Utils.Round(num: number, decimals: number?): number
    local mult = 10 ^ (decimals or 0)
    return math.floor(num * mult + 0.5) / mult
end

function Utils.Clamp(num: number, min: number, max: number): number
    return math.clamp(num, min, max)
end

function Utils.Map(value: number, inMin: number, inMax: number, outMin: number, outMax: number): number
    return outMin + (outMax - outMin) * ((value - inMin) / (inMax - inMin))
end

function Utils.RandomRange(min: number, max: number): number
    return min + math.random() * (max - min)
end

function Utils.RandomVector2(range: number): Vector2
    return Vector2.new(
        Utils.RandomRange(-range, range),
        Utils.RandomRange(-range, range)
    )
end

function Utils.RandomVector3(range: number): Vector3
    return Vector3.new(
        Utils.RandomRange(-range, range),
        Utils.RandomRange(-range, range),
        Utils.RandomRange(-range, range)
    )
end

function Utils.Distance2D(a: Vector2, b: Vector2): number
    return (a - b).Magnitude
end

function Utils.Distance3D(a: Vector3, b: Vector3): number
    return (a - b).Magnitude
end

function Utils.AngleBetween(vec1: Vector3, vec2: Vector3): number
    return math.acos(math.clamp(vec1.Unit:Dot(vec2.Unit), -1, 1))
end

function Utils.DirectionToAngle(dir: Vector3): Vector2
    return Vector2.new(
        math.atan2(dir.X, dir.Z),
        math.asin(dir.Y / dir.Magnitude)
    )
end

function Utils.AngleToDirection(yaw: number, pitch: number): Vector3
    return Vector3.new(
        math.cos(pitch) * math.sin(yaw),
        math.sin(pitch),
        math.cos(pitch) * math.cos(yaw)
    )
end

function Utils.QuadraticBezier(t: number, p0: Vector3, p1: Vector3, p2: Vector3): Vector3
    local l1 = p0:Lerp(p1, t)
    local l2 = p1:Lerp(p2, t)
    return l1:Lerp(l2, t)
end

function Utils.CubicBezier(t: number, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3): Vector3
    local l1 = p0:Lerp(p1, t)
    local l2 = p1:Lerp(p2, t)
    local l3 = p2:Lerp(p3, t)
    local a = l1:Lerp(l2, t)
    local b = l2:Lerp(l3, t)
    return a:Lerp(b, t)
end

-- Easing Functions

Utils.Easing = {}

function Utils.Easing.Linear(t: number): number
    return t
end

function Utils.Easing.QuadIn(t: number): number
    return t * t
end

function Utils.Easing.QuadOut(t: number): number
    return 1 - (1 - t) * (1 - t)
end

function Utils.Easing.QuadInOut(t: number): number
    return t < 0.5 and 2 * t * t or 1 - math.pow(-2 * t + 2, 2) / 2
end

function Utils.Easing.CubicIn(t: number): number
    return t * t * t
end

function Utils.Easing.CubicOut(t: number): number
    return 1 - math.pow(1 - t, 3)
end

function Utils.Easing.Elastic(t: number): number
    local c4 = (2 * math.pi) / 3
    return t == 0 and 0 or t == 1 and 1 or -math.pow(2, 10 * t - 10) * math.sin((t * 10 - 10.75) * c4)
end

function Utils.Easing.BackIn(t: number): number
    local c1 = 1.70158
    local c3 = c1 + 1
    return c3 * t * t * t - c1 * t * t
end

function Utils.Easing.BackOut(t: number): number
    local c1 = 1.70158
    local c3 = c1 + 1
    return 1 + c3 * math.pow(t - 1, 3) + c1 * math.pow(t - 1, 2)
end

-- Color Utilities

function Utils.Color.Lerp(color1: Color3, color2: Color3, t: number): Color3
    return Color3.new(
        Utils.Lerp(color1.R, color2.R, t),
        Utils.Lerp(color1.G, color2.G, t),
        Utils.Lerp(color1.B, color2.B, t)
    )
end

function Utils.Color.HexToRGB(hex: string): Color3
    hex = hex:gsub("#", "")
    local r = tonumber(hex:sub(1, 2), 16) / 255
    local g = tonumber(hex:sub(3, 4), 16) / 255
    local b = tonumber(hex:sub(5, 6), 16) / 255
    return Color3.new(r, g, b)
end

function Utils.Color.RGBToHex(color: Color3): string
    return string.format("#%02X%02X%02X", math.floor(color.R * 255), math.floor(color.G * 255), math.floor(color.B * 255))
end

function Utils.Color.HSVToRGB(h: number, s: number, v: number): Color3
    return Color3.fromHSV(h, s, v)
end

function Utils.Color.RGBToHSV(color: Color3): (number, number, number)
    local h, s, v = Color3.toHSV(color)
    return h, s, v
end

function Utils.Color.Brighten(color: Color3, amount: number): Color3
    local h, s, v = Color3.toHSV(color)
    return Color3.fromHSV(h, s, math.min(v + amount, 1))
end

function Utils.Color.Darken(color: Color3, amount: number): Color3
    local h, s, v = Color3.toHSV(color)
    return Color3.fromHSV(h, s, math.max(v - amount, 0))
end

function Utils.Color.Saturate(color: Color3, amount: number): Color3
    local h, s, v = Color3.toHSV(color)
    return Color3.fromHSV(h, math.min(s + amount, 1), v)
end

function Utils.Color.Desaturate(color: Color3, amount: number): Color3
    local h, s, v = Color3.toHSV(color)
    return Color3.fromHSV(h, math.max(s - amount, 0), v)
end

function Utils.Color.FromHealth(health: number, maxHealth: number): Color3
    local ratio = math.clamp(health / maxHealth, 0, 1)
    return Color3.fromRGB(
        math.floor(255 * (1 - ratio)),
        math.floor(255 * ratio),
        0
    )
end

function Utils.Color.Rainbow(speed: number, offset: number): Color3
    return Color3.fromHSV((tick() * speed + offset) % 1, 1, 1)
end

-- Drawing API Utilities

function Utils.Drawing.New(type: string): any
    return Drawing.new(type)
end

function Utils.Drawing.SetProperty(obj: any, property: string, value: any)
    if obj and obj[property] ~= nil then
        obj[property] = value
    end
end

function Utils.Drawing.FadeOut(obj: any, duration: number, callback: (() -> ())?)
    local startAlpha = obj.Transparency
    local startTime = tick()
    
    local connection
    connection = RunService.RenderStepped:Connect(function()
        local elapsed = tick() - startTime
        local progress = math.min(elapsed / duration, 1)
        
        obj.Transparency = Utils.Lerp(startAlpha, 1, progress)
        
        if progress >= 1 then
            obj.Visible = false
            connection:Disconnect()
            if callback then callback() end
        end
    end)
end

function Utils.Drawing.FadeIn(obj: any, duration: number, callback: (() -> ())?)
    local targetAlpha = obj.Transparency
    obj.Transparency = 1
    obj.Visible = true
    
    local startTime = tick()
    local connection
    connection = RunService.RenderStepped:Connect(function()
        local elapsed = tick() - startTime
        local progress = math.min(elapsed / duration, 1)
        
        obj.Transparency = Utils.Lerp(1, targetAlpha, progress)
        
        if progress >= 1 then
            connection:Disconnect()
            if callback then callback() end
        end
    end)
end

-- Player Utilities

function Utils.Player.GetCharacter(player: Player): Model?
    return player and player.Character
end

function Utils.Player.GetHumanoid(character: Model): Humanoid?
    return character and character:FindFirstChildOfClass("Humanoid")
end

function Utils.Player.GetRootPart(character: Model): BasePart?
    return character and (character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Torso"))
end

function Utils.Player.GetHead(character: Model): BasePart?
    return character and character:FindFirstChild("Head")
end

function Utils.Player.GetHealth(humanoid: Humanoid): number
    return humanoid and humanoid.Health or 0
end

function Utils.Player.GetMaxHealth(humanoid: Humanoid): number
    return humanoid and humanoid.MaxHealth or 100
end

function Utils.Player.GetTeam(player: Player): Team?
    return player and player.Team
end

function Utils.Player.IsEnemy(player: Player): boolean
    if not player then return false end
    local localTeam = LocalPlayer.Team
    local playerTeam = player.Team
    return not localTeam or not playerTeam or localTeam ~= playerTeam
end

function Utils.Player.GetDistance(character: Model): number
    local rootPart = Utils.Player.GetRootPart(character)
    if not rootPart then return math.huge end
    return (rootPart.Position - Camera.CFrame.Position).Magnitude
end

function Utils.Player.GetScreenPosition(worldPos: Vector3): (Vector2, boolean)
    local screenPos, onScreen = Camera:WorldToViewportPoint(worldPos)
    return Vector2.new(screenPos.X, screenPos.Y), onScreen
end

function Utils.Player.GetBoundingBox(character: Model): (Vector3, Vector3)
    local parts = {}
    for _, part in ipairs(character:GetDescendants()) do
        if part:IsA("BasePart") then
            table.insert(parts, part)
        end
    end
    
    if #parts == 0 then
        return Vector3.zero, Vector3.zero
    end
    
    local minPos = Vector3.new(math.huge, math.huge, math.huge)
    local maxPos = Vector3.new(-math.huge, -math.huge, -math.huge)
    
    for _, part in ipairs(parts) do
        local cframe = part.CFrame
        local size = part.Size
        local corners = {
            cframe * CFrame.new(-size.X/2, -size.Y/2, -size.Z/2),
            cframe * CFrame.new(-size.X/2, -size.Y/2, size.Z/2),
            cframe * CFrame.new(-size.X/2, size.Y/2, -size.Z/2),
            cframe * CFrame.new(-size.X/2, size.Y/2, size.Z/2),
            cframe * CFrame.new(size.X/2, -size.Y/2, -size.Z/2),
            cframe * CFrame.new(size.X/2, -size.Y/2, size.Z/2),
            cframe * CFrame.new(size.X/2, size.Y/2, -size.Z/2),
            cframe * CFrame.new(size.X/2, size.Y/2, size.Z/2),
        }
        
        for _, corner in ipairs(corners) do
            local pos = corner.Position
            minPos = Vector3.new(math.min(minPos.X, pos.X), math.min(minPos.Y, pos.Y), math.min(minPos.Z, pos.Z))
            maxPos = Vector3.new(math.max(maxPos.X, pos.X), math.max(maxPos.Y, pos.Y), math.max(maxPos.Z, pos.Z))
        end
    end
    
    return minPos, maxPos
end

function Utils.Player.GetSkeletonPoints(character: Model): { [string]: Vector3 }
    local points = {}
    local r15Bones = {
        "Head",
        "UpperTorso", "LowerTorso",
        "LeftUpperArm", "LeftLowerArm", "LeftHand",
        "RightUpperArm", "RightLowerArm", "RightHand",
        "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
        "RightUpperLeg", "RightLowerLeg", "RightFoot",
    }
    local r6Bones = {
        "Head", "Torso",
        "Left Arm", "Right Arm",
        "Left Leg", "Right Leg",
    }
    
    local boneList = character:FindFirstChild("UpperTorso") and r15Bones or r6Bones
    
    for _, boneName in ipairs(boneList) do
        local part = character:FindFirstChild(boneName)
        if part and part:IsA("BasePart") then
            points[boneName] = part.Position
        end
    end
    
    return points
end

-- Visibility Check

function Utils.Visibility.IsVisible(target: BasePart, origin: Vector3?): boolean
    origin = origin or Camera.CFrame.Position
    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Blacklist
    rayParams.FilterDescendantsInstances = {LocalPlayer.Character}
    
    local result = workspace:Raycast(origin, (target.Position - origin).Unit * 1000, rayParams)
    if result then
        return result.Instance:IsDescendantOf(target.Parent)
    end
    
    return true
end

function Utils.Visibility.GetPenetration(target: BasePart, origin: Vector3?): (boolean, number)
    origin = origin or Camera.CFrame.Position
    local direction = (target.Position - origin).Unit
    local distance = (target.Position - origin).Magnitude
    
    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Blacklist
    rayParams.FilterDescendantsInstances = {LocalPlayer.Character}
    
    local penetrated = 0
    local currentPos = origin
    
    while penetrated < 4 do
        local result = workspace:Raycast(currentPos, direction * distance, rayParams)
        if not result then
            return true, penetrated
        end
        
        if result.Instance:IsDescendantOf(target.Parent) then
            return true, penetrated
        end
        
        penetrated += 1
        currentPos = result.Position + direction * 0.1
        table.insert(rayParams.FilterDescendantsInstances, result.Instance)
    end
    
    return false, penetrated
end

-- Input Utilities

function Utils.Input.IsKeyDown(key: Enum.KeyCode): boolean
    return UserInputService:IsKeyDown(key)
end

function Utils.Input.IsMouseButtonDown(button: Enum.UserInputType): boolean
    return UserInputService:IsMouseButtonPressed(button)
end

function Utils.Input.GetMousePosition(): Vector2
    return UserInputService:GetMouseLocation()
end

function Utils.Input.KeybindToString(key: Enum.KeyCode): string
    return key.Name
end

function Utils.Input.StringToKeybind(str: string): Enum.KeyCode
    return Enum.KeyCode[str]
end

-- Tween Utilities

function Utils.Tween.Create(instance: Instance, info: TweenInfo, properties: { [string]: any }): Tween
    local tween = TweenService:Create(instance, info, properties)
    tween:Play()
    return tween
end

function Utils.Tween.Fade(instance: GuiObject, targetAlpha: number, duration: number): Tween
    return Utils.Tween.Create(instance, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        BackgroundTransparency = targetAlpha,
    })
end

function Utils.Tween.Scale(instance: GuiObject, targetScale: number, duration: number): Tween
    return Utils.Tween.Create(instance, TweenInfo.new(duration, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Size = UDim2.new(targetScale, 0, targetScale, 0),
    })
end

function Utils.Tween.Move(instance: GuiObject, targetPos: UDim2, duration: number): Tween
    return Utils.Tween.Create(instance, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Position = targetPos,
    })
end

function Utils.Tween.Color(instance: GuiObject, targetColor: Color3, duration: number): Tween
    return Utils.Tween.Create(instance, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        BackgroundColor3 = targetColor,
    })
end

-- String Utilities

function Utils.String.FormatNumber(num: number): string
    if num >= 1000000 then
        return string.format("%.1fM", num / 1000000)
    elseif num >= 1000 then
        return string.format("%.1fK", num / 1000)
    else
        return tostring(math.floor(num))
    end
end

function Utils.String.Truncate(str: string, maxLength: number): string
    if #str <= maxLength then return str end
    return str:sub(1, maxLength - 3) .. "..."
end

function Utils.String.Split(str: string, delimiter: string): { string }
    local result = {}
    for match in str:gmatch("([^" .. delimiter .. "]+)") do
        table.insert(result, match)
    end
    return result
end

-- Table Utilities

function Utils.Table.DeepCopy<T>(t: T): T
    if type(t) ~= "table" then return t end
    local copy = {}
    for k, v in pairs(t) do
        copy[k] = Utils.Table.DeepCopy(v)
    end
    return setmetatable(copy, getmetatable(t))
end

function Utils.Table.Merge<T>(base: T, override: T): T
    local result = Utils.Table.DeepCopy(base)
    for k, v in pairs(override) do
        if type(v) == "table" and type(result[k]) == "table" then
            result[k] = Utils.Table.Merge(result[k], v)
        else
            result[k] = v
        end
    end
    return result
end

function Utils.Table.Filter<T>(t: { T }, predicate: (T) -> boolean): { T }
    local result = {}
    for _, v in ipairs(t) do
        if predicate(v) then
            table.insert(result, v)
        end
    end
    return result
end

function Utils.Table.Map<T, R>(t: { T }, mapper: (T) -> R): { R }
    local result = {}
    for _, v in ipairs(t) do
        table.insert(result, mapper(v))
    end
    return result
end

function Utils.Table.Find<T>(t: { T }, predicate: (T) -> boolean): T?
    for _, v in ipairs(t) do
        if predicate(v) then
            return v
        end
    end
    return nil
end

function Utils.Table.Contains<T>(t: { T }, value: T): boolean
    for _, v in ipairs(t) do
        if v == value then
            return true
        end
    end
    return false
end

-- Performance Utilities

function Utils.Perf.FPS(): number
    local lastTick = tick()
    local frameCount = 0
    local fps = 60
    
    RunService.RenderStepped:Connect(function()
        frameCount += 1
        local currentTick = tick()
        if currentTick - lastTick >= 1 then
            fps = frameCount
            frameCount = 0
            lastTick = currentTick
        end
    end)
    
    return fps
end

function Utils.Perf.GetPing(): number
    return LocalPlayer:GetNetworkPing() * 1000
end

function Utils.Perf.FormatBytes(bytes: number): string
    local units = {"B", "KB", "MB", "GB"}
    local unitIndex = 1
    while bytes >= 1024 and unitIndex < #units do
        bytes = bytes / 1024
        unitIndex += 1
    end
    return string.format("%.2f %s", bytes, units[unitIndex])
end

-- Security / Anti-Detection

function Utils.Security.SpoofProperty(instance: Instance, property: string, value: any)
    local success, oldIndex = pcall(function()
        return getrawmetatable(game).__index
    end)
    
    if success and oldIndex then
        local newIndex = function(self, key)
            if self == instance and key == property then
                return value
            end
            return oldIndex(self, key)
        end
        
        hookfunction(oldIndex, newIndex)
    end
end

function Utils.Security.SpoofCFrame(targetCFrame: CFrame)
    -- Spoof camera CFrame for silent aim
    local oldIndex = getrawmetatable(game).__index
    setreadonly(getrawmetatable(game), false)
    
    getrawmetatable(game).__index = function(self, key)
        if self == Camera and key == "CFrame" then
            return targetCFrame
        end
        return oldIndex(self, key)
    end
    
    setreadonly(getrawmetatable(game), true)
end

-- Console Logging

Utils.Console = {}
Utils.Console.Enabled = true
Utils.Console.LogLevel = "Info"

local LogLevels = {
    Debug = 1,
    Info = 2,
    Warning = 3,
    Error = 4,
}

function Utils.Console.Log(message: string, level: string?)
    level = level or "Info"
    if LogLevels[level] < LogLevels[Utils.Console.LogLevel] then
        return
    end
    
    local colors = {
        Debug = "\27[36m",
        Info = "\27[32m",
        Warning = "\27[33m",
        Error = "\27[31m",
    }
    
    local prefix = string.format("[%s][%s]", os.date("%H:%M:%S"), level)
    print(prefix, message)
end

function Utils.Console.Debug(message: string)
    Utils.Console.Log(message, "Debug")
end

function Utils.Console.Info(message: string)
    Utils.Console.Log(message, "Info")
end

function Utils.Console.Warn(message: string)
    Utils.Console.Log(message, "Warning")
end

function Utils.Console.Error(message: string)
    Utils.Console.Log(message, "Error")
end

return Utils
