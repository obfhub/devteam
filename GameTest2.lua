local compile = assert(loadstring, "[ObfHub] loadstring is unavailable")
local uiChunk, uiError =
	compile(game:HttpGet("https://raw.githubusercontent.com/obfhub/devteam/refs/heads/main/ui.lua"))
assert(uiChunk, "[ObfHub] Failed to compile ui.lua: " .. tostring(uiError))
local Library = uiChunk()
assert(type(Library) == "table", "[ObfHub] ui.lua did not return a library table")

-- ================================================================
-- SERVICES
-- ================================================================
local Workspace2 = cloneref(game:GetService("Workspace"))
local RunService2 = cloneref(game:GetService("RunService"))
local Players2 = cloneref(game:GetService("Players"))
local ReplicatedStorage2 = cloneref(game:GetService("ReplicatedStorage"))
local CoreGui2 = gethui()

-- ================================================================
-- ESP CONFIG
-- ================================================================
local ESP = {
	Enabled = false,
	TeamCheck = false,
	MaxDistance = 200,
	FontSize = 11,
	AutoStep = true,
	FadeOut = { OnDistance = false },
	Options = {
		Teamcheck = false,
		TeamcheckRGB = Color3.fromRGB(0, 255, 0),
		Friendcheck = true,
		FriendcheckRGB = Color3.fromRGB(0, 255, 0),
	},
	Drawing = {
		Chams = {
			Enabled = true,
			Thermal = true,
			FillRGB = Color3.fromRGB(255, 0, 242),
			Fill_Transparency = 100,
			OutlineRGB = Color3.fromRGB(255, 0, 242),
			Outline_Transparency = 100,
			VisibleCheck = false,
		},
		Names = { Enabled = true, RGB = Color3.fromRGB(255, 255, 255) },
		Distances = { Enabled = true, Position = "Text", RGB = Color3.fromRGB(255, 255, 255) },
		Weapons = { Enabled = true, WeaponTextRGB = Color3.fromRGB(0, 207, 255) },
		Healthbar = {
			Enabled = true,
			HealthText = true,
			HealthTextRGB = Color3.fromRGB(0, 200, 0),
			Gradient = true,
			GradientRGB1 = Color3.fromRGB(255, 0, 0),
			GradientRGB2 = Color3.fromRGB(255, 255, 0),
			GradientRGB3 = Color3.fromRGB(0, 200, 0),
		},
		Boxes = {
			Animate = false,
			Full = { Enabled = true, RGB = Color3.fromRGB(255, 255, 255) },
			Corner = { Enabled = false },
		},
	},
}

-- ================================================================
-- PLAYER ESP
-- ================================================================
local drawing = ESP.Drawing
local boxes = drawing.Boxes
local chams = drawing.Chams
local healthbar = drawing.Healthbar
local names = drawing.Names
local distances = drawing.Distances
local weapons = drawing.Weapons
local lplayer = Players2.LocalPlayer
local TrackedPlayers = {}
local PlayerESP = {}
PlayerESP.__index = PlayerESP

-- ================================================================
-- AUTO TASER
-- Finds the Bleak using the same Workspace/MonsterBody pattern as ESP.
-- Disabled by default; the Taser tab toggle enables the loop.
-- ================================================================
local AutoTaser = {
	Enabled = false,
	Range = 24.5,
	Interval = 0.1,
	Cooldown = 0.6,
	LastAttempt = 0,
	LastShot = 0,
	Shots = 0,
}

local function findTaserRemote()
	local remotes = ReplicatedStorage2:FindFirstChild("Remotes")
	local remote = remotes and remotes:FindFirstChild("Taser")
	return remote and remote:IsA("RemoteEvent") and remote or nil
end

local function getTaserOrigin(camera)
	local cameraPosition = camera.CFrame.Position
	local character = lplayer.Character
	local head = character and character:FindFirstChild("Head")
	if head and head:IsA("BasePart") and (cameraPosition - head.Position).Magnitude > 4 then
		return head.Position
	end
	return cameraPosition
end

local function stepAutoTaser(camera)
	if not AutoTaser.Enabled or not camera then
		return
	end
	local now = os.clock()
	if now - AutoTaser.LastAttempt < AutoTaser.Interval then
		return
	end
	if now - AutoTaser.LastShot < AutoTaser.Cooldown then
		return
	end
	if (tonumber(lplayer:GetAttribute("TaserAmmo")) or 0) <= 0 then
		return
	end
	if lplayer:GetAttribute("Dead") then
		return
	end

	local remote = findTaserRemote()
	if not remote then
		return
	end

	local origin = getTaserOrigin(camera)
	local bestBody, bestPoint, bestDistance
	for _, character in ipairs(Workspace2:GetChildren()) do
		if character:IsA("Model") and character ~= lplayer.Character then
			local body = character:FindFirstChild("MonsterBody")
			if body and body:IsA("Model") then
				local part = body:FindFirstChild("Body", true)
				if not (part and part:IsA("BasePart")) then
					part = body.PrimaryPart or body:FindFirstChildWhichIsA("BasePart", true)
				end
				if part and part:IsA("BasePart") then
					local point = part.Position
					local distance = (point - origin).Magnitude
					if
						distance > 0.1
						and distance <= AutoTaser.Range
						and (not bestDistance or distance < bestDistance)
					then
						bestBody, bestPoint, bestDistance = body, point, distance
					end
				end
			end
		end
	end

	AutoTaser.LastAttempt = now
	if not bestBody then
		return
	end
	local delta = bestPoint - origin
	if delta.Magnitude <= 0.1 then
		return
	end

	local ok, err = pcall(function()
		remote:FireServer("Shoot", delta.Unit, true, bestPoint, origin)
	end)
	if ok then
		AutoTaser.LastShot = now
		AutoTaser.Shots += 1
		print(string.format("[AutoTaser] shot #%d -> %s %.1f studs", AutoTaser.Shots, bestBody.Name, bestDistance))
	else
		warn("[AutoTaser] FireServer failed: " .. tostring(err))
	end
end

-- ================================================================
-- KILLAURA (monster / Bleak)
-- One toggle automates the monster kit: grabs the nearest survivor,
-- charges and throws them at a wall/survivor, lunges to close gaps
-- and uses the unique ability. No aiming or manual input needed.
-- ================================================================
local KillAura = {
	Enabled = false,
	GameConfig = nil,
	ConfigLoaded = false,
	EventsHooked = false,
	NextGrabAt = 0,
	NextLungeAt = 0,
	NextUniqueAt = 0,
	Charging = false,
	ChargeStartedAt = 0,
	HoldingName = nil,
	ThrowPending = false,
	ThrowPendingAt = 0,
	ThrowPendingName = nil,
	LungeToken = 0,
	LungeVelocity = nil,
	LastLog = 0,
	LastTargetName = nil,
	LastGrabAttemptAt = 0,
	Grabs = 0,
	Throws = 0,
	Lunges = 0,
	Uniques = 0,
}

local function loadKillAuraConfig()
	if KillAura.ConfigLoaded then
		return
	end
	KillAura.ConfigLoaded = true
	task.spawn(function()
		local shared = ReplicatedStorage2:WaitForChild("Shared", 15)
		local configModule = shared and shared:WaitForChild("Config", 10)
		if not configModule then
			return
		end
		local ok, cfg = pcall(require, configModule)
		if ok and type(cfg) == "table" then
			KillAura.GameConfig = cfg
		end
	end)
