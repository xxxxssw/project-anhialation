--[[
    Anihilation Menu - Init
    Main menu class that assembles everything
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")

local Colors = require(script.Parent.Theme.Colors)
local Styles = require(script.Parent.Theme.Styles)
local Window = require(script.Parent.Core.Window)
local TabSystem = require(script.Parent.Core.TabSystem)
local Notification = require(script.Parent.Core.Notification)
local Watermark = require(script.Parent.Core.Watermark)

local Button = require(script.Parent.Components.Button)
local Toggle = require(script.Parent.Components.Toggle)
local Slider = require(script.Parent.Components.Slider)
local Dropdown = require(script.Parent.Components.Dropdown)
local Keybind = require(script.Parent.Components.Keybind)
local ColorPicker = require(script.Parent.Components.ColorPicker)
local TextBox = require(script.Parent.Components.TextBox)
local Section = require(script.Parent.Components.Section)

local Menu = {}
Menu.__index = Menu

--[[
    Create a new Menu instance
    @param config table: Menu configuration
    @return Menu
]]
function Menu.new(config: { [string]: any })
    local self = setmetatable({}, Menu)
    
    self.Config = {
        Title = config.Title or "Anihilation",
        Theme = config.Theme or "Dark",
        Accent = config.Accent or Color3.fromRGB(0, 170, 255),
        Position = config.Position or UDim2.new(0.5, -400, 0.5, -275),
        Size = config.Size or Styles.Size.Window,
        Draggable = config.Draggable ~= false,
        WatermarkEnabled = config.WatermarkEnabled ~= false,
        Keybind = config.Keybind or Enum.KeyCode.Insert,
        AnimationsEnabled = config.AnimationsEnabled ~= false,
        SaveKey = config.SaveKey or "Default",
    }
    
    -- Initialize theme
    self.Theme = Colors.Get(self.Config.Theme)
    if self.Config.Accent then
        Colors.SetAccent(self.Theme, self.Config.Accent)
    end
    
    self.Tabs = {}
    self.Sections = {}
    self.Components = {}
    self.Flags = {}
    self.Connections = {}
    self.Visible = true
    
    self:Build()
    self:SetupKeybind()
    
    -- Show initialization notification
    task.delay(0.5, function()
        Notification.Success(
            "Anihilation Loaded",
            "Press " .. self.Config.Keybind.Name .. " to toggle menu",
            3
        )
    end)
    
    return self
end

function Menu:Build()
    -- Create window
    self.Window = Window.new({
        Title = self.Config.Title,
        Theme = self.Theme,
        Position = self.Config.Position,
        Size = self.Config.Size,
        Draggable = self.Config.Draggable,
    })
    
    -- Parent to CoreGui or PlayerGui
    local success = pcall(function()
        self.Window.ScreenGui.Parent = game:GetService("CoreGui")
    end)
    if not success then
        self.Window.ScreenGui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
    end
    
    -- Create tab system
    self.TabSystem = TabSystem.new(self.Window.ContentFrame, self.Theme)
    
    -- Create watermark
    if self.Config.WatermarkEnabled then
        self.Watermark = Watermark.new({
            Theme = self.Theme,
            Title = self.Config.Title,
            Version = "v1.0",
        })
    end
    
    -- Config tab (always last)
    self:CreateConfigTab()
end

function Menu:CreateConfigTab()
    local mainArea, sidebar = self.TabSystem:AddTab("Config", "")
    
    local section = Section.new(mainArea, {
        Theme = self.Theme,
        Title = "Configuration",
        Description = "Save and load your settings",
    })
    
    -- Save button
    local saveBtn = Button.new(section:GetContentFrame(), {
        Theme = self.Theme,
        Text = "Save Config",
        Callback = function()
            self:SaveConfig()
        end,
    })
    
    -- Load button
    local loadBtn = Button.new(section:GetContentFrame(), {
        Theme = self.Theme,
        Text = "Load Config",
        Callback = function()
            self:LoadConfig()
        end,
    })
    
    -- Export button
    local exportBtn = Button.new(section:GetContentFrame(), {
        Theme = self.Theme,
        Text = "Export to JSON",
        Callback = function()
            self:ExportConfig()
        end,
    })
    
    -- Import button
    local importBtn = Button.new(section:GetContentFrame(), {
        Theme = self.Theme,
        Text = "Import from JSON",
        Callback = function()
            self:ImportConfig()
        end,
    })
    
    section:AddComponent(saveBtn)
    section:AddComponent(loadBtn)
    section:AddComponent(exportBtn)
    section:AddComponent(importBtn)
end

function Menu:SetupKeybind()
    local conn = UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then return end
        if input.KeyCode == self.Config.Keybind then
            self:Toggle()
        end
    end)
    table.insert(self.Connections, conn)
end

function Menu:Toggle()
    self.Visible = not self.Visible
    self.Window:SetVisible(self.Visible)
end

--[[
    Add a tab to the menu
    @param name string: Tab name
    @param icon string?: Optional icon asset ID
    @return Tab: Tab object
]]
function Menu:AddTab(name: string, icon: string?)
    local mainArea, sidebar = self.TabSystem:AddTab(name, icon)
    
    local tab = {
        Name = name,
        MainArea = mainArea,
        Sidebar = sidebar,
        Sections = {},
    }
    table.insert(self.Tabs, tab)
    
    function tab:AddSection(title: string, description: string?): any
        local section = Section.new(mainArea, {
            Theme = tab.Theme or Menu.Theme,
            Title = title,
            Description = description or "",
        })
        
        table.insert(tab.Sections, section)
        
        -- Section methods for adding components
        function section:AddToggle(config: { [string]: any })
            local comp = Toggle.new(section:GetContentFrame(), tab:MergeConfig(config))
            section:AddComponent(comp)
            if config.Flag then
                tab:RegisterFlag(config.Flag, comp)
            end
            return comp
        end
        
        function section:AddSlider(config: { [string]: any })
            local comp = Slider.new(section:GetContentFrame(), tab:MergeConfig(config))
            section:AddComponent(comp)
            if config.Flag then
                tab:RegisterFlag(config.Flag, comp)
            end
            return comp
        end
        
        function section:AddDropdown(config: { [string]: any })
            local comp = Dropdown.new(section:GetContentFrame(), tab:MergeConfig(config))
            section:AddComponent(comp)
            if config.Flag then
                tab:RegisterFlag(config.Flag, comp)
            end
            return comp
        end
        
        function section:AddKeybind(config: { [string]: any })
            local comp = Keybind.new(section:GetContentFrame(), tab:MergeConfig(config))
            section:AddComponent(comp)
            if config.Flag then
                tab:RegisterFlag(config.Flag, comp)
            end
            return comp
        end
        
        function section:AddColorPicker(config: { [string]: any })
            local comp = ColorPicker.new(section:GetContentFrame(), tab:MergeConfig(config))
            section:AddComponent(comp)
            if config.Flag then
                tab:RegisterFlag(config.Flag, comp)
            end
            return comp
        end
        
        function section:AddTextBox(config: { [string]: any })
            local comp = TextBox.new(section:GetContentFrame(), tab:MergeConfig(config))
            section:AddComponent(comp)
            if config.Flag then
                tab:RegisterFlag(config.Flag, comp)
            end
            return comp
        end
        
        function section:AddButton(config: { [string]: any })
            local comp = Button.new(section:GetContentFrame(), tab:MergeConfig(config))
            section:AddComponent(comp)
            return comp
        end
        
        return section
    end
        local section = Section.new(mainArea, {
            Theme = self.Theme or Menu.Theme,
            Title = title,
            Description = description or "",
        })
        
        table.insert(tab.Sections, section)
        
        -- Section methods for adding components
        function section:AddToggle(config: { [string]: any })
            local comp = Toggle.new(section:GetContentFrame(), self:MergeConfig(config))
            section:AddComponent(comp)
            if config.Flag then
                self:RegisterFlag(config.Flag, comp)
            end
            return comp
        end
        
        function section:AddSlider(config: { [string]: any })
            local comp = Slider.new(section:GetContentFrame(), self:MergeConfig(config))
            section:AddComponent(comp)
            if config.Flag then
                self:RegisterFlag(config.Flag, comp)
            end
            return comp
        end
        
        function section:AddDropdown(config: { [string]: any })
            local comp = Dropdown.new(section:GetContentFrame(), self:MergeConfig(config))
            section:AddComponent(comp)
            if config.Flag then
                self:RegisterFlag(config.Flag, comp)
            end
            return comp
        end
        
        function section:AddKeybind(config: { [string]: any })
            local comp = Keybind.new(section:GetContentFrame(), self:MergeConfig(config))
            section:AddComponent(comp)
            if config.Flag then
                self:RegisterFlag(config.Flag, comp)
            end
            return comp
        end
        
        function section:AddColorPicker(config: { [string]: any })
            local comp = ColorPicker.new(section:GetContentFrame(), self:MergeConfig(config))
            section:AddComponent(comp)
            if config.Flag then
                self:RegisterFlag(config.Flag, comp)
            end
            return comp
        end
        
        function section:AddTextBox(config: { [string]: any })
            local comp = TextBox.new(section:GetContentFrame(), self:MergeConfig(config))
            section:AddComponent(comp)
            if config.Flag then
                self:RegisterFlag(config.Flag, comp)
            end
            return comp
        end
        
        function section:AddButton(config: { [string]: any })
            local comp = Button.new(section:GetContentFrame(), self:MergeConfig(config))
            section:AddComponent(comp)
            return comp
        end
        
        return section
    end
    
    function tab:MergeConfig(config: { [string]: any }): { [string]: any }
        local merged = {}
        for k, v in pairs(config) do
            merged[k] = v
        end
        merged.Theme = merged.Theme or Menu.Theme
        return merged
    end
    
    function tab:RegisterFlag(flag: string, component: any)
        Menu.Flags[flag] = component
    end
    
    return tab
end

--[[
    Get a component by its flag
    @param flag string: Component flag
    @return any: Component instance
]]
function Menu:GetFlag(flag: string): any
    return self.Flags[flag]
end

--[[
    Set a flag value
    @param flag string: Component flag
    @param value any: New value
]]
function Menu:SetFlag(flag: string, value: any)
    local comp = self.Flags[flag]
    if comp and comp.SetValue then
        comp:SetValue(value)
    end
end

--[[
    Save current config to file
]]
function Menu:SaveConfig()
    local data = {}
    for flag, comp in pairs(self.Flags) do
        if comp.GetValue then
            local value = comp:GetValue()
            if typeof(value) == "Color3" then
                data[flag] = {
                    Type = "Color3",
                    R = math.floor(value.R * 255),
                    G = math.floor(value.G * 255),
                    B = math.floor(value.B * 255),
                }
            elseif typeof(value) == "EnumItem" then
                data[flag] = {
                    Type = "Enum",
                    Value = tostring(value),
                }
            else
                data[flag] = value
            end
        end
    end
    
    local json = HttpService:JSONEncode(data)
    
    -- Try writefile for executor support
    local success = pcall(function()
        if writefile then
            writefile(self.Config.SaveKey .. ".json", json)
        end
    end)
    
    if success then
        Notification.Success("Config Saved", "Saved to " .. self.Config.SaveKey .. ".json")
    else
        Notification.Warning("Config Save Failed", "Your executor may not support writefile")
    end
end

--[[
    Load config from file
]]
function Menu:LoadConfig()
    local success, data = pcall(function()
        if readfile then
            local json = readfile(self.Config.SaveKey .. ".json")
            return HttpService:JSONDecode(json)
        end
        return nil
    end)
    
    if success and data then
        for flag, value in pairs(data) do
            if typeof(value) == "table" and value.Type then
                if value.Type == "Color3" then
                    self:SetFlag(flag, Color3.fromRGB(value.R, value.G, value.B))
                elseif value.Type == "Enum" then
                    -- Try to parse enum
                    local enumVal = nil
                    pcall(function()
                        enumVal = Enum.KeyCode[value.Value:match("%.(%w+)$") or value.Value]
                    end)
                    if enumVal then
                        self:SetFlag(flag, enumVal)
                    end
                end
            else
                self:SetFlag(flag, value)
            end
        end
        Notification.Success("Config Loaded", "Loaded from " .. self.Config.SaveKey .. ".json")
    else
        Notification.Warning("Config Load Failed", "No saved config found")
    end
end

--[[
    Export config to clipboard as JSON
]]
function Menu:ExportConfig()
    local data = {}
    for flag, comp in pairs(self.Flags) do
        if comp.GetValue then
            data[flag] = comp:GetValue()
        end
    end
    
    local json = HttpService:JSONEncode(data)
    
    local success = pcall(function()
        if setclipboard then
            setclipboard(json)
        end
    end)
    
    if success then
        Notification.Success("Config Exported", "JSON copied to clipboard")
    else
        Notification.Info("Config Export", json:sub(1, 100) .. "...")
    end
end

--[[
    Import config from JSON string
]]
function Menu:ImportConfig()
    -- This would typically use a TextBox input
    -- For now, attempt clipboard read
    local success, json = pcall(function()
        if getclipboard then
            return getclipboard()
        end
        return nil
    end)
    
    if success and json then
        local decodeSuccess, data = pcall(function()
            return HttpService:JSONDecode(json)
        end)
        
        if decodeSuccess and data then
            for flag, value in pairs(data) do
                self:SetFlag(flag, value)
            end
            Notification.Success("Config Imported", "Loaded from clipboard")
        else
            Notification.Error("Import Failed", "Invalid JSON in clipboard")
        end
    else
        Notification.Warning("Import Failed", "Could not read clipboard")
    end
end

--[[
    Show a notification
]]
function Menu:Notify(title: string, message: string, type_: string?, duration: number?)
    return Notification.new({
        Title = title,
        Message = message,
        Type = type_ or "Info",
        Duration = duration or 3,
        Theme = self.Theme,
    })
end

--[[
    Destroy the menu and all components
]]
function Menu:Destroy()
    for _, conn in ipairs(self.Connections) do
        if conn then conn:Disconnect() end
    end
    self.Connections = {}
    
    for _, comp in pairs(self.Flags) do
        if comp.Destroy then
            comp:Destroy()
        end
    end
    self.Flags = {}
    
    if self.Window then
        self.Window:Destroy()
    end
    
    if self.Watermark then
        self.Watermark:Destroy()
    end
end

return Menu
