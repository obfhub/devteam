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
-- TEAM HELPERS
-- ================================================================
local TEAM_FOLDERS    = { "Hostages", "Terrorists", "Counter-Terrorists" }
local PlayerTeamCache = {}

local function getTeamFolders()
    local chars = Workspace2:FindFirstChild("Characters")
    if not chars then return {} end
    local folders = {}
    for _, name in ipairs(TEAM_FOLDERS) do
        local f = chars:FindFirstChild(name)
        if f then folders[name] = f end
    end
    return folders
end

local function refreshPlayerTeam(player)
    local character = player.Character
    if not character then PlayerTeamCache[player] = nil; return end
    for folderName, folder in pairs(getTeamFolders()) do
        if character.Parent == folder then
            PlayerTeamCache[player] = folderName; return
        end
    end
    PlayerTeamCache[player] = nil
end

local function isSameTeam(a, b)
    if not a or not b then return false end
    local tA, tB = PlayerTeamCache[a], PlayerTeamCache[b]
    return tA and tB and tA == tB
end

local function watchPlayer(player)
    refreshPlayerTeam(player)
    player.CharacterAdded:Connect(function() task.wait(0.2); refreshPlayerTeam(player) end)
    player.CharacterRemoving:Connect(function() PlayerTeamCache[player] = nil end)
end

for _, p in ipairs(Players2:GetPlayers()) do watchPlayer(p) end
Players2.PlayerAdded:Connect(watchPlayer)
Players2.PlayerRemoving:Connect(function(p) PlayerTeamCache[p] = nil end)
task.spawn(function()
    while true do
        task.wait(2)
        for _, p in ipairs(Players2:GetPlayers()) do refreshPlayerTeam(p) end
    end
end)

-- ================================================================
-- UTILS
-- ================================================================
local Utils = {}
function Utils:Create(Class, Props)
    local inst = typeof(Class) == "string" and Instance.new(Class) or Class
    for k, v in pairs(Props) do inst[k] = v end
    return inst
end
function Utils:FadeOutOnDist(element, distance)
    local t = math.max(0.1, 1 - (distance / ESP.MaxDistance))
    if element:IsA("TextLabel")  then element.TextTransparency       = 1 - t
    elseif element:IsA("ImageLabel") then element.ImageTransparency  = 1 - t
    elseif element:IsA("UIStroke")   then element.Transparency       = 1 - t
    elseif element:IsA("Frame")      then element.BackgroundTransparency = 1 - t
    elseif element:IsA("Highlight")  then element.FillTransparency   = 1 - t; element.OutlineTransparency = 1 - t end
end

-- ================================================================
-- PLAYER ESP
-- ================================================================
local PlayerESP    = {}; PlayerESP.__index = PlayerESP
local TrackedPlayers = {}
local lplayer      = Players2.LocalPlayer
local camera       = Workspace2.CurrentCamera
local RotationAngle = -45
local Tick         = tick()

local SPECIAL_NAME = "ObfHub"

function PlayerESP.new(player)
    if player == lplayer then return nil end
    if TrackedPlayers[player] then TrackedPlayers[player]:Destroy() end
    local self = setmetatable({}, PlayerESP)
    self.player    = player
    self.visible   = false
    self.elements  = {}
    self.container = Utils:Create("ScreenGui", {
        Parent = CoreGui2, Name = "ESP_" .. player.Name, ResetOnSpawn = false
    })
    self:CreateElements()
    TrackedPlayers[player] = self
    return self
end

