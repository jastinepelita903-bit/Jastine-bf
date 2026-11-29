--[[
    TINE HUB - BLOX FRUITS AUTO LEVEL (SEA 1, SEA 2 & SEA 3: LV 1-2800) [V12.1 SKYLANDS FULL ANTI-STUCK & QUEST FIX]
    Single File | < 25 Top-Level Locals (Fixes Luau 200-Local Limit) | Pure-ASCII String Safety
    Modern Glass UI with Animated Switches | Weapon (Melee/Sword) | Auto Stats (Melee/Sword/OFF)
    Fishman Whirlpool Entry & Lv450 Auto-Respawn | Skylands Lv450 Anti-Stuck | Network-Owner BringMob
    Auto Sea 2 Quest | Auto Sea 3 Quest | Full Sea 1/2/3 Quest DB | Redeem All Codes

    BUILD / COORDINATE NOTE:
    Koordinat CFrame di Config & tabel SeaDB bersifat update-dependent (terutama jika ada map rework).
    Script otomatis memakai live posisi NPC (workspace.NPCs) & live spawn (workspace._WorldOrigin.EnemySpawns)
    saat berada di area pulau. Untuk verifikasi koordinat manual in-game, jalankan di console executor:
        print(game.Players.LocalPlayer.Character.HumanoidRootPart.CFrame)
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
local env = (typeof(getgenv) == "function" and getgenv()) or _G

if env.BFAutoFarmStop then
    pcall(env.BFAutoFarmStop)
end

-- ================= CONFIGURATION =================

local Config = {
    PlaceIds = {
        Sea1 = { 2753915549, 85211729168715 },
        Sea2 = { 4442272183, 79091703265657 },
        Sea3 = { 7449423635, 100117331123089 },
    },

    MaxLevel = {
        Sea1 = 700,
        Sea2 = 1500,
        Sea3 = 2800, -- Normal quest grinding cap (ubah ke 3000 untuk Island Secrets)
    },

    Team = "Pirates",
    WeaponType = "Melee",      -- "Melee" / "Sword"
    AutoStatsMode = "Melee",   -- "Melee" / "Sword" / "OFF"
    MaxStatLevel = 2800,

    TweenSpeed = 245,          -- Safe cruise speed anti-rubberband Blox Fruits (Heartbeat Stepper)
    SkyEntranceCooldown = 4.0, -- Cooldown portal Skylands Lower/Upper Entrance

    HoverHeight = 16,
    HoverMin = 5,
    HoverMax = 40,
    HoverStep = 5,

    BringMobRadius = 230,
    MaxHitBatch = 10,
    StuckResyncDelay = 1.6,
    StuckSkipDelay = 3.4,
    StuckBlacklistTime = 8.0,
    Sea3ShortcutCooldown = 6.0,

    FastAttack = true,
    BringMob = true,
    AutoHaki = true,
    AutoNextSea = true,

    AttackInterval = 0.04,
    HakiInterval = 8.0,
    StatInterval = 1.0,
    SimRadiusInterval = 1.0,
    QuestProgressPollTTL = 1.5,

    QuestSettleDelay = 0.18,
    QuestVerifyWindow = 1.40,
    MaxQuestTakeRetries = 3,
    QuestCompleteDelay = 0.12,
    NoMobRecoveryTime = 6.5,
    MoveStallInterval = 0.65,

    StartMinimized = false,
    ToggleKey = Enum.KeyCode.RightShift,

    -- Sea 1 Portal & Underwater City (Fishman Island Lv 375-449) [VERIFY IN-GAME if map reworked]
    Sea1Portals = {
        WhirlpoolHoverCF   = CFrame.new(3864.6884765625, 18.0, -1926.214111328125),
        WhirlpoolCenterCF  = CFrame.new(3864.6884765625, 5.5, -1926.214111328125),
        WhirlpoolDiveCF    = CFrame.new(3864.6884765625, -2.5, -1926.214111328125),
        FishmanEntranceVec = Vector3.new(61163.8515625, 11.6796875, 1819.7841796875),
        FishmanExitVec     = Vector3.new(3864.6884765625, 6.7370100021362305, -1926.214111328125),
        FishmanExitCF      = CFrame.new(61163.8515625, 11.6796875, 1819.7841796875),
        FishmanXThreshold  = 40000,
        AutoRespawnOnExit  = true,
        SkyUpperInVec      = Vector3.new(-7894.61767578125, 5547.1416015625, -380.29119873046875),
        SkyUpperOutVec     = Vector3.new(-4607.82275390625, 872.54248046875, -1667.556884765625),
        SkyFromCF          = CFrame.new(-4607.82275390625, 872.54248046875, -1667.556884765625),
    },

    -- Sea 2 Unlock Quest (Sea 1, Lv 700+) [VERIFY IN-GAME]
    Sea2Unlock = {
        DetectiveCF = CFrame.new(4849.29883, 5.65138149, 719.611877),
        IceDoorCF   = CFrame.new(1347.7124, 37.3751602, -1325.6488),
        IceBossWait = CFrame.new(1347.7124, 52.0, -1325.6488),
        BossName    = "Ice Admiral",
    },

    -- Sea 3 Unlock Quest (Sea 2, Lv 1500+: Bartilo + Don Swan + Rip Indra) [VERIFY IN-GAME]
    Sea3Unlock = {
        BartiloCF           = CFrame.new(-456.28952, 73.0200958, 299.895966),
        SwanPirateAreaCF    = CFrame.new(970, 121, 1217),
        JeremyCF            = CFrame.new(2173, 449, 853),
        ColosseumCF         = CFrame.new(-1836, 45, 1360),
        TrevorCF            = CFrame.new(-379, 73, 290),
        SwanRoomPortal      = Vector3.new(2284.912109375, 15.152046203613281, 905.48291015625),
        SwanRoomExit        = Vector3.new(-288.46246337890625, 306.130615234375, 597.9988403320312),
        DonSwanCF           = CFrame.new(2288.802, 15.187, 863.034),
        KingRedHeadCF       = CFrame.new(-1926.322, 11.830, 1738.309),
        MrCaptainCF         = CFrame.new(-2075, 38, -508),
        RipIndraWaitCF      = CFrame.new(-1926.322, 30.0, 1738.309),
        ColosseumPlateOrder = { "Y", "Z", "X", "N", "M", "B", "C", "F" },
    },

    -- Sea 2 Portals
    Sea2Portals = {
        CursedShipIn   = Vector3.new(923, 126, 32852),
        CursedShipOut  = Vector3.new(-6509, 83, -133),
        CursedShipDoor = CFrame.new(-6509, 83, -133),
    },

    -- Sea 3 Portals [VERIFY IN-GAME]
    Sea3Portals = {
        CastleOnSea   = Vector3.new(-5075, 314, -3150),
        HydraIsland   = Vector3.new(5749, 611, -276),
        Mansion       = Vector3.new(-12463, 374, -7551),
        SubmergedFrom = CFrame.new(-16269, 25, 1372),
        SubmergedTo   = Vector3.new(10880, -2060, 9200),
    },

    RedeemCodes = {
        -- 2x EXP Boost
        "EASTEREXP", "SUB2GAMERROBOT_EXP1", "Sub2Fer999", "Enyu_is_Pro",
        "JCWK", "Starcodeheo", "Magicbus", "kittgaming", "Sub2CaptainMaui",
        "Sub2OfficialNoobie", "TheGreatAce", "Sub2NoobMaster123", "Sub2Daigrock",
        "Axiore", "StrawHatMaine", "TantaiGaming", "Bluxxy",
        -- Stat Refund
        "KITT_RESET", "Sub2UncleKizaru", "SUB2GAMERROBOT_RESET1",
        -- Misc / Money / Title
        "fudd10_v2", "Fudd10", "Chandler", "Bignews",
    },
}

-- ================= CONSOLIDATED STATE, CONNECTIONS & CACHES =================
-- Semua variabel dikelompokkan dalam tabel agar top-level locals selalu < 25 (bebas limit 200 Luau!)

local State = {
    CurrentSea = 0,
    Running = true,
    Alive = true,
    MainLoopStarted = false,
    InitErrorReason = nil,
    IsUIOpen = not Config.StartMinimized,
    IsRedeemingCodes = false,

    QuestState = "IDLE",
    LockedStage = nil,
    CurrentMob = nil,
    BringAnchorPos = nil,
    BringTargetName = nil,

    QuestCurrentCount = 0,
    QuestRequiredCount = 0,
    LocalKillCount = 0,
    UIWasConfirmedVisible = false,
    CountedDeadMobs = {},

    QuestVerifyDeadline = 0,
    QuestVerifyRetried = false,
    QuestTakeFailures = 0,
    QuestCompletionStartedAt = 0,
    LastMobSeenAt = 0,
    SpawnPatrolIndex = 1,
    LastSpawnPatrolAt = 0,

    NextHakiAt = 0,
    NextStatAt = 0,
    NextSimRadiusAt = 0,
    LastAttackAt = 0,
    LastFishmanRespawnAt = 0,
    NextCombatRetryAt = 0,
    NextNetResolveAt = 0,
    NextSea3ShortcutAt = 0,
    NextSkyEntranceAt = 0,
    MoveActive = false,

    ActiveTween = nil,
    StabilizerBV = nil,
    UIAnimTween = nil,

    CommF = nil,
    RedeemRemote = nil,
    NetRegisterAttack = nil,
    NetRegisterHit = nil,

    TargetTrack = { mob = nil, lastHp = 0, lastDamageAt = 0, resyncTried = false },
    NoBringMobs = {},
    StuckMobBlacklist = {},
    EngagedMobs = {},

    SpawnNodesCache = {},
    CombatController = nil,
    CachedChar = nil,
    CachedCharParts = {},

    Sea2Cache = { fetchedAt = 0, prog = nil, okDress = false, dressFlag = nil },
    Sea3Cache = {
        fetchedAt = 0,
        okZCheck = false, zCheck = nil,
        okZTable = false, zProg = nil,
        okBart = false, bartStatus = nil,
        okTrevor = false, trevorRes = nil,
    },
}

local Conn = {
    Noclip = nil,
    SimRadius = nil,
    DeathMonitor = nil,
    BringMob = nil,
    CharAdded = nil,
    CharDescAdd = nil,
    CharDescRem = nil,
    UISChanged = nil,
    UISBegan = nil,
    Idled = nil,
}

local UI = {}
local Core = {}

local KnownMeleeNames = {
    ["combat"] = true, ["black leg"] = true, ["electro"] = true,
    ["water kung fu"] = true, ["dragon breath"] = true, ["superhuman"] = true,
    ["death step"] = true, ["sharkman karate"] = true, ["electric claw"] = true,
    ["dragon talon"] = true, ["godhuman"] = true, ["sanguine art"] = true,
}

-- Pure ASCII runtime construction of UTF-8 right single quotation mark (U+2019)
local CURLY_APOSTROPHE = string.char(226, 128, 153)

-- ================= SEA DETECTION =================

function Core.TableContains(tbl, val)
    for _, v in ipairs(tbl) do
        if v == val then return true end
    end
    return false
end

function Core.DetectCurrentSea()
    local pid = game.PlaceId
    if Core.TableContains(Config.PlaceIds.Sea1, pid) then
        return 1
    elseif Core.TableContains(Config.PlaceIds.Sea2, pid) then
        return 2
    elseif Core.TableContains(Config.PlaceIds.Sea3, pid) then
        return 3
    end

    local origin = workspace:FindFirstChild("_WorldOrigin")
    local locs = origin and origin:FindFirstChild("Locations")
    local map = workspace:FindFirstChild("Map")

    local function HasLoc(name)
        return (locs and locs:FindFirstChild(name) ~= nil)
            or (map and map:FindFirstChild(name) ~= nil)
    end

    if HasLoc("Kingdom of Rose") or HasLoc("Green Zone") or HasLoc("Graveyard") or HasLoc("Dressrosa") then
        return 2
    elseif HasLoc("Port Town") or HasLoc("Floating Turtle") or HasLoc("Hydra Island") or HasLoc("Castle on the Sea") then
        return 3
    elseif HasLoc("Jungle") or HasLoc("Middle Town") or HasLoc("Pirate Starter") or HasLoc("Marine Starter") then
        return 1
    end
    return 0
end

State.CurrentSea = Core.DetectCurrentSea()

function Core.InvalidateSeaProgressCache()
    State.Sea2Cache.fetchedAt = 0
    State.Sea3Cache.fetchedAt = 0
end

-- ================= MODERN GLASSMORPHIC UI =================

local Theme = {
    Bg         = Color3.fromRGB(11, 14, 22),
    Surface    = Color3.fromRGB(18, 23, 35),
    SurfaceAlt = Color3.fromRGB(25, 32, 48),
    SurfaceHi  = Color3.fromRGB(34, 43, 64),
    Border     = Color3.fromRGB(46, 59, 86),
    Accent     = Color3.fromRGB(14, 165, 233),
    AccentDark = Color3.fromRGB(37, 99, 235),
    Emerald    = Color3.fromRGB(16, 185, 129),
    EmeraldDim = Color3.fromRGB(15, 118, 86),
    Rose       = Color3.fromRGB(225, 58, 76),
    RoseDim    = Color3.fromRGB(159, 34, 52),
    Amber      = Color3.fromRGB(217, 138, 28),
    Violet     = Color3.fromRGB(124, 77, 235),
    VioletDim  = Color3.fromRGB(88, 52, 186),
    Muted      = Color3.fromRGB(55, 65, 85),
    Knob       = Color3.fromRGB(245, 248, 255),
    Text       = Color3.fromRGB(241, 245, 252),
    SubText    = Color3.fromRGB(148, 163, 188),
}

function UI.GetSeaBadgeText()
    if State.CurrentSea == 1 then return "SEA 1"
    elseif State.CurrentSea == 2 then return "SEA 2"
    elseif State.CurrentSea == 3 then return "SEA 3"
    end
    return "SYNC"
end

function UI.GetNextSeaLabel()
    if State.CurrentSea == 1 then return "Auto Sea 2"
    elseif State.CurrentSea == 2 then return "Auto Sea 3"
    end
    return "Auto Next Sea"
end

function UI.Build()
    local gui = Instance.new("ScreenGui")
    gui.Name = "TineHub_AutoFarm"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 999
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

    local parent
    pcall(function()
        if typeof(gethui) == "function" then
            parent = gethui()
        end
    end)
    gui.Parent = parent or LP:WaitForChild("PlayerGui")
    UI.Gui = gui

    -- Helper makers
    local function Corner(obj, px)
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, px)
        c.Parent = obj
        return c
    end

    local function Stroke(obj, color, thickness, trans)
        local s = Instance.new("UIStroke")
        s.Color = color or Theme.Border
        s.Thickness = thickness or 1
        s.Transparency = trans or 0
        s.Parent = obj
        return s
    end

    local function Grad(obj, c0, c1, rot)
        local g = Instance.new("UIGradient")
        g.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, c0),
            ColorSequenceKeypoint.new(1, c1),
        })
        g.Rotation = rot or 0
        g.Parent = obj
        return g
    end

    -- 1. Floating Pill Toggle (Pojok Kiri Atas, Draggable PC/Mobile)
    local floatBtn = Instance.new("TextButton")
    floatBtn.Name = "ToggleHubButton"
    floatBtn.Size = UDim2.new(0, 128, 0, 36)
    floatBtn.Position = UDim2.new(0, 14, 0, 70)
    floatBtn.BackgroundColor3 = Theme.Bg
    floatBtn.BackgroundTransparency = 0.06
    floatBtn.BorderSizePixel = 0
    floatBtn.AutoButtonColor = false
    floatBtn.Text = ""
    floatBtn.Parent = gui
    Corner(floatBtn, 18)
    Stroke(floatBtn, Theme.Accent, 1.5, 0.15)
    UI.FloatBtn = floatBtn

    local floatGlow = Instance.new("Frame")
    floatGlow.Size = UDim2.new(0, 10, 0, 10)
    floatGlow.Position = UDim2.new(0, 13, 0.5, -5)
    floatGlow.BackgroundColor3 = Theme.Emerald
    floatGlow.BorderSizePixel = 0
    floatGlow.Parent = floatBtn
    Corner(floatGlow, 5)
    UI.FloatDot = floatGlow

    local floatTxt = Instance.new("TextLabel")
    floatTxt.Size = UDim2.new(1, -32, 1, 0)
    floatTxt.Position = UDim2.new(0, 29, 0, 0)
    floatTxt.BackgroundTransparency = 1
    floatTxt.TextColor3 = Theme.Text
    floatTxt.Font = Enum.Font.GothamBold
    floatTxt.TextSize = 11
    floatTxt.TextXAlignment = Enum.TextXAlignment.Left
    floatTxt.Text = State.IsUIOpen and "TINE HUB  v12" or "TINE HUB  ▸"
    floatTxt.Parent = floatBtn
    UI.FloatText = floatTxt

    -- 2. Main Panel (306 x 426, Glassmorphic Midnight)
    local main = Instance.new("Frame")
    main.Name = "MainPanel"
    main.Size = UDim2.new(0, 306, 0, 426)
    main.Position = UDim2.new(0, 14, 0, 114)
    main.BackgroundColor3 = Theme.Bg
    main.BackgroundTransparency = 0.04
    main.BorderSizePixel = 0
    main.Active = true
    main.Visible = State.IsUIOpen
    main.ClipsDescendants = true
    main.Parent = gui
    Corner(main, 14)
    Stroke(main, Theme.Accent, 1.5, 0.25)
    UI.Main = main

    local mainScale = Instance.new("UIScale")
    mainScale.Scale = State.IsUIOpen and 1 or 0.92
    mainScale.Parent = main
    UI.MainScale = mainScale

    -- Header Bar
    local header = Instance.new("Frame")
    header.Size = UDim2.new(1, 0, 0, 42)
    header.BackgroundColor3 = Theme.AccentDark
    header.BorderSizePixel = 0
    header.Parent = main
    Corner(header, 14)
    Grad(header, Color3.fromRGB(14, 132, 212), Color3.fromRGB(28, 63, 148), 18)
    UI.Header = header

    local hMask = Instance.new("Frame")
    hMask.Size = UDim2.new(1, 0, 0, 12)
    hMask.Position = UDim2.new(0, 0, 1, -12)
    hMask.BackgroundColor3 = Color3.fromRGB(21, 96, 178)
    hMask.BorderSizePixel = 0
    hMask.ZIndex = 0
    hMask.Parent = header

    local statusDot = Instance.new("Frame")
    statusDot.Size = UDim2.new(0, 9, 0, 9)
    statusDot.Position = UDim2.new(0, 13, 0.5, -4)
    statusDot.BackgroundColor3 = Theme.Emerald
    statusDot.BorderSizePixel = 0
    statusDot.Parent = header
    Corner(statusDot, 5)
    UI.StatusDot = statusDot

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(0, 130, 1, 0)
    title.Position = UDim2.new(0, 29, 0, 0)
    title.BackgroundTransparency = 1
    title.Text = "TINE HUB"
    title.TextColor3 = Color3.new(1, 1, 1)
    title.Font = Enum.Font.GothamBlack
    title.TextSize = 13
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = header

    local seaPill = Instance.new("TextLabel")
    seaPill.Size = UDim2.new(0, 56, 0, 20)
    seaPill.Position = UDim2.new(0, 108, 0.5, -10)
    seaPill.BackgroundColor3 = Color3.fromRGB(8, 28, 58)
    seaPill.BackgroundTransparency = 0.2
    seaPill.TextColor3 = Color3.fromRGB(125, 224, 255)
    seaPill.Font = Enum.Font.GothamBold
    seaPill.TextSize = 10
    seaPill.Text = UI.GetSeaBadgeText()
    seaPill.Parent = header
    Corner(seaPill, 10)
    Stroke(seaPill, Color3.fromRGB(80, 195, 255), 1, 0.4)
    UI.SeaPill = seaPill

    local minBtn = Instance.new("TextButton")
    minBtn.Size = UDim2.new(0, 26, 0, 26)
    minBtn.Position = UDim2.new(1, -35, 0.5, -13)
    minBtn.BackgroundColor3 = Color3.fromRGB(10, 30, 62)
    minBtn.BackgroundTransparency = 0.25
    minBtn.TextColor3 = Color3.new(1, 1, 1)
    minBtn.Font = Enum.Font.GothamBold
    minBtn.TextSize = 14
    minBtn.Text = "—"
    minBtn.Parent = header
    Corner(minBtn, 7)
    UI.MinBtn = minBtn

    -- 3. Telemetry Card (Level + Stat Pill + Target + Progress Bar + Live Status)
    local infoCard = Instance.new("Frame")
    infoCard.Size = UDim2.new(1, -20, 0, 118)
    infoCard.Position = UDim2.new(0, 10, 0, 50)
    infoCard.BackgroundColor3 = Theme.Surface
    infoCard.BorderSizePixel = 0
    infoCard.Parent = main
    Corner(infoCard, 10)
    Stroke(infoCard, Theme.Border, 1, 0.2)

    local lvLabel = Instance.new("TextLabel")
    lvLabel.Size = UDim2.new(0.55, -8, 0, 20)
    lvLabel.Position = UDim2.new(0, 10, 0, 7)
    lvLabel.BackgroundTransparency = 1
    lvLabel.TextColor3 = Theme.Text
    lvLabel.Font = Enum.Font.GothamBold
    lvLabel.TextSize = 12
    lvLabel.TextXAlignment = Enum.TextXAlignment.Left
    lvLabel.Text = "Lv. Loading..."
    lvLabel.Parent = infoCard
    UI.LevelLabel = lvLabel

    local statBadge = Instance.new("TextLabel")
    statBadge.Size = UDim2.new(0.45, -10, 0, 19)
    statBadge.Position = UDim2.new(0.55, 0, 0, 7)
    statBadge.BackgroundColor3 = Theme.SurfaceAlt
    statBadge.TextColor3 = Theme.SubText
    statBadge.Font = Enum.Font.GothamMedium
    statBadge.TextSize = 10
    statBadge.TextTruncate = Enum.TextTruncate.AtEnd
    statBadge.Text = "Stats: Melee"
    statBadge.Parent = infoCard
    Corner(statBadge, 6)
    UI.StatsLabel = statBadge

    local targetLbl = Instance.new("TextLabel")
    targetLbl.Size = UDim2.new(1, -20, 0, 17)
    targetLbl.Position = UDim2.new(0, 10, 0, 31)
    targetLbl.BackgroundTransparency = 1
    targetLbl.TextColor3 = Theme.SubText
    targetLbl.Font = Enum.Font.GothamMedium
    targetLbl.TextSize = 11
    targetLbl.TextXAlignment = Enum.TextXAlignment.Left
    targetLbl.TextTruncate = Enum.TextTruncate.AtEnd
    targetLbl.Text = "Target: None"
    targetLbl.Parent = infoCard
    UI.TargetLabel = targetLbl

    local progLbl = Instance.new("TextLabel")
    progLbl.Size = UDim2.new(1, -20, 0, 17)
    progLbl.Position = UDim2.new(0, 10, 0, 49)
    progLbl.BackgroundTransparency = 1
    progLbl.TextColor3 = Theme.Text
    progLbl.Font = Enum.Font.GothamBold
    progLbl.TextSize = 11
    progLbl.TextXAlignment = Enum.TextXAlignment.Left
    progLbl.TextTruncate = Enum.TextTruncate.AtEnd
    progLbl.Text = "Quest: None (0/0)"
    progLbl.Parent = infoCard
    UI.ProgressLabel = progLbl

    local barBg = Instance.new("Frame")
    barBg.Size = UDim2.new(1, -20, 0, 8)
    barBg.Position = UDim2.new(0, 10, 0, 70)
    barBg.BackgroundColor3 = Theme.SurfaceAlt
    barBg.BorderSizePixel = 0
    barBg.ClipsDescendants = true
    barBg.Parent = infoCard
    Corner(barBg, 4)

    local barFill = Instance.new("Frame")
    barFill.Size = UDim2.new(0, 0, 1, 0)
    barFill.BackgroundColor3 = Color3.new(1, 1, 1)
    barFill.BorderSizePixel = 0
    barFill.Parent = barBg
    Corner(barFill, 4)
    Grad(barFill, Theme.Accent, Theme.Emerald, 0)
    UI.ProgressFill = barFill

    local statusPill = Instance.new("Frame")
    statusPill.Size = UDim2.new(1, -20, 0, 24)
    statusPill.Position = UDim2.new(0, 10, 0, 86)
    statusPill.BackgroundColor3 = Theme.SurfaceAlt
    statusPill.BorderSizePixel = 0
    statusPill.Parent = infoCard
    Corner(statusPill, 6)

    local statusBarAccent = Instance.new("Frame")
    statusBarAccent.Size = UDim2.new(0, 3, 1, -8)
    statusBarAccent.Position = UDim2.new(0, 4, 0, 4)
    statusBarAccent.BackgroundColor3 = Theme.Accent
    statusBarAccent.BorderSizePixel = 0
    statusBarAccent.Parent = statusPill
    Corner(statusBarAccent, 2)

    local statusLbl = Instance.new("TextLabel")
    statusLbl.Size = UDim2.new(1, -18, 1, 0)
    statusLbl.Position = UDim2.new(0, 12, 0, 0)
    statusLbl.BackgroundTransparency = 1
    statusLbl.TextColor3 = Color3.fromRGB(165, 224, 255)
    statusLbl.Font = Enum.Font.GothamMedium
    statusLbl.TextSize = 10
    statusLbl.TextXAlignment = Enum.TextXAlignment.Left
    statusLbl.TextTruncate = Enum.TextTruncate.AtEnd
    statusLbl.Text = "Starting..."
    statusLbl.Parent = statusPill
    UI.StatusLabel = statusLbl

    -- 4. Hover Height Stepper Card
    local heightCard = Instance.new("Frame")
    heightCard.Size = UDim2.new(1, -20, 0, 34)
    heightCard.Position = UDim2.new(0, 10, 0, 176)
    heightCard.BackgroundColor3 = Theme.Surface
    heightCard.BorderSizePixel = 0
    heightCard.Parent = main
    Corner(heightCard, 9)
    Stroke(heightCard, Theme.Border, 1, 0.25)

    local hMinus = Instance.new("TextButton")
    hMinus.Size = UDim2.new(0, 36, 0, 24)
    hMinus.Position = UDim2.new(0, 5, 0.5, -12)
    hMinus.BackgroundColor3 = Theme.SurfaceAlt
    hMinus.TextColor3 = Theme.Text
    hMinus.Font = Enum.Font.GothamBold
    hMinus.TextSize = 15
    hMinus.Text = "-"
    hMinus.Parent = heightCard
    Corner(hMinus, 6)
    UI.HeightMinusBtn = hMinus

    local hLbl = Instance.new("TextLabel")
    hLbl.Size = UDim2.new(1, -92, 1, 0)
    hLbl.Position = UDim2.new(0, 46, 0, 0)
    hLbl.BackgroundTransparency = 1
    hLbl.TextColor3 = Theme.Text
    hLbl.Font = Enum.Font.GothamBold
    hLbl.TextSize = 11
    hLbl.Text = ""
    hLbl.Parent = heightCard
    UI.HeightLabel = hLbl

    local hPlus = Instance.new("TextButton")
    hPlus.Size = UDim2.new(0, 36, 0, 24)
    hPlus.Position = UDim2.new(1, -41, 0.5, -12)
    hPlus.BackgroundColor3 = Theme.SurfaceAlt
    hPlus.TextColor3 = Theme.Text
    hPlus.Font = Enum.Font.GothamBold
    hPlus.TextSize = 15
    hPlus.Text = "+"
    hPlus.Parent = heightCard
    Corner(hPlus, 6)
    UI.HeightPlusBtn = hPlus

    -- 5. Weapon & Auto-Stats Pill Selectors
    local wepBtn = Instance.new("TextButton")
    wepBtn.Size = UDim2.new(0.5, -14, 0, 32)
    wepBtn.Position = UDim2.new(0, 10, 0, 218)
    wepBtn.BackgroundColor3 = Theme.Surface
    wepBtn.TextColor3 = Theme.Text
    wepBtn.Font = Enum.Font.GothamBold
    wepBtn.TextSize = 11
    wepBtn.Text = "Weapon: " .. Config.WeaponType
    wepBtn.Parent = main
    Corner(wepBtn, 9)
    UI.WeaponStroke = Stroke(wepBtn, Theme.Accent, 1.3, 0.15)
    UI.WeaponBtn = wepBtn

    local statsBtn = Instance.new("TextButton")
    statsBtn.Size = UDim2.new(0.5, -14, 0, 32)
    statsBtn.Position = UDim2.new(0.5, 4, 0, 218)
    statsBtn.BackgroundColor3 = Theme.Surface
    statsBtn.TextColor3 = Theme.Text
    statsBtn.Font = Enum.Font.GothamBold
    statsBtn.TextSize = 11
    statsBtn.Text = "Stats: " .. Config.AutoStatsMode
    statsBtn.Parent = main
    Corner(statsBtn, 9)
    UI.StatsStroke = Stroke(statsBtn, Theme.Accent, 1.3, 0.15)
    UI.StatsBtn = statsBtn

    -- 6. 2x2 Modern Sliding Switch Grid (Fast Attack, Bring Mob, Auto Next Sea, Auto Haki)
    local function CreateSwitchCard(titleText, xScale, xOff, yPos, initialState)
        local card = Instance.new("TextButton")
        card.Size = UDim2.new(0.5, -14, 0, 34)
        card.Position = UDim2.new(xScale, xOff, 0, yPos)
        card.BackgroundColor3 = Theme.Surface
        card.BorderSizePixel = 0
        card.AutoButtonColor = false
        card.Text = ""
        card.Parent = main
        Corner(card, 9)
        local cStroke = Stroke(card, initialState and Theme.Emerald or Theme.Border, 1, initialState and 0.4 or 0.3)

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -48, 1, 0)
        lbl.Position = UDim2.new(0, 9, 0, 0)
        lbl.BackgroundTransparency = 1
        lbl.TextColor3 = Theme.Text
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 10
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextTruncate = Enum.TextTruncate.AtEnd
        lbl.Text = titleText
        lbl.Parent = card

        local track = Instance.new("Frame")
        track.Size = UDim2.new(0, 32, 0, 16)
        track.Position = UDim2.new(1, -39, 0.5, -8)
        track.BackgroundColor3 = initialState and Theme.Emerald or Theme.Muted
        track.BorderSizePixel = 0
        track.Parent = card
        Corner(track, 8)

        local knob = Instance.new("Frame")
        knob.Size = UDim2.new(0, 12, 0, 12)
        knob.Position = initialState and UDim2.new(1, -14, 0.5, -6) or UDim2.new(0, 2, 0.5, -6)
        knob.BackgroundColor3 = Theme.Knob
        knob.BorderSizePixel = 0
        knob.Parent = track
        Corner(knob, 6)

        local function SetVisual(on)
            local targetPos = on and UDim2.new(1, -14, 0.5, -6) or UDim2.new(0, 2, 0.5, -6)
            local targetCol = on and Theme.Emerald or Theme.Muted
            cStroke.Color = on and Theme.Emerald or Theme.Border
            cStroke.Transparency = on and 0.45 or 0.3
            pcall(function()
                TweenService:Create(knob, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = targetPos }):Play()
                TweenService:Create(track, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundColor3 = targetCol }):Play()
            end)
        end

        return { Button = card, Label = lbl, SetVisual = SetVisual }
    end

    UI.SwFastAtk  = CreateSwitchCard("Fast Attack", 0, 10, 258, Config.FastAttack)
    UI.SwBringMob = CreateSwitchCard("Bring Mob", 0.5, 4, 258, Config.BringMob)
    UI.SwNextSea  = CreateSwitchCard(UI.GetNextSeaLabel(), 0, 10, 298, Config.AutoNextSea)
    UI.SwHaki     = CreateSwitchCard("Auto Haki", 0.5, 4, 298, Config.AutoHaki)

    -- 7. Bottom Action Buttons (Redeem All Codes + Primary Start/Stop)
    local redeemBtn = Instance.new("TextButton")
    redeemBtn.Size = UDim2.new(0.44, -12, 0, 38)
    redeemBtn.Position = UDim2.new(0, 10, 0, 342)
    redeemBtn.BackgroundColor3 = Theme.Violet
    redeemBtn.TextColor3 = Color3.new(1, 1, 1)
    redeemBtn.Font = Enum.Font.GothamBold
    redeemBtn.TextSize = 11
    redeemBtn.Text = "Redeem Codes"
    redeemBtn.Parent = main
    Corner(redeemBtn, 10)
    Grad(redeemBtn, Theme.Violet, Theme.VioletDim, 90)
    UI.RedeemBtn = redeemBtn

    local toggleBtn = Instance.new("TextButton")
    toggleBtn.Size = UDim2.new(0.56, -14, 0, 38)
    toggleBtn.Position = UDim2.new(0.44, 4, 0, 342)
    toggleBtn.BackgroundColor3 = Theme.Emerald
    toggleBtn.TextColor3 = Color3.new(1, 1, 1)
    toggleBtn.Font = Enum.Font.GothamBlack
    toggleBtn.TextSize = 12
    toggleBtn.Text = "STOP FARM"
    toggleBtn.Parent = main
    Corner(toggleBtn, 10)
    UI.ToggleGrad = Grad(toggleBtn, Theme.Emerald, Theme.EmeraldDim, 90)
    UI.ToggleBtn = toggleBtn

    -- 8. Footer Telemetry Bar
    local footer = Instance.new("TextLabel")
    footer.Size = UDim2.new(1, -20, 0, 20)
    footer.Position = UDim2.new(0, 10, 0, 392)
    footer.BackgroundTransparency = 1
    footer.TextColor3 = Theme.SubText
    footer.Font = Enum.Font.GothamMedium
    footer.TextSize = 10
    footer.TextXAlignment = Enum.TextXAlignment.Center
    footer.TextTruncate = Enum.TextTruncate.AtEnd
    footer.Text = "SEA " .. tostring(State.CurrentSea) .. " | FSM: IDLE | [RightShift]"
    footer.Parent = main
    UI.FooterLabel = footer
