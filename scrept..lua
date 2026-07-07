-- Services
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

-- ==============================================
-- Access & Unlock Settings
-- ==============================================
local AllowedUsers = {
    ["peasairk8"] = true
}
local UnlockKey = "1101"
local Unlocked = false
local InputBuffer = ""

-- Block unauthorized users
local LocalPlayer = Players.LocalPlayer
if not AllowedUsers[LocalPlayer.Name] then
    local DeniedGui = Instance.new("ScreenGui")
    DeniedGui.Name = "AccessDenied"
    DeniedGui.Parent = game.CoreGui
    DeniedGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    
    local Frame = Instance.new("Frame")
    Frame.Parent = DeniedGui
    Frame.BackgroundColor3 = Color3.fromRGB(20, 5, 5)
    Frame.BorderColor3 = Color3.fromRGB(180, 30, 30)
    Frame.Position = UDim2.new(0.5, -180, 0.5, -60)
    Frame.Size = UDim2.new(0, 360, 0, 120)
    
    local Text = Instance.new("TextLabel")
    Text.Parent = Frame
    Text.BackgroundTransparency = 1
    Text.Size = UDim2.new(1, 0, 1, 0)
    Text.Font = Enum.Font.GothamBold
    Text.Text = "Access Denied\nYou are not authorized"
    Text.TextColor3 = Color3.fromRGB(255, 80, 80)
    Text.TextSize = 16
    Text.TextWrapped = true
    
    task.wait(3.5)
    DeniedGui:Destroy()
    return
end

-- Core Variables
local playerName = LocalPlayer.Name
local container = Workspace:FindFirstChild(playerName) or Workspace:WaitForChild(playerName, 20)

-- Skybox Presets
local SkyPresets = {
    Orange = {
        SkyboxBk = "rbxassetid://75806894209584", SkyboxDn = "rbxassetid://88955070832523",
        SkyboxFt = "rbxassetid://137588397191887", SkyboxLf = "rbxassetid://124955584991258",
        SkyboxRt = "rbxassetid://140343245463200", SkyboxUp = "rbxassetid://134383800716949"
    },
    Aurora = {
        SkyboxBk = "rbxassetid://128600713462148", SkyboxDn = "rbxassetid://129205524771926",
        SkyboxFt = "rbxassetid://91295549823939", SkyboxLf = "rbxassetid://78049621027692",
        SkyboxRt = "rbxassetid://97339481871314", SkyboxUp = "rbxassetid://85412515491070"
    },
    Purple = {
        SkyboxBk = "rbxassetid://16553658937", SkyboxDn = "rbxassetid://16553660713",
        SkyboxFt = "rbxassetid://16553662144", SkyboxLf = "rbxassetid://16553664042",
        SkyboxRt = "rbxassetid://16553665766", SkyboxUp = "rbxassetid://16553667750"
    },
    Universe = {
        SkyboxBk = "rbxassetid://159454299", SkyboxDn = "rbxassetid://159454296",
        SkyboxFt = "rbxassetid://159454293", SkyboxLf = "rbxassetid://159454286",
        SkyboxRt = "rbxassetid://159454300", SkyboxUp = "rbxassetid://159454288"
    },
    Moonlight = {
        SkyboxBk = "rbxassetid://116261899350523", SkyboxDn = "rbxassetid://92257816837512",
        SkyboxFt = "rbxassetid://108326981730305", SkyboxLf = "rbxassetid://131834280163741",
        SkyboxRt = "rbxassetid://99525277797873", SkyboxUp = "rbxassetid://125425274451894"
    }
}

local SkyEnabled = true
local ShadowsDisabled = false
local ShadowConnection = nil
local ActiveSniperMode = nil
local WeaponConnection = nil
local DiscordLink = "https://discord.gg/2STNU8PZH"

