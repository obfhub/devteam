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
		E also toggles the lock by default.
]]

local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = workspace
local LocalPlayer = Players.LocalPlayer

local Config = {
	Enabled = false,
	ToggleKey = Enum.KeyCode.E,
	FOV = 90, -- full cone angle; candidates up to 45 degrees from center
	MaxDistance = 2500,
	Smoothness = 18, -- exponential follow rate, higher is faster
	SearchInterval = 0.25, -- rescan target list four times per second
	Lead = true,
	DropInverted = false,
	CameraParallaxSwitchDegrees = 1,
	ProjectileSpeed = 900, -- fallback; update from the active weapon if desired
	Drag = 0.5, -- fallback
	ScopedFOVThreshold = 50,
	DebugInterval = 1,
	AimPart = "Head",
	TargetPlayers = true,
	TargetBots = true,
	TeamCheck = false,
	Debug = true,
}

local Ballistics
local WeaponClientService
local WeaponStats
local weaponBallistics = {}
do
	local ok, mod = pcall(function()
		return require(ReplicatedStorage.RELOCATED_MODULES.Systems.Gameplay.WeaponSystem.SystemPackage.Ballistics)
	end)
	if ok and type(mod) == "table" then
		Ballistics = mod
	end
	ok, mod = pcall(function()
		return require(
			ReplicatedStorage.RELOCATED_MODULES.Systems.Gameplay.WeaponSystem.SystemPackage.WeaponClientService
		)
	end)
	if ok and type(mod) == "table" then
		WeaponClientService = mod
	end
	ok, mod = pcall(function()
		return require(ReplicatedStorage.RELOCATED_MODULES.Systems.Gameplay.WeaponSystem.SystemPackage.WeaponStats)
	end)
	if ok and type(mod) == "table" then
		WeaponStats = mod
	end
end

local function readWeaponState()
	if not WeaponClientService then
		return nil, nil, nil
	end
	local okStats, stats = pcall(WeaponClientService.getStats)
	local okState, state = pcall(WeaponClientService.getState)
	local okZeroing, zeroing = pcall(WeaponClientService.getZeroing)
	return okStats and stats or nil, okState and state or nil, okZeroing and zeroing or nil
end

local function currentWeaponKey()
	local stats, state = readWeaponState()
	local weaponId = state and state.weaponId or stats and stats.id
	local character = LocalPlayer.Character
	local tool = character and character:FindFirstChildWhichIsA("Tool")
	local weaponKey = tostring(weaponId or (tool and tool.Name) or "unarmed")
	if not weaponId and tool then
		for _, attribute in ipairs({ "uid", "UID", "Id", "id" }) do
			local value = tool:GetAttribute(attribute)
			if value ~= nil then
				weaponKey = tostring(value)
				break
			end
		end
	end
	local camera = Workspace.CurrentCamera
	local scoped = state and state.ads
	if type(scoped) ~= "boolean" then
		scoped = camera and camera.FieldOfView < Config.ScopedFOVThreshold
	end
	local scopeMode = scoped and "scoped" or "unscoped"
	return weaponKey .. "|" .. scopeMode
end

-- Observe the same zeroAngle(speed, drag, ...) call the game makes when it
-- prepares a shot. Keep a separate speed/drag pair for each equipped weapon.
if Ballistics and type(Ballistics.zeroAngle) == "function" then
	local originalZeroAngle = Ballistics.zeroAngle
	Ballistics.zeroAngle = function(speed, drag, ...)
		local key = currentWeaponKey()
		local params
		if type(speed) == "number" and type(drag) == "number" then
			params = weaponBallistics[key] or {}
			params.speed = speed
			params.drag = drag
			weaponBallistics[key] = params
		end
		local zeroAngle = originalZeroAngle(speed, drag, ...)
		if params and type(zeroAngle) == "number" then
			params.zeroAngle = zeroAngle
		end
		return zeroAngle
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

