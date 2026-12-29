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
local InputService2 = cloneref(game:GetService("UserInputService"))
local GuiService2 = cloneref(game:GetService("GuiService"))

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
        Weapons   = { Enabled = true, ShowIcons = false, WeaponTextRGB = Color3.fromRGB(0, 207, 255) },
        Inventory = { Enabled = true },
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
local lootConfig = {
    Enabled = false, MaxDistance = 150, ShowDistance = true, ShowIcons = true, SmartLoot = false,
    Categories = {Weapons = true, Ammo = true, Gear = true, Attachments = true, Medical = true, Throwables = true, Other = true},
}
local supplyCrates = {Enabled = true, MaxDistance = 1500}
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
local BOT_CHAMS = Color3.fromRGB(255, 255, 0)
local LEVEL_COLORS = { [1] = "rgb(0, 255, 0)", [2] = "rgb(255, 255, 0)", [3] = "rgb(255, 0, 0)" }
local inventoryPanel = {Rows = {}, NextRefresh = 0}
local getInventoryItemArtwork
local HEALTH_COLORS = {
    Color3.fromRGB(255, 0, 0), Color3.fromRGB(255, 170, 0),
    Color3.fromRGB(255, 255, 0), Color3.fromRGB(0, 255, 0),
}
local styleVersion = 0
local style = {Version = -1}
local espGui
local frame = {}
local visibilityParams = RaycastParams.new()
visibilityParams.FilterType = Enum.RaycastFilterType.Exclude
visibilityParams.IgnoreWater = true
local visibilityCamera, visibilityCharacter, visibilityLiveCharacter
local VISIBILITY_INTERVAL = 0.12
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

local function updateVisibilityFilter(camera)
    local character = lplayer.Character
    local liveCharacter = liveFolder and liveFolder:FindFirstChild(lplayer.Name)
    if visibilityCamera == camera and visibilityCharacter == character and visibilityLiveCharacter == liveCharacter then return end
    visibilityCamera, visibilityCharacter, visibilityLiveCharacter = camera, character, liveCharacter
    local excluded = {camera}
    if character then table.insert(excluded, character) end
    if liveCharacter and liveCharacter ~= character then table.insert(excluded, liveCharacter) end
    visibilityParams.FilterDescendantsInstances = excluded
end

local function clearLineTo(character, position)
    local direction = position - frame.cameraPosition
    if direction.Magnitude <= 0.001 then return true end
    local hit = Workspace2:Raycast(frame.cameraPosition, direction, visibilityParams)
    return hit == nil or hit.Instance:IsDescendantOf(character)
end

local function characterVisible(character, root)
    if clearLineTo(character, root.Position) then return true end
    local head = character:FindFirstChild("Head")
    return head ~= nil and head ~= root and head:IsA("BasePart") and clearLineTo(character, head.Position)
end

local function getPlayerForCharacter(character)
    local player = Players2:GetPlayerFromCharacter(character)
    if player then return player end
    local byName = Players2:FindFirstChild(character.Name)
    if byName and byName:IsA("Player") then return byName end
    return nil
end

local function getTeamId(character)
    if not character then return nil end
    local teamId = character:GetAttribute("TeamId")
    if type(teamId) == "string" then teamId = tonumber(teamId) end
    if type(teamId) == "number" and teamId > 0 then return teamId end
    return nil
end

local function getLocalCharacter()
    local character = lplayer.Character
    if liveFolder and (not character or character.Parent ~= liveFolder) then
        character = liveFolder:FindFirstChild(lplayer.Name) or character
    end
    return character
end

local function getLocalTeamId()
    return getTeamId(getLocalCharacter())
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

local ARMOR_KINDS = {"Backpack", "Helmet", "Vest"}

local function validLevel(value)
    local level = tonumber(value)
    if level and LEVEL_COLORS[level] then return level end
    return nil
end

