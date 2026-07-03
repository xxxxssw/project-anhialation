--[[
    Anihilation Framework - Config Loader
    
    Handles loading configurations from file, string, or memory.
    Responsible for:
    - Deserialization of special Roblox types (Color3, UDim2, Enum)
    - Config validation against default schema
    - Config merging (updating old configs with new default fields)
    - Graceful fallbacks when file system is unavailable
]]

local Loader = {}

-- Services
local HttpService = game:GetService("HttpService")

-- Constants
local CONFIG_FOLDER = "Anihilation/Configs"
local FILE_EXTENSION = ".json"

--[[
    ============================================================================
    SPECIAL TYPE SERIALIZATION HELPERS
    ============================================================================
    
    Roblox types like Color3, UDim2, and Enum values cannot be natively
    serialized by HttpService:JSONEncode. We convert them to marker tables
    before encoding, and restore them during decoding.
]]

--[[
    Recursively convert marker tables back to Roblox types.
    This is the inverse of the serialization process in Saver.lua.
    
    Markers:
      { __type = "Color3", R = number, G = number, B = number }
      { __type = "UDim2", X = {Scale=number, Offset=number}, Y = {...} }
      { __type = "Enum.KeyCode", Value = string }
      { __type = "Enum.Font", Value = string }
      { __type = "Enum.UserInputType", Value = string }
]]
function Loader.DeserializeValue(value: any): any
    if type(value) ~= "table" then
        return value
    end
    
    -- Check if this is a marker table
    if value.__type then
        local typeName = value.__type
        
        if typeName == "Color3" then
            return Color3.fromRGB(
                math.floor((value.R or 0) * 255 + 0.5),
                math.floor((value.G or 0) * 255 + 0.5),
                math.floor((value.B or 0) * 255 + 0.5)
            )
        elseif typeName == "UDim2" then
            local xScale = value.X and value.X.Scale or 0
            local xOffset = value.X and value.X.Offset or 0
            local yScale = value.Y and value.Y.Scale or 0
            local yOffset = value.Y and value.Y.Offset or 0
            return UDim2.new(xScale, xOffset, yScale, yOffset)
        elseif typeName == "Enum.KeyCode" then
            local enumValue = value.Value
            if enumValue then
                local ok, result = pcall(function()
                    return Enum.KeyCode[enumValue]
                end)
                if ok and result then
                    return result
                end
            end
            return Enum.KeyCode.Unknown
        elseif typeName == "Enum.Font" then
            local enumValue = value.Value
            if enumValue then
                local ok, result = pcall(function()
                    return Enum.Font[enumValue]
                end)
                if ok and result then
                    return result
                end
            end
            return Enum.Font.SourceSans
        elseif typeName == "Enum.UserInputType" then
            local enumValue = value.Value
            if enumValue then
                local ok, result = pcall(function()
                    return Enum.UserInputType[enumValue]
                end)
                if ok and result then
                    return result
                end
            end
            return Enum.UserInputType.None
        end
        
        -- Unknown marker type; return the table as-is
        return value
    end
    
    -- Recursively process nested tables
    local result = {}
    for k, v in pairs(value) do
        result[k] = Loader.DeserializeValue(v)
    end
    return result
end

--[[
    Deserialize a full JSON config string into a Lua table,
    restoring all special Roblox types.
    
    @param jsonString string - Raw JSON string
    @return (boolean, { [string]: any }|string) - Success flag and result or error
]]
function Loader.Deserialize(jsonString: string): (boolean, { [string]: any }|string)
    local ok, decoded = pcall(function()
        return HttpService:JSONDecode(jsonString)
    end)
    
    if not ok then
        return false, "JSON decode failed: " .. tostring(decoded)
    end
    
    if type(decoded) ~= "table" then
        return false, "Decoded config is not a table"
    end
    
    -- Restore special types recursively
    local restored = Loader.DeserializeValue(decoded)
    return true, restored
end

--[[
    ============================================================================
    FILE SYSTEM LOADING
    ============================================================================
]]

--[[
    Attempt to read a config file from the executor's file system.
    Falls back gracefully if readfile is unavailable.
    
    @param fileName string - Name of the config file (without extension)
    @return (boolean, { [string]: any }|string) - Success flag and result or error
]]
function Loader.LoadFromFile(fileName: string): (boolean, { [string]: any }|string)
    local fullPath = CONFIG_FOLDER .. "/" .. fileName .. FILE_EXTENSION
    
    -- Check if readfile is available (executor API)
    if typeof(readfile) ~= "function" then
        return false, "readfile not available"
    end
    
    local ok, content = pcall(function()
        return readfile(fullPath)
    end)
    
    if not ok then
        return false, "Failed to read file: " .. tostring(content)
    end
    
    if not content or content == "" then
        return false, "File is empty"
    end
    
    return Loader.Deserialize(content)
end

--[[
    ============================================================================
    CONFIG VALIDATION
    ============================================================================
    
    Validation ensures that a loaded config has all the required fields
    expected by the current framework version. Missing fields will be
    filled in during the merge step.
]]

