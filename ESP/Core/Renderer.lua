--[[
    ESP Core - Renderer
    
    Central renderer that manages all Drawing objects with object pooling,
    z-ordering, and batch updates. Every feature module requests Drawing
    objects from here rather than creating them directly.
]]

local Renderer = {}
Renderer.__index = Renderer

-- Services
local RunService = game:GetService("RunService")

-- Object pools by Drawing type
local Pools: { [string]: { any } } = {}
local ActiveObjects: { [any]: boolean } = {}

-- Z-ordering layers (higher = drawn on top)
local ZLayers = {
    Background = 1,
    Box = 2,
    HealthBar = 3,
    Skeleton = 4,
    Snapline = 5,
    Text = 6,
    Overlay = 7,
}

--[[
    Get a Drawing object from the pool, or create a new one if the pool is empty.
]]
function Renderer.Get(type: string): any
    Pools[type] = Pools[type] or {}
    
    local pool = Pools[type]
    local obj
    
    if #pool > 0 then
        obj = table.remove(pool)
    else
        obj = Drawing.new(type)
    end
    
    ActiveObjects[obj] = true
    return obj
end

--[[
    Return a Drawing object to the pool for reuse.
    Resets common properties before pooling.
]]
function Renderer.Release(obj: any)
    if not obj then return end
    
    ActiveObjects[obj] = nil
    
    -- Reset to safe defaults
    obj.Visible = false
    obj.Color = Color3.new(1, 1, 1)
    obj.Transparency = 1
    
    if obj.Thickness then
        obj.Thickness = 1
    end
    
    if obj.Text then
        obj.Text = ""
    end
    
    if obj.Size then
        obj.Size = 12
    end
    
    if obj.Font then
        obj.Font = 0
    end
    
    -- Determine pool from object type
    local typeStr = "Unknown"
    if obj.PointA then
        typeStr = "Line"
    elseif obj.Text then
        typeStr = "Text"
    elseif obj.Filled ~= nil and obj.Size then
        typeStr = "Circle"
    elseif obj.Filled ~= nil and obj.Size then
        typeStr = "Square"
    elseif obj.PointA and obj.PointB and obj.PointC then
        typeStr = "Triangle"
    end
    
    Pools[typeStr] = Pools[typeStr] or {}
    table.insert(Pools[typeStr], obj)
end

--[[
    Release multiple Drawing objects at once.
]]
function Renderer.ReleaseBatch(objects: { any })
    for _, obj in ipairs(objects) do
        Renderer.Release(obj)
    end
end

--[[
    Destroy all active Drawing objects and clear pools.
    Call on ESP disable / destroy.
]]
function Renderer.Clear()
    for obj, _ in pairs(ActiveObjects) do
        pcall(function()
            obj:Remove()
        end)
    end
    
    table.clear(ActiveObjects)
    
    for typeStr, pool in pairs(Pools) do
        for _, obj in ipairs(pool) do
            pcall(function()
                obj:Remove()
            end)
        end
        table.clear(Pools[typeStr])
    end
end

--[[
    Get the z-layer priority for a feature type.
]]
function Renderer.GetZLayer(layerName: string): number
    return ZLayers[layerName] or 5
end

--[[
    Batch update a set of Drawing objects by applying a property table.
    Only sets properties that have actually changed (FPS optimization).
]]
function Renderer.BatchUpdate(objects: { any }, properties: { [string]: any })
    for _, obj in ipairs(objects) do
        for key, value in pairs(properties) do
            if obj[key] ~= nil and obj[key] ~= value then
                obj[key] = value
            end
        end
    end
end

--[[
    Set visibility on a batch of Drawing objects.
]]
function Renderer.BatchSetVisible(objects: { any }, visible: boolean)
    for _, obj in ipairs(objects) do
        if obj.Visible ~= visible then
            obj.Visible = visible
        end
    end
end

--[[
    Set color on a batch of Drawing objects.
]]
function Renderer.BatchSetColor(objects: { any }, color: Color3)
    for _, obj in ipairs(objects) do
        if obj.Color ~= color then
            obj.Color = color
        end
    end
end

--[[
    Set transparency on a batch of Drawing objects.
]]
function Renderer.BatchSetTransparency(objects: { any }, transparency: number)
    for _, obj in ipairs(objects) do
        if obj.Transparency ~= transparency then
            obj.Transparency = transparency
        end
    end
end

return Renderer
