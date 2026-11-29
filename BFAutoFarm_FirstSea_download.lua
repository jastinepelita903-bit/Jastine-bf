--[[
    TINE HUB - BLOX FRUITS AUTO LEVEL (SEA 1, SEA 2 & SEA 3: LV 1-2800) [V10 SKYLANDS LV450 & ANTI-STUCK FIX]
    Single File | Multi-PlaceId + Map Sea Detection | Weapon Switcher (Melee / Sword)
    Auto Stats Switcher (Melee / Sword / OFF) | Cached FastAttack | Heartbeat BringMob
    Fast FSM | Auto Sea 2 Quest | Auto Sea 3 Quest | Full Sea 1/2/3 DB | Redeem All Codes

    BUILD / COORDINATE NOTE:
    Koordinat CFrame di Config & tabel Stages bersifat update-dependent (terutama jika ada map rework).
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

-- ================= CONFIGURATION =================

local Config = {
    -- Mendukung PlaceId lama & PlaceId baru Blox Fruits
    PlaceIds = {
        Sea1 = { 2753915549, 85211729168715 },
        Sea2 = { 4442272183, 79091703265657 },
        Sea3 = { 7449423635, 100117331123089 },
    },
    UniverseId = 994732206,

    MaxLevel = {
        Sea1 = 700,
        Sea2 = 1500,
        Sea3 = 2800, -- Normal quest grinding cap (Update 30 Island Secrets -> 3000)
    },

    Team = "Pirates",
    WeaponType = "Melee",      -- "Melee" atau "Sword" (bisa diganti live lewat tombol UI)
    AutoStatsMode = "Melee",   -- "Melee", "Sword", atau "OFF" (bisa diganti live lewat tombol UI)
    MaxStatLevel = 2800,       -- Ubah ke 3000 jika mengejar cap Island Secrets

    TweenSpeed = 340,          -- Turunkan ke 300 jika rubberband

    HoverHeight = 16,          -- Sweet spot hitbox Melee/Sword + aman
    HoverMin = 5,
    HoverMax = 40,
    HoverStep = 5,

    BringMobRadius = 230,       -- Radius aman agar tetap masuk Network Ownership server (anti ghost/desync NPC)
    MaxHitBatch = 10,           -- Batas jumlah mob per paket RegisterHit agar tidak ditolak server
    StuckResyncDelay = 1.6,     -- Detik tanpa pengurangan HP sebelum release BringMob & resync posisi asli server
    StuckSkipDelay = 3.4,       -- Detik tanpa pengurangan HP sebelum blacklist sementara NPC yang nge-bug
    StuckBlacklistTime = 8.0,   -- Durasi skip NPC bermasalah (detik)
    Sea3ShortcutCooldown = 6.0, -- Cooldown shortcut portal Sea 3 (anti-spam saat combat/belum unlock)

    FastAttack = true,
    BringMob = true,
    AutoHaki = true,
    AutoNextSea = true,        -- Sea 1 Lv 700+ -> Auto Sea 2 | Sea 2 Lv 1500+ -> Auto Sea 3

    AttackInterval = 0.04,
    HakiInterval = 8.0,
    StatInterval = 1.0,
    SimRadiusInterval = 1.0,
    QuestProgressPollTTL = 1.5,

    QuestSettleDelay = 0.12,
    QuestVerifyWindow = 0.90,
    QuestCompleteDelay = 0.12,
    NoMobRecoveryTime = 6.5,   -- Jika tanpa quest & tidak ketemu mob selama 6.5s, balik ambil quest ke NPC live
    MoveStallInterval = 0.65,  -- Deteksi rubberband/nyangkut awan saat MoveTo

    StartMinimized = false,
    ToggleKey = Enum.KeyCode.RightShift,

    -- Sea 1 Portal & Underwater City (Fishman Island Lv 375-449) Config
    -- [VERIFY IN-GAME if First Sea map reworked]
    Sea1Portals = {
        WhirlpoolHoverCF   = CFrame.new(3864.6884765625, 18.0, -1926.214111328125),
        WhirlpoolCenterCF  = CFrame.new(3864.6884765625, 5.5, -1926.214111328125),
        WhirlpoolDiveCF    = CFrame.new(3864.6884765625, -2.5, -1926.214111328125),
        FishmanEntranceVec = Vector3.new(61163.8515625, 11.6796875, 1819.7841796875),
        FishmanExitVec     = Vector3.new(3864.6884765625, 6.7370100021362305, -1926.214111328125),
        FishmanExitCF      = CFrame.new(61163.8515625, 11.6796875, 1819.7841796875),
        FishmanXThreshold  = 40000, -- X > 40000 berarti avatar berada di dalam Underwater City
        AutoRespawnOnExit  = true,  -- Otomatis respawn ke permukaan saat Lv 450+ keluar dari pulau bawah air
        SkyUpperInVec      = Vector3.new(-7894.61767578125, 5547.1416015625, -380.29119873046875),
        SkyUpperOutVec     = Vector3.new(-4607.82275390625, 872.54248046875, -1667.556884765625),
        SkyFromCF          = CFrame.new(-4607.82275390625, 872.54248046875, -1667.556884765625),
    },

    -- Sea 2 Unlock Quest Coordinates (Sea 1, Lv 700+) [VERIFY IN-GAME if First Sea reworked]
    Sea2Unlock = {
        DetectiveCF = CFrame.new(4849.29883, 5.65138149, 719.611877),
        IceDoorCF   = CFrame.new(1347.7124, 37.3751602, -1325.6488),
        IceBossWait = CFrame.new(1347.7124, 52.0, -1325.6488),
        BossName    = "Ice Admiral",
    },

    -- Sea 3 Unlock Quest Coordinates (Sea 2, Lv 1500+: Bartilo + Don Swan + Rip Indra)
    -- [VERIFY IN-GAME if Second Sea reworked]
    Sea3Unlock = {
        BartiloCF        = CFrame.new(-456.28952, 73.0200958, 299.895966),
        SwanPirateAreaCF = CFrame.new(970, 121, 1217),
        JeremyCF         = CFrame.new(2173, 449, 853),
        ColosseumCF      = CFrame.new(-1836, 45, 1360),
        TrevorCF         = CFrame.new(-379, 73, 290),
        SwanRoomPortal   = Vector3.new(2284.912109375, 15.152046203613281, 905.48291015625),
        SwanRoomExit     = Vector3.new(-288.46246337890625, 306.130615234375, 597.9988403320312),
        DonSwanCF        = CFrame.new(2288.802, 15.187, 863.034),
        KingRedHeadCF    = CFrame.new(-1926.322, 11.830, 1738.309),
        MrCaptainCF      = CFrame.new(-2075, 38, -508),
        RipIndraWaitCF   = CFrame.new(-1926.322, 30.0, 1738.309),
        ColosseumPlateOrder = { "Y", "Z", "X", "N", "M", "B", "C", "F" },
    },

    -- Sea 2 Portal Vectors (requestEntrance)
    Sea2Portals = {
        CursedShipIn   = Vector3.new(923, 126, 32852),
        CursedShipOut  = Vector3.new(-6509, 83, -133),
        CursedShipDoor = CFrame.new(-6509, 83, -133),
    },

    -- Sea 3 Portal Vectors (requestEntrance) [VERIFY IN-GAME if Third Sea portals changed]
    Sea3Portals = {
        CastleOnSea   = Vector3.new(-5075, 314, -3150),
        HydraIsland   = Vector3.new(5749, 611, -276),
        Mansion       = Vector3.new(-12463, 374, -7551),
        SubmergedFrom = CFrame.new(-16269, 25, 1372),     -- [VERIFY IN-GAME] Dermaga Tiki Outpost
        SubmergedTo   = Vector3.new(10880, -2060, 9200),  -- [VERIFY IN-GAME] Area Submerged Island
    },

    -- Active Blox Fruits Codes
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

local function TableContains(tbl, val)
    for _, v in ipairs(tbl) do
        if v == val then return true end
    end
    return false
end

-- Deteksi Sea otomatis via Multi-PlaceId + Fallback Map/Locations (tahan perubahan PlaceId di masa depan)
local function DetectCurrentSea()
    local pid = game.PlaceId
    if TableContains(Config.PlaceIds.Sea1, pid) then
        return 1
    elseif TableContains(Config.PlaceIds.Sea2, pid) then
        return 2
    elseif TableContains(Config.PlaceIds.Sea3, pid) then
        return 3
    end

    -- Fallback: deteksi lewat _WorldOrigin.Locations atau workspace.Map jika di Blox Fruits Universe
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

local CurrentSea = DetectCurrentSea()

local Running = true
local Alive = true
local MainLoopStarted = false
local InitErrorReason = nil
local IsUIOpen = not Config.StartMinimized
local IsRedeemingCodes = false

local QuestState = "IDLE"

local LockedStage = nil
local CurrentMob = nil
local BringAnchorPos = nil
local BringTargetName = nil

local QuestCurrentCount = 0
local QuestRequiredCount = 0
local LocalKillCount = 0
local UIWasConfirmedVisible = false
local CountedDeadMobs = {}

local QuestVerifyDeadline = 0
local QuestVerifyRetried = false
local QuestCompletionStartedAt = 0
local LastMobSeenAt = 0
local SpawnPatrolIndex = 1
local LastSpawnPatrolAt = 0

local NextHakiAt = 0
local NextStatAt = 0
local NextSimRadiusAt = 0
local LastAttackAt = 0
local LastFishmanRespawnAt = 0

local ActiveTween = nil
local StabilizerBV = nil
local NoclipConn = nil
local SimRadiusConn = nil
local DeathMonitorConn = nil
local BringMobConn = nil
local CharAddedConn = nil
local UISInputChangedConn = nil
local UISInputBeganConn = nil
local IdledConn = nil

-- Anti-desync & Stuck NPC Watchdog state
local NoBringMobs = {}       -- [Model] = expireTimestamp (dilepas dari BringMob agar server resync posisi aslinya)
local StuckMobBlacklist = {} -- [Model] = expireTimestamp (diskip sementara jika 0 damage / NPC bug server)
local EngagedMobs = {}       -- [Model] = true (mob yang benar-benar diserang avatar, anti salah hitung kill player lain)
local TargetTrack = {
    mob = nil,
    lastHp = 0,
    lastDamageAt = 0,
    resyncTried = false,
}

-- Cache tables & Character Noclip Cache (0 alokasi GetDescendants di 60 FPS)
local SpawnNodesCache = {}
local CachedCombatController = nil
local NextCombatControllerRetryAt = 0
local NextNetResolveAt = 0
local NextSea3ShortcutAt = 0
local CachedChar = nil
local CachedCharParts = {}
local CharDescAddConn = nil
local CharDescRemConn = nil

local Sea2ProgressCache = { fetchedAt = 0, prog = nil, okDress = false, dressFlag = nil }
local Sea3ProgressCache = {
    fetchedAt = 0,
    okZCheck = false, zCheck = nil,
    okZTable = false, zProg = nil,
    okBart = false, bartStatus = nil,
    okTrevor = false, trevorRes = nil,
}

local function InvalidateSeaProgressCache()
    Sea2ProgressCache.fetchedAt = 0
    Sea3ProgressCache.fetchedAt = 0
end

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
    Amber     = Color3.fromRGB(205, 132, 32),
    Cyan      = Color3.fromRGB(28, 138, 188),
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
    if typeof(gethui) == "function" then
        guiParent = gethui()
    end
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
Main.Size = UDim2.new(0, 286, 0, 386)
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

local function GetSeaHeaderTitle()
    if CurrentSea == 1 then
        return "TINE HUB  |  SEA 1 (1-700)"
    elseif CurrentSea == 2 then
        return "TINE HUB  |  SEA 2 (700-1500)"
    elseif CurrentSea == 3 then
        return "TINE HUB  |  SEA 3 (1500-2800)"
    end
    return "TINE HUB  |  DETECTING SEA..."
end

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -64, 1, 0)
Title.Position = UDim2.new(0, 26, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = GetSeaHeaderTitle()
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

local StatsLabel  = CreateInfoLabel("Auto Stats: Melee", 73, Theme.SubText)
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

-- ---------- Baris Fitur 1 (Weapon: Melee/Sword & Auto Stats: Melee/Sword/OFF) ----------

local WeaponBtn = Instance.new("TextButton")
WeaponBtn.Size = UDim2.new(0.5, -14, 0, 28)
WeaponBtn.Position = UDim2.new(0, 10, 0, 208)
WeaponBtn.BackgroundColor3 = (Config.WeaponType == "Sword") and Theme.Amber or Theme.Cyan
WeaponBtn.TextColor3 = Color3.new(1, 1, 1)
WeaponBtn.Font = Enum.Font.GothamBold
WeaponBtn.TextSize = 11
WeaponBtn.Text = "Weapon: " .. Config.WeaponType
WeaponBtn.Parent = Main
Instance.new("UICorner", WeaponBtn).CornerRadius = UDim.new(0, 7)

local StatsModeBtn = Instance.new("TextButton")
StatsModeBtn.Size = UDim2.new(0.5, -14, 0, 28)
StatsModeBtn.Position = UDim2.new(0.5, 4, 0, 208)
StatsModeBtn.BackgroundColor3 = (Config.AutoStatsMode == "OFF") and Theme.MutedBtn
    or ((Config.AutoStatsMode == "Sword") and Theme.Amber or Theme.Cyan)
StatsModeBtn.TextColor3 = Color3.new(1, 1, 1)
StatsModeBtn.Font = Enum.Font.GothamBold
StatsModeBtn.TextSize = 11
StatsModeBtn.Text = "Stats: " .. Config.AutoStatsMode
StatsModeBtn.Parent = Main
Instance.new("UICorner", StatsModeBtn).CornerRadius = UDim.new(0, 7)

-- ---------- Baris Fitur 2 (Fast Attack & Bring Mob) ----------

local FastAtkBtn = Instance.new("TextButton")
FastAtkBtn.Size = UDim2.new(0.5, -14, 0, 28)
FastAtkBtn.Position = UDim2.new(0, 10, 0, 244)
FastAtkBtn.BackgroundColor3 = Config.FastAttack and Theme.Green or Theme.MutedBtn
FastAtkBtn.TextColor3 = Color3.new(1, 1, 1)
FastAtkBtn.Font = Enum.Font.GothamBold
FastAtkBtn.TextSize = 11
FastAtkBtn.Text = Config.FastAttack and "Fast Attack: ON" or "Fast Attack: OFF"
FastAtkBtn.Parent = Main
Instance.new("UICorner", FastAtkBtn).CornerRadius = UDim.new(0, 7)

local BringMobBtn = Instance.new("TextButton")
BringMobBtn.Size = UDim2.new(0.5, -14, 0, 28)
BringMobBtn.Position = UDim2.new(0.5, 4, 0, 244)
BringMobBtn.BackgroundColor3 = Config.BringMob and Theme.Green or Theme.MutedBtn
BringMobBtn.TextColor3 = Color3.new(1, 1, 1)
BringMobBtn.Font = Enum.Font.GothamBold
BringMobBtn.TextSize = 11
BringMobBtn.Text = Config.BringMob and "Bring Mob: ON" or "Bring Mob: OFF"
BringMobBtn.Parent = Main
Instance.new("UICorner", BringMobBtn).CornerRadius = UDim.new(0, 7)

-- ---------- Baris Fitur 3 (Auto Next Sea & Redeem All Codes) ----------

local function GetNextSeaBtnText()
    local stateStr = Config.AutoNextSea and "ON" or "OFF"
    if CurrentSea == 1 then
        return "Auto Sea 2: " .. stateStr
    elseif CurrentSea == 2 then
        return "Auto Sea 3: " .. stateStr
    end
    return "Auto Sea 2/3: " .. stateStr
end

local AutoNextSeaBtn = Instance.new("TextButton")
AutoNextSeaBtn.Size = UDim2.new(0.5, -14, 0, 28)
AutoNextSeaBtn.Position = UDim2.new(0, 10, 0, 280)
AutoNextSeaBtn.BackgroundColor3 = Config.AutoNextSea and Theme.Green or Theme.MutedBtn
AutoNextSeaBtn.TextColor3 = Color3.new(1, 1, 1)
AutoNextSeaBtn.Font = Enum.Font.GothamBold
AutoNextSeaBtn.TextSize = 11
AutoNextSeaBtn.Text = GetNextSeaBtnText()
AutoNextSeaBtn.Parent = Main
Instance.new("UICorner", AutoNextSeaBtn).CornerRadius = UDim.new(0, 7)

local RedeemBtn = Instance.new("TextButton")
RedeemBtn.Size = UDim2.new(0.5, -14, 0, 28)
RedeemBtn.Position = UDim2.new(0.5, 4, 0, 280)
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
Toggle.Position = UDim2.new(0, 10, 0, 316)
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
FooterLabel.Position = UDim2.new(0, 10, 0, 358)
FooterLabel.BackgroundTransparency = 1
FooterLabel.TextColor3 = Theme.SubText
FooterLabel.TextXAlignment = Enum.TextXAlignment.Center
FooterLabel.Font = Enum.Font.GothamMedium
FooterLabel.TextSize = 10
FooterLabel.TextTruncate = Enum.TextTruncate.AtEnd
FooterLabel.Text = string.format("SEA %d | %s | FSM: IDLE", CurrentSea, Config.WeaponType)
FooterLabel.Parent = Main

-- ---------- UI Helpers ----------

local uiAnimTween = nil

local function UpdateStatusDots()
    local dotColor = (Running and Alive) and Theme.Green or Theme.Red
    FloatDot.BackgroundColor3 = dotColor
    StatusDot.BackgroundColor3 = dotColor
end

local function SyncToggleVisuals()
    UpdateStatusDots()
    Toggle.Text = (Running and Alive) and "STOP AUTO FARM" or "START AUTO FARM"
    Toggle.BackgroundColor3 = (Running and Alive) and Theme.Green or Theme.Red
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
    FooterLabel.Text = string.format("SEA %d | %s | FSM: %s", CurrentSea, Config.WeaponType, QuestState)
end

local function SetProgressText(text)
    ProgressLabel.Text = "Quest: " .. text
    FooterLabel.Text = string.format("SEA %d | %s | FSM: %s", CurrentSea, Config.WeaponType, QuestState)
    UpdateProgressBar(QuestCurrentCount, QuestRequiredCount)
end

SyncToggleVisuals()

-- ================= CHARACTER, STABILIZER & MOVEMENT =================

local function GetCharacter()
    local char = LP.Character
    if not char then return nil, nil, nil end

    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")

    if hum and root and hum.Health > 0 then
        return char, hum, root
    end
    return nil, nil, nil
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
    if not root or not root.Parent then return end
    local char = root.Parent
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum and hum.Sit then
        pcall(function() hum.Sit = false end)
    end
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

-- Audit Fix (V9): Pulihkan kolisi & state Humanoid saat Stop / Cleanup agar avatar tidak jatuh menembus lantai
local function RestoreCharacterPhysics()
    local char = LP.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        pcall(function()
            hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
            hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
        end)
    end
    local coreParts = { "HumanoidRootPart", "Torso", "UpperTorso", "LowerTorso", "Head" }
    for _, name in ipairs(coreParts) do
        local p = char:FindFirstChild(name)
        if p and p:IsA("BasePart") then
            pcall(function() p.CanCollide = true end)
        end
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

local function StopFarmWithMessage(msg)
    Running = false
    CancelMove()
    DisableStabilizer()
    RestoreCharacterPhysics()
    BringAnchorPos = nil
    BringTargetName = nil
    CurrentMob = nil
    SyncToggleVisuals()
    SetStatus(msg)
end

local function RequestStreamNear(pos)
    if not pos then return end
    task.spawn(function()
        pcall(function()
            if typeof(LP.RequestStreamAroundAsync) == "function" then
                LP:RequestStreamAroundAsync(pos)
            end
        end)
    end)
end

-- Helper tween satu segmen dengan deteksi stall/rubberband (anti nyangkut awan di Skylands)
local function RunTweenSegment(cleanCF, speed, cancelCheck)
    local _, _, root = GetCharacter()
    if not root then return false, false end

    EnableStabilizer(root)
    local distance = (root.Position - cleanCF.Position).Magnitude
    if distance <= 10 then
        CancelMove()
        root.CFrame = cleanCF
        return true, false
    end

    CancelMove()
    local duration = distance / math.max(speed, 1)
    local okTween, tween = pcall(function()
        return TweenService:Create(
            root,
            TweenInfo.new(duration, Enum.EasingStyle.Linear),
            {CFrame = cleanCF}
        )
    end)
    if not okTween or not tween then
        return false, false
    end

    ActiveTween = tween
    tween:Play()

    local lastCheckAt = os.clock()
    local lastCheckDist = distance
    local stalled = false

    while tween.PlaybackState == Enum.PlaybackState.Playing do
        if not Alive or not Running then
            CancelMove()
            return false, false
        end

        local _, _, currentRoot = GetCharacter()
        if currentRoot ~= root then
            CancelMove()
            return false, false
        end

        EnableStabilizer(root)

        local curDist = (root.Position - cleanCF.Position).Magnitude
        if curDist <= 10 then
            CancelMove()
            root.CFrame = cleanCF
            return true, false
        end

        if cancelCheck and cancelCheck() then
            CancelMove()
            return false, false
        end

        -- Deteksi stall / rubberband anti-cheat atau tersangkut tepi awan
        local now = os.clock()
        local isPaused = false
        pcall(function() isPaused = LP.GameplayPaused end)
        if isPaused then
            lastCheckAt = now
            lastCheckDist = curDist
        elseif (now - lastCheckAt) >= Config.MoveStallInterval then
            local progress = lastCheckDist - curDist
            if progress < 14 and curDist > 18 then
                stalled = true
                CancelMove()
                break
            end
            lastCheckAt = now
            lastCheckDist = curDist
        end

        task.wait(0.03)
    end

    if ActiveTween == tween then
        ActiveTween = nil
    end

    if stalled then
        return false, true
    end

    local _, _, finalRoot = GetCharacter()
    local completed = (finalRoot == root) and (
        (tween.PlaybackState == Enum.PlaybackState.Completed)
        or ((root.Position - cleanCF.Position).Magnitude <= 15)
    )
    return completed, false
end

local function MoveTo(targetCF, cancelCheck)
    local _, _, root = GetCharacter()
    if not root then return false end

    local cleanCF = SafeUprightCF(targetCF.Position)
    if not IsValidCFrame(cleanCF) then
        return false
    end

    if (root.Position - cleanCF.Position).Magnitude > 250 then
        RequestStreamNear(cleanCF.Position)
    end

    -- Jika perjalanan jauh menuju pulau tinggi (misal ke Skylands Y=845 dari permukaan laut),
    -- naik dulu ke atas ketinggian awan jika sempat rubberband atau terhalang sisi pulau awan
    local speed = Config.TweenSpeed
    for attempt = 1, 3 do
        local _, _, r = GetCharacter()
        if not r or not Alive or not Running then return false end

        local dy = cleanCF.Position.Y - r.Position.Y
        local horizDist = Vector3.new(cleanCF.Position.X - r.Position.X, 0, cleanCF.Position.Z - r.Position.Z).Magnitude

        if attempt == 1 and dy > 220 and horizDist > 300 then
            -- Pendekatan aman 2 tahap untuk pulau langit (Skylands): naik dulu di atas elevasi awan, baru meluncur lurus
            local climbCF = SafeUprightCF(Vector3.new(r.Position.X, cleanCF.Position.Y + 35, r.Position.Z))
            local okClimb, climbStall = RunTweenSegment(climbCF, speed, cancelCheck)
            if not okClimb then
                if cancelCheck and cancelCheck() then return false end
                if not climbStall then return false end
                speed = math.max(220, speed * 0.82)
                task.wait(0.12)
            end
        end

        local okMove, stalled = RunTweenSegment(cleanCF, speed, cancelCheck)
        if okMove then
            return true
        end
        if cancelCheck and cancelCheck() then
            return false
        end
        if not stalled then
            return false
        end

        -- Recovery pasca rubberband/nyangkut awan: turunkan kecepatan & naik sedikit menghindari tepi awan
        speed = math.max(210, speed * 0.82)
        local _, _, rRec = GetCharacter()
        if rRec then
            local clearY = math.max(rRec.Position.Y, cleanCF.Position.Y) + 35
            local liftCF = SafeUprightCF(Vector3.new(rRec.Position.X, clearY, rRec.Position.Z))
            RunTweenSegment(liftCF, speed, cancelCheck)
        end
        task.wait(0.12)
    end

    local _, _, endRoot = GetCharacter()
    return endRoot ~= nil and (endRoot.Position - cleanCF.Position).Magnitude <= 20
end

-- ================= QUEST DATABASES (SEA 1: 1-700 | SEA 2: 700-1500 | SEA 3: 1500-2800) =================
-- Stage Format:
-- {MinLv, MaxLv, MobName, QuestName, QuestLv, QuestNPCCF, FallbackMobCF, EntranceFrom, EntranceTo, ExpectedCount, QuestNPCName}

local FISHMAN_FROM = Config.Sea1Portals.WhirlpoolHoverCF
local FISHMAN_TO   = Config.Sea1Portals.FishmanEntranceVec

local SKY_FROM     = Config.Sea1Portals.SkyFromCF
local SKY_TO       = Config.Sea1Portals.SkyUpperInVec

local SKY2_FROM    = Config.Sea1Portals.SkyFromCF
local SKY2_TO      = Config.Sea1Portals.SkyUpperInVec

local Sea1Stages = {
    {1, 9, "Bandit", "BanditQuest1", 1,
        CFrame.new(1059, 16, 1550),
        CFrame.new(1046, 27, 1561), nil, nil, 5, "Bandit Quest Giver"},

    {10, 14, "Monkey", "JungleQuest", 1,
        CFrame.new(-1598, 36, 153),
        CFrame.new(-1448, 68, 11), nil, nil, 6, "Adventurer"},

    {15, 29, "Gorilla", "JungleQuest", 2,
        CFrame.new(-1598, 36, 153),
        CFrame.new(-1130, 40, -525), nil, nil, 8, "Adventurer"},

    {30, 39, "Pirate", "BuggyQuest1", 1,
        CFrame.new(-1140, 5, 3827),
        CFrame.new(-1104, 14, 3896), nil, nil, 8, "Pirate Adventurer"},

    {40, 59, "Brute", "BuggyQuest1", 2,
        CFrame.new(-1140, 5, 3827),
        CFrame.new(-1140, 15, 4323), nil, nil, 8, "Pirate Adventurer"},

    {60, 74, "Desert Bandit", "DesertQuest", 1,
        CFrame.new(897, 6, 4390),
        CFrame.new(985, 16, 4418), nil, nil, 8, "Desert Adventurer"},

    {75, 89, "Desert Officer", "DesertQuest", 2,
        CFrame.new(897, 6, 4390),
        CFrame.new(1547, 14, 4382), nil, nil, 6, "Desert Adventurer"},

    {90, 99, "Snow Bandit", "SnowQuest", 1,
        CFrame.new(1387, 87, -1298),
        CFrame.new(1356, 106, -1328), nil, nil, 7, "Villager"},

    {100, 119, "Snowman", "SnowQuest", 2,
        CFrame.new(1387, 87, -1298),
        CFrame.new(1219, 138, -1488), nil, nil, 8, "Villager"},

    {120, 149, "Chief Petty Officer", "MarineQuest2", 1,
        CFrame.new(-5035, 29, 4324),
        CFrame.new(-4931, 66, 4122), nil, nil, 8, "Marine"},

    {150, 174, "Sky Bandit", "SkyQuest", 1,
        CFrame.new(-4842, 718, -2623),
        CFrame.new(-4956, 365, -2908), nil, nil, 7, "Sky Adventurer"},

    {175, 189, "Dark Master", "SkyQuest", 2,
        CFrame.new(-4842, 718, -2623),
        CFrame.new(-5148, 439, -2333), nil, nil, 8, "Sky Adventurer"},

    {190, 209, "Prisoner", "PrisonerQuest", 1,
        CFrame.new(5310, 0, 475),
        CFrame.new(5099, 0, 474), nil, nil, 8, "Jail Keeper"},

    {210, 249, "Dangerous Prisoner", "PrisonerQuest", 2,
        CFrame.new(5310, 0, 475),
        CFrame.new(5655, 16, 866), nil, nil, 8, "Jail Keeper"},

    {250, 274, "Toga Warrior", "ColosseumQuest", 1,
        CFrame.new(-1580, 6, -2986),
        CFrame.new(-1820, 52, -2741), nil, nil, 7, "Colosseum Quest Giver"},

    {275, 299, "Gladiator", "ColosseumQuest", 2,
        CFrame.new(-1580, 6, -2986),
        CFrame.new(-1293, 56, -3339), nil, nil, 8, "Colosseum Quest Giver"},

    {300, 324, "Military Soldier", "MagmaQuest", 1,
        CFrame.new(-5313, 11, 8515),
        CFrame.new(-5411, 11, 8454), nil, nil, 7, "The Mayor"},

    {325, 374, "Military Spy", "MagmaQuest", 2,
        CFrame.new(-5313, 11, 8515),
        CFrame.new(-5803, 86, 8829), nil, nil, 8, "The Mayor"},

    {375, 399, "Fishman Warrior", "FishmanQuest", 1,
        CFrame.new(61123, 19, 1568),
        CFrame.new(60844, 98, 1298),
        FISHMAN_FROM, FISHMAN_TO, 8, "King Neptune"},

    {400, 449, "Fishman Commando", "FishmanQuest", 2,
        CFrame.new(61123, 19, 1568),
        CFrame.new(61738, 64, 1434),
        FISHMAN_FROM, FISHMAN_TO, 7, "King Neptune"},

    {450, 474, "God's Guard", "SkyExp1Quest", 1,
        CFrame.new(-4722, 845, -1950),
        CFrame.new(-4628, 867, -1931), nil, nil, 7, "Mole"},

    {475, 524, "Shanda", "SkyExp1Quest", 2,
        CFrame.new(-7859, 5544, -381),
        CFrame.new(-7678, 5566, -497),
        SKY_FROM, SKY_TO, 9, "Mole"},

    {525, 549, "Royal Squad", "SkyExp2Quest", 1,
        CFrame.new(-7907, 5635, -1412),
        CFrame.new(-7624, 5658, -1467),
        SKY2_FROM, SKY2_TO, 8, "Sky Quest Giver 2"},

    {550, 624, "Royal Soldier", "SkyExp2Quest", 2,
        CFrame.new(-7907, 5635, -1412),
        CFrame.new(-7837, 5638, -1795),
        SKY2_FROM, SKY2_TO, 8, "Sky Quest Giver 2"},

    {625, 649, "Galley Pirate", "FountainQuest", 1,
        CFrame.new(5258, 39, 4050),
        CFrame.new(5557, 152, 3999), nil, nil, 8, "Freebooter"},

    {650, 699, "Galley Captain", "FountainQuest", 2,
        CFrame.new(5258, 39, 4050),
        CFrame.new(5678, 93, 4967), nil, nil, 9, "Freebooter"}
}

local CURSED_FROM = Config.Sea2Portals.CursedShipDoor
local CURSED_TO   = Config.Sea2Portals.CursedShipIn

local Sea2Stages = {
    {700, 724, "Raider", "Area1Quest", 1,
        CFrame.new(-427, 73, 1835),
        CFrame.new(-737, 39, 2392), nil, nil, 8, "Area 1 Quest Giver"},

    {725, 774, "Mercenary", "Area1Quest", 2,
        CFrame.new(-427, 73, 1835),
        CFrame.new(-973, 73, 1419), nil, nil, 8, "Area 1 Quest Giver"},

    {775, 799, "Swan Pirate", "Area2Quest", 1,
        CFrame.new(635, 73, 919),
        CFrame.new(970, 121, 1217), nil, nil, 8, "Area 2 Quest Giver"},

    {800, 874, "Factory Staff", "Area2Quest", 2,
        CFrame.new(635, 73, 919),
        CFrame.new(295, 73, -55), nil, nil, 8, "Area 2 Quest Giver"},

    {875, 899, "Marine Lieutenant", "MarineQuest3", 1,
        CFrame.new(-2440, 72, -3216),
        CFrame.new(-2806, 73, -3038), nil, nil, 8, "Marine Quest Giver"},

    {900, 949, "Marine Captain", "MarineQuest3", 2,
        CFrame.new(-2440, 72, -3216),
        CFrame.new(-1869, 73, -3320), nil, nil, 9, "Marine Quest Giver"},

    {950, 974, "Zombie", "ZombieQuest", 1,
        CFrame.new(-5497, 48, -795),
        CFrame.new(-5634, 126, -697), nil, nil, 8, "Graveyard Quest Giver"},

    {975, 999, "Vampire", "ZombieQuest", 2,
        CFrame.new(-5497, 48, -795),
        CFrame.new(-6027, 50, -1130), nil, nil, 8, "Graveyard Quest Giver"},

    {1000, 1049, "Snow Trooper", "SnowMountainQuest", 1,
        CFrame.new(607, 401, -5371),
        CFrame.new(523, 440, -5484), nil, nil, 8, "Snow Quest Giver"},

    {1050, 1099, "Winter Warrior", "SnowMountainQuest", 2,
        CFrame.new(607, 401, -5371),
        CFrame.new(1224, 460, -5332), nil, nil, 9, "Snow Quest Giver"},

    {1100, 1124, "Lab Subordinate", "IceSideQuest", 1,
        CFrame.new(-6060, 16, -4905),
        CFrame.new(-5769, 37, -4468), nil, nil, 8, "Ice Quest Giver"},

    {1125, 1174, "Horned Warrior", "IceSideQuest", 2,
        CFrame.new(-6060, 16, -4905),
        CFrame.new(-6400, 24, -5818), nil, nil, 9, "Ice Quest Giver"},

    {1175, 1199, "Magma Ninja", "FireSideQuest", 1,
        CFrame.new(-5429, 16, -5297),
        CFrame.new(-5496, 58, -5929), nil, nil, 8, "Fire Quest Giver"},

    {1200, 1249, "Lava Pirate", "FireSideQuest", 2,
        CFrame.new(-5429, 16, -5297),
        CFrame.new(-5169, 34, -4669), nil, nil, 8, "Fire Quest Giver"},

    {1250, 1274, "Ship Deckhand", "ShipQuest1", 1,
        CFrame.new(1037, 125, 32911),
        CFrame.new(1185, 125, 32979),
        CURSED_FROM, CURSED_TO, 8, "Rear Crew Quest Giver"},

    {1275, 1299, "Ship Engineer", "ShipQuest1", 2,
        CFrame.new(1037, 125, 32911),
        CFrame.new(916, 44, 32970),
        CURSED_FROM, CURSED_TO, 8, "Rear Crew Quest Giver"},

    {1300, 1324, "Ship Steward", "ShipQuest2", 1,
        CFrame.new(968, 125, 33244),
        CFrame.new(918, 129, 33436),
        CURSED_FROM, CURSED_TO, 8, "Front Crew Quest Giver"},

    {1325, 1349, "Ship Officer", "ShipQuest2", 2,
        CFrame.new(968, 125, 33244),
        CFrame.new(786, 181, 33308),
        CURSED_FROM, CURSED_TO, 8, "Front Crew Quest Giver"},

    {1350, 1374, "Arctic Warrior", "FrostQuest", 1,
        CFrame.new(5668, 28, -6483),
        CFrame.new(5995, 57, -6183), nil, nil, 8, "Frost Quest Giver"},

    {1375, 1424, "Snow Lurker", "FrostQuest", 2,
        CFrame.new(5668, 28, -6483),
        CFrame.new(5518, 60, -6828), nil, nil, 8, "Frost Quest Giver"},

    {1425, 1449, "Sea Soldier", "ForgottenQuest", 1,
        CFrame.new(-3054, 236, -10145),
        CFrame.new(-3028, 64, -9775), nil, nil, 8, "Forgotten Quest Giver"},

    {1450, 1499, "Water Fighter", "ForgottenQuest", 2,
        CFrame.new(-3054, 236, -10145),
        CFrame.new(-3262, 298, -10552), nil, nil, 8, "Forgotten Quest Giver"}
}

local SUB_FROM = Config.Sea3Portals.SubmergedFrom
local SUB_TO   = Config.Sea3Portals.SubmergedTo

local Sea3Stages = {
    {1500, 1524, "Pirate Millionaire", "PiratePortQuest", 1,
        CFrame.new(-290, 44, 5580),
        CFrame.new(-435, 73, 5556), nil, nil, 8, "Pirate Port Quest Giver"},

    {1525, 1574, "Pistol Billionaire", "PiratePortQuest", 2,
        CFrame.new(-290, 44, 5580),
        CFrame.new(-187, 86, 6013), nil, nil, 8, "Pirate Port Quest Giver"},

    {1575, 1599, "Dragon Crew Warrior", "DragonCrewQuest", 1,
        CFrame.new(5833, 52, -1105),
        CFrame.new(6141, 51, -1340), nil, nil, 8, "Dragon Crew Quest Giver"},

    {1600, 1624, "Dragon Crew Archer", "DragonCrewQuest", 2,
        CFrame.new(5833, 52, -1105),
        CFrame.new(6616, 441, 446), nil, nil, 8, "Dragon Crew Quest Giver"},

    {1625, 1649, "Hydra Enforcer", "VenomCrewQuest", 1,
        CFrame.new(5206, 1004, 748),
        CFrame.new(4547, 1003, 334), nil, nil, 8, "Hydra Town Quest Giver"},

    {1650, 1699, "Venomous Assailant", "VenomCrewQuest", 2,
        CFrame.new(5206, 1004, 748),
        CFrame.new(4674, 1003, 846), nil, nil, 8, "Hydra Town Quest Giver"},

    {1700, 1724, "Marine Commodore", "MarineTreeQuest", 1,
        CFrame.new(2180, 29, -6737),
        CFrame.new(2490, 190, -7160), nil, nil, 8, "Marine Tree Quest Giver"},

    {1725, 1774, "Marine Rear Admiral", "MarineTreeQuest", 2,
        CFrame.new(2180, 29, -6737),
        CFrame.new(3761, 124, -6823), nil, nil, 8, "Marine Tree Quest Giver"},

    {1775, 1799, "Fishman Raider", "DeepForestIsland3", 1,
        CFrame.new(-10582, 332, -8758),
        CFrame.new(-10553, 521, -8176), nil, nil, 8, "Deep Forest Area 3 Quest Giver"},

    {1800, 1824, "Fishman Captain", "DeepForestIsland3", 2,
        CFrame.new(-10582, 332, -8758),
        CFrame.new(-10789, 427, -9131), nil, nil, 8, "Deep Forest Area 3 Quest Giver"},

    {1825, 1849, "Forest Pirate", "DeepForestIsland", 1,
        CFrame.new(-13233, 332, -7626),
        CFrame.new(-13489, 400, -7770), nil, nil, 8, "Deep Forest Quest Giver"},

    {1850, 1899, "Mythological Pirate", "DeepForestIsland", 2,
        CFrame.new(-13233, 332, -7626),
        CFrame.new(-13508, 582, -6985), nil, nil, 8, "Deep Forest Quest Giver"},

    {1900, 1924, "Jungle Pirate", "DeepForestIsland2", 1,
        CFrame.new(-12682, 391, -9902),
        CFrame.new(-12267, 459, -10277), nil, nil, 8, "Deep Forest Area 2 Quest Giver"},

    {1925, 1974, "Musketeer Pirate", "DeepForestIsland2", 2,
        CFrame.new(-12682, 391, -9902),
        CFrame.new(-13291, 520, -9904), nil, nil, 8, "Deep Forest Area 2 Quest Giver"},

    {1975, 1999, "Reborn Skeleton", "HauntedQuest1", 1,
        CFrame.new(-9481, 142, 5566),
        CFrame.new(-8761, 183, 6168), nil, nil, 8, "Haunted Castle Quest Giver 1"},

    {2000, 2024, "Living Zombie", "HauntedQuest1", 2,
        CFrame.new(-9481, 142, 5566),
        CFrame.new(-10103, 238, 6179), nil, nil, 8, "Haunted Castle Quest Giver 1"},

    {2025, 2049, "Demonic Soul", "HauntedQuest2", 1,
        CFrame.new(-9517, 178, 6078),
        CFrame.new(-9712, 204, 6193), nil, nil, 8, "Haunted Castle Quest Giver 2"},

    {2050, 2074, "Posessed Mummy", "HauntedQuest2", 2,
        CFrame.new(-9517, 178, 6078),
        CFrame.new(-9545, 70, 6339), nil, nil, 8, "Haunted Castle Quest Giver 2"},

    {2075, 2099, "Peanut Scout", "NutsIslandQuest", 1,
        CFrame.new(-2106, 38, -10196),
        CFrame.new(-2150, 122, -10358), nil, nil, 8, "Peanut Quest Giver"},

    {2100, 2124, "Peanut President", "NutsIslandQuest", 2,
        CFrame.new(-2106, 38, -10196),
        CFrame.new(-2150, 122, -10358), nil, nil, 8, "Peanut Quest Giver"},

    {2125, 2149, "Ice Cream Chef", "IceCreamIslandQuest", 1,
        CFrame.new(-820, 66, -10966),
        CFrame.new(-789, 209, -11009), nil, nil, 8, "Ice Cream Quest Giver"},

    {2150, 2199, "Ice Cream Commander", "IceCreamIslandQuest", 2,
        CFrame.new(-820, 66, -10966),
        CFrame.new(-789, 209, -11009), nil, nil, 8, "Ice Cream Quest Giver"},

    {2200, 2224, "Cookie Crafter", "CakeQuest1", 1,
        CFrame.new(-2022, 38, -12028),
        CFrame.new(-2321, 36, -12216), nil, nil, 8, "Cake Quest Giver 1"},

    {2225, 2249, "Cake Guard", "CakeQuest1", 2,
        CFrame.new(-2022, 38, -12028),
        CFrame.new(-1418, 36, -12255), nil, nil, 8, "Cake Quest Giver 1"},

    {2250, 2274, "Baking Staff", "CakeQuest2", 1,
        CFrame.new(-1928, 38, -12842),
        CFrame.new(-1980, 36, -12983), nil, nil, 8, "Cake Quest Giver 2"},

    {2275, 2299, "Head Baker", "CakeQuest2", 2,
        CFrame.new(-1928, 38, -12842),
        CFrame.new(-2251, 52, -13033), nil, nil, 8, "Cake Quest Giver 2"},

    {2300, 2324, "Cocoa Warrior", "ChocQuest1", 1,
        CFrame.new(233, 25, -12201),
        CFrame.new(167, 26, -12238), nil, nil, 8, "Chocolate Quest Giver 1"},

    {2325, 2349, "Chocolate Bar Battler", "ChocQuest1", 2,
        CFrame.new(233, 25, -12201),
        CFrame.new(701, 25, -12708), nil, nil, 8, "Chocolate Quest Giver 1"},

    {2350, 2374, "Sweet Thief", "ChocQuest2", 1,
        CFrame.new(150, 25, -12775),
        CFrame.new(-140, 25, -12652), nil, nil, 8, "Chocolate Quest Giver 2"},

    {2375, 2399, "Candy Rebel", "ChocQuest2", 2,
        CFrame.new(150, 25, -12775),
        CFrame.new(47, 25, -13029), nil, nil, 8, "Chocolate Quest Giver 2"},

    {2400, 2424, "Candy Pirate", "CandyQuest1", 1,
        CFrame.new(-1151, 16, -14445),
        CFrame.new(-1437, 17, -14385), nil, nil, 8, "Candy Cane Quest Giver"},

    {2425, 2449, "Snow Demon", "CandyQuest1", 2,
        CFrame.new(-1151, 16, -14445),
        CFrame.new(-916, 17, -14638), nil, nil, 8, "Candy Cane Quest Giver"},

    {2450, 2474, "Isle Outlaw", "TikiQuest1", 1,
        CFrame.new(-16548, 56, -173),
        CFrame.new(-16479, 226, -300), nil, nil, 8, "Tiki Quest Giver 1"},

    {2475, 2499, "Island Boy", "TikiQuest1", 2,
        CFrame.new(-16548, 56, -173),
        CFrame.new(-16303, 188, -269), nil, nil, 8, "Tiki Quest Giver 1"},

    {2500, 2524, "Sun-kissed Warrior", "TikiQuest2", 1,
        CFrame.new(-16541, 55, 1051),
        CFrame.new(-16347, 64, 984), nil, nil, 8, "Tiki Quest Giver 2"},

    {2525, 2549, "Isle Champion", "TikiQuest2", 2,
        CFrame.new(-16541, 55, 1051),
        CFrame.new(-16634, 85, 1106), nil, nil, 8, "Tiki Quest Giver 2"},

    {2550, 2574, "Serpent Hunter", "TikiQuest3", 1,
        CFrame.new(-16665, 105, 1580),
        CFrame.new(-16550, 105, 1500), nil, nil, 8, "Tiki Quest Giver 3"},

    {2575, 2599, "Skull Slayer", "TikiQuest3", 2,
        CFrame.new(-16665, 105, 1580),
        CFrame.new(-16800, 105, 1650), nil, nil, 8, "Tiki Quest Giver 3"},

    {2600, 2624, "Reef Bandit", "SubmergedQuest1", 1,
        CFrame.new(10880, -2060, 9200),
        CFrame.new(11106, -2058, 9154),
        SUB_FROM, SUB_TO, 8, "Submerged Quest Giver 1"},

    {2625, 2649, "Coral Pirate", "SubmergedQuest1", 2,
        CFrame.new(10880, -2060, 9200),
        CFrame.new(10655, -2018, 9254),
        SUB_FROM, SUB_TO, 8, "Submerged Quest Giver 1"},

    {2650, 2674, "Sea Chanter", "SubmergedQuest2", 1,
        CFrame.new(10890, -2090, 9650),
        CFrame.new(10820, -2080, 9720),
        SUB_FROM, SUB_TO, 8, "Submerged Quest Giver 2"},

    {2675, 2699, "Ocean Prophet", "SubmergedQuest2", 2,
        CFrame.new(10890, -2090, 9650),
        CFrame.new(11020, -2080, 9760),
        SUB_FROM, SUB_TO, 8, "Submerged Quest Giver 2"},

    {2700, 2724, "High Disciple", "SubmergedQuest3", 1,
        CFrame.new(10920, -2120, 10050),
        CFrame.new(10860, -2110, 10120),
        SUB_FROM, SUB_TO, 8, "Submerged Quest Giver 3"},

    {2725, 2800, "Grand Devotee", "SubmergedQuest3", 2,
        CFrame.new(10920, -2120, 10050),
        CFrame.new(11050, -2110, 10180),
        SUB_FROM, SUB_TO, 8, "Submerged Quest Giver 3"}
}

local function GetActiveStages()
    if CurrentSea == 2 then
        return Sea2Stages
    elseif CurrentSea == 3 then
        return Sea3Stages
    end
    return Sea1Stages
end

local function GetCurrentSeaCap()
    if CurrentSea == 1 then
        return Config.MaxLevel.Sea1
    elseif CurrentSea == 2 then
        return Config.MaxLevel.Sea2
    elseif CurrentSea == 3 then
        return Config.MaxLevel.Sea3
    end
    return 700
end

local function GetStageForLevel(level)
    local stages = GetActiveStages()
    for _, stage in ipairs(stages) do
        if level >= stage[1] and level <= stage[2] then
            return stage
        end
    end
    if #stages == 0 then return nil end
    if level < stages[1][1] then
        return stages[1]
    elseif level > stages[#stages][2] then
        return stages[#stages]
    end
    return nil
end

local function GetNPCPosition(npc)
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

-- Audit Fix (V10): Scan SEMUA NPC di workspace.NPCs & ReplicatedStorage.NPCs dengan filter elevasi (Y-band) & jarak!
-- Mencegah bug fatal Lv 450 Skylands di mana ada DUA NPC bernama "Mole" (Y=845 vs Y=5544).
local function ResolveQuestNPCCF(stage)
    local refPos = stage[6].Position
    local npcName = stage[11]
    local targetLow = npcName and string.lower(npcName) or nil

    local containers = {}
    local wsNPCs = workspace:FindFirstChild("NPCs")
    if wsNPCs then table.insert(containers, wsNPCs) end
    local rsNPCs = RS:FindFirstChild("NPCs")
    if rsNPCs then table.insert(containers, rsNPCs) end

    local bestExactPos = nil
    local bestExactDist = math.huge
    local bestFuzzyPos = nil
    local bestFuzzyDist = math.huge

    for _, container in ipairs(containers) do
        for _, npc in ipairs(container:GetChildren()) do
            local pos = GetNPCPosition(npc)
            if pos then
                -- Filter ketat beda lantai / pulau langit (Y=845 tidak akan pernah tertukar dengan Y=5544)
                local dy = math.abs(pos.Y - refPos.Y)
                local dist = (pos - refPos).Magnitude
                if dy <= 1000 and dist <= 1800 then
                    local nLow = string.lower(npc.Name)
                    if targetLow and nLow == targetLow then
                        if dist < bestExactDist then
                            bestExactDist = dist
                            bestExactPos = pos
                        end
                    elseif targetLow and (string.find(nLow, targetLow, 1, true) or string.find(nLow, "quest", 1, true)) then
                        if dist <= 550 and dist < bestFuzzyDist then
                            bestFuzzyDist = dist
                            bestFuzzyPos = pos
                        end
                    end
                end
            end
        end
    end

    if bestExactPos then
        return SafeUprightCF(bestExactPos), true
    end
    if bestFuzzyPos then
        return SafeUprightCF(bestFuzzyPos), true
    end
    return SafeUprightCF(refPos), false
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
            if Alive then
                RedeemBtn.Text = "Remote Missing"
                SetStatus("Redeem remote not found!")
                task.wait(1.5)
                if Alive then RedeemBtn.Text = "Redeem All Codes" end
            end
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

        if Alive then
            RedeemBtn.Text = string.format("Done! (%d OK)", successCount)
            SetStatus(string.format("Redeem selesai (%d/%d kode baru aktif)", successCount, total))
            task.wait(2.5)
            if Alive then
                RedeemBtn.Text = "Redeem All Codes"
            end
        end
        IsRedeemingCodes = false
    end)
end

-- ================= AUTO STATS (MELEE / SWORD / OFF) =================

local function ProcessAutoStats()
    if not CommF then return end
    if Config.AutoStatsMode == "OFF" then
        StatsLabel.Text = "Auto Stats: OFF"
        return
    end

    if os.clock() < NextStatAt then return end
    NextStatAt = os.clock() + Config.StatInterval

    local statTarget = Config.AutoStatsMode -- "Melee" atau "Sword"
    local data = LP:FindFirstChild("Data")
    if not data then return end

    local pointsObj = data:FindFirstChild("Points")
    local statsFolder = data:FindFirstChild("Stats")
    local targetStat = statsFolder and statsFolder:FindFirstChild(statTarget)
    local statLevel = targetStat and targetStat:FindFirstChild("Level")

    local availablePoints = pointsObj and pointsObj.Value or 0
    local currentStatLv = statLevel and statLevel.Value or 0

    if statLevel then
        StatsLabel.Text = string.format("%s Stat: Lv %d | Pts: %d", statTarget, currentStatLv, availablePoints)
    else
        StatsLabel.Text = string.format("Auto Stats: %s (Pts: %d)", statTarget, availablePoints)
    end

    if availablePoints > 0 and currentStatLv < Config.MaxStatLevel then
        task.spawn(function()
            pcall(function()
                CommF:InvokeServer("AddPoint", statTarget, availablePoints)
            end)
        end)
    end
end

-- ================= NPC DETECTION & BRING MOB =================

local function NormalizeMobText(str)
    local low = string.lower(str)
    -- Normalisasi apostrof lurus/melengkung agar "God's Guard" / "God’s Guard" / "Gods Guard" selalu cocok
    low = string.gsub(low, "['`]", "")
    low = string.gsub(low, "
8k", "") -- UTF-8 right single quotation mark ’
    return low
end

local function NameMatches(instanceName, mobName, allowPluralSpawn)
    if not instanceName or not mobName then return false end
    local instLow = NormalizeMobText(instanceName)
    local mobLow = NormalizeMobText(mobName)
    if instLow == mobLow then
        return true
    end
    local len = #mobLow
    if string.sub(instLow, 1, len) ~= mobLow then
        return false
    end
    local rest = string.sub(instLow, len + 1)
    if string.sub(rest, 1, 2) == " [" or string.sub(rest, 1, 1) == "[" then
        return true
    end
    if string.match(rest, "^%s*%d+$") then
        return true
    end
    if allowPluralSpawn and (rest == "s" or string.match(rest, "^s%s*%d+$") or string.sub(rest, 1, 3) == "s [") then
        return true
    end
    return false
end

local function PruneMobWatchTables()
    local now = os.clock()
    for mobObj, exp in pairs(NoBringMobs) do
        if not mobObj.Parent or now >= exp then
            NoBringMobs[mobObj] = nil
        end
    end
    for mobObj, exp in pairs(StuckMobBlacklist) do
        if not mobObj.Parent or now >= exp then
            StuckMobBlacklist[mobObj] = nil
        end
    end
end

local function IsMobBlacklisted(mob)
    local exp = StuckMobBlacklist[mob]
    if not exp then return false end
    if os.clock() >= exp then
        StuckMobBlacklist[mob] = nil
        return false
    end
    return true
end

local function IsMobNoBring(mob)
    local exp = NoBringMobs[mob]
    if not exp then return false end
    if os.clock() >= exp then
        NoBringMobs[mob] = nil
        return false
    end
    return true
end

-- Audit Fix (V8): Cek Network Ownership secara akurat sebelum memindahkan CFrame mob
-- Mencegah bug "NPC ke-7 diam saja & tidak bisa di-hit" akibat client-only teleport desync!
local function IsNetworkOwnerSafe(part)
    if not part or not part.Parent then return false end
    if typeof(isnetworkowner) == "function" then
        local ok, owned = pcall(isnetworkowner, part)
        if ok then
            return owned == true
        end
    end
    -- Fallback native Roblox: ReceiveAge == 0 berarti part disimulasikan oleh client lokal
    local okAge, age = pcall(function()
        return part.ReceiveAge
    end)
    if okAge and typeof(age) == "number" then
        return age == 0
    end
    -- Fallback terakhir bila executor membatasi keduanya: hanya tarik mob yang sangat dekat
    local _, _, root = GetCharacter()
    if root then
        return (root.Position - part.Position).Magnitude <= 140
    end
    return false
end

local function ReleaseMobPhysics(mob, noBringDuration)
    if not mob then return end
    if noBringDuration and noBringDuration > 0 then
        NoBringMobs[mob] = os.clock() + noBringDuration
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

local function ResetTargetTrack(mob, hp)
    TargetTrack.mob = mob
    TargetTrack.lastHp = hp or 0
    TargetTrack.lastDamageAt = os.clock()
    TargetTrack.resyncTried = false
end

local function FindNearestMob(mobName, root)
    local enemies = workspace:FindFirstChild("Enemies")
    if not enemies or not root then return nil end

    PruneMobWatchTables()

    local nearestOwned = nil
    local shortestOwned = math.huge
    local nearestAny = nil
    local shortestAny = math.huge

    for _, mob in ipairs(enemies:GetChildren()) do
        if NameMatches(mob.Name, mobName) and not IsMobBlacklisted(mob) then
            local mobHum = mob:FindFirstChildOfClass("Humanoid")
            local mobRoot = mob:FindFirstChild("HumanoidRootPart")

            if mobHum and mobRoot and mobHum.Health > 0 then
                local distance = (root.Position - mobRoot.Position).Magnitude
                if IsNetworkOwnerSafe(mobRoot) and distance < shortestOwned then
                    shortestOwned = distance
                    nearestOwned = mob
                end
                if distance < shortestAny then
                    shortestAny = distance
                    nearestAny = mob
                end
            end
        end
    end

    -- Prioritaskan mob yang sudah owned jika jaraknya wajar, kalau tidak langsung terbang ke mob terdekat
    -- agar avatar mendekati posisi asli server mob tersebut dan otomatis mengambil alih Network Ownership
    if nearestOwned and (not nearestAny or shortestOwned <= shortestAny + 80) then
        return nearestOwned
    end
    return nearestAny
end

local function BringNearbyMobs(mobName, targetPos)
    if not Config.BringMob or not targetPos or not mobName then return end

    local enemies = workspace:FindFirstChild("Enemies")
    if not enemies then return end

    local anchorCF = SafeUprightCF(targetPos)

    for _, mob in ipairs(enemies:GetChildren()) do
        if NameMatches(mob.Name, mobName) and not IsMobBlacklisted(mob) and not IsMobNoBring(mob) then
            local mobHum = mob:FindFirstChildOfClass("Humanoid")
            local mobRoot = mob:FindFirstChild("HumanoidRootPart")

            if mobHum and mobRoot and mobHum.Health > 0 then
                local dist = (mobRoot.Position - targetPos).Magnitude
                if dist <= Config.BringMobRadius then
                    -- KRITIS: Hanya tarik mob yang benar-benar kita miliki Network Ownership-nya!
                    -- Mob yang tidak owned TIDAK disentuh CFrame-nya agar tidak jadi ghost/desync di client;
                    -- setelah mob lain mati, avatar akan terbang ke posisi server asli mob itu untuk mengambil ownership.
                    if IsNetworkOwnerSafe(mobRoot) then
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
                        -- Jika ownership sempat lepas di tengah fight, pulihkan WalkSpeed agar tidak freeze di client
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

local function GetSpawnNodes(stage)
    local key = tostring(CurrentSea) .. "_" .. stage[3]
    if SpawnNodesCache[key] then
        return SpawnNodesCache[key]
    end

    local nodes = {}
    local liveFound = 0
    local refPos = stage[7].Position
    local origin = workspace:FindFirstChild("_WorldOrigin")
    local spawns = origin and origin:FindFirstChild("EnemySpawns")

    if spawns then
        for _, sp in ipairs(spawns:GetChildren()) do
            if NameMatches(sp.Name, stage[3], true) then
                local part = sp:IsA("BasePart") and sp
                    or sp:FindFirstChildWhichIsA("BasePart", true)
                if part and math.abs(part.Position.Y - refPos.Y) <= 1200 then
                    liveFound += 1
                    table.insert(nodes, SafeUprightCF(part.Position + Vector3.new(0, Config.HoverHeight + 5, 0)))
                end
            end
        end
    end

    table.insert(nodes, SafeUprightCF(refPos + Vector3.new(0, Config.HoverHeight + 5, 0)))

    -- Jika EnemySpawns belum ter-stream, tambahkan ring patroli di sekitar live Quest NPC & stage[7]
    -- agar avatar aktif menyapu pulau dan tidak diam membeku di atas awan!
    if liveFound == 0 then
        local npcCF, foundLiveNpc = ResolveQuestNPCCF(stage)
        local center = foundLiveNpc and npcCF.Position or refPos
        local offsets = {
            Vector3.new(55, Config.HoverHeight + 6, 0),
            Vector3.new(-55, Config.HoverHeight + 6, 0),
            Vector3.new(0, Config.HoverHeight + 6, 55),
            Vector3.new(0, Config.HoverHeight + 6, -55),
        }
        for _, off in ipairs(offsets) do
            table.insert(nodes, SafeUprightCF(center + off))
        end
        -- JANGAN cache permanen jika belum menemukan EnemySpawns live!
        return nodes
    end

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

-- Returns: visible, combinedText, curKills, reqKills, hasCurFromUI, hasReqFromUI
local function ReadQuestProgress(stage)
    local defaultReq = (stage and stage[10]) or 8
    local questFrame = FindActiveQuestFrame()

    if not questFrame then
        return false, "", LocalKillCount, defaultReq, false, false
    end

    local candidateTexts = {}
    local container = questFrame:FindFirstChild("Container")
    local questTitle = container and container:FindFirstChild("QuestTitle")
    local titleLabel = questTitle and questTitle:FindFirstChild("Title")

    if titleLabel and titleLabel:IsA("TextLabel") then
        local txt = titleLabel.Text or ""
        if txt ~= "" then
            table.insert(candidateTexts, txt)
        end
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
    return true, combinedText, (cur or LocalKillCount), (req or defaultReq), (cur ~= nil), (req ~= nil)
end

local function QuestTitleMatchesMob(questTitleText, mobName)
    if not questTitleText or questTitleText == "" or not mobName then
        return true
    end
    local titleLow = string.lower(questTitleText)
    local mobLow = string.lower(mobName)

    if string.find(titleLow, mobLow, 1, true) then
        return true
    end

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
        if string.find(titleLow, v, 1, true) then
            return true
        end
    end

    return false
end

local function ResetQuestFSM()
    QuestState = "IDLE"
    LockedStage = nil
    CurrentMob = nil
    ResetTargetTrack(nil, 0)
    BringAnchorPos = nil
    BringTargetName = nil
    QuestCurrentCount = 0
    QuestRequiredCount = 0
    LocalKillCount = 0
    UIWasConfirmedVisible = false
    CountedDeadMobs = {}
    EngagedMobs = {}
    QuestVerifyDeadline = 0
    QuestVerifyRetried = false
    QuestCompletionStartedAt = 0
    LastMobSeenAt = os.clock()
    SetProgressText("None (0/0)")
end

-- ================= BACKGROUND SERVICES, BRINGMOB & KILL TRACKER =================

local function BindCharacterPartsCache(char)
    if CharDescAddConn then CharDescAddConn:Disconnect(); CharDescAddConn = nil end
    if CharDescRemConn then CharDescRemConn:Disconnect(); CharDescRemConn = nil end
    CachedChar = char
    CachedCharParts = {}
    if not char then return end

    for _, desc in ipairs(char:GetDescendants()) do
        if desc:IsA("BasePart") then
            CachedCharParts[desc] = true
        end
    end

    CharDescAddConn = char.DescendantAdded:Connect(function(desc)
        if desc:IsA("BasePart") then
            CachedCharParts[desc] = true
        end
    end)
    CharDescRemConn = char.DescendantRemoving:Connect(function(desc)
        if CachedCharParts[desc] then
            CachedCharParts[desc] = nil
        end
    end)
end

local function StartBackgroundServices()
    if LP.Character and CachedChar ~= LP.Character then
        BindCharacterPartsCache(LP.Character)
    end

    if not CharAddedConn then
        CharAddedConn = LP.CharacterAdded:Connect(function(newChar)
            CancelMove()
            DisableStabilizer()
            CurrentMob = nil
            BringAnchorPos = nil
            BringTargetName = nil
            ResetTargetTrack(nil, 0)
            BindCharacterPartsCache(newChar)
        end)
    end

    if not NoclipConn then
        NoclipConn = RunService.Stepped:Connect(function()
            if not Running or not Alive then return end
            local char = LP.Character
            if not char then return end
            if char ~= CachedChar then
                BindCharacterPartsCache(char)
            end
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum then
                pcall(function()
                    if hum.Sit then hum.Sit = false end
                    hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
                    hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
                end)
            end
            for part in pairs(CachedCharParts) do
                if part.Parent and part.CanCollide then
                    part.CanCollide = false
                end
            end
        end)
    end

    if not SimRadiusConn then
        SimRadiusConn = RunService.Heartbeat:Connect(function()
            if not Running or not Alive then return end
            local now = os.clock()
            if now < NextSimRadiusAt then return end
            NextSimRadiusAt = now + Config.SimRadiusInterval
            pcall(function()
                if typeof(sethiddenproperty) == "function" then
                    sethiddenproperty(LP, "SimulationRadius", math.huge)
                    pcall(sethiddenproperty, LP, "MaxSimulationRadius", math.huge)
                end
            end)
        end)
    end

    if not BringMobConn then
        BringMobConn = RunService.Heartbeat:Connect(function()
            if not Running or not Alive or not Config.BringMob then return end
            if not BringAnchorPos or not BringTargetName then return end
            if not CurrentMob or not CurrentMob.Parent then
                BringAnchorPos = nil
                return
            end
            local mh = CurrentMob:FindFirstChildOfClass("Humanoid")
            if not mh or mh.Health <= 0 then
                BringAnchorPos = nil
                return
            end
            BringNearbyMobs(BringTargetName, BringAnchorPos)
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

            for mobObj in pairs(CountedDeadMobs) do
                if not mobObj.Parent then
                    CountedDeadMobs[mobObj] = nil
                end
            end
            for mobObj in pairs(EngagedMobs) do
                if not mobObj.Parent then
                    EngagedMobs[mobObj] = nil
                end
            end

            for _, mob in ipairs(enemies:GetChildren()) do
                if not CountedDeadMobs[mob] and NameMatches(mob.Name, LockedStage[3]) then
                    local mh = mob:FindFirstChildOfClass("Humanoid")
                    local mr = mob:FindFirstChild("HumanoidRootPart")
                    if mh and mr and mh.Health <= 0 then
                        local dist = (root.Position - mr.Position).Magnitude
                        if EngagedMobs[mob] or dist <= (Config.HoverHeight + 45) then
                            CountedDeadMobs[mob] = true
                            EngagedMobs[mob] = nil
                            LocalKillCount += 1
                        end
                    end
                end
            end
        end)
    end
end

local function StopBackgroundServices()
    if CharAddedConn then CharAddedConn:Disconnect(); CharAddedConn = nil end
    if CharDescAddConn then CharDescAddConn:Disconnect(); CharDescAddConn = nil end
    if CharDescRemConn then CharDescRemConn:Disconnect(); CharDescRemConn = nil end
    if NoclipConn then NoclipConn:Disconnect(); NoclipConn = nil end
    if SimRadiusConn then SimRadiusConn:Disconnect(); SimRadiusConn = nil end
    if BringMobConn then BringMobConn:Disconnect(); BringMobConn = nil end
    if DeathMonitorConn then DeathMonitorConn:Disconnect(); DeathMonitorConn = nil end
    CachedChar = nil
    CachedCharParts = {}
end

-- ================= WEAPON (MELEE / SWORD) & FAST ATTACK ENGINE =================

local NetRegisterAttack = nil
local NetRegisterHit = nil

local function ResolveNetAttackRemotes()
    if NetRegisterAttack and NetRegisterAttack.Parent and NetRegisterHit and NetRegisterHit.Parent then
        return NetRegisterAttack, NetRegisterHit
    end
    local now = os.clock()
    if now < NextNetResolveAt then
        return NetRegisterAttack, NetRegisterHit
    end
    NextNetResolveAt = now + 3.0

    pcall(function()
        local modules = RS:FindFirstChild("Modules")
        local net = modules and modules:FindFirstChild("Net")
        if net then
            NetRegisterAttack = net:FindFirstChild("RE/RegisterAttack")
            NetRegisterHit = net:FindFirstChild("RE/RegisterHit")
        end
    end)
    return NetRegisterAttack, NetRegisterHit
end

ResolveNetAttackRemotes()

local function GetCombatController()
    if CachedCombatController then
        return CachedCombatController
    end
    local now = os.clock()
    if now < NextCombatControllerRetryAt then
        return nil
    end
    NextCombatControllerRetryAt = now + 3.0

    if typeof(getupvalues) == "function" then
        pcall(function()
            local ps = LP:FindFirstChild("PlayerScripts")
            local cfScript = ps and ps:FindFirstChild("CombatFramework")
            if cfScript then
                local upvals = getupvalues(require(cfScript))
                if upvals and upvals[2] then
                    CachedCombatController = upvals[2]
                end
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

local KnownMeleeNames = {
    ["combat"] = true, ["black leg"] = true, ["electro"] = true,
    ["water kung fu"] = true, ["dragon breath"] = true, ["superhuman"] = true,
    ["death step"] = true, ["sharkman karate"] = true, ["electric claw"] = true,
    ["dragon talon"] = true, ["godhuman"] = true, ["sanguine art"] = true,
}

local function ToolMatchesCategory(tool, category)
    if not tool or not tool:IsA("Tool") then return false end
    if tool.ToolTip == category then return true end
    local attr = tool:GetAttribute("WeaponType")
    if attr == category then return true end
    if category == "Melee" and (tool.ToolTip == nil or tool.ToolTip == "") then
        if KnownMeleeNames[string.lower(tool.Name)] then
            return true
        end
    end
    return false
end

local function EquipWeapon(char, hum)
    if not char or not hum then return nil end

    local equipped = char:FindFirstChildOfClass("Tool")
    if equipped and ToolMatchesCategory(equipped, Config.WeaponType) then
        return equipped
    end

    local backpack = LP:FindFirstChild("Backpack")
    if backpack then
        for _, tool in ipairs(backpack:GetChildren()) do
            if ToolMatchesCategory(tool, Config.WeaponType) then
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
    if not Config.AutoHaki or not char or not CommF then return end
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

local function GetBladeHits(root, maxRadius, priorityMob)
    local candidates = {}
    local enemies = workspace:FindFirstChild("Enemies")
    if not enemies or not root then return {} end

    local limit = maxRadius or 60
    local rootPos = root.Position

    for _, mob in ipairs(enemies:GetChildren()) do
        if not IsMobBlacklisted(mob) or mob == priorityMob then
            local mobHum = mob:FindFirstChildOfClass("Humanoid")
            local mobRoot = mob:FindFirstChild("HumanoidRootPart")

            if mobHum and mobRoot and mobHum.Health > 0 then
                local dist = (rootPos - mobRoot.Position).Magnitude
                if dist <= limit then
                    local hitPart = mob:FindFirstChild("Head") or mobRoot
                    local owned = IsNetworkOwnerSafe(mobRoot)
                    local isPrio = (mob == priorityMob)
                    table.insert(candidates, {
                        mob = mob,
                        part = hitPart,
                        dist = dist,
                        prio = isPrio and 0 or (owned and 1 or 2),
                    })
                end
            end
        end
    end

    table.sort(candidates, function(a, b)
        if a.prio ~= b.prio then
            return a.prio < b.prio
        end
        return a.dist < b.dist
    end)

    local targets = {}
    local maxBatch = Config.MaxHitBatch or 10
    for i = 1, math.min(#candidates, maxBatch) do
        table.insert(targets, {candidates[i].mob, candidates[i].part})
    end
    return targets
end

local function FireAttackOnce(char, root, weapon, forceFallback)
    local now = os.clock()
    local minGap = Config.FastAttack and Config.AttackInterval or 0.22
    if now - LastAttackAt < minGap then
        return
    end
    LastAttackAt = now

    local hitFired = false

    local regAtk, regHit = ResolveNetAttackRemotes()
    if Config.FastAttack and regAtk and regHit then
        pcall(function()
            local hits = GetBladeHits(root, Config.HoverHeight + 45, CurrentMob)
            if #hits > 0 then
                for _, entry in ipairs(hits) do
                    EngagedMobs[entry[1]] = true
                end
                regAtk:FireServer(0)
                regHit:FireServer(hits[1][2], hits)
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

    -- Jika RegisterHit tidak terpanggil ATAU HP target tidak berkurang (forceFallback),
    -- ikut aktifkan ayunan senjata normal + VirtualUser sebagai backup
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

local function FightSingleTarget(targetName, waitCF, allowBring, statusPrefix, char, hum, root)
    EnableHaki(char)
    local weapon = EquipWeapon(char, hum)
    local mob = FindNearestMob(targetName, root)

    if not mob then
        if CurrentMob then
            InvalidateSeaProgressCache()
        end
        CurrentMob = nil
        BringAnchorPos = nil
        BringTargetName = nil
        ResetTargetTrack(nil, 0)
        SetStatus(statusPrefix .. "Waiting " .. targetName .. "...")
        if waitCF then
            MoveTo(waitCF, function()
                local _, _, r = GetCharacter()
                return not Running or not Alive or (r and FindNearestMob(targetName, r) ~= nil)
            end)
        end
        return false
    end

    CurrentMob = mob
    EngagedMobs[mob] = true
    local mobRoot = mob:FindFirstChild("HumanoidRootPart")
    local mobHum = mob:FindFirstChildOfClass("Humanoid")
    if not mobRoot or not mobHum or mobHum.Health <= 0 then
        CurrentMob = nil
        BringAnchorPos = nil
        BringTargetName = nil
        ResetTargetTrack(nil, 0)
        InvalidateSeaProgressCache()
        return false
    end

    -- Sinkronisasi TargetTrack agar Boss & Bartilo Mobs juga mendapat fallback hybrid attack & resync
    if TargetTrack.mob ~= mob then
        ResetTargetTrack(mob, mobHum.Health)
    elseif mobHum.Health < TargetTrack.lastHp then
        TargetTrack.lastHp = mobHum.Health
        TargetTrack.lastDamageAt = os.clock()
        TargetTrack.resyncTried = false
    end

    local activeHover = TargetTrack.resyncTried and math.min(Config.HoverHeight, 12) or Config.HoverHeight
    local mobPos = mobRoot.Position
    local hoverPos = Vector3.new(mobPos.X, mobPos.Y + activeHover, mobPos.Z)
    local hoverCF = SafeUprightCF(hoverPos)

    if (root.Position - hoverPos).Magnitude > 24 then
        SetStatus(statusPrefix .. "Moving to " .. targetName .. "...")
        MoveTo(hoverCF, function()
            if not Running or not Alive then return true end
            if not mob.Parent or mobHum.Health <= 0 or IsMobBlacklisted(mob) then return true end
            local _, _, r = GetCharacter()
            return r and (r.Position - mobRoot.Position).Magnitude <= (activeHover + 18)
        end)
        TargetTrack.lastDamageAt = os.clock()
    end

    char, hum, root = GetCharacter()
    if not root or not mob.Parent or mobHum.Health <= 0 then
        CurrentMob = nil
        BringAnchorPos = nil
        BringTargetName = nil
        ResetTargetTrack(nil, 0)
        InvalidateSeaProgressCache()
        return false
    end

    -- Watchdog anti-stuck untuk FightSingleTarget
    local noDamageElapsed = os.clock() - TargetTrack.lastDamageAt
    if not TargetTrack.resyncTried and noDamageElapsed >= Config.StuckResyncDelay then
        TargetTrack.resyncTried = true
        BringAnchorPos = nil
        if allowBring then
            ReleaseMobPhysics(mob, 6.0)
        end
        SetStatus(statusPrefix .. "Resyncing " .. targetName .. "...")
        pcall(function()
            if typeof(sethiddenproperty) == "function" then
                sethiddenproperty(LP, "SimulationRadius", math.huge)
                pcall(sethiddenproperty, LP, "MaxSimulationRadius", math.huge)
            end
        end)
        task.wait(0.25)
        return false
    end

    if allowBring and TargetTrack.resyncTried and noDamageElapsed >= Config.StuckSkipDelay then
        ReleaseMobPhysics(mob, Config.StuckBlacklistTime)
        StuckMobBlacklist[mob] = os.clock() + Config.StuckBlacklistTime
        CurrentMob = nil
        BringAnchorPos = nil
        BringTargetName = nil
        ResetTargetTrack(nil, 0)
        SetStatus(statusPrefix .. "Skipped stuck " .. targetName .. "...")
        return false
    end

    CancelMove()
    EnableStabilizer(root)

    local latestPos = mobRoot.Position
    if allowBring and not IsMobNoBring(mob) then
        BringTargetName = targetName
        BringAnchorPos = latestPos
    else
        BringTargetName = nil
        BringAnchorPos = nil
    end

    local lockCF = SafeUprightCF(Vector3.new(latestPos.X, latestPos.Y + activeHover, latestPos.Z))
    if IsValidCFrame(lockCF) then
        root.CFrame = lockCF
    end

    if weapon then
        SetStatus(string.format("%sFighting %s (HP: %d)", statusPrefix, targetName, math.floor(mobHum.Health)))
    else
        SetStatus("Equip " .. Config.WeaponType .. " weapon!")
    end
    return true
end

local ExitFishmanToSurface -- forward declaration

-- ================= AUTO QUEST SEA 2 ENGINE (SEA 1 -> LEVEL 700+) =================

local function GetCachedSea2Progress()
    local now = os.clock()
    if now - Sea2ProgressCache.fetchedAt < Config.QuestProgressPollTTL then
        return Sea2ProgressCache.prog, Sea2ProgressCache.okDress, Sea2ProgressCache.dressFlag
    end

    local okP, prog = pcall(function()
        return CommF:InvokeServer("DressrosaQuestProgress")
    end)
    local okD, dressFlag = pcall(function()
        return CommF:InvokeServer("DressrosaQuestProgress", "Dressrosa")
    end)

    Sea2ProgressCache.fetchedAt = now
    Sea2ProgressCache.prog = (okP and typeof(prog) == "table") and prog or nil
    Sea2ProgressCache.okDress = okD
    Sea2ProgressCache.dressFlag = dressFlag
    return Sea2ProgressCache.prog, Sea2ProgressCache.okDress, Sea2ProgressCache.dressFlag
end

local function RunAutoSea2Step(char, hum, root)
    if not CommF then return end
    QuestState = "SEA2_QUEST"
    BringAnchorPos = nil
    BringTargetName = nil
    TargetLabel.Text = "Target: Sea 2 Quest"

    if root.Position.X > Config.Sea1Portals.FishmanXThreshold then
        ExitFishmanToSurface()
        return
    end

    local prog, okDress, dressFlag = GetCachedSea2Progress()
    local talkedDetective = prog and prog.TalkedDetective == true
    local usedKey         = prog and prog.UsedKey == true
    local killedIceBoss   = prog and prog.KilledIceBoss == true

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
        InvalidateSeaProgressCache()
        task.wait(2.0)
        return
    end

    if not talkedDetective and not usedKey and not HasTool("Key") then
        QuestCurrentCount = 1
        QuestRequiredCount = 4
        SetProgressText("Talk Detective (1/4)")
        SetStatus("Sea 2: Moving to Military Detective (Prison)...")

        if MoveTo(Config.Sea2Unlock.DetectiveCF) then
            task.wait(0.2)
            SetStatus("Sea 2: Talking to Military Detective...")
            pcall(function()
                CommF:InvokeServer("DressrosaQuestProgress", "Detective")
            end)
            InvalidateSeaProgressCache()
            task.wait(0.5)
        end
        return
    end

    if not usedKey and HasTool("Key") then
        QuestCurrentCount = 2
        QuestRequiredCount = 4
        SetProgressText("Unlock Ice Door (2/4)")
        SetStatus("Sea 2: Moving to Frozen Village Ice Door...")

        if MoveTo(Config.Sea2Unlock.IceDoorCF) then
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
            InvalidateSeaProgressCache()
            task.wait(0.6)
        end
        return
    end

    QuestCurrentCount = 3
    QuestRequiredCount = 4
    SetProgressText("Defeat Ice Admiral (3/4)")
    TargetLabel.Text = "Target: Ice Admiral [Boss]"
    FightSingleTarget(Config.Sea2Unlock.BossName, Config.Sea2Unlock.IceBossWait, false, "Sea 2: ", char, hum, root)
end

-- ================= AUTO QUEST SEA 3 ENGINE (SEA 2 -> LEVEL 1500+) =================

local function TouchPartReliable(root, targetPart)
    if not root or not targetPart then return end
    if typeof(firetouchinterest) == "function" then
        pcall(function()
            firetouchinterest(root, targetPart, 0)
            task.wait(0.05)
            firetouchinterest(root, targetPart, 1)
        end)
    end
    pcall(function()
        root.CFrame = SafeUprightCF(targetPart.Position + Vector3.new(0, 1.5, 0))
    end)
end

local function ExtractPlateSymbol(plate)
    local attrSym = plate:GetAttribute("Symbol") or plate:GetAttribute("Letter")
    if typeof(attrSym) == "string" and attrSym ~= "" then
        return string.upper(attrSym)
    end
    for _, desc in ipairs(plate:GetDescendants()) do
        if desc:IsA("TextLabel") and desc.Text and desc.Text ~= "" then
            return string.upper(string.gsub(desc.Text, "%s+", ""))
        elseif desc:IsA("StringValue") and desc.Value ~= "" then
            return string.upper(string.gsub(desc.Value, "%s+", ""))
        end
    end
    return nil
end

local function SolveColosseumPlates(root)
    if root and (root.Position - Config.Sea3Unlock.ColosseumCF.Position).Magnitude > 250 then
        SetStatus("Sea 3: Moving to Colosseum Puzzle...")
        MoveTo(Config.Sea3Unlock.ColosseumCF)
        return
    end

    local map = workspace:FindFirstChild("Map")
    local dressrosa = map and map:FindFirstChild("Dressrosa")
    local platesFolder = dressrosa and dressrosa:FindFirstChild("QuestPlates")

    if not platesFolder then
        SetStatus("Sea 3: Waiting Colosseum plates stream...")
        MoveTo(Config.Sea3Unlock.ColosseumCF)
        return
    end

    local symbolMap = {}
    for _, child in ipairs(platesFolder:GetChildren()) do
        local sym = ExtractPlateSymbol(child)
        if sym then
            symbolMap[sym] = child
        end
    end

    local orderedPlates = {}
    for _, sym in ipairs(Config.Sea3Unlock.ColosseumPlateOrder) do
        local matched = symbolMap[string.upper(sym)]
        if matched then
            table.insert(orderedPlates, matched)
        end
    end

    if #orderedPlates == 0 then
        for i = 1, 8 do
            local p = platesFolder:FindFirstChild("Plate" .. tostring(i))
            if p then
                table.insert(orderedPlates, p)
            end
        end
    end

    for idx, plate in ipairs(orderedPlates) do
        if not Alive or not Running then return end
        local btn = plate:FindFirstChild("Button") or plate:FindFirstChildWhichIsA("BasePart")
        if btn and btn:IsA("BasePart") and btn.Color ~= Color3.fromRGB(75, 151, 75) then
            SetStatus(string.format("Sea 3: Colosseum Plate %d/%d...", idx, #orderedPlates))
            if MoveTo(SafeUprightCF(btn.Position + Vector3.new(0, 2, 0))) then
                local _, _, curRoot = GetCharacter()
                if curRoot then
                    TouchPartReliable(curRoot, btn)
                end
                task.wait(0.25)
            end
        end
    end
    InvalidateSeaProgressCache()
end

local function GetCachedSea3Progress()
    local now = os.clock()
    if now - Sea3ProgressCache.fetchedAt < Config.QuestProgressPollTTL then
        return Sea3ProgressCache
    end

    local okZCheck, zCheck = pcall(function()
        return CommF:InvokeServer("ZQuestProgress", "Check")
    end)
    local okZTable, zProg = pcall(function()
        return CommF:InvokeServer("ZQuestProgress")
    end)
    local okBart, bartStatus = pcall(function()
        return CommF:InvokeServer("BartiloQuestProgress", "Bartilo")
    end)
    local okTrevor, trevorRes = pcall(function()
        return CommF:InvokeServer("TalkTrevor", "1")
    end)

    Sea3ProgressCache.fetchedAt = now
    Sea3ProgressCache.okZCheck = okZCheck
    Sea3ProgressCache.zCheck = zCheck
    Sea3ProgressCache.okZTable = okZTable
    Sea3ProgressCache.zProg = zProg
    Sea3ProgressCache.okBart = okBart
    Sea3ProgressCache.bartStatus = bartStatus
    Sea3ProgressCache.okTrevor = okTrevor
    Sea3ProgressCache.trevorRes = trevorRes
    return Sea3ProgressCache
end

local function RunAutoSea3Step(char, hum, root)
    if not CommF then return end
    QuestState = "SEA3_QUEST"
    TargetLabel.Text = "Target: Sea 3 Quest"

    if root.Position.Z > 20000 then
        SetStatus("Sea 3: Exiting Cursed Ship...")
        pcall(function()
            CommF:InvokeServer("requestEntrance", Config.Sea2Portals.CursedShipOut)
        end)
        task.wait(0.6)
        return
    end

    local cache = GetCachedSea3Progress()

    if not cache.okZCheck and not cache.okBart then
        SetStatus("Sea 3: Retrying quest progress...")
        InvalidateSeaProgressCache()
        task.wait(0.5)
        return
    end

    local killedIndra = (cache.okZCheck and cache.zCheck == 1)
        or (cache.okZTable and typeof(cache.zProg) == "table" and cache.zProg.KilledIndraBoss == true)

    if killedIndra then
        CurrentMob = nil
        BringAnchorPos = nil
        BringTargetName = nil
        QuestCurrentCount = 6
        QuestRequiredCount = 6
        SetProgressText("Sea 3 Unlocked (6/6)")
        SetStatus("Sea 3 unlocked! Traveling to Third Sea...")

        MoveTo(Config.Sea3Unlock.MrCaptainCF)
        task.wait(0.25)
        pcall(function()
            CommF:InvokeServer("TravelZou")
        end)
        InvalidateSeaProgressCache()
        task.wait(2.5)
        return
    end

    if not cache.okBart then
        SetStatus("Sea 3: Checking Bartilo status...")
        InvalidateSeaProgressCache()
        task.wait(0.4)
        return
    end

    if cache.bartStatus ~= 3 then
        if cache.bartStatus == 0 then
            QuestCurrentCount = 1
            QuestRequiredCount = 6
            TargetLabel.Text = "Target: Bartilo - 50 Swan Pirates"

            local qVisible, qTitle, curK, reqK = ReadQuestProgress(nil)
            if not qVisible or not QuestTitleMatchesMob(qTitle, "Swan Pirate") then
                SetProgressText("Bartilo: Take Quest (1/6)")
                SetStatus("Sea 3: Talking to Bartilo (Cafe)...")
                if qVisible and not QuestTitleMatchesMob(qTitle, "Swan Pirate") then
                    pcall(function() CommF:InvokeServer("AbandonQuest") end)
                    task.wait(0.2)
                end
                if MoveTo(Config.Sea3Unlock.BartiloCF) then
                    task.wait(0.2)
                    pcall(function()
                        CommF:InvokeServer("StartQuest", "BartiloQuest", 1)
                    end)
                    InvalidateSeaProgressCache()
                    task.wait(0.4)
                end
                return
            end

            SetProgressText(string.format("Bartilo Pirates (%d/%d)", curK or 0, reqK or 50))
            FightSingleTarget("Swan Pirate", Config.Sea3Unlock.SwanPirateAreaCF, true, "Bartilo: ", char, hum, root)
            return

        elseif cache.bartStatus == 1 then
            QuestCurrentCount = 2
            QuestRequiredCount = 6
            SetProgressText("Bartilo: Defeat Jeremy (2/6)")
            TargetLabel.Text = "Target: Jeremy [Boss]"
            FightSingleTarget("Jeremy", Config.Sea3Unlock.JeremyCF, false, "Bartilo: ", char, hum, root)
            return

        elseif cache.bartStatus == 2 then
            QuestCurrentCount = 3
            QuestRequiredCount = 6
            SetProgressText("Bartilo: Colosseum Puzzle (3/6)")
            TargetLabel.Text = "Target: Colosseum Gladiators"
            CurrentMob = nil
            BringAnchorPos = nil
            BringTargetName = nil
            SolveColosseumPlates(root)
            return
        end
    end

    if not cache.okTrevor then
        SetStatus("Sea 3: Checking Trevor status...")
        InvalidateSeaProgressCache()
        task.wait(0.4)
        return
    end

    if cache.trevorRes ~= 0 then
        QuestCurrentCount = 4
        QuestRequiredCount = 6
        SetProgressText("Unlock Don Swan Room (4/6)")
        TargetLabel.Text = "Target: Trevor ($1M+ Fruit)"
        CurrentMob = nil
        BringAnchorPos = nil
        BringTargetName = nil

        if (root.Position - Config.Sea3Unlock.TrevorCF.Position).Magnitude > 25 then
            SetStatus("Sea 3: Moving to Trevor (Mansion)...")
            MoveTo(Config.Sea3Unlock.TrevorCF)
        end

        pcall(function()
            CommF:InvokeServer("TalkTrevor", "1")
            CommF:InvokeServer("TalkTrevor", "2")
        end)
        InvalidateSeaProgressCache()
        SetStatus("Sea 3: Berikan buah >= $1M ke Trevor untuk buka Don Swan!")
        task.wait(1.5)
        return
    end

    local readyForIndra = (cache.okZCheck and cache.zCheck == 0)
        or (cache.okZTable and typeof(cache.zProg) == "table" and cache.zProg.KilledDonSwan == true)

    if not readyForIndra then
        QuestCurrentCount = 4
        QuestRequiredCount = 6
        SetProgressText("Defeat Don Swan (4/6)")
        TargetLabel.Text = "Target: Don Swan [Boss]"

        if (root.Position - Config.Sea3Unlock.DonSwanCF.Position).Magnitude > 600 then
            SetStatus("Sea 3: Entering Don Swan's Room...")
            pcall(function()
                CommF:InvokeServer("requestEntrance", Config.Sea3Unlock.SwanRoomPortal)
            end)
            task.wait(0.6)
            char, hum, root = GetCharacter()
            if not root then return end
        end

        FightSingleTarget("Don Swan", Config.Sea3Unlock.DonSwanCF, false, "Sea 3: ", char, hum, root)
        return
    end

    QuestCurrentCount = 5
    QuestRequiredCount = 6
    SetProgressText("Defeat rip_indra (5/6)")
    TargetLabel.Text = "Target: rip_indra [Boss]"

    if (root.Position - Config.Sea3Unlock.DonSwanCF.Position).Magnitude < 350 then
        pcall(function()
            CommF:InvokeServer("requestEntrance", Config.Sea3Unlock.SwanRoomExit)
        end)
        task.wait(0.5)
        char, hum, root = GetCharacter()
        if not root then return end
    end

    local indraBoss = FindNearestMob("rip_indra", root)
    if indraBoss then
        FightSingleTarget("rip_indra", Config.Sea3Unlock.RipIndraWaitCF, false, "Sea 3: ", char, hum, root)
        return
    end

    SetStatus("Sea 3: Moving to King Red Head (Colosseum)...")
    if MoveTo(Config.Sea3Unlock.KingRedHeadCF) then
        task.wait(0.25)
        SetStatus("Sea 3: Starting Rip Indra battle...")
        pcall(function()
            CommF:InvokeServer("ZQuestProgress", "Begin")
        end)
        InvalidateSeaProgressCache()
        task.wait(1.0)
    end
end

-- ================= ISLAND ENTRANCE & TRAVEL (SEA 1, 2, 3) =================

-- Cari part trigger pusaran air (Whirlpool) atau portal di dekat posisi target
local function FindNearbyPortalPart(centerPos, maxDist)
    local bestPart = nil
    local bestDist = maxDist or 120
    local map = workspace:FindFirstChild("Map")
    if not map then return nil end

    -- Cek lokasi khusus TeleportSpawn / Whirlpool dulu
    local candidates = {}
    local tpSpawn = map:FindFirstChild("TeleportSpawn")
    if tpSpawn then table.insert(candidates, tpSpawn) end
    local whirl = map:FindFirstChild("Whirlpool")
    if whirl then table.insert(candidates, whirl) end
    local fishmanMap = map:FindFirstChild("Fishman") or map:FindFirstChild("Underwater City")
    if fishmanMap then table.insert(candidates, fishmanMap) end

    local function ScanContainer(container)
        for _, desc in ipairs(container:GetDescendants()) do
            if desc:IsA("BasePart") then
                local hasTouch = desc:FindFirstChildOfClass("TouchTransmitter") ~= nil
                local nLow = string.lower(desc.Name)
                if hasTouch or string.find(nLow, "entrance", 1, true) or string.find(nLow, "whirlpool", 1, true) or string.find(nLow, "portal", 1, true) then
                    local d = (desc.Position - centerPos).Magnitude
                    if d < bestDist then
                        bestDist = d
                        bestPart = desc
                    end
                end
            end
        end
    end

    for _, c in ipairs(candidates) do
        ScanContainer(c)
    end

    if not bestPart then
        ScanContainer(map)
    end

    return bestPart
end

-- Sea 1 Lv 375-449: Otomatis terbang ke pusaran air (Whirlpool) & masuk ke Underwater City
local function EnterFishmanWhirlpool()
    local _, _, root = GetCharacter()
    if not root then return false end

    local threshold = Config.Sea1Portals.FishmanXThreshold
    if root.Position.X > threshold then
        return true
    end

    -- 1. Coba fast path requestEntrance dengan vector presisi penuh
    SetStatus("Fishman: Requesting Underwater entrance...")
    pcall(function()
        CommF:InvokeServer("requestEntrance", Config.Sea1Portals.FishmanEntranceVec)
    end)
    task.wait(0.45)

    local _, _, afterFast = GetCharacter()
    if afterFast and afterFast.Position.X > threshold then
        return true
    end

    -- 2. Terbang ke atas pusaran air (hover Y=18 agar aman dari damage air saat perjalanan)
    SetStatus("Fishman: Moving to Whirlpool (Pusaran Air)...")
    if not MoveTo(Config.Sea1Portals.WhirlpoolHoverCF, function()
        local _, _, r = GetCharacter()
        return not Running or not Alive or (r and r.Position.X > threshold)
    end) then
        local _, _, chk = GetCharacter()
        return chk ~= nil and chk.Position.X > threshold
    end

    local char, hum, curRoot = GetCharacter()
    if not curRoot then return false end
    if curRoot.Position.X > threshold then
        return true
    end

    -- 3. Di lokasi pusaran air: coba requestEntrance + firetouchinterest + selam fisik ke pusat pusaran
    SetStatus("Fishman: Entering Whirlpool...")
    pcall(function()
        CommF:InvokeServer("requestEntrance", Config.Sea1Portals.FishmanEntranceVec)
    end)

    local portalPart = FindNearbyPortalPart(Config.Sea1Portals.WhirlpoolCenterCF.Position, 140)
    if portalPart then
        TouchPartReliable(curRoot, portalPart)
    end
    task.wait(0.35)

    _, _, curRoot = GetCharacter()
    if curRoot and curRoot.Position.X > threshold then
        return true
    end

    -- 4. Selam langsung ke tengah pusaran air (matikan BodyVelocity sebentar supaya server Touch terpicu)
    if curRoot then
        SetStatus("Fishman: Diving into Whirlpool...")
        CancelMove()
        DisableStabilizer()
        pcall(function()
            curRoot.CanTouch = true
            curRoot.CFrame = Config.Sea1Portals.WhirlpoolCenterCF
            curRoot.AssemblyLinearVelocity = Vector3.new(0, -35, 0)
        end)

        local diveDeadline = os.clock() + 0.95
        while Alive and Running and os.clock() < diveDeadline do
            local _, _, rNow = GetCharacter()
            if not rNow then break end
            if rNow.Position.X > threshold then
                EnableStabilizer(rNow)
                return true
            end

            pcall(function()
                rNow.CFrame = Config.Sea1Portals.WhirlpoolDiveCF
                rNow.AssemblyLinearVelocity = Vector3.new(0, -25, 0)
            end)
            if portalPart and portalPart.Parent then
                TouchPartReliable(rNow, portalPart)
            end
            pcall(function()
                CommF:InvokeServer("requestEntrance", Config.Sea1Portals.FishmanEntranceVec)
            end)
            task.wait(0.22)
        end
    end

    local _, _, finalRoot = GetCharacter()
    if finalRoot then
        EnableStabilizer(finalRoot)
        if finalRoot.Position.X > threshold then
            return true
        end
        -- Naik kembali ke atas air agar tidak terkena water damage jika gagal masuk
        pcall(function()
            finalRoot.CFrame = Config.Sea1Portals.WhirlpoolHoverCF
        end)
    end
    return false
end

-- Sea 1 Lv 450+: Otomatis respawn kembali ke permukaan (atas) dari Pulau Bawah Air
-- Dilengkapi fallback portal keluar jika Home Point sempat terset di dalam Underwater City
ExitFishmanToSurface = function()
    local char, hum, root = GetCharacter()
    if not root then return false end

    local threshold = Config.Sea1Portals.FishmanXThreshold
    if root.Position.X <= threshold then
        return true
    end

    CurrentMob = nil
    BringAnchorPos = nil
    BringTargetName = nil
    CancelMove()
    DisableStabilizer()

    -- Prioritas 1 (sesuai permintaan): Otomatis Respawn ke atas (permukaan) dengan proteksi anti-loop 15 detik
    if Config.Sea1Portals.AutoRespawnOnExit and (os.clock() - LastFishmanRespawnAt > 15) then
        LastFishmanRespawnAt = os.clock()
        SetStatus("Lv 450+: Respawning back to surface...")

        local oldChar = char
        pcall(function()
            if hum and hum.Health > 0 then
                hum.Health = 0
            elseif oldChar then
                oldChar:BreakJoints()
            end
        end)

        -- Tunggu sampai karakter baru selesai respawn (maksimal 10 detik)
        local spawnDeadline = os.clock() + 10.0
        while Alive and Running and os.clock() < spawnDeadline do
            local newChar, newHum, newRoot = GetCharacter()
            if newChar and newChar ~= oldChar and newRoot and newHum and newHum.Health > 0 then
                task.wait(0.4)
                if newRoot.Position.X <= threshold then
                    SetStatus("Back on surface! Continuing quest...")
                    return true
                else
                    -- Home Point ternyata di dalam Underwater City -> lanjut ke fallback portal keluar!
                    SetStatus("Home Point underwater, using exit portal...")
                    break
                end
            end
            task.wait(0.15)
        end
    end

    -- Fallback: Keluar lewat portal Underwater City -> Pusaran Air di permukaan
    local _, _, curRoot = GetCharacter()
    if not curRoot then return false end
    if curRoot.Position.X <= threshold then
        return true
    end

    SetStatus("Exiting Underwater City via portal...")
    pcall(function()
        CommF:InvokeServer("requestEntrance", Config.Sea1Portals.FishmanExitVec)
    end)
    task.wait(0.5)

    _, _, curRoot = GetCharacter()
    if curRoot and curRoot.Position.X <= threshold then
        return true
    end

    if MoveTo(Config.Sea1Portals.FishmanExitCF) then
        local _, _, exitRoot = GetCharacter()
        if exitRoot then
            local exitPart = FindNearbyPortalPart(Config.Sea1Portals.FishmanExitCF.Position, 120)
            if exitPart then
                TouchPartReliable(exitRoot, exitPart)
            end
            pcall(function()
                CommF:InvokeServer("requestEntrance", Config.Sea1Portals.FishmanExitVec)
            end)
            task.wait(0.6)
        end
    end

    local _, _, finalRoot = GetCharacter()
    return finalRoot ~= nil and finalRoot.Position.X <= threshold
end

local function EnsureIsland(stage)
    if not CommF then return false end
    local _, _, root = GetCharacter()
    if not root then return false end

    -- Sea 1: Keluar otomatis (Respawn ke atas) jika berada di Underwater City (X > 40000) tapi quest di permukaan (Lv 450+)
    if CurrentSea == 1 and root.Position.X > Config.Sea1Portals.FishmanXThreshold and stage[6].Position.X < Config.Sea1Portals.FishmanXThreshold then
        return ExitFishmanToSurface()
    end

    -- Sea 1: Masuk otomatis lewat Pusaran Air jika quest berada di Underwater City (Lv 375-449)
    if CurrentSea == 1 and stage[6].Position.X > Config.Sea1Portals.FishmanXThreshold then
        return EnterFishmanWhirlpool()
    end

    -- Sea 1: Keluar cepat dari Upper Skylands (Y > 4000) saat pindah ke Fountain City (Lv 625+)
    if CurrentSea == 1 and root.Position.Y > 4000 and stage[6].Position.Y < 2000 then
        SetStatus("Exiting Upper Skylands...")
        pcall(function()
            CommF:InvokeServer("requestEntrance", Config.Sea1Portals.SkyUpperOutVec)
        end)
        task.wait(0.45)
        _, _, root = GetCharacter()
        if not root then return false end
    end

    -- Sea 2: Keluar otomatis dari Cursed Ship (Z > 20000)
    if CurrentSea == 2 and root.Position.Z > 20000 and stage[6].Position.Z < 20000 then
        SetStatus("Exiting Cursed Ship...")
        pcall(function()
            CommF:InvokeServer("requestEntrance", Config.Sea2Portals.CursedShipOut)
        end)
        task.wait(0.5)
        local _, _, rOut = GetCharacter()
        return rOut ~= nil and rOut.Position.Z < 20000
    end

    -- Sea 3: Keluar otomatis dari Submerged Island (Y < -1000)
    if CurrentSea == 3 and root.Position.Y < -1000 and stage[6].Position.Y > -500 then
        SetStatus("Exiting Submerged Island (Portal Castle)...")
        pcall(function()
            CommF:InvokeServer("requestEntrance", Config.Sea3Portals.CastleOnSea)
        end)
        task.wait(0.5)
        _, _, root = GetCharacter()
        if not root then return false end
    end

    -- Sea 3: Shortcut portal jarak jauh (> 4500 studs) dengan cooldown anti-spam
    if CurrentSea == 3 and not stage[8] and os.clock() >= NextSea3ShortcutAt and (root.Position - stage[6].Position).Magnitude > 4500 then
        local portals = {
            Config.Sea3Portals.CastleOnSea,
            Config.Sea3Portals.HydraIsland,
            Config.Sea3Portals.Mansion,
        }
        local bestPortal = nil
        local bestDist = (root.Position - stage[6].Position).Magnitude
        for _, pVec in ipairs(portals) do
            local d = (pVec - stage[6].Position).Magnitude
            if d + 1200 < bestDist then
                bestDist = d
                bestPortal = pVec
            end
        end
        if bestPortal then
            NextSea3ShortcutAt = os.clock() + Config.Sea3ShortcutCooldown
            SetStatus("Using Sea 3 Portal shortcut...")
            pcall(function()
                CommF:InvokeServer("requestEntrance", bestPortal)
            end)
            task.wait(0.45)
            _, _, root = GetCharacter()
            if not root then return false end
        end
    end

    local entranceFrom = stage[8]
    local entranceTo   = stage[9]

    if not entranceFrom or not entranceTo then
        return true
    end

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

    if (newRoot.Position - entranceFrom.Position).Magnitude < 90 then
        pcall(function()
            CommF:InvokeServer("requestEntrance", entranceTo)
        end)
        local pPart = FindNearbyPortalPart(entranceFrom.Position, 120)
        if pPart then
            TouchPartReliable(newRoot, pPart)
        end
        task.wait(0.6)
    end

    local _, _, finalRoot = GetCharacter()
    return finalRoot ~= nil and (finalRoot.Position - stage[6].Position).Magnitude < 2800
end

-- ================= MOB FARMING EXECUTION =================

local function FarmStageMobs(stage, level, char, hum, root)
    EnableHaki(char)
    local weapon = EquipWeapon(char, hum)

    local mob = CurrentMob
    if mob and mob.Parent and not IsMobBlacklisted(mob) then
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
        if mob then
            EngagedMobs[mob] = true
            local mh = mob:FindFirstChildOfClass("Humanoid")
            ResetTargetTrack(mob, mh and mh.Health or 0)
        else
            ResetTargetTrack(nil, 0)
        end
    else
        EngagedMobs[mob] = true
    end

    if not mob then
        CurrentMob = nil
        BringAnchorPos = nil
        BringTargetName = nil
        ResetTargetTrack(nil, 0)

        local noMobElapsed = os.clock() - LastMobSeenAt
        -- Jika sudah > 5 detik tidak ketemu mob, bersihkan cache spawn agar EnemySpawns yang baru ter-stream dibaca ulang
        if noMobElapsed >= 5.0 then
            SpawnNodesCache[tostring(CurrentSea) .. "_" .. stage[3]] = nil
        end

        -- Jika UI quest TIDAK pernah terkonfirmasi aktif, 0 kill, dan tidak ketemu mob selama NoMobRecoveryTime:
        -- kembali ke TAKING_QUEST untuk mendekati live NPC dan ambil quest ulang (anti stuck di atas awan!)
        if (not UIWasConfirmedVisible) and LocalKillCount == 0 and noMobElapsed >= Config.NoMobRecoveryTime then
            LastMobSeenAt = os.clock()
            QuestState = "TAKING_QUEST"
            SetStatus("No quest/mob detected, re-taking quest...")
            return
        end

        SetStatus(string.format("Finding %s (%d/%d)", stage[3], QuestCurrentCount, QuestRequiredCount))

        local nodes = GetSpawnNodes(stage)
        if os.clock() - LastSpawnPatrolAt > 0.9 then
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

    LastMobSeenAt = os.clock()

    local mobRoot = mob:FindFirstChild("HumanoidRootPart")
    local mobHum = mob:FindFirstChildOfClass("Humanoid")
    if not mobRoot or not mobHum or mobHum.Health <= 0 then
        CurrentMob = nil
        BringAnchorPos = nil
        BringTargetName = nil
        ResetTargetTrack(nil, 0)
        return
    end

    -- Sinkronisasi tracker HP untuk target aktif
    if TargetTrack.mob ~= mob then
        ResetTargetTrack(mob, mobHum.Health)
    elseif mobHum.Health < TargetTrack.lastHp then
        TargetTrack.lastHp = mobHum.Health
        TargetTrack.lastDamageAt = os.clock()
        TargetTrack.resyncTried = false
    end

    local mobPos = mobRoot.Position
    -- Jika sedang tahap resync (Stage 1), turunkan sedikit hover (maks 12 studs) supaya kepemilikan & hitbox makin dekat
    local activeHover = TargetTrack.resyncTried and math.min(Config.HoverHeight, 12) or Config.HoverHeight
    local hoverPos = Vector3.new(mobPos.X, mobPos.Y + activeHover, mobPos.Z)
    local hoverCF = SafeUprightCF(hoverPos)

    local distToHover = (root.Position - hoverPos).Magnitude

    if distToHover > 24 then
        SetStatus(string.format("Moving to %s (%d/%d)", stage[3], QuestCurrentCount, QuestRequiredCount))
        MoveTo(hoverCF, function()
            if not Running or not Alive then return true end
            if not mob.Parent or mobHum.Health <= 0 or IsMobBlacklisted(mob) then return true end
            local _, _, r = GetCharacter()
            if r and (r.Position - mobRoot.Position).Magnitude <= (activeHover + 18) then
                return true
            end
            return false
        end)
        -- Reset timer damage saat baru tiba di lokasi mob agar waktu terbang tidak terhitung sebagai stuck
        TargetTrack.lastDamageAt = os.clock()
    end

    char, hum, root = GetCharacter()
    if not root or not mob.Parent or mobHum.Health <= 0 then
        CurrentMob = nil
        BringAnchorPos = nil
        BringTargetName = nil
        ResetTargetTrack(nil, 0)
        return
    end

    -- ========== 2-STAGE STUCK / DESYNC NPC WATCHDOG ==========
    local noDamageElapsed = os.clock() - TargetTrack.lastDamageAt

    -- Stage 1: Setelah 1.6 detik 0 damage -> lepas BringMob pada NPC ini agar server snap balik ke posisi aslinya
    if not TargetTrack.resyncTried and noDamageElapsed >= Config.StuckResyncDelay then
        TargetTrack.resyncTried = true
        BringAnchorPos = nil
        ReleaseMobPhysics(mob, 8.0)
        SetStatus(string.format("Resyncing stuck %s...", stage[3]))
        -- Paksa klaim SimulationRadius & beri jeda singkat agar posisi server asli tereplikasi
        pcall(function()
            if typeof(sethiddenproperty) == "function" then
                sethiddenproperty(LP, "SimulationRadius", math.huge)
                pcall(sethiddenproperty, LP, "MaxSimulationRadius", math.huge)
            end
        end)
        task.wait(0.35)
        return
    end

    -- Stage 2: Jika setelah resync tetap 0 damage sampai 3.4 detik -> skip sementara NPC yang bug di server
    if TargetTrack.resyncTried and noDamageElapsed >= Config.StuckSkipDelay then
        ReleaseMobPhysics(mob, Config.StuckBlacklistTime)
        StuckMobBlacklist[mob] = os.clock() + Config.StuckBlacklistTime
        CurrentMob = nil
        BringAnchorPos = nil
        BringTargetName = nil
        ResetTargetTrack(nil, 0)
        SetStatus(string.format("Skipped bugged %s, switching target...", stage[3]))
        return
    end
    -- =========================================================

    CancelMove()
    EnableStabilizer(root)

    local latestMobPos = mobRoot.Position
    if not IsMobNoBring(mob) then
        BringTargetName = stage[3]
        BringAnchorPos = latestMobPos
    else
        BringAnchorPos = nil
    end

    local lockCF = SafeUprightCF(Vector3.new(latestMobPos.X, latestMobPos.Y + activeHover, latestMobPos.Z))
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
    if not CommF then return end

    local data = LP:FindFirstChild("Data")
    local lvObj = data and data:FindFirstChild("Level")
    if not lvObj then
        SetStatus("Waiting player data...")
        return
    end

    local level = lvObj.Value
    local seaCap = GetCurrentSeaCap()
    LevelLabel.Text = string.format("Level: %d / %d (Sea %d)", level, seaCap, CurrentSea)

    ProcessAutoStats()

    local char, hum, root = GetCharacter()
    if not root then
        DisableStabilizer()
        SetStatus("Waiting character spawn...")
        return
    end

    if CurrentSea == 1 and level >= Config.MaxLevel.Sea1 then
        if Config.AutoNextSea then
            RunAutoSea2Step(char, hum, root)
            return
        else
            StopFarmWithMessage("Level 700 reached! Enable Auto Sea 2 to continue.")
            return
        end
    elseif CurrentSea == 2 and level >= Config.MaxLevel.Sea2 then
        if Config.AutoNextSea then
            RunAutoSea3Step(char, hum, root)
            return
        else
            StopFarmWithMessage("Level 1500 reached! Enable Auto Sea 3 to continue.")
            return
        end
    elseif CurrentSea == 3 and level >= Config.MaxLevel.Sea3 then
        StopFarmWithMessage(string.format("Level %d reached! Sea 3 Grind Completed.", Config.MaxLevel.Sea3))
        return
    end

    if QuestState == "SEA2_QUEST" or QuestState == "SEA3_QUEST" then
        ResetQuestFSM()
    end

    if QuestState == "IDLE" then
        local desiredStage = GetStageForLevel(level)
        if not desiredStage then
            SetStatus("No stage found for Lv " .. level)
            return
        end

        LockedStage = desiredStage
        LocalKillCount = 0
        CountedDeadMobs = {}
        TargetLabel.Text = "Target: " .. LockedStage[3]

        local questVisible, questTitleText, curKills, reqKills, hasCurFromUI, hasReqFromUI = ReadQuestProgress(LockedStage)
        if hasCurFromUI then
            LocalKillCount = curKills
        end
        QuestCurrentCount = curKills or 0
        QuestRequiredCount = (hasReqFromUI and reqKills) or desiredStage[10] or 8

        if questVisible then
            if not QuestTitleMatchesMob(questTitleText, LockedStage[3]) then
                SetStatus("Abandoning outdated quest...")
                pcall(function()
                    CommF:InvokeServer("AbandonQuest")
                end)
                task.wait(0.3)
                UIWasConfirmedVisible = false
                SetProgressText("Taking Quest...")
                QuestState = "TAKING_QUEST"
                return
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

    local questVisible, questTitleText, curKills, reqKills, hasCurFromUI, hasReqFromUI = ReadQuestProgress(LockedStage)

    if QuestState == "TAKING_QUEST" then
        if questVisible then
            if QuestTitleMatchesMob(questTitleText, LockedStage[3]) then
                UIWasConfirmedVisible = true
                if hasCurFromUI then LocalKillCount = curKills end
                QuestCurrentCount = curKills or 0
                QuestRequiredCount = (hasReqFromUI and reqKills) or LockedStage[10] or 8
                QuestState = "FARMING"
                return
            else
                SetStatus("Abandoning old quest...")
                pcall(function()
                    CommF:InvokeServer("AbandonQuest")
                end)
                task.wait(0.35)
                return
            end
        end

        if not EnsureIsland(LockedStage) then
            return
        end

        SetStatus("Lv " .. level .. " | Moving to Quest NPC: " .. (LockedStage[11] or LockedStage[4]))
        local questNPCCF, isLiveNPC = ResolveQuestNPCCF(LockedStage)
        RequestStreamNear(questNPCCF.Position)

        local moved = MoveTo(questNPCCF)
        if not moved then
            return
        end

        -- Jika baru tiba dan live NPC belum ter-stream, tunggu sebentar lalu resolve ulang agar akurat pasca map rework
        if not isLiveNPC then
            task.wait(0.25)
        end
        questNPCCF, isLiveNPC = ResolveQuestNPCCF(LockedStage)
        char, hum, root = GetCharacter()
        if not root then return end

        local standCF = SafeUprightCF(questNPCCF.Position + Vector3.new(0, 2.5, 2.5))
        local remDist = (root.Position - standCF.Position).Magnitude
        if remDist > 22 then
            if not MoveTo(standCF) then
                return
            end
            char, hum, root = GetCharacter()
            if not root then return end
        elseif remDist > 6 then
            root.CFrame = standCF
        end

        EnableStabilizer(root)
        task.wait(Config.QuestSettleDelay)

        SetStatus("Lv " .. level .. " | Taking Quest: " .. LockedStage[3])
        pcall(function()
            CommF:InvokeServer("StartQuest", LockedStage[4], LockedStage[5])
        end)

        LocalKillCount = 0
        CountedDeadMobs = {}
        EngagedMobs = {}
        LastMobSeenAt = os.clock()
        QuestVerifyRetried = false
        QuestVerifyDeadline = os.clock() + Config.QuestVerifyWindow
        QuestState = "VERIFYING_QUEST"
        return
    end

    if QuestState == "VERIFYING_QUEST" then
        if questVisible then
            UIWasConfirmedVisible = true
            if hasCurFromUI then LocalKillCount = curKills end
            QuestCurrentCount = curKills or 0
            QuestRequiredCount = (hasReqFromUI and reqKills) or LockedStage[10] or 8
            CurrentMob = nil
            LastMobSeenAt = os.clock()

            SetProgressText(string.format("%s (%d/%d)", LockedStage[3], QuestCurrentCount, QuestRequiredCount))
            SetStatus(string.format("Quest active! Farming %d %s", QuestRequiredCount, LockedStage[3]))
            QuestState = "FARMING"
            return
        end

        -- Retry StartQuest 1x di tengah jendela verifikasi sambil memastikan posisi tetap dekat NPC live
        local remaining = QuestVerifyDeadline - os.clock()
        if not QuestVerifyRetried and remaining <= (Config.QuestVerifyWindow * 0.5) then
            QuestVerifyRetried = true
            local liveCF = ResolveQuestNPCCF(LockedStage)
            local _, _, curR = GetCharacter()
            if curR and (curR.Position - liveCF.Position).Magnitude > 14 then
                MoveTo(SafeUprightCF(liveCF.Position + Vector3.new(0, 2.5, 2.5)))
            end
            pcall(function()
                CommF:InvokeServer("StartQuest", LockedStage[4], LockedStage[5])
            end)
        end

        if os.clock() >= QuestVerifyDeadline then
            UIWasConfirmedVisible = false
            QuestCurrentCount = 0
            QuestRequiredCount = LockedStage[10] or 8
            CurrentMob = nil
            LastMobSeenAt = os.clock()

            SetProgressText(string.format("%s (0/%d)", LockedStage[3], QuestRequiredCount))
            SetStatus(string.format("Quest started! Farming %d %s", QuestRequiredCount, LockedStage[3]))
            QuestState = "FARMING"
            return
        end

        SetStatus("Activating quest...")
        return
    end

    if QuestState == "FARMING" then
        -- Khusus Pulau Bawah Air (FishmanQuest): begitu menyentuh Level 450, langsung keluar & respawn ke atas
        if CurrentSea == 1 and LockedStage and LockedStage[4] == "FishmanQuest" and level >= 450 then
            pcall(function()
                CommF:InvokeServer("AbandonQuest")
            end)
            ResetQuestFSM()
            return
        end

        if questVisible then
            UIWasConfirmedVisible = true
            if hasCurFromUI then
                -- Percaya penuh angka server (X/Y) & sinkronkan LocalKillCount agar tidak over-count dari kill player lain
                QuestCurrentCount = curKills
                LocalKillCount = curKills
            else
                QuestCurrentCount = LocalKillCount
            end
            if hasReqFromUI and reqKills and reqKills > 0 then
                QuestRequiredCount = reqKills
            end
        else
            if UIWasConfirmedVisible then
                BringAnchorPos = nil
                BringTargetName = nil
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
                BringTargetName = nil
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

        local activeCombatState = (QuestState == "FARMING" or QuestState == "SEA2_QUEST" or QuestState == "SEA3_QUEST")
        if Running and MainLoopStarted and activeCombatState and CurrentMob and CurrentMob.Parent then
            pcall(function()
                local char, hum, root = GetCharacter()
                local mobHum = CurrentMob:FindFirstChildOfClass("Humanoid")
                local mobRoot = CurrentMob:FindFirstChild("HumanoidRootPart")

                if char and hum and root and mobHum and mobRoot and mobHum.Health > 0 then
                    if (root.Position - mobRoot.Position).Magnitude <= (Config.HoverHeight + 35) then
                        local weapon = EquipWeapon(char, hum)
                        local needFallback = (TargetTrack.mob == CurrentMob) and ((os.clock() - TargetTrack.lastDamageAt) >= 0.7)
                        FireAttackOnce(char, root, weapon, needFallback)
                    end
                end
            end)
        end
    end
end)

-- ================= UI INTERACTION, TOGGLE & DRAG =================

local function SetRunning(state)
    -- Audit Fix: Jangan tampilkan "Restarting..." jika inisialisasi gagal atau loop belum berjalan
    if state and (not Alive or not MainLoopStarted) then
        Running = false
        SyncToggleVisuals()
        SetStatus(InitErrorReason or "Waiting initialization...")
        return
    end

    Running = state
    SyncToggleVisuals()

    if not state then
        CancelMove()
        DisableStabilizer()
        RestoreCharacterPhysics()
        BringAnchorPos = nil
        BringTargetName = nil
        SetStatus("Stopped")
    else
        SpawnNodesCache = {}
        NoBringMobs = {}
        StuckMobBlacklist = {}
        InvalidateSeaProgressCache()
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

WeaponBtn.MouseButton1Click:Connect(function()
    if Config.WeaponType == "Melee" then
        Config.WeaponType = "Sword"
        WeaponBtn.BackgroundColor3 = Theme.Amber
    else
        Config.WeaponType = "Melee"
        WeaponBtn.BackgroundColor3 = Theme.Cyan
    end
    WeaponBtn.Text = "Weapon: " .. Config.WeaponType

    -- Langsung ganti senjata yang sedang dipegang
    local char, hum = GetCharacter()
    if char and hum then
        EquipWeapon(char, hum)
    end
    SetStatus("Weapon switched to " .. Config.WeaponType)
end)

StatsModeBtn.MouseButton1Click:Connect(function()
    if Config.AutoStatsMode == "Melee" then
        Config.AutoStatsMode = "Sword"
        StatsModeBtn.BackgroundColor3 = Theme.Amber
    elseif Config.AutoStatsMode == "Sword" then
        Config.AutoStatsMode = "OFF"
        StatsModeBtn.BackgroundColor3 = Theme.MutedBtn
    else
        Config.AutoStatsMode = "Melee"
        StatsModeBtn.BackgroundColor3 = Theme.Cyan
    end
    StatsModeBtn.Text = "Stats: " .. Config.AutoStatsMode
    NextStatAt = 0
    ProcessAutoStats()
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

AutoNextSeaBtn.MouseButton1Click:Connect(function()
    Config.AutoNextSea = not Config.AutoNextSea
    AutoNextSeaBtn.Text = GetNextSeaBtnText()
    AutoNextSeaBtn.BackgroundColor3 = Config.AutoNextSea and Theme.Green or Theme.MutedBtn
    InvalidateSeaProgressCache()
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

        local endConn
        endConn = input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                draggingPanel = false
                if endConn then endConn:Disconnect() end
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

        local endConn
        endConn = input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                draggingFloat = false
                if endConn then endConn:Disconnect() end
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

local function DisconnectInputListeners()
    if UISInputChangedConn then UISInputChangedConn:Disconnect(); UISInputChangedConn = nil end
    if UISInputBeganConn then UISInputBeganConn:Disconnect(); UISInputBeganConn = nil end
    if IdledConn then IdledConn:Disconnect(); IdledConn = nil end
end

env.BFAutoFarmStop = function()
    Alive = false
    Running = false

    if uiAnimTween then
        pcall(function() uiAnimTween:Cancel() end)
        uiAnimTween = nil
    end

    CancelMove()
    DisableStabilizer()
    RestoreCharacterPhysics()
    StopBackgroundServices()
    DisconnectInputListeners()

    if GUI then
        pcall(function() GUI:Destroy() end)
    end
end

-- ================= INITIALIZATION =================

-- Jika Sea belum terdeteksi saat awal load (misal map masih streaming), tunggu maksimal 8 detik lalu deteksi ulang
if CurrentSea == 0 then
    SetStatus("Detecting Sea (PlaceId: " .. tostring(game.PlaceId) .. ")...")
    local deadline = os.clock() + 8.0
    while CurrentSea == 0 and os.clock() < deadline do
        task.wait(0.25)
        CurrentSea = DetectCurrentSea()
    end
end

Title.Text = GetSeaHeaderTitle()
AutoNextSeaBtn.Text = GetNextSeaBtnText()

if CurrentSea == 0 then
    InitErrorReason = "Unsupported PlaceId: " .. tostring(game.PlaceId)
    Running = false
    Alive = false
    SyncToggleVisuals()
    SetStatus(InitErrorReason)
    DisconnectInputListeners()
    warn("[TineHub] Unsupported PlaceId:", game.PlaceId)
    return
end

local Remotes = RS:WaitForChild("Remotes", 30)
CommF = Remotes and Remotes:WaitForChild("CommF_", 30)
RedeemRemote = Remotes and Remotes:FindFirstChild("Redeem")

if not CommF then
    InitErrorReason = "Remote CommF_ unavailable"
    Running = false
    Alive = false
    SyncToggleVisuals()
    SetStatus(InitErrorReason)
    DisconnectInputListeners()
    return
end

-- Pilih tim otomatis jika pemain masih di layar Pilih Tim (sebelum Character spawn!)
if not LP.Team then
    SetStatus("Selecting team: " .. Config.Team .. "...")
    pcall(function()
        CommF:InvokeServer("SetTeam", Config.Team)
    end)
    task.wait(0.5)
end

if not LP.Character then
    SetStatus("Waiting for character spawn...")
    LP.CharacterAdded:Wait()
end

local Data = LP:WaitForChild("Data", 30)
local LevelValue = Data and Data:WaitForChild("Level", 30)

if not LevelValue then
    InitErrorReason = "Level data unavailable"
    Running = false
    Alive = false
    SyncToggleVisuals()
    SetStatus(InitErrorReason)
    DisconnectInputListeners()
    return
end

StartBackgroundServices()
MainLoopStarted = true
SetStatus(string.format("Ready (Sea %d | %s)", CurrentSea, Config.WeaponType))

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

print(string.format("[TineHub] Auto Farm v10 loaded (Sea %d | PlaceId %d | Weapon %s)", CurrentSea, game.PlaceId, Config.WeaponType))