end

UI.Build()

function UI.SyncToggleVisuals()
    local active = State.Running and State.Alive
    local dotCol = active and Theme.Emerald or Theme.Rose
    UI.FloatDot.BackgroundColor3 = dotCol
    UI.StatusDot.BackgroundColor3 = dotCol
    UI.ToggleBtn.Text = active and "STOP FARM" or "START FARM"
    UI.ToggleBtn.BackgroundColor3 = active and Theme.Emerald or Theme.Rose
    UI.ToggleGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, active and Theme.Emerald or Theme.Rose),
        ColorSequenceKeypoint.new(1, active and Theme.EmeraldDim or Theme.RoseDim),
    })
end

function UI.SetHoverHeight(val)
    val = math.clamp(val, Config.HoverMin, Config.HoverMax)
    Config.HoverHeight = val
    State.SpawnNodesCache = {}
    UI.HeightLabel.Text = string.format("Hover Height: %d studs", math.floor(val + 0.5))
end

function UI.SetUIOpen(open)
    State.IsUIOpen = open
    UI.FloatText.Text = open and "TINE HUB  v12" or "TINE HUB  ▸"

    if State.UIAnimTween then
        pcall(function() State.UIAnimTween:Cancel() end)
        State.UIAnimTween = nil
    end

    if open then
        UI.Main.Visible = true
        UI.MainScale.Scale = 0.92
        State.UIAnimTween = TweenService:Create(
            UI.MainScale,
            TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            { Scale = 1 }
        )
        State.UIAnimTween:Play()
    else
        State.UIAnimTween = TweenService:Create(
            UI.MainScale,
            TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
            { Scale = 0.92 }
        )
        State.UIAnimTween:Play()
        State.UIAnimTween.Completed:Once(function()
            if not State.IsUIOpen then
                UI.Main.Visible = false
            end
        end)
    end
end

function UI.UpdateProgressBar(cur, req)
    local ratio = 0
    if req and req > 0 then
        ratio = math.clamp((cur or 0) / req, 0, 1)
    end
    pcall(function()
        TweenService:Create(
            UI.ProgressFill,
            TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            { Size = UDim2.new(ratio, 0, 1, 0) }
        ):Play()
    end)
end

function UI.SetStatus(text)
    UI.StatusLabel.Text = text
    UI.FooterLabel.Text = string.format("SEA %d | %s | FSM: %s | [RightShift]", State.CurrentSea, Config.WeaponType, State.QuestState)
end

function UI.SetProgressText(text)
    UI.ProgressLabel.Text = "Quest: " .. text
    UI.FooterLabel.Text = string.format("SEA %d | %s | FSM: %s | [RightShift]", State.CurrentSea, Config.WeaponType, State.QuestState)
    UI.UpdateProgressBar(State.QuestCurrentCount, State.QuestRequiredCount)
end

UI.SetHoverHeight(Config.HoverHeight)
UI.SyncToggleVisuals()

-- ================= CHARACTER, PHYSICS & MOVEMENT =================

function Core.GetCharacter()
    local char = LP.Character
    if not char then return nil, nil, nil end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if hum and root and hum.Health > 0 then
        return char, hum, root
    end
    return nil, nil, nil
end

function Core.IsValidCFrame(cf)
    if typeof(cf) ~= "CFrame" then return false end
    local x, y, z, r00, _, _, _, r11, _, _, _, r22 = cf:GetComponents()
    if x ~= x or y ~= y or z ~= z then return false end
    if r00 ~= r00 or r11 ~= r11 or r22 ~= r22 then return false end
    return true
end

function Core.SafeUprightCF(pos)
    return CFrame.new(pos.X, pos.Y, pos.Z)
end

function Core.EnableStabilizer(root)
    if not root or not root.Parent then return end
    local char = root.Parent
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        pcall(function()
            if hum.Sit then hum.Sit = false end
            if hum.PlatformStand then hum.PlatformStand = false end
        end)
    end
    if not State.StabilizerBV or State.StabilizerBV.Parent ~= root then
        if State.StabilizerBV then
            pcall(function() State.StabilizerBV:Destroy() end)
        end
        local bv = Instance.new("BodyVelocity")
        bv.Name = "TineHubStabilizerBV"
        bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
        bv.Velocity = Vector3.zero
        bv.Parent = root
        State.StabilizerBV = bv
    else
        State.StabilizerBV.Velocity = Vector3.zero
    end
    pcall(function()
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
    end)
end

function Core.DisableStabilizer()
    if State.StabilizerBV then
        pcall(function() State.StabilizerBV:Destroy() end)
        State.StabilizerBV = nil
    end
end

function Core.RestoreCharacterPhysics()
    local char = LP.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        pcall(function()
            hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
            hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
        end)
    end
    for _, name in ipairs({ "HumanoidRootPart", "Torso", "UpperTorso", "LowerTorso", "Head" }) do
        local p = char:FindFirstChild(name)
        if p and p:IsA("BasePart") then
            pcall(function() p.CanCollide = true end)
        end
    end
end

function Core.CancelMove()
    State.MoveActive = false
    if State.ActiveTween then
        pcall(function() State.ActiveTween:Cancel() end)
        State.ActiveTween = nil
    end
end