function PlayerESP:CreateElements()
    local e = self.elements
    local base = {
        Size = UDim2.new(0,100,0,20), AnchorPoint = Vector2.new(0.5,0.5),
        BackgroundTransparency = 1, Font = Enum.Font.GothamMedium,
        TextSize = ESP.FontSize, TextStrokeTransparency = 0.5,
        TextStrokeColor3 = Color3.fromRGB(0,0,0), Visible = false,
    }
    local function makeLabel(extra)
        local t = {}; for k,v in base do t[k]=v end; for k,v in extra do t[k]=v end
        local lbl = Utils:Create("TextLabel", t)
        Utils:Create("UIPadding", {Parent=lbl, PaddingLeft=UDim.new(0,2), PaddingRight=UDim.new(0,2)})
        return lbl
    end

    e.Name       = makeLabel({Parent=self.container, Position=UDim2.new(0.5,0,0,-11), TextColor3=Color3.fromRGB(255,255,255), RichText=true})
    e.Distance   = makeLabel({Parent=self.container, Position=UDim2.new(0.5,0,0,11),  TextColor3=Color3.fromRGB(255,255,255), RichText=true})
    e.Weapon     = makeLabel({Parent=self.container, Position=UDim2.new(0.5,0,0,31),  TextColor3=ESP.Drawing.Weapons.WeaponTextRGB, RichText=true})
    e.HealthText = makeLabel({Parent=self.container, Position=UDim2.new(0.5,0,0,31),  TextColor3=Color3.fromRGB(255,255,255)})

    e.Box         = Utils:Create("Frame",      {Parent=self.container, BackgroundColor3=Color3.fromRGB(0,0,0), BackgroundTransparency=0.75, BorderSizePixel=0, Visible=false})
    e.BoxGradient = Utils:Create("UIGradient", {Parent=e.Box, Enabled=ESP.Drawing.Boxes.GradientFill,
        Color=ColorSequence.new{ColorSequenceKeypoint.new(0,ESP.Drawing.Boxes.GradientFillRGB1), ColorSequenceKeypoint.new(1,ESP.Drawing.Boxes.GradientFillRGB2)}})
    e.BoxOutline  = Utils:Create("UIStroke",   {Parent=e.Box, Enabled=true, Thickness=1, Transparency=0,
        Color=ESP.Drawing.Boxes.Full.RGB or Color3.fromRGB(255,255,255), LineJoinMode=Enum.LineJoinMode.Miter})
    e.BoxOutlineGradient = Utils:Create("UIGradient", {Parent=e.BoxOutline, Enabled=ESP.Drawing.Boxes.Gradient,
        Color=ColorSequence.new{ColorSequenceKeypoint.new(0,ESP.Drawing.Boxes.GradientRGB1), ColorSequenceKeypoint.new(1,ESP.Drawing.Boxes.GradientRGB2)}})

    e.BehindHealthbar = Utils:Create("Frame", {Parent=self.container, ZIndex=1, BackgroundColor3=Color3.fromRGB(0,0,0), BackgroundTransparency=0, BorderSizePixel=0, Visible=false})
    Utils:Create("UIStroke", {Parent=e.BehindHealthbar, Enabled=true, Thickness=1, Transparency=0, Color=Color3.fromRGB(0,0,0), LineJoinMode=Enum.LineJoinMode.Miter})
    e.Healthbar = Utils:Create("Frame", {Parent=self.container, BackgroundColor3=Color3.fromRGB(255,255,255), BackgroundTransparency=0, BorderSizePixel=0, ZIndex=2, Visible=false})
    e.HealthbarGradient = Utils:Create("UIGradient", {Parent=e.Healthbar, Enabled=ESP.Drawing.Healthbar.Gradient, Rotation=-90,
        Color=ColorSequence.new{ColorSequenceKeypoint.new(0,ESP.Drawing.Healthbar.GradientRGB1), ColorSequenceKeypoint.new(0.5,ESP.Drawing.Healthbar.GradientRGB2), ColorSequenceKeypoint.new(1,ESP.Drawing.Healthbar.GradientRGB3)}})

    e.Chams = Utils:Create("Highlight", {Parent=CoreGui2, FillTransparency=1, OutlineTransparency=0,
        OutlineColor=ESP.Drawing.Chams.OutlineRGB, DepthMode=Enum.HighlightDepthMode.AlwaysOnTop, Enabled=false})

    local cc = ESP.Drawing.Boxes.Corner.RGB
    local function makeCorner() return Utils:Create("Frame", {Parent=self.container, BackgroundColor3=cc, BorderSizePixel=0, Visible=false}) end
    e.LeftTop=makeCorner(); e.LeftSide=makeCorner(); e.RightTop=makeCorner(); e.RightSide=makeCorner()
    e.BottomSide=makeCorner(); e.BottomDown=makeCorner(); e.BottomRightSide=makeCorner(); e.BottomRightDown=makeCorner()
end