local function getPlayerFromModel(model)
	local ok, player = pcall(Players.GetPlayerFromCharacter, Players, model)
	if ok then
		return player
	end
	return nil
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

-- Mirror WeaponClientService's shot origin: muzzle attachment, then Head,
-- then camera fallback.
local function getShotOrigin(camera)
	local character = LocalPlayer.Character
	if character then
		local rightArm = character:FindFirstChild("Right Arm")
		local rootMotor = rightArm and rightArm:FindFirstChild("RootPart")
		local part1 = rootMotor and rootMotor:IsA("Motor6D") and rootMotor.Part1
		local muzzle = part1 and (part1:FindFirstChild("MuzzleTip") or part1:FindFirstChild("Muzzle"))
		if muzzle then
			local ok, position = pcall(function()
				return muzzle.WorldPosition
			end)
			if ok and typeof(position) == "Vector3" then
				return position, "muzzle"
			end
		end
		local head = character:FindFirstChild("Head")
		if head and head:IsA("BasePart") then
			return head.Position, "head"
		end
	end
	return camera.CFrame.Position, "camera"
end

local function getWeaponBallistics()
	local params = weaponBallistics[currentWeaponKey()]
	local stats, _, zeroing = readWeaponState()
	local speed = tonumber(stats and stats.v0) or tonumber(params and params.speed) or Config.ProjectileSpeed
	local drag = tonumber(stats and stats.drag) or tonumber(params and params.drag) or Config.Drag
	local zeroAngle
	if stats and type(zeroing) == "number" and WeaponStats and type(WeaponStats.zeroAngle) == "function" then
		local ok, value = pcall(WeaponStats.zeroAngle, stats, zeroing)
		if ok and type(value) == "number" then
			zeroAngle = value
		end
	end
	return math.max(speed, 1), math.max(drag, 0), zeroAngle
end

local function flightTime(distance)
	local speed, drag = getWeaponBallistics()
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

local function inverseZeroing(direction, zeroAngle)
	if type(zeroAngle) ~= "number" or math.abs(zeroAngle) <= 1e-7 then
		return direction
	end
	local axis = Vector3.new(-direction.Z, 0, direction.X)
	if axis.Magnitude <= 1e-4 then
		return direction
	end
	return CFrame.fromAxisAngle(axis.Unit, -zeroAngle):VectorToWorldSpace(direction).Unit
end

local function getBallisticDirection(origin, targetPosition)
	local speed, drag, liveZeroAngle = getWeaponBallistics()
	local params = weaponBallistics[currentWeaponKey()]
	local direction
	if not Config.DropInverted and Ballistics and type(Ballistics.aimDir) == "function" then
		local ok, result = pcall(Ballistics.aimDir, origin, targetPosition, speed, drag)
		if ok and typeof(result) == "Vector3" and result.Magnitude > 1e-5 then
			direction = inverseZeroing(result.Unit, liveZeroAngle or (params and params.zeroAngle))
		end
	end

	if not direction then
		-- Match silent_aim_v4's fallback when the game's aimDir is unavailable.
		local gravity = Ballistics and tonumber(Ballistics.G) or 196.2
		local dropSign = Config.DropInverted and -1 or 1
		local ballisticPoint = targetPosition
		for _ = 1, 3 do
			local distance = (ballisticPoint - origin).Magnitude
			local time = flightTime(distance) or distance / speed
			ballisticPoint = targetPosition + Vector3.new(0, dropSign * 0.5 * gravity * time * time, 0)
		end
		local vector = ballisticPoint - origin
		if vector.Magnitude <= 1e-5 then
			return Vector3.zero
		end
		direction = inverseZeroing(vector.Unit, liveZeroAngle or (params and params.zeroAngle))
	end

	return direction
end

