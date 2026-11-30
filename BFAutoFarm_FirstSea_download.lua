--[[
    TINE HUB - BLOX FRUITS AUTO LEVEL (SEA 1, SEA 2 & SEA 3: LV 1-2800) [V21 FINAL AUDITED - ZERO-BUG & ZERO-MISS 1-2800]
    Single File | < 25 Top-Level Locals | Pure ASCII | Force-Clean Old UI | 50Hz Fast FSM
    Fixed Hit Registration: Head/Limb Priority + <=58-Stud Server Cap + 0.08s Anti-Throttle + Auto SessionID & Direct-M1 Fallback
    Fixed BringMob Anchor Drift (Never Hovers Over Empty Spot) | Dark Step & Weapon Fallback | Safe BusyKeyInteract Guard
    Auto-Execute Ready (autoexec + queue_on_teleport Sea 1->2->3) | Infinite-Safe Marine/Pirate Auto-Boot + Auto-Save JSON
    Adaptive Speed Selector (Fast/Turbo/Safe) | Context-Aware Anti-Stuck | Low-HP Auto-Evade | Sea 2 Key/Door/TP Fixed

    COORDINATE / BUILD NOTE:
    Koordinat CFrame di Config & SeaDB bersifat update-dependent (terutama jika ada map rework).
    Script otomatis memakai posisi live NPC (workspace.NPCs) & live spawn (workspace._WorldOrigin.EnemySpawns).
    Untuk verifikasi koordinat manual in-game: print(game.Players.LocalPlayer.Character.HumanoidRootPart.CFrame)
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
local HttpService = game:GetService("HttpService")

-- Aman untuk folder autoexec: tunggu LocalPlayer benar-benar siap saat baru masuk server
local LP = Players.LocalPlayer
while not LP do
    task.wait(0.1)
    LP = Players.LocalPlayer
end

local env = (typeof(getgenv) == "function" and getgenv()) or _G

-- Force-clean previous script instance AND any orphaned UI from older versions
if env.BFAutoFarmStop then
    pcall(env.BFAutoFarmStop)
end
pcall(function()
    local roots = {}
    if typeof(gethui) == "function" then
        local h = gethui()
        if h then table.insert(roots, h) end
    end
    local pg = LP:FindFirstChild("PlayerGui")
    if pg then table.insert(roots, pg) end
    for _, r in ipairs(roots) do
        for _, child in ipairs(r:GetChildren()) do
            if child:IsA("ScreenGui") and child.Name == "TineHub_AutoFarm" then
                child:Destroy()
            end
        end
    end
end)

-- ================= CONFIGURATION =================

local Config = {
    PlaceIds = {
        Sea1 = { 2753915549, 85211729168715 },
        Sea2 = { 4442272183, 79091703265657 },
        Sea3 = { 7449423635, 100117331123089 },
    },

    UniverseId = 994732206,    -- Blox Fruits UniverseId (aman ditaruh di folder autoexec)
    MaxLevel = { Sea1 = 700, Sea2 = 1500, Sea3 = 2800 },

    Team = "Pirates",          -- "Pirates" atau "Marines" (otomatis dipilih saat opsi muncul!)
    AutoTeam = true,           -- Otomatis pilih Marine/Pirate saat masuk layar pemilihan tim
    AutoExecute = true,        -- Otomatis re-execute saat pindah Sea / Teleport (via queue_on_teleport)
    AutoExecUrl = "",          -- Opsional: isi URL raw GitHub file ini (atau set getgenv().TineHubUrl di loader)
    ConfigFile = "tine_hub_v21_cfg.json",

    WeaponType = "Melee",      -- "Melee" / "Sword"
    AutoStatsMode = "Melee",   -- "Melee" / "Melee+Def" / "Sword" / "Sword+Def" / "OFF"
    MaxStatLevel = 2800,

    SpeedMode = "Fast",        -- "Fast" (325) / "Turbo" (360) / "Safe" (265)
    SpeedPresets = { Safe = 265, Fast = 325, Turbo = 360 },
    TweenSpeed = 325,          -- Kecepatan cruise aktif (bisa diganti live lewat UI)
    ShortHopBoost = 35,        -- Bonus kecepatan untuk lompatan dekat <= 150 studs antar mob/NPC
    HoverHeight = 8,           -- 8 studs: aman dari hit mob & 100% masuk jangkauan FastAttack + M1
    HoverMin = 5,
    HoverMax = 35,
    HoverStep = 5,

    BringMobRadius = 280,      -- Radius tarik lebih luas (tetap aman via cek Network Ownership)
    MaxHitBatch = 16,          -- Hit hingga 16 mob sekaligus per paket RegisterHit
    MaxHitRadius = 58,         -- Batas aman validasi jarak server Blox Fruits (<= 60 studs)
    StuckResyncDelay = 2.2,
    StuckSkipDelay = 5.0,
    StuckBlacklistTime = 6.5,

    -- Global Anti-Stuck Watchdog (Context-Aware) & Survival
    UnstuckLiftAfter = 11.0,    -- Detik macet tanpa progres -> angkat +60 studs & reset cache
    UnstuckRespawnAfter = 24.0, -- Detik masih terjebak (ruang gelap/tembok) -> auto-respawn aman
    UnstuckRespawnCooldown = 30.0,
    SkyPortalCooldown = 25.0,
    Sea3ShortcutCooldown = 15.0,
    LowHpEvadeRatio = 0.25,     -- Evade ke atas saat HP <= 25%
    LowHpRecoverRatio = 0.65,   -- Turun bertarung lagi setelah HP >= 65%

    FastAttack = true,
    BringMob = true,
    AutoHaki = true,
    AutoNextSea = true,

    AttackInterval = 0.08,     -- 12.5Hz FastAttack (bebas throttle/drop paket server Blox Fruits!)
    M1BackupInterval = 0.22,   -- Ayunan M1 cadangan cepat
    HakiInterval = 8.0,
    KenInterval = 12.0,        -- Auto Observation/Instinct Haki (aman jika belum punya)
    StatInterval = 0.9,
    SimRadiusInterval = 0.9,
    QuestProgressPollTTL = 1.2,

    QuestSettleDelay = 0.06,   -- Minimal jeda di NPC agar langsung ambil quest
    QuestVerifyWindow = 0.85,  -- Cepat verifikasi quest (langsung keluar begitu UI muncul)
    MaxQuestTakeRetries = 3,
    QuestCompleteDelay = 0.04, -- Hampir 0 jeda setelah quest selesai -> langsung terbang ke NPC!
    NoMobRecoveryTime = 6.0,

    StartMinimized = false,
    ToggleKey = Enum.KeyCode.RightShift,

    Sea1Portals = {
        WhirlpoolHoverCF   = CFrame.new(3864.6884765625, 18.0, -1926.214111328125),
        WhirlpoolCenterCF  = CFrame.new(3864.6884765625, 5.5, -1926.214111328125),
        WhirlpoolDiveCF    = CFrame.new(3864.6884765625, -2.5, -1926.214111328125),
        FishmanEntranceVec = Vector3.new(61163.8515625, 11.6796875, 1819.7841796875),
        FishmanExitVec     = Vector3.new(3864.6884765625, 6.7370100021362305, -1926.214111328125),
        FishmanExitCF      = CFrame.new(61163.8515625, 11.6796875, 1819.7841796875),
        FishmanXThreshold  = 40000,
        AutoRespawnOnExit  = true,
        SkyUpperInVecs     = {
            Vector3.new(-7894.6201171875, 5545.49169921875, -380.24634619140625),
            Vector3.new(-7894.61767578125, 5547.1416015625, -380.29119873046875),
        },
        SkyUpperOutVec     = Vector3.new(-4607.82275390625, 872.54248046875, -1667.556884765625),
    },

    Sea2Unlock = {
        DetectiveCF   = CFrame.new(4849.29883, 5.65138149, 719.611877),
        DetectiveName = "Military Detective",
        IceDoorCF     = CFrame.new(1347.7124, 37.3751602, -1325.6488),
        IceBossWait   = CFrame.new(1347.7124, 37.3751602, -1325.6488),
        CaptainCF     = CFrame.new(-650.0, 7.5, 1589.0),
        CaptainName   = "Experienced Captain",
        BossName      = "Ice Admiral",
    },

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

    Sea2Portals = {
        CursedShipIn     = Vector3.new(923, 126, 32852),
        CursedShipOut    = Vector3.new(-6509, 83, -133),
        CursedShipDoor   = CFrame.new(-6509, 83, -133),
        CursedShipExitCF = CFrame.new(923, 126, 32852),
    },

    Sea3Portals = {
        CastleOnSea   = Vector3.new(-5075, 314, -3150),
        HydraIsland   = Vector3.new(5749, 611, -276),
        Mansion       = Vector3.new(-12463, 374, -7551),
        SubmergedFrom = CFrame.new(-16269, 25, 1372),
        SubmergedTo   = Vector3.new(10880, -2060, 9200),
    },

    RedeemCodes = {
        "EASTEREXP", "SUB2GAMERROBOT_EXP1", "Sub2Fer999", "Enyu_is_Pro",
        "JCWK", "Starcodeheo", "Magicbus", "kittgaming", "Sub2CaptainMaui",
        "Sub2OfficialNoobie", "TheGreatAce", "Sub2NoobMaster123", "Sub2Daigrock",
        "Axiore", "StrawHatMaine", "TantaiGaming", "Bluxxy",
        "KITT_RESET", "Sub2UncleKizaru", "SUB2GAMERROBOT_RESET1",
        "fudd10_v2", "Fudd10", "Chandler", "Bignews",
    },
}

-- ================= CONSOLIDATED STATE, CONNECTIONS & CACHES =================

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
    CombatLockMob = nil,
    CombatLockHover = Config.HoverHeight,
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

    -- Global Anti-Stuck Watchdog state
    LastProgressAt = os.clock(),
    ProgressAnchorPos = nil,
    UnstuckLiftCount = 0,
    LastUnstuckRespawnAt = 0,

    NextHakiAt = 0,
    NextKenAt = 0,
    NextStatAt = 0,
    DynamicSpeed = Config.TweenSpeed,
    NextSimRadiusAt = 0,
    LastAttackAt = 0,
    LastM1BackupAt = 0,
    LastFishmanRespawnAt = 0,
    LastCursedRespawnAt = 0,
    NextSkyPortalAt = 0,
    NextSea3ShortcutAt = 0,
    SubmergedFailCount = 0,
    SubmergedFallbackActive = false,
    WasBartiloQuestVisible = false,
    Sea2TravelAttempts = 0,
    Sea2DoorAttempts = 0,
    ForceUnstuckRequested = false,
    BusyKeyInteract = false,
    TeleportQueued = false,
    HitMode = 1,
    DirectM1Mode = false,
    NetHitConfirmed = false,
    LastHitModeSwapAt = 0,
    LastVUClickAt = 0,
    NextCombatRetryAt = 0,
    NextNetResolveAt = 0,
    MoveActive = false,

    ActiveTween = nil,
    StabilizerBV = nil,

    CommF = nil,
    CommE = nil,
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
    Noclip = nil, CombatLock = nil, SimRadius = nil, DeathMonitor = nil,
    BringMob = nil, CharAdded = nil, CharDescAdd = nil, CharDescRem = nil,
    UISChanged = nil, UISBegan = nil, Idled = nil, OnTeleport = nil,
}

local UI = {}
local Core = {}

local KnownMeleeNames = {
    ["combat"] = true, ["black leg"] = true, ["dark step"] = true, ["electro"] = true,
    ["water kung fu"] = true, ["dragon breath"] = true, ["dragon claw"] = true,
    ["superhuman"] = true, ["death step"] = true, ["sharkman karate"] = true,
    ["electric claw"] = true, ["dragon talon"] = true, ["godhuman"] = true, ["sanguine art"] = true,
}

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
    if Core.TableContains(Config.PlaceIds.Sea1, pid) then return 1 end
    if Core.TableContains(Config.PlaceIds.Sea2, pid) then return 2 end
    if Core.TableContains(Config.PlaceIds.Sea3, pid) then return 3 end

    local origin = workspace:FindFirstChild("_WorldOrigin")
    local locs = origin and origin:FindFirstChild("Locations")
    local map = workspace:FindFirstChild("Map")
    local function HasLoc(name)
        return (locs and locs:FindFirstChild(name) ~= nil)
            or (map and map:FindFirstChild(name) ~= nil)
    end

    if HasLoc("Kingdom of Rose") or HasLoc("Green Zone") or HasLoc("Graveyard") or HasLoc("Dressrosa") then return 2 end
    if HasLoc("Port Town") or HasLoc("Floating Turtle") or HasLoc("Hydra Island") or HasLoc("Castle on the Sea") then return 3 end
    if HasLoc("Jungle") or HasLoc("Middle Town") or HasLoc("Pirate Starter") or HasLoc("Marine Starter") then return 1 end
    return 0
end

State.CurrentSea = Core.DetectCurrentSea()

function Core.InvalidateSeaProgressCache()
    State.Sea2Cache.fetchedAt = 0
    State.Sea3Cache.fetchedAt = 0
end

function Core.MarkProgress(pos)
    State.LastProgressAt = os.clock()
    State.UnstuckLiftCount = 0
    if pos then State.ProgressAnchorPos = pos end
end

-- Cek cepat apakah game ini Blox Fruits (agar aman ditaruh permanen di folder autoexec executor)
function Core.IsBloxFruitsGame()
    if State.CurrentSea ~= 0 then return true end
    if game.GameId == Config.UniverseId then return true end
    return false
end

-- ================= CONFIG PERSISTENCE & AUTO-EXECUTE ENGINE =================

function Core.SaveConfig()
    if typeof(writefile) ~= "function" then return end
    local activeUrl = (typeof(env.TineHubUrl) == "string" and env.TineHubUrl ~= "") and env.TineHubUrl or Config.AutoExecUrl
    local payload = {
        Team = Config.Team,
        AutoTeam = Config.AutoTeam,
        AutoExecute = Config.AutoExecute,
        AutoExecUrl = activeUrl,
        WeaponType = Config.WeaponType,
        AutoStatsMode = Config.AutoStatsMode,
        SpeedMode = Config.SpeedMode,
        HoverHeight = Config.HoverHeight,
        FastAttack = Config.FastAttack,
        BringMob = Config.BringMob,
        AutoNextSea = Config.AutoNextSea,
        AutoHaki = Config.AutoHaki,
    }
    pcall(function()
        writefile(Config.ConfigFile, HttpService:JSONEncode(payload))
    end)
end

function Core.LoadConfig()
    if typeof(env.TineHubUrl) == "string" and env.TineHubUrl ~= "" then
        Config.AutoExecUrl = env.TineHubUrl
    end
    if typeof(isfile) ~= "function" or typeof(readfile) ~= "function" then return end
    pcall(function()
        if not isfile(Config.ConfigFile) then return end
        local raw = readfile(Config.ConfigFile)
        if not raw or raw == "" then return end
        local data = HttpService:JSONDecode(raw)
        if typeof(data) ~= "table" then return end

        if data.Team == "Pirates" or data.Team == "Marines" then Config.Team = data.Team end
        if typeof(data.AutoTeam) == "boolean" then Config.AutoTeam = data.AutoTeam end
        if typeof(data.AutoExecute) == "boolean" then Config.AutoExecute = data.AutoExecute end
        if (Config.AutoExecUrl == "" or Config.AutoExecUrl == nil) and typeof(data.AutoExecUrl) == "string" and data.AutoExecUrl ~= "" then
            Config.AutoExecUrl = data.AutoExecUrl
        end
        if data.WeaponType == "Melee" or data.WeaponType == "Sword" then Config.WeaponType = data.WeaponType end
        if data.AutoStatsMode == "Melee" or data.AutoStatsMode == "Melee+Def"
            or data.AutoStatsMode == "Sword" or data.AutoStatsMode == "Sword+Def"
            or data.AutoStatsMode == "OFF" then
            Config.AutoStatsMode = data.AutoStatsMode
        end
        if typeof(data.SpeedMode) == "string" and Config.SpeedPresets[data.SpeedMode] then
            Config.SpeedMode = data.SpeedMode
            Config.TweenSpeed = Config.SpeedPresets[data.SpeedMode]
            State.DynamicSpeed = Config.TweenSpeed
        end
        if typeof(data.HoverHeight) == "number" then
            Config.HoverHeight = math.clamp(data.HoverHeight, Config.HoverMin, Config.HoverMax)
            State.CombatLockHover = Config.HoverHeight
        end
        if typeof(data.FastAttack) == "boolean" then Config.FastAttack = data.FastAttack end
        if typeof(data.BringMob) == "boolean" then Config.BringMob = data.BringMob end
        if typeof(data.AutoNextSea) == "boolean" then Config.AutoNextSea = data.AutoNextSea end
        if typeof(data.AutoHaki) == "boolean" then Config.AutoHaki = data.AutoHaki end
    end)
end

function Core.GetQueueTeleportFn()
    if typeof(queue_on_teleport) == "function" then return queue_on_teleport end
    if typeof(queueonteleport) == "function" then return queueonteleport end
    if typeof(syn) == "table" and typeof(syn.queue_on_teleport) == "function" then return syn.queue_on_teleport end
    if typeof(fluxus) == "table" and typeof(fluxus.queue_on_teleport) == "function" then return fluxus.queue_on_teleport end
    return nil
end

function Core.QueueAutoExecute()
    if not Config.AutoExecute or State.TeleportQueued then return false end
    local qFn = Core.GetQueueTeleportFn()
    if not qFn then return false end

    local url = (typeof(env.TineHubUrl) == "string" and env.TineHubUrl ~= "") and env.TineHubUrl or Config.AutoExecUrl
    if typeof(url) ~= "string" or url == "" then
        return false
    end

    State.TeleportQueued = true
    local safeUrl = string.gsub(url, '"', "")
    local payload = string.format(
        'if not game:IsLoaded() then game.Loaded:Wait() end; local e = (typeof(getgenv) == "function" and getgenv()) or _G; e.TineHubUrl = "%s"; for _ = 1, 3 do local ok, s = pcall(function() return game:HttpGet("%s?t=" .. tostring(os.time())) end); if ok and typeof(s) == "string" and #s > 100 then local f = loadstring(s); if f then f(); break end end; task.wait(1.5) end',
        safeUrl, safeUrl
    )
    local ok = pcall(qFn, payload)
    if not ok then
        State.TeleportQueued = false
    end
    return ok
end

function Core.FindTeamSelectUI()
    local pg = LP:FindFirstChild("PlayerGui")
    if not pg then return nil, nil end

    local mainGui = pg:FindFirstChild("Main")
    local choose = mainGui and (mainGui:FindFirstChild("ChooseTeam") or mainGui:FindFirstChild("ChooseTeam", true))
    if choose and choose:IsA("GuiObject") and Core.IsGuiHierarchyVisible(choose) then
        return choose, mainGui
    end

    for _, gui in ipairs(pg:GetChildren()) do
        if gui:IsA("ScreenGui") and gui.Name ~= "TineHub_AutoFarm" and gui.Enabled then
            local ct = gui:FindFirstChild("ChooseTeam", true)
            if ct and ct:IsA("GuiObject") and Core.IsGuiHierarchyVisible(ct) then
                return ct, gui
            end
            -- Fallback universal: deteksi layar yang menampilkan tombol/opsi Marine & Pirate sekaligus
            local hasMarine, hasPirate = false, false
            for _, desc in ipairs(gui:GetDescendants()) do
                if desc:IsA("GuiButton") and desc.Visible and Core.IsGuiHierarchyVisible(desc) then
                    local nLow = string.lower(desc.Name)
                    local tLow = desc:IsA("TextButton") and string.lower(desc.Text or "") or ""
                    if string.find(nLow, "marine", 1, true) or string.find(tLow, "marine", 1, true) then
                        hasMarine = true
                    elseif string.find(nLow, "pirate", 1, true) or string.find(tLow, "pirate", 1, true) then
                        hasPirate = true
                    end
                    if hasMarine and hasPirate then
                        return gui, gui
                    end
                end
            end
        end
    end
    return nil, nil
end

function Core.ClickTeamButtonUI(chooseFrame, teamName)
    if not chooseFrame or not teamName then return false end
    local targetLow = string.lower(teamName)
    local targetBase = (targetLow == "marines") and "marine" or "pirate"

    for _, desc in ipairs(chooseFrame:GetDescendants()) do
        if desc:IsA("GuiButton") and desc.Visible then
            local nLow = string.lower(desc.Name)
            local txtLow = ""
            if desc:IsA("TextButton") then
                txtLow = string.lower(desc.Text or "")
            else
                local lbl = desc:FindFirstChildWhichIsA("TextLabel", true)
                if lbl then txtLow = string.lower(lbl.Text or "") end
            end
            if string.find(nLow, targetBase, 1, true) or string.find(txtLow, targetBase, 1, true) then
                if typeof(firesignal) == "function" then
                    pcall(firesignal, desc.MouseButton1Click)
                    pcall(firesignal, desc.Activated)
                elseif typeof(getconnections) == "function" then
                    pcall(function()
                        for _, conn in ipairs(getconnections(desc.MouseButton1Click)) do
                            if conn and conn.Fire then conn:Fire() end
                        end
                    end)
                end
                return true
            end
        end
    end
    return false
end

-- Deteksi layar pilihan Marine / Pirate saat baru masuk game, lalu otomatis pilih tim & lanjut eksekusi
function Core.WaitAndSelectTeam()
    if LP.Team then return true end

    UI.SetStatus("Waiting Marine/Pirate screen...")
    local startedAt = os.clock()
    local screenDetected = false

    -- Tunggu sampai layar Marine/Pirate muncul (atau 6 detik lewat), lalu terus coba pilih tim tanpa mematikan script!
    while State.Alive and (not LP.Team) do
        local chooseFrame = Core.FindTeamSelectUI()
        if chooseFrame then
            screenDetected = true
        end

        if not Config.AutoTeam then
            UI.SetStatus("Pilih Marine / Pirate untuk mulai...")
            task.wait(0.25)
        elseif screenDetected or (os.clock() - startedAt) >= 6.0 then
            UI.SetStatus("Auto-Select Team: " .. Config.Team .. "...")
            pcall(function()
                if State.CommF then
                    State.CommF:InvokeServer("SetTeam", Config.Team)
                end
            end)
            task.wait(0.35)
            if LP.Team then break end
            if chooseFrame then
                Core.ClickTeamButtonUI(chooseFrame, Config.Team)
            end
            task.wait(0.35)
        else
            task.wait(0.2)
        end
    end

    return LP.Team ~= nil
end

Core.LoadConfig()

-- Jika ditaruh di folder autoexec dan user sedang main game Roblox LAIN (bukan Blox Fruits), keluar diam-diam tanpa UI!
if not Core.IsBloxFruitsGame() then
    local quickDl = os.clock() + 3.0
    while (not Core.IsBloxFruitsGame()) and os.clock() < quickDl do
        task.wait(0.25)
        State.CurrentSea = Core.DetectCurrentSea()
    end
    if not Core.IsBloxFruitsGame() then
        return
    end
end

-- ================= BASIC LIGHTWEIGHT UI (RINGAN UNTUK MOBILE) =================

local Colors = {
    Bg      = Color3.fromRGB(20, 22, 26),
    TopBar  = Color3.fromRGB(32, 36, 44),
    Btn     = Color3.fromRGB(45, 50, 60),
    On      = Color3.fromRGB(36, 134, 72),
    Off     = Color3.fromRGB(62, 66, 76),
    Warn    = Color3.fromRGB(168, 108, 30),
    Stop    = Color3.fromRGB(168, 44, 52),
    Border  = Color3.fromRGB(72, 80, 96),
    Text    = Color3.fromRGB(238, 240, 244),
    SubText = Color3.fromRGB(170, 178, 192),
}

function UI.GetSeaBadgeText()
    if State.CurrentSea == 1 then return "S1" end
    if State.CurrentSea == 2 then return "S2" end
    if State.CurrentSea == 3 then return "S3" end
    return ".."
end

function UI.GetNextSeaLabel()
    if State.CurrentSea == 1 then return "AutoS2" end
    if State.CurrentSea == 2 then return "AutoS3" end
    return "NextSea"
end

function UI.Build()
    local gui = Instance.new("ScreenGui")
    gui.Name = "TineHub_AutoFarm"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 999
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

    local parent
    pcall(function()
        if typeof(gethui) == "function" then parent = gethui() end
    end)
    gui.Parent = parent or LP:WaitForChild("PlayerGui")
    UI.Gui = gui

    local function MakeLabel(pObj, size, pos, text, color, tSize, left)
        local lbl = Instance.new("TextLabel")
        lbl.Size = size
        lbl.Position = pos
        lbl.BackgroundTransparency = 1
        lbl.TextColor3 = color or Colors.Text
        lbl.Font = Enum.Font.SourceSansBold
        lbl.TextSize = tSize or 14
        lbl.TextXAlignment = left and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
        lbl.TextTruncate = Enum.TextTruncate.AtEnd
        lbl.Text = text or ""
        lbl.Parent = pObj
        return lbl
    end

    local function MakeBtn(pObj, size, pos, text, bg)
        local btn = Instance.new("TextButton")
        btn.Size = size
        btn.Position = pos
        btn.BackgroundColor3 = bg or Colors.Btn
        btn.BorderColor3 = Colors.Border
        btn.BorderSizePixel = 1
        btn.TextColor3 = Colors.Text
        btn.Font = Enum.Font.SourceSansBold
        btn.TextSize = 13
        btn.Text = text or ""
        btn.AutoButtonColor = true
        btn.Parent = pObj
        return btn
    end

    local floatBtn = MakeBtn(gui, UDim2.new(0, 80, 0, 26), UDim2.new(0, 10, 0, 62), "TINE [ON]", Colors.On)
    floatBtn.Name = "ToggleHubButton"
    UI.FloatBtn = floatBtn

    local main = Instance.new("Frame")
    main.Name = "MainPanel"
    main.Size = UDim2.new(0, 240, 0, 364)
    main.Position = UDim2.new(0, 10, 0, 92)
    main.BackgroundColor3 = Colors.Bg
    main.BorderColor3 = Colors.Border
    main.BorderSizePixel = 1
    main.Active = true
    main.Visible = State.IsUIOpen
    main.Parent = gui
    UI.Main = main

    local header = Instance.new("Frame")
    header.Size = UDim2.new(1, 0, 0, 24)
    header.BackgroundColor3 = Colors.TopBar
    header.BorderSizePixel = 0
    header.Parent = main
    UI.Header = header

    UI.TitleLabel = MakeLabel(header, UDim2.new(1, -30, 1, 0), UDim2.new(0, 6, 0, 0), "Tine Hub v21F (" .. UI.GetSeaBadgeText() .. ")", Colors.Text, 14, true)
    UI.MinBtn = MakeBtn(header, UDim2.new(0, 24, 0, 24), UDim2.new(1, -24, 0, 0), "_", Colors.Btn)
    UI.MinBtn.BorderSizePixel = 0

    UI.LevelLabel    = MakeLabel(main, UDim2.new(1, -12, 0, 18), UDim2.new(0, 6, 0, 28), "Lv: ...", Colors.Text, 14, true)
    UI.ProgressLabel = MakeLabel(main, UDim2.new(1, -12, 0, 18), UDim2.new(0, 6, 0, 46), "Quest: None (0/0)", Colors.SubText, 13, true)
    UI.StatusLabel   = MakeLabel(main, UDim2.new(1, -12, 0, 18), UDim2.new(0, 6, 0, 64), "Status: Starting...", Color3.fromRGB(160, 220, 255), 13, true)

    UI.HeightMinusBtn = MakeBtn(main, UDim2.new(0, 34, 0, 24), UDim2.new(0, 6, 0, 88), "-", Colors.Btn)
    UI.HeightLabel    = MakeLabel(main, UDim2.new(1, -80, 0, 24), UDim2.new(0, 40, 0, 88), "Hover: 8", Colors.Text, 13, false)
    UI.HeightPlusBtn  = MakeBtn(main, UDim2.new(0, 34, 0, 24), UDim2.new(1, -40, 0, 88), "+", Colors.Btn)

    UI.WeaponBtn   = MakeBtn(main, UDim2.new(0.5, -9, 0, 26), UDim2.new(0, 6, 0, 118), "Wep: " .. Config.WeaponType, Colors.Btn)
    UI.StatsBtn    = MakeBtn(main, UDim2.new(0.5, -9, 0, 26), UDim2.new(0.5, 3, 0, 118), "Stat: " .. Config.AutoStatsMode, Colors.Btn)

    UI.FastAtkBtn  = MakeBtn(main, UDim2.new(0.5, -9, 0, 26), UDim2.new(0, 6, 0, 150), "", Colors.On)
    UI.BringMobBtn = MakeBtn(main, UDim2.new(0.5, -9, 0, 26), UDim2.new(0.5, 3, 0, 150), "", Colors.On)
    UI.NextSeaBtn  = MakeBtn(main, UDim2.new(0.5, -9, 0, 26), UDim2.new(0, 6, 0, 182), "", Colors.On)
    UI.HakiBtn     = MakeBtn(main, UDim2.new(0.5, -9, 0, 26), UDim2.new(0.5, 3, 0, 182), "", Colors.On)

    UI.TeamBtn     = MakeBtn(main, UDim2.new(0.5, -9, 0, 26), UDim2.new(0, 6, 0, 214), "Team: " .. Config.Team, Colors.Btn)
    UI.AutoExecBtn = MakeBtn(main, UDim2.new(0.5, -9, 0, 26), UDim2.new(0.5, 3, 0, 214), "", Colors.On)

    UI.SpeedBtn    = MakeBtn(main, UDim2.new(1, -12, 0, 26), UDim2.new(0, 6, 0, 246), "Speed: " .. Config.SpeedMode .. " (" .. tostring(Config.TweenSpeed) .. ")", Colors.On)

    UI.RedeemBtn   = MakeBtn(main, UDim2.new(0.5, -9, 0, 26), UDim2.new(0, 6, 0, 278), "Redeem Codes", Colors.Btn)
    UI.UnstuckBtn  = MakeBtn(main, UDim2.new(0.5, -9, 0, 26), UDim2.new(0.5, 3, 0, 278), "Unstuck", Colors.Warn)

    UI.ToggleBtn   = MakeBtn(main, UDim2.new(1, -12, 0, 30), UDim2.new(0, 6, 0, 310), "STOP FARM", Colors.Stop)
    UI.FooterLabel = MakeLabel(main, UDim2.new(1, -12, 0, 16), UDim2.new(0, 6, 0, 344), "V21 Final 1-2800 | [RightShift]", Colors.SubText, 12, false)
end

UI.Build()

function UI.RefreshSwitchButtons()
    UI.FastAtkBtn.Text = "FastAtk: " .. (Config.FastAttack and "ON" or "OFF")
    UI.FastAtkBtn.BackgroundColor3 = Config.FastAttack and Colors.On or Colors.Off
    UI.BringMobBtn.Text = "Bring: " .. (Config.BringMob and "ON" or "OFF")
    UI.BringMobBtn.BackgroundColor3 = Config.BringMob and Colors.On or Colors.Off
    UI.NextSeaBtn.Text = UI.GetNextSeaLabel() .. ": " .. (Config.AutoNextSea and "ON" or "OFF")
    UI.NextSeaBtn.BackgroundColor3 = Config.AutoNextSea and Colors.On or Colors.Off
    UI.HakiBtn.Text = "Haki: " .. (Config.AutoHaki and "ON" or "OFF")
    UI.HakiBtn.BackgroundColor3 = Config.AutoHaki and Colors.On or Colors.Off
    UI.TeamBtn.Text = "Team: " .. Config.Team
    UI.AutoExecBtn.Text = "AutoExec: " .. (Config.AutoExecute and "ON" or "OFF")
    UI.AutoExecBtn.BackgroundColor3 = Config.AutoExecute and Colors.On or Colors.Off
    UI.SpeedBtn.Text = "Speed: " .. Config.SpeedMode .. " (" .. tostring(Config.TweenSpeed) .. ")"
    UI.SpeedBtn.BackgroundColor3 = (Config.SpeedMode == "Turbo") and Colors.Warn or ((Config.SpeedMode == "Fast") and Colors.On or Colors.Btn)
end

function UI.SyncToggleVisuals()
    local active = State.Running and State.Alive
    UI.FloatBtn.Text = active and "TINE [ON]" or "TINE [OFF]"
    UI.FloatBtn.BackgroundColor3 = active and Colors.On or Colors.Stop
    UI.ToggleBtn.Text = active and "STOP FARM" or "START FARM"
    UI.ToggleBtn.BackgroundColor3 = active and Colors.Stop or Colors.On
end

function UI.SetHoverHeight(val)
    val = math.clamp(val, Config.HoverMin, Config.HoverMax)
    Config.HoverHeight = val
    State.CombatLockHover = val
    State.SpawnNodesCache = {}
    UI.HeightLabel.Text = "Hover: " .. tostring(math.floor(val + 0.5))
end

function UI.SetUIOpen(open)
    State.IsUIOpen = open
    UI.Main.Visible = open
end

function UI.SetStatus(text) UI.StatusLabel.Text = text end
function UI.SetProgressText(text) UI.ProgressLabel.Text = "Quest: " .. text end

UI.SetHoverHeight(Config.HoverHeight)
UI.RefreshSwitchButtons()
UI.SyncToggleVisuals()

-- ================= CHARACTER, PHYSICS, MOVEMENT & GLOBAL ANTI-STUCK =================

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

function Core.EnableStabilizer(root, travelMode)
    if not root or not root.Parent then return end
    local char = root.Parent
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        pcall(function() if hum.Sit then hum.Sit = false end end)
    end
    if not State.StabilizerBV or State.StabilizerBV.Parent ~= root then
        if State.StabilizerBV then pcall(function() State.StabilizerBV:Destroy() end) end
        local bv = Instance.new("BodyVelocity")
        bv.Name = "TineHubStabilizerBV"
        bv.P = 1250
        bv.Velocity = Vector3.zero
        bv.MaxForce = travelMode and Vector3.new(0, 9e9, 0) or Vector3.new(9e9, 9e9, 9e9)
        bv.Parent = root
        State.StabilizerBV = bv
    else
        State.StabilizerBV.Velocity = Vector3.zero
        State.StabilizerBV.MaxForce = travelMode and Vector3.new(0, 9e9, 0) or Vector3.new(9e9, 9e9, 9e9)
    end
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
            hum.AutoRotate = true
            hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
            hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
        end)
    end
    for _, name in ipairs({ "HumanoidRootPart", "Torso", "UpperTorso", "LowerTorso", "Head" }) do
        local p = char:FindFirstChild(name)
        if p and p:IsA("BasePart") then pcall(function() p.CanCollide = true end) end
    end