function PlayerESP:Check()
    local character = self.player.Character
    local rootpart  = character and (
        character:FindFirstChild("HumanoidRootPart") or
        character:FindFirstChild("Torso") or
        character:FindFirstChild("UpperTorso")
    )
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not character or not rootpart or not humanoid or humanoid.Health <= 0 then return false end
    local sp, sv = camera:WorldToViewportPoint(rootpart.Position)
    if not sv then return false end
    local distance = (rootpart.Position - camera.CFrame.Position).Magnitude / 3.5714285714
    if distance > ESP.MaxDistance then return false end
    if ESP.TeamCheck and isSameTeam(lplayer, self.player) then return false end
    return true, {
        character    = character,
        rootpart     = rootpart,
        humanoid     = humanoid,
        position     = Vector2.new(sp.X, sp.Y),
        screenPos    = sp,
        distance     = distance,
        health       = humanoid.Health,
        maxhealth    = humanoid.MaxHealth,
        healthfactor = humanoid.Health / humanoid.MaxHealth,
    }
end

function PlayerESP:GetWeaponData(character)
    local tool = character:FindFirstChildOfClass("Tool")
    return tool and tool.Name or "None"
end

function PlayerESP:BuildNameText(distance)
    local distText = ESP.Drawing.Distances.Position == "Text" and string.format(" [%d]", math.floor(distance)) or ""
    if self.player.Name == SPECIAL_NAME then
        return string.format('(<font color="rgb(255, 0, 242)">ObfHub</font>) %s%s', self.player.Name, distText)
    elseif ESP.Options.Friendcheck and lplayer:IsFriendsWith(self.player.UserId) then
        local r,g,b = ESP.Options.FriendcheckRGB.R*255, ESP.Options.FriendcheckRGB.G*255, ESP.Options.FriendcheckRGB.B*255
        return string.format('(<font color="rgb(%d, %d, %d)">F</font>) %s%s', r, g, b, self.player.Name, distText)
    else
        return string.format('(<font color="rgb(255, 0, 0)">E</font>) %s%s', self.player.Name, distText)
    end
end

function PlayerESP:HideAll()
    for _, element in pairs(self.elements) do
        if typeof(element) == "Instance" then
            if element:IsA("GuiObject")  then element.Visible  = false
            elseif element:IsA("Highlight") then element.Enabled = false end
        end
    end
    self.visible = false
end

