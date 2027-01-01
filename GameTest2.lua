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
						if highlight then highlight:Destroy() end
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