end

function Core.CancelMove()
    State.MoveActive = false
    if State.ActiveTween then
        pcall(function() State.ActiveTween:Cancel() end)
        State.ActiveTween = nil
    end
end

function Core.ClearCombatLock()
    State.CombatLockMob = nil
    State.BringAnchorPos = nil
    State.BringTargetName = nil
    State.DirectM1Mode = false
end

function Core.StopFarmWithMessage(msg)
    State.Running = false
    Core.CancelMove()
    Core.ClearCombatLock()
    Core.DisableStabilizer()
    Core.RestoreCharacterPhysics()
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

-- Force-Unstuck: membebaskan avatar yang terjebak di tembok, awan, atau ruang gelap kuil
function Core.PerformUnstuck(forceRespawn)
    local char, hum, root = Core.GetCharacter()
    if not root then return end

    Core.CancelMove()
    Core.ClearCombatLock()
    State.SpawnNodesCache = {}
    State.NoBringMobs = {}
    State.StuckMobBlacklist = {}
    State.CurrentMob = nil

    local now = os.clock()
    if forceRespawn or (State.UnstuckLiftCount >= 2 and (now - State.LastUnstuckRespawnAt) >= Config.UnstuckRespawnCooldown) then
        State.LastUnstuckRespawnAt = now
        State.UnstuckLiftCount = 0
        Core.DisableStabilizer()
        UI.SetStatus("Unstuck: Respawning safely...")
        local oldChar = char
        pcall(function()
            if hum and hum.Health > 0 then hum.Health = 0 elseif oldChar then oldChar:BreakJoints() end
        end)
        local dl = os.clock() + 10.0
        while State.Alive and State.Running and os.clock() < dl do
            local nc, nh, nr = Core.GetCharacter()
            if nc and nc ~= oldChar and nr and nh and nh.Health > 0 then
                task.wait(0.35)
                Core.MarkProgress(nr.Position)
                Core.ResetQuestFSM()
                UI.SetStatus("Unstuck complete!")
                return
            end
            task.wait(0.15)
        end
        return
    end

    -- Escalation 1: Angkat avatar keluar dari atap/awan/tembok ke atas (+60 studs)
    State.UnstuckLiftCount = State.UnstuckLiftCount + 1
    State.LastProgressAt = now
    UI.SetStatus("Unstuck: Lifting clear (#" .. tostring(State.UnstuckLiftCount) .. ")...")
    Core.EnableStabilizer(root, true)
    local liftCF = Core.SafeUprightCF(root.Position + Vector3.new(0, 60, 0))
    local okTw, tw = pcall(function()
        return TweenService:Create(root, TweenInfo.new(0.35, Enum.EasingStyle.Linear), { CFrame = liftCF })
    end)
    if okTw and tw then
        State.ActiveTween = tw
        tw:Play()
        local tEnd = os.clock() + 0.38
        while State.Alive and State.Running and os.clock() < tEnd do
            RunService.Heartbeat:Wait()
        end
        pcall(function() tw:Cancel() end)
        if State.ActiveTween == tw then State.ActiveTween = nil end
    end
    Core.EnableStabilizer(root, false)
