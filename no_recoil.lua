-- Client-only no-recoil controller for GameTest.lua.
-- Installs table wrappers once; toggling off restores the original scale
-- values and forwards camera methods to their original implementations.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RS = ReplicatedStorage:FindFirstChild("RELOCATED_MODULES")
assert(RS, "[ObfHub] RELOCATED_MODULES is unavailable")

local function findModule(segments)
    local node = RS
    for _, name in ipairs(segments) do
        node = node and node:FindFirstChild(name)
    end
    return node and node:IsA("ModuleScript") and node or nil
end

local recoilModule = findModule({"Systems", "Gameplay", "WeaponSystem", "SystemPackage", "RecoilPatterns"})
local configModule = findModule({"Systems", "Gameplay", "WeaponSystem", "SystemPackage", "WeaponConfig"})
local cameraModule = findModule({"Systems", "Presentation", "CameraSystem", "SystemPackage", "CameraClientService"})
assert(recoilModule and configModule and cameraModule,
    "[ObfHub] Client recoil, weapon config, or camera module is unavailable")

local RecoilPatterns = require(recoilModule)
local WeaponConfig = require(configModule)
local CameraClientService = require(cameraModule)
assert(type(RecoilPatterns) == "table" and type(RecoilPatterns.Scale) == "table",
    "[ObfHub] RecoilPatterns.Scale is unavailable")
assert(type(WeaponConfig) == "table" and type(WeaponConfig.RecoilScale) == "table",
    "[ObfHub] WeaponConfig.RecoilScale is unavailable")
assert(type(CameraClientService) == "table", "[ObfHub] CameraClientService is unavailable")

local existing = rawget(RecoilPatterns, "_OBFHUB_NO_RECOIL")
if type(existing) == "table" and type(existing.SetEnabled) == "function" then
    return existing
end
assert(existing == nil, "[ObfHub] No Recoil is already initializing")

local cameraMethods = {"addRecoil", "kick", "shake"}
local originals = {}
for _, name in ipairs(cameraMethods) do
    local original = CameraClientService[name]
    assert(type(original) == "function", "[ObfHub] CameraClientService." .. name .. " is unavailable")
    originals[name] = original
end

local scales = {}
local function trackScale(scale)
    for _, entry in ipairs(scales) do
        if entry.table == scale then return end
    end
    scales[#scales + 1] = {table = scale, all = scale.All, visual = scale.Visual}
end
trackScale(RecoilPatterns.Scale)
trackScale(WeaponConfig.RecoilScale)

local state = {Enabled = false}
local controller = {}

function controller:SetEnabled(enabled)
    enabled = enabled == true
    if state.Enabled == enabled then return end
    state.Enabled = enabled
    for _, entry in ipairs(scales) do
        entry.table.All = enabled and 0 or entry.all
        entry.table.Visual = enabled and 0 or entry.visual
    end
end

function controller:IsEnabled()
    return state.Enabled
end

local function protect(fn)
    if type(newcclosure) == "function" then
        local ok, wrapped = pcall(newcclosure, fn)
        if ok and type(wrapped) == "function" then return wrapped end
    end
    return fn
end

for _, name in ipairs(cameraMethods) do
    local original = originals[name]
    rawset(CameraClientService, name, protect(function(...)
        if state.Enabled then return end
        return original(...)
    end))
end

rawset(RecoilPatterns, "_OBFHUB_NO_RECOIL", controller)
return controller
