--[[
    Anihilation Framework - Config Saver
    
    Handles saving configurations to file, string export, and clipboard.
    Responsible for:
    - Serialization of special Roblox types (Color3, UDim2, Enum)
    - File writes via writefile (executor API)
    - Clipboard fallback via setclipboard
    - In-memory fallback when file system is unavailable
]]

local Saver = {}

-- Services
local HttpService = game:GetService("HttpService")

-- Constants
local CONFIG_FOLDER = "Anihilation/Configs"
local FILE_EXTENSION = ".json"

-- In-memory cache for fallback when file system is unavailable
Saver.MemoryCache = {} :: { [string]: string }

--[[
    ============================================================================
    SPECIAL TYPE SERIALIZATION HELPERS
    ============================================================================
    
    Roblox types like Color3, UDim2, and Enum values cannot be natively
    serialized by HttpService:JSONEncode. We convert them to marker tables
    that can safely traverse JSON.
]]

--[[
    Convert a single value to its serializable representation.
    
    Color3        -> { __type = "Color3", R = 0-1, G = 0-1, B = 0-1 }
    UDim2         -> { __type = "UDim2", X = {Scale, Offset}, Y = {...} }
    Enum.KeyCode  -> { __type = "Enum.KeyCode", Value = string }
    Enum.Font     -> { __type = "Enum.Font", Value = string }
    Enum.UserInputType -> { __type = "Enum.UserInputType", Value = string }
]]
function Saver.SerializeValue(value: any): any
    local valueType = typeof(value)
    
    if valueType == "Color3" then
        return {
            __type = "Color3",
            R = value.R,
            G = value.G,
            B = value.B,
        }
    elseif valueType == "UDim2" then
        return {
            __type = "UDim2",
            X = { Scale = value.X.Scale, Offset = value.X.Offset },
            Y = { Scale = value.Y.Scale, Offset = value.Y.Offset },
        }
    elseif valueType == "EnumItem" then
        local enumType = tostring(value.EnumType)
        if enumType == "KeyCode" then
            return { __type = "Enum.KeyCode", Value = value.Name }
        elseif enumType == "Font" then
            return { __type = "Enum.Font", Value = value.Name }
        elseif enumType == "UserInputType" then
            return { __type = "Enum.UserInputType", Value = value.Name }
        else
            -- Fallback for unknown enum types
            return { __type = "Enum." .. enumType, Value = value.Name }
        end
    elseif valueType == "table" then
        local result = {}
        for k, v in pairs(value) do
            result[k] = Saver.SerializeValue(v)
        end
        return result
    end
    
    -- Primitives pass through unchanged
    return value
end

--[[
    Serialize a full config table into a JSON string.
    All special Roblox types are converted to marker tables first.
    
    @param config table - Config to serialize
    @return (boolean, string) - Success flag and JSON string or error
]]
function Saver.Serialize(config: { [string]: any }): (boolean, string)
    local serializable = Saver.SerializeValue(config)
    
    local ok, jsonString = pcall(function()
        return HttpService:JSONEncode(serializable)
    end)
    
    if not ok then
        return false, "JSON encode failed: " .. tostring(jsonString)
    end
    
    return true, jsonString
end

--[[
    ============================================================================
    FILE SYSTEM SAVING
    ============================================================================
]]

--[[
    Ensure the config directory exists.
    Uses makefolder if available; silently fails otherwise.
]]
function Saver.EnsureDirectory()
    if typeof(makefolder) == "function" then
        pcall(function()
            makefolder(CONFIG_FOLDER)
        end)
    end
end

--[[
    Save a config to the executor's file system.
    
    @param fileName string - Config name (without extension)
    @param config table - Config to save
    @return (boolean, string?) - Success flag and error message if failed
]]
function Saver.SaveToFile(fileName: string, config: { [string]: any }): (boolean, string?)
    -- Step 1: Serialize the config
    local success, jsonString = Saver.Serialize(config)
    if not success then
        return false, jsonString
    end
    
    -- Step 2: Ensure directory exists
    Saver.EnsureDirectory()
    
    local fullPath = CONFIG_FOLDER .. "/" .. fileName .. FILE_EXTENSION
    
    -- Step 3: Try writefile (PRIMARY)
    if typeof(writefile) == "function" then
        local ok, err = pcall(function()
            writefile(fullPath, jsonString)
        end)
        
        if ok then
            return true, nil
        else
            -- writefile failed; fall back to memory
            Saver.MemoryCache[fileName] = jsonString
            return false, "writefile failed: " .. tostring(err) .. " (cached in memory)"
        end
    end
    
    -- Step 4: writefile unavailable; store in memory
    Saver.MemoryCache[fileName] = jsonString
    return false, "writefile not available (cached in memory)"
end

--[[
    ============================================================================
    EXPORT / CLIPBOARD
    ============================================================================
]]

--[[
    Export a config to a JSON string.
    
    @param config table - Config to export
    @return (boolean, string) - Success flag and JSON string or error
]]
function Saver.ExportToString(config: { [string]: any }): (boolean, string)
    return Saver.Serialize(config)
end

--[[
    Copy a config to the clipboard.
    Falls back to returning the string if setclipboard is unavailable.
    
    @param config table - Config to copy
    @return (boolean, string?) - Success flag and message
]]
function Saver.ExportToClipboard(config: { [string]: any }): (boolean, string?)
    local success, jsonString = Saver.Serialize(config)
    if not success then
        return false, jsonString
    end
    
    if typeof(setclipboard) == "function" then
        local ok, err = pcall(function()
            setclipboard(jsonString)
        end)
        
        if ok then
            return true, nil
        else
            return false, "setclipboard failed: " .. tostring(err)
        end
    end
    
    return false, "setclipboard not available"
end

--[[
    Load a config from the in-memory cache.
    
    @param fileName string - Config name
    @return string? - Cached JSON string, or nil
]]
function Saver.GetFromMemory(fileName: string): string?
    return Saver.MemoryCache[fileName]
end

--[[
    Save a config directly to the in-memory cache.
    
    @param fileName string - Config name
    @param config table - Config to cache
]]
function Saver.SaveToMemory(fileName: string, config: { [string]: any })
    local success, jsonString = Saver.Serialize(config)
    if success then
        Saver.MemoryCache[fileName] = jsonString
    end
end

--[[
    Clear the in-memory cache for a specific config or all configs.
    
    @param fileName string? - Specific config to clear, or nil for all
]]
function Saver.ClearMemory(fileName: string?)
    if fileName then
        Saver.MemoryCache[fileName] = nil
    else
        Saver.MemoryCache = {}
    end
end

return Saver