end

-- Context-Aware Global Watchdog: tidak pernah salah respawn saat sedang melawan mob/boss atau menunggu boss spawn!
function Core.CheckGlobalUnstuck(root)
    if not root then return false end
    local now = os.clock()
    local curPos = root.Position

    if not State.ProgressAnchorPos then
        State.ProgressAnchorPos = curPos
        State.LastProgressAt = now
        return false
    end

    if (curPos - State.ProgressAnchorPos).Magnitude >= 28 then
        State.ProgressAnchorPos = curPos
        State.LastProgressAt = now
        State.UnstuckLiftCount = 0
        return false
    end

    -- Jika sedang bertarung aktif dan memberikan damage dalam 5 detik terakhir -> BUKAN stuck!
    if State.CurrentMob and State.CurrentMob.Parent and (now - State.TargetTrack.lastDamageAt) < 5.0 then
        State.LastProgressAt = now
        State.UnstuckLiftCount = 0
        return false
    end

    -- Jika sedang menunggu boss respawn di SEA2_QUEST / SEA3_QUEST -> perpanjang batas tunggu agar tidak bunuh diri
    if (State.QuestState == "SEA2_QUEST" or State.QuestState == "SEA3_QUEST") and not State.CurrentMob then
        return false
    end

    local liftWait = (State.QuestState == "FARMING") and (Config.UnstuckLiftAfter + 4.0) or Config.UnstuckLiftAfter
    local idleSec = now - State.LastProgressAt

    if State.UnstuckLiftCount >= 2 and idleSec >= liftWait and (now - State.LastUnstuckRespawnAt) >= Config.UnstuckRespawnCooldown then
        Core.PerformUnstuck(true)
        return true
    elseif idleSec >= Config.UnstuckRespawnAfter and (now - State.LastUnstuckRespawnAt) >= Config.UnstuckRespawnCooldown then
        Core.PerformUnstuck(true)
        return true
    elseif idleSec >= liftWait then
        Core.PerformUnstuck(false)
        return true
    end
    return false
end

-- Auto-Evade Low-HP: jika HP <= 25%, naik aman +85 studs sampai pulih >= 65% (maks 10 detik) agar tidak mati terus-terusan
function Core.EvadeIfLowHP(hum, root)
    if not hum or not root or hum.MaxHealth <= 0 then return false end
    if (hum.Health / hum.MaxHealth) > Config.LowHpEvadeRatio then return false end

    Core.ClearCombatLock()
    Core.CancelMove()
    local safePos = root.Position + Vector3.new(0, 85, 0)
    local safeCF = Core.SafeUprightCF(safePos)
    UI.SetStatus("Low HP! Evading to heal...")

    Core.EnableStabilizer(root, true)
    local okTw, tw = pcall(function()
        return TweenService:Create(root, TweenInfo.new(0.32, Enum.EasingStyle.Linear), { CFrame = safeCF })
    end)
    if okTw and tw then
        State.ActiveTween = tw
        tw:Play()
        local tEnd = os.clock() + 0.34
        while State.Alive and State.Running and os.clock() < tEnd do
            RunService.Heartbeat:Wait()
        end
        pcall(function() tw:Cancel() end)
        if State.ActiveTween == tw then State.ActiveTween = nil end
    end

    local healDeadline = os.clock() + 10.0
    while State.Alive and State.Running and os.clock() < healDeadline do
        local _, curH, curR = Core.GetCharacter()
        if not curR or not curH or curH.Health <= 0 then break end
        Core.EnableStabilizer(curR, false)
        Core.MarkProgress(curR.Position)
        local ratio = curH.MaxHealth > 0 and (curH.Health / curH.MaxHealth) or 1
        UI.SetStatus(string.format("Healing HP: %d%%...", math.floor(ratio * 100)))
        if ratio >= Config.LowHpRecoverRatio then break end
        task.wait(0.25)
    end
    return true
end

function Core.MoveTo(targetCF, cancelCheck, statusLabel, stopDist)
    local _, _, root = Core.GetCharacter()
    if not root then return false end

    local targetPos = targetCF.Position
    local cleanCF = Core.SafeUprightCF(targetPos)
    if not Core.IsValidCFrame(cleanCF) then return false end

    local arriveRadius = stopDist or 5
    local startDist = (root.Position - targetPos).Magnitude
    if startDist <= arriveRadius then
        Core.CancelMove()
        Core.EnableStabilizer(root, false)
        root.CFrame = cleanCF
        return true
    end

    if startDist > 200 then
        Core.RequestStreamNear(targetPos)
    end

    Core.ClearCombatLock()
    Core.CancelMove()
    State.MoveActive = true

    local baseSpeed = math.clamp(State.DynamicSpeed or Config.TweenSpeed, 210, Config.TweenSpeed)
    local speed = (startDist <= 150) and math.min(380, baseSpeed + Config.ShortHopBoost) or baseSpeed
    local hadRubberband = false
    local lastUiAt = 0

    for attempt = 1, 6 do
        local _, _, curRoot = Core.GetCharacter()
        if not curRoot or not State.Alive or not State.Running or not State.MoveActive then
            State.MoveActive = false
            return false
        end

        -- Ocean-Safe Cruise: jika terbang jauh dekat permukaan laut, angkat dulu ke Y=65 agar tidak menyentuh air/pohon
        local p0 = curRoot.Position
        local horiz = Vector3.new(targetPos.X - p0.X, 0, targetPos.Z - p0.Z).Magnitude
        if attempt == 1 and horiz > 650 and p0.Y < 50 and p0.Y > -40 and targetPos.Y > -40 and targetPos.Y < 320 then
            Core.EnableStabilizer(curRoot, true)
            local liftCF = Core.SafeUprightCF(Vector3.new(p0.X, 65, p0.Z))
            local okL, ltw = pcall(function()
                return TweenService:Create(curRoot, TweenInfo.new(0.24, Enum.EasingStyle.Linear), { CFrame = liftCF })
            end)
            if okL and ltw then
                State.ActiveTween = ltw
                ltw:Play()
                local tEnd = os.clock() + 0.26
                while State.Alive and State.Running and State.MoveActive and os.clock() < tEnd do
                    RunService.Heartbeat:Wait()
                end
                pcall(function() ltw:Cancel() end)
                if State.ActiveTween == ltw then State.ActiveTween = nil end
            end
            if not State.Alive or not State.Running or not State.MoveActive then
                State.MoveActive = false
                return false
            end
        end

        local dist0 = (curRoot.Position - targetPos).Magnitude
        if dist0 <= arriveRadius then
            curRoot.CFrame = cleanCF
            Core.EnableStabilizer(curRoot, false)
            State.MoveActive = false
            Core.MarkProgress(curRoot.Position)
            return true
        end

        Core.EnableStabilizer(curRoot, true)
        local duration = math.max(0.06, dist0 / math.max(speed, 120))
        local okTw, tween = pcall(function()
            return TweenService:Create(curRoot, TweenInfo.new(duration, Enum.EasingStyle.Linear), { CFrame = cleanCF })
        end)
        if not okTw or not tween then
            State.MoveActive = false
            return false
        end

        State.ActiveTween = tween
        local finished = false
        local doneConn = tween.Completed:Connect(function() finished = true end)
        tween:Play()

        local minDistSeen = dist0
        local rubberbanded = false
        local stallCheckAt = os.clock()
        local stallCheckDist = dist0
        local deadline = os.clock() + duration + 3.0

        while State.Alive and State.Running and State.MoveActive and not finished do
            local dt = RunService.Heartbeat:Wait()
            local now = os.clock()

            -- Hormati GameplayPaused saat StreamingEnabled memuat pulau baru di mobile agar tween tidak timeout!
            local isPaused = false
            pcall(function() isPaused = LP.GameplayPaused end)
            if isPaused then
                local pad = math.clamp(dt or 0.05, 0.01, 0.5)
                deadline = deadline + pad
                stallCheckAt = stallCheckAt + pad
                State.LastProgressAt = now
            else
                if now >= deadline then break end

                local _, _, rNow = Core.GetCharacter()
                if not rNow or rNow ~= curRoot then
                    if doneConn then doneConn:Disconnect() end
                    pcall(function() tween:Cancel() end)
                    State.ActiveTween = nil
                    State.MoveActive = false
                    return false
                end

                if cancelCheck and cancelCheck() then
                    if doneConn then doneConn:Disconnect() end
                    pcall(function() tween:Cancel() end)
                    State.ActiveTween = nil
                    State.MoveActive = false
                    return false
                end

                local dist = (rNow.Position - targetPos).Magnitude
                if dist <= arriveRadius then
                    finished = true
                    break
                end

                if dist < minDistSeen then
                    minDistSeen = dist
                elseif (dist - minDistSeen) > 45 then
                    rubberbanded = true
                    break
                end

                if (now - stallCheckAt) >= 1.5 then
                    if (stallCheckDist - dist) < 16 and dist > 20 then
                        rubberbanded = true
                        break
                    end
                    Core.MarkProgress(rNow.Position)
                    stallCheckAt = now
                    stallCheckDist = dist
                end

                if statusLabel and (now - lastUiAt) >= 0.25 then
                    lastUiAt = now
                    UI.SetStatus(string.format("%s (%dm)", statusLabel, math.floor(dist)))
                end
            end
        end

        if doneConn then doneConn:Disconnect() end
        pcall(function() tween:Cancel() end)
        if State.ActiveTween == tween then State.ActiveTween = nil end

        if not rubberbanded then break end

        hadRubberband = true
        speed = math.max(205, speed - 35)
        State.DynamicSpeed = math.min(State.DynamicSpeed, speed)
        local _, _, rRec = Core.GetCharacter()
        if rRec and State.Alive and State.Running and State.MoveActive then
            local upCF = Core.SafeUprightCF(rRec.Position + Vector3.new(0, 35, 0))
            local okU, utw = pcall(function()
                return TweenService:Create(rRec, TweenInfo.new(0.22, Enum.EasingStyle.Linear), { CFrame = upCF })
            end)
            if okU and utw then
                State.ActiveTween = utw
                utw:Play()
                local tEnd = os.clock() + 0.24
                while State.Alive and State.Running and State.MoveActive and os.clock() < tEnd do
                    RunService.Heartbeat:Wait()
                end
                pcall(function() utw:Cancel() end)
                if State.ActiveTween == utw then State.ActiveTween = nil end
            end
        end
        task.wait(0.06)
    end

    State.MoveActive = false
    local _, _, endRoot = Core.GetCharacter()
    if endRoot then
        Core.EnableStabilizer(endRoot, false)
        if (endRoot.Position - targetPos).Magnitude <= math.max(arriveRadius + 8, 16) then
            if not hadRubberband and startDist > 150 then
                State.DynamicSpeed = math.min(Config.TweenSpeed, (State.DynamicSpeed or Config.TweenSpeed) + 15)
            end
            Core.MarkProgress(endRoot.Position)
            return true
        end
    end
    return false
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
        {475, 524, "Shanda", "SkyExp1Quest", 2, CFrame.new(-7859.098, 5544.19, -381.476), CFrame.new(-7678.489, 5566.403, -497.215), nil, nil, 9, "Mole"},
        {525, 549, "Royal Squad", "SkyExp2Quest", 1, CFrame.new(-7906.816, 5634.663, -1411.992), CFrame.new(-7624.252, 5658.133, -1467.354), nil, nil, 8, "Sky Quest Giver 2"},
        {550, 624, "Royal Soldier", "SkyExp2Quest", 2, CFrame.new(-7906.816, 5634.663, -1411.992), CFrame.new(-7836.753, 5645.664, -1790.623), nil, nil, 8, "Sky Quest Giver 2"},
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
    if State.CurrentSea == 1 then return Config.MaxLevel.Sea1 end
    if State.CurrentSea == 2 then return Config.MaxLevel.Sea2 end
    if State.CurrentSea == 3 then return Config.MaxLevel.Sea3 end
    return 700
end

function Core.GetStageForLevel(level)
    local stages = SeaDB[State.CurrentSea] or SeaDB[1]
    if not stages or #stages == 0 then return nil end

    -- Jika di Sea 3 Lv 2600+ tetapi Submerged Island belum di-unlock (belum kalahkan Tyrant of the Skies),
    -- fallback otomatis ke Skull Slayer (TikiQuest3) agar farming tetap lancar sampai max level tanpa stuck!
    if State.CurrentSea == 3 and level >= 2600 and State.SubmergedFallbackActive then
        for _, st in ipairs(stages) do
            if st[4] == "TikiQuest3" and st[5] == 2 then
                return st
            end
        end
    end

    for _, st in ipairs(stages) do
        if level >= st[1] and level <= st[2] then return st end
    end
    if level < stages[1][1] then return stages[1] end
    if level > stages[#stages][2] then return stages[#stages] end
    return nil
end

function Core.GetNPCPosition(npc)
    if not npc then return nil end
    local hrp = npc:FindFirstChild("HumanoidRootPart") or npc:FindFirstChild("Torso")
        or npc:FindFirstChild("UpperTorso") or npc:FindFirstChild("Head")
        or npc:FindFirstChildWhichIsA("BasePart")
    return (hrp and hrp:IsA("BasePart")) and hrp.Position or nil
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
                if dy <= 600 and dist <= 1500 then
                    local nLow = string.lower(npc.Name)
                    if targetLow and nLow == targetLow then
                        if dist < bestExactDist then
                            bestExactDist = dist
                            bestExactPos = pos
                        end
                    elseif targetLow and (string.find(nLow, targetLow, 1, true) or string.find(nLow, "quest", 1, true)) then
                        if dist <= 320 and dist < bestFuzzyDist then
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
            UI.RedeemBtn.Text = string.format("%d/%d", i, total)
            UI.SetStatus("Redeem: " .. code)
            local ok, res = pcall(function() return remote:InvokeServer(code) end)
            if ok and res then
                local low = string.lower(tostring(res))
                if string.find(low, "success", 1, true) or string.find(low, "redeem", 1, true) then
                    okCount = okCount + 1
                end
            end
            task.wait(0.25)
        end

        if State.Alive then
            UI.RedeemBtn.Text = "Done(" .. tostring(okCount) .. ")"
            UI.SetStatus(string.format("Redeem selesai (%d/%d)", okCount, total))
            task.wait(2.0)
            if State.Alive then UI.RedeemBtn.Text = "Redeem Codes" end
        end
        State.IsRedeemingCodes = false
    end)
end

function Core.ProcessAutoStats()
    if not State.CommF or Config.AutoStatsMode == "OFF" then return end
    if os.clock() < State.NextStatAt then return end
    State.NextStatAt = os.clock() + Config.StatInterval

    local data = LP:FindFirstChild("Data")
    if not data then return end
    local pointsObj = data:FindFirstChild("Points")
    local statsFolder = data:FindFirstChild("Stats")
    local pts = pointsObj and pointsObj.Value or 0
    if pts <= 0 or not statsFolder then return end

    local mode = Config.AutoStatsMode
    local isBalanced = (mode == "Melee+Def" or mode == "Sword+Def")
    local primaryName = (mode == "Sword" or mode == "Sword+Def") and "Sword" or "Melee"

    local pStat = statsFolder:FindFirstChild(primaryName)
    local pLvObj = pStat and pStat:FindFirstChild("Level")
    local pLv = pLvObj and pLvObj.Value or 0

    local dStat = statsFolder:FindFirstChild("Defense")
    local dLvObj = dStat and dStat:FindFirstChild("Level")
    local dLv = dLvObj and dLvObj.Value or 0

    local targetStat = primaryName
    if isBalanced then
        -- Jaga rasio sehat 2:1 (Senjata : Defense) agar HP tidak mentok 100 di Sea 1/2/3
        if dLv < Config.MaxStatLevel and (pLv >= Config.MaxStatLevel or (dLv * 2) < pLv) then
            targetStat = "Defense"
        end
    elseif pLv >= Config.MaxStatLevel then
        if dLv < Config.MaxStatLevel then
            targetStat = "Defense"
        else
            return
        end
    end

    task.spawn(function()
        pcall(function() State.CommF:InvokeServer("AddPoint", targetStat, pts) end)
    end)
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
    for mobObj in pairs(State.EngagedMobs) do
        if not mobObj.Parent then State.EngagedMobs[mobObj] = nil end
    end
