if not memorystats then memorystats={} memorystats.cache=function(a)end memorystats.restore=function(a)end end
    for i,v in pairs(({"Internal","HttpCache","Instances","Signals","Script","PhysicsCollision","PhysicsParts","GraphicsSolidModels","GraphicsMeshParts","GraphicsParticles","GraphicsParts","GraphicsSpatialHash","GraphicsTerrain","GraphicsTexture","GraphicsTextureCharacter","Sounds","StreamingSounds","TerrainVoxels","Gui","Animation","Navigation","GeometryCSG"})) do
        memorystats.cache(v)
    end
    local environment = getgenv()
    local previousLibrary = environment.Library
    if type(previousLibrary) == "table" and type(previousLibrary.Unload) == "function" then
        previousLibrary:Unload()
    end

    environment.Loaded = false
    environment.Library = nil

    -- Variables 
        -- Services
        local InputService, HttpService, GuiService, RunService, Stats, CoreGui, TweenService, SoundService, Workspace, Players = cloneref(game:GetService("UserInputService")), cloneref(game:GetService("HttpService")), cloneref(game:GetService("GuiService")), cloneref(game:GetService("RunService")), cloneref(game:GetService("Stats")), gethui(), cloneref(game:GetService("TweenService")), cloneref(game:GetService("SoundService")), cloneref(game:GetService("Workspace")), cloneref(game:GetService("Players"))
        local Camera, lp, gui_offset = Workspace.CurrentCamera, Players.LocalPlayer, GuiService:GetGuiInset().Y
        local mouse = lp:GetMouse()
        local iconsChunk, iconsError = loadstring(game:HttpGet("https://raw.githubusercontent.com/obfhub/devteam/refs/heads/main/lucideicons"))
        assert(iconsChunk, "[ObfHub] Failed to compile Lucide icons: " .. tostring(iconsError))
        local LucideIcons = iconsChunk()
        assert(type(LucideIcons) == "table", "[ObfHub] Lucide icons did not return a table")
        -- Mobile detection
        local isMobile = InputService.TouchEnabled and not InputService.KeyboardEnabled
        local HEARTBEAT_INTERVAL = 300
        -- Data types
        local vec2, vec3, dim2, dim, rect, dim_offset = Vector2.new, Vector3.new, UDim2.new, UDim.new, Rect.new, UDim2.fromOffset

        -- Extra data types
        local color, rgb, hex, hsv, rgbseq, rgbkey, numseq, numkey = Color3.new, Color3.fromRGB, Color3.fromHex, Color3.fromHSV, ColorSequence.new, ColorSequenceKeypoint.new, NumberSequence.new, NumberSequenceKeypoint.new
    -- 

    -- Library init
        local Library = {
            Directory = "xezios",
            Folders = {
                "/fonts",
                "/configs",
            },
            Flags = {},
            
            ConfigFlags = {},
            Connections = {},   
            Notifications = {Notifs = {}},
            OpenElement = {}; -- type: table or userdata

            -- Keybind list registry: [Flag] = {Name, KeyLabel, ActiveRef}
            KeybindRegistry = {};
        }
        environment.Library = Library

        local themes = {
            preset = {
                accent = rgb(255, 0, 242),
                window_outline = rgb(0, 0, 0),
                inline = rgb(25, 27, 27),
                background = rgb(17, 19, 19),
                visible_backgrounds = rgb(20, 23, 22),
                text_color = rgb(221, 223, 222),
                glow = rgb(0, 0, 0),
                deselected = rgb(89, 91, 91),
            },
            utility = {},
            gradients = {
                Selected = {};
                Deselected = {};
            },
        }

        for theme,color in themes.preset do 
            themes.utility[theme] = {
                BackgroundColor3 = {}; 	
                TextColor3 = {};
                ImageColor3 = {};
                ScrollBarImageColor3 = {};
                Color = {};
            }
        end 

        local Keys = {
            [Enum.KeyCode.LeftShift] = "LS",
            [Enum.KeyCode.RightShift] = "RS",
            [Enum.KeyCode.LeftControl] = "LC",
            [Enum.KeyCode.RightControl] = "RC",
            [Enum.KeyCode.Insert] = "INS",
            [Enum.KeyCode.Backspace] = "BS",
            [Enum.KeyCode.Return] = "Ent",
            [Enum.KeyCode.LeftAlt] = "LA",
            [Enum.KeyCode.RightAlt] = "RA",
            [Enum.KeyCode.CapsLock] = "CAPS",
            [Enum.KeyCode.One] = "1",
            [Enum.KeyCode.Two] = "2",
            [Enum.KeyCode.Three] = "3",
            [Enum.KeyCode.Four] = "4",
            [Enum.KeyCode.Five] = "5",
            [Enum.KeyCode.Six] = "6",
            [Enum.KeyCode.Seven] = "7",
            [Enum.KeyCode.Eight] = "8",
            [Enum.KeyCode.Nine] = "9",
            [Enum.KeyCode.Zero] = "0",
            [Enum.KeyCode.KeypadOne] = "Num1",
            [Enum.KeyCode.KeypadTwo] = "Num2",
            [Enum.KeyCode.KeypadThree] = "Num3",
            [Enum.KeyCode.KeypadFour] = "Num4",
            [Enum.KeyCode.KeypadFive] = "Num5",
            [Enum.KeyCode.KeypadSix] = "Num6",
            [Enum.KeyCode.KeypadSeven] = "Num7",
            [Enum.KeyCode.KeypadEight] = "Num8",
            [Enum.KeyCode.KeypadNine] = "Num9",
            [Enum.KeyCode.KeypadZero] = "Num0",
            [Enum.KeyCode.Minus] = "-",
            [Enum.KeyCode.Equals] = "=",
            [Enum.KeyCode.Tilde] = "~",
            [Enum.KeyCode.LeftBracket] = "[",
            [Enum.KeyCode.RightBracket] = "]",
            [Enum.KeyCode.RightParenthesis] = ")",
            [Enum.KeyCode.LeftParenthesis] = "(",
            [Enum.KeyCode.Semicolon] = ",",
            [Enum.KeyCode.Quote] = "'",
            [Enum.KeyCode.BackSlash] = "\\",
            [Enum.KeyCode.Comma] = ",",
            [Enum.KeyCode.Period] = ".",
            [Enum.KeyCode.Slash] = "/",
            [Enum.KeyCode.Asterisk] = "*",
            [Enum.KeyCode.Plus] = "+",
            [Enum.KeyCode.Period] = ".",
            [Enum.KeyCode.Backquote] = "`",
            [Enum.UserInputType.MouseButton1] = "MB1",
            [Enum.UserInputType.MouseButton2] = "MB2",
            [Enum.UserInputType.MouseButton3] = "MB3",
            [Enum.KeyCode.Escape] = "ESC",
            [Enum.KeyCode.Space] = "SPC",
        }
        
        Library.__index = Library

        for _,path in Library.Folders do 
            makefolder(Library.Directory .. path)
        end

        local Flags = Library.Flags 
        local ConfigFlags = Library.ConfigFlags
        local Notifications = Library.Notifications 
    --

    -- =========================
    -- Playerlist
    -- =========================
    function Library:Playerlist(properties)
        properties = properties or {}

        local Cfg = {
            Callback    = properties.Callback or function() end,
            Items       = {},
        }

        local PriorityColors = {
            ["Enemy"]    = rgb(255, 60, 60),
            ["Priority"] = rgb(255, 220, 0),
            ["Neutral"]  = themes.preset.deselected,
            ["Friendly"] = rgb(0, 220, 220),
        }

        local PlayerData   = {}
        local SelectedName = nil
        local InfoUpdateConnection = nil
        local IsSpectating = false
        local InfoItems = {}

        local function stopSpectate()
            if not IsSpectating then return end
            IsSpectating = false
            local lchar = Players.LocalPlayer.Character
            local lhum  = lchar and lchar:FindFirstChild("Humanoid")
            if lhum then
                Workspace.CurrentCamera.CameraSubject = lhum
            end
            if InfoItems.SpectateBtn then
                Library:Tween(InfoItems.SpectateBtn, { BackgroundColor3 = rgb(40, 42, 42) })
                for _, c in InfoItems.SpectateBtn:GetDescendants() do
                    if c:IsA("TextLabel") then c.Text = "Spectate" end
                end
            end
        end

        local function startInfoUpdate(playerName)
            if InfoUpdateConnection then
                InfoUpdateConnection:Disconnect()
                InfoUpdateConnection = nil
            end
            if not playerName then return end
            InfoUpdateConnection = RunService.Heartbeat:Connect(function()
                if not PlayerData[playerName] then
                    InfoUpdateConnection:Disconnect()
                    InfoUpdateConnection = nil
                    return
                end
                local plr  = Players:FindFirstChild(playerName)
                if not plr then return end
                local char = plr.Character
                local hrp  = char and char:FindFirstChild("HumanoidRootPart")
                local hum  = char and char:FindFirstChild("Humanoid")
                local lchar = Players.LocalPlayer.Character
                local lhrp  = lchar and lchar:FindFirstChild("HumanoidRootPart")

                if InfoItems.HealthLabel then
                    if hum then
                        local hp    = math.floor(hum.Health)
                        local maxhp = math.floor(hum.MaxHealth)
                        local pct   = maxhp > 0 and (hum.Health / hum.MaxHealth) or 0
                        InfoItems.HealthLabel.Text = "Health: " .. hp .. " / " .. maxhp
                        local hcol = pct > 0.6 and rgb(0, 200, 100) or pct > 0.3 and rgb(255, 200, 0) or rgb(255, 60, 60)
                        InfoItems.HealthLabel.TextColor3 = hcol
                        if InfoItems.HealthBarFill then
                            InfoItems.HealthBarFill.Size             = dim2(math.clamp(pct, 0, 1), 0, 1, 0)
                            InfoItems.HealthBarFill.BackgroundColor3 = hcol
                        end
                    else
                        InfoItems.HealthLabel.Text      = "Health: —"
                        InfoItems.HealthLabel.TextColor3 = themes.preset.deselected
                        if InfoItems.HealthBarFill then
                            InfoItems.HealthBarFill.Size = dim2(0, 0, 1, 0)
                        end
                    end
                end

                if InfoItems.DistLabel then
                    if hrp and lhrp then
                        local dist = math.floor((hrp.Position - lhrp.Position).Magnitude)
                        InfoItems.DistLabel.Text = "Distance: " .. dist .. "m"
                    else
                        InfoItems.DistLabel.Text = "Distance: —"
                    end
                end

                if InfoItems.ToolLabel then
                    if char then
                        local tool = char:FindFirstChildOfClass("Tool")
                        InfoItems.ToolLabel.Text = "Tool: " .. (tool and tool.Name or "None")
                    else
                        InfoItems.ToolLabel.Text = "Tool: —"
                    end
                end
            end)
        end

        local function clearInfo()
            if InfoUpdateConnection then
                InfoUpdateConnection:Disconnect()
                InfoUpdateConnection = nil
            end
            stopSpectate()
            if InfoItems.NameLabel    then InfoItems.NameLabel.Text    = "User: —"    end
            if InfoItems.DisplayLabel then InfoItems.DisplayLabel.Text = "Display: —" end
            if InfoItems.UIDLabel     then InfoItems.UIDLabel.Text     = "UID: —"     end
            if InfoItems.TeamLabel    then InfoItems.TeamLabel.Text    = "Team: —"    end
            if InfoItems.FriendLabel  then
                InfoItems.FriendLabel.Text      = "Friend: —"
                InfoItems.FriendLabel.TextColor3 = themes.preset.deselected
            end
            if InfoItems.FriendBadge  then InfoItems.FriendBadge.Visible = false end
            if InfoItems.Avatar       then InfoItems.Avatar.Image         = "rbxassetid://0" end
            if InfoItems.HealthLabel  then
                InfoItems.HealthLabel.Text      = "Health: —"
                InfoItems.HealthLabel.TextColor3 = themes.preset.deselected
            end
            if InfoItems.HealthBarFill then InfoItems.HealthBarFill.Size = dim2(0, 0, 1, 0) end
            if InfoItems.DistLabel    then InfoItems.DistLabel.Text   = "Distance: —" end
            if InfoItems.ToolLabel    then InfoItems.ToolLabel.Text   = "Tool: —"     end
        end

        local Items = Cfg.Items; do
            Items.Holder = Library:Create("Frame", {
                Parent              = self.Items.Elements;
                Name                = "\0";
                BackgroundTransparency = 1;
                Size                = dim2(1, 0, 0, 0);
                AutomaticSize       = Enum.AutomaticSize.Y;
                BorderSizePixel     = 0;
                BackgroundColor3    = rgb(255, 255, 255);
            })
            Library:Create("UIListLayout", {
                Parent    = Items.Holder;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Padding   = dim(0, 4);
            })

            local SearchOutline = Library:Create("Frame", {
                Parent           = Items.Holder;
                Name             = "\0";
                Size             = dim2(1, 0, 0, 20);
                BorderSizePixel  = 0;
                BackgroundColor3 = themes.preset.inline;
            }) Library:Themify(SearchOutline, "inline", "BackgroundColor3")

            local SearchInline = Library:Create("Frame", {
                Parent           = SearchOutline;
                Name             = "\0";
                Position         = dim2(0, 1, 0, 1);
                Size             = dim2(1, -2, 1, -2);
                BorderSizePixel  = 0;
                BackgroundColor3 = rgb(31, 31, 31);
            })

            Items.SearchBox = Library:Create("TextBox", {
                Parent               = SearchInline;
                Name                 = "\0";
                Position             = dim2(0, 5, 0, 0);
                Size                 = dim2(1, -10, 1, 0);
                BackgroundTransparency = 1;
                Font                 = Enum.Font.Code;
                TextSize             = 13;
                TextColor3           = themes.preset.text_color;
                PlaceholderText      = "Search players...";
                PlaceholderColor3    = themes.preset.deselected;
                Text                 = "";
                ClearTextOnFocus     = false;
                TextXAlignment       = Enum.TextXAlignment.Left;
                BorderSizePixel      = 0;
            }) Library:Themify(Items.SearchBox, "text_color", "TextColor3")

            local ListOutline = Library:Create("Frame", {
                Parent           = Items.Holder;
                Name             = "\0";
                Size             = dim2(1, 0, 0, 200);
                BorderSizePixel  = 0;
                BackgroundColor3 = themes.preset.inline;
            }) Library:Themify(ListOutline, "inline", "BackgroundColor3")

            local ListInline = Library:Create("Frame", {
                Parent           = ListOutline;
                Name             = "\0";
                Position         = dim2(0, 1, 0, 1);
                Size             = dim2(1, -2, 1, -2);
                BorderSizePixel  = 0;
                BackgroundColor3 = rgb(20, 23, 22);
            })

            Items.ScrollFrame = Library:Create("ScrollingFrame", {
                Parent                 = ListInline;
                Name                   = "\0";
                Size                   = dim2(1, 0, 1, 0);
                BackgroundTransparency = 1;
                BorderSizePixel        = 0;
                ScrollBarThickness     = isMobile and 4 or 2;
                ScrollBarImageColor3   = themes.preset.accent;
                CanvasSize             = dim2(0, 0, 0, 0);
                AutomaticCanvasSize    = Enum.AutomaticSize.Y;
            }) Library:Themify(Items.ScrollFrame, "accent", "ScrollBarImageColor3")

            Library:Create("UIListLayout", {
                Parent    = Items.ScrollFrame;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Padding   = dim(0, 0);
            })

            Items.PrioritySection = Library:Create("Frame", {
                Parent               = Items.Holder;
                Name                 = "\0";
                Size                 = dim2(1, 0, 0, 0);
                AutomaticSize        = Enum.AutomaticSize.Y;
                BackgroundTransparency = 1;
                BorderSizePixel      = 0;
            })

            local fakeSection = setmetatable({
                Items = { Elements = Items.PrioritySection }
            }, Library)

            Items.PriorityDropdown = fakeSection:Dropdown({
                Name     = "Priority";
                Flag     = (properties.Flag or "Playerlist") .. "_priority";
                Options  = { "Enemy", "Priority", "Neutral", "Friendly" };
                Default  = "Neutral";
                Callback = function(selected)
                    if not SelectedName then return end
                    local path = PlayerData[SelectedName]
                    if not path then return end
                    path.priority = selected
                    local col = PriorityColors[selected] or themes.preset.deselected
                    Library:Tween(path.priorityLabel, { TextColor3 = col })
                    path.priorityLabel.Text = selected
                end;
            })
        end

        local infoParent
        if properties.InfoSection and properties.InfoSection.Items and properties.InfoSection.Items.Elements then
            infoParent = properties.InfoSection.Items.Elements
        else
            infoParent = Library:Create("Frame", {
                Parent               = Items.Holder;
                Name                 = "\0";
                Position             = dim2(0, 0, 0, 250);
                Size                 = dim2(1, 0, 0, 0);
                AutomaticSize        = Enum.AutomaticSize.Y;
                BackgroundTransparency = 1;
                BorderSizePixel      = 0;
            })
        end

        do
            local function makeLabel(parent, text, color)
                local lbl = Library:Create("TextLabel", {
                    Parent               = parent;
                    Name                 = "\0";
                    Size                 = dim2(1, 0, 0, 13);
                    BackgroundTransparency = 1;
                    Font                 = Enum.Font.Code;
                    TextSize             = 12;
                    TextColor3           = color or themes.preset.deselected;
                    Text                 = text;
                    TextXAlignment       = Enum.TextXAlignment.Left;
                    BorderSizePixel      = 0;
                    TextTruncate         = Enum.TextTruncate.AtEnd;
                })
                if not color then Library:Themify(lbl, "deselected", "TextColor3") end
                return lbl
            end

            local AvatarRow = Library:Create("Frame", {
                Parent               = infoParent;
                Name                 = "\0";
                Size                 = dim2(1, 0, 0, 52);
                BackgroundTransparency = 1;
                BorderSizePixel      = 0;
            })

            Library:Create("UIListLayout", {
                Parent    = infoParent;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Padding   = dim(0, 5);
            })

            local AvatarOutline = Library:Create("Frame", {
                Parent           = AvatarRow;
                Name             = "\0";
                Size             = dim2(0, 52, 0, 52);
                BorderSizePixel  = 0;
                BackgroundColor3 = themes.preset.inline;
            }) Library:Themify(AvatarOutline, "inline", "BackgroundColor3")

            local AvatarInline = Library:Create("Frame", {
                Parent           = AvatarOutline;
                Name             = "\0";
                Position         = dim2(0, 1, 0, 1);
                Size             = dim2(1, -2, 1, -2);
                BorderSizePixel  = 0;
                BackgroundColor3 = rgb(20, 23, 22);
            })

            InfoItems.Avatar = Library:Create("ImageLabel", {
                Parent               = AvatarInline;
                Name                 = "\0";
                Size                 = dim2(1, 0, 1, 0);
                BackgroundTransparency = 1;
                BorderSizePixel      = 0;
                Image                = "rbxassetid://0";
                ScaleType            = Enum.ScaleType.Crop;
            })

            InfoItems.FriendBadge = Library:Create("Frame", {
                Parent           = AvatarOutline;
                Name             = "\0";
                AnchorPoint      = vec2(1, 1);
                Position         = dim2(1, 3, 1, 3);
                Size             = dim2(0, 14, 0, 14);
                BorderSizePixel  = 0;
                BackgroundColor3 = rgb(0, 200, 100);
                Visible          = false;
            })
            Library:Create("UICorner", { Parent = InfoItems.FriendBadge; CornerRadius = dim(0, 999) })
            Library:Create("TextLabel", {
                Parent               = InfoItems.FriendBadge;
                Size                 = dim2(1, 0, 1, 0);
                BackgroundTransparency = 1;
                Font                 = Enum.Font.Code;
                TextSize             = 8;
                TextColor3           = rgb(255, 255, 255);
                Text                 = "F";
                BorderSizePixel      = 0;
            })

            local TextCol = Library:Create("Frame", {
                Parent               = AvatarRow;
                Name                 = "\0";
                Position             = dim2(0, 58, 0, 0);
                Size                 = dim2(1, -58, 1, 0);
                BackgroundTransparency = 1;
                BorderSizePixel      = 0;
            })

            Library:Create("UIListLayout", {
                Parent    = TextCol;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Padding   = dim(0, 2);
            })

            InfoItems.NameLabel    = makeLabel(TextCol, "User: —")
            InfoItems.DisplayLabel = makeLabel(TextCol, "Display: —")
            InfoItems.UIDLabel     = makeLabel(TextCol, "UID: —")
            InfoItems.TeamLabel    = makeLabel(TextCol, "Team: —")
            InfoItems.FriendLabel  = makeLabel(TextCol, "Friend: —")

            Library:Create("Frame", {
                Parent           = infoParent;
                Name             = "\0";
                Size             = dim2(1, 0, 0, 1);
                BorderSizePixel  = 0;
                BackgroundColor3 = themes.preset.inline;
            })
            Library:Themify(Library:Create("Frame", {
                Parent           = infoParent;
                Name             = "\0";
                Size             = dim2(1, 0, 0, 1);
                BorderSizePixel  = 0;
                BackgroundColor3 = themes.preset.inline;
            }), "inline", "BackgroundColor3")

            local HealthBarOuter = Library:Create("Frame", {
                Parent           = infoParent;
                Name             = "\0";
                Size             = dim2(1, 0, 0, 5);
                BorderSizePixel  = 0;
                BackgroundColor3 = rgb(30, 32, 32);
            })
            Library:Create("UICorner", { Parent = HealthBarOuter; CornerRadius = dim(0, 3) })

            InfoItems.HealthBarFill = Library:Create("Frame", {
                Parent           = HealthBarOuter;
                Name             = "\0";
                Size             = dim2(0, 0, 1, 0);
                BorderSizePixel  = 0;
                BackgroundColor3 = rgb(0, 200, 100);
            })
            Library:Create("UICorner", { Parent = InfoItems.HealthBarFill; CornerRadius = dim(0, 3) })

            local StatsCol = Library:Create("Frame", {
                Parent               = infoParent;
                Name                 = "\0";
                Size                 = dim2(1, 0, 0, 0);
                AutomaticSize        = Enum.AutomaticSize.Y;
                BackgroundTransparency = 1;
                BorderSizePixel      = 0;
            })
            Library:Create("UIListLayout", {
                Parent    = StatsCol;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Padding   = dim(0, 3);
            })

            InfoItems.HealthLabel = makeLabel(StatsCol, "Health: —")
            InfoItems.DistLabel   = makeLabel(StatsCol, "Distance: —")
            InfoItems.ToolLabel   = makeLabel(StatsCol, "Tool: —")

            Library:Create("Frame", {
                Parent           = infoParent;
                Name             = "\0";
                Size             = dim2(1, 0, 0, 1);
                BorderSizePixel  = 0;
                BackgroundColor3 = themes.preset.inline;
            })

            local ButtonRow = Library:Create("Frame", {
                Parent               = infoParent;
                Name                 = "\0";
                Size                 = dim2(1, 0, 0, isMobile and 30 or 22);
                BackgroundTransparency = 1;
                BorderSizePixel      = 0;
            })
            Library:Create("UIListLayout", {
                Parent           = ButtonRow;
                FillDirection    = Enum.FillDirection.Horizontal;
                SortOrder        = Enum.SortOrder.LayoutOrder;
                Padding          = dim(0, 4);
                HorizontalFlex   = Enum.UIFlexAlignment.Fill;
            })

            local function makeBtn(parent, label, col, callback)
                local btn = Library:Create("TextButton", {
                    Parent           = parent;
                    Name             = "\0";
                    Size             = dim2(0, 50, 1, 0);
                    BorderSizePixel  = 0;
                    BackgroundColor3 = col;
                    Text             = "";
                    AutoButtonColor  = false;
                })
                Library:Create("UICorner", { Parent = btn; CornerRadius = dim(0, 4) })
                Library:Create("TextLabel", {
                    Parent               = btn;
                    Size                 = dim2(1, 0, 1, 0);
                    BackgroundTransparency = 1;
                    Font                 = Enum.Font.Code;
                    TextSize             = isMobile and 10 or 11;
                    TextColor3           = rgb(255, 255, 255);
                    Text                 = label;
                    BorderSizePixel      = 0;
                })
                btn.MouseButton1Click:Connect(function()
                    Library:Tween(btn, { BackgroundColor3 = themes.preset.accent })
                    task.delay(0.3, function() Library:Tween(btn, { BackgroundColor3 = col }) end)
                    callback()
                end)
                return btn
            end

            InfoItems.SpectateBtn = makeBtn(ButtonRow, "Spectate", rgb(40, 42, 42), function()
                if IsSpectating then
                    stopSpectate()
                    Library:Tween(InfoItems.SpectateBtn, { BackgroundColor3 = rgb(40, 42, 42) })
                    for _, c in InfoItems.SpectateBtn:GetDescendants() do
                        if c:IsA("TextLabel") then c.Text = "Spectate" end
                    end
                else
                    if not SelectedName then return end
                    local plr = Players:FindFirstChild(SelectedName)
                    if not plr or not plr.Character then return end
                    local hum = plr.Character:FindFirstChild("Humanoid")
                    if hum then
                        Workspace.CurrentCamera.CameraSubject = hum
                        IsSpectating = true
                        Library:Tween(InfoItems.SpectateBtn, { BackgroundColor3 = themes.preset.accent })
                        for _, c in InfoItems.SpectateBtn:GetDescendants() do
                            if c:IsA("TextLabel") then c.Text = "Unspectate" end
                        end
                    end
                end
            end)

        InfoItems.TeleportBtn = makeBtn(ButtonRow, "Teleport", rgb(255, 60, 60), function()
            if not SelectedName then return end
            local plr  = Players:FindFirstChild(SelectedName)
            if not plr or not plr.Character then return end
            local hrp  = plr.Character:FindFirstChild("HumanoidRootPart")
            local lchar = Players.LocalPlayer.Character
            local lhrp  = lchar and lchar:FindFirstChild("HumanoidRootPart")
            if hrp and lhrp then
                lhrp.CFrame = hrp.CFrame * CFrame.new(0, 0, -3)
            end
        end)

            makeBtn(ButtonRow, "Copy UID", rgb(40, 42, 42), function()
                if not SelectedName then return end
                local plr = Players:FindFirstChild(SelectedName)
                if plr then
                    setclipboard(tostring(plr.UserId))
                    Library.Notifications:Create({ Name = "Copied UID: " .. plr.UserId })
                end
            end)
        end

        local function makeSeparator()
            return Library:Create("Frame", {
                Parent           = Items.ScrollFrame;
                Name             = "\0";
                Size             = dim2(1, 0, 0, 1);
                BorderSizePixel  = 0;
                BackgroundColor3 = themes.preset.inline;
            })
        end

        local function createRow(playerName)
            if PlayerData[playerName] then return end

            local rowH = isMobile and 28 or 22
            local row = Library:Create("TextButton", {
                Parent               = Items.ScrollFrame;
                Name                 = "\0";
                Size                 = dim2(1, 0, 0, rowH);
                BackgroundTransparency = 1;
                AutoButtonColor      = false;
                BorderSizePixel      = 0;
                Text                 = "";
                BackgroundColor3     = rgb(255, 255, 255);
            })

            local nameLabel = Library:Create("TextLabel", {
                Parent               = row;
                Name                 = "\0";
                AnchorPoint          = vec2(0, 0.5);
                Position             = dim2(0, 6, 0.5, 0);
                Size                 = dim2(0.65, 0, 0, 14);
                BackgroundTransparency = 1;
                Font                 = Enum.Font.Code;
                TextSize             = isMobile and 13 or 12;
                TextColor3           = themes.preset.text_color;
                Text                 = playerName;
                TextXAlignment       = Enum.TextXAlignment.Left;
                TextTruncate         = Enum.TextTruncate.AtEnd;
                BorderSizePixel      = 0;
            }) Library:Themify(nameLabel, "text_color", "TextColor3")

            local priorityLabel = Library:Create("TextLabel", {
                Parent               = row;
                Name                 = "\0";
                AnchorPoint          = vec2(1, 0.5);
                Position             = dim2(1, -6, 0.5, 0);
                Size                 = dim2(0.35, 0, 0, 14);
                BackgroundTransparency = 1;
                Font                 = Enum.Font.Code;
                TextSize             = isMobile and 12 or 11;
                TextColor3           = PriorityColors["Neutral"];
                Text                 = "Neutral";
                TextXAlignment       = Enum.TextXAlignment.Right;
                TextTruncate         = Enum.TextTruncate.AtEnd;
                BorderSizePixel      = 0;
            })

            local sep = makeSeparator()

            PlayerData[playerName] = {
                row           = row;
                nameLabel     = nameLabel;
                priorityLabel = priorityLabel;
                sep           = sep;
                priority      = "Neutral";
            }

            row.MouseButton1Click:Connect(function()
                if SelectedName and PlayerData[SelectedName] then
                    Library:Tween(PlayerData[SelectedName].nameLabel, { TextColor3 = themes.preset.text_color })
                end
                SelectedName = playerName
                Library:Tween(nameLabel, { TextColor3 = themes.preset.accent })

                local plr = Players:FindFirstChild(playerName)

                InfoItems.NameLabel.Text    = "User: " .. playerName
                InfoItems.DisplayLabel.Text = "Display: " .. (plr and plr.DisplayName or "—")
                InfoItems.UIDLabel.Text     = "UID: "    .. (plr and tostring(plr.UserId) or "—")
                InfoItems.TeamLabel.Text = "Team: " .. (plr and plr.Team and plr.Team.Name or "—")

                local isFriend = false
                if plr then
                    local ok, res = pcall(function()
                        return Players.LocalPlayer:IsFriendsWith(plr.UserId)
                    end)
                    isFriend = ok and res or false
                end
                InfoItems.FriendLabel.Text       = "Friend: " .. (isFriend and "Yes ✓" or "No")
                InfoItems.FriendLabel.TextColor3  = isFriend and rgb(0, 200, 100) or themes.preset.deselected
                InfoItems.FriendBadge.Visible     = isFriend

                if plr then
                    task.spawn(function()
                        local ok2, img = pcall(function()
                            return Players:GetUserThumbnailAsync(
                                plr.UserId,
                                Enum.ThumbnailType.HeadShot,
                                Enum.ThumbnailSize.Size48x48
                            )
                        end)
                        if InfoItems.Avatar then
                            InfoItems.Avatar.Image = ok2 and img or "rbxassetid://0"
                        end
                    end)
                else
                    InfoItems.Avatar.Image = "rbxassetid://0"
                end

                local path = PlayerData[playerName]
                if not path then return end

                Items.PriorityDropdown.Set(path.priority)
                Cfg.Callback(playerName, path.priority)

                startInfoUpdate(playerName)

                if IsSpectating then stopSpectate() end
            end)
        end

        local function removeRow(playerName)
            local path = PlayerData[playerName]
            if not path then return end
            if path.row and path.row.Parent then path.row:Destroy() end
            if path.sep and path.sep.Parent then path.sep:Destroy() end
            PlayerData[playerName] = nil
            if SelectedName == playerName then
                SelectedName = nil
                clearInfo()
            end
        end

        local function filterRows(query)
            query = query:lower()
            for name, path in PlayerData do
                local visible = query == "" or name:lower():find(query, 1, true) ~= nil
                path.row.Visible = visible
                path.sep.Visible = visible
            end
        end

        for _, plr in Players:GetPlayers() do createRow(plr.Name) end

        Library:Connection(Players.PlayerAdded,   function(plr) createRow(plr.Name) end)
        Library:Connection(Players.PlayerRemoving, function(plr) removeRow(plr.Name) end)

        Items.SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
            filterRows(Items.SearchBox.Text)
        end)

        function Cfg.GetSelected()   return SelectedName end
        function Cfg.StopSpectate()  stopSpectate() end

        function Cfg.GetPriority(playerName)
            local path = PlayerData[playerName]
            return path and path.priority or "Neutral"
        end

        function Cfg.SetPriority(playerName, priority)
            local path = PlayerData[playerName]
            if not path then return end
            path.priority = priority
            local col = PriorityColors[priority] or themes.preset.deselected
            Library:Tween(path.priorityLabel, { TextColor3 = col })
            path.priorityLabel.Text = priority
        end

        return setmetatable(Cfg, Library)
    end

    -- Library functions 
        -- Misc functions
            function Library:GetTransparency(obj)
                if obj:IsA("Frame") then
                    return {"BackgroundTransparency"}
                elseif obj:IsA("TextLabel") or obj:IsA("TextButton") then
                    return { "TextTransparency", "BackgroundTransparency" }
                elseif obj:IsA("ImageLabel") or obj:IsA("ImageButton") then
                    return { "BackgroundTransparency", "ImageTransparency" }
                elseif obj:IsA("ScrollingFrame") then
                    return { "BackgroundTransparency", "ScrollBarImageTransparency" }
                elseif obj:IsA("TextBox") then
                    return { "TextTransparency", "BackgroundTransparency" }
                elseif obj:IsA("UIStroke") then 
                    return { "Transparency" }
                end
                return nil
            end

            function Library:Tween(Object, Properties, Info)
                local tween = TweenService:Create(Object, Info or TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut, 0, false, 0), Properties)
                tween:Play()
                return tween
            end

            function Library:Fade(obj, prop, vis, speed)
                if not (obj and prop) then return end
                local OldTransparency = obj[prop]
                obj[prop] = vis and 1 or OldTransparency
                local Tween = Library:Tween(obj, { [prop] = vis and OldTransparency or 1 }, TweenInfo.new(speed or 0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut, 0, false, 0))
                Library:Connection(Tween.Completed, function()
                    if not vis then
                        task.wait()
                        obj[prop] = OldTransparency
                    end
                end)
                return Tween
            end

            function Library:Resizify(Parent)
                if isMobile then return end -- no resize on mobile
                local Resizing = Library:Create("TextButton", {
                    Position = dim2(1, -10, 1, -10);
                    BorderColor3 = rgb(0, 0, 0);
                    Size = dim2(0, 10, 0, 10);
                    BorderSizePixel = 0;
                    BackgroundColor3 = rgb(255, 255, 255);
                    Parent = Parent;
                    BackgroundTransparency = 1; 
                    Text = ""
                })
                local IsResizing = false 
                local Size 
                local InputLost 
                local ParentSize = Parent.Size  
                Resizing.InputBegan:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 then
                        IsResizing = true
                        InputLost = input.Position
                        Size = Parent.Size
                    end
                end)
                Resizing.InputEnded:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 then
                        IsResizing = false
                    end
                end)
                Library:Connection(InputService.InputChanged, function(input, game_event) 
                    if IsResizing and input.UserInputType == Enum.UserInputType.MouseMovement then            
                        Parent.Size = dim2(
                            Size.X.Scale,
                            math.clamp(Size.X.Offset + (input.Position.X - InputLost.X), ParentSize.X.Offset, Camera.ViewportSize.X), 
                            Size.Y.Scale, 
                            math.clamp(Size.Y.Offset + (input.Position.Y - InputLost.Y), ParentSize.Y.Offset, Camera.ViewportSize.Y)
                        )
                    end
                end)
            end
            
            function Library:Hovering(Object)
                if type(Object) == "table" then 
                    local Pass = false;
                    for _,obj in Object do 
                        if Library:Hovering(obj) then 
                            Pass = true
                            return Pass
                        end 
                    end 
                else 
                    local y_cond = Object.AbsolutePosition.Y <= mouse.Y and mouse.Y <= Object.AbsolutePosition.Y + Object.AbsoluteSize.Y
                    local x_cond = Object.AbsolutePosition.X <= mouse.X and mouse.X <= Object.AbsolutePosition.X + Object.AbsoluteSize.X
                    return (y_cond and x_cond)
                end 
            end  

            function Library:Draggify(Parent)
                local Dragging = false 
                local IntialSize = Parent.Position
                local InitialPosition 
                Parent.InputBegan:Connect(function(Input)
                    if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                        Dragging = true
                        InitialPosition = Input.Position
                        IntialSize = Parent.Position
                    end
                end)
                Parent.InputEnded:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 then
                        Dragging = false
                    end
                end)
                Library:Connection(InputService.InputChanged, function(Input, game_event) 
                    if Dragging and Input.UserInputType == Enum.UserInputType.MouseMovement then
                        local Horizontal = Camera.ViewportSize.X
                        local Vertical = Camera.ViewportSize.Y
                        local NewPosition = dim2(
                            0,
                            math.clamp(IntialSize.X.Offset + (Input.Position.X - InitialPosition.X), 0, Horizontal - Parent.Size.X.Offset),
                            0,
                            math.clamp(IntialSize.Y.Offset + (Input.Position.Y - InitialPosition.Y), 0, Vertical - Parent.Size.Y.Offset)
                        )
                        Parent.Position = NewPosition
                    end
                end)
            end

            -- Mobile touch drag
            function Library:MobileDraggify(Parent)
                local Dragging = false
                local DragStart, InitialPos
                Parent.InputBegan:Connect(function(Input)
                    if Input.UserInputType == Enum.UserInputType.Touch then
                        Dragging = true
                        DragStart = Input.Position
                        InitialPos = Parent.Position
                    end
                end)
                Parent.InputChanged:Connect(function(Input)
                    if Dragging and Input.UserInputType == Enum.UserInputType.Touch then
                        local vp = Camera.ViewportSize
                        local delta = Input.Position - DragStart
                        Parent.Position = dim2(
                            0, math.clamp(InitialPos.X.Offset + delta.X, 0, vp.X - Parent.Size.X.Offset),
                            0, math.clamp(InitialPos.Y.Offset + delta.Y, 0, vp.Y - Parent.Size.Y.Offset)
                        )
                    end
                end)
                Parent.InputEnded:Connect(function(Input)
                    if Input.UserInputType == Enum.UserInputType.Touch then
                        Dragging = false
                    end
                end)
            end

    function Library:InitWatermark()
        if self.WatermarkGui then self.WatermarkGui:Destroy(); self.WatermarkGui = nil end

        local wmGui = Library:Create("ScreenGui", {
            Parent         = CoreGui;
            Name           = "Xezios_Watermark";
            IgnoreGuiInset = true;
            ResetOnSpawn   = false;
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling;
            DisplayOrder   = 999999;
        })

        local wmOutline = Library:Create("Frame", {
            Parent               = wmGui;
            Name                 = "Holder";
            Size                 = dim2(0, 100, 0, 24);
            Position             = dim2(0, 10, 0, 10);
            BackgroundColor3     = themes.preset.window_outline;
            BackgroundTransparency = 0;
            BorderSizePixel      = 0;
            ClipsDescendants     = false;
        })
        Library:Themify(wmOutline, "window_outline", "BackgroundColor3")

        Library:Create("ImageLabel", {
            Parent             = wmOutline; Name = "\0";
            ImageColor3        = themes.preset.glow;
            ScaleType          = Enum.ScaleType.Slice;
            ImageTransparency  = 0.65; BorderSizePixel = 0;
            Size               = dim2(1, 40, 1, 40);
            Image              = "rbxassetid://18245826428";
            BackgroundTransparency = 1;
            Position           = dim2(0, -20, 0, -20);
            SliceCenter        = rect(vec2(21,21), vec2(79,79)); ZIndex = 0;
        })
        Library:Themify(Library:Create("ImageLabel", {
            Parent             = wmOutline; Name = "\0";
            ImageColor3        = themes.preset.accent;
            ScaleType          = Enum.ScaleType.Slice;
            ImageTransparency  = 0.82; BorderSizePixel = 0;
            Size               = dim2(1, 30, 1, 30);
            Image              = "rbxassetid://18245826428";
            BackgroundTransparency = 1;
            Position           = dim2(0, -15, 0, -15);
            SliceCenter        = rect(vec2(21,21), vec2(79,79)); ZIndex = 0;
        }), "accent", "ImageColor3")

        local wmInline = Library:Create("Frame", {
            Parent = wmOutline; Name = "\0";
            Position = dim2(0, 1, 0, 1); Size = dim2(1, -2, 1, -2);
            BackgroundColor3 = themes.preset.inline; BorderSizePixel = 0;
            ClipsDescendants = false;
        })
        Library:Themify(wmInline, "inline", "BackgroundColor3")

        local wmBg = Library:Create("Frame", {
            Parent = wmInline; Name = "\0";
            Position = dim2(0, 1, 0, 1); Size = dim2(1, -2, 1, -2);
            BackgroundColor3 = themes.preset.background; BorderSizePixel = 0;
            ClipsDescendants = true;
        })
        Library:Themify(wmBg, "background", "BackgroundColor3")

        Library:Themify(Library:Create("Frame", {
            Parent = wmBg; Name = "\0";
            Size = dim2(1, 0, 0, 2); Position = dim2(0, 0, 0, 0);
            BackgroundColor3 = themes.preset.accent; BorderSizePixel = 0; ZIndex = 3;
        }), "accent", "BackgroundColor3")

        do
            local starFrame = Library:Create("Frame", {
                Parent = wmBg; Name = "\0";
                BackgroundTransparency = 1;
                Size = dim2(1, 0, 1, 0); Position = dim2(0, 0, 0, 0);
                ZIndex = 1; BorderSizePixel = 0;
            })
            local rng = Random.new()
            local stars = {}
            for i = 1, 30 do
                local sz = rng:NextInteger(1, 2)
                local dot = Library:Create("Frame", {
                    Parent = starFrame; Name = "\0";
                    Size = dim2(0, sz, 0, sz);
                    Position = dim2(rng:NextNumber(0,1), 0, rng:NextNumber(0,1), 0);
                    BorderSizePixel = 0; BackgroundColor3 = themes.preset.accent; ZIndex = 1;
                })
                Library:Create("UICorner", { Parent = dot; CornerRadius = dim(0, 999) })
                stars[i] = { dot = dot; speed = rng:NextNumber(6,18); baseAlpha = rng:NextNumber(0.08,0.55); phase = rng:NextNumber(0, math.pi*2) }
            end
            local st = 0
            Library:Connection(RunService.RenderStepped, function(dt)
                if not starFrame or not starFrame.Parent then return end
                st += dt
                local abs = starFrame.AbsoluteSize
                if abs.X <= 0 or abs.Y <= 0 then return end
                local ca = themes.preset.accent
                for _, s in stars do
                    local p = s.dot.Position
                    local nx = p.X.Scale + (s.speed * dt) / abs.X
                    local ny = p.Y.Scale + (s.speed * dt) / abs.Y
                    if nx > 1.02 then nx = -0.02 end
                    if ny > 1.02 then ny = -0.02 end
                    s.dot.Position = dim2(nx, 0, ny, 0)
                    local tw = math.sin(st * 2.2 + s.phase) * 0.5 + 0.5
                    s.dot.BackgroundTransparency = 1 - math.clamp(s.baseAlpha * (0.55 + 0.45*tw), 0, 1)
                    s.dot.BackgroundColor3 = ca
                end
            end)
        end

        local label = Library:Create("TextLabel", {
            Parent = wmBg; Name = "Label";
            BackgroundTransparency = 1;
            Size = dim2(0, 0, 1, -4);
            AutomaticSize = Enum.AutomaticSize.X;
            Position = dim2(0, 8, 0, 4);
            TextXAlignment = Enum.TextXAlignment.Left;
            TextYAlignment = Enum.TextYAlignment.Center;
            Font = Enum.Font.Code; TextSize = 13; RichText = true;
            TextColor3 = themes.preset.text_color;
            Text = '<font color="rgb(255,255,255)">Obf</font><font color="rgb(255,0,242)">Hub</font>';
            ZIndex = 4;
        })
        Library:Themify(label, "text_color", "TextColor3")

        Library:Connection(RunService.RenderStepped, function()
            if not label or not label.Parent then return end
            local w = label.AbsoluteSize.X + 16
            if w > 10 then
                wmBg.Size      = dim2(0, w, 1, -2)
                wmInline.Size  = dim2(0, w + 2, 1, -2)
                wmOutline.Size = dim2(0, w + 4, 0, 24)
            end
        end)

        self.WatermarkGui       = wmGui
        self.WatermarkHolder    = wmOutline
        self.WatermarkLabel     = label
        self._WatermarkBaseText = '<font color="rgb(255,255,255)">Obf</font><font color="rgb(255,0,242)">Hub</font>'
        self._WatermarkExpiry   = nil

        self:Draggify(wmOutline)
        self:SetWatermarkVisible(true)
    end

    function Library:SetWatermarkVisible(state)
        self.WatermarkEnabled = (state == true)
        if self.WatermarkGui then self.WatermarkGui.Enabled = self.WatermarkEnabled end
    end

    local function _timestampToDate(ts)
        ts = tonumber(ts)
        if not ts then return tostring(ts) end
        local days_since_epoch = math.floor(ts / 86400)
        local time_of_day      = ts % 86400
        local hh = math.floor(time_of_day / 3600)
        local mm = math.floor((time_of_day % 3600) / 60)
        local z  = days_since_epoch + 719468
        local era = math.floor((z >= 0 and z or z - 146096) / 146097)
        local doe = z - era * 146097
        local yoe = math.floor((doe - math.floor(doe/1460) + math.floor(doe/36524) - math.floor(doe/146096)) / 365)
        local y   = yoe + era * 400
        local doy = doe - (365*yoe + math.floor(yoe/4) - math.floor(yoe/100))
        local mp  = math.floor((5*doy + 2) / 153)
        local d   = doy - math.floor((153*mp + 2) / 5) + 1
        local m   = mp + (mp < 10 and 3 or -9)
        if m <= 2 then y = y + 1 end
        return string.format("%02d/%02d/%d %02d:%02d", d, m, y, hh, mm)
    end

    function Library:_BuildWatermarkText()
        local t = self._WatermarkBaseText or ""
        if self._WatermarkExpiry and self._WatermarkExpiry ~= "" then
            t = t
                .. '<font color="rgb(89,91,91)">  |  </font>'
                .. '<font color="rgb(255,200,50)">Expires: </font>'
                .. '<font color="rgb(221,223,222)">' .. self._WatermarkExpiry .. '</font>'
        end
        if self.WatermarkLabel then self.WatermarkLabel.Text = t end
    end

    function Library:SetWatermarkText(text)
        if not self.WatermarkLabel then return end
        local parts = {}
        for seg in tostring(text):gmatch("[^|]+") do
            table.insert(parts, seg:match("^%s*(.-)%s*$"))
        end
        if #parts >= 3 then
            self._WatermarkBaseText = string.format(
                '<font color="rgb(255,0,242)">%s</font>'
                .. '  <font color="rgb(89,91,91)">|</font>  '
                .. '<font color="rgb(221,223,222)">%s</font>'
                .. '  <font color="rgb(89,91,91)">|</font>  '
                .. '<font color="rgb(255,200,50)">%s</font>',
                parts[1], parts[2], parts[3])
        elseif #parts == 2 then
            self._WatermarkBaseText = string.format(
                '<font color="rgb(255,0,242)">%s</font>'
                .. '  <font color="rgb(89,91,91)">|</font>  '
                .. '<font color="rgb(221,223,222)">%s</font>',
                parts[1], parts[2])
        else
            self._WatermarkBaseText = '<font color="rgb(221,223,222)">' .. tostring(text) .. '</font>'
        end
        self:_BuildWatermarkText()
    end

    local function _timeRemaining(ts)
        ts = tonumber(ts)
        if not ts then return "?" end
        local remaining = ts - os.time()
        if remaining <= 0 then return "Expired" end
        local days  = math.floor(remaining / 86400)
        local hours = math.floor((remaining % 86400) / 3600)
        local mins  = math.floor((remaining % 3600) / 60)
        if days > 0 then
            return days .. "d " .. hours .. "h"
        elseif hours > 0 then
            return hours .. "h " .. mins .. "m"
        else
            return mins .. "m"
        end
    end

    function Library:SetWatermarkExpiry(expiry)
        if expiry and tostring(expiry) ~= "" then
            local num = tonumber(expiry)
            if num and num > 1000000000 then
                local function update()
                    self._WatermarkExpiry = _timeRemaining(num)
                    self:_BuildWatermarkText()
                end
                update()
                task.spawn(function()
                    while self.WatermarkGui and self.WatermarkGui.Parent do
                        task.wait(60)
                        update()
                    end
                end)
            else
                self._WatermarkExpiry = tostring(expiry)
                self:_BuildWatermarkText()
            end
        else
            self._WatermarkExpiry = nil
            self:_BuildWatermarkText()
        end
    end

    -- Keybind list: disabled on mobile
    function Library:InitKeybindList()
        if isMobile then return end -- not needed on mobile

        local MAX_ROWS    = 8
        local ROW_H       = 20
        local HEADER_H    = 24
        local PAD_B       = 6
        local MAX_CONTENT = MAX_ROWS * ROW_H + PAD_B

        local kbGui = Library:Create("ScreenGui", {
            Parent         = CoreGui;
            Name           = "Xezios_KeybindList";
            IgnoreGuiInset = true;
            ResetOnSpawn   = false;
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling;
            DisplayOrder   = 999998;
            Enabled        = true;
        })

        local holder = Library:Create("Frame", {
            Parent               = kbGui;
            Name                 = "KeybindListHolder";
            Size                 = dim2(0, 220, 0, HEADER_H + PAD_B);
            AnchorPoint          = vec2(0, 0);
            Position             = dim2(0, 10, 0, 10);
            BackgroundColor3     = themes.preset.window_outline;
            BackgroundTransparency = 0;
            BorderSizePixel      = 0;
            ClipsDescendants     = false;
        })
        Library:Themify(holder, "window_outline", "BackgroundColor3")

        Library:Create("ImageLabel", {
            Parent             = holder; Name = "Glow";
            ImageColor3        = themes.preset.glow;
            ScaleType          = Enum.ScaleType.Slice;
            ImageTransparency  = 0.65; BorderSizePixel = 0;
            Size               = dim2(1, 40, 1, 40);
            Image              = "rbxassetid://18245826428";
            BackgroundTransparency = 1;
            Position           = dim2(0, -20, 0, -20);
            SliceCenter        = rect(vec2(21,21), vec2(79,79)); ZIndex = 0;
        })
        Library:Themify(Library:Create("ImageLabel", {
            Parent             = holder; Name = "GlowAccent";
            ImageColor3        = themes.preset.accent;
            ScaleType          = Enum.ScaleType.Slice;
            ImageTransparency  = 0.82; BorderSizePixel = 0;
            Size               = dim2(1, 30, 1, 30);
            Image              = "rbxassetid://18245826428";
            BackgroundTransparency = 1;
            Position           = dim2(0, -15, 0, -15);
            SliceCenter        = rect(vec2(21,21), vec2(79,79)); ZIndex = 0;
        }), "accent", "ImageColor3")

        local holderInline = Library:Create("Frame", {
            Parent           = holder; Name = "\0";
            Position         = dim2(0, 1, 0, 1); Size = dim2(1, -2, 1, -2);
            BackgroundColor3 = themes.preset.inline; BorderSizePixel = 0; ClipsDescendants = false;
        })
        Library:Themify(holderInline, "inline", "BackgroundColor3")

        local holderBg = Library:Create("Frame", {
            Parent           = holderInline; Name = "\0";
            Position         = dim2(0, 1, 0, 1); Size = dim2(1, -2, 1, -2);
            BackgroundColor3 = themes.preset.background; BorderSizePixel = 0; ClipsDescendants = true;
        })
        Library:Themify(holderBg, "background", "BackgroundColor3")

        local accentBar = Library:Create("Frame", {
            Parent           = holderBg; Name = "\0";
            Size             = dim2(0, 2, 1, 0); Position = dim2(0, 0, 0, 0);
            BackgroundColor3 = themes.preset.accent; BorderSizePixel = 0; ZIndex = 5;
        })
        Library:Themify(accentBar, "accent", "BackgroundColor3")

        do
            local starFrame = Library:Create("Frame", {
                Parent = holderBg; Name = "Stars";
                BackgroundTransparency = 1; Size = dim2(1, 0, 1, 0);
                Position = dim2(0, 0, 0, 0); ZIndex = 1; BorderSizePixel = 0;
            })
            local rng = Random.new(); local stars = {}
            for i = 1, 55 do
                local sz = rng:NextInteger(1, 2)
                local dot = Library:Create("Frame", {
                    Parent = starFrame; Name = "\0";
                    Size = dim2(0, sz, 0, sz);
                    Position = dim2(rng:NextNumber(0,1), 0, rng:NextNumber(0,1), 0);
                    BorderSizePixel = 0; BackgroundColor3 = themes.preset.accent; ZIndex = 1;
                })
                Library:Themify(dot, "accent", "BackgroundColor3")
                stars[i] = { dot = dot; speed = rng:NextNumber(8,24); baseAlpha = rng:NextNumber(0.10,0.65); phase = rng:NextNumber(0, math.pi*2) }
            end
            local st = 0
            self:Connection(RunService.RenderStepped, function(dt)
                if not starFrame or not starFrame.Parent then return end
                st += dt; local abs = starFrame.AbsoluteSize
                if abs.X <= 0 or abs.Y <= 0 then return end
                for _, s in stars do
                    local p = s.dot.Position
                    local nx = p.X.Scale + (s.speed * dt) / abs.X
                    local ny = p.Y.Scale + (s.speed * dt) / abs.Y
                    if nx > 1.02 then nx = -0.02 end
                    if ny > 1.02 then ny = -0.02 end
                    s.dot.Position = dim2(nx, 0, ny, 0)
                    local tw = math.sin(st * 2.2 + s.phase) * 0.5 + 0.5
                    s.dot.BackgroundTransparency = 1 - math.clamp(s.baseAlpha * (0.55 + 0.45*tw), 0, 1)
                end
            end)
        end

        local dragHandle = Library:Create("Frame", {
            Parent = holderBg; Name = "Header";
            BackgroundColor3 = themes.preset.visible_backgrounds; BackgroundTransparency = 0;
            Size = dim2(1, 0, 0, HEADER_H); Position = dim2(0, 0, 0, 0);
            BorderSizePixel = 0; ZIndex = 6;
        })
        Library:Themify(dragHandle, "visible_backgrounds", "BackgroundColor3")
        Library:Create("TextLabel", {
            Parent = dragHandle; Size = dim2(1, 0, 1, 0);
            BackgroundTransparency = 1; Font = Enum.Font.Code; TextSize = 12;
            TextColor3 = themes.preset.text_color; Text = "KEYBINDS";
            TextXAlignment = Enum.TextXAlignment.Center; BorderSizePixel = 0; ZIndex = 7;
        })

        local sep = Library:Create("Frame", {
            Parent = holderBg; Name = "Sep";
            Size = dim2(1, -6, 0, 1); Position = dim2(0, 3, 0, HEADER_H);
            BackgroundColor3 = themes.preset.accent; BackgroundTransparency = 0.65;
            BorderSizePixel = 0; ZIndex = 6;
        })
        Library:Themify(sep, "accent", "BackgroundColor3")

        local rowScroll = Library:Create("ScrollingFrame", {
            Parent = holderBg; Name = "Rows";
            Position = dim2(0, 0, 0, HEADER_H + 3); Size = dim2(1, 0, 0, PAD_B);
            AutomaticCanvasSize = Enum.AutomaticSize.Y; CanvasSize = dim2(0, 0, 0, 0);
            ScrollBarThickness = 2; ScrollBarImageColor3 = themes.preset.accent;
            BackgroundTransparency = 1; BorderSizePixel = 0; ZIndex = 6; ClipsDescendants = true;
        })
        Library:Themify(rowScroll, "accent", "ScrollBarImageColor3")
        Library:Create("UIListLayout", { Parent = rowScroll; SortOrder = Enum.SortOrder.LayoutOrder; Padding = dim(0, 0) })
        Library:Create("UIPadding",    { Parent = rowScroll; PaddingBottom = dim(0, PAD_B) })

        self.KeybindListGui     = kbGui
        self.KeybindListHolder  = holder
        self.KeybindListRows    = rowScroll
        self.KeybindListEnabled = true
        self.KeybindRowMap      = {}

        self:Connection(RunService.RenderStepped, function()
            if not rowScroll or not rowScroll.Parent then return end
            local clamped  = math.clamp(rowScroll.AbsoluteCanvasSize.Y, PAD_B, MAX_CONTENT)
            rowScroll.Size = dim2(1, 0, 0, clamped)
            holder.Size    = dim2(0, 220, 0, HEADER_H + 4 + clamped + 6)
        end)

        local centred = false
        self:Connection(RunService.RenderStepped, function()
            if centred then return end
            if holder.AbsoluteSize.Y > HEADER_H + 4 then
                centred = true
                local vp = Camera.ViewportSize
                holder.Position = dim2(0, 10, 0, math.clamp((vp.Y - holder.AbsoluteSize.Y) / 2, 0, vp.Y))
            end
        end)

        local Dragging = false
        local IntialSize = holder.Position
        local InitialPosition

        dragHandle.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                Dragging = true; InitialPosition = Input.Position; IntialSize = holder.Position
            end
        end)
        dragHandle.InputEnded:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 then Dragging = false end
        end)
        self:Connection(InputService.InputChanged, function(Input)
            if Dragging and Input.UserInputType == Enum.UserInputType.MouseMovement then
                local vp = Camera.ViewportSize
                holder.Position = dim2(
                    0, math.clamp(IntialSize.X.Offset + (Input.Position.X - InitialPosition.X), 0, vp.X - holder.Size.X.Offset),
                    0, math.clamp(IntialSize.Y.Offset + (Input.Position.Y - InitialPosition.Y), 0, vp.Y - holder.Size.Y.Offset)
                )
            end
        end)
    end

    function Library:RegisterKeybindRow(flag, name, keyText, isActive)
        if isMobile then return end -- no keybind list on mobile
        if not self.KeybindListRows then return end
        local existingRow = self.KeybindRowMap and self.KeybindRowMap[flag]
        if existingRow then
            if existingRow.keyLabel  then existingRow.keyLabel.Text  = "[" .. (keyText or "?") .. "]" end
            if existingRow.dot       then Library:Tween(existingRow.dot,       { BackgroundColor3 = isActive and themes.preset.accent    or themes.preset.deselected }) end
            if existingRow.nameLabel then Library:Tween(existingRow.nameLabel, { TextColor3       = isActive and themes.preset.text_color or themes.preset.deselected }) end
            return
        end

        local row = Library:Create("Frame", {
            Parent = self.KeybindListRows; Name = flag;
            BackgroundTransparency = 1; Size = dim2(1, 0, 0, 20); BorderSizePixel = 0; ZIndex = 4;
        })
        local dot = Library:Create("Frame", {
            Parent = row; Name = "Dot";
            AnchorPoint = vec2(0, 0.5); Position = dim2(0, 8, 0.5, 0); Size = dim2(0, 5, 0, 5);
            BackgroundColor3 = isActive and themes.preset.accent or themes.preset.deselected;
            BorderSizePixel = 0; ZIndex = 4;
        })
        Library:Create("UICorner", { Parent = dot; CornerRadius = dim(0, 999) })
        local nameLabel = Library:Create("TextLabel", {
            Parent = row; Name = "NameLabel";
            BackgroundTransparency = 1; AnchorPoint = vec2(0, 0.5);
            Position = dim2(0, 18, 0.5, 0); Size = dim2(1, -60, 1, 0);
            Font = Enum.Font.Code; TextSize = 12;
            TextColor3 = isActive and themes.preset.text_color or themes.preset.deselected;
            Text = name or flag; TextXAlignment = Enum.TextXAlignment.Left;
            TextTruncate = Enum.TextTruncate.AtEnd; ZIndex = 4;
        })
        Library:Themify(nameLabel, "text_color", "TextColor3")
        local keyLabel = Library:Create("TextLabel", {
            Parent = row; Name = "KeyLabel";
            BackgroundTransparency = 1; AnchorPoint = vec2(1, 0.5);
            Position = dim2(1, -6, 0.5, 0); Size = dim2(0, 46, 1, 0);
            Font = Enum.Font.Code; TextSize = 11;
            TextColor3 = themes.preset.accent;
            Text = "[" .. (keyText or "?") .. "]"; TextXAlignment = Enum.TextXAlignment.Right; ZIndex = 4;
        })
        Library:Themify(keyLabel, "accent", "TextColor3")
        self.KeybindRowMap[flag] = { row = row; dot = dot; nameLabel = nameLabel; keyLabel = keyLabel }
    end

    function Library:RemoveKeybindRow(flag)
        if isMobile then return end
        if not (self.KeybindRowMap and self.KeybindRowMap[flag]) then return end
        local entry = self.KeybindRowMap[flag]
        if entry.row then entry.row:Destroy() end
        self.KeybindRowMap[flag] = nil
    end

    function Library:SetKeybindListVisible(state)
        if isMobile then return end
        self.KeybindListEnabled = (state == true)
        if self.KeybindListGui then self.KeybindListGui.Enabled = self.KeybindListEnabled end
    end

    function Library:Convert(str)
        local Values = {}
        for Value in string.gmatch(str, "[^,]+") do table.insert(Values, tonumber(Value)) end
        if #Values == 4 then return unpack(Values) else return end
    end
    
    function Library:Lerp(start, finish, t)
        t = t or 1 / 8
        return start * (1 - t) + finish * t
    end

    function Library:ConvertEnum(enum)
        local EnumParts = {}
        for part in string.gmatch(enum, "[%w_]+") do table.insert(EnumParts, part) end
        local EnumTable = Enum
        for i = 2, #EnumParts do EnumTable = EnumTable[EnumParts[i]] end
        return EnumTable
    end

    function Library:ConvertHex(color, alpha)
        local r = math.floor(color.R * 255); local g = math.floor(color.G * 255); local b = math.floor(color.B * 255)
        local a = alpha and math.floor(alpha * 255) or 255
        return string.format("#%02X%02X%02X%02X", r, g, b, a)
    end

    function Library:ConvertFromHex(color)
        color = color:gsub("#", "")
        local r = tonumber(color:sub(1, 2), 16) / 255; local g = tonumber(color:sub(3, 4), 16) / 255
        local b = tonumber(color:sub(5, 6), 16) / 255
        local a = tonumber(color:sub(7, 8), 16) and tonumber(color:sub(7, 8), 16) / 255 or 1
        return Color3.new(r, g, b), a
    end

    local ConfigHolder;
    function Library:UpdateConfigList() 
        if not ConfigHolder then print("no exist :("); return end
        local List = {}
        for _,file in listfiles(Library.Directory .. "/configs") do
            local Name = file:gsub(Library.Directory .. "/configs\\", ""):gsub(".cfg", ""):gsub(Library.Directory .. "\\configs\\", "")
            List[#List + 1] = Name
        end
        ConfigHolder.RefreshOptions(List)
    end

    function Library:AddStars(Parent, opts)
        opts = opts or {}
        local STAR_COUNT   = opts.Count       or 90
        local MIN_SIZE     = opts.MinSize     or 1
        local MAX_SIZE     = opts.MaxSize     or 2
        local MIN_SPEED    = opts.MinSpeed    or 6
        local MAX_SPEED    = opts.MaxSpeed    or 22
        local MIN_ALPHA    = opts.MinAlpha    or 0.15
        local MAX_ALPHA    = opts.MaxAlpha    or 0.75
        local TWINKLE_SPEED = opts.TwinkleSpeed or 2.0

        local Stars = self:Create("Frame", {
            Name = "\0"; Parent = Parent;
            BackgroundTransparency = 1;
            Size = UDim2.new(1, 0, 1, 0); Position = UDim2.new(0, 0, 0, 0);
            ClipsDescendants = true; ZIndex = 999;
        })
        local layout = Parent:FindFirstChildWhichIsA("UIListLayout")
        if layout then Stars.ZIndex = 1 end

        local stars = {}
        local rng   = Random.new()

        for i = 1, STAR_COUNT do
            local sz    = rng:NextInteger(MIN_SIZE, MAX_SIZE)
            local x     = rng:NextNumber(0, 1)
            local y     = rng:NextNumber(0, 1)
            local speed = rng:NextNumber(MIN_SPEED, MAX_SPEED)
            local alpha = rng:NextNumber(MIN_ALPHA, MAX_ALPHA)
            local phase = rng:NextNumber(0, math.pi * 2)

            local dot = self:Create("Frame", {
                Name = "\0"; Parent = Stars;
                Size = UDim2.new(0, sz, 0, sz);
                Position = UDim2.new(x, 0, y, 0);
                BorderSizePixel = 0;
                BackgroundColor3 = themes.preset.accent;
                BackgroundTransparency = 1 - alpha; ZIndex = 1;
            })
            self:Create("UICorner", { Parent = dot; CornerRadius = UDim.new(0, 999) })
            stars[i] = { dot = dot; speed = speed; baseAlpha = alpha; phase = phase }
        end

        local t = 0
        self:Connection(RunService.RenderStepped, function(dt)
            if not Stars or not Stars.Parent then return end
            t += dt
            local abs = Stars.AbsoluteSize
            if abs.X <= 0 or abs.Y <= 0 then return end
            local currentAccent = themes.preset.accent
            for _, s in stars do
                local dot = s.dot
                if not dot or not dot.Parent then continue end
                local p  = dot.Position
                local nx = p.X.Scale + (s.speed * dt) / abs.X
                local ny = p.Y.Scale + (s.speed * dt) / abs.Y
                if nx > 1.02 then nx = -0.02 end
                if ny > 1.02 then ny = -0.02 end
                dot.Position = UDim2.new(nx, 0, ny, 0)
                local tw    = math.sin(t * TWINKLE_SPEED + s.phase) * 0.5 + 0.5
                local alpha = math.clamp(s.baseAlpha * (0.55 + 0.45 * tw), 0, 1)
                dot.BackgroundTransparency = 1 - alpha
                dot.BackgroundColor3 = currentAccent
            end
        end)

        return Stars
    end

    function Library:Keypicker(properties) 
        local Cfg = {
            Name = properties.Name or "Color", 
            Flag = properties.Flag or properties.Name or "Colorpicker",
            Callback = properties.Callback or function() end,
            Color = properties.Color or color(1, 1, 1),
            Alpha = properties.Alpha or properties.Transparency or 0,
            Mode = properties.Mode or "Keypicker";
            Open = false, Items = {};
        }
        local DraggingSat = false; local DraggingHue = false; local DraggingAlpha = false 
        local h, s, v = Cfg.Color:ToHSV(); local a = Cfg.Alpha 
        Flags[Cfg.Flag] = {Color = Cfg.Color, Transparency = Cfg.Alpha}
        local Items = Cfg.Items; do 
            Items.Button = Library:Create("TextButton", {Active=false;BorderColor3=rgb(0,0,0);Text="";AutoButtonColor=false;Name="\0";LayoutOrder=-1;Parent=self.Items.Components;Size=dim2(0,28,0,14);Selectable=false;BorderSizePixel=0;BackgroundColor3=rgb(26,28,28)})
            Items.ButtonColor = Library:Create("Frame", {Parent=Items.Button;Name="\0";Position=dim2(0,1,0,1);BorderColor3=rgb(0,0,0);Size=dim2(1,-2,1,-2);BorderSizePixel=0;BackgroundColor3=rgb(119,180,91)})
            Library:Create("UICorner", {Parent=Items.ButtonColor;CornerRadius=dim(0,4)})
            Library:Create("UICorner", {Parent=Items.Button;CornerRadius=dim(0,4)})
            Items.Window = Library:Create("TextButton", {Parent=Library.Other;Text="";AutoButtonColor=false;Active=false;Name="\0";Position=dim2(0,100,0,10);BorderColor3=rgb(0,0,0);Size=dim2(0,230,0,200);BorderSizePixel=0;BackgroundColor3=themes.preset.inline}); Library:Themify(Items.Window,"inline","BackgroundColor3")
            Items.Fade = Library:Create("Frame", {Parent=Items.Window;BackgroundTransparency=1;ZIndex=500;Name="\0";Position=dim2(0,0,0,0);BorderColor3=rgb(0,0,0);Size=dim2(1,0,1,0);BorderSizePixel=0;BackgroundColor3=themes.preset.inline}); Library:Themify(Items.Window,"inline","BackgroundColor3")
            Library:Create("UICorner", {Parent=Items.Window})
            Items.Inline = Library:Create("Frame", {Parent=Items.Window;Name="\0";Position=dim2(0,1,0,1);BorderColor3=rgb(0,0,0);Size=dim2(1,-2,1,-2);BorderSizePixel=0;BackgroundColor3=themes.preset.visible_backgrounds}); Library:Themify(Items.Inline,"visible_backgrounds","BackgroundColor3")
            Library:Create("UICorner", {Parent=Items.Inline})
            Items.Fill = Library:Create("Frame", {Parent=Items.Inline;Name="\0";Position=dim2(0,1,0,26);BorderColor3=rgb(0,0,0);Size=dim2(1,-2,0,1);BorderSizePixel=0;BackgroundColor3=themes.preset.inline}); Library:Themify(Items.Fill,"inline","BackgroundColor3")
            Items.Pallete = Library:Create("Frame", {Parent=Items.Inline;Name="\0";BackgroundTransparency=1;Position=dim2(0,1,0,2);BorderColor3=rgb(0,0,0);Size=dim2(1,-4,1,-3);BorderSizePixel=0;BackgroundColor3=rgb(40,40,40)})
            Items.Outline = Library:Create("Frame", {Name="\0";Parent=Items.Pallete;BorderColor3=rgb(0,0,0);Size=dim2(1,-38,1,-43);BorderSizePixel=0;BackgroundColor3=rgb(0,0,0)})
            Items.Inline = Library:Create("Frame", {Parent=Items.Outline;Name="\0";Position=dim2(0,1,0,1);BorderColor3=rgb(0,0,0);Size=dim2(1,-2,1,-2);BorderSizePixel=0;BackgroundColor3=themes.preset.inline}); Library:Themify(Items.Inline,"inline","BackgroundColor3")
            Items.Inner = Library:Create("Frame", {Parent=Items.Inline;Name="\0";Position=dim2(0,1,0,1);BorderColor3=rgb(0,0,0);Size=dim2(1,-2,1,-2);BorderSizePixel=0;BackgroundColor3=rgb(0,221,255)})
            Items.Val = Library:Create("TextButton", {Name="\0";Text="";AutoButtonColor=false;Parent=Items.Inner;BorderColor3=rgb(0,0,0);Size=dim2(1,0,1,0);BorderSizePixel=0;BackgroundColor3=rgb(255,255,255)})
            Library:Create("UIGradient", {Parent=Items.Val;Transparency=numseq{numkey(0,0),numkey(1,1)}})
            Items.SatValPicker = Library:Create("Frame", {Name="\0";Parent=Items.Inner;BorderColor3=rgb(0,0,0);Size=dim2(0,3,0,3);BorderSizePixel=0;BackgroundColor3=rgb(0,0,0)})
            Items.inline = Library:Create("Frame", {Parent=Items.SatValPicker;Name="\0";Position=dim2(0,1,0,1);BorderColor3=rgb(0,0,0);Size=dim2(1,-2,1,-2);BorderSizePixel=0;BackgroundColor3=rgb(255,255,255)})
            Items.Saturation = Library:Create("Frame", {Parent=Items.Inner;Name="\0";Size=dim2(1,0,1,0);BorderColor3=rgb(0,0,0);ZIndex=2;BorderSizePixel=0;BackgroundColor3=rgb(255,255,255)})
            Library:Create("UIGradient", {Rotation=270;Transparency=numseq{numkey(0,0),numkey(1,1)};Parent=Items.Saturation;Color=rgbseq{rgbkey(0,rgb(0,0,0)),rgbkey(1,rgb(0,0,0))}})
            Items.HexTextbox = Library:Create("Frame", {AnchorPoint=vec2(0,1);Parent=Items.Pallete;Name="\0";Position=dim2(0,1,1,0);BorderColor3=rgb(0,0,0);Size=dim2(1,-39,0,18);BorderSizePixel=0;BackgroundColor3=rgb(0,0,0)})
            Items.Inline = Library:Create("Frame", {Parent=Items.HexTextbox;Name="\0";Position=dim2(0,1,0,1);BorderColor3=rgb(0,0,0);Size=dim2(1,-2,1,-2);BorderSizePixel=0;BackgroundColor3=themes.preset.inline}); Library:Themify(Items.Inline,"inline","BackgroundColor3")
            Items.Background = Library:Create("Frame", {Parent=Items.Inline;Name="\0";Position=dim2(0,1,0,1);BorderColor3=rgb(0,0,0);Size=dim2(1,-2,1,-2);BorderSizePixel=0;BackgroundColor3=themes.preset.background}); Library:Themify(Items.Background,"background","BackgroundColor3")
            Items.AlphaInput = Library:Create("TextBox", {Font=Enum.Font.Code;Parent=Items.Background;TextColor3=rgb(239,239,239);BorderColor3=rgb(0,0,0);Text="255, 255, 255, 0.5";Name="\0";ClearTextOnFocus=false;Size=dim2(1,0,1,0);Selectable=false;BorderSizePixel=0;BackgroundTransparency=1;TextXAlignment=Enum.TextXAlignment.Left;Active=false;AutomaticSize=Enum.AutomaticSize.XY;TextSize=14;BackgroundColor3=rgb(255,255,255)})
            Items.HueTextbox = Library:Create("Frame", {AnchorPoint=vec2(0,1);Parent=Items.Pallete;Name="\0";Position=dim2(0,1,1,-22);BorderColor3=rgb(0,0,0);Size=dim2(1,-39,0,18);BorderSizePixel=0;BackgroundColor3=rgb(0,0,0)})
            Items.Inline = Library:Create("Frame", {Parent=Items.HueTextbox;Name="\0";Position=dim2(0,1,0,1);BorderColor3=rgb(0,0,0);Size=dim2(1,-2,1,-2);BorderSizePixel=0;BackgroundColor3=themes.preset.inline}); Library:Themify(Items.Inline,"inline","BackgroundColor3")
            Items.Background = Library:Create("Frame", {Parent=Items.Inline;Name="\0";Position=dim2(0,1,0,1);BorderColor3=rgb(0,0,0);Size=dim2(1,-2,1,-2);BorderSizePixel=0;BackgroundColor3=themes.preset.background}); Library:Themify(Items.Background,"background","BackgroundColor3")
            Items.RGBInput = Library:Create("TextBox", {Font=Enum.Font.Code;Parent=Items.Background;TextColor3=rgb(239,239,239);BorderColor3=rgb(0,0,0);Text="255, 255, 255, 0.5";Name="\0";Size=dim2(1,0,1,0);Selectable=false;ClearTextOnFocus=false;BorderSizePixel=0;BackgroundTransparency=1;Active=false;TextXAlignment=Enum.TextXAlignment.Left;AutomaticSize=Enum.AutomaticSize.XY;TextSize=14;BackgroundColor3=rgb(255,255,255)})
            Items.Alpha = Library:Create("TextButton", {Active=false;BorderColor3=rgb(0,0,0);Text="";AutoButtonColor=false;AnchorPoint=vec2(1,1);Parent=Items.Pallete;Name="\0";Position=dim2(1,2,1,0);Size=dim2(0,16,1,0);Selectable=false;BorderSizePixel=0;BackgroundColor3=rgb(0,0,0)})
            Items.Inline = Library:Create("Frame", {Parent=Items.Alpha;Name="\0";Position=dim2(0,1,0,1);BorderColor3=rgb(0,0,0);Size=dim2(1,-2,1,-2);BorderSizePixel=0;BackgroundColor3=themes.preset.inline}); Library:Themify(Items.Inline,"inline","BackgroundColor3")
            Items.Background = Library:Create("Frame", {Parent=Items.Inline;Name="\0";Position=dim2(0,1,0,1);BorderColor3=rgb(0,0,0);Size=dim2(1,-2,1,-2);BorderSizePixel=0;BackgroundColor3=rgb(255,255,255)})
            Library:Create("UIGradient", {Rotation=90;Parent=Items.Background;Color=rgbseq{rgbkey(0,rgb(255,255,255)),rgbkey(1,rgb(9,9,9))}})
            Items.AlphaPicker = Library:Create("Frame", {Parent=Items.Background;Name="\0";BorderMode=Enum.BorderMode.Inset;BorderColor3=rgb(0,0,0);Size=dim2(1,2,0,3);Position=dim2(0,-1,0,-1);BackgroundColor3=rgb(255,255,255)})
            Items.RGB = Library:Create("TextButton", {Active=false;BorderColor3=rgb(0,0,0);Text="";AutoButtonColor=false;AnchorPoint=vec2(1,1);Parent=Items.Pallete;Name="\0";Position=dim2(1,-18,1,0);Size=dim2(0,16,1,0);Selectable=false;BorderSizePixel=0;BackgroundColor3=rgb(0,0,0)})
            Items.Inline = Library:Create("Frame", {Parent=Items.RGB;Name="\0";Position=dim2(0,1,0,1);BorderColor3=rgb(0,0,0);Size=dim2(1,-2,1,-2);BorderSizePixel=0;BackgroundColor3=themes.preset.inline}); Library:Themify(Items.Inline,"inline","BackgroundColor3")
            Items.hue_drag = Library:Create("Frame", {Parent=Items.Inline;Name="\0";Position=dim2(0,1,0,1);BorderColor3=rgb(0,0,0);Size=dim2(1,-2,1,-2);BorderSizePixel=0;BackgroundColor3=rgb(255,255,255)})
            Library:Create("UIGradient", {Rotation=90;Parent=Items.hue_drag;Color=rgbseq{rgbkey(0,rgb(255,0,0)),rgbkey(0.17,rgb(255,255,0)),rgbkey(0.33,rgb(0,255,0)),rgbkey(0.5,rgb(0,255,255)),rgbkey(0.67,rgb(0,0,255)),rgbkey(0.83,rgb(255,0,255)),rgbkey(1,rgb(255,0,0))}})
            Items.HuePicker = Library:Create("Frame", {Parent=Items.hue_drag;Name="\0";BorderMode=Enum.BorderMode.Inset;BorderColor3=rgb(0,0,0);Size=dim2(1,2,0,3);Position=dim2(0,-1,0,-1);BackgroundColor3=rgb(255,255,255)})
            Library:Create("UIPadding", {PaddingTop=dim(0,2);PaddingBottom=dim(0,3);Parent=Items.Pallete;PaddingRight=dim(0,3);PaddingLeft=dim(0,2)})
        end
        function Cfg.SetVisible(bool)
            Items.Fade.BackgroundTransparency = 0 
            Library:Tween(Items.Fade, {BackgroundTransparency = 1})
            Items.Window.Visible = bool
            Items.Window.Parent = bool and Library.Items or Library.Other
            Items.Window.Position = dim2(0, Items.Button.AbsolutePosition.X + 2, 0, Items.Button.AbsolutePosition.Y + 74)
        end
        function Cfg.Set(color, alpha)
            if type(color) == "boolean" then return end
            if color then h, s, v = color:ToHSV() end
            if alpha then a = alpha end
            local Color = hsv(h, s, v)
            Items.SatValPicker.Position = dim2(s, 0, 1 - v, 0)
            Items.AlphaPicker.Position = dim2(0, -1, a, -1)
            Items.HuePicker.Position = dim2(0, -1, h, -1)
            Items.ButtonColor.BackgroundColor3 = hsv(h,s,v)
            Items.Inner.BackgroundColor3 = hsv(h,1,1)
            Flags[Cfg.Flag] = {Color = Color; Transparency = a}
            local Color = Items.ButtonColor.BackgroundColor3
            Items.RGBInput.Text = string.format("%s, %s, %s, ", Library:Round(Color.R * 255), Library:Round(Color.G * 255), Library:Round(Color.B * 255))
            Items.RGBInput.Text ..= Library:Round(1 - a, 0.01)
            Items.AlphaInput.Text = Library:ConvertHex(Color, 1 - a)
            Cfg.Callback(Color, a)
        end
        function Cfg.UpdateColor(rawPos)
            -- rawPos: Vector3 from input.Position (works for both mouse and touch)
            local offset = vec2(rawPos.X, rawPos.Y - gui_offset)
            if DraggingSat then
                s = math.clamp((offset - Items.Val.AbsolutePosition).X / Items.Val.AbsoluteSize.X, 0, 1)
                v = 1 - math.clamp((offset - Items.Val.AbsolutePosition).Y / Items.Val.AbsoluteSize.Y, 0, 1)
            elseif DraggingHue then
                h = math.clamp((offset - Items.RGB.AbsolutePosition).Y / Items.RGB.AbsoluteSize.Y, 0, 1)
            elseif DraggingAlpha then
                a = math.clamp((offset - Items.Alpha.AbsolutePosition).Y / Items.Alpha.AbsoluteSize.Y, 0, 1)
            end
            Cfg.Set()
        end
function Cfg.SetVisible(bool)
            Items.Window.Visible = bool
            Items.Window.Parent = bool and Library.Items or Library.Other
            if bool then
                Items.Window.Position = dim2(0, Items.Button.AbsolutePosition.X + 2, 0, Items.Button.AbsolutePosition.Y + 74)
                Library.OpenElement = Cfg
            else
                DraggingSat = false; DraggingHue = false; DraggingAlpha = false
                if Library.OpenElement == Cfg then Library.OpenElement = {} end
            end
        end

        function Cfg.UpdateColor(rawPos)
            local offset = vec2(rawPos.X, rawPos.Y - gui_offset)
            if DraggingSat then
                s = math.clamp((offset - Items.Val.AbsolutePosition).X / Items.Val.AbsoluteSize.X, 0, 1)
                v = 1 - math.clamp((offset - Items.Val.AbsolutePosition).Y / Items.Val.AbsoluteSize.Y, 0, 1)
            elseif DraggingHue then
                h = math.clamp((offset - Items.RGB.AbsolutePosition).Y / Items.RGB.AbsoluteSize.Y, 0, 1)
            elseif DraggingAlpha then
                a = math.clamp((offset - Items.Alpha.AbsolutePosition).Y / Items.Alpha.AbsoluteSize.Y, 0, 1)
            end
            Cfg.Set()
        end

        -- open/close toggle
        Items.Button.MouseButton1Click:Connect(function()
            if Library.OpenElement and Library.OpenElement ~= Cfg and Library.OpenElement.SetVisible then
                Library.OpenElement.SetVisible(false)
            end
            Cfg.Open = not Cfg.Open
            Cfg.SetVisible(Cfg.Open)
        end)
        Items.Button.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.Touch then
                if Library.OpenElement and Library.OpenElement ~= Cfg and Library.OpenElement.SetVisible then
                    Library.OpenElement.SetVisible(false)
                end
                Cfg.Open = not Cfg.Open
                Cfg.SetVisible(Cfg.Open)
            end
        end)

        -- drag start
        Items.Val.MouseButton1Down:Connect(function() DraggingSat = true end)
        Items.RGB.MouseButton1Down:Connect(function() DraggingHue = true end)
        Items.Alpha.MouseButton1Down:Connect(function() DraggingAlpha = true end)
        Items.Val.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch then DraggingSat = true end end)
        Items.RGB.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch then DraggingHue = true end end)
        Items.Alpha.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch then DraggingAlpha = true end end)

        -- drag move
        Library:Connection(InputService.InputChanged, function(input)
            if not (DraggingSat or DraggingHue or DraggingAlpha) then return end
            if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
                Cfg.UpdateColor(input.Position)
            end
        end)

        -- drag end + close on outside click
        Library:Connection(InputService.InputEnded, function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                DraggingSat = false; DraggingHue = false; DraggingAlpha = false
            end
        end)

        Library:Connection(InputService.InputBegan, function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                if not Cfg.Open then return end
                -- small delay so the button toggle fires first
                task.defer(function()
                    if not Cfg.Open then return end
                    if not Library:Hovering({Items.Button, Items.Window}) then
                        Cfg.SetVisible(false)
                        Cfg.Open = false
                    end
                end)
            end
        end)

        Items.RGBInput.FocusLost:Connect(function()
            local text = Items.RGBInput.Text; local r, g, b, al = Library:Convert(text)
            if r and g and b and al then Cfg.Set(rgb(r, g, b), 1 - al) end
        end)
        Items.AlphaInput.FocusLost:Connect(function()
            local Color, Alpha = Library:ConvertFromHex(Items.AlphaInput.Text); Cfg.Set(Color, 1 - Alpha)
        end)
        Cfg.Set(Cfg.Color, Cfg.Alpha)
        ConfigFlags[Cfg.Flag] = Cfg.Set
        return setmetatable(Cfg, Library)
    end 

    local _ConfigDropdown = nil

    local function _getConfigList()
        local list = {}
        local ok, files = pcall(listfiles, Library.Directory .. "/configs")
        if not ok or type(files) ~= "table" then return list end
        for _, path in files do
            local name = path:gsub(Library.Directory:gsub("([%(%)%.%%%+%-%*%?%[%^%$])", "%%%1") .. "[/\\]configs[/\\]", ""):gsub("%.cfg$", "")
            if name ~= "" then table.insert(list, name) end
        end
        return list
    end

    function Library:UpdateConfigList()
        if not _ConfigDropdown then return end
        local list = _getConfigList()
        _ConfigDropdown.RefreshOptions(#list > 0 and list or { "(no configs)" })
    end

    function Library:GetConfig()
        local Config = {}
        for flag, value in Flags do
            if type(value) == "table" then
                if value.Color and value.Transparency ~= nil then
                    Config[flag] = { type = "color"; Color = value.Color:ToHex(); Transparency = value.Transparency; }
                elseif value.mode ~= nil or value.Mode ~= nil then
                    local rawKey = value.key or value.Key
                    local keyStr = "NONE"
                    if rawKey ~= nil and rawKey ~= "NONE" and rawKey ~= "" then
                        local s = tostring(rawKey)
                        if s ~= "nil" and s ~= "Enums" and s ~= "" then
                            keyStr = s:match("KeyCode%.(.+)") or s:match("UserInputType%.(.+)") or s
                        end
                    end
                    Config[flag] = { type = "keybind"; mode = tostring(value.mode or value.Mode or "Toggle"); key = keyStr; active = (value.active or value.Active) == true; }
                else
                    Config[flag] = value
                end
            else
                Config[flag] = value
            end
        end
        local ok, json = pcall(function() return HttpService:JSONEncode(Config) end)
        return ok and json or nil
    end

    function Library:LoadConfig(json)
        if type(json) ~= "string" or json == "" then
            Library.Notifications:Create({ Name = "Load failed: empty or invalid data." })
            return false
        end
        local ok, Config = pcall(function() return HttpService:JSONDecode(json) end)
        if not ok or type(Config) ~= "table" then
            Library.Notifications:Create({ Name = "Load failed: JSON parse error." })
            return false
        end
        local function resolveKey(keyStr)
            if not keyStr or keyStr == "NONE" or keyStr == "" then return nil end
            local ok1, result1 = pcall(function() return Enum.KeyCode[keyStr] end)
            if ok1 and result1 and tostring(result1) ~= "Enums" then return result1 end
            local ok2, result2 = pcall(function() return Enum.UserInputType[keyStr] end)
            if ok2 and result2 and tostring(result2) ~= "Enums" then return result2 end
            return nil
        end
        for flag, value in Config do
            if flag == "config_name_list" then continue end
            if flag:find("OPTION_SETTINGS", 1, true) then continue end
            local setter = ConfigFlags[flag]
            if not setter then continue end
            local ok2, err = pcall(function()
                if type(value) == "table" then
                    if value.type == "color" then
                        setter(Color3.fromHex(value.Color), value.Transparency)
                    elseif value.type == "keybind" then
                        setter({ Mode = value.mode or "Toggle"; Key = resolveKey(value.key); Active = value.active == true; })
                    else
                        setter(value)
                    end
                else
                    setter(value)
                end
            end)
            if not ok2 then
                warn("[Config] Failed to apply '" .. tostring(flag) .. "': " .. tostring(err))
            end
        end
        return true
    end
    -- =========================
-- Mobile Config System
-- =========================

-- Strips keybind entries from a decoded config table
local function _stripKeybinds(Config)
    local stripped = {}
    for flag, value in pairs(Config) do
        if type(value) == "table" and (value.type == "keybind" or value.mode ~= nil) then
            -- skip keybinds
        elseif type(value) == "string" and (
            flag:find("OPTION_SETTINGS", 1, true)
        ) then
            -- skip keybind mode dropdowns
        else
            stripped[flag] = value
        end
    end
    return stripped
end

-- Called internally at startup: checks getgenv().config and loads if present
local function _tryAutoLoadConfig()
    local raw = getgenv().config
    if not raw or type(raw) ~= "string" or raw == "" then return end
    local ok, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
    if not ok or type(decoded) ~= "table" then
        warn("[ObfHub] Auto-load config: JSON parse failed.")
        return
    end
    -- Strip keybinds
    local stripped = _stripKeybinds(decoded)
    -- Re-encode and load
    local ok2, reencoded = pcall(function() return HttpService:JSONEncode(stripped) end)
    if not ok2 then warn("[ObfHub] Auto-load config: re-encode failed."); return end
    task.defer(function()
        -- Wait until ConfigFlags are populated (flags registered by UI elements)
        task.wait(0.5)
        Library:LoadConfig(reencoded)
        getgenv().config = nil -- clear after loading
    end)
end


    function Library:Round(num, float) 
        local Multiplier = 1 / (float or 1)
        return math.floor(num * Multiplier + 0.5) / Multiplier
    end

    function Library:Themify(instance, theme, property)
        table.insert(themes.utility[theme][property], instance)
    end

    function Library:SaveGradient(instance, theme)
        table.insert(themes.gradients[theme], instance)
    end

    function Library:RefreshTheme(theme, color)
        for property,instances in themes.utility[theme] do 
            for _,object in instances do
                if object[property] == themes.preset[theme] then object[property] = color end
            end 
        end
        themes.preset[theme] = color 
    end 

    function Library:Connection(signal, callback)
        local connection = signal:Connect(callback)
        table.insert(Library.Connections, connection)
        return connection 
    end

    function Library:CloseElement() 
        if not (Library.OpenElement and Library.OpenElement.SetVisible) then return end 
        Library.OpenElement.SetVisible(false)
        Library.OpenElement.Open = false
    end

    function Library:Create(instance, options)
        local ins = Instance.new(instance) 
        for prop, value in options do ins[prop] = value end
        if ins == "TextButton" then ins["AutoButtonColor"] = false; ins["Text"] = "" end 
        return ins 
    end

function Library:Unload()
    if self.Items then self.Items:Destroy() end
    if self.Other then self.Other:Destroy() end
    if self.WatermarkGui then self.WatermarkGui:Destroy() end
    if self.KeybindListGui then self.KeybindListGui:Destroy() end
    if self._MobileToggleBtnGui then self._MobileToggleBtnGui:Destroy() end
    for _, connection in self.Connections do
        connection:Disconnect()
    end
    table.clear(self.Connections)
    if environment.Library == self then
        environment._obfHeartbeatActive = false
        environment.Loaded = false
        environment.Library = nil
    end
end

function Library:KeySystem(properties)
        properties = properties or {}
        local Title    = properties.Title    or "ObfHub"
        local Subtitle = properties.Subtitle or "Key System"
        local Link     = properties.Link     or "http://obfhub.xyz/"
        local SaveKey  = properties.SaveKey  ~= false
        local KeyFile  = Library.Directory .. "/key.txt"


        local API_BASE       = properties.ApiBase or properties.API or "https://obfhub.xyz/api.php"
        local API_TOKEN      = properties.ApiToken     or ""
        local SIGNING_SECRET = properties.SigningSecret or ""

        local USE_SIGNING = API_TOKEN ~= "" and SIGNING_SECRET ~= ""
        -- ─────────────────────────────────────────────────────────────────────

        -- ── Crypto helpers ────────────────────────────────────────────────────
        local function sha256_hex(data)
            if not crypt or not crypt.hash then return nil end
            return crypt.hash(data, "sha256")
        end

        local function hex_to_bytes(hex)
            if not hex then return nil end
            return (hex:gsub("..", function(cc)
                return string.char(tonumber(cc, 16))
            end))
        end

        local function hmac_sha256_hex(key, message)
            if not key or not message then return nil end
            if not bit32 or not bit32.bxor then return nil end
            local block_size = 64
            if #key > block_size then
                local kh = sha256_hex(key)
                if not kh then return nil end
                key = hex_to_bytes(kh)
            end
            if #key < block_size then
                key = key .. string.rep("\0", block_size - #key)
            end
            local o_key_pad, i_key_pad = {}, {}
            for i = 1, block_size do
                local kb = string.byte(key, i)
                o_key_pad[i] = string.char(bit32.bxor(kb, 0x5c))
                i_key_pad[i] = string.char(bit32.bxor(kb, 0x36))
            end
            local inner_hash = sha256_hex(table.concat(i_key_pad) .. message)
            if not inner_hash then return nil end
            return sha256_hex(table.concat(o_key_pad) .. hex_to_bytes(inner_hash))
        end

        local EMPTY_HASH = sha256_hex("") or "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"

        local function signed_request(method, endpoint, params, body_obj)
            local body_string = ""
            local body_hash   = EMPTY_HASH
            if body_obj then
                body_string = HttpService:JSONEncode(body_obj)
                body_hash   = sha256_hex(body_string) or EMPTY_HASH
            end

            -- Build URL with query params
            local url = API_BASE
            if params and next(params) then
                local parts = {}
                for k, v in pairs(params) do
                    parts[#parts + 1] = k .. "=" .. HttpService:UrlEncode(tostring(v))
                end
                url = url .. "?" .. table.concat(parts, "&")
            end

            local headers = { ["Content-Type"] = "application/json" }

            if USE_SIGNING then
                local timestamp_ms = tostring(DateTime.now().UnixTimestampMillis)
                local nonce        = HttpService:GenerateGUID(false)
                local canonical    = table.concat({method, endpoint, timestamp_ms, nonce, body_hash}, "\n")
                local signature    = hmac_sha256_hex(SIGNING_SECRET, canonical) or ""
                headers["Authorization"] = "Bearer " .. API_TOKEN
                headers["X-Timestamp"]   = timestamp_ms
                headers["X-Nonce"]       = nonce
                headers["X-Signature"]   = signature
                headers["X-Body-Sha256"] = body_hash
            end

            local ok, res = pcall(function()
                return request({
                    Url     = url,
                    Method  = method,
                    Headers = headers,
                    Body    = body_string ~= "" and body_string or nil,
                })
            end)
            if not ok or not res then return nil, "Request failed" end

            local ok2, data = pcall(function() return HttpService:JSONDecode(res.Body) end)
            if not ok2 then return nil, "Invalid JSON response" end
            return data, nil
        end
        -- ─────────────────────────────────────────────────────────────────────

        -- ── Key verification ──────────────────────────────────────────────────
        local function verifyKey(end_user_key)
            local hwid = (gethwid and gethwid()) or ""
            local data, err = signed_request("GET", "/checkkey", {
                action = "checkkey",
                key    = end_user_key,
                hwid   = hwid,
            }, nil)

            if not data then
                return false, nil, "Network error: " .. tostring(err)
            end
            if not data.valid then
                return false, nil, data.error or "Invalid or expired key."
            end
            return true, data.expires, nil
        end
        -- ─────────────────────────────────────────────────────────────────────

        -- ── Heartbeat ─────────────────────────────────────────────────────────
local function startHeartbeat(end_user_key)
    if getgenv()._obfHeartbeatActive then return end
    getgenv()._obfHeartbeatActive = true
    coroutine.wrap(function()
        task.wait(HEARTBEAT_INTERVAL)
        while getgenv()._obfHeartbeatActive do
            local hwid = (gethwid and gethwid()) or ""
            local data = signed_request("GET", "/checkkey", {
                action = "checkkey",
                key    = end_user_key,
                hwid   = hwid,
            }, nil)
            if not data or not data.valid then
                getgenv()._obfHeartbeatActive = false
                error("[ObfHub KeySystem] Heartbeat failed — key revoked or expired.")
                return
            end
            task.wait(HEARTBEAT_INTERVAL)
        end
    end)()
end
        -- ─────────────────────────────────────────────────────────────────────

        -- Try loading a saved key first
        if SaveKey then
            local ok3, saved = pcall(readfile, KeyFile)
            if ok3 and saved and saved:match("%S") then
                local cleanSaved = saved:gsub("%s+", "")
                local valid, expires, _ = verifyKey(cleanSaved)
                if valid then
                    startHeartbeat(cleanSaved)
                    return cleanSaved, expires
                end
            end
        end

        -- ── UI ────────────────────────────────────────────────────────────────
        local Verified  = false
        local ResultKey = nil
        local ResultExp = nil

        local ksGui = Library:Create("ScreenGui", {Parent=CoreGui;Name="ObfHub_KeySystem";IgnoreGuiInset=true;ResetOnSpawn=false;ZIndexBehavior=Enum.ZIndexBehavior.Sibling;DisplayOrder=9999999})
        Library:Create("Frame", {Parent=ksGui;Size=dim2(1,0,1,0);BackgroundColor3=rgb(0,0,0);BackgroundTransparency=0.55;BorderSizePixel=0})

        local panelW = isMobile and math.min(Camera.ViewportSize.X - 40, 340) or 340
        local vp0    = Camera.ViewportSize
        local panelX = math.floor((vp0.X - panelW) / 2)
        local panelY = math.floor((vp0.Y - 220) / 2)
        local panel  = Library:Create("Frame", {Parent=ksGui;AnchorPoint=vec2(0,0);Position=dim2(0,panelX,0,panelY);Size=dim2(0,panelW,0,220);BackgroundColor3=rgb(0,0,0);BorderSizePixel=0})
        Library:Create("ImageLabel", {Parent=panel;Size=dim2(1,40,1,40);Position=dim2(0,-20,0,-20);Image="rbxassetid://18245826428";ImageColor3=rgb(255,0,242);ImageTransparency=0.72;ScaleType=Enum.ScaleType.Slice;SliceCenter=rect(vec2(21,21),vec2(79,79));BackgroundTransparency=1;BorderSizePixel=0;ZIndex=0})
        local panelInline = Library:Create("Frame", {Parent=panel;Position=dim2(0,1,0,1);Size=dim2(1,-2,1,-2);BackgroundColor3=rgb(17,19,19);BorderSizePixel=0})
        Library:AddStars(panelInline, {Count=55;MinSize=1;MaxSize=2;MinSpeed=6;MaxSpeed=20;MinAlpha=0.08;MaxAlpha=0.55;TwinkleSpeed=2.0})
        Library:Create("Frame", {Parent=panelInline;Size=dim2(0,2,1,0);BackgroundColor3=rgb(255,0,242);BorderSizePixel=0;ZIndex=2})

        local titleHolder = Library:Create("Frame", {Parent=panelInline;Size=dim2(1,0,0,48);BackgroundTransparency=1;BorderSizePixel=0;ZIndex=2})
        Library:Create("TextLabel", {Parent=titleHolder;AnchorPoint=vec2(0,0.5);Position=dim2(0,14,0.42,0);Size=dim2(1,-14,0,22);BackgroundTransparency=1;Font=Enum.Font.Code;TextSize=18;TextXAlignment=Enum.TextXAlignment.Left;TextColor3=rgb(255,0,242);RichText=true;Text='<font color="rgb(255,255,255)">'..Title..'</font> '..Subtitle;BorderSizePixel=0;ZIndex=3})
        Library:Create("TextLabel", {Parent=titleHolder;AnchorPoint=vec2(0,0.5);Position=dim2(0,14,0.76,0);Size=dim2(1,-14,0,12);BackgroundTransparency=1;Font=Enum.Font.Code;TextSize=11;TextXAlignment=Enum.TextXAlignment.Left;TextColor3=rgb(89,91,91);Text="Get key at  "..Link;BorderSizePixel=0;ZIndex=3})
        Library:Create("Frame", {Parent=titleHolder;Position=dim2(0,0,1,-1);Size=dim2(1,0,0,1);BackgroundColor3=rgb(25,27,27);BorderSizePixel=0;ZIndex=3})

        local body        = Library:Create("Frame", {Parent=panelInline;Position=dim2(0,0,0,48);Size=dim2(1,0,1,-48);BackgroundTransparency=1;BorderSizePixel=0;ZIndex=2})
        local statusLabel = Library:Create("TextLabel", {Parent=body;Position=dim2(0,14,0,10);Size=dim2(1,-28,0,16);BackgroundTransparency=1;Font=Enum.Font.Code;TextSize=12;TextXAlignment=Enum.TextXAlignment.Left;TextColor3=rgb(89,91,91);Text="Enter your key below";BorderSizePixel=0;ZIndex=3})
        local inputOutline = Library:Create("Frame", {Parent=body;Position=dim2(0,14,0,34);Size=dim2(1,-28,0,28);BackgroundColor3=rgb(25,27,27);BorderSizePixel=0;ZIndex=3})
        local inputInline  = Library:Create("Frame", {Parent=inputOutline;Position=dim2(0,1,0,1);Size=dim2(1,-2,1,-2);BackgroundColor3=rgb(12,14,14);BorderSizePixel=0;ZIndex=3})
        local inputBox     = Library:Create("TextBox", {Parent=inputInline;Position=dim2(0,6,0,0);Size=dim2(1,-12,1,0);BackgroundTransparency=1;Font=Enum.Font.Code;TextSize=13;TextColor3=rgb(221,223,222);PlaceholderText="Paste key here...";PlaceholderColor3=rgb(89,91,91);Text="";ClearTextOnFocus=false;TextXAlignment=Enum.TextXAlignment.Left;BorderSizePixel=0;ZIndex=4})

        local btnOutline = Library:Create("TextButton", {Parent=body;Position=dim2(0,14,0,72);Size=dim2(1,-28,0,30);BackgroundColor3=rgb(255,0,242);BorderSizePixel=0;AutoButtonColor=false;Text="";ZIndex=3})
        Library:Create("UICorner", {Parent=btnOutline;CornerRadius=dim(0,4)})
        local btnInline = Library:Create("Frame", {Parent=btnOutline;Position=dim2(0,1,0,1);Size=dim2(1,-2,1,-2);BackgroundColor3=rgb(200,0,190);BorderSizePixel=0;ZIndex=3})
        Library:Create("UICorner", {Parent=btnInline;CornerRadius=dim(0,4)})
        local btnLabel = Library:Create("TextLabel", {Parent=btnOutline;Size=dim2(1,0,1,0);BackgroundTransparency=1;Font=Enum.Font.Code;TextSize=13;TextColor3=rgb(255,255,255);Text="   Verify Key";BorderSizePixel=0;ZIndex=5})
        Library:Create("ImageLabel", {Parent=btnOutline;AnchorPoint=vec2(0,0.5);Position=dim2(0,8,0.5,0);Size=dim2(0,12,0,12);BackgroundTransparency=1;ZIndex=6;Image=LucideIcons and LucideIcons["shield-check"] or "";ImageColor3=rgb(255,255,255)})

        local getKeyUrl = "https://obfhub.xyz/keysystem"
        local getKeyOutline = Library:Create("TextButton", {Parent=body;Position=dim2(0,14,0,112);Size=dim2(1,-28,0,28);BackgroundColor3=rgb(25,27,27);BorderSizePixel=0;AutoButtonColor=false;Text="";ZIndex=3})
        Library:Create("UICorner", {Parent=getKeyOutline;CornerRadius=dim(0,4)})
        local getKeyInline = Library:Create("Frame", {Parent=getKeyOutline;Position=dim2(0,1,0,1);Size=dim2(1,-2,1,-2);BackgroundColor3=rgb(17,19,19);BorderSizePixel=0;ZIndex=3})
        Library:Create("UICorner", {Parent=getKeyInline;CornerRadius=dim(0,4)})
        local getKeyLabel = Library:Create("TextLabel", {Parent=getKeyOutline;Size=dim2(1,0,1,0);BackgroundTransparency=1;Font=Enum.Font.Code;TextSize=12;TextColor3=rgb(255,0,242);Text="   Get Key";BorderSizePixel=0;ZIndex=5})
        Library:Create("ImageLabel", {Parent=getKeyOutline;AnchorPoint=vec2(0,0.5);Position=dim2(0,8,0.5,0);Size=dim2(0,12,0,12);BackgroundTransparency=1;ZIndex=6;Image=LucideIcons and LucideIcons["link"] or "";ImageColor3=rgb(255,0,242)})
        local function doGetKey()
            setclipboard(getKeyUrl)
            local old = getKeyLabel.Text; getKeyLabel.Text = "✓  Link copied!"; getKeyLabel.TextColor3 = rgb(0,220,120)
            task.delay(2, function() getKeyLabel.Text = old; getKeyLabel.TextColor3 = rgb(255,0,242) end)
        end
        getKeyOutline.MouseButton1Click:Connect(doGetKey)
        Library:Create("TextLabel", {Parent=body;Position=dim2(0,14,0,145);Size=dim2(1,-28,0,16);BackgroundTransparency=1;Font=Enum.Font.Code;TextSize=10;TextColor3=rgb(89,91,91);Text="obfhub.xyz";TextXAlignment=Enum.TextXAlignment.Left;BorderSizePixel=0;ZIndex=3})

        -- Panel drag (mouse + touch)
        do
            local ksDragging = false
            local ksInitialPos, ksInitialInput
            panel.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                    ksDragging = true; ksInitialInput = input.Position; ksInitialPos = panel.Position
                end
            end)
            panel.InputEnded:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                    ksDragging = false
                end
            end)
            Library:Connection(InputService.InputChanged, function(input)
                if not ksDragging then return end
                if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then return end
                local vp = Camera.ViewportSize; local delta = input.Position - ksInitialInput
                panel.Position = dim2(
                    0, math.clamp(ksInitialPos.X.Offset + delta.X, 0, vp.X - panel.AbsoluteSize.X),
                    0, math.clamp(ksInitialPos.Y.Offset + delta.Y, 0, vp.Y - panel.AbsoluteSize.Y)
                )
            end)
        end

        -- Verify button
        local busy = false
        local function doVerify()
            if busy then return end; busy = true
            local raw = inputBox.Text:gsub("%s+", "")
            if raw == "" then
                statusLabel.TextColor3 = rgb(255,80,80); statusLabel.Text = "Please enter a key."
                busy = false; return
            end
            btnLabel.Text = "Verifying..."; statusLabel.TextColor3 = rgb(89,91,91); statusLabel.Text = "Contacting server..."
            task.spawn(function()
                local valid, expires, verifyErr = verifyKey(raw)
                if valid then
                    local expStr = expires and (" · Expires: " .. tostring(expires)) or ""
                    statusLabel.TextColor3 = rgb(0,220,120); statusLabel.Text = "✓  Valid key" .. expStr
                    btnLabel.Text = "✓  Verified"
                    Library:Tween(btnOutline, {BackgroundColor3=rgb(0,180,90)}); Library:Tween(btnInline, {BackgroundColor3=rgb(0,140,70)})
                    if SaveKey then pcall(writefile, KeyFile, raw) end
                    startHeartbeat(raw)
                    task.wait(0.8); ksGui:Destroy(); Verified = true; ResultKey = raw; ResultExp = expires
                else
                    statusLabel.TextColor3 = rgb(255,80,80); statusLabel.Text = "✗  " .. (verifyErr or "Invalid or expired key.")
                    btnLabel.Text = "Verify Key"
                    Library:Tween(btnOutline, {BackgroundColor3=rgb(255,0,242)}); Library:Tween(btnInline, {BackgroundColor3=rgb(200,0,190)})
                    busy = false
                end
            end)
        end
        btnOutline.MouseButton1Click:Connect(doVerify)
        Library:Connection(InputService.InputBegan, function(input)
            if input.KeyCode == Enum.KeyCode.Return and inputBox:IsFocused() then doVerify() end
        end)

        repeat task.wait(0.05) until Verified or not ksGui.Parent
        if not Verified then error("[ObfHub KeySystem] Key not verified.") end
        if ResultExp and Library.SetWatermarkExpiry then
            task.defer(function() Library:SetWatermarkExpiry(ResultExp) end)
        end
        return ResultKey, ResultExp
    end


    function Library:Window(properties)
        local vp = Camera.ViewportSize
        local mobileW = math.min(vp.X - 10, 550)
        local mobileH = math.min(vp.Y - 80, 420)
        local mobileSize = dim2(0, mobileW, 0, mobileH)
        local desktopSize = properties.Size or dim2(0, 620, 0, 471)

        local Cfg = {
            Prefix = properties.Prefix or "Obf"; Suffix = properties.Suffix or "Hub";
            Size = isMobile and mobileSize or desktopSize; TabInfo; Items = {};
        }
        Library.Items = Library:Create("ScreenGui", {Parent=CoreGui;Name="\0";Enabled=false;ZIndexBehavior=Enum.ZIndexBehavior.Sibling;IgnoreGuiInset=true})
        Library.Other = Library:Create("ScreenGui", {Parent=CoreGui;Name="\0";Enabled=false;ZIndexBehavior=Enum.ZIndexBehavior.Sibling;IgnoreGuiInset=true})
        if properties.KeySystem then
            local ksProps = type(properties.KeySystem) == "table" and properties.KeySystem or {}
            Library:KeySystem(ksProps)
        end
        Library.Items.Enabled = true
        Library:InitWatermark()
        Library:InitKeybindList() -- no-op on mobile

        local tabW = isMobile and 110 or 139
        local titleH = isMobile and 34 or 43

        local Items = Cfg.Items; do
            Items.Window = Library:Create("Frame", {
                Parent=Library.Items;Name="\0";
                Position=dim2(0.5,-Cfg.Size.X.Offset/2,0.5,-Cfg.Size.Y.Offset/2);
                BorderColor3=rgb(0,0,0);Size=Cfg.Size;BorderSizePixel=0;BackgroundColor3=rgb(0,0,0)
            })
            Items.Window.Position=dim2(0,Items.Window.AbsolutePosition.X,0,Items.Window.AbsolutePosition.Y)
            Library:Themify(Items.Window,"window_outline","BackgroundColor3")

            Items.Outline = Library:Create("Frame", {Parent=Items.Window;Name="\0";Size=dim2(1,0,1,0);BorderColor3=rgb(0,0,0);ZIndex=2;BorderSizePixel=0;BackgroundColor3=rgb(0,0,0)})
            Library:Themify(Items.Outline,"window_outline","BackgroundColor3")

            Items.Inline = Library:Create("Frame", {Parent=Items.Outline;Name="\0";Position=dim2(0,1,0,1);BorderColor3=rgb(0,0,0);Size=dim2(1,-2,1,-2);BorderSizePixel=0;BackgroundColor3=themes.preset.inline})
            Library:Themify(Items.Inline,"inline","BackgroundColor3")

            Items.TabHolderFrame = Library:Create("Frame", {Parent=Items.Inline;Name="\0";Position=dim2(0,1,0,1);BorderColor3=rgb(0,0,0);Size=dim2(0,tabW,1,-2);BorderSizePixel=0;BackgroundColor3=rgb(12,14,14)})

            Items.Filler = Library:Create("Frame", {Parent=Items.TabHolderFrame;Name="\0";Position=dim2(1,-1,0,0);BorderColor3=rgb(0,0,0);Size=dim2(0,1,1,0);BorderSizePixel=0;BackgroundColor3=themes.preset.inline})
            Library:Themify(Items.Filler,"inline","BackgroundColor3")

            Items.TabHolder = Library:Create("Frame", {Parent=Items.TabHolderFrame;BackgroundTransparency=1;Name="\0";BorderColor3=rgb(0,0,0);Size=dim2(1,0,1,0);BorderSizePixel=0;BackgroundColor3=rgb(255,255,255)})
            Library:Create("UIListLayout", {Parent=Items.TabHolder;Padding=dim(0,isMobile and 3 or 6);SortOrder=Enum.SortOrder.LayoutOrder})
            Library:Create("UIPadding", {Parent=Items.TabHolder;PaddingTop=dim(0,isMobile and 3 or 6)})

            Items.PageHolder = Library:Create("Frame", {
                Parent=Items.Inline;Name="\0";
                Position=dim2(0,tabW+1,0,1);
                BorderColor3=rgb(0,0,0);Size=dim2(1,-(tabW+2),1,-2);
                BorderSizePixel=0;BackgroundColor3=themes.preset.background
            })
            Library:Themify(Items.PageHolder,"background","BackgroundColor3")
            Library:AddStars(Items.PageHolder, {Count=isMobile and 60 or 110;MinSize=1;MaxSize=2;MinSpeed=8;MaxSpeed=26;MinAlpha=0.10;MaxAlpha=0.70;TwinkleSpeed=2.2})

            Items.TitleHolder = Library:Create("Frame", {Parent=Items.PageHolder;BackgroundTransparency=1;Name="\0";BorderColor3=rgb(0,0,0);Size=dim2(1,0,0,titleH);BorderSizePixel=0;BackgroundColor3=rgb(255,255,255)})

            Items.Filler = Library:Create("Frame", {Parent=Items.TitleHolder;Name="\0";Position=dim2(0,0,1,-1);BorderColor3=rgb(0,0,0);Size=dim2(1,0,0,1);BorderSizePixel=0;BackgroundColor3=themes.preset.inline})
            Library:Themify(Items.Filler,"inline","BackgroundColor3")

            Items.SectionTitle = Library:Create("TextLabel", {
                RichText=true;Parent=Items.TitleHolder;TextColor3=themes.preset.accent;BorderColor3=rgb(0,0,0);
                Text='<font color="rgb(255,255,255)">'..Cfg.Prefix..'</font>'..Cfg.Suffix;
                Name="\0";AutomaticSize=Enum.AutomaticSize.XY;AnchorPoint=vec2(0,0.5);BorderSizePixel=0;
                BackgroundTransparency=1;Position=dim2(0,0,0.5,0);Font=Enum.Font.Code;ZIndex=2;
                TextSize=isMobile and 16 or 20;BackgroundColor3=rgb(255,255,255)
            })
            Library:Themify(Items.SectionTitle,"accent","TextColor3")
            Library:Create("UIPadding", {Parent=Items.SectionTitle;PaddingRight=dim(0,8);PaddingLeft=dim(0,13)})

            Items.Pages = Library:Create("Frame", {
                Parent=Items.PageHolder;Name="\0";BackgroundTransparency=1;
                Position=dim2(0,0,0,titleH);BorderColor3=rgb(0,0,0);
                Size=dim2(1,0,1,-titleH);BorderSizePixel=0;BackgroundColor3=rgb(255,255,255)
            })

            Items.Fade = Library:Create("Frame", {Name="\0";BackgroundTransparency=1;Parent=Items.Pages;BorderColor3=rgb(0,0,0);Size=dim2(1,0,1,0);BorderSizePixel=0;BackgroundColor3=rgb(17,19,19);ZIndex=2})
            Library:Themify(Items.Fade,"background","BackgroundColor3")

            Items.Glow = Library:Create("ImageLabel", {
                ImageColor3=themes.preset.glow;ScaleType=Enum.ScaleType.Slice;ImageTransparency=0.65;
                BorderColor3=rgb(0,0,0);Parent=Items.Window;Name="\0";Size=dim2(1,40,1,40);
                Image="rbxassetid://18245826428";BackgroundTransparency=1;Position=dim2(0,-20,0,-20);
                BackgroundColor3=rgb(255,255,255);BorderSizePixel=0;SliceCenter=rect(vec2(21,21),vec2(79,79))
            })
            Library:Themify(Items.Glow,"glow","ImageColor3")
        end

        if isMobile then
            Library:MobileDraggify(Items.Window)
        else
            Library:Draggify(Items.Window)
            Library:Resizify(Items.Window)
        end

        function Cfg.ToggleMenu(bool)
            if Cfg.Tweening then return end
            if not bool then Library:CloseElement() end
            Cfg.Tweening = true
            Cfg.Tweening = true; Items.Window.Visible = true
            local Children = Items.Window:GetDescendants(); table.insert(Children, Items.Window)
            local Tween;
            for _,obj in Children do
                local Index = Library:GetTransparency(obj); if not Index then continue end
                if type(Index) == "table" then
                    for _,prop in Index do Tween = Library:Fade(obj, prop, bool) end
                else Tween = Library:Fade(obj, Index, bool) end
            end
            Library:Connection(Tween.Completed, function()
                task.wait(); Cfg.Tweening = false; Items.Window.Visible = bool
            end)
            if Library._MobileToggleBtn then
                -- btn is an ImageLabel — just dim it when closed
                Library:Tween(Library._MobileToggleBtn, {
                    ImageTransparency = bool and 0 or 0.5
                })
            end
        end

        -- Mobile floating toggle button
        if isMobile then
            local btnGui = Library:Create("ScreenGui", {
                Parent = CoreGui; Name = "ObfHub_MobileToggle";
                IgnoreGuiInset = true; ResetOnSpawn = false;
                ZIndexBehavior = Enum.ZIndexBehavior.Sibling; DisplayOrder = 9999999;
            })
            local btnSize = 52
            local vp0 = Camera.ViewportSize
            -- Pure offset position from creation so drag math never causes a jump
            -- No background frame — just the bare ImageLabel so there's no cursor weirdness
            local btn = Library:Create("ImageLabel", {
                Parent = btnGui; Name = "MobileToggle";
                Size = dim2(0, btnSize, 0, btnSize);
                Position = dim2(0, vp0.X - btnSize - 16, 0, vp0.Y - btnSize - 36);
                BackgroundTransparency = 1;
                Image = "rbxassetid://136681242242385"; ImageColor3 = rgb(255,255,255);
                BorderSizePixel = 0; ZIndex = 10;
            })
            Library._MobileToggleBtn = btn
            Library._MobileToggleBtnGui = btnGui

            -- Drag: capture position once on touch start, never re-resolve
            local Dragging = false
            local DragStart, InitialPos
            btn.InputBegan:Connect(function(Input)
                if Input.UserInputType == Enum.UserInputType.Touch then
                    Dragging = false
                    DragStart = Input.Position
                    InitialPos = btn.Position  -- already pure offset, no jump
                end
            end)
            btn.InputChanged:Connect(function(Input)
                if Input.UserInputType == Enum.UserInputType.Touch and DragStart then
                    local delta = Input.Position - DragStart
                    if delta.Magnitude > 8 then
                        Dragging = true
                        local vp2 = Camera.ViewportSize
                        btn.Position = dim2(
                            0, math.clamp(InitialPos.X.Offset + delta.X, 4, vp2.X - btnSize - 4),
                            0, math.clamp(InitialPos.Y.Offset + delta.Y, 4, vp2.Y - btnSize - 4)
                        )
                    end
                end
            end)
            btn.InputEnded:Connect(function(Input)
                if Input.UserInputType == Enum.UserInputType.Touch then
                    if not Dragging then
                        Library._MobileMenuOpen = not (Library._MobileMenuOpen or false)
                        Cfg.ToggleMenu(Library._MobileMenuOpen)
                        getgenv().menuOpen = Library._MobileMenuOpen
                    end
                    Dragging = false
                end
            end)

            -- Start closed
            Items.Window.Visible = false
            Library._MobileMenuOpen = false
        end

        function Cfg.ChangeMenuTitle(text) Items.UITitle.Text = text end
        function Cfg.ToggleKeybindList(bool)
            if not isMobile then Library:SetKeybindListVisible(bool) end
        end
        return setmetatable(Cfg, Library)
    end 

    function Library:Tab(properties)
        local rawIcon = properties.Icon or properties.icon or "rbxassetid://112730572155522"
        if type(rawIcon) == "string" and not rawIcon:find("rbxassetid://") then
            rawIcon = LucideIcons[rawIcon] or LucideIcons[rawIcon:lower()] or "rbxassetid://112730572155522"
        end
        local Cfg = {
            Name=properties.name or properties.Name or "visuals";
            Icon=rawIcon;
            Items={}
        }
        local tabBtnH = isMobile and 34 or 30
        local Items = Cfg.Items; do 
            Items.Button = Library:Create("TextButton", {Active=false;BorderColor3=rgb(0,0,0);Text="";AutoButtonColor=false;Parent=self.Items.TabHolder;BackgroundTransparency=1;Name="\0";Size=dim2(1,0,0,tabBtnH);Selectable=false;BorderSizePixel=0;BackgroundColor3=rgb(255,255,255)})
            Items.Holder = Library:Create("Frame", {Parent=Items.Button;Name="\0";BackgroundTransparency=1;Position=dim2(0,6,0,0);BorderColor3=rgb(0,0,0);Size=dim2(1,-13,1,0);BorderSizePixel=0;BackgroundColor3=themes.preset.visible_backgrounds}); Library:Themify(Items.Holder,"visible_backgrounds","BackgroundColor3")
            Items.Icon = Library:Create("ImageLabel", {ImageColor3=themes.preset.deselected;BorderColor3=rgb(0,0,0);Parent=Items.Holder;Name="\0";AnchorPoint=vec2(0,0.5);Image=Cfg.Icon;BackgroundTransparency=1;Position=dim2(0,8,0.5,0);Size=dim2(0,14,0,14);BorderSizePixel=0;BackgroundColor3=rgb(255,255,255)}); Library:Themify(Items.Icon,"deselected","ImageColor3"); Library:Themify(Items.Icon,"accent","ImageColor3")
            Items.SectionTitle = Library:Create("TextLabel", {Font=Enum.Font.Code;TextColor3=themes.preset.deselected;BorderColor3=rgb(0,0,0);Text=Cfg.Name;Parent=Items.Holder;Name="\0";AnchorPoint=vec2(0,0.5);AutomaticSize=Enum.AutomaticSize.XY;BackgroundTransparency=1;Position=dim2(0,22,0.5,0);BorderSizePixel=0;ZIndex=2;TextSize=isMobile and 13 or 14;BackgroundColor3=rgb(12,14,14)}); Library:Themify(Items.SectionTitle,"text_color","TextColor3"); Library:Themify(Items.SectionTitle,"deselected","TextColor3"); Items.SectionTitle.TextColor3=themes.preset.deselected
            Library:Create("UIPadding", {Parent=Items.SectionTitle;PaddingRight=dim(0,8);PaddingLeft=dim(0,8)})
            Items.Indicator = Library:Create("ImageLabel", {ImageColor3=themes.preset.accent;ImageTransparency=1;BackgroundTransparency=1;BorderColor3=rgb(0,0,0);Parent=Items.Button;AnchorPoint=vec2(0,0.5);Image="rbxassetid://126397903791071";Name="\0";Position=dim2(0,0,0.5,0);Size=dim2(0,2,0,19);BorderSizePixel=0;BackgroundColor3=rgb(255,255,255)}); Library:Themify(Items.Indicator,"accent","ImageColor3")
            Items.Pages = Library:Create("Frame", {Parent=Library.Other;Visible=false;BackgroundTransparency=1;Name="\0";BorderColor3=rgb(0,0,0);Size=dim2(1,0,1,0);BorderSizePixel=0;BackgroundColor3=rgb(255,255,255)})
            Library:Create("UIListLayout", {FillDirection=Enum.FillDirection.Horizontal;HorizontalFlex=Enum.UIFlexAlignment.Fill;Parent=Items.Pages;Padding=dim(0,isMobile and 4 or 6);SortOrder=Enum.SortOrder.LayoutOrder;VerticalFlex=Enum.UIFlexAlignment.Fill})
            Library:Create("UIPadding", {PaddingTop=dim(0,isMobile and 4 or 6);PaddingBottom=dim(0,isMobile and 4 or 6);Parent=Items.Pages;PaddingRight=dim(0,isMobile and 4 or 6);PaddingLeft=dim(0,isMobile and 4 or 6)})
            Items.Left = Library:Create("ScrollingFrame", {ScrollBarImageColor3=rgb(0,0,0);Active=true;AutomaticCanvasSize=Enum.AutomaticSize.Y;ScrollBarThickness=isMobile and 3 or 0;Parent=Items.Pages;Name="\0";BackgroundTransparency=1;Size=dim2(0,100,0,100);BackgroundColor3=rgb(255,255,255);BorderColor3=rgb(0,0,0);BorderSizePixel=0;CanvasSize=dim2(0,0,0,0)})
            Library:Create("UIListLayout", {Parent=Items.Left;Padding=dim(0,6);SortOrder=Enum.SortOrder.LayoutOrder;HorizontalFlex=Enum.UIFlexAlignment.Fill})
            Items.Right = Library:Create("ScrollingFrame", {ScrollBarImageColor3=rgb(0,0,0);Active=true;AutomaticCanvasSize=Enum.AutomaticSize.Y;ScrollBarThickness=isMobile and 3 or 0;Parent=Items.Pages;Name="\0";BackgroundTransparency=1;Size=dim2(0,100,0,100);BackgroundColor3=rgb(255,255,255);BorderColor3=rgb(0,0,0);BorderSizePixel=0;CanvasSize=dim2(0,0,0,0)})
            Library:Create("UIListLayout", {Parent=Items.Right;Padding=dim(0,6);SortOrder=Enum.SortOrder.LayoutOrder;HorizontalFlex=Enum.UIFlexAlignment.Fill})
        end 
        function Cfg.OpenTab() 
            local Tab = self.TabInfo
            if Tab then
                Library:Tween(Tab.Indicator, {ImageTransparency=1}); Library:Tween(Tab.Holder, {BackgroundTransparency=1})
                Library:Tween(Tab.Icon, {ImageColor3=themes.preset.deselected}); Library:Tween(Tab.SectionTitle, {TextColor3=themes.preset.deselected})
                Tab.Pages.Visible = false; Tab.Pages.Parent = Library.Other
            end
            self.Items.Fade.BackgroundTransparency = 0; Library:Tween(self.Items.Fade, {BackgroundTransparency=1})
            Library:Tween(Items.Indicator, {ImageTransparency=0}); Library:Tween(Items.Holder, {BackgroundTransparency=0})
            Library:Tween(Items.Icon, {ImageColor3=themes.preset.accent}); Library:Tween(Items.SectionTitle, {TextColor3=themes.preset.text_color})
            Items.Pages.Parent = self.Items.Pages; Items.Pages.Visible = true; self.TabInfo = Cfg.Items
        end
        Items.Button.MouseButton1Down:Connect(function() Cfg.OpenTab() end)
        if not self.TabInfo then Cfg.OpenTab() end
        return setmetatable(Cfg, Library)
    end

    function Library:Section(properties)
        local Cfg = {Name=properties.name or properties.Name or "Section";Side=properties.side or properties.Side or "Left";Items={}}
        local Items = Cfg.Items; do
            Items.Section = Library:Create("Frame", {Parent=self.Items[Cfg.Side];Name="\0";Size=dim2(0,0,0,0);BorderColor3=rgb(0,0,0);BorderSizePixel=0;AutomaticSize=Enum.AutomaticSize.Y;BackgroundColor3=themes.preset.inline}); Library:Themify(Items.Section,"inline","BackgroundColor3")
            Items.Inline = Library:Create("Frame", {Parent=Items.Section;Size=dim2(1,-2,1,-2);Name="\0";Position=dim2(0,1,0,1);BorderColor3=rgb(0,0,0);BorderSizePixel=0;AutomaticSize=Enum.AutomaticSize.Y;BackgroundColor3=themes.preset.visible_backgrounds}); Library:Themify(Items.Inline,"visible_backgrounds","BackgroundColor3")
            Items.SectionTitle = Library:Create("TextLabel", {Font=Enum.Font.Code;TextColor3=rgb(145,145,145);BorderColor3=rgb(0,0,0);Text=Cfg.Name;Parent=Items.Inline;Name="\0";AutomaticSize=Enum.AutomaticSize.XY;BackgroundTransparency=1;Position=dim2(0,0,0,6);BorderSizePixel=0;ZIndex=2;TextSize=14;BackgroundColor3=rgb(255,255,255)})
            Library:Create("UIPadding", {Parent=Items.SectionTitle;PaddingRight=dim(0,8);PaddingLeft=dim(0,6)})
            Items.Fill = Library:Create("Frame", {Parent=Items.Inline;Name="\0";Position=dim2(0,1,0,26);BorderColor3=rgb(0,0,0);Size=dim2(1,-2,0,1);BorderSizePixel=0;BackgroundColor3=themes.preset.inline}); Library:Themify(Items.Fill,"inline","BackgroundColor3")
            Items.Elements = Library:Create("Frame", {BorderColor3=rgb(0,0,0);Parent=Items.Inline;Name="\0";BackgroundTransparency=1;Position=dim2(0,7,0,36);Size=dim2(1,-14,0,0);BorderSizePixel=0;AutomaticSize=Enum.AutomaticSize.Y;BackgroundColor3=rgb(255,255,255)})
            Library:Create("UIListLayout", {Parent=Items.Elements;Padding=dim(0,7);SortOrder=Enum.SortOrder.LayoutOrder})
            Library:Create("UIPadding", {PaddingBottom=dim(0,15);Parent=Items.Elements})
            Library:Create("UIPadding", {PaddingBottom=dim(0,2);Parent=Items.Section})
        end
        return setmetatable(Cfg, Library)
    end  

    function Library:Toggle(properties) 
        local Cfg = {
            Name=properties.Name or "Toggle";
            Flag=properties.Flag or properties.Name or "Toggle";
            Enabled=properties.Default or false;
            Default=properties.Default or false;
            Callback=properties.Callback or properties.callback or function() end;
            Color=properties.Color or (properties.Risky and rgb(255, 60, 60)) or nil;
            Folding=properties.Folding or false;
            Collapsable=properties.Collapsing or true;
            Items={}
        }
        local Items = Cfg.Items; do 
            Items.Toggle = Library:Create("TextButton", {Active=false;TextTransparency=1;Text="";Parent=self.Items.Elements;AutoButtonColor=false;Name="\0";Size=dim2(1,0,0,0);BackgroundTransparency=1;Selectable=false;BorderSizePixel=0;BorderColor3=rgb(0,0,0);AutomaticSize=Enum.AutomaticSize.Y;BackgroundColor3=rgb(255,255,255)})
            Items.Title = Library:Create("TextLabel", {Font=Enum.Font.Code;TextColor3=themes.preset.text_color;BorderColor3=rgb(0,0,0);Text=Cfg.Name;Parent=Items.Toggle;Name="\0";RichText=true;BackgroundTransparency=1;AutomaticSize=Enum.AutomaticSize.XY;BorderSizePixel=0;ZIndex=2;TextSize=14;BackgroundColor3=rgb(255,255,255)})
            if not Cfg.Color then
                Library:Themify(Items.Title,"text_color","TextColor3")
            else
                Items.Title.TextColor3 = Cfg.Color
            end
            if Cfg.Color then
                Items.Title.TextColor3 = Cfg.Color
            end
            Items.Components = Library:Create("Frame", {Parent=Items.Toggle;Name="\0";Position=dim2(1,0,0,0);BorderColor3=rgb(0,0,0);Size=dim2(0,0,1,0);BorderSizePixel=0;BackgroundColor3=rgb(255,255,255)})
            Library:Create("UIListLayout", {FillDirection=Enum.FillDirection.Horizontal;HorizontalAlignment=Enum.HorizontalAlignment.Right;Parent=Items.Components;Padding=dim(0,7);SortOrder=Enum.SortOrder.LayoutOrder})
            -- Larger toggle on mobile for touch
            local toggleW = isMobile and 36 or 29
            local toggleH = isMobile and 18 or 14
            Items.ToggleComponent = Library:Create("Frame", {Name="\0";Parent=Items.Components;BorderColor3=rgb(0,0,0);Size=dim2(0,toggleW,0,toggleH);BorderSizePixel=0;BackgroundColor3=rgb(26,28,28)})
            Library:Create("UICorner", {Parent=Items.ToggleComponent})
            Items.Inline = Library:Create("Frame", {Parent=Items.ToggleComponent;Name="\0";Position=dim2(0,1,0,1);BorderColor3=rgb(0,0,0);Size=dim2(1,-2,1,-2);BorderSizePixel=0;BackgroundColor3=rgb(24,24,27)})
            Library:Create("UICorner", {Parent=Items.Inline})
            Library:Create("UIGradient", {Color=rgbseq{rgbkey(0,rgb(213,213,213)),rgbkey(1,rgb(213,213,213))};Parent=Items.Inline})
            local circleSize = isMobile and 10 or 8
            Items.Circle = Library:Create("Frame", {AnchorPoint=vec2(0,0.5);Parent=Items.Inline;Name="\0";Position=dim2(0,2,0.5,0);BorderColor3=rgb(0,0,0);Size=dim2(0,circleSize,0,circleSize);BorderSizePixel=0;BackgroundColor3=rgb(68,68,69)})
            Library:Create("UICorner", {Parent=Items.Circle;CornerRadius=dim(0,999)})
        end
        local _toggleInitDone = false
        function Cfg.Set(bool)
            if type(bool) ~= "boolean" then return end
            Flags[Cfg.Flag] = bool
            if _toggleInitDone then Cfg.Callback(bool) end
            Library:Tween(Items.ToggleComponent, {BackgroundColor3=bool and themes.preset.accent or themes.preset.inline})
            Library:Tween(Items.Inline, {BackgroundColor3=bool and themes.preset.accent or themes.preset.background})
            local offX = isMobile and 2 or 2
            local onX  = isMobile and -(12) or -10
            Library:Tween(Items.Circle, {BackgroundColor3=bool and rgb(255,255,255) or themes.preset.deselected, Position=bool and dim2(1,onX,0.5,0) or dim2(0,offX,0.5,0)})
        end
        if isMobile then
            -- On mobile: only tapping the actual switch widget fires the toggle, not the whole row
            Items.ToggleComponent.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.Touch then Cfg.Enabled = not Cfg.Enabled; Cfg.Set(Cfg.Enabled) end
            end)
        else
            Items.Toggle.MouseButton1Click:Connect(function() Cfg.Enabled = not Cfg.Enabled; Cfg.Set(Cfg.Enabled) end)
        end
        Cfg.Set(Cfg.Default); _toggleInitDone = true; ConfigFlags[Cfg.Flag] = Cfg.Set
        return setmetatable(Cfg, Library)
    end 
    
    function Library:Slider(properties) 
        local Cfg = {Name=properties.Name;Suffix=properties.Suffix or "";Flag=properties.Flag or properties.Name or "Slider";Callback=properties.Callback or function() end;Min=properties.Min or 0;Max=properties.Max or 100;Intervals=properties.Decimal or 1;Value=properties.Default or 10;Dragging=false;Items={}}
        local Items = Cfg.Items; do
            Items.Slider = Library:Create("Frame", {Parent=self.Items.Elements;Name="\0";BackgroundTransparency=1;Size=dim2(1,0,0,0);BorderColor3=rgb(0,0,0);BorderSizePixel=0;AutomaticSize=Enum.AutomaticSize.Y;BackgroundColor3=rgb(255,255,255)})
            Items.Title = Library:Create("TextLabel", {Font=Enum.Font.Code;TextColor3=themes.preset.text_color;BorderColor3=rgb(0,0,0);Text=Cfg.Name;Parent=Items.Slider;Name="\0";RichText=true;BackgroundTransparency=1;AutomaticSize=Enum.AutomaticSize.XY;BorderSizePixel=0;ZIndex=2;TextSize=14;BackgroundColor3=rgb(255,255,255)}); Library:Themify(Items.Title,"text_color","BackgroundColor3")
            Items.Components = Library:Create("Frame", {Parent=Items.Slider;Name="\0";Position=dim2(1,0,0,0);BorderColor3=rgb(0,0,0);Size=dim2(0,0,0,14);BorderSizePixel=0;BackgroundColor3=rgb(255,255,255)})
            Library:Create("UIListLayout", {Parent=Items.Components;SortOrder=Enum.SortOrder.LayoutOrder;HorizontalAlignment=Enum.HorizontalAlignment.Right})
            Items.Value = Library:Create("TextLabel", {Font=Enum.Font.Code;TextColor3=themes.preset.deselected;BorderColor3=rgb(0,0,0);Text="0.5";Parent=Items.Components;Name="\0";BackgroundTransparency=1;AutomaticSize=Enum.AutomaticSize.XY;BorderSizePixel=0;ZIndex=2;TextSize=14;BackgroundColor3=rgb(255,255,255)}); Library:Themify(Items.Value,"deselected","BackgroundColor3")
            local sliderH = isMobile and 10 or 7
            Items.Outline = Library:Create("TextButton", {Active=false;BorderColor3=rgb(0,0,0);Text="";AutoButtonColor=false;Parent=Items.Slider;Name="\0";Position=dim2(0,0,0,21);Size=dim2(1,0,0,sliderH);Selectable=false;BorderSizePixel=0;BackgroundColor3=rgb(12,14,14)})
            Items.Fill = Library:Create("Frame", {Name="\0";Parent=Items.Outline;BorderColor3=rgb(0,0,0);Size=dim2(0.5,0,1,0);BorderSizePixel=0;BackgroundColor3=themes.preset.accent}); Library:Themify(Items.Fill,"accent","BackgroundColor3")
            local circleSize = isMobile and 14 or 11
            Items.Circle = Library:Create("Frame", {AnchorPoint=vec2(0.5,0.5);Parent=Items.Fill;Name="\0";Position=dim2(1,0,0.5,0);BorderColor3=rgb(0,0,0);Size=dim2(0,circleSize,0,circleSize);BorderSizePixel=0;BackgroundColor3=themes.preset.accent}); Library:Themify(Items.Circle,"accent","BackgroundColor3")
            Library:Create("UICorner", {Parent=Items.Circle;CornerRadius=dim(0,999)})
        end 
        function Cfg.Set(value)
            Cfg.Value = math.clamp(Library:Round(value, Cfg.Intervals), Cfg.Min, Cfg.Max)
            Items.Fill.Size = dim2((Cfg.Value-Cfg.Min)/(Cfg.Max-Cfg.Min),0,1,0)
            Items.Value.Text = tostring(Cfg.Value) .. Cfg.Suffix
            Flags[Cfg.Flag] = Cfg.Value; Cfg.Callback(Flags[Cfg.Flag])
        end
        Items.Outline.MouseButton1Down:Connect(function() Cfg.Dragging = true end)
        -- Touch support for slider
        Items.Outline.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.Touch then Cfg.Dragging = true end
        end)
        Library:Connection(InputService.InputChanged, function(input)
            if Cfg.Dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then 
                local Size = (input.Position.X - Items.Outline.AbsolutePosition.X) / Items.Outline.AbsoluteSize.X
                Cfg.Set(((Cfg.Max-Cfg.Min)*Size)+Cfg.Min)
            end
        end)
        Library:Connection(InputService.InputEnded, function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then Cfg.Dragging = false end 
        end)
        Cfg.Set(Cfg.Value); ConfigFlags[Cfg.Flag] = Cfg.Set
        return setmetatable(Cfg, Library)
    end 

    function Library:Dropdown(properties) 
        local Cfg = {Name=properties.Name or nil;Flag=properties.Flag or properties.Name or "Dropdown";Options=properties.Options or {""};Callback=properties.Callback or function() end;Multi=properties.Multi or false;Scrolling=properties.Scrolling or false;Open=false;OptionInstances={};MultiItems={};Items={};Tweening=false;Ignore=properties.Ignore or false}
        Cfg.Default = properties.Default or (Cfg.Multi and {Cfg.Items[1]}) or Cfg.Items[1] or "None"
        Flags[Cfg.Flag] = Cfg.Default
        local Items = Cfg.Items; do 
            Items.Dropdown = Library:Create("Frame", {Parent=self.Items.Elements;Name="\0";BackgroundTransparency=1;Size=dim2(1,0,0,0);BorderColor3=rgb(0,0,0);BorderSizePixel=0;AutomaticSize=Enum.AutomaticSize.Y;BackgroundColor3=rgb(255,255,255)})
            Items.Title = Library:Create("TextLabel", {Font=Enum.Font.Code;TextColor3=themes.preset.text_color;BorderColor3=rgb(0,0,0);Text=Cfg.Name;Parent=Items.Dropdown;Name="\0";BackgroundTransparency=1;RichText=true;AutomaticSize=Enum.AutomaticSize.XY;BorderSizePixel=0;ZIndex=2;TextSize=14;BackgroundColor3=rgb(255,255,255)}); Library:Themify(Items.Title,"text_color","BackgroundColor3")
            local dropH = isMobile and 26 or 20
            Items.Outline = Library:Create("TextButton", {Active=false;BorderColor3=rgb(0,0,0);Text="";AutoButtonColor=false;Parent=Items.Dropdown;Name="\0";Position=dim2(0,0,0,21);Size=dim2(1,0,0,dropH);Selectable=false;BorderSizePixel=0;BackgroundColor3=themes.preset.inline}); Library:Themify(Items.Outline,"inline","BackgroundColor3")
            Items.Inline = Library:Create("Frame", {Parent=Items.Outline;Name="\0";Position=dim2(0,1,0,1);BorderColor3=rgb(0,0,0);Size=dim2(1,-2,1,-2);BorderSizePixel=0;BackgroundColor3=rgb(31,31,31)})
            Items.Arrow = Library:Create("ImageLabel", {ImageColor3=rgb(219,222,221);BorderColor3=rgb(0,0,0);Parent=Items.Inline;Name="\0";AnchorPoint=vec2(0,0.5);Image="rbxassetid://70449495580650";BackgroundTransparency=1;Position=dim2(1,-15,0.5,0);Size=dim2(0,11,0,9);BorderSizePixel=0;BackgroundColor3=rgb(255,255,255)})
            Items.InnerText = Library:Create("TextLabel", {Font=Enum.Font.Code;TextColor3=themes.preset.text_color;BorderColor3=rgb(0,0,0);Text="Option1, Option2, Option3";Parent=Items.Inline;Name="\0";AnchorPoint=vec2(0,0.5);AutomaticSize=Enum.AutomaticSize.XY;BackgroundTransparency=1;Position=dim2(0,4,0.5,1);BorderSizePixel=0;ZIndex=2;TextSize=14;BackgroundColor3=rgb(255,255,255)}); Library:Themify(Items.InnerText,"text_color","BackgroundColor3")
            Items.DropdownElements = Library:Create("Frame", {Parent=Library.Other;Size=dim2(0,211,0,20);Name="\0";Position=dim2(0,0,0,21);BorderColor3=rgb(0,0,0);BorderSizePixel=0;AutomaticSize=Enum.AutomaticSize.Y;BackgroundColor3=themes.preset.inline}); Library:Themify(Items.DropdownElements,"inline","BackgroundColor3")
            Items.DropdownHolder = Library:Create("Frame", {Parent=Items.DropdownElements;Size=dim2(1,-2,1,-2);Name="\0";Position=dim2(0,1,0,1);BorderColor3=rgb(0,0,0);BorderSizePixel=0;AutomaticSize=Enum.AutomaticSize.Y;BackgroundColor3=rgb(31,31,31)})
            Library:Create("UIListLayout", {Parent=Items.DropdownHolder;SortOrder=Enum.SortOrder.LayoutOrder})
            Library:Create("UIPadding", {PaddingBottom=dim(0,2);Parent=Items.DropdownElements})
        end 
        function Cfg.RenderOption(text)
            local optH = isMobile and 28 or 0
            local Button = Library:Create("TextButton", {Parent=Items.DropdownHolder;AutoButtonColor=false;Font=Enum.Font.Code;Name="\0";TextColor3=themes.preset.deselected;BorderColor3=rgb(0,0,0);Text=text;AutomaticSize=Enum.AutomaticSize.XY;Size=dim2(1,0,0,0);AnchorPoint=vec2(0,0.5);Position=dim2(0,4,0.5,1);BackgroundTransparency=1;TextXAlignment=Enum.TextXAlignment.Left;BorderSizePixel=0;ZIndex=2;TextSize=14;BackgroundColor3=rgb(255,255,255)}); Library:Themify(Button,"deselected","TextColor3")
            local pad = isMobile and 6 or 4
            Library:Create("UIPadding", {PaddingTop=dim(0,pad);PaddingBottom=dim(0,pad);Parent=Button;PaddingRight=dim(0,pad);PaddingLeft=dim(0,pad)})
            table.insert(Cfg.OptionInstances, Button)
            return Button
        end
        function Cfg.SetVisible(bool)
            Items.DropdownElements.Position = dim2(0,Items.Outline.AbsolutePosition.X,0,Items.Outline.AbsolutePosition.Y+80)
            Items.DropdownElements.Size = dim_offset(Items.Outline.AbsoluteSize.X+1,0)
            Items.DropdownElements.Visible = bool; Items.DropdownElements.Parent = bool and Library.Items or Library.Other
            Library:Tween(Items.Arrow, {Rotation=bool and 180 or 0})
        end
        function Cfg.Set(value)
            local Selected = {}; local IsTable = type(value) == "table"
            for _,option in Cfg.OptionInstances do 
                if option.Text == value or (IsTable and table.find(value, option.Text)) then 
                    table.insert(Selected, option.Text); Cfg.MultiItems = Selected
                    option.TextColor3 = themes.preset.text_color; option.BackgroundTransparency = 0.95
                else
                    option.TextColor3 = themes.preset.deselected; option.BackgroundTransparency = 1
                end
            end
            Items.InnerText.Text = if IsTable then table.concat(Selected, ", ") else Selected[1] or ""
            Flags[Cfg.Flag] = if IsTable then Selected else Selected[1]
            Cfg.Callback(Flags[Cfg.Flag]) 
        end
        function Cfg.RefreshOptions(options) 
            for _,option in Cfg.OptionInstances do option:Destroy() end
            Cfg.OptionInstances = {} 
            for _,option in options do
                local Button = Cfg.RenderOption(option)
                Button.MouseButton1Down:Connect(function()
                    if Cfg.Multi then 
                        local Selected = table.find(Cfg.MultiItems, Button.Text)
                        if Selected then table.remove(Cfg.MultiItems, Selected) else table.insert(Cfg.MultiItems, Button.Text) end
                        Cfg.Set(Cfg.MultiItems) 				
                    else 
                        Cfg.SetVisible(false); Cfg.Open = false; Cfg.Set(Button.Text)
                    end
                end)
            end
        end
        Items.Outline.MouseButton1Click:Connect(function() Cfg.Open = not Cfg.Open; Cfg.SetVisible(Cfg.Open) end)
        Library:Connection(InputService.InputBegan, function(input, game_event)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                if not Library:Hovering({Items.DropdownElements, Items.Dropdown}) then Cfg.SetVisible(false); Cfg.Open = false end 
            end 
        end)
        Flags[Cfg.Flag] = {}; ConfigFlags[Cfg.Flag] = Cfg.Set
        Cfg.RefreshOptions(Cfg.Options); Cfg.Set(Cfg.Default)
        return setmetatable(Cfg, Library)
    end

    function Library:Label(properties)
        local Cfg = {Name=properties.Name or "Label";Items={}}
        local Items = Cfg.Items; do 
            Items.Label = Library:Create("Frame", {Parent=self.Items.Elements;Name="\0";BackgroundTransparency=1;Size=dim2(1,0,0,0);BorderColor3=rgb(0,0,0);BorderSizePixel=0;AutomaticSize=Enum.AutomaticSize.Y;BackgroundColor3=rgb(255,255,255)})
            Items.Title = Library:Create("TextLabel", {Font=Enum.Font.Code;TextColor3=themes.preset.text_color;BorderColor3=rgb(0,0,0);Text=Cfg.Name;Parent=Items.Label;Name="\0";BackgroundTransparency=1;RichText=true;AutomaticSize=Enum.AutomaticSize.XY;BorderSizePixel=0;ZIndex=2;TextSize=14;BackgroundColor3=rgb(255,255,255)}); Library:Themify(Items.Title,"text_color","BackgroundColor3")
            Items.Components = Library:Create("Frame", {Parent=Items.Label;Name="\0";Position=dim2(1,0,0,0);BorderColor3=rgb(0,0,0);Size=dim2(0,0,1,0);BorderSizePixel=0;BackgroundColor3=rgb(255,255,255)})
            Library:Create("UIListLayout", {FillDirection=Enum.FillDirection.Horizontal;HorizontalAlignment=Enum.HorizontalAlignment.Right;Parent=Items.Components;Padding=dim(0,7);SortOrder=Enum.SortOrder.LayoutOrder})
        end 
        function Cfg.Set(Text) Items.Title.Text = Text end 
        return setmetatable(Cfg, Library)
    end
    
    function Library:Colorpicker(properties) 
        local Cfg = {Name=properties.Name or "Color";Flag=properties.Flag or properties.Name or "Colorpicker";Callback=properties.Callback or function() end;Color=properties.Color or color(1,1,1);Alpha=properties.Alpha or properties.Transparency or 0;Open=false;Items={}}
        local Picker = self:Keypicker(Cfg)
        local Items = Picker.Items; do Cfg.Items = Items; Cfg.Set = Picker.Set end
        Cfg.Set(Cfg.Color, Cfg.Alpha); ConfigFlags[Cfg.Flag] = Cfg.Set
        return setmetatable(Cfg, Library)
    end 

    function Library:Textbox(properties) 
        local Cfg = {Name=properties.Name or "TextBox";PlaceHolder=properties.PlaceHolder or properties.PlaceHolderText or properties.Holder or properties.HolderText or "Type here...";Default=properties.Default or "";Flag=properties.Flag or properties.Name or "TextBox";Callback=properties.Callback or function() end;Items={}}
        Flags[Cfg.Flag] = Cfg.default
        local Items = Cfg.Items; do 
            Items.Textbox = Library:Create("Frame", {Parent=self.Items.Elements;Name="\0";BackgroundTransparency=1;Size=dim2(1,0,0,0);BorderColor3=rgb(0,0,0);BorderSizePixel=0;AutomaticSize=Enum.AutomaticSize.Y;BackgroundColor3=rgb(255,255,255)})
            Items.Title = Library:Create("TextLabel", {Font=Enum.Font.Code;TextColor3=themes.preset.text_color;BorderColor3=rgb(0,0,0);RichText=true;Text=Cfg.Name;Parent=Items.Textbox;Name="\0";BackgroundTransparency=1;AutomaticSize=Enum.AutomaticSize.XY;BorderSizePixel=0;ZIndex=2;TextSize=14;BackgroundColor3=rgb(255,255,255)}); Library:Themify(Items.Title,"text_color","BackgroundColor3")
            local boxH = isMobile and 26 or 20
            Items.Outline = Library:Create("Frame", {Parent=Items.Textbox;Name="\0";Position=dim2(0,0,0,21);BorderColor3=rgb(0,0,0);Size=dim2(1,0,0,boxH);BorderSizePixel=0;BackgroundColor3=rgb(26,28,28)})
            Items.Inline = Library:Create("Frame", {Parent=Items.Outline;Name="\0";Position=dim2(0,1,0,1);BorderColor3=rgb(0,0,0);Size=dim2(1,-2,1,-2);BorderSizePixel=0;BackgroundColor3=rgb(31,31,31)})
            Items.Input = Library:Create("TextBox", {Parent=Items.Inline;Font=Enum.Font.Code;Name="\0";Active=false;BorderColor3=rgb(0,0,0);Text="hello theree!!";Size=dim2(1,0,1,0);Selectable=false;Position=dim2(0,3,0,0);BorderSizePixel=0;TextTruncate=Enum.TextTruncate.AtEnd;BackgroundTransparency=1;TextXAlignment=Enum.TextXAlignment.Left;AutomaticSize=Enum.AutomaticSize.XY;TextColor3=rgb(239,239,239);TextSize=14;BackgroundColor3=rgb(255,255,255)})
        end 
        function Cfg.Set(text) Flags[Cfg.Flag]=text; Items.Input.Text=text; Cfg.Callback(text) end 
        Items.Input:GetPropertyChangedSignal("Text"):Connect(function() Cfg.Set(Items.Input.Text) end) 
        if Cfg.default then Cfg.Set(Cfg.default) end
        ConfigFlags[Cfg.Flag] = Cfg.Set
        return setmetatable(Cfg, Library)
    end

    function Library:Keybind(properties) 
        -- On mobile, keybinds still function but we hide the UI binding row (no keyboard)
        local Cfg = {Flag=properties.Flag or properties.Name;Callback=properties.Callback or function() end;Name=properties.Name or nil;Key=properties.Key or nil;Mode=properties.Mode or "Toggle";Active=properties.Default or false;Open=false;Binding;Ignore=false;Items={}}
        Flags[Cfg.Flag] = {Mode=Cfg.Mode;Key=Cfg.Key;Active=Cfg.Active}
        local Items = Cfg.Items; do 
            Items.KeybindOutline = Library:Create("TextButton", {Active=false;LayoutOrder=-1;BorderColor3=rgb(0,0,0);Text="";AutoButtonColor=false;Parent=self.Items.Components;Name="\0";Size=dim2(0,28,0,14);Selectable=false;BorderSizePixel=0;AutomaticSize=Enum.AutomaticSize.X;BackgroundColor3=rgb(26,28,28)})
            -- Hide keybind picker on mobile (no keyboard)
            if isMobile then Items.KeybindOutline.Visible = false end
            Items.ButtonColor = Library:Create("Frame", {Parent=Items.KeybindOutline;Size=dim2(1,-2,1,-2);Name="\0";Position=dim2(0,1,0,1);BorderColor3=rgb(0,0,0);BorderSizePixel=0;AutomaticSize=Enum.AutomaticSize.X;BackgroundColor3=rgb(31,31,31)})
            Library:Create("UICorner", {Parent=Items.ButtonColor;CornerRadius=dim(0,4)})
            Items.Key = Library:Create("TextLabel", {Font=Enum.Font.Code;TextColor3=themes.preset.text_color;BorderColor3=rgb(0,0,0);Text="LSHIFT";Parent=Items.ButtonColor;Name="\0";TextXAlignment=Enum.TextXAlignment.Center;BackgroundTransparency=1;AutomaticSize=Enum.AutomaticSize.XY;BorderSizePixel=0;ZIndex=2;TextSize=14;BackgroundColor3=rgb(255,255,255)}); Library:Themify(Items.Key,"text_color","BackgroundColor3")
            Library:Create("UIPadding", {Parent=Items.Key;PaddingRight=dim(0,4);PaddingLeft=dim(0,5);PaddingBottom=dim(0,2)})
            Library:Create("UICorner", {Parent=Items.KeybindOutline;CornerRadius=dim(0,4)})
            Items.ModeHolder = Library:Create("TextButton", {Name="\0";Text="";AutoButtonColor=false;Position=dim2(0.52,0,0.47,0);BorderColor3=rgb(0,0,0);Size=dim2(0,160,0,58);Visible=false;Parent=Library.Items;BorderSizePixel=0;BackgroundColor3=themes.preset.visible_backgrounds}); Library:Themify(Items.ModeHolder,"visible_backgrounds","BackgroundColor3")
            Items.Elements = Library:Create("Frame", {BorderColor3=rgb(0,0,0);Parent=Items.ModeHolder;Name="\0";BackgroundTransparency=1;Position=dim2(0,7,0,7);Size=dim2(1,-14,0,0);BorderSizePixel=0;AutomaticSize=Enum.AutomaticSize.Y;BackgroundColor3=rgb(255,255,255)})
            Library:Create("UIListLayout", {Parent=Items.Elements;Padding=dim(0,7);SortOrder=Enum.SortOrder.LayoutOrder})
            Library:Create("UIPadding", {PaddingBottom=dim(0,15);Parent=Items.Elements})
            Items.Dropdown = setmetatable(Cfg, Library):Dropdown({Name="Mode";Options={"Hold","Toggle","Always"};Flag=Cfg.Flag.."OPTION_SETTINGS";Callback=function(options) if Cfg.Set then Cfg.Set(options) end end})
        end 
        function Cfg.SetMode(mode) 
            Cfg.Mode = mode
            if mode == "Always" then Cfg.Set(true) elseif mode == "Hold" then Cfg.Set(false) end
            Flags[Cfg.Flag].Mode = mode
        end
        function Cfg.Set(input)
            if type(input) == "boolean" then 
                Cfg.Active = input
                if Cfg.Mode == "Always" then Cfg.Active = true end
            elseif tostring(input):find("Enum") then 
                input = input.Name == "Escape" and "NONE" or input; Cfg.Key = input or "NONE"	
            elseif table.find({"Toggle","Hold","Always"}, input) then 
                if input == "Always" then Cfg.Active = true end
                Cfg.Mode = input; Cfg.SetMode(Cfg.Mode) 
            elseif type(input) == "table" then
                input.Key = type(input.Key) == "string" and input.Key ~= "NONE" and Library:ConvertEnum(input.key) or input.Key
                input.Key = input.Key == Enum.KeyCode.Escape and "NONE" or input.Key
                Cfg.Key = input.Key or "NONE"; Cfg.Mode = input.Mode or "Toggle"
                if input.Active then Cfg.Active = input.Active end
                Cfg.SetMode(Cfg.Mode) 
            end 
            Cfg.Callback(Cfg.Active)
            local text = (tostring(Cfg.Key) ~= "Enums" and (Keys[Cfg.Key] or tostring(Cfg.Key):gsub("Enum.", "")) or nil)
            local __text = text and tostring(text):gsub("KeyCode.", ""):gsub("UserInputType.", "")
            Items.Key.Text = " " .. (__text or "?") .. " "
            if not isMobile and Cfg.Flag and not Cfg.Flag:find("OPTION_SETTINGS") and Cfg.Name then
                local keyHasValue = __text and __text ~= "" and __text ~= "NONE" and tostring(Cfg.Key) ~= "Enums"
                if keyHasValue then Library:RegisterKeybindRow(Cfg.Flag, Cfg.Name, __text, Cfg.Active)
                else Library:RemoveKeybindRow(Cfg.Flag) end
            end
            Flags[Cfg.Flag] = {mode=Cfg.Mode;key=Cfg.Key;active=Cfg.Active}
        end
        function Cfg.SetVisible(bool)
            Items.ModeHolder.Visible = bool
            Items.ModeHolder.Position = dim2(0,Items.KeybindOutline.AbsolutePosition.X+2,0,Items.KeybindOutline.AbsolutePosition.Y+74)
        end
        if not isMobile then
            Items.KeybindOutline.MouseButton1Down:Connect(function()
                task.wait(); Items.Key.Text = " ... "	
                Cfg.Binding = Library:Connection(InputService.InputBegan, function(keycode, game_event)  
                    Cfg.Set(keycode.KeyCode ~= Enum.KeyCode.Unknown and keycode.KeyCode or keycode.UserInputType)
                    Cfg.Binding:Disconnect(); Cfg.Binding = nil
                end)
            end)
            Items.KeybindOutline.MouseButton2Down:Connect(function() Cfg.Open = not Cfg.Open; Cfg.SetVisible(Cfg.Open) end)
        end
        Library:Connection(InputService.InputBegan, function(input, game_event) 
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                if not Library:Hovering({Items.ModeHolder, Items.Dropdown.Items.DropdownElements}) then 
                    Items.Dropdown.SetVisible(false); Items.Dropdown.Visible = false
                    Cfg.SetVisible(false); Cfg.Open = false
                end 
            end 
            local selected_key = input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode or input.UserInputType
            if selected_key == Cfg.Key then 
                if Cfg.Mode == "Toggle" then Cfg.Active = not Cfg.Active; Cfg.Set(Cfg.Active)
                elseif Cfg.Mode == "Hold" then Cfg.Set(true) end
            end
        end)    
        Library:Connection(InputService.InputEnded, function(input, game_event) 
            local selected_key = input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode or input.UserInputType
            if selected_key == Cfg.Key then if Cfg.Mode == "Hold" then Cfg.Set(false) end end
        end)
        Cfg.Set({Mode=Cfg.Mode;Active=Cfg.Active;Key=Cfg.Key}); ConfigFlags[Cfg.Flag] = Cfg.Set; Items.Dropdown.Set(Cfg.Mode)
        return setmetatable(Cfg, Library)
    end
    
    function Library:Button(properties) 
        local Cfg = {Name=properties.Name or "TextBox";Callback=properties.Callback or function() end;Color=properties.Color or (properties.Risky and rgb(255, 60, 60)) or nil;Items={}}
        local Items = Cfg.Items; do 
            Items.Button = Library:Create("Frame", {Parent=self.Items.Elements;Name="\0";BackgroundTransparency=1;Size=dim2(1,0,0,0);BorderColor3=rgb(0,0,0);BorderSizePixel=0;AutomaticSize=Enum.AutomaticSize.Y;BackgroundColor3=rgb(255,255,255)})
            local btnH = isMobile and 26 or 20
            Items.Outline = Library:Create("TextButton", {Active=false;BorderColor3=rgb(0,0,0);Text="";AutoButtonColor=false;Name="\0";Parent=Items.Button;Size=dim2(1,0,0,btnH);Selectable=false;BorderSizePixel=0;BackgroundColor3=rgb(26,28,28)})
            Items.Inline = Library:Create("Frame", {Parent=Items.Outline;Name="\0";Position=dim2(0,1,0,1);BorderColor3=rgb(0,0,0);Size=dim2(1,-2,1,-2);BorderSizePixel=0;BackgroundColor3=rgb(31,31,31)})
            Items.Title = Library:Create("TextLabel", {Font=Enum.Font.Code;TextColor3=themes.preset.text_color;BorderColor3=rgb(0,0,0);RichText=true;Text=Cfg.Name;Parent=Items.Inline;Name="\0";AutomaticSize=Enum.AutomaticSize.XY;BackgroundTransparency=1;Size=dim2(1,0,1,0);BorderSizePixel=0;ZIndex=2;TextSize=14;BackgroundColor3=rgb(255,255,255)}); Library:Themify(Items.Title,"text_color","BackgroundColor3")
            if Cfg.Color then Items.Title.TextColor3 = Cfg.Color end
        end 
        Items.Outline.MouseButton1Click:Connect(function()
            Items.Title.TextColor3 = rgb(255,255,255); Library:Tween(Items.Title, {TextColor3=themes.preset.text_color}); Cfg.Callback()
        end)
        return setmetatable(Cfg, Library)
    end

    function Library:ESPPreview(section, ESP)
        local function cfg(...) local t=ESP; local keys={...}; for i=1,#keys-1 do t=t and t[keys[i]]; if t==nil then return nil end end; return t and t[keys[#keys]] end
        local function cfgB(default,...) local v=cfg(...); if v==nil then return default end; return v end
        local PANEL_H=isMobile and 180 or 220; local vpRotation=0
        local container=Library:Create("Frame",{Parent=section.Items.Elements;Name="\0";Size=dim2(1,0,0,PANEL_H);BackgroundTransparency=1;BorderSizePixel=0;ClipsDescendants=false})
        local function previewVisible()
            local ancestor = container
            while ancestor do
                if ancestor:IsA("GuiObject") and not ancestor.Visible then return false end
                if ancestor:IsA("ScreenGui") then return ancestor.Enabled end
                ancestor = ancestor.Parent
            end
            return false
        end
        local viewport=Instance.new("ViewportFrame"); viewport.Size=UDim2.new(1,0,1,-20); viewport.Position=UDim2.new(0,0,0,-7)
        viewport.BackgroundColor3=rgb(20,23,21); viewport.BackgroundTransparency=0; viewport.BorderSizePixel=0
        viewport.LightDirection=Vector3.new(-1,-1,-1); viewport.Ambient=Color3.fromRGB(120,120,120)
        viewport.LightColor=Color3.fromRGB(255,255,255); viewport.ZIndex=1; viewport.Parent=container
        local vpCamera=Instance.new("Camera"); vpCamera.FieldOfView=70; vpCamera.CameraType=Enum.CameraType.Track
        vpCamera.CFrame=CFrame.new(0,0,0); vpCamera.Focus=CFrame.new(0,0,0); vpCamera.Parent=viewport; viewport.CurrentCamera=vpCamera
        local vpChar=nil; local vpHRP=nil; local vpHighlight=nil
        local function cloneChar(c)
            pcall(function()
                c:WaitForChild("HumanoidRootPart",5)
                if not container.Parent or c ~= lp.Character then return end
                if vpChar then vpChar:Destroy() end; vpChar=nil; vpHRP=nil; vpHighlight=nil
                c.Archivable=true
                local clone=c:Clone(); if not clone then return end
                pcall(function() clone.Animate:Destroy() end)
                clone:SetPrimaryPartCFrame(CFrame.new(Vector3.new(0,0,0)))
                clone.Parent=viewport; vpCamera.CameraSubject=clone; vpChar=clone; vpHRP=clone:FindFirstChild("HumanoidRootPart")
                local minY, maxY = math.huge, -math.huge
                for _, part in clone:GetDescendants() do
                    if part:IsA("BasePart") and part.Transparency < 1 then
                        local half = part.Size.Y / 2
                        minY = math.min(minY, part.Position.Y - half)
                        maxY = math.max(maxY, part.Position.Y + half)
                    end
                end
                if minY ~= math.huge then
                    local centerY = (minY + maxY) / 2
                    local distance = math.clamp((maxY - minY) * 1.15, 4, 14)
                    vpCamera.CFrame = CFrame.new(vec3(0, centerY, distance), vec3(0, centerY, 0))
                end
                local hl=Instance.new("Highlight"); hl.FillColor=ESP.Drawing.Chams.FillRGB or rgb(255,0,242)
                hl.OutlineColor=ESP.Drawing.Chams.OutlineRGB or rgb(255,0,242); hl.FillTransparency=1; hl.OutlineTransparency=0
                hl.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop; hl.Enabled=ESP.Drawing.Chams.Enabled; hl.Parent=clone; vpHighlight=hl
            end)
        end
        task.spawn(function()
            local char = lp.Character
            if char then if not lp.CharacterAppearanceLoaded then lp.CharacterAppearanceLoaded:Wait() end; cloneChar(char)
            else local c = lp.CharacterAdded:Wait(); lp.CharacterAppearanceLoaded:Wait(); cloneChar(c) end
        end)
        Library:Connection(lp.CharacterAdded, function(char) lp.CharacterAppearanceLoaded:Wait(); cloneChar(char) end)
        local overlay=Library:Create("Frame",{Parent=container;Position=dim2(0,0,0,-7);Size=dim2(1,0,1,-20);BackgroundTransparency=1;BorderSizePixel=0;ClipsDescendants=false;ZIndex=3})
        do
            local sf=Library:Create("Frame",{Parent=overlay;Size=dim2(1,0,1,0);BackgroundTransparency=1;BorderSizePixel=0;ZIndex=1})
            local rng2=Random.new(); local pstars={}; local starCount=isMobile and 18 or 35
            for i=1,starCount do
                local d=Library:Create("Frame",{Parent=sf;Size=dim2(0,rng2:NextInteger(1,2),0,rng2:NextInteger(1,2));Position=dim2(rng2:NextNumber(0,1),0,rng2:NextNumber(0,1),0);BorderSizePixel=0;BackgroundColor3=rgb(255,0,242);ZIndex=1})
                Library:Create("UICorner",{Parent=d;CornerRadius=dim(0,999)})
                pstars[i]={dot=d;speed=rng2:NextNumber(5,16);baseAlpha=rng2:NextNumber(0.06,0.45);phase=rng2:NextNumber(0,math.pi*2)}
            end
            local pst=0
            Library:Connection(RunService.RenderStepped,function(dt)
                if not previewVisible() then return end
                pst+=dt; local abs=sf.AbsoluteSize; if abs.X<=0 or abs.Y<=0 then return end
                for _,s in pstars do
                    local p=s.dot.Position; local nx=p.X.Scale+(s.speed*dt)/abs.X; local ny=p.Y.Scale+(s.speed*dt)/abs.Y
                    if nx>1.02 then nx=-0.02 end; if ny>1.02 then ny=-0.02 end
                    s.dot.Position=UDim2.new(nx,0,ny,0)
                    local tw=math.sin(pst*2.2+s.phase)*0.5+0.5
                    s.dot.BackgroundTransparency=1-math.clamp(s.baseAlpha*(0.55+0.45*tw),0,1)
                end
            end)
        end
        local boxX,boxY,boxW,boxH=0,0,60,100; local THICK=1
        local fullBox=Library:Create("Frame",{Parent=overlay;BackgroundColor3=rgb(0,0,0);BackgroundTransparency=1;BorderSizePixel=0;ZIndex=4})
        local fullBoxStroke=Library:Create("UIStroke",{Parent=fullBox;Thickness=1;Color=rgb(255,255,255);ApplyStrokeMode=Enum.ApplyStrokeMode.Border;Enabled=false})
        local boxGradFill=Library:Create("UIGradient",{Parent=fullBox;Rotation=-45;Enabled=false;Color=ColorSequence.new{ColorSequenceKeypoint.new(0,rgb(242,0,255));ColorSequenceKeypoint.new(1,rgb(0,0,0))}})
        local boxGradOutline=Library:Create("UIGradient",{Parent=fullBoxStroke;Enabled=false;Color=ColorSequence.new{ColorSequenceKeypoint.new(0,rgb(119,120,255));ColorSequenceKeypoint.new(1,rgb(0,0,0))}})
        local corners={}
        for i=1,8 do corners[i]=Library:Create("Frame",{Parent=overlay;BackgroundColor3=rgb(255,255,255);BorderSizePixel=0;ZIndex=5;Visible=false}) end
        local hbBg=Library:Create("Frame",{Parent=overlay;BackgroundColor3=rgb(0,0,0);BorderSizePixel=0;ZIndex=5;Visible=false})
        local hbFill=Library:Create("Frame",{Parent=hbBg;AnchorPoint=vec2(0,0);Position=dim2(0,0,0,0);Size=dim2(1,0,0.75,0);BackgroundColor3=rgb(255,255,255);BorderSizePixel=0;ZIndex=6})
        local hbGrad=Library:Create("UIGradient",{Parent=hbFill;Rotation=-90;Color=ColorSequence.new{ColorSequenceKeypoint.new(0,rgb(200,0,0));ColorSequenceKeypoint.new(0.5,rgb(131,1,125));ColorSequenceKeypoint.new(1,rgb(255,0,242))}})
        local hbText=Library:Create("TextLabel",{Parent=overlay;AnchorPoint=vec2(1,0);Size=dim2(0,24,0,12);BackgroundTransparency=1;Font=Enum.Font.GothamMedium;TextSize=10;TextColor3=rgb(242,0,255);TextStrokeTransparency=0.5;TextStrokeColor3=rgb(0,0,0);Text="75%";ZIndex=7;Visible=false})
        local function makePreviewLabel(props) local lbl=Library:Create("TextLabel",props); Library:Create("UIPadding",{Parent=lbl;PaddingLeft=dim(0,2);PaddingRight=dim(0,2)}); return lbl end
        local nameLabel=makePreviewLabel({Parent=overlay;AnchorPoint=vec2(0.5,1);Size=dim2(0,160,0,14);BackgroundTransparency=1;Font=Enum.Font.GothamMedium;TextSize=ESP.FontSize or 11;TextColor3=rgb(255,255,255);RichText=true;TextStrokeTransparency=0.5;TextStrokeColor3=rgb(0,0,0);Text='(<font color="rgb(255,0,0)">E</font>) '..(lp and lp.Name or "Player");ZIndex=7;Visible=false})
        local distLabel=makePreviewLabel({Parent=overlay;AnchorPoint=vec2(0.5,0);Size=dim2(0,160,0,14);BackgroundTransparency=1;Font=Enum.Font.GothamMedium;TextSize=ESP.FontSize or 11;TextColor3=rgb(255,255,255);TextStrokeTransparency=0.5;TextStrokeColor3=rgb(0,0,0);Text="67 meters";ZIndex=7;Visible=false})
        local weapLabel=makePreviewLabel({Parent=overlay;AnchorPoint=vec2(0.5,0);Size=dim2(0,160,0,14);BackgroundTransparency=1;Font=Enum.Font.GothamMedium;TextSize=ESP.FontSize or 11;TextColor3=rgb(119,120,255);TextStrokeTransparency=0.5;TextStrokeColor3=rgb(0,0,0);Text="Weapon";ZIndex=7;Visible=false})
        local snapLine=Library:Create("Frame",{Parent=overlay;AnchorPoint=vec2(0.5,1);BackgroundColor3=rgb(255,0,242);BorderSizePixel=0;ZIndex=3;Visible=false})
        local flag1=Library:Create("TextLabel",{Parent=overlay;AnchorPoint=vec2(0,0.5);Size=dim2(0,80,0,12);BackgroundTransparency=1;Font=Enum.Font.GothamMedium;TextSize=10;TextColor3=rgb(255,255,255);TextXAlignment=Enum.TextXAlignment.Left;TextStrokeTransparency=0.5;TextStrokeColor3=rgb(0,0,0);Text="★ Admin";ZIndex=7;Visible=false})
        local rotAngle=-45; local lastTickV=tick()
        Library:Connection(RunService.RenderStepped, function(dt)
            if not previewVisible() then
                lastTickV = tick()
                return
            end
            if vpChar and vpHRP and vpChar.Parent then
                vpRotation = (vpRotation + dt * 30) % 360
                pcall(function()
                    vpChar:SetPrimaryPartCFrame(CFrame.new(0, 0, 0) * CFrame.Angles(0, math.rad(vpRotation), 0))
                end)
            end
            do
                local ovW=overlay.AbsoluteSize.X; local ovH=overlay.AbsoluteSize.Y
                if ovW>0 and ovH>0 then
                    boxW=math.floor(ovW*0.42); boxH=math.floor(ovH*0.82)
                    boxX=math.floor((ovW-boxW)*0.5); boxY=math.floor((ovH-boxH)*0.5)
                end
            end
            local cx=boxX+boxW/2
            local chamsOn=ESP.Drawing.Chams.Enabled
            if vpHighlight then
                vpHighlight.Enabled=chamsOn
                if chamsOn then
                    vpHighlight.FillColor=ESP.Drawing.Chams.FillRGB or rgb(255,0,242); vpHighlight.OutlineColor=ESP.Drawing.Chams.OutlineRGB or rgb(255,0,242)
                    vpHighlight.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
                    local fillT=ESP.Drawing.Chams.Fill_Transparency or 100; local outlineT=ESP.Drawing.Chams.Outline_Transparency or 100
                    if ESP.Drawing.Chams.Thermal then
                        local breathe=math.atan(math.sin(tick()*2))*2/math.pi
                        vpHighlight.FillTransparency=fillT*breathe*0.01; vpHighlight.OutlineTransparency=outlineT*breathe*0.01
                    else vpHighlight.FillTransparency=fillT*0.01; vpHighlight.OutlineTransparency=outlineT*0.01 end
                end
            end
            local snapOn=cfgB(false,"ShowSnapline"); snapLine.Visible=snapOn
            if snapOn then local ov=overlay.AbsoluteSize; snapLine.Position=dim2(0,cx,0,boxY+boxH); snapLine.Size=dim2(0,1,0,ov.Y-(boxY+boxH)); snapLine.BackgroundColor3=rgb(255,0,242) end
            fullBox.Visible=true; fullBox.Position=dim2(0,boxX,0,boxY); fullBox.Size=dim2(0,boxW,0,boxH)
            local fullOn=cfgB(true,"Drawing","Boxes","Full","Enabled"); fullBoxStroke.Enabled=fullOn
            if fullOn then fullBoxStroke.Color=cfg("Drawing","Boxes","Full","RGB") or rgb(255,255,255) end
            local gradOutlineOn=cfgB(false,"Drawing","Boxes","Gradient"); boxGradOutline.Enabled=fullOn and gradOutlineOn
            if gradOutlineOn then boxGradOutline.Color=ColorSequence.new{ColorSequenceKeypoint.new(0,cfg("Drawing","Boxes","GradientRGB1") or rgb(119,120,255));ColorSequenceKeypoint.new(1,cfg("Drawing","Boxes","GradientRGB2") or rgb(0,0,0))} end
            local fillOn=cfgB(false,"Drawing","Boxes","Filled","Enabled"); local fillAlpha=cfg("Drawing","Boxes","Filled","Transparency") or 0.75; local gradFillOn=cfgB(true,"Drawing","Boxes","GradientFill")
            if fillOn then
                if gradFillOn then
                    fullBox.BackgroundColor3=rgb(255,255,255); fullBox.BackgroundTransparency=fillAlpha; boxGradFill.Enabled=true
                    boxGradFill.Color=ColorSequence.new{ColorSequenceKeypoint.new(0,cfg("Drawing","Boxes","GradientFillRGB1") or rgb(242,0,255));ColorSequenceKeypoint.new(1,cfg("Drawing","Boxes","GradientFillRGB2") or rgb(0,0,0))}
                else fullBox.BackgroundColor3=cfg("Drawing","Boxes","Filled","RGB") or rgb(242,0,255); fullBox.BackgroundTransparency=fillAlpha; boxGradFill.Enabled=false end
            else fullBox.BackgroundTransparency=1; boxGradFill.Enabled=false end
            local animate=cfgB(true,"Drawing","Boxes","Animate")
            if animate then local rotSpeed=cfg("Drawing","Boxes","RotationSpeed") or 300; rotAngle=rotAngle+(tick()-lastTickV)*rotSpeed*math.cos(math.pi/4*tick()-math.pi/2); boxGradFill.Rotation=rotAngle; boxGradOutline.Rotation=rotAngle
            else boxGradFill.Rotation=-45; boxGradOutline.Rotation=-45 end
            lastTickV=tick()
            local cornerOn=cfgB(true,"Drawing","Boxes","Corner","Enabled"); local cornerColor=cfg("Drawing","Boxes","Corner","RGB") or rgb(255,255,255)
            local cLX=math.max(3,math.floor(boxW*0.25)); local cLY=math.max(3,math.floor(boxH*0.20)); local T=THICK
            local cDefs={{boxX,boxY,cLX,T},{boxX,boxY,T,cLY},{boxX+boxW-cLX,boxY,cLX,T},{boxX+boxW-T,boxY,T,cLY},{boxX,boxY+boxH-T,cLX,T},{boxX,boxY+boxH-cLY,T,cLY},{boxX+boxW-cLX,boxY+boxH-T,cLX,T},{boxX+boxW-T,boxY+boxH-cLY,T,cLY}}
            for i,c in cDefs do corners[i].Visible=cornerOn; corners[i].BackgroundColor3=cornerColor; corners[i].Position=dim2(0,c[1],0,c[2]); corners[i].Size=dim2(0,c[3],0,c[4]) end
            local hbOn=cfgB(true,"Drawing","Healthbar","Enabled"); local hbW=2; local hbX=boxX-hbW-4
            hbBg.Visible=hbOn; hbFill.Visible=hbOn; hbText.Visible=false
            if hbOn then
                local pulse=(math.sin(tick()*0.8)*0.5+0.5)*0.4+0.6
                hbBg.Position=dim2(0,hbX-1,0,boxY-1); hbBg.Size=dim2(0,hbW+2,0,boxH+2)
                hbFill.AnchorPoint=vec2(0,0); hbFill.Position=dim2(0,0,0,boxH*(1-pulse)); hbFill.Size=dim2(1,0,0,boxH*pulse)
                local hbGradOn=cfgB(true,"Drawing","Healthbar","Gradient"); hbGrad.Enabled=hbGradOn
                if hbGradOn then hbFill.BackgroundColor3=rgb(255,255,255); hbGrad.Color=ColorSequence.new{ColorSequenceKeypoint.new(0,cfg("Drawing","Healthbar","GradientRGB3") or rgb(255,0,242));ColorSequenceKeypoint.new(0.5,cfg("Drawing","Healthbar","GradientRGB2") or rgb(131,1,125));ColorSequenceKeypoint.new(1,cfg("Drawing","Healthbar","GradientRGB1") or rgb(200,0,0))}
                else hbFill.BackgroundColor3=rgb(0,200,0) end
                local htOn=cfgB(true,"Drawing","Healthbar","HealthText"); hbText.Visible=htOn
                if htOn then hbText.TextColor3=cfg("Drawing","Healthbar","HealthTextRGB") or rgb(242,0,255); hbText.Text=tostring(math.floor(pulse*100)).."HP"; hbText.Position=dim2(0,hbX-3,0,boxY+boxH*(1-pulse)) end
            end
            local nameOn=ESP.Drawing.Names.Enabled; local distOn=ESP.Drawing.Distances.Enabled; local pname=lp and lp.Name or "Player"
            local distText=distOn and string.format(" [%d]",67) or ""; nameLabel.Visible=nameOn
            if nameOn then nameLabel.Font=Enum.Font.GothamMedium; nameLabel.TextColor3=ESP.Drawing.Names.RGB or rgb(255,255,255); nameLabel.TextSize=ESP.FontSize or 11; nameLabel.Text=string.format('(<font color="rgb(255,0,0)">E</font>) %s%s',pname,distText); nameLabel.Position=dim2(0,cx,0,boxY-2) end
            local distPos=ESP.Drawing.Distances.Position or "Bottom"; local distBottom=distOn and (distPos=="Bottom"); distLabel.Visible=distBottom
            if distBottom then distLabel.Font=Enum.Font.GothamMedium; distLabel.TextColor3=ESP.Drawing.Distances.RGB or rgb(255,255,255); distLabel.TextSize=ESP.FontSize or 11; distLabel.Text="67 meters"; distLabel.Position=dim2(0,cx,0,boxY+boxH+3) end
            local weapOn=ESP.Drawing.Weapons.Enabled; weapLabel.Visible=weapOn
            if weapOn then weapLabel.Font=Enum.Font.GothamMedium; weapLabel.TextColor3=ESP.Drawing.Weapons.WeaponTextRGB or rgb(119,120,255); weapLabel.TextSize=ESP.FontSize or 11; local yOff=distBottom and (boxY+boxH+16) or (boxY+boxH+3); weapLabel.Position=dim2(0,cx,0,yOff) end
            local flagOn=cfgB(false,"Drawing","Flags","Enabled"); flag1.Visible=flagOn
            if flagOn then flag1.Position=dim2(0,boxX+boxW+4,0,boxY) end
        end)
    end