--[[
    Recursively collect validation errors by comparing a config against
    its default schema. Returns a list of missing or invalid paths.
    
    @param config table - The config to validate
    @param defaults table - The default schema
    @param path string? - Current path (for recursion)
    @return { string } - List of error messages
]]
function Loader.ValidateRecursive(config: { [string]: any }, defaults: { [string]: any }, path: string?): { string }
    path = path or ""
    local errors = {}
    
    for key, defaultValue in pairs(defaults) do
        local currentPath = path .. (path ~= "" and "." or "") .. tostring(key)
        local configValue = config[key]
        
        if configValue == nil then
            table.insert(errors, "Missing field: " .. currentPath)
        elseif type(defaultValue) == "table" and type(configValue) == "table" then
            -- Recurse into nested tables (but not arrays or special types)
            local isArray = #configValue > 0 or #defaultValue > 0
            if not isArray then
                local nestedErrors = Loader.ValidateRecursive(configValue, defaultValue, currentPath)
                for _, err in ipairs(nestedErrors) do
                    table.insert(errors, err)
                end
            end
        elseif type(defaultValue) ~= type(configValue) then
            -- Type mismatch; note it but still allow merge to fix
            table.insert(errors, "Type mismatch at " .. currentPath .. ": expected " .. type(defaultValue) .. ", got " .. type(configValue))
        end
    end
    
    return errors
end

--[[
    Validate a config against the default schema.
    
    @param config table - Config to validate
    @param defaults table - Default schema
    @return (boolean, { string }) - Is valid, list of errors
]]
function Loader.Validate(config: { [string]: any }, defaults: { [string]: any }): (boolean, { string })
    local errors = Loader.ValidateRecursive(config, defaults)
    return #errors == 0, errors
end

--[[
    ============================================================================
    CONFIG MERGING
    ============================================================================
    
    Config merging is the process of taking an older or partial config
    and combining it with the latest default values. This ensures that:
    
    1. New fields added in framework updates get populated.
    2. Existing user settings are preserved.
    3. Nested tables are recursively merged.
    
    Merge strategy (left-biased / user-wins):
    - If the user config has a field, keep it.
    - If the field is missing, use the default.
    - For nested tables, recurse unless the user's value is an array.
]]

--[[
    Recursively merge defaults into a config. User values always take
    precedence over defaults.
    
    @param config table - User config (modified in-place)
    @param defaults table - Default schema
    @return table - Merged config
]]
function Loader.MergeDefaults(config: { [string]: any }, defaults: { [string]: any }): { [string]: any }
    for key, defaultValue in pairs(defaults) do
        local configValue = config[key]
        
        if configValue == nil then
            -- Field missing entirely: deep-copy the default
            config[key] = Loader.DeepCopy(defaultValue)
        elseif type(defaultValue) == "table" and type(configValue) == "table" then
            -- Both are tables: check if either is an array
            local isDefaultArray = #defaultValue > 0
            local isConfigArray = #configValue > 0
            
            if not isDefaultArray and not isConfigArray then
                -- Both are dictionaries: recurse
                Loader.MergeDefaults(configValue, defaultValue)
            end
            -- If either is an array, keep the user's array entirely
        end
        -- For non-table values, keep whatever the user has
    end
    
    return config
end

--[[
    Deep-copy a value. Used internally to avoid mutating defaults.
    
    @param t any - Value to copy
    @return any - Copied value
]]
function Loader.DeepCopy<T>(t: T): T
    if type(t) ~= "table" then
        return t
    end
    
    local copy = {}
    for k, v in pairs(t) do
        copy[k] = Loader.DeepCopy(v)
    end
    
    return setmetatable(copy, getmetatable(t)) :: T
end

--[[
    ============================================================================
    PUBLIC API
    ============================================================================
]]

--[[
    Load and process a config: deserialize, validate, and merge with defaults.
    This is the main entry point used by Config.Init.
    
    @param fileName string - Config file name
    @param defaults table - Default config schema
    @return (boolean, { [string]: any }|string, { string }) - Success, result, warnings
]]
function Loader.Load(fileName: string, defaults: { [string]: any }): (boolean, { [string]: any }|string, { string })
    local warnings = {}
    
    -- Step 1: Try to load from file
    local success, loaded = Loader.LoadFromFile(fileName)
    
    if not success then
        -- Could not load from file; use defaults
        table.insert(warnings, "Could not load '" .. fileName .. "': " .. tostring(loaded) .. ". Using defaults.")
        return true, Loader.DeepCopy(defaults), warnings
    end
    
    -- Step 2: Validate the loaded config
    local isValid, errors = Loader.Validate(loaded, defaults)
    if not isValid then
        for _, err in ipairs(errors) do
            table.insert(warnings, "Validation: " .. err)
        end
    end
    
    -- Step 3: Merge with defaults to fill missing/new fields
    local merged = Loader.MergeDefaults(loaded, defaults)
    
    -- Step 4: Ensure version is set
    merged.Version = defaults.Version or merged.Version or "1.0.0"
    
    return true, merged, warnings
end

--[[
    Load a config from a raw JSON string (for import/clipboard).
    
    @param jsonString string - JSON config string
    @param defaults table - Default config schema
    @return (boolean, { [string]: any }|string, { string }) - Success, result, warnings
]]
function Loader.LoadFromString(jsonString: string, defaults: { [string]: any }): (boolean, { [string]: any }|string, { string })
    local warnings = {}
    
    local success, loaded = Loader.Deserialize(jsonString)
    if not success then
        return false, loaded, warnings
    end
    
    local isValid, errors = Loader.Validate(loaded, defaults)
    if not isValid then
        for _, err in ipairs(errors) do
            table.insert(warnings, "Validation: " .. err)
        end
    end
    
    local merged = Loader.MergeDefaults(loaded, defaults)
    merged.Version = defaults.Version or merged.Version or "1.0.0"
    
    return true, merged, warnings
end

return Loader
