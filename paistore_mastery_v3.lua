--[[
    PaiStore.id - HAUNTED CASTLE MASTERY FARM v3 (tanpa GUI) | Blox Fruits Sea 3
    Taruh file ini di folder Autoexecute executor: otomatis jalan tiap masuk game.
    Otomatis: pilih tim, nyalakan Haki, lalu farm.
    Ganti setelan di bagian Config (Mode, MobFilter, AutoStatsMode, dll).
    Stop:       getgenv().PaiStoreMasteryStop()
    Reset stat: getgenv().PaiStoreResetStat()   (bayar 2.500 Fragment)
]]

if not game:IsLoaded() then game.Loaded:Wait() end

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local VU = game:GetService("VirtualUser")
local RunService = game:GetService("RunService")
local VIM = nil
pcall(function() VIM = game:GetService("VirtualInputManager") end)

local LP = Players.LocalPlayer
local env = (typeof(getgenv) == "function" and getgenv()) or _G

-- Bersihkan instance lama (script dijalankan ulang)
if env.PaiStoreMasteryStop then pcall(env.PaiStoreMasteryStop) end
pcall(function()
    local roots = {}
    if typeof(gethui) == "function" then
        local h = gethui()
        if h then table.insert(roots, h) end
    end
    local pg = LP:FindFirstChild("PlayerGui")
    if pg then table.insert(roots, pg) end
    pcall(function() table.insert(roots, game:GetService("CoreGui")) end)
    for _, r in ipairs(roots) do
        for _, child in ipairs(r:GetChildren()) do
            if child:IsA("ScreenGui") and child.Name == "PaiStore_Mastery" then child:Destroy() end
        end
    end
end)

-- ================= CONFIG & STATE =================

local Config = {
    SeaPlaceIds = { 7449423635, 100117331123089 },   -- Sea 3

    Team = "Pirates",              -- "Pirates" atau "Marines"
    AutoHaki = true,
    Mode = "Fruit",                -- "Fruit" atau "Gun"
    MobKeywords = { "Reborn Skeleton", "Living Zombie", "Demonic Soul", "Mummy" },
    MobFilter = "ALL",             -- "ALL" atau salah satu keyword di atas
    Skills = { Z = true, X = true, C = true, V = true, F = true },
    SkillOrder = { "Z", "X", "C", "V", "F" },
    SkillGap = 0.30,               -- jeda antar tekan skill buah (detik)
    KeyHold = 0.07,                -- lama tombol ditahan
    GunGap = 0.22,                 -- jeda antar tembakan gun
    GunSkillKeys = { Z = true, X = true },   -- skill gun yang dipakai (jika dicentang di UI)
    GunSkillGap = 0.45,            -- jeda antar skill gun

    MeleeFirst = true,             -- pukul pakai Melee dulu, ganti ke Gun/Buah saat HP mob <= FinishPct
    FinishPct = 20,
    FinishMin = 5,
    FinishMax = 60,
    MeleeGap = 0.05,               -- jeda antar paket hit Net (Fast Attack, dikirim dari Heartbeat)
    NativeGap = 0.14,              -- swing asli (LeftClickRemote + CombatFramework + Activate) tiap sekian detik sebagai jaring pengaman
    MeleeAtkRadius = 60,           -- semua mob dalam radius ini (dari karakter) ikut kena hit Net
    MaxHitBatch = 10,              -- maks mob per paket hit

    HoverHeight = 25,
    HoverMin = 10,
    HoverMax = 60,
    TweenSpeed = 280,

    BringMob = true,
    BringRadius = 150,             -- mob dalam radius ini dari target ikut ditarik
    BringNearRadius = 50,          -- mob sedekat ini SELALU ditarik (posisi server tetap dalam jangkauan hit)
    StopAtMastery = true,
    MasteryCap = 600,
    SearchRadius = 700,            -- radius cari mob dari titik farm (jika titik farm di-set)
    StuckTime = 10,                -- mob tanpa kena damage selama ini -> di-skip sementara
    StuckTimeFruit = 25,           -- mode Buah (fase finish): skill punya cooldown, jadi batas stuck lebih longgar
    BlacklistTime = 20,
    PhantomAfter = 0.8,            -- target hasil tarikan tanpa damage selama ini = phantom -> kembalikan posisinya
    PhantomAfterFruit = 3.5,       -- sama, tapi fase Buah (cooldown skill bukan tanda phantom)

    ToolName = nil,                -- nama Gun / Buah yang dilatih (nil = otomatis: yang pertama ketemu di inventory)

    -- Stat & Reset Stat (NPC Plokster: Sea 3 di Castle on the Sea)
    AutoStatsMode = "OFF",         -- "OFF" / "Melee" / "Defense" / "Sword" / "Gun" / "Fruit" (tombol Stat memutar StatModes)
    StatModes = { "OFF", "Melee", "Defense", "Sword", "Gun", "Fruit" },
    MaxStatLevel = 2800,
    StatInterval = 3,              -- jeda cek poin (detik) saat farm jalan
    StatSettle = 6,                -- pilihan stat harus bertahan segini lama sebelum poin dialokasi (cegah poin terpakai saat tombol diputar)
    StatResetCost = 2500,          -- Fragment yang dibayar
    StatResetConfirmWindow = 5,    -- tap Reset Stat dua kali dalam jendela ini (cegah salah pencet)
    PloksterFallback = Vector3.new(-5075, 315, -3150),   -- perkiraan Castle on the Sea, dipakai bila Plokster belum ter-stream

    -- Perkiraan lokasi Haunted Castle (Sea 3) untuk memancing streaming. Tidak dipakai jika Titik Farm sudah di-set.
    FallbackSpots = {
        Vector3.new(-9516, 175, 6078),
        Vector3.new(-9547, 70, 6340),
        Vector3.new(-9712, 205, 6193),
        Vector3.new(-8763, 170, 6160),
        Vector3.new(-10144, 140, 5925),
    },
}

local State = {
    Running = false,
    Traveling = false,
    NextHakiAt = 0,
    Token = 0,
    Locked = false,
    Target = nil,
    TargetRef = nil,
    LastHp = 0,
    LastDmgAt = 0,
    Blacklist = setmetatable({}, { __mode = "k" }),
    Center = nil,
    SpotIndex = 0,
    KeyIndex = 0,
    LastSkillAt = 0,
    LastGunAt = 0,
    AimUntil = 0,
    AimX = 0,
    AimY = 0,
    AimBound = false,
    NextSimAt = 0,
    Kills = 0,
    BV = nil,
    ShootRemote = nil,
    NextShootResolve = 0,
    FinishMob = nil,
    BringOrig = setmetatable({}, { __mode = "k" }),
    NoBring = setmetatable({}, { __mode = "k" }),
    BringFarOk = true,
    PhantomRecoveries = 0,
    BringSeen = 0,
    BringMoved = 0,
    BringOwned = 0,
    LastMeleeAt = 0,
    LastSwingAt = 0,
    ComboStep = 0,
    MeleeAlt = false,
    NetAtk = nil,
    NetHit = nil,
    NextNetResolve = 0,
    CommF = nil,
    AtkPhase = nil,            -- "MELEE" / "GUN" / "FRUIT": fase serangan aktif (Fast Attack Heartbeat hanya jalan saat MELEE)
    AtkTool = nil,
    CombatController = nil,
    NextCombatAt = 0,
    HitAlt = false,
    NameCache = setmetatable({}, { __mode = "k" }),
    NextUiAt = 0,
    StatBusy = false,          -- true selama alur Reset Stat berjalan (farm dijeda)
    StatArmedUntil = 0,        -- tap pertama Reset Stat: siap konfirmasi sampai waktu ini
    StatPickedAt = 0,
    NextStatAt = 0,
    StatNoGain = 0,
}