end

function Core.IsMobBlacklisted(mob)
    local exp = State.StuckMobBlacklist[mob]
    if not exp then return false end
    if os.clock() >= exp then State.StuckMobBlacklist[mob] = nil; return false end
    return true
end

function Core.IsMobNoBring(mob)
    local exp = State.NoBringMobs[mob]
    if not exp then return false end
    if os.clock() >= exp then State.NoBringMobs[mob] = nil; return false end
    return true
end

function Core.IsNetworkOwnerSafe(part)
    if not part or not part.Parent then return false end
    if typeof(isnetworkowner) == "function" then
        local ok, owned = pcall(isnetworkowner, part)
        if ok then return owned == true end
    end
    local okAge, age = pcall(function() return part.ReceiveAge end)
    if okAge and typeof(age) == "number" then return age == 0 end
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
    if State.NetHitConfirmed then
        State.DirectM1Mode = false
    end
end

-- Turbo Cluster Targeting: pilih gerombolan mob terpadat terdekat agar BringMob langsung menumpuk 4-6 mob sekaligus!
function Core.FindNearestMob(mobName, root)
    local enemies = workspace:FindFirstChild("Enemies")
    if not enemies or not root then return nil end
    Core.PruneMobWatchTables()

    local aliveList = {}
    local rootPos = root.Position

    for _, mob in ipairs(enemies:GetChildren()) do
        if Core.NameMatches(mob.Name, mobName) and not Core.IsMobBlacklisted(mob) then
            local mobHum = mob:FindFirstChildOfClass("Humanoid")
            local mobRoot = mob:FindFirstChild("HumanoidRootPart")
            if mobHum and mobRoot and mobHum.Health > 0 then
                local pos = mobRoot.Position
                local dist = (rootPos - pos).Magnitude
                -- Jika ada mob persis di tumpukan bawah avatar (<= 28 studs), langsung sikat tanpa pindah!
                if dist <= 28 then
                    return mob
                end
                table.insert(aliveList, {
                    mob = mob,
                    pos = pos,
                    dist = dist,
                    owned = Core.IsNetworkOwnerSafe(mobRoot),
                })
            end
        end
    end

    local count = #aliveList
    if count == 0 then
        -- Jika ada mob hidup tapi semuanya ter-blacklist, bersihkan blacklist segera agar tidak bengong!
        local cleared = false
        for _, mob in ipairs(enemies:GetChildren()) do
            if Core.NameMatches(mob.Name, mobName) and Core.IsMobBlacklisted(mob) then
                local mh = mob:FindFirstChildOfClass("Humanoid")
                if mh and mh.Health > 0 then
                    State.StuckMobBlacklist[mob] = nil
                    cleared = true
                end
            end
        end
        if cleared then
            for _, mob in ipairs(enemies:GetChildren()) do
                if Core.NameMatches(mob.Name, mobName) then
                    local mh = mob:FindFirstChildOfClass("Humanoid")
                    local mr = mob:FindFirstChild("HumanoidRootPart")
                    if mh and mr and mh.Health > 0 then
                        return mob
                    end
                end
            end
        end
        return nil
    end
    if count == 1 then return aliveList[1].mob end

    local bestMob = nil
    local bestScore = math.huge
    local clusterRad = Config.BringMobRadius

    for i = 1, count do
        local a = aliveList[i]
        local neighbors = 0
        if Config.BringMob then
            for j = 1, count do
                if i ~= j and (a.pos - aliveList[j].pos).Magnitude <= clusterRad then
                    neighbors = neighbors + 1
                end
            end
        end
        -- Skor lebih kecil = lebih diprioritaskan: setiap ekstra mob dalam radius BringMob memberi bonus 75 studs
        local score = a.dist - (neighbors * 75) - (a.owned and 60 or 0)
        if score < bestScore then
            bestScore = score
            bestMob = a.mob
        end
    end

    return bestMob
end

-- Instant Pile-Chain: begitu mob utama mati, langsung pindah ke mob hidup berikutnya di tumpukan yang sama (0ms jeda!)
function Core.FindNextMobInPile(mobName, root, maxDist)
    local enemies = workspace:FindFirstChild("Enemies")
    if not enemies or not root or not mobName then return nil end
    local limit = maxDist or 35
    local rootPos = root.Position
    local bestMob, bestDist = nil, limit
    for _, mob in ipairs(enemies:GetChildren()) do
        if Core.NameMatches(mob.Name, mobName) and not Core.IsMobBlacklisted(mob) then
            local mh = mob:FindFirstChildOfClass("Humanoid")
            local mr = mob:FindFirstChild("HumanoidRootPart")
            if mh and mr and mh.Health > 0 then
                local d = (rootPos - mr.Position).Magnitude
                if d < bestDist then
                    bestDist = d
                    bestMob = mob
                end
            end
        end
    end
    return bestMob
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
                            if dist > 1.4 then mobRoot.CFrame = anchorCF end
                            mobRoot.CanCollide = false
                            mobRoot.AssemblyLinearVelocity = Vector3.zero
                            mobRoot.AssemblyAngularVelocity = Vector3.zero
                            if mobHum.WalkSpeed ~= 0 then
                                mobHum.WalkSpeed = 0
                                mobHum.JumpPower = 0
                            end
                        end)
                    elseif mobHum.WalkSpeed == 0 then
                        pcall(function() mobHum.WalkSpeed = 16; mobHum.JumpPower = 50 end)
                    end
                end
            end
        end
    end
end

function Core.GetSpawnNodes(stage)
    local key = tostring(State.CurrentSea) .. "_" .. stage[3]
    if State.SpawnNodesCache[key] then return State.SpawnNodesCache[key] end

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
                    liveFound = liveFound + 1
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

-- ================= QUEST UI DETECTOR (TRANSLATION-SAFE) =================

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
    if titleLabel and titleLabel:IsA("TextLabel") and string.match(titleLabel.Text or "", "%S") then
        return true
    end
    for _, desc in ipairs(qFrame:GetDescendants()) do
        if desc:IsA("TextLabel") and desc.Visible and string.match(desc.Text or "", "%d+%s*/%s*%d+") then
            return true
        end
    end
    return false
end

function Core.FindActiveQuestFrame()
    local playerGui = LP:FindFirstChild("PlayerGui")
    if not playerGui then return nil end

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
        if #candidateTexts >= 2 then
            local c2, r2 = string.match(candidateTexts[2], "(%d+)%s*/%s*(%d+)")
            if c2 and r2 and tonumber(r2) and tonumber(r2) > 0 then
                return true, candidateTexts[2], tonumber(c2) or 0, tonumber(r2), true, true
            end
        end
    end

    for _, desc in ipairs(questFrame:GetDescendants()) do
        if desc:IsA("TextLabel") and desc.Visible then
            local txt = desc.Text or ""
            local lower = string.lower(txt)
            if txt ~= ""
                and not string.find(lower, "reward", 1, true)
                and not string.find(lower, "hadiah", 1, true)
                and not string.find(lower, "uang", 1, true)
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

    return true, table.concat(candidateTexts, " "), (cur or State.LocalKillCount), (req or defaultReq), (cur ~= nil), (req ~= nil)
end

function Core.QuestTitleMatchesMob(questTitleText, mobName)
    if not questTitleText or questTitleText == "" or not mobName then return false end
    local titleLow = Core.NormalizeMobText(questTitleText)
    local mobLow = Core.NormalizeMobText(mobName)
    if string.find(titleLow, mobLow, 1, true) then return true end

    local variants = {}
    if string.sub(mobLow, -3) == "man" then table.insert(variants, string.sub(mobLow, 1, -4) .. "men") end
    if string.sub(mobLow, -1) == "y" then table.insert(variants, string.sub(mobLow, 1, -2) .. "ies") end
    if string.sub(mobLow, -5) == "thief" then table.insert(variants, string.sub(mobLow, 1, -6) .. "thieves") end
    if string.find(mobLow, "posessed", 1, true) then
        local fixed = string.gsub(mobLow, "posessed", "possessed")
        table.insert(variants, fixed)
        if string.sub(fixed, -1) == "y" then table.insert(variants, string.sub(fixed, 1, -2) .. "ies") end
    end

    for _, v in ipairs(variants) do
        if string.find(titleLow, v, 1, true) then return true end
    end
    return false
end

function Core.IsDifferentSeaQuest(questTitleText, expectedMobName)
    if not questTitleText or questTitleText == "" or not expectedMobName then return false end
    if Core.QuestTitleMatchesMob(questTitleText, expectedMobName) then return false end
    local stages = SeaDB[State.CurrentSea]
    if not stages then return false end
    for _, st in ipairs(stages) do
        if st[3] ~= expectedMobName and Core.QuestTitleMatchesMob(questTitleText, st[3]) then
            return true
        end
    end
    return false
end

function Core.ResetQuestFSM()
    State.QuestState = "IDLE"
    State.LockedStage = nil
    State.CurrentMob = nil
    Core.ClearCombatLock()
    Core.ResetTargetTrack(nil, 0)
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
    State.BusyKeyInteract = false
    State.DirectM1Mode = false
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
            Core.ClearCombatLock()
            Core.DisableStabilizer()
            State.CurrentMob = nil
            State.BusyKeyInteract = false
            State.DirectM1Mode = false
            Core.ResetTargetTrack(nil, 0)
            Core.BindCharacterPartsCache(newChar)
            Core.MarkProgress(nil)
        end)
    end

    if not Conn.Noclip then
        Conn.Noclip = RunService.Stepped:Connect(function()
            if not State.Running or not State.Alive then return end
            local char = LP.Character
            if not char then return end
            if char ~= State.CachedChar then Core.BindCharacterPartsCache(char) end

            local hum = char:FindFirstChildOfClass("Humanoid")
            local root = char:FindFirstChild("HumanoidRootPart")
            if hum then
                pcall(function()
                    if hum.Sit then hum.Sit = false end
                    hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
                    hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
                end)
            end
            if root and (State.MoveActive or State.CombatLockMob) then
                pcall(function()
                    root.AssemblyLinearVelocity = Vector3.zero
                    root.AssemblyAngularVelocity = Vector3.zero
                end)
            end
            for part in pairs(State.CachedCharParts) do
                if part.Parent and part.CanCollide then part.CanCollide = false end
            end
        end)
    end

    if not Conn.CombatLock then
        Conn.CombatLock = RunService.Heartbeat:Connect(function(dt)
            if not State.Running or not State.Alive or State.MoveActive then return end
            local mob = State.CombatLockMob
            if not mob or not mob.Parent then State.CombatLockMob = nil; return end

            local _, _, root = Core.GetCharacter()
            local mobRoot = mob:FindFirstChild("HumanoidRootPart")
            local mobHum = mob:FindFirstChildOfClass("Humanoid")
            if not root then
                State.CombatLockMob = nil
                return
            end
            if not mobRoot or not mobHum or mobHum.Health <= 0 then
                -- Instant Pile-Chain: langsung kunci mob hidup berikutnya di tumpukan yang sama tanpa tunggu loop utama!
                local nextMob = State.BringTargetName and Core.FindNextMobInPile(State.BringTargetName, root, 36) or nil
                if nextMob then
                    State.CurrentMob = nextMob
                    State.CombatLockMob = nextMob
                    State.EngagedMobs[nextMob] = true
                    local nmh = nextMob:FindFirstChildOfClass("Humanoid")
                    Core.ResetTargetTrack(nextMob, nmh and nmh.Health or 0)
                    mob = nextMob
                    mobRoot = mob:FindFirstChild("HumanoidRootPart")
                    mobHum = nmh
                    if not mobRoot or not mobHum or mobHum.Health <= 0 then
                        State.CombatLockMob = nil
                        return
                    end
                else
                    State.CombatLockMob = nil
                    return
                end
            end

            local mobPos = mobRoot.Position
            local extraY = math.max(0, (mobRoot.Size.Y - 2) * 0.5)

            -- Anti-Drift Anchor: hanya pakai BringAnchorPos jika mob benar-benar dekat anchor (<= 14 studs) & network-owned!
            -- Jika mob belum network-owned atau berjalan menjauh, langsung ikuti mobPos agar avatar TIDAK pernah melayang di spot kosong!
            local anchorPos = mobPos
            if State.BringTargetName and not Core.IsMobNoBring(mob) then
                if State.BringAnchorPos and Core.IsNetworkOwnerSafe(mobRoot) and (mobPos - State.BringAnchorPos).Magnitude <= 14 then
                    anchorPos = State.BringAnchorPos
                else
                    State.BringAnchorPos = mobPos
                    anchorPos = mobPos
                end
            end

            local lockPos
            local targetCF
            if State.DirectM1Mode then
                -- Mode Kontak M1 Langsung: turun tepat di depan mob sambil menghadap mob agar pukulan M1 biasa 100% masuk hitbox!
                lockPos = Vector3.new(anchorPos.X, anchorPos.Y + 2.0 + (extraY * 0.5), anchorPos.Z + 4.2)
                targetCF = CFrame.lookAt(lockPos, Vector3.new(anchorPos.X, anchorPos.Y + 1.5, anchorPos.Z))
            else
                lockPos = Vector3.new(anchorPos.X, anchorPos.Y + State.CombatLockHover + extraY, anchorPos.Z)
                targetCF = Core.SafeUprightCF(lockPos)
            end

            local dist = (root.Position - lockPos).Magnitude
            if dist > 52 then State.CombatLockMob = nil; return end

            Core.EnableStabilizer(root, false)
            if dist <= 2.5 then
                root.CFrame = targetCF
            else
                root.CFrame = root.CFrame:Lerp(targetCF, math.clamp((dt or 0.016) * 20, 0.15, 1))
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
            if not State.Running or not State.Alive or not Config.BringMob or State.MoveActive then return end
            if not State.BringAnchorPos or not State.BringTargetName then return end
            if not State.CombatLockMob and (not State.CurrentMob or not State.CurrentMob.Parent) then
                State.BringAnchorPos = nil
                return
            end
            local activeMob = (State.CurrentMob and State.CurrentMob.Parent) and State.CurrentMob or State.CombatLockMob
            local mh = activeMob and activeMob:FindFirstChildOfClass("Humanoid") or nil
            if not mh or mh.Health <= 0 then
                -- Jangan hapus BringAnchorPos dulu jika masih ada mob hidup di tumpukan (CombatLock akan Instant Pile-Chain)
                local _, _, r = Core.GetCharacter()
                if not r or not Core.FindNextMobInPile(State.BringTargetName, r, 36) then
                    State.BringAnchorPos = nil
                end
                return
            end
            Core.BringNearbyMobs(State.BringTargetName, State.BringAnchorPos)
        end)
    end

    if not Conn.DeathMonitor then
        Conn.DeathMonitor = RunService.Heartbeat:Connect(function()
            if not State.Running or not State.Alive or State.QuestState ~= "FARMING" or not State.LockedStage then return end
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
                        if State.EngagedMobs[mob] or (root.Position - mr.Position).Magnitude <= (Config.HoverHeight + 45) then
                            State.CountedDeadMobs[mob] = true
                            State.EngagedMobs[mob] = nil
                            State.LocalKillCount = State.LocalKillCount + 1
                            Core.MarkProgress(root.Position)
                        end
                    end
                end
            end
        end)
    end
end

function Core.StopBackgroundServices()
    for _, key in ipairs({ "CharAdded", "CharDescAdd", "CharDescRem", "Noclip", "CombatLock", "SimRadius", "BringMob", "DeathMonitor" }) do
        if Conn[key] then Conn[key]:Disconnect(); Conn[key] = nil end
    end
    State.CachedChar = nil
    State.CachedCharParts = {}
end

-- ================= WEAPON & MULTI-LAYER ATTACK ENGINE =================

function Core.ResolveNetAttackRemotes()
    if State.NetRegisterAttack and State.NetRegisterAttack.Parent and State.NetRegisterHit and State.NetRegisterHit.Parent then
        return State.NetRegisterAttack, State.NetRegisterHit
    end
    local now = os.clock()
    if now < State.NextNetResolveAt then return State.NetRegisterAttack, State.NetRegisterHit end
    State.NextNetResolveAt = now + 2.0
    pcall(function()
        local modules = RS:FindFirstChild("Modules")
        local net = modules and modules:FindFirstChild("Net")
        if net then
            State.NetRegisterAttack = net:FindFirstChild("RE/RegisterAttack") or net:FindFirstChild("RegisterAttack")
            State.NetRegisterHit = net:FindFirstChild("RE/RegisterHit") or net:FindFirstChild("RegisterHit")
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
                if upvals and upvals[2] then State.CombatController = upvals[2] end
            end
        end)
    end
    return State.CombatController
end

function Core.EquipToolByName(char, hum, toolName)
    if not char or not hum or not toolName then return nil end
    local eq = char:FindFirstChild(toolName)
    if eq and eq:IsA("Tool") then return eq end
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
    local tip = tool.ToolTip or ""
    if tip == category then return true end
    if tool:GetAttribute("WeaponType") == category then return true end
    if category == "Melee" and (tip == "Fighting Style" or KnownMeleeNames[string.lower(tool.Name)]) then
        return true
    end
    return false
end