local function getCameraAimDirection(cameraOrigin, shotOrigin, targetPosition)
	local ballisticDirection = getBallisticDirection(shotOrigin, targetPosition)
	local cameraToTarget = targetPosition - cameraOrigin
	local cameraDirection = cameraToTarget.Magnitude > 1e-5 and cameraToTarget.Unit or ballisticDirection
	local dot = math.clamp(cameraDirection:Dot(ballisticDirection), -1, 1)
	local parallax = math.deg(math.acos(dot))
	if parallax > Config.CameraParallaxSwitchDegrees then
		return cameraDirection, parallax, "camera"
	end
	return ballisticDirection, parallax, "ballistic"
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
	local teamCharacter = localCharacter
	if not teamCharacter or teamCharacter.Parent ~= live then
		teamCharacter = live:FindFirstChild(LocalPlayer.Name) or teamCharacter
	end
	local localTeam = Config.TeamCheck and getTeamId(teamCharacter) or nil
	local best, bestDot, bestDistance, preferred
	local candidates, inFov = 0, 0
	local nearestAngle, nearestDistance = nil, nil

	for _, character in ipairs(live:GetDescendants()) do
		if character:IsA("Model") and character ~= localCharacter and character.Name ~= LocalPlayer.Name then
			local mine = localCharacter ~= nil and character:IsDescendantOf(localCharacter)
			local player = not mine and getPlayerFromModel(character) or nil
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			local part = character:FindFirstChild(Config.AimPart)
				or character:FindFirstChild("Head")
				or character:FindFirstChild("HumanoidRootPart")
			local allowed = (player and Config.TargetPlayers) or (not player and Config.TargetBots)
			if
				not mine
				and allowed
				and part
				and part.Name == "Head"
				and part:IsA("BasePart")
				and humanoid
				and humanoid.Health > 0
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
							if
								not bestDot
								or alignment > bestDot
								or (alignment == bestDot and distance < bestDistance)
							then
								best, bestDot, bestDistance = candidate, alignment, distance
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

local executionEnvironment = _G
if type(getgenv) == "function" then
	local ok, environment = pcall(getgenv)
	if ok and type(environment) == "table" then
		executionEnvironment = environment
	end
end

local previousController = executionEnvironment.__StandalonePredictiveCameraLock
if type(previousController) == "table" then
	if previousController.InputConnection then
		previousController.InputConnection:Disconnect()
	end
	if type(previousController.SetEnabled) == "function" then
		pcall(previousController.SetEnabled, previousController, false)
	end
end

local Controller = { Revision = 21 }
local bindName = "StandalonePredictiveCameraLock"
local lastStatus = "disabled"
local lastStatusPrint = 0
local lockedCharacter
local lastSearchTime = 0
local lastAimDebug
local lastDebugPrint = 0

