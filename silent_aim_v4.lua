--[[
	Silent Aim for WeaponFire — v4 experimental (shot-record/claim ordering)

	Menu module for GameTest.lua. Targets Head and keeps its foreground
	path guard, but allows short-flight redirects. A redirected WeaponHit is
	queued until the matching ViewStream shot record (matched by seed and time)
	has been sent, then released after a short margin. Ordinary shots and
	training without ViewStream retain their normal hit-claim behavior.

	This is an untested ordering experiment, NOT an undetected/bypass guarantee:
	ViewStream is unreliable, different remotes may arrive out of order, the
	server may reject late claims, and camera geometry may still be inconsistent.
	If a matching record is not seen, the queued claim is dropped after 0.8 s.

	No hookfunction or globals; shared-module table patches plus one __namecall
	hook. The UI toggle disables redirects and future ViewStream holds, but
	cannot remove installed hooks; rejoin before switching to another version.

	Revision 10 permits tagged Glass in clear-path preflight, matching the
	client bullet simulation's glass-hit-then-continue behavior.
	Revision 9 tries small interior points of an exposed Head if its center
	is obstructed; no path checks are bypassed.
	Revision 8 keeps Head at 50m or closer and offers Random/Closest
	visible body-part targeting beyond 50m.
	Revision 7 picks the visible aim part nearest the crosshair center;
	distance only breaks equal-angle ties. The menu uses this selector
	to tint the selected target's existing ESP.
	Revision 4 adds an opt-in practice test when no ViewStream packets exist.
	Do not use that test setting in a real match; it bypasses view verification.
	Revision 3 models close-range camera/muzzle parallax with separate
	camera and muzzle directions instead of rejecting it outright.
	Accepted close shots can still have late claims; this does not establish
	server acceptance or ban safety.
]]

if type(hookmetamethod) ~= "function" then
	error("hookmetamethod unavailable")
end

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Workspace = workspace
local LocalPlayer = Players.LocalPlayer

local Config = {
	-- Normal target aiming. The completed miss probe used TestMiss=true below.
	Enabled = false, -- only enabled by the Combat tab

	-- Target selection (cone around the real crosshair, full angle in degrees)
	FOV = 20,                -- target must be within FOV/2 of the crosshair
	AimPart = "Head", -- favor headshots; spread and intervening parts can still change the hit zone
	HitPartMode = "Head", -- Head, Random or Closest; the latter two only apply beyond 50m
	HitPartThresholdStuds = 50 * 3.5714285714, -- match the ESP's studs-to-metres conversion
	Lead = true,             -- lead moving targets by flight time
	MaxDistance = 2500,

	TargetPlayers = true,
	TargetBots = true,
	TeamCheck = false,

	-- What the server sees
	RewriteLook = true,      -- WeaponFire.look follows the reconstructed camera aim ray
	HoldoverConsistent = true, -- require fresh zeroing for the muzzle direction
	RewriteViewStream = true,-- hold/rewrite outgoing ViewStream buffers (camera samples)
	HoldDelay = 0.22,        -- seconds to hold ViewStream buffers (must be > ViewBackWindow)
	ViewBackWindow = 0.16,   -- seconds before the shot whose samples ramp into holdover
	ViewFwdWindow = 0.20,    -- seconds after the shot whose samples ramp back to real camera
	RequireViewStream = true, -- do not redirect without recent camera samples
	PracticeNoViewTest = false, -- explicit opt-in only when no ViewStream packet has ever been produced
	ViewStaleAfter = 0.65,   -- seconds since the last captured ViewStream packet
	RequireClaimOrder = false, -- v4 queues redirected hit claims instead of skipping nearby targets
	MinClaimMargin = 0.20,   -- allow up to one batch interval beyond HoldDelay
	RequireClearPath = true, -- block foreground solids; tagged Glass is handled as pass-through
	QueueRedirectedClaims = true,
	ClaimAfterViewDelay = 0.04, -- pause after sending the shot-bearing view packet
	ClaimWaitMax = 0.80, -- discard an orphaned claim rather than send it without a shot record
	CameraParallaxSwitchDegrees = 1, -- use camera ray look when muzzle/camera geometry diverges
	MaxBurstDifferenceDegrees = 1, -- do not give shared camera samples divergent directions

	-- Probe mode: aim this many studs above the lead point so the redirected ray misses
	-- and no WeaponHit claim is sent (isolates WeaponFire/ViewStream checks).
	TestMiss = false,
	MissUp = 24,

	-- Fallbacks only if Ballistics taps never see the real speed/drag
	DefaultSpeed = 900,
	DefaultDrag = 0.5,

	VerboseShots = 5,        -- full [dbg redirect] lines for the first N shots...
	VerboseEvery = 50,       -- ...and every Nth shot after that (0 = never)
	VerboseView = 10,        -- [dbg view-send] lines for the first N released buffers
	Debug = true,            -- set false for silent UD use
}

local State = {
	HookHits = 0,
	Redirects = 0,
	HitSends = 0,
	ViewHeld = 0,
	ViewSent = 0,
	ViewRewrites = 0,
	LastViewAt = 0,
	LastViewSentAt = 0,
	ViewInvalid = 0,
	ViewProduced = 0,
	ViewShotProduced = 0,
	ViewShotSent = 0,
	HitQueued = 0,
	HitReleased = 0,
	HitDropped = 0,
	HitQueue = {},
	RedirectById = {},
	LastViewPending = nil,
	LastSkipReason = nil,
	LastSpeed = nil,
	LastDrag = nil,
	LastParamsAt = 0,
	LastZeroX = nil,
	LastZeroAngle = nil,
	LastZeroAt = 0,
	Weapons = {},            -- [uid] = { speed, drag } (fallback cache)
	Pending = {},            -- redirects awaiting pelletDirs / ViewStream.dirAngles (same stack)
	ViewShots = {},          -- redirects for the outgoing ViewStream sample rewrite
	Held = {},               -- FIFO of { remote, pristine, at } held ViewStream buffers
	Releasing = false,
}

local DEBUG = Config.Debug

-- ── Raw helpers (safe inside the __namecall hook) ───────────────────────

local function dot(a, b)
	return a.X * b.X + a.Y * b.Y + a.Z * b.Z
end

local function unit(v)
	local m = v.Magnitude
	if m < 1e-6 then
		return v
	end
	return v / m
end

local function angleDegrees(a, b)
	local am, bm = a.Magnitude, b.Magnitude
	if am < 1e-6 or bm < 1e-6 then
		return math.huge
	end
	return math.deg(math.acos(math.clamp(dot(a, b) / (am * bm), -1, 1)))
end

local function fmtVec(v)
	return string.format("(%.3f, %.3f, %.3f)", v.X, v.Y, v.Z)
end

