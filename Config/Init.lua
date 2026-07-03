--[[
    Anihilation Framework - Config Module (Init)
    
    Main Config class that orchestrates loading, saving, validation,
    presets, and auto-save functionality.
    
    Usage:
        local Config = Anihilation.Config.new("MyConfig")
        Config:Load()
        Config:Set("Aimbot.Smoothness", 0.2)
        Config:Save()
        local json = Config:Export()
        Config:Import(jsonString)
        Config:SetPreset("Legit")
]]

local ConfigModule = {}

-- Dependencies (resolved at runtime)
local Loader = require(script.Parent.Loader)
local Saver = require(script.Parent.Saver)
local Presets = require(script.Parent.Presets)
-- Services
local RunService = game:GetService("RunService")

-- Constants
local DEFAULT_AUTO_SAVE_INTERVAL = 5 -- seconds

--[[
    ============================================================================
    CONFIG CLASS
    ============================================================================
]]

export type ConfigClass = {
    Name: string,
    Data: { [string]: any },
    Defaults: { [string]: any },
    AutoSaveEnabled: boolean,
    AutoSaveInterval: number,
    _autoSaveConnection: RBXScriptConnection?,
    _pendingSave: boolean,
    _lastSaveTime: number,
    _isLoaded: boolean,
    
    new: (name: string?) -> ConfigClass,
    Load: (self: ConfigClass) -> (boolean, { string }?),
    Save: (self: ConfigClass) -> (boolean, string?),
    Set: (self: ConfigClass, path: string, value: any) -> boolean,
    Get: (self: ConfigClass, path: string) -> any,
    Export: (self: ConfigClass) -> (boolean, string),
    Import: (self: ConfigClass, jsonString: string) -> (boolean, { string }?),
    SetPreset: (self: ConfigClass, presetName: string) -> boolean,
    Validate: (self: ConfigClass) -> (boolean, { string }),
    MergeDefaults: (self: ConfigClass) -> ConfigClass,
    EnableAutoSave: (self: ConfigClass, interval: number?) -> (),
    DisableAutoSave: (self: ConfigClass) -> (),
    Destroy: (self: ConfigClass) -> (),
}

--[[
    Create a deep copy of a table.
]]
local function deepCopy<T>(t: T): T
    if type(t) ~= "table" then
        return t
    end
    local copy = {}
    for k, v in pairs(t) do
        copy[k] = deepCopy(v)
    end
    return setmetatable(copy, getmetatable(t)) :: T
end

--[[
    Split a dot-notation path into segments.
    e.g., "Aimbot.Smoothness" -> {"Aimbot", "Smoothness"}
]]
local function splitPath(path: string): { string }
    local segments = {}
    for segment in path:gmatch("[^%.]+") do
        table.insert(segments, segment)
    end
    return segments
end

--[[
    ============================================================================
    CONSTRUCTOR
    ============================================================================
]]

function ConfigModule.new(name: string?): ConfigClass
    local self = setmetatable({}, { __index = ConfigModule })
    
    self.Name = name or "Default"
    self.Data = {}
    self.Defaults = {}
    self.AutoSaveEnabled = false
    self.AutoSaveInterval = DEFAULT_AUTO_SAVE_INTERVAL
    self._autoSaveConnection = nil
    self._pendingSave = false
    self._lastSaveTime = 0
    self._isLoaded = false
    
    -- Load defaults from the Default preset
    local defaultPreset = Presets.Get("Default")
    if defaultPreset then
        self.Defaults = deepCopy(defaultPreset)
    end
    
    return self :: ConfigClass
end

--[[
    ============================================================================
    LOADING
    ============================================================================
]]

--[[
    Load the config from file, falling back to defaults.
    
    @return (boolean, { string }?) - Success flag and any warnings
]]
function ConfigModule:Load(): (boolean, { string }?)
    local success, loaded, warnings = Loader.Load(self.Name, self.Defaults)
    
    if not success then
        return false, { tostring(loaded) }
    end
    
    self.Data = loaded
    self._isLoaded = true
    self._pendingSave = false
    
    return true, warnings
end

--[[
    ============================================================================
    SAVING
    ============================================================================
]]

--[[
    Save the current config to file.
    
    @return (boolean, string?) - Success flag and error message
]]
function ConfigModule:Save(): (boolean, string?)
    local success, err = Saver.SaveToFile(self.Name, self.Data)
    
    if success then
        self._lastSaveTime = tick()
        self._pendingSave = false
    end
    
    return success, err
end

--[[
    ============================================================================
    PATH-BASED GET / SET
    ============================================================================
    
    These methods allow accessing nested config values using dot notation,
    e.g., Config:Get("Aimbot.Smoothness") or Config:Set("ESP.BoxColor", Color3.new(1,0,0)).
]]