-- Weapon Settings
local DefaultWeaponSettings = {
    ["Sniper"] = { AimDelay = 0.25, Recoil = 2.0, Instability = 1.5, Scope = true },
    ["G36"] = { AimDelay = 0.15 },
    ["GR7"] = { AimDelay = 0.20, Recoil = 2.5, Instability = 1.8, Scope = true }
}
local SniperModes = {
    OG = {
        ["Sniper"] = { AimDelay = 0, Recoil = 0.5, Instability = 1, Scope = false },
        ["G36"] = { AimDelay = 0 },
        ["GR7"] = { AimDelay = 0, Recoil = 1.2, Instability = 2.1, Scope = true }
    },
    Speed = {
        ["Sniper"] = { AimDelay = 0.1, Recoil = 4.5, Instability = 2.7, Scope = true },
        ["G36"] = { AimDelay = 0.1 },
        ["GR7"] = { AimDelay = 0.35, Recoil = 5.2, Instability = 2.1, Scope = true }
    }
}

-- Helper Functions
local function applyCustomSky(presetName)
    if not SkyEnabled then return end
    for _, v in pairs(Lighting:GetChildren()) do
        if v:IsA("Sky") or v:IsA("Atmosphere") then v:Destroy() end
    end
    local s = SkyPresets[presetName]
    local Sky = Instance.new("Sky")
    Sky.Name = "CustomSky"
    for k, v in pairs(s) do Sky[k] = v end
    Sky.Parent = Lighting
    local Atm = Instance.new("Atmosphere")
    Atm.Density = 0.05
    Atm.Parent = Lighting
end

local function resetDefaultSky()
    for _, v in pairs(Lighting:GetChildren()) do
        if v:IsA("Sky") or v:IsA("Atmosphere") then v:Destroy() end
    end
    Lighting.Brightness = 2
    Lighting.OutdoorAmbient = Color3.fromRGB(128,128,128)
end

local function applyWeaponSettings(settings)
    if not container then return end
    local function applyToInst(inst)
        if inst:IsA("BasePart") or inst:IsA("Model") then
            local set = settings[inst.Name]
            if set then for k, v in pairs(set) do inst:SetAttribute(k, v) end end
        end
    end
    for _, v in pairs(container:GetChildren()) do applyToInst(v) end
    if WeaponConnection then WeaponConnection:Disconnect() end
    WeaponConnection = container.ChildAdded:Connect(function(i) task.wait() applyToInst(i) end)
end

local function showNotification(text)
    NotificationText.Text = text
    NotificationFrame.Visible = true
    NotificationFrame.BackgroundTransparency = 1
    TweenService:Create(NotificationFrame, TweenInfo.new(0.3), {BackgroundTransparency = 0.1}):Play()
    task.wait(2.5)
    TweenService:Create(NotificationFrame, TweenInfo.new(0.3), {BackgroundTransparency = 1}):Play()
    task.wait(0.3)
    NotificationFrame.Visible = false
end

-- ==============================
-- Menu UI
-- ==============================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "GR7Menu"
ScreenGui.Parent = game.CoreGui
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.ResetOnSpawn = false

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Parent = ScreenGui
MainFrame.BackgroundColor3 = Color3.fromRGB(12, 18, 30)
MainFrame.BorderColor3 = Color3.fromRGB(40, 70, 120)
MainFrame.Position = UDim2.new(0.02, 0, 0.02, 0)
MainFrame.Size = UDim2.new(0, 450, 0, 620)
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Visible = false

local Sidebar = Instance.new("Frame")
Sidebar.Parent = MainFrame
Sidebar.BackgroundColor3 = Color3.fromRGB(18, 28, 48)
Sidebar.Size = UDim2.new(0, 130, 1, 0)

local MenuTitle = Instance.new("TextLabel")
MenuTitle.Parent = Sidebar
MenuTitle.BackgroundTransparency = 1
MenuTitle.Position = UDim2.new(0, 10, 0, 15)
MenuTitle.Size = UDim2.new(1, -20, 0, 30)
MenuTitle.Font = Enum.Font.GothamBold
MenuTitle.Text = "By GR7"
MenuTitle.TextColor3 = Color3.fromRGB(200,220,255)
MenuTitle.TextSize = 15