function Library:Configs(window)
    local Tab = window:Tab({Name="Settings", Icon="cog"}); local Section = Tab:Section({Name="Configs";Side="Left"})
    local configList = _getConfigList()
    _ConfigDropdown = Section:Dropdown({Name="Saved Configs";Flag="config_name_list";Options=#configList>0 and configList or {"(no configs)"};Callback=function(selected) if ConfigFlags["config_name_text"] and selected ~= "(no configs)" then ConfigFlags["config_name_text"](selected) end end})
    Section:Textbox({Name="Config Name";Flag="config_name_text";PlaceHolder=isMobile and "Tap to type name..." or "Enter name...";Default=""})

    -- Mobile JSON paste input
    if isMobile then
        local jsonOutline = Library:Create("Frame", {
            Parent           = Section.Items.Elements;
            Name             = "\0";
            Size             = dim2(1, 0, 0, 36);
            BackgroundColor3 = rgb(25, 27, 27);
            BorderSizePixel  = 0;
        })
        local jsonInline = Library:Create("Frame", {
            Parent           = jsonOutline;
            Position         = dim2(0, 1, 0, 1);
            Size             = dim2(1, -2, 1, -2);
            BackgroundColor3 = rgb(12, 14, 14);
            BorderSizePixel  = 0;
            Name             = "\0";
        })
        local jsonBox = Library:Create("TextBox", {
            Parent               = jsonInline;
            Position             = dim2(0, 6, 0, 0);
            Size                 = dim2(1, -12, 1, 0);
            BackgroundTransparency = 1;
            Font                 = Enum.Font.Code;
            TextSize             = 12;
            TextColor3           = rgb(221, 223, 222);
            PlaceholderText      = "Paste config JSON here...";
            PlaceholderColor3    = rgb(89, 91, 91);
            Text                 = "";
            ClearTextOnFocus     = false;
            TextXAlignment       = Enum.TextXAlignment.Left;
            BorderSizePixel      = 0;
            Name                 = "\0";
        })

        Section:Button({Name="Load from JSON Input";Callback=function()
            local raw = jsonBox.Text:match("^%s*(.-)%s*$")
            if raw == "" then Library.Notifications:Create({Name="Paste a config JSON first."}); return end
            local ok, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
            if not ok or type(decoded) ~= "table" then Library.Notifications:Create({Name="Invalid JSON."}); return end
            local stripped = _stripKeybinds(decoded)
            local ok2, reencoded = pcall(function() return HttpService:JSONEncode(stripped) end)
            if not ok2 then return end
            local success = Library:LoadConfig(reencoded)
            if success then Library.Notifications:Create({Name="✓  Config loaded!"}) end
        end})
    end

    Section:Button({Name="Save Config";Callback=function()
        local name=Flags["config_name_text"]; if not name or name:match("^%s*$") then Library.Notifications:Create({Name="Enter a config name first."}); return end
        local json=Library:GetConfig(); if not json then Library.Notifications:Create({Name="Save failed: could not serialise config."}); return end
        local path=Library.Directory.."/configs/"..name..".cfg"; local ok,err=pcall(writefile,path,json)
        if ok then Library:UpdateConfigList(); Library.Notifications:Create({Name="Saved: "..name..".cfg"}) else Library.Notifications:Create({Name="Save failed: "..tostring(err)}) end
    end})
    Section:Button({Name="Load Config";Callback=function()
        local name=Flags["config_name_text"]; if not name or name:match("^%s*$") then Library.Notifications:Create({Name="Enter or select a config name first."}); return end
        local path=Library.Directory.."/configs/"..name..".cfg"; local ok,data=pcall(readfile,path)
        if not ok or not data then Library.Notifications:Create({Name="Load failed: file not found."}); return end
        local success=Library:LoadConfig(data); if success then Library.Notifications:Create({Name="Loaded: "..name..".cfg"}) end
    end})
    Section:Button({Name="Delete Config";Callback=function()
        local name=Flags["config_name_text"]; if not name or name:match("^%s*$") then Library.Notifications:Create({Name="Enter a config name first."}); return end
        local path=Library.Directory.."/configs/"..name..".cfg"; local ok,err=pcall(delfile,path)
        if ok then Library:UpdateConfigList(); Library.Notifications:Create({Name="Deleted: "..name..".cfg"}) else Library.Notifications:Create({Name="Delete failed: "..tostring(err)}) end
    end})
    local ThemeSection=Tab:Section({Name="Theme";Side="Right"})
    local themeEntries={{"Accent Color","accent"},{"Window Outline","window_outline"},{"Inline Elements","inline"},{"Main Background","background"},{"Visible Backgrounds","visible_backgrounds"},{"Text Color","text_color"},{"Glow Effect","glow"},{"Deselected Elements","deselected"}}
    for _,entry in themeEntries do
        local label,key=entry[1],entry[2]
        ThemeSection:Label({Name=label}):Colorpicker({Flag="theme_"..key;Color=themes.preset[key];Callback=function(color) Library:RefreshTheme(key,color) end})
    end
    window.Tweening=true
    local MiscSection = Tab:Section({Name="Misc";Side="Left"})
    MiscSection:Toggle({
        Name="Watermark";
        Flag="toggle_watermark";
        Default=true;
        Callback=function(bool)
            Library:SetWatermarkVisible(bool)
        end
    })
    if not isMobile then
        MiscSection:Toggle({
            Name="Keybind List";
            Flag="toggle_keybindlist";
            Default=true;
            Callback=function(bool)
                Library:SetKeybindListVisible(bool)
            end
        })
    end
    if not isMobile then
        ThemeSection:Label({Name="Menu Bind"}):Keybind({Name="Menu Bind";Flag="menu_bind";Key=Enum.KeyCode.RightControl;Mode="Toggle";Default=true;Callback=function(bool) if window.Tweening then return end; window.ToggleMenu(bool); getgenv().menuOpen = bool end})
    end
    task.delay(2, function() window.Tweening=false end)
end

    function Notifications:RefreshNotifications() 
        local offset = 50
        for i, v in Notifications.Notifs do
            local Position = vec2(20, offset)
            Library:Tween(v, {Position=dim_offset(Position.X,Position.Y)}, TweenInfo.new(1,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out))
            offset += (v.AbsoluteSize.Y + 10)
        end
        return offset
    end
    
    function Notifications:FadeNotifs(path, is_fading)
        local fading = is_fading and 1 or 0 
        Library:Tween(path, {BackgroundTransparency=fading}, TweenInfo.new(1,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out))
        for _, instance in path:GetDescendants() do 
            if not instance:IsA("GuiObject") then 
                if instance:IsA("UIStroke") then Library:Tween(instance, {Transparency=fading}, TweenInfo.new(1,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out)) end
                continue
            end 
            if instance:IsA("TextLabel") then Library:Tween(instance, {TextTransparency=fading}, TweenInfo.new(1,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out))
            elseif instance:IsA("Frame") then Library:Tween(instance, {BackgroundTransparency=instance.Transparency and 0.6 and is_fading and 1 or 0.6}, TweenInfo.new(1,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out)) end
        end
    end 
    
    function Notifications:Create(properties)
        local Cfg = {Name=properties.Name or "This is a title!";Lifetime=properties.LifeTime or 3;Items={};outline;}
        local Items = Cfg.Items; do 
            Items.Outline = Library:Create("Frame", {Parent=Library.Items;Name="\0";Position=dim2(0,100,0,10);BorderColor3=rgb(0,0,0);BorderSizePixel=0;AutomaticSize=Enum.AutomaticSize.XY;BackgroundColor3=themes.preset.inline}); Library:Themify(Items.Outline,"inline","BackgroundColor3")
            Items.Inline = Library:Create("Frame", {Parent=Items.Outline;Name="\0";Position=dim2(0,1,0,1);BorderColor3=rgb(0,0,0);Size=dim2(1,-2,1,-2);BorderSizePixel=0;BackgroundColor3=themes.preset.visible_backgrounds}); Library:Themify(Items.Inline,"visible_backgrounds","BackgroundColor3")
            Library:Create("UICorner", {Parent=Items.Inline})
            Items.Name = Library:Create("TextLabel", {Font=Enum.Font.Code;TextColor3=themes.preset.text_color;BorderColor3=rgb(0,0,0);Text=Cfg.Name;Parent=Items.Inline;Name="\0";AutomaticSize=Enum.AutomaticSize.XY;BackgroundTransparency=1;TextXAlignment=Enum.TextXAlignment.Left;BorderSizePixel=0;ZIndex=2;TextSize=14;BackgroundColor3=rgb(255,255,255)}); Library:Themify(Items.Name,"text_color","BackgroundColor3")
            Library:Create("UIPadding", {PaddingTop=dim(0,5);PaddingBottom=dim(0,5);Parent=Items.Name;PaddingRight=dim(0,5);PaddingLeft=dim(0,5)})
            Library:Create("UICorner", {Parent=Items.Outline})
        end 
        local index = #Notifications.Notifs + 1; Notifications.Notifs[index] = Items.Outline
        local offset = Notifications:RefreshNotifications()
        Items.Outline.Position = dim_offset(20, offset)
        Library:Tween(Items.Outline, {AnchorPoint=vec2(0,0)}, TweenInfo.new(1,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out))
        task.spawn(function()
            task.wait(Cfg.Lifetime); Notifications.Notifs[index] = nil; Notifications:FadeNotifs(Items.Outline, true)
            Library:Tween(Items.Outline, {AnchorPoint=vec2(1,0)}, TweenInfo.new(1,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out))
            task.wait(1); Items.Outline:Destroy() 
        end)
    end
environment.Loaded = true
return Library