end

local function killAuraTuning()
	local cfg = KillAura.GameConfig
	local grab = cfg and cfg.Grab or {}
	local lunge = cfg and cfg.Lunge or {}
	local grabRange = tonumber(grab.Range) or 10
	local lungeSpeed = tonumber(lunge.Speed) or 70
	local lungeDuration = tonumber(lunge.Duration) or 0.35
	local lungeCooldown = tonumber(lunge.Cooldown) or 4
	local lungeReach = tonumber(lunge.GrabReach) or 5
	return {
		grabRange = math.max(grabRange + 1, 12.5),
		lungeEnabled = lunge.Off ~= true,
		lungeSpeed = lungeSpeed,
		lungeDuration = lungeDuration,
		lungeCooldown = lungeCooldown,
		lungeMax = lungeSpeed * lungeDuration + lungeReach,
	}
end

local function findGameRemotes()
	local remotes = ReplicatedStorage2:FindFirstChild("Remotes")
	if not remotes then
		return nil
	end
	local monster = remotes:FindFirstChild("Monster")
	if monster and monster:IsA("RemoteEvent") then
		return monster
	end
	return nil
end

local function getMonsterViewOrigin()
	local character = lplayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if lplayer:GetAttribute("ArenaAim") and root and root:IsA("BasePart") then
		return root.Position + Vector3.new(0, 4.7, 0)
	end
	local camera = Workspace2.CurrentCamera
	if camera then
		return camera.CFrame.Position
	end
	return root and root.Position or Vector3.zero
end

local function killAuraTarget(player)
	if player == lplayer or player:GetAttribute("Role") ~= "Survivor" then
		return nil
	end
	if player:GetAttribute("Dead") or player:GetAttribute("Grabbed") then
		return nil
	end
	if player:GetAttribute("Thrown") and player:GetAttribute("Downed") ~= true then
		return nil
	end
	local character = player.Character
	if not character or not character:IsDescendantOf(Workspace2) then
		return nil
	end
	local graceUntil = character:GetAttribute("GraceUntil")
	if graceUntil and graceUntil > Workspace2:GetServerTimeNow() then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function findNearestSurvivor(origin, excludeName)
	local bestPlayer, bestRoot, bestDistance
	for _, player in ipairs(Players2:GetPlayers()) do
		if player.Name ~= excludeName then
			local root = killAuraTarget(player)
			if root then
				local distance = (root.Position - origin).Magnitude
				if not bestDistance or distance < bestDistance then
					bestPlayer, bestRoot, bestDistance = player, root, distance
				end
			end
		end
	end
	return bestPlayer, bestRoot, bestDistance
end

local function findHeldCharacter(name)
	local player = Players2:FindFirstChild(name)
	if player and player.Character then
		return player.Character
	end
	return Workspace2:FindFirstChild(name)
end

local function chooseThrowDirection(origin, heldName)
	local map = Workspace2:FindFirstChild("Map")
	if map then
		local rayParams = RaycastParams.new()
		rayParams.FilterType = Enum.RaycastFilterType.Include
		rayParams.RespectCanCollide = true
		local geometry = map:FindFirstChild("Geometry") or map
		local gates = map:FindFirstChild("Gates")
		rayParams.FilterDescendantsInstances = gates and { geometry, gates } or { geometry }
		pcall(function()
			rayParams.CollisionGroup = "GateShut"
		end)

		local bestDirection, bestDistance
		for i = 0, 11 do
			local angle = math.rad(i * 30)
			local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
			local result = Workspace2:Raycast(origin, direction * 120, rayParams)
			if result and result.Distance > 1.5 and (not bestDistance or result.Distance < bestDistance) then
				bestDistance = result.Distance
				bestDirection = (result.Position - origin).Unit
			end
		end
		if bestDirection then
			return bestDirection, string.format("wall %.1f studs", bestDistance)
		end
	end

	local _, otherRoot = findNearestSurvivor(origin, heldName)
	if otherRoot then
		local delta = otherRoot.Position + Vector3.new(0, 0.5, 0) - origin
		if delta.Magnitude > 0.1 then
			return delta.Unit, "survivor"
		end
	end

	local character = lplayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local look = root and root.CFrame.LookVector or Vector3.new(0, 0, -1)
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.05 then
		flat = Vector3.new(0, 0, -1)
	end
	return flat.Unit, "forward"
end

local function killAuraLog(message)
	local now = os.clock()
	if now - KillAura.LastLog >= 0.75 then
		KillAura.LastLog = now
		print("[KillAura] " .. message)
	end
end

local function cancelKillAuraLunge()
	KillAura.LungeToken += 1
	if KillAura.LungeVelocity then
		pcall(function()
			KillAura.LungeVelocity:Destroy()
		end)
		KillAura.LungeVelocity = nil
	end
end

local function hookKillAuraEvents(remote)
	if KillAura.EventsHooked then
		return
	end
	KillAura.EventsHooked = true
	Library:Connection(remote.OnClientEvent, function(action, value, length)
		if not KillAura.Enabled then
			return
		end
		local now = os.clock()
		if action == "Cooldown" then
			local seconds = tonumber(length) or 0
			if value == "Grab" then
				KillAura.NextGrabAt = math.max(KillAura.NextGrabAt, now + seconds)
			elseif value == "Lunge" then
				KillAura.NextLungeAt = math.max(KillAura.NextLungeAt, now + seconds)
			elseif value == "Unique" then
				KillAura.NextUniqueAt = math.max(KillAura.NextUniqueAt, now + seconds)
			end
		elseif action == "GrabMiss" then
			KillAura.NextGrabAt = math.min(KillAura.NextGrabAt, now + math.max(tonumber(value) or 0, 0))
		elseif action == "LungeDeny" then
			KillAura.NextLungeAt = math.max(KillAura.NextLungeAt, now + 1.2)
			cancelKillAuraLunge()
		end
	end)
end