local function fmtVal(v, depth)
	depth = depth or 0
	local t = typeof(v)
	if t == "Vector3" then
		return string.format("V3(%.2f, %.2f, %.2f)", v.X, v.Y, v.Z)
	elseif t == "number" then
		return string.format("%.4f", v)
	elseif t == "string" then
		return string.format("%q", v)
	elseif t == "boolean" then
		return tostring(v)
	elseif t == "table" and depth < 2 then
		local parts = {}
		local n = 0
		for k, val in pairs(v) do
			n = n + 1
			if n > 8 then
				parts[#parts + 1] = "..."
				break
			end
			parts[#parts + 1] = tostring(k) .. "=" .. fmtVal(val, depth + 1)
		end
		return "{" .. table.concat(parts, ", ") .. "}"
	end
	if t == "Instance" then
		return v.Name
	end
	return tostring(v)
end

local function protect(fn)
	if type(newcclosure) == "function" then
		local ok, wrapped = pcall(newcclosure, fn)
		if ok and type(wrapped) == "function" then
			return wrapped
		end
	end
	return fn
end

local function dbg(tag, msg)
	if not DEBUG then
		return
	end
	print(string.format("[dbg %s] %s", tag, msg))
end

-- ── Module access: Ballistics + ViewStream (same require cache as game) ─

local RS = ReplicatedStorage.RELOCATED_MODULES

local Ballistics = nil
do
	local ok, mod = pcall(require, RS.Systems.Gameplay.WeaponSystem.SystemPackage.Ballistics)
	if ok and type(mod) == "table" then
		Ballistics = mod
	end
end

local ViewStream = nil
do
	local ok, mod = pcall(require, RS.Systems.Tooling.ViewStreamSystem.SystemPackage.ViewStream)
	if ok and type(mod) == "table" then
		ViewStream = mod
	end
end

-- Reuse an already installed menu controller; refuse to stack another version.
local existing = Ballistics and rawget(Ballistics, "_SILENT_AIM_V4")
	or ViewStream and rawget(ViewStream, "_SILENT_AIM_V4")
if type(existing) == "table" and type(existing.SetEnabled) == "function" then
	return existing
end
if existing ~= nil then
	error("silent aim v4 is still initializing; do not load it twice")
end
if (Ballistics and rawget(Ballistics, "_SILENT_AIM_V3") ~= nil) or (ViewStream and rawget(ViewStream, "_SILENT_AIM_V3") ~= nil) then
	error("another silent aim version is installed in this session; rejoin before loading the menu version")
end

local raw = {}
local wrapped = {}

local G = 196.2
if Ballistics then
	if type(Ballistics.G) == "number" then
		G = Ballistics.G
	end
	local names = { "zeroAngle", "dropAngle", "elevate", "aimDir", "intercept", "castArc", "cone", "pelletDirs", "timeFor" }
	for i = 1, #names do
		local n = names[i]
		if type(Ballistics[n]) == "function" then
			raw[n] = Ballistics[n]
		end
	end
end

if ViewStream and type(ViewStream.dirAngles) == "function" then
	raw.dirAngles = ViewStream.dirAngles
end
if ViewStream and type(ViewStream.addShot) == "function" then
	raw.addShot = ViewStream.addShot
end
if ViewStream and type(ViewStream.take) == "function" then
	raw.take = ViewStream.take
end

-- ── Pending redirect lookup ─────────────────────────────────────────────

local function findPendingDir(dir)
	local t = os.clock()
	for i = #State.Pending, 1, -1 do
		local p = State.Pending[i]
		if t - p.at > 1.0 then
			table.remove(State.Pending, i)
		elseif p.oldDir == dir then
			return p
		end
	end
	return nil
end

-- ── Ballistics taps: capture speed / drag / zeroing, redirect pellets ───

local function captureParams(speed, drag)
	if type(speed) == "number" then
		State.LastSpeed = speed
	end
	if type(drag) == "number" then
		State.LastDrag = drag
	end
	State.LastParamsAt = os.clock()
end

if raw.zeroAngle then
	wrapped.zeroAngle = protect(function(speed, drag, x)
		captureParams(speed, drag)
		local ang = raw.zeroAngle(speed, drag, x)
		if type(x) == "number" and type(ang) == "number" then
			State.LastZeroX = x
			State.LastZeroAngle = ang
			State.LastZeroAt = os.clock()
		end
		return ang
	end)
end
if raw.dropAngle then
	wrapped.dropAngle = protect(function(speed, drag, a3, a4)
		captureParams(speed, drag)
		return raw.dropAngle(speed, drag, a3, a4)
	end)
end
if raw.aimDir then
	wrapped.aimDir = protect(function(origin, targetPos, speed, drag)
		captureParams(speed, drag)
		return raw.aimDir(origin, targetPos, speed, drag)
	end)
end
if raw.intercept then
	wrapped.intercept = protect(function(origin, targetPos, targetVel, speed, drag)
		captureParams(speed, drag)
		return raw.intercept(origin, targetPos, targetVel, speed, drag)
	end)
end
if raw.castArc then
	wrapped.castArc = protect(function(origin, dir, speed, drag, a5, a6, limit, params, callback)
		captureParams(speed, drag)
		return raw.castArc(origin, dir, speed, drag, a5, a6, limit, params, callback)
	end)
end

-- The actual redirect for the client-side local bullet simulation.
if raw.pelletDirs then
	wrapped.pelletDirs = protect(function(dir, seed, count, h, v)
		local p = findPendingDir(dir)
		if p then
			return raw.pelletDirs(p.newDir, seed, count, h, v)
		end
		return raw.pelletDirs(dir, seed, count, h, v)
	end)
end

-- ViewStream shot record (onFired -> dirAngles(a2.dir)) must record the redirected dir.
if raw.dirAngles then
	wrapped.dirAngles = protect(function(dir)
		local p = findPendingDir(dir)
		if p then
			State.LastViewPending = p
			return raw.dirAngles(p.newDir)
		end
		State.LastViewPending = nil
		return raw.dirAngles(dir)
	end)
end

-- The ViewStream shot timestamp is captured after WeaponFire.t. Use the time
-- actually encoded by addShot, rather than assuming the two clocks coincide.
if raw.addShot then
	wrapped.addShot = protect(function(batch, shot)
		local result = raw.addShot(batch, shot)
		local p = State.LastViewPending
		State.LastViewPending = nil
		if result and p and p.viewShot and type(shot.t) == "number"
			and os.clock() - p.at < 0.5 then
			p.viewShot.T = shot.t
			p.viewShot.seed = tonumber(shot.seed)
			State.ViewShotProduced = State.ViewShotProduced + 1
			if DEBUG and State.ViewShotProduced <= Config.VerboseView then
				dbg("view-shot", string.format("#%d shotId=%s dt=%.4fs",
					State.ViewShotProduced, tostring(p.shotId), shot.t - p.T))
			end
		end
		return result
	end)
end

-- Separates "the game built a ViewStream packet" from "the remote hook held
-- and released it". If the former is zero, the source itself is inactive.
if raw.take then
	wrapped.take = protect(function(batch, seq)
		local result = raw.take(batch, seq)
		State.ViewProduced = State.ViewProduced + 1
		if DEBUG and Config.Enabled and State.ViewProduced <= Config.VerboseView then
			dbg("view-produced", string.format("#%d seq=%s ns=%d nh=%d",
				State.ViewProduced, tostring(seq),
				buffer.readu8(result, 10), buffer.readu8(result, 11)))
		end
		return result
	end)
end

local function installPatches()
	if Ballistics then
		for name, fn in pairs(wrapped) do
			if name ~= "dirAngles" and name ~= "addShot" and name ~= "take" and raw[name] then
				rawset(Ballistics, name, fn)
			end
		end
		rawset(Ballistics, "_SILENT_AIM_V4", true)
	end
	if ViewStream then
		if raw.dirAngles then
			rawset(ViewStream, "dirAngles", wrapped.dirAngles)
		end
		if raw.addShot then
			rawset(ViewStream, "addShot", wrapped.addShot)
		end
		if raw.take then
			rawset(ViewStream, "take", wrapped.take)
		end
		rawset(ViewStream, "_SILENT_AIM_V4", true)
	end
end

installPatches()

-- ── Ballistics math helpers ─────────────────────────────────────────────

local function flightTime(speed, drag, distance)
	if raw.timeFor then
		local ok, t = pcall(raw.timeFor, speed, drag, distance)
		if ok and t then
			return t
		end
	end
	local spd = math.max(speed or 1, 1e-3)
	local drg = drag or 0
	if drg < 0.0001 then
		return distance / spd
	end
	local v = 1 - drg * distance / spd
	if v <= 1e-6 then
		return nil
	end
	return -math.log(v) / drg
end

local function ballisticDir(origin, targetPos, speed, drag)
	if raw.aimDir then
		local ok, dir = pcall(raw.aimDir, origin, targetPos, speed, drag)
		if ok and typeof(dir) == "Vector3" then
			return dir
		end
	end
	local v2 = targetPos
	for _ = 1, 3 do
		local d = (v2 - origin).Magnitude
		local t = flightTime(speed, drag, d) or (d / math.max(speed or 1, 1e-3))
		v2 = targetPos + Vector3.new(0, 0.5 * G * t * t, 0)
	end
	return unit(v2 - origin)
end

-- Rodrigues rotation of v about unit axis a by ang (radians).
local function rotateVec(v, ax, ay, az, ang)
	local c = math.cos(ang)
	local s = math.sin(ang)
	local cx = ay * v.Z - az * v.Y
	local cy = az * v.X - ax * v.Z
	local cz = ax * v.Y - ay * v.X
	local k = (ax * v.X + ay * v.Y + az * v.Z) * (1 - c)
	return Vector3.new(
		v.X * c + cx * s + ax * k,
		v.Y * c + cy * s + ay * k,
		v.Z * c + cz * s + az * k
	)
end

-- Inverse of Ballistics.elevate: returns r (unit) with elevate(r, angle) == dir.
-- elevate(d, a) = rotate d by +a about unit(d x up) = unit(-d.Z, 0, d.X); the horizontal
-- azimuth is preserved by that rotation, so the same axis works from dir backwards.
local function inverseElevate(dir, angle)
	if type(angle) ~= "number" or math.abs(angle) < 1e-7 then
		return dir
	end
	local ax = -dir.Z
	local az = dir.X
	local m = math.sqrt(ax * ax + az * az)
	if m < 1e-4 then
		return dir
	end
	local r = rotateVec(dir, ax / m, 0, az / m, -angle)
	local rm = r.Magnitude
	if rm < 1e-6 then
		return dir
	end
	return r / rm
end

-- ── Target helpers (dot-called methods only: runs inside the hook) ──────

local function getCamera()
	local cam = Workspace.CurrentCamera
	if not cam then
		return nil, nil
	end
	local cf = cam.CFrame
	return cf.Position, cf.LookVector
end

local function getAimPart(model)
	local hum = model.FindFirstChildOfClass(model, "Humanoid")
	if not hum or hum.Health <= 0 then
		return nil
	end
	return model.FindFirstChild(model, Config.AimPart)
		or model.FindFirstChild(model, "Head")
		or model.FindFirstChild(model, "HumanoidRootPart")
end

local function getPlayerFromModel(model)
	local ok, plr = pcall(Players.GetPlayerFromCharacter, Players, model)
	if ok then
		return plr
	end
	return nil
end

-- Match the ESP's TeamId rule: only positive numeric IDs count as teams.
local function getTeamId(character)
	if not character then return nil end
	local teamId = character:GetAttribute("TeamId")
	if type(teamId) == "string" then teamId = tonumber(teamId) end
	if type(teamId) == "number" and teamId > 0 then return teamId end
	return nil
end

-- Check the actual aim-part ray before ranking candidates. This also guards
-- the final muzzle and camera rays after prediction in computeRedirect.
local pathParams = RaycastParams.new()
pathParams.FilterType = Enum.RaycastFilterType.Exclude
pathParams.IgnoreWater = false

local function pathBlocked(origin, aimPoint, target)
	local ownCharacter = LocalPlayer.Character
	local ignored = ownCharacter and { ownCharacter } or {}
	local delta = aimPoint - origin
	-- The game's stepSegment sends a glass claim then resumes the same shot.
	-- Recast along the same ray, excluding only glass pieces already seen.
	for _ = 1, 8 do
		pathParams.FilterDescendantsInstances = ignored
		local ok, result = pcall(Workspace.Raycast, Workspace, origin, delta, pathParams)
		if not ok then
			return true, "path raycast failed"
		end
		if not result then
			return false
		end
		local hit = result.Instance
		if hit.IsDescendantOf(hit, target) then
			return false
		end
		if CollectionService.HasTag(CollectionService, hit, "Glass") then
			ignored[#ignored + 1] = hit
		else
			return true, "foreground obstacle: " .. hit.Name
		end
	end
	return true, "too many glass layers"
end

-- Preserve center-head aiming when clear. If the center is behind a thin
-- obstruction, try points well inside the hitbox instead of shooting through it.
local headOffsets = {
	Vector3.new(0, 0, 0),
	Vector3.new(-0.24, 0, 0), Vector3.new(0.24, 0, 0),
	Vector3.new(0, -0.2, 0), Vector3.new(0, 0.2, 0),
	Vector3.new(-0.24, -0.2, 0), Vector3.new(0.24, -0.2, 0),
	Vector3.new(-0.24, 0.2, 0), Vector3.new(0.24, 0.2, 0),
}

local function visibleHeadPoint(head, target, camPos, look, muzzleOrigin, viewOrigin)
	local cf, size = head.CFrame, head.Size
	local minDot = math.cos(math.rad(Config.FOV * 0.5))
	local bestPoint, bestDot, bestDist = nil, nil, nil
	for i, offset in ipairs(headOffsets) do
		local point = i == 1 and head.Position
			or cf.PointToWorldSpace(cf, Vector3.new(offset.X * size.X, offset.Y * size.Y, 0))
		local delta = point - camPos
		local dist = delta.Magnitude
		if dist > 1 and dist <= Config.MaxDistance then
			local alignment = dot(delta, look) / dist
			if alignment >= minDot
				and not pathBlocked(camPos, point, target)
				and (not muzzleOrigin or not pathBlocked(muzzleOrigin, point, target))
				and (not viewOrigin or not pathBlocked(viewOrigin, point, target)) then
				if i == 1 then
					return point, dist, alignment
				end
				if not bestDot or alignment > bestDot then
					bestPoint, bestDot, bestDist = point, alignment, dist
				end
			end
		end
	end
	return bestPoint, bestDist, bestDot
end

-- Use the game's actual damageable body-part names, not accessories or root parts.
local bodyPartNames = { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }

local function chooseHitPart(target, head, camPos, camLook, muzzleOrigin)
	if Config.HitPartMode == "Head"
		or (head.Position - camPos).Magnitude <= Config.HitPartThresholdStuds then
		return head
	end

	local visible = {}
	local best, bestDot, bestDist = nil, nil, nil
	local minDot = math.cos(math.rad(Config.FOV * 0.5))
	for _, name in ipairs(bodyPartNames) do
		local part = target.FindFirstChild(target, name)
		if part and part.IsA(part, "BasePart") then
			local delta = part.Position - camPos
			local dist = delta.Magnitude
			if dist > 1 then
				local alignment = dot(delta, camLook) / dist
				if alignment >= minDot
					and not pathBlocked(camPos, part.Position, target)
					and not pathBlocked(muzzleOrigin, part.Position, target) then
					visible[#visible + 1] = part
					if not bestDot or alignment > bestDot
						or (alignment == bestDot and dist < bestDist) then
						best, bestDot, bestDist = part, alignment, dist
					end
				end
			end
		end
	end
	if #visible == 0 then
		return head
	end
	if Config.HitPartMode == "Random" then
		return visible[math.random(1, #visible)]
	end
	return best
end

local function findTarget(camPos, look, muzzleOrigin, viewOrigin)
	local live = Workspace.FindFirstChild(Workspace, "Live")
	if not live then
		return nil
	end
	local myChar = LocalPlayer.Character
	local teamChar = myChar
	if teamChar == nil or teamChar.Parent ~= live then
		teamChar = live:FindFirstChild(LocalPlayer.Name) or teamChar
	end
	local localTeam = Config.TeamCheck and getTeamId(teamChar) or nil
	local best, bestDot, bestDistance, bestAngle, bestPoint = nil, nil, nil, nil, nil
	local children = live.GetDescendants(live)
	for i = 1, #children do
		local model = children[i]
		if model.ClassName == "Model" and model ~= myChar and model.Name ~= LocalPlayer.Name then
			local mine = myChar ~= nil and model.IsDescendantOf(model, myChar) or false
			if not mine then
				local owner = getPlayerFromModel(model)
				local allowed = (owner ~= nil and Config.TargetPlayers) or (owner == nil and Config.TargetBots)
				if allowed and (not localTeam or getTeamId(model) ~= localTeam) then
					local part = getAimPart(model)
					if part and part.Name == "Head" and part.IsA(part, "BasePart") then
						local point, dist, d = visibleHeadPoint(part, model, camPos, look, muzzleOrigin, viewOrigin)
						if point and (not bestDot or d > bestDot
							or (d == bestDot and dist < bestDistance)) then
							best = model
							bestDot, bestDistance = d, dist
							bestAngle = math.deg(math.acos(math.clamp(d, -1, 1)))
							bestPoint = point
						end
					end
				end
			end
		end
	end
	return best, bestDistance, bestAngle, bestPoint
end

-- Conservative preflight: the game's local bullet simulation sends claims for
-- glass it crosses, even when the target is far away. A target-distance flight
-- estimate cannot protect against an immediate foreground-glass claim.
-- ── Redirect computation (no side effects; returns info table or nil) ──

local function computeRedirect(payload, camPos, camLook)
	local viewOrigin = typeof(payload.from) == "Vector3" and payload.from or nil
	local target, _, _, headPoint = findTarget(camPos, camLook, payload.origin, viewOrigin)
	if not target then
		return nil, "no target"
	end
	local head = target.FindFirstChild(target, "Head")
	if not head or not head.IsA(head, "BasePart") then
		return nil, "no head"
	end

	local origin = payload.origin
	local part = chooseHitPart(target, head, camPos, camLook, origin)
	local speed, drag = State.LastSpeed, State.LastDrag
	local freshParams = (os.clock() - State.LastParamsAt) < 0.1
	if type(speed) ~= "number" then
		local uid = payload.uid
		local ent = type(uid) == "string" and State.Weapons[uid] or nil
		speed = ent and ent.speed or Config.DefaultSpeed
		drag = ent and ent.drag or Config.DefaultDrag
	end
	if type(drag) ~= "number" then
		drag = 0
	end

	-- fireOne calls WeaponStats.zeroAngle(stats, zeroing) -> Ballistics.zeroAngle(v0, drag, x)
	-- immediately before FireServer. If our tap did not see that call this frame, the
	-- speed/drag/zeroing we hold may belong to another weapon/context; refuse to redirect
	-- rather than send a dir inconsistent with the stats the local simulation uses.
	if not freshParams then
		return nil, "stale ballistics params"
	end

	local practiceNoView = Config.PracticeNoViewTest and State.ViewProduced == 0 and State.ViewHeld == 0
	if Config.RequireViewStream and Config.RewriteViewStream and not practiceNoView then
		if State.ViewHeld == 0 or State.ViewSent == 0 then
			return nil, "ViewStream not captured and released yet"
		end
		if os.clock() - State.LastViewAt > Config.ViewStaleAfter then
			return nil, "ViewStream packets stale"
		end
	end

	local pos = part == head and headPoint or part.Position
	local root = target.FindFirstChild(target, "HumanoidRootPart")
	local vel = Config.Lead and root and root.AssemblyLinearVelocity or Vector3.new(0, 0, 0)
	if vel.Magnitude < 1 then
		vel = Vector3.new(0, 0, 0)
	end

	local aimPoint = pos
	for _ = 1, 4 do
		local d = (aimPoint - origin).Magnitude
		local t = flightTime(speed, drag, d) or (d / math.max(speed, 1))
		aimPoint = pos + vel * t
	end
	if Config.TestMiss then
		aimPoint = aimPoint + Vector3.new(0, Config.MissUp, 0)
	end
	if (aimPoint - origin).Magnitude < 0.5 then
		return nil, "target too close"
	end
	if Config.RequireClearPath then
		local blocked, reason = pathBlocked(origin, aimPoint, target)
		if blocked then
			return nil, reason
		end
	end
	-- Only enforce the ordering limit when the game is actively producing the
	-- packets we hold. Training typically has no ViewStream and no hold delay.
	if Config.RequireClaimOrder and Config.RewriteViewStream
		and State.ViewProduced > 0
		and os.clock() - State.LastViewAt <= Config.ViewStaleAfter then
		local travel = (aimPoint - origin).Magnitude
		local fly = flightTime(speed, drag, travel)
		if not fly or fly <= Config.HoldDelay + Config.MinClaimMargin then
			return nil, "hit may arrive before held ViewStream (fly=" .. tostring(fly) .. ")"
		end
	end

	local newDir = ballisticDir(origin, aimPoint, speed, drag)

	-- Zeroing angle the game itself applied immediately before FireServer.
	local zero, zeroOk = 0, false
	if type(State.LastZeroAngle) == "number" and (os.clock() - State.LastZeroAt) < 0.1 then
		zero = State.LastZeroAngle
		zeroOk = true
	end
	if Config.HoldoverConsistent and not zeroOk then
		return nil, "no fresh zeroing angle"
	end

	-- The game aims a ray from the camera and then converges the shot from
	-- a separate muzzle position. At close range those directions naturally
	-- differ; forcing both to the muzzle direction misrepresents the camera.
	if typeof(payload.from) ~= "Vector3" or typeof(payload.look) ~= "Vector3" then
		return nil, "missing aim camera origin/look"
	end
	local cameraToAim = aimPoint - payload.from
	if cameraToAim.Magnitude < 0.5 then
		return nil, "camera too close to target"
	end
	local muzzleLook = inverseElevate(newDir, zero)
	local parallax = angleDegrees(cameraToAim, muzzleLook)
	local cameraDerived = parallax > Config.CameraParallaxSwitchDegrees
	local lookDir = cameraDerived and unit(cameraToAim) or muzzleLook
	if cameraDerived and Config.RequireClearPath then
		local blocked, reason = pathBlocked(payload.from, aimPoint, target)
		if blocked then
			return nil, "camera " .. reason
		end
	end
	local correction = angleDegrees(camLook, lookDir)
	if correction > Config.FOV * 0.5 then
		return nil, string.format("camera correction %.2f deg outside FOV", correction)
	end

	-- Samples shared by closely spaced redirected shots cannot represent
	-- two substantially different look directions at once. This guard
	-- cannot predict later shots, so it does not make a burst safe.
	local shotTime = typeof(payload.t) == "number" and payload.t or nil
	if not shotTime then
		return nil, "missing shot timestamp"
	end
	if not practiceNoView then
		for _, previous in ipairs(State.ViewShots) do
			if math.abs(shotTime - previous.T) < Config.ViewBackWindow + Config.ViewFwdWindow then
				local difference = angleDegrees(lookDir, previous.lookDir)
				if difference > Config.MaxBurstDifferenceDegrees then
					return nil, string.format("conflicting burst directions %.2f deg", difference)
				end
			end
		end
	end

	return {
		target = target,
		name = target.Name,
		partName = part.Name,
		headOffset = part == head and (pos - head.Position).Magnitude or 0,
		hitPartMode = (head.Position - camPos).Magnitude <= Config.HitPartThresholdStuds and "Head (<=50m)" or Config.HitPartMode,
		newDir = newDir,
		lookDir = lookDir,
		speed = speed,
		drag = drag,
		zero = zero,
		zeroOk = zeroOk,
		freshParams = freshParams,
		aimPoint = aimPoint,
		parallax = parallax,
		correction = correction,
		cameraDerived = cameraDerived,
		practiceNoView = practiceNoView,
	}
end

-- ── ViewStream outgoing buffer holding + coherent sample rewrite ────────

local function encodeYawPitch(dir)
	local m = dir.Magnitude
	local x, y, z = dir.X, dir.Y, dir.Z
	if m > 1e-6 then
		x = x / m
		y = y / m
		z = z / m
	end
	if y > 1 then
		y = 1
	elseif y < -1 then
		y = -1
	end
	local yaw = math.deg(math.atan2(-x, -z))
	local pitch = math.deg(math.asin(y))
	return yaw, pitch
end

local function smoothstep01(x)
	if x <= 0 then
		return 0
	end
	if x >= 1 then
		return 1
	end
	return x * x * (3 - 2 * x)
end

-- Validate a raw outgoing ViewStream buffer; returns ns, nh or nil.
local function inspectViewBuffer(buf)
	local n = buffer.len(buf)
	if n < 26 or n > 274 then
		return nil
	end
	if buffer.readu8(buf, 0) ~= 1 then
		return nil
	end
	local ns = buffer.readu8(buf, 10)
	local nh = buffer.readu8(buf, 11)
	if ns > 8 or nh > 8 or ns + nh == 0 then
		return nil
	end
	if n ~= 26 + ns * 18 + nh * 13 then
		return nil
	end
	return ns, nh
end

local function pushHeld(remote, rawBuf)
	if not inspectViewBuffer(rawBuf) then
		return false
	end
	local n = buffer.len(rawBuf)
	local copy = buffer.create(n)
	buffer.copy(copy, 0, rawBuf, 0, n)
	State.Held[#State.Held + 1] = {
		remote = remote,
		pristine = copy,
		at = os.clock(),
	}
	State.ViewHeld = State.ViewHeld + 1
	State.LastViewAt = os.clock()
	if DEBUG and State.ViewHeld <= Config.VerboseView then
		dbg("view-held", string.format("#%d bytes=%d queued=%d", State.ViewHeld, n, #State.Held))
	end
	return true
end

-- Last sample <= T and first sample > T across all held pristine buffers.
local function bracketFor(pool, T)
	local tPrev, tNext = nil, nil
	for pi = 1, #pool do
		local pb = pool[pi]
		local ns = buffer.readu8(pb, 10)
		local t0 = buffer.readf64(pb, 2)
		for i = 0, ns - 1 do
			local ts = t0 + buffer.readu16(pb, 26 + i * 18) / 1000
			if ts <= T then
				if not tPrev or ts > tPrev then
					tPrev = ts
				end
			else
				if not tNext or ts < tNext then
					tNext = ts
				end
			end
		end
	end
	return tPrev, tNext
end

-- Weight of one shot at sample time ts. The last sample <= T (tPrev) and the first
-- sample > T (tNext) both get weight 1, so cameraAt(T) interpolates between two
-- samples that both report lookDir exactly.
local function shotWeightAt(R, ts, tPrev, tNext)
	if ts < R.T - R.back or ts > R.T + R.fwd then
		return 0
	end
	if tPrev and ts <= tPrev then
		if ts >= tPrev - 1e-6 then
			return 1
		end
		local startT = R.T - R.back
		local span = tPrev - startT
		if span <= 1e-5 then
			return 1
		end
		return smoothstep01((ts - startT) / span)
	end
	if tNext and ts >= tNext - 1e-6 then
		if ts <= tNext + 1e-6 then
			return 1
		end
		local span = (R.T + R.fwd) - tNext
		if span <= 1e-5 then
			return 0
		end
		return 1 - smoothstep01((ts - tNext) / span)
	end
	return 0
end

-- Rewrites `buf` (a pristine held copy) in place using `pool` (buf + all newer held
-- pristine buffers) for bracket lookup. Track bracket anchors on each shot record so
-- every buffer uses the same profile.
local function rewriteViewBuffer(buf, pool)
	local ns = inspectViewBuffer(buf)
	if not ns then
		return 0
	end

	local now = os.clock()
	local shots = State.ViewShots
	local active = {}
	for i = #shots, 1, -1 do
		local R = shots[i]
		if now - R.at > 6 then
			table.remove(shots, i)
		else
			active[#active + 1] = R
		end
	end
	if #active == 0 then
		return 0
	end

	for k = 1, #active do
		local R = active[k]
		if not R._tp or not R._tn then
			local tp, tn = bracketFor(pool, R.T)
			if not R._tp then
				R._tp = tp
			end
			if not R._tn then
				R._tn = tn
			end
		end
	end

	local t0 = buffer.readf64(buf, 2)
	local changed = 0
	for i = 0, ns - 1 do
		local off = 26 + i * 18
		local ts = t0 + buffer.readu16(buf, off) / 1000
		local bestW, bestR = 0, nil
		for k = 1, #active do
			local R = active[k]
			local w = shotWeightAt(R, ts, R._tp, R._tn)
			if w > bestW then
				bestW = w
				bestR = R
			end
		end
		if bestR and bestW > 0.0005 then
			local realYaw = buffer.readu16(buf, off + 2) / 182.04444444444445
			local realPitch = buffer.readi16(buf, off + 4) / 360
			local yawT, pitchT = encodeYawPitch(bestR.lookDir)
			yawT = yawT % 360
			local dyaw = ((yawT - realYaw + 180) % 360) - 180
			local yaw = (realYaw + dyaw * bestW) % 360
			local pitch = realPitch + (pitchT - realPitch) * bestW
			local yw = math.floor(yaw * 182.04444444444445 + 0.5) % 65536
			local pv = math.floor(pitch * 360 + 0.5)
			if pv > 32767 then
				pv = 32767
			elseif pv < -32767 then
				pv = -32767
			end
			buffer.writeu16(buf, off + 2, yw)
			buffer.writei16(buf, off + 4, pv)
			changed = changed + 1
		end
	end
	if changed > 0 then
		State.ViewRewrites = State.ViewRewrites + changed
	end
	return changed
end

-- The ViewStream packet has no shotId. The ViewStream.addShot tap recorded the
-- per-shot seed, so associate transmitted shot records with redirected shotIds
-- using seed plus the encoded shot time.
local function markShotRecordsSent(buf, now)
	local ns, nh = inspectViewBuffer(buf)
	if not ns or nh == 0 then
		return
	end
	local t0 = buffer.readf64(buf, 2)
	local shotStart = 26 + ns * 18
	for i = 0, nh - 1 do
		local off = shotStart + i * 13
		local stamp = t0 + buffer.readu16(buf, off) / 1000
		local seed = buffer.readu32(buf, off + 9)
		for j = #State.ViewShots, 1, -1 do
			local R = State.ViewShots[j]
			if R.seed == seed and not R.sentAt and math.abs(R.T - stamp) < 0.005 then
				R.sentAt = now
				State.ViewShotSent = State.ViewShotSent + 1
				if DEBUG and (State.ViewShotSent <= 20
					or (Config.VerboseEvery > 0 and State.ViewShotSent % Config.VerboseEvery == 0)) then
					dbg("view-shot-sent", string.format("shotId=%s seed=%s", tostring(R.shotId), tostring(seed)))
				end
				break
			end
		end
	end
end

local function releaseHeld(now)
	if State.Releasing then
		return
	end
	while #State.Held > 0 do
		local e = State.Held[1]
		if now < e.at + Config.HoldDelay and #State.Held <= 64 then
			break
		end
		local pool = {}
		for i = 1, #State.Held do
			pool[i] = State.Held[i].pristine
		end
		table.remove(State.Held, 1)
		local ok, changed = pcall(rewriteViewBuffer, e.pristine, pool)
		State.Releasing = true
		local sendOk, sendErr = pcall(e.remote.FireServer, e.remote, e.pristine)
		State.Releasing = false
		if sendOk then
			State.ViewSent = State.ViewSent + 1
			State.LastViewSentAt = os.clock()
			markShotRecordsSent(e.pristine, State.LastViewSentAt)
		elseif DEBUG then
			warn("[silent-aim] ViewStream send failed: " .. tostring(sendErr))
		end
		local ns2, nh2 = inspectViewBuffer(e.pristine)
		if DEBUG and (
			State.ViewSent <= Config.VerboseView
			or (nh2 and nh2 > 0)
			or (ok and changed and changed > 0)
			or not ok
			or not sendOk
			or (Config.VerboseEvery > 0 and State.ViewSent % Config.VerboseEvery == 0)
		) then
			dbg("view-send", string.format("#%d ns=%s nh=%s rewrote=%s len=%d sent=%s",
				State.ViewSent, tostring(ns2), tostring(nh2),
				tostring(ok and changed or "err"), buffer.len(e.pristine), tostring(sendOk)))
		end
	end
end

local function releaseQueuedClaims(now)
	while #State.HitQueue > 0 do
		local q = State.HitQueue[1]
		local R = q.shot
		if R.sentAt and now >= R.sentAt + Config.ClaimAfterViewDelay then
			table.remove(State.HitQueue, 1)
			local ok, err = pcall(q.remote.FireServer, q.remote, table.unpack(q.args, 1, q.args.n))
			if ok then
				State.HitReleased = State.HitReleased + 1
				if DEBUG and State.HitReleased <= 20 then
					dbg("claim-release", string.format("#%d shotId=%s waited=%.3fs",
						State.HitReleased, tostring(R.shotId), now - q.at))
				end
			elseif DEBUG then
				warn("[silent-aim] delayed WeaponHit send failed: " .. tostring(err))
			end
		elseif now - q.at > Config.ClaimWaitMax then
			table.remove(State.HitQueue, 1)
			State.HitDropped = State.HitDropped + 1
			if DEBUG then
				warn("[silent-aim] orphaned WeaponHit dropped for shotId=" .. tostring(R.shotId))
			end
		else
			break
		end
	end
	for shotId, R in pairs(State.RedirectById) do
		if now - R.at > Config.ClaimWaitMax + 1 then
			State.RedirectById[shotId] = nil
		end
	end
end

-- ── WeaponFire redirect handler (runs inside the hook) ──────────────────

local function handleWeaponFire(method, args)
	local payload = args[1]
	if typeof(payload) ~= "table" then
		return false
	end
	if typeof(payload.dir) ~= "Vector3" or typeof(payload.origin) ~= "Vector3" then
		return false
	end

	State.HookHits = State.HookHits + 1
	local oldDir = payload.dir
	local camPos, camLook = getCamera()
	if not camPos then
		return false
	end

	local info, why = computeRedirect(payload, camPos, camLook)
	local loud = State.HookHits <= Config.VerboseShots
		or (Config.VerboseEvery > 0 and State.HookHits % Config.VerboseEvery == 0)

	if not info then
		if loud or why ~= State.LastSkipReason then
			dbg("skip", string.format("shot #%d %s", State.HookHits, tostring(why)))
		end
		State.LastSkipReason = why
		return false
	end
	State.LastSkipReason = nil

	-- Commit the redirect.
	local uid = typeof(payload.uid) == "string" and payload.uid or "default"
	State.Weapons[uid] = { speed = info.speed, drag = info.drag }

	payload.dir = info.newDir
	if Config.RewriteLook and typeof(payload.look) == "Vector3" and typeof(payload.from) == "Vector3" then
		payload.look = info.lookDir
	end

	local tnow = os.clock()
	local T = typeof(payload.t) == "number" and payload.t or 0

	local viewShot = {
		T = T,
		shotId = payload.shotId,
		lookDir = info.lookDir,
		newDir = info.newDir,
		at = tnow,
		back = Config.ViewBackWindow,
		fwd = Config.ViewFwdWindow,
		practiceNoView = info.practiceNoView,
	}
	State.Pending[#State.Pending + 1] = {
		oldDir = oldDir,
		newDir = info.newDir,
		lookDir = info.lookDir,
		at = tnow,
		shotId = payload.shotId,
		T = T,
		viewShot = viewShot,
	}
	if #State.Pending > 24 then
		table.remove(State.Pending, 1)
	end

	if not info.practiceNoView then
		State.ViewShots[#State.ViewShots + 1] = viewShot
		if type(payload.shotId) == "number" then
			State.RedirectById[payload.shotId] = viewShot
		end
		if #State.ViewShots > 32 then
			table.remove(State.ViewShots, 1)
		end
	end

	State.Redirects = State.Redirects + 1

	if loud then
		local turn = math.deg(math.acos(math.clamp(dot(unit(oldDir), unit(info.newDir)), -1, 1)))
		-- Camera-derived close shots intentionally show nonzero residual here:
		-- their camera ray and muzzle trajectory are not the same direction.
		local resid = -1
		do
			local ld = info.lookDir
			local ax, az = -ld.Z, ld.X
			local m = math.sqrt(ax * ax + az * az)
			if m > 1e-4 then
				local el = rotateVec(ld, ax / m, 0, az / m, info.zero)
				resid = math.deg(math.acos(math.clamp(dot(unit(el), unit(info.newDir)), -1, 1)))
			end
		end
		dbg("redirect", string.format(
			"#%d -> %s part=%s headOffset=%.2f mode=%s (%s) speed=%.2f drag=%.4f zero=%.3fdeg(%s) hold=%.3fdeg resid=%.4f | turn=%.2f deg parallax=%.2f cameraCorrection=%.2f cameraDerived=%s practiceNoView=%s | view produced=%d held=%d shots=%d sent=%d | origin=%s dir=%s look=%s",
			State.Redirects, info.name, info.partName, info.headOffset, info.hitPartMode, uid, info.speed, info.drag,
			math.deg(info.zero), info.zeroOk and "live" or (info.freshParams and "miss" or "stale"),
			math.deg(math.acos(math.clamp(dot(unit(info.lookDir), unit(info.newDir)), -1, 1))),
			resid, turn, info.parallax, info.correction, tostring(info.cameraDerived), tostring(info.practiceNoView), State.ViewProduced, State.ViewHeld, State.ViewShotProduced, State.ViewSent,
			fmtVec(payload.origin), fmtVec(info.newDir), fmtVec(info.lookDir)))
	end
	return true
end

local function logWeaponHit(args, tag)
	local p = args[1]
	if typeof(p) ~= "table" then
		return
	end
	State.HitSends = State.HitSends + 1
	if State.HitSends <= 10 or State.HitSends % 25 == 0 then
		local part = p.part
		local partName = typeof(part) == "Instance" and part.GetFullName(part) or "?"
		dbg(tag or "hit-send", string.format("#%d shotId=%s pellet=%s part=%s hitPos=%s fly=%s",
			State.HitSends, tostring(p.shotId), tostring(p.pellet), partName,
			typeof(p.hitPos) == "Vector3" and fmtVec(p.hitPos) or "?",
			tostring(p.fly)))
	end
end

-- ── __namecall hook ─────────────────────────────────────────────────────

local oldNamecall

local function namecallHook(self, ...)
	local method = getnamecallmethod()
	if method ~= "FireServer" and method ~= "InvokeServer" then
		return oldNamecall(self, ...)
	end

	if type(checkcaller) == "function" then
		local ok, isOurs = pcall(checkcaller)
		if ok and isOurs then
			return oldNamecall(self, ...)
		end
	end

	if typeof(self) ~= "Instance" then
		return oldNamecall(self, ...)
	end

	local cls = self.ClassName
	local name = self.Name

	-- In-match camera/shot recorder: hold outgoing buffers so every sample in the
	-- pre/post-shot window can be rewritten coherently before it is sent.
	if method == "FireServer" and cls == "UnreliableRemoteEvent" and name == "ViewStream" then
		if Config.Enabled and Config.RewriteViewStream and not State.Releasing then
			local args = table.pack(...)
			if typeof(args[1]) == "buffer" then
				local okHold, held = pcall(pushHeld, self, args[1])
				if okHold and held then
					return
				end
				State.ViewInvalid = State.ViewInvalid + 1
				if DEBUG and State.ViewInvalid <= Config.VerboseView then
					dbg("view-invalid", string.format("#%d holdOk=%s err=%s len=%d",
						State.ViewInvalid, tostring(okHold), tostring(held), buffer.len(args[1])))
				end
			end
		end
		return oldNamecall(self, ...)
	end

	-- Queue claims from redirected shots until their shot-bearing ViewStream
	-- packet has been sent. All other claims retain their original behavior.
	if method == "FireServer" and cls == "RemoteEvent" and name == "WeaponHit" then
		local args = table.pack(...)
		local p = args[1]
		local R = type(p) == "table" and State.RedirectById[p.shotId] or nil
		if Config.QueueRedirectedClaims and Config.RewriteViewStream
			and State.ViewProduced > 0
			and os.clock() - State.LastViewAt <= Config.ViewStaleAfter
			and R and not R.practiceNoView and os.clock() - R.at < Config.ClaimWaitMax
			and (not R.sentAt or os.clock() < R.sentAt + Config.ClaimAfterViewDelay) then
			if #State.HitQueue < 128 then
				State.HitQueue[#State.HitQueue + 1] = {
					remote = self, args = args, shot = R, at = os.clock(),
				}
				State.HitQueued = State.HitQueued + 1
				if DEBUG and State.HitQueued <= 20 then
					pcall(logWeaponHit, args, "hit-queue")
				end
			elseif DEBUG then
				warn("[silent-aim] WeaponHit queue full; claim dropped")
			end
			return
		end
		if DEBUG then
			pcall(logWeaponHit, args)
		end
		return oldNamecall(self, ...)
	end

	-- WeaponFire: redirect dir (+look) to the target.
	if Config.Enabled and method == "FireServer" and cls == "RemoteEvent" and name == "WeaponFire" then
		local args = table.pack(...)
		local ok, changed = pcall(handleWeaponFire, method, args)
		if ok and changed then
			if type(setnamecallmethod) == "function" then
				setnamecallmethod(method)
			end
			return oldNamecall(self, table.unpack(args, 1, args.n))
		end
		if type(setnamecallmethod) == "function" then
			setnamecallmethod(method)
		end
		return oldNamecall(self, ...)
	end

	return oldNamecall(self, ...)
end

local hookCallback = namecallHook
if type(newcclosure) == "function" then
	local ok, wrappedFn = pcall(newcclosure, namecallHook)
	if ok and type(wrappedFn) == "function" then
		hookCallback = wrappedFn
	end
end

oldNamecall = hookmetamethod(game, "__namecall", hookCallback)

-- ── Buffer release pump (outside the hook) ──────────────────────────────

RunService.Heartbeat:Connect(function()
	local now = os.clock()
	if Config.RewriteViewStream then
		local ok, err = pcall(releaseHeld, now)
		if not ok and DEBUG then
			warn("[silent-aim] releaseHeld error: " .. tostring(err))
		end
	end
	if Config.QueueRedirectedClaims then
		local ok, err = pcall(releaseQueuedClaims, now)
		if not ok and DEBUG then
			warn("[silent-aim] releaseQueuedClaims error: " .. tostring(err))
		end
	end
end)

-- ── Debug listeners on server->client feedback remotes ──────────────────

if DEBUG then
	local okNet, net = pcall(require, RS.Utilities.Net)
	if okNet and type(net) == "table" and type(net.folder) == "function" then
		local okFolder, folder = pcall(net.folder)
		if okFolder and folder then
			local function listen(remoteName, tag)
				local remote = folder.FindFirstChild(folder, remoteName)
				if remote then
					remote.OnClientEvent:Connect(function(...)
						local n = select("#", ...)
						local parts = {}
						for i = 1, n do
							parts[i] = fmtVal((select(i, ...)))
						end
						dbg(tag, table.concat(parts, " "))
					end)
				end
			end
			listen("HitConfirm", "HitConfirm")
			listen("DamageTaken", "DamageTaken")
			listen("KillFx", "KillFx")
		end
	end
end

if DEBUG then
	print(string.format(
		"ready v4+queue EXPERIMENTAL | Enabled=%s MENU_IDLE=%s PROBE_MISS=%s practiceNoView=%s | FOV=%s lead=%s | holdover=%s | ballistics=%s pelletDirs=%s | viewstream=%s dirAngles=%s addShot=%s take=%s hold=%.2fs back=%.2fs fwd=%.2fs queueClaims=%s maxWait=%.2fs clearPath=%s | RewriteLook=%s RewriteViewStream=%s TestMiss=%s",
		tostring(Config.Enabled), tostring(not Config.Enabled),
		tostring(Config.Enabled and Config.TestMiss), tostring(Config.PracticeNoViewTest),
		tostring(Config.FOV), tostring(Config.Lead), tostring(Config.HoldoverConsistent),
		tostring(Ballistics ~= nil), tostring(raw.pelletDirs ~= nil),
		tostring(ViewStream ~= nil), tostring(raw.dirAngles ~= nil),
		tostring(raw.addShot ~= nil), tostring(raw.take ~= nil),
		Config.HoldDelay, Config.ViewBackWindow, Config.ViewFwdWindow,
		tostring(Config.QueueRedirectedClaims), Config.ClaimWaitMax,
		tostring(Config.RequireClearPath),
		tostring(Config.RewriteLook), tostring(Config.RewriteViewStream), tostring(Config.TestMiss)))
end

local Controller = {Revision = 10}

function Controller:SetEnabled(enabled)
	if enabled and (not Ballistics or not raw.pelletDirs or not ViewStream
		or not raw.dirAngles or not raw.addShot or not raw.take) then
		error("required Ballistics/ViewStream modules are unavailable")
	end
	Config.Enabled = enabled == true
	if DEBUG then
		dbg("status", Config.Enabled and "enabled by GameTest UI" or "disabled by GameTest UI")
	end
end

function Controller:SetFOV(degrees)
	Config.FOV = math.clamp(tonumber(degrees) or Config.FOV, 2, 90)
end

function Controller:SetHitPartMode(mode)
	if mode ~= "Head" and mode ~= "Random" and mode ~= "Closest" then
		error("invalid Hit Part mode")
	end
	Config.HitPartMode = mode
end

function Controller:SetLead(enabled)
	Config.Lead = enabled == true
end

function Controller:SetTargetPlayers(enabled)
	Config.TargetPlayers = enabled == true
end

function Controller:SetTargetBots(enabled)
	Config.TargetBots = enabled == true
end

function Controller:SetTeamCheck(enabled)
	Config.TeamCheck = enabled == true
end

function Controller:SetPracticeNoViewTest(enabled)
	Config.PracticeNoViewTest = enabled == true
	if DEBUG then
		dbg("status", Config.PracticeNoViewTest
			and "practice no-ViewStream test enabled; do not use in real matches"
			or "practice no-ViewStream test disabled")
	end
end

function Controller:GetSelectedTarget()
	if not Config.Enabled then
		return nil
	end
	local pos, look = getCamera()
	if pos then
		return findTarget(pos, look)
	end
	return nil
end

if Ballistics then
	rawset(Ballistics, "_SILENT_AIM_V4", Controller)
end
if ViewStream then
	rawset(ViewStream, "_SILENT_AIM_V4", Controller)
end

return Controller
