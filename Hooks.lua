--[[
    Anihilation Framework - Hooks Module
    
    Provides safe wrappers for low-level executor functions:
    - getrawmetatable
    - hookfunction
    - newcclosure
    - Property spoofing
    
    All hooks are tracked internally so they can be restored on cleanup.
    This is critical for anti-detection and safe unloading.
]]

local Hooks = {}

-- ============================================================================
-- INTERNAL STATE
-- ============================================================================

-- Stores all active hooks for restoration
Hooks._activeHooks = {
    functions = {} :: { { target: any, original: any, new: any, restored: boolean } },
    metamethods = {} :: { { object: any, method: string, original: any, new: any, restored: boolean } },
    properties = {} :: { { object: any, property: string, spoofValue: any, active: boolean } },
}

-- Cache for the game's metatable (used by spoofers)
local gameMetatable: any = nil
local originalIndex: any = nil
local originalNamecall: any = nil

-- ============================================================================
-- SAFE WRAPPERS
-- ============================================================================

--[[
    Safely call getrawmetatable with error handling.
    Some executors may restrict access to certain instances.
    
    @param instance any - The instance to get the metatable of
    @return any - The raw metatable, or nil if unavailable
]]
function Hooks.GetRawMetatable(instance: any): any
    if typeof(getrawmetatable) ~= "function" then
        return nil
    end
    
    local ok, result = pcall(function()
        return getrawmetatable(instance)
    end)
    
    if ok then
        return result
    end
    
    return nil
end

--[[
    Safely call setreadonly with error handling.
    
    @param mt any - Metatable to modify
    @param value boolean - true to make readonly, false to allow writes
]]
function Hooks.SetReadonly(mt: any, value: boolean)
    if typeof(setreadonly) ~= "function" then
        return
    end
    
    pcall(function()
        setreadonly(mt, value)
    end)
end

--[[
    Safely create a new C closure from a function.
    NewCClosures help evade detection by masking the function's identity.
    
    @param func function - The function to wrap
    @return function - The wrapped function, or the original if unavailable
]]
function Hooks.NewCClosure(func: (...any) -> (...any)): (...any) -> (...any)
    if typeof(newcclosure) == "function" then
        local ok, result = pcall(function()
            return newcclosure(func)
        end)
        if ok and typeof(result) == "function" then
            return result
        end
    end
    
    -- Fallback: return original function
    return func
end

--[[
    Safely hook a function, replacing it with a new implementation.
    The original function is returned so it can still be called.
    
    @param original function - The function to hook
    @param new function - The replacement function
    @return function? - The original function (for calling inside the hook), or nil on failure
]]
function Hooks.HookFunction(original: any, new: any): any
    if typeof(hookfunction) ~= "function" then
        return nil
    end
    
    local ok, oldFunc = pcall(function()
        return hookfunction(original, new)
    end)
    
    if ok and oldFunc then
        table.insert(Hooks._activeHooks.functions, {
            target = original,
            original = oldFunc,
            new = new,
            restored = false,
        })
        return oldFunc
    end
    
    return nil
end

--[[
    Hook a specific method on an instance by name.
    This is a convenience wrapper over HookFunction that retrieves
    the method automatically.
    
    @param instance any - The instance containing the method
    @param methodName string - Name of the method to hook
    @param newFunction function - The replacement function
    @return (boolean, function?) - Success flag and original function
]]
function Hooks.HookMethod(instance: any, methodName: string, newFunction: (...any) -> (...any)): (boolean, any)
    local method = instance[methodName]
    if typeof(method) ~= "function" then
        return false, nil
    end
    
    local original = Hooks.HookFunction(method, newFunction)
    if original then
        table.insert(Hooks._activeHooks.metamethods, {
            object = instance,
            method = methodName,
            original = original,
            new = newFunction,
            restored = false,
        })
        return true, original
    end
    
    return false, nil
end

-- ============================================================================
-- PROPERTY SPOOFER
-- ============================================================================

--[[
    The Spoofer subsystem intercepts __index calls on the game's
    metatable to return fake values for specific instance properties.
    
    This is used to hide modifications from anti-cheat checks that
    read game state through the metatable.
]]

Hooks.Spoofer = {}