function PlayerESP:Step()
    if not ESP.Enabled then self:HideAll(); return end
    local ok, data = self:Check()
    if not ok then self:HideAll(); return end
    self.visible = true
    local e = self.elements

    local HRP = data.rootpart
    local Pos = camera:WorldToScreenPoint(HRP.Position)
    local fovScale   = math.tan(math.rad(40)) / math.tan(math.rad(camera.FieldOfView / 2))
    local scaleFactor = (HRP.Size.Y * camera.ViewportSize.Y) / (Pos.Z * 2)
    local w, h = 3 * scaleFactor * fovScale, 4.5 * scaleFactor * fovScale

    if ESP.FadeOut.OnDistance then
        for _, element in pairs(e) do
            if typeof(element) == "Instance"
                and element ~= e.BoxGradient
                and element ~= e.BoxOutlineGradient
                and element ~= e.HealthbarGradient
            then Utils:FadeOutOnDist(element, data.distance) end
        end
    end

    -- Chams
    if ESP.Drawing.Chams.Enabled then
        e.Chams.Adornee      = data.character
        e.Chams.Enabled      = true
        e.Chams.FillColor    = ESP.Drawing.Chams.FillRGB
        e.Chams.OutlineColor = ESP.Drawing.Chams.OutlineRGB
        if ESP.Drawing.Chams.Thermal then
            local breathe = math.atan(math.sin(tick() * 2)) * 2 / math.pi
            e.Chams.FillTransparency    = ESP.Drawing.Chams.Fill_Transparency    * breathe * 0.01
            e.Chams.OutlineTransparency = ESP.Drawing.Chams.Outline_Transparency * breathe * 0.01
        else
            e.Chams.FillTransparency    = ESP.Drawing.Chams.Fill_Transparency    * 0.01
            e.Chams.OutlineTransparency = ESP.Drawing.Chams.Outline_Transparency * 0.01
        end
        e.Chams.DepthMode = ESP.Drawing.Chams.VisibleCheck and Enum.HighlightDepthMode.Occluded or Enum.HighlightDepthMode.AlwaysOnTop
    else
        e.Chams.Enabled = false
    end

    -- Corner boxes
    if ESP.Drawing.Boxes.Corner.Enabled then
        local cc = ESP.Drawing.Boxes.Corner.RGB; local T = 1
        local cW, cH = w/5, h/5
        local function setCorner(f,x,y,sw,sh,ax,ay)
            f.Visible=true; f.BackgroundColor3=cc
            f.Position=UDim2.new(0,x,0,y); f.Size=UDim2.new(0,sw,0,sh)
            if ax then f.AnchorPoint=Vector2.new(ax,ay) end
        end
        setCorner(e.LeftTop,         Pos.X-w/2,   Pos.Y-h/2, cW, T)
        setCorner(e.LeftSide,        Pos.X-w/2,   Pos.Y-h/2, T,  cH)
        setCorner(e.BottomSide,      Pos.X-w/2,   Pos.Y+h/2, T,  cH, 0,1)
        setCorner(e.BottomDown,      Pos.X-w/2,   Pos.Y+h/2, cW, T,  0,1)
        setCorner(e.RightTop,        Pos.X+w/2,   Pos.Y-h/2, cW, T,  1,0)
        setCorner(e.RightSide,       Pos.X+w/2-T, Pos.Y-h/2, T,  cH)
        setCorner(e.BottomRightSide, Pos.X+w/2,   Pos.Y+h/2, T,  cH, 1,1)
        setCorner(e.BottomRightDown, Pos.X+w/2,   Pos.Y+h/2, cW, T,  1,1)
    else
        e.LeftTop.Visible=false; e.LeftSide.Visible=false; e.BottomSide.Visible=false; e.BottomDown.Visible=false
        e.RightTop.Visible=false; e.RightSide.Visible=false; e.BottomRightSide.Visible=false; e.BottomRightDown.Visible=false
    end

    -- Full box
    e.Box.Visible  = true
    e.Box.Position = UDim2.new(0, Pos.X-w/2, 0, Pos.Y-h/2)
    e.Box.Size     = UDim2.new(0, w, 0, h)
    e.BoxOutline.Enabled  = ESP.Drawing.Boxes.Full.Enabled
    e.BoxOutlineGradient.Enabled = ESP.Drawing.Boxes.Full.Enabled and ESP.Drawing.Boxes.Gradient
    e.BoxOutlineGradient.Color   = ColorSequence.new{ColorSequenceKeypoint.new(0,ESP.Drawing.Boxes.GradientRGB1), ColorSequenceKeypoint.new(1,ESP.Drawing.Boxes.GradientRGB2)}
    if ESP.Drawing.Boxes.Filled.Enabled then
        e.BoxGradient.Enabled = ESP.Drawing.Boxes.GradientFill
        e.BoxGradient.Color   = ColorSequence.new{ColorSequenceKeypoint.new(0,ESP.Drawing.Boxes.GradientFillRGB1), ColorSequenceKeypoint.new(1,ESP.Drawing.Boxes.GradientFillRGB2)}
        e.Box.BackgroundColor3       = ESP.Drawing.Boxes.GradientFill and Color3.fromRGB(255,255,255) or ESP.Drawing.Boxes.Filled.RGB
        e.Box.BackgroundTransparency = ESP.Drawing.Boxes.Filled.Transparency
    else
        e.Box.BackgroundTransparency = 1; e.BoxGradient.Enabled = false
    end
    if ESP.Drawing.Boxes.Animate then
        RotationAngle = RotationAngle + (tick()-Tick) * ESP.Drawing.Boxes.RotationSpeed * math.cos(math.pi/4*tick()-math.pi/2)
        e.BoxGradient.Rotation = RotationAngle; e.BoxOutlineGradient.Rotation = RotationAngle
    else
        e.BoxGradient.Rotation = -45; e.BoxOutlineGradient.Rotation = -45
    end
    Tick = tick()

    -- Healthbar
    if ESP.Drawing.Healthbar.Enabled then
        local hbW = 2; local hbX = Pos.X - w/2 - hbW - 4
        e.Healthbar.Visible        = true
        e.BehindHealthbar.Visible  = true
        e.BehindHealthbar.Position = UDim2.new(0, hbX-1,  0, Pos.Y-h/2-1)
        e.BehindHealthbar.Size     = UDim2.new(0, hbW+2,  0, h+2)
        e.Healthbar.Position       = UDim2.new(0, hbX,    0, Pos.Y-h/2+h*(1-data.healthfactor))
        e.Healthbar.Size           = UDim2.new(0, hbW,    0, h*data.healthfactor)
        e.HealthbarGradient.Color  = ColorSequence.new{
            ColorSequenceKeypoint.new(0,   ESP.Drawing.Healthbar.GradientRGB1),
            ColorSequenceKeypoint.new(0.5, ESP.Drawing.Healthbar.GradientRGB2),
            ColorSequenceKeypoint.new(1,   ESP.Drawing.Healthbar.GradientRGB3),
        }
        if ESP.Drawing.Healthbar.HealthText and data.health < data.maxhealth then
            e.HealthText.Visible  = true
            e.HealthText.Position = UDim2.new(0, hbX-14, 0, Pos.Y-h/2+h*(1-data.healthfactor))
            e.HealthText.Text     = tostring(math.floor(data.healthfactor * 100))
            e.HealthText.TextColor3 = ESP.Drawing.Healthbar.Lerp
                and (data.healthfactor>=0.75 and Color3.fromRGB(0,255,0)
                  or data.healthfactor>=0.5  and Color3.fromRGB(255,255,0)
                  or data.healthfactor>=0.25 and Color3.fromRGB(255,170,0)
                  or Color3.fromRGB(255,0,0))
                or ESP.Drawing.Healthbar.HealthTextRGB
        else e.HealthText.Visible = false end
    else
        e.Healthbar.Visible = false; e.BehindHealthbar.Visible = false; e.HealthText.Visible = false
    end

    -- Names
    if ESP.Drawing.Names.Enabled then
        e.Name.Visible    = true
        e.Name.Text       = self:BuildNameText(data.distance)
        e.Name.Position   = UDim2.new(0, Pos.X, 0, Pos.Y-h/2-9)
        e.Name.TextColor3 = ESP.Drawing.Names.RGB
    else e.Name.Visible = false end

    -- Distance (bottom)
    if ESP.Drawing.Distances.Enabled and ESP.Drawing.Distances.Position == "Bottom" then
        e.Distance.Visible    = true
        e.Distance.Position   = UDim2.new(0, Pos.X, 0, Pos.Y+h/2+7)
        e.Distance.Text       = string.format("%d meters", math.floor(data.distance))
        e.Distance.TextColor3 = ESP.Drawing.Distances.RGB
    else e.Distance.Visible = false end

    -- Weapon
    if ESP.Drawing.Weapons.Enabled then
        e.Weapon.Visible    = true
        e.Weapon.Text       = self:GetWeaponData(data.character)
        e.Weapon.TextColor3 = ESP.Drawing.Weapons.WeaponTextRGB
        e.Weapon.Position   = UDim2.new(0, Pos.X, 0, Pos.Y+h/2+(ESP.Drawing.Distances.Position=="Bottom" and 18 or 8))
    else e.Weapon.Visible = false end
