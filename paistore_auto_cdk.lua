--[[
    PaiStore.id - AUTO CDK QUEST (Cursed Dual Katana) | Blox Fruits Sea 3
    Single File | Pure ASCII | Delta / Android friendly | UI: PaiStore.id

    Mengerjakan 6 trial CDK otomatis (kamu sudah punya Yama + Tushita, jadi script hanya mengurus quest-nya):
      Tushita (Good): G1 Dock Legend (3 Luxury Boat Dealer) | G2 Sense of Duty (Pirate Raid Castle on the Sea) |
                      G3 Soulless (Cake Queen + dimensi Heaven: obor & wave)
      Yama (Evil)   : E1 Pain and Suffering (tahan damage sambil pegang Yama) | E2 Haze of Misery (bunuh mob bertanda ungu) |
                      E3 Fear the Reaper (Hallow Essence -> Soul Reaper -> dimensi Hell: obor & wave)
      Lalu          : BOSS Cursed Skeleton -> bunuh pakai Yama -> CDK otomatis masuk inventory.

    Progress dibaca LIVE dari server: CommF_:InvokeServer("CDKQuest","Progress"). Mode AUTO memilih trial berikutnya sendiri.
    Mode manual (G1..E3, BOSS) dan tombol "Cek Progress" disediakan untuk debug bila satu trial macet.

    CATATAN JUJUR: belum pernah dites langsung di game. Argumen remote, arti angka Progress, dan koordinat berasal dari
    script publik / perkiraan. NPC, obor, dan boss dicari LIVE (bukan koordinat tetap) kadang-kadang meleset.
    Semua langkah ditulis ke console dengan awalan [CDK] dan ke status UI.
]]

if not game:IsLoaded() then game.Loaded:Wait() end

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local VU = game:GetService("VirtualUser")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local VIM = nil
pcall(function() VIM = game:GetService("VirtualInputManager") end)

local LP = Players.LocalPlayer
local env = (typeof(getgenv) == "function" and getgenv()) or _G

-- Bersihkan instance lama (script dijalankan ulang)
if env.PaiStoreCDKStop then pcall(env.PaiStoreCDKStop) end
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
            if child:IsA("ScreenGui") and child.Name == "PaiStore_CDK" then child:Destroy() end
        end
    end
end)

-- ================= CONFIG & STATE =================

local Config = {
    SeaPlaceIds = { 7449423635, 100117331123089 },   -- Sea 3

    Mode = "AUTO",
    ModeCycle = { "AUTO", "G1", "G2", "G3", "E1", "E2", "E3", "BOSS" },
    Weapon = "Melee",                                -- senjata untuk membunuh mob biasa
    WeaponCycle = { "Melee", "Sword", "Yama", "Tushita" },
    DimForce = nil,                                  -- nil = otomatis, true = anggap di dimensi, false = anggap di luar

    TweenSpeed = 300,
    SpeedMin = 150,
    SpeedMax = 380,
    HoverHeight = 22,
    HoverMin = 8,
    HoverMax = 50,

    AttackGap = 0.06,
    NativeGap = 0.30,
    HitRadius = 70,
    MaxHits = 8,

    MinLevel = 2200,
    MinMastery = 350,
    StageTimeout = 900,                              -- detik per percobaan satu trial, lalu progress dibaca ulang
    TankMinHp = 0.35,                                -- E1: mundur jika HP di bawah ini
    TankResumeHp = 0.85,                             -- E1: lanjut tahan damage jika HP sudah segini
    DimJump = 2500,                                  -- lompatan posisi sebesar ini dianggap teleport masuk/keluar dimensi

    HeavenCenter = Vector3.new(-22696, 5271, 3814),

    -- Koordinat PERKIRAAN (dari script publik / ingatan). Dipakai hanya untuk menuju area; target dicari live.
    Spots = {
        Mansion = Vector3.new(-12471, 376, -7551),
        ForestPirate = Vector3.new(-13223, 428, -7766),
        CastleSea = Vector3.new(-5075, 315, -3150),
        SoulAltar = Vector3.new(-8932, 147, 6063),
        BonesFarm = Vector3.new(-9515, 164, 5785),
        BossWait = Vector3.new(-12318, 602, -6539),
        CakeQueen = Vector3.new(-709, 381, -11011),
    },
    Docks = {
        Vector3.new(-4603, 16, -2881),
        Vector3.new(4001, 10, -2655),
        Vector3.new(-9531, 7, -8376),
    },
    Islands = {
        Vector3.new(-290, 30, 5343),
        Vector3.new(5228, 620, 345),
        Vector3.new(2681, 1690, -7190),
        Vector3.new(-13274, 540, -7579),
        Vector3.new(-9500, 180, 5900),
        Vector3.new(-5075, 320, -3150),
    },
    BonesMobs = { "Reborn Skeleton", "Living Zombie", "Demonic Soul", "Posessed Mummy" },
}