function Core.StopFarmWithMessage(msg)
    State.Running = false
    Core.CancelMove()
    Core.DisableStabilizer()
    Core.RestoreCharacterPhysics()
    State.BringAnchorPos = nil
    State.BringTargetName = nil
    State.CurrentMob = nil
    UI.SyncToggleVisuals()
    UI.SetStatus(msg)
end

function Core.RequestStreamNear(pos)
    if not pos then return end
    task.spawn(function()
        pcall(function()
            if typeof(LP.RequestStreamAroundAsync) == "function" then
                LP:RequestStreamAroundAsync(pos)
            end
        end)
    end)
end

-- Audit Fix (V12): Rubberband-Proof Heartbeat Incremental CFrame Stepper
-- Menggantikan TweenService agar saat server anti-cheat Blox Fruits menarik balik posisi (terutama di Skylands),
-- avatar langsung lanjut meluncur halus dari posisi server aktual tanpa lonjakan teleport yang memicu stuck permanen!
function Core.MoveTo(targetCF, cancelCheck, statusLabel)
    local _, _, root = Core.GetCharacter()
    if not root then return false end

    local targetPos = targetCF.Position
    local cleanCF = Core.SafeUprightCF(targetPos)
    if not Core.IsValidCFrame(cleanCF) then
        return false
    end

    local startDist = (root.Position - targetPos).Magnitude
    if startDist <= 10 then
        Core.CancelMove()
        Core.EnableStabilizer(root)
        root.CFrame = cleanCF
        return true
    end

    if startDist > 200 then
        Core.RequestStreamNear(targetPos)
    end

    Core.CancelMove()
    State.MoveActive = true

    local speed = Config.TweenSpeed
    local rubberbandHits = 0
    local stallHits = 0
    local lastUiAt = 0
    local prevPos = root.Position
    local stallCheckAt = os.clock()
    local stallCheckDist = startDist
    local maxDuration = math.clamp((startDist / 135) + 15, 10, 95)
    local moveDeadline = os.clock() + maxDuration

    while State.Alive and State.Running and State.MoveActive do
        local dt = RunService.Heartbeat:Wait()
        local now = os.clock()
        if now >= moveDeadline then
            break
        end

        local _, _, curRoot = Core.GetCharacter()
        if curRoot ~= root or not curRoot then
            State.MoveActive = false
            return false
        end

        if cancelCheck and cancelCheck() then
            State.MoveActive = false
            return false
        end

        Core.EnableStabilizer(curRoot)

        local curPos = curRoot.Position
        local delta = targetPos - curPos
        local dist = delta.Magnitude

        if dist <= 10 then
            curRoot.CFrame = cleanCF
            State.MoveActive = false
            return true
        end

        -- Deteksi jika server menarik balik posisi (rubberband) dan biarkan posisi server settle sejenak
        local clampedDt = math.clamp(dt, 0.005, 0.05)
        local expectedStep = speed * clampedDt
        local jumpedBack = (curPos - prevPos).Magnitude > (expectedStep + 35) and dist > (stallCheckDist - 5)
        if jumpedBack then
            rubberbandHits += 1
            speed = math.max(150, speed - 35)
            task.wait(0.18)
            local _, _, postRoot = Core.GetCharacter()
            if not postRoot or postRoot ~= root then
                State.MoveActive = false
                return false
            end
            prevPos = postRoot.Position
            stallCheckAt = os.clock()
            stallCheckDist = (targetPos - prevPos).Magnitude
            if rubberbandHits >= 6 then
                State.MoveActive = false
                return false
            end
            continue
        end

        local isPaused = false
        pcall(function() isPaused = LP.GameplayPaused end)
        if not isPaused then
            -- Perlambat sedikit saat menanjak/menurun curam (Skylands) agar tidak memicu anti-cheat
            local effectiveSpeed = speed
            if math.abs(delta.Y) > 120 and (math.abs(delta.Y) / dist) > 0.45 then
                effectiveSpeed = math.min(speed, 215)
            end
            local stepLen = math.min(dist, effectiveSpeed * clampedDt)
            local nextPos = curPos + (delta / dist) * stepLen
            curRoot.CFrame = Core.SafeUprightCF(nextPos)
            prevPos = nextPos

            if statusLabel and (now - lastUiAt) >= 0.2 then
                lastUiAt = now
                UI.SetStatus(string.format("%s (%dm)", statusLabel, math.floor(dist)))
            end

            if (now - stallCheckAt) >= 1.35 then
                local progressed = stallCheckDist - dist
                if progressed < 10 and dist > 18 then
                    stallHits += 1
                    if speed > 155 then
                        speed = math.max(145, speed - 35)
                        -- Nudge tipis ke atas jika tersangkut dinding/awan Skylands
                        pcall(function()
                            curRoot.CFrame = Core.SafeUprightCF(curRoot.Position + Vector3.new(0, 6, 0))
                        end)
                        prevPos = curRoot.Position
                        stallCheckAt = now
                        stallCheckDist = (targetPos - prevPos).Magnitude
                    elseif stallHits >= 2 then
                        State.MoveActive = false
                        return false
                    else
                        stallCheckAt = now
                        stallCheckDist = dist
                    end
                else
                    stallHits = 0
                    stallCheckAt = now
                    stallCheckDist = dist
                end
            end
        else
            stallCheckAt = now
            stallCheckDist = dist
        end
    end

    State.MoveActive = false
    local _, _, endRoot = Core.GetCharacter()
    return endRoot ~= nil and (endRoot.Position - targetPos).Magnitude <= 18
end

-- ================= QUEST DATABASES (SEA 1: 1-700 | SEA 2: 700-1500 | SEA 3: 1500-2800) =================

local SeaDB = {
    [1] = {
        {1, 9, "Bandit", "BanditQuest1", 1, CFrame.new(1059, 16, 1550), CFrame.new(1046, 27, 1561), nil, nil, 5, "Bandit Quest Giver"},
        {10, 14, "Monkey", "JungleQuest", 1, CFrame.new(-1598, 36, 153), CFrame.new(-1448, 68, 11), nil, nil, 6, "Adventurer"},
        {15, 29, "Gorilla", "JungleQuest", 2, CFrame.new(-1598, 36, 153), CFrame.new(-1130, 40, -525), nil, nil, 8, "Adventurer"},
        {30, 39, "Pirate", "BuggyQuest1", 1, CFrame.new(-1140, 5, 3827), CFrame.new(-1104, 14, 3896), nil, nil, 8, "Pirate Adventurer"},
        {40, 59, "Brute", "BuggyQuest1", 2, CFrame.new(-1140, 5, 3827), CFrame.new(-1140, 15, 4323), nil, nil, 8, "Pirate Adventurer"},
        {60, 74, "Desert Bandit", "DesertQuest", 1, CFrame.new(897, 6, 4390), CFrame.new(985, 16, 4418), nil, nil, 8, "Desert Adventurer"},
        {75, 89, "Desert Officer", "DesertQuest", 2, CFrame.new(897, 6, 4390), CFrame.new(1547, 14, 4382), nil, nil, 6, "Desert Adventurer"},
        {90, 99, "Snow Bandit", "SnowQuest", 1, CFrame.new(1387, 87, -1298), CFrame.new(1356, 106, -1328), nil, nil, 7, "Villager"},
        {100, 119, "Snowman", "SnowQuest", 2, CFrame.new(1387, 87, -1298), CFrame.new(1219, 138, -1488), nil, nil, 8, "Villager"},
        {120, 149, "Chief Petty Officer", "MarineQuest2", 1, CFrame.new(-5035, 29, 4324), CFrame.new(-4931, 66, 4122), nil, nil, 8, "Marine"},
        {150, 174, "Sky Bandit", "SkyQuest", 1, CFrame.new(-4842, 718, -2623), CFrame.new(-4956, 365, -2908), nil, nil, 7, "Sky Adventurer"},
        {175, 189, "Dark Master", "SkyQuest", 2, CFrame.new(-4842, 718, -2623), CFrame.new(-5148, 439, -2333), nil, nil, 8, "Sky Adventurer"},
        {190, 209, "Prisoner", "PrisonerQuest", 1, CFrame.new(5310, 0, 475), CFrame.new(5099, 0, 474), nil, nil, 8, "Jail Keeper"},
        {210, 249, "Dangerous Prisoner", "PrisonerQuest", 2, CFrame.new(5310, 0, 475), CFrame.new(5655, 16, 866), nil, nil, 8, "Jail Keeper"},
        {250, 274, "Toga Warrior", "ColosseumQuest", 1, CFrame.new(-1580, 6, -2986), CFrame.new(-1820, 52, -2741), nil, nil, 7, "Colosseum Quest Giver"},
        {275, 299, "Gladiator", "ColosseumQuest", 2, CFrame.new(-1580, 6, -2986), CFrame.new(-1293, 56, -3339), nil, nil, 8, "Colosseum Quest Giver"},
        {300, 324, "Military Soldier", "MagmaQuest", 1, CFrame.new(-5313, 11, 8515), CFrame.new(-5411, 11, 8454), nil, nil, 7, "The Mayor"},
        {325, 374, "Military Spy", "MagmaQuest", 2, CFrame.new(-5313, 11, 8515), CFrame.new(-5803, 86, 8829), nil, nil, 8, "The Mayor"},
        {375, 399, "Fishman Warrior", "FishmanQuest", 1, CFrame.new(61123, 19, 1568), CFrame.new(60844, 98, 1298), Config.Sea1Portals.WhirlpoolHoverCF, Config.Sea1Portals.FishmanEntranceVec, 8, "King Neptune"},
        {400, 449, "Fishman Commando", "FishmanQuest", 2, CFrame.new(61123, 19, 1568), CFrame.new(61738, 64, 1434), Config.Sea1Portals.WhirlpoolHoverCF, Config.Sea1Portals.FishmanEntranceVec, 7, "King Neptune"},
        {450, 474, "God's Guard", "SkyExp1Quest", 1, CFrame.new(-4721.88867, 843.874695, -1949.96643), CFrame.new(-4628.05, 866.93, -1931.24), nil, nil, 7, "Mole"},
        {475, 524, "Shanda", "SkyExp1Quest", 2, CFrame.new(-7859, 5544, -381), CFrame.new(-7678, 5566, -497), Config.Sea1Portals.SkyFromCF, Config.Sea1Portals.SkyUpperInVec, 9, "Mole"},
        {525, 549, "Royal Squad", "SkyExp2Quest", 1, CFrame.new(-7907, 5635, -1412), CFrame.new(-7624, 5658, -1467), Config.Sea1Portals.SkyFromCF, Config.Sea1Portals.SkyUpperInVec, 8, "Sky Quest Giver 2"},
        {550, 624, "Royal Soldier", "SkyExp2Quest", 2, CFrame.new(-7907, 5635, -1412), CFrame.new(-7837, 5638, -1795), Config.Sea1Portals.SkyFromCF, Config.Sea1Portals.SkyUpperInVec, 8, "Sky Quest Giver 2"},
        {625, 649, "Galley Pirate", "FountainQuest", 1, CFrame.new(5258, 39, 4050), CFrame.new(5557, 152, 3999), nil, nil, 8, "Freebooter"},
        {650, 699, "Galley Captain", "FountainQuest", 2, CFrame.new(5258, 39, 4050), CFrame.new(5678, 93, 4967), nil, nil, 9, "Freebooter"},
    },
    [2] = {
        {700, 724, "Raider", "Area1Quest", 1, CFrame.new(-427, 73, 1835), CFrame.new(-737, 39, 2392), nil, nil, 8, "Area 1 Quest Giver"},
        {725, 774, "Mercenary", "Area1Quest", 2, CFrame.new(-427, 73, 1835), CFrame.new(-973, 73, 1419), nil, nil, 8, "Area 1 Quest Giver"},
        {775, 799, "Swan Pirate", "Area2Quest", 1, CFrame.new(635, 73, 919), CFrame.new(970, 121, 1217), nil, nil, 8, "Area 2 Quest Giver"},
        {800, 874, "Factory Staff", "Area2Quest", 2, CFrame.new(635, 73, 919), CFrame.new(295, 73, -55), nil, nil, 8, "Area 2 Quest Giver"},
        {875, 899, "Marine Lieutenant", "MarineQuest3", 1, CFrame.new(-2440, 72, -3216), CFrame.new(-2806, 73, -3038), nil, nil, 8, "Marine Quest Giver"},
        {900, 949, "Marine Captain", "MarineQuest3", 2, CFrame.new(-2440, 72, -3216), CFrame.new(-1869, 73, -3320), nil, nil, 9, "Marine Quest Giver"},
        {950, 974, "Zombie", "ZombieQuest", 1, CFrame.new(-5497, 48, -795), CFrame.new(-5634, 126, -697), nil, nil, 8, "Graveyard Quest Giver"},
        {975, 999, "Vampire", "ZombieQuest", 2, CFrame.new(-5497, 48, -795), CFrame.new(-6027, 50, -1130), nil, nil, 8, "Graveyard Quest Giver"},
        {1000, 1049, "Snow Trooper", "SnowMountainQuest", 1, CFrame.new(607, 401, -5371), CFrame.new(523, 440, -5484), nil, nil, 8, "Snow Quest Giver"},
        {1050, 1099, "Winter Warrior", "SnowMountainQuest", 2, CFrame.new(607, 401, -5371), CFrame.new(1224, 460, -5332), nil, nil, 9, "Snow Quest Giver"},
        {1100, 1124, "Lab Subordinate", "IceSideQuest", 1, CFrame.new(-6060, 16, -4905), CFrame.new(-5769, 37, -4468), nil, nil, 8, "Ice Quest Giver"},
        {1125, 1174, "Horned Warrior", "IceSideQuest", 2, CFrame.new(-6060, 16, -4905), CFrame.new(-6400, 24, -5818), nil, nil, 9, "Ice Quest Giver"},
        {1175, 1199, "Magma Ninja", "FireSideQuest", 1, CFrame.new(-5429, 16, -5297), CFrame.new(-5496, 58, -5929), nil, nil, 8, "Fire Quest Giver"},
        {1200, 1249, "Lava Pirate", "FireSideQuest", 2, CFrame.new(-5429, 16, -5297), CFrame.new(-5169, 34, -4669), nil, nil, 8, "Fire Quest Giver"},
        {1250, 1274, "Ship Deckhand", "ShipQuest1", 1, CFrame.new(1037, 125, 32911), CFrame.new(1185, 125, 32979), Config.Sea2Portals.CursedShipDoor, Config.Sea2Portals.CursedShipIn, 8, "Rear Crew Quest Giver"},
        {1275, 1299, "Ship Engineer", "ShipQuest1", 2, CFrame.new(1037, 125, 32911), CFrame.new(916, 44, 32970), Config.Sea2Portals.CursedShipDoor, Config.Sea2Portals.CursedShipIn, 8, "Rear Crew Quest Giver"},
        {1300, 1324, "Ship Steward", "ShipQuest2", 1, CFrame.new(968, 125, 33244), CFrame.new(918, 129, 33436), Config.Sea2Portals.CursedShipDoor, Config.Sea2Portals.CursedShipIn, 8, "Front Crew Quest Giver"},
        {1325, 1349, "Ship Officer", "ShipQuest2", 2, CFrame.new(968, 125, 33244), CFrame.new(786, 181, 33308), Config.Sea2Portals.CursedShipDoor, Config.Sea2Portals.CursedShipIn, 8, "Front Crew Quest Giver"},
        {1350, 1374, "Arctic Warrior", "FrostQuest", 1, CFrame.new(5668, 28, -6483), CFrame.new(5995, 57, -6183), nil, nil, 8, "Frost Quest Giver"},
        {1375, 1424, "Snow Lurker", "FrostQuest", 2, CFrame.new(5668, 28, -6483), CFrame.new(5518, 60, -6828), nil, nil, 8, "Frost Quest Giver"},
        {1425, 1449, "Sea Soldier", "ForgottenQuest", 1, CFrame.new(-3054, 236, -10145), CFrame.new(-3028, 64, -9775), nil, nil, 8, "Forgotten Quest Giver"},
        {1450, 1499, "Water Fighter", "ForgottenQuest", 2, CFrame.new(-3054, 236, -10145), CFrame.new(-3262, 298, -10552), nil, nil, 8, "Forgotten Quest Giver"},
    },
    [3] = {
        {1500, 1524, "Pirate Millionaire", "PiratePortQuest", 1, CFrame.new(-290, 44, 5580), CFrame.new(-435, 73, 5556), nil, nil, 8, "Pirate Port Quest Giver"},
        {1525, 1574, "Pistol Billionaire", "PiratePortQuest", 2, CFrame.new(-290, 44, 5580), CFrame.new(-187, 86, 6013), nil, nil, 8, "Pirate Port Quest Giver"},
        {1575, 1599, "Dragon Crew Warrior", "DragonCrewQuest", 1, CFrame.new(5833, 52, -1105), CFrame.new(6141, 51, -1340), nil, nil, 8, "Dragon Crew Quest Giver"},
        {1600, 1624, "Dragon Crew Archer", "DragonCrewQuest", 2, CFrame.new(5833, 52, -1105), CFrame.new(6616, 441, 446), nil, nil, 8, "Dragon Crew Quest Giver"},
        {1625, 1649, "Hydra Enforcer", "VenomCrewQuest", 1, CFrame.new(5206, 1004, 748), CFrame.new(4547, 1003, 334), nil, nil, 8, "Hydra Town Quest Giver"},
        {1650, 1699, "Venomous Assailant", "VenomCrewQuest", 2, CFrame.new(5206, 1004, 748), CFrame.new(4674, 1003, 846), nil, nil, 8, "Hydra Town Quest Giver"},
        {1700, 1724, "Marine Commodore", "MarineTreeQuest", 1, CFrame.new(2180, 29, -6737), CFrame.new(2490, 190, -7160), nil, nil, 8, "Marine Tree Quest Giver"},
        {1725, 1774, "Marine Rear Admiral", "MarineTreeQuest", 2, CFrame.new(2180, 29, -6737), CFrame.new(3761, 124, -6823), nil, nil, 8, "Marine Tree Quest Giver"},
        {1775, 1799, "Fishman Raider", "DeepForestIsland3", 1, CFrame.new(-10582, 332, -8758), CFrame.new(-10553, 521, -8176), nil, nil, 8, "Deep Forest Area 3 Quest Giver"},
        {1800, 1824, "Fishman Captain", "DeepForestIsland3", 2, CFrame.new(-10582, 332, -8758), CFrame.new(-10789, 427, -9131), nil, nil, 8, "Deep Forest Area 3 Quest Giver"},
        {1825, 1849, "Forest Pirate", "DeepForestIsland", 1, CFrame.new(-13233, 332, -7626), CFrame.new(-13489, 400, -7770), nil, nil, 8, "Deep Forest Quest Giver"},
        {1850, 1899, "Mythological Pirate", "DeepForestIsland", 2, CFrame.new(-13233, 332, -7626), CFrame.new(-13508, 582, -6985), nil, nil, 8, "Deep Forest Quest Giver"},
        {1900, 1924, "Jungle Pirate", "DeepForestIsland2", 1, CFrame.new(-12682, 391, -9902), CFrame.new(-12267, 459, -10277), nil, nil, 8, "Deep Forest Area 2 Quest Giver"},
        {1925, 1974, "Musketeer Pirate", "DeepForestIsland2", 2, CFrame.new(-12682, 391, -9902), CFrame.new(-13291, 520, -9904), nil, nil, 8, "Deep Forest Area 2 Quest Giver"},
        {1975, 1999, "Reborn Skeleton", "HauntedQuest1", 1, CFrame.new(-9481, 142, 5566), CFrame.new(-8761, 183, 6168), nil, nil, 8, "Haunted Castle Quest Giver 1"},
        {2000, 2024, "Living Zombie", "HauntedQuest1", 2, CFrame.new(-9481, 142, 5566), CFrame.new(-10103, 238, 6179), nil, nil, 8, "Haunted Castle Quest Giver 1"},
        {2025, 2049, "Demonic Soul", "HauntedQuest2", 1, CFrame.new(-9517, 178, 6078), CFrame.new(-9712, 204, 6193), nil, nil, 8, "Haunted Castle Quest Giver 2"},
        {2050, 2074, "Posessed Mummy", "HauntedQuest2", 2, CFrame.new(-9517, 178, 6078), CFrame.new(-9545, 70, 6339), nil, nil, 8, "Haunted Castle Quest Giver 2"},
        {2075, 2099, "Peanut Scout", "NutsIslandQuest", 1, CFrame.new(-2106, 38, -10196), CFrame.new(-2150, 122, -10358), nil, nil, 8, "Peanut Quest Giver"},
        {2100, 2124, "Peanut President", "NutsIslandQuest", 2, CFrame.new(-2106, 38, -10196), CFrame.new(-2150, 122, -10358), nil, nil, 8, "Peanut Quest Giver"},
        {2125, 2149, "Ice Cream Chef", "IceCreamIslandQuest", 1, CFrame.new(-820, 66, -10966), CFrame.new(-789, 209, -11009), nil, nil, 8, "Ice Cream Quest Giver"},
        {2150, 2199, "Ice Cream Commander", "IceCreamIslandQuest", 2, CFrame.new(-820, 66, -10966), CFrame.new(-789, 209, -11009), nil, nil, 8, "Ice Cream Quest Giver"},
        {2200, 2224, "Cookie Crafter", "CakeQuest1", 1, CFrame.new(-2022, 38, -12028), CFrame.new(-2321, 36, -12216), nil, nil, 8, "Cake Quest Giver 1"},
        {2225, 2249, "Cake Guard", "CakeQuest1", 2, CFrame.new(-2022, 38, -12028), CFrame.new(-1418, 36, -12255), nil, nil, 8, "Cake Quest Giver 1"},
        {2250, 2274, "Baking Staff", "CakeQuest2", 1, CFrame.new(-1928, 38, -12842), CFrame.new(-1980, 36, -12983), nil, nil, 8, "Cake Quest Giver 2"},
        {2275, 2299, "Head Baker", "CakeQuest2", 2, CFrame.new(-1928, 38, -12842), CFrame.new(-2251, 52, -13033), nil, nil, 8, "Cake Quest Giver 2"},
        {2300, 2324, "Cocoa Warrior", "ChocQuest1", 1, CFrame.new(233, 25, -12201), CFrame.new(167, 26, -12238), nil, nil, 8, "Chocolate Quest Giver 1"},
        {2325, 2349, "Chocolate Bar Battler", "ChocQuest1", 2, CFrame.new(233, 25, -12201), CFrame.new(701, 25, -12708), nil, nil, 8, "Chocolate Quest Giver 1"},
        {2350, 2374, "Sweet Thief", "ChocQuest2", 1, CFrame.new(150, 25, -12775), CFrame.new(-140, 25, -12652), nil, nil, 8, "Chocolate Quest Giver 2"},
        {2375, 2399, "Candy Rebel", "ChocQuest2", 2, CFrame.new(150, 25, -12775), CFrame.new(47, 25, -13029), nil, nil, 8, "Chocolate Quest Giver 2"},
        {2400, 2424, "Candy Pirate", "CandyQuest1", 1, CFrame.new(-1151, 16, -14445), CFrame.new(-1437, 17, -14385), nil, nil, 8, "Candy Cane Quest Giver"},
        {2425, 2449, "Snow Demon", "CandyQuest1", 2, CFrame.new(-1151, 16, -14445), CFrame.new(-916, 17, -14638), nil, nil, 8, "Candy Cane Quest Giver"},
        {2450, 2474, "Isle Outlaw", "TikiQuest1", 1, CFrame.new(-16548, 56, -173), CFrame.new(-16479, 226, -300), nil, nil, 8, "Tiki Quest Giver 1"},
        {2475, 2499, "Island Boy", "TikiQuest1", 2, CFrame.new(-16548, 56, -173), CFrame.new(-16303, 188, -269), nil, nil, 8, "Tiki Quest Giver 1"},
        {2500, 2524, "Sun-kissed Warrior", "TikiQuest2", 1, CFrame.new(-16541, 55, 1051), CFrame.new(-16347, 64, 984), nil, nil, 8, "Tiki Quest Giver 2"},
        {2525, 2549, "Isle Champion", "TikiQuest2", 2, CFrame.new(-16541, 55, 1051), CFrame.new(-16634, 85, 1106), nil, nil, 8, "Tiki Quest Giver 2"},
        {2550, 2574, "Serpent Hunter", "TikiQuest3", 1, CFrame.new(-16665, 105, 1580), CFrame.new(-16550, 105, 1500), nil, nil, 8, "Tiki Quest Giver 3"},
        {2575, 2599, "Skull Slayer", "TikiQuest3", 2, CFrame.new(-16665, 105, 1580), CFrame.new(-16800, 105, 1650), nil, nil, 8, "Tiki Quest Giver 3"},
        {2600, 2624, "Reef Bandit", "SubmergedQuest1", 1, CFrame.new(10880, -2060, 9200), CFrame.new(11106, -2058, 9154), Config.Sea3Portals.SubmergedFrom, Config.Sea3Portals.SubmergedTo, 8, "Submerged Quest Giver 1"},
        {2625, 2649, "Coral Pirate", "SubmergedQuest1", 2, CFrame.new(10880, -2060, 9200), CFrame.new(10655, -2018, 9254), Config.Sea3Portals.SubmergedFrom, Config.Sea3Portals.SubmergedTo, 8, "Submerged Quest Giver 1"},
        {2650, 2674, "Sea Chanter", "SubmergedQuest2", 1, CFrame.new(10890, -2090, 9650), CFrame.new(10820, -2080, 9720), Config.Sea3Portals.SubmergedFrom, Config.Sea3Portals.SubmergedTo, 8, "Submerged Quest Giver 2"},
        {2675, 2699, "Ocean Prophet", "SubmergedQuest2", 2, CFrame.new(10890, -2090, 9650), CFrame.new(11020, -2080, 9760), Config.Sea3Portals.SubmergedFrom, Config.Sea3Portals.SubmergedTo, 8, "Submerged Quest Giver 2"},
        {2700, 2724, "High Disciple", "SubmergedQuest3", 1, CFrame.new(10920, -2120, 10050), CFrame.new(10860, -2110, 10120), Config.Sea3Portals.SubmergedFrom, Config.Sea3Portals.SubmergedTo, 8, "Submerged Quest Giver 3"},
        {2725, 2800, "Grand Devotee", "SubmergedQuest3", 2, CFrame.new(10920, -2120, 10050), CFrame.new(11050, -2110, 10180), Config.Sea3Portals.SubmergedFrom, Config.Sea3Portals.SubmergedTo, 8, "Submerged Quest Giver 3"},
    },
}