local function fireKillAuraLunge(remote, tuning, targetRoot)
	local character = lplayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	local velocity = targetRoot.AssemblyLinearVelocity or Vector3.zero
	local distance = (targetRoot.Position - root.Position).Magnitude
	local leadTime = math.min(distance / tuning.lungeSpeed, tuning.lungeDuration)
	local predicted = targetRoot.Position + velocity * leadTime + Vector3.new(0, 1, 0)
	local delta = predicted - root.Position
	if delta.Magnitude < 0.1 then
		return false
	end
	local direction = delta.Unit
	local now = os.clock()
	local ok, err = pcall(function()
		remote:FireServer("Lunge", direction, "Predicted")
	end)
	if not ok then
		warn("[KillAura] lunge failed: " .. tostring(err))
		return false
	end

	KillAura.NextLungeAt = now + tuning.lungeCooldown
	KillAura.Lunges += 1
	lplayer:SetAttribute("LungeWindAt", now)
	killAuraLog(string.format("lunge #%d (%.1f studs)", KillAura.Lunges, distance))

	cancelKillAuraLunge()
	local token = KillAura.LungeToken
	task.delay(0.12, function()
		if not KillAura.Enabled or KillAura.LungeToken ~= token then
			return
		end
		if lplayer:GetAttribute("Role") ~= "Monster" or lplayer:GetAttribute("Holding") then
			return
		end
		local liveCharacter = lplayer.Character
		local liveRoot = liveCharacter and liveCharacter:FindFirstChild("HumanoidRootPart")
		local humanoid = liveCharacter and liveCharacter:FindFirstChildOfClass("Humanoid")
		if not liveRoot or not liveRoot:IsA("BasePart") or liveRoot.Anchored then
			return
		end
		if humanoid then
			humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
		end
		local attachment = liveRoot:FindFirstChild("LungeAtt")
		if not attachment then
			attachment = Instance.new("Attachment")
			attachment.Name = "LungeAtt"
			attachment.Parent = liveRoot
		end
		local existing = liveRoot:FindFirstChild("KillAuraLungeBurst")
		if existing then
			existing:Destroy()
		end
		local linearVelocity = Instance.new("LinearVelocity")
		linearVelocity.Name = "KillAuraLungeBurst"
		linearVelocity.MaxForce = math.huge
		linearVelocity.Attachment0 = attachment
		linearVelocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
		linearVelocity.VectorVelocity = direction * tuning.lungeSpeed
		linearVelocity.RelativeTo = Enum.ActuatorRelativeTo.World
		linearVelocity.Parent = liveRoot
		KillAura.LungeVelocity = linearVelocity
		task.delay(tuning.lungeDuration, function()
			if linearVelocity then
				linearVelocity:Destroy()
			end
			if KillAura.LungeVelocity == linearVelocity then
				KillAura.LungeVelocity = nil
			end
		end)
	end)
	return true
end

local function fireKillAuraUnique(remote)
	local cfg = KillAura.GameConfig
	if cfg and type(cfg.GetMonster) == "function" then
		local ok, monster = pcall(cfg.GetMonster, ReplicatedStorage2:GetAttribute("MonsterId") or "")
		if ok and monster and monster.unique and monster.unique.passive then
			KillAura.NextUniqueAt = os.clock() + 5
			return false
		end
	end
	local ok, err = pcall(function()
		remote:FireServer("Unique")
	end)
	if not ok then
		warn("[KillAura] unique failed: " .. tostring(err))
		return false
	end
	KillAura.NextUniqueAt = os.clock() + 8
	KillAura.Uniques += 1
	killAuraLog(string.format("unique #%d", KillAura.Uniques))
	return true
end

local function stepKillAura()
	if not KillAura.Enabled then
		return
	end
	if lplayer:GetAttribute("Role") ~= "Monster" or ReplicatedStorage2:GetAttribute("Phase") ~= "Hunt" then
		KillAura.Charging = false
		KillAura.HoldingName = nil
		KillAura.ChargeStartedAt = 0
		return
	end
	if lplayer:GetAttribute("Dead") then
		return
	end

	local remote = findGameRemotes()
	if not remote then
		return
	end
	hookKillAuraEvents(remote)

	local character = lplayer.Character
	local myRoot = character and character:FindFirstChild("HumanoidRootPart")
	if not myRoot or not myRoot:IsA("BasePart") then
		return
	end

	local now = os.clock()
	local holding = lplayer:GetAttribute("Holding")
	if type(holding) == "string" and holding ~= "" then
		-- Wait for the server to release the previous throw before charging again.
		if KillAura.ThrowPending then
			if holding == KillAura.ThrowPendingName and now - KillAura.ThrowPendingAt < 2 then
				return
			end
			KillAura.ThrowPending = false
		end
		if not KillAura.Charging or KillAura.HoldingName ~= holding then
			KillAura.Charging = true
			KillAura.HoldingName = holding
			KillAura.ChargeStartedAt = now
			lplayer:SetAttribute("ChargeAt", now)
			pcall(function()
				remote:FireServer("Charge", true)
			end)
			print("[KillAura] grabbed " .. holding .. " - charging throw")
		end
		if now - KillAura.ChargeStartedAt >= 0.9 then
			local origin = getMonsterViewOrigin()
			local direction, reason = chooseThrowDirection(origin, holding)
			if direction then
				KillAura.Charging = false
				KillAura.HoldingName = nil
				KillAura.ChargeStartedAt = 0
				KillAura.ThrowPending = true
				KillAura.ThrowPendingAt = now
				KillAura.ThrowPendingName = holding
				KillAura.NextGrabAt = math.max(KillAura.NextGrabAt, now + 0.8)
				lplayer:SetAttribute("ThrowAt", now)
				KillAura.Throws += 1
				local ok, err = pcall(function()
					remote:FireServer("Grab", direction, nil, 1)
				end)
				if ok then
					print(string.format("[KillAura] throw #%d -> %s", KillAura.Throws, reason))
				else
					warn("[KillAura] throw failed: " .. tostring(err))
				end
			end
		end
		return
	end

	if KillAura.Charging then
		KillAura.Charging = false
		KillAura.HoldingName = nil
		KillAura.ChargeStartedAt = 0
	end
	KillAura.ThrowPending = false
	if lplayer:GetAttribute("ChargeAt") ~= nil then
		lplayer:SetAttribute("ChargeAt", nil)
	end

	local tuning = killAuraTuning()
	local targetPlayer, targetRoot, targetDistance = findNearestSurvivor(myRoot.Position)
	if not targetPlayer or not targetRoot then
		KillAura.LastTargetName = nil
		return
	end
	if KillAura.LastTargetName ~= targetPlayer.Name then
		KillAura.LastTargetName = targetPlayer.Name
		print(string.format("[KillAura] target %s (%.1f studs)", targetPlayer.Name, targetDistance))
	end

	local flat = Vector3.new(targetRoot.Position.X - myRoot.Position.X, 0, targetRoot.Position.Z - myRoot.Position.Z)
	local horizontal = flat.Magnitude
	local vertical = math.abs(targetRoot.Position.Y - myRoot.Position.Y)

	if now >= KillAura.NextGrabAt and horizontal <= tuning.grabRange and vertical <= 8.5 then
		local delta = targetRoot.Position + Vector3.new(0, 0.5, 0) - getMonsterViewOrigin()
		if delta.Magnitude > 0.1 then
			local ok, err = pcall(function()
				remote:FireServer("Grab", delta.Unit, targetPlayer.Name)
			end)
			if ok then
				KillAura.LastGrabAttemptAt = now
				KillAura.NextGrabAt = now + 0.45
				KillAura.Grabs += 1
				killAuraLog(string.format("grab -> %s (%.1f studs)", targetPlayer.Name, targetDistance))
			else
				warn("[KillAura] grab failed: " .. tostring(err))
			end
		end
	end

	-- If a grab attempt did not connect, lunge in to close the distance.
	if
		tuning.lungeEnabled
		and now >= KillAura.NextLungeAt
		and now - KillAura.LastGrabAttemptAt >= 0.2
		and horizontal <= tuning.lungeMax + 1
		and vertical <= 10
	then
		fireKillAuraLunge(remote, tuning, targetRoot)
	end

	if now >= KillAura.NextUniqueAt and targetDistance <= 35 then
		fireKillAuraUnique(remote)
	end
