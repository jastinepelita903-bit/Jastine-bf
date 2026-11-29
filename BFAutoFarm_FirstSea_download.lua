--[[
    TINE HUB - BLOX FRUITS AUTO LEVEL (FIRST SEA 1-700) [SPEED OPTIMIZED + AUTO SEA 2 + REDEEM ALL CODES]
    Single File | Cached FastAttack | Heartbeat BringMob | Fast FSM | Auto Sea 2 Quest | Redeem All Codes | Collapsible UI
]]

if not game:IsLoaded() then
    game.Loaded:Wait()
end

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local VU = game:GetService("VirtualUser")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local LP = Players.LocalPlayer

-- ================= CONFIGURATION =================

local Config = {
    Team = "Pirates",
    WeaponType = "Melee",
    AutoStatsTarget = "Melee", -- Strictly Melee Only

    TweenSpeed = 340,          -- Turunkan ke 300 jika rubberband

    HoverHeight = 16,          -- Sweet spot hitbox Melee + aman
    HoverMin = 5,
    HoverMax = 40,
    HoverStep = 5,

    BringMobRadius = 300,

    FastAttack = true,
    BringMob = true,
    AutoHaki = true,
    AutoStatsMelee = true,
    AutoSea2 = true,           -- Otomatis jalankan Quest Sea 2 saat Level >= 700

    AttackInterval = 0.04,
    HakiInterval = 8.0,
    StatInterval = 1.0,

    QuestSettleDelay = 0.08,
    QuestVerifyWindow = 0.45,
    QuestCompleteDelay = 0.12,

    StartMinimized = false,
    ToggleKey = Enum.KeyCode.RightShift,

    -- Sea 2 Quest Coordinates (Update-dependent: verifikasi jika ada rework map)
    Sea2 = {
        DetectiveCF = CFrame.new(4849.29883, 5.65138149, 719.611877),
        IceDoorCF   = CFrame.new(1347.7124, 37.3751602, -1325.6488),
        IceBossWait = CFrame.new(1347.7124, 52.0, -1325.6488),
        BossName    = "Ice Admiral",
    },

    -- Active Blox Fruits Codes (Updated Nov 2026)
    RedeemCodes = {
        -- 2x EXP Boost Codes
        "EASTEREXP",
        "SUB2GAMERROBOT_EXP1",
        "Sub2Fer999",
        "Enyu_is_Pro",
        "JCWK",
        "Starcodeheo",
        "Magicbus",
        "kittgaming",
        "Sub2CaptainMaui",
        "Sub2OfficialNoobie",
        "TheGreatAce",
        "Sub2NoobMaster123",
        "Sub2Daigrock",
        "Axiore",
        "StrawHatMaine",
        "TantaiGaming",
        "Bluxxy",
        -- Stat Refund Codes
        "KITT_RESET",
        "Sub2UncleKizaru",
        "SUB2GAMERROBOT_RESET1",
        -- Misc / Money / Title Codes
        "fudd10_v2",
        "Fudd10",
        "Chandler",
        "Bignews",
    }
}

-- =================================================

local env = (typeof(getgenv) == "function" and getgenv()) or _G

if env.BFAutoFarmStop then
    pcall(env.BFAutoFarmStop)
end

local Running = true
local Alive = true
local IsUIOpen = not Config.StartMinimized
local IsRedeemingCodes = false

local QuestState = "IDLE"

local LockedStage = nil
local CurrentMob = nil
local BringAnchorPos = nil

local QuestCurrentCount = 0
local QuestRequiredCount = 0
local LocalKillCount = 0
local UIWasConfirmedVisible = false
local CountedDeadMobs = {}

local QuestVerifyDeadline = 0
local QuestCompletionStartedAt = 0
local SpawnPatrolIndex = 1
local LastSpawnPatrolAt = 0

local NextHakiAt = 0
local NextStatAt = 0

local ActiveTween = nil
local StabilizerBV = nil
local NoclipConn = nil
local SimRadiusConn = nil
local DeathMonitorConn = nil
local BringMobConn = nil
local UISInputChangedConn = nil
local UISInputBeganConn = nil
local IdledConn = nil

-- Cache tables
local SpawnNodesCache = {}
local CachedCombatController = nil
local CombatControllerChecked = false

-- ================= TINE HUB GUI (MODERN & COLLAPSIBLE) =================

local Theme = {
    Bg        = Color3.fromRGB(15, 18, 26),
    Card      = Color3.fromRGB(22, 27, 39),
    CardAlt   = Color3.fromRGB(28, 35, 50),
    Accent    = Color3.fromRGB(0, 165, 255),
    AccentDim = Color3.fromRGB(18, 86, 152),
    Green     = Color3.fromRGB(32, 168, 108),
    Red       = Color3.fromRGB(196, 56, 66),
    Purple    = Color3.fromRGB(110, 74, 198),
    MutedBtn  = Color3.fromRGB(64, 72, 92),
    Text      = Color3.fromRGB(238, 242, 250),
    SubText   = Color3.fromRGB(148, 165, 192),
    Border    = Color3.fromRGB(48, 62, 88)
}

local GUI = Instance.new("ScreenGui")
GUI.Name = "TineHub_AutoFarm"
GUI.ResetOnSpawn = false
GUI.DisplayOrder = 999
GUI.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local guiParent
pcall(function()
    guiParent = gethui()
end)

if not guiParent then
    guiParent = LP:WaitForChild("PlayerGui")
end

GUI.Parent = guiParent

-- ---------- Floating Toggle Button ----------

local FloatingBtn = Instance.new("TextButton")
FloatingBtn.Name = "ToggleHubButton"
FloatingBtn.Size = UDim2.new(0, 118, 0, 34)
FloatingBtn.Position = UDim2.new(0, 14, 0, 74)
FloatingBtn.BackgroundColor3 = Theme.Bg
FloatingBtn.BackgroundTransparency = 0.08
FloatingBtn.BorderSizePixel = 0
FloatingBtn.AutoButtonColor = false
FloatingBtn.Text = ""
FloatingBtn.Parent = GUI

Instance.new("UICorner", FloatingBtn).CornerRadius = UDim.new(1, 0)

local FloatStroke = Instance.new("UIStroke", FloatingBtn)
FloatStroke.Color = Theme.Accent
FloatStroke.Thickness = 1.5
FloatStroke.Transparency = 0.15

local FloatDot = Instance.new("Frame")
FloatDot.Size = UDim2.new(0, 9, 0, 9)
FloatDot.Position = UDim2.new(0, 12, 0.5, -4)
FloatDot.BackgroundColor3 = Theme.Green
FloatDot.BorderSizePixel = 0
FloatDot.Parent = FloatingBtn
Instance.new("UICorner", FloatDot).CornerRadius = UDim.new(1, 0)

local FloatText = Instance.new("TextLabel")
FloatText.Size = UDim2.new(1, -30, 1, 0)
FloatText.Position = UDim2.new(0, 26, 0, 0)
FloatText.BackgroundTransparency = 1
FloatText.TextColor3 = Theme.Text
FloatText.Font = Enum.Font.GothamBold
FloatText.TextSize = 11
FloatText.TextXAlignment = Enum.TextXAlignment.Left
FloatText.Text = IsUIOpen and "TINE HUB  ▾" or "TINE HUB  ▸"
FloatText.Parent = FloatingBtn

-- ---------- Main Panel ----------

local Main = Instance.new("Frame")
Main.Name = "MainPanel"
Main.Size = UDim2.new(0, 286, 0, 350)
Main.Position = UDim2.new(0, 14, 0, 116)
Main.BackgroundColor3 = Theme.Bg
Main.BackgroundTransparency = 0.06
Main.BorderSizePixel = 0
Main.Active = true
Main.Visible = IsUIOpen
Main.ClipsDescendants = true
Main.Parent = GUI

Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 12)

local MainStroke = Instance.new("UIStroke", Main)
MainStroke.Color = Theme.Accent
MainStroke.Thickness = 1.5
MainStroke.Transparency = 0.2

local MainScale = Instance.new("UIScale")
MainScale.Scale = IsUIOpen and 1 or 0.92
MainScale.Parent = Main

-- ---------- Header ----------

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 38)
Header.BackgroundColor3 = Theme.AccentDim
Header.BorderSizePixel = 0
Header.Parent = Main

Instance.new("UICorner", Header).CornerRadius = UDim.new(0, 12)

local HeaderGrad = Instance.new("UIGradient", Header)
HeaderGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(22, 115, 195)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(14, 65, 130))
})
HeaderGrad.Rotation = 15