--[[
    Initialize the spoofer by hooking the game's __index metamethod.
    Must be called before any properties are spoofed.
]]
function Hooks.Spoofer.Init()
    if gameMetatable then
        return -- Already initialized
    end
    
    gameMetatable = Hooks.GetRawMetatable(game)
    if not gameMetatable then
        return
    end
    
    Hooks.SetReadonly(gameMetatable, false)
    
    -- Cache original __index
    originalIndex = gameMetatable.__index
    
    -- Replace __index with our interceptor
    gameMetatable.__index = Hooks.NewCClosure(function(self, key)
        -- Check if this property is being spoofed
        for _, spoof in ipairs(Hooks._activeHooks.properties) do
            if spoof.active and self == spoof.object and key == spoof.property then
                return spoof.spoofValue
            end
        end
        
        -- Fall back to original behavior
        if typeof(originalIndex) == "function" then
            return originalIndex(self, key)
        else
            return originalIndex[key]
        end
    end)
    
    Hooks.SetReadonly(gameMetatable, true)
end

--[[
    Spoof a property on a specific instance.
    When any code reads instance.property through the metatable,
    the spoofed value will be returned instead.
    
    @param instance Instance - The instance to spoof
    @param property string - Property name
    @param value any - Fake value to return
    @return boolean - True if spoof was registered
]]
function Hooks.Spoofer.Set(instance: Instance, property: string, value: any): boolean
    if not gameMetatable then
        Hooks.Spoofer.Init()
    end
    
    if not gameMetatable then
        return false
    end
    
    -- Remove any existing spoof for this instance+property
    Hooks.Spoofer.Remove(instance, property)
    
    table.insert(Hooks._activeHooks.properties, {
        object = instance,
        property = property,
        spoofValue = value,
        active = true,
    })
    
    return true
end

--[[
    Remove a property spoof.
    
    @param instance Instance - The spoofed instance
    @param property string - Property name
    @return boolean - True if a spoof was removed
]]
function Hooks.Spoofer.Remove(instance: Instance, property: string): boolean
    for i = #Hooks._activeHooks.properties, 1, -1 do
        local spoof = Hooks._activeHooks.properties[i]
        if spoof.object == instance and spoof.property == property then
            table.remove(Hooks._activeHooks.properties, i)
            return true
        end
    end
    return false
end

--[[
    Clear all active property spoofs.
]]
function Hooks.Spoofer.Clear()
    for _, spoof in ipairs(Hooks._activeHooks.properties) do
        spoof.active = false
    end
    Hooks._activeHooks.properties = {}
end

--[[
    Get the list of currently spoofed properties.
    
    @return { { Instance: Instance, Property: string, Value: any } }
]]
function Hooks.Spoofer.List(): { { Instance: Instance, Property: string, Value: any } }
    local list = {}
    for _, spoof in ipairs(Hooks._activeHooks.properties) do
        if spoof.active then
            table.insert(list, {
                Instance = spoof.object,
                Property = spoof.property,
                Value = spoof.spoofValue,
            })
        end
    end
    return list
end

-- ============================================================================
-- RESTORATION
-- ============================================================================

--[[
    Restore all active hooks to their original state.
    This should be called on script unload or when cleaning up.
    
    Restoration order:
    1. Property spoofs (clear the interceptor state)
    2. Metamethod hooks
    3. Function hooks
]]
function Hooks.RestoreAll()
    -- Step 1: Clear property spoofs
    Hooks.Spoofer.Clear()
    
    -- Step 2: Restore metamethod hooks
    for _, hook in ipairs(Hooks._activeHooks.metamethods) do
        if not hook.restored then
            pcall(function()
                hookfunction(hook.object[hook.method], hook.original)
            end)
            hook.restored = true
        end
    end
    
    -- Step 3: Restore function hooks
    for _, hook in ipairs(Hooks._activeHooks.functions) do
        if not hook.restored then
            pcall(function()
                hookfunction(hook.target, hook.original)
            end)
            hook.restored = true
        end
    end
    
    -- Step 4: Restore __index if we modified it
    if gameMetatable and originalIndex then
        Hooks.SetReadonly(gameMetatable, false)
        gameMetatable.__index = originalIndex
        Hooks.SetReadonly(gameMetatable, true)
        gameMetatable = nil
        originalIndex = nil
    end
end

--[[
    Get a summary of all active hooks.
    Useful for debugging.
    
    @return { functions: number, metamethods: number, properties: number }
]]
function Hooks.GetActiveCount(): { functions: number, metamethods: number, properties: number }
    local functionCount = 0
    for _, h in ipairs(Hooks._activeHooks.functions) do
        if not h.restored then
            functionCount += 1
        end
    end
    
    local metamethodCount = 0
    for _, h in ipairs(Hooks._activeHooks.metamethods) do
        if not h.restored then
            metamethodCount += 1
        end
    end
    
    local propertyCount = 0
    for _, p in ipairs(Hooks._activeHooks.properties) do
        if p.active then
            propertyCount += 1
        end
    end
    
    return {
        functions = functionCount,
        metamethods = metamethodCount,
        properties = propertyCount,
    }
end

return Hooks
