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
        Inventory = { Enabled = true, RGB = Color3.fromRGB(221, 223, 222) },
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
local inventory = drawing.Inventory
local lplayer = Players2.LocalPlayer
local TrackedCharacters = {}
local PlayerESP = {}
PlayerESP.__index = PlayerESP

local liveFolder
local liveAddedConnection
local liveRemovedConnection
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
local FOV_SCALE = math.tan(math.rad(40))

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

local function getPlayerForCharacter(character)
    local player = Players2:GetPlayerFromCharacter(character)
    if player then return player end
    local byName = Players2:FindFirstChild(character.Name)
    if byName and byName:IsA("Player") then return byName end
    return nil
end

local function getTeam(character, player)
    if player and player.Team then return player.Team.Name end
    if not character then return nil end
    local team = character:GetAttribute("Team")
    if team == nil then
        local value = character:FindFirstChild("Team")
        if value and value:IsA("ValueBase") then team = value.Value end
    end
    if typeof(team) == "Instance" then return team.Name end
    if type(team) == "string" and team ~= "" then return team end
    if type(team) == "number" then return tostring(team) end
    return nil
end

local function itemName(value)
    if typeof(value) == "Instance" then return value.Name end
    if type(value) == "string" and value ~= "" then return value end
    if type(value) == "number" then return tostring(value) end
    return nil
end

local function getEquipped(character)
    local equipped = character:GetAttribute("Equipped")
    if equipped == nil then
        local child = character:FindFirstChild("Equipped")
        if child then
            if child:IsA("ValueBase") then
                equipped = child.Value
            else
                equipped = child:FindFirstChildWhichIsA("Tool") or child:FindFirstChildWhichIsA("Model")
            end
        end
    end
    if equipped == false or equipped == "" then return "None" end
    local name = itemName(equipped)
    if name then return name end
    local tool = character:FindFirstChildOfClass("Tool")
    return tool and tool.Name or "None"
end

local function getInventory(character)
    local items, seen = {}, {}
    local function add(name)
        if name and name ~= "" and not seen[name] then
            seen[name] = true
            table.insert(items, name)
        end
    end
    for _, child in ipairs(character:GetChildren()) do
        if string.sub(child.Name, 1, 5) == "Gear_" then add(child.Name) end
    end
    local combatGear = character:FindFirstChild("CombatGear")
    local function collect(container)
        for _, child in ipairs(container:GetChildren()) do
            if child:IsA("Folder") then
                if #child:GetChildren() == 0 then add(child.Name) else collect(child) end
            elseif child:IsA("StringValue") or child:IsA("ObjectValue") then
                add(itemName(child.Value) or child.Name)
            else
                add(child.Name)
            end
        end
    end
    if combatGear then collect(combatGear) end
    table.sort(items)
    return table.concat(items, "\n")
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
            Parent = CoreGui2, Name = "ObfHub_GameTestESP", ResetOnSpawn = false,
        })
    end
    return espGui
end