local HeaderBottomMask = Instance.new("Frame")
HeaderBottomMask.Size = UDim2.new(1, 0, 0, 10)
HeaderBottomMask.Position = UDim2.new(0, 0, 1, -10)
HeaderBottomMask.BackgroundColor3 = Color3.fromRGB(18, 90, 162)
HeaderBottomMask.BorderSizePixel = 0
HeaderBottomMask.ZIndex = 0
HeaderBottomMask.Parent = Header

local StatusDot = Instance.new("Frame")
StatusDot.Size = UDim2.new(0, 8, 0, 8)
StatusDot.Position = UDim2.new(0, 12, 0.5, -4)
StatusDot.BackgroundColor3 = Theme.Green
StatusDot.BorderSizePixel = 0
StatusDot.Parent = Header
Instance.new("UICorner", StatusDot).CornerRadius = UDim.new(1, 0)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -64, 1, 0)
Title.Position = UDim2.new(0, 26, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "TINE HUB  |  SEA 1 + SEA 2"
Title.TextColor3 = Color3.new(1, 1, 1)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 12
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Header

local MinimizeBtn = Instance.new("TextButton")
MinimizeBtn.Size = UDim2.new(0, 26, 0, 24)
MinimizeBtn.Position = UDim2.new(1, -34, 0.5, -12)
MinimizeBtn.BackgroundColor3 = Color3.fromRGB(12, 42, 82)
MinimizeBtn.BackgroundTransparency = 0.25
MinimizeBtn.TextColor3 = Color3.new(1, 1, 1)
MinimizeBtn.Font = Enum.Font.GothamBold
MinimizeBtn.TextSize = 15
MinimizeBtn.Text = "—"
MinimizeBtn.Parent = Header
Instance.new("UICorner", MinimizeBtn).CornerRadius = UDim.new(0, 6)

-- ---------- Info Card ----------

local InfoCard = Instance.new("Frame")
InfoCard.Size = UDim2.new(1, -20, 0, 114)
InfoCard.Position = UDim2.new(0, 10, 0, 46)
InfoCard.BackgroundColor3 = Theme.Card
InfoCard.BorderSizePixel = 0
InfoCard.Parent = Main
Instance.new("UICorner", InfoCard).CornerRadius = UDim.new(0, 8)

local InfoStroke = Instance.new("UIStroke", InfoCard)
InfoStroke.Color = Theme.Border
InfoStroke.Thickness = 1

local function CreateInfoLabel(text, y, color)
    local obj = Instance.new("TextLabel")
    obj.Size = UDim2.new(1, -16, 0, 17)
    obj.Position = UDim2.new(0, 8, 0, y)
    obj.BackgroundTransparency = 1
    obj.TextColor3 = color or Theme.Text
    obj.TextXAlignment = Enum.TextXAlignment.Left
    obj.Font = Enum.Font.GothamMedium
    obj.TextSize = 11
    obj.TextTruncate = Enum.TextTruncate.AtEnd
    obj.Text = text
    obj.Parent = InfoCard
    return obj
end

local LevelLabel    = CreateInfoLabel("Level: Loading...", 6)
local TargetLabel   = CreateInfoLabel("Target: None", 24)
local ProgressLabel = CreateInfoLabel("Quest: None (0/0)", 42)

local ProgressBarBg = Instance.new("Frame")
ProgressBarBg.Size = UDim2.new(1, -16, 0, 6)
ProgressBarBg.Position = UDim2.new(0, 8, 0, 62)
ProgressBarBg.BackgroundColor3 = Theme.CardAlt
ProgressBarBg.BorderSizePixel = 0
ProgressBarBg.Parent = InfoCard
Instance.new("UICorner", ProgressBarBg).CornerRadius = UDim.new(1, 0)

local ProgressBarFill = Instance.new("Frame")
ProgressBarFill.Size = UDim2.new(0, 0, 1, 0)
ProgressBarFill.BackgroundColor3 = Theme.Accent
ProgressBarFill.BorderSizePixel = 0
ProgressBarFill.Parent = ProgressBarBg
Instance.new("UICorner", ProgressBarFill).CornerRadius = UDim.new(1, 0)

local StatsLabel  = CreateInfoLabel("Auto Stats: Melee Only", 73, Theme.SubText)
local StatusLabel = CreateInfoLabel("Status: Starting...", 91, Color3.fromRGB(165, 220, 255))

-- ---------- Setelan Ketinggian Avatar ----------

local HeightRow = Instance.new("Frame")
HeightRow.Size = UDim2.new(1, -20, 0, 32)
HeightRow.Position = UDim2.new(0, 10, 0, 168)
HeightRow.BackgroundColor3 = Theme.Card
HeightRow.BorderSizePixel = 0
HeightRow.Parent = Main
Instance.new("UICorner", HeightRow).CornerRadius = UDim.new(0, 8)

local HeightRowStroke = Instance.new("UIStroke", HeightRow)
HeightRowStroke.Color = Theme.Border
HeightRowStroke.Thickness = 1

local HeightMinusBtn = Instance.new("TextButton")
HeightMinusBtn.Size = UDim2.new(0, 34, 0, 24)
HeightMinusBtn.Position = UDim2.new(0, 4, 0.5, -12)
HeightMinusBtn.BackgroundColor3 = Theme.CardAlt
HeightMinusBtn.TextColor3 = Color3.new(1, 1, 1)
HeightMinusBtn.Font = Enum.Font.GothamBold
HeightMinusBtn.TextSize = 15
HeightMinusBtn.Text = "-"
HeightMinusBtn.Parent = HeightRow
Instance.new("UICorner", HeightMinusBtn).CornerRadius = UDim.new(0, 6)

local HeightLabel = Instance.new("TextLabel")
HeightLabel.Size = UDim2.new(1, -84, 1, 0)
HeightLabel.Position = UDim2.new(0, 42, 0, 0)
HeightLabel.BackgroundTransparency = 1
HeightLabel.TextColor3 = Theme.Text
HeightLabel.Font = Enum.Font.GothamBold
HeightLabel.TextSize = 11
HeightLabel.Text = ""
HeightLabel.Parent = HeightRow

local HeightPlusBtn = Instance.new("TextButton")
HeightPlusBtn.Size = UDim2.new(0, 34, 0, 24)
HeightPlusBtn.Position = UDim2.new(1, -38, 0.5, -12)
HeightPlusBtn.BackgroundColor3 = Theme.CardAlt
HeightPlusBtn.TextColor3 = Color3.new(1, 1, 1)
HeightPlusBtn.Font = Enum.Font.GothamBold
HeightPlusBtn.TextSize = 15
HeightPlusBtn.Text = "+"
HeightPlusBtn.Parent = HeightRow
Instance.new("UICorner", HeightPlusBtn).CornerRadius = UDim.new(0, 6)

local function SetHoverHeight(value)
    value = math.clamp(value, Config.HoverMin, Config.HoverMax)
    Config.HoverHeight = value
    SpawnNodesCache = {}
    HeightLabel.Text = string.format("Tinggi Avatar: %d studs", math.floor(value + 0.5))
end

SetHoverHeight(Config.HoverHeight)

HeightMinusBtn.MouseButton1Click:Connect(function()
    SetHoverHeight(Config.HoverHeight - Config.HoverStep)
end)

HeightPlusBtn.MouseButton1Click:Connect(function()
    SetHoverHeight(Config.HoverHeight + Config.HoverStep)
end)

-- ---------- Baris Fitur 1 (Fast Attack & Bring Mob) ----------

local FastAtkBtn = Instance.new("TextButton")
FastAtkBtn.Size = UDim2.new(0.5, -14, 0, 28)
FastAtkBtn.Position = UDim2.new(0, 10, 0, 208)
FastAtkBtn.BackgroundColor3 = Theme.Green
FastAtkBtn.TextColor3 = Color3.new(1, 1, 1)
FastAtkBtn.Font = Enum.Font.GothamBold
FastAtkBtn.TextSize = 11
FastAtkBtn.Text = "Fast Attack: ON"
FastAtkBtn.Parent = Main
Instance.new("UICorner", FastAtkBtn).CornerRadius = UDim.new(0, 7)

local BringMobBtn = Instance.new("TextButton")
BringMobBtn.Size = UDim2.new(0.5, -14, 0, 28)
BringMobBtn.Position = UDim2.new(0.5, 4, 0, 208)
BringMobBtn.BackgroundColor3 = Theme.Green
BringMobBtn.TextColor3 = Color3.new(1, 1, 1)
BringMobBtn.Font = Enum.Font.GothamBold
BringMobBtn.TextSize = 11
BringMobBtn.Text = "Bring Mob: ON"
BringMobBtn.Parent = Main
Instance.new("UICorner", BringMobBtn).CornerRadius = UDim.new(0, 7)

-- ---------- Baris Fitur 2 (Auto Sea 2 & Redeem All Codes) ----------

local AutoSea2Btn = Instance.new("TextButton")
AutoSea2Btn.Size = UDim2.new(0.5, -14, 0, 28)
AutoSea2Btn.Position = UDim2.new(0, 10, 0, 244)
AutoSea2Btn.BackgroundColor3 = Config.AutoSea2 and Theme.Green or Theme.MutedBtn
AutoSea2Btn.TextColor3 = Color3.new(1, 1, 1)
AutoSea2Btn.Font = Enum.Font.GothamBold
AutoSea2Btn.TextSize = 11
AutoSea2Btn.Text = Config.AutoSea2 and "Auto Sea 2: ON" or "Auto Sea 2: OFF"
AutoSea2Btn.Parent = Main
Instance.new("UICorner", AutoSea2Btn).CornerRadius = UDim.new(0, 7)

local RedeemBtn = Instance.new("TextButton")
RedeemBtn.Size = UDim2.new(0.5, -14, 0, 28)
RedeemBtn.Position = UDim2.new(0.5, 4, 0, 244)
RedeemBtn.BackgroundColor3 = Theme.Purple
RedeemBtn.TextColor3 = Color3.new(1, 1, 1)
RedeemBtn.Font = Enum.Font.GothamBold
RedeemBtn.TextSize = 11
RedeemBtn.Text = "Redeem All Codes"
RedeemBtn.Parent = Main
Instance.new("UICorner", RedeemBtn).CornerRadius = UDim.new(0, 7)

-- ---------- Tombol Start / Stop ----------

local Toggle = Instance.new("TextButton")
Toggle.Size = UDim2.new(1, -20, 0, 34)
Toggle.Position = UDim2.new(0, 10, 0, 280)
Toggle.BackgroundColor3 = Theme.Green
Toggle.TextColor3 = Color3.new(1, 1, 1)
Toggle.Font = Enum.Font.GothamBold
Toggle.TextSize = 12
Toggle.Text = "STOP AUTO FARM"
Toggle.Parent = Main
Instance.new("UICorner", Toggle).CornerRadius = UDim.new(0, 8)

-- ---------- Footer ----------

local FooterLabel = Instance.new("TextLabel")
FooterLabel.Size = UDim2.new(1, -20, 0, 18)
FooterLabel.Position = UDim2.new(0, 10, 0, 322)
FooterLabel.BackgroundTransparency = 1
FooterLabel.TextColor3 = Theme.SubText
FooterLabel.TextXAlignment = Enum.TextXAlignment.Center
FooterLabel.Font = Enum.Font.GothamMedium
FooterLabel.TextSize = 10
FooterLabel.TextTruncate = Enum.TextTruncate.AtEnd
FooterLabel.Text = "FSM: IDLE  |  Stat: Melee  |  [RightShift]"
FooterLabel.Parent = Main

-- ---------- UI Helpers ----------

local uiAnimTween = nil

local function UpdateStatusDots()
    local dotColor = Running and Theme.Green or Theme.Red
    FloatDot.BackgroundColor3 = dotColor
    StatusDot.BackgroundColor3 = dotColor
end

local function SetUIOpen(open)
    IsUIOpen = open
    FloatText.Text = open and "TINE HUB  ▾" or "TINE HUB  ▸"

    if uiAnimTween then
        pcall(function() uiAnimTween:Cancel() end)
        uiAnimTween = nil
    end

    if open then
        Main.Visible = true
        MainScale.Scale = 0.92
        uiAnimTween = TweenService:Create(
            MainScale,
            TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            {Scale = 1}
        )
        uiAnimTween:Play()
    else
        uiAnimTween = TweenService:Create(
            MainScale,
            TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
            {Scale = 0.92}
        )
        uiAnimTween:Play()
        uiAnimTween.Completed:Once(function()
            if not IsUIOpen then
                Main.Visible = false
            end
        end)
    end
end

local function UpdateProgressBar(cur, req)
    local ratio = 0
    if req and req > 0 then
        ratio = math.clamp((cur or 0) / req, 0, 1)
    end
    ProgressBarFill.Size = UDim2.new(ratio, 0, 1, 0)
    ProgressBarFill.BackgroundColor3 = (ratio >= 1) and Theme.Green or Theme.Accent
end

local function SetStatus(text)
    StatusLabel.Text = "Status: " .. text
    FooterLabel.Text = string.format("FSM: %s  |  Stat: Melee  |  [RightShift]", QuestState)
end

local function SetProgressText(text)
    ProgressLabel.Text = "Quest: " .. text
    FooterLabel.Text = string.format("FSM: %s  |  Stat: Melee  |  [RightShift]", QuestState)
    UpdateProgressBar(QuestCurrentCount, QuestRequiredCount)
end

UpdateStatusDots()

-- ================= CHARACTER, STABILIZER & MOVEMENT =================

local function GetCharacter()
    local char = LP.Character
    if not char then return end

    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")

    if hum and root and hum.Health > 0 then
        return char, hum, root
    end
end

local function IsValidCFrame(cf)
    if typeof(cf) ~= "CFrame" then return false end
    local x, y, z, r00, _, _, _, r11, _, _, _, r22 = cf:GetComponents()
    if x ~= x or y ~= y or z ~= z then return false end
    if r00 ~= r00 or r11 ~= r11 or r22 ~= r22 then return false end
    return true
end

local function SafeUprightCF(pos)
    return CFrame.new(pos.X, pos.Y, pos.Z)
end

local function EnableStabilizer(root)
    if not root then return end
    if not StabilizerBV or StabilizerBV.Parent ~= root then
        if StabilizerBV then
            pcall(function() StabilizerBV:Destroy() end)
        end
        local bv = Instance.new("BodyVelocity")
        bv.Name = "TineHubStabilizerBV"
        bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
        bv.Velocity = Vector3.zero
        bv.Parent = root
        StabilizerBV = bv
    else
        StabilizerBV.Velocity = Vector3.zero
    end
    pcall(function()
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
    end)
end

local function DisableStabilizer()
    if StabilizerBV then
        pcall(function()
            StabilizerBV:Destroy()
        end)
        StabilizerBV = nil
    end
end

local function CancelMove()
    if ActiveTween then
        pcall(function()
            ActiveTween:Cancel()
        end)
        ActiveTween = nil
    end
end

local function MoveTo(targetCF, cancelCheck)
    local _, _, root = GetCharacter()
    if not root then return false end

    local cleanCF = SafeUprightCF(targetCF.Position)
    if not IsValidCFrame(cleanCF) then
        return false
    end

    EnableStabilizer(root)

    local distance = (root.Position - cleanCF.Position).Magnitude

    if distance <= 10 then
        CancelMove()
        root.CFrame = cleanCF
        return true
    end

    CancelMove()

    local duration = distance / math.max(Config.TweenSpeed, 1)
    local tween = TweenService:Create(
        root,
        TweenInfo.new(duration, Enum.EasingStyle.Linear),
        {CFrame = cleanCF}
    )

    ActiveTween = tween
    tween:Play()

    while tween.PlaybackState == Enum.PlaybackState.Playing do
        if not Alive or not Running then
            CancelMove()
            return false
        end

        local _, _, currentRoot = GetCharacter()
        if currentRoot ~= root then
            CancelMove()
            return false
        end

        EnableStabilizer(root)

        if (root.Position - cleanCF.Position).Magnitude <= 10 then
            CancelMove()
            root.CFrame = cleanCF
            return true
        end

        if cancelCheck and cancelCheck() then
            CancelMove()
            return false
        end

        task.wait(0.03)
    end

    local completed = (tween.PlaybackState == Enum.PlaybackState.Completed)
        or ((root.Position - cleanCF.Position).Magnitude <= 15)

    if ActiveTween == tween then
        ActiveTween = nil
    end

    return completed
end

-- ================= FIRST SEA QUEST DATABASE (1-700) =================

local FISHMAN_FROM = CFrame.new(3865, 7, -1926)
local FISHMAN_TO   = Vector3.new(61164, 12, 1820)

local SKY_FROM     = CFrame.new(-4608, 873, -1668)
local SKY_TO       = Vector3.new(-7895, 5547, -380)

local SKY2_FROM    = CFrame.new(-7895, 5547, -380)
local SKY2_TO      = Vector3.new(-7895, 5547, -380)

local Stages = {
    {1, 9, "Bandit", "BanditQuest1", 1,
        CFrame.new(1059, 16, 1550),
        CFrame.new(1046, 27, 1561), nil, nil, 5},

    {10, 14, "Monkey", "JungleQuest", 1,
        CFrame.new(-1598, 36, 153),
        CFrame.new(-1448, 68, 11), nil, nil, 6},

    {15, 29, "Gorilla", "JungleQuest", 2,
        CFrame.new(-1598, 36, 153),
        CFrame.new(-1130, 40, -525), nil, nil, 8},

    {30, 39, "Pirate", "BuggyQuest1", 1,
        CFrame.new(-1140, 5, 3827),
        CFrame.new(-1104, 14, 3896), nil, nil, 8},

    {40, 59, "Brute", "BuggyQuest1", 2,
        CFrame.new(-1140, 5, 3827),
        CFrame.new(-1140, 15, 4323), nil, nil, 8},

    {60, 74, "Desert Bandit", "DesertQuest", 1,
        CFrame.new(897, 6, 4390),
        CFrame.new(985, 16, 4418), nil, nil, 8},

    {75, 89, "Desert Officer", "DesertQuest", 2,
        CFrame.new(897, 6, 4390),
        CFrame.new(1547, 14, 4382), nil, nil, 6},

    {90, 99, "Snow Bandit", "SnowQuest", 1,
        CFrame.new(1387, 87, -1298),
        CFrame.new(1356, 106, -1328), nil, nil, 7},

    {100, 119, "Snowman", "SnowQuest", 2,
        CFrame.new(1387, 87, -1298),
        CFrame.new(1219, 138, -1488), nil, nil, 8},

    {120, 149, "Chief Petty Officer", "MarineQuest2", 1,
        CFrame.new(-5035, 29, 4324),
        CFrame.new(-4931, 66, 4122), nil, nil, 8},

    {150, 174, "Sky Bandit", "SkyQuest", 1,
        CFrame.new(-4842, 718, -2623),
        CFrame.new(-4956, 365, -2908), nil, nil, 7},

    {175, 189, "Dark Master", "SkyQuest", 2,
        CFrame.new(-4842, 718, -2623),
        CFrame.new(-5148, 439, -2333), nil, nil, 8},

    {190, 209, "Prisoner", "PrisonerQuest", 1,
        CFrame.new(5310, 0, 475),
        CFrame.new(5099, 0, 474), nil, nil, 8},

    {210, 249, "Dangerous Prisoner", "PrisonerQuest", 2,
        CFrame.new(5310, 0, 475),
        CFrame.new(5655, 16, 866), nil, nil, 8},

    {250, 274, "Toga Warrior", "ColosseumQuest", 1,
        CFrame.new(-1580, 6, -2986),
        CFrame.new(-1820, 52, -2741), nil, nil, 7},

    {275, 299, "Gladiator", "ColosseumQuest", 2,
        CFrame.new(-1580, 6, -2986),
        CFrame.new(-1293, 56, -3339), nil, nil, 8},

    {300, 324, "Military Soldier", "MagmaQuest", 1,
        CFrame.new(-5313, 11, 8515),
        CFrame.new(-5411, 11, 8454), nil, nil, 7},

    {325, 374, "Military Spy", "MagmaQuest", 2,
        CFrame.new(-5313, 11, 8515),
        CFrame.new(-5803, 86, 8829), nil, nil, 8},

    {375, 399, "Fishman Warrior", "FishmanQuest", 1,
        CFrame.new(61123, 19, 1568),
        CFrame.new(60844, 98, 1298),
        FISHMAN_FROM, FISHMAN_TO, 8},

    {400, 449, "Fishman Commando", "FishmanQuest", 2,
        CFrame.new(61123, 19, 1568),
        CFrame.new(61738, 64, 1434),
        FISHMAN_FROM, FISHMAN_TO, 7},

    {450, 474, "God's Guard", "SkyExp1Quest", 1,
        CFrame.new(-4722, 845, -1950),
        CFrame.new(-4628, 867, -1931), nil, nil, 7},

    {475, 524, "Shanda", "SkyExp1Quest", 2,
        CFrame.new(-7859, 5544, -381),
        CFrame.new(-7678, 5566, -497),
        SKY_FROM, SKY_TO, 9},

    {525, 549, "Royal Squad", "SkyExp2Quest", 1,
        CFrame.new(-7907, 5635, -1412),
        CFrame.new(-7624, 5658, -1467),
        SKY2_FROM, SKY2_TO, 8},

    {550, 624, "Royal Soldier", "SkyExp2Quest", 2,
        CFrame.new(-7907, 5635, -1412),
        CFrame.new(-7837, 5638, -1795),
        SKY2_FROM, SKY2_TO, 8},

    {625, 649, "Galley Pirate", "FountainQuest", 1,
        CFrame.new(5258, 39, 4050),
        CFrame.new(5557, 152, 3999), nil, nil, 8},

    {650, 699, "Galley Captain", "FountainQuest", 2,
        CFrame.new(5258, 39, 4050),
        CFrame.new(5678, 93, 4967), nil, nil, 9}
}

local function GetStageForLevel(level)
    for _, stage in ipairs(Stages) do
        if level >= stage[1] and level <= stage[2] then
            return stage
        end
    end
end

-- ================= REDEEM ALL CODES ENGINE =================

local CommF
local RedeemRemote

local function RedeemAllCodes()
    if IsRedeemingCodes then return end
    IsRedeemingCodes = true

    task.spawn(function()
        local remote = RedeemRemote
        if not remote then
            local remotes = RS:FindFirstChild("Remotes")
            remote = remotes and remotes:FindFirstChild("Redeem")
            RedeemRemote = remote
        end

        if not remote then
            RedeemBtn.Text = "Remote Missing"
            SetStatus("Redeem remote not found!")
            task.wait(1.5)
            RedeemBtn.Text = "Redeem All Codes"
            IsRedeemingCodes = false
            return
        end

        local total = #Config.RedeemCodes
        local successCount = 0

        for i, code in ipairs(Config.RedeemCodes) do
            if not Alive then break end
            RedeemBtn.Text = string.format("Redeem (%d/%d)", i, total)
            SetStatus("Redeeming code: " .. code)

            local ok, res = pcall(function()
                return remote:InvokeServer(code)
            end)

            if ok and res then
                local strRes = string.lower(tostring(res))
                if string.find(strRes, "success", 1, true) or string.find(strRes, "redeem", 1, true) then
                    successCount += 1
                end
            end

            task.wait(0.25)
        end

        RedeemBtn.Text = string.format("Done! (%d OK)", successCount)
        SetStatus(string.format("Redeem selesai (%d/%d kode baru aktif)", successCount, total))
        task.wait(2.5)

        if Alive then
            RedeemBtn.Text = "Redeem All Codes"
        end
        IsRedeemingCodes = false
    end)
end

-- ================= AUTO STATS (MELEE ONLY) =================

local function ProcessAutoStats()
    if not Config.AutoStatsMelee then return end
    if os.clock() < NextStatAt then return end
    NextStatAt = os.clock() + Config.StatInterval

    local data = LP:FindFirstChild("Data")
    if not data then return end

    local pointsObj = data:FindFirstChild("Points")
    local statsFolder = data:FindFirstChild("Stats")
    local meleeStat = statsFolder and statsFolder:FindFirstChild("Melee")
    local meleeLevel = meleeStat and meleeStat:FindFirstChild("Level")

    local availablePoints = pointsObj and pointsObj.Value or 0
    local currentMeleeLv = meleeLevel and meleeLevel.Value or 0

    if meleeLevel then
        StatsLabel.Text = string.format("Melee Stat: Lv %d | Pts: %d", currentMeleeLv, availablePoints)
    else
        StatsLabel.Text = string.format("Auto Stats: Melee Only (Pts: %d)", availablePoints)
    end

    if availablePoints > 0 and currentMeleeLv < 2550 then
        task.spawn(function()
            pcall(function()
                CommF:InvokeServer("AddPoint", Config.AutoStatsTarget, availablePoints)
            end)
        end)
    end
end

-- ================= NPC DETECTION & BRING MOB =================

local function NameMatches(instanceName, mobName)
    if not instanceName or not mobName then return false end
    return instanceName == mobName
        or string.sub(instanceName, 1, #mobName + 2) == mobName .. " ["
        or string.find(string.lower(instanceName), string.lower(mobName), 1, true) ~= nil
end

local function FindNearestMob(mobName, root)
    local enemies = workspace:FindFirstChild("Enemies")
    if not enemies or not root then return nil end

    local nearest = nil
    local shortest = math.huge

    for _, mob in ipairs(enemies:GetChildren()) do
        if NameMatches(mob.Name, mobName) then
            local mobHum = mob:FindFirstChildOfClass("Humanoid")
            local mobRoot = mob:FindFirstChild("HumanoidRootPart")

            if mobHum and mobRoot and mobHum.Health > 0 then
                local distance = (root.Position - mobRoot.Position).Magnitude
                if distance < shortest then
                    shortest = distance
                    nearest = mob
                end
            end
        end
    end

    return nearest
end

local function BringNearbyMobs(mobName, targetPos)
    if not Config.BringMob or not targetPos then return end

    local enemies = workspace:FindFirstChild("Enemies")
    if not enemies then return end

    local anchorCF = SafeUprightCF(targetPos)

    for _, mob in ipairs(enemies:GetChildren()) do
        if NameMatches(mob.Name, mobName) then
            local mobHum = mob:FindFirstChildOfClass("Humanoid")
            local mobRoot = mob:FindFirstChild("HumanoidRootPart")

            if mobHum and mobRoot and mobHum.Health > 0 then
                local dist = (mobRoot.Position - targetPos).Magnitude
                if dist <= Config.BringMobRadius then
                    pcall(function()
                        if dist > 2 then
                            mobRoot.CFrame = anchorCF
                        end
                        mobRoot.CanCollide = false
                        mobRoot.AssemblyLinearVelocity = Vector3.zero
                        mobRoot.AssemblyAngularVelocity = Vector3.zero
                        if mobHum.WalkSpeed ~= 0 then
                            mobHum.WalkSpeed = 0
                            mobHum.JumpPower = 0
                        end
                    end)
                end
            end
        end
    end
end

local function GetSpawnNodes(stage)
    local key = stage[3]
    if SpawnNodesCache[key] then
        return SpawnNodesCache[key]
    end

    local nodes = {}
    local origin = workspace:FindFirstChild("_WorldOrigin")
    local spawns = origin and origin:FindFirstChild("EnemySpawns")

    if spawns then
        for _, sp in ipairs(spawns:GetChildren()) do
            if NameMatches(sp.Name, stage[3]) then
                local part = sp:IsA("BasePart") and sp
                    or sp:FindFirstChildWhichIsA("BasePart", true)
                if part then
                    table.insert(nodes, SafeUprightCF(part.Position + Vector3.new(0, Config.HoverHeight + 5, 0)))
                end
            end
        end
    end

    table.insert(nodes, SafeUprightCF(stage[7].Position + Vector3.new(0, Config.HoverHeight + 5, 0)))
    SpawnNodesCache[key] = nodes
    return nodes
end

-- ================= MULTI-SCREENGUI QUEST DETECTOR =================

local function IsGuiHierarchyVisible(guiObj)
    local curr = guiObj
    while curr and curr ~= LP do
        if curr:IsA("GuiObject") and not curr.Visible then
            return false
        end
        if curr:IsA("LayerCollector") and not curr.Enabled then
            return false
        end
        curr = curr.Parent
    end
    return true
end

local function FindActiveQuestFrame()
    local playerGui = LP:FindFirstChild("PlayerGui")
    if not playerGui then return nil end

    for _, child in ipairs(playerGui:GetChildren()) do
        if child:IsA("ScreenGui") and child.Name ~= "TineHub_AutoFarm" and child.Enabled then
            local q = child:FindFirstChild("Quest") or child:FindFirstChild("Quest", true)
            if q and q:IsA("GuiObject") and IsGuiHierarchyVisible(q) then
                return q
            end
        end
    end

    return nil
end

local function ReadQuestProgress(stage)
    local defaultReq = (stage and stage[10]) or 8
    local questFrame = FindActiveQuestFrame()

    if not questFrame then
        return false, "", LocalKillCount, defaultReq
    end

    local container = questFrame:FindFirstChild("Container")
    local questTitle = container and container:FindFirstChild("QuestTitle")
    local titleLabel = questTitle and questTitle:FindFirstChild("Title")

    if titleLabel and titleLabel:IsA("TextLabel") then
        local txt = titleLabel.Text or ""
        local c1, r1 = string.match(txt, "(%d+)%s*/%s*(%d+)")
        if c1 and r1 and tonumber(r1) and tonumber(r1) > 0 then
            return true, txt, tonumber(c1) or 0, tonumber(r1)
        end
    end

    local candidateTexts = {}
    for _, desc in ipairs(questFrame:GetDescendants()) do
        if desc:IsA("TextLabel") and desc.Visible then
            local txt = desc.Text or ""
            local lower = string.lower(txt)
            if txt ~= ""
                and not string.find(lower, "reward", 1, true)
                and not string.find(lower, "exp", 1, true)
                and not string.find(lower, "beli", 1, true)
                and not string.find(lower, "$", 1, true) then
                table.insert(candidateTexts, txt)
            end
        end
    end

    local cur, req = nil, nil
    for _, txt in ipairs(candidateTexts) do
        local c1, r1 = string.match(txt, "(%d+)%s*/%s*(%d+)")
        if c1 and r1 and tonumber(r1) and tonumber(r1) > 0 then
            cur = tonumber(c1) or 0
            req = tonumber(r1)
            break
        end
    end

    if not req then
        for _, txt in ipairs(candidateTexts) do
            local n = string.match(txt, "(%d+)")
            if n and tonumber(n) and tonumber(n) > 0 and tonumber(n) <= 20 then
                req = tonumber(n)
                break
            end
        end
    end

    return true, (candidateTexts[1] or ""), (cur or LocalKillCount), (req or defaultReq)
end

local function ResetQuestFSM()
    QuestState = "IDLE"
    LockedStage = nil
    CurrentMob = nil
    BringAnchorPos = nil
    QuestCurrentCount = 0
    QuestRequiredCount = 0
    LocalKillCount = 0
    UIWasConfirmedVisible = false
    CountedDeadMobs = {}
    QuestVerifyDeadline = 0
    QuestCompletionStartedAt = 0
    SetProgressText("None (0/0)")
end

-- ================= BACKGROUND SERVICES, BRINGMOB & KILL TRACKER =================

local function StartBackgroundServices()
    if not NoclipConn then
        NoclipConn = RunService.Stepped:Connect(function()
            if not Running or not Alive then return end
            local char = LP.Character
            if not char then return end
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum then
                pcall(function()
                    hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
                    hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
                end)
            end
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") and part.CanCollide then
                    part.CanCollide = false
                end
            end
        end)
    end

    if not SimRadiusConn then
        SimRadiusConn = RunService.Heartbeat:Connect(function()
            if not Running or not Alive then return end
            pcall(function()
                if typeof(sethiddenproperty) == "function" then
                    sethiddenproperty(LP, "SimulationRadius", math.huge)
                end
            end)
        end)
    end

    if not BringMobConn then
        BringMobConn = RunService.Heartbeat:Connect(function()
            if not Running or not Alive or not Config.BringMob then return end
            if QuestState ~= "FARMING" or not LockedStage or not BringAnchorPos then return end
            BringNearbyMobs(LockedStage[3], BringAnchorPos)
        end)
    end

    if not DeathMonitorConn then
        DeathMonitorConn = RunService.Heartbeat:Connect(function()
            if not Running or not Alive or QuestState ~= "FARMING" or not LockedStage then
                return
            end
            local _, _, root = GetCharacter()
            local enemies = workspace:FindFirstChild("Enemies")
            if not root or not enemies then return end

            for _, mob in ipairs(enemies:GetChildren()) do
                if not CountedDeadMobs[mob] and NameMatches(mob.Name, LockedStage[3]) then
                    local mh = mob:FindFirstChildOfClass("Humanoid")
                    local mr = mob:FindFirstChild("HumanoidRootPart")
                    if mh and mr and mh.Health <= 0 then
                        if (root.Position - mr.Position).Magnitude <= (Config.HoverHeight + 80) then
                            CountedDeadMobs[mob] = true
                            LocalKillCount += 1
                        end
                    end
                end
            end
        end)
    end
end

local function StopBackgroundServices()
    if NoclipConn then NoclipConn:Disconnect(); NoclipConn = nil end
    if SimRadiusConn then SimRadiusConn:Disconnect(); SimRadiusConn = nil end
    if BringMobConn then BringMobConn:Disconnect(); BringMobConn = nil end
    if DeathMonitorConn then DeathMonitorConn:Disconnect(); DeathMonitorConn = nil end
end

-- ================= WEAPON & FAST ATTACK ENGINE (CACHED) =================

local NetRegisterAttack = nil
local NetRegisterHit = nil

pcall(function()
    local modules = RS:FindFirstChild("Modules")
    local net = modules and modules:FindFirstChild("Net")
    if net then
        NetRegisterAttack = net:FindFirstChild("RE/RegisterAttack")
        NetRegisterHit = net:FindFirstChild("RE/RegisterHit")
    end
end)

local function GetCombatController()
    if CombatControllerChecked then
        return CachedCombatController
    end
    CombatControllerChecked = true
    if typeof(getupvalues) == "function" then
        pcall(function()
            local ps = LP:FindFirstChild("PlayerScripts")
            local cfScript = ps and ps:FindFirstChild("CombatFramework")
            if cfScript then
                local upvals = getupvalues(require(cfScript))
                CachedCombatController = upvals and upvals[2]
            end
        end)
    end
    return CachedCombatController
end

local function EquipToolByName(char, hum, toolName)
    if not char or not hum or not toolName then return nil end

    local equipped = char:FindFirstChild(toolName)
    if equipped and equipped:IsA("Tool") then
        return equipped
    end

    local backpack = LP:FindFirstChild("Backpack")
    local tool = backpack and backpack:FindFirstChild(toolName)
    if tool and tool:IsA("Tool") then
        pcall(function() hum:EquipTool(tool) end)
        return tool
    end
    return nil
end

local function HasTool(toolName)
    local char = LP.Character
    if char and char:FindFirstChild(toolName) then return true end
    local bp = LP:FindFirstChild("Backpack")
    if bp and bp:FindFirstChild(toolName) then return true end
    return false
end

local function EquipWeapon(char, hum)
    if not char or not hum then return nil end

    local equipped = char:FindFirstChildOfClass("Tool")
    if equipped and equipped.ToolTip == Config.WeaponType then
        return equipped
    end

    local backpack = LP:FindFirstChild("Backpack")
    if backpack then
        for _, tool in ipairs(backpack:GetChildren()) do
            if tool:IsA("Tool") and tool.ToolTip == Config.WeaponType then
                pcall(function()
                    hum:EquipTool(tool)
                end)
                return tool
            end
        end
    end
    return nil
end

local function EnableHaki(char)
    if not Config.AutoHaki or not char then return end
    if char:FindFirstChild("HasBuso") or char:GetAttribute("HasBuso") then
        return
    end

    if os.clock() < NextHakiAt then
        return
    end
    NextHakiAt = os.clock() + Config.HakiInterval

    task.spawn(function()
        pcall(function()
            CommF:InvokeServer("Buso")
        end)
    end)
end

local function GetBladeHits(root, maxRadius)
    local targets = {}
    local enemies = workspace:FindFirstChild("Enemies")
    if not enemies or not root then return targets end

    local limit = maxRadius or 60
    local rootPos = root.Position

    for _, mob in ipairs(enemies:GetChildren()) do
        local mobHum = mob:FindFirstChildOfClass("Humanoid")
        local mobRoot = mob:FindFirstChild("HumanoidRootPart")

        if mobHum and mobRoot and mobHum.Health > 0 then
            if (rootPos - mobRoot.Position).Magnitude <= limit then
                local head = mob:FindFirstChild("Head") or mobRoot
                table.insert(targets, {mob, head})
            end
        end
    end

    return targets
end

local function FireAttackOnce(char, root, weapon)
    local hitFired = false

    if Config.FastAttack and NetRegisterAttack and NetRegisterHit then
        pcall(function()
            local hits = GetBladeHits(root, Config.HoverHeight + 45)
            if #hits > 0 then
                NetRegisterAttack:FireServer(0)
                NetRegisterHit:FireServer(hits[1][2], hits)
                hitFired = true
            end
        end)
    end

    if Config.FastAttack then
        local cf = GetCombatController()
        local activeController = cf and cf.activeController
        if activeController and activeController.blades and #activeController.blades > 0 then
            pcall(function()
                activeController.timeToNextAttack = 0
                activeController.hitboxMagnitude = Config.HoverHeight + 45
                if typeof(activeController.attack) == "function" then
                    activeController:attack()
                    hitFired = true
                end
            end)
        end
    end

    if not hitFired then
        if weapon and weapon.Parent == char then
            pcall(function() weapon:Activate() end)
        end
        pcall(function()
            VU:CaptureController()
            VU:Button1Down(Vector2.new(1280, 672))
            VU:Button1Up(Vector2.new(1280, 672))
        end)
    end
end

-- ================= AUTO QUEST SEA 2 ENGINE (LEVEL 700+) =================

local function GetDressrosaProgress()
    local ok, prog = pcall(function()
        return CommF:InvokeServer("DressrosaQuestProgress")
    end)
    if ok and typeof(prog) == "table" then
        return prog
    end
    return nil
end

local function RunAutoSea2Step(char, hum, root)
    QuestState = "SEA2_QUEST"
    BringAnchorPos = nil
    TargetLabel.Text = "Target: Sea 2 Quest"

    local prog = GetDressrosaProgress()
    local talkedDetective = prog and prog.TalkedDetective == true
    local usedKey         = prog and prog.UsedKey == true
    local killedIceBoss   = prog and prog.KilledIceBoss == true

    -- Cek juga flag numerik Dressrosa
    local okDress, dressFlag = pcall(function()
        return CommF:InvokeServer("DressrosaQuestProgress", "Dressrosa")
    end)

    -- Step 4: Sudah selesai semua -> Teleport ke Second Sea
    if killedIceBoss or (okDress and dressFlag == 0) then
        QuestCurrentCount = 4
        QuestRequiredCount = 4
        SetProgressText("Sea 2 Unlocked (4/4)")
        SetStatus("Ice Admiral defeated! Traveling to Sea 2...")

        pcall(function()
            CommF:InvokeServer("DressrosaQuestProgress", "Detective")
        end)
        task.wait(0.3)
        pcall(function()
            CommF:InvokeServer("TravelDressrosa")
        end)
        task.wait(2.0)
        return
    end

    -- Step 1: Bicara ke Military Detective di Prison untuk ambil Key
    if not talkedDetective and not usedKey and not HasTool("Key") then
        QuestCurrentCount = 1
        QuestRequiredCount = 4
        SetProgressText("Talk Detective (1/4)")
        SetStatus("Sea 2: Moving to Military Detective (Prison)...")

        if MoveTo(Config.Sea2.DetectiveCF) then
            task.wait(0.2)
            SetStatus("Sea 2: Talking to Military Detective...")
            pcall(function()
                CommF:InvokeServer("DressrosaQuestProgress", "Detective")
            end)
            task.wait(0.5)
        end
        return
    end

    -- Step 2: Punya Key -> Pergi ke Frozen Village & buka pintu es
    if not usedKey and HasTool("Key") then
        QuestCurrentCount = 2
        QuestRequiredCount = 4
        SetProgressText("Unlock Ice Door (2/4)")
        SetStatus("Sea 2: Moving to Frozen Village Ice Door...")

        if MoveTo(Config.Sea2.IceDoorCF) then
            char, hum, root = GetCharacter()
            if not root then return end

            local keyTool = EquipToolByName(char, hum, "Key")
            task.wait(0.2)
            if keyTool then
                pcall(function() keyTool:Activate() end)
            end
            pcall(function()
                VU:CaptureController()
                VU:Button1Down(Vector2.new(1280, 672))
                VU:Button1Up(Vector2.new(1280, 672))
            end)
            pcall(function()
                CommF:InvokeServer("DressrosaQuestProgress", "Ice")
            end)
            task.wait(0.6)
        end
        return
    end

    -- Step 3: Kalahkan Ice Admiral di dalam gua Frozen Village
    QuestCurrentCount = 3
    QuestRequiredCount = 4
    SetProgressText("Defeat Ice Admiral (3/4)")
    TargetLabel.Text = "Target: Ice Admiral [Boss]"

    EnableHaki(char)
    local weapon = EquipWeapon(char, hum)
    local boss = FindNearestMob(Config.Sea2.BossName, root)

    if not boss then
        CurrentMob = nil
        SetStatus("Sea 2: Waiting for Ice Admiral spawn...")
        MoveTo(Config.Sea2.IceBossWait, function()
            local _, _, r = GetCharacter()
            return not Running or not Alive or (r and FindNearestMob(Config.Sea2.BossName, r) ~= nil)
        end)
        return
    end

    CurrentMob = boss
    local bossRoot = boss:FindFirstChild("HumanoidRootPart")
    local bossHum = boss:FindFirstChildOfClass("Humanoid")
    if not bossRoot or not bossHum or bossHum.Health <= 0 then
        CurrentMob = nil
        return
    end

    local bossPos = bossRoot.Position
    local hoverPos = Vector3.new(bossPos.X, bossPos.Y + Config.HoverHeight, bossPos.Z)
    local hoverCF = SafeUprightCF(hoverPos)

    if (root.Position - hoverPos).Magnitude > 24 then
        SetStatus("Sea 2: Moving to Ice Admiral...")
        MoveTo(hoverCF, function()
            if not Running or not Alive then return true end
            if not boss.Parent or bossHum.Health <= 0 then return true end
            local _, _, r = GetCharacter()
            return r and (r.Position - bossRoot.Position).Magnitude <= (Config.HoverHeight + 18)
        end)
    end

    char, hum, root = GetCharacter()
    if not root or not boss.Parent or bossHum.Health <= 0 then
        CurrentMob = nil
        return
    end

    CancelMove()
    EnableStabilizer(root)

    local latestPos = bossRoot.Position
    local lockCF = SafeUprightCF(Vector3.new(latestPos.X, latestPos.Y + Config.HoverHeight, latestPos.Z))
    if IsValidCFrame(lockCF) then
        root.CFrame = lockCF
    end

    weapon = EquipWeapon(char, hum)
    FireAttackOnce(char, root, weapon)
    SetStatus(string.format("Sea 2: Fighting Ice Admiral (HP: %d)", math.floor(bossHum.Health)))
end

-- ================= ISLAND ENTRANCE & TRAVEL =================

local function EnsureIsland(stage)
    local entranceFrom = stage[8]
    local entranceTo   = stage[9]

    if not entranceFrom or not entranceTo then
        return true
    end

    local _, _, root = GetCharacter()
    if not root then return false end

    if (root.Position - stage[6].Position).Magnitude < 2800 then
        return true
    end

    SetStatus("Requesting island entrance...")
    pcall(function()
        CommF:InvokeServer("requestEntrance", entranceTo)
    end)
    task.wait(0.4)

    local _, _, afterRoot = GetCharacter()
    if afterRoot and (afterRoot.Position - stage[6].Position).Magnitude < 2800 then
        return true
    end

    SetStatus("Moving to island portal...")
    if not MoveTo(entranceFrom) then
        return false
    end

    local _, _, newRoot = GetCharacter()
    if not newRoot then return false end

    if (newRoot.Position - entranceFrom.Position).Magnitude < 80 then
        pcall(function()
            CommF:InvokeServer("requestEntrance", entranceTo)
        end)
        task.wait(0.6)
    end

    return (newRoot.Position - stage[6].Position).Magnitude < 2800
end

-- ================= MOB FARMING EXECUTION =================

local function FarmStageMobs(stage, level, char, hum, root)
    EnableHaki(char)
    local weapon = EquipWeapon(char, hum)

    local mob = CurrentMob
    if mob and mob.Parent then
        local mh = mob:FindFirstChildOfClass("Humanoid")
        local mr = mob:FindFirstChild("HumanoidRootPart")
        if not mh or not mr or mh.Health <= 0 or not NameMatches(mob.Name, stage[3]) then
            mob = nil
        end
    else
        mob = nil
    end

    if not mob then
        mob = FindNearestMob(stage[3], root)
        CurrentMob = mob
    end

    if not mob then
        CurrentMob = nil
        BringAnchorPos = nil
        SetStatus(string.format("Finding %s (%d/%d)", stage[3], QuestCurrentCount, QuestRequiredCount))

        local nodes = GetSpawnNodes(stage)
        if os.clock() - LastSpawnPatrolAt > 0.8 then
            SpawnPatrolIndex = (SpawnPatrolIndex % #nodes) + 1
            LastSpawnPatrolAt = os.clock()
        end

        local targetNode = nodes[SpawnPatrolIndex] or nodes[1]
        MoveTo(targetNode, function()
            local _, _, r = GetCharacter()
            return not Running or not Alive or (r and FindNearestMob(stage[3], r) ~= nil)
        end)
        return
    end

    local mobRoot = mob:FindFirstChild("HumanoidRootPart")
    local mobHum = mob:FindFirstChildOfClass("Humanoid")
    if not mobRoot or not mobHum then
        CurrentMob = nil
        BringAnchorPos = nil
        return
    end

    local mobPos = mobRoot.Position
    local hoverPos = Vector3.new(mobPos.X, mobPos.Y + Config.HoverHeight, mobPos.Z)
    local hoverCF = SafeUprightCF(hoverPos)

    local distToHover = (root.Position - hoverPos).Magnitude

    if distToHover > 24 then
        SetStatus(string.format("Moving to %s (%d/%d)", stage[3], QuestCurrentCount, QuestRequiredCount))
        MoveTo(hoverCF, function()
            if not Running or not Alive then return true end
            if not mob.Parent or mobHum.Health <= 0 then return true end
            local _, _, r = GetCharacter()
            if r and (r.Position - mobRoot.Position).Magnitude <= (Config.HoverHeight + 18) then
                return true
            end
            return false
        end)
    end

    char, hum, root = GetCharacter()
    if not root or not mob.Parent or mobHum.Health <= 0 then
        CurrentMob = nil
        BringAnchorPos = nil
        return
    end

    CancelMove()
    EnableStabilizer(root)

    local latestMobPos = mobRoot.Position
    BringAnchorPos = latestMobPos

    local lockCF = SafeUprightCF(Vector3.new(latestMobPos.X, latestMobPos.Y + Config.HoverHeight, latestMobPos.Z))
    if IsValidCFrame(lockCF) then
        root.CFrame = lockCF
    end

    if weapon then
        SetStatus(string.format("Lv %d | Farming %s (%d/%d)", level, stage[3], QuestCurrentCount, QuestRequiredCount))
    else
        SetStatus("Equip " .. Config.WeaponType .. " weapon!")
    end
end

-- ================= MAIN QUEST FSM STEP =================

local function Step()
    local level = LP.Data.Level.Value
    LevelLabel.Text = "Level: " .. level .. " / 700"

    ProcessAutoStats()

    local char, hum, root = GetCharacter()
    if not root then
        DisableStabilizer()
        SetStatus("Waiting character spawn...")
        return
    end

    -- Jika sudah mencapai Level 700+
    if level >= 700 then
        if Config.AutoSea2 then
            RunAutoSea2Step(char, hum, root)
            return
        else
            SetStatus("Level 700 reached! Enable Auto Sea 2 to continue.")
            CancelMove()
            DisableStabilizer()
            Running = false
            UpdateStatusDots()
            return
        end
    end

    if QuestState == "SEA2_QUEST" then
        ResetQuestFSM()
    end

    local questVisible, _, curKills, reqKills = ReadQuestProgress(LockedStage)

    if QuestState == "IDLE" then
        local desiredStage = GetStageForLevel(level)
        if not desiredStage then
            SetStatus("No stage found for Lv " .. level)
            return
        end

        LockedStage = desiredStage
        LocalKillCount = 0
        CountedDeadMobs = {}
        QuestCurrentCount = curKills or 0
        QuestRequiredCount = reqKills or desiredStage[10] or 8
        TargetLabel.Text = "Target: " .. LockedStage[3]

        if questVisible then
            UIWasConfirmedVisible = true
            SetProgressText(string.format("%s (%d/%d)", LockedStage[3], QuestCurrentCount, QuestRequiredCount))
            QuestState = "FARMING"
            return
        end

        UIWasConfirmedVisible = false
        SetProgressText("Taking Quest...")
        QuestState = "TAKING_QUEST"
        return
    end

    if not LockedStage then
        ResetQuestFSM()
        return
    end

    TargetLabel.Text = "Target: " .. LockedStage[3]

    if QuestState == "TAKING_QUEST" then
        if questVisible then
            UIWasConfirmedVisible = true
            QuestCurrentCount = curKills or 0
            QuestRequiredCount = reqKills or LockedStage[10] or 8
            QuestState = "FARMING"
            return
        end

        if not EnsureIsland(LockedStage) then
            return
        end

        SetStatus("Lv " .. level .. " | Moving to Quest NPC: " .. LockedStage[4])
        local questNPCCF = SafeUprightCF(LockedStage[6].Position)
        local moved = MoveTo(questNPCCF)
        if not moved then
            return
        end

        char, hum, root = GetCharacter()
        if not root then return end

        if (root.Position - questNPCCF.Position).Magnitude > 10 then
            root.CFrame = questNPCCF
        end
        EnableStabilizer(root)
        task.wait(Config.QuestSettleDelay)

        SetStatus("Lv " .. level .. " | Taking Quest: " .. LockedStage[3])
        pcall(function()
            CommF:InvokeServer("StartQuest", LockedStage[4], LockedStage[5])
        end)

        LocalKillCount = 0
        CountedDeadMobs = {}
        QuestVerifyDeadline = os.clock() + Config.QuestVerifyWindow
        QuestState = "VERIFYING_QUEST"
        return
    end

    if QuestState == "VERIFYING_QUEST" then
        questVisible, _, curKills, reqKills = ReadQuestProgress(LockedStage)

        if questVisible then
            UIWasConfirmedVisible = true
            QuestCurrentCount = curKills or 0
            QuestRequiredCount = reqKills or LockedStage[10] or 8
            CurrentMob = nil

            SetProgressText(string.format("%s (%d/%d)", LockedStage[3], QuestCurrentCount, QuestRequiredCount))
            SetStatus(string.format("Quest active! Farming %d %s", QuestRequiredCount, LockedStage[3]))
            QuestState = "FARMING"
            return
        end

        if os.clock() >= QuestVerifyDeadline then
            UIWasConfirmedVisible = false
            QuestCurrentCount = 0
            QuestRequiredCount = LockedStage[10] or 8
            CurrentMob = nil

            SetProgressText(string.format("%s (0/%d)", LockedStage[3], QuestRequiredCount))
            SetStatus(string.format("Quest started! Farming %d %s", QuestRequiredCount, LockedStage[3]))
            QuestState = "FARMING"
            return
        end

        SetStatus("Activating quest...")
        return
    end

    if QuestState == "FARMING" then
        questVisible, _, curKills, reqKills = ReadQuestProgress(LockedStage)

        if questVisible then
            UIWasConfirmedVisible = true
            QuestCurrentCount = math.max(curKills or 0, LocalKillCount)
            if reqKills and reqKills > 0 then
                QuestRequiredCount = reqKills
            end
        else
            if UIWasConfirmedVisible then
                BringAnchorPos = nil
                QuestCompletionStartedAt = os.clock()
                QuestState = "VERIFYING_COMPLETION"
                SetStatus("Quest completed! Verifying...")
                return
            end

            QuestCurrentCount = LocalKillCount
            if QuestRequiredCount <= 0 then
                QuestRequiredCount = LockedStage[10] or 8
            end

            if QuestCurrentCount >= QuestRequiredCount then
                BringAnchorPos = nil
                QuestCompletionStartedAt = os.clock()
                QuestState = "VERIFYING_COMPLETION"
                SetStatus("All target NPCs defeated! Completing...")
                return
            end
        end

        SetProgressText(string.format("%s (%d/%d)", LockedStage[3], QuestCurrentCount, QuestRequiredCount))

        if not EnsureIsland(LockedStage) then
            return
        end

        char, hum, root = GetCharacter()
        if not root then return end

        FarmStageMobs(LockedStage, level, char, hum, root)
        return
    end

    if QuestState == "VERIFYING_COMPLETION" then
        questVisible, _, curKills, reqKills = ReadQuestProgress(LockedStage)

        if UIWasConfirmedVisible and questVisible then
            QuestCurrentCount = curKills or QuestCurrentCount
            QuestState = "FARMING"
            return
        end

        if os.clock() - QuestCompletionStartedAt < Config.QuestCompleteDelay then
            QuestCurrentCount = QuestRequiredCount
            SetProgressText(string.format("Completed! (%d/%d)", QuestRequiredCount, QuestRequiredCount))
            SetStatus("Quest completed! Preparing next quest...")
            return
        end

        ResetQuestFSM()
        return
    end
end

-- ================= DEDICATED FAST ATTACK BACKGROUND THREAD =================

task.spawn(function()
    while Alive do
        local interval = Config.FastAttack and Config.AttackInterval or 0.25
        task.wait(interval)

        if Running and (QuestState == "FARMING" or QuestState == "SEA2_QUEST") and CurrentMob and CurrentMob.Parent then
            pcall(function()
                local char, hum, root = GetCharacter()
                local mobHum = CurrentMob:FindFirstChildOfClass("Humanoid")
                local mobRoot = CurrentMob:FindFirstChild("HumanoidRootPart")

                if char and hum and root and mobHum and mobRoot and mobHum.Health > 0 then
                    if (root.Position - mobRoot.Position).Magnitude <= (Config.HoverHeight + 35) then
                        local weapon = EquipWeapon(char, hum)
                        FireAttackOnce(char, root, weapon)
                    end
                end
            end)
        end
    end
end)

-- ================= UI INTERACTION, TOGGLE & DRAG =================

local function SetRunning(state)
    Running = state
    UpdateStatusDots()

    Toggle.Text = state and "STOP AUTO FARM" or "START AUTO FARM"
    Toggle.BackgroundColor3 = state and Theme.Green or Theme.Red

    if not state then
        CancelMove()
        DisableStabilizer()
        BringAnchorPos = nil
        SetStatus("Stopped")
    else
        ResetQuestFSM()
        SetStatus("Restarting...")
    end
end

Toggle.MouseButton1Click:Connect(function()
    SetRunning(not Running)
end)

MinimizeBtn.MouseButton1Click:Connect(function()
    SetUIOpen(false)
end)

FastAtkBtn.MouseButton1Click:Connect(function()
    Config.FastAttack = not Config.FastAttack
    FastAtkBtn.Text = Config.FastAttack and "Fast Attack: ON" or "Fast Attack: OFF"
    FastAtkBtn.BackgroundColor3 = Config.FastAttack and Theme.Green or Theme.MutedBtn
end)

BringMobBtn.MouseButton1Click:Connect(function()
    Config.BringMob = not Config.BringMob
    BringMobBtn.Text = Config.BringMob and "Bring Mob: ON" or "Bring Mob: OFF"
    BringMobBtn.BackgroundColor3 = Config.BringMob and Theme.Green or Theme.MutedBtn
end)

AutoSea2Btn.MouseButton1Click:Connect(function()
    Config.AutoSea2 = not Config.AutoSea2
    AutoSea2Btn.Text = Config.AutoSea2 and "Auto Sea 2: ON" or "Auto Sea 2: OFF"
    AutoSea2Btn.BackgroundColor3 = Config.AutoSea2 and Theme.Green or Theme.MutedBtn
end)

RedeemBtn.MouseButton1Click:Connect(function()
    RedeemAllCodes()
end)

local draggingPanel = false
local panelDragStart
local panelStartPos

local draggingFloat = false
local floatDragStart
local floatStartPos
local floatMoved = false

Header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseButton1 then

        draggingPanel = true
        panelDragStart = input.Position
        panelStartPos = Main.Position

        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                draggingPanel = false
            end
        end)
    end
end)

FloatingBtn.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseButton1 then

        draggingFloat = true
        floatMoved = false
        floatDragStart = input.Position
        floatStartPos = FloatingBtn.Position

        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                draggingFloat = false
            end
        end)
    end