local function armorIdentity(name)
    if type(name) ~= "string" then return nil end
    local lower = name:lower()
    local isGear = lower:sub(1, 5) == "gear_"
    local normalized = lower:gsub("[%s_%-]", ""):gsub("^gear", "")
    for _, kind in ipairs(ARMOR_KINDS) do
        local prefix = kind:lower()
        if normalized:sub(1, #prefix) == prefix then
            local rest = normalized:sub(#prefix + 1)
            local recognized = isGear or rest == "" or rest:match("^[123]") or rest:match("^skin") or rest:match("^level") or rest:match("^tier")
            if recognized then
                local level = rest:match("^([123])$") or rest:match("^([123])%D")
                    or rest:match("level([123])%D") or rest:match("level([123])$")
                    or rest:match("tier([123])%D") or rest:match("tier([123])$")
                    or rest:match(prefix .. "([123])$")
                    or lower:match("[_%-]lv?([123])$") or lower:match("[_%-]([123])$")
                return kind, validLevel(level)
            end
        end
    end
    return nil
end

local function readField(instance, field)
    if not instance then return nil end
    local value = instance:GetAttribute(field)
    if value ~= nil then return value end
    local child = instance:FindFirstChild(field)
    if child and child:IsA("ValueBase") then return child.Value end
    return nil
end

local function levelFromValue(value, kind)
    if type(value) == "number" or type(value) == "string" then
        local level = validLevel(value)
        if level then return level end
    end
    if typeof(value) == "Instance" then value = value.Name end
    local itemKind, level = armorIdentity(value)
    if itemKind == kind then return level end
    return nil
end

local function modelGearLevel(item, kind)
    if not item then return nil end
    if item:IsA("ValueBase") then
        local level = levelFromValue(item.Value, kind)
        if level then return level end
        if item:IsA("ObjectValue") and item.Value then item = item.Value end
    end
    for _, field in ipairs({"Level", "Tier", "GearLevel", "ItemLevel", "ItemId", "BaseItem", "BaseItemId"}) do
        local level = levelFromValue(readField(item, field), kind)
        if level then return level end
    end
    return nil
end

local function slotGearLevel(container, kind)
    for _, field in ipairs({kind .. "Level", kind .. "Tier", kind .. "Id", kind .. "Item", kind}) do
        local level = levelFromValue(readField(container, field), kind)
        if level then return level end
    end
    return nil
end

local function getInventory(character)
    local items, seen, equippedGear = {}, {}, {}
    local function add(name, item)
        if not name or name == "" then return end
        local kind, namedLevel = armorIdentity(name)
        if kind then
            local entry = equippedGear[kind]
            if not entry then entry = {}; equippedGear[kind] = entry end
            entry.Level = entry.Level or modelGearLevel(item, kind) or namedLevel
            return
        end
        if not seen[name] then
            seen[name] = true
            table.insert(items, name)
        end
    end
    for _, child in ipairs(character:GetChildren()) do
        if child.Name:sub(1, 5) == "Gear_" then add(child.Name, child) end
    end
    local combatGear = character:FindFirstChild("CombatGear")
    local function collect(container)
        for _, child in ipairs(container:GetChildren()) do
            if child:IsA("Folder") then
                if child.Name:sub(1, 5) == "Gear_" or #child:GetChildren() == 0 then add(child.Name, child) end
                collect(child)
            elseif child:IsA("StringValue") or child:IsA("ObjectValue") then
                if armorIdentity(child.Name) then
                    add(child.Name, child)
                else
                    add(itemName(child.Value) or child.Name, child)
                end
            else
                add(child.Name, child)
            end
        end
    end
    if combatGear then collect(combatGear) end
    for _, kind in ipairs(ARMOR_KINDS) do
        local entry = equippedGear[kind]
        local level = entry and entry.Level or slotGearLevel(character, kind) or slotGearLevel(combatGear, kind)
        if entry or level then
            table.insert(items, kind .. (level and tostring(level) or ""))
        end
    end
    table.sort(items)
    return items
end

local LOOT_GROUPS = {
    Weapons = {"HK416", "AKM", "BerylM762", "SCARL", "M16A4", "SKS", "Mini14", "SLR", "VSS", "Kar98k", "M24", "UMP45", "Vector", "MicroUZI", "Tommy", "M249", "S1897", "S686", "S12K", "DBS", "P92", "P18C", "R1895", "Pan", "Machete", "Crowbar", "Sickle", "Crossbow", "FlareGun", "AWM", "Mk14", "Groza", "AUG"},
    Ammo = {"Ammo_556", "Ammo_762", "Ammo_9mm", "Ammo_45", "Ammo_12g", "Ammo_300", "Ammo_57", "Ammo_50", "Bolt_Crossbow", "FlareRound"},
    Gear = {"Helmet1", "Helmet2", "Helmet3", "Vest1", "Vest2", "Vest3", "Backpack1", "Backpack2", "Backpack3", "Ghillie"},
    Medical = {"Bandage", "FirstAid", "MedKit", "EnergyDrink", "Painkiller", "Adrenaline"},
    Throwables = {"Frag", "Smoke", "Stun", "Molotov"},
    Attachments = {"RedDot", "Holo", "Canted", "Scope2x", "Scope3x", "Scope4x", "Scope6x", "Scope8x", "Scope15x", "Comp_AR", "FlashHider_AR", "Suppressor_AR", "Comp_SMG", "FlashHider_SMG", "Suppressor_SMG", "Comp_SR", "FlashHider_SR", "Suppressor_SR", "MuzzleBrake", "Choke", "Duckbill", "VerticalGrip", "AngledGrip", "HalfGrip", "ThumbGrip", "LightGrip", "TiltedGrip", "Laser", "TacticalStock", "HeavyStock", "CheekPad", "BulletLoops", "ExtMag_AR", "QuickMag_AR", "ExtQuickMag_AR", "ExtMag_SMG", "QuickMag_SMG", "ExtQuickMag_SMG", "ExtMag_SR", "QuickMag_SR", "ExtQuickMag_SR"},
    Other = {"GasCan"},
}
local LOOT_CATEGORY = {}
for category, items in pairs(LOOT_GROUPS) do
    for _, name in ipairs(items) do LOOT_CATEGORY[name] = category end
end
local LOOT_NAMES = {
    BerylM762 = "Beryl M762", SCARL = "SCAR-L", Mini14 = "Mini 14", MicroUZI = "Micro UZI", Tommy = "Tommy Gun",
    Ammo_556 = "5.56mm Ammo", Ammo_762 = "7.62mm Ammo", Ammo_9mm = "9mm Ammo", Ammo_45 = ".45 ACP Ammo",
    Ammo_12g = "12 Gauge Ammo", Ammo_300 = ".300 Magnum Ammo", Ammo_57 = "5.7mm Ammo", Ammo_50 = ".50 Cal Ammo",
    Bolt_Crossbow = "Crossbow Bolt", FlareRound = "Flare Round", FlareGun = "Flare Gun",
    FirstAid = "First Aid Kit", MedKit = "Med Kit", EnergyDrink = "Energy Drink", Adrenaline = "Adrenaline Syringe",
    RedDot = "Red Dot", Holo = "Holographic Sight", Canted = "Canted Sight", Ghillie = "Ghillie Suit",
    Frag = "Frag Grenade", Smoke = "Smoke Grenade", Stun = "Stun Grenade", Molotov = "Molotov Cocktail", GasCan = "Gas Can",
}
local ATTACHMENT_NAMES = {
    Comp = "Compensator", FlashHider = "Flash Hider", Suppressor = "Suppressor",
    ExtMag = "Extended Magazine", QuickMag = "Quickdraw Magazine", ExtQuickMag = "Extended Quickdraw Magazine",
}
local function lootCategory(name)
    if LOOT_CATEGORY[name] then return LOOT_CATEGORY[name] end
    if name:sub(1, 5) == "Gear_" or armorIdentity(name) then return "Gear" end
    if name:sub(1, 5) == "Ammo_" then return "Ammo" end
    return "Other"
end

local function friendlyItemName(name)
    if LOOT_NAMES[name] then return LOOT_NAMES[name] end
    local scope = name:match("^Scope(%d+x)$")
    if scope then return scope .. " Scope" end
    local attachment, weaponClass = name:match("^(.-)_([A-Z]+)$")
    if attachment and ATTACHMENT_NAMES[attachment] then
        return weaponClass .. " " .. ATTACHMENT_NAMES[attachment]
    end
    local ammo = name:match("^Ammo_(.+)$")
    if ammo then return ammo .. " Ammo" end
    if LOOT_CATEGORY[name] == "Weapons" then return name end
    return name:gsub("_", " "):gsub("(%l)(%u)", "%1 %2")
end

local function escapeRichText(text)
    return text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
end

local function formatInventoryItem(name)
    local base, level = armorIdentity(name)
    if not base then
        local gear = name:match("^Gear_(.+)$")
        if not gear then return escapeRichText(friendlyItemName(name)) end
        base, level = gear:match("^(.-)(%d+)$")
        base = base or gear
        base = base:gsub("_[Ss]kin.*$", "")
    end
    base = base:gsub("_", " "):gsub("(%l)(%u)", "%1 %2"):gsub("%s+$", "")
    if not level then return escapeRichText(base) end
    local color = LEVEL_COLORS[tonumber(level)]
    if color then
        return string.format('%s <font color="%s">%s</font>', escapeRichText(base), color, tostring(level))
    end
    return escapeRichText(base) .. " " .. tostring(level)
end

local function create(class, properties)
    local instance = Instance.new(class)
    for property, value in pairs(properties) do
        if property ~= "Parent" then instance[property] = value end
    end
    instance.Parent = properties.Parent
    return instance
end

local INVENTORY_HEADER = 24
local INVENTORY_TARGET = 22
local INVENTORY_ROW = 25
local INVENTORY_MAX_ROWS = 8
local THEME_ACCENT = Color3.fromRGB(255, 0, 242)
local THEME_TEXT = Color3.fromRGB(221, 223, 222)

local function createInventoryPanel()
    local gui = create("ScreenGui", {
        Parent = CoreGui2, Name = "ObfHub_InventoryView", IgnoreGuiInset = true,
        ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        DisplayOrder = 999998, Enabled = inventory.Enabled,
    })
    local holder = create("Frame", {
        Parent = gui, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
        Size = UDim2.fromOffset(220, INVENTORY_HEADER + INVENTORY_TARGET + INVENTORY_ROW + 10),
        BorderSizePixel = 0, BackgroundColor3 = BLACK,
    })
    Library:Themify(holder, "window_outline", "BackgroundColor3")
    local inline = create("Frame", {
        Parent = holder, Position = UDim2.fromOffset(1, 1), Size = UDim2.new(1, -2, 1, -2),
        BorderSizePixel = 0, BackgroundColor3 = Color3.fromRGB(25, 27, 27),
    })
    Library:Themify(inline, "inline", "BackgroundColor3")
    local background = create("Frame", {
        Parent = inline, Position = UDim2.fromOffset(1, 1), Size = UDim2.new(1, -2, 1, -2),
        BorderSizePixel = 0, BackgroundColor3 = Color3.fromRGB(17, 19, 19), ClipsDescendants = true,
    })
    Library:Themify(background, "background", "BackgroundColor3")
    local accent = create("Frame", {
        Parent = background, Size = UDim2.new(0, 2, 1, 0), BorderSizePixel = 0,
        BackgroundColor3 = THEME_ACCENT, ZIndex = 5,
    })
    Library:Themify(accent, "accent", "BackgroundColor3")
    local header = create("Frame", {
        Parent = background, Size = UDim2.new(1, 0, 0, INVENTORY_HEADER), Active = true,
        BackgroundColor3 = Color3.fromRGB(20, 23, 22), BorderSizePixel = 0, ZIndex = 6,
    })
    Library:Themify(header, "visible_backgrounds", "BackgroundColor3")
    local title = create("TextLabel", {
        Parent = header, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        Font = Enum.Font.Code, TextSize = 12, TextColor3 = THEME_TEXT, Text = "INVENTORY", ZIndex = 7,
    })
    Library:Themify(title, "text_color", "TextColor3")
    local separator = create("Frame", {
        Parent = background, Position = UDim2.fromOffset(3, INVENTORY_HEADER),
        Size = UDim2.new(1, -6, 0, 1), BackgroundColor3 = THEME_ACCENT,
        BackgroundTransparency = 0.65, BorderSizePixel = 0, ZIndex = 6,
    })
    Library:Themify(separator, "accent", "BackgroundColor3")
    local targetLabel = create("TextLabel", {
        Parent = background, Position = UDim2.fromOffset(9, INVENTORY_HEADER + 1),
        Size = UDim2.new(1, -18, 0, INVENTORY_TARGET), BackgroundTransparency = 1,
        Font = Enum.Font.Code, TextSize = 12, TextColor3 = THEME_TEXT, Text = "No target",
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6,
    })
    Library:Themify(targetLabel, "text_color", "TextColor3")
    local scroll = create("ScrollingFrame", {
        Parent = background, Position = UDim2.fromOffset(0, INVENTORY_HEADER + INVENTORY_TARGET + 3),
        Size = UDim2.new(1, 0, 0, INVENTORY_ROW + 2), CanvasSize = UDim2.fromOffset(0, INVENTORY_ROW + 2),
        ScrollBarThickness = 2, ScrollBarImageColor3 = THEME_ACCENT,
        BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 6,
    })
    Library:Themify(scroll, "accent", "ScrollBarImageColor3")
    inventoryPanel.Gui, inventoryPanel.Holder, inventoryPanel.TargetLabel, inventoryPanel.Scroll = gui, holder, targetLabel, scroll

    local dragInput, dragStart, startPosition
    Library:Connection(header.InputBegan, function(input)
        if inventoryPanel.Dragging then return end
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
        dragInput = input
        inventoryPanel.Dragging = true
        dragStart = input.UserInputType == Enum.UserInputType.Touch
            and Vector2.new(input.Position.X, input.Position.Y) or InputService2:GetMouseLocation()
        startPosition = holder.AbsolutePosition
    end)
    Library:Connection(InputService2.InputChanged, function(input)
        if not dragInput or not inventoryPanel.Dragging then return end
        local pointer
        if dragInput.UserInputType == Enum.UserInputType.Touch then
            if input ~= dragInput then return end
            pointer = Vector2.new(input.Position.X, input.Position.Y)
        elseif input.UserInputType == Enum.UserInputType.MouseMovement then
            pointer = InputService2:GetMouseLocation()
        else
            return
        end
        local camera = Workspace2.CurrentCamera
        if not camera then return end
        local viewport = camera.ViewportSize
        local position = startPosition + (pointer - dragStart)
        holder.AnchorPoint = Vector2.new(0, 0)
        holder.Position = UDim2.fromOffset(
            math.clamp(position.X, 0, math.max(0, viewport.X - holder.AbsoluteSize.X)),
            math.clamp(position.Y, 0, math.max(0, viewport.Y - holder.AbsoluteSize.Y))
        )
    end)
    Library:Connection(InputService2.InputEnded, function(input)
        if not dragInput then return end
        if input == dragInput or (dragInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseButton1) then
            dragInput = nil
            inventoryPanel.Dragging = false
            inventoryPanel.NextRefresh = 0
        end
    end)
end

local function setInventoryEnabled(enabled)
    inventory.Enabled = enabled
    if inventoryPanel.Gui then inventoryPanel.Gui.Enabled = enabled end
    inventoryPanel.Dragging = false
    inventoryPanel.Target = nil
    inventoryPanel.Signature = nil
    inventoryPanel.NextRefresh = 0
end

local function updateInventoryPanel(target, now)
    local panel = inventoryPanel
    if not inventory.Enabled or not panel.Gui or panel.Dragging then return end
    local targetName = target and (target.player and target.player.Name or "[BOT] " .. target.character.Name) or "No target"
    if panel.Target ~= target or panel.TargetLabel.Text ~= targetName then
        panel.Target = target
        panel.TargetLabel.Text = targetName
        panel.NextRefresh = 0
        panel.Signature = nil
        panel.Scroll.CanvasPosition = Vector2.new(0, 0)
    end
    if now < panel.NextRefresh then return end
    panel.NextRefresh = now + 0.3
    local items = target and getInventory(target.character) or {}
    local signature = table.concat(items, "\0")
    local contentsChanged = panel.Signature ~= signature
    panel.Signature = signature
    local count = math.max(1, #items)
    for index = 1, count do
        local row = panel.Rows[index]
        if not row then
            local holder = create("Frame", {
                Parent = panel.Scroll, Size = UDim2.new(1, 0, 0, INVENTORY_ROW),
                Position = UDim2.fromOffset(0, (index - 1) * INVENTORY_ROW), BackgroundTransparency = 1, ZIndex = 7,
            })
            local text = create("TextLabel", {
                Parent = holder, BackgroundTransparency = 1,
                Font = Enum.Font.Code, TextSize = 12, TextColor3 = panel.TargetLabel.TextColor3,
                TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
                RichText = true, ZIndex = 7,
            })
            Library:Themify(text, "text_color", "TextColor3")
            local icon = create("ImageLabel", {
                Parent = holder, Position = UDim2.new(0, 8, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
                Size = UDim2.fromOffset(25, 21), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit,
                Visible = false, ZIndex = 7,
            })
            row = {Holder = holder, Text = text, Icon = icon}
            panel.Rows[index] = row
        end
        local item = items[index]
        local artwork = item and getInventoryItemArtwork(item)
        local hasArtwork = artwork ~= nil
        if row.Artwork ~= artwork then
            row.Artwork = artwork
            if artwork then
                row.Icon.Image = artwork.Image
                row.Icon.ImageRectOffset = artwork.Offset
                row.Icon.ImageRectSize = artwork.Size
            end
            row.Icon.Visible = hasArtwork
        end
        if contentsChanged or row.HasArtwork ~= hasArtwork then
            row.HasArtwork = hasArtwork
            local inset = hasArtwork and 39 or 9
            row.Text.Position = UDim2.fromOffset(inset, 0)
            row.Text.Size = UDim2.new(1, -inset - 8, 1, 0)
            row.Text.Text = item and formatInventoryItem(item) or (target and "Empty inventory" or "-")
            row.Holder.Visible = true
        end
    end
    if not contentsChanged then return end
    for index = count + 1, #panel.Rows do panel.Rows[index].Holder.Visible = false end
    local height = math.min(count, INVENTORY_MAX_ROWS) * INVENTORY_ROW + 2
    panel.Scroll.Size = UDim2.new(1, 0, 0, height)
    panel.Scroll.CanvasSize = UDim2.fromOffset(0, count * INVENTORY_ROW + 2)
    panel.Holder.Size = UDim2.fromOffset(220, INVENTORY_HEADER + INVENTORY_TARGET + height + 8)
end

local function inventoryPanelVisible()
    return inventory.Enabled and inventoryPanel.Gui ~= nil and inventoryPanel.Gui.Enabled
end

local function inventoryAimPoint(camera)
    local inset = GuiService2:GetGuiInset()
    return camera.ViewportSize * 0.5 - inset
end

-- Cull and sort loot periodically. Project the remaining markers each rendered frame.
local lootFolder, lootAddedConnection, lootRemovedConnection, lootGui, lastLootCamera
local crateFolder, crateAddedConnection, crateRemovedConnection
local trackedLoot = {}
local nearbyLoot = {}
local nextLootRefresh = 0
local lootTrackOrder = 0
local LOOT_REFRESH_INTERVAL = 0.1
local STUDS_PER_METER = 3.5714285714
local LOOT_LABEL_HEIGHT = 34
local LOOT_LABEL_PADDING = 2
local LOOT_ICON_WIDTH = 34
local LOOT_ICON_SLOT = 38
local LOOT_DISTANCE_WIDTH = 39
local LOOT_NAME_LIMIT = 135
local LOOT_FONT = Enum.Font.GothamMedium
local LOOT_TEXT_SIZE = 12
local lootTextService = game:GetService("TextService")
local LOOT_HELPERS = {LootGlow = true, LootHighlight = true}
local MAX_LOOT_PREVIEWS = 24
local MAX_NEW_LOOT_PREVIEWS = 4
local LOOT_ICON_SIZE = UDim2.fromOffset(LOOT_ICON_WIDTH, LOOT_ICON_WIDTH)
local LOOT_ICON_POSITION = UDim2.new(0, 0, 0.5, 0)
local LOOT_ICON_ANCHOR = Vector2.new(0, 0.5)
local PREVIEW_FOV = 35
local PREVIEW_VIEW = Vector3.new(1, 0.75, 1).Unit
local PREVIEW_LIGHT = Vector3.new(-1, -1, -1)
local PREVIEW_AMBIENT = Color3.fromRGB(185, 185, 185)
local previewCandidates = {}
local activePreviews = {}
local previewPass = 0
local lootArtwork = {}
local lootArtworkQueue = {}
local lootArtworkWorkerRunning = false
local lootArtworkStopped = false
local lootIconNames = {}
local ambiguousLootIconNames = {}

local function lootIconKey(text)
    return (text:gsub("<[^>]*>", ""):lower():gsub("[^%w]", ""))
end

local function registerLootIconName(name, itemId)
    local key = lootIconKey(name)
    if key == "" or ambiguousLootIconNames[key] then return end
    if lootIconNames[key] and lootIconNames[key] ~= itemId then
        lootIconNames[key] = nil
        ambiguousLootIconNames[key] = true
    else
        lootIconNames[key] = itemId
    end
end

for itemId, category in pairs(LOOT_CATEGORY) do
    local displayName = friendlyItemName(itemId)
    registerLootIconName(itemId, itemId)
    registerLootIconName(displayName, itemId)
    if category == "Ammo" then
        registerLootIconName((displayName:gsub(" Ammo$", "")), itemId)
    end
end

local function getLootItemId(model)
    local itemId = model:GetAttribute("ItemId") or model:GetAttribute("ItemID")
    if type(itemId) == "string" and itemId ~= "" then return itemId end
    local name = model.Name
    local gearType, level = armorIdentity(name)
    if gearType and level then return gearType .. tostring(level) end
    return lootIconNames[lootIconKey(name)] or name
end

local SMART_LOOT_TARGETS = {
    Bandage = 5, FirstAid = 2, MedKit = 1, EnergyDrink = 2, Painkiller = 2, Adrenaline = 1,
    Ammo_556 = 60, Ammo_762 = 60, Ammo_9mm = 50, Ammo_45 = 50, Ammo_12g = 12,
    Ammo_300 = 10, Ammo_57 = 50, Ammo_50 = 10, Bolt_Crossbow = 5, FlareRound = 1,
}
local SMART_GUNS = {}
local function addSmartGuns(slot, tier, ammo, ids)
    local rule = {Slot = slot, Tier = tier, Ammo = ammo}
    for _, id in ipairs(ids) do SMART_GUNS[id] = rule end
end
addSmartGuns("Primary", 3, "Ammo_556", {"AUG", "M249"})
addSmartGuns("Primary", 3, "Ammo_762", {"Groza", "Mk14"})
addSmartGuns("Primary", 3, "Ammo_300", {"AWM"})
addSmartGuns("Primary", 2, "Ammo_556", {"HK416", "SCARL", "Mini14"})
addSmartGuns("Primary", 2, "Ammo_762", {"AKM", "BerylM762", "SKS", "SLR", "Kar98k", "M24"})
addSmartGuns("Primary", 2, "Ammo_12g", {"DBS", "S12K"})
addSmartGuns("Primary", 1, "Ammo_556", {"M16A4"})
addSmartGuns("Primary", 1, "Ammo_9mm", {"Vector", "MicroUZI", "VSS"})
addSmartGuns("Primary", 1, "Ammo_45", {"UMP45", "Tommy"})
addSmartGuns("Primary", 1, "Ammo_12g", {"S1897", "S686"})
addSmartGuns("Primary", 1, "Bolt_Crossbow", {"Crossbow"})
addSmartGuns("Sidearm", 2, "Ammo_9mm", {"P18C"})
addSmartGuns("Sidearm", 1, "Ammo_9mm", {"P92"})
addSmartGuns("Sidearm", 1, "Ammo_762", {"R1895"})
addSmartGuns("Sidearm", 3, "FlareRound", {"FlareGun"})

local weaponAttachmentClasses = {}
for class, ids in pairs({
    AR = {"HK416", "AKM", "BerylM762", "SCARL", "M16A4", "Groza", "AUG"},
    SMG = {"UMP45", "Vector", "MicroUZI", "Tommy"},
    SR = {"AWM", "Kar98k", "M24", "SKS", "SLR", "Mini14", "VSS", "Mk14"},
    SG = {"S1897", "S686", "S12K", "DBS"},
}) do
    for _, id in ipairs(ids) do weaponAttachmentClasses[id] = class end
end
local smartWeaponSlots = {Primary1 = true, Primary2 = true, Pistol = true, Secondary = true}
local smartSlotAliases = {primary1 = "Primary1", primary2 = "Primary2", pistol = "Pistol", secondary = "Pistol"}
local smartSkippedWeapons = {Pan = true, Sickle = true, Machete = true, Crowbar = true, P92 = true, P18C = true, R1895 = true}
local smartLootState = {NextRead = 0}
local smartCountFields = {"Count", "Quantity", "Amount", "StackCount"}

local function parseLootCount(value)
    if type(value) == "string" then
        value = tonumber((value:gsub("<[^>]*>", ""):gsub(",", ""):match("^%s*[xX]?%s*(%d+)%s*[xX]?%s*$")))
    end
    if type(value) == "number" and value >= 0 and value < math.huge then return value end
    return nil
end

local function smartItemId(value)
    local name = itemName(value)
    return name and lootIconNames[lootIconKey(name)] or nil
end

local function readSmartWeaponSlots(character, playerGui)
    local result = {}
    local gear = character:FindFirstChild("CombatGear")
    for _, field in ipairs({"Primary1", "Primary2", "Pistol", "Secondary"}) do
        local slot = smartSlotAliases[field:lower()]
        local id = smartItemId(readField(gear, field) or readField(character, field))
        if not result[slot] and SMART_GUNS[id] then result[slot] = id end
    end

    local inventory = playerGui and playerGui:FindFirstChild("UI_Inventory")
    local root = inventory and inventory:FindFirstChild("Root")
    local right = root and root:FindFirstChild("Right")
    local weaponsPanel = right and right:FindFirstChild("Weapons")
    if not weaponsPanel then return result end
    for _, widget in ipairs(weaponsPanel:GetDescendants()) do
        if not smartWeaponSlots[widget.Name] or not widget:IsA("GuiObject") or not widget.Visible then continue end
        local slot = smartSlotAliases[widget.Name:lower()]
        if result[slot] then continue end
        local id = smartItemId(readField(widget, "WeaponId") or readField(widget, "ItemId") or readField(widget, "ItemName"))
        if not SMART_GUNS[id] then
            for _, label in ipairs(widget:GetDescendants()) do
                if not (label:IsA("TextLabel") or label:IsA("TextButton")) or not label.Visible then continue end
                id = smartItemId(label.Text)
                if SMART_GUNS[id] then break end
            end
        end
        if SMART_GUNS[id] then result[slot] = id end
    end
    return result
end

local function readBackpackCounts(playerGui, previousRows)
    local gui = playerGui and playerGui:FindFirstChild("UI_Inventory")
    local root = gui and gui:FindFirstChild("Root")
    local right = root and root:FindFirstChild("Right")
    local backpack = right and right:FindFirstChild("Backpack")
    local rows = backpack and backpack:FindFirstChild("ScrollingFrame")
    if not rows then return nil end
    if previousRows ~= rows and (not gui.Enabled or (root:IsA("GuiObject") and not root.Visible)) then return nil end

    local counts, unknown = {}, {}
    for _, row in ipairs(rows:GetChildren()) do
        if not row:IsA("GuiObject") or not row.Visible then continue end
        local id = smartItemId(readField(row, "ItemId") or readField(row, "ItemID") or readField(row, "ItemName") or row.Name)
        local count, fallbackCount, numericLabels = nil, nil, 0
        local ambiguous = false
        for _, field in ipairs(smartCountFields) do
            count = parseLootCount(readField(row, field))
            if count ~= nil then break end
        end
        for _, label in ipairs(row:GetDescendants()) do
            if not (label:IsA("TextLabel") or label:IsA("TextButton")) or not label.Visible then continue end
            local candidate = smartItemId(label.Text)
            if candidate then
                if id and id ~= candidate then ambiguous = true end
                id = id or candidate
            end
            local value = parseLootCount(label.Text)
            if value ~= nil then
                numericLabels += 1
                fallbackCount = value
                local field = label.Name:lower()
                if field == "count" or field == "quantity" or field == "amount" or field == "stackcount" then count = count or value end
            end
        end
        if ambiguous or not SMART_LOOT_TARGETS[id] then continue end
        if count == nil and numericLabels == 1 then count = fallbackCount end
        if count ~= nil then counts[id] = (counts[id] or 0) + count else unknown[id] = true end
    end
    for id in pairs(unknown) do counts[id] = nil end
    return rows, counts
end

local reserveLabelNames = {reserve = true, reserveammo = true, ammoreserve = true, reservecount = true, spareammo = true}

local function readHudReserve(playerGui, active)
    local hud = playerGui and playerGui:FindFirstChild("UI_HUD")
    local root = hud and hud:FindFirstChild("Root")
    local weapon = root and root:FindFirstChild("Weapon")
    if not weapon or not hud.Enabled or not weapon.Visible then return nil end

    local reserve, uniquelyIdentified = nil, true
    for _, label in ipairs(weapon:GetDescendants()) do
        if not label:IsA("TextLabel") or not label.Visible then continue end
        local key = lootIconKey(label.Name)
        local amount
        if reserveLabelNames[key] then
            amount = parseLootCount((label.Text:gsub("^%s*/%s*", "")))
        elseif key == "ammo" or key == "ammocount" then
            amount = parseLootCount((label.Text:gsub("<[^>]*>", ""):match("%d+%s*/%s*(%d[%d,]*)%s*$")))
        end
        if amount == nil then continue end

        local ancestor = label.Parent
        local slotItem, shown
        shown = true
        while ancestor and ancestor ~= weapon do
            if ancestor:IsA("GuiObject") and not ancestor.Visible then shown = false; break end
            slotItem = slotItem or smartItemId(readField(ancestor, "ItemId") or readField(ancestor, "WeaponId"))
            ancestor = ancestor.Parent
        end
        if not shown or (slotItem and slotItem ~= active) then continue end
        if slotItem == active then return amount end
        if reserve ~= nil and reserve ~= amount then uniquelyIdentified = false end
        reserve = amount
    end
    return uniquelyIdentified and reserve or nil
end

local function refreshSmartLoot(now)
    if not lootConfig.SmartLoot or not lootConfig.Enabled then return nil end
    local character = getLocalCharacter()
    local state = smartLootState
    if state.Character ~= character then
        state.Character, state.BackpackRows, state.Loadout = character, nil, nil
        state.NextRead = 0
    end
    if not character then return nil end
    if now < state.NextRead then return state.Loadout end
    state.NextRead = now + 0.35

    local snapshot = {Gear = {}, Owned = {}, AttachmentClasses = {}, BestTier = {}, Counts = {}}
    local playerGui = lplayer:FindFirstChildOfClass("PlayerGui")
    local slots = readSmartWeaponSlots(character, playerGui)
    local function addGun(id)
        local rule = SMART_GUNS[id]
        if not rule or snapshot.Owned[id] then return end
        snapshot.Owned[id] = true
        local attachmentClass = weaponAttachmentClasses[id]
        if attachmentClass then snapshot.AttachmentClasses[attachmentClass] = true end
        snapshot.BestTier[rule.Slot] = math.max(snapshot.BestTier[rule.Slot] or 0, rule.Tier)
    end
    for _, name in ipairs(getInventory(character)) do
        local kind, level = armorIdentity(name)
        if kind and level then snapshot.Gear[kind] = level end
        addGun(smartItemId(name))
    end
    local backpack = lplayer:FindFirstChildOfClass("Backpack")
    if backpack then
        for _, tool in ipairs(backpack:GetChildren()) do
            if tool:IsA("Tool") then addGun(smartItemId(tool.Name)) end
        end
    end
    for _, id in pairs(slots) do addGun(id) end
    local equipped = getEquipped(character)
    local active = smartItemId(equipped) or slots[smartSlotAliases[lootIconKey(equipped)]]
    addGun(active)
    local rule = SMART_GUNS[active]
    local activeWeapon = active and (character:FindFirstChild(active) or (backpack and backpack:FindFirstChild(active)))
    if rule then
        local declaredAmmo = smartItemId(readField(activeWeapon, "AmmoType") or readField(activeWeapon, "AmmoId")
            or readField(character, "AmmoType") or readField(character, "AmmoId"))
        snapshot.ActiveAmmo = LOOT_CATEGORY[declaredAmmo] == "Ammo" and declaredAmmo or rule.Ammo
    end

    local rows, counts = readBackpackCounts(playerGui, state.BackpackRows)
    state.BackpackRows = rows
    local items = character:FindFirstChild("Inventory")
    local ammo = character:FindFirstChild("ReserveAmmo") or character:FindFirstChild("Ammo")
    for id in pairs(SMART_LOOT_TARGETS) do
        local amount = parseLootCount(readField(character, id) or readField(character, id .. "Count"))
        amount = amount or parseLootCount(readField(ammo, id) or readField(items, id))
        snapshot.Counts[id] = amount or (counts and counts[id])
    end
    if snapshot.ActiveAmmo then
        local reserve = parseLootCount(readField(activeWeapon, "ReserveAmmo") or readField(activeWeapon, "AmmoReserve")
            or readField(character, "ReserveAmmo") or readField(character, "AmmoReserve"))
        reserve = reserve or readHudReserve(playerGui, active)
        if reserve ~= nil then snapshot.Counts[snapshot.ActiveAmmo] = reserve end
    end
    state.Loadout = snapshot
    return snapshot
end

local function smartLootMatches(entry, snapshot)
    local id, category = entry.ItemId, entry.Category
    if lootConfig.SmartLoot and category == "Weapons" and smartSkippedWeapons[id] then return false end
    if not snapshot then return not lootConfig.SmartLoot or category ~= "Ammo" end
    if category == "Gear" then
        local kind, level = armorIdentity(id)
        return not kind or not level or level >= (snapshot.Gear[kind] or 0)
    end
    if category == "Weapons" then
        local rule = SMART_GUNS[id]
        if id == "Kar98k" or not rule or snapshot.Owned[id] then return true end
        return rule.Tier > (snapshot.BestTier[rule.Slot] or 0)
    end
    if category == "Attachments" then
        local class = id:match("_(AR)$") or id:match("_(SMG)$") or id:match("_(SR)$")
        if id == "Choke" or id == "Duckbill" then class = "SG" end
        if class then return snapshot.AttachmentClasses[class] == true end
        return next(snapshot.Owned) ~= nil
    end
    if category == "Ammo" and id ~= snapshot.ActiveAmmo then return false end
    local count, threshold = snapshot.Counts[id], SMART_LOOT_TARGETS[id]
    return count == nil or threshold == nil or count < threshold
end

local function loadLootIconModule(root, path)
    for _, childName in ipairs(path) do
        root = root and root:FindFirstChild(childName)
    end
    if not root or not root:IsA("ModuleScript") then return nil end
    local ok, module = pcall(require, root)
    if ok and type(module) == "table" then return module end
    return nil
end

local iconModulesLoaded = false
local itemIconRenderer, lootSprites
local function loadLootIconModules()
    if iconModulesLoaded then return end
    iconModulesLoaded = true
    local storage = game:GetService("ReplicatedStorage"):FindFirstChild("RELOCATED_MODULES")
    local renderer = loadLootIconModule(storage, {"Systems", "Gameplay", "InventorySystem", "SystemPackage", "ItemIcon"})
    if renderer and type(renderer.create) == "function" and type(renderer.set) == "function" then
        itemIconRenderer = renderer
    end
    local sprites = loadLootIconModule(storage, {"UIKit", "Sprites"})
    if sprites and type(sprites.setIcon) == "function" then lootSprites = sprites end
end

local function readLootArtwork(photo)
    if not photo or not (photo:IsA("ImageLabel") or photo:IsA("ImageButton")) or photo.Image == "" then return nil end
    return {Image = photo.Image, Offset = photo.ImageRectOffset, Size = photo.ImageRectSize}
end

local function renderInventoryLootArtwork(itemId)
    if not itemIconRenderer then return nil end
    local frame = Instance.new("Frame")
    frame.Size = UDim2.fromOffset(80, 80)
    local options = {parent = frame, anchor = Vector2.new(0.5, 0.5)}
    local ok, widget = pcall(itemIconRenderer.create, "LootIcon", options)
    local artwork
    if ok and typeof(widget) == "Instance" and widget:IsA("GuiObject") then
        if not widget.Parent then widget.Parent = frame end
        if widget:IsDescendantOf(frame) and pcall(itemIconRenderer.set, widget, itemId, nil) then
            local photo = widget:FindFirstChild("Photo", true)
            artwork = photo and photo.Visible and readLootArtwork(photo)
            if not artwork then
                task.wait()
                photo = widget:FindFirstChild("Photo", true)
                artwork = photo and photo.Visible and readLootArtwork(photo)
            end
        end
    end
    frame:Destroy()
    return artwork or nil
end

local function renderLootSprite(itemId)
    if not lootSprites then return nil end
    local label = Instance.new("ImageLabel")
    local ok, applied = pcall(lootSprites.setIcon, label, itemId)
    local artwork = ok and applied and readLootArtwork(label)
    label:Destroy()
    return artwork or nil
end

local function queueLootArtwork(itemId)
    if lootArtworkStopped or lootArtwork[itemId] ~= nil then return end
    lootArtwork[itemId] = true
    table.insert(lootArtworkQueue, itemId)
    if lootArtworkWorkerRunning then return end
    lootArtworkWorkerRunning = true
    task.defer(function()
        if not lootArtworkStopped then loadLootIconModules() end
        local index = 1
        while not lootArtworkStopped and index <= #lootArtworkQueue do
            local id = lootArtworkQueue[index]
            local artwork = id ~= "SupplyDrop" and renderInventoryLootArtwork(id)
            if not lootArtworkStopped then
                artwork = artwork or renderLootSprite(id)
                lootArtwork[id] = artwork or false
            end
            if index % 4 == 0 then task.wait() end
            index += 1
        end
        table.clear(lootArtworkQueue)
        lootArtworkWorkerRunning = false
    end)
end

getInventoryItemArtwork = function(name)
    local id = lootIconNames[lootIconKey(name)] or name
    local artwork = lootArtwork[id]
    if artwork == nil then queueLootArtwork(id) end
    if type(artwork) == "table" then return artwork end
    return nil
end

local function updateLootImage(entry)
    local icon = entry.Icon
    if not lootConfig.ShowIcons then
        if icon and icon.Visible then icon.Visible = false end
        return false
    end
    local artwork = lootArtwork[entry.ItemId]
    if type(artwork) ~= "table" then
        if artwork == nil then queueLootArtwork(entry.ItemId) end
        if icon and icon.Visible then icon.Visible = false end
        return false
    end
    if not icon then
        icon = create("ImageLabel", {
            Parent = entry.Label, AnchorPoint = LOOT_ICON_ANCHOR, Position = LOOT_ICON_POSITION,
            Size = LOOT_ICON_SIZE, BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit,
        })
        entry.Icon = icon
    end
    if entry.AppliedArtwork ~= artwork then
        icon.Image = artwork.Image
        icon.ImageRectOffset = artwork.Offset
        icon.ImageRectSize = artwork.Size
        entry.AppliedArtwork = artwork
    end
    if not icon.Visible then icon.Visible = true end
    return true
end

local function destroyLootPreview(entry)
    if not entry.Preview then return end
    entry.Preview:Destroy()
    entry.Preview = nil
    activePreviews[entry] = nil
end

local function createLootPreview(entry)
    local replica = Instance.new("Model")
    local pivot = entry.Model:GetPivot()
    local parts = entry.Model:IsA("BasePart") and {entry.Model} or entry.Model:GetDescendants()
    for _, part in ipairs(parts) do
        if not part:IsA("BasePart") or part.Transparency >= 1 or not part.Archivable then continue end
        local copy = part:Clone()
        if not copy then continue end
        local descendants = copy:GetDescendants()
        for index = #descendants, 1, -1 do
            local child = descendants[index]
            if not (child:IsA("DataModelMesh") or child:IsA("SurfaceAppearance") or child:IsA("Decal") or child:IsA("Bone")) then
                child:Destroy()
            end
        end
        copy.Anchored = true
        copy.LocalTransparencyModifier = 0
        copy.CFrame = pivot:ToObjectSpace(part.CFrame)
        copy.Parent = replica
    end
    if not replica:FindFirstChildWhichIsA("BasePart") then
        replica:Destroy()
        return
    end

    local bounds, size = replica:GetBoundingBox()
    local radius = size.Magnitude * 0.5
    local distance = math.max(0.2, 1.08 * radius / math.sin(math.rad(PREVIEW_FOV * 0.5)))
    local target = bounds.Position
    local preview = create("ViewportFrame", {
        Parent = entry.Label, AnchorPoint = LOOT_ICON_ANCHOR, Position = LOOT_ICON_POSITION,
        Size = LOOT_ICON_SIZE, BackgroundTransparency = 1, Ambient = PREVIEW_AMBIENT,
        LightColor = WHITE, LightDirection = PREVIEW_LIGHT,
    })
    replica.Parent = preview
    preview.CurrentCamera = create("Camera", {
        Parent = preview, FieldOfView = PREVIEW_FOV,
        CFrame = CFrame.lookAt(target + PREVIEW_VIEW * distance, target),
    })
    entry.Preview = preview
    activePreviews[entry] = true
end

local function refreshLootPreviews(now)
    previewPass += 1
    local count = math.min(#previewCandidates, MAX_LOOT_PREVIEWS)
    for index = 1, count do
        previewCandidates[index].PreviewPass = previewPass
    end
    for entry in pairs(activePreviews) do
        if entry.PreviewPass ~= previewPass then destroyLootPreview(entry) end
    end

    local budget = MAX_NEW_LOOT_PREVIEWS
    for index = 1, count do
        local entry = previewCandidates[index]
        if not entry.Preview then
            createLootPreview(entry)
            if not entry.Preview then entry.NextPreviewTry = now + 2 end
            budget -= 1
            if budget == 0 then break end
        end
    end
    table.clear(previewCandidates)
end

local function getLootGui()
    if not lootGui then
        lootGui = create("ScreenGui", {
            Parent = CoreGui2, Name = "ObfHub_GameTestLoot", ResetOnSpawn = false,
            IgnoreGuiInset = false, Enabled = lootConfig.Enabled or supplyCrates.Enabled,
        })
    end
    return lootGui
end

local function trackLoot(model, isCrate)
    if isCrate and model.Name ~= "SupplyCrate" then return end
    if not (model:IsA("Model") or (isCrate and model:IsA("BasePart"))) then return end
    if LOOT_HELPERS[model.Name] or trackedLoot[model] then return end
    lootTrackOrder += 1
    trackedLoot[model] = {Model = model, Folder = model.Parent, IsCrate = isCrate, NextRootCheck = 0, Order = lootTrackOrder}
    nextLootRefresh = 0
end

local function untrackLoot(model)
    local entry = trackedLoot[model]
    if not entry then return end
    destroyLootPreview(entry)
    if entry.Label then entry.Label:Destroy() end
    trackedLoot[model] = nil
    nextLootRefresh = 0
end

local function bindLoot(folder)
    if lootFolder == folder then return end
    if lootAddedConnection then lootAddedConnection:Disconnect(); lootAddedConnection = nil end
    if lootRemovedConnection then lootRemovedConnection:Disconnect(); lootRemovedConnection = nil end
    for model, entry in pairs(trackedLoot) do
        if not entry.IsCrate then untrackLoot(model) end
    end
    lootFolder = folder
    table.clear(nearbyLoot)
    nextLootRefresh = 0
    if folder then
        lootAddedConnection = folder.ChildAdded:Connect(trackLoot)
        lootRemovedConnection = folder.ChildRemoved:Connect(untrackLoot)
        for _, model in ipairs(folder:GetChildren()) do trackLoot(model) end
    end
end

local function bindSupplyCrates(folder)
    if crateFolder == folder then return end
    if crateAddedConnection then crateAddedConnection:Disconnect(); crateAddedConnection = nil end
    if crateRemovedConnection then crateRemovedConnection:Disconnect(); crateRemovedConnection = nil end
    for model, entry in pairs(trackedLoot) do
        if entry.IsCrate then untrackLoot(model) end
    end
    crateFolder = folder
    nextLootRefresh = 0
    if not folder then return end
    crateAddedConnection = folder.ChildAdded:Connect(function(model) trackLoot(model, true) end)
    crateRemovedConnection = folder.ChildRemoved:Connect(untrackLoot)
    for _, model in ipairs(folder:GetChildren()) do trackLoot(model, true) end
end

local function hideLoot(entry)
    if entry.Visible then
        entry.Visible = false
        entry.Label.Visible = false
        destroyLootPreview(entry)
    end
end

local function refreshLootEntries(cameraPosition, now)
    table.clear(nearbyLoot)
    local range = lootConfig.MaxDistance * STUDS_PER_METER
    local rangeSquared = range * range
    local crateRangeSquared = (supplyCrates.MaxDistance * STUDS_PER_METER) ^ 2
    local smartLoot = refreshSmartLoot(now)
    for model, entry in pairs(trackedLoot) do
        if model.Parent ~= entry.Folder then hideLoot(entry); continue end
        local isCrate = entry.IsCrate
        if entry.Name ~= model.Name then
            entry.Name = model.Name
            entry.ItemId = isCrate and "SupplyDrop" or getLootItemId(model)
            entry.Category = lootCategory(entry.Name)
            entry.DisplayName = isCrate and "Supply Crate" or formatInventoryItem(entry.Name)
            entry.NameWidth = nil
        end
        local shouldShow = if isCrate then supplyCrates.Enabled and entry.Name == "SupplyCrate"
            else lootConfig.Enabled and not LOOT_HELPERS[entry.Name] and lootConfig.Categories[entry.Category]
                and smartLootMatches(entry, smartLoot)
        if not shouldShow then hideLoot(entry); continue end
        local root = entry.Root
        if (not root or (root ~= model and not root:IsDescendantOf(model))) and now >= entry.NextRootCheck then
            root = if model:IsA("BasePart") then model else model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
            entry.Root = root
            entry.NextRootCheck = now + 0.25
        end
        if not root or (root ~= model and not root:IsDescendantOf(model)) then hideLoot(entry); continue end
        local delta = root.Position - cameraPosition
        local distanceSquared = delta:Dot(delta)
        if distanceSquared > (isCrate and crateRangeSquared or rangeSquared) then hideLoot(entry); continue end

        if not entry.NameWidth then
            local plainName = entry.DisplayName:gsub("<[^>]*>", "")
            local bounds = lootTextService:GetTextSize(plainName, LOOT_TEXT_SIZE, LOOT_FONT, Vector2.new(1000, LOOT_LABEL_HEIGHT))
            entry.NameWidth = math.clamp(math.ceil(bounds.X) + 1, 1, LOOT_NAME_LIMIT)
        end
        entry.DistanceSquared = distanceSquared
        entry.Distance = (isCrate or lootConfig.ShowDistance) and math.floor(math.sqrt(distanceSquared) / STUDS_PER_METER) or nil
        entry.HeightOffset = Vector3.new(0, root.Size.Y * 0.5 + 0.15, 0)
        entry.TextInset = lootConfig.ShowIcons and LOOT_ICON_SLOT or LOOT_LABEL_PADDING
        entry.CardWidth = entry.TextInset + entry.NameWidth + (entry.Distance and LOOT_DISTANCE_WIDTH or LOOT_LABEL_PADDING)
        table.insert(nearbyLoot, entry)
    end
    table.sort(nearbyLoot, function(left, right)
        if left.IsCrate ~= right.IsCrate then return left.IsCrate == true end
        if left.DistanceSquared == right.DistanceSquared then return left.Order < right.Order end
        return left.DistanceSquared < right.DistanceSquared
    end)
end

local function createLootLabel(entry)
    local label = create("Frame", {
        Parent = getLootGui(), AnchorPoint = Vector2.new(0.5, 1),
        BorderSizePixel = 0, BackgroundTransparency = 1, Visible = false,
    })
    entry.Label = label
    entry.NameLabel = create("TextLabel", {
        Parent = label, BackgroundTransparency = 1,
        Font = LOOT_FONT, TextSize = LOOT_TEXT_SIZE,
        TextColor3 = entry.IsCrate and Color3.fromRGB(255, 213, 145) or Color3.fromRGB(242, 244, 247),
        TextStrokeColor3 = BLACK, TextStrokeTransparency = 0.22,
        Text = "", TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, RichText = true,
    })
    entry.DistanceLabel = create("TextLabel", {
        Parent = label, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -LOOT_LABEL_PADDING, 0, 0),
        Size = UDim2.fromOffset(LOOT_DISTANCE_WIDTH - 8, LOOT_LABEL_HEIGHT), BackgroundTransparency = 1,
        Font = LOOT_FONT, TextSize = 10, TextColor3 = Color3.fromRGB(209, 215, 224), Text = "",
        TextStrokeColor3 = BLACK, TextStrokeTransparency = 0.24,
        TextXAlignment = Enum.TextXAlignment.Right, Visible = false,
    })
end

local function drawLoot(entry, camera, now)
    local root = entry.Root
    if not root.Parent then hideLoot(entry); return end
    local screen, onScreen = camera:WorldToScreenPoint(root.Position + entry.HeightOffset)
    if not onScreen or screen.Z <= 0 then hideLoot(entry); return end
    local x, y = math.round(screen.X), math.round(screen.Y)
    if not entry.Label then createLootLabel(entry) end

    if entry.X ~= x or entry.Y ~= y then
        entry.X, entry.Y = x, y
        entry.Label.Position = UDim2.fromOffset(x, y)
    end
    if entry.RenderedWidth ~= entry.CardWidth then
        entry.RenderedWidth = entry.CardWidth
        entry.Label.Size = UDim2.fromOffset(entry.CardWidth, LOOT_LABEL_HEIGHT)
    end
    if entry.RenderedInset ~= entry.TextInset or entry.RenderedNameWidth ~= entry.NameWidth then
        entry.RenderedInset, entry.RenderedNameWidth = entry.TextInset, entry.NameWidth
        entry.NameLabel.Position = UDim2.fromOffset(entry.TextInset, 0)
        entry.NameLabel.Size = UDim2.fromOffset(entry.NameWidth, LOOT_LABEL_HEIGHT)
    end
    if entry.RenderedName ~= entry.DisplayName then
        entry.RenderedName = entry.DisplayName
        entry.NameLabel.Text = entry.DisplayName
    end
    if entry.RenderedDistance ~= entry.Distance then
        entry.RenderedDistance = entry.Distance
        entry.DistanceLabel.Visible = entry.Distance ~= nil
        if entry.Distance then entry.DistanceLabel.Text = string.format("%d m", entry.Distance) end
    end

    updateLootImage(entry)
    if lootConfig.ShowIcons and lootArtwork[entry.ItemId] == false and now >= (entry.NextPreviewTry or 0) then
        table.insert(previewCandidates, entry)
    end
    if not entry.Visible then
        entry.Visible = true
        entry.Label.Visible = true
    end
end

local function setWorldMarkersEnabled(settings, enabled)
    settings.Enabled = enabled
    nextLootRefresh = 0
    if lootGui then lootGui.Enabled = lootConfig.Enabled or supplyCrates.Enabled end
    if not enabled then
        local isCrateToggle = settings == supplyCrates
        for _, entry in pairs(trackedLoot) do
            if (entry.IsCrate == true) == isCrateToggle then hideLoot(entry) end
        end
    end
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
        nextHumanoidCheck = 0, lastFade = 0,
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
    e.Name.TextColor3 = names.RGB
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
    e.Chams.FillColor = self.player and chams.FillRGB or BOT_CHAMS
    e.Chams.OutlineColor = self.player and chams.OutlineRGB or BOT_CHAMS
    e.Chams.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    self.nextVisibilityCheck = 0
    self.lastChamsVisible = nil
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
            self.styleVersion = -1
        end
    end
    if self.player == lplayer then return nil end
    if frame.localTeam and getTeamId(character) == frame.localTeam then return nil end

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
    e.HealthText.TextTransparency = fade
    e.BehindHealthbar.BackgroundTransparency = fade
    e.Healthbar.BackgroundTransparency = fade
    for _, corner in ipairs(e.Corners) do corner.BackgroundTransparency = fade end
end

function PlayerESP:HideAll()
    if not self.visible then return end
    self.visible = false
    self.nextVisibilityCheck = 0
    self.container.Visible = false
    self.elements.Chams.Enabled = false
end

function PlayerESP:UpdateWeaponIcon()
    local e = self.elements
    local icon = e.WeaponIcon
    local itemId = self.weaponItemId
    local artwork
    if weapons.Enabled and weapons.ShowIcons and itemId then
        artwork = lootArtwork[itemId]
        if artwork == nil then queueLootArtwork(itemId) end
    end
    if type(artwork) ~= "table" then
        if icon and icon.Visible then icon.Visible = false end
        return
    end
    if not icon then
        icon = create("ImageLabel", {
            Parent = e.Weapon, Position = UDim2.new(0.5, 0, 1, -2), AnchorPoint = Vector2.new(0.5, 0),
            Size = UDim2.fromOffset(36, 16), ScaleType = Enum.ScaleType.Fit,
            BackgroundTransparency = 1, ZIndex = e.Weapon.ZIndex,
        })
        e.WeaponIcon = icon
    end
    if self.weaponArtwork ~= artwork then
        self.weaponArtwork = artwork
        icon.Image = artwork.Image
        icon.ImageRectOffset = artwork.Offset
        icon.ImageRectSize = artwork.Size
    end
    if not icon.Visible then icon.Visible = true end
end

function PlayerESP:Step(root, screen, distance, health, maxHealth)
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
        if chams.VisibleCheck and frame.now >= self.nextVisibilityCheck then
            self.nextVisibilityCheck = frame.now + VISIBILITY_INTERVAL
            self.lineVisible = characterVisible(self.character, root)
        end
        local isVisible = not chams.VisibleCheck or self.lineVisible == true
        if self.lastChamsVisible ~= isVisible then
            self.lastChamsVisible = isVisible
            local fillColor = self.player and chams.FillRGB or BOT_CHAMS
            local outlineColor = self.player and chams.OutlineRGB or BOT_CHAMS
            e.Chams.FillColor = isVisible and fillColor or WHITE
            e.Chams.OutlineColor = isVisible and outlineColor or WHITE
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
        local equipped = getEquipped(self.character)
        self.weaponItemId = equipped ~= "None" and (lootIconNames[lootIconKey(equipped)] or equipped) or nil
        local text = friendlyItemName(equipped)
        if self.weaponText ~= text then
            self.weaponText = text
            e.Weapon.Text = text
        end
    end
    if weapons.ShowIcons or e.WeaponIcon then self:UpdateWeaponIcon() end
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
    if child.Name == "Loot" then bindLoot(child) end
    if child.Name == "Crates" then bindSupplyCrates(child) end
end)
Library:Connection(Workspace2.ChildRemoved, function(child)
    if child == liveFolder then bindLive(Workspace2:FindFirstChild("Live")) end
    if child == lootFolder then bindLoot(Workspace2:FindFirstChild("Loot")) end
    if child == crateFolder then bindSupplyCrates(Workspace2:FindFirstChild("Crates")) end
end)
bindLive(Workspace2:FindFirstChild("Live"))
bindLoot(Workspace2:FindFirstChild("Loot"))
bindSupplyCrates(Workspace2:FindFirstChild("Crates"))

Library:Connection(RunService2.RenderStepped, function(dt)
    local inventoryVisible = inventoryPanelVisible()
    if not ESP.AutoStep or (not ESP.Enabled and not inventoryVisible) then return end
    local camera = Workspace2.CurrentCamera
    if not camera then
        for _, esp in pairs(TrackedCharacters) do esp:HideAll() end
        updateInventoryPanel(nil, tick())
        return
    end
    if ESP.Enabled then refreshStyle() end
    frame.now = tick()
    frame.camera = camera
    frame.cameraPosition = camera.CFrame.Position
    if ESP.Enabled and chams.Enabled and chams.VisibleCheck then updateVisibilityFilter(camera) end
    frame.projectionScale = camera.ViewportSize.Y * FOV_SCALE / (2 * math.tan(math.rad(camera.FieldOfView / 2)))
    frame.localTeam = ESP.TeamCheck and getLocalTeamId() or nil
    frame.chamsAlpha = chams.Thermal and math.max(0, math.atan(math.sin(frame.now * 2)) * 2 / math.pi) or (chams.VisibleCheck and 0.5 or 1)
    if boxes.Animate and ((boxes.Full.Enabled and boxes.Gradient) or (boxes.Filled.Enabled and boxes.GradientFill)) then
        rotationAngle += dt * boxes.RotationSpeed * math.cos(math.pi / 4 * frame.now - math.pi / 2)
    else
        rotationAngle = -45
    end
    frame.rotation = rotationAngle
    local aim = inventoryVisible and inventoryAimPoint(camera) or nil
    local closest, closestDistance = nil, math.huge
    for _, esp in pairs(TrackedCharacters) do
        local root, screen, distance, health, maxHealth = esp:Check()
        if ESP.Enabled then esp:Step(root, screen, distance, health, maxHealth) end
        if aim and screen then
            local dx, dy = screen.X - aim.X, screen.Y - aim.Y
            local distanceSquared = dx * dx + dy * dy
            if distanceSquared < closestDistance then
                closest, closestDistance = esp, distanceSquared
            end
        end
    end
    if aim then updateInventoryPanel(closest, frame.now) end
end)

Library:Connection(RunService2.RenderStepped, function()
    if not lootConfig.Enabled and not supplyCrates.Enabled then return end
    local camera = Workspace2.CurrentCamera
    if not camera then
        lastLootCamera = nil
        if lootGui and lootGui.Enabled then lootGui.Enabled = false end
        return
    end
    if lootGui and not lootGui.Enabled then lootGui.Enabled = true end
    local now = tick()
    if camera ~= lastLootCamera or now >= nextLootRefresh then
        lastLootCamera = camera
        nextLootRefresh = now + LOOT_REFRESH_INTERVAL
        refreshLootEntries(camera.CFrame.Position, now)
    end
    for _, entry in ipairs(nearbyLoot) do drawLoot(entry, camera, now) end
    if #previewCandidates > 0 or next(activePreviews) then refreshLootPreviews(now) end
end)

-- Keep the combat code separate from the ESP/menu implementation. It installs
-- its hooks only on first enable and returns a controller for later UI changes.
local aimController
local aimToggle
local aimSettings = {FOV = 20, Lead = true, Players = true, Bots = true, TeamCheck = false, ShowFOV = true, ShowTarget = false, PracticeNoViewTest = false}
-- Pin the controller revision so the menu cannot fetch an older cached main-branch file.
local AIM_SOURCE = "https://raw.githubusercontent.com/obfhub/devteam/b44ce85/silent_aim_v4.lua"
local recoilController
local recoilToggle
local RECOIL_SOURCE = "https://raw.githubusercontent.com/obfhub/devteam/refs/heads/main/no_recoil.lua"
local aimActive = false
local aimCircleGui
local aimCircle

local function updateAimCircle()
    if not aimActive or not aimSettings.ShowFOV then
        if aimCircleGui then aimCircleGui.Enabled = false end
        return
    end
    local camera = Workspace2.CurrentCamera
    if not camera or camera.ViewportSize.Y <= 0 then
        if aimCircleGui then aimCircleGui.Enabled = false end
        return
    end
    if not aimCircleGui then
        aimCircleGui = create("ScreenGui", {
            Parent = CoreGui2, Name = "ObfHub_SilentAimFOV", ResetOnSpawn = false,
            IgnoreGuiInset = true, DisplayOrder = 999997,
        })
        aimCircle = create("Frame", {
            Parent = aimCircleGui, AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1, BorderSizePixel = 0,
        })
        create("UICorner", {Parent = aimCircle, CornerRadius = UDim.new(1, 0)})
        create("UIStroke", {
            Parent = aimCircle, Color = Color3.fromRGB(235, 238, 235),
            Thickness = 1.5, Transparency = 0.2,
        })
    end
    local viewport = camera.ViewportSize
    -- FOV is the full angle of the targeting cone, not a fixed pixel radius.
    local radius = viewport.Y * math.tan(math.rad(aimSettings.FOV * 0.5))
        / (2 * math.tan(math.rad(camera.FieldOfView * 0.5)))
    local diameter = math.max(2, radius * 2)
    aimCircle.Position = UDim2.fromOffset(viewport.X * 0.5, viewport.Y * 0.5)
    aimCircle.Size = UDim2.fromOffset(diameter, diameter)
    aimCircleGui.Enabled = true
end

Library:Connection(RunService2.RenderStepped, updateAimCircle)

local aimTargetHighlight
local aimTargetTag
local aimTargetText
local nextAimTargetRefresh = 0
local function clearAimTargetMarker()
    if aimTargetHighlight then aimTargetHighlight.Adornee = nil end
    if aimTargetTag then
        aimTargetTag.Adornee = nil
        aimTargetTag.Enabled = false
    end
end

local function updateAimTargetMarker()
    if not aimActive or not aimSettings.ShowTarget or not aimController then
        clearAimTargetMarker()
        return
    end
    local now = os.clock()
    if now < nextAimTargetRefresh then return end
    nextAimTargetRefresh = now + 0.12
    local ok, target, distance = pcall(aimController.GetSelectedTarget, aimController)
    if not ok or not target or not target.Parent then
        clearAimTargetMarker()
        return
    end
    local part = target:FindFirstChild("Head") or target:FindFirstChild("HumanoidRootPart")
    if not part then
        clearAimTargetMarker()
        return
    end
    if not aimTargetTag then
        aimTargetHighlight = create("Highlight", {
            Parent = CoreGui2, DepthMode = Enum.HighlightDepthMode.Occluded,
            FillColor = Color3.fromRGB(255, 0, 242), FillTransparency = 0.88,
            OutlineColor = Color3.fromRGB(255, 255, 255), OutlineTransparency = 0,
        })
        aimTargetTag = create("BillboardGui", {
            Parent = CoreGui2, Name = "ObfHub_AimTarget",
            Size = UDim2.fromOffset(184, 28),
            StudsOffsetWorldSpace = Vector3.new(0, 1.1, 0), AlwaysOnTop = false,
        })
        aimTargetText = create("TextLabel", {
            Parent = aimTargetTag, Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Color3.fromRGB(18, 18, 22),
            BackgroundTransparency = 0.15, BorderSizePixel = 0,
            Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = WHITE,
            TextTruncate = Enum.TextTruncate.AtEnd,
        })
        create("UIStroke", {Parent = aimTargetText, Color = Color3.fromRGB(255, 0, 242), Thickness = 1})
    end
    aimTargetHighlight.Adornee = target
    aimTargetTag.Adornee = part
    aimTargetTag.Enabled = true
    aimTargetText.Text = string.format("%s  ·  %dm", target.Name, math.floor((distance or 0) + 0.5))
end
Library:Connection(RunService2.RenderStepped, updateAimTargetMarker)

local function setAimEnabled(enabled)
    if not enabled then
        aimActive = false
        updateAimCircle()
        if aimController then aimController:SetEnabled(false) end
        return
    end
    local ok, err = pcall(function()
        if not aimController then
            local source = game:HttpGet(AIM_SOURCE)
            local chunk, compileError = compile(source)
            assert(chunk, "[ObfHub] Failed to compile silent_aim_v4.lua: " .. tostring(compileError))
            local controller = chunk()
            assert(type(controller) == "table" and type(controller.SetEnabled) == "function",
                "[ObfHub] silent_aim_v4.lua did not return a controller")
            assert(type(controller.SetTeamCheck) == "function",
                "[ObfHub] An older Silent Aim controller is installed in this client session; rejoin to use Team Check")
            assert(controller.Revision == 5 and type(controller.GetSelectedTarget) == "function",
                "[ObfHub] An older Silent Aim controller is installed in this client session; rejoin for revision 5")
            aimController = controller
        end
        aimController:SetFOV(aimSettings.FOV)
        aimController:SetLead(aimSettings.Lead)
        aimController:SetTargetPlayers(aimSettings.Players)
        aimController:SetTargetBots(aimSettings.Bots)
        aimController:SetTeamCheck(aimSettings.TeamCheck)
        aimController:SetPracticeNoViewTest(aimSettings.PracticeNoViewTest)
        aimController:SetEnabled(true)
    end)
    if not ok then
        aimActive = false
        updateAimCircle()
        if aimController then aimController:SetEnabled(false) end
        warn("[ObfHub] Silent Aim could not start: " .. tostring(err))
        local stale = tostring(err):find("older Silent Aim controller", 1, true) ~= nil
        Library.Notifications:Create({Name = stale
            and "Rejoin required: older Silent Aim hooks are still installed."
            or "Silent Aim failed to load; check the console.", LifeTime = 5})
        if aimToggle then
            aimToggle.Enabled = false
            aimToggle.Set(false)
        end
    else
        aimActive = true
        updateAimCircle()
    end
end

local function setNoRecoilEnabled(enabled)
    if not enabled then
        if recoilController then recoilController:SetEnabled(false) end
        return
    end
    local ok, err = pcall(function()
        if not recoilController then
            local source = game:HttpGet(RECOIL_SOURCE)
            local chunk, compileError = compile(source)
            assert(chunk, "[ObfHub] Failed to compile no_recoil.lua: " .. tostring(compileError))
            local controller = chunk()
            assert(type(controller) == "table" and type(controller.SetEnabled) == "function",
                "[ObfHub] no_recoil.lua did not return a controller")
            recoilController = controller
        end
        recoilController:SetEnabled(true)
    end)
    if not ok then
        if recoilController then recoilController:SetEnabled(false) end
        warn("[ObfHub] No Recoil could not start: " .. tostring(err))
        Library.Notifications:Create({Name = "No Recoil failed to load; check the console.", LifeTime = 5})
        if recoilToggle then
            recoilToggle.Enabled = false
            recoilToggle.Set(false)
        end
    end
end

local unloadLibrary = Library.Unload
function Library:Unload()
    setAimEnabled(false)
    setNoRecoilEnabled(false)
    if aimCircleGui then aimCircleGui:Destroy(); aimCircleGui = nil end
    bindLive(nil)
    lootArtworkStopped = true
    bindLoot(nil)
    bindSupplyCrates(nil)
    if lootGui then lootGui:Destroy(); lootGui = nil end
    if espGui then espGui:Destroy(); espGui = nil end
    if inventoryPanel.Gui then inventoryPanel.Gui:Destroy() end
    table.clear(inventoryPanel)
    return unloadLibrary(self)
end

-- ================================================================
-- MENU
-- ================================================================
local Window = Library:Window({ Prefix = "Obf", Suffix = "Hub" })

local Tabs = {
    Visuals = Window:Tab({ Name = "Visuals", Icon = "cog" }),
    Loot = Window:Tab({ Name = "Loot", Icon = "package" }),
    Combat = Window:Tab({ Name = "Combat", Icon = "crosshair" }),
}

local function visualsSection(name, side, order)
    local section = Tabs.Visuals:Section({Name = name, Side = side})
    section.Items.Section.LayoutOrder = order
    return section
end

local General = visualsSection("General", "Left", 1)
local PlayerLabels = visualsSection("Player Labels", "Left", 2)
local BoxSettings = visualsSection("Boxes", "Left", 3)
local HealthSettings = visualsSection("Health", "Left", 4)
local ChamsSettings = visualsSection("Chams", "Left", 5)
local Preview = visualsSection("ESP Preview", "Right", 1)
General:Toggle({ Name = "Enable ESP",      Default = false,                          Callback = setESPEnabled })
General:Slider({ Name = "Max Distance",    Flag = "ESP_MaxDist", Min = 0, Max = 800, Default = 200, Decimal = 1, Callback = function(v) ESP.MaxDistance = v end })
General:Toggle({ Name = "Team Check",      Default = false,                          callback = function(v) ESP.TeamCheck = v end })

local boxesFillT = BoxSettings:Toggle({ Name = "Boxes Fill", Default = false, callback = function(v) ESP.Drawing.Boxes.Filled.Enabled = v; invalidateStyle() end })
boxesFillT:Colorpicker({ Name = "Fill 1", Flag = "BF1", Color = ESP.Drawing.Boxes.GradientFillRGB1, Callback = function(c) ESP.Drawing.Boxes.GradientFillRGB1 = c; invalidateStyle() end })
boxesFillT:Colorpicker({ Name = "Fill 2", Flag = "BF2", Color = ESP.Drawing.Boxes.GradientFillRGB2, Callback = function(c) ESP.Drawing.Boxes.GradientFillRGB2 = c; invalidateStyle() end })

BoxSettings:Toggle({ Name = "Boxes Animate",   Default = true,  callback = function(v) ESP.Drawing.Boxes.Animate = v; invalidateStyle() end })
BoxSettings:Dropdown({ Name = "Box Type", Flag = "BoxType", Options = {"Full","Corners","Disabled"}, Default = "Corners",
    Callback = function(o)
        if o == "Full"     then ESP.Drawing.Boxes.Full.Enabled=true;  ESP.Drawing.Boxes.Corner.Enabled=false
        elseif o=="Corners"    then ESP.Drawing.Boxes.Full.Enabled=false; ESP.Drawing.Boxes.Corner.Enabled=true
        elseif o=="Disabled"   then ESP.Drawing.Boxes.Full.Enabled=false; ESP.Drawing.Boxes.Corner.Enabled=false end
        invalidateStyle()
    end
})

PlayerLabels:Toggle({ Name = "Show Names",      Default = true,  callback = function(v) ESP.Drawing.Names.Enabled = v; invalidateStyle() end })

local weapT = PlayerLabels:Toggle({ Name = "Show Weapons", Default = true, callback = function(v) ESP.Drawing.Weapons.Enabled = v; invalidateStyle() end })
weapT:Colorpicker({ Name = "Weapon Color", Flag = "WeapC", Color = ESP.Drawing.Weapons.WeaponTextRGB, Callback = function(c) ESP.Drawing.Weapons.WeaponTextRGB = c; invalidateStyle() end })

PlayerLabels:Toggle({Name = "Weapon Icons", Flag = "GameTest_PlayerWeaponIcons", Default = false,
    Callback = function(value) weapons.ShowIcons = value end})
PlayerLabels:Toggle({ Name = "Distance",        Default = true,  callback = function(v) ESP.Drawing.Distances.Enabled = v; invalidateStyle() end })

local healthT = HealthSettings:Toggle({ Name = "Healthbar", Default = true, callback = function(v) ESP.Drawing.Healthbar.Enabled = v; invalidateStyle() end })
HealthSettings:Toggle({ Name = "Healthbar Text",  Default = true,  callback = function(v) ESP.Drawing.Healthbar.HealthText = v; invalidateStyle() end })
healthT:Colorpicker({ Name = "HP G1", Flag = "G1", Color = ESP.Drawing.Healthbar.GradientRGB1, Callback = function(c) ESP.Drawing.Healthbar.GradientRGB1 = c; invalidateStyle() end })
healthT:Colorpicker({ Name = "HP G2", Flag = "G2", Color = ESP.Drawing.Healthbar.GradientRGB2, Callback = function(c) ESP.Drawing.Healthbar.GradientRGB2 = c; invalidateStyle() end })
healthT:Colorpicker({ Name = "HP G3", Flag = "G3", Color = ESP.Drawing.Healthbar.GradientRGB3, Callback = function(c) ESP.Drawing.Healthbar.GradientRGB3 = c; invalidateStyle() end })

local chamsT = ChamsSettings:Toggle({ Name = "Chams", Default = true, callback = function(v) ESP.Drawing.Chams.Enabled = v; invalidateStyle() end })
ChamsSettings:Toggle({ Name = "Thermal Effect",  Default = true,  callback = function(v) ESP.Drawing.Chams.Thermal = v; invalidateStyle() end })
ChamsSettings:Toggle({ Name = "Visible Check",   Default = false, callback = function(v) ESP.Drawing.Chams.VisibleCheck = v; invalidateStyle() end })
chamsT:Colorpicker({ Name = "Outline", Flag = "ChamsO", Color = ESP.Drawing.Chams.OutlineRGB, Callback = function(c) ESP.Drawing.Chams.OutlineRGB = c; invalidateStyle() end })
chamsT:Colorpicker({ Name = "Fill",    Flag = "ChamsF", Color = ESP.Drawing.Chams.FillRGB,    Callback = function(c) ESP.Drawing.Chams.FillRGB    = c; invalidateStyle() end })

-- ESP preview widget (right side)
Library:ESPPreview(Preview, ESP)
local inventoryToggle = Preview:Toggle({Name = "Show Inventory", Flag = "GameTest_Inventory", Default = true,
    Callback = setInventoryEnabled})
inventoryToggle.Items.Toggle.LayoutOrder = 1
createInventoryPanel()

-- Loot ESP controls
local LootSection = Tabs.Loot:Section({ Name = "Loot ESP", Side = "Left" })
local LootFilters = Tabs.Loot:Section({ Name = "Categories", Side = "Right" })
LootSection:Toggle({ Name = "Enable Loot ESP", Flag = "GameTest_LootEnabled", Default = false,
    Callback = function(value) setWorldMarkersEnabled(lootConfig, value) end })
LootSection:Toggle({Name = "Smart Loot", Flag = "GameTest_SmartLoot", Default = false,
    Callback = function(value)
        lootConfig.SmartLoot = value
        smartLootState.NextRead = 0
        nextLootRefresh = 0
    end})
LootSection:Slider({ Name = "Loot Distance", Flag = "GameTest_LootDistance", Min = 0, Max = 800, Default = lootConfig.MaxDistance, Decimal = 1,
    Callback = function(value) lootConfig.MaxDistance = value; nextLootRefresh = 0 end })
LootSection:Toggle({ Name = "Show Loot Distance", Flag = "GameTest_LootShowDistance", Default = true,
    Callback = function(value) lootConfig.ShowDistance = value; nextLootRefresh = 0 end })
LootSection:Toggle({ Name = "Show Loot Icons", Flag = "GameTest_LootIcons", Default = true,
    Callback = function(value) lootConfig.ShowIcons = value; nextLootRefresh = 0 end })
for _, category in ipairs({"Weapons", "Ammo", "Gear", "Attachments", "Medical", "Throwables", "Other"}) do
    local name = category
    LootFilters:Toggle({ Name = name, Flag = "GameTest_Loot_" .. name, Default = true,
        Callback = function(value) lootConfig.Categories[name] = value; nextLootRefresh = 0 end })
end

local SupplySection = Tabs.Loot:Section({Name = "Supply Crates", Side = "Left"})
LootSection.Items.Section.LayoutOrder = 1
SupplySection.Items.Section.LayoutOrder = 2
SupplySection:Toggle({Name = "Supply Crate ESP", Flag = "GameTest_SupplyCrates", Default = supplyCrates.Enabled,
    Callback = function(value) setWorldMarkersEnabled(supplyCrates, value) end})
SupplySection:Slider({Name = "Crate Distance", Flag = "GameTest_SupplyCrateDistance", Min = 0, Max = 5000,
    Default = supplyCrates.MaxDistance, Decimal = 1, Suffix = " m",
    Callback = function(value) supplyCrates.MaxDistance = value; nextLootRefresh = 0 end})

-- Silent aim is off until explicitly enabled; settings may be adjusted first.
local AimSection = Tabs.Combat:Section({Name = "Silent Aim", Side = "Left"})
aimToggle = AimSection:Toggle({Name = "Enable Silent Aim", Flag = "GameTest_SilentAim",
    Default = false, Risky = true, Callback = setAimEnabled})
AimSection:Slider({Name = "Aim FOV", Flag = "GameTest_AimFOV", Min = 2, Max = 90,
    Default = aimSettings.FOV, Decimal = 1, Suffix = "°",
    Callback = function(value)
        aimSettings.FOV = value
        if aimController then aimController:SetFOV(value) end
        updateAimCircle()
    end})
AimSection:Toggle({Name = "Show FOV Circle", Flag = "GameTest_AimShowFOV", Default = true,
    Callback = function(value)
        aimSettings.ShowFOV = value
        updateAimCircle()
    end})
AimSection:Toggle({Name = "Show Selected Target", Flag = "GameTest_AimShowTarget", Default = false,
    Callback = function(value)
        aimSettings.ShowTarget = value
        nextAimTargetRefresh = 0
        if not value then clearAimTargetMarker() end
    end})
AimSection:Toggle({Name = "Team Check", Flag = "GameTest_AimTeamCheck", Default = false,
    Callback = function(value)
        aimSettings.TeamCheck = value
        if aimController then aimController:SetTeamCheck(value) end
    end})
AimSection:Toggle({Name = "Practice Test (No ViewStream)", Flag = "GameTest_AimPracticeNoViewTest",
    Default = false, Risky = true,
    Callback = function(value)
        aimSettings.PracticeNoViewTest = value
        if aimController then aimController:SetPracticeNoViewTest(value) end
    end})
AimSection:Toggle({Name = "Prediction", Flag = "GameTest_AimLead", Default = true,
    Callback = function(value)
        aimSettings.Lead = value
        if aimController then aimController:SetLead(value) end
    end})
AimSection:Toggle({Name = "Target Players", Flag = "GameTest_AimPlayers", Default = true,
    Callback = function(value)
        aimSettings.Players = value
        if aimController then aimController:SetTargetPlayers(value) end
    end})
AimSection:Toggle({Name = "Target Bots", Flag = "GameTest_AimBots", Default = true,
    Callback = function(value)
        aimSettings.Bots = value
        if aimController then aimController:SetTargetBots(value) end
    end})

local RecoilSection = Tabs.Combat:Section({Name = "Weapon Handling", Side = "Right"})
recoilToggle = RecoilSection:Toggle({Name = "No Recoil", Flag = "GameTest_NoRecoil",
    Default = false, Risky = true, Callback = setNoRecoilEnabled})

-- Config saving
Library:Configs(Window)
Library.Notifications:Create({ Name = "GameTest loaded with Smart Loot", LifeTime = 3 })