function Core.EquipWeapon(char, hum)
    if not char or not hum then return nil end
    local eq = char:FindFirstChildOfClass("Tool")
    if eq and Core.ToolMatchesCategory(eq, Config.WeaponType) then return eq end

    local bp = LP:FindFirstChild("Backpack")
    if bp then
        for _, tool in ipairs(bp:GetChildren()) do
            if Core.ToolMatchesCategory(tool, Config.WeaponType) then
                pcall(function() hum:EquipTool(tool) end)
                return tool
            end
        end
        -- Fallback aman: jika kategori yang dipilih belum dimiliki (misal pilih Sword tapi belum punya pedang),
        -- atau Melee memakai nama Fighting Style baru, otomatis equip Melee agar tidak pernah berhenti memukul!
        if eq and Core.ToolMatchesCategory(eq, "Melee") then return eq end
        for _, tool in ipairs(bp:GetChildren()) do
            if Core.ToolMatchesCategory(tool, "Melee") then
                pcall(function() hum:EquipTool(tool) end)
                return tool
            end
        end
        for _, tool in ipairs(bp:GetChildren()) do
            if tool:IsA("Tool") then
                local tip = tool.ToolTip or ""
                if tip ~= "Blox Fruit" and tip ~= "Gun" and tool.Name ~= "Key" then
                    pcall(function() hum:EquipTool(tool) end)
                    return tool
                end
            end
        end
    end
    if eq and eq.Name ~= "Key" and (eq.ToolTip or "") ~= "Blox Fruit" and (eq.ToolTip or "") ~= "Gun" then
        return eq
    end
    return nil
end

function Core.EnableHaki(char)
    if not Config.AutoHaki or not char then return end
    local now = os.clock()
    if State.CommF and (not char:FindFirstChild("HasBuso")) and (not char:GetAttribute("HasBuso")) and now >= State.NextHakiAt then
        State.NextHakiAt = now + Config.HakiInterval
        task.spawn(function() pcall(function() State.CommF:InvokeServer("Buso") end) end)
    end
    if State.CommE and now >= State.NextKenAt then
        State.NextKenAt = now + Config.KenInterval
        task.spawn(function() pcall(function() State.CommE:FireServer("Ken", true) end) end)
    end
end

-- Pilih body-part yang valid untuk server Blox Fruits RE/RegisterHit (Head / RightLowerLeg / UpperTorso, BUKAN HumanoidRootPart!)
function Core.GetValidHitPart(mob)
    if not mob then return nil end
    local p = mob:FindFirstChild("Head")
        or mob:FindFirstChild("RightLowerLeg")
        or mob:FindFirstChild("UpperTorso")
        or mob:FindFirstChild("LeftLowerLeg")
        or mob:FindFirstChild("Torso")
        or mob:FindFirstChild("HumanoidRootPart")
    return (p and p:IsA("BasePart")) and p or nil
end