function Core.GetCurrentSeaCap()
    if State.CurrentSea == 1 then return Config.MaxLevel.Sea1
    elseif State.CurrentSea == 2 then return Config.MaxLevel.Sea2
    elseif State.CurrentSea == 3 then return Config.MaxLevel.Sea3
    end
    return 700
end

function Core.GetStageForLevel(level)
    local stages = SeaDB[State.CurrentSea] or SeaDB[1]
    if not stages or #stages == 0 then return nil end
    for _, st in ipairs(stages) do
        if level >= st[1] and level <= st[2] then
            return st
        end
    end
    if level < stages[1][1] then return stages[1] end
    if level > stages[#stages][2] then return stages[#stages] end
    return nil
end

function Core.GetNPCPosition(npc)
    if not npc then return nil end
    local hrp = npc:FindFirstChild("HumanoidRootPart")
        or npc:FindFirstChild("Torso")
        or npc:FindFirstChild("UpperTorso")
        or npc:FindFirstChild("Head")
        or npc:FindFirstChildWhichIsA("BasePart")
    if hrp and hrp:IsA("BasePart") then
        return hrp.Position
    end
    return nil
end

function Core.ResolveQuestNPCCF(stage)
    local refPos = stage[6].Position
    local npcName = stage[11]
    local targetLow = npcName and string.lower(npcName) or nil

    local containers = {}
    local wsNPCs = workspace:FindFirstChild("NPCs")
    if wsNPCs then table.insert(containers, wsNPCs) end
    local rsNPCs = RS:FindFirstChild("NPCs")
    if rsNPCs then table.insert(containers, rsNPCs) end

    local bestExactPos, bestExactDist = nil, math.huge
    local bestFuzzyPos, bestFuzzyDist = nil, math.huge

    for _, container in ipairs(containers) do
        for _, npc in ipairs(container:GetChildren()) do
            local pos = Core.GetNPCPosition(npc)
            if pos then
                local dy = math.abs(pos.Y - refPos.Y)
                local dist = (pos - refPos).Magnitude
                if dy <= 450 and dist <= 1200 then
                    local nLow = string.lower(npc.Name)
                    if targetLow and nLow == targetLow then
                        if dist < bestExactDist then
                            bestExactDist = dist
                            bestExactPos = pos
                        end
                    elseif targetLow and string.find(nLow, targetLow, 1, true) then
                        if dist <= 450 and dist < bestFuzzyDist then
                            bestFuzzyDist = dist
                            bestFuzzyPos = pos
                        end
                    end
                end
            end
        end
    end

    if bestExactPos then return Core.SafeUprightCF(bestExactPos), true end
    if bestFuzzyPos then return Core.SafeUprightCF(bestFuzzyPos), true end
    return Core.SafeUprightCF(refPos), false
end

-- ================= REDEEM ALL CODES & AUTO STATS =================

function Core.RedeemAllCodes()
    if State.IsRedeemingCodes then return end
    State.IsRedeemingCodes = true

    task.spawn(function()
        local remote = State.RedeemRemote
        if not remote then
            local remotes = RS:FindFirstChild("Remotes")
            remote = remotes and remotes:FindFirstChild("Redeem")
            State.RedeemRemote = remote
        end

        if not remote then
            if State.Alive then
                UI.RedeemBtn.Text = "No Remote"
                UI.SetStatus("Redeem remote not found!")
                task.wait(1.5)
                if State.Alive then UI.RedeemBtn.Text = "Redeem Codes" end
            end
            State.IsRedeemingCodes = false
            return
        end

        local total = #Config.RedeemCodes
        local okCount = 0

        for i, code in ipairs(Config.RedeemCodes) do
            if not State.Alive then break end
            UI.RedeemBtn.Text = string.format("Code %d/%d", i, total)
            UI.SetStatus("Redeeming: " .. code)

            local ok, res = pcall(function()
                return remote:InvokeServer(code)
            end)
            if ok and res then
                local low = string.lower(tostring(res))
                if string.find(low, "success", 1, true) or string.find(low, "redeem", 1, true) then
                    okCount += 1
                end
            end
            task.wait(0.25)
        end

        if State.Alive then
            UI.RedeemBtn.Text = string.format("Done (%d)", okCount)
            UI.SetStatus(string.format("Redeem selesai (%d/%d aktif)", okCount, total))
            task.wait(2.5)
            if State.Alive then UI.RedeemBtn.Text = "Redeem Codes" end
        end
        State.IsRedeemingCodes = false
    end)
end

function Core.ProcessAutoStats()
    if not State.CommF then return end
    if Config.AutoStatsMode == "OFF" then
        UI.StatsLabel.Text = "Stats: OFF"
        return
    end

    if os.clock() < State.NextStatAt then return end
    State.NextStatAt = os.clock() + Config.StatInterval

    local statTarget = Config.AutoStatsMode
    local data = LP:FindFirstChild("Data")
    if not data then return end

    local pointsObj = data:FindFirstChild("Points")
    local statsFolder = data:FindFirstChild("Stats")
    local targetStat = statsFolder and statsFolder:FindFirstChild(statTarget)
    local statLevel = targetStat and targetStat:FindFirstChild("Level")

    local pts = pointsObj and pointsObj.Value or 0
    local curLv = statLevel and statLevel.Value or 0

    if statLevel then
        UI.StatsLabel.Text = string.format("%s %d | +%d", statTarget, curLv, pts)
    else
        UI.StatsLabel.Text = string.format("%s | +%d", statTarget, pts)
    end

    if pts > 0 and curLv < Config.MaxStatLevel then
        task.spawn(function()
            pcall(function()
                State.CommF:InvokeServer("AddPoint", statTarget, pts)
            end)
        end)
    end
end

-- ================= MOB DETECTION, NETWORK-OWNER BRINGMOB & ANTI-STUCK =================

function Core.NormalizeMobText(str)
    local low = string.lower(str)
    low = string.gsub(low, "['`]", "")
    low = string.gsub(low, CURLY_APOSTROPHE, "")
    return low
end

function Core.NameMatches(instanceName, mobName, allowPluralSpawn)
    if not instanceName or not mobName then return false end
    local instLow = Core.NormalizeMobText(instanceName)
    local mobLow = Core.NormalizeMobText(mobName)
    if instLow == mobLow then return true end

    local len = #mobLow
    if string.sub(instLow, 1, len) ~= mobLow then return false end

    local rest = string.sub(instLow, len + 1)
    if string.sub(rest, 1, 2) == " [" or string.sub(rest, 1, 1) == "[" then return true end
    if string.match(rest, "^%s*%d+$") then return true end
    if allowPluralSpawn and (rest == "s" or string.match(rest, "^s%s*%d+$") or string.sub(rest, 1, 3) == "s [") then
        return true
    end
    return false
end

function Core.PruneMobWatchTables()
    local now = os.clock()
    for mobObj, exp in pairs(State.NoBringMobs) do
        if not mobObj.Parent or now >= exp then State.NoBringMobs[mobObj] = nil end
    end
    for mobObj, exp in pairs(State.StuckMobBlacklist) do
        if not mobObj.Parent or now >= exp then State.StuckMobBlacklist[mobObj] = nil end
    end
end

function Core.IsMobBlacklisted(mob)
    local exp = State.StuckMobBlacklist[mob]
    if not exp then return false end
    if os.clock() >= exp then
        State.StuckMobBlacklist[mob] = nil
        return false
    end
    return true
end

function Core.IsMobNoBring(mob)
    local exp = State.NoBringMobs[mob]
    if not exp then return false end
    if os.clock() >= exp then
        State.NoBringMobs[mob] = nil
        return false
    end
    return true
end

function Core.IsNetworkOwnerSafe(part)
    if not part or not part.Parent then return false end
    if typeof(isnetworkowner) == "function" then
        local ok, owned = pcall(isnetworkowner, part)
        if ok then return owned == true end
    end
    local okAge, age = pcall(function() return part.ReceiveAge end)
    if okAge and typeof(age) == "number" then
        return age == 0
    end
    local _, _, root = Core.GetCharacter()
    return root ~= nil and (root.Position - part.Position).Magnitude <= 140
end

function Core.ReleaseMobPhysics(mob, noBringDuration)
    if not mob then return end
    if noBringDuration and noBringDuration > 0 then
        State.NoBringMobs[mob] = os.clock() + noBringDuration
    end
    local mobHum = mob:FindFirstChildOfClass("Humanoid")
    local mobRoot = mob:FindFirstChild("HumanoidRootPart")
    pcall(function()
        if mobHum and mobHum.Health > 0 and mobHum.WalkSpeed == 0 then
            mobHum.WalkSpeed = 16
            mobHum.JumpPower = 50
        end
        if mobRoot then
            mobRoot.AssemblyLinearVelocity = Vector3.zero
            mobRoot.AssemblyAngularVelocity = Vector3.zero
        end
    end)
end

function Core.ResetTargetTrack(mob, hp)
    State.TargetTrack.mob = mob
    State.TargetTrack.lastHp = hp or 0
    State.TargetTrack.lastDamageAt = os.clock()
    State.TargetTrack.resyncTried = false
end

function Core.FindNearestMob(mobName, root)
    local enemies = workspace:FindFirstChild("Enemies")
    if not enemies or not root then return nil end

    Core.PruneMobWatchTables()

    local nearestOwned, shortestOwned = nil, math.huge
    local nearestAny, shortestAny = nil, math.huge

    for _, mob in ipairs(enemies:GetChildren()) do
        if Core.NameMatches(mob.Name, mobName) and not Core.IsMobBlacklisted(mob) then
            local mobHum = mob:FindFirstChildOfClass("Humanoid")
            local mobRoot = mob:FindFirstChild("HumanoidRootPart")
            if mobHum and mobRoot and mobHum.Health > 0 then
                local dist = (root.Position - mobRoot.Position).Magnitude
                if Core.IsNetworkOwnerSafe(mobRoot) and dist < shortestOwned then
                    shortestOwned = dist
                    nearestOwned = mob
                end
                if dist < shortestAny then
                    shortestAny = dist
                    nearestAny = mob
                end
            end
        end
    end

    if nearestOwned and (not nearestAny or shortestOwned <= shortestAny + 80) then
        return nearestOwned
    end
    return nearestAny
end

function Core.BringNearbyMobs(mobName, targetPos)
    if not Config.BringMob or not targetPos or not mobName then return end
    local enemies = workspace:FindFirstChild("Enemies")
    if not enemies then return end

    local anchorCF = Core.SafeUprightCF(targetPos)

    for _, mob in ipairs(enemies:GetChildren()) do
        if Core.NameMatches(mob.Name, mobName) and not Core.IsMobBlacklisted(mob) and not Core.IsMobNoBring(mob) then
            local mobHum = mob:FindFirstChildOfClass("Humanoid")
            local mobRoot = mob:FindFirstChild("HumanoidRootPart")
            if mobHum and mobRoot and mobHum.Health > 0 then
                local dist = (mobRoot.Position - targetPos).Magnitude
                if dist <= Config.BringMobRadius then
                    if Core.IsNetworkOwnerSafe(mobRoot) then
                        pcall(function()
                            if dist > 2.5 then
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
                    elseif mobHum.WalkSpeed == 0 then
                        pcall(function()
                            mobHum.WalkSpeed = 16
                            mobHum.JumpPower = 50
                        end)
                    end
                end
            end
        end
    end
end

function Core.GetSpawnNodes(stage)
    local key = tostring(State.CurrentSea) .. "_" .. stage[3]
    if State.SpawnNodesCache[key] then
        return State.SpawnNodesCache[key]
    end

    local nodes = {}
    local liveFound = 0
    local refPos = stage[7].Position
    local origin = workspace:FindFirstChild("_WorldOrigin")
    local spawns = origin and origin:FindFirstChild("EnemySpawns")

    if spawns then
        for _, sp in ipairs(spawns:GetChildren()) do
            if Core.NameMatches(sp.Name, stage[3], true) then
                local part = sp:IsA("BasePart") and sp or sp:FindFirstChildWhichIsA("BasePart", true)
                if part and math.abs(part.Position.Y - refPos.Y) <= 1200 then
                    liveFound += 1
                    table.insert(nodes, Core.SafeUprightCF(part.Position + Vector3.new(0, Config.HoverHeight + 5, 0)))
                end
            end
        end
    end

    table.insert(nodes, Core.SafeUprightCF(refPos + Vector3.new(0, Config.HoverHeight + 5, 0)))

    if liveFound == 0 then
        Core.RequestStreamNear(refPos)
        for _, off in ipairs({
            Vector3.new(55, Config.HoverHeight + 6, 0),
            Vector3.new(-55, Config.HoverHeight + 6, 0),
            Vector3.new(0, Config.HoverHeight + 6, 55),
            Vector3.new(0, Config.HoverHeight + 6, -55),
        }) do
            table.insert(nodes, Core.SafeUprightCF(refPos + off))
        end
        return nodes
    end

    State.SpawnNodesCache[key] = nodes
    return nodes
end

-- ================= MULTI-SCREENGUI QUEST DETECTOR =================

function Core.IsGuiHierarchyVisible(guiObj)
    local curr = guiObj
    while curr and curr ~= LP do
        if curr:IsA("GuiObject") and not curr.Visible then return false end
        if curr:IsA("LayerCollector") and not curr.Enabled then return false end
        curr = curr.Parent
    end
    return true
end

function Core.HasQuestFrameText(qFrame)
    if not qFrame then return false end
    local container = qFrame:FindFirstChild("Container")
    local questTitle = container and container:FindFirstChild("QuestTitle")
    local titleLabel = questTitle and questTitle:FindFirstChild("Title")
    if titleLabel and titleLabel:IsA("TextLabel") then
        local txt = titleLabel.Text or ""
        if string.match(txt, "%S") then return true end
    end
    for _, desc in ipairs(qFrame:GetDescendants()) do
        if desc:IsA("TextLabel") and desc.Visible then
            local txt = desc.Text or ""
            if string.match(txt, "%d+%s*/%s*%d+") then
                return true
            end
        end
    end
    return false
end

function Core.FindActiveQuestFrame()
    local playerGui = LP:FindFirstChild("PlayerGui")
    if not playerGui then return nil end

    -- Prioritas utama: UI Quest resmi Blox Fruits (PlayerGui.Main.Quest)
    local mainGui = playerGui:FindFirstChild("Main")
    if mainGui and mainGui:IsA("ScreenGui") and mainGui.Enabled then
        local mainQ = mainGui:FindFirstChild("Quest")
        if mainQ and mainQ:IsA("GuiObject") and Core.IsGuiHierarchyVisible(mainQ) and Core.HasQuestFrameText(mainQ) then
            return mainQ
        end
    end

    for _, child in ipairs(playerGui:GetChildren()) do
        if child:IsA("ScreenGui") and child.Name ~= "TineHub_AutoFarm" and child.Name ~= "Main" and child.Enabled then
            local q = child:FindFirstChild("Quest") or child:FindFirstChild("Quest", true)
            if q and q:IsA("GuiObject") and Core.IsGuiHierarchyVisible(q) and Core.HasQuestFrameText(q) then
                return q
            end
        end
    end
    return nil
end

function Core.ReadQuestProgress(stage)
    local defaultReq = (stage and stage[10]) or 8
    local questFrame = Core.FindActiveQuestFrame()
    if not questFrame then
        return false, "", State.LocalKillCount, defaultReq, false, false
    end

    local candidateTexts = {}
    local container = questFrame:FindFirstChild("Container")
    local questTitle = container and container:FindFirstChild("QuestTitle")
    local titleLabel = questTitle and questTitle:FindFirstChild("Title")

    if titleLabel and titleLabel:IsA("TextLabel") then
        local txt = titleLabel.Text or ""
        if txt ~= "" then table.insert(candidateTexts, txt) end
        pcall(function()
            if titleLabel.ContentText and titleLabel.ContentText ~= "" and titleLabel.ContentText ~= txt then
                table.insert(candidateTexts, titleLabel.ContentText)
            end
        end)
        local c1, r1 = string.match(txt, "(%d+)%s*/%s*(%d+)")
        if c1 and r1 and tonumber(r1) and tonumber(r1) > 0 then
            return true, txt, tonumber(c1) or 0, tonumber(r1), true, true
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
            if n and tonumber(n) and tonumber(n) > 0 and tonumber(n) <= 50 then
                req = tonumber(n)
                break
            end
        end
    end

    local combinedText = table.concat(candidateTexts, " ")
    return true, combinedText, (cur or State.LocalKillCount), (req or defaultReq), (cur ~= nil), (req ~= nil)
end

function Core.QuestTitleMatchesMob(questTitleText, mobName)
    if not questTitleText or questTitleText == "" or not mobName then return false end
    local titleLow = Core.NormalizeMobText(questTitleText)
    local mobLow = Core.NormalizeMobText(mobName)
    if string.find(titleLow, mobLow, 1, true) then return true end

    local variants = {}
    if string.sub(mobLow, -3) == "man" then
        table.insert(variants, string.sub(mobLow, 1, -4) .. "men")
    end
    if string.sub(mobLow, -1) == "y" then
        table.insert(variants, string.sub(mobLow, 1, -2) .. "ies")
    end
    if string.sub(mobLow, -5) == "thief" then
        table.insert(variants, string.sub(mobLow, 1, -6) .. "thieves")
    end
    if string.find(mobLow, "posessed", 1, true) then
        local fixed = string.gsub(mobLow, "posessed", "possessed")
        table.insert(variants, fixed)
        if string.sub(fixed, -1) == "y" then
            table.insert(variants, string.sub(fixed, 1, -2) .. "ies")
        end
    end

    for _, v in ipairs(variants) do
        if string.find(titleLow, v, 1, true) then return true end
    end
    return false
end

function Core.ResetQuestFSM()
    State.QuestState = "IDLE"
    State.LockedStage = nil
    State.CurrentMob = nil
    Core.ResetTargetTrack(nil, 0)
    State.BringAnchorPos = nil
    State.BringTargetName = nil
    State.QuestCurrentCount = 0
    State.QuestRequiredCount = 0
    State.LocalKillCount = 0
    State.UIWasConfirmedVisible = false
    State.CountedDeadMobs = {}
    State.EngagedMobs = {}
    State.QuestVerifyDeadline = 0
    State.QuestVerifyRetried = false
    State.QuestTakeFailures = 0
    State.QuestCompletionStartedAt = 0
    State.LastMobSeenAt = os.clock()
    UI.SetProgressText("None (0/0)")
end

-- ================= BACKGROUND SERVICES =================

function Core.BindCharacterPartsCache(char)
    if Conn.CharDescAdd then Conn.CharDescAdd:Disconnect(); Conn.CharDescAdd = nil end
    if Conn.CharDescRem then Conn.CharDescRem:Disconnect(); Conn.CharDescRem = nil end
    State.CachedChar = char
    State.CachedCharParts = {}
    if not char then return end

    for _, desc in ipairs(char:GetDescendants()) do
        if desc:IsA("BasePart") then State.CachedCharParts[desc] = true end
    end
    Conn.CharDescAdd = char.DescendantAdded:Connect(function(desc)
        if desc:IsA("BasePart") then State.CachedCharParts[desc] = true end
    end)
    Conn.CharDescRem = char.DescendantRemoving:Connect(function(desc)
        if State.CachedCharParts[desc] then State.CachedCharParts[desc] = nil end
    end)
end

function Core.StartBackgroundServices()
    if LP.Character and State.CachedChar ~= LP.Character then
        Core.BindCharacterPartsCache(LP.Character)
    end

    if not Conn.CharAdded then
        Conn.CharAdded = LP.CharacterAdded:Connect(function(newChar)
            Core.CancelMove()
            Core.DisableStabilizer()
            State.CurrentMob = nil
            State.BringAnchorPos = nil
            State.BringTargetName = nil
            Core.ResetTargetTrack(nil, 0)
            Core.BindCharacterPartsCache(newChar)
        end)
    end

    if not Conn.Noclip then
        Conn.Noclip = RunService.Stepped:Connect(function()
            if not State.Running or not State.Alive then return end
            local char = LP.Character
            if not char then return end
            if char ~= State.CachedChar then Core.BindCharacterPartsCache(char) end

            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum then
                pcall(function()
                    if hum.Sit then hum.Sit = false end
                    hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
                    hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
                end)
            end
            for part in pairs(State.CachedCharParts) do
                if part.Parent and part.CanCollide then
                    part.CanCollide = false
                end
            end
        end)
    end

    if not Conn.SimRadius then
        Conn.SimRadius = RunService.Heartbeat:Connect(function()
            if not State.Running or not State.Alive then return end
            local now = os.clock()
            if now < State.NextSimRadiusAt then return end
            State.NextSimRadiusAt = now + Config.SimRadiusInterval
            pcall(function()
                if typeof(sethiddenproperty) == "function" then
                    sethiddenproperty(LP, "SimulationRadius", math.huge)
                    pcall(sethiddenproperty, LP, "MaxSimulationRadius", math.huge)
                end
            end)
        end)
    end

    if not Conn.BringMob then
        Conn.BringMob = RunService.Heartbeat:Connect(function()
            if not State.Running or not State.Alive or not Config.BringMob then return end
            if not State.BringAnchorPos or not State.BringTargetName then return end
            if not State.CurrentMob or not State.CurrentMob.Parent then
                State.BringAnchorPos = nil
                return
            end
            local mh = State.CurrentMob:FindFirstChildOfClass("Humanoid")
            if not mh or mh.Health <= 0 then
                State.BringAnchorPos = nil
                return
            end
            Core.BringNearbyMobs(State.BringTargetName, State.BringAnchorPos)
        end)
    end

    if not Conn.DeathMonitor then
        Conn.DeathMonitor = RunService.Heartbeat:Connect(function()
            if not State.Running or not State.Alive or State.QuestState ~= "FARMING" or not State.LockedStage then
                return
            end
            local _, _, root = Core.GetCharacter()
            local enemies = workspace:FindFirstChild("Enemies")
            if not root or not enemies then return end

            for mobObj in pairs(State.CountedDeadMobs) do
                if not mobObj.Parent then State.CountedDeadMobs[mobObj] = nil end
            end
            for mobObj in pairs(State.EngagedMobs) do
                if not mobObj.Parent then State.EngagedMobs[mobObj] = nil end
            end

            for _, mob in ipairs(enemies:GetChildren()) do
                if not State.CountedDeadMobs[mob] and Core.NameMatches(mob.Name, State.LockedStage[3]) then
                    local mh = mob:FindFirstChildOfClass("Humanoid")
                    local mr = mob:FindFirstChild("HumanoidRootPart")
                    if mh and mr and mh.Health <= 0 then
                        local dist = (root.Position - mr.Position).Magnitude
                        if State.EngagedMobs[mob] or dist <= (Config.HoverHeight + 45) then
                            State.CountedDeadMobs[mob] = true
                            State.EngagedMobs[mob] = nil
                            State.LocalKillCount += 1
                        end
                    end
                end
            end
        end)
    end
end

function Core.StopBackgroundServices()
    for _, key in ipairs({ "CharAdded", "CharDescAdd", "CharDescRem", "Noclip", "SimRadius", "BringMob", "DeathMonitor" }) do
        if Conn[key] then
            Conn[key]:Disconnect()
            Conn[key] = nil
        end
    end
    State.CachedChar = nil
    State.CachedCharParts = {}
end

-- ================= WEAPON & FAST ATTACK ENGINE =================

function Core.ResolveNetAttackRemotes()
    if State.NetRegisterAttack and State.NetRegisterAttack.Parent and State.NetRegisterHit and State.NetRegisterHit.Parent then
        return State.NetRegisterAttack, State.NetRegisterHit
    end
    local now = os.clock()
    if now < State.NextNetResolveAt then
        return State.NetRegisterAttack, State.NetRegisterHit
    end
    State.NextNetResolveAt = now + 3.0

    pcall(function()
        local modules = RS:FindFirstChild("Modules")
        local net = modules and modules:FindFirstChild("Net")
        if net then
            State.NetRegisterAttack = net:FindFirstChild("RE/RegisterAttack")
            State.NetRegisterHit = net:FindFirstChild("RE/RegisterHit")
        end
    end)
    return State.NetRegisterAttack, State.NetRegisterHit
end

Core.ResolveNetAttackRemotes()

function Core.GetCombatController()
    if State.CombatController then return State.CombatController end
    local now = os.clock()
    if now < State.NextCombatRetryAt then return nil end
    State.NextCombatRetryAt = now + 3.0

    if typeof(getupvalues) == "function" then
        pcall(function()
            local ps = LP:FindFirstChild("PlayerScripts")
            local cfScript = ps and ps:FindFirstChild("CombatFramework")
            if cfScript then
                local upvals = getupvalues(require(cfScript))
                if upvals and upvals[2] then
                    State.CombatController = upvals[2]
                end
            end
        end)
    end
    return State.CombatController
end

function Core.EquipToolByName(char, hum, toolName)
    if not char or not hum or not toolName then return nil end
    local equipped = char:FindFirstChild(toolName)
    if equipped and equipped:IsA("Tool") then return equipped end
    local bp = LP:FindFirstChild("Backpack")
    local tool = bp and bp:FindFirstChild(toolName)
    if tool and tool:IsA("Tool") then
        pcall(function() hum:EquipTool(tool) end)
        return tool
    end
    return nil
end

function Core.HasTool(toolName)
    local char = LP.Character
    if char and char:FindFirstChild(toolName) then return true end
    local bp = LP:FindFirstChild("Backpack")
    return bp ~= nil and bp:FindFirstChild(toolName) ~= nil
end

function Core.ToolMatchesCategory(tool, category)
    if not tool or not tool:IsA("Tool") then return false end
    if tool.ToolTip == category then return true end
    if tool:GetAttribute("WeaponType") == category then return true end
    if category == "Melee" and (tool.ToolTip == nil or tool.ToolTip == "") then
        if KnownMeleeNames[string.lower(tool.Name)] then return true end
    end
    return false
end

function Core.EquipWeapon(char, hum)
    if not char or not hum then return nil end
    local equipped = char:FindFirstChildOfClass("Tool")
    if equipped and Core.ToolMatchesCategory(equipped, Config.WeaponType) then
        return equipped
    end
    local bp = LP:FindFirstChild("Backpack")
    if bp then
        for _, tool in ipairs(bp:GetChildren()) do
            if Core.ToolMatchesCategory(tool, Config.WeaponType) then
                pcall(function() hum:EquipTool(tool) end)
                return tool
            end
        end
    end
    return nil
end

function Core.EnableHaki(char)
    if not Config.AutoHaki or not char or not State.CommF then return end
    if char:FindFirstChild("HasBuso") or char:GetAttribute("HasBuso") then return end
    if os.clock() < State.NextHakiAt then return end
    State.NextHakiAt = os.clock() + Config.HakiInterval
    task.spawn(function()
        pcall(function() State.CommF:InvokeServer("Buso") end)
    end)
end

function Core.GetBladeHits(root, maxRadius, priorityMob)
    local candidates = {}
    local enemies = workspace:FindFirstChild("Enemies")
    if not enemies or not root then return {} end

    local limit = maxRadius or 60
    local rootPos = root.Position

    for _, mob in ipairs(enemies:GetChildren()) do
        if not Core.IsMobBlacklisted(mob) or mob == priorityMob then
            local mobHum = mob:FindFirstChildOfClass("Humanoid")
            local mobRoot = mob:FindFirstChild("HumanoidRootPart")
            if mobHum and mobRoot and mobHum.Health > 0 then
                local dist = (rootPos - mobRoot.Position).Magnitude
                if dist <= limit then
                    local hitPart = mob:FindFirstChild("Head") or mobRoot
                    local owned = Core.IsNetworkOwnerSafe(mobRoot)
                    table.insert(candidates, {
                        mob = mob,
                        part = hitPart,
                        dist = dist,
                        prio = (mob == priorityMob) and 0 or (owned and 1 or 2),
                    })
                end
            end
        end
    end

    table.sort(candidates, function(a, b)
        if a.prio ~= b.prio then return a.prio < b.prio end
        return a.dist < b.dist
    end)

    local targets = {}
    local maxBatch = Config.MaxHitBatch or 10
    for i = 1, math.min(#candidates, maxBatch) do
        table.insert(targets, { candidates[i].mob, candidates[i].part })
    end
    return targets
end

function Core.FireAttackOnce(char, root, weapon, forceFallback)
    local now = os.clock()
    local minGap = Config.FastAttack and Config.AttackInterval or 0.22
    if now - State.LastAttackAt < minGap then return end
    State.LastAttackAt = now

    local hitFired = false
    local regAtk, regHit = Core.ResolveNetAttackRemotes()

    if Config.FastAttack and regAtk and regHit then
        pcall(function()
            local hits = Core.GetBladeHits(root, Config.HoverHeight + 45, State.CurrentMob)
            if #hits > 0 then
                for _, entry in ipairs(hits) do
                    State.EngagedMobs[entry[1]] = true
                end
                regAtk:FireServer(0)
                regHit:FireServer(hits[1][2], hits)
                hitFired = true
            end
        end)
    end

    if Config.FastAttack then
        local cf = Core.GetCombatController()
        local ac = cf and cf.activeController
        if ac and ac.blades and #ac.blades > 0 then
            pcall(function()
                ac.timeToNextAttack = 0
                ac.hitboxMagnitude = Config.HoverHeight + 45
                if typeof(ac.attack) == "function" then
                    ac:attack()
                    hitFired = true
                end
            end)
        end
    end

    if (not hitFired) or forceFallback then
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

function Core.FightSingleTarget(targetName, waitCF, allowBring, statusPrefix, char, hum, root)
    Core.EnableHaki(char)
    local weapon = Core.EquipWeapon(char, hum)
    local mob = Core.FindNearestMob(targetName, root)

    if not mob then
        if State.CurrentMob then Core.InvalidateSeaProgressCache() end
        State.CurrentMob = nil
        State.BringAnchorPos = nil
        State.BringTargetName = nil
        Core.ResetTargetTrack(nil, 0)
        UI.SetStatus(statusPrefix .. "Waiting " .. targetName .. "...")
        if waitCF then
            Core.MoveTo(waitCF, function()
                local _, _, r = Core.GetCharacter()
                return not State.Running or not State.Alive or (r and Core.FindNearestMob(targetName, r) ~= nil)
            end)
        end
        return false
    end

    State.CurrentMob = mob
    State.EngagedMobs[mob] = true
    local mobRoot = mob:FindFirstChild("HumanoidRootPart")
    local mobHum = mob:FindFirstChildOfClass("Humanoid")
    if not mobRoot or not mobHum or mobHum.Health <= 0 then
        State.CurrentMob = nil
        State.BringAnchorPos = nil
        State.BringTargetName = nil
        Core.ResetTargetTrack(nil, 0)
        Core.InvalidateSeaProgressCache()
        return false
    end

    if State.TargetTrack.mob ~= mob then
        Core.ResetTargetTrack(mob, mobHum.Health)
    elseif mobHum.Health < State.TargetTrack.lastHp then
        State.TargetTrack.lastHp = mobHum.Health
        State.TargetTrack.lastDamageAt = os.clock()
        State.TargetTrack.resyncTried = false
    end

    local activeHover = State.TargetTrack.resyncTried and math.min(Config.HoverHeight, 8) or Config.HoverHeight
    local mobPos = mobRoot.Position
    local hoverPos = Vector3.new(mobPos.X, mobPos.Y + activeHover, mobPos.Z)

    if (root.Position - hoverPos).Magnitude > 24 then
        UI.SetStatus(statusPrefix .. "Moving to " .. targetName .. "...")
        Core.MoveTo(Core.SafeUprightCF(hoverPos), function()
            if not State.Running or not State.Alive then return true end
            if not mob.Parent or mobHum.Health <= 0 or Core.IsMobBlacklisted(mob) then return true end
            local _, _, r = Core.GetCharacter()
            return r and (r.Position - mobRoot.Position).Magnitude <= (activeHover + 18)
        end)
        State.TargetTrack.lastDamageAt = os.clock()
    end

    char, hum, root = Core.GetCharacter()
    if not root or not mob.Parent or mobHum.Health <= 0 then
        State.CurrentMob = nil
        State.BringAnchorPos = nil
        State.BringTargetName = nil
        Core.ResetTargetTrack(nil, 0)
        Core.InvalidateSeaProgressCache()
        return false
    end

    local noDmg = os.clock() - State.TargetTrack.lastDamageAt
    if not State.TargetTrack.resyncTried and noDmg >= Config.StuckResyncDelay then
        State.TargetTrack.resyncTried = true
        State.BringAnchorPos = nil
        if allowBring then Core.ReleaseMobPhysics(mob, 6.0) end
        UI.SetStatus(statusPrefix .. "Resyncing " .. targetName .. "...")
        pcall(function()
            if typeof(sethiddenproperty) == "function" then
                sethiddenproperty(LP, "SimulationRadius", math.huge)
                pcall(sethiddenproperty, LP, "MaxSimulationRadius", math.huge)
            end
        end)
        task.wait(0.25)
        return false
    end

    if allowBring and State.TargetTrack.resyncTried and noDmg >= Config.StuckSkipDelay then
        Core.ReleaseMobPhysics(mob, Config.StuckBlacklistTime)
        State.StuckMobBlacklist[mob] = os.clock() + Config.StuckBlacklistTime
        State.CurrentMob = nil
        State.BringAnchorPos = nil
        State.BringTargetName = nil
        Core.ResetTargetTrack(nil, 0)
        UI.SetStatus(statusPrefix .. "Skipped stuck " .. targetName)
        return false
    end

    Core.CancelMove()
    Core.EnableStabilizer(root)

    local latestPos = mobRoot.Position
    local lockPos = Vector3.new(latestPos.X, latestPos.Y + activeHover, latestPos.Z)
    if (root.Position - lockPos).Magnitude > 38 then
        -- Jangan snap teleport jarak jauh (memicu rubberband anti-cheat), biarkan step berikutnya MoveTo halus
        State.BringTargetName = nil
        State.BringAnchorPos = nil
        return false
    end

    if allowBring and not Core.IsMobNoBring(mob) then
        State.BringTargetName = targetName
        State.BringAnchorPos = latestPos
    else
        State.BringTargetName = nil
        State.BringAnchorPos = nil
    end

    local lockCF = Core.SafeUprightCF(lockPos)
    if Core.IsValidCFrame(lockCF) then root.CFrame = lockCF end

    if weapon then
        UI.SetStatus(string.format("%sFighting %s (HP: %d)", statusPrefix, targetName, math.floor(mobHum.Health)))
    else
        UI.SetStatus("Equip " .. Config.WeaponType .. " weapon!")
    end
    return true
end

-- ================= PORTALS, FISHMAN WHIRLPOOL & AUTO-RESPAWN =================

function Core.TouchPartReliable(root, targetPart)
    if not root or not targetPart then return end
    if typeof(firetouchinterest) == "function" then
        pcall(function()
            firetouchinterest(root, targetPart, 0)
            task.wait(0.05)
            firetouchinterest(root, targetPart, 1)
        end)
    end
    pcall(function()
        root.CFrame = Core.SafeUprightCF(targetPart.Position + Vector3.new(0, 1.5, 0))
    end)
end

function Core.FindNearbyPortalPart(centerPos, maxDist)
    local bestPart, bestDist = nil, maxDist or 120
    local map = workspace:FindFirstChild("Map")
    if not map then return nil end

    local candidates = {}
    for _, name in ipairs({ "TeleportSpawn", "Whirlpool", "Fishman", "Underwater City", "SkyArea1", "SkyArea2", "Skylands", "Sky" }) do
        local c = map:FindFirstChild(name)
        if c then table.insert(candidates, c) end
    end

    local function Scan(container, requireKeyword)
        for _, desc in ipairs(container:GetDescendants()) do
            if desc:IsA("BasePart") then
                local hasTouch = desc:FindFirstChildOfClass("TouchTransmitter") ~= nil
                local nLow = string.lower(desc.Name)
                local hasKeyword = string.find(nLow, "entrance", 1, true)
                    or string.find(nLow, "whirlpool", 1, true)
                    or string.find(nLow, "portal", 1, true)
                    or string.find(nLow, "teleport", 1, true)
                if (requireKeyword and hasKeyword) or ((not requireKeyword) and (hasTouch or hasKeyword)) then
                    local d = (desc.Position - centerPos).Magnitude
                    if d < bestDist then
                        bestDist = d
                        bestPart = desc
                    end
                end
            end
        end
    end

    for _, c in ipairs(candidates) do Scan(c, false) end
    if not bestPart then Scan(map, true) end
    return bestPart
end

function Core.EnterFishmanWhirlpool()
    local _, _, root = Core.GetCharacter()
    if not root then return false end

    local threshold = Config.Sea1Portals.FishmanXThreshold
    if root.Position.X > threshold then return true end

    UI.SetStatus("Fishman: Requesting Underwater entrance...")
    pcall(function() State.CommF:InvokeServer("requestEntrance", Config.Sea1Portals.FishmanEntranceVec) end)
    task.wait(0.45)

    local _, _, afterFast = Core.GetCharacter()
    if afterFast and afterFast.Position.X > threshold then return true end

    UI.SetStatus("Fishman: Flying to Whirlpool...")
    if not Core.MoveTo(Config.Sea1Portals.WhirlpoolHoverCF, function()
        local _, _, r = Core.GetCharacter()
        return not State.Running or not State.Alive or (r and r.Position.X > threshold)
    end) then
        local _, _, chk = Core.GetCharacter()
        return chk ~= nil and chk.Position.X > threshold
    end

    local _, _, curRoot = Core.GetCharacter()
    if not curRoot then return false end
    if curRoot.Position.X > threshold then return true end

    UI.SetStatus("Fishman: Entering Whirlpool...")
    pcall(function() State.CommF:InvokeServer("requestEntrance", Config.Sea1Portals.FishmanEntranceVec) end)
    local portalPart = Core.FindNearbyPortalPart(Config.Sea1Portals.WhirlpoolCenterCF.Position, 140)
    if portalPart then Core.TouchPartReliable(curRoot, portalPart) end
    task.wait(0.35)

    _, _, curRoot = Core.GetCharacter()
    if curRoot and curRoot.Position.X > threshold then return true end

    if curRoot then
        UI.SetStatus("Fishman: Diving into Whirlpool...")
        Core.CancelMove()
        Core.DisableStabilizer()
        pcall(function()
            curRoot.CanTouch = true
            curRoot.CFrame = Config.Sea1Portals.WhirlpoolCenterCF
            curRoot.AssemblyLinearVelocity = Vector3.new(0, -35, 0)
        end)

        local diveDeadline = os.clock() + 0.95
        while State.Alive and State.Running and os.clock() < diveDeadline do
            local _, _, rNow = Core.GetCharacter()
            if not rNow then break end
            if rNow.Position.X > threshold then
                Core.EnableStabilizer(rNow)
                return true
            end
            pcall(function()
                rNow.CFrame = Config.Sea1Portals.WhirlpoolDiveCF
                rNow.AssemblyLinearVelocity = Vector3.new(0, -25, 0)
            end)
            if portalPart and portalPart.Parent then Core.TouchPartReliable(rNow, portalPart) end
            pcall(function() State.CommF:InvokeServer("requestEntrance", Config.Sea1Portals.FishmanEntranceVec) end)
            task.wait(0.22)
        end
    end

    local _, _, finalRoot = Core.GetCharacter()
    if finalRoot then
        Core.EnableStabilizer(finalRoot)
        if finalRoot.Position.X > threshold then return true end
        pcall(function() finalRoot.CFrame = Config.Sea1Portals.WhirlpoolHoverCF end)
    end
    return false
end

function Core.ExitFishmanToSurface()
    local char, hum, root = Core.GetCharacter()
    if not root then return false end

    local threshold = Config.Sea1Portals.FishmanXThreshold
    if root.Position.X <= threshold then return true end

    State.CurrentMob = nil
    State.BringAnchorPos = nil
    State.BringTargetName = nil
    Core.CancelMove()
    Core.DisableStabilizer()

    if Config.Sea1Portals.AutoRespawnOnExit and (os.clock() - State.LastFishmanRespawnAt > 15) then
        State.LastFishmanRespawnAt = os.clock()
        UI.SetStatus("Lv 450+: Respawning to surface...")
        local oldChar = char
        pcall(function()
            if hum and hum.Health > 0 then hum.Health = 0 elseif oldChar then oldChar:BreakJoints() end
        end)

        local spawnDeadline = os.clock() + 10.0
        while State.Alive and State.Running and os.clock() < spawnDeadline do
            local newChar, newHum, newRoot = Core.GetCharacter()
            if newChar and newChar ~= oldChar and newRoot and newHum and newHum.Health > 0 then
                task.wait(0.4)
                if newRoot.Position.X <= threshold then
                    UI.SetStatus("Back on surface! Continuing...")
                    return true
                else
                    UI.SetStatus("Home Point underwater, using portal...")
                    break
                end
            end
            task.wait(0.15)
        end
    end

    local _, _, curRoot = Core.GetCharacter()
    if not curRoot then return false end
    if curRoot.Position.X <= threshold then return true end

    UI.SetStatus("Exiting Underwater City via portal...")
    pcall(function() State.CommF:InvokeServer("requestEntrance", Config.Sea1Portals.FishmanExitVec) end)
    task.wait(0.5)

    _, _, curRoot = Core.GetCharacter()
    if curRoot and curRoot.Position.X <= threshold then return true end

    if Core.MoveTo(Config.Sea1Portals.FishmanExitCF) then
        local _, _, exitRoot = Core.GetCharacter()
        if exitRoot then
            local exitPart = Core.FindNearbyPortalPart(Config.Sea1Portals.FishmanExitCF.Position, 120)
            if exitPart then Core.TouchPartReliable(exitRoot, exitPart) end
            pcall(function() State.CommF:InvokeServer("requestEntrance", Config.Sea1Portals.FishmanExitVec) end)
            task.wait(0.6)
        end
    end

    local _, _, finalRoot = Core.GetCharacter()
    return finalRoot ~= nil and finalRoot.Position.X <= threshold
end

function Core.EnsureIsland(stage)
    if not State.CommF then return false end
    local _, _, root = Core.GetCharacter()
    if not root then return false end

    if State.CurrentSea == 1 and root.Position.X > Config.Sea1Portals.FishmanXThreshold and stage[6].Position.X < Config.Sea1Portals.FishmanXThreshold then
        return Core.ExitFishmanToSurface()
    end
    if State.CurrentSea == 1 and stage[6].Position.X > Config.Sea1Portals.FishmanXThreshold then
        return Core.EnterFishmanWhirlpool()
    end
    -- Sea 1: Keluar cepat dari Upper Skylands (Y > 4000) saat pindah ke pulau bawah / Lower Skylands
    if State.CurrentSea == 1 and root.Position.Y > 4000 and stage[6].Position.Y < 2000 then
        UI.SetStatus("Exiting Upper Skylands...")
        pcall(function() State.CommF:InvokeServer("requestEntrance", Config.Sea1Portals.SkyUpperOutVec) end)
        task.wait(0.55)
        _, _, root = Core.GetCharacter()
        if not root then return false end
    end

    -- Sea 1 Lower Skylands (Lv 150-189 SkyQuest & Lv 450-474 God's Guard): Warp via portal resmi Temple (Y=872.5)
    local isLowerSky = (State.CurrentSea == 1) and (
        stage[4] == "SkyQuest" or (stage[4] == "SkyExp1Quest" and stage[5] == 1)
    )
    if isLowerSky then
        local distToNpc = (root.Position - stage[6].Position).Magnitude
        local needWarp = (distToNpc > 950) or (root.Position.Y < 240)
        if needWarp and os.clock() >= State.NextSkyEntranceAt then
            State.NextSkyEntranceAt = os.clock() + Config.SkyEntranceCooldown
            UI.SetStatus("Skylands: Warping to Temple Entrance...")
            pcall(function() State.CommF:InvokeServer("requestEntrance", Config.Sea1Portals.SkyUpperOutVec) end)
            Core.RequestStreamNear(stage[6].Position)
            Core.RequestStreamNear(stage[7].Position)
            task.wait(0.6)
            _, _, root = Core.GetCharacter()
            if not root then return false end
        end
    end

    -- Sea 1 Upper Skylands (Lv 475-624 Shanda / Royal Squad / Royal Soldier, Y > 4000)
    local isUpperSky = (State.CurrentSea == 1) and (stage[6].Position.Y > 4000)
    if isUpperSky then
        if root.Position.Y > 4000 then
            return true
        end
        if os.clock() >= State.NextSkyEntranceAt then
            State.NextSkyEntranceAt = os.clock() + Config.SkyEntranceCooldown
            UI.SetStatus("Skylands: Entering Upper Skylands...")
            pcall(function() State.CommF:InvokeServer("requestEntrance", Config.Sea1Portals.SkyUpperInVec) end)
            Core.RequestStreamNear(stage[6].Position)
            Core.RequestStreamNear(stage[7].Position)
            task.wait(0.6)
            _, _, root = Core.GetCharacter()
            if not root then return false end
            if root.Position.Y > 4000 then return true end
        end
        -- Jika requestEntrance langsung belum tembus, warp ke Temple bawah dulu lalu sentuh portal Upper
        if (root.Position - Config.Sea1Portals.SkyFromCF.Position).Magnitude > 450 then
            UI.SetStatus("Skylands: Warping to Lower Temple...")
            pcall(function() State.CommF:InvokeServer("requestEntrance", Config.Sea1Portals.SkyUpperOutVec) end)
            task.wait(0.6)
            _, _, root = Core.GetCharacter()
            if not root then return false end
        end
        if (root.Position - Config.Sea1Portals.SkyFromCF.Position).Magnitude > 60 then
            if not Core.MoveTo(Config.Sea1Portals.SkyFromCF, function()
                local _, _, r = Core.GetCharacter()
                return not State.Running or not State.Alive or (r and r.Position.Y > 4000)
            end, "Moving to Sky Portal") then
                local _, _, chk = Core.GetCharacter()
                return chk ~= nil and chk.Position.Y > 4000
            end
        end
        _, _, root = Core.GetCharacter()
        if not root then return false end
        if root.Position.Y > 4000 then return true end
        pcall(function() State.CommF:InvokeServer("requestEntrance", Config.Sea1Portals.SkyUpperInVec) end)
        local skyPortal = Core.FindNearbyPortalPart(Config.Sea1Portals.SkyFromCF.Position, 95)
        if skyPortal then Core.TouchPartReliable(root, skyPortal) end
        task.wait(0.65)
        _, _, root = Core.GetCharacter()
        return root ~= nil and root.Position.Y > 4000
    end

    if State.CurrentSea == 2 and root.Position.Z > 20000 and stage[6].Position.Z < 20000 then
        UI.SetStatus("Exiting Cursed Ship...")
        pcall(function() State.CommF:InvokeServer("requestEntrance", Config.Sea2Portals.CursedShipOut) end)
        task.wait(0.5)
        local _, _, rOut = Core.GetCharacter()
        return rOut ~= nil and rOut.Position.Z < 20000
    end

    if State.CurrentSea == 3 and root.Position.Y < -1000 and stage[6].Position.Y > -500 then
        UI.SetStatus("Exiting Submerged Island...")
        pcall(function() State.CommF:InvokeServer("requestEntrance", Config.Sea3Portals.CastleOnSea) end)
        task.wait(0.5)
        _, _, root = Core.GetCharacter()
        if not root then return false end
    end

    if State.CurrentSea == 3 and not stage[8] and os.clock() >= State.NextSea3ShortcutAt and (root.Position - stage[6].Position).Magnitude > 4500 then
        local bestPortal = nil
        local bestDist = (root.Position - stage[6].Position).Magnitude
        for _, pVec in ipairs({ Config.Sea3Portals.CastleOnSea, Config.Sea3Portals.HydraIsland, Config.Sea3Portals.Mansion }) do
            local d = (pVec - stage[6].Position).Magnitude
            if d + 1200 < bestDist then
                bestDist = d
                bestPortal = pVec
            end
        end
        if bestPortal then
            State.NextSea3ShortcutAt = os.clock() + Config.Sea3ShortcutCooldown
            UI.SetStatus("Using Sea 3 Portal shortcut...")
            pcall(function() State.CommF:InvokeServer("requestEntrance", bestPortal) end)
            task.wait(0.45)
            _, _, root = Core.GetCharacter()
            if not root then return false end
        end
    end

    local entranceFrom, entranceTo = stage[8], stage[9]
    if not entranceFrom or not entranceTo then return true end
    if (root.Position - stage[6].Position).Magnitude < 2800 then return true end

    UI.SetStatus("Requesting island entrance...")
    pcall(function() State.CommF:InvokeServer("requestEntrance", entranceTo) end)
    task.wait(0.4)

    local _, _, afterRoot = Core.GetCharacter()
    if afterRoot and (afterRoot.Position - stage[6].Position).Magnitude < 2800 then return true end

    UI.SetStatus("Moving to island portal...")
    if not Core.MoveTo(entranceFrom) then return false end

    local _, _, newRoot = Core.GetCharacter()
    if not newRoot then return false end
    if (newRoot.Position - entranceFrom.Position).Magnitude < 90 then
        pcall(function() State.CommF:InvokeServer("requestEntrance", entranceTo) end)
        local pPart = Core.FindNearbyPortalPart(entranceFrom.Position, 120)
        if pPart then Core.TouchPartReliable(newRoot, pPart) end
        task.wait(0.6)
    end

    local _, _, finalRoot = Core.GetCharacter()
    return finalRoot ~= nil and (finalRoot.Position - stage[6].Position).Magnitude < 2800
end

-- ================= AUTO SEA 2 & AUTO SEA 3 QUEST ENGINES =================

function Core.RunAutoSea2Step(char, hum, root)
    if not State.CommF then return end
    State.QuestState = "SEA2_QUEST"
    State.BringAnchorPos = nil
    State.BringTargetName = nil
    UI.TargetLabel.Text = "Target: Sea 2 Unlock Quest"

    if root.Position.X > Config.Sea1Portals.FishmanXThreshold then
        Core.ExitFishmanToSurface()
        return
    end

    local now = os.clock()
    if now - State.Sea2Cache.fetchedAt >= Config.QuestProgressPollTTL then
        local okP, prog = pcall(function() return State.CommF:InvokeServer("DressrosaQuestProgress") end)
        local okD, dFlag = pcall(function() return State.CommF:InvokeServer("DressrosaQuestProgress", "Dressrosa") end)
        State.Sea2Cache.fetchedAt = now
        State.Sea2Cache.prog = (okP and typeof(prog) == "table") and prog or nil
        State.Sea2Cache.okDress = okD
        State.Sea2Cache.dressFlag = dFlag
    end

    local prog = State.Sea2Cache.prog
    if (prog and prog.KilledIceBoss == true) or (State.Sea2Cache.okDress and State.Sea2Cache.dressFlag == 0) then
        State.QuestCurrentCount, State.QuestRequiredCount = 4, 4
        UI.SetProgressText("Sea 2 Unlocked (4/4)")
        UI.SetStatus("Traveling to Second Sea...")
        pcall(function() State.CommF:InvokeServer("DressrosaQuestProgress", "Detective") end)
        task.wait(0.3)
        pcall(function() State.CommF:InvokeServer("TravelDressrosa") end)
        Core.InvalidateSeaProgressCache()
        task.wait(2.0)
        return
    end

    if not (prog and prog.TalkedDetective) and not (prog and prog.UsedKey) and not Core.HasTool("Key") then
        State.QuestCurrentCount, State.QuestRequiredCount = 1, 4
        UI.SetProgressText("Talk Detective (1/4)")
        UI.SetStatus("Sea 2: Moving to Military Detective...")
        if Core.MoveTo(Config.Sea2Unlock.DetectiveCF) then
            task.wait(0.2)
            pcall(function() State.CommF:InvokeServer("DressrosaQuestProgress", "Detective") end)
            Core.InvalidateSeaProgressCache()
            task.wait(0.5)
        end
        return
    end

    if not (prog and prog.UsedKey) and Core.HasTool("Key") then
        State.QuestCurrentCount, State.QuestRequiredCount = 2, 4
        UI.SetProgressText("Unlock Ice Door (2/4)")
        UI.SetStatus("Sea 2: Opening Frozen Village Ice Door...")
        if Core.MoveTo(Config.Sea2Unlock.IceDoorCF) then
            char, hum, root = Core.GetCharacter()
            if not root then return end
            local keyTool = Core.EquipToolByName(char, hum, "Key")
            task.wait(0.2)
            if keyTool then pcall(function() keyTool:Activate() end) end
            pcall(function()
                VU:CaptureController()
                VU:Button1Down(Vector2.new(1280, 672))
                VU:Button1Up(Vector2.new(1280, 672))
            end)
            pcall(function() State.CommF:InvokeServer("DressrosaQuestProgress", "Ice") end)
            Core.InvalidateSeaProgressCache()
            task.wait(0.6)
        end
        return
    end

    State.QuestCurrentCount, State.QuestRequiredCount = 3, 4
    UI.SetProgressText("Defeat Ice Admiral (3/4)")
    UI.TargetLabel.Text = "Target: Ice Admiral [Boss]"
    Core.FightSingleTarget(Config.Sea2Unlock.BossName, Config.Sea2Unlock.IceBossWait, false, "Sea 2: ", char, hum, root)
end

function Core.SolveColosseumPlates(root)
    if root and (root.Position - Config.Sea3Unlock.ColosseumCF.Position).Magnitude > 250 then
        UI.SetStatus("Sea 3: Moving to Colosseum Puzzle...")
        Core.MoveTo(Config.Sea3Unlock.ColosseumCF)
        return
    end

    local map = workspace:FindFirstChild("Map")
    local dressrosa = map and map:FindFirstChild("Dressrosa")
    local platesFolder = dressrosa and dressrosa:FindFirstChild("QuestPlates")
    if not platesFolder then
        UI.SetStatus("Sea 3: Waiting Colosseum plates...")
        Core.MoveTo(Config.Sea3Unlock.ColosseumCF)
        return
    end

    local symbolMap = {}
    for _, child in ipairs(platesFolder:GetChildren()) do
        local sym = child:GetAttribute("Symbol") or child:GetAttribute("Letter")
        if typeof(sym) ~= "string" or sym == "" then
            for _, d in ipairs(child:GetDescendants()) do
                if d:IsA("TextLabel") and d.Text ~= "" then
                    sym = string.gsub(d.Text, "%s+", "")
                    break
                elseif d:IsA("StringValue") and d.Value ~= "" then
                    sym = string.gsub(d.Value, "%s+", "")
                    break
                end
            end
        end
        if typeof(sym) == "string" and sym ~= "" then
            symbolMap[string.upper(sym)] = child
        end
    end

    local orderedPlates = {}
    for _, sym in ipairs(Config.Sea3Unlock.ColosseumPlateOrder) do
        local matched = symbolMap[string.upper(sym)]
        if matched then table.insert(orderedPlates, matched) end
    end
    if #orderedPlates == 0 then
        for i = 1, 8 do
            local p = platesFolder:FindFirstChild("Plate" .. tostring(i))
            if p then table.insert(orderedPlates, p) end
        end
    end

    for idx, plate in ipairs(orderedPlates) do
        if not State.Alive or not State.Running then return end
        local btn = plate:FindFirstChild("Button") or plate:FindFirstChildWhichIsA("BasePart")
        if btn and btn:IsA("BasePart") and btn.Color ~= Color3.fromRGB(75, 151, 75) then
            UI.SetStatus(string.format("Sea 3: Colosseum Plate %d/%d...", idx, #orderedPlates))
            if Core.MoveTo(Core.SafeUprightCF(btn.Position + Vector3.new(0, 2, 0))) then
                local _, _, curRoot = Core.GetCharacter()
                if curRoot then Core.TouchPartReliable(curRoot, btn) end
                task.wait(0.25)
            end
        end
    end
    Core.InvalidateSeaProgressCache()
end

function Core.RunAutoSea3Step(char, hum, root)
    if not State.CommF then return end
    State.QuestState = "SEA3_QUEST"
    UI.TargetLabel.Text = "Target: Sea 3 Unlock Quest"

    if root.Position.Z > 20000 then
        UI.SetStatus("Sea 3: Exiting Cursed Ship...")
        pcall(function() State.CommF:InvokeServer("requestEntrance", Config.Sea2Portals.CursedShipOut) end)
        task.wait(0.6)
        return
    end

    local now = os.clock()
    local c = State.Sea3Cache
    if now - c.fetchedAt >= Config.QuestProgressPollTTL then
        c.okZCheck, c.zCheck = pcall(function() return State.CommF:InvokeServer("ZQuestProgress", "Check") end)
        c.okZTable, c.zProg = pcall(function() return State.CommF:InvokeServer("ZQuestProgress") end)
        c.okBart, c.bartStatus = pcall(function() return State.CommF:InvokeServer("BartiloQuestProgress", "Bartilo") end)
        c.okTrevor, c.trevorRes = pcall(function() return State.CommF:InvokeServer("TalkTrevor", "1") end)
        c.fetchedAt = now
    end

    if not c.okZCheck and not c.okBart then
        UI.SetStatus("Sea 3: Retrying progress...")
        Core.InvalidateSeaProgressCache()
        task.wait(0.5)
        return
    end

    local killedIndra = (c.okZCheck and c.zCheck == 1)
        or (c.okZTable and typeof(c.zProg) == "table" and c.zProg.KilledIndraBoss == true)

    if killedIndra then
        State.CurrentMob, State.BringAnchorPos, State.BringTargetName = nil, nil, nil
        State.QuestCurrentCount, State.QuestRequiredCount = 6, 6
        UI.SetProgressText("Sea 3 Unlocked (6/6)")
        UI.SetStatus("Traveling to Third Sea...")
        Core.MoveTo(Config.Sea3Unlock.MrCaptainCF)
        task.wait(0.25)
        pcall(function() State.CommF:InvokeServer("TravelZou") end)
        Core.InvalidateSeaProgressCache()
        task.wait(2.5)
        return
    end

    if not c.okBart then
        Core.InvalidateSeaProgressCache()
        task.wait(0.4)
        return
    end

    if c.bartStatus ~= 3 then
        if c.bartStatus == 0 then
            State.QuestCurrentCount, State.QuestRequiredCount = 1, 6
            UI.TargetLabel.Text = "Target: Bartilo (50 Swan Pirates)"
            local qVis, qTitle, curK, reqK = Core.ReadQuestProgress(nil)
            if not qVis or not Core.QuestTitleMatchesMob(qTitle, "Swan Pirate") then
                UI.SetProgressText("Bartilo: Take Quest (1/6)")
                UI.SetStatus("Sea 3: Talking to Bartilo (Cafe)...")
                if qVis and not Core.QuestTitleMatchesMob(qTitle, "Swan Pirate") then
                    pcall(function() State.CommF:InvokeServer("AbandonQuest") end)
                    task.wait(0.25)
                end
                if Core.MoveTo(Config.Sea3Unlock.BartiloCF) then
                    task.wait(0.2)
                    pcall(function() State.CommF:InvokeServer("StartQuest", "BartiloQuest", 1) end)
                    Core.InvalidateSeaProgressCache()
                    task.wait(0.4)
                end
                return
            end
            UI.SetProgressText(string.format("Bartilo Pirates (%d/%d)", curK or 0, reqK or 50))
            Core.FightSingleTarget("Swan Pirate", Config.Sea3Unlock.SwanPirateAreaCF, true, "Bartilo: ", char, hum, root)
            return
        elseif c.bartStatus == 1 then
            State.QuestCurrentCount, State.QuestRequiredCount = 2, 6
            UI.SetProgressText("Bartilo: Defeat Jeremy (2/6)")
            UI.TargetLabel.Text = "Target: Jeremy [Boss]"
            Core.FightSingleTarget("Jeremy", Config.Sea3Unlock.JeremyCF, false, "Bartilo: ", char, hum, root)
            return
        elseif c.bartStatus == 2 then
            State.QuestCurrentCount, State.QuestRequiredCount = 3, 6
            UI.SetProgressText("Bartilo: Colosseum (3/6)")
            UI.TargetLabel.Text = "Target: Colosseum Puzzle"
            State.CurrentMob, State.BringAnchorPos, State.BringTargetName = nil, nil, nil
            Core.SolveColosseumPlates(root)
            return
        end
    end

    if not c.okTrevor then
        Core.InvalidateSeaProgressCache()
        task.wait(0.4)
        return
    end

    if c.trevorRes ~= 0 then
        State.QuestCurrentCount, State.QuestRequiredCount = 4, 6
        UI.SetProgressText("Unlock Don Swan Room (4/6)")
        UI.TargetLabel.Text = "Target: Trevor ($1M+ Fruit)"
        State.CurrentMob, State.BringAnchorPos, State.BringTargetName = nil, nil, nil
        if (root.Position - Config.Sea3Unlock.TrevorCF.Position).Magnitude > 25 then
            Core.MoveTo(Config.Sea3Unlock.TrevorCF)
        end
        pcall(function()
            State.CommF:InvokeServer("TalkTrevor", "1")
            State.CommF:InvokeServer("TalkTrevor", "2")
        end)
        Core.InvalidateSeaProgressCache()
        UI.SetStatus("Serahkan buah >= $1M ke Trevor untuk buka Don Swan!")
        task.wait(1.5)
        return
    end

    local readyIndra = (c.okZCheck and c.zCheck == 0)
        or (c.okZTable and typeof(c.zProg) == "table" and c.zProg.KilledDonSwan == true)

    if not readyIndra then
        State.QuestCurrentCount, State.QuestRequiredCount = 4, 6
        UI.SetProgressText("Defeat Don Swan (4/6)")
        UI.TargetLabel.Text = "Target: Don Swan [Boss]"
        if (root.Position - Config.Sea3Unlock.DonSwanCF.Position).Magnitude > 600 then
            pcall(function() State.CommF:InvokeServer("requestEntrance", Config.Sea3Unlock.SwanRoomPortal) end)
            task.wait(0.6)
            char, hum, root = Core.GetCharacter()
            if not root then return end
        end
        Core.FightSingleTarget("Don Swan", Config.Sea3Unlock.DonSwanCF, false, "Sea 3: ", char, hum, root)
        return
    end

    State.QuestCurrentCount, State.QuestRequiredCount = 5, 6
    UI.SetProgressText("Defeat rip_indra (5/6)")
    UI.TargetLabel.Text = "Target: rip_indra [Boss]"
    if (root.Position - Config.Sea3Unlock.DonSwanCF.Position).Magnitude < 350 then
        pcall(function() State.CommF:InvokeServer("requestEntrance", Config.Sea3Unlock.SwanRoomExit) end)
        task.wait(0.5)
        char, hum, root = Core.GetCharacter()
        if not root then return end
    end

    if Core.FindNearestMob("rip_indra", root) then
        Core.FightSingleTarget("rip_indra", Config.Sea3Unlock.RipIndraWaitCF, false, "Sea 3: ", char, hum, root)
        return
    end

    UI.SetStatus("Sea 3: Talking to King Red Head...")
    if Core.MoveTo(Config.Sea3Unlock.KingRedHeadCF) then
        task.wait(0.25)
        pcall(function() State.CommF:InvokeServer("ZQuestProgress", "Begin") end)
        Core.InvalidateSeaProgressCache()
        task.wait(1.0)
    end
end

-- ================= MOB FARMING & MAIN FSM STEP =================

function Core.FarmStageMobs(stage, level, char, hum, root)
    Core.EnableHaki(char)
    local weapon = Core.EquipWeapon(char, hum)

    local mob = State.CurrentMob
    if mob and mob.Parent and not Core.IsMobBlacklisted(mob) then
        local mh = mob:FindFirstChildOfClass("Humanoid")
        local mr = mob:FindFirstChild("HumanoidRootPart")
        if not mh or not mr or mh.Health <= 0 or not Core.NameMatches(mob.Name, stage[3]) then
            mob = nil
        end
    else
        mob = nil
    end

    if not mob then
        mob = Core.FindNearestMob(stage[3], root)
        State.CurrentMob = mob
        if mob then
            State.EngagedMobs[mob] = true
            local mh = mob:FindFirstChildOfClass("Humanoid")
            Core.ResetTargetTrack(mob, mh and mh.Health or 0)
        else
            Core.ResetTargetTrack(nil, 0)
        end
    else
        State.EngagedMobs[mob] = true
    end

    if not mob then
        State.CurrentMob = nil
        State.BringAnchorPos = nil
        State.BringTargetName = nil
        Core.ResetTargetTrack(nil, 0)

        local noMobElapsed = os.clock() - State.LastMobSeenAt
        if noMobElapsed >= 5.0 then
            State.SpawnNodesCache[tostring(State.CurrentSea) .. "_" .. stage[3]] = nil
        end

        if (not State.UIWasConfirmedVisible) and State.LocalKillCount == 0 and noMobElapsed >= Config.NoMobRecoveryTime then
            State.LastMobSeenAt = os.clock()
            State.QuestState = "TAKING_QUEST"
            UI.SetStatus("No quest/mob detected, re-taking quest...")
            return
        end

        UI.SetStatus(string.format("Finding %s (%d/%d)", stage[3], State.QuestCurrentCount, State.QuestRequiredCount))
        local nodes = Core.GetSpawnNodes(stage)
        if os.clock() - State.LastSpawnPatrolAt > 0.9 then
            State.SpawnPatrolIndex = (State.SpawnPatrolIndex % #nodes) + 1
            State.LastSpawnPatrolAt = os.clock()
        end
        Core.MoveTo(nodes[State.SpawnPatrolIndex] or nodes[1], function()
            local _, _, r = Core.GetCharacter()
            return not State.Running or not State.Alive or (r and Core.FindNearestMob(stage[3], r) ~= nil)
        end)
        return
    end

    State.LastMobSeenAt = os.clock()
    local mobRoot = mob:FindFirstChild("HumanoidRootPart")
    local mobHum = mob:FindFirstChildOfClass("Humanoid")
    if not mobRoot or not mobHum or mobHum.Health <= 0 then
        State.CurrentMob, State.BringAnchorPos, State.BringTargetName = nil, nil, nil
        Core.ResetTargetTrack(nil, 0)
        return
    end

    if State.TargetTrack.mob ~= mob then
        Core.ResetTargetTrack(mob, mobHum.Health)
    elseif mobHum.Health < State.TargetTrack.lastHp then
        State.TargetTrack.lastHp = mobHum.Health
        State.TargetTrack.lastDamageAt = os.clock()
        State.TargetTrack.resyncTried = false
    end

    local activeHover = State.TargetTrack.resyncTried and math.min(Config.HoverHeight, 8) or Config.HoverHeight
    local mobPos = mobRoot.Position
    local hoverPos = Vector3.new(mobPos.X, mobPos.Y + activeHover, mobPos.Z)

    if (root.Position - hoverPos).Magnitude > 24 then
        UI.SetStatus(string.format("Moving to %s (%d/%d)", stage[3], State.QuestCurrentCount, State.QuestRequiredCount))
        Core.MoveTo(Core.SafeUprightCF(hoverPos), function()
            if not State.Running or not State.Alive then return true end
            if not mob.Parent or mobHum.Health <= 0 or Core.IsMobBlacklisted(mob) then return true end
            local _, _, r = Core.GetCharacter()
            return r and (r.Position - mobRoot.Position).Magnitude <= (activeHover + 18)
        end)
        State.TargetTrack.lastDamageAt = os.clock()
    end

    char, hum, root = Core.GetCharacter()
    if not root or not mob.Parent or mobHum.Health <= 0 then
        State.CurrentMob, State.BringAnchorPos, State.BringTargetName = nil, nil, nil
        Core.ResetTargetTrack(nil, 0)
        return
    end

    local noDmg = os.clock() - State.TargetTrack.lastDamageAt
    if not State.TargetTrack.resyncTried and noDmg >= Config.StuckResyncDelay then
        State.TargetTrack.resyncTried = true
        State.BringAnchorPos = nil
        Core.ReleaseMobPhysics(mob, 8.0)
        UI.SetStatus("Resyncing stuck " .. stage[3] .. "...")
        pcall(function()
            if typeof(sethiddenproperty) == "function" then
                sethiddenproperty(LP, "SimulationRadius", math.huge)
                pcall(sethiddenproperty, LP, "MaxSimulationRadius", math.huge)
            end
        end)
        task.wait(0.35)
        return
    end

    if State.TargetTrack.resyncTried and noDmg >= Config.StuckSkipDelay then
        Core.ReleaseMobPhysics(mob, Config.StuckBlacklistTime)
        State.StuckMobBlacklist[mob] = os.clock() + Config.StuckBlacklistTime
        State.CurrentMob, State.BringAnchorPos, State.BringTargetName = nil, nil, nil
        Core.ResetTargetTrack(nil, 0)
        UI.SetStatus("Skipped bugged " .. stage[3] .. ", switching...")
        return
    end

    Core.CancelMove()
    Core.EnableStabilizer(root)

    local latestPos = mobRoot.Position
    local lockPos = Vector3.new(latestPos.X, latestPos.Y + activeHover, latestPos.Z)
    if (root.Position - lockPos).Magnitude > 38 then
        -- Hindari instant teleport jarak jauh yang memicu rubberband anti-cheat di Skylands
        State.BringAnchorPos = nil
        State.BringTargetName = nil
        return
    end

    if not Core.IsMobNoBring(mob) then
        State.BringTargetName = stage[3]
        State.BringAnchorPos = latestPos
    else
        State.BringAnchorPos = nil
    end

    local lockCF = Core.SafeUprightCF(lockPos)
    if Core.IsValidCFrame(lockCF) then root.CFrame = lockCF end

    if weapon then
        UI.SetStatus(string.format("Farming %s (%d/%d)", stage[3], State.QuestCurrentCount, State.QuestRequiredCount))
    else
        UI.SetStatus("Equip " .. Config.WeaponType .. " weapon!")
    end
end

function Core.Step()
    if not State.CommF then return end
    local data = LP:FindFirstChild("Data")
    local lvObj = data and data:FindFirstChild("Level")
    if not lvObj then
        UI.SetStatus("Waiting player data...")
        return
    end

    local level = lvObj.Value
    UI.LevelLabel.Text = string.format("Lv. %d / %d", level, Core.GetCurrentSeaCap())

    Core.ProcessAutoStats()

    local char, hum, root = Core.GetCharacter()
    if not root then
        Core.DisableStabilizer()
        UI.SetStatus("Waiting character spawn...")
        return
    end

    if State.CurrentSea == 1 and level >= Config.MaxLevel.Sea1 then
        if Config.AutoNextSea then Core.RunAutoSea2Step(char, hum, root); return
        else Core.StopFarmWithMessage("Lv 700 reached! Enable Auto Sea 2."); return end
    elseif State.CurrentSea == 2 and level >= Config.MaxLevel.Sea2 then
        if Config.AutoNextSea then Core.RunAutoSea3Step(char, hum, root); return
        else Core.StopFarmWithMessage("Lv 1500 reached! Enable Auto Sea 3."); return end
    elseif State.CurrentSea == 3 and level >= Config.MaxLevel.Sea3 then
        Core.StopFarmWithMessage(string.format("Lv %d reached! Sea 3 Completed.", Config.MaxLevel.Sea3))
        return
    end

    if State.QuestState == "SEA2_QUEST" or State.QuestState == "SEA3_QUEST" then
        Core.ResetQuestFSM()
    end

    if State.QuestState == "IDLE" then
        local desiredStage = Core.GetStageForLevel(level)
        if not desiredStage then
            UI.SetStatus("No stage found for Lv " .. level)
            return
        end

        State.LockedStage = desiredStage
        State.LocalKillCount = 0
        State.CountedDeadMobs = {}
        UI.TargetLabel.Text = "Target: " .. desiredStage[3]

        local qVis, qTitle, curK, reqK, hasCur, hasReq = Core.ReadQuestProgress(desiredStage)
        if hasCur then State.LocalKillCount = curK end
        State.QuestCurrentCount = curK or 0
        State.QuestRequiredCount = (hasReq and reqK) or desiredStage[10] or 8

        if qVis then
            if not Core.QuestTitleMatchesMob(qTitle, desiredStage[3]) then
                UI.SetStatus("Abandoning outdated quest...")
                pcall(function() State.CommF:InvokeServer("AbandonQuest") end)
                task.wait(0.3)
                State.UIWasConfirmedVisible = false
                UI.SetProgressText("Taking Quest...")
                State.QuestState = "TAKING_QUEST"
                return
            end
            State.UIWasConfirmedVisible = true
            UI.SetProgressText(string.format("%s (%d/%d)", desiredStage[3], State.QuestCurrentCount, State.QuestRequiredCount))
            State.QuestState = "FARMING"
            return
        end

        State.UIWasConfirmedVisible = false
        UI.SetProgressText("Taking Quest...")
        State.QuestState = "TAKING_QUEST"
        return
    end

    local stage = State.LockedStage
    if not stage then
        Core.ResetQuestFSM()
        return
    end

    UI.TargetLabel.Text = "Target: " .. stage[3]
    local qVis, qTitle, curK, reqK, hasCur, hasReq = Core.ReadQuestProgress(stage)

    if State.QuestState == "TAKING_QUEST" then
        if qVis then
            if Core.QuestTitleMatchesMob(qTitle, stage[3]) then
                State.UIWasConfirmedVisible = true
                if hasCur then State.LocalKillCount = curK end
                State.QuestCurrentCount = curK or 0
                State.QuestRequiredCount = (hasReq and reqK) or stage[10] or 8
                State.QuestState = "FARMING"
                return
            else
                UI.SetStatus("Abandoning old quest...")
                pcall(function() State.CommF:InvokeServer("AbandonQuest") end)
                task.wait(0.35)
                return
            end
        end

        if not Core.EnsureIsland(stage) then return end

        local npcLabel = "Moving to " .. (stage[11] or stage[4])
        UI.SetStatus(npcLabel)
        local npcCF, isLive = Core.ResolveQuestNPCCF(stage)
        Core.RequestStreamNear(npcCF.Position)
        local moved = Core.MoveTo(npcCF, nil, npcLabel)

        char, hum, root = Core.GetCharacter()
        if not root then return end

        if not moved and (root.Position - npcCF.Position).Magnitude > 28 then
            -- Emergency Skylands Entrance recovery jika rubberband saat terbang ke NPC Skylands
            if State.CurrentSea == 1 and (stage[4] == "SkyQuest" or stage[4] == "SkyExp1Quest" or stage[4] == "SkyExp2Quest") and os.clock() >= State.NextSkyEntranceAt then
                State.NextSkyEntranceAt = os.clock() + Config.SkyEntranceCooldown
                local targetPortal = (stage[6].Position.Y > 4000) and Config.Sea1Portals.SkyUpperInVec or Config.Sea1Portals.SkyUpperOutVec
                UI.SetStatus("Skylands Recovery: Warping to Portal...")
                pcall(function() State.CommF:InvokeServer("requestEntrance", targetPortal) end)
                task.wait(0.6)
            end
            return
        end

        if not isLive then task.wait(0.25) end
        npcCF, isLive = Core.ResolveQuestNPCCF(stage)
        char, hum, root = Core.GetCharacter()
        if not root then return end

        local standCF = Core.SafeUprightCF(npcCF.Position + Vector3.new(0, 3.0, 0))
        local remDist = (root.Position - standCF.Position).Magnitude
        if remDist > 24 then
            if not Core.MoveTo(standCF, nil, npcLabel) then
                char, hum, root = Core.GetCharacter()
                if not root or (root.Position - npcCF.Position).Magnitude > 32 then
                    return
                end
            end
            char, hum, root = Core.GetCharacter()
            if not root then return end
        elseif remDist > 6 then
            root.CFrame = standCF
        end

        Core.EnableStabilizer(root)
        Core.RequestStreamNear(stage[7].Position)
        task.wait(Config.QuestSettleDelay)

        UI.SetStatus("Taking Quest: " .. stage[3])
        pcall(function() State.CommF:InvokeServer("StartQuest", stage[4], stage[5]) end)

        State.LocalKillCount = 0
        State.CountedDeadMobs = {}
        State.EngagedMobs = {}
        State.LastMobSeenAt = os.clock()
        State.QuestVerifyRetried = false
        State.QuestVerifyDeadline = os.clock() + Config.QuestVerifyWindow
        State.QuestState = "VERIFYING_QUEST"
        return
    end

    if State.QuestState == "VERIFYING_QUEST" then
        if qVis and Core.QuestTitleMatchesMob(qTitle, stage[3]) then
            State.UIWasConfirmedVisible = true
            State.QuestTakeFailures = 0
            if hasCur then State.LocalKillCount = curK end
            State.QuestCurrentCount = curK or 0
            State.QuestRequiredCount = (hasReq and reqK) or stage[10] or 8
            State.CurrentMob = nil
            State.LastMobSeenAt = os.clock()
            UI.SetProgressText(string.format("%s (%d/%d)", stage[3], State.QuestCurrentCount, State.QuestRequiredCount))
            UI.SetStatus(string.format("Quest active! Farming %s", stage[3]))
            State.QuestState = "FARMING"
            return
        end

        if not State.QuestVerifyRetried and (State.QuestVerifyDeadline - os.clock()) <= (Config.QuestVerifyWindow * 0.5) then
            State.QuestVerifyRetried = true
            local liveCF = Core.ResolveQuestNPCCF(stage)
            local _, _, curR = Core.GetCharacter()
            if curR and (curR.Position - liveCF.Position).Magnitude > 14 then
                Core.MoveTo(Core.SafeUprightCF(liveCF.Position + Vector3.new(0, 3.0, 0)))
            end
            pcall(function() State.CommF:InvokeServer("StartQuest", stage[4], stage[5]) end)
        end

        if os.clock() >= State.QuestVerifyDeadline then
            State.QuestTakeFailures += 1
            if State.QuestTakeFailures < Config.MaxQuestTakeRetries then
                UI.SetStatus(string.format("Quest retry (%d/%d)...", State.QuestTakeFailures, Config.MaxQuestTakeRetries))
                State.QuestState = "TAKING_QUEST"
                return
            end
            State.QuestTakeFailures = 0
            State.UIWasConfirmedVisible = false
            State.QuestCurrentCount = 0
            State.QuestRequiredCount = stage[10] or 8
            State.CurrentMob = nil
            State.LastMobSeenAt = os.clock()
            UI.SetProgressText(string.format("%s (0/%d)", stage[3], State.QuestRequiredCount))
            UI.SetStatus("Farming " .. stage[3] .. "...")
            State.QuestState = "FARMING"
            return
        end

        UI.SetStatus("Activating quest...")
        return
    end

    if State.QuestState == "FARMING" then
        if State.CurrentSea == 1 and stage[4] == "FishmanQuest" and level >= 450 then
            pcall(function() State.CommF:InvokeServer("AbandonQuest") end)
            Core.ResetQuestFSM()
            return
        end

        if qVis then
            State.UIWasConfirmedVisible = true
            if hasCur then
                State.QuestCurrentCount = curK
                State.LocalKillCount = curK
            else
                State.QuestCurrentCount = State.LocalKillCount
            end
            if hasReq and reqK and reqK > 0 then
                State.QuestRequiredCount = reqK
            end
        else
            if State.UIWasConfirmedVisible then
                State.BringAnchorPos, State.BringTargetName = nil, nil
                State.QuestCompletionStartedAt = os.clock()
                State.QuestState = "VERIFYING_COMPLETION"
                UI.SetStatus("Quest completed! Verifying...")
                return
            end
            State.QuestCurrentCount = State.LocalKillCount
            if State.QuestRequiredCount <= 0 then State.QuestRequiredCount = stage[10] or 8 end
            if State.QuestCurrentCount >= State.QuestRequiredCount then
                State.BringAnchorPos, State.BringTargetName = nil, nil
                State.QuestCompletionStartedAt = os.clock()
                State.QuestState = "VERIFYING_COMPLETION"
                UI.SetStatus("Targets defeated! Completing...")
                return
            end
        end

        UI.SetProgressText(string.format("%s (%d/%d)", stage[3], State.QuestCurrentCount, State.QuestRequiredCount))
        if not Core.EnsureIsland(stage) then return end

        char, hum, root = Core.GetCharacter()
        if not root then return end
        Core.FarmStageMobs(stage, level, char, hum, root)
        return
    end

    if State.QuestState == "VERIFYING_COMPLETION" then
        if State.UIWasConfirmedVisible and qVis then
            State.QuestCurrentCount = curK or State.QuestCurrentCount
            State.QuestState = "FARMING"
            return
        end
        if os.clock() - State.QuestCompletionStartedAt < Config.QuestCompleteDelay then
            State.QuestCurrentCount = State.QuestRequiredCount
            UI.SetProgressText(string.format("Completed! (%d/%d)", State.QuestRequiredCount, State.QuestRequiredCount))
            UI.SetStatus("Preparing next quest...")
            return
        end
        Core.ResetQuestFSM()
    end
end

-- ================= FAST ATTACK THREAD =================

task.spawn(function()
    while State.Alive do
        task.wait(Config.FastAttack and Config.AttackInterval or 0.25)
        local activeCombat = (State.QuestState == "FARMING" or State.QuestState == "SEA2_QUEST" or State.QuestState == "SEA3_QUEST")
        if State.Running and State.MainLoopStarted and activeCombat and State.CurrentMob and State.CurrentMob.Parent then
            pcall(function()
                local char, hum, root = Core.GetCharacter()
                local mobHum = State.CurrentMob:FindFirstChildOfClass("Humanoid")
                local mobRoot = State.CurrentMob:FindFirstChild("HumanoidRootPart")
                if char and hum and root and mobHum and mobRoot and mobHum.Health > 0 then
                    if (root.Position - mobRoot.Position).Magnitude <= (Config.HoverHeight + 35) then
                        local weapon = Core.EquipWeapon(char, hum)
                        local needFallback = (State.TargetTrack.mob == State.CurrentMob) and ((os.clock() - State.TargetTrack.lastDamageAt) >= 0.7)
                        Core.FireAttackOnce(char, root, weapon, needFallback)
                    end
                end
            end)
        end
    end
end)

-- ================= UI INTERACTION & DRAG =================

function UI.SetRunning(on)
    if on and (not State.Alive or not State.MainLoopStarted) then
        State.Running = false
        UI.SyncToggleVisuals()
        UI.SetStatus(State.InitErrorReason or "Waiting initialization...")
        return
    end

    State.Running = on
    UI.SyncToggleVisuals()

    if not on then
        Core.CancelMove()
        Core.DisableStabilizer()
        Core.RestoreCharacterPhysics()
        State.BringAnchorPos, State.BringTargetName = nil, nil
        UI.SetStatus("Stopped")
    else
        State.SpawnNodesCache = {}
        State.NoBringMobs = {}
        State.StuckMobBlacklist = {}
        Core.InvalidateSeaProgressCache()
        Core.ResetQuestFSM()
        UI.SetStatus("Restarting...")
    end
end

function UI.BindEvents()
    UI.ToggleBtn.MouseButton1Click:Connect(function() UI.SetRunning(not State.Running) end)
    UI.MinBtn.MouseButton1Click:Connect(function() UI.SetUIOpen(false) end)
    UI.HeightMinusBtn.MouseButton1Click:Connect(function() UI.SetHoverHeight(Config.HoverHeight - Config.HoverStep) end)
    UI.HeightPlusBtn.MouseButton1Click:Connect(function() UI.SetHoverHeight(Config.HoverHeight + Config.HoverStep) end)

    UI.WeaponBtn.MouseButton1Click:Connect(function()
        if Config.WeaponType == "Melee" then
            Config.WeaponType = "Sword"
            UI.WeaponStroke.Color = Theme.Amber
        else
            Config.WeaponType = "Melee"
            UI.WeaponStroke.Color = Theme.Accent
        end
        UI.WeaponBtn.Text = "Weapon: " .. Config.WeaponType
        local char, hum = Core.GetCharacter()
        if char and hum then Core.EquipWeapon(char, hum) end
        UI.SetStatus("Weapon: " .. Config.WeaponType)
    end)

    UI.StatsBtn.MouseButton1Click:Connect(function()
        if Config.AutoStatsMode == "Melee" then
            Config.AutoStatsMode = "Sword"
            UI.StatsStroke.Color = Theme.Amber
        elseif Config.AutoStatsMode == "Sword" then
            Config.AutoStatsMode = "OFF"
            UI.StatsStroke.Color = Theme.Border
        else
            Config.AutoStatsMode = "Melee"
            UI.StatsStroke.Color = Theme.Accent
        end
        UI.StatsBtn.Text = "Stats: " .. Config.AutoStatsMode
        State.NextStatAt = 0
        Core.ProcessAutoStats()
    end)

    UI.SwFastAtk.Button.MouseButton1Click:Connect(function()
        Config.FastAttack = not Config.FastAttack
        UI.SwFastAtk.SetVisual(Config.FastAttack)
    end)

    UI.SwBringMob.Button.MouseButton1Click:Connect(function()
        Config.BringMob = not Config.BringMob
        UI.SwBringMob.SetVisual(Config.BringMob)
    end)

    UI.SwNextSea.Button.MouseButton1Click:Connect(function()
        Config.AutoNextSea = not Config.AutoNextSea
        UI.SwNextSea.SetVisual(Config.AutoNextSea)
        Core.InvalidateSeaProgressCache()
    end)

    UI.SwHaki.Button.MouseButton1Click:Connect(function()
        Config.AutoHaki = not Config.AutoHaki
        UI.SwHaki.SetVisual(Config.AutoHaki)
    end)

    UI.RedeemBtn.MouseButton1Click:Connect(function()
        Core.RedeemAllCodes()
    end)

    local dragPanel, dragFloat, floatMoved = false, false, false
    local pStart, pOrigin, fStart, fOrigin

    UI.Header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragPanel = true
            pStart = input.Position
            pOrigin = UI.Main.Position
            local c
            c = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragPanel = false
                    if c then c:Disconnect() end
                end
            end)
        end
    end)

    UI.FloatBtn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragFloat = true
            floatMoved = false
            fStart = input.Position
            fOrigin = UI.FloatBtn.Position
            local c
            c = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragFloat = false
                    if c then c:Disconnect() end
                end
            end)
        end
    end)

    UI.FloatBtn.MouseButton1Click:Connect(function()
        if not floatMoved then UI.SetUIOpen(not State.IsUIOpen) end
    end)

    Conn.UISChanged = UIS.InputChanged:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseMovement then
            return
        end
        if dragPanel then
            local d = input.Position - pStart
            UI.Main.Position = UDim2.new(pOrigin.X.Scale, pOrigin.X.Offset + d.X, pOrigin.Y.Scale, pOrigin.Y.Offset + d.Y)
        elseif dragFloat then
            local d = input.Position - fStart
            if d.Magnitude > 6 then floatMoved = true end
            if floatMoved then
                UI.FloatBtn.Position = UDim2.new(fOrigin.X.Scale, fOrigin.X.Offset + d.X, fOrigin.Y.Scale, fOrigin.Y.Offset + d.Y)
            end
        end
    end)

    Conn.UISBegan = UIS.InputBegan:Connect(function(input, gp)
        if not gp and input.KeyCode == Config.ToggleKey then
            UI.SetUIOpen(not State.IsUIOpen)
        end
    end)

    Conn.Idled = LP.Idled:Connect(function()
        pcall(function()
            VU:CaptureController()
            VU:ClickButton2(Vector2.zero)
        end)
    end)
end

UI.BindEvents()

-- ================= CLEANUP =================

function Core.DisconnectInputListeners()
    for _, key in ipairs({ "UISChanged", "UISBegan", "Idled" }) do
        if Conn[key] then Conn[key]:Disconnect(); Conn[key] = nil end
    end
end

env.BFAutoFarmStop = function()
    State.Alive = false
    State.Running = false
    if State.UIAnimTween then pcall(function() State.UIAnimTween:Cancel() end); State.UIAnimTween = nil end
    Core.CancelMove()
    Core.DisableStabilizer()
    Core.RestoreCharacterPhysics()
    Core.StopBackgroundServices()
    Core.DisconnectInputListeners()
    if UI.Gui then pcall(function() UI.Gui:Destroy() end) end
end

-- ================= INITIALIZATION =================

if State.CurrentSea == 0 then
    UI.SetStatus("Detecting Sea (" .. tostring(game.PlaceId) .. ")...")
    local dl = os.clock() + 8.0
    while State.CurrentSea == 0 and os.clock() < dl do
        task.wait(0.25)
        State.CurrentSea = Core.DetectCurrentSea()
    end
end

UI.SeaPill.Text = UI.GetSeaBadgeText()
UI.SwNextSea.Label.Text = UI.GetNextSeaLabel()

if State.CurrentSea == 0 then
    State.InitErrorReason = "Unsupported PlaceId: " .. tostring(game.PlaceId)
    State.Running, State.Alive = false, false
    UI.SyncToggleVisuals()
    UI.SetStatus(State.InitErrorReason)
    Core.DisconnectInputListeners()
    warn("[TineHub] " .. State.InitErrorReason)
    return
end

local Remotes = RS:WaitForChild("Remotes", 30)
State.CommF = Remotes and Remotes:WaitForChild("CommF_", 30)
State.RedeemRemote = Remotes and Remotes:FindFirstChild("Redeem")

if not State.CommF then
    State.InitErrorReason = "Remote CommF_ unavailable"
    State.Running, State.Alive = false, false
    UI.SyncToggleVisuals()
    UI.SetStatus(State.InitErrorReason)
    Core.DisconnectInputListeners()
    return
end

if not LP.Team then
    UI.SetStatus("Selecting team: " .. Config.Team .. "...")
    pcall(function() State.CommF:InvokeServer("SetTeam", Config.Team) end)
    task.wait(0.5)
end

if not LP.Character then
    UI.SetStatus("Waiting character spawn...")
    LP.CharacterAdded:Wait()
end

local Data = LP:WaitForChild("Data", 30)
local LevelValue = Data and Data:WaitForChild("Level", 30)

if not LevelValue then
    State.InitErrorReason = "Level data unavailable"
    State.Running, State.Alive = false, false
    UI.SyncToggleVisuals()
    UI.SetStatus(State.InitErrorReason)
    Core.DisconnectInputListeners()
    return
end

Core.StartBackgroundServices()
State.MainLoopStarted = true
UI.SetStatus(string.format("Ready (Sea %d | %s)", State.CurrentSea, Config.WeaponType))

-- ================= MAIN LOOP =================

task.spawn(function()
    while State.Alive do
        task.wait(0.03)
        if State.Running then
            local ok, err = pcall(Core.Step)
            if not ok then
                UI.SetStatus("Error - check console")
                warn("[TineHub] " .. tostring(err))
            end
        end
    end
end)

print(string.format("[TineHub] Auto Farm v12 loaded (Sea %d | PlaceId %d | %s)", State.CurrentSea, game.PlaceId, Config.WeaponType))