local EnvBtn = Instance.new("TextButton")
EnvBtn.Parent = Sidebar
EnvBtn.BackgroundColor3 = Color3.fromRGB(30,50,90)
EnvBtn.Position = UDim2.new(0,10,0,55)
EnvBtn.Size = UDim2.new(1,-20,0,35)
EnvBtn.Font = Enum.Font.GothamSemibold
EnvBtn.Text = "Environment"
EnvBtn.TextColor3 = Color3.fromRGB(180,210,255)
EnvBtn.TextSize = 13

local CombatBtn = Instance.new("TextButton")
CombatBtn.Parent = Sidebar
CombatBtn.BackgroundColor3 = Color3.fromRGB(20,35,60)
CombatBtn.Position = UDim2.new(0,10,0,95)
CombatBtn.Size = UDim2.new(1,-20,0,35)
CombatBtn.Font = Enum.Font.GothamSemibold
CombatBtn.Text = "Combat"
CombatBtn.TextColor3 = Color3.fromRGB(150,170,200)
CombatBtn.TextSize = 13

local DiscordBtn = Instance.new("TextButton")
DiscordBtn.Parent = Sidebar
DiscordBtn.BackgroundColor3 = Color3.fromRGB(20,35,60)
DiscordBtn.Position = UDim2.new(0,10,0,135)
DiscordBtn.Size = UDim2.new(1,-20,0,35)
DiscordBtn.Font = Enum.Font.GothamSemibold
DiscordBtn.Text = "Discord"
DiscordBtn.TextColor3 = Color3.fromRGB(150,170,200)
DiscordBtn.TextSize = 13

local Content = Instance.new("Frame")
Content.Parent = MainFrame
Content.BackgroundTransparency = 1
Content.Position = UDim2.new(0,140,0,10)
Content.Size = UDim2.new(1,-150,1,-20)

-- Pages
local EnvPage = Instance.new("Frame")
EnvPage.Parent = Content
EnvPage.BackgroundTransparency = 1
EnvPage.Size = UDim2.new(1,0,1,0)

local function makeButton(parent, text, pos, color)
    local btn = Instance.new("TextButton")
    btn.Parent = parent
    btn.BackgroundColor3 = color
    btn.Position = pos
    btn.Size = UDim2.new(1,-10,0,35)
    btn.Font = Enum.Font.GothamSemibold
    btn.Text = text
    btn.TextColor3 = Color3.new(1,1,1)
    btn.TextSize = 14
    return btn
end

local SkyToggleLabel = Instance.new("TextLabel")
SkyToggleLabel.Parent = EnvPage
SkyToggleLabel.BackgroundTransparency = 1
SkyToggleLabel.Position = UDim2.new(0,5,0,40)
SkyToggleLabel.Size = UDim2.new(1,-10,0,20)
SkyToggleLabel.Font = Enum.Font.GothamSemibold
SkyToggleLabel.Text = "Custom Skybox:"
SkyToggleLabel.TextColor3 = Color3.fromRGB(170,180,210)
SkyToggleLabel.TextSize = 13

local SkyOn = Instance.new("TextButton")
SkyOn.Parent = EnvPage
SkyOn.BackgroundColor3 = Color3.fromRGB(30,90,50)
SkyOn.Position = UDim2.new(0,5,0,65)
SkyOn.Size = UDim2.new(0,100,0,30)
SkyOn.Font = Enum.Font.GothamBold
SkyOn.Text = "Enabled"
SkyOn.TextColor3 = Color3.new(1,1,1)
SkyOn.TextSize = 13

local SkyOff = Instance.new("TextButton")
SkyOff.Parent = EnvPage
SkyOff.BackgroundColor3 = Color3.fromRGB(90,30,30)
SkyOff.Position = UDim2.new(0,115,0,65)
SkyOff.Size = UDim2.new(0,100,0,30)
SkyOff.Font = Enum.Font.GothamBold
SkyOff.Text = "Disabled"
SkyOff.TextColor3 = Color3.new(1,1,1)
SkyOff.TextSize = 13

