--[[
    ██████╗ ██████╗ ███████╗███╗   ███╗██╗████████╗     █████╗ ██╗  ██╗██╗██╗      █████╗  █████╗ ████████╗██╗ ██████╗ ███╗   ██╗
    ██╔══██╗██╔══██╗██╔════╝████╗ ████║██║╚══██╔══╝    ██╔══██╗██║  ██║██║██║     ██╔══██╗██╔══██╗╚══██╔══╝██║██╔═══██╗████╗  ██║
    ██████╔╝██████╔╝█████╗  ██╔████╔██║██║   ██║       ███████║███████║██║██║     ███████║███████║   ██║   ██║██║   ██║██╔██╗ ██║
    ██╔═══╝ ██╔══██╗██╔══╝  ██║╚██╔╝██║██║   ██║       ██╔══██║██╔══██║██║██║     ██╔══██║██╔══██║   ██║   ██║██║   ██║██║╚██╗██║
    ██║     ██║  ██║███████╗██║ ╚═╝ ██║██║   ██║       ██║  ██║██║  ██║██║███████╗██║  ██║██║  ██║   ██║   ██║╚██████╔╝██║ ╚████║
    ╚═╝     ╚═╝  ╚═╝╚══════╝╚═╝     ╚═╝╚═╝   ╚═╝       ╚═╝  ╚═╝╚═╝  ╚═╝╚═╝╚══════╝╚═╝  ╚═╝╚═╝  ╚═╝   ╚═╝   ╚═╝ ╚═════╝ ╚═╝  ╚═══╝

    PREMIUM ROBLOX CHEAT FRAMEWORK
    Inspired by Nixware & Neverlose.cc
    
    Architecture: Fully modular, executor-friendly, game-agnostic
    Version: 1.0.0
    
    USAGE:
        local Anihilation = loadstring(game:HttpGet("https://raw.githubusercontent.com/yourrepo/anhialation/main/src/main.lua"))()
        
        -- Initialize Menu
        local Menu = Anihilation.Menu.new({
            Title = "Anihilation",
            Theme = "dark",
            Accent = Color3.fromRGB(0, 170, 255)
        })
        
        -- Initialize ESP
        local ESP = Anihilation.ESP.new()
        ESP:Enable()
        
        -- Initialize Aimbot
        local Aimbot = Anihilation.Aimbot.new()
        Aimbot:Enable()
]]

local Anihilation = {
    _VERSION = "1.0.0",
    _AUTHOR = "Anihilation Team",
    _DESCRIPTION = "Premium Roblox Cheat Framework",
}

-- Services
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local CoreGui = game:GetService("CoreGui")
local Lighting = game:GetService("Lighting")

-- Cache
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

-- Module cache
local Modules = {}

--[[
    Internal module loader with dependency resolution
]]
local function LoadModule(name: string): any
    if Modules[name] then
        return Modules[name]
    end
    
    -- In a real implementation, modules would be loaded via HttpGet or require
    -- This is the entry point that wires everything together
    error("Module " .. name .. " not found. Ensure all modules are loaded before calling Anihilation.Init()")
end

--[[
    Initialize the framework
    Call this after importing all modules
]]
function Anihilation.Init()
    -- Initialize shared services
    Anihilation.Services = {
        RunService = RunService,
        Players = Players,
        UserInputService = UserInputService,
        TweenService = TweenService,
        HttpService = HttpService,
        CoreGui = CoreGui,
        Lighting = Lighting,
        LocalPlayer = LocalPlayer,
        Camera = Camera,
    }
    
    -- Initialize Utils (loaded first as others depend on it)
    Anihilation.Utils = LoadModule("Utils")
    
    -- Initialize Config system
    Anihilation.Config = LoadModule("Config")
    
    -- Initialize Menu
    Anihilation.Menu = LoadModule("Menu")
    
    -- Initialize ESP
    Anihilation.ESP = LoadModule("ESP")
    
    -- Initialize Aimbot
    Anihilation.Aimbot = LoadModule("Aimbot")
    
    -- Initialize Hooks
    Anihilation.Hooks = LoadModule("Hooks")
    
    print("[Anihilation] Framework v" .. Anihilation._VERSION .. " initialized successfully")
    
    return Anihilation
end

--[[
    Get a service reference
]]
function Anihilation.GetService(name: string): any
    return Anihilation.Services[name]
end

--[[
    Register a module (called by each module file)
]]
function Anihilation.RegisterModule(name: string, module: any)
    Modules[name] = module
    Anihilation[name] = module
end

return Anihilation
