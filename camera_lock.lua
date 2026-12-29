--[[
	Predictive Camera Lock — standalone client controller

	This is separate from GameTest.lua and silent_aim_v4.lua. It moves the
	current camera toward the nearest-to-center visible player target and
	leads by estimated projectile travel time. It does not rewrite shot remotes.

	Usage after loading this file:
		local lock = loadstring(source)()
		lock:SetEnabled(true)
		lock:SetEnabled(false)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = workspace
local LocalPlayer = Players.LocalPlayer

local Config = {
	Enabled = false,
	FOV = 20,
	MaxDistance = 2500,
	Smoothness = 18, -- exponential follow rate, higher is faster
	Lead = true,
	ProjectileSpeed = 900, -- fallback; update from the active weapon if desired
	Drag = 0.5, -- fallback
	AimPart = "Head",
	TeamCheck = false,
}

local Ballistics
do
	local ok, mod = pcall(function()
		return require(ReplicatedStorage.RELOCATED_MODULES.Systems.Gameplay.WeaponSystem.SystemPackage.Ballistics)
	end)
	if ok and type(mod) == "table" then
		Ballistics = mod
	end
end

local function getTeamId(character)
	if not character then return nil end
	local value = character:GetAttribute("TeamId")
	if type(value) == "string" then value = tonumber(value) end
	return type(value) == "number" and value > 0 and value or nil
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = false

local function hasClearPath(origin, point, target)
	rayParams.FilterDescendantsInstances = LocalPlayer.Character and {LocalPlayer.Character} or {}
	local ok, result = pcall(Workspace.Raycast, Workspace, origin, point - origin, rayParams)
	return ok and (not result or result.Instance:IsDescendantOf(target))
end

local function flightTime(distance)
	local speed = math.max(tonumber(Config.ProjectileSpeed) or 900, 1)
	local drag = math.max(tonumber(Config.Drag) or 0, 0)
	if Ballistics and type(Ballistics.timeFor) == "function" then
		local ok, time = pcall(Ballistics.timeFor, speed, drag, distance)
		if ok and type(time) == "number" and time > 0 then
			return time
		end
	end
	if drag < 1e-4 then return distance / speed end
	local remaining = 1 - drag * distance / speed
	if remaining <= 1e-5 then return distance / speed end
	return -math.log(remaining) / drag
end

local function selectTarget(camera)
	local live = Workspace:FindFirstChild("Live")
	if not live then return nil end

	local origin = camera.CFrame.Position
	local look = camera.CFrame.LookVector
	local minDot = math.cos(math.rad(math.clamp(Config.FOV, 2, 90) * 0.5))
	local localCharacter = LocalPlayer.Character
	local localTeam = Config.TeamCheck and getTeamId(localCharacter) or nil
	local best, bestDot, bestDistance

	for _, character in ipairs(live:GetChildren()) do
		if character:IsA("Model") and character ~= localCharacter then
			local player = Players:GetPlayerFromCharacter(character)
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			local part = character:FindFirstChild(Config.AimPart)
				or character:FindFirstChild("Head")
			if player and humanoid and humanoid.Health > 0 and part and part:IsA("BasePart")
				and (not localTeam or getTeamId(character) ~= localTeam) then
				local delta = part.Position - origin
				local distance = delta.Magnitude
				if distance > 1 and distance <= Config.MaxDistance then
					local alignment = delta.Unit:Dot(look)
					if alignment >= minDot and hasClearPath(origin, part.Position, character)
						and (not bestDot or alignment > bestDot
							or (alignment == bestDot and distance < bestDistance)) then
						best, bestDot, bestDistance = {Character = character, Part = part}, alignment, distance
					end
				end
			end
		end
	end
	return best
end

local Controller = {Revision = 1}
local bindName = "StandalonePredictiveCameraLock"

function Controller:SetEnabled(enabled)
	Config.Enabled = enabled == true
	if Config.Enabled then
		RunService:BindToRenderStep(bindName, Enum.RenderPriority.Camera.Value + 1, function(dt)
			if not Config.Enabled then return end
			local camera = Workspace.CurrentCamera
			if not camera then return end
			local selected = selectTarget(camera)
			if not selected then return end

			local origin = camera.CFrame.Position
			local part = selected.Part
			local aimPoint = part.Position
			if Config.Lead then
				local root = selected.Character:FindFirstChild("HumanoidRootPart")
				local velocity = root and root.AssemblyLinearVelocity or Vector3.zero
				local time = flightTime((aimPoint - origin).Magnitude)
				aimPoint += velocity * time
			end

			local desired = CFrame.lookAt(origin, aimPoint, camera.CFrame.UpVector)
			local alpha = 1 - math.exp(-math.max(Config.Smoothness, 0) * math.max(dt, 0))
			camera.CFrame = camera.CFrame:Lerp(desired, alpha)
		end)
	else
		RunService:UnbindFromRenderStep(bindName)
	end
end

function Controller:SetFOV(degrees)
	Config.FOV = math.clamp(tonumber(degrees) or Config.FOV, 2, 90)
end

function Controller:SetMaxDistance(distance)
	Config.MaxDistance = math.max(tonumber(distance) or Config.MaxDistance, 1)
end

function Controller:SetSmoothness(value)
	Config.Smoothness = math.clamp(tonumber(value) or Config.Smoothness, 0, 40)
end

function Controller:SetPrediction(enabled)
	Config.Lead = enabled == true
end

function Controller:SetProjectile(speed, drag)
	if type(speed) == "number" and speed > 0 then Config.ProjectileSpeed = speed end
	if type(drag) == "number" and drag >= 0 then Config.Drag = drag end
end

function Controller:SetTeamCheck(enabled)
	Config.TeamCheck = enabled == true
end

return Controller