local OrangeBtn = makeButton(EnvPage, "Orange Sky", UDim2.new(0,5,0,105), Color3.fromRGB(120,70,30))
local AuroraBtn = makeButton(EnvPage, "Aurora Sky", UDim2.new(0,5,0,145), Color3.fromRGB(30,80,70))
local PurpleBtn = makeButton(EnvPage, "Purple Sky", UDim2.new(0,5,0,185), Color3.fromRGB(70,40,100))
local UniverseBtn = makeButton(EnvPage, "Universe Sky", UDim2.new(0,5,0,225), Color3.fromRGB(30,60,110))
local MoonlightBtn = makeButton(EnvPage, "Moonlight Sky", UDim2.new(0,5,0,265), Color3.fromRGB(40,50,90))
local ShadowBtn = makeButton(EnvPage, "Hide Shadows & Grass", UDim2.new(0,5,0,305), Color3.fromRGB(35,70,120))

local CombatPage = Instance.new("Frame")
CombatPage.Parent = Content
CombatPage.BackgroundTransparency = 1
CombatPage.Visible = false
CombatPage.Size = UDim2.new(1,0,1,0)

local OGBtn = makeButton(CombatPage, "OG Sniper Mode", UDim2.new(0,5,0,40), Color3.fromRGB(50,180,120))
local SpeedBtn = makeButton(CombatPage, "Sniper Speed Mode", UDim2.new(0,5,0,85), Color3.fromRGB(45,140,200))
local ResetBtn = makeButton(CombatPage, "Reset Weapons", UDim2.new(0,5,0,130), Color3.fromRGB(180,140,40))

local DiscordPage = Instance.new("Frame")
DiscordPage.Parent = Content
DiscordPage.BackgroundTransparency = 1
DiscordPage.Visible = false
DiscordPage.Size = UDim2.new(1,0,1,0)

local DiscordTitle = Instance.new("TextLabel")
DiscordTitle.Parent = DiscordPage
DiscordTitle.BackgroundTransparency = 1
DiscordTitle.Position = UDim2.new(0,5,0,5)
DiscordTitle.Size = UDim2.new(1,-10,0,35)
DiscordTitle.Font = Enum.Font.GothamBold
DiscordTitle.Text = "Discord Link"
DiscordTitle.TextColor3 = Color3.fromRGB(200,220,255)
DiscordTitle.TextSize = 16

local DiscordLinkLabel = Instance.new("TextLabel")
DiscordLinkLabel.Parent = DiscordPage
DiscordLinkLabel.BackgroundColor3 = Color3.fromRGB(20,35,60)
DiscordLinkLabel.BorderColor3 = Color3.fromRGB(50,80,130)
DiscordLinkLabel.Position = UDim2.new(0,5,0,55)
DiscordLinkLabel.Size = UDim2.new(1,-10,0,45)
DiscordLinkLabel.Font = Enum.Font.Gotham
DiscordLinkLabel.Text = DiscordLink
DiscordLinkLabel.TextColor3 = Color3.fromRGB(180,210,255)
DiscordLinkLabel.TextSize = 13
DiscordLinkLabel.TextWrapped = true

local HideBtn = Instance.new("TextButton")
HideBtn.Parent = MainFrame
HideBtn.BackgroundColor3 = Color3.fromRGB(80,60,30)
HideBtn.Position = UDim2.new(0,10,1,-70)
HideBtn.Size = UDim2.new(0,110,0,25)
HideBtn.Font = Enum.Font.GothamSemibold
HideBtn.Text = "Hide Menu"
HideBtn.TextColor3 = Color3.new(1,1,1)
HideBtn.TextSize = 12

local ExitBtn = Instance.new("TextButton")
ExitBtn.Parent = MainFrame
ExitBtn.BackgroundColor3 = Color3.fromRGB(90,30,30)
ExitBtn.Position = UDim2.new(0,10,1,-40)
ExitBtn.Size = UDim2.new(0,110,0,25)
ExitBtn.Font = Enum.Font.GothamSemibold
ExitBtn.Text = "Exit"
ExitBtn.TextColor3 = Color3.new(1,1,1)
ExitBtn.TextSize = 12