local function printPredictionDebug(now)
	if not Config.Debug or now - lastDebugPrint < Config.DebugInterval then
		return
	end
	lastDebugPrint = now
	local info = Controller:GetPredictionInfo()
	local fields = {
		"rev=" .. tostring(info.Revision),
		"enabled=" .. tostring(info.Enabled),
		"invert=" .. tostring(info.DropInverted),
		"weapon=" .. tostring(info.Weapon),
		"ads=" .. tostring(info.ADS),
		"optic=" .. tostring(info.Optic),
		"zoom=" .. tostring(info.Zoom),
		"speed=" .. tostring(info.Speed),
		"drag=" .. tostring(info.Drag),
		"zero=" .. tostring(info.Zeroing),
		"zeroAngle=" .. tostring(info.ZeroAngle),
		"target=" .. tostring(info.Target),
		"origin=" .. tostring(info.OriginSource),
		"parallax=" .. tostring(info.ParallaxDegrees),
		"cameraMode=" .. tostring(info.CameraAimMode),
		"range=" .. tostring(info.Distance),
		"intercept=" .. tostring(info.InterceptTime),
		"dir=" .. tostring(info.Direction),
		"targetScreen=" .. tostring(info.TargetScreen),
		"leadScreen=" .. tostring(info.LeadScreen),
		"screen=" .. tostring(info.ScreenPoint),
		"mouse=" .. tostring(info.MousePosition),
		"error=" .. tostring(info.ScreenError),
		"delta=" .. tostring(info.MouseDelta),
		"onScreen=" .. tostring(info.OnScreen),
		"moveOK=" .. tostring(info.MouseMoveOK),
		"moveError=" .. tostring(info.MouseMoveError),
	}
	print("[CameraLockDebug] " .. table.concat(fields, " | "))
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
				lastAimDebug = nil
				if not targetStillValid then
					lockedCharacter = nil
				end
				printPredictionDebug(now)
				if Config.Debug and now - lastStatusPrint >= 1 then
					lastStatusPrint = now
					warn("[CameraLock] " .. lastStatus)
				end
				return
			end

			lastStatus = "holding target"
			lockedCharacter = selected.Character
			local cameraOrigin = camera.CFrame.Position
			local shotOrigin, originSource = getShotOrigin(camera)
			local part = selected.Part
			local aimPoint = part.Position
			local interceptTime
			if Config.Lead then
				local root = selected.Character:FindFirstChild("HumanoidRootPart")
				local velocity = root and root.AssemblyLinearVelocity or Vector3.zero
				if velocity.Magnitude < 1 then
					velocity = Vector3.zero
				end
				local speed, drag = getWeaponBallistics()
				if Ballistics and type(Ballistics.intercept) == "function" then
					local ok, predictedPosition, time =
						pcall(Ballistics.intercept, shotOrigin, part.Position, velocity, speed, drag)
					if ok and typeof(predictedPosition) == "Vector3" then
						aimPoint = predictedPosition
						interceptTime = type(time) == "number" and time or nil
					end
				else
					for _ = 1, 4 do
						local time = flightTime((aimPoint - shotOrigin).Magnitude)
						aimPoint = part.Position + velocity * time
						interceptTime = time
					end
				end
			end

			local mouseMove = mousemoverel
			if type(mouseMove) ~= "function" then
				lastStatus = "mousemoverel unavailable; executor required"
				return
			end

			local direction, parallaxDegrees, cameraAimMode = getCameraAimDirection(cameraOrigin, shotOrigin, aimPoint)
			local projectedDistance = math.max((aimPoint - shotOrigin).Magnitude, 100)
			local screenPoint, onScreen = camera:WorldToViewportPoint(cameraOrigin + direction * projectedDistance)
			local targetScreenPoint, targetOnScreen = camera:WorldToViewportPoint(part.Position)
			local leadScreenPoint, leadOnScreen = camera:WorldToViewportPoint(aimPoint)
			local mousePosition
			local deltaX, deltaY = 0, 0
			local mouseMoveOK, mouseMoveError = true, nil
			if onScreen and screenPoint.Z > 0 then
				local inset = GuiService:GetGuiInset()
				mousePosition = UserInputService:GetMouseLocation() - inset
				local alpha = 1 - math.exp(-math.max(Config.Smoothness, 0) * math.max(dt, 0))
				deltaX = (screenPoint.X - mousePosition.X) * alpha
				deltaY = (screenPoint.Y - mousePosition.Y) * alpha
				if math.abs(deltaX) + math.abs(deltaY) > 0.05 then
					mouseMoveOK, mouseMoveError = pcall(mouseMove, deltaX, deltaY)
				end
			end
			lastAimDebug = {
				Target = selected.Character.Name,
				Distance = (aimPoint - shotOrigin).Magnitude,
				InterceptTime = interceptTime,
				Origin = shotOrigin,
				OriginSource = originSource,
				AimPoint = aimPoint,
				Direction = direction,
				ParallaxDegrees = parallaxDegrees,
				CameraAimMode = cameraAimMode,
				TargetScreen = targetOnScreen and Vector2.new(targetScreenPoint.X, targetScreenPoint.Y) or nil,
				LeadScreen = leadOnScreen and Vector2.new(leadScreenPoint.X, leadScreenPoint.Y) or nil,
				ScreenPoint = Vector2.new(screenPoint.X, screenPoint.Y),
				MousePosition = mousePosition,
				ScreenError = mousePosition
					and Vector2.new(screenPoint.X - mousePosition.X, screenPoint.Y - mousePosition.Y),
				Delta = Vector2.new(deltaX, deltaY),
				OnScreen = onScreen and screenPoint.Z > 0,
				MouseMoveOK = mouseMoveOK,
				MouseMoveError = mouseMoveError,
			}
			printPredictionDebug(now)
		end)
		if Config.Debug then
			print("[CameraLock] enabled; scanning players and bots")
		end
	else
		RunService:UnbindFromRenderStep(bindName)
		lockedCharacter = nil
		lastStatus = "disabled"
		if Config.Debug then
			print("[CameraLock] disabled")
		end
	end
