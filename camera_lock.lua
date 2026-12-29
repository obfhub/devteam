--[[
	Predictive Camera Lock — standalone client controller

	This is separate from GameTest.lua and silent_aim_v4.lua. It moves the
		current camera toward the nearest-to-center visible player or bot and
	leads by estimated projectile travel time. It does not rewrite shot remotes.
	It switches to Scriptable camera mode only while a target is held, to avoid
	fighting the game's camera controller.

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
	FOV = 90, -- full cone angle; candidates up to 45 degrees from center
	MaxDistance = 2500,
	Smoothness = 18, -- exponential follow rate, higher is faster
	SearchInterval = 0.25, -- rescan target list four times per second
	Lead = true,
	ProjectileSpeed = 900, -- fallback; update from the active weapon if desired
	Drag = 0.5, -- fallback
	AimPart = "Head",
	TargetPlayers = true,
	TargetBots = true,
	TeamCheck = false,
	Debug = true,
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
	if not character then
		return nil
	end
	local value = character:GetAttribute("TeamId")
	if type(value) == "string" then
		value = tonumber(value)
	end
	return type(value) == "number" and value > 0 and value or nil
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = false

local function hasClearPath(origin, point, target)
	local ignored = {}
	if LocalPlayer.Character then
		ignored[#ignored + 1] = LocalPlayer.Character
	end
	local camera = Workspace.CurrentCamera
	if camera then
		ignored[#ignored + 1] = camera
	end
	rayParams.FilterDescendantsInstances = ignored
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
	if drag < 1e-4 then
		return distance / speed
	end
	local remaining = 1 - drag * distance / speed
	if remaining <= 1e-5 then
		return distance / speed
	end
	return -math.log(remaining) / drag
end

local function selectTarget(camera, preferredCharacter)
	local live = Workspace:FindFirstChild("Live")
	if not live then
		return nil, "workspace.Live not found"
	end

	local origin = camera.CFrame.Position
	local look = camera.CFrame.LookVector
	local minDot = math.cos(math.rad(math.clamp(Config.FOV, 2, 90) * 0.5))
	local localCharacter = LocalPlayer.Character
	local localTeam = Config.TeamCheck and getTeamId(localCharacter) or nil
	local best, bestDistance, preferred
	local candidates, inFov = 0, 0
	local nearestAngle, nearestDistance = nil, nil

	for _, character in ipairs(live:GetChildren()) do
		if character:IsA("Model") and character ~= localCharacter then
			local player = Players:GetPlayerFromCharacter(character)
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			local part = character:FindFirstChild(Config.AimPart) or character:FindFirstChild("Head")
			local allowed = (player and Config.TargetPlayers) or (not player and Config.TargetBots)
			if
				allowed
				and humanoid
				and humanoid.Health > 0
				and part
				and part:IsA("BasePart")
				and (not localTeam or getTeamId(character) ~= localTeam)
			then
				candidates += 1
				local delta = part.Position - origin
				local distance = delta.Magnitude
				if distance > 1 then
					local alignment = delta.Unit:Dot(look)
					local angle = math.deg(math.acos(math.clamp(alignment, -1, 1)))
					if not nearestAngle or angle < nearestAngle then
						nearestAngle, nearestDistance = angle, distance
					end
					if distance <= Config.MaxDistance and alignment >= minDot then
						inFov += 1
						if hasClearPath(origin, part.Position, character) then
							local candidate = { Character = character, Part = part }
							if character == preferredCharacter then
								preferred = candidate
							end
							if not bestDistance or distance < bestDistance then
								best, bestDistance = candidate, distance
							end
						end
					end
				end
			end
		end
	end
	if preferred then
		return preferred, "holding target"
	end
	if best then
		return best, "target acquired"
	end
	if candidates == 0 then
		return nil, "no eligible living players or bots in workspace.Live"
	end
	if inFov == 0 then
		return nil,
			string.format(
				"nearest candidate %.1f deg, %.0f studs (FOV %.0f deg, range %.0f)",
				nearestAngle or -1,
				nearestDistance or -1,
				Config.FOV,
				Config.MaxDistance
			)
	end
	return nil, "all candidates are blocked"
end

local Controller = { Revision = 5 }
local bindName = "StandalonePredictiveCameraLock"
local lastStatus = "disabled"
local lastStatusPrint = 0
local scriptableCamera
local previousCameraType
local lockedCharacter
local lastSearchTime = 0

local function restoreCameraMode()
	if
		scriptableCamera
		and scriptableCamera.Parent
		and scriptableCamera.CameraType == Enum.CameraType.Scriptable
		and previousCameraType
	then
		scriptableCamera.CameraType = previousCameraType
	end
	scriptableCamera = nil
	previousCameraType = nil
end

local function takeCameraControl(camera)
	if scriptableCamera == camera then
		-- The game may change CameraType back to Custom during respawn or a
		-- camera-mode refresh. Scriptable prevents PlayerModule:Update from
		-- writing a competing CFrame while the lock owns this camera.
		if camera.CameraType ~= Enum.CameraType.Scriptable then
			camera.CameraType = Enum.CameraType.Scriptable
		end
		return
	end
	restoreCameraMode()
	scriptableCamera = camera
	previousCameraType = camera.CameraType
	camera.CameraType = Enum.CameraType.Scriptable
end

function Controller:SetEnabled(enabled)
	Config.Enabled = enabled == true
	if Config.Enabled then
		lastSearchTime = 0
		lastStatus = "searching for visible player or bot"
		RunService:BindToRenderStep(bindName, Enum.RenderPriority.Last.Value, function(dt)
			if not Config.Enabled then
				return
			end
			local camera = Workspace.CurrentCamera
			if not camera then
				return
			end
			local now = os.clock()
			local selected
			local targetStillValid = lockedCharacter and lockedCharacter.Parent
			if targetStillValid and now - lastSearchTime < Config.SearchInterval then
				local part = lockedCharacter:FindFirstChild(Config.AimPart) or lockedCharacter:FindFirstChild("Head")
				local humanoid = lockedCharacter:FindFirstChildOfClass("Humanoid")
				if part and part:IsA("BasePart") and humanoid and humanoid.Health > 0 then
					selected = { Character = lockedCharacter, Part = part }
				end
			end
			if not selected and now - lastSearchTime >= Config.SearchInterval then
				selected = selectTarget(camera, lockedCharacter)
				lastSearchTime = now
			end
			if not selected then
				lastStatus = targetStillValid and "target unavailable; waiting for next scan"
					or "no eligible visible target"
				if not targetStillValid then
					lockedCharacter = nil
					restoreCameraMode()
				end
				if Config.Debug and now - lastStatusPrint >= 1 then
					lastStatusPrint = now
					warn("[CameraLock] " .. lastStatus)
				end
				return
			end

			lastStatus = "holding target"
			lockedCharacter = selected.Character
			takeCameraControl(camera)
			local origin = camera.CFrame.Position
			local part = selected.Part
			local aimPoint = part.Position
			if Config.Lead then
				local root = selected.Character:FindFirstChild("HumanoidRootPart")
				local velocity = root and root.AssemblyLinearVelocity or Vector3.zero
				local time = flightTime((aimPoint - origin).Magnitude)
				aimPoint += velocity * time
			end

			local desired = CFrame.lookAt(origin, aimPoint, Vector3.yAxis)
			local alpha = 1 - math.exp(-math.max(Config.Smoothness, 0) * math.max(dt, 0))
			local current = camera.CFrame
			local dot = math.clamp(current.LookVector:Dot(desired.LookVector), -1, 1)
			local angle = math.acos(dot)
			if angle > math.rad(0.025) then
				camera.CFrame = current:Lerp(desired, alpha)
			end
		end)
		if Config.Debug then
			print("[CameraLock] enabled; scanning players and bots")
		end
	else
		RunService:UnbindFromRenderStep(bindName)
		lockedCharacter = nil
		restoreCameraMode()
		lastStatus = "disabled"
		if Config.Debug then
			print("[CameraLock] disabled")
		end
	end
end

function Controller:GetStatus()
	return lastStatus
end

function Controller:GetSelectedTarget()
	local camera = Workspace.CurrentCamera
	if not camera then
		return nil, "camera unavailable"
	end
	local selected, reason = selectTarget(camera, lockedCharacter)
	return selected and selected.Character or nil, reason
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
	if type(speed) == "number" and speed > 0 then
		Config.ProjectileSpeed = speed
	end
	if type(drag) == "number" and drag >= 0 then
		Config.Drag = drag
	end
end

function Controller:SetTeamCheck(enabled)
	Config.TeamCheck = enabled == true
end

function Controller:SetTargetPlayers(enabled)
	Config.TargetPlayers = enabled == true
end

function Controller:SetTargetBots(enabled)
	Config.TargetBots = enabled == true
end

return Controller