local Status = Instance.new("TextLabel")
Status.Parent = MainFrame
Status.BackgroundTransparency = 1
Status.Position = UDim2.new(0,145,1,-30)
Status.Size = UDim2.new(1,-155,0,20)
Status.Font = Enum.Font.Gotham
Status.Text = "Ready"
Status.TextColor3 = Color3.fromRGB(150,170,200)
Status.TextSize = 11

local NotificationFrame = Instance.new("Frame")
NotificationFrame.Parent = ScreenGui
NotificationFrame.BackgroundColor3 = Color3.fromRGB(15,25,45)
NotificationFrame.BorderColor3 = Color3.fromRGB(50,80,130)
NotificationFrame.Position = UDim2.new(0.5,-160,0.5,-30)
NotificationFrame.Size = UDim2.new(0,320,0,60)
NotificationFrame.Visible = false
NotificationFrame.BackgroundTransparency = 0.1
NotificationFrame.BorderSizePixel = 2

local NotificationText = Instance.new("TextLabel")
NotificationText.Parent = NotificationFrame
NotificationText.BackgroundTransparency = 1
NotificationText.Size = UDim2.new(1,0,1,0)
NotificationText.Font = Enum.Font.GothamBold
NotificationText.TextColor3 = Color3.fromRGB(220,240,255)
NotificationText.TextSize = 15
NotificationText.TextWrapped = true

-- ==============================
-- Logic & Connections
-- ==============================
local function switchPage(name)
    EnvPage.Visible = name == "Env"
    CombatPage.Visible = name == "Combat"
    DiscordPage.Visible = name == "Discord"
    EnvBtn.BackgroundColor3 = name == "Env" and Color3.fromRGB(30,50,90) or Color3.fromRGB(20,35,60)
    CombatBtn.BackgroundColor3 = name == "Combat" and Color3.fromRGB(30,50,90) or Color3.fromRGB(20,35,60)
    DiscordBtn.BackgroundColor3 = name == "Discord" and Color3.fromRGB(30,50,90) or Color3.fromRGB(20,35,60)
    if name == "Discord" then setclipboard(DiscordLink) showNotification("Link copied") end
end

EnvBtn.MouseButton1Click:Connect(function() switchPage("Env") end)
CombatBtn.MouseButton1Click:Connect(function() switchPage("Combat") end)
DiscordBtn.MouseButton1Click:Connect(function() switchPage("Discord") end)

SkyOn.MouseButton1Click:Connect(function()
    SkyEnabled = true
    SkyOn.BackgroundColor3 = Color3.fromRGB(30,90,50)
    SkyOff.BackgroundColor3 = Color3.fromRGB(90,30,30)
    showNotification("Skybox enabled")
end)

SkyOff.MouseButton1Click:Connect(function()
    SkyEnabled = false
    SkyOff.BackgroundColor3 = Color3.fromRGB(70,20,20)
    SkyOn.BackgroundColor3 = Color3.fromRGB(30,90,50)
    resetDefaultSky()
    showNotification("Skybox disabled")
end)

OrangeBtn.MouseButton1Click:Connect(function() if SkyEnabled then applyCustomSky("Orange") showNotification("Orange sky applied") end end)
AuroraBtn.MouseButton1Click:Connect(function() if SkyEnabled then applyCustomSky("Aurora") showNotification("Aurora sky applied") end end)
PurpleBtn.MouseButton1Click:Connect(function() if SkyEnabled then applyCustomSky("Purple") showNotification("Purple sky applied") end end)
UniverseBtn.MouseButton1Click:Connect(function() if SkyEnabled then applyCustomSky("Universe") showNotification("Universe sky applied") end end)
MoonlightBtn.MouseButton1Click:Connect(function() if SkyEnabled then applyCustomSky("Moonlight") showNotification("Moonlight sky applied") end end)

