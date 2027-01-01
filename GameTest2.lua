local compile = assert(loadstring, "[ObfHub] loadstring is unavailable")
local uiChunk, uiError = compile(game:HttpGet("https://raw.githubusercontent.com/obfhub/devteam/refs/heads/main/ui.lua"))
assert(uiChunk, "[ObfHub] Failed to compile ui.lua: " .. tostring(uiError))
local Library = uiChunk()
assert(type(Library) == "table", "[ObfHub] ui.lua did not return a library table")

-- ================================================================
-- SERVICES
-- ================================================================
local Workspace2  = cloneref(game:GetService("Workspace"))
local RunService2 = cloneref(game:GetService("RunService"))
local Players2    = cloneref(game:GetService("Players"))
local CoreGui2    = gethui()

-- ================================================================
-- ESP CONFIG
-- ================================================================
local ESP = {
    Enabled     = false,
    TeamCheck   = false,
    MaxDistance = 200,
    FontSize    = 11,
    AutoStep    = true,
    FadeOut     = { OnDistance = false },
    Options     = {
        Teamcheck      = false,
        TeamcheckRGB   = Color3.fromRGB(0, 255, 0),
        Friendcheck    = true,
        FriendcheckRGB = Color3.fromRGB(0, 255, 0),
    },
    Drawing = {
        Chams = {
            Enabled              = true,
            Thermal              = true,
            FillRGB              = Color3.fromRGB(255, 0, 242),
            Fill_Transparency    = 100,
            OutlineRGB           = Color3.fromRGB(255, 0, 242),
            Outline_Transparency = 100,
            VisibleCheck         = false,
        },
        Names     = { Enabled = true,  RGB = Color3.fromRGB(255, 255, 255) },
        Distances = { Enabled = true,  Position = "Text", RGB = Color3.fromRGB(255, 255, 255) },
        Weapons   = { Enabled = true,  WeaponTextRGB = Color3.fromRGB(0, 207, 255) },
        Healthbar = {
            Enabled      = true,
            HealthText   = true,
            Lerp         = false,
            HealthTextRGB= Color3.fromRGB(242, 0, 255),
            Width        = 2,
            Gradient     = true,
            GradientRGB1 = Color3.fromRGB(200, 0, 0),
            GradientRGB2 = Color3.fromRGB(131, 1, 125),
            GradientRGB3 = Color3.fromRGB(255, 0, 242),
        },
        Boxes = {
            Animate        = true,
            RotationSpeed  = 300,
            Gradient       = false,
            GradientRGB1   = Color3.fromRGB(119, 120, 255),
            GradientRGB2   = Color3.fromRGB(0, 0, 0),
            GradientFill   = true,
            GradientFillRGB1 = Color3.fromRGB(242, 0, 255),
            GradientFillRGB2 = Color3.fromRGB(0, 0, 0),
            Filled  = { Enabled = false, Transparency = 0.75, RGB = Color3.fromRGB(0, 0, 0) },
            Full    = { Enabled = false, RGB = Color3.fromRGB(255, 255, 255) },
            Corner  = { Enabled = true,  RGB = Color3.fromRGB(255, 255, 255) },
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

local ROLE_COLORS = {
    Bleak = Color3.fromRGB(255, 55, 55),
    Crew = Color3.fromRGB(65, 145, 255),
    Bot = Color3.fromRGB(255, 220, 0),
}
local SPECIAL_NAME = "ObfHub"
local WHITE = Color3.fromRGB(255, 255, 255)
local BLACK = Color3.fromRGB(0, 0, 0)
local HEALTH_COLORS = {
    Color3.fromRGB(255, 0, 0), Color3.fromRGB(255, 170, 0),
    Color3.fromRGB(255, 255, 0), Color3.fromRGB(0, 255, 0),
}
local styleVersion = 0
local style = {Version = -1}
local espGui
local frame = {}
local rotationAngle = -45

local function invalidateStyle()
    styleVersion += 1
end

local function refreshStyle()
    if style.Version == styleVersion then return end
    style.Version = styleVersion
    style.BoxOutline = ColorSequence.new(boxes.GradientRGB1, boxes.GradientRGB2)
    style.BoxFill = ColorSequence.new(boxes.GradientFillRGB1, boxes.GradientFillRGB2)
    style.Health = ColorSequence.new({
        ColorSequenceKeypoint.new(0, healthbar.GradientRGB1),
        ColorSequenceKeypoint.new(0.5, healthbar.GradientRGB2),
        ColorSequenceKeypoint.new(1, healthbar.GradientRGB3),
    })
end

local function getRole(character)
    if not character then return nil end
    local monster = character:FindFirstChild("MonsterBody")
    return monster and monster:IsA("Model") and "Bleak" or "Crew"
end

local function getCharacterParts(character)
    local monster = character:FindFirstChild("MonsterBody")
    local body = monster and monster:IsA("Model") and monster or character
    local humanoid = character:FindFirstChildOfClass("Humanoid")
        or body:FindFirstChildWhichIsA("Humanoid", true)
    local root = character:FindFirstChild("HumanoidRootPart")
        or body:FindFirstChild("HumanoidRootPart", true)
        or character:FindFirstChild("Torso")
        or character:FindFirstChild("UpperTorso")
        or body.PrimaryPart
    if not root and body ~= character then
        root = body:FindFirstChildWhichIsA("BasePart", true)
    end
    if root and not root:IsA("BasePart") then root = nil end
    return root, humanoid, body
end

local function create(class, properties)
    local instance = Instance.new(class)
    for property, value in pairs(properties) do
        if property ~= "Parent" then instance[property] = value end
    end
    instance.Parent = properties.Parent
    return instance
end

local function getESPGui()
    if not espGui then
        espGui = create("ScreenGui", {
            Parent = CoreGui2, Name = "ObfHub_PlayerESP", ResetOnSpawn = false,
        })
    end
    return espGui
end

function PlayerESP.new(character, player)
    return setmetatable({
        character = character, player = player, visible = false, styleVersion = -1,
        nextFriendCheck = 0, nextWeaponCheck = 0, lastFade = 0,
    }, PlayerESP)
end

function PlayerESP:CreateElements()
    local container = create("Frame", {
        Parent = getESPGui(), BackgroundTransparency = 1, BorderSizePixel = 0,
        ClipsDescendants = false, Visible = false,
    })
    self.container = container
    local e = {}
    self.elements = e

    local function makeLabel(position, richText)
        local label = create("TextLabel", {
            Parent = container, Position = position, Size = UDim2.fromOffset(100, 20),
            AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1,
            Font = Enum.Font.GothamMedium, TextSize = ESP.FontSize,
            TextStrokeTransparency = 0.5, TextStrokeColor3 = BLACK,
            RichText = richText, Visible = false, ZIndex = 3,
        })
        create("UIPadding", {Parent = label, PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 2)})
        return label
    end
    e.Name = makeLabel(UDim2.new(0.5, 0, 0, -9), true)
    e.Distance = makeLabel(UDim2.new(0.5, 0, 1, 7), true)
    e.Weapon = makeLabel(UDim2.new(0.5, 0, 1, 8), true)
    e.HealthText = makeLabel(UDim2.fromOffset(-20, 0), false)

    e.Box = create("Frame", {
        Parent = container, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        BorderSizePixel = 0, Visible = false, ZIndex = 1,
    })
    e.BoxGradient = create("UIGradient", {Parent = e.Box, Enabled = false, Rotation = -45})
    e.BoxOutline = create("UIStroke", {
        Parent = e.Box, Enabled = false, Thickness = 1, Transparency = 0,
        LineJoinMode = Enum.LineJoinMode.Miter, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    })
    e.BoxOutlineGradient = create("UIGradient", {Parent = e.BoxOutline, Enabled = false, Rotation = -45})

    e.BehindHealthbar = create("Frame", {
        Parent = container, ZIndex = 1, Position = UDim2.fromOffset(-7, -1),
        Size = UDim2.new(0, 4, 1, 2), BackgroundColor3 = BLACK, BorderSizePixel = 0, Visible = false,
    })
    create("UIStroke", {
        Parent = e.BehindHealthbar, Thickness = 1, Color = BLACK,
        LineJoinMode = Enum.LineJoinMode.Miter, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    })
    e.Healthbar = create("Frame", {
        Parent = container, ZIndex = 2, AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, -6, 1, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0, Visible = false,
    })
    e.HealthbarGradient = create("UIGradient", {Parent = e.Healthbar, Rotation = -90})

    e.Chams = create("Highlight", {
        Parent = CoreGui2, FillTransparency = 1, OutlineTransparency = 0, Enabled = false,
        DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
    })

    e.Corners = {}
    for _, point in ipairs({Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1)}) do
        local position = UDim2.fromScale(point.X, point.Y)
        for _, size in ipairs({UDim2.new(0.2, 0, 0, 1), UDim2.new(0, 1, 0.2, 0)}) do
            table.insert(e.Corners, create("Frame", {
                Parent = container, Position = position, AnchorPoint = point, Size = size,
                BackgroundColor3 = boxes.Corner.RGB, BorderSizePixel = 0, Visible = false, ZIndex = 2,
            }))
        end
    end
end

function PlayerESP:ApplyStyle()
    local e = self.elements
    local bottomDistance = distances.Enabled and distances.Position == "Bottom"
    e.Name.Visible = names.Enabled
    local color = ROLE_COLORS[self.player and self.role or 'Bot']
    e.Name.TextColor3 = color
    e.Distance.Visible = bottomDistance
    e.Distance.TextColor3 = distances.RGB
    e.Weapon.Visible = weapons.Enabled
    e.Weapon.TextColor3 = weapons.WeaponTextRGB
    e.Weapon.Position = UDim2.new(0.5, 0, 1, bottomDistance and 18 or 8)
    for _, label in ipairs({e.Name, e.Distance, e.Weapon, e.HealthText}) do
        label.TextSize = ESP.FontSize
    end

    e.Box.Visible = boxes.Full.Enabled or boxes.Filled.Enabled
    e.BoxOutline.Enabled = boxes.Full.Enabled
    e.BoxOutline.Color = color
    e.BoxOutlineGradient.Enabled = false
    e.BoxOutlineGradient.Color = style.BoxOutline
    e.BoxGradient.Enabled = boxes.Filled.Enabled and boxes.GradientFill
    e.BoxGradient.Color = style.BoxFill
    e.Box.BackgroundColor3 = boxes.GradientFill and WHITE or boxes.Filled.RGB
    e.Box.BackgroundTransparency = boxes.Filled.Enabled and boxes.Filled.Transparency or 1
    for _, corner in ipairs(e.Corners) do
        corner.Visible = boxes.Corner.Enabled
        corner.BackgroundColor3 = color
    end

    e.Healthbar.Visible = healthbar.Enabled
    e.BehindHealthbar.Visible = healthbar.Enabled
    e.HealthbarGradient.Enabled = healthbar.Gradient
    e.HealthbarGradient.Color = style.Health
    if not healthbar.Enabled then e.HealthText.Visible = false end

    e.Chams.Enabled = chams.Enabled
    e.Chams.FillColor = color
    e.Chams.OutlineColor = color
    e.Chams.DepthMode = chams.VisibleCheck and Enum.HighlightDepthMode.Occluded or Enum.HighlightDepthMode.AlwaysOnTop
    self.healthFactor = nil
    self.lastChamsAlpha = nil
    self.styleVersion = styleVersion
end

function PlayerESP:Check()
    local character = self.character
    if not character:IsDescendantOf(Workspace2) or character == frame.localCharacter then return nil end
    local role = getRole(character)
    if self.role ~= role then
        self.role = role
        self.styleVersion = -1
        self.nameVersion = nil
        self.nextBoundsRefresh = 0
        self.nextRootRefresh = 0
    end
    if ESP.TeamCheck and frame.localTeam and role == frame.localTeam then return nil end

    if not self.rootpart or not self.rootpart:IsDescendantOf(character)
        or frame.now >= (self.nextRootRefresh or 0) then
        self.rootpart, self.humanoid, self.body = getCharacterParts(character)
        self.nextRootRefresh = frame.now + 0.2
    end
    local root, humanoid = self.rootpart, self.humanoid
    if not root or (not humanoid and role ~= "Bleak") then return nil end
    local health = humanoid and humanoid.Health
    if health and health <= 0 then return nil end
    local distance = (root.Position - frame.cameraPosition).Magnitude / 3.5714285714
    if distance > ESP.MaxDistance then return nil end

    -- Cache the body dimensions in root space, then project them every frame.
    if frame.now >= (self.nextBoundsRefresh or 0) then
        local bounds, size = self.body:GetBoundingBox()
        self.boundsOffset = root.CFrame:ToObjectSpace(bounds)
        self.boundsSize = size
        self.nextBoundsRefresh = frame.now + 0.2
    end
    local bounds = root.CFrame * self.boundsOffset
    local half = self.boundsSize * 0.5
    local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
    for _, x in ipairs({-1, 1}) do
        for _, y in ipairs({-1, 1}) do
            for _, z in ipairs({-1, 1}) do
                local point = frame.camera:WorldToScreenPoint(bounds:PointToWorldSpace(Vector3.new(half.X*x, half.Y*y, half.Z*z)))
                if point.Z <= 0 then return nil end
                minX, minY = math.min(minX, point.X), math.min(minY, point.Y)
                maxX, maxY = math.max(maxX, point.X), math.max(maxY, point.Y)
            end
        end
    end
    local viewport = frame.camera.ViewportSize
    if maxX < 0 or maxY < 0 or minX > viewport.X or minY > viewport.Y then return nil end
    return root, Vector2.new(minX, minY), distance, health, humanoid and humanoid.MaxHealth,
        math.max(1, math.round(maxX - minX)), math.max(1, math.round(maxY - minY))
end

local function escapeRichText(text)
    return (text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

function PlayerESP:UpdateName(distance)
    local nameDistance = distances.Enabled and distances.Position == "Text" and math.floor(distance) or nil
    local role = self.player and self.role or "Bot"
    local characterName = self.player and self.player.Name or self.character.Name
    local label = "[" .. (role == "Bleak" and "The Bleak" or role) .. "] " .. escapeRichText(characterName)
    if nameDistance then label ..= string.format(" [%d]", nameDistance) end
    if self.nameText ~= label then
        self.nameText = label
        self.elements.Name.Text = label
    end
end

function PlayerESP:UpdateHealth(health, maxHealth)
    local factor = maxHealth > 0 and math.clamp(health / maxHealth, 0, 1) or 0
    if self.healthFactor == factor then return end
    self.healthFactor = factor
    local e = self.elements
    e.Healthbar.Size = UDim2.new(0, 2, factor, 0)
    local showText = healthbar.HealthText and health < maxHealth
    e.HealthText.Visible = showText
    if showText then
        e.HealthText.Position = UDim2.new(0, -20, 1 - factor, 0)
        e.HealthText.Text = tostring(math.floor(factor * 100))
        e.HealthText.TextColor3 = healthbar.Lerp and HEALTH_COLORS[math.min(4, math.floor(factor * 4) + 1)] or healthbar.HealthTextRGB
    end
end

function PlayerESP:UpdateFade(distance)
    local fade = ESP.FadeOut.OnDistance and ESP.MaxDistance > 0
        and (1 - math.max(0.1, 1 - distance / ESP.MaxDistance)) or 0
    if self.lastFade == fade then return end
    self.lastFade = fade
    local e = self.elements
    e.Name.TextTransparency = fade
    e.Distance.TextTransparency = fade
    e.Weapon.TextTransparency = fade
    e.HealthText.TextTransparency = fade
    e.BehindHealthbar.BackgroundTransparency = fade
    e.Healthbar.BackgroundTransparency = fade
    for _, corner in ipairs(e.Corners) do corner.BackgroundTransparency = fade end
end

function PlayerESP:HideAll()
    if not self.visible then return end
    self.visible = false
    self.container.Visible = false
    self.elements.Chams.Enabled = false
end

function PlayerESP:Step()
    local root, screen, distance, health, maxHealth, width, height = self:Check()
    if not root then self:HideAll(); return end
    if not self.container then self:CreateElements() end
    if self.styleVersion ~= styleVersion then self:ApplyStyle() end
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
    if (boxes.Full.Enabled and boxes.Gradient) or (boxes.Filled.Enabled and boxes.GradientFill) then
        if self.rotation ~= frame.rotation then
            self.rotation = frame.rotation
            e.BoxGradient.Rotation = frame.rotation
            e.BoxOutlineGradient.Rotation = frame.rotation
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
    if names.Enabled then self:UpdateName(distance) end
    if distances.Enabled and distances.Position == "Bottom" then
        local rounded = math.floor(distance)
        if self.distanceText ~= rounded then
            self.distanceText = rounded
            e.Distance.Text = string.format("%d meters", rounded)
        end
    end
    if weapons.Enabled and frame.now >= self.nextWeaponCheck then
        self.nextWeaponCheck = frame.now + 0.2
        local tool = self.character:FindFirstChildOfClass("Tool")
        local text = tool and tool.Name or "None"
        if self.weaponText ~= text then
            self.weaponText = text
            e.Weapon.Text = text
        end
    end
    self:UpdateFade(distance)
end

function PlayerESP:Destroy()
    if self.elements then self.elements.Chams:Destroy() end
    if self.container then self.container:Destroy() end
end

local function refreshCharacters()
    local candidates = {}
    for _, player in ipairs(Players2:GetPlayers()) do
        if player.Character and player.Character:IsDescendantOf(Workspace2) then
            candidates[player.Character] = player
        end
    end
    for _, character in ipairs(Workspace2:GetChildren()) do
        if character:IsA("Model") and candidates[character] == nil then
            local root, humanoid = getCharacterParts(character)
            if getRole(character) == "Bleak" or (root and humanoid) then
                candidates[character] = false
            end
        end
    end
    for character, esp in pairs(TrackedPlayers) do
        if candidates[character] == nil or character == lplayer.Character then
            esp:Destroy()
            TrackedPlayers[character] = nil
        end
    end
    for character, player in pairs(candidates) do
        if character ~= lplayer.Character then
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
        for _, esp in pairs(TrackedPlayers) do esp:HideAll() end
    end
end

local nextCharacterRefresh = 0

Library:Connection(RunService2.RenderStepped, function(dt)
    if not ESP.Enabled or not ESP.AutoStep then return end
    local camera = Workspace2.CurrentCamera
    if not camera then
        for _, esp in pairs(TrackedPlayers) do esp:HideAll() end
        return
    end
    refreshStyle()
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
    if boxes.Animate and ((boxes.Full.Enabled and boxes.Gradient) or (boxes.Filled.Enabled and boxes.GradientFill)) then
        rotationAngle += dt * boxes.RotationSpeed * math.cos(math.pi / 4 * frame.now - math.pi / 2)
    else
        rotationAngle = -45
    end
    frame.rotation = rotationAngle
    for _, esp in pairs(TrackedPlayers) do esp:Step() end
end)

local unloadLibrary = Library.Unload
function Library:Unload()
    for _, esp in pairs(TrackedPlayers) do esp:Destroy() end
    table.clear(TrackedPlayers)
    if espGui then espGui:Destroy(); espGui = nil end
    return unloadLibrary(self)
end

-- ================================================================
-- UI  (Visuals tab only)
-- ================================================================
local Window = Library:Window({ Prefix = "Obf", Suffix = "Hub" })

local Tabs = {
    Visuals = Window:Tab({ Name = "Visuals", Icon = "cog" }),
}

local Section  = Tabs.Visuals:Section({ Name = "Players",     Side = "Left"  })
local Preview  = Tabs.Visuals:Section({ Name = "ESP Preview", Side = "Right" })

-- Toggles & sliders
Section:Toggle({ Name = "Enable ESP",      Default = false,                          Callback = setESPEnabled })
Section:Slider({ Name = "Max Distance",    Flag = "ESP_MaxDist", Min = 0, Max = 800, Default = 200, Decimal = 1, Callback = function(v) ESP.MaxDistance = v end })
Section:Toggle({ Name = "Team Check",      Default = false,                          callback = function(v) ESP.TeamCheck = v end })

local boxesFillT = Section:Toggle({ Name = "Boxes Fill", Default = false, callback = function(v) ESP.Drawing.Boxes.Filled.Enabled = v; invalidateStyle() end })
boxesFillT:Colorpicker({ Name = "Fill 1", Flag = "BF1", Color = ESP.Drawing.Boxes.GradientFillRGB1, Callback = function(c) ESP.Drawing.Boxes.GradientFillRGB1 = c; invalidateStyle() end })
boxesFillT:Colorpicker({ Name = "Fill 2", Flag = "BF2", Color = ESP.Drawing.Boxes.GradientFillRGB2, Callback = function(c) ESP.Drawing.Boxes.GradientFillRGB2 = c; invalidateStyle() end })

Section:Toggle({ Name = "Boxes Animate",   Default = true,  callback = function(v) ESP.Drawing.Boxes.Animate = v; invalidateStyle() end })
Section:Dropdown({ Name = "Box Type", Flag = "BoxType", Options = {"Full","Corners","Disabled"}, Default = "Corners",
    Callback = function(o)
        if o == "Full"     then ESP.Drawing.Boxes.Full.Enabled=true;  ESP.Drawing.Boxes.Corner.Enabled=false
        elseif o=="Corners"    then ESP.Drawing.Boxes.Full.Enabled=false; ESP.Drawing.Boxes.Corner.Enabled=true
        elseif o=="Disabled"   then ESP.Drawing.Boxes.Full.Enabled=false; ESP.Drawing.Boxes.Corner.Enabled=false end
        invalidateStyle()
    end
})

Section:Toggle({ Name = "Show Names",      Default = true,  callback = function(v) ESP.Drawing.Names.Enabled = v; invalidateStyle() end })

local weapT = Section:Toggle({ Name = "Show Weapons", Default = true, callback = function(v) ESP.Drawing.Weapons.Enabled = v; invalidateStyle() end })
weapT:Colorpicker({ Name = "Weapon Color", Flag = "WeapC", Color = ESP.Drawing.Weapons.WeaponTextRGB, Callback = function(c) ESP.Drawing.Weapons.WeaponTextRGB = c; invalidateStyle() end })

Section:Toggle({ Name = "Distance",        Default = true,  callback = function(v) ESP.Drawing.Distances.Enabled = v; invalidateStyle() end })

local healthT = Section:Toggle({ Name = "Healthbar", Default = true, callback = function(v) ESP.Drawing.Healthbar.Enabled = v; invalidateStyle() end })
Section:Toggle({ Name = "Healthbar Text",  Default = true,  callback = function(v) ESP.Drawing.Healthbar.HealthText = v; invalidateStyle() end })
healthT:Colorpicker({ Name = "HP G1", Flag = "G1", Color = ESP.Drawing.Healthbar.GradientRGB1, Callback = function(c) ESP.Drawing.Healthbar.GradientRGB1 = c; invalidateStyle() end })
healthT:Colorpicker({ Name = "HP G2", Flag = "G2", Color = ESP.Drawing.Healthbar.GradientRGB2, Callback = function(c) ESP.Drawing.Healthbar.GradientRGB2 = c; invalidateStyle() end })
healthT:Colorpicker({ Name = "HP G3", Flag = "G3", Color = ESP.Drawing.Healthbar.GradientRGB3, Callback = function(c) ESP.Drawing.Healthbar.GradientRGB3 = c; invalidateStyle() end })

Section:Toggle({ Name = "Chams", Default = true, callback = function(v) ESP.Drawing.Chams.Enabled = v; invalidateStyle() end })
Section:Toggle({ Name = "Thermal Effect",  Default = true,  callback = function(v) ESP.Drawing.Chams.Thermal = v; invalidateStyle() end })
Section:Toggle({ Name = "Visible Check",   Default = false, callback = function(v) ESP.Drawing.Chams.VisibleCheck = v; invalidateStyle() end })
local roleSection = Tabs.Visuals:Section({ Name = "Character Colors", Side = "Left" })
for _, role in ipairs({"Bleak", "Crew", "Bot"}) do
    roleSection:Label({ Name = role == "Bleak" and "The Bleak" or role }):Colorpicker({ Flag = "RoleColor_" .. role, Color = ROLE_COLORS[role],
        Callback = function(color) ROLE_COLORS[role] = color; invalidateStyle() end })
end

-- ESP preview widget (right side)
Library:ESPPreview(Preview, ESP)

-- Config saving
Library:Configs(Window)
Library.Notifications:Create({ Name = "ESP loaded!", LifeTime = 3 })