end

function PlayerESP:Destroy()
    if self.elements and self.elements.Chams then self.elements.Chams:Destroy() end
    if self.container then self.container:Destroy() end
    TrackedPlayers[self.player] = nil
end

local function TrackPlayer(player)
    if player == lplayer then return end
    if TrackedPlayers[player] then return end
    PlayerESP.new(player)
    player.AncestryChanged:Connect(function()
        if not player.Parent and TrackedPlayers[player] then
            TrackedPlayers[player]:Destroy()
        end
    end)
end

for _, p in ipairs(Players2:GetPlayers()) do TrackPlayer(p) end
Players2.PlayerAdded:Connect(TrackPlayer)
RunService2.RenderStepped:Connect(function()
    if ESP.AutoStep then
        for _, esp in pairs(TrackedPlayers) do esp:Step() end
    end
end)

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
Section:Toggle({ Name = "Enable ESP",      Default = false,                          callback = function(v) ESP.Enabled = v end })
Section:Slider({ Name = "Max Distance",    Flag = "ESP_MaxDist", Min = 0, Max = 800, Default = 200, Decimal = 1, Callback = function(v) ESP.MaxDistance = v end })
Section:Toggle({ Name = "Team Check",      Default = false,                          callback = function(v) ESP.TeamCheck = v end })