ShadowBtn.MouseButton1Click:Connect(function()
    local Terrain = Workspace:FindFirstChildOfClass("Terrain")
    if not ShadowsDisabled then
        ShadowsDisabled = true
        ShadowBtn.Text = "Show Shadows & Grass"
        Lighting.GlobalShadows = false
        ShadowConnection = RunService.RenderStepped:Connect(function()
            Lighting.Brightness = 6
            Lighting.OutdoorAmbient = Color3.new(0.2,0.2,0.2)
            if Terrain then Terrain.Decoration = false end
        end)
        showNotification("Shadows disabled")
    else
        ShadowsDisabled = false
        ShadowBtn.Text = "Hide Shadows & Grass"
        if ShadowConnection then ShadowConnection:Disconnect() end
        Lighting.GlobalShadows = true
        Lighting.Brightness = 2
        Lighting.OutdoorAmbient = Color3.new(0.5,0.5,0.5)
        if Terrain then Terrain.Decoration = true end
        showNotification("Shadows enabled")
    end
end)

local function updateSniperBtns()
    OGBtn.BackgroundColor3 = ActiveSniperMode == "OG" and Color3.fromRGB(30,150,60) or Color3.fromRGB(50,180,120)
    SpeedBtn.BackgroundColor3 = ActiveSniperMode == "Speed" and Color3.fromRGB(30,150,60) or Color3.fromRGB(45,140,200)
    OGBtn.Text = ActiveSniperMode == "OG" and "Enabled - OG" or "OG Sniper Mode"
    SpeedBtn.Text = ActiveSniperMode == "Speed" and "Enabled - Speed" or "Sniper Speed Mode"
end

OGBtn.MouseButton1Click:Connect(function()
    ActiveSniperMode = ActiveSniperMode == "OG" and nil or "OG"
    applyWeaponSettings(ActiveSniperMode and SniperModes[ActiveSniperMode] or DefaultWeaponSettings)
    updateSniperBtns()
    showNotification(ActiveSniperMode and "OG Mode Enabled" or "Mode Disabled")
end)

SpeedBtn.MouseButton1Click:Connect(function()
    ActiveSniperMode = ActiveSniperMode == "Speed" and nil or "Speed"
    applyWeaponSettings(ActiveSniperMode and SniperModes[ActiveSniperMode] or DefaultWeaponSettings)
    updateSniperBtns()
    showNotification(ActiveSniperMode and "Speed Mode Enabled" or "Mode Disabled")
end)

ResetBtn.MouseButton1Click:Connect(function()
    ActiveSniperMode = nil
    applyWeaponSettings(DefaultWeaponSettings)
    updateSniperBtns()
    showNotification("Weapons reset")
end)

HideBtn.MouseButton1Click:Connect(function()
    MainFrame.Visible = false
    showNotification("Menu hidden - press K")
end)

ExitBtn.MouseButton1Click:Connect(function()
    if ShadowConnection then ShadowConnection:Disconnect() end
    if WeaponConnection then WeaponConnection:Disconnect() end
    ScreenGui:Destroy()
end)

-- Unlock & Toggle System
UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end

    -- Toggle after unlock
    if Unlocked then
        if input.KeyCode == Enum.KeyCode.K then
            MainFrame.Visible = not MainFrame.Visible
            showNotification(MainFrame.Visible and "Menu Shown" or "Menu Hidden")
        end
        return
    end

    -- Collect unlock code
    local numMap = {
        [Enum.KeyCode.Zero] = "0", [Enum.KeyCode.One] = "1", [Enum.KeyCode.Two] = "2",
        [Enum.KeyCode.Three] = "3", [Enum.KeyCode.Four] = "4", [Enum.KeyCode.Five] = "5",
        [Enum.KeyCode.Six] = "6", [Enum.KeyCode.Seven] = "7", [Enum.KeyCode.Eight] = "8",
        [Enum.KeyCode.Nine] = "9"
    }
    if numMap[input.KeyCode] then
        InputBuffer ..= numMap[input.KeyCode]
        if #InputBuffer > #UnlockKey then InputBuffer = InputBuffer:sub(-4) end
        if InputBuffer == UnlockKey then
            Unlocked = true
            MainFrame.Visible = true
            showNotification("Unlocked successfully!")
        end
    end
    if input.KeyCode == Enum.KeyCode.Backspace then InputBuffer = "" end
end)

print("✅ Loaded | Unlock: 1101 | Toggle: K")