end

local function setKillAuraEnabled(enabled)
	KillAura.Enabled = enabled == true
	KillAura.Charging = false
	KillAura.HoldingName = nil
	KillAura.ChargeStartedAt = 0
	KillAura.ThrowPending = false
	KillAura.ThrowPendingAt = 0
	KillAura.ThrowPendingName = nil
	KillAura.NextGrabAt = 0
	KillAura.NextLungeAt = 0
	KillAura.NextUniqueAt = 0
	KillAura.LastTargetName = nil
	KillAura.LastGrabAttemptAt = 0
	KillAura.LastLog = 0
	if KillAura.Enabled then
		loadKillAuraConfig()
	else
		cancelKillAuraLunge()
		if lplayer:GetAttribute("ChargeAt") ~= nil then
			lplayer:SetAttribute("ChargeAt", nil)
		end
	end
end

-- ================================================================
-- SPEED
-- Toggle + slider (max 50) writing BaseSpeed on the local player's
-- character model. Uses the executor's setattribute/getattribute
-- functions when available, with the Roblox methods as fallback.
-- ================================================================
local executorSetAttribute = type(setattribute) == "function" and setattribute or nil
local executorGetAttribute = type(getattribute) == "function" and getattribute or nil

local speedSlider

local Speed = {
	Enabled = false,
	Value = 16,
	Default = nil,
	Min = 1,
	Max = 50,
	UserCustomized = false,
	UpdatingSlider = false,
	Originals = {},
	LastApplied = {},
	LastCharacter = nil,
	LastRole = nil,
	ResetPending = false,
}

local function clampSpeed(value)
	return math.clamp(tonumber(value) or Speed.Value, Speed.Min, Speed.Max)
end

local function readBaseSpeed(character)
	if not character then
		return nil
	end
	if executorGetAttribute then
		local ok, value = pcall(executorGetAttribute, character, "BaseSpeed")
		if ok then
			return tonumber(value)
		end
	end
	local ok, value = pcall(function()
		return character:GetAttribute("BaseSpeed")
	end)
	if ok then
		return tonumber(value)
	end
	return nil
end

local function writeBaseSpeed(character, value)
	if not character then
		return false
	end
	if executorSetAttribute then
		if pcall(executorSetAttribute, character, "BaseSpeed", value) then
			return true
		end
	end
	local ok = pcall(function()
		character:SetAttribute("BaseSpeed", value)
	end)
	return ok
end

local function setSpeedSliderValue(value)
	local clamped = clampSpeed(value)
	if speedSlider then
		Speed.UpdatingSlider = true
		local ok = pcall(function()
			speedSlider:Set(clamped)
		end)
		Speed.UpdatingSlider = false
		if not ok then
			Speed.Value = clamped
		end
	else
		Speed.Value = clamped
	end
end

local function applyBaseSpeed(character)
	if not character then
		return
	end
	local current = readBaseSpeed(character)
	local original = Speed.Originals[character]
	if original == nil then
		Speed.Originals[character] = current == nil and false or current
	elseif original ~= false then
		local lastApplied = Speed.LastApplied[character]
		if current ~= nil and lastApplied ~= nil and current ~= lastApplied then
			-- The game wrote its own BaseSpeed after our last write; keep it
			-- so disabling Speed restores the real default.
			Speed.Originals[character] = current
		end
	end
	if current ~= Speed.Value then
		if writeBaseSpeed(character, Speed.Value) then
			Speed.LastApplied[character] = Speed.Value
		end
	else
		Speed.LastApplied[character] = Speed.Value
	end
end

local function restoreBaseSpeed(character)
	if not character then
		return
	end
	local original = Speed.Originals[character]
	if original ~= nil and character.Parent ~= nil then
		if original == false then
			writeBaseSpeed(character, nil)
		else
			writeBaseSpeed(character, original)
		end
	end
	Speed.Originals[character] = nil
	Speed.LastApplied[character] = nil
end

local function stepSpeed()
	local character = lplayer.Character
	if not character then
		return
	end

	local role = lplayer:GetAttribute("Role")
	local characterChanged = Speed.LastCharacter ~= character
	local roleChanged = Speed.LastRole ~= role
	if characterChanged or roleChanged then
		Speed.LastCharacter = character
		Speed.LastRole = role
		-- New character or role (e.g. becoming the Bleak): follow the
		-- game's new default speed until the slider is moved again.
		Speed.UserCustomized = false
		Speed.ResetPending = true
		Speed.LastApplied[character] = nil
	end

	local current = readBaseSpeed(character)
	if current ~= nil then
		local lastApplied = Speed.LastApplied[character]
		local gameAuthored = not (Speed.Enabled and lastApplied ~= nil and current == lastApplied)
		if gameAuthored then
			Speed.Originals[character] = current
			if Speed.ResetPending or Speed.Default ~= current then
				Speed.ResetPending = false
				Speed.Default = current
				if not Speed.UserCustomized then
					setSpeedSliderValue(current)
				end
			end
		end
	end

	if Speed.Enabled then
		if Speed.Originals[character] == nil then
			Speed.Originals[character] = current == nil and false or current
		end
		if current ~= Speed.Value then
			if writeBaseSpeed(character, Speed.Value) then
				Speed.LastApplied[character] = Speed.Value
			end
		else
			Speed.LastApplied[character] = Speed.Value
		end
	end
end

local function setSpeedEnabled(enabled)
	local wasEnabled = Speed.Enabled
	Speed.Enabled = enabled == true
	if Speed.Enabled then
		if not wasEnabled then
			Speed.Originals = {}
			Speed.LastApplied = {}
		end
		-- Start from the current default if the slider was never moved.
		local current = readBaseSpeed(lplayer.Character)
		if current ~= nil then
			Speed.Default = current
			if not Speed.UserCustomized then
				setSpeedSliderValue(current)
			end
		end
		applyBaseSpeed(lplayer.Character)
	elseif wasEnabled then
		local currentCharacter = lplayer.Character
		restoreBaseSpeed(currentCharacter)
		for character in pairs(Speed.Originals) do
			if character ~= currentCharacter then
				restoreBaseSpeed(character)
			end
		end
		table.clear(Speed.Originals)
		table.clear(Speed.LastApplied)
	end
end

local ROLE_COLORS = {
	Bleak = Color3.fromRGB(255, 55, 55),
	Crew = Color3.fromRGB(255, 165, 0),
	Bot = Color3.fromRGB(255, 165, 0),
}
local SPECIAL_NAME = "ObfHub"
local WHITE = Color3.fromRGB(255, 255, 255)
local BLACK = Color3.fromRGB(0, 0, 0)
local BOUND_SIGNS = { -1, 1 }
local HEALTH_RED = Color3.fromRGB(255, 0, 0)
local HEALTH_YELLOW = Color3.fromRGB(255, 255, 0)
local HEALTH_GREEN = Color3.fromRGB(0, 200, 0)
local styleVersion = 0
local espGui
local frame = {}

local function invalidateStyle()
	styleVersion += 1
end

local function getRole(character)
	if not character then
		return nil
	end
	local monster = character:FindFirstChild("MonsterBody")
	return monster and monster:IsA("Model") and "Bleak" or "Crew"