--[[
    Get a value by dot-notation path.
    
    @param path string - e.g., "Aimbot.Smoothness"
    @return any - The value, or nil if path doesn't exist
]]
function ConfigModule:Get(path: string): any
    local segments = splitPath(path)
    local current = self.Data
    
    for i = 1, #segments do
        if type(current) ~= "table" then
            return nil
        end
        current = current[segments[i]]
        if current == nil then
            return nil
        end
    end
    
    return current
end

--[[
    Set a value by dot-notation path.
    Creates intermediate tables if necessary.
    
    @param path string - e.g., "Aimbot.Smoothness"
    @param value any - Value to set
    @return boolean - True if set successfully
]]
function ConfigModule:Set(path: string, value: any): boolean
    local segments = splitPath(path)
    local current = self.Data
    
    -- Navigate to the parent of the target key
    for i = 1, #segments - 1 do
        local key = segments[i]
        if type(current[key]) ~= "table" then
            current[key] = {}
        end
        current = current[key]
    end
    
    local lastKey = segments[#segments]
    current[lastKey] = value
    
    -- Mark pending save for auto-save
    self._pendingSave = true
    
    return true
end

--[[
    ============================================================================
    EXPORT / IMPORT
    ============================================================================
]]

--[[
    Export the current config to a JSON string.
    
    @return (boolean, string) - Success flag and JSON string
]]
function ConfigModule:Export(): (boolean, string)
    return Saver.ExportToString(self.Data)
end

--[[
    Import a config from a JSON string.
    Validates and merges with defaults.
    
    @param jsonString string - JSON config string
    @return (boolean, { string }?) - Success flag and warnings
]]
function ConfigModule:Import(jsonString: string): (boolean, { string }?)
    local success, loaded, warnings = Loader.LoadFromString(jsonString, self.Defaults)
    
    if not success then
        return false, { tostring(loaded) }
    end
    
    self.Data = loaded
    self._pendingSave = true
    
    return true, warnings
end

--[[
    ============================================================================
    PRESETS
    ============================================================================
]]

--[[
    Apply a named preset to the current config.
    The preset is merged with defaults, then applied.
    
    @param presetName string - e.g., "Legit", "Rage", "Default"
    @return boolean - True if preset was found and applied
]]
function ConfigModule:SetPreset(presetName: string): boolean
    local preset = Presets.Get(presetName)
    if not preset then
        return false
    end
    
    -- Start from defaults, then merge the preset over them
    local base = deepCopy(self.Defaults)
    
    -- Apply preset values (shallow + deep merge)
    for section, sectionData in pairs(preset) do
        if type(sectionData) == "table" and type(base[section]) == "table" then
            for key, val in pairs(sectionData) do
                base[section][key] = deepCopy(val)
            end
        else
            base[section] = deepCopy(sectionData)
        end
    end
    
    self.Data = base
    self._pendingSave = true
    
    return true
end

--[[
    ============================================================================
    VALIDATION & MERGING
    ============================================================================
]]

--[[
    Validate the current config against the default schema.
    
    @return (boolean, { string }) - Is valid, list of errors
]]
function ConfigModule:Validate(): (boolean, { string })
    return Loader.Validate(self.Data, self.Defaults)
end

--[[
    Merge the current config with the latest defaults.
    Useful after framework updates to pick up new fields.
    
    @return ConfigClass - Self for chaining
]]
function ConfigModule:MergeDefaults(): ConfigClass
    self.Data = Loader.MergeDefaults(self.Data, self.Defaults)
    self._pendingSave = true
    return self
end

--[[
    ============================================================================
    AUTO-SAVE
    ============================================================================
    
    Auto-save watches for changes and writes the config to file
    after a configurable delay. This prevents excessive I/O while
    still ensuring settings persist.
]]

--[[
    Enable auto-save with an optional custom interval.
    
    @param interval number? - Seconds between checks (default 5)
]]
function ConfigModule:EnableAutoSave(interval: number?)
    if self._autoSaveConnection then
        self._autoSaveConnection:Disconnect()
        self._autoSaveConnection = nil
    end
    
    self.AutoSaveEnabled = true
    self.AutoSaveInterval = interval or DEFAULT_AUTO_SAVE_INTERVAL
    
    self._autoSaveConnection = RunService.Heartbeat:Connect(function()
        if not self.AutoSaveEnabled then
            return
        end
        
        if self._pendingSave then
            local elapsed = tick() - self._lastSaveTime
            if elapsed >= self.AutoSaveInterval then
                self:Save()
            end
        end
    end)
end

--[[
    Disable auto-save.
]]
function ConfigModule:DisableAutoSave()
    self.AutoSaveEnabled = false
    if self._autoSaveConnection then
        self._autoSaveConnection:Disconnect()
        self._autoSaveConnection = nil
    end
end

--[[
    ============================================================================
    CLEANUP
    ============================================================================
]]

--[[
    Destroy the config instance, cleaning up connections.
]]
function ConfigModule:Destroy()
    self:DisableAutoSave()
    self.Data = {}
    self._isLoaded = false
end

return ConfigModule
