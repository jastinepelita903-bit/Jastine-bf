--[[
    PaiStore.id - HAUNTED CASTLE MASTERY FARM v3 | Blox Fruits Sea 3
    Otomatis: pilih tim, nyalakan Haki, lalu farm. GUI tetap ada (STOP / setelan).
]]

if not game:IsLoaded() then game.Loaded:Wait() end

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local VU = game:GetService("VirtualUser")
local UIS = game:GetService("UserInputService")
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
    Skills = { Z = true, X = true, C = true, V = true, F = false },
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
    BringCount = 4,                -- jumlah mob yang dikumpulkan sebelum dipukul
    GatherCooldown = 8,            -- jeda minimal antar jemput (detik)
    BringRadius = 250,             -- mob dalam radius ini dari target ikut ditarik
    BringNearRadius = 50,          -- mob sedekat ini SELALU ditarik (posisi server tetap dalam jangkauan hit)
    StopAtMastery = true,
    MasteryCap = 600,
    SearchRadius = 700,            -- radius cari mob dari titik farm (jika titik farm di-set)
    StuckTime = 10,                -- mob tanpa kena damage selama ini -> di-skip sementara
    StuckTimeFruit = 25,           -- mode Buah (fase finish): skill punya cooldown, jadi batas stuck lebih longgar
    BlacklistTime = 20,
    PhantomAfter = 2.0,            -- target hasil tarikan tanpa damage selama ini = phantom -> kembalikan posisinya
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
    NextGatherAt = 0,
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
local UI = {}
local Conn = {}

local MELEE_NAMES = {
    ["combat"] = true, ["black leg"] = true, ["dark step"] = true, ["electro"] = true, ["electric"] = true,
    ["water kung fu"] = true, ["fishman karate"] = true, ["dragon breath"] = true, ["dragon claw"] = true,
    ["superhuman"] = true, ["death step"] = true, ["sharkman karate"] = true, ["electric claw"] = true,
    ["dragon talon"] = true, ["godhuman"] = true, ["sanguine art"] = true,
}

-- ================= HELPERS =================

function Core.SetStatus(text)
    if UI.StatusLabel then UI.StatusLabel.Text = tostring(text) end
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
    local cur = start.Position          -- posisi jalur sendiri, tidak ikut terdorong tembok
    local best, bestAt = math.huge, os.clock()
    local cruiseY = nil                 -- diisi kalau macet: lewat atas
    while State.Running and State.Token == token and os.clock() < deadline do
        local dt = RunService.Heartbeat:Wait()
        local _, _, root = Core.GetChar()
        if not root then break end
        -- karakter dipindah jauh (ditarik server / respawn): mulai lagi dari posisi asli
        if (root.Position - cur).Magnitude > 30 then cur = root.Position end
        local dist = (goalPos - cur).Magnitude
        if dist <= 10 then arrived = true; break end

        if dist < best - 5 then
            best, bestAt = dist, os.clock()
        elseif not cruiseY and os.clock() - bestAt > 1.5 then
            cruiseY = math.max(cur.Y, goalPos.Y) + 60
        end

        local aim = goalPos
        local flat = Vector3.new(goalPos.X - cur.X, 0, goalPos.Z - cur.Z).Magnitude
        if cruiseY and flat > 5 then
            if cur.Y < cruiseY - 1 then
                aim = Vector3.new(cur.X, cruiseY, cur.Z)
            else
                aim = Vector3.new(goalPos.X, cruiseY, goalPos.Z)
            end
        elseif not cruiseY and goalPos.Y - cur.Y > 8 then
            aim = Vector3.new(cur.X, goalPos.Y, cur.Z)
        end

        local diff = aim - cur
        if diff.Magnitude > 0.05 then
            local step = math.min(diff.Magnitude, Config.TweenSpeed * math.min(dt, 0.1))
            cur = cur + diff.Unit * step
        end
        Core.EnableStabilizer(root)
        root.CFrame = root.CFrame.Rotation + cur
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
    if State.BringFarOk and State.PhantomRecoveries >= 5 then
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

function Core.UpdateMasteryText(tool)
    if not UI.MasteryLabel then return end
    if not tool then
        UI.MasteryLabel.Text = (Config.Mode == "Gun") and "Gun: tidak ada di inventory" or "Buah: tidak ada di inventory"
        return
    end
    local m = Core.ReadMastery(tool)
    UI.MasteryLabel.Text = string.format("%s | Mastery: %s/%d", tool.Name, m and tostring(m) or "?", Config.MasteryCap)
end

-- Jemput mob satu per satu (didekati dulu supaya jadi milik client), lalu taruh di posisi target utama.
function Core.Gather(main)
    local enemies = workspace:FindFirstChild("Enemies")
    local mainRoot = Core.GetMobRoot(main)
    if not enemies or not mainRoot then return false end
    local anchor = mainRoot.Position
    local near, far = 1, {}
    for _, m in ipairs(enemies:GetChildren()) do
        local h = m:FindFirstChildOfClass("Humanoid")
        local r = Core.GetMobRoot(m)
        if m ~= main and h and r and h.Health > 0 and Core.NameOk(m) and not Core.IsBlacklisted(m) then
            local d = (r.Position - anchor).Magnitude
            if d <= 15 then
                near = near + 1
            elseif d <= Config.BringRadius then
                far[#far + 1] = { m = m, d = d }
            end
        end
    end
    local need = math.min(Config.BringCount - near, #far)
    if need <= 0 then return false end
    table.sort(far, function(a, b) return a.d < b.d end)

    local token = State.Token
    for i = 1, need do
        if not State.Running or State.Token ~= token then break end
        local m = far[i].m
        local r = m.Parent and Core.GetMobRoot(m)
        if r then
            Core.Travel(r.Position + Vector3.new(0, 12, 0), "Jemput " .. m.Name .. " " .. (near + i) .. "/" .. (near + need))
            local t0 = os.clock()
            repeat task.wait(0.1) until os.clock() - t0 > 0.8 or (os.clock() - t0 > 0.3 and Core.IsOwner(r))
            if State.Running and State.Token == token and r.Parent then
                if Core.IsOwner(r) then State.BringOrig[m] = nil else State.BringOrig[m] = r.CFrame end
                State.NoBring[m] = nil
                pcall(function()
                    r.CanCollide = false
                    r.CFrame = CFrame.new(anchor)
                    r.AssemblyLinearVelocity = Vector3.zero
                    local h = m:FindFirstChildOfClass("Humanoid")
                    if h then h.WalkSpeed = 0; h.JumpPower = 0 end
                end)
            end
        end
    end
    return true
end

-- Mob lain yang sudah nempel di target tapi HP-nya masih di atas FinishPct
function Core.FindFreshNear(pos)
    local enemies = workspace:FindFirstChild("Enemies")
    if not enemies then return nil end
    for _, m in ipairs(enemies:GetChildren()) do
        local h = m:FindFirstChildOfClass("Humanoid")
        local r = Core.GetMobRoot(m)
        if h and r and h.Health > 0 and h.MaxHealth > 0 and Core.NameOk(m) and not Core.IsBlacklisted(m)
            and (r.Position - pos).Magnitude <= 15
            and h.Health / h.MaxHealth * 100 > Config.FinishPct then
            return m
        end
    end
    return nil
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

    -- tool mastery (Gun / Buah) selalu dicek: untuk label mastery & batas 600
    local mastTool = Core.FindTool(char, false)
    local uiTick = now >= State.NextUiAt
    if uiTick then
        State.NextUiAt = now + 0.25
        Core.UpdateMasteryText(mastTool)
    end
    Core.ProcessAutoStats(false)
    Core.AutoHaki()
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

    -- finish borongan: ratakan HP semua mob yang nempel dulu, baru ganti ke senjata mastery
    if Config.MeleeFirst and State.FinishMob ~= mob and mobHum.MaxHealth > 0
        and mobHum.Health / mobHum.MaxHealth * 100 <= Config.FinishPct then
        local other = Core.FindFreshNear(mobRoot.Position)
        if other then
            mob = other
            State.Target = other
            mobHum = other:FindFirstChildOfClass("Humanoid")
            mobRoot = Core.GetMobRoot(other)
        end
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

    -- kumpulkan dulu sampai BringCount mob, baru dipukul
    if Config.BringMob and pct > Config.FinishPct and State.FinishMob ~= mob and now >= State.NextGatherAt then
        State.NextGatherAt = now + Config.GatherCooldown
        State.Locked = false
        State.AtkPhase = nil
        if Core.Gather(mob) then
            State.LastDmgAt = os.clock()
            return
        end
        State.Locked = true
    end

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

    if not uiTick then return end
    Core.SetStatus(string.format("[%s] %s (%d%%) | Bring %d", phase, mob.Name, math.floor(pct), State.BringMoved))
    if UI.FooterLabel then
        UI.FooterLabel.Text = string.format("PaiStore.id | Kills %d | Br %d/%d own:%d%s", State.Kills,
            State.BringMoved, State.BringSeen, State.BringOwned, State.BringFarOk and "" or " near")
    end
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
    State.NextGatherAt = 0
    Core.EnsureConnections()
    Core.SetStatus("Mulai...")
    UI.Sync()
    task.spawn(Core.MainLoop, State.Token)
end

function Core.Stop(msg)
    State.Running = false
    State.Traveling = false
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
    UI.Sync()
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
    UI.Sync()

    task.spawn(function()
        local ok, success, msg = pcall(Core.StatResetFlow, token)
        if not ok then
            warn("[PaiStore] Reset Stat: " .. tostring(success))
            msg = "Reset error - cek console"
        end
        State.StatBusy = false
        if State.Token ~= token then
            -- STOP ditekan saat reset: Core.Stop sudah membereskan semuanya
            UI.Sync()
            return
        end
        print("[PaiStore] " .. tostring(msg))
        if wasRunning then
            Core.SetStatus(msg)
            UI.Sync()
            Core.MainLoop(token)
        else
            Core.Stop(msg)
        end
    end)
end

-- ================= UI : PaiStore.id =================

local C = {
    Bg = Color3.fromRGB(16, 16, 24),
    Panel = Color3.fromRGB(26, 26, 38),
    Accent = Color3.fromRGB(139, 92, 246),
    On = Color3.fromRGB(34, 160, 90),
    Off = Color3.fromRGB(58, 58, 78),
    Stop = Color3.fromRGB(200, 60, 70),
    Text = Color3.fromRGB(240, 240, 250),
    Dim = Color3.fromRGB(160, 160, 185),
}

function UI.New(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end

function UI.Label(parent, text, pos, size, textSize, color, bold)
    local l = UI.New("TextLabel", {
        Text = text, Position = pos, Size = size, BackgroundTransparency = 1,
        TextColor3 = color or C.Text, TextSize = textSize or 12, TextWrapped = true,
        Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center,
    }, parent)
    return l
end

function UI.Btn(parent, text, pos, size, color, onClick)
    local b = UI.New("TextButton", {
        Text = text, Position = pos, Size = size, BackgroundColor3 = color,
        TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 12,
        AutoButtonColor = true, BorderSizePixel = 0,
    }, parent)
    UI.New("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
    if onClick then b.Activated:Connect(onClick) end
    return b
end

local MOB_CYCLE = { "ALL", "Reborn Skeleton", "Living Zombie", "Demonic Soul", "Mummy" }

function UI.Sync()
    if not UI.Main then return end
    UI.StartBtn.Text = State.Running and "STOP" or "START"
    UI.StartBtn.BackgroundColor3 = State.Running and C.Stop or C.On
    UI.MeleeBtn.Text = "Melee dulu: " .. (Config.MeleeFirst and "ON" or "OFF")
    UI.MeleeBtn.BackgroundColor3 = Config.MeleeFirst and C.On or C.Off
    UI.FinishLabel.Text = tostring(Config.FinishPct) .. "%"
    UI.FruitBtn.BackgroundColor3 = (Config.Mode == "Fruit") and C.Accent or C.Off
    UI.GunBtn.BackgroundColor3 = (Config.Mode == "Gun") and C.Accent or C.Off
    for key, btn in pairs(UI.SkillBtns) do
        local on = Config.Skills[key]
        btn.BackgroundColor3 = on and C.On or C.Off
        local used = (Config.Mode == "Fruit") or (Config.GunSkillKeys[key] == true)
        btn.TextTransparency = used and 0 or 0.6
    end
    UI.BringBtn.Text = "Bring: " .. (Config.BringMob and "ON" or "OFF")
    UI.BringBtn.BackgroundColor3 = Config.BringMob and C.On or C.Off
    UI.CapBtn.Text = "Stop " .. Config.MasteryCap .. ": " .. (Config.StopAtMastery and "ON" or "OFF")
    UI.CapBtn.BackgroundColor3 = Config.StopAtMastery and C.On or C.Off
    UI.MobBtn.Text = "Mob: " .. Config.MobFilter
    UI.HoverLabel.Text = tostring(Config.HoverHeight)
    UI.CenterBtn.Text = State.Center and "Titik: SET (ulang)" or "Set Titik Farm"
    UI.CenterBtn.BackgroundColor3 = State.Center and C.On or C.Accent
    UI.ToolBtn.Text = "Senjata: " .. (Config.ToolName or "Auto")
    UI.ToolBtn.BackgroundColor3 = Config.ToolName and C.Accent or C.Panel
    UI.StatBtn.Text = "Stat: " .. Config.AutoStatsMode
    UI.StatBtn.BackgroundColor3 = (Config.AutoStatsMode ~= "OFF") and C.On or C.Panel
    if State.StatBusy then
        UI.ResetBtn.Text = "Reset..."
        UI.ResetBtn.BackgroundColor3 = C.Off
    elseif os.clock() <= State.StatArmedUntil then
        UI.ResetBtn.Text = "Yakin 2.5k?"
        UI.ResetBtn.BackgroundColor3 = C.Stop
    else
        UI.ResetBtn.Text = "Reset Stat 2.5k"
        UI.ResetBtn.BackgroundColor3 = C.Accent
    end
end

function UI.Build()
    local gui = UI.New("ScreenGui", { Name = "PaiStore_Mastery", ResetOnSpawn = false, DisplayOrder = 999, IgnoreGuiInset = true }, nil)
    local parent = nil
    if typeof(gethui) == "function" then pcall(function() parent = gethui() end) end
    if not parent then pcall(function() parent = game:GetService("CoreGui") end) end
    if not parent then parent = LP:WaitForChild("PlayerGui") end
    gui.Parent = parent
    UI.Gui = gui

    local W = 264
    local vh = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize.Y) or 600
    local H = math.floor(math.clamp(vh * 0.82, 240, 470))
    local main = UI.New("Frame", {
        Name = "Main", Size = UDim2.fromOffset(W, H), Position = UDim2.new(0, 12, 0.16, 0),
        BackgroundColor3 = C.Bg, BorderSizePixel = 0, ClipsDescendants = true,
    }, gui)
    UI.New("UICorner", { CornerRadius = UDim.new(0, 10) }, main)
    UI.New("UIStroke", { Color = C.Accent, Thickness = 1.5, Transparency = 0.2 }, main)
    UI.Main = main

    local header = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = C.Panel, BorderSizePixel = 0 }, main)
    UI.New("UICorner", { CornerRadius = UDim.new(0, 10) }, header)
    local title = UI.Label(header, "PaiStore.id", UDim2.new(0, 10, 0, 0), UDim2.new(0, 120, 1, 0), 16, Color3.new(1, 1, 1), true)
    UI.New("UIGradient", {
        Color = ColorSequence.new(Color3.fromRGB(255, 120, 200), Color3.fromRGB(139, 92, 246)),
    }, title)
    UI.Label(header, "Haunted Castle Mastery", UDim2.new(0, 108, 0, 0), UDim2.new(1, -150, 1, 0), 10, C.Dim, false)

    -- body bisa di-scroll: semua tombol tetap terjangkau di layar HP yang pendek
    local body = UI.New("ScrollingFrame", {
        Position = UDim2.new(0, 10, 0, 40), Size = UDim2.new(1, -20, 1, -46), BackgroundTransparency = 1,
        BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = C.Accent,
        CanvasSize = UDim2.new(0, 0, 0, 0), ScrollingDirection = Enum.ScrollingDirection.Y,
    }, main)

    local y = 0
    local function row(h)
        local cur = y
        y = y + h + 6
        return cur
    end

    UI.StatusLabel = UI.Label(body, "Siap. Pilih mode lalu START.", UDim2.new(0, 0, 0, row(34)), UDim2.new(1, 0, 0, 34), 12, C.Text, false)
    UI.MasteryLabel = UI.Label(body, "Mastery: -", UDim2.new(0, 0, 0, row(18)), UDim2.new(1, 0, 0, 18), 11, C.Accent, true)

    UI.StartBtn = UI.Btn(body, "START", UDim2.new(0, 0, 0, row(34)), UDim2.new(1, 0, 0, 34), C.On, function()
        if State.Running then Core.Stop("Berhenti") else Core.Start() end
    end)

    local ym = row(28)
    UI.FruitBtn = UI.Btn(body, "Mastery: Fruit", UDim2.new(0, 0, 0, ym), UDim2.new(0.5, -3, 0, 28), C.Accent, function()
        Config.Mode = "Fruit"; Config.ToolName = nil; UI.Sync()
    end)
    UI.GunBtn = UI.Btn(body, "Mastery: Gun", UDim2.new(0.5, 3, 0, ym), UDim2.new(0.5, -3, 0, 28), C.Off, function()
        Config.Mode = "Gun"; Config.ToolName = nil; UI.Sync()
    end)

    local ys = row(28)
    UI.SkillBtns = {}
    for i, key in ipairs(Config.SkillOrder) do
        local b = UI.Btn(body, key, UDim2.new((i - 1) / 5, 0, 0, ys), UDim2.new(1 / 5, -4, 0, 28), C.On, function()
            Config.Skills[key] = not Config.Skills[key]; UI.Sync()
        end)
        UI.SkillBtns[key] = b
    end

    local yb = row(28)
    UI.BringBtn = UI.Btn(body, "Bring: ON", UDim2.new(0, 0, 0, yb), UDim2.new(0.5, -3, 0, 28), C.On, function()
        Config.BringMob = not Config.BringMob; UI.Sync()
    end)
    UI.CapBtn = UI.Btn(body, "Stop 600: ON", UDim2.new(0.5, 3, 0, yb), UDim2.new(0.5, -3, 0, 28), C.On, function()
        Config.StopAtMastery = not Config.StopAtMastery; UI.Sync()
    end)

    local yf = row(28)
    UI.MeleeBtn = UI.Btn(body, "Melee dulu: ON", UDim2.new(0, 0, 0, yf), UDim2.new(0.5, -3, 0, 28), C.On, function()
        Config.MeleeFirst = not Config.MeleeFirst; UI.Sync()
    end)
    UI.Btn(body, "-", UDim2.new(0.5, 3, 0, yf), UDim2.new(0, 34, 0, 28), C.Panel, function()
        Config.FinishPct = math.max(Config.FinishMin, Config.FinishPct - 5); UI.Sync()
    end)
    UI.FinishLabel = UI.Label(body, "20%", UDim2.new(0.5, 40, 0, yf), UDim2.new(0, 34, 0, 28), 13, C.Text, true)
    UI.FinishLabel.TextXAlignment = Enum.TextXAlignment.Center
    UI.Btn(body, "+", UDim2.new(1, -34, 0, yf), UDim2.new(0, 34, 0, 28), C.Panel, function()
        Config.FinishPct = math.min(Config.FinishMax, Config.FinishPct + 5); UI.Sync()
    end)

    local yh = row(28)
    UI.MobBtn = UI.Btn(body, "Mob: ALL", UDim2.new(0, 0, 0, yh), UDim2.new(0.5, -3, 0, 28), C.Panel, function()
        local idx = 1
        for i, n in ipairs(MOB_CYCLE) do if n == Config.MobFilter then idx = i end end
        Config.MobFilter = MOB_CYCLE[(idx % #MOB_CYCLE) + 1]
        State.Target = nil
        UI.Sync()
    end)
    UI.Btn(body, "-", UDim2.new(0.5, 3, 0, yh), UDim2.new(0, 34, 0, 28), C.Panel, function()
        Config.HoverHeight = math.max(Config.HoverMin, Config.HoverHeight - 5); UI.Sync()
    end)
    UI.HoverLabel = UI.Label(body, "25", UDim2.new(0.5, 40, 0, yh), UDim2.new(0, 34, 0, 28), 13, C.Text, true)
    UI.HoverLabel.TextXAlignment = Enum.TextXAlignment.Center
    UI.Btn(body, "+", UDim2.new(1, -34, 0, yh), UDim2.new(0, 34, 0, 28), C.Panel, function()
        Config.HoverHeight = math.min(Config.HoverMax, Config.HoverHeight + 5); UI.Sync()
    end)

    local yt = row(28)
    UI.ToolBtn = UI.Btn(body, "Senjata: Auto", UDim2.new(0, 0, 0, yt), UDim2.new(1, -4, 0, 28), C.Panel, function()
        local opts = { "Auto" }
        for _, n in ipairs(Core.ListMasteryTools()) do opts[#opts + 1] = n end
        local idx = 1
        for i, n in ipairs(opts) do if n == (Config.ToolName or "Auto") then idx = i end end
        local pick = opts[(idx % #opts) + 1]
        Config.ToolName = (pick ~= "Auto") and pick or nil
        UI.Sync()
    end)

    local ya = row(28)
    UI.StatBtn = UI.Btn(body, "Stat: OFF", UDim2.new(0, 0, 0, ya), UDim2.new(0.42, -3, 0, 28), C.Panel, function()
        local modes = Config.StatModes
        local idx = 1
        for i, n in ipairs(modes) do if n == Config.AutoStatsMode then idx = i end end
        Config.AutoStatsMode = modes[(idx % #modes) + 1]
        State.StatPickedAt = os.clock()
        State.NextStatAt = 0
        UI.Sync()
    end)
    UI.ResetBtn = UI.Btn(body, "Reset Stat 2.5k", UDim2.new(0.42, 3, 0, ya), UDim2.new(0.58, -7, 0, 28), C.Accent, function()
        if State.StatBusy then return end
        local now = os.clock()
        if now <= State.StatArmedUntil then
            State.StatArmedUntil = 0
            UI.Sync()
            Core.RunStatReset()
        else
            State.StatArmedUntil = now + Config.StatResetConfirmWindow
            Core.SetStatus(string.format("Tap Reset Stat sekali lagi (%d dtk) untuk bayar %d Fragment", Config.StatResetConfirmWindow, Config.StatResetCost))
            UI.Sync()
            task.delay(Config.StatResetConfirmWindow + 0.1, function() UI.Sync() end)
        end
    end)

    local yc = row(28)
    UI.CenterBtn = UI.Btn(body, "Set Titik Farm", UDim2.new(0, 0, 0, yc), UDim2.new(0.6, -3, 0, 28), C.Accent, function()
        local _, _, root = Core.GetChar()
        if root then
            State.Center = root.Position
            Core.SetStatus("Titik farm disimpan di posisimu sekarang.")
            UI.Sync()
        else
            Core.SetStatus("Karakter belum siap.")
        end
    end)
    UI.Btn(body, "Reset", UDim2.new(0.6, 3, 0, yc), UDim2.new(0.4, -3, 0, 28), C.Panel, function()
        State.Center = nil
        Core.SetStatus("Titik farm direset (pakai titik cadangan).")
        UI.Sync()
    end)

    UI.FooterLabel = UI.Label(body, "PaiStore.id | Kills: 0", UDim2.new(0, 0, 0, row(16)), UDim2.new(1, 0, 0, 16), 10, C.Dim, false)
    UI.FooterLabel.TextXAlignment = Enum.TextXAlignment.Center
    body.CanvasSize = UDim2.new(0, 0, 0, y + 4)

    -- tombol minimize
    local minimized = false
    UI.Btn(header, "-", UDim2.new(1, -30, 0, 5), UDim2.new(0, 24, 0, 24), C.Off, function()
        minimized = not minimized
        main.Size = minimized and UDim2.fromOffset(W, 34) or UDim2.fromOffset(W, H)
    end)

    -- drag lewat header
    local dragging, dragStart, startPos = false, nil, nil
    header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = main.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    Conn.Drag = UIS.InputChanged:Connect(function(input)
        if dragging and dragStart and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local d = input.Position - dragStart
            main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)

    UI.Sync()
end

-- ================= BOOT =================

local dead = false
env.PaiStoreMasteryStop = function()
    dead = true
    pcall(function() Core.Stop("Dihentikan") end)
    for k, c in pairs(Conn) do
        pcall(function() c:Disconnect() end)
        Conn[k] = nil
    end
    if UI.Gui then pcall(function() UI.Gui:Destroy() end) end
end

UI.Build()
if not Core.IsSea3() then
    Core.SetStatus("Bukan Sea 3! Pindah ke Sea 3 (Haunted Castle) dulu.")
end
print(string.format("[PaiStore] Haunted Castle Mastery v2 (Fast Attack + Reset Stat) loaded (PlaceId %d | Sea3: %s)", game.PlaceId, tostring(Core.IsSea3())))

-- ================= AUTO JALAN =================

if Core.IsSea3() then
    local bootToken = State.Token   -- berubah kalau START/STOP sudah ditekan manual
    task.spawn(function()
        local function waiting() return not dead and State.Token == bootToken end
        while waiting() and not Core.GetChar() do
            local remote = Core.GetCommF()
            if remote and not LP.Team then Core.Invoke(remote, 8, "SetTeam", Config.Team) end
            task.wait(2)
        end
        task.wait(3)   -- beri waktu inventory & data termuat
        if waiting() then Core.Start() end
    end)
end
