--[[
    TINE HUB - BLOX FRUITS AUTO LEVEL (FIRST SEA 1-700)
    Single File | Deep Audited Quest Engine | Multi-UI Scanner | Hybrid Kill Tracker | Melee Auto Stats

    Key Architectural Fixes & UI Upgrades:
    1. Multi-ScreenGui Quest Scanner (`Main`, `Main (minimal)`, and all active ScreenGuis in `PlayerGui`):
       Fixes the mobile/compact UI bug where `PlayerGui:FindFirstChild("Main")` returned the hidden PC ScreenGui
       instead of the active `Main (minimal)` ScreenGui, which previously caused `Quest.Visible` to always read `false`
       and froze the script in `VERIFYING_QUEST`.
    2. Non-Blocking Hybrid Verification (`UI + Authoritative Kill/EXP Tracker`):
       If `StartQuest` is invoked at the Quest Giver and the UI is verified (or after a 0.9s verification window),
       the FSM immediately transitions to `FARMING` and tracks both live Quest UI numbers `(X/Y)` AND real-time
       NPC death events (`Humanoid.Health <= 0` on damaged targets) so it NEVER freezes at the Quest NPC.
    3. Upright CFrame Movement (`SafeUprightCF`):
       Eliminates collinear `CFrame.lookAt` `NaN` rotation matrices and prevents `HumanoidStateType.FallingDown`.
    4. Dedicated FastAttack & BringMob Background Loops:
       Continuously swings Melee weapon (`Tool:Activate()`, `Net/RegisterHit`, `CombatFramework`, `VirtualUser`)
       and groups same-type mobs while farming.
    5. Auto Stats Strictly Locked to MELEE ONLY.
    6. Setelan Ketinggian Avatar:
       Avatar melayang di atas NPC pada ketinggian yang bisa diatur (Config.HoverHeight atau tombol - / + di GUI,
       rentang 5-40 studs). Jarak serang (hit radius) otomatis mengikuti ketinggian, jadi tetap kena walau tinggi.
    7. Toggle Buka/Tutup UI & Desain Modern (BARU):
       - Tombol mengambang (floating pill) di pojok kiri atas yang bisa digeser, untuk buka/tutup panel tanpa
         menghalangi avatar di tengah layar.
       - Tombol minimize (`-`) di header dan shortcut keyboard `RightShift` untuk PC.
       - Panel diposisikan di sisi kiri dengan progress bar quest dan indikator status aktif.
    8. Perbaikan Bug & Percepatan Leveling (BARU):
       - Pencarian UI Quest di-cache & dibatasi (sebelumnya scan rekursif seluruh PlayerGui +-25x/detik -> FPS drop).
       - Pencocokan nama NPC dibuat ketat + di-cache (sebelumnya "Bandit" ikut cocok dengan "Desert Bandit", dst).
       - Quest lama yang tidak cocok dengan level otomatis diikuti sampai selesai (tidak farm NPC salah tanpa progres).
       - Retry StartQuest, watchdog anti-macet, tombol START/STOP ikut berubah saat Level 700, TweenSpeed 300.
       - Cache CombatFramework (sebelumnya require() + getupvalues() dipanggil ~20x/detik).
       - Keluar dari Fishman Island dulu sebelum menuju stage di luar pulau (sebelumnya tween +-60.000 studs).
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

    TweenSpeed = 300,          -- kecepatan terbang antar lokasi (kalau kena kick/anti-cheat, turunkan ke 210-250)

    -- Ketinggian avatar di atas NPC (studs). Bisa diubah lewat tombol - / + di GUI.
    -- Makin tinggi = makin aman dari serangan NPC. Kalau NPC tidak kena, turunkan sedikit.
    HoverHeight = 20,
    HoverMin = 5,
    HoverMax = 40,
    HoverStep = 5,

    BringMobRadius = 260,

    FastAttack = true,
    BringMob = true,
    AutoHaki = true,
    AutoStatsMelee = true,

    AttackInterval = 0.12,
    HakiInterval = 8.0,
    StatInterval = 1.0,

    QuestSettleDelay = 0.25,
    QuestVerifyWindow = 1.30,  -- Max wait for UI before seamless fallback to Hybrid Kill Tracker
    QuestCompleteDelay = 0.50,

    QuestStartRetries = 3,     -- Total percobaan StartQuest kalau UI quest belum muncul
    QuestReadInterval = 0.20,  -- Interval baca teks UI quest (detik), supaya tidak membebani FPS
    StuckTimeout = 75,         -- Detik tanpa progres kill sebelum quest di-reset & diambil ulang

    -- UI Options
    StartMinimized = false,    -- Set true jika ingin langsung mulai dalam kondisi tertutup
    ToggleKey = Enum.KeyCode.RightShift
}

-- =================================================

local env = (typeof(getgenv) == "function" and getgenv()) or _G

if env.BFAutoFarmStop then
    pcall(env.BFAutoFarmStop)
end

local Running = true
local Alive = true
local IsUIOpen = not Config.StartMinimized

-- Quest Finite State Machine (FSM):
-- "IDLE"                 -> Select stage for current level & check if quest is already active
-- "TAKING_QUEST"         -> Move to Quest Giver, settle position, invoke StartQuest
-- "VERIFYING_QUEST"      -> Check all PlayerGui ScreenGuis (`Main`, `Main (minimal)`) & lock target count
-- "FARMING"              -> Move to NPCs, BringMob + FastAttack until quest completes (UI close or all targets killed)
-- "VERIFYING_COMPLETION" -> Confirm completion before unlocking stage for next quest
local QuestState = "IDLE"

local LockedStage = nil
local CurrentMob = nil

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

local QuestStartAttempts = 0
local NextQuestRetryAt = 0
local LastProgressAt = 0
local LastProgressValue = -1

local UISInputChangedConn = nil
local UISInputBeganConn = nil
local IdledConn = nil

-- ================= TINE HUB GUI (MODERN & COLLAPSIBLE) =================

local Theme = {
    Bg        = Color3.fromRGB(15, 18, 26),
    Card      = Color3.fromRGB(22, 27, 39),
    CardAlt   = Color3.fromRGB(28, 35, 50),
    Accent    = Color3.fromRGB(0, 165, 255),
    AccentDim = Color3.fromRGB(18, 86, 152),
    Green     = Color3.fromRGB(32, 168, 108),
    Red       = Color3.fromRGB(196, 56, 66),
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

-- ---------- Floating Toggle Button (Buka / Tutup) ----------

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

-- ---------- Main Panel (Diposisikan di Sisi Kiri agar Tidak Menghalangi Avatar) ----------

local Main = Instance.new("Frame")
Main.Name = "MainPanel"
Main.Size = UDim2.new(0, 286, 0, 314)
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

-- Tutup sudut bawah header agar rata dengan panel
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
Title.Text = "TINE HUB  |  SEA 1 (1-700)"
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

-- ---------- Info Card (Level, Target, Quest + Progress Bar, Stats, Status) ----------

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

-- Progress Bar Quest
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

-- ---------- Setelan Ketinggian Avatar: [ - ]  Tinggi: 20 studs  [ + ] ----------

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
    HeightLabel.Text = string.format("Tinggi Avatar: %d studs", math.floor(value + 0.5))
end

SetHoverHeight(Config.HoverHeight)

HeightMinusBtn.MouseButton1Click:Connect(function()
    SetHoverHeight(Config.HoverHeight - Config.HoverStep)
end)

HeightPlusBtn.MouseButton1Click:Connect(function()
    SetHoverHeight(Config.HoverHeight + Config.HoverStep)
end)

-- ---------- Tombol Fitur (Fast Attack & Bring Mob) ----------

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

-- ---------- Tombol Start / Stop Auto Farm ----------

local Toggle = Instance.new("TextButton")
Toggle.Size = UDim2.new(1, -20, 0, 34)
Toggle.Position = UDim2.new(0, 10, 0, 244)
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
FooterLabel.Position = UDim2.new(0, 10, 0, 286)
FooterLabel.BackgroundTransparency = 1
FooterLabel.TextColor3 = Theme.SubText
FooterLabel.TextXAlignment = Enum.TextXAlignment.Center
FooterLabel.Font = Enum.Font.GothamMedium
FooterLabel.TextSize = 10
FooterLabel.TextTruncate = Enum.TextTruncate.AtEnd
FooterLabel.Text = "FSM: IDLE  |  Stat: Melee  |  [RightShift]"
FooterLabel.Parent = Main

-- ---------- UI Helper Functions (Open/Close & Progress) ----------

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

    if distance <= 7 then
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

        if (root.Position - cleanCF.Position).Magnitude <= 7 then
            CancelMove()
            root.CFrame = cleanCF
            return true
        end

        if cancelCheck and cancelCheck() then
            CancelMove()
            return false
        end

        task.wait(0.04)
    end

    local completed = (tween.PlaybackState == Enum.PlaybackState.Completed)
        or ((root.Position - cleanCF.Position).Magnitude <= 12)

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

-- Format: {MinLv, MaxLv, MobName, QuestName, QuestLv, QuestNPCCF, FallbackMobCF, EntranceFrom, EntranceTo, ExpectedCount}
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

-- ================= AUTO STATS (MELEE ONLY) =================

local CommF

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

-- Semua nama NPC di database stage. Dipakai supaya "Bandit" tidak ikut cocok dengan "Desert Bandit",
-- "Pirate" dengan "Galley Pirate", "Prisoner" dengan "Dangerous Prisoner", dst.
local KnownMobNames = {}
do
    local seen = {}
    for _, st in ipairs(Stages) do
        if not seen[st[3]] then
            seen[st[3]] = true
            table.insert(KnownMobNames, {name = st[3], lower = string.lower(st[3])})
        end
    end
end

local function ComputeNameMatch(instanceName, mobName)
    if instanceName == mobName then return true end
    if string.sub(instanceName, 1, #mobName + 2) == mobName .. " [" then return true end

    local lowerInst = string.lower(instanceName)
    local lowerMob = string.lower(mobName)
    if not string.find(lowerInst, lowerMob, 1, true) then
        return false
    end

    for _, other in ipairs(KnownMobNames) do
        if other.name ~= mobName
            and #other.lower > #lowerMob
            and string.find(other.lower, lowerMob, 1, true)
            and string.find(lowerInst, other.lower, 1, true) then
            return false
        end
    end

    return true
end

-- Hasil dicache: fungsi ini dipanggil ratusan kali per detik (Heartbeat, BringMob, FindNearestMob)
local NameMatchCache = {}

local function NameMatches(instanceName, mobName)
    if not instanceName or not mobName then return false end

    local perMob = NameMatchCache[mobName]
    if not perMob then
        perMob = {}
        NameMatchCache[mobName] = perMob
    end

    local cached = perMob[instanceName]
    if cached == nil then
        cached = ComputeNameMatch(instanceName, mobName)
        perMob[instanceName] = cached
    end

    return cached
end

-- Teks quest di UI menyebut NPC lain (bukan target stage ini)?
local function QuestTextConflictsWithStage(text, stage)
    if not text or text == "" or not stage then return false end
    if ComputeNameMatch(text, stage[3]) then return false end

    local lowerText = string.lower(text)
    for _, other in ipairs(KnownMobNames) do
        if other.name ~= stage[3] and string.find(lowerText, other.lower, 1, true) then
            return true
        end
    end
    return false
end

local function FindStageByQuestText(text)
    if not text or text == "" then return nil end
    for _, st in ipairs(Stages) do
        if ComputeNameMatch(text, st[3]) then
            return st
        end
    end
    return nil
end

local function FindNearestMob(mobName, root)
    local enemies = workspace:FindFirstChild("Enemies")
    if not enemies or not root then return nil end

    local nearest = nil
    local shortest = math.huge

    for _, mob in ipairs(enemies:GetChildren()) do
        local mobHum = mob:FindFirstChildOfClass("Humanoid")
        local mobRoot = mob:FindFirstChild("HumanoidRootPart")

        if mobHum and mobRoot and mobHum.Health > 0 and NameMatches(mob.Name, mobName) then
            local distance = (root.Position - mobRoot.Position).Magnitude
            if distance < shortest then
                shortest = distance
                nearest = mob
            end
        end
    end

    return nearest
end

local function BringNearbyMobs(mobName, targetPos)
    if not Config.BringMob or not targetPos then return end

    local enemies = workspace:FindFirstChild("Enemies")
    if not enemies then return end

    for _, mob in ipairs(enemies:GetChildren()) do
        local mobHum = mob:FindFirstChildOfClass("Humanoid")
        local mobRoot = mob:FindFirstChild("HumanoidRootPart")

        if mobHum and mobRoot and mobHum.Health > 0 and NameMatches(mob.Name, mobName) then
            local dist = (mobRoot.Position - targetPos).Magnitude
            if dist <= Config.BringMobRadius then
                pcall(function()
                    if dist > 3 then
                        mobRoot.CFrame = SafeUprightCF(targetPos)
                    end
                    mobRoot.CanCollide = false
                    mobRoot.AssemblyLinearVelocity = Vector3.zero
                    mobHum.WalkSpeed = 0
                    mobHum.JumpPower = 0
                end)
            end
        end
    end
end

local function GetSpawnNodes(stage)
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
    return nodes
end

-- ================= MULTI-SCREENGUI QUEST DETECTOR =================

-- Checks if a GuiObject and all its GuiObject ancestors up to ScreenGui are visible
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

-- Scans ALL ScreenGuis in PlayerGui (`Main`, `Main (minimal)`, etc.) for an active Quest frame
local QuestFrameCache = nil
local QuestFrameScanAt = 0

local function FindActiveQuestFrame()
    -- Pakai frame hasil scan sebelumnya selama masih terlihat
    if QuestFrameCache then
        if QuestFrameCache.Parent and IsGuiHierarchyVisible(QuestFrameCache) then
            return QuestFrameCache
        end
        QuestFrameCache = nil
    end

    -- Scan rekursif seluruh PlayerGui itu mahal: dibatasi maksimal +-3x per detik
    local now = os.clock()
    if now - QuestFrameScanAt < 0.35 then
        return nil
    end
    QuestFrameScanAt = now

    local playerGui = LP:FindFirstChild("PlayerGui")
    if not playerGui then return nil end

    -- Priority 1: Check all ScreenGuis named "Main" or "Main (minimal)"
    for _, child in ipairs(playerGui:GetChildren()) do
        if child:IsA("ScreenGui") and child.Name ~= "TineHub_AutoFarm" and child.Enabled then
            local q = child:FindFirstChild("Quest") or child:FindFirstChild("Quest", true)
            if q and q:IsA("GuiObject") and IsGuiHierarchyVisible(q) then
                QuestFrameCache = q
                return q
            end
        end
    end

    return nil
end

-- Reads quest visibility and extracts (currentKills, requiredKills) across any UI variant
local function ReadQuestProgressRaw(stage)
    local defaultReq = (stage and stage[10]) or 8
    local questFrame = FindActiveQuestFrame()

    if not questFrame then
        return false, "", LocalKillCount, defaultReq
    end

    local candidateTexts = {}
    local container = questFrame:FindFirstChild("Container")
    local questTitle = container and container:FindFirstChild("QuestTitle")
    local titleLabel = questTitle and questTitle:FindFirstChild("Title")

    if titleLabel and titleLabel:IsA("TextLabel") then
        pcall(function()
            if titleLabel.ContentText and titleLabel.ContentText ~= "" then
                table.insert(candidateTexts, titleLabel.ContentText)
            end
        end)
        if titleLabel.Text and titleLabel.Text ~= "" then
            table.insert(candidateTexts, titleLabel.Text)
        end
    end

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

    local cur = nil
    local req = nil

    -- 1. Look for fraction "X/Y" (e.g. "(0/8)" or "4/8")
    for _, txt in ipairs(candidateTexts) do
        local c1, r1 = string.match(txt, "(%d+)%s*/%s*(%d+)")
        if c1 and r1 and tonumber(r1) and tonumber(r1) > 0 then
            cur = tonumber(c1) or 0
            req = tonumber(r1)
            break
        end
    end

    -- 2. Look for single target count (e.g. "Defeat 8 Bandits" / "Kalahkan 8 Bandit")
    if not req then
        for _, txt in ipairs(candidateTexts) do
            local n = string.match(txt, "(%d+)")
            if n and tonumber(n) and tonumber(n) > 0 and tonumber(n) <= 20 then
                req = tonumber(n)
                break
            end
        end
    end

    local finalCur = cur or LocalKillCount
    local finalReq = req or defaultReq

    return true, (candidateTexts[1] or ""), finalCur, finalReq
end

local QuestReadCache = {at = 0, stage = nil, visible = false, text = "", cur = 0, req = 0}

local function InvalidateQuestCache()
    QuestReadCache.at = 0
    QuestFrameScanAt = 0
end

-- Versi hemat dari ReadQuestProgressRaw: hasil dipakai ulang selama Config.QuestReadInterval detik
local function ReadQuestProgress(stage)
    local c = QuestReadCache
    local now = os.clock()

    if c.stage == stage and now - c.at < Config.QuestReadInterval then
        if not c.visible then
            return false, "", LocalKillCount, (stage and stage[10]) or 8
        end
        return true, c.text, c.cur, c.req
    end

    local visible, text, cur, req = ReadQuestProgressRaw(stage)
    c.at = now
    c.stage = stage
    c.visible = visible
    c.text = text
    c.cur = cur
    c.req = req
    return visible, text, cur, req
end

local LastAbandonAt = 0

local function AbandonQuest()
    if os.clock() - LastAbandonAt < 2 then return end
    LastAbandonAt = os.clock()
    InvalidateQuestCache()
    task.spawn(function()
        pcall(function()
            CommF:InvokeServer("AbandonQuest")
        end)
    end)
end

local function ResetQuestFSM()
    QuestState = "IDLE"
    LockedStage = nil
    CurrentMob = nil
    QuestCurrentCount = 0
    QuestRequiredCount = 0
    LocalKillCount = 0
    UIWasConfirmedVisible = false
    CountedDeadMobs = {}
    QuestVerifyDeadline = 0
    QuestCompletionStartedAt = 0
    QuestStartAttempts = 0
    NextQuestRetryAt = 0
    LastProgressAt = 0
    LastProgressValue = -1
    InvalidateQuestCache()
    SetProgressText("None (0/0)")
end

-- ================= BACKGROUND SERVICES & KILL TRACKER =================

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

    -- Authoritative NPC Death Tracker: counts killed target NPCs near the player during FARMING
    -- (radius mengikuti ketinggian avatar supaya NPC yang mati tetap terhitung saat avatar melayang tinggi)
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
    if NoclipConn then
        NoclipConn:Disconnect()
        NoclipConn = nil
    end
    if SimRadiusConn then
        SimRadiusConn:Disconnect()
        SimRadiusConn = nil
    end
    if DeathMonitorConn then
        DeathMonitorConn:Disconnect()
        DeathMonitorConn = nil
    end
end

-- ================= WEAPON & FAST ATTACK ENGINE =================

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

local function EquipWeapon(char, hum)
    if not char or not hum then return nil end

    for _, tool in ipairs(char:GetChildren()) do
        if tool:IsA("Tool") and tool.ToolTip == Config.WeaponType then
            return tool
        end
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

    for _, mob in ipairs(enemies:GetChildren()) do
        local mobHum = mob:FindFirstChildOfClass("Humanoid")
        local mobRoot = mob:FindFirstChild("HumanoidRootPart")
        local head = mob:FindFirstChild("Head") or mobRoot

        if mobHum and mobRoot and mobHum.Health > 0 then
            if (root.Position - mobRoot.Position).Magnitude <= (maxRadius or 60) then
                table.insert(targets, {mob, head})
            end
        end
    end

    return targets
end

-- Cache state CombatFramework (require + getupvalues itu berat kalau dipanggil ~20x per detik)
local CombatStateCache = nil
local NextCombatLookupAt = 0

local function GetCombatState()
    if CombatStateCache then return CombatStateCache end
    if typeof(getupvalues) ~= "function" then return nil end
    if os.clock() < NextCombatLookupAt then return nil end
    NextCombatLookupAt = os.clock() + 3

    pcall(function()
        local ps = LP:FindFirstChild("PlayerScripts")
        local cfScript = ps and ps:FindFirstChild("CombatFramework")
        if cfScript then
            local upvals = getupvalues(require(cfScript))
            if upvals and type(upvals[2]) == "table" then
                CombatStateCache = upvals[2]
            end
        end
    end)

    return CombatStateCache
end

local function FireAttackOnce(char, root, weapon)
    if weapon and weapon.Parent == char then
        pcall(function()
            weapon:Activate()
        end)
    end

    if Config.FastAttack and NetRegisterAttack and NetRegisterHit then
        pcall(function()
            -- Radius hit mengikuti ketinggian avatar (tinggi 20 = radius 65, sama seperti sebelumnya)
            local hits = GetBladeHits(root, Config.HoverHeight + 45)
            if #hits > 0 then
                NetRegisterAttack:FireServer(0)
                NetRegisterHit:FireServer(hits[1][2], hits)
            end
        end)
    end

    if Config.FastAttack then
        pcall(function()
            local state = GetCombatState()
            local activeController = state and state.activeController
            if activeController and activeController.blades and #activeController.blades > 0 then
                activeController.timeToNextAttack = 0
                activeController.hitboxMagnitude = Config.HoverHeight + 40
                if typeof(activeController.attack) == "function" then
                    activeController:attack()
                end
            end
        end)
    end

    pcall(function()
        VU:CaptureController()
        VU:Button1Down(Vector2.new(1280, 672))
        VU:Button1Up(Vector2.new(1280, 672))
    end)
end

-- ================= ISLAND ENTRANCE & TRAVEL =================

local function EnsureIsland(stage)
    local entranceFrom = stage[8]
    local entranceTo   = stage[9]

    if not entranceFrom or not entranceTo then
        -- Stage di luar Fishman Island tapi avatar masih di sana: keluar lewat portal dulu
        -- (kalau tidak, avatar terbang +-60.000 studs lewat laut)
        local _, _, curRoot = GetCharacter()
        if curRoot and curRoot.Position.X > 30000 and stage[6].Position.X < 30000 then
            SetStatus("Leaving Fishman Island...")
            pcall(function()
                CommF:InvokeServer("requestEntrance", FISHMAN_FROM.Position)
            end)
            task.wait(1.0)

            local _, _, afterRoot = GetCharacter()
            if afterRoot and afterRoot.Position.X > 30000 then
                if not MoveTo(CFrame.new(FISHMAN_TO)) then
                    return false
                end
                pcall(function()
                    CommF:InvokeServer("requestEntrance", FISHMAN_FROM.Position)
                end)
                task.wait(1.0)
            end
        end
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
    task.wait(0.8)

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
        task.wait(1.2)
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
        SetStatus(string.format("Finding %s (%d/%d)", stage[3], QuestCurrentCount, QuestRequiredCount))

        local nodes = GetSpawnNodes(stage)
        if os.clock() - LastSpawnPatrolAt > 2.2 then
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
        return
    end

    -- Posisi melayang di atas NPC, tingginya mengikuti Config.HoverHeight
    local mobPos = mobRoot.Position
    local hoverPos = Vector3.new(mobPos.X, mobPos.Y + Config.HoverHeight, mobPos.Z)
    local hoverCF = SafeUprightCF(hoverPos)

    local distToHover = (root.Position - hoverPos).Magnitude

    if distToHover > 22 then
        SetStatus(string.format("Moving to %s (%d/%d)", stage[3], QuestCurrentCount, QuestRequiredCount))
        MoveTo(hoverCF, function()
            if not Running or not Alive then return true end
            if not mob.Parent or mobHum.Health <= 0 then return true end
            local _, _, r = GetCharacter()
            if r and (r.Position - mobRoot.Position).Magnitude <= (Config.HoverHeight + 15) then
                return true
            end
            return false
        end)
    end

    char, hum, root = GetCharacter()
    if not root or not mob.Parent or mobHum.Health <= 0 then
        CurrentMob = nil
        return
    end

    CancelMove()
    EnableStabilizer(root)

    local latestMobPos = mobRoot.Position
    local lockCF = SafeUprightCF(Vector3.new(latestMobPos.X, latestMobPos.Y + Config.HoverHeight, latestMobPos.Z))
    if IsValidCFrame(lockCF) then
        root.CFrame = lockCF
    end

    BringNearbyMobs(stage[3], latestMobPos)
    weapon = EquipWeapon(char, hum)
    FireAttackOnce(char, root, weapon)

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

    -- Always allocate stat points strictly to Melee
    ProcessAutoStats()

    if level >= 700 then
        SetStatus("Level 700 reached! First Sea Completed.")
        CancelMove()
        DisableStabilizer()
        Running = false
        Toggle.Text = "START AUTO FARM"
        Toggle.BackgroundColor3 = Theme.Red
        UpdateStatusDots()
        return
    end

    local char, hum, root = GetCharacter()
    if not root then
        DisableStabilizer()
        SetStatus("Waiting character spawn...")
        return
    end

    local questVisible, questText, curKills, reqKills = ReadQuestProgress(LockedStage)

    -- =========================================================================
    -- STATE 1: IDLE (Select Stage & Adopt or Start Quest)
    -- =========================================================================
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
            -- Sudah ada quest aktif. Kalau quest itu untuk NPC lain (mis. quest lama), ikuti quest tersebut
            -- sampai selesai, daripada farm NPC yang salah tanpa progres.
            if QuestTextConflictsWithStage(questText, desiredStage) then
                local activeStage = FindStageByQuestText(questText)
                if activeStage then
                    LockedStage = activeStage
                    QuestRequiredCount = reqKills or activeStage[10] or 8
                    TargetLabel.Text = "Target: " .. LockedStage[3]
                end
            end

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

    -- =========================================================================
    -- STATE 2: TAKING_QUEST (Move to Quest Giver, Settle, Invoke StartQuest)
    -- =========================================================================
    if QuestState == "TAKING_QUEST" then
        if questVisible then
            if QuestTextConflictsWithStage(questText, LockedStage) then
                LockedStage = FindStageByQuestText(questText) or LockedStage
                TargetLabel.Text = "Target: " .. LockedStage[3]
            end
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
        InvalidateQuestCache()
        QuestStartAttempts = 1
        NextQuestRetryAt = os.clock() + (Config.QuestVerifyWindow / math.max(Config.QuestStartRetries, 1))
        QuestVerifyDeadline = os.clock() + Config.QuestVerifyWindow
        QuestState = "VERIFYING_QUEST"
        return
    end

    -- =========================================================================
    -- STATE 3: VERIFYING_QUEST (Check All ScreenGuis OR Transition via Hybrid Tracker)
    -- =========================================================================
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

        -- Retry StartQuest kalau UI belum muncul (kadang request pertama tidak diterima server)
        if QuestStartAttempts < Config.QuestStartRetries
            and os.clock() >= NextQuestRetryAt
            and os.clock() < QuestVerifyDeadline then
            QuestStartAttempts += 1
            NextQuestRetryAt = os.clock() + (Config.QuestVerifyWindow / math.max(Config.QuestStartRetries, 1))
            InvalidateQuestCache()
            SetStatus(string.format("Retry quest (%d/%d)...", QuestStartAttempts, Config.QuestStartRetries))
            pcall(function()
                CommF:InvokeServer("StartQuest", LockedStage[4], LockedStage[5])
            end)
            return
        end

        -- Seamless Non-Blocking Transition:
        -- If the player's UI uses a hidden/minimal container not exposed in standard frames after 0.9s,
        -- do NOT freeze at the Quest NPC! Lock the stage's exact target count and transition to FARMING.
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

    -- =========================================================================
    -- STATE 4: FARMING (Farm Target NPCs & Track Progress Until 100% Completed)
    -- =========================================================================
    if QuestState == "FARMING" then
        questVisible, _, curKills, reqKills = ReadQuestProgress(LockedStage)

        if questVisible then
            UIWasConfirmedVisible = true
            QuestCurrentCount = math.max(curKills or 0, LocalKillCount)
            if reqKills and reqKills > 0 then
                QuestRequiredCount = reqKills
            end
        else
            -- If UI was confirmed visible earlier and now closed -> server completed the quest!
            if UIWasConfirmedVisible then
                QuestCompletionStartedAt = os.clock()
                QuestState = "VERIFYING_COMPLETION"
                SetStatus("Quest completed! Verifying...")
                return
            end

            -- Fallback Hybrid Kill Tracker mode (when UI frame is hidden/minimal)
            QuestCurrentCount = LocalKillCount
            if QuestRequiredCount <= 0 then
                QuestRequiredCount = LockedStage[10] or 8
            end

            if QuestCurrentCount >= QuestRequiredCount then
                QuestCompletionStartedAt = os.clock()
                QuestState = "VERIFYING_COMPLETION"
                SetStatus("All target NPCs defeated! Completing...")
                return
            end
        end

        -- Watchdog anti-macet: kalau tidak ada progres kill terlalu lama, reset & ambil quest ulang
        if LastProgressAt == 0 or QuestCurrentCount ~= LastProgressValue then
            LastProgressAt = os.clock()
            LastProgressValue = QuestCurrentCount
        elseif os.clock() - LastProgressAt > Config.StuckTimeout then
            SetStatus("Macet tanpa progres, reset quest...")
            AbandonQuest()
            ResetQuestFSM()
            return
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

    -- =========================================================================
    -- STATE 5: VERIFYING_COMPLETION (Confirm Quest Completed Before Next Quest)
    -- =========================================================================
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
        local interval = Config.FastAttack and Config.AttackInterval or 0.28
        task.wait(interval)

        if Running and QuestState == "FARMING" and CurrentMob and CurrentMob.Parent then
            pcall(function()
                local char, hum, root = GetCharacter()
                local mobHum = CurrentMob:FindFirstChildOfClass("Humanoid")
                local mobRoot = CurrentMob:FindFirstChild("HumanoidRootPart")

                if char and hum and root and mobHum and mobRoot and mobHum.Health > 0 then
                    -- Batas jarak serang mengikuti ketinggian avatar
                    if (root.Position - mobRoot.Position).Magnitude <= (Config.HoverHeight + 30) then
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

-- Dragging untuk Main Panel & Floating Toggle Button (Support PC & Mobile)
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

-- Shortcut keyboard PC untuk buka/tutup UI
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

    if UISInputChangedConn then
        UISInputChangedConn:Disconnect()
        UISInputChangedConn = nil
    end
    if UISInputBeganConn then
        UISInputBeganConn:Disconnect()
        UISInputBeganConn = nil
    end
    if IdledConn then
        IdledConn:Disconnect()
        IdledConn = nil
    end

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
        task.wait(0.08)

        if Running then
            local ok, err = pcall(Step)
            if not ok then
                SetStatus("Error - check console")
                warn("[TineHub] " .. tostring(err))
            end
        end
    end
end)

print("[TineHub] First Sea 1-700 Auto Farm loaded (v2: bugfix + speed)")