local Core = {}
local Conn = {}

local MELEE_NAMES = {
    ["combat"] = true, ["black leg"] = true, ["dark step"] = true, ["electro"] = true, ["electric"] = true,
    ["water kung fu"] = true, ["fishman karate"] = true, ["dragon breath"] = true, ["dragon claw"] = true,
    ["superhuman"] = true, ["death step"] = true, ["sharkman karate"] = true, ["electric claw"] = true,
    ["dragon talon"] = true, ["godhuman"] = true, ["sanguine art"] = true,
}

-- ================= HELPERS =================

function Core.SetStatus(text)
    State.Status = tostring(text)   -- tanpa GUI: cek lewat State bila perlu
end

function Core.IsSea3()
    for _, id in ipairs(Config.SeaPlaceIds) do
        if game.PlaceId == id then return true end
    end
    return false
end

function Core.GetChar()
    local char = LP.Character
    if not char then return nil end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if hum and root and hum.Health > 0 then return char, hum, root end
    return nil
end

function Core.GetMobRoot(mob)
    if not mob then return nil end
    return mob:FindFirstChild("HumanoidRootPart")
        or (mob:IsA("Model") and mob.PrimaryPart)
        or mob:FindFirstChild("UpperTorso")
        or mob:FindFirstChild("Torso")
        or mob:FindFirstChild("Head")
end

-- true jika part disimulasikan oleh client lokal (mob boleh digeser tanpa jadi phantom)
function Core.IsOwner(part)
    if not part or not part.Parent then return false end
    local target = part
    local okRoot, asm = pcall(function() return part.AssemblyRootPart end)
    if okRoot and typeof(asm) == "Instance" and asm:IsA("BasePart") then target = asm end
    if typeof(isnetworkowner) == "function" then
        local ok, owned = pcall(isnetworkowner, target)
        if ok and owned == true then return true end
    end
    -- cadangan: ReceiveAge == 0 berarti part disimulasikan client lokal
    local okAge, age = pcall(function() return target.ReceiveAge end)
    if okAge and typeof(age) == "number" then return age == 0 end
    return false
end

function Core.NameOk(mob)
    local cached = State.NameCache[mob]
    if cached and cached.f == Config.MobFilter then return cached.ok end
    local ok = Core.NameOkRaw(mob)
    State.NameCache[mob] = { f = Config.MobFilter, ok = ok }
    return ok
end

function Core.NameOkRaw(mob)
    local low = string.lower(mob.Name)
    local dn = ""
    local h = mob:FindFirstChildOfClass("Humanoid")
    if h and h.DisplayName then dn = string.lower(h.DisplayName) end
    local function has(want)
        want = string.lower(want)
        if string.find(low, want, 1, true) then return true end
        if dn ~= "" and string.find(dn, want, 1, true) then return true end
        return false
    end
    if Config.MobFilter ~= "ALL" then return has(Config.MobFilter) end
    for _, kw in ipairs(Config.MobKeywords) do
        if has(kw) then return true end
    end
    return false
end

function Core.IsBlacklisted(mob)
    local exp = State.Blacklist[mob]
    if not exp then return false end
    if os.clock() >= exp then State.Blacklist[mob] = nil; return false end
    return true
end

function Core.RequestStream(pos)
    task.spawn(function()
        pcall(function()
            if typeof(LP.RequestStreamAroundAsync) == "function" then LP:RequestStreamAroundAsync(pos) end
        end)
    end)
end

function Core.BoostSim()
    pcall(function() if typeof(setsimulationradius) == "function" then setsimulationradius(1e9, 1e9) end end)
    pcall(function()
        if typeof(sethiddenproperty) == "function" then
            sethiddenproperty(LP, "SimulationRadius", 1e9)
            sethiddenproperty(LP, "MaximumSimulationRadius", 1e9)
        end
    end)
end

-- ================= PHYSICS: STABILIZER, NOCLIP, TWEEN =================

function Core.EnableStabilizer(root)
    if not root or not root.Parent then return end
    if not State.BV or State.BV.Parent ~= root then
        if State.BV then pcall(function() State.BV:Destroy() end) end
        local bv = Instance.new("BodyVelocity")
        bv.Name = "PaiStoreBV"
        bv.P = 1250
        bv.Velocity = Vector3.zero
        bv.MaxForce = Vector3.new(9e9, 9e9, 9e9)
        bv.Parent = root
        State.BV = bv
    else
        State.BV.Velocity = Vector3.zero
    end
end

function Core.DisableStabilizer()
    if State.BV then pcall(function() State.BV:Destroy() end); State.BV = nil end
end

function Core.RestoreCollision()
    local char = LP.Character
    if not char then return end
    for _, name in ipairs({ "HumanoidRootPart", "Torso", "UpperTorso", "LowerTorso", "Head" }) do
        local p = char:FindFirstChild(name)
        if p and p:IsA("BasePart") then pcall(function() p.CanCollide = true end) end
    end
end

-- Terbang per frame (tembus tembok). Kalau tujuan lebih tinggi: naik lurus dulu, baru ke samping.
function Core.Travel(goalPos, label)
    local token = State.Token
    local _, _, start = Core.GetChar()
    if not start then return false end
    local deadline = os.clock() + (goalPos - start.Position).Magnitude / Config.TweenSpeed * 3 + 10
    State.Traveling = true
    local arrived = false
    while State.Running and State.Token == token and os.clock() < deadline do
        local dt = RunService.Heartbeat:Wait()
        local _, _, root = Core.GetChar()
        if not root then break end
        local pos = root.Position
        local dist = (goalPos - pos).Magnitude
        if dist <= 10 then arrived = true; break end
        local aim = goalPos
        if goalPos.Y - pos.Y > 8 then aim = Vector3.new(pos.X, goalPos.Y, pos.Z) end
        local diff = aim - pos
        local step = math.min(diff.Magnitude, Config.TweenSpeed * math.min(dt, 0.1))
        Core.EnableStabilizer(root)
        root.CFrame = root.CFrame + diff.Unit * step
        root.AssemblyLinearVelocity = Vector3.zero
        Core.SetStatus(string.format("%s (%d studs)", label, math.floor(dist)))
    end
    State.Traveling = false
    Core.RequestStream(goalPos)
    return arrived
end

-- Haki (Buso) otomatis. "Buso" bersifat on/off, jadi hanya dipanggil saat belum aktif.
function Core.AutoHaki()
    if not Config.AutoHaki then return end
    local now = os.clock()
    if now < State.NextHakiAt then return end
    local char = Core.GetChar()
    if not char or char:FindFirstChild("HasBuso") then return end
    local remote = Core.GetCommF()
    if not remote then return end
    State.NextHakiAt = now + 3
    task.spawn(function() pcall(function() remote:InvokeServer("Buso") end) end)
end

-- ================= TOOL, MASTERY, AIM =================

function Core.WantedTip()
    return (Config.Mode == "Gun") and "Gun" or "Blox Fruit"
end

function Core.IsMeleeTool(t)
    if not t or not t:IsA("Tool") then return false end
    local tip = t.ToolTip or ""
    if tip == "Melee" or tip == "Fighting Style" then return true end
    return MELEE_NAMES[string.lower(t.Name)] == true
end

-- wantMelee = true: cari tool Melee (pembuka); false: cari tool mastery (Gun / Blox Fruit sesuai Mode)
function Core.FindTool(char, wantMelee)
    local wantTip = Core.WantedTip()
    local function match(t)
        if not t or not t:IsA("Tool") then return false end
        if wantMelee then return Core.IsMeleeTool(t) end
        if (t.ToolTip or "") ~= wantTip then return false end
        if Config.ToolName and t.Name ~= Config.ToolName then return false end
        return true
    end
    local eq = char:FindFirstChildOfClass("Tool")
    if match(eq) then return eq end
    local bp = LP:FindFirstChild("Backpack")
    if bp then
        for _, t in ipairs(bp:GetChildren()) do
            if match(t) then return t end
        end
        if wantMelee then
            -- cadangan: tool apa pun yang bukan Fruit/Gun/Sword/Key
            for _, t in ipairs(bp:GetChildren()) do
                if t:IsA("Tool") then
                    local tip = t.ToolTip or ""
                    if tip ~= "Blox Fruit" and tip ~= "Gun" and tip ~= "Sword" and t.Name ~= "Key" then return t end
                end
            end
        end
    end
    return nil
end

-- Daftar nama Gun / Buah (sesuai Mode) yang ada di karakter + Backpack, untuk tombol "Senjata"
function Core.ListMasteryTools()
    local tip = Core.WantedTip()
    local names, seen = {}, {}
    local function scan(container)
        if not container then return end
        for _, t in ipairs(container:GetChildren()) do
            if t:IsA("Tool") and (t.ToolTip or "") == tip and not seen[t.Name] then
                seen[t.Name] = true
                names[#names + 1] = t.Name
            end
        end
    end
    scan(LP.Character)
    scan(LP:FindFirstChild("Backpack"))
    table.sort(names)
    return names
end

function Core.ReadMastery(tool)
    if not tool then return nil end
    local lv = tool:FindFirstChild("Level")
    if lv then
        local ok, v = pcall(function() return lv.Value end)
        if ok and typeof(v) == "number" then return v end
    end
    local okA, a = pcall(function() return tool:GetAttribute("Level") end)
    if okA and typeof(a) == "number" then return a end
    return nil
end

function Core.EnsureAimBind()
    if State.AimBound then return end
    local ok = pcall(function()
        RunService:BindToRenderStep("PaiStoreAim", Enum.RenderPriority.Camera.Value + 1, function()
            if os.clock() > State.AimUntil or not State.Running then return end
            local mob = State.Target
            local mr = mob and mob.Parent and Core.GetMobRoot(mob)
            local cam = workspace.CurrentCamera
            if not mr or not cam then return end
            local cp = cam.CFrame.Position
            if (mr.Position - cp).Magnitude > 1 then cam.CFrame = CFrame.lookAt(cp, mr.Position) end
        end)
    end)
    if ok then State.AimBound = true end
end

-- Arahkan kamera + kursor virtual ke mob (skill buah / tembakan gun berbasis mouse)
function Core.AimAt(mobRoot)
    State.AimUntil = os.clock() + 0.5
    Core.EnsureAimBind()
    local cam = workspace.CurrentCamera
    if not cam then return end
    pcall(function()
        cam.CFrame = CFrame.lookAt(cam.CFrame.Position, mobRoot.Position)
        local vp, onScreen = cam:WorldToViewportPoint(mobRoot.Position)
        local x, y = vp.X, vp.Y
        if not onScreen then x, y = cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5 end
        State.AimX, State.AimY = x, y
        if VIM then VIM:SendMouseMoveEvent(x, y, game) end
    end)
end

-- ================= ATTACK: FRUIT & GUN =================

function Core.PressKey(keyCode)
    if not VIM or not keyCode then return end
    local ok = pcall(function() VIM:SendKeyEvent(true, keyCode, false, game) end)
    if not ok then return end
    task.delay(Config.KeyHold, function()
        pcall(function() VIM:SendKeyEvent(false, keyCode, false, game) end)
    end)
end

-- Tekan satu skill (memutar antar skill yang dicentang). allowed = tabel huruf yang boleh (nil = semua).
function Core.PressSkill(mobRoot, allowed, gap)
    local now = os.clock()
    if (now - State.LastSkillAt) < gap then return end
    local enabled = {}
    for _, k in ipairs(Config.SkillOrder) do
        if Config.Skills[k] and ((not allowed) or allowed[k]) then enabled[#enabled + 1] = k end
    end
    if #enabled == 0 then return end
    State.LastSkillAt = now
    State.KeyIndex = (State.KeyIndex % #enabled) + 1
    local okKey, keyCode = pcall(function() return Enum.KeyCode[enabled[State.KeyIndex]] end)
    if not okKey or not keyCode then return end
    Core.AimAt(mobRoot)
    Core.PressKey(keyCode)
end

function Core.ResolveShootRemote()
    if State.ShootRemote and State.ShootRemote.Parent then return State.ShootRemote end
    local now = os.clock()
    if now < State.NextShootResolve then return nil end
    State.NextShootResolve = now + 3
    pcall(function()
        local modules = RS:FindFirstChild("Modules")
        local net = modules and modules:FindFirstChild("Net")
        if net then
            local r = net:FindFirstChild("RE/ShootGunEvent")
            if not r then
                for _, d in ipairs(net:GetDescendants()) do
                    if d:IsA("RemoteEvent") and (d.Name == "RE/ShootGunEvent" or d.Name == "ShootGunEvent") then r = d; break end
                end
            end
            State.ShootRemote = r
        end
    end)
    return State.ShootRemote
end

function Core.GunShoot(tool, mobRoot)
    local now = os.clock()
    if (now - State.LastGunAt) < Config.GunGap then return end
    State.LastGunAt = now
    Core.AimAt(mobRoot)
    local aimPos = mobRoot.Position

    -- Lapis 1: remote Net milik game (format argumen: posisi + daftar part target)
    local net = Core.ResolveShootRemote()
    if net then pcall(function() net:FireServer(aimPos, { mobRoot }) end) end

    -- Lapis 2: remote di dalam tool (gun versi lama)
    pcall(function()
        local rf = tool:FindFirstChild("RemoteFunctionShoot")
        if rf and rf:IsA("RemoteFunction") then
            task.spawn(function() pcall(function() rf:InvokeServer(aimPos, mobRoot) end) end)
        elseif rf and rf:IsA("RemoteEvent") then
            rf:FireServer(aimPos, mobRoot)
        end
    end)

    -- Lapis 3: tembak native (Activate + klik virtual ke arah mob)
    pcall(function() tool:Activate() end)
    if VIM then
        pcall(function()
            VIM:SendMouseButtonEvent(State.AimX, State.AimY, 0, true, game, 0)
            task.delay(0.03, function()
                pcall(function() VIM:SendMouseButtonEvent(State.AimX, State.AimY, 0, false, game, 0) end)
            end)
        end)
    end
end

function Core.ResolveMeleeRemotes()
    if State.NetAtk and State.NetAtk.Parent and State.NetHit and State.NetHit.Parent then return State.NetAtk, State.NetHit end
    local now = os.clock()
    if now < State.NextNetResolve then return State.NetAtk, State.NetHit end
    State.NextNetResolve = now + 3
    pcall(function()
        local modules = RS:FindFirstChild("Modules")
        local net = modules and modules:FindFirstChild("Net")
        if net then
            State.NetAtk = net:FindFirstChild("RE/RegisterAttack")
            State.NetHit = net:FindFirstChild("RE/RegisterHit")
            if not State.NetAtk or not State.NetHit then
                for _, d in ipairs(net:GetDescendants()) do
                    if d:IsA("RemoteEvent") then
                        if not State.NetAtk and (d.Name == "RE/RegisterAttack" or d.Name == "RegisterAttack") then
                            State.NetAtk = d
                        elseif not State.NetHit and (d.Name == "RE/RegisterHit" or d.Name == "RegisterHit") then
                            State.NetHit = d
                        end
                    end
                end
            end
        end
    end)
    return State.NetAtk, State.NetHit
end

-- ---- FAST ATTACK (fase Melee) ----
-- CombatFramework controller game (bila bisa dibaca executor): dipakai untuk reset cooldown + attack asli
function Core.GetCombatController()
    if State.CombatController and State.CombatController.activeController then return State.CombatController end
    local now = os.clock()
    if now < State.NextCombatAt then return nil end
    State.NextCombatAt = now + 3
    pcall(function()
        local ps = LP:FindFirstChild("PlayerScripts")
        local cfScript = ps and ps:FindFirstChild("CombatFramework")
        if cfScript then
            local req = require(cfScript)
            if typeof(req) == "table" and req.activeController then
                State.CombatController = req
                return
            elseif typeof(req) == "function" and typeof(getupvalues) == "function" then
                local ups = getupvalues(req)
                if ups and ups[2] then State.CombatController = ups[2] end
            end
        end
    end)
    return State.CombatController
end

-- Kumpulkan mob yang ikut kena hit Net: target utama + semua mob dalam radius yang HP-nya masih > FinishPct
-- (mob yang sudah <= FinishPct tidak dipukul lagi supaya tetap hidup untuk difinish dengan Gun/Buah).
function Core.CollectMeleeHits(root, target, alt)
    local enemies = workspace:FindFirstChild("Enemies")
    local list = {}
    if not enemies then return list end
    local rp = root.Position
    local function partOf(m, mr)
        if alt then return m:FindFirstChild("HumanoidRootPart") or mr end
        return m:FindFirstChild("Head") or m:FindFirstChild("RightLowerArm") or m:FindFirstChild("UpperTorso") or mr
    end
    local tr = Core.GetMobRoot(target)
    if tr then list[1] = { target, partOf(target, tr) } end
    local cands = {}
    for _, m in ipairs(enemies:GetChildren()) do
        if m ~= target and Core.NameOk(m) and not Core.IsBlacklisted(m) then
            local h = m:FindFirstChildOfClass("Humanoid")
            local r = Core.GetMobRoot(m)
            if h and r and h.Health > 0 then
                local d = (r.Position - rp).Magnitude
                local pct = (h.MaxHealth > 0) and (h.Health / h.MaxHealth * 100) or 100
                if d <= Config.MeleeAtkRadius and pct > Config.FinishPct then
                    cands[#cands + 1] = { m = m, r = r, d = d }
                end
            end
        end
    end
    table.sort(cands, function(a, b) return a.d < b.d end)
    for i = 1, math.min(#cands, Config.MaxHitBatch - 1) do
        list[#list + 1] = { cands[i].m, partOf(cands[i].m, cands[i].r) }
    end
    return list
end

-- Swing asli (jaring pengaman bila remote Net sesekali ditolak server)
function Core.NativeM1(root, tool, mobRoot)
    local lcr = tool:FindFirstChild("LeftClickRemote")
    if lcr and lcr:IsA("RemoteEvent") then
        State.ComboStep = (State.ComboStep % 3) + 1
        local dir = mobRoot.Position - root.Position
        if dir.Magnitude > 0.1 then dir = dir.Unit else dir = root.CFrame.LookVector end
        pcall(function() lcr:FireServer(dir, State.ComboStep) end)
    end
    local cf = Core.GetCombatController()
    local ac = cf and cf.activeController
    if ac then
        pcall(function()
            ac.timeToNextAttack = 0
            ac.attacking = false
            ac.blocking = false
            ac.hitboxMagnitude = Config.MeleeAtkRadius
            if ac.blades and #ac.blades > 0 and typeof(ac.attack) == "function" then ac:attack() end
        end)
    end
    pcall(function() tool:Activate() end)
end

-- Satu siklus Fast Attack: paket hit Net ke SEMUA mob terkumpul (hasil Bring) + swing asli berkala.
-- Dipanggil dari Heartbeat (Conn.Fast), bukan dari Step, supaya tidak tertahan jeda loop utama.
function Core.MeleeHit(root, tool, mob, mobRoot)
    local now = os.clock()
    if (now - State.LastMeleeAt) < Config.MeleeGap then return end
    State.LastMeleeAt = now

    -- tanpa damage > 0.6 detik: bergantian bagian tubuh yang dikirim + bergantian format payload
    local missMode = (now - State.LastDmgAt) > 0.6
    local alt = missMode and (math.floor(now * 3) % 2 == 0)
    local hits = Core.CollectMeleeHits(root, mob, alt)
    local primary = hits[1] and hits[1][2]
    local regAtk, regHit = Core.ResolveMeleeRemotes()
    if primary and regAtk and regHit then
        pcall(function()
            regAtk:FireServer(0)
            if missMode then
                State.HitAlt = not State.HitAlt
                if State.HitAlt then
                    regHit:FireServer(primary, hits)
                else
                    regHit:FireServer(primary, { hits[1] })
                end
            else
                regHit:FireServer(primary, hits)
            end
        end)
    end

    if (now - State.LastSwingAt) >= Config.NativeGap then
        State.LastSwingAt = now
        Core.NativeM1(root, tool, mobRoot)
    end
end

-- Kembalikan mob "phantom" (digeser di layar client tapi posisi server tetap) ke posisi aslinya
function Core.RestoreOrig(mob)
    local orig = State.BringOrig[mob]
    if not orig then return end
    State.BringOrig[mob] = nil
    local r = Core.GetMobRoot(mob)
    if r then
        pcall(function()
            r.CFrame = orig
            r.AssemblyLinearVelocity = Vector3.zero
        end)
    end
end

function Core.RestoreAllOrig(exceptMob)
    for mob in pairs(State.BringOrig) do
        if mob ~= exceptMob and mob.Parent then
            local r = Core.GetMobRoot(mob)
            if r and Core.IsOwner(r) then
                State.BringOrig[mob] = nil
            else
                Core.RestoreOrig(mob)
                State.NoBring[mob] = os.clock() + 3
            end
        end
    end
end

-- Tarik mob lain ke posisi target (target utama TIDAK digeser agar posisi servernya tidak desync).
-- Mob milik client (atau dekat target) selalu ditarik; mob jauh yang kepemilikannya tak terbukti ditarik selama
-- server belum menolak (BringFarOk). Dipanggil tiap frame dari Heartbeat supaya mob tidak sempat jalan balik.
function Core.Bring(target, targetRoot)
    local enemies = workspace:FindFirstChild("Enemies")
    if not enemies then return end
    local anchor = CFrame.new(targetRoot.Position)
    local seen, moved, owned = 0, 0, 0
    local now = os.clock()

    -- tahan target utama di tempat (tanpa teleport)
    local th = target:FindFirstChildOfClass("Humanoid")
    pcall(function()
        if th and (th.WalkSpeed ~= 0 or th.JumpPower ~= 0) then th.WalkSpeed = 0; th.JumpPower = 0 end
        targetRoot.CanCollide = false
        targetRoot.AssemblyLinearVelocity = Vector3.zero
        targetRoot.AssemblyAngularVelocity = Vector3.zero
    end)

    for _, mob in ipairs(enemies:GetChildren()) do
        if mob ~= target and Core.NameOk(mob) and not Core.IsBlacklisted(mob) then
            local exp = State.NoBring[mob]
            if exp and now >= exp then State.NoBring[mob] = nil; exp = nil end
            local h = mob:FindFirstChildOfClass("Humanoid")
            local r = Core.GetMobRoot(mob)
            if (not exp) and h and r and h.Health > 0 then
                local dist = (r.Position - targetRoot.Position).Magnitude
                if dist <= Config.BringRadius then
                    seen = seen + 1
                    local strict = Core.IsOwner(r)
                    if strict then
                        owned = owned + 1
                        State.BringOrig[mob] = nil
                    end
                    if strict or dist <= Config.BringNearRadius or State.BringFarOk then
                        moved = moved + 1
                        pcall(function()
                            if dist > 3 then
                                if (not strict) and not State.BringOrig[mob] then State.BringOrig[mob] = r.CFrame end
                                r.CFrame = anchor
                            end
                            r.CanCollide = false
                            for _, pn in ipairs({ "Head", "Torso", "UpperTorso", "LowerTorso" }) do
                                local pt = mob:FindFirstChild(pn)
                                if pt and pt:IsA("BasePart") and pt.CanCollide then pt.CanCollide = false end
                            end
                            r.AssemblyLinearVelocity = Vector3.zero
                            r.AssemblyAngularVelocity = Vector3.zero
                            if h.WalkSpeed ~= 0 or h.JumpPower ~= 0 then h.WalkSpeed = 0; h.JumpPower = 0 end
                        end)
                    end
                end
            end
        end
    end
    State.BringSeen, State.BringMoved, State.BringOwned = seen, moved, owned
end

-- Target tanpa damage >= 0.8 detik padahal hasil tarikan (bukan milik client) = phantom -> kembalikan ke posisi asli.
-- Setelah 2x, anggap server menolak tarikan jauh: batasi tarikan ke mob dekat saja.
function Core.TryRecoverPhantom(mob, mobRoot, noDmg, after)
    if noDmg < (after or Config.PhantomAfter) or not State.BringOrig[mob] then return false end
    if Core.IsOwner(mobRoot) then
        State.BringOrig[mob] = nil
        return false
    end
    Core.RestoreOrig(mob)
    State.NoBring[mob] = os.clock() + 12
    State.PhantomRecoveries = State.PhantomRecoveries + 1
    if State.BringFarOk and State.PhantomRecoveries >= 2 then
        State.BringFarOk = false
        Core.RestoreAllOrig(mob)
        warn("[PaiStore] Server menolak tarikan jauh (mob phantom). Bring dibatasi ke mob dalam radius " .. tostring(Config.BringNearRadius) .. " studs.")
    end
    State.LastDmgAt = os.clock()
    Core.SetStatus("Recover posisi mob...")
    return true
end

-- ================= TARGETING & MAIN LOOP =================

function Core.FindTarget(root)
    local enemies = workspace:FindFirstChild("Enemies")
    if not enemies then return nil end
    local ref = root.Position
    local best, bestD = nil, math.huge
    for _, mob in ipairs(enemies:GetChildren()) do
        local h = mob:FindFirstChildOfClass("Humanoid")
        local r = Core.GetMobRoot(mob)
        if h and r and h.Health > 0 and Core.NameOk(mob) and not Core.IsBlacklisted(mob) then
            local inArea = true
            if State.Center and (r.Position - State.Center).Magnitude > Config.SearchRadius then inArea = false end
            if inArea then
                local d = (r.Position - ref).Magnitude
                if d < bestD then best, bestD = mob, d end
            end
        end
    end
    return best
end

function Core.SearchSpot(token)
    local spots = State.Center and { State.Center } or Config.FallbackSpots
    State.SpotIndex = (State.SpotIndex % #spots) + 1
    local spot = spots[State.SpotIndex]
    Core.Travel(spot, "Ke Haunted Castle")
    local dl = os.clock() + 2.5
    while State.Running and State.Token == token and os.clock() < dl do
        local _, _, r = Core.GetChar()
        if r and Core.FindTarget(r) then return end
        Core.SetStatus("Menunggu mob muncul...")
        task.wait(0.2)
    end
end

function Core.Step(token)
    local char, hum, root = Core.GetChar()
    if not root then
        State.Locked = false
        State.Target = nil
        Core.SetStatus("Menunggu respawn...")
        task.wait(0.5)
        return
    end

    local now = os.clock()
    if now >= State.NextSimAt then State.NextSimAt = now + 5; Core.BoostSim() end

    Core.AutoHaki()

    local mastTool = Core.FindTool(char, false)
    Core.ProcessAutoStats(false)
    if not mastTool then
        State.Locked = false
        Core.SetStatus((Config.Mode == "Gun") and "Gun tidak ditemukan di inventory!" or "Buah tidak ditemukan di inventory!")
        task.wait(0.7)
        return
    end

    if Config.StopAtMastery then
        local m = Core.ReadMastery(mastTool)
        if m and m >= Config.MasteryCap then
            Core.Stop(string.format("Selesai! %s mastery %d (max)", mastTool.Name, m))
            return
        end
    end

    Core.EnableStabilizer(root)

    -- validasi target
    local mob = State.Target
    if mob then
        local h = mob:FindFirstChildOfClass("Humanoid")
        if not mob.Parent or not h or h.Health <= 0 then
            if mob == State.TargetRef and (not h or h.Health <= 0) then State.Kills = State.Kills + 1 end
            State.Target = nil
            mob = nil
            State.Locked = false
        elseif Core.IsBlacklisted(mob) or not Core.NameOk(mob) then
            State.Target = nil
            mob = nil
            State.Locked = false
        end
    end

    if not mob then
        mob = Core.FindTarget(root)
        if not mob then
            State.Locked = false
            Core.SearchSpot(token)
            return
        end
        State.Target = mob
    end

    local mobHum = mob:FindFirstChildOfClass("Humanoid")
    local mobRoot = Core.GetMobRoot(mob)
    if not mobHum or not mobRoot then
        State.Target = nil
        return
    end

    -- reset pelacak saat ganti target
    if State.TargetRef ~= mob then
        State.TargetRef = mob
        State.LastHp = mobHum.Health
        State.LastDmgAt = now
    end

    -- fase serangan: Melee dulu, ganti ke senjata mastery saat HP% <= FinishPct (dan tetap begitu untuk mob ini)
    local pct = 100
    if mobHum.MaxHealth and mobHum.MaxHealth > 0 then pct = (mobHum.Health / mobHum.MaxHealth) * 100 end
    local useMelee = false
    if Config.MeleeFirst then
        if State.FinishMob == mob then
            useMelee = false
        elseif pct > Config.FinishPct then
            useMelee = true
        else
            State.FinishMob = mob
            State.LastDmgAt = now      -- fase baru: beri waktu penuh sebelum dianggap stuck / phantom
        end
    end
    local tool = mastTool
    if useMelee then
        local mt = Core.FindTool(char, true)
        if mt then
            tool = mt
        else
            useMelee = false
            State.FinishMob = mob
            State.LastDmgAt = now
            Core.SetStatus("Tool Melee tidak ketemu, langsung pakai senjata mastery")
        end
    end

    -- dekati target (tween) jika masih jauh; dekat = dikunci oleh combat-lock Heartbeat
    -- (waktu perjalanan tidak dihitung sebagai "tanpa damage": timer baru mulai setelah tiba)
    local hoverPos = mobRoot.Position + Vector3.new(0, Config.HoverHeight, 7)
    if (root.Position - hoverPos).Magnitude > 45 then
        State.Locked = false
        State.AtkPhase = nil
        Core.Travel(hoverPos, "Ke " .. mob.Name)
        State.LastDmgAt = os.clock()
        return
    end
    State.Locked = true

    -- lacak damage: mob yang tidak kena damage terlalu lama di-skip sementara.
    -- Fase Buah: skill punya cooldown, jeda tanpa damage itu wajar => batas phantom/stuck lebih longgar
    -- (kalau tidak, mob hasil tarikan salah dikira phantom dan tarikan jauh malah dimatikan).
    if mobHum.Health < State.LastHp then
        State.LastHp = mobHum.Health
        State.LastDmgAt = now
    end
    local fruitFinish = (not useMelee) and Config.Mode == "Fruit"
    local noDmg = now - State.LastDmgAt
    if Core.TryRecoverPhantom(mob, mobRoot, noDmg, fruitFinish and Config.PhantomAfterFruit or Config.PhantomAfter) then return end
    if noDmg > (fruitFinish and Config.StuckTimeFruit or Config.StuckTime) then
        State.Blacklist[mob] = now + Config.BlacklistTime
        State.Target = nil
        State.Locked = false
        State.AtkPhase = nil
        Core.SetStatus("Mob tidak kena damage, ganti target...")
        return
    end


    -- pegang tool sesuai fase
    if tool.Parent ~= char then
        State.AtkPhase = nil
        pcall(function() hum:EquipTool(tool) end)
        task.wait(0.12)
        return
    end

    local phase
    if useMelee then
        phase = "MELEE"
        State.AtkTool = tool          -- pukulan dikirim oleh Conn.Fast (Heartbeat)
    elseif Config.Mode == "Gun" then
        phase = "GUN"
        Core.GunShoot(tool, mobRoot)
        Core.PressSkill(mobRoot, Config.GunSkillKeys, Config.GunSkillGap)
    else
        phase = "FRUIT"
        Core.PressSkill(mobRoot, nil, Config.SkillGap)
    end
    State.AtkPhase = phase

end

function Core.MainLoop(token)
    while State.Running and State.Token == token do
        local ok, err = pcall(Core.Step, token)
        if not ok then
            warn("[PaiStore] " .. tostring(err))
            task.wait(0.5)
        end
        task.wait(0.03)
    end
end

function Core.EnsureConnections()
    if not Conn.Lock then
        -- Combat-lock: kunci posisi melayang di atas mob tiap frame
        Conn.Lock = RunService.Heartbeat:Connect(function()
            if not State.Running or not State.Locked then return end
            local mob = State.Target
            if not mob or not mob.Parent then return end
            local _, _, root = Core.GetChar()
            local mr = Core.GetMobRoot(mob)
            if not root or not mr then return end
            local pos = mr.Position + Vector3.new(0, Config.HoverHeight, 7)
            if (root.Position - pos).Magnitude > 60 then return end
            root.CFrame = CFrame.lookAt(pos, mr.Position)
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        end)
    end
    if not Conn.Fast then
        -- Fast Attack: tiap frame saat fase MELEE (paket hit Net multi-mob + swing asli berkala)
        Conn.Fast = RunService.Heartbeat:Connect(function()
            if not State.Running or not State.Locked or State.AtkPhase ~= "MELEE" then return end
            local mob, tool = State.Target, State.AtkTool
            if not mob or not mob.Parent or not tool or not tool.Parent then return end
            local char, _, root = Core.GetChar()
            if not char or tool.Parent ~= char then return end
            local mh = mob:FindFirstChildOfClass("Humanoid")
            local mr = Core.GetMobRoot(mob)
            if not mh or not mr or mh.Health <= 0 then return end
            if mh.MaxHealth > 0 and (mh.Health / mh.MaxHealth * 100) <= Config.FinishPct then return end
            Core.MeleeHit(root, tool, mob, mr)
        end)
    end
    if not Conn.Bring then
        Conn.Bring = RunService.Heartbeat:Connect(function()
            if not State.Running or not Config.BringMob or not State.Locked then return end
            local mob = State.Target
            if not mob or not mob.Parent then return end
            local mr = Core.GetMobRoot(mob)
            local h = mob:FindFirstChildOfClass("Humanoid")
            if not mr or not h or h.Health <= 0 then return end
            Core.Bring(mob, mr)
        end)
    end
    if not Conn.Noclip then
        Conn.Noclip = RunService.Stepped:Connect(function()
            if not State.Running then return end
            local char = LP.Character
            if not char then return end
            for _, p in ipairs(char:GetDescendants()) do
                if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
            end
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum and State.Traveling then
                hum.Sit = false
                hum:ChangeState(Enum.HumanoidStateType.StrafingNoPhysics)
            end
        end)
    end
    if not Conn.Idled then
        Conn.Idled = LP.Idled:Connect(function()
            pcall(function()
                VU:CaptureController()
                VU:ClickButton2(Vector2.new())
            end)
        end)
    end
end

function Core.Start()
    if State.Running then return end
    if State.StatBusy then
        Core.SetStatus("Reset Stat sedang berjalan, tunggu selesai...")
        return
    end
    if not Core.IsSea3() then
        Core.SetStatus("Harus di Sea 3 (Haunted Castle)!")
        return
    end
    State.Running = true
    State.Token = State.Token + 1
    State.Target = nil
    State.TargetRef = nil
    State.Locked = false
    State.NextSimAt = 0
    State.BringFarOk = true
    State.PhantomRecoveries = 0
    Core.EnsureConnections()
    Core.SetStatus("Mulai...")
    task.spawn(Core.MainLoop, State.Token)
end

function Core.Stop(msg)
    State.Running = false
    State.Token = State.Token + 1
    State.Locked = false
    State.Target = nil
    State.AtkPhase = nil
    Core.DisableStabilizer()
    Core.RestoreCollision()
    pcall(function() Core.RestoreAllOrig(nil) end)
    pcall(function() RunService:UnbindFromRenderStep("PaiStoreAim") end)
    State.AimBound = false
    Core.SetStatus(msg or "Berhenti")
    State.Traveling = false
    print("[PaiStore] " .. tostring(msg or "Berhenti"))
end

-- ================= STAT & RESET STAT (PLOKSTER, 2.500 FRAGMENT) =================

function Core.GetCommF()
    if State.CommF and State.CommF.Parent then return State.CommF end
    local remotes = RS:FindFirstChild("Remotes")
    State.CommF = remotes and remotes:FindFirstChild("CommF_") or nil
    return State.CommF
end

-- InvokeServer dengan batas waktu (RemoteFunction yang tidak dibalas server tidak membekukan alur)
function Core.Invoke(remote, timeout, ...)
    local args = table.pack(...)
    local done, ok, res = false, false, nil
    task.spawn(function()
        ok, res = pcall(function() return remote:InvokeServer(table.unpack(args, 1, args.n)) end)
        done = true
    end)
    local t0 = os.clock()
    while (not done) and (os.clock() - t0) < timeout do task.wait(0.05) end
    return done and ok, res
end

function Core.GetFragments()
    local data = LP:FindFirstChild("Data")
    local fr = data and data:FindFirstChild("Fragments")
    return fr and tonumber(fr.Value) or nil
end

function Core.GetStatPoints()
    local data = LP:FindFirstChild("Data")
    local p = data and data:FindFirstChild("Points")
    return p and tonumber(p.Value) or 0
end

function Core.GetNPCPosition(npc)
    if not npc then return nil end
    if npc:IsA("BasePart") then return npc.Position end
    for _, nm in ipairs({ "HumanoidRootPart", "Torso", "UpperTorso", "Head" }) do
        local p = npc:FindFirstChild(nm)
        if p and p:IsA("BasePart") then return p.Position end
    end
    for _, d in ipairs(npc:GetDescendants()) do
        if d:IsA("BasePart") then return d.Position end
    end
    return nil
end

-- Posisi NPC Plokster: workspace.NPCs, lalu ReplicatedStorage.NPCs, terakhir cari rekursif di workspace
function Core.FindPloksterPos()
    local containers = {}
    local wsNPCs = workspace:FindFirstChild("NPCs")
    if wsNPCs then containers[#containers + 1] = wsNPCs end
    local rsNPCs = RS:FindFirstChild("NPCs")
    if rsNPCs then containers[#containers + 1] = rsNPCs end
    for _, container in ipairs(containers) do
        for _, npc in ipairs(container:GetChildren()) do
            local low = string.lower(npc.Name)
            if string.find(low, "plokster", 1, true) or string.find(low, "polkster", 1, true) then
                local pos = Core.GetNPCPosition(npc)
                if pos and pos.Magnitude > 100 then return pos end   -- abaikan template di (0,0,0)
            end
        end
    end
    for _, nm in ipairs({ "Plokster", "Polkster" }) do
        local inst = workspace:FindFirstChild(nm, true)
        local pos = inst and Core.GetNPCPosition(inst)
        if pos and pos.Magnitude > 100 then return pos end
    end
    return nil
end

-- Nama stat internal Data.Stats / remote AddPoint. "Fruit" di UI = stat Blox Fruit (nama internal game: "Demon Fruit")
function Core.ResolveStatName(mode)
    if mode ~= "Fruit" then return mode end
    local data = LP:FindFirstChild("Data")
    local statsFolder = data and data:FindFirstChild("Stats")
    if statsFolder then
        for _, nm in ipairs({ "Demon Fruit", "Blox Fruit", "Devil Fruit" }) do
            if statsFolder:FindFirstChild(nm) then return nm end
        end
    end
    return "Demon Fruit"
end

-- Alokasi semua poin ke stat pilihan. force = true (setelah Reset Stat): lewati jeda & pengaman pilihan baru.
function Core.ProcessAutoStats(force)
    if Config.AutoStatsMode == "OFF" then return end
    if State.StatBusy and not force then return end
    local now = os.clock()
    if not force then
        if now < State.NextStatAt then return end
        if (now - State.StatPickedAt) < Config.StatSettle then return end
    end
    State.NextStatAt = now + Config.StatInterval
    local remote = Core.GetCommF()
    if not remote then return end

    local statTarget = Core.ResolveStatName(Config.AutoStatsMode)
    local data = LP:FindFirstChild("Data")
    if not data then return end
    local pointsObj = data:FindFirstChild("Points")
    local statsFolder = data:FindFirstChild("Stats")
    local targetStat = statsFolder and statsFolder:FindFirstChild(statTarget)
    local statLevel = targetStat and targetStat:FindFirstChild("Level")
    local pts = pointsObj and tonumber(pointsObj.Value) or 0
    local curLv = statLevel and tonumber(statLevel.Value) or 0
    if pts <= 0 or curLv >= Config.MaxStatLevel then
        State.StatNoGain = 0
        return
    end

    task.spawn(function()
        Core.Invoke(remote, 5, "AddPoint", statTarget, pts)
        task.wait(0.3)
        -- poin tidak berkurang (nama stat salah / stat max)? setelah 3x gagal berhenti spam, coba lagi tiap 20 detik
        local after = pointsObj and tonumber(pointsObj.Value) or pts
        if after >= pts then
            State.StatNoGain = State.StatNoGain + 1
            if State.StatNoGain == 3 then
                warn("[PaiStore] AddPoint '" .. statTarget .. "' tidak mengurangi poin (stat max / nama stat beda). Coba lagi tiap 20 detik.")
            end
            if State.StatNoGain >= 3 then State.NextStatAt = os.clock() + 20 end
        else
            State.StatNoGain = 0
        end
    end)
end

-- Satu alur reset: terbang ke Plokster -> bayar -> cek hasil -> alokasi poin. Return (berhasil, pesan).
function Core.StatResetFlow(token)
    task.wait(0.4)   -- beri waktu Step lama berhenti
    local function alive() return State.Running and State.Token == token end
    local remote = Core.GetCommF()
    if not remote then return false, "Reset batal: remote CommF_ tidak ketemu" end

    Core.SetStatus("Reset Stat: cari Plokster...")
    local pos = Core.FindPloksterPos()
    if not pos then
        Core.SetStatus("Plokster belum ter-stream, ke Castle on the Sea...")
        Core.Travel(Config.PloksterFallback, "Ke Castle on the Sea")
        local dl = os.clock() + 5
        while alive() and (not pos) and os.clock() < dl do
            Core.RequestStream(Config.PloksterFallback)
            task.wait(0.3)
            pos = Core.FindPloksterPos()
        end
    end
    if not alive() then return false, "Reset dibatalkan (STOP)" end
    if not pos then return false, "Plokster tidak ditemukan (Sea 3: rumah kecil di Castle on the Sea)" end

    local stand = pos + Vector3.new(0, 8, 0)
    Core.RequestStream(stand)
    Core.Travel(stand, "Ke Plokster")
    if not alive() then return false, "Reset dibatalkan (STOP)" end
    local _, _, root = Core.GetChar()
    if not root then return false, "Reset batal: karakter mati" end
    if (root.Position - stand).Magnitude > 25 then return false, "Reset batal: gagal sampai ke Plokster" end
    task.wait(0.6)   -- NPC perlu waktu ter-stream

    local fragBefore, ptsBefore = Core.GetFragments(), Core.GetStatPoints()
    Core.SetStatus("Reset Stat: bayar Plokster...")
    local function changed()
        local f, pt = Core.GetFragments(), Core.GetStatPoints()
        return (fragBefore ~= nil and f ~= nil and f < fragBefore) or pt > ptsBefore
    end
    local ok1, r1 = Core.Invoke(remote, 6, "BlackbeardReward", "Refund", "1")
    task.wait(0.6)
    -- langkah "2" hanya dikirim bila langkah "1" belum mengubah poin/Fragment (cegah bayar dua kali)
    local ok2, r2 = nil, nil
    if not changed() then
        ok2, r2 = Core.Invoke(remote, 6, "BlackbeardReward", "Refund", "2")
        task.wait(1.0)
    end
    local fragAfter, ptsAfter = Core.GetFragments(), Core.GetStatPoints()
    print(string.format("[PaiStore] Reset Stat: r1=%s (%s) r2=%s (%s) | poin %s -> %s | fragment %s -> %s",
        tostring(r1), tostring(ok1), tostring(r2), tostring(ok2),
        tostring(ptsBefore), tostring(ptsAfter), tostring(fragBefore), tostring(fragAfter)))

    local paid = (fragBefore ~= nil and fragAfter ~= nil and fragAfter < fragBefore)
    if paid or ptsAfter > ptsBefore then
        State.StatNoGain = 0
        State.NextStatAt = 0
        local spent = (fragBefore and fragAfter) and (fragBefore - fragAfter) or 0
        local tail
        if Config.AutoStatsMode == "OFF" then
            tail = " | Stat OFF: pilih stat lalu poin dialokasi"
        else
            tail = " -> " .. Config.AutoStatsMode
            task.wait(0.3)
            Core.ProcessAutoStats(true)
            task.wait(1.0)
        end
        return true, string.format("Reset OK: poin %d, Fragment -%d%s", ptsAfter, spent, tail)
    end
    return false, "Reset gagal: tidak ada perubahan (cek console)"
end

function Core.RunStatReset()
    if State.StatBusy then return end
    if not Core.IsSea3() then
        Core.SetStatus("Reset Stat: jalankan di Sea 3 (Plokster di Castle on the Sea)")
        return
    end
    local frag = Core.GetFragments()
    if not frag then
        Core.SetStatus("Data Fragment tidak terbaca")
        return
    end
    if frag < Config.StatResetCost then
        Core.SetStatus(string.format("Fragment kurang (%d/%d)", frag, Config.StatResetCost))
        return
    end
    if not Core.GetChar() then
        Core.SetStatus("Karakter belum siap")
        return
    end

    -- jeda farm: token baru mengakhiri MainLoop / Travel lama; Running sementara true agar Travel jalan
    local wasRunning = State.Running
    State.StatBusy = true
    State.Token = State.Token + 1
    local token = State.Token
    State.Running = true
    State.Locked = false
    State.Target = nil
    State.AtkPhase = nil
    pcall(function() Core.RestoreAllOrig(nil) end)
    Core.EnsureConnections()

    task.spawn(function()
        local ok, success, msg = pcall(Core.StatResetFlow, token)
        if not ok then
            warn("[PaiStore] Reset Stat: " .. tostring(success))
            msg = "Reset error - cek console"
        end
        State.StatBusy = false
        if State.Token ~= token then
            -- STOP ditekan saat reset: Core.Stop sudah membereskan semuanya
            return
        end
        print("[PaiStore] " .. tostring(msg))
        if wasRunning then
            Core.SetStatus(msg)
            Core.MainLoop(token)
        else
            Core.Stop(msg)
        end
    end)
end

-- ================= BOOT OTOMATIS (tanpa GUI) =================

if not Core.IsSea3() then
    print("[PaiStore] Bukan Sea 3, script tidak dijalankan.")
    return
end

local dead = false
env.PaiStoreMasteryStop = function()
    dead = true
    pcall(function() Core.Stop("Dihentikan") end)
    for k, c in pairs(Conn) do
        pcall(function() c:Disconnect() end)
        Conn[k] = nil
    end
end
env.PaiStoreResetStat = Core.RunStatReset

task.spawn(function()
    -- baru join: pilih tim dulu, tunggu karakter muncul
    while not dead and not Core.GetChar() do
        local remote = Core.GetCommF()
        if remote and not LP.Team then Core.Invoke(remote, 8, "SetTeam", Config.Team) end
        task.wait(2)
    end
    task.wait(3)   -- beri waktu inventory & data termuat
    if not dead then
        Core.Start()
        print("[PaiStore] Mastery v3 jalan otomatis.")
    end
end)