function Core.GetBladeHits(root, maxRadius, priorityMob)
    local candidates = {}
    local enemies = workspace:FindFirstChild("Enemies")
    if not enemies or not root then return {} end

    -- Batasi ketat <= 58 studs agar server Blox Fruits TIDAK pernah menolak seluruh batch RegisterHit!
    local limit = math.min(maxRadius or 55, Config.MaxHitRadius or 58)
    local rootPos = root.Position
    for _, mob in ipairs(enemies:GetChildren()) do
        if not Core.IsMobBlacklisted(mob) or mob == priorityMob then
            local mobHum = mob:FindFirstChildOfClass("Humanoid")
            local mobRoot = mob:FindFirstChild("HumanoidRootPart")
            if mobHum and mobRoot and mobHum.Health > 0 then
                local hitPart = Core.GetValidHitPart(mob)
                if hitPart then
                    local dist = (rootPos - hitPart.Position).Magnitude
                    if dist <= limit then
                        local owned = Core.IsNetworkOwnerSafe(mobRoot)
                        table.insert(candidates, {
                            mob = mob, part = hitPart, dist = dist,
                            prio = (mob == priorityMob) and 0 or (owned and 1 or 2),
                        })
                    end
                end
            end
        end
    end

    table.sort(candidates, function(a, b)
        if a.prio ~= b.prio then return a.prio < b.prio end
        return a.dist < b.dist
    end)

    local targets = {}
    for i = 1, math.min(#candidates, Config.MaxHitBatch or 16) do
        table.insert(targets, { candidates[i].mob, candidates[i].part })
    end
    return targets
end

function Core.MakeAttackSessionId()
    local uidStr = tostring(LP.UserId)
    local prefix = (#uidStr >= 4) and string.sub(uidStr, 2, 4) or uidStr
    local coStr = tostring(coroutine.running())
    local suffix = (#coStr >= 15) and string.sub(coStr, 11, 15) or string.sub(coStr, -5)
    return prefix .. suffix
end

function Core.FireAttackOnce(char, root, weapon, forceFallback)
    local now = os.clock()
    local minGap = Config.FastAttack and Config.AttackInterval or 0.22
    if now - State.LastAttackAt < minGap then return end

    -- Pastikan senjata BENAR-BENAR sudah terpegang di dalam Character sebelum mengirim paket attack!
    if not weapon or weapon.Parent ~= char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then
            if weapon and weapon.Parent == LP:FindFirstChild("Backpack") then
                pcall(function() hum:EquipTool(weapon) end)
            else
                Core.EquipWeapon(char, hum)
            end
        end
        return
    end

    State.LastAttackAt = now

    -- Jika selama >= 0.65 detik belum ada damage masuk, rotasi otomatis HitMode (1 <-> 2)
    if forceFallback and (now - State.LastHitModeSwapAt) >= 0.65 then
        State.LastHitModeSwapAt = now
        State.HitMode = (State.HitMode == 1) and 2 or 1
    end

    local hitFired = false
    local regAtk, regHit = Core.ResolveNetAttackRemotes()

    if Config.FastAttack and regAtk and regHit then
        pcall(function()
            local hits = Core.GetBladeHits(root, math.min(Config.HoverHeight + 45, Config.MaxHitRadius), State.CurrentMob)
            if #hits > 0 then
                for _, entry in ipairs(hits) do State.EngagedMobs[entry[1]] = true end
                local primaryPart = hits[1][2]
                local others = {}
                for i = 1, #hits do
                    table.insert(others, hits[i])
                end
                regAtk:FireServer(0)
                if State.HitMode == 2 then
                    local sid = Core.MakeAttackSessionId()
                    regHit:FireServer(primaryPart, others, nil, sid)
                else
                    regHit:FireServer(primaryPart, others)
                end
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
                ac.hitboxMagnitude = math.min(Config.HoverHeight + 45, Config.MaxHitRadius)
                if typeof(ac.attack) == "function" then
                    ac:attack()
                end
            end)
        end
    end

    -- Cadangan M1 asli (selalu aktif saat DirectM1Mode, forceFallback, atau interval M1Backup)
    if (not hitFired) or forceFallback or State.DirectM1Mode or ((now - State.LastM1BackupAt) >= Config.M1BackupInterval) then
        State.LastM1BackupAt = now
        if weapon and weapon.Parent == char then pcall(function() weapon:Activate() end) end
        if (now - State.LastVUClickAt) >= 0.15 then
            State.LastVUClickAt = now
            pcall(function()
                VU:CaptureController()
                VU:ClickButton1(Vector2.zero)
            end)
        end
    end
end

function Core.FightSingleTarget(targetName, waitCF, allowBring, statusPrefix, char, hum, root)
    if Core.EvadeIfLowHP(hum, root) then return false end
    Core.EnableHaki(char)
    local weapon = Core.EquipWeapon(char, hum)
    local mob = Core.FindNearestMob(targetName, root)

    if not mob then
        if State.CurrentMob then Core.InvalidateSeaProgressCache() end
        State.CurrentMob = nil
        Core.ClearCombatLock()
        Core.ResetTargetTrack(nil, 0)
        UI.SetStatus(statusPrefix .. "Waiting " .. targetName .. "...")
        if waitCF then
            Core.MoveTo(waitCF, function()
                local _, _, r = Core.GetCharacter()
                return not State.Running or not State.Alive or (r and Core.FindNearestMob(targetName, r) ~= nil)
            end, statusPrefix .. "To " .. targetName, 8)
        end
        return false
    end

    State.CurrentMob = mob
    State.EngagedMobs[mob] = true
    local mobRoot = mob:FindFirstChild("HumanoidRootPart")
    local mobHum = mob:FindFirstChildOfClass("Humanoid")
    if not mobRoot or not mobHum or mobHum.Health <= 0 then
        State.CurrentMob = nil
        Core.ClearCombatLock()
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
        if not State.DirectM1Mode then
            State.NetHitConfirmed = true
        end
        Core.MarkProgress(root.Position)
    end

    local noDmg = os.clock() - State.TargetTrack.lastDamageAt
    -- Jika >= 0.9 detik tanpa damage, aktifkan DirectM1Mode agar avatar turun tepat di depan mob menghadap mob
    if noDmg >= 0.9 then
        State.DirectM1Mode = true
    end

    local activeHover = (State.TargetTrack.resyncTried or noDmg >= 0.8) and math.min(Config.HoverHeight, 6) or Config.HoverHeight
    local mobPos = mobRoot.Position
    local stableAnchor = (State.CombatLockMob == mob and State.BringAnchorPos and Core.IsNetworkOwnerSafe(mobRoot) and (mobPos - State.BringAnchorPos).Magnitude <= 14)
        and State.BringAnchorPos or mobPos
    local hoverPos = State.DirectM1Mode
        and Vector3.new(stableAnchor.X, stableAnchor.Y + 2.0, stableAnchor.Z + 4.2)
        or Vector3.new(stableAnchor.X, stableAnchor.Y + activeHover, stableAnchor.Z)

    if (root.Position - hoverPos).Magnitude > 26 then
        Core.ClearCombatLock()
        Core.MoveTo(Core.SafeUprightCF(hoverPos), function()
            if not State.Running or not State.Alive then return true end
            if not mob.Parent or mobHum.Health <= 0 or Core.IsMobBlacklisted(mob) then return true end
            local _, _, r = Core.GetCharacter()
            return r and (r.Position - Vector3.new(mobRoot.Position.X, mobRoot.Position.Y + activeHover, mobRoot.Position.Z)).Magnitude <= 12
        end, statusPrefix .. "To " .. targetName, 6)
        State.TargetTrack.lastDamageAt = os.clock()
    end

    char, hum, root = Core.GetCharacter()
    if not root or not mob.Parent or mobHum.Health <= 0 then
        State.CurrentMob = nil; Core.ClearCombatLock(); Core.ResetTargetTrack(nil, 0); Core.InvalidateSeaProgressCache()
        return false
    end

    noDmg = os.clock() - State.TargetTrack.lastDamageAt
    if not State.TargetTrack.resyncTried and noDmg >= Config.StuckResyncDelay then
        State.TargetTrack.resyncTried = true
        State.BringAnchorPos = nil
        if allowBring then Core.ReleaseMobPhysics(mob, 6.0) end
        UI.SetStatus(statusPrefix .. "Resync " .. targetName)
        task.wait(0.2)
        return false
    end
    if allowBring and State.TargetTrack.resyncTried and noDmg >= Config.StuckSkipDelay then
        Core.ReleaseMobPhysics(mob, Config.StuckBlacklistTime)
        State.StuckMobBlacklist[mob] = os.clock() + Config.StuckBlacklistTime
        State.CurrentMob = nil; Core.ClearCombatLock(); Core.ResetTargetTrack(nil, 0)
        return false
    end

    State.CombatLockHover = activeHover
    State.CombatLockMob = mob
    if allowBring and not Core.IsMobNoBring(mob) then
        State.BringTargetName = targetName
        if (not State.BringAnchorPos) or (not Core.IsNetworkOwnerSafe(mobRoot)) or (mobRoot.Position - State.BringAnchorPos).Magnitude > 14 then
            State.BringAnchorPos = mobRoot.Position
        end
    else
        State.BringTargetName = nil
        State.BringAnchorPos = nil
    end

    UI.SetStatus(weapon and string.format("%s%s (HP %d)", statusPrefix, targetName, math.floor(mobHum.Health)) or ("Equip " .. Config.WeaponType .. "!"))
    return true
end

-- ================= FISHMAN WHIRLPOOL & ISOLATED PORTALS =================

function Core.TouchPartReliable(root, targetPart)
    if not root or not targetPart then return end
    if typeof(firetouchinterest) == "function" then
        pcall(function()
            firetouchinterest(root, targetPart, 0)
            task.wait(0.05)
            firetouchinterest(root, targetPart, 1)
        end)
    end
    pcall(function() root.CFrame = Core.SafeUprightCF(targetPart.Position + Vector3.new(0, 1.5, 0)) end)
end

function Core.FindNearbyPortalPart(centerPos, maxDist)
    local bestPart, bestDist = nil, maxDist or 120
    local map = workspace:FindFirstChild("Map")
    if not map then return nil end

    local candidates = {}
    for _, name in ipairs({ "TeleportSpawn", "Whirlpool", "Fishman", "Underwater City" }) do
        local c = map:FindFirstChild(name)
        if c then table.insert(candidates, c) end
    end

    local function Scan(container, requireKeyword)
        for _, desc in ipairs(container:GetDescendants()) do
            if desc:IsA("BasePart") then
                local hasTouch = desc:FindFirstChildOfClass("TouchTransmitter") ~= nil
                local nLow = string.lower(desc.Name)
                local hasKw = string.find(nLow, "entrance", 1, true)
                    or string.find(nLow, "whirlpool", 1, true)
                    or string.find(nLow, "portal", 1, true)
                if (requireKeyword and hasKw) or ((not requireKeyword) and (hasTouch or hasKw)) then
                    local d = (desc.Position - centerPos).Magnitude
                    if d < bestDist then bestDist = d; bestPart = desc end
                end
            end
        end
    end

    for _, c in ipairs(candidates) do Scan(c, false) end
    if not bestPart then Scan(map, true) end
    if not bestPart then Scan(map, false) end
    return bestPart
end

function Core.EnterFishmanWhirlpool()
    local _, _, root = Core.GetCharacter()
    if not root then return false end
    local threshold = Config.Sea1Portals.FishmanXThreshold
    if root.Position.X > threshold then return true end

    UI.SetStatus("Fishman: Request entrance...")
    pcall(function() State.CommF:InvokeServer("requestEntrance", Config.Sea1Portals.FishmanEntranceVec) end)
    task.wait(0.45)

    local _, _, afterFast = Core.GetCharacter()
    if afterFast and afterFast.Position.X > threshold then Core.MarkProgress(afterFast.Position); return true end

    if not Core.MoveTo(Config.Sea1Portals.WhirlpoolHoverCF, function()
        local _, _, r = Core.GetCharacter()
        return not State.Running or not State.Alive or (r and r.Position.X > threshold)
    end, "To Whirlpool", 8) then
        local _, _, chk = Core.GetCharacter()
        return chk ~= nil and chk.Position.X > threshold
    end

    local _, _, curRoot = Core.GetCharacter()
    if not curRoot then return false end
    if curRoot.Position.X > threshold then return true end

    pcall(function() State.CommF:InvokeServer("requestEntrance", Config.Sea1Portals.FishmanEntranceVec) end)
    local portalPart = Core.FindNearbyPortalPart(Config.Sea1Portals.WhirlpoolCenterCF.Position, 140)
    if portalPart then Core.TouchPartReliable(curRoot, portalPart) end
    task.wait(0.35)

    _, _, curRoot = Core.GetCharacter()
    if curRoot and curRoot.Position.X > threshold then Core.MarkProgress(curRoot.Position); return true end

    if curRoot then
        Core.CancelMove(); Core.ClearCombatLock(); Core.DisableStabilizer()
        pcall(function()
            curRoot.CanTouch = true
            curRoot.CFrame = Config.Sea1Portals.WhirlpoolCenterCF
            curRoot.AssemblyLinearVelocity = Vector3.new(0, -35, 0)
        end)
        local dl = os.clock() + 0.95
        while State.Alive and State.Running and os.clock() < dl do
            local _, _, rNow = Core.GetCharacter()
            if not rNow then break end
            if rNow.Position.X > threshold then Core.EnableStabilizer(rNow, false); Core.MarkProgress(rNow.Position); return true end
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
        Core.EnableStabilizer(finalRoot, false)
        if finalRoot.Position.X > threshold then Core.MarkProgress(finalRoot.Position); return true end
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
    Core.ClearCombatLock(); Core.CancelMove(); Core.DisableStabilizer()

    if Config.Sea1Portals.AutoRespawnOnExit and (os.clock() - State.LastFishmanRespawnAt > 15) then
        State.LastFishmanRespawnAt = os.clock()
        UI.SetStatus("Lv 450+: Respawn ke permukaan...")
        local oldChar = char
        pcall(function()
            if hum and hum.Health > 0 then hum.Health = 0 elseif oldChar then oldChar:BreakJoints() end
        end)
        local dl = os.clock() + 10.0
        while State.Alive and State.Running and os.clock() < dl do
            local nc, nh, nr = Core.GetCharacter()
            if nc and nc ~= oldChar and nr and nh and nh.Health > 0 then
                task.wait(0.4)
                if nr.Position.X <= threshold then Core.MarkProgress(nr.Position); return true else break end
            end
            task.wait(0.15)
        end
    end

    local _, _, curRoot = Core.GetCharacter()
    if not curRoot then return false end
    if curRoot.Position.X <= threshold then return true end

    pcall(function() State.CommF:InvokeServer("requestEntrance", Config.Sea1Portals.FishmanExitVec) end)
    task.wait(0.5)
    _, _, curRoot = Core.GetCharacter()
    if curRoot and curRoot.Position.X <= threshold then return true end

    if Core.MoveTo(Config.Sea1Portals.FishmanExitCF, nil, "Exiting Fishman", 8) then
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

function Core.TryEnterUpperSkylands()
    local _, _, root = Core.GetCharacter()
    if not root then return false end
    if root.Position.Y > 4000 then return true end

    if os.clock() >= State.NextSkyPortalAt then
        State.NextSkyPortalAt = os.clock() + Config.SkyPortalCooldown
        UI.SetStatus("Upper Sky: Fast entrance...")
        for _, vec in ipairs(Config.Sea1Portals.SkyUpperInVecs) do
            pcall(function() State.CommF:InvokeServer("requestEntrance", vec) end)
            task.wait(0.35)
            local _, _, rAfter = Core.GetCharacter()
            if rAfter and rAfter.Position.Y > 4000 then
                Core.MarkProgress(rAfter.Position)
                UI.SetStatus("Arrived Upper Skylands!")
                return true
            end
        end
        UI.SetStatus("Upper Sky: Direct smooth fly...")
    end
    return true
end

function Core.ExitCursedShip()
    local char, hum, root = Core.GetCharacter()
    if not root then return false end
    if root.Position.Z < 20000 then return true end

    UI.SetStatus("Exiting Cursed Ship...")
    pcall(function() State.CommF:InvokeServer("requestEntrance", Config.Sea2Portals.CursedShipOut) end)
    task.wait(0.5)
    local _, _, r1 = Core.GetCharacter()
    if r1 and r1.Position.Z < 20000 then Core.MarkProgress(r1.Position); return true end

    -- Tier 2: Terbang ke pintu keluar di dalam kapal + touch + requestEntrance
    if Core.MoveTo(Config.Sea2Portals.CursedShipExitCF, nil, "To Ship Exit", 8) then
        local _, _, r2 = Core.GetCharacter()
        if r2 then
            local exitPart = Core.FindNearbyPortalPart(Config.Sea2Portals.CursedShipExitCF.Position, 100)
            if exitPart then Core.TouchPartReliable(r2, exitPart) end
            pcall(function() State.CommF:InvokeServer("requestEntrance", Config.Sea2Portals.CursedShipOut) end)
            task.wait(0.55)
        end
    end
    local _, _, r3 = Core.GetCharacter()
    if r3 and r3.Position.Z < 20000 then Core.MarkProgress(r3.Position); return true end

    -- Tier 3: Safe respawn fallback jika pintu keluar gagal
    if (os.clock() - State.LastCursedRespawnAt) > 20 then
        State.LastCursedRespawnAt = os.clock()
        Core.CancelMove(); Core.ClearCombatLock(); Core.DisableStabilizer()
        UI.SetStatus("Cursed Ship: Respawning out...")
        local oldChar = char
        pcall(function()
            if hum and hum.Health > 0 then hum.Health = 0 elseif oldChar then oldChar:BreakJoints() end
        end)
        local dl = os.clock() + 10.0
        while State.Alive and State.Running and os.clock() < dl do
            local nc, nh, nr = Core.GetCharacter()
            if nc and nc ~= oldChar and nr and nh and nh.Health > 0 then
                task.wait(0.4)
                if nr.Position.Z < 20000 then Core.MarkProgress(nr.Position); return true end
                break
            end
            task.wait(0.15)
        end
    end
    local _, _, rf = Core.GetCharacter()
    return rf ~= nil and rf.Position.Z < 20000
end

function Core.EnterSubmergedIsland()
    local _, _, root = Core.GetCharacter()
    if not root then return false end
    if root.Position.Y < -1000 then
        State.SubmergedFailCount = 0
        return true
    end

    UI.SetStatus("Submerged: Entering...")
    pcall(function() State.CommF:InvokeServer("requestEntrance", Config.Sea3Portals.SubmergedTo) end)
    task.wait(0.45)
    local _, _, r1 = Core.GetCharacter()
    if r1 and r1.Position.Y < -1000 then
        State.SubmergedFailCount = 0
        Core.MarkProgress(r1.Position)
        return true
    end

    if Core.MoveTo(Config.Sea3Portals.SubmergedFrom, nil, "To Submarine Dock", 10) then
        local _, _, r2 = Core.GetCharacter()
        if r2 then
            pcall(function()
                local net = RS:FindFirstChild("Modules") and RS.Modules:FindFirstChild("Net")
                local subRF = net and (net:FindFirstChild("RF/SubmarineWorkerSpeak") or net:FindFirstChild("RF/SubmarineTransportation"))
                if subRF then
                    pcall(function() subRF:InvokeServer("AskJumpToSubmergedIsland") end)
                    pcall(function() subRF:InvokeServer("TravelToSubmergedIsland") end)
                end
            end)
            local pPart = Core.FindNearbyPortalPart(Config.Sea3Portals.SubmergedFrom.Position, 120)
            if pPart then Core.TouchPartReliable(r2, pPart) end
            pcall(function() State.CommF:InvokeServer("requestEntrance", Config.Sea3Portals.SubmergedTo) end)
            task.wait(0.6)
        end
    end

    local _, _, r3 = Core.GetCharacter()
    if r3 and r3.Position.Y < -1000 then
        State.SubmergedFailCount = 0
        Core.MarkProgress(r3.Position)
        return true
    end

    State.SubmergedFailCount = State.SubmergedFailCount + 1
    if State.SubmergedFailCount >= 3 then
        State.SubmergedFallbackActive = true
        UI.SetStatus("Submerged locked -> Skull Slayer")
        Core.ResetQuestFSM()
    end
    return false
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
    if State.CurrentSea == 1 and stage[6].Position.Y > 4000 and root.Position.Y < 4000 then
        return Core.TryEnterUpperSkylands()
    end
    if State.CurrentSea == 1 and root.Position.Y > 4000 and stage[6].Position.Y < 2000 and os.clock() >= State.NextSkyPortalAt then
        State.NextSkyPortalAt = os.clock() + Config.SkyPortalCooldown
        UI.SetStatus("Exiting Upper Skylands...")
        pcall(function() State.CommF:InvokeServer("requestEntrance", Config.Sea1Portals.SkyUpperOutVec) end)
        task.wait(0.45)
        _, _, root = Core.GetCharacter()
        if not root then return false end
    end

    if State.CurrentSea == 2 and root.Position.Z > 20000 and stage[6].Position.Z < 20000 then
        return Core.ExitCursedShip()
    end

    if State.CurrentSea == 3 and root.Position.Y < -1000 and stage[6].Position.Y > -500 then
        UI.SetStatus("Exiting Submerged...")
        pcall(function() State.CommF:InvokeServer("requestEntrance", Config.Sea3Portals.CastleOnSea) end)
        task.wait(0.5)
        _, _, root = Core.GetCharacter()
        if not root then return false end
    end

    if State.CurrentSea == 3 and stage[6].Position.Y < -1000 then
        return Core.EnterSubmergedIsland()
    end

    -- Sea 3 Fast Portal Shortcut (Non-Blocking): potong jarak terbang > 4500 studs pakai Castle/Hydra/Mansion
    if State.CurrentSea == 3 and not stage[8] and os.clock() >= State.NextSea3ShortcutAt then
        local curDist = (root.Position - stage[6].Position).Magnitude
        if curDist > 4500 then
            local bestPortal = nil
            local bestDist = curDist
            for _, pVec in ipairs({ Config.Sea3Portals.CastleOnSea, Config.Sea3Portals.HydraIsland, Config.Sea3Portals.Mansion }) do
                local d = (pVec - stage[6].Position).Magnitude
                if d + 1500 < bestDist then
                    bestDist = d
                    bestPortal = pVec
                end
            end
            if bestPortal then
                State.NextSea3ShortcutAt = os.clock() + Config.Sea3ShortcutCooldown
                UI.SetStatus("Sea 3: Portal shortcut...")
                pcall(function() State.CommF:InvokeServer("requestEntrance", bestPortal) end)
                task.wait(0.45)
                _, _, root = Core.GetCharacter()
                if not root then return false end
                Core.MarkProgress(root.Position)
            end
        end
    end

    local entranceFrom, entranceTo = stage[8], stage[9]
    if not entranceFrom or not entranceTo then return true end
    if (root.Position - stage[6].Position).Magnitude < 2800 then return true end

    UI.SetStatus("Requesting portal...")
    pcall(function() State.CommF:InvokeServer("requestEntrance", entranceTo) end)
    task.wait(0.45)

    local _, _, afterRoot = Core.GetCharacter()
    if afterRoot and (afterRoot.Position - stage[6].Position).Magnitude < 2800 then return true end

    if not Core.MoveTo(entranceFrom, nil, "To Portal", 8) then return false end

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

function Core.ResolveNPCByName(npcName, fallbackCF)
    if npcName then
        local targetLow = string.lower(npcName)
        for _, container in ipairs({ workspace:FindFirstChild("NPCs"), RS:FindFirstChild("NPCs") }) do
            if container then
                for _, npc in ipairs(container:GetChildren()) do
                    if string.lower(npc.Name) == targetLow then
                        local pos = Core.GetNPCPosition(npc)
                        if pos then return Core.SafeUprightCF(pos), true end
                    end
                end
            end
        end
    end
    return fallbackCF, false
end

function Core.GetIceDoorPart()
    local map = workspace:FindFirstChild("Map")
    if not map then return nil end
    local ice = map:FindFirstChild("Ice")
    if ice then
        local door = ice:FindFirstChild("Door")
        if door then
            if door:IsA("BasePart") then return door end
            local innerPart = door:FindFirstChildWhichIsA("BasePart", true)
            if innerPart then return innerPart end
        end
        local bestPart, bestDist = nil, 120
        local refPos = Config.Sea2Unlock.IceDoorCF.Position
        for _, desc in ipairs(ice:GetDescendants()) do
            if desc:IsA("BasePart") then
                local nLow = string.lower(desc.Name)
                local hasTouch = desc:FindFirstChildOfClass("TouchTransmitter") ~= nil
                if nLow == "door" or hasTouch then
                    local d = (desc.Position - refPos).Magnitude
                    if d < bestDist then
                        bestDist = d
                        bestPart = desc
                    end
                end
            end
        end
        if bestPart then return bestPart end
    end
    return nil
end

function Core.FindBossWaitCF(bossName, fallbackCF)
    for _, container in ipairs({ workspace:FindFirstChild("Enemies"), RS }) do
        if container then
            for _, obj in ipairs(container:GetChildren()) do
                if Core.NameMatches(obj.Name, bossName) then
                    local hrp = obj:FindFirstChild("HumanoidRootPart")
                    if hrp and hrp:IsA("BasePart") then
                        return Core.SafeUprightCF(hrp.Position + Vector3.new(0, math.min(Config.HoverHeight, 10), 0))
                    end
                end
            end
        end
    end
    -- Cek juga live EnemySpawns jika boss sedang cooldown respawn
    local origin = workspace:FindFirstChild("_WorldOrigin")
    local spawns = origin and origin:FindFirstChild("EnemySpawns")
    if spawns then
        for _, sp in ipairs(spawns:GetChildren()) do
            if Core.NameMatches(sp.Name, bossName, true) then
                local part = sp:IsA("BasePart") and sp or sp:FindFirstChildWhichIsA("BasePart", true)
                if part then
                    return Core.SafeUprightCF(part.Position + Vector3.new(0, math.min(Config.HoverHeight, 10), 0))
                end
            end
        end
    end
    return fallbackCF
end

function Core.RunAutoSea2Step(char, hum, root)
    if not State.CommF then return end
    State.QuestState = "SEA2_QUEST"
    if root.Position.X > Config.Sea1Portals.FishmanXThreshold then Core.ExitFishmanToSurface(); return end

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
    if not prog and not State.Sea2Cache.okDress then
        UI.SetStatus("Sea 2: Retrying progress...")
        Core.InvalidateSeaProgressCache()
        task.wait(0.4)
        return
    end

    local killedBoss = (prog ~= nil and prog.KilledIceBoss == true)
    local readyTravel = (State.Sea2Cache.okDress and State.Sea2Cache.dressFlag == 0)

    -- STEP 4: Quest Sea 2 Selesai -> Lapor & Langsung Teleport ke Second Sea!
    if killedBoss or readyTravel then
        State.CurrentMob = nil
        Core.ClearCombatLock()
        State.Sea2TravelAttempts = State.Sea2TravelAttempts + 1
        UI.SetProgressText("Sea 2 Unlocked! (4/4)")

        -- 4A: Fast remote turn-in + langsung teleport ke Sea 2
        if not readyTravel then
            UI.SetStatus("Sea 2: Reporting to Detective...")
            pcall(function() State.CommF:InvokeServer("DressrosaQuestProgress", "Detective") end)
            task.wait(0.35)
        end

        Core.SaveConfig()
        Core.QueueAutoExecute()
        UI.SetStatus("Teleporting to Second Sea...")
        pcall(function() State.CommF:InvokeServer("TravelDressrosa") end)
        Core.MarkProgress(root.Position)
        task.wait(1.8)

        -- 4B: Jika masih di Sea 1 (server minta dekat NPC), kunjungi Detective & Experienced Captain lalu teleport!
        if State.Alive and State.Running and State.Sea2TravelAttempts >= 2 then
            if not readyTravel then
                local detCF = Core.ResolveNPCByName(Config.Sea2Unlock.DetectiveName, Config.Sea2Unlock.DetectiveCF)
                if Core.MoveTo(detCF, nil, "To Detective (Turn-in)", 5) then
                    task.wait(0.2)
                    pcall(function() State.CommF:InvokeServer("DressrosaQuestProgress", "Detective") end)
                    task.wait(0.35)
                    pcall(function() State.CommF:InvokeServer("TravelDressrosa") end)
                    task.wait(1.2)
                end
            end

            local capCF = Core.ResolveNPCByName(Config.Sea2Unlock.CaptainName, Config.Sea2Unlock.CaptainCF)
            if Core.MoveTo(capCF, nil, "To Experienced Captain", 5) then
                task.wait(0.2)
                UI.SetStatus("Sea 2: Traveling via Captain...")
                pcall(function() State.CommF:InvokeServer("TravelDressrosa") end)
                task.wait(2.0)
            end
        end

        Core.InvalidateSeaProgressCache()
        return
    end

    local usedKey = (prog ~= nil and prog.UsedKey == true)
    local hasKey = Core.HasTool("Key")

    -- STEP 1: Ambil Kunci ("Key") dari Military Detective (wajib jalan walau TalkedDetective == true jika Key hilang!)
    if (not usedKey) and (not hasKey) then
        State.CurrentMob = nil
        Core.ClearCombatLock()
        UI.SetProgressText("Sea 2: Ambil Kunci (1/4)")
        UI.SetStatus("Sea 2: Requesting Key...")

        -- Coba fast remote dulu (hemat waktu jika server menerima dari jarak jauh)
        pcall(function() State.CommF:InvokeServer("DressrosaQuestProgress", "Detective") end)
        task.wait(0.25)
        if Core.HasTool("Key") then
            Core.InvalidateSeaProgressCache()
            Core.MarkProgress(root.Position)
            return
        end

        -- Terbang ke Military Detective live di Prison untuk mengambil Kunci
        local detCF = Core.ResolveNPCByName(Config.Sea2Unlock.DetectiveName, Config.Sea2Unlock.DetectiveCF)
        Core.RequestStreamNear(detCF.Position)
        if Core.MoveTo(detCF, nil, "To Military Detective", 5) then
            task.wait(0.18)
            for _ = 1, 2 do
                pcall(function() State.CommF:InvokeServer("DressrosaQuestProgress", "Detective") end)
                task.wait(0.35)
                if Core.HasTool("Key") then break end
            end
            Core.InvalidateSeaProgressCache()
        end
        return
    end

    -- STEP 2: Buka Pintu Ruang Boss Lv. 700 (workspace.Map.Ice.Door) memakai Kunci ("Key")!
    if (not usedKey) and hasKey then
        State.CurrentMob = nil
        Core.ClearCombatLock()
        State.Sea2DoorAttempts = State.Sea2DoorAttempts + 1
        UI.SetProgressText("Sea 2: Buka Pintu Boss (2/4)")

        Core.RequestStreamNear(Config.Sea2Unlock.IceDoorCF.Position)
        local door = Core.GetIceDoorPart()
        local doorTargetCF = door and Core.SafeUprightCF(door.Position) or Config.Sea2Unlock.IceDoorCF

        if Core.MoveTo(doorTargetCF, nil, "To Ice Door", 2) then
            char, hum, root = Core.GetCharacter()
            if not root then return end

            State.BusyKeyInteract = true
            pcall(function()
                Core.EnableStabilizer(root, false)
                door = Core.GetIceDoorPart()
                local keyTool = Core.EquipToolByName(char, hum, "Key")
                task.wait(0.18)

                -- Pastikan Key benar-benar dipegang sebelum menyentuh pintu
                if not (char:FindFirstChild("Key")) then
                    keyTool = Core.EquipToolByName(char, hum, "Key")
                    task.wait(0.15)
                end

                UI.SetStatus("Sea 2: Unlocking Ice Door...")
                local keyHandle = keyTool and keyTool:FindFirstChild("Handle")

                pcall(function()
                    root.CanTouch = true
                    if keyHandle and keyHandle:IsA("BasePart") then keyHandle.CanTouch = true end
                end)

                -- Metode 1: Sentuh langsung pintu (root + Key Handle) via firetouchinterest
                if door and door:IsA("BasePart") and typeof(firetouchinterest) == "function" then
                    pcall(function()
                        firetouchinterest(root, door, 0)
                        if keyHandle and keyHandle:IsA("BasePart") then firetouchinterest(keyHandle, door, 0) end
                        task.wait(0.08)
                        firetouchinterest(root, door, 1)
                        if keyHandle and keyHandle:IsA("BasePart") then firetouchinterest(keyHandle, door, 1) end
                    end)
                end

                -- Metode 2: Tempel fisik avatar melewati bidang pintu (sumbu X & Z) sambil mengaktifkan Key
                local centerPos = door and door.Position or Config.Sea2Unlock.IceDoorCF.Position
                for _, off in ipairs({
                    Vector3.new(0, 0, 0),
                    Vector3.new(0, 0, -2.5),
                    Vector3.new(0, 0, 2.5),
                    Vector3.new(-2.5, 0, 0),
                    Vector3.new(2.5, 0, 0),
                }) do
                    if not State.Alive or not State.Running or not Core.HasTool("Key") then break end
                    Core.EnableStabilizer(root, false)
                    pcall(function() root.CFrame = Core.SafeUprightCF(centerPos + off) end)
                    if keyTool and keyTool.Parent == char then
                        pcall(function() keyTool:Activate() end)
                    end
                    pcall(function() VU:CaptureController(); VU:ClickButton1(Vector2.zero) end)
                    task.wait(0.12)
                end

                -- Metode 3: Remote cadangan
                pcall(function() State.CommF:InvokeServer("DressrosaQuestProgress", "Ice") end)
            end)
            State.BusyKeyInteract = false
            Core.MarkProgress(root.Position)
            Core.InvalidateSeaProgressCache()
            task.wait(0.45)
        end
        return
    end

    -- STEP 3: Ruangan Sudah Terbuka (UsedKey == true) -> Masuk & Kalahkan Boss Ice Admiral [Lv. 700]!
    UI.SetProgressText("Sea 2: Kill Ice Admiral (3/4)")
    local bossWaitCF = Core.FindBossWaitCF(Config.Sea2Unlock.BossName, Config.Sea2Unlock.IceBossWait)
    Core.FightSingleTarget(Config.Sea2Unlock.BossName, bossWaitCF, false, "S2: ", char, hum, root)
end

function Core.SolveColosseumPlates(root)
    if root and (root.Position - Config.Sea3Unlock.ColosseumCF.Position).Magnitude > 250 then
        Core.MoveTo(Config.Sea3Unlock.ColosseumCF, nil, "To Colosseum", 10)
        return
    end

    local map = workspace:FindFirstChild("Map")
    local dressrosa = map and map:FindFirstChild("Dressrosa")
    local platesFolder = dressrosa and dressrosa:FindFirstChild("QuestPlates")
    if not platesFolder then Core.MoveTo(Config.Sea3Unlock.ColosseumCF, nil, "Wait Plates", 10); return end

    local symbolMap = {}
    for _, child in ipairs(platesFolder:GetChildren()) do
        local sym = child:GetAttribute("Symbol") or child:GetAttribute("Letter")
        if typeof(sym) ~= "string" or sym == "" then
            for _, d in ipairs(child:GetDescendants()) do
                if d:IsA("TextLabel") and d.Text ~= "" then sym = string.gsub(d.Text, "%s+", ""); break
                elseif d:IsA("StringValue") and d.Value ~= "" then sym = string.gsub(d.Value, "%s+", ""); break end
            end
        end
        if typeof(sym) == "string" and sym ~= "" then symbolMap[string.upper(sym)] = child end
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
            if Core.MoveTo(Core.SafeUprightCF(btn.Position + Vector3.new(0, 2, 0)), nil, "Plate " .. tostring(idx), 5) then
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
    if root.Position.Z > 20000 then
        Core.ExitCursedShip()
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

    if not c.okZCheck and not c.okBart then Core.InvalidateSeaProgressCache(); task.wait(0.5); return end

    local killedIndra = (c.okZCheck and c.zCheck == 1)
        or (c.okZTable and typeof(c.zProg) == "table" and c.zProg.KilledIndraBoss == true)

    if killedIndra then
        State.CurrentMob = nil; Core.ClearCombatLock()
        UI.SetProgressText("Sea 3 Unlocked (6/6)")
        Core.MoveTo(Core.ResolveNPCByName("Mr. Captain", Config.Sea3Unlock.MrCaptainCF), nil, "To Mr Captain", 6)
        task.wait(0.25)
        Core.SaveConfig()
        Core.QueueAutoExecute()
        pcall(function() State.CommF:InvokeServer("TravelZou") end)
        Core.InvalidateSeaProgressCache()
        task.wait(2.5)
        return
    end

    if not c.okBart then Core.InvalidateSeaProgressCache(); task.wait(0.4); return end

    if c.bartStatus ~= 3 then
        if c.bartStatus == 0 then
            local qVis, qTitle, curK, reqK = Core.ReadQuestProgress(nil)
            if State.WasBartiloQuestVisible and not qVis then
                State.WasBartiloQuestVisible = false
                Core.InvalidateSeaProgressCache()
                task.wait(0.35)
                return
            end
            if qVis then State.WasBartiloQuestVisible = true end
            if not qVis or Core.IsDifferentSeaQuest(qTitle, "Swan Pirate") then
                UI.SetProgressText("Bartilo Quest (1/6)")
                if qVis and Core.IsDifferentSeaQuest(qTitle, "Swan Pirate") then
                    pcall(function() State.CommF:InvokeServer("AbandonQuest") end)
                    task.wait(0.25)
                end
                if Core.MoveTo(Core.ResolveNPCByName("Bartilo", Config.Sea3Unlock.BartiloCF), nil, "To Bartilo", 6) then
                    task.wait(0.2)
                    pcall(function() State.CommF:InvokeServer("StartQuest", "BartiloQuest", 1) end)
                    Core.InvalidateSeaProgressCache()
                    task.wait(0.4)
                end
                return
            end
            UI.SetProgressText(string.format("Bartilo (%d/%d)", curK or 0, reqK or 50))
            Core.FightSingleTarget("Swan Pirate", Config.Sea3Unlock.SwanPirateAreaCF, true, "Bartilo: ", char, hum, root)
            return
        elseif c.bartStatus == 1 then
            UI.SetProgressText("Defeat Jeremy (2/6)")
            Core.FightSingleTarget("Jeremy", Config.Sea3Unlock.JeremyCF, false, "Bartilo: ", char, hum, root)
            return
        elseif c.bartStatus == 2 then
            UI.SetProgressText("Colosseum (3/6)")
            State.CurrentMob = nil; Core.ClearCombatLock()
            Core.SolveColosseumPlates(root)
            return
        end
    end

    if not c.okTrevor then Core.InvalidateSeaProgressCache(); task.wait(0.4); return end

    if c.trevorRes ~= 0 then
        UI.SetProgressText("Trevor $1M+ Fruit (4/6)")
        State.CurrentMob = nil; Core.ClearCombatLock()
        if (root.Position - Config.Sea3Unlock.TrevorCF.Position).Magnitude > 25 then
            Core.MoveTo(Core.ResolveNPCByName("Trevor", Config.Sea3Unlock.TrevorCF), nil, "To Trevor", 6)
        end
        pcall(function()
            State.CommF:InvokeServer("TalkTrevor", "1")
            State.CommF:InvokeServer("TalkTrevor", "2")
        end)
        Core.InvalidateSeaProgressCache()
        UI.SetStatus("Beri buah >=$1M ke Trevor!")
        task.wait(1.5)
        return
    end

    local readyIndra = (c.okZCheck and c.zCheck == 0)
        or (c.okZTable and typeof(c.zProg) == "table" and c.zProg.KilledDonSwan == true)

    if not readyIndra then
        UI.SetProgressText("Defeat Don Swan (4/6)")
        if (root.Position - Config.Sea3Unlock.DonSwanCF.Position).Magnitude > 600 then
            pcall(function() State.CommF:InvokeServer("requestEntrance", Config.Sea3Unlock.SwanRoomPortal) end)
            task.wait(0.6)
            char, hum, root = Core.GetCharacter()
            if not root then return end
        end
        Core.FightSingleTarget("Don Swan", Config.Sea3Unlock.DonSwanCF, false, "S3: ", char, hum, root)
        return
    end

    UI.SetProgressText("Defeat rip_indra (5/6)")
    if (root.Position - Config.Sea3Unlock.DonSwanCF.Position).Magnitude < 350 then
        pcall(function() State.CommF:InvokeServer("requestEntrance", Config.Sea3Unlock.SwanRoomExit) end)
        task.wait(0.5)
        char, hum, root = Core.GetCharacter()
        if not root then return end
    end

    if Core.FindNearestMob("rip_indra", root) then
        Core.FightSingleTarget("rip_indra", Config.Sea3Unlock.RipIndraWaitCF, false, "S3: ", char, hum, root)
        return
    end

    if Core.MoveTo(Core.ResolveNPCByName("King Red Head", Config.Sea3Unlock.KingRedHeadCF), nil, "To King Red Head", 6) then
        task.wait(0.25)
        pcall(function() State.CommF:InvokeServer("ZQuestProgress", "Begin") end)
        Core.InvalidateSeaProgressCache()
        task.wait(1.0)
    end
end

-- ================= MOB FARMING & MAIN FSM STEP =================

function Core.FarmStageMobs(stage, level, char, hum, root)
    if Core.EvadeIfLowHP(hum, root) then return end
    Core.EnableHaki(char)
    local weapon = Core.EquipWeapon(char, hum)

    local mob = State.CurrentMob
    if mob and mob.Parent and not Core.IsMobBlacklisted(mob) then
        local mh = mob:FindFirstChildOfClass("Humanoid")
        local mr = mob:FindFirstChild("HumanoidRootPart")
        if not mh or not mr or mh.Health <= 0 or not Core.NameMatches(mob.Name, stage[3]) then mob = nil end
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
            Core.ClearCombatLock()
            Core.ResetTargetTrack(nil, 0)
        end
    else
        State.EngagedMobs[mob] = true
    end

    if not mob then
        State.CurrentMob = nil; Core.ClearCombatLock(); Core.ResetTargetTrack(nil, 0)
        local noMobElapsed = os.clock() - State.LastMobSeenAt
        if noMobElapsed >= 5.0 then
            State.SpawnNodesCache[tostring(State.CurrentSea) .. "_" .. stage[3]] = nil
        end
        if (not State.UIWasConfirmedVisible) and State.LocalKillCount == 0 and noMobElapsed >= Config.NoMobRecoveryTime then
            State.LastMobSeenAt = os.clock()
            State.QuestState = "TAKING_QUEST"
            UI.SetStatus("Re-taking quest...")
            return
        end

        local nodes = Core.GetSpawnNodes(stage)
        if os.clock() - State.LastSpawnPatrolAt > 0.75 then
            State.SpawnPatrolIndex = (State.SpawnPatrolIndex % #nodes) + 1
            State.LastSpawnPatrolAt = os.clock()
        end
        Core.MoveTo(nodes[State.SpawnPatrolIndex] or nodes[1], function()
            local _, _, r = Core.GetCharacter()
            return not State.Running or not State.Alive or (r and Core.FindNearestMob(stage[3], r) ~= nil)
        end, "Finding " .. stage[3], 8)
        return
    end

    State.LastMobSeenAt = os.clock()
    local mobRoot = mob:FindFirstChild("HumanoidRootPart")
    local mobHum = mob:FindFirstChildOfClass("Humanoid")
    if not mobRoot or not mobHum or mobHum.Health <= 0 then
        State.CurrentMob = nil; Core.ClearCombatLock(); Core.ResetTargetTrack(nil, 0)
        return
    end

    if State.TargetTrack.mob ~= mob then
        Core.ResetTargetTrack(mob, mobHum.Health)
    elseif mobHum.Health < State.TargetTrack.lastHp then
        State.TargetTrack.lastHp = mobHum.Health
        State.TargetTrack.lastDamageAt = os.clock()
        State.TargetTrack.resyncTried = false
        if not State.DirectM1Mode then
            State.NetHitConfirmed = true
        end
        Core.MarkProgress(root.Position)
    end

    local noDmg = os.clock() - State.TargetTrack.lastDamageAt
    -- Jika >= 0.9 detik tanpa damage, aktifkan DirectM1Mode agar avatar turun tepat di depan mob menghadap mob
    if noDmg >= 0.9 then
        State.DirectM1Mode = true
    end

    local activeHover = (State.TargetTrack.resyncTried or noDmg >= 0.8) and math.min(Config.HoverHeight, 6) or Config.HoverHeight
    local mobPos = mobRoot.Position
    local stableAnchor = (State.CombatLockMob == mob and State.BringAnchorPos and Core.IsNetworkOwnerSafe(mobRoot) and (mobPos - State.BringAnchorPos).Magnitude <= 14)
        and State.BringAnchorPos or mobPos
    local hoverPos = State.DirectM1Mode
        and Vector3.new(stableAnchor.X, stableAnchor.Y + 2.0, stableAnchor.Z + 4.2)
        or Vector3.new(stableAnchor.X, stableAnchor.Y + activeHover, stableAnchor.Z)

    if (root.Position - hoverPos).Magnitude > 26 then
        Core.ClearCombatLock()
        Core.MoveTo(Core.SafeUprightCF(hoverPos), function()
            if not State.Running or not State.Alive then return true end
            if not mob.Parent or mobHum.Health <= 0 or Core.IsMobBlacklisted(mob) then return true end
            local _, _, r = Core.GetCharacter()
            return r and (r.Position - Vector3.new(mobRoot.Position.X, mobRoot.Position.Y + activeHover, mobRoot.Position.Z)).Magnitude <= 12
        end, "To " .. stage[3], 6)
        State.TargetTrack.lastDamageAt = os.clock()
    end

    char, hum, root = Core.GetCharacter()
    if not root or not mob.Parent or mobHum.Health <= 0 then
        State.CurrentMob = nil; Core.ClearCombatLock(); Core.ResetTargetTrack(nil, 0)
        return
    end

    noDmg = os.clock() - State.TargetTrack.lastDamageAt
    if not State.TargetTrack.resyncTried and noDmg >= Config.StuckResyncDelay then
        State.TargetTrack.resyncTried = true
        State.BringAnchorPos = nil
        Core.ReleaseMobPhysics(mob, 8.0)
        UI.SetStatus("Resync " .. stage[3])
        task.wait(0.2)
        return
    end
    if State.TargetTrack.resyncTried and noDmg >= Config.StuckSkipDelay then
        Core.ReleaseMobPhysics(mob, Config.StuckBlacklistTime)
        State.StuckMobBlacklist[mob] = os.clock() + Config.StuckBlacklistTime
        State.CurrentMob = nil; Core.ClearCombatLock(); Core.ResetTargetTrack(nil, 0)
        UI.SetStatus("Skip stuck " .. stage[3])
        return
    end

    State.CombatLockHover = activeHover
    State.CombatLockMob = mob
    if not Core.IsMobNoBring(mob) then
        State.BringTargetName = stage[3]
        if (not State.BringAnchorPos) or (not Core.IsNetworkOwnerSafe(mobRoot)) or (mobRoot.Position - State.BringAnchorPos).Magnitude > 14 then
            State.BringAnchorPos = mobRoot.Position
        end
    else
        State.BringAnchorPos = nil
    end

    UI.SetStatus(weapon and string.format("Kill %s (HP %d)", stage[3], math.floor(mobHum.Health)) or ("Equip " .. Config.WeaponType .. "!"))
end

function Core.Step()
    if not State.CommF then return end
    local data = LP:FindFirstChild("Data")
    local lvObj = data and data:FindFirstChild("Level")
    if not lvObj then UI.SetStatus("Waiting data..."); return end

    local level = lvObj.Value
    UI.LevelLabel.Text = string.format("Lv: %d / %d", level, Core.GetCurrentSeaCap())
    Core.ProcessAutoStats()

    local char, hum, root = Core.GetCharacter()
    if not root then
        Core.ClearCombatLock(); Core.DisableStabilizer()
        UI.SetStatus("Waiting spawn...")
        return
    end

    if State.ForceUnstuckRequested then
        State.ForceUnstuckRequested = false
        State.DirectM1Mode = false
        State.NetHitConfirmed = false
        State.HitMode = 1
        Core.PerformUnstuck(true)
        return
    end

    -- Global Anti-Stuck Watchdog: selalu awasi apakah avatar macet di tempat
    if Core.CheckGlobalUnstuck(root) then
        return
    end

    if State.CurrentSea == 1 and level >= Config.MaxLevel.Sea1 then
        if Config.AutoNextSea then
            if State.QuestState ~= "SEA2_QUEST" then
                pcall(function() State.CommF:InvokeServer("AbandonQuest") end)
            end
            Core.RunAutoSea2Step(char, hum, root)
            return
        else
            Core.StopFarmWithMessage("Lv 700 reached!")
            return
        end
    elseif State.CurrentSea == 2 and level >= Config.MaxLevel.Sea2 then
        if Config.AutoNextSea then
            if State.QuestState ~= "SEA3_QUEST" then
                pcall(function() State.CommF:InvokeServer("AbandonQuest") end)
            end
            Core.RunAutoSea3Step(char, hum, root)
            return
        else
            Core.StopFarmWithMessage("Lv 1500 reached!")
            return
        end
    elseif State.CurrentSea == 3 and level >= Config.MaxLevel.Sea3 then
        Core.StopFarmWithMessage("Max Lv reached!")
        return
    end

    if State.QuestState == "SEA2_QUEST" or State.QuestState == "SEA3_QUEST" then
        Core.ResetQuestFSM()
    end

    if State.QuestState == "IDLE" then
        local desiredStage = Core.GetStageForLevel(level)
        if not desiredStage then UI.SetStatus("No stage Lv " .. tostring(level)); return end

        State.LockedStage = desiredStage
        State.LocalKillCount = 0
        State.CountedDeadMobs = {}

        local qVis, qTitle, curK, reqK, hasCur, hasReq = Core.ReadQuestProgress(desiredStage)
        if hasCur then State.LocalKillCount = curK end
        State.QuestCurrentCount = curK or 0
        State.QuestRequiredCount = (hasReq and reqK) or desiredStage[10] or 8

        if qVis then
            if Core.IsDifferentSeaQuest(qTitle, desiredStage[3]) then
                UI.SetStatus("Abandon old quest...")
                pcall(function() State.CommF:InvokeServer("AbandonQuest") end)
                task.wait(0.15)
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
    if not stage then Core.ResetQuestFSM(); return end

    local qVis, qTitle, curK, reqK, hasCur, hasReq = Core.ReadQuestProgress(stage)

    if State.QuestState == "TAKING_QUEST" then
        Core.ClearCombatLock()
        if qVis then
            if not Core.IsDifferentSeaQuest(qTitle, stage[3]) then
                State.UIWasConfirmedVisible = true
                if hasCur then State.LocalKillCount = curK end
                State.QuestCurrentCount = curK or 0
                State.QuestRequiredCount = (hasReq and reqK) or stage[10] or 8
                State.QuestState = "FARMING"
                return
            else
                UI.SetStatus("Abandon old quest...")
                pcall(function() State.CommF:InvokeServer("AbandonQuest") end)
                task.wait(0.16)
                return
            end
        end

        if not Core.EnsureIsland(stage) then return end

        local npcLabel = "To " .. (stage[11] or stage[4])
        local npcCF, isLive = Core.ResolveQuestNPCCF(stage)
        local standCF = Core.SafeUprightCF(npcCF.Position + Vector3.new(0, 3.0, 0))
        Core.RequestStreamNear(standCF.Position)

        local moved = Core.MoveTo(standCF, nil, npcLabel, 5)
        char, hum, root = Core.GetCharacter()
        if not root then return end
        if not moved and (root.Position - standCF.Position).Magnitude > 28 then return end

        if not isLive then task.wait(0.2) end
        local liveCF, foundLive = Core.ResolveQuestNPCCF(stage)
        if foundLive then
            local liveStand = Core.SafeUprightCF(liveCF.Position + Vector3.new(0, 3.0, 0))
            if (root.Position - liveStand.Position).Magnitude > 14 then
                Core.MoveTo(liveStand, nil, npcLabel, 5)
                char, hum, root = Core.GetCharacter()
                if not root then return end
            end
        end

        Core.EnableStabilizer(root, false)
        Core.RequestStreamNear(stage[7].Position)
        task.wait(Config.QuestSettleDelay)

        UI.SetStatus("Take Quest: " .. stage[3])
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
        if qVis and not Core.IsDifferentSeaQuest(qTitle, stage[3]) then
            State.UIWasConfirmedVisible = true
            State.QuestTakeFailures = 0
            if hasCur then State.LocalKillCount = curK end
            State.QuestCurrentCount = curK or 0
            State.QuestRequiredCount = (hasReq and reqK) or stage[10] or 8
            State.CurrentMob = nil
            State.LastMobSeenAt = os.clock()
            Core.MarkProgress(root.Position)
            UI.SetProgressText(string.format("%s (%d/%d)", stage[3], State.QuestCurrentCount, State.QuestRequiredCount))
            UI.SetStatus("Farming " .. stage[3])
            State.QuestState = "FARMING"
            return
        end

        if not State.QuestVerifyRetried and (State.QuestVerifyDeadline - os.clock()) <= (Config.QuestVerifyWindow * 0.5) then
            State.QuestVerifyRetried = true
            local liveCF = Core.ResolveQuestNPCCF(stage)
            local _, _, curR = Core.GetCharacter()
            if curR and (curR.Position - liveCF.Position).Magnitude > 14 then
                Core.MoveTo(Core.SafeUprightCF(liveCF.Position + Vector3.new(0, 3.0, 0)), nil, "Retry NPC", 5)
            end
            pcall(function() State.CommF:InvokeServer("StartQuest", stage[4], stage[5]) end)
        end

        if os.clock() >= State.QuestVerifyDeadline then
            State.QuestTakeFailures = State.QuestTakeFailures + 1
            if State.QuestTakeFailures < Config.MaxQuestTakeRetries then
                UI.SetStatus("Retry quest...")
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
            UI.SetStatus("Farming " .. stage[3])
            State.QuestState = "FARMING"
            return
        end

        UI.SetStatus("Verifying quest...")
        return
    end

    if State.QuestState == "FARMING" then
        if State.CurrentSea == 1 and stage[4] == "FishmanQuest" and level >= 450 then
            pcall(function() State.CommF:InvokeServer("AbandonQuest") end)
            Core.ResetQuestFSM()
            return
        end
        if level > stage[2] and State.LocalKillCount == 0 and State.QuestCurrentCount == 0 then
            local nextSt = Core.GetStageForLevel(level)
            if nextSt and nextSt ~= stage then
                pcall(function() State.CommF:InvokeServer("AbandonQuest") end)
                Core.ResetQuestFSM()
                return
            end
        end

        if qVis then
            State.UIWasConfirmedVisible = true
            if hasCur then
                if curK > State.QuestCurrentCount then Core.MarkProgress(root.Position) end
                State.QuestCurrentCount = curK
                State.LocalKillCount = curK
            else
                State.QuestCurrentCount = State.LocalKillCount
            end
            if hasReq and reqK and reqK > 0 then State.QuestRequiredCount = reqK end
        else
            if State.UIWasConfirmedVisible then
                Core.ClearCombatLock()
                State.QuestCompletionStartedAt = os.clock()
                State.QuestState = "VERIFYING_COMPLETION"
                Core.MarkProgress(root.Position)
                UI.SetStatus("Quest done!")
                return
            end
            State.QuestCurrentCount = State.LocalKillCount
            if State.QuestRequiredCount <= 0 then State.QuestRequiredCount = stage[10] or 8 end
            if State.QuestCurrentCount >= State.QuestRequiredCount then
                Core.ClearCombatLock()
                State.QuestCompletionStartedAt = os.clock()
                State.QuestState = "VERIFYING_COMPLETION"
                Core.MarkProgress(root.Position)
                UI.SetStatus("Targets done!")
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
        Core.ClearCombatLock()
        if State.UIWasConfirmedVisible and qVis then
            State.QuestCurrentCount = curK or State.QuestCurrentCount
            State.QuestState = "FARMING"
            return
        end
        if os.clock() - State.QuestCompletionStartedAt < Config.QuestCompleteDelay then
            State.QuestCurrentCount = State.QuestRequiredCount
            UI.SetProgressText(string.format("Done (%d/%d)", State.QuestRequiredCount, State.QuestRequiredCount))
            return
        end
        Core.ResetQuestFSM()
    end
end

-- ================= FAST ATTACK THREAD =================

task.spawn(function()
    while State.Alive do
        task.wait(Config.FastAttack and Config.AttackInterval or 0.20)
        local activeCombat = (State.QuestState == "FARMING" or State.QuestState == "SEA2_QUEST" or State.QuestState == "SEA3_QUEST")
        if State.Running and State.MainLoopStarted and activeCombat and (not State.MoveActive) and (not State.BusyKeyInteract) then
            pcall(function()
                local char, hum, root = Core.GetCharacter()
                if not char or not hum or not root then return end

                local mob = State.CurrentMob
                local mobHum = mob and mob.Parent and mob:FindFirstChildOfClass("Humanoid") or nil
                local mobRoot = mob and mob.Parent and mob:FindFirstChild("HumanoidRootPart") or nil

                if (not mobHum or not mobRoot or mobHum.Health <= 0) and State.BringTargetName then
                    local nextMob = Core.FindNextMobInPile(State.BringTargetName, root, 36)
                    if nextMob then
                        State.CurrentMob = nextMob
                        State.CombatLockMob = nextMob
                        State.EngagedMobs[nextMob] = true
                        mob = nextMob
                        mobHum = mob:FindFirstChildOfClass("Humanoid")
                        mobRoot = mob:FindFirstChild("HumanoidRootPart")
                        Core.ResetTargetTrack(mob, mobHum and mobHum.Health or 0)
                    end
                end

                if mob and mobHum and mobRoot and mobHum.Health > 0 then
                    if (root.Position - mobRoot.Position).Magnitude <= math.min(Config.HoverHeight + 42, Config.MaxHitRadius) then
                        local weapon = Core.EquipWeapon(char, hum)
                        local needFallback = (State.TargetTrack.mob == mob) and ((os.clock() - State.TargetTrack.lastDamageAt) >= 0.55)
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
        UI.SetStatus(State.InitErrorReason or "Waiting init...")
        return
    end
    State.Running = on
    UI.SyncToggleVisuals()
    if not on then
        Core.CancelMove(); Core.ClearCombatLock(); Core.DisableStabilizer(); Core.RestoreCharacterPhysics()
        UI.SetStatus("Stopped")
    else
        State.SpawnNodesCache = {}
        State.NoBringMobs = {}
        State.StuckMobBlacklist = {}
        State.SubmergedFailCount = 0
        State.SubmergedFallbackActive = false
        State.DynamicSpeed = Config.TweenSpeed
        State.Sea2TravelAttempts = 0
        State.Sea2DoorAttempts = 0
        State.BusyKeyInteract = false
        State.ForceUnstuckRequested = false
        State.DirectM1Mode = false
        State.NetHitConfirmed = false
        State.HitMode = 1
        Core.InvalidateSeaProgressCache()
        Core.ResetQuestFSM()
        Core.MarkProgress(nil)
        UI.SetStatus("Restarting...")
    end
end

function UI.BindEvents()
    UI.ToggleBtn.MouseButton1Click:Connect(function() UI.SetRunning(not State.Running) end)
    UI.MinBtn.MouseButton1Click:Connect(function() UI.SetUIOpen(false) end)
    UI.HeightMinusBtn.MouseButton1Click:Connect(function() UI.SetHoverHeight(Config.HoverHeight - Config.HoverStep); Core.SaveConfig() end)
    UI.HeightPlusBtn.MouseButton1Click:Connect(function() UI.SetHoverHeight(Config.HoverHeight + Config.HoverStep); Core.SaveConfig() end)

    UI.WeaponBtn.MouseButton1Click:Connect(function()
        Config.WeaponType = (Config.WeaponType == "Melee") and "Sword" or "Melee"
        UI.WeaponBtn.Text = "Wep: " .. Config.WeaponType
        Core.SaveConfig()
        local char, hum = Core.GetCharacter()
        if char and hum then Core.EquipWeapon(char, hum) end
    end)

    UI.StatsBtn.MouseButton1Click:Connect(function()
        if Config.AutoStatsMode == "Melee" then Config.AutoStatsMode = "Melee+Def"
        elseif Config.AutoStatsMode == "Melee+Def" then Config.AutoStatsMode = "Sword"
        elseif Config.AutoStatsMode == "Sword" then Config.AutoStatsMode = "Sword+Def"
        elseif Config.AutoStatsMode == "Sword+Def" then Config.AutoStatsMode = "OFF"
        else Config.AutoStatsMode = "Melee" end
        UI.StatsBtn.Text = "Stat: " .. Config.AutoStatsMode
        Core.SaveConfig()
        State.NextStatAt = 0
        Core.ProcessAutoStats()
    end)

    UI.FastAtkBtn.MouseButton1Click:Connect(function() Config.FastAttack = not Config.FastAttack; UI.RefreshSwitchButtons(); Core.SaveConfig() end)
    UI.BringMobBtn.MouseButton1Click:Connect(function() Config.BringMob = not Config.BringMob; UI.RefreshSwitchButtons(); Core.SaveConfig() end)
    UI.NextSeaBtn.MouseButton1Click:Connect(function() Config.AutoNextSea = not Config.AutoNextSea; UI.RefreshSwitchButtons(); Core.InvalidateSeaProgressCache(); Core.SaveConfig() end)
    UI.HakiBtn.MouseButton1Click:Connect(function() Config.AutoHaki = not Config.AutoHaki; UI.RefreshSwitchButtons(); Core.SaveConfig() end)

    UI.TeamBtn.MouseButton1Click:Connect(function()
        Config.Team = (Config.Team == "Pirates") and "Marines" or "Pirates"
        UI.RefreshSwitchButtons()
        Core.SaveConfig()
        if State.CommF then
            task.spawn(function() pcall(function() State.CommF:InvokeServer("SetTeam", Config.Team) end) end)
        end
    end)

    UI.AutoExecBtn.MouseButton1Click:Connect(function()
        Config.AutoExecute = not Config.AutoExecute
        UI.RefreshSwitchButtons()
        Core.SaveConfig()
        if Config.AutoExecute then
            State.TeleportQueued = false
            Core.QueueAutoExecute()
        end
    end)

    UI.SpeedBtn.MouseButton1Click:Connect(function()
        if Config.SpeedMode == "Fast" then
            Config.SpeedMode = "Turbo"
        elseif Config.SpeedMode == "Turbo" then
            Config.SpeedMode = "Safe"
        else
            Config.SpeedMode = "Fast"
        end
        Config.TweenSpeed = Config.SpeedPresets[Config.SpeedMode] or 325
        State.DynamicSpeed = Config.TweenSpeed
        UI.RefreshSwitchButtons()
        Core.SaveConfig()
    end)

    UI.RedeemBtn.MouseButton1Click:Connect(function() Core.RedeemAllCodes() end)
    UI.UnstuckBtn.MouseButton1Click:Connect(function()
        State.ForceUnstuckRequested = true
        Core.CancelMove()
        UI.SetStatus("Unstuck queued...")
    end)

    local dragPanel, dragFloat, floatMoved = false, false, false
    local pStart, pOrigin, fStart, fOrigin

    UI.Header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragPanel = true; pStart = input.Position; pOrigin = UI.Main.Position
            local c
            c = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragPanel = false; if c then c:Disconnect() end end
            end)
        end
    end)

    UI.FloatBtn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragFloat = true; floatMoved = false; fStart = input.Position; fOrigin = UI.FloatBtn.Position
            local c
            c = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragFloat = false; if c then c:Disconnect() end end
            end)
        end
    end)

    UI.FloatBtn.MouseButton1Click:Connect(function()
        if not floatMoved then UI.SetUIOpen(not State.IsUIOpen) end
    end)

    Conn.UISChanged = UIS.InputChanged:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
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
        if not gp and input.KeyCode == Config.ToggleKey then UI.SetUIOpen(not State.IsUIOpen) end
    end)

    Conn.Idled = LP.Idled:Connect(function()
        pcall(function() VU:CaptureController(); VU:ClickButton2(Vector2.zero) end)
    end)

    Conn.OnTeleport = LP.OnTeleport:Connect(function(tpState)
        if Config.AutoExecute and tpState == Enum.TeleportState.Started then
            Core.SaveConfig()
            Core.QueueAutoExecute()
        end
    end)
end

UI.BindEvents()

-- ================= CLEANUP =================

function Core.DisconnectInputListeners()
    for _, key in ipairs({ "UISChanged", "UISBegan", "Idled", "OnTeleport" }) do
        if Conn[key] then Conn[key]:Disconnect(); Conn[key] = nil end
    end
end

env.BFAutoFarmStop = function()
    State.Alive = false; State.Running = false
    Core.CancelMove(); Core.ClearCombatLock(); Core.DisableStabilizer(); Core.RestoreCharacterPhysics()
    Core.StopBackgroundServices(); Core.DisconnectInputListeners()
    if UI.Gui then pcall(function() UI.Gui:Destroy() end) end
end

-- ================= INITIALIZATION =================

if State.CurrentSea == 0 then
    UI.SetStatus("Detecting Sea...")
    local dl = os.clock() + 8.0
    while State.CurrentSea == 0 and os.clock() < dl do
        task.wait(0.25)
        State.CurrentSea = Core.DetectCurrentSea()
    end
end

UI.TitleLabel.Text = "Tine Hub v21F (" .. UI.GetSeaBadgeText() .. ")"
UI.RefreshSwitchButtons()

if State.CurrentSea == 0 then
    State.InitErrorReason = "Unsupported PlaceId: " .. tostring(game.PlaceId)
    State.Running = false; State.Alive = false
    UI.SyncToggleVisuals(); UI.SetStatus(State.InitErrorReason); Core.DisconnectInputListeners()
    warn("[TineHub] " .. State.InitErrorReason)
    return
end

local Remotes = RS:WaitForChild("Remotes", 30)
State.CommF = Remotes and Remotes:WaitForChild("CommF_", 30)
State.CommE = Remotes and Remotes:FindFirstChild("CommE")
State.RedeemRemote = Remotes and Remotes:FindFirstChild("Redeem")

if not State.CommF then
    State.InitErrorReason = "CommF_ unavailable"
    State.Running = false; State.Alive = false
    UI.SyncToggleVisuals(); UI.SetStatus(State.InitErrorReason); Core.DisconnectInputListeners()
    return
end

-- Tunggu layar opsi Marine / Pirate muncul (bila belum pilih tim), lalu otomatis pilih tim & lanjut eksekusi!
if not Core.WaitAndSelectTeam() then
    State.InitErrorReason = "Team selection timed out"
    State.Running = false; State.Alive = false
    UI.SyncToggleVisuals(); UI.SetStatus(State.InitErrorReason); Core.DisconnectInputListeners()
    return
end

if not LP.Character then
    UI.SetStatus("Waiting spawn...")
    local spawnDl = os.clock() + 20.0
    while State.Alive and (not LP.Character) and os.clock() < spawnDl do
        task.wait(0.15)
    end
end

-- Daftarkan Auto-Execute untuk teleport berikutnya (Sea 1 -> Sea 2 -> Sea 3 / Server Hop)
if Config.AutoExecute then
    Core.SaveConfig()
    Core.QueueAutoExecute()
end

local Data = LP:WaitForChild("Data", 30)
local LevelValue = Data and Data:WaitForChild("Level", 30)

if not LevelValue then
    State.InitErrorReason = "Level data unavailable"
    State.Running = false; State.Alive = false
    UI.SyncToggleVisuals(); UI.SetStatus(State.InitErrorReason); Core.DisconnectInputListeners()
    return
end

Core.StartBackgroundServices()
Core.MarkProgress(nil)
State.MainLoopStarted = true
UI.SetStatus("Ready (" .. UI.GetSeaBadgeText() .. " | " .. Config.WeaponType .. ")")

-- ================= MAIN LOOP =================

task.spawn(function()
    while State.Alive do
        task.wait(0.02)
        if State.Running then
            local ok, err = pcall(Core.Step)
            if not ok then
                UI.SetStatus("Error - check console")
                warn("[TineHub] " .. tostring(err))
            end
        end
    end
end)

print(string.format("[TineHub] Auto Farm v21 Final loaded (Sea %d | PlaceId %d | %s)", State.CurrentSea, game.PlaceId, Config.WeaponType))