local boxesFillT = Section:Toggle({ Name = "Boxes Fill", Default = false, callback = function(v) ESP.Drawing.Boxes.Filled.Enabled = v end })
boxesFillT:Colorpicker({ Name = "Fill 1", Flag = "BF1", Color = ESP.Drawing.Boxes.GradientFillRGB1, Callback = function(c) ESP.Drawing.Boxes.GradientFillRGB1 = c end })
boxesFillT:Colorpicker({ Name = "Fill 2", Flag = "BF2", Color = ESP.Drawing.Boxes.GradientFillRGB2, Callback = function(c) ESP.Drawing.Boxes.GradientFillRGB2 = c end })

Section:Toggle({ Name = "Boxes Animate",   Default = true,  callback = function(v) ESP.Drawing.Boxes.Animate = v end })
Section:Dropdown({ Name = "Box Type", Flag = "BoxType", Options = {"Full","Corners","Disabled"}, Default = "Corners",
    Callback = function(o)
        if o == "Full"     then ESP.Drawing.Boxes.Full.Enabled=true;  ESP.Drawing.Boxes.Corner.Enabled=false
        elseif o=="Corners"    then ESP.Drawing.Boxes.Full.Enabled=false; ESP.Drawing.Boxes.Corner.Enabled=true
        elseif o=="Disabled"   then ESP.Drawing.Boxes.Full.Enabled=false; ESP.Drawing.Boxes.Corner.Enabled=false end
    end
})

Section:Toggle({ Name = "Show Names",      Default = true,  callback = function(v) ESP.Drawing.Names.Enabled = v end })

local weapT = Section:Toggle({ Name = "Show Weapons", Default = true, callback = function(v) ESP.Drawing.Weapons.Enabled = v end })
weapT:Colorpicker({ Name = "Weapon Color", Flag = "WeapC", Color = ESP.Drawing.Weapons.WeaponTextRGB, Callback = function(c) ESP.Drawing.Weapons.WeaponTextRGB = c end })

Section:Toggle({ Name = "Distance",        Default = true,  callback = function(v) ESP.Drawing.Distances.Enabled = v end })

local healthT = Section:Toggle({ Name = "Healthbar", Default = true, callback = function(v) ESP.Drawing.Healthbar.Enabled = v end })
Section:Toggle({ Name = "Healthbar Text",  Default = true,  callback = function(v) ESP.Drawing.Healthbar.HealthText = v end })
healthT:Colorpicker({ Name = "HP G1", Flag = "G1", Color = ESP.Drawing.Healthbar.GradientRGB1, Callback = function(c) ESP.Drawing.Healthbar.GradientRGB1 = c end })
healthT:Colorpicker({ Name = "HP G2", Flag = "G2", Color = ESP.Drawing.Healthbar.GradientRGB2, Callback = function(c) ESP.Drawing.Healthbar.GradientRGB2 = c end })
healthT:Colorpicker({ Name = "HP G3", Flag = "G3", Color = ESP.Drawing.Healthbar.GradientRGB3, Callback = function(c) ESP.Drawing.Healthbar.GradientRGB3 = c end })

local chamsT = Section:Toggle({ Name = "Chams", Default = true, callback = function(v) ESP.Drawing.Chams.Enabled = v end })
Section:Toggle({ Name = "Thermal Effect",  Default = true,  callback = function(v) ESP.Drawing.Chams.Thermal = v end })
Section:Toggle({ Name = "Visible Check",   Default = false, callback = function(v) ESP.Drawing.Chams.VisibleCheck = v end })
chamsT:Colorpicker({ Name = "Outline", Flag = "ChamsO", Color = ESP.Drawing.Chams.OutlineRGB, Callback = function(c) ESP.Drawing.Chams.OutlineRGB = c end })
chamsT:Colorpicker({ Name = "Fill",    Flag = "ChamsF", Color = ESP.Drawing.Chams.FillRGB,    Callback = function(c) ESP.Drawing.Chams.FillRGB    = c end })

-- ESP preview widget (right side)
Library:ESPPreview(Preview, ESP)

-- Config saving
Library:Configs(Window)
Library.Notifications:Create({ Name = "ESP loaded!", LifeTime = 3 })