end)

FloatingBtn.MouseButton1Click:Connect(function()
    if not floatMoved then
        SetUIOpen(not IsUIOpen)
    end
end)

UISInputChangedConn = UIS.InputChanged:Connect(function(input)
    if input.UserInputType ~= Enum.UserInputType.Touch
        and input.UserInputType ~= Enum.UserInputType.MouseMovement then
        return
    end

    if draggingPanel then
        local delta = input.Position - panelDragStart
        Main.Position = UDim2.new(
            panelStartPos.X.Scale,
            panelStartPos.X.Offset + delta.X,
            panelStartPos.Y.Scale,
            panelStartPos.Y.Offset + delta.Y
        )
    elseif draggingFloat then
        local delta = input.Position - floatDragStart
        if delta.Magnitude > 6 then
            floatMoved = true
        end
        if floatMoved then
            FloatingBtn.Position = UDim2.new(
                floatStartPos.X.Scale,
                floatStartPos.X.Offset + delta.X,
                floatStartPos.Y.Scale,
                floatStartPos.Y.Offset + delta.Y
            )
        end
    end
end)

UISInputBeganConn = UIS.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode == Config.ToggleKey then
        SetUIOpen(not IsUIOpen)
    end
end)

IdledConn = LP.Idled:Connect(function()
    pcall(function()
        VU:CaptureController()
        VU:ClickButton2(Vector2.zero)
    end)
end)