end

function Controller:GetStatus()
	return lastStatus
end

function Controller:GetPredictionInfo()
	local stats, state, zeroing = readWeaponState()
	local speed, drag, zeroAngle = getWeaponBallistics()
	return {
		Revision = Controller.Revision,
		Enabled = Config.Enabled,
		DropInverted = Config.DropInverted,
		Source = stats and "WeaponClientService" or "captured/fallback",
		Weapon = state and state.weaponId or (stats and stats.id) or currentWeaponKey(),
		ADS = state and state.ads,
		Optic = state and state.optic,
		Zoom = state and state.adsZoom,
		Speed = speed,
		Drag = drag,
		Zeroing = zeroing,
		ZeroAngle = zeroAngle,
		Target = lastAimDebug and lastAimDebug.Target,
		OriginSource = lastAimDebug and lastAimDebug.OriginSource,
		Distance = lastAimDebug and lastAimDebug.Distance,
		InterceptTime = lastAimDebug and lastAimDebug.InterceptTime,
		Direction = lastAimDebug and lastAimDebug.Direction,
		ParallaxDegrees = lastAimDebug and lastAimDebug.ParallaxDegrees,
		CameraAimMode = lastAimDebug and lastAimDebug.CameraAimMode,
		TargetScreen = lastAimDebug and lastAimDebug.TargetScreen,
		LeadScreen = lastAimDebug and lastAimDebug.LeadScreen,
		ScreenPoint = lastAimDebug and lastAimDebug.ScreenPoint,
		MousePosition = lastAimDebug and lastAimDebug.MousePosition,
		ScreenError = lastAimDebug and lastAimDebug.ScreenError,
		MouseDelta = lastAimDebug and lastAimDebug.Delta,
		OnScreen = lastAimDebug and lastAimDebug.OnScreen,
		MouseMoveOK = lastAimDebug and lastAimDebug.MouseMoveOK,
		MouseMoveError = lastAimDebug and lastAimDebug.MouseMoveError,
	}
end

Controller.InputConnection = UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Config.ToggleKey then
		Controller:SetEnabled(not Config.Enabled)
	end
end)
executionEnvironment.__StandalonePredictiveCameraLock = Controller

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

function Controller:SetDropInverted(enabled)
	Config.DropInverted = enabled == true
	if Config.Debug then
		print("[CameraLock] DropInverted=" .. tostring(Config.DropInverted))
	end
end

function Controller:SetProjectile(speed, drag)
	if type(speed) == "number" and speed > 0 then
		Config.ProjectileSpeed = speed
	end
	if type(drag) == "number" and drag >= 0 then
		Config.Drag = drag
	end
end

function Controller:SetToggleKey(keyCode)
	if typeof(keyCode) == "EnumItem" and keyCode.EnumType == Enum.KeyCode then
		Config.ToggleKey = keyCode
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