function PlayerESP.new(character, player)
    return setmetatable({
        character = character, player = player, visible = false, styleVersion = -1,
        nextOwnerCheck = 0, nextFriendCheck = 0, nextWeaponCheck = 0,
        nextInventoryCheck = 0, nextHumanoidCheck = 0, lastFade = 0,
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
    e.Inventory = create("TextLabel", {
        Parent = container, Position = UDim2.new(1, 6, 0, 0), Size = UDim2.fromOffset(0, 0),
        AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1,
        Font = Enum.Font.GothamMedium, TextSize = ESP.FontSize, TextColor3 = inventory.RGB,
        TextStrokeTransparency = 0.5, TextStrokeColor3 = BLACK, TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top, Text = "", Visible = false, ZIndex = 3,
    })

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
    e.Name.TextColor3 = names.RGB
    e.Distance.Visible = bottomDistance
    e.Distance.TextColor3 = distances.RGB
    e.Weapon.Visible = weapons.Enabled
    e.Weapon.TextColor3 = weapons.WeaponTextRGB
    e.Weapon.Position = UDim2.new(0.5, 0, 1, bottomDistance and 18 or 8)
    e.Inventory.Visible = inventory.Enabled and self.inventoryText ~= nil and self.inventoryText ~= ""
    e.Inventory.TextColor3 = inventory.RGB
    for _, label in ipairs({e.Name, e.Distance, e.Weapon, e.HealthText, e.Inventory}) do
        label.TextSize = ESP.FontSize
    end

    e.Box.Visible = boxes.Full.Enabled or boxes.Filled.Enabled
    e.BoxOutline.Enabled = boxes.Full.Enabled
    e.BoxOutline.Color = boxes.Full.RGB
    e.BoxOutlineGradient.Enabled = boxes.Full.Enabled and boxes.Gradient
    e.BoxOutlineGradient.Color = style.BoxOutline
    e.BoxGradient.Enabled = boxes.Filled.Enabled and boxes.GradientFill
    e.BoxGradient.Color = style.BoxFill
    e.Box.BackgroundColor3 = boxes.GradientFill and WHITE or boxes.Filled.RGB
    e.Box.BackgroundTransparency = boxes.Filled.Enabled and boxes.Filled.Transparency or 1
    for _, corner in ipairs(e.Corners) do
        corner.Visible = boxes.Corner.Enabled
        corner.BackgroundColor3 = boxes.Corner.RGB
    end

    e.Healthbar.Visible = healthbar.Enabled
    e.BehindHealthbar.Visible = healthbar.Enabled
    e.HealthbarGradient.Enabled = healthbar.Gradient
    e.HealthbarGradient.Color = style.Health
    if not healthbar.Enabled then e.HealthText.Visible = false end

    e.Chams.Enabled = chams.Enabled
    e.Chams.FillColor = chams.FillRGB
    e.Chams.OutlineColor = chams.OutlineRGB
    e.Chams.DepthMode = chams.VisibleCheck and Enum.HighlightDepthMode.Occluded or Enum.HighlightDepthMode.AlwaysOnTop
    self.healthFactor = nil
    self.healthAvailable = nil
    self.lastChamsAlpha = nil
    self.styleVersion = styleVersion
end

function PlayerESP:Check()
    local character = self.character
    if character.Parent ~= liveFolder or character == lplayer.Character or character.Name == lplayer.Name then return nil end
    if frame.now >= self.nextOwnerCheck then
        self.nextOwnerCheck = frame.now + 1
        local player = getPlayerForCharacter(character)
        if player ~= self.player then
            self.player = player
            self.isFriend = nil
            self.friendCheckPending = false
            self.nextFriendCheck = 0
            self.nameVersion = nil
        end
    end
    if self.player == lplayer then return nil end
    if frame.localTeam and getTeam(character, self.player) == frame.localTeam then return nil end

    local root = self.rootpart
    if not root or root.Parent ~= character or (self.rootIsFallback and frame.now >= self.nextRootRefresh) then
        local primary = character:FindFirstChild("HumanoidRootPart")
        root = primary or character:FindFirstChild("Torso") or character:FindFirstChild("UpperTorso") or character.PrimaryPart or character:FindFirstChild("Head")
        self.rootpart = root
        self.rootIsFallback = primary == nil
        self.nextRootRefresh = frame.now + 0.2
    end
    if not root or not root:IsA("BasePart") then return nil end
    local humanoid = self.humanoid
    if (humanoid and humanoid.Parent ~= character) or (not humanoid and frame.now >= self.nextHumanoidCheck) then
        humanoid = character:FindFirstChildOfClass("Humanoid")
        self.humanoid = humanoid
        self.nextHumanoidCheck = frame.now + 0.5
    end
    local health = humanoid and humanoid.Health or character:GetAttribute("Health")
    local maxHealth = humanoid and humanoid.MaxHealth or character:GetAttribute("MaxHealth")
    if type(health) == "number" and health <= 0 then return nil end

    local position = root.Position
    local distance = (position - frame.cameraPosition).Magnitude / 3.5714285714
    if distance > ESP.MaxDistance then return nil end
    local screen, onScreen = frame.camera:WorldToScreenPoint(position)
    if not onScreen or screen.Z <= 0 then return nil end
    return root, screen, distance, health, maxHealth
end

function PlayerESP:UpdateName(distance)
    local player = self.player
    if player and ESP.Options.Friendcheck and player.Name ~= SPECIAL_NAME
        and not self.friendCheckPending and frame.now >= self.nextFriendCheck then
        self.friendCheckPending = true
        self.nextFriendCheck = frame.now + 60
        task.spawn(function()
            local ok, isFriend = pcall(lplayer.IsFriendsWith, lplayer, player.UserId)
            if TrackedCharacters[self.character] == self and self.player == player then
                if ok then self.isFriend = isFriend end
                self.friendCheckPending = false
            end
        end)
    end

    local friend = player ~= nil and ESP.Options.Friendcheck and self.isFriend == true
    local nameDistance = distances.Enabled and distances.Position == "Text" and math.floor(distance) or nil
    local playerName = player and player.Name or self.character.Name
    if self.nameVersion == styleVersion and self.nameFriend == friend and self.nameDistance == nameDistance and self.nameText == playerName then return end
    self.nameVersion, self.nameFriend, self.nameDistance, self.nameText = styleVersion, friend, nameDistance, playerName
    local suffix = nameDistance and string.format(" [%d]", nameDistance) or ""
    if not player then
        self.elements.Name.Text = string.format('(<font color="rgb(255, 170, 0)">BOT</font>) %s%s', playerName, suffix)
    elseif playerName == SPECIAL_NAME then
        self.elements.Name.Text = string.format('(<font color="rgb(255, 0, 242)">ObfHub</font>) %s%s', playerName, suffix)
    elseif friend then
        local c = ESP.Options.FriendcheckRGB
        self.elements.Name.Text = string.format('(<font color="rgb(%d, %d, %d)">F</font>) %s%s', math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255), playerName, suffix)
    else
        self.elements.Name.Text = string.format('(<font color="rgb(255, 0, 0)">E</font>) %s%s', playerName, suffix)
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
    e.Inventory.TextTransparency = fade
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
    local root, screen, distance, health, maxHealth = self:Check()
    if not root then self:HideAll(); return end
    if not self.container then self:CreateElements() end
    if self.styleVersion ~= styleVersion then self:ApplyStyle() end
    local e = self.elements

    if not self.visible then
        self.visible = true
        self.container.Visible = true
        e.Chams.Enabled = chams.Enabled
    end

    local scale = root.Size.Y * frame.projectionScale / screen.Z
    local width, height = math.max(1, math.round(3 * scale)), math.max(1, math.round(4.5 * scale))
    local x, y = math.round(screen.X - width / 2), math.round(screen.Y - height / 2)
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

    local showHealth = healthbar.Enabled and type(health) == "number" and type(maxHealth) == "number" and maxHealth > 0
    if self.healthAvailable ~= showHealth then
        self.healthAvailable = showHealth
        e.Healthbar.Visible = showHealth
        e.BehindHealthbar.Visible = showHealth
        if not showHealth then e.HealthText.Visible = false end
        self.healthFactor = nil
    end
    if showHealth then self:UpdateHealth(health, maxHealth) end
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
        local text = getEquipped(self.character)
        if self.weaponText ~= text then
            self.weaponText = text
            e.Weapon.Text = text
        end
    end
    if inventory.Enabled and frame.now >= self.nextInventoryCheck then
        self.nextInventoryCheck = frame.now + 0.35
        local text = getInventory(self.character)
        if self.inventoryText ~= text then
            self.inventoryText = text
            e.Inventory.Text = text
            e.Inventory.Visible = text ~= ""
        end
    end
    self:UpdateFade(distance)
end

function PlayerESP:Destroy()
    if self.elements then self.elements.Chams:Destroy() end
    if self.container then self.container:Destroy() end
end

local function trackCharacter(character)
    if not character:IsA("Model") or character == lplayer.Character or character.Name == lplayer.Name then return end
    if not TrackedCharacters[character] then
        local player = getPlayerForCharacter(character)
        if player ~= lplayer then TrackedCharacters[character] = PlayerESP.new(character, player) end
    end
end

local function untrackCharacter(character)
    local esp = TrackedCharacters[character]
    if esp then
        TrackedCharacters[character] = nil
        esp:Destroy()
    end
end

local function bindLive(folder)
    if liveFolder == folder then return end
    if liveAddedConnection then liveAddedConnection:Disconnect(); liveAddedConnection = nil end
    if liveRemovedConnection then liveRemovedConnection:Disconnect(); liveRemovedConnection = nil end
    for _, esp in pairs(TrackedCharacters) do esp:Destroy() end
    table.clear(TrackedCharacters)
    liveFolder = folder
    if folder then
        liveAddedConnection = folder.ChildAdded:Connect(trackCharacter)
        liveRemovedConnection = folder.ChildRemoved:Connect(untrackCharacter)
        for _, character in ipairs(folder:GetChildren()) do trackCharacter(character) end
    end
end

local function setESPEnabled(enabled)
    ESP.Enabled = enabled
    if not enabled then
        for _, esp in pairs(TrackedCharacters) do esp:HideAll() end
    end
end

Library:Connection(Workspace2.ChildAdded, function(child)
    if child.Name == "Live" then bindLive(child) end
end)
Library:Connection(Workspace2.ChildRemoved, function(child)
    if child == liveFolder then bindLive(Workspace2:FindFirstChild("Live")) end
end)
bindLive(Workspace2:FindFirstChild("Live"))

Library:Connection(RunService2.RenderStepped, function(dt)
    if not ESP.Enabled or not ESP.AutoStep then return end
    local camera = Workspace2.CurrentCamera
    if not camera then
        for _, esp in pairs(TrackedCharacters) do esp:HideAll() end
        return
    end
    refreshStyle()
    frame.now = tick()
    frame.camera = camera
    frame.cameraPosition = camera.CFrame.Position
    frame.projectionScale = camera.ViewportSize.Y * FOV_SCALE / (2 * math.tan(math.rad(camera.FieldOfView / 2)))
    frame.localTeam = ESP.TeamCheck and getTeam(lplayer.Character, lplayer) or nil
    frame.chamsAlpha = chams.Thermal and math.max(0, math.atan(math.sin(frame.now * 2)) * 2 / math.pi) or 1
    if boxes.Animate and ((boxes.Full.Enabled and boxes.Gradient) or (boxes.Filled.Enabled and boxes.GradientFill)) then
        rotationAngle += dt * boxes.RotationSpeed * math.cos(math.pi / 4 * frame.now - math.pi / 2)
    else
        rotationAngle = -45
    end
    frame.rotation = rotationAngle
    for _, esp in pairs(TrackedCharacters) do esp:Step() end
end)

local unloadLibrary = Library.Unload
function Library:Unload()
    bindLive(nil)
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
Section:Toggle({ Name = "Show Inventory", Flag = "GameTest_Inventory", Default = true, Callback = function(v) inventory.Enabled = v; invalidateStyle() end })

local healthT = Section:Toggle({ Name = "Healthbar", Default = true, callback = function(v) ESP.Drawing.Healthbar.Enabled = v; invalidateStyle() end })
Section:Toggle({ Name = "Healthbar Text",  Default = true,  callback = function(v) ESP.Drawing.Healthbar.HealthText = v; invalidateStyle() end })
healthT:Colorpicker({ Name = "HP G1", Flag = "G1", Color = ESP.Drawing.Healthbar.GradientRGB1, Callback = function(c) ESP.Drawing.Healthbar.GradientRGB1 = c; invalidateStyle() end })
healthT:Colorpicker({ Name = "HP G2", Flag = "G2", Color = ESP.Drawing.Healthbar.GradientRGB2, Callback = function(c) ESP.Drawing.Healthbar.GradientRGB2 = c; invalidateStyle() end })
healthT:Colorpicker({ Name = "HP G3", Flag = "G3", Color = ESP.Drawing.Healthbar.GradientRGB3, Callback = function(c) ESP.Drawing.Healthbar.GradientRGB3 = c; invalidateStyle() end })

local chamsT = Section:Toggle({ Name = "Chams", Default = true, callback = function(v) ESP.Drawing.Chams.Enabled = v; invalidateStyle() end })
Section:Toggle({ Name = "Thermal Effect",  Default = true,  callback = function(v) ESP.Drawing.Chams.Thermal = v; invalidateStyle() end })
Section:Toggle({ Name = "Visible Check",   Default = false, callback = function(v) ESP.Drawing.Chams.VisibleCheck = v; invalidateStyle() end })
chamsT:Colorpicker({ Name = "Outline", Flag = "ChamsO", Color = ESP.Drawing.Chams.OutlineRGB, Callback = function(c) ESP.Drawing.Chams.OutlineRGB = c; invalidateStyle() end })
chamsT:Colorpicker({ Name = "Fill",    Flag = "ChamsF", Color = ESP.Drawing.Chams.FillRGB,    Callback = function(c) ESP.Drawing.Chams.FillRGB    = c; invalidateStyle() end })

-- ESP preview widget (right side)
Library:ESPPreview(Preview, ESP)

-- Config saving
Library:Configs(Window)
Library.Notifications:Create({ Name = "GameTest loaded!", LifeTime = 3 })