-- ================= CLEANUP =================

env.BFAutoFarmStop = function()
    Alive = false
    Running = false

    CancelMove()
    DisableStabilizer()
    StopBackgroundServices()

    if UISInputChangedConn then UISInputChangedConn:Disconnect(); UISInputChangedConn = nil end
    if UISInputBeganConn then UISInputBeganConn:Disconnect(); UISInputBeganConn = nil end
    if IdledConn then IdledConn:Disconnect(); IdledConn = nil end

    if GUI then
        GUI:Destroy()
    end
end

-- ================= INITIALIZATION =================

if game.PlaceId ~= 2753915549 then
    SetStatus("First Sea only (PlaceId 2753915549)")
    warn("[TineHub] Wrong sea")
    return
end

if not LP.Character then
    LP.CharacterAdded:Wait()
end

local Remotes = RS:WaitForChild("Remotes", 30)
CommF = Remotes and Remotes:WaitForChild("CommF_", 30)
RedeemRemote = Remotes and Remotes:FindFirstChild("Redeem")

if not CommF then
    SetStatus("Remote CommF_ unavailable")
    return
end

if not LP.Team then
    pcall(function()
        CommF:InvokeServer("SetTeam", Config.Team)
    end)
end

local Data = LP:WaitForChild("Data", 30)
local LevelValue = Data and Data:WaitForChild("Level", 30)

if not LevelValue then
    SetStatus("Level data unavailable")
    return
end

StartBackgroundServices()
SetStatus("Ready")

-- ================= MAIN LOOP =================

task.spawn(function()
    while Alive do
        task.wait(0.03)

        if Running then
            local ok, err = pcall(Step)
            if not ok then
                SetStatus("Error - check console")
                warn("[TineHub] " .. tostring(err))
            end
        end
    end
end)

print("[TineHub] First Sea 1-700 + Auto Sea 2 + Redeem Codes loaded")