end

local function getCharacterParts(character)
	local monster = character:FindFirstChild("MonsterBody")
	local body = monster and monster:IsA("Model") and monster or character
	-- A container holding NPCs must not be treated as a character itself.
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
		or character:FindFirstChild("Torso")
		or character:FindFirstChild("UpperTorso")
		or body.PrimaryPart
	if body ~= character then
		humanoid = humanoid or body:FindFirstChildWhichIsA("Humanoid", true)
		root = root or body:FindFirstChild("HumanoidRootPart", true) or body:FindFirstChildWhichIsA("BasePart", true)
	end
	if root and not root:IsA("BasePart") then
		root = nil
	end
	return root, humanoid, body
end

local function create(class, properties)
	local instance = Instance.new(class)
	for property, value in pairs(properties) do
		if property ~= "Parent" then
			instance[property] = value
		end
	end
	instance.Parent = properties.Parent
	return instance
end

local function getESPGui()
	if not espGui then
		espGui = create("ScreenGui", {
			Parent = CoreGui2,
			Name = "ObfHub_PlayerESP",
			ResetOnSpawn = false,
		})
	end
	return espGui
end

function PlayerESP.new(character, player)
	return setmetatable({
		character = character,
		player = player,
		visible = false,
		styleVersion = -1,
		nextFriendCheck = 0,
		nextWeaponCheck = 0,
		lastFade = 0,
	}, PlayerESP)
end

function PlayerESP:CreateElements()
	local container = create("Frame", {
		Parent = getESPGui(),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = false,
		Visible = false,
	})
	self.container = container
	local e = {}
	self.elements = e

	local function makeLabel(position, richText)
		local label = create("TextLabel", {
			Parent = container,
			Position = position,
			Size = UDim2.fromOffset(100, 20),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamMedium,
			TextSize = ESP.FontSize,
			TextStrokeTransparency = 0.5,
			TextStrokeColor3 = BLACK,
			RichText = richText,
			Visible = false,
			ZIndex = 3,
		})
		create("UIPadding", { Parent = label, PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 2) })
		return label
	end
	e.Name = makeLabel(UDim2.new(0.5, 0, 0, -9), true)
	e.Distance = makeLabel(UDim2.new(0.5, 0, 1, 7), true)
	e.Weapon = makeLabel(UDim2.new(0.5, 0, 1, 8), true)
	e.HealthText = makeLabel(UDim2.fromOffset(-20, 0), false)

	e.Box = create("Frame", {
		Parent = container,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 1,
	})
	e.BoxOutline = create("UIStroke", {
		Parent = e.Box,
		Enabled = false,
		Thickness = 1,
		Transparency = 0,
		LineJoinMode = Enum.LineJoinMode.Miter,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})

	e.BehindHealthbar = create("Frame", {
		Parent = container,
		ZIndex = 1,
		Position = UDim2.fromOffset(-7, -1),
		Size = UDim2.new(0, 4, 1, 2),
		BackgroundColor3 = BLACK,
		BorderSizePixel = 0,
		Visible = false,
	})
	create("UIStroke", {
		Parent = e.BehindHealthbar,
		Thickness = 1,
		Color = BLACK,
		LineJoinMode = Enum.LineJoinMode.Miter,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
	e.Healthbar = create("Frame", {
		Parent = container,
		ZIndex = 2,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, -6, 1, 0),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		Visible = false,
	})

	e.HealthbarGradient = create("UIGradient", {
		Parent = e.Healthbar,
		Rotation = 90,
	})

	e.Chams = create("Highlight", {
		Parent = CoreGui2,
		FillTransparency = 1,
		OutlineTransparency = 0,
		Enabled = false,
		DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
	})
end

function PlayerESP:ApplyStyle()
	local e = self.elements
	local bottomDistance = distances.Enabled and distances.Position == "Bottom"
	e.Name.Visible = names.Enabled
	local colorRole = self.role == "Bleak" and "Bleak" or (self.player and "Crew" or "Bot")
	local color = ROLE_COLORS[colorRole]
	e.Name.TextColor3 = color
	e.Distance.Visible = bottomDistance
	e.Distance.TextColor3 = distances.RGB
	e.Weapon.Visible = weapons.Enabled and self.hasTaser == true
	e.Weapon.TextColor3 = weapons.WeaponTextRGB
	e.Weapon.Position = UDim2.new(0.5, 0, 1, bottomDistance and 18 or 8)
	for _, label in ipairs({ e.Name, e.Distance, e.Weapon, e.HealthText }) do
		label.TextSize = ESP.FontSize
	end

	e.Box.Visible = boxes.Full.Enabled
	e.BoxOutline.Enabled = boxes.Full.Enabled
	e.BoxOutline.Color = WHITE

	e.Healthbar.Visible = healthbar.Enabled
	e.BehindHealthbar.Visible = healthbar.Enabled
	if not healthbar.Enabled then
		e.HealthText.Visible = false
	end

	e.Chams.Enabled = chams.Enabled
	e.Chams.FillColor = color
	e.Chams.OutlineColor = color
	e.Chams.DepthMode = chams.VisibleCheck and Enum.HighlightDepthMode.Occluded or Enum.HighlightDepthMode.AlwaysOnTop
	self.healthFactor = nil
	self.lastChamsAlpha = nil
	self.styleVersion = styleVersion
end

local function readThrows(instance)
	local count = tonumber(instance:GetAttribute("Throws"))
	if count ~= nil then
		return count
	end
	local value = instance:FindFirstChild("Throws")
	if value and (value:IsA("IntValue") or value:IsA("NumberValue") or value:IsA("StringValue")) then
		return tonumber(value.Value)
	end
	return nil
end

function PlayerESP:Check()
	local character = self.character
	if self.player == lplayer or not character:IsDescendantOf(Workspace2) or character == frame.localCharacter then
		return nil
	end
	local role = getRole(character)
	if self.role ~= role then
		self.role = role
		self.styleVersion = -1
		self.nameVersion = nil
		self.nextBoundsRefresh = 0
		self.nextRootRefresh = 0
	end
	if ESP.TeamCheck and frame.localTeam and role == frame.localTeam then
		return nil
	end

	if not self.rootpart or not self.rootpart:IsDescendantOf(character) or frame.now >= (self.nextRootRefresh or 0) then
		self.rootpart, self.humanoid, self.body = getCharacterParts(character)
		self.nextRootRefresh = frame.now + 0.2
	end
	local root, humanoid = self.rootpart, self.humanoid
	if not root or (not humanoid and role ~= "Bleak") then
		return nil
	end
	local health = humanoid and humanoid.Health
	local maxHealth = humanoid and humanoid.MaxHealth
	if role == "Crew" then
		-- Throws is absent until the first throw and can disappear on round reset.
		local throws = readThrows(character) or (self.player and readThrows(self.player)) or 0
		if health <= 0 and throws < 2 then
			return nil
		end
		health = 2 - math.clamp(throws, 0, 2)
		maxHealth = 2
	elseif health and health <= 0 then
		return nil
	end
	local distance = (root.Position - frame.cameraPosition).Magnitude / 3.5714285714
	if distance > ESP.MaxDistance then
		return nil
	end

	-- Refresh the part list periodically, but project the current part poses
	-- each frame so animations, crouching and model scaling fit the box.
	if self.boundsBody ~= self.body or frame.now >= (self.nextBoundsRefresh or 0) then
		self.boundsBody = self.body
		self.boundsParts = {}
		for _, part in ipairs(self.body:GetDescendants()) do
			if part:IsA("BasePart") then
				table.insert(self.boundsParts, part)
			end
		end
		self.nextBoundsRefresh = frame.now + 0.25
	end

	local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
	for _, part in ipairs(self.boundsParts) do
		if part.Parent and part.Transparency < 1 and part.LocalTransparencyModifier < 1 then
			local bounds, half = part.CFrame, part.Size * 0.5
			for _, x in ipairs(BOUND_SIGNS) do
				for _, y in ipairs(BOUND_SIGNS) do
					for _, z in ipairs(BOUND_SIGNS) do
						local corner = bounds:PointToWorldSpace(Vector3.new(half.X * x, half.Y * y, half.Z * z))
						local point = frame.camera:WorldToScreenPoint(corner)
						if point.Z > 0 then
							minX, minY = math.min(minX, point.X), math.min(minY, point.Y)
							maxX, maxY = math.max(maxX, point.X), math.max(maxY, point.Y)
						end
					end
				end
			end
		end
	end
	if minX == math.huge then
		return nil
	end
	local viewport = frame.camera.ViewportSize
	if maxX < 0 or maxY < 0 or minX > viewport.X or minY > viewport.Y then
		return nil
	end
	return root,
		Vector2.new(minX, minY),
		distance,
		health,
		maxHealth,
		math.max(1, math.round(maxX - minX)),
		math.max(1, math.round(maxY - minY))
end

local function escapeRichText(text)
	return (text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

function PlayerESP:UpdateName(distance)
	local nameDistance = distances.Enabled and distances.Position == "Text" and math.floor(distance) or nil
	local role = self.role == "Bleak" and "The Bleak" or "Crew"
	if not self.player then
		role = self.role == "Bleak" and "Bleak Bot" or "Crew Bot"
	end
	local characterName = self.player and self.player.Name or self.character.Name
	local label = "[" .. role .. "] " .. escapeRichText(characterName)
	if nameDistance then
		label ..= string.format(" [%d]", nameDistance)
	end
	if self.nameText ~= label then
		self.nameText = label
		self.elements.Name.Text = label
	end
end

function PlayerESP:UpdateHealth(health, maxHealth)
	local factor = maxHealth > 0 and math.clamp(health / maxHealth, 0, 1) or 0
	if self.healthFactor == factor then
		return
	end
	self.healthFactor = factor
	local e = self.elements
	e.Healthbar.Size = UDim2.new(0, 2, factor, 0)
	local color
	local gradient
	if factor <= 0.5 then
		color = HEALTH_RED:Lerp(HEALTH_YELLOW, factor * 2)
		gradient = ColorSequence.new(color, HEALTH_RED)
	else
		color = HEALTH_YELLOW:Lerp(HEALTH_GREEN, (factor - 0.5) * 2)
		gradient = ColorSequence.new({
			ColorSequenceKeypoint.new(0, color),
			ColorSequenceKeypoint.new(1 - 0.5 / factor, HEALTH_YELLOW),
			ColorSequenceKeypoint.new(1, HEALTH_RED),
		})
	end
	e.Healthbar.BackgroundColor3 = WHITE
	e.HealthbarGradient.Color = gradient
	local showText = healthbar.HealthText and health < maxHealth
	e.HealthText.Visible = showText
	if showText then
		e.HealthText.Position = UDim2.new(0, -20, 1 - factor, 0)
		e.HealthText.Text = tostring(math.floor(factor * 100))
		e.HealthText.TextColor3 = color
	end
end

function PlayerESP:UpdateFade(distance)
	local fade = ESP.FadeOut.OnDistance and ESP.MaxDistance > 0 and (1 - math.max(0.1, 1 - distance / ESP.MaxDistance))
		or 0
	if self.lastFade == fade then
		return
	end
	self.lastFade = fade
	local e = self.elements
	e.Name.TextTransparency = fade
	e.Distance.TextTransparency = fade
	e.Weapon.TextTransparency = fade
	e.HealthText.TextTransparency = fade
	e.BehindHealthbar.BackgroundTransparency = fade
	e.Healthbar.BackgroundTransparency = fade
	e.BoxOutline.Transparency = fade
end

function PlayerESP:HideAll()
	if not self.visible then
		return
	end
	self.visible = false
	self.container.Visible = false
	self.elements.Chams.Enabled = false
end

function PlayerESP:Step()
	local root, screen, distance, health, maxHealth, width, height = self:Check()
	if not root then
		self:HideAll()
		return
	end
	if not self.container then
		self:CreateElements()
	end
	if self.styleVersion ~= styleVersion then
		self:ApplyStyle()
	end
	local e = self.elements

	if not self.visible then
		self.visible = true
		self.container.Visible = true
		e.Chams.Enabled = chams.Enabled
	end

	local x, y = math.round(screen.X), math.round(screen.Y)
	if self.x ~= x or self.y ~= y then
		self.x, self.y = x, y
		self.container.Position = UDim2.fromOffset(x, y)
	end
	if self.width ~= width or self.height ~= height then
		self.width, self.height = width, height
		self.container.Size = UDim2.fromOffset(width, height)
	end

	if chams.Enabled then
		if self.highlightCharacter ~= self.character then
			self.highlightCharacter = self.character
			e.Chams.Adornee = self.character
		end
		if self.lastChamsAlpha ~= frame.chamsAlpha then
			self.lastChamsAlpha = frame.chamsAlpha
			e.Chams.FillTransparency = chams.Fill_Transparency * frame.chamsAlpha * 0.01
			e.Chams.OutlineTransparency = chams.Outline_Transparency * frame.chamsAlpha * 0.01
		end
	end
	local showHealth = healthbar.Enabled and health ~= nil
	e.Healthbar.Visible = showHealth
	e.BehindHealthbar.Visible = showHealth
	if showHealth then
		self:UpdateHealth(health, maxHealth)
	else
		e.HealthText.Visible = false
		self.healthFactor = nil
	end
	if names.Enabled then
		self:UpdateName(distance)
	end
	if distances.Enabled and distances.Position == "Bottom" then
		local rounded = math.floor(distance)
		if self.distanceText ~= rounded then
			self.distanceText = rounded
			e.Distance.Text = string.format("%d meters", rounded)
		end
	end
	if weapons.Enabled and frame.now >= self.nextWeaponCheck then
		self.nextWeaponCheck = frame.now + 0.2
		local hasTaser = self.character:FindFirstChild("HeldTaser") ~= nil
		if self.hasTaser ~= hasTaser then
			self.hasTaser = hasTaser
			e.Weapon.Text = hasTaser and "Taser" or ""
		end
		e.Weapon.Visible = hasTaser
	end
	self:UpdateFade(distance)
end

function PlayerESP:Destroy()
	if self.elements then
		self.elements.Chams:Destroy()
	end
	if self.container then
		self.container:Destroy()
	end
end

local function refreshCharacters()
	local candidates = {}
	local playersByName = {}
	for _, player in ipairs(Players2:GetPlayers()) do
		playersByName[player.Name] = player
		if player.Character and player.Character:IsDescendantOf(Workspace2) then
			candidates[player.Character] = player
		end
	end
	for _, character in ipairs(Workspace2:GetChildren()) do
		if character:IsA("Model") and candidates[character] == nil then
			local root, humanoid = getCharacterParts(character)
			if getRole(character) == "Bleak" or (root and humanoid) then
				local player = Players2:GetPlayerFromCharacter(character) or playersByName[character.Name]
				candidates[character] = player or false
			end
		end
	end
	for character, esp in pairs(TrackedPlayers) do
		if candidates[character] == nil or candidates[character] == lplayer or character == lplayer.Character then
			esp:Destroy()
			TrackedPlayers[character] = nil
		end
	end
	for character, player in pairs(candidates) do
		if character ~= lplayer.Character and player ~= lplayer then
			local esp = TrackedPlayers[character]
			if not esp then
				TrackedPlayers[character] = PlayerESP.new(character, player or nil)
			elseif esp.player ~= (player or nil) then
				esp.player = player or nil
				esp.styleVersion = -1
			end
		end
	end
end

local function setESPEnabled(enabled)
	ESP.Enabled = enabled
	if not enabled then
		for _, esp in pairs(TrackedPlayers) do
			esp:HideAll()
		end
	end
end

local TASER_COLOR = Color3.fromRGB(0, 207, 255)
local TaserPickupESP = { Enabled = true, Markers = {}, Views = {} }

local function clearTaserPickupMarkers()
	for model, marker in pairs(TaserPickupESP.Markers) do
		marker.Label:Destroy()
		marker.Chams:Destroy()
		TaserPickupESP.Markers[model] = nil
	end
	for model, highlight in pairs(TaserPickupESP.Views) do
		highlight:Destroy()
		TaserPickupESP.Views[model] = nil
	end
end

local function createTaserPickupHighlight(model)
	local highlight = Instance.new("Highlight")
	highlight.Name = "ObfHub_TaserPickupChams"
	highlight.Adornee = model
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Enabled = true
	highlight.FillColor = TASER_COLOR
	highlight.FillTransparency = 0.55
	highlight.OutlineColor = TASER_COLOR
	highlight.OutlineTransparency = 0
	highlight.Parent = Workspace2
	return highlight
end

local function createTaserPickupMarker(model, part)
	local label = Instance.new("BillboardGui")
	label.Name = "ObfHub_TaserPickupLabel"
	label.Adornee = part
	-- Align the 20 px text at the top to raise it 6 px at any distance.
	label.Size = UDim2.fromOffset(100, 32)
	label.StudsOffsetWorldSpace = Vector3.new(0, model:GetExtentsSize().Y * 0.5 + 0.5, 0)
	label.MaxDistance = ESP.MaxDistance * 3.5714285714
	label.AlwaysOnTop = true
	label.Parent = getESPGui()

	local text = Instance.new("TextLabel")
	text.Name = "Text"
	text.BackgroundTransparency = 1
	text.Size = UDim2.new(1, 0, 0, 20)
	text.Font = Enum.Font.GothamMedium
	text.Text = "Taser"
	text.TextColor3 = TASER_COLOR
	text.TextSize = ESP.FontSize
	text.TextStrokeColor3 = BLACK
	text.TextStrokeTransparency = 0.5
	text.Parent = label

	return { Label = label, Text = text, Chams = createTaserPickupHighlight(model) }
end

local function stepTaserPickupESP(camera)
	if not TaserPickupESP.Enabled or not camera then
		clearTaserPickupMarkers()
		return
	end
	-- The rendered pickup mesh lives under the camera, separate from its world marker.
	local taserFx = camera:FindFirstChild("TaserFx")
	local currentViews = {}
	if taserFx then
		for _, model in ipairs(taserFx:GetChildren()) do
			if model:IsA("Model") and model.Name == "TaserPickupView" then
				local distance = (model:GetPivot().Position - camera.CFrame.Position).Magnitude / 3.5714285714
				if distance <= ESP.MaxDistance then
					currentViews[model] = true
					local highlight = TaserPickupESP.Views[model]
					if not highlight or not highlight.Parent then
						if highlight then
							highlight:Destroy()
						end
						TaserPickupESP.Views[model] = createTaserPickupHighlight(model)
					end
				end
			end
		end
	end
	for model, highlight in pairs(TaserPickupESP.Views) do
		if not currentViews[model] then
			highlight:Destroy()
			TaserPickupESP.Views[model] = nil
		end
	end
	local map = Workspace2:FindFirstChild("Map")
	local pickups = map and map:FindFirstChild("Pickups")
	local current = {}
	if pickups then
		for _, model in ipairs(pickups:GetChildren()) do
			if not model:IsA("Model") or model.Name ~= "Taser" then
				continue
			end
			local part = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
			if not part then
				continue
			end
			local distance = (part.Position - camera.CFrame.Position).Magnitude / 3.5714285714
			if distance > ESP.MaxDistance then
				continue
			end
			current[model] = true
			local marker = TaserPickupESP.Markers[model]
			if not marker or not marker.Label.Parent or not marker.Chams.Parent then
				if marker then
					marker.Label:Destroy()
					marker.Chams:Destroy()
				end
				marker = createTaserPickupMarker(model, part)
				TaserPickupESP.Markers[model] = marker
			end
			marker.Label.Adornee = part
			marker.Label.MaxDistance = ESP.MaxDistance * 3.5714285714
			marker.Text.TextSize = ESP.FontSize
			local meters = distances.Enabled and math.floor(distance) or nil
			if marker.Meters ~= meters then
				marker.Meters = meters
				marker.Text.Text = meters and string.format("Taser [%d]", meters) or "Taser"
			end
			marker.Chams.Enabled = true
			marker.Chams.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			marker.Chams.FillTransparency = 0.55
			marker.Chams.OutlineTransparency = 0
		end
	end
	for model, marker in pairs(TaserPickupESP.Markers) do
		if not current[model] then
			marker.Label:Destroy()
			marker.Chams:Destroy()
			TaserPickupESP.Markers[model] = nil
		end
	end
end

local nextCharacterRefresh = 0

Library:Connection(RunService2.RenderStepped, function()
	local camera = Workspace2.CurrentCamera
	stepAutoTaser(camera)
	stepKillAura()
	stepSpeed()
	if not camera then
		for _, esp in pairs(TrackedPlayers) do
			esp:HideAll()
		end
		stepTaserPickupESP(nil)
		return
	end
	stepTaserPickupESP(camera)
	if not ESP.Enabled or not ESP.AutoStep then
		return
	end
	frame.now = tick()
	frame.camera = camera
	frame.cameraPosition = camera.CFrame.Position
	frame.localCharacter = lplayer.Character or Workspace2:FindFirstChild(lplayer.Name)
	frame.localTeam = getRole(frame.localCharacter)
	if frame.now >= nextCharacterRefresh then
		nextCharacterRefresh = frame.now + 0.25
		refreshCharacters()
	end
	frame.chamsAlpha = chams.Thermal and math.max(0, math.atan(math.sin(frame.now * 2)) * 2 / math.pi) or 1
	for _, esp in pairs(TrackedPlayers) do
		esp:Step()
	end
end)

local unloadLibrary = Library.Unload
function Library:Unload()
	setKillAuraEnabled(false)
	setSpeedEnabled(false)
	for _, esp in pairs(TrackedPlayers) do
		esp:Destroy()
	end
	table.clear(TrackedPlayers)
	clearTaserPickupMarkers()
	if espGui then
		espGui:Destroy()
		espGui = nil
	end
	return unloadLibrary(self)
end

-- ================================================================
-- UI  (Visuals tab only)
-- ================================================================
local Window = Library:Window({ Prefix = "Obf", Suffix = "Hub" })

local Tabs = {
	Visuals = Window:Tab({ Name = "Visuals", Icon = "cog" }),
	Taser = Window:Tab({ Name = "Taser", Icon = "zap" }),
	KillAura = Window:Tab({ Name = "KillAura", Icon = "skull" }),
	Player = Window:Tab({ Name = "Player", Icon = "footprints" }),
}

local taserSection = Tabs.Taser:Section({ Name = "Auto Taser", Side = "Left" })
taserSection:Toggle({
	Name = "AutoTaser",
	Flag = "AutoTaser",
	Default = false,
	Callback = function(enabled)
		AutoTaser.Enabled = enabled == true
		AutoTaser.LastAttempt = 0
		AutoTaser.LastShot = 0
		Library.Notifications:Create({
			Name = AutoTaser.Enabled and "AutoTaser enabled" or "AutoTaser disabled",
			LifeTime = 2,
		})
	end,
})

local killAuraSection = Tabs.KillAura:Section({ Name = "KillAura", Side = "Left" })
killAuraSection:Toggle({
	Name = "KillAura",
	Flag = "KillAura",
	Default = false,
	Callback = function(enabled)
		setKillAuraEnabled(enabled)
		Library.Notifications:Create({
			Name = KillAura.Enabled and "KillAura enabled" or "KillAura disabled",
			LifeTime = 2,
		})
	end,
})

local speedSection = Tabs.Player:Section({ Name = "Movement", Side = "Left" })
local initialSpeed = readBaseSpeed(lplayer.Character)
if initialSpeed ~= nil then
	Speed.Default = initialSpeed
	Speed.Value = clampSpeed(initialSpeed)
end
speedSection:Toggle({
	Name = "Speed",
	Flag = "Speed",
	Default = false,
	Callback = function(enabled)
		setSpeedEnabled(enabled)
		if speedSlider then
			speedSlider.Items.Slider.Visible = Speed.Enabled
		end
		Library.Notifications:Create({
			Name = Speed.Enabled and "Speed enabled" or "Speed disabled",
			LifeTime = 2,
		})
	end,
})
Speed.UpdatingSlider = true
speedSlider = speedSection:Slider({
	Name = "Speed Value",
	Flag = "SpeedValue",
	Min = Speed.Min,
	Max = Speed.Max,
	Default = Speed.Value,
	Decimal = 1,
	Callback = function(value)
		Speed.Value = clampSpeed(value)
		if not Speed.UpdatingSlider then
			Speed.UserCustomized = true
			if Speed.Enabled then
				applyBaseSpeed(lplayer.Character)
			end
		end
	end,
})
Speed.UpdatingSlider = false
speedSlider.Items.Slider.Visible = false

local Section = Tabs.Visuals:Section({ Name = "Players", Side = "Left" })
local Preview = Tabs.Visuals:Section({ Name = "ESP Preview", Side = "Right" })

-- Toggles & sliders
Section:Toggle({ Name = "Enable ESP", Default = false, Callback = setESPEnabled })
Section:Slider({
	Name = "Max Distance",
	Flag = "ESP_MaxDist",
	Min = 0,
	Max = 800,
	Default = 200,
	Decimal = 1,
	Callback = function(v)
		ESP.MaxDistance = v
	end,
})
Section:Toggle({
	Name = "Team Check",
	Default = false,
	callback = function(v)
		ESP.TeamCheck = v
	end,
})

Section:Toggle({
	Name = "Full Boxes",
	Flag = "FullBoxes",
	Default = true,
	Callback = function(v)
		boxes.Full.Enabled = v
		invalidateStyle()
	end,
})

Section:Toggle({
	Name = "Show Names",
	Default = true,
	callback = function(v)
		ESP.Drawing.Names.Enabled = v
		invalidateStyle()
	end,
})

local weapT = Section:Toggle({
	Name = "Show Taser",
	Flag = "Show Weapons",
	Default = true,
	callback = function(v)
		ESP.Drawing.Weapons.Enabled = v
		invalidateStyle()
	end,
})
weapT:Colorpicker({
	Name = "Taser Color",
	Flag = "WeapC",
	Color = ESP.Drawing.Weapons.WeaponTextRGB,
	Callback = function(c)
		ESP.Drawing.Weapons.WeaponTextRGB = c
		invalidateStyle()
	end,
})

Section:Toggle({
	Name = "Distance",
	Default = true,
	callback = function(v)
		ESP.Drawing.Distances.Enabled = v
		invalidateStyle()
	end,
})

Section:Toggle({
	Name = "Healthbar",
	Default = true,
	callback = function(v)
		ESP.Drawing.Healthbar.Enabled = v
		invalidateStyle()
	end,
})
Section:Toggle({
	Name = "Healthbar Text",
	Default = true,
	callback = function(v)
		ESP.Drawing.Healthbar.HealthText = v
		invalidateStyle()
	end,
})
Section:Toggle({
	Name = "Chams",
	Default = true,
	callback = function(v)
		ESP.Drawing.Chams.Enabled = v
		invalidateStyle()
	end,
})
Section:Toggle({
	Name = "Thermal Effect",
	Default = true,
	callback = function(v)
		ESP.Drawing.Chams.Thermal = v
		invalidateStyle()
	end,
})
Section:Toggle({
	Name = "Visible Check",
	Default = false,
	callback = function(v)
		ESP.Drawing.Chams.VisibleCheck = v
		invalidateStyle()
	end,
})

local pickupSection = Tabs.Visuals:Section({ Name = "Pickups", Side = "Left" })
pickupSection:Toggle({
	Name = "Taser Pickups",
	Flag = "ShowTaserPickups",
	Default = TaserPickupESP.Enabled,
	Callback = function(enabled)
		TaserPickupESP.Enabled = enabled
		if not enabled then
			clearTaserPickupMarkers()
		end
	end,
})

local roleSection = Tabs.Visuals:Section({ Name = "Character Colors", Side = "Right" })
for _, role in ipairs({ "Bleak", "Crew", "Bot" }) do
	roleSection:Label({ Name = role == "Bleak" and "The Bleak" or role }):Colorpicker({
		Flag = "RoleColor_" .. role,
		Color = ROLE_COLORS[role],
		Callback = function(color)
			ROLE_COLORS[role] = color
			invalidateStyle()
		end,
	})
end

-- ESP preview widget (right side)
Library:ESPPreview(Preview, ESP)

-- Config saving
Library:Configs(Window)
Library.Notifications:Create({ Name = "ESP loaded!", LifeTime = 3 })
