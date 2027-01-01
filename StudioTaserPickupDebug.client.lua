-- LocalScript for StarterPlayer > StarterPlayerScripts.
-- In published places, opt in with the Workspace boolean attribute TaserPickupMarkersEnabled.
local RunService = game:GetService("RunService")
local studio = RunService:IsStudio()
if not studio and workspace:GetAttribute("TaserPickupMarkersEnabled") ~= true then return end

local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local preference = "ShowTaserPickups"
if playerGui:GetAttribute(preference) == nil then
    playerGui:SetAttribute(preference, studio)
end
local TASER_COLOR = Color3.fromRGB(0, 207, 255)
local MAX_DISTANCE = 150
local markers = {}

local function createMarker(model, part)
    local billboard = Instance.new("BillboardGui")
    billboard.Name = "TaserPickupDebugLabel"
    billboard.ResetOnSpawn = false
    billboard.Adornee = part
    billboard.Size = UDim2.fromOffset(110, 24)
    billboard.StudsOffsetWorldSpace = Vector3.new(0, model:GetExtentsSize().Y / 2 + 0.5, 0)
    billboard.MaxDistance = MAX_DISTANCE
    billboard.AlwaysOnTop = false
    billboard.LightInfluence = 0

    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Text = "Taser"
    label.TextColor3 = TASER_COLOR
    label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    label.TextStrokeTransparency = 0.5
    label.Font = Enum.Font.GothamMedium
    label.TextSize = 11
    label.Parent = billboard
    billboard.Parent = playerGui

    local highlight = Instance.new("Highlight")
    highlight.Name = "TaserPickupDebugHighlight"
    highlight.Adornee = model
    highlight.DepthMode = Enum.HighlightDepthMode.Occluded
    highlight.FillColor = TASER_COLOR
    highlight.FillTransparency = 0.65
    highlight.OutlineColor = TASER_COLOR
    highlight.OutlineTransparency = 0
    highlight.Parent = model
    return {billboard = billboard, highlight = highlight}
end

local function removeMarker(model)
    local marker = markers[model]
    marker.billboard:Destroy()
    marker.highlight:Destroy()
    markers[model] = nil
end

local function clearMarkers()
    for model in pairs(markers) do removeMarker(model) end
end
script.Destroying:Connect(clearMarkers)

while script.Parent do
    local camera = workspace.CurrentCamera
    local map = workspace:FindFirstChild("Map")
    local pickups = map and map:FindFirstChild("Pickups")
    local current = {}

    if playerGui:GetAttribute(preference) and pickups and camera then
        for _, model in ipairs(pickups:GetChildren()) do
            if model:IsA("Model") and model.Name == "Taser" then
                local part = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
                if part and (camera.CFrame.Position - part.Position).Magnitude <= MAX_DISTANCE then
                    current[model] = true
                    local marker = markers[model]
                    if not marker or marker.billboard.Adornee ~= part or not marker.billboard.Parent or not marker.highlight.Parent then
                        if marker then removeMarker(model) end
                        markers[model] = createMarker(model, part)
                    end
                end
            end
        end
    end

    for model in pairs(markers) do
        if not current[model] then
            removeMarker(model)
        end
    end

    task.wait(0.25)
end

clearMarkers()