local State = {
    Running = false,
    Token = 0,
    Status = "Siap. Tekan START.",
    LastSay = "",
    Step = "-",
    Locked = false,
    Target = nil,
    Hover = 22,
    Kills = 0,
    Torches = 0,
    Buys = 0,
    Jumps = 0,
    InDim = false,
    LastPos = nil,
    DimIdleSince = 0,
    PromptDone = setmetatable({}, { __mode = "k" }),
    Blacklist = setmetatable({}, { __mode = "k" }),
    Tween = nil,
    BV = nil,
    NoclipParts = {},
    NoclipChar = nil,
    NoclipAt = 0,
    CommF = nil,
    NetAtk = nil,
    NetHit = nil,
    NextNetResolve = 0,
    Ctrl = nil,
    NextCtrlAt = 0,
    NextHakiAt = 0,
    LastAtkAt = 0,
    LastNativeAt = 0,
    Combo = 0,
    Variant = 1,
    ProgAt = 0,
    ProgOk = false,
    ProgG = 0,
    ProgE = 0,
    ProgFin = nil,
    ProgRaw = nil,
    StartTried = false,
    LastDeepAt = 0,
    LastBuyAt = 0,
    Warns = "",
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

pcall(function()
    local remotes = RS:FindFirstChild("Remotes") or RS:WaitForChild("Remotes", 10)
    if remotes then State.CommF = remotes:FindFirstChild("CommF_") or remotes:WaitForChild("CommF_", 10) end
end)

-- ================= HELPERS =================

function Core.Say(text)
    text = tostring(text)
    State.Status = text
    if text ~= State.LastSay then
        State.LastSay = text
        print("[CDK] " .. text)
    end
end

function Core.IsSea3()
    for _, id in ipairs(Config.SeaPlaceIds) do
        if game.PlaceId == id then return true end
    end
    return false
end

function Core.Go(token)
    return State.Running and (token == nil or State.Token == token)
end

function Core.GetChar()
    local char = LP.Character
    if not char then return nil end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if hum and root and hum.Health > 0 then return char, hum, root end
    return nil
end

-- Tunggu karakter hidup (respawn). Mengembalikan char, hum, root atau nil jika dihentikan / timeout.
function Core.WaitChar(token)
    local t0 = os.clock()
    while Core.Go(token) and (os.clock() - t0) < 40 do
        local char, hum, root = Core.GetChar()
        if char then return char, hum, root end
        Core.Say("Menunggu respawn...")
        task.wait(0.5)
    end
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

function Core.PivotPos(inst)
    local ok, cf = pcall(function() return inst:GetPivot() end)
    if ok and cf then return cf.Position end
    local p = inst:IsA("BasePart") and inst or inst:FindFirstChildWhichIsA("BasePart", true)
    return p and p.Position or nil
end

function Core.IsBlacklisted(mob)
    local exp = State.Blacklist[mob]
    if not exp then return false end
    if os.clock() >= exp then State.Blacklist[mob] = nil; return false end
    return true
end

function Core.Named(sub)
    sub = string.lower(sub)
    return function(m)
        if string.find(string.lower(m.Name), sub, 1, true) then return true end
        local h = m:FindFirstChildOfClass("Humanoid")
        if h and h.DisplayName ~= "" and string.find(string.lower(h.DisplayName), sub, 1, true) then return true end
        return false
    end
end

function Core.AnyNamed(list)
    local preds = {}
    for _, n in ipairs(list) do preds[#preds + 1] = Core.Named(n) end
    return function(m)
        for _, p in ipairs(preds) do
            if p(m) then return true end
        end
        return false
    end
end

function Core.NearestEnemy(pos, radius, pred)
    local enemies = workspace:FindFirstChild("Enemies")
    if not enemies then return nil end
    local best, bd = nil, radius or 1e9
    for _, m in ipairs(enemies:GetChildren()) do
        local h = m:FindFirstChildOfClass("Humanoid")
        local r = Core.GetMobRoot(m)
        if h and r and h.Health > 0 and not Core.IsBlacklisted(m) and ((not pred) or pred(m)) then
            local d = (r.Position - pos).Magnitude
            if d <= bd then best, bd = m, d end
        end
    end
    return best
end

function Core.FindTool(name)
    local lname = string.lower(name)
    local char = LP.Character
    if char then
        for _, t in ipairs(char:GetChildren()) do
            if t:IsA("Tool") and string.lower(t.Name) == lname then return t end
        end
    end
    local bp = LP:FindFirstChild("Backpack")
    if bp then
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") and string.lower(t.Name) == lname then return t end
        end
    end
    return nil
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

-- Invoke dengan batas waktu supaya script tidak menggantung bila server tidak membalas
function Core.Invoke(timeout, ...)
    if not State.CommF then return nil, false end
    local n = select("#", ...)
    local args = { ... }
    local done, res = false, nil
    task.spawn(function()
        local ok, r = pcall(function() return State.CommF:InvokeServer(table.unpack(args, 1, n)) end)
        if ok then res = r end
        done = true
    end)
    local t0 = os.clock()
    while (not done) and (os.clock() - t0) < timeout do task.wait(0.05) end
    return res, done
end

-- ================= PROGRESS CDK =================

-- Nilai Progress.Good / Progress.Evil: 0..3 = jumlah trial selesai; nilai negatif (-3,-4,-5) = trial 1/2/3 sedang berjalan.
-- Mengembalikan nomor trial berikutnya (1..3) atau 4 bila ketiga trial selesai.
function Core.StageFrom(v)
    v = tonumber(v) or 0
    if v >= 3 then return 4 end
    if v <= -3 then return math.min(-v - 2, 3) end
    if v < 0 then return 1 end
    return v + 1
end

function Core.Prog(force)
    local now = os.clock()
    if (not force) and (now - State.ProgAt) < 1.5 then return State.ProgG, State.ProgE, State.ProgOk end
    local res, done = Core.Invoke(4, "CDKQuest", "Progress")
    State.ProgAt = os.clock()
    if not done then
        State.ProgOk = false
        return State.ProgG, State.ProgE, false
    end
    if typeof(res) == "table" then
        State.ProgRaw = res
        State.ProgG = tonumber(res.Good) or 0
        State.ProgE = tonumber(res.Evil) or 0
        State.ProgFin = res.Finished
        State.ProgOk = true
    elseif res == nil then
        State.ProgG, State.ProgE, State.ProgFin, State.ProgOk = 0, 0, nil, true
    else
        State.ProgOk = false
        warn("[CDK] Progress bukan table: " .. tostring(res))
    end
    return State.ProgG, State.ProgE, State.ProgOk
end

function Core.StageDone(kind, n)
    local g, e, ok = Core.Prog(false)
    if not ok then return false end
    return Core.StageFrom(kind == "Good" and g or e) > n
end

function Core.StartTrial(kind)
    Core.Invoke(5, "CDKQuest", "StartTrial", kind)
end

function Core.DumpProgress()
    task.spawn(function()
        local res, done = Core.Invoke(5, "CDKQuest", "Progress")
        local lines = {}
        if not done then
            lines[#lines + 1] = "Progress: timeout (server tidak membalas)"
        elseif typeof(res) == "table" then
            for k, v in pairs(res) do lines[#lines + 1] = tostring(k) .. "=" .. tostring(v) end
            table.sort(lines)
        else
            lines[#lines + 1] = "Progress = " .. tostring(res) .. " (" .. typeof(res) .. ")"
        end
        warn("[CDK] DUMP Progress: " .. table.concat(lines, ", "))
        local hz = LP:FindFirstChild("QuestHaze")
        if hz then
            local hl = {}
            for _, c in ipairs(hz:GetChildren()) do
                local val = ""
                pcall(function() val = tostring(c.Value) end)
                hl[#hl + 1] = c.Name .. "=" .. val
            end
            warn("[CDK] DUMP QuestHaze: " .. table.concat(hl, ", "))
        end
        for _, nm in ipairs({ "Yama", "Tushita", "Cursed Dual Katana", "Hallow Essence" }) do
            local t = Core.FindTool(nm)
            warn("[CDK] DUMP " .. nm .. ": " .. (t and ("ada, mastery " .. tostring(Core.ReadMastery(t))) or "tidak ada"))
        end
        warn("[CDK] DUMP dim=" .. tostring(State.InDim) .. " bones=" .. tostring(Core.GetBones()))
        Core.Say("Dump progress dikirim ke console (F9 / log executor).")
    end)
end

function Core.GetBones()
    local data = LP:FindFirstChild("Data")
    local b = data and data:FindFirstChild("Bones")
    if b then
        local ok, v = pcall(function() return b.Value end)
        if ok and typeof(v) == "number" then return v end
    end
    return nil
end

function Core.Preflight()
    local warns = {}
    local data = LP:FindFirstChild("Data")
    local lvObj = data and data:FindFirstChild("Level")
    local lv = lvObj and lvObj.Value
    if typeof(lv) == "number" and lv < Config.MinLevel then
        warns[#warns + 1] = "Level " .. lv .. " (butuh " .. Config.MinLevel .. "+)"
    end
    for _, nm in ipairs({ "Yama", "Tushita" }) do
        local t = Core.FindTool(nm)
        if not t then
            warns[#warns + 1] = nm .. " tidak ada di inventory"
        else
            local m = Core.ReadMastery(t)
            if m and m < Config.MinMastery then warns[#warns + 1] = nm .. " mastery " .. m .. "/" .. Config.MinMastery end
        end
    end
    State.Warns = table.concat(warns, "; ")
    if #warns > 0 then warn("[CDK] Peringatan: " .. State.Warns) end
end

-- ================= PHYSICS: STABILIZER, NOCLIP, TWEEN =================

function Core.RequestStream(pos)
    task.spawn(function()
        pcall(function()
            if typeof(LP.RequestStreamAroundAsync) == "function" then LP:RequestStreamAroundAsync(pos) end
        end)
    end)
end

function Core.EnableStabilizer(root)
    if not root or not root.Parent then return end
    if not State.BV or State.BV.Parent ~= root then
        if State.BV then pcall(function() State.BV:Destroy() end) end
        local bv = Instance.new("BodyVelocity")
        bv.Name = "PaiStoreCDKBV"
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

-- Tween bertahap (maks 700 studs per langkah). cancel() -> true untuk berhenti lebih awal.
function Core.Travel(goalPos, label, token, stopDist, cancel)
    stopDist = stopDist or 10
    for _ = 1, 500 do
        if not Core.Go(token) then return false end
        if cancel and cancel() then return false end
        local _, _, root = Core.GetChar()
        if not root then return false end
        local diff = goalPos - root.Position
        local dist = diff.Magnitude
        if dist <= stopDist then return true end
        local step = math.min(dist, 700)
        local nextPos = root.Position + diff.Unit * step
        local dur = math.max(step / Config.TweenSpeed, 0.05)
        Core.Say(string.format("%s (%d studs)", label or "Menuju tujuan", math.floor(dist)))
        Core.EnableStabilizer(root)
        local tw = TweenService:Create(root, TweenInfo.new(dur, Enum.EasingStyle.Linear), { CFrame = CFrame.new(nextPos) })
        State.Tween = tw
        tw:Play()
        local t0 = os.clock()
        while Core.Go(token) and (os.clock() - t0) < (dur + 1.5) do
            if cancel and cancel() then break end
            local ps = tw.PlaybackState
            if ps ~= Enum.PlaybackState.Playing and ps ~= Enum.PlaybackState.Begin and ps ~= Enum.PlaybackState.Delayed then break end
            task.wait(0.05)
        end
        pcall(function() tw:Cancel() end)
        State.Tween = nil
        Core.RequestStream(goalPos)
    end
    return false
end

-- ================= WEAPON & ATTACK =================

function Core.IsMeleeTool(t)
    if not t or not t:IsA("Tool") then return false end
    local tip = t.ToolTip or ""
    if tip == "Melee" or tip == "Fighting Style" then return true end
    return MELEE_NAMES[string.lower(t.Name)] == true
end

local function toolMatches(t, want)
    if not t or not t:IsA("Tool") then return false end
    if want == "Melee" then return Core.IsMeleeTool(t) end
    if want == "Sword" then return (t.ToolTip or "") == "Sword" end
    return string.lower(t.Name) == string.lower(want)
end

-- Pastikan senjata terpasang. force = nama tool tertentu (mis. "Yama"), nil = Config.Weapon. Mengembalikan tool terpasang atau nil.
function Core.Weapon(char, hum, force)
    local want = force or Config.Weapon
    local eq = char:FindFirstChildOfClass("Tool")
    if toolMatches(eq, want) then return eq end
    local bp = LP:FindFirstChild("Backpack")
    if bp then
        for _, t in ipairs(bp:GetChildren()) do
            if toolMatches(t, want) then
                pcall(function() hum:EquipTool(t) end)
                return nil
            end
        end
        if want == "Melee" then
            for _, t in ipairs(bp:GetChildren()) do
                if t:IsA("Tool") then
                    local tip = t.ToolTip or ""
                    if tip ~= "Blox Fruit" and tip ~= "Gun" and tip ~= "Sword" and t.Name ~= "Key" then
                        pcall(function() hum:EquipTool(t) end)
                        return nil
                    end
                end
            end
        end
    end
    return nil
end

function Core.EnableHaki(char)
    if not State.CommF or char:FindFirstChild("HasBuso") or char:GetAttribute("HasBuso") then return end
    if os.clock() < State.NextHakiAt then return end
    State.NextHakiAt = os.clock() + 8
    task.spawn(function() pcall(function() State.CommF:InvokeServer("Buso") end) end)
end

function Core.ResolveNet()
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

function Core.GetController()
    if State.Ctrl and State.Ctrl.activeController then return State.Ctrl end
    local now = os.clock()
    if now < State.NextCtrlAt then return nil end
    State.NextCtrlAt = now + 3
    pcall(function()
        local ps = LP:FindFirstChild("PlayerScripts")
        local cfScript = ps and ps:FindFirstChild("CombatFramework")
        if cfScript then
            local req = require(cfScript)
            if typeof(req) == "table" and req.activeController then
                State.Ctrl = req
            elseif typeof(req) == "function" and typeof(getupvalues) == "function" then
                local up = getupvalues(req)
                if up and up[2] then State.Ctrl = up[2] end
            end
        end
    end)
    return State.Ctrl
end

-- Swing asli game (LeftClickRemote + CombatFramework + Tool:Activate): tetap sah walau remote Net sesekali ditolak server
function Core.NativeM1(char, root, weapon, mob)
    if not weapon or weapon.Parent ~= char then return end
    local fired = false
    local lcr = weapon:FindFirstChild("LeftClickRemote")
    if lcr and lcr:IsA("RemoteEvent") then
        State.Combo = (State.Combo % 3) + 1
        local dir = root.CFrame.LookVector
        local mr = mob and Core.GetMobRoot(mob)
        if mr and (mr.Position - root.Position).Magnitude > 0.1 then dir = (mr.Position - root.Position).Unit end
        pcall(function() lcr:FireServer(dir, State.Combo) end)
        fired = true
    end
    local ctrl = Core.GetController()
    local ac = ctrl and ctrl.activeController
    if ac then
        pcall(function()
            ac.timeToNextAttack = 0
            ac.attacking = false
            ac.blocking = false
            ac.hitboxMagnitude = math.max(Config.HoverHeight + 45, 65)
        end)
        pcall(function()
            if ac.blades and #ac.blades > 0 and typeof(ac.attack) == "function" then ac:attack() end
        end)
    end
    pcall(function() weapon:Activate() end)
    if not fired then
        local cam = workspace.CurrentCamera
        local x, y = 500, 220
        if cam then x, y = math.floor(cam.ViewportSize.X * 0.55), math.floor(cam.ViewportSize.Y * 0.25) end
        pcall(function()
            VU:CaptureController()
            VU:ClickButton1(Vector2.new(x, y))
        end)
    end
end

-- Kumpulkan target hit di sekitar karakter (target utama di urutan pertama)
function Core.CollectHits(root, target)
    local enemies = workspace:FindFirstChild("Enemies")
    local list = {}
    if not enemies then return nil, {}, {} end
    for _, m in ipairs(enemies:GetChildren()) do
        local h = m:FindFirstChildOfClass("Humanoid")
        local r = Core.GetMobRoot(m)
        if h and r and h.Health > 0 then
            local d = (root.Position - r.Position).Magnitude
            if d <= Config.HitRadius or m == target then
                local part
                if State.Variant == 2 then
                    part = m:FindFirstChild("HumanoidRootPart") or m:FindFirstChild("UpperTorso") or r
                else
                    part = m:FindFirstChild("Head") or m:FindFirstChild("RightLowerArm") or m:FindFirstChild("UpperTorso") or r
                end
                list[#list + 1] = { m = m, part = part, d = d, prio = (m == target) and 0 or 1 }
            end
        end
    end
    table.sort(list, function(a, b)
        if a.prio ~= b.prio then return a.prio < b.prio end
        return a.d < b.d
    end)
    local all, others = {}, {}
    for i = 1, math.min(#list, Config.MaxHits) do
        local pair = { list[i].m, list[i].part }
        all[#all + 1] = pair
        if i > 1 then others[#others + 1] = pair end
    end
    return list[1] and list[1].part or nil, all, others
end

function Core.Attack(char, root, weapon, mob)
    if not weapon or weapon.Parent ~= char then return end
    local now = os.clock()
    if (now - State.LastAtkAt) >= Config.AttackGap then
        State.LastAtkAt = now
        local regAtk, regHit = Core.ResolveNet()
        local primary, all, others = Core.CollectHits(root, mob)
        if regAtk and regHit and primary and #all > 0 then
            pcall(function()
                regAtk:FireServer(0)
                if State.Variant == 1 then regHit:FireServer(primary, all) else regHit:FireServer(primary, others) end
            end)
        end
    end
    if (now - State.LastNativeAt) >= Config.NativeGap then
        State.LastNativeAt = now
        Core.NativeM1(char, root, weapon, mob)
    end
end

-- Bunuh satu mob: melayang di atasnya + serang. opt: token, hover, weapon (nama tool), timeout, stopFn
function Core.Kill(mob, opt)
    opt = opt or {}
    local token = opt.token
    local hover = opt.hover or Config.HoverHeight
    local hum = mob:FindFirstChildOfClass("Humanoid")
    if not hum then return false end
    local t0 = os.clock()
    local lastHp, lastDmg = hum.Health, os.clock()
    local killed = false
    State.Target = mob
    State.Hover = hover
    while Core.Go(token) do
        if opt.stopFn and opt.stopFn() then break end
        if (not mob.Parent) or hum.Health <= 0 then killed = true; break end
        if (os.clock() - t0) > (opt.timeout or 90) then
            State.Blacklist[mob] = os.clock() + 30
            break
        end
        local char, chum, root = Core.GetChar()
        if not root then State.Locked = false; break end
        local mr = Core.GetMobRoot(mob)
        if not mr then break end
        local dist = (root.Position - mr.Position).Magnitude
        if dist > 75 then
            State.Locked = false
            Core.Travel(mr.Position + Vector3.new(0, hover, 7), "Menuju " .. mob.Name, token, 8, function()
                return (not mob.Parent) or hum.Health <= 0
            end)
        else
            State.Locked = true
            Core.EnableStabilizer(root)
            Core.EnableHaki(char)
            local weapon = Core.Weapon(char, chum, opt.weapon)
            if weapon then Core.Attack(char, root, weapon, mob) end
        end
        if hum.Health < lastHp - 0.5 then
            lastHp = hum.Health
            lastDmg = os.clock()
        elseif (os.clock() - lastDmg) > 1.0 then
            State.Variant = (State.Variant % 2) + 1
            lastDmg = os.clock()
        end
        task.wait(0.03)
    end
    State.Locked = false
    State.Target = nil
    if killed then State.Kills = State.Kills + 1 end
    return killed
end

-- ================= NPC, PROMPT, DIMENSI =================

function Core.FindNpc(name, nearPos, radius, deep)
    local best, bd = nil, radius or 1e9
    local function consider(m)
        if m:IsA("Model") and m.Name == name then
            local p = Core.PivotPos(m)
            if p then
                local d = nearPos and (p - nearPos).Magnitude or 0
                if d <= bd then best, bd = m, d end
            end
        end
    end
    local npcs = workspace:FindFirstChild("NPCs")
    if npcs then
        for _, m in ipairs(npcs:GetChildren()) do consider(m) end
    end
    if not best then
        for _, m in ipairs(workspace:GetChildren()) do consider(m) end
    end
    if (not best) and deep and (os.clock() - State.LastDeepAt) > 10 then
        State.LastDeepAt = os.clock()
        for _, m in ipairs(workspace:GetDescendants()) do consider(m) end
    end
    return best
end

function Core.PromptBad(pp)
    local txt = string.lower((pp.ActionText or "") .. " " .. (pp.ObjectText or ""))
    if string.find(txt, "exit", 1, true) or string.find(txt, "leave", 1, true) or string.find(txt, "keluar", 1, true) then return true end
    local par = pp.Parent
    local depth = 0
    while par and par ~= workspace and depth < 4 do
        if string.find(string.lower(par.Name), "exit", 1, true) then return true end
        par = par.Parent
        depth = depth + 1
    end
    return false
end

-- ProximityPrompt di sekitar pos (diurutkan dari yang terdekat). Pakai GetPartBoundsInRadius, tidak memindai seluruh workspace.
function Core.PromptsNear(pos, radius)
    local list, seen = {}, {}
    local ok, parts = pcall(function() return workspace:GetPartBoundsInRadius(pos, radius) end)
    if not ok or not parts then return list end
    for _, part in ipairs(parts) do
        local pp = part:FindFirstChildWhichIsA("ProximityPrompt")
        if (not pp) and part.Parent and part.Parent:IsA("Model") then
            pp = part.Parent:FindFirstChildWhichIsA("ProximityPrompt")
        end
        if pp and (not seen[pp]) and pp.Enabled and not Core.PromptBad(pp) then
            seen[pp] = true
            list[#list + 1] = { prompt = pp, part = part, dist = (part.Position - pos).Magnitude }
        end
    end
    table.sort(list, function(a, b) return a.dist < b.dist end)
    return list
end

function Core.FirePrompt(pp)
    pcall(function() pp.RequiresLineOfSight = false end)
    pcall(function() pp.HoldDuration = 0 end)
    if typeof(fireproximityprompt) == "function" then
        pcall(fireproximityprompt, pp)
        return true
    end
    if VIM then
        local key = Enum.KeyCode.E
        pcall(function()
            if pp.KeyboardKeyCode ~= Enum.KeyCode.Unknown then key = pp.KeyboardKeyCode end
        end)
        pcall(function() VIM:SendKeyEvent(true, key, false, game) end)
        task.wait(0.25)
        pcall(function() VIM:SendKeyEvent(false, key, false, game) end)
        return true
    end
    return false
end

function Core.UpdateDimFlag()
    if Config.DimForce ~= nil then
        State.InDim = Config.DimForce
        return
    end
    local _, _, root = Core.GetChar()
    if root and (root.Position - Config.HeavenCenter).Magnitude < Config.DimJump then State.InDim = true end
end

-- Langkah di dimensi Heaven / Hell: bunuh musuh dekat, lalu nyalakan obor (ProximityPrompt) satu per satu.
function Core.DimStep(token)
    local _, _, root = Core.GetChar()
    if not root then task.wait(0.5); return end
    local now = os.clock()
    local mob = Core.NearestEnemy(root.Position, 120, nil)
    if mob then
        State.DimIdleSince = 0
        Core.Say("Dimensi: lawan " .. mob.Name)
        Core.Kill(mob, { token = token, timeout = 40 })
        return
    end
    local list = Core.PromptsNear(root.Position, 700)
    for _, e in ipairs(list) do
        local doneUntil = State.PromptDone[e.prompt]
        if (not doneUntil) or doneUntil < now then
            State.DimIdleSince = 0
            Core.Say("Dimensi: nyalakan obor")
            Core.Travel(e.part.Position + Vector3.new(0, 3, 0), "Dimensi: ke obor", token, 6)
            Core.FirePrompt(e.prompt)
            State.PromptDone[e.prompt] = os.clock() + 6
            State.Torches = State.Torches + 1
            task.wait(1.0)
            return
        end
    end
    local far = Core.NearestEnemy(root.Position, 700, nil)
    if far then
        State.DimIdleSince = 0
        Core.Kill(far, { token = token, timeout = 40 })
        return
    end
    Core.Say("Dimensi: menunggu wave / obor...")
    if State.DimIdleSince == 0 then State.DimIdleSince = now end
    -- tidak ada apa-apa 30 detik: mungkin deteksi dimensi salah (mis. respawn jauh) -> anggap sudah di luar
    if Config.DimForce == nil and (now - State.DimIdleSince) > 30 then
        State.InDim = false
        State.DimIdleSince = 0
        warn("[CDK] Dimensi dianggap selesai (30 detik tanpa musuh/obor).")
    end
    task.wait(0.5)
end

-- ================= TRIAL: TUSHITA (GOOD) =================

function Core.BoatQuest(npc)
    Core.Invoke(5, "CDKQuest", "BoatQuest", npc, "Check")
    task.wait(0.4)
    Core.Invoke(5, "CDKQuest", "BoatQuest", npc)
    local p = Core.PivotPos(npc)
    if p then
        for _, e in ipairs(Core.PromptsNear(p, 20)) do Core.FirePrompt(e.prompt) end
    end
end

-- G1: Dock Legend - bicara dengan Luxury Boat Dealer di 3 pulau berurutan
function Core.StageG1(token)
    State.Step = "G1 Dock Legend"
    Core.StartTrial("Good")
    for round = 1, 6 do
        for i, dock in ipairs(Config.Docks) do
            if (not Core.Go(token)) or Core.StageDone("Good", 1) then return end
            if Core.Travel(dock + Vector3.new(0, 6, 0), string.format("G1: dock %d/3", i), token, 10) then
                local npc = nil
                local t0 = os.clock()
                while Core.Go(token) and (not npc) and (os.clock() - t0) < 5 do
                    npc = Core.FindNpc("Luxury Boat Dealer", dock, 300, false)
                    if not npc then task.wait(0.4) end
                end
                if npc then
                    local p = Core.PivotPos(npc)
                    Core.Travel(p + Vector3.new(0, 2, 4), "G1: ke Boat Dealer", token, 6)
                    Core.Say(string.format("G1: bicara Boat Dealer %d/3", i))
                    Core.BoatQuest(npc)
                    task.wait(1.0)
                else
                    warn("[CDK] G1: Luxury Boat Dealer tidak ketemu di dock " .. i .. " (putaran " .. round .. ")")
                end
            end
        end
    end
end

-- G2: Sense of Duty - kalahkan minimal 1 bajak laut di Pirate Raid Castle on the Sea
function Core.StageG2(token)
    State.Step = "G2 Pirate Raid"
    Core.StartTrial("Good")
    local t0 = os.clock()
    while Core.Go(token) and (not Core.StageDone("Good", 2)) and (os.clock() - t0) < Config.StageTimeout do
        if State.InDim then return end
        local _, _, root = Core.WaitChar(token)
        if not root then return end
        local mob = Core.NearestEnemy(Config.Spots.CastleSea, 900, nil)
        if mob then
            Core.Say("G2: lawan " .. mob.Name)
            Core.Kill(mob, { token = token, timeout = 60 })
        elseif (root.Position - Config.Spots.CastleSea).Magnitude > 250 then
            Core.Travel(Config.Spots.CastleSea + Vector3.new(0, 25, 0), "G2: ke Castle on the Sea", token, 30)
        else
            Core.Say("G2: menunggu Pirate Raid muncul...")
            task.wait(1.0)
        end
    end
end

-- G3: Soulless - Cake Queen (batas 2 menit sejak hit pertama) lalu dimensi Heaven
function Core.StageG3(token)
    State.Step = "G3 Cake Queen"
    Core.StartTrial("Good")
    local t0 = os.clock()
    local lastStart = os.clock()
    while Core.Go(token) and (not Core.StageDone("Good", 3)) and (os.clock() - t0) < Config.StageTimeout do
        Core.UpdateDimFlag()
        if State.InDim then
            State.Step = "G3 Heaven"
            Core.DimStep(token)
        else
            local _, _, root = Core.WaitChar(token)
            if not root then return end
            local cq = Core.NearestEnemy(root.Position, 1e9, Core.Named("Cake Queen"))
            if cq then
                Core.Say("G3: lawan Cake Queen")
                Core.Kill(cq, { token = token, hover = 30, timeout = 150 })
            else
                if (os.clock() - lastStart) > 20 then
                    lastStart = os.clock()
                    Core.StartTrial("Good")
                end
                if (root.Position - Config.Spots.CakeQueen).Magnitude > 300 then
                    Core.Travel(Config.Spots.CakeQueen, "G3: ke area Cake Queen", token, 40)
                else
                    Core.Say("G3: menunggu Cake Queen / teleport...")
                    task.wait(1.0)
                end
            end
        end
    end
end

-- ================= TRIAL: YAMA (EVIL) =================

function Core.Retreat(token)
    local _, hum, root = Core.GetChar()
    if not root then return end
    State.Locked = false
    State.Target = nil
    Core.Travel(root.Position + Vector3.new(0, 300, 0), "E1: mundur untuk pulih", token, 20)
    local t0 = os.clock()
    while Core.Go(token) and (os.clock() - t0) < 60 do
        local _, h = Core.GetChar()
        if not h then return end
        if h.Health / math.max(h.MaxHealth, 1) >= Config.TankResumeHp then return end
        Core.Say(string.format("E1: pulih HP %d%%", math.floor(100 * h.Health / math.max(h.MaxHealth, 1))))
        task.wait(1.0)
    end
end

-- E1: Pain and Suffering - pegang Yama dan terima damage (tanpa menyerang) dekat musuh
function Core.StageE1(token)
    State.Step = "E1 Pain"
    Core.StartTrial("Evil")
    local t0 = os.clock()
    while Core.Go(token) and (not Core.StageDone("Evil", 1)) and (os.clock() - t0) < Config.StageTimeout do
        if State.InDim then return end
        local char, hum, root = Core.WaitChar(token)
        if not root then return end
        Core.Weapon(char, hum, "Yama")
        local frac = hum.Health / math.max(hum.MaxHealth, 1)
        if frac < Config.TankMinHp then
            Core.Retreat(token)
        else
            local mob = Core.NearestEnemy(root.Position, 500, nil)
            if not mob then
                State.Locked = false
                State.Target = nil
                if (root.Position - Config.Spots.ForestPirate).Magnitude > 150 then
                    Core.Travel(Config.Spots.ForestPirate + Vector3.new(0, 6, 0), "E1: ke Forest Pirate", token, 15)
                else
                    Core.Say("E1: menunggu musuh...")
                    task.wait(0.5)
                end
            else
                local mr = Core.GetMobRoot(mob)
                if mr and (root.Position - mr.Position).Magnitude > 55 then
                    State.Locked = false
                    Core.Travel(mr.Position + Vector3.new(0, 3, 3), "E1: dekati " .. mob.Name, token, 8)
                end
                Core.Say(string.format("E1: tahan damage (Yama) HP %d%%", math.floor(frac * 100)))
                State.Target = mob
                State.Hover = 0
                State.Locked = true
                Core.EnableStabilizer(root)
                task.wait(0.25)
            end
        end
    end
    State.Locked = false
    State.Target = nil
end

function Core.HasHaze(mob)
    return mob:FindFirstChild("HazeESP", true) ~= nil
end

function Core.FindHaze(pos)
    local enemies = workspace:FindFirstChild("Enemies")
    if not enemies then return nil end
    local best, bd = nil, 1e9
    for _, m in ipairs(enemies:GetChildren()) do
        local h = m:FindFirstChildOfClass("Humanoid")
        local r = Core.GetMobRoot(m)
        if h and r and h.Health > 0 and (not Core.IsBlacklisted(m)) and Core.HasHaze(m) then
            local d = (r.Position - pos).Magnitude
            if d < bd then best, bd = m, d end
        end
    end
    return best
end

-- Titik kunjungan untuk E2: spawn mob sesuai LP.QuestHaze (jika ada) + pusat pulau cadangan
function Core.HazeNodes()
    local nodes = {}
    local function add(p)
        for _, q in ipairs(nodes) do
            if (q - p).Magnitude < 100 then return end
        end
        nodes[#nodes + 1] = p
    end
    local names = {}
    local qh = LP:FindFirstChild("QuestHaze")
    if qh then
        for _, c in ipairs(qh:GetChildren()) do
            local nm = c.Name
            if c:IsA("StringValue") and c.Value ~= "" then nm = c.Value end
            names[#names + 1] = string.lower(nm)
        end
    end
    local origin = workspace:FindFirstChild("_WorldOrigin")
    local spawns = origin and origin:FindFirstChild("EnemySpawns")
    if spawns and #names > 0 then
        for _, sp in ipairs(spawns:GetChildren()) do
            local low = string.lower(sp.Name)
            for _, nm in ipairs(names) do
                if string.find(low, nm, 1, true) then
                    local p = Core.PivotPos(sp)
                    if p and p.Magnitude > 5 and #nodes < 80 then add(p) end
                    break
                end
            end
        end
    end
    for _, p in ipairs(Config.Islands) do add(p) end
    return nodes
end

-- E2: Haze of Misery - bunuh semua musuh bertanda ungu (HazeESP) di tiap pulau Sea 3
function Core.StageE2(token)
    State.Step = "E2 Haze"
    Core.StartTrial("Evil")
    local t0 = os.clock()
    local nodes = Core.HazeNodes()
    local visited = {}
    while Core.Go(token) and (not Core.StageDone("Evil", 2)) and (os.clock() - t0) < Config.StageTimeout do
        if State.InDim then return end
        local _, _, root = Core.WaitChar(token)
        if not root then return end
        local mob = Core.FindHaze(root.Position)
        if mob then
            Core.Say("E2: bunuh " .. mob.Name .. " (bertanda ungu)")
            Core.Kill(mob, { token = token, timeout = 60 })
        else
            local now = os.clock()
            local bi, bd = nil, 1e9
            for i, p in ipairs(nodes) do
                if (not visited[i]) or (now - visited[i]) > 150 then
                    local d = (p - root.Position).Magnitude
                    if d < bd then bi, bd = i, d end
                end
            end
            if not bi then
                visited = {}
                nodes = Core.HazeNodes()
                task.wait(1.0)
            else
                Core.Travel(nodes[bi] + Vector3.new(0, 35, 0), string.format("E2: cari mob ungu (titik %d/%d)", bi, #nodes), token, 12, function()
                    local _, _, r = Core.GetChar()
                    return r ~= nil and Core.FindHaze(r.Position) ~= nil
                end)
                local ts = os.clock()
                local _, _, r2 = Core.GetChar()
                while Core.Go(token) and r2 and (os.clock() - ts) < 4 and not Core.FindHaze(r2.Position) do
                    task.wait(0.25)
                    _, _, r2 = Core.GetChar()
                end
                visited[bi] = os.clock()
            end
        end
    end
end

-- Beli "Random Surprise" di Death King (50 Bones) sampai dapat Hallow Essence
function Core.GetEssence(token)
    local bones = Core.GetBones()
    local now = os.clock()
    local canBuy = (bones ~= nil and bones >= 50) or (bones == nil and (now - State.LastBuyAt) > 60)
    local _, _, root = Core.GetChar()
    if not root then return end
    if not canBuy then
        Core.Say(string.format("E3: farm Bones (%s/50)", bones and tostring(bones) or "?"))
        local mob = Core.NearestEnemy(root.Position, 700, Core.AnyNamed(Config.BonesMobs))
        if mob then
            Core.Kill(mob, { token = token, timeout = 40 })
        else
            Core.Travel(Config.Spots.BonesFarm + Vector3.new(0, 30, 0), "E3: ke Haunted Castle", token, 25)
            task.wait(0.5)
        end
        return
    end
    local npc = Core.FindNpc("Death King", Config.Spots.BonesFarm, 4000, true)
    if npc then
        local p = Core.PivotPos(npc)
        if p and (root.Position - p).Magnitude > 20 then
            Core.Travel(p + Vector3.new(0, 2, 4), "E3: ke Death King", token, 8)
        end
    end
    State.LastBuyAt = os.clock()
    local res = Core.Invoke(6, "Bones", "Buy", 1, 1)
    State.Buys = State.Buys + 1
    Core.Say(string.format("E3: Random Surprise #%d -> %s", State.Buys, tostring(res)))
    task.wait(1.5)
end

-- E3: Fear the Reaper - Hallow Essence -> Soul Reaper (biarkan membunuhmu) -> dimensi Hell
function Core.StageE3(token)
    State.Step = "E3 Reaper"
    Core.StartTrial("Evil")
    local t0 = os.clock()
    local usedAt = 0
    while Core.Go(token) and (not Core.StageDone("Evil", 3)) and (os.clock() - t0) < Config.StageTimeout do
        Core.UpdateDimFlag()
        if State.InDim then
            State.Step = "E3 Hell"
            Core.DimStep(token)
        else
            local _, hum, root = Core.WaitChar(token)
            if not root then return end
            local ess = Core.FindTool("Hallow Essence")
            if ess then
                if (root.Position - Config.Spots.SoulAltar).Magnitude > 40 then
                    Core.Travel(Config.Spots.SoulAltar, "E3: ke altar Soul Reaper", token, 15)
                else
                    local reaper = Core.NearestEnemy(root.Position, 600, Core.Named("Soul Reaper"))
                    if reaper then
                        Core.Say("E3: Soul Reaper muncul, biarkan dia membunuhmu")
                        State.Locked = false
                        task.wait(1.0)
                    elseif (os.clock() - usedAt) > 12 then
                        usedAt = os.clock()
                        Core.Say("E3: pakai Hallow Essence di altar")
                        pcall(function() hum:EquipTool(ess) end)
                        task.wait(0.4)
                        pcall(function() ess:Activate() end)
                        for _, e in ipairs(Core.PromptsNear(root.Position, 40)) do Core.FirePrompt(e.prompt) end
                    else
                        task.wait(0.5)
                    end
                end
            else
                Core.GetEssence(token)
            end
        end
    end
end

-- ================= BOSS & MULAI QUEST =================

function Core.OpenDoor()
    for _ = 1, 6 do
        local r1 = Core.Invoke(5, "CDKQuest", "OpenDoor")
        local r2 = Core.Invoke(5, "CDKQuest", "OpenDoor", true)
        local s = string.lower(tostring(r1) .. " " .. tostring(r2))
        if string.find(s, "open", 1, true) then return true end
        task.wait(0.4)
    end
    return false
end

function Core.TalkCryptMaster(token)
    State.StartTried = true
    State.Step = "Mulai quest"
    Core.Travel(Config.Spots.Mansion + Vector3.new(0, 10, 0), "Ke Mansion (Crypt Master)", token, 25)
    if not Core.Go(token) then return end
    Core.OpenDoor()
    local npc = Core.FindNpc("Crypt Master", Config.Spots.Mansion, 1500, true)
    if npc then
        local p = Core.PivotPos(npc)
        Core.Travel(p + Vector3.new(0, 2, 4), "Ke Crypt Master", token, 6)
        for _, e in ipairs(Core.PromptsNear(p, 25)) do Core.FirePrompt(e.prompt) end
        Core.Say("Bicara dengan Crypt Master")
        task.wait(1.0)
    else
        warn("[CDK] Crypt Master tidak ketemu (koordinat Mansion perkiraan). Jika quest belum mulai, datangi dia manual sekali lalu START lagi.")
    end
    Core.Prog(true)
end

function Core.StageBoss(token)
    State.Step = "BOSS"
    Core.Say("BOSS: buka pintu & mulai")
    Core.Travel(Config.Spots.Mansion + Vector3.new(0, 10, 0), "BOSS: ke Mansion", token, 25)
    if not Core.Go(token) then return end
    Core.OpenDoor()
    Core.StartTrial("Boss")
    local t0 = os.clock()
    local lastStart = os.clock()
    while Core.Go(token) and (os.clock() - t0) < Config.StageTimeout do
        if Core.FindTool("Cursed Dual Katana") then return end
        local char, hum, root = Core.WaitChar(token)
        if not root then return end
        Core.UpdateDimFlag()
        if State.InDim then
            Core.DimStep(token)
        else
            local boss = Core.NearestEnemy(root.Position, 1e9, Core.Named("Cursed Skeleton"))
            if boss then
                Core.Say("BOSS: lawan " .. boss.Name .. " (Yama)")
                Core.Kill(boss, { token = token, hover = 20, weapon = "Yama", timeout = 300 })
                task.wait(2.0)
            else
                if (os.clock() - lastStart) > 15 then
                    lastStart = os.clock()
                    Core.OpenDoor()
                    Core.StartTrial("Boss")
                end
                if (root.Position - Config.Spots.BossWait).Magnitude > 120 then
                    Core.Travel(Config.Spots.BossWait, "BOSS: menunggu boss muncul", token, 30)
                else
                    Core.Say("BOSS: menunggu Cursed Skeleton Boss muncul...")
                    task.wait(1.0)
                end
            end
        end
    end
end

-- ================= MAIN LOOP =================

function Core.Done(msg)
    Core.Stop(msg)
end

function Core.RunStage(kind, n, token)
    if kind == "Good" then
        if n == 1 then Core.StageG1(token) elseif n == 2 then Core.StageG2(token) else Core.StageG3(token) end
    else
        if n == 1 then Core.StageE1(token) elseif n == 2 then Core.StageE2(token) else Core.StageE3(token) end
    end
end

local MANUAL = {
    G1 = { "Good", 1 }, G2 = { "Good", 2 }, G3 = { "Good", 3 },
    E1 = { "Evil", 1 }, E2 = { "Evil", 2 }, E3 = { "Evil", 3 },
}

function Core.Tick(token)
    local char = Core.WaitChar(token)
    if not char then return end
    if Core.FindTool("Cursed Dual Katana") then
        Core.Done("SELESAI! Cursed Dual Katana sudah ada di inventory.")
        return
    end
    Core.UpdateDimFlag()
    if State.InDim then
        State.Step = "Dimensi"
        Core.DimStep(token)
        return
    end

    local mode = Config.Mode
    local g, e, ok = Core.Prog(true)
    if mode == "AUTO" then
        if not ok then
            Core.Say("Progress CDK tidak terbaca. Tekan Cek Progress atau pakai mode manual.")
            task.wait(3.0)
            return
        end
        if (not State.StartTried) and State.ProgFin == nil and g == 0 and e == 0 then
            Core.TalkCryptMaster(token)
            return
        end
        local gs, es = Core.StageFrom(g), Core.StageFrom(e)
        if gs <= 3 then
            Core.RunStage("Good", gs, token)
        elseif es <= 3 then
            Core.RunStage("Evil", es, token)
        else
            Core.StageBoss(token)
        end
        return
    end

    if mode == "BOSS" then
        Core.StageBoss(token)
        return
    end
    local m = MANUAL[mode]
    if m then
        if ok and Core.StageFrom(m[1] == "Good" and g or e) > m[2] then
            Core.Done("Mode " .. mode .. " selesai (progress server sudah lewat trial ini).")
            return
        end
        Core.RunStage(m[1], m[2], token)
    end
end

function Core.MainLoop(token)
    Core.Preflight()
    while Core.Go(token) do
        local ok, err = pcall(Core.Tick, token)
        if not ok then
            warn("[CDK] error: " .. tostring(err))
            task.wait(1.0)
        end
        task.wait(0.1)
    end
end

function Core.EnsureConnections()
    if not Conn.Lock then
        -- Kunci posisi melayang di atas / di samping target tiap frame
        Conn.Lock = RunService.Heartbeat:Connect(function()
            if not State.Running or not State.Locked then return end
            local mob = State.Target
            if not mob or not mob.Parent then return end
            local _, _, root = Core.GetChar()
            local mr = Core.GetMobRoot(mob)
            if not root or not mr then return end
            local back = (State.Hover > 0) and 7 or 3
            local pos = mr.Position + Vector3.new(0, State.Hover, back)
            if (root.Position - pos).Magnitude > 60 then return end
            root.CFrame = CFrame.lookAt(pos, mr.Position)
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        end)
    end
    if not Conn.Jump then
        -- Deteksi teleport masuk / keluar dimensi lewat lompatan posisi besar (tween kita maks 700 studs per langkah)
        Conn.Jump = RunService.Heartbeat:Connect(function()
            if not State.Running or Config.DimForce ~= nil then return end
            local _, _, root = Core.GetChar()
            if not root then return end
            local p = root.Position
            if State.LastPos and (p - State.LastPos).Magnitude > Config.DimJump then
                State.InDim = not State.InDim
                State.Jumps = State.Jumps + 1
                State.DimIdleSince = 0
                warn(string.format("[CDK] Lompatan posisi %d studs -> dimensi: %s", math.floor((p - State.LastPos).Magnitude), tostring(State.InDim)))
            end
            State.LastPos = p
        end)
    end
    if not Conn.Noclip then
        Conn.Noclip = RunService.Stepped:Connect(function()
            if not State.Running then return end
            local char = LP.Character
            if not char then return end
            local now = os.clock()
            if State.NoclipChar ~= char or (now - State.NoclipAt) > 3 then
                State.NoclipChar = char
                State.NoclipAt = now
                State.NoclipParts = {}
                for _, d in ipairs(char:GetDescendants()) do
                    if d:IsA("BasePart") then State.NoclipParts[#State.NoclipParts + 1] = d end
                end
            end
            for _, p in ipairs(State.NoclipParts) do
                if p.Parent then p.CanCollide = false end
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
    if not Core.IsSea3() then
        Core.Say("Harus di Sea 3 (Floating Turtle / Third Sea)!")
        return
    end
    if not State.CommF then
        Core.Say("Remote CommF_ tidak ketemu. Coba rejoin.")
        return
    end
    State.Running = true
    State.Token = State.Token + 1
    State.Locked = false
    State.Target = nil
    State.StartTried = false
    State.LastPos = nil
    State.InDim = false
    State.DimIdleSince = 0
    Core.EnsureConnections()
    Core.Say("Mulai...")
    UI.Sync()
    task.spawn(Core.MainLoop, State.Token)
end

function Core.Stop(msg)
    State.Running = false
    State.Token = State.Token + 1
    State.Locked = false
    State.Target = nil
    if State.Tween then pcall(function() State.Tween:Cancel() end); State.Tween = nil end
    Core.DisableStabilizer()
    Core.RestoreCollision()
    Core.Say(msg or "Berhenti")
    UI.Sync()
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
    return UI.New("TextLabel", {
        Text = text, Position = pos, Size = size, BackgroundTransparency = 1,
        TextColor3 = color or C.Text, TextSize = textSize or 12, TextWrapped = true,
        Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center,
    }, parent)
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

local function cycle(list, cur)
    local idx = 1
    for i, v in ipairs(list) do
        if v == cur then idx = i end
    end
    return list[(idx % #list) + 1]
end

function UI.Sync()
    if not UI.Main then return end
    UI.StartBtn.Text = State.Running and "STOP" or "START"
    UI.StartBtn.BackgroundColor3 = State.Running and C.Stop or C.On
    UI.ModeBtn.Text = "Mode: " .. Config.Mode
    UI.ModeBtn.BackgroundColor3 = (Config.Mode == "AUTO") and C.Accent or C.Panel
    UI.WeaponBtn.Text = "Senjata: " .. Config.Weapon
    local dimTxt = "AUTO"
    if Config.DimForce == true then dimTxt = "MASUK" elseif Config.DimForce == false then dimTxt = "KELUAR" end
    UI.DimBtn.Text = "Dimensi: " .. dimTxt
    UI.DimBtn.BackgroundColor3 = (Config.DimForce == nil) and C.Panel or C.Accent
    UI.SpeedLabel.Text = tostring(Config.TweenSpeed)
    UI.HoverLabel.Text = tostring(Config.HoverHeight)
end

function UI.Refresh()
    if not UI.Main then return end
    UI.StatusLabel.Text = State.Status
    local g = State.ProgOk and (tostring(State.ProgG) .. "/s" .. Core.StageFrom(State.ProgG)) or "?"
    local e = State.ProgOk and (tostring(State.ProgE) .. "/s" .. Core.StageFrom(State.ProgE)) or "?"
    UI.ProgLabel.Text = string.format("Good %s | Evil %s | %s", g, e, State.Step)
    UI.FooterLabel.Text = string.format("Kill %d | Obor %d | Dim %s | Lompat %d", State.Kills, State.Torches, State.InDim and "ya" or "tidak", State.Jumps)
end

function UI.Build()
    local gui = UI.New("ScreenGui", { Name = "PaiStore_CDK", ResetOnSpawn = false, DisplayOrder = 999, IgnoreGuiInset = true }, nil)
    local parent = nil
    if typeof(gethui) == "function" then pcall(function() parent = gethui() end) end
    if not parent then pcall(function() parent = game:GetService("CoreGui") end) end
    if not parent then parent = LP:WaitForChild("PlayerGui") end
    gui.Parent = parent
    UI.Gui = gui

    local W, H = 264, 352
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
    UI.Label(header, "Auto CDK Quest", UDim2.new(0, 108, 0, 0), UDim2.new(1, -150, 1, 0), 10, C.Dim, false)

    local body = UI.New("Frame", {
        Position = UDim2.new(0, 10, 0, 40), Size = UDim2.new(1, -20, 1, -46), BackgroundTransparency = 1,
    }, main)

    local y = 0
    local function row(h)
        local cur = y
        y = y + h + 6
        return cur
    end

    UI.StatusLabel = UI.Label(body, "Siap. Tekan START.", UDim2.new(0, 0, 0, row(44)), UDim2.new(1, 0, 0, 44), 12, C.Text, false)
    UI.ProgLabel = UI.Label(body, "Good ? | Evil ? | -", UDim2.new(0, 0, 0, row(18)), UDim2.new(1, 0, 0, 18), 11, C.Accent, true)

    UI.StartBtn = UI.Btn(body, "START", UDim2.new(0, 0, 0, row(34)), UDim2.new(1, 0, 0, 34), C.On, function()
        if State.Running then Core.Stop("Berhenti") else Core.Start() end
    end)

    local ym = row(28)
    UI.ModeBtn = UI.Btn(body, "Mode: AUTO", UDim2.new(0, 0, 0, ym), UDim2.new(0.5, -3, 0, 28), C.Accent, function()
        Config.Mode = cycle(Config.ModeCycle, Config.Mode)
        UI.Sync()
    end)
    UI.WeaponBtn = UI.Btn(body, "Senjata: Melee", UDim2.new(0.5, 3, 0, ym), UDim2.new(0.5, -3, 0, 28), C.Panel, function()
        Config.Weapon = cycle(Config.WeaponCycle, Config.Weapon)
        UI.Sync()
    end)

    local yd = row(28)
    UI.DimBtn = UI.Btn(body, "Dimensi: AUTO", UDim2.new(0, 0, 0, yd), UDim2.new(0.5, -3, 0, 28), C.Panel, function()
        if Config.DimForce == nil then Config.DimForce = true
        elseif Config.DimForce == true then Config.DimForce = false
        else Config.DimForce = nil end
        if Config.DimForce ~= nil then State.InDim = Config.DimForce end
        UI.Sync()
    end)
    UI.Btn(body, "Cek Progress", UDim2.new(0.5, 3, 0, yd), UDim2.new(0.5, -3, 0, 28), C.Panel, function()
        Core.DumpProgress()
    end)

    local ys = row(28)
    UI.Label(body, "Speed", UDim2.new(0, 0, 0, ys), UDim2.new(0, 48, 0, 28), 12, C.Dim, false)
    UI.Btn(body, "-", UDim2.new(0, 52, 0, ys), UDim2.new(0, 34, 0, 28), C.Panel, function()
        Config.TweenSpeed = math.max(Config.SpeedMin, Config.TweenSpeed - 20); UI.Sync()
    end)
    UI.SpeedLabel = UI.Label(body, "300", UDim2.new(0, 90, 0, ys), UDim2.new(0, 40, 0, 28), 13, C.Text, true)
    UI.SpeedLabel.TextXAlignment = Enum.TextXAlignment.Center
    UI.Btn(body, "+", UDim2.new(0, 134, 0, ys), UDim2.new(0, 34, 0, 28), C.Panel, function()
        Config.TweenSpeed = math.min(Config.SpeedMax, Config.TweenSpeed + 20); UI.Sync()
    end)

    local yh = row(28)
    UI.Label(body, "Hover", UDim2.new(0, 0, 0, yh), UDim2.new(0, 48, 0, 28), 12, C.Dim, false)
    UI.Btn(body, "-", UDim2.new(0, 52, 0, yh), UDim2.new(0, 34, 0, 28), C.Panel, function()
        Config.HoverHeight = math.max(Config.HoverMin, Config.HoverHeight - 2); UI.Sync()
    end)
    UI.HoverLabel = UI.Label(body, "22", UDim2.new(0, 90, 0, yh), UDim2.new(0, 40, 0, 28), 13, C.Text, true)
    UI.HoverLabel.TextXAlignment = Enum.TextXAlignment.Center
    UI.Btn(body, "+", UDim2.new(0, 134, 0, yh), UDim2.new(0, 34, 0, 28), C.Panel, function()
        Config.HoverHeight = math.min(Config.HoverMax, Config.HoverHeight + 2); UI.Sync()
    end)

    UI.WarnLabel = UI.Label(body, "", UDim2.new(0, 0, 0, row(30)), UDim2.new(1, 0, 0, 30), 10, C.Dim, false)
    UI.FooterLabel = UI.Label(body, "PaiStore.id", UDim2.new(0, 0, 0, row(16)), UDim2.new(1, 0, 0, 16), 10, C.Dim, false)
    UI.FooterLabel.TextXAlignment = Enum.TextXAlignment.Center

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
    task.spawn(function()
        while UI.Gui and UI.Gui.Parent do
            pcall(UI.Refresh)
            if UI.WarnLabel then UI.WarnLabel.Text = State.Warns ~= "" and ("! " .. State.Warns) or "" end
            task.wait(0.5)
        end
    end)
end

-- ================= BOOT =================

env.PaiStoreCDKStop = function()
    pcall(function() Core.Stop("Dihentikan") end)
    for k, c in pairs(Conn) do
        pcall(function() c:Disconnect() end)
        Conn[k] = nil
    end
    if UI.Gui then pcall(function() UI.Gui:Destroy() end) end
end

UI.Build()
if not Core.IsSea3() then
    Core.Say("Bukan Sea 3! Pindah ke Sea 3 dulu.")
end
print(string.format("[PaiStore] Auto CDK Quest loaded (PlaceId %d | Sea3: %s)", game.PlaceId, tostring(Core.IsSea3())))
