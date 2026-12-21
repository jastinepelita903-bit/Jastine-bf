--[[
    PaiStore.id - CHOP A TREE AND GROW AN EGG | Auto Swing + Auto Fruit + Auto Feed Egg + Auto Hatch
    Single File | Pure ASCII | Delta / Android friendly | UI: PaiStore.id

    CARA PAKAI: tekan START. Base dan pohon dicari otomatis (tidak perlu ditandai).
    Kalau kandang tidak ketemu: berdiri di dalam kandang, tekan "Set Kandang".

    ALUR: terbang ke pohon -> tebang -> ambil buah -> bawa ke incubator, feed -> ambil egg
    -> kembali ke Base, taruh egg di kandang -> deteksi "Click to hatch!" -> hatch otomatis.
    CATATAN: nama prompt/tombol game dibaca lewat TEKS (Config.*Keywords), bukan nama remote, karena struktur internal
    game belum bisa diperiksa dari sini. Belum diuji di dalam game.
]]

if not game:IsLoaded() then game.Loaded:Wait() end

local Players = game:GetService("Players")
local VU = game:GetService("VirtualUser")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local RS = game:GetService("ReplicatedStorage")
local VIM = nil
pcall(function() VIM = game:GetService("VirtualInputManager") end)

local LP = Players.LocalPlayer
local env = (typeof(getgenv) == "function" and getgenv()) or _G

-- Bersihkan instance lama (script dijalankan ulang)
if env.PaiStoreChopStop then pcall(env.PaiStoreChopStop) end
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
            if child:IsA("ScreenGui") and child.Name == "PaiStore_Chop" then child:Destroy() end
        end
    end
end)

-- ================= CONFIG & STATE =================

local Config = {
    AutoSwing = true,              -- equip axe + swing terus (pakai tombol Auto Swing milik game bila ada)
    AutoFarm = true,               -- ambil buah (E) + bawa ke incubator + feed
    AutoHatch = true,              -- ambil egg, taruh di kandang, hatch
    AutoEquipBest = false,         -- klik tombol "Equip Best" tiap EquipBestEvery detik (menu pen harus ada)

    SwingGap = 0.12,               -- jeda Tool:Activate (hanya bila game tidak punya tombol Auto Swing)
    TravelSpeed = 150,             -- studs/detik saat terbang ke buah / incubator
    TravelMin = 40,
    TravelMax = 400,
    PickRadius = 80,               -- cari buah dalam radius ini dari posisi karakter
    FeedRadius = 70,               -- cari prompt Feed dalam radius ini dari Base
    HatchRadius = 45,              -- cari prompt Hatch dalam radius ini dari karakter
    FeedTries = 3,                 -- berapa kali prompt Feed ditekan per buah
    EquipBestEvery = 120,

    -- Pencocokan teks prompt (huruf kecil). Dicari di ActionText + ObjectText + nama prompt + nama parent.
    ChopDistance = 2.5,            -- jarak berdiri dari batang pohon
    AutoRadius = 3000,             -- pohon dicari otomatis sejauh ini
    TreeCandidates = 40,
    TreeWords = { "tree", "pohon", "orchard" },
    TreeAvoid = { "xmas", "christmas", "natal", "decor", "shop", "stump", "train", "egg", "pet" },
    ZoneWords = { "apple orchard", "zone 1", "orchard" },
    HatchTextKeywords = { "click to hatch" },
    PenRadius = 150,
    EggRadius = 80,                -- prompt egg/hatch dicari sejauh ini dari Base
    EggEvery = 3,                  -- ambil egg setelah diberi makan sebanyak ini
    BaseRetryEvery = 12,          -- coba cari Base lagi jika deteksi awal gagal
    EggTakeWait = 6,              -- waktu menunggu egg masuk inventory
    PenRetry = 6,                 -- jeda retry jika penempatan egg gagal
    EggAvoid = { "buy", "beli", "robux", "skip", "lewati", "sell", "jual", "trade", "tukar", "steal", "curi",
        "gift", "hadiah", "feed", "beri makan", "now" },
    TreeTimeout = 45,              -- detik maksimal di satu pohon sebelum pindah
    PickKeywords = { "pick", "grab", "ambil", "petik" },
    PickAvoid = { "egg", "telur", "tetas", "feed", "hatch", "trade", "buy", "sell", "shop", "pet", "mount" },
    FeedKeywords = { "feed", "beri makan", "kasih makan" },
    FruitNames = { "banana", "pisang", "strawberry", "stroberi", "apple", "apel", "grape", "anggur", "orange",
        "jeruk", "melon", "semangka", "cherry", "ceri", "mango", "mangga", "pineapple", "nanas", "coconut",
        "kelapa", "peach", "pear", "lemon", "berry", "fruit", "buah" },
    HatchKeywords = { "hatch", "tetas" },
    AutoSwingKeywords = { "auto swing", "click to start" },
    EquipBestKeywords = { "equip best" },
}

local State = {
    Running = false,
    Token = 0,
    ChopSpot = nil,
    TreeScope = nil,      -- folder tempat pohon sejenis
    TreeSig = nil,        -- nama pohon tanpa angka
    TreeList = {},
    TreeListAt = 0,
    TreeSkip = setmetatable({}, { __mode = "k" }),
    Target = nil,
    Picking = false,      -- menunggu tap pohon
    Boards = {},          -- BillboardGui (label buah "+... XP")
    TreeH = {},
    MarkHeight = 0,
    DropWait = 0,
    Scanned = false,
    SpotManual = false,
    Pen = nil,
    FedSinceEgg = 0,
    Base = nil,
    Prompts = {},
    Skip = setmetatable({}, { __mode = "k" }),   -- prompt yang gagal diambil: dilewati sementara
    PromptsTracked = false,
    Picked = 0,
    Fed = 0,
    Hatched = 0,
    Travelling = false,
    LastSwingAt = 0,
    NextGuiScanAt = 0,
    AutoBtnObj = nil,
    NextAutoClick = 0,
    NextBestAt = 0,
    NextHatchAt = 0,
    NextBaseAt = 0,
    EggPending = false,
    NoclipParts = {},
    NoclipAt = 0,
    SwingNote = "",
    ZonePos = nil,
    PenWaitUntil = 0,
    ZoneSignAt = 0,
    ZoneSign = nil,
    NextClickAt = 0,
    NextDbgAt = 0,
    Swings = 0,
}

local Core = {}
local UI = {}
local Conn = {}

-- ================= HELPERS =================

function Core.SetStatus(text)
    if UI.StatusLabel then UI.StatusLabel.Text = tostring(text) end
end

function Core.GetChar()
    local char = LP.Character
    if not char then return nil end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if hum and root and hum.Health > 0 then return char, hum, root end
    return nil
end

local function containsAny(text, list)
    for _, kw in ipairs(list) do
        if string.find(text, kw, 1, true) then return true end
    end
    return false
end

-- ================= PROMPTS (E) =================

function Core.TrackPrompts()
    if State.PromptsTracked then return end
    State.PromptsTracked = true
    Conn.PAdd = workspace.DescendantAdded:Connect(function(d)
        if d:IsA("ProximityPrompt") then State.Prompts[d] = true end
    end)
    Conn.PRem = workspace.DescendantRemoving:Connect(function(d)
        if d:IsA("ProximityPrompt") then State.Prompts[d] = nil end
    end)
    task.spawn(function()
        local n = 0
        for _, d in ipairs(workspace:GetDescendants()) do
            if d:IsA("ProximityPrompt") then State.Prompts[d] = true end
            n = n + 1
            if n % 3000 == 0 then task.wait() end
        end
    end)
end

function Core.PromptPos(p)
    local par = p.Parent
    if not par then return nil end
    if par:IsA("BasePart") then return par.Position end
    if par:IsA("Attachment") then return par.WorldPosition end
    if par:IsA("Model") then
        local ok, cf = pcall(function() return par:GetPivot() end)
        if ok and cf then return cf.Position end
    end
    local bp = par:FindFirstChildWhichIsA("BasePart", true)
    return bp and bp.Position or nil
end

function Core.PromptText(p)
    local t = (p.ActionText or "") .. " " .. (p.ObjectText or "") .. " " .. p.Name
    if p.Parent then t = t .. " " .. p.Parent.Name end
    return string.lower(t)
end

-- Prompt terdekat dari origin (dalam radius) yang teksnya cocok kws dan tidak mengandung avoid
function Core.FindPrompt(kws, origin, radius, avoid)
    local best, bestD, bestPos = nil, math.huge, nil
    for p in pairs(State.Prompts) do
        local skipUntil = State.Skip[p]
        if p.Parent and p.Enabled and not (skipUntil and os.clock() < skipUntil) then
            local text = Core.PromptText(p)
            if containsAny(text, kws) and not (avoid and containsAny(text, avoid)) then
                local pos = Core.PromptPos(p)
                if pos then
                    local d = (pos - origin).Magnitude
                    if d <= radius and d < bestD then best, bestD, bestPos = p, d, pos end
                end
            end
        end
    end
    return best, bestPos
end

function Core.FirePrompt(p)
    if not p or not p.Parent then return false end
    if typeof(fireproximityprompt) == "function" then
        local ok = pcall(function() fireproximityprompt(p) end)
        if ok then return true end
    end
    return pcall(function()
        p:InputHoldBegin()
        task.wait(math.max(p.HoldDuration, 0) + 0.05)
        p:InputHoldEnd()
    end)
end

-- ================= MOVEMENT =================

function Core.EnableNoclip()
    if Conn.Noclip then return end
    Conn.Noclip = RunService.Stepped:Connect(function()
        if not State.Travelling then return end
        local char = LP.Character
        if not char then return end
        local now = os.clock()
        if (now - State.NoclipAt) > 2 then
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

function Core.Travel(goal, label, tol)
    tol = tol or 6
    local token = State.Token
    State.Travelling = true
    local arrived = false
    for _ = 1, 80 do
        if not State.Running or State.Token ~= token then break end
        local _, _, root = Core.GetChar()
        if not root then break end
        local diff = goal - root.Position
        local dist = diff.Magnitude
        if dist <= tol then arrived = true; break end
        local step = math.min(dist, 400)
        local dur = math.max(step / Config.TravelSpeed, 0.05)
        Core.SetStatus(string.format("%s (%d studs)", label, math.floor(dist)))
        local tw = TweenService:Create(root, TweenInfo.new(dur, Enum.EasingStyle.Linear),
            { CFrame = CFrame.new(root.Position + diff.Unit * step) })
        tw:Play()
        local t0 = os.clock()
        while State.Running and State.Token == token and (os.clock() - t0) < (dur + 1)
            and tw.PlaybackState == Enum.PlaybackState.Playing do
            task.wait(0.03)
        end
        pcall(function() tw:Cancel() end)
        pcall(function() root.AssemblyLinearVelocity = Vector3.zero end)
        if step >= dist and State.Running and State.Token == token then arrived = true; break end
    end
    State.Travelling = false
    local _, _, r = Core.GetChar()
    if r then pcall(function() r.AssemblyLinearVelocity = Vector3.zero end) end
    return arrived
end

-- ================= GUI TEXT / BUTTON =================

local function guiVisible(obj)
    local cur = obj
    while cur and cur ~= game do
        if cur:IsA("GuiObject") and not cur.Visible then return false end
        if cur:IsA("ScreenGui") and not cur.Enabled then return false end
        cur = cur.Parent
    end
    return true
end

-- Cari TextLabel/TextButton yang teksnya cocok (visible = hanya yang tampak). Mengabaikan UI PaiStore sendiri.
function Core.FindGuiText(kws, visibleOnly)
    local pg = LP:FindFirstChild("PlayerGui")
    if not pg then return nil end
    for _, d in ipairs(pg:GetDescendants()) do
        if (d:IsA("TextButton") or d:IsA("TextLabel")) and d.Text ~= "" then
            if not (UI.Gui and d:IsDescendantOf(UI.Gui)) then
                if containsAny(string.lower(d.Text), kws) and ((not visibleOnly) or guiVisible(d)) then
                    return d
                end
            end
        end
    end
    return nil
end

function Core.ClickGui(obj)
    local btn = obj
    while btn and not btn:IsA("GuiButton") do btn = btn.Parent end
    if not btn then btn = obj end
    -- 1) panggil koneksi sinyal tombol langsung (tidak perlu tombol terlihat)
    if btn:IsA("GuiButton") and typeof(getconnections) == "function" then
        for _, sig in ipairs({ btn.MouseButton1Click, btn.Activated }) do
            local ok, conns = pcall(getconnections, sig)
            if ok and conns and #conns > 0 then
                for _, c in ipairs(conns) do pcall(function() c:Fire() end) end
                return true
            end
        end
    end
    -- 2) klik virtual di tengah tombol
    if VIM and btn:IsA("GuiObject") and guiVisible(btn) then
        local sg = btn:FindFirstAncestorOfClass("ScreenGui")
        local inset = Vector2.zero
        if sg and not sg.IgnoreGuiInset then inset = GuiService:GetGuiInset() end
        local pos = btn.AbsolutePosition + btn.AbsoluteSize / 2 + inset
        local ok = pcall(function()
            VIM:SendMouseButtonEvent(pos.X, pos.Y, 0, true, game, 0)
            task.wait(0.03)
            VIM:SendMouseButtonEvent(pos.X, pos.Y, 0, false, game, 0)
        end)
        return ok
    end
    return false
end

-- ================= TOOLS & SWING =================

function Core.FindAxe(char)
    local function isAxe(t) return t:IsA("Tool") and string.find(string.lower(t.Name), "axe", 1, true) ~= nil end
    for _, t in ipairs(char:GetChildren()) do
        if isAxe(t) then return t end
    end
    local bp = LP:FindFirstChild("Backpack")
    if bp then
        for _, t in ipairs(bp:GetChildren()) do
            if isAxe(t) then return t end
        end
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") and not containsAny(string.lower(t.Name), Config.FruitNames) then return t end   -- cadangan: tool pertama di hotbar (slot 1)
        end
    end
    return nil
end

-- Klik virtual di area dunia (kanan-tengah layar): sebagian game membaca klik/tap, bukan Tool.Activated
function Core.NativeClick()
    if not VIM then return end
    local cam = workspace.CurrentCamera
    local vs = cam and cam.ViewportSize or Vector2.new(800, 400)
    local x, y = math.floor(vs.X * 0.62), math.floor(vs.Y * 0.38)
    if UIS.TouchEnabled then
        pcall(function()
            VIM:SendTouchEvent(93, 0, x, y)
            task.delay(0.03, function() pcall(function() VIM:SendTouchEvent(93, 2, x, y) end) end)
        end)
    end
    pcall(function()
        VIM:SendMouseButtonEvent(x, y, 0, true, game, 1)
        task.delay(0.03, function() pcall(function() VIM:SendMouseButtonEvent(x, y, 0, false, game, 1) end) end)
    end)
end

-- Axe di-equip + ayunan. Bila game punya tombol "Auto Swing", cukup nyalakan tombol itu.
-- Return teks catatan untuk HUD debug.
function Core.EnsureSwing()
    local char, hum = Core.GetChar()
    if not char then return "tidak ada karakter" end
    local axe = Core.FindAxe(char)
    if not axe then return "axe TIDAK ketemu" end
    if axe.Parent ~= char then
        pcall(function() hum:EquipTool(axe) end)
        task.wait(0.15)
    end

    local now = os.clock()
    if now >= State.NextGuiScanAt then
        State.NextGuiScanAt = now + 1.5
        State.AutoBtnObj = Core.FindGuiText(Config.AutoSwingKeywords, false)
    end
    local obj = State.AutoBtnObj
    if obj and obj.Parent then
        -- tombol game ada: tekan hanya saat teksnya masih "Click to start" (belum menyala)
        local low = string.lower(obj.Text)
        if string.find(low, "click to start", 1, true) and now >= State.NextAutoClick then
            State.NextAutoClick = now + 3
            Core.ClickGui(obj)
        end
        return "axe=" .. axe.Name .. " | tombol game: '" .. obj.Text .. "'"
    end
    if (now - State.LastSwingAt) >= Config.SwingGap then
        State.LastSwingAt = now
        State.Swings = State.Swings + 1
        pcall(function() axe:Activate() end)
    end
    if now >= State.NextClickAt then
        State.NextClickAt = now + 0.3
        Core.NativeClick()
    end
    return "axe=" .. axe.Name .. " | swing manual #" .. State.Swings .. " (tombol Auto Swing game tidak ketemu)"
end

function Core.HeldNonAxe()
    local char = LP.Character
    if not char then return nil end
    for _, t in ipairs(char:GetChildren()) do
        if t:IsA("Tool") and not string.find(string.lower(t.Name), "axe", 1, true) then return t end
    end
    return nil
end

-- ================= POHON =================

local function treeSig(name)
    return (string.lower(string.gsub(name, "[%d_%- ]+$", "")))
end

local function scanTrees(scope, sig)
    local out = {}
    for _, d in ipairs(scope:GetDescendants()) do
        if d:IsA("Model") and treeSig(d.Name) == sig then out[#out + 1] = d end
    end
    return out
end

-- Dari part yang di-tap, tentukan model pohonnya lalu cari pohon sejenis
function Core.MarkTree(part)
    local m = part:FindFirstAncestorOfClass("Model")
    if not m then return false end
    while m.Parent and m.Parent ~= workspace and m.Parent:IsA("Model") do
        local twins = 0
        for _, c in ipairs(m.Parent:GetChildren()) do
            if c ~= m and c:IsA("Model") and treeSig(c.Name) == treeSig(m.Name) then twins = twins + 1 end
        end
        if twins > 0 then break end
        local _, size = m.Parent:GetBoundingBox()
        if size.X > 60 or size.Z > 60 then break end
        m = m.Parent
    end
    local _, size = m:GetBoundingBox()
    if size.X > 80 or size.Z > 80 or m:FindFirstChildOfClass("Humanoid") then return false end

    local scope, sig = m.Parent, treeSig(m.Name)
    for _ = 1, 2 do
        if scope == workspace or #scanTrees(scope, sig) >= 2 then break end
        scope = scope.Parent
    end
    State.TreeScope, State.TreeSig, State.TreeListAt, State.Target = scope, sig, 0, nil
    State.TreeH, State.MarkHeight = {}, Core.TreeHeight(m)
    print("[PaiStore] Pohon ditandai: " .. m:GetFullName() .. " | sejenis: " .. #scanTrees(scope, sig))
    return true
end

function Core.TreeHeight(m)
    local lo, hi = math.huge, -math.huge
    for _, d in ipairs(m:GetDescendants()) do
        if d:IsA("BasePart") and d.Transparency < 0.9 and d.Size.Magnitude >= 3 then
            local cf, sz = d.CFrame, d.Size
            local half = (math.abs(cf.RightVector.Y) * sz.X + math.abs(cf.UpVector.Y) * sz.Y
                + math.abs(cf.LookVector.Y) * sz.Z) / 2
            lo = math.min(lo, d.Position.Y - half)
            hi = math.max(hi, d.Position.Y + half)
        end
    end
    return hi > lo and hi - lo or 0
end

-- Masih berdiri = tingginya belum menyusut lebih dari setengah (pohon rebah/tunggul dianggap selesai)
function Core.TreeAlive(m)
    if not m.Parent then return false end
    local h = Core.TreeHeight(m)
    local ref = math.max(State.TreeH[m] or 0, State.MarkHeight)
    State.TreeH[m] = math.max(State.TreeH[m] or 0, h)
    return h >= 3 and h >= ref * 0.5
end

-- Cari pohon sendiri (tanpa ditandai): nama model/folder, atau model yang punya atribut HP
local function isTreeModel(d)
    if not d:IsA("Model") or d:FindFirstChildOfClass("Humanoid") then return false end
    local n = string.lower(d.Name)
    if containsAny(n, Config.TreeAvoid) then return false end
    if containsAny(n, Config.TreeWords) then return true end
    if d:GetAttribute("Health") ~= nil or d:GetAttribute("HP") ~= nil or d:GetAttribute("MaxHealth") ~= nil then
        return true
    end
    local p = d.Parent
    for _ = 1, 2 do
        if not p or p == workspace then break end
        if containsAny(string.lower(p.Name), Config.TreeWords) then return true end
        p = p.Parent
    end
    return false
end

-- naik ke model pohon terluar supaya daun/batang tidak dianggap pohon sendiri
local function treeRoot(m)
    local p = m.Parent
    while p and p ~= workspace and isTreeModel(p) do
        local _, s = p:GetBoundingBox()
        if s.X > 60 or s.Z > 60 then break end
        m, p = p, p.Parent
    end
    return m
end

function Core.AutoTrees(anchor)
    anchor = anchor or State.ZonePos or State.ChopSpot
    local out, cands = {}, {}
    if not anchor then return out end
    for _, d in ipairs(workspace:GetDescendants()) do
        if isTreeModel(d) then
            local dist = (d:GetPivot().Position - anchor).Magnitude
            if dist <= Config.AutoRadius then cands[#cands + 1] = { m = d, d = dist } end
        end
    end
    table.sort(cands, function(a, b) return a.d < b.d end)
    local seen = {}
    for _, c in ipairs(cands) do
        if #out >= Config.TreeCandidates then break end
        local m = treeRoot(c.m)
        if not seen[m] then
            seen[m] = true
            local _, size = m:GetBoundingBox()
            if size.X <= 60 and size.Z <= 60 and Core.TreeHeight(m) >= 6 then out[#out + 1] = m end
        end
    end
    return out
end

function Core.FindTree(from)
    if State.TreeSig and (not State.TreeScope or not State.TreeScope.Parent) then return nil end
    local now = os.clock()
    if now >= State.TreeListAt then
        State.TreeListAt = now + 5
        State.TreeList = State.TreeSig and scanTrees(State.TreeScope, State.TreeSig) or Core.AutoTrees()
    end
    local best, bestD = nil, math.huge
    for _, m in ipairs(State.TreeList) do
        local skip = State.TreeSkip[m]
        if m.Parent and not (skip and now < skip) then
            local d = (m:GetPivot().Position - from).Magnitude
            if d < bestD and Core.TreeAlive(m) then best, bestD = m, d end
        end
    end
    return best
end

-- Titik berdiri tepat di samping batang
function Core.TreeStand(m, from)
    local cf, size = m:GetBoundingBox()
    local c = cf.Position
    local center = Vector3.new(c.X, c.Y - size.Y / 2 + 3, c.Z)
    local flat = Vector3.new(from.X - c.X, 0, from.Z - c.Z)
    local dir = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(0, 0, 1)
    local reach = math.max(size.X, size.Z) / 2 + 4
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances = { m }
    local hit = workspace:Raycast(center + dir * reach, dir * -reach, params)
    local stand = hit and (hit.Position + dir * Config.ChopDistance) or (center + dir * 3)
    return stand, center
end

local function farFrom(a, b)
    return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude > 5 or math.abs(a.Y - b.Y) > 10
end

-- Terbang ke pohon / Titik Chop. Return false bila belum boleh mengayun.
function Core.GoToTree(root)
    local t = State.Target
    if t and not Core.TreeAlive(t.model) then
        if t.arrivedAt then State.DropWait = os.clock() + 1.5; State.ZonePos = t.stand end
        t, State.Target = nil, nil
    elseif t and os.clock() - t.since > Config.TreeTimeout then
        State.TreeSkip[t.model] = os.clock() + 90
        t, State.Target = nil, nil
    end
    if os.clock() < State.DropWait then
        Core.SetStatus("Menunggu buah jatuh...")
        return false
    end
    if not t then
        local m = Core.FindTree(State.ZonePos or State.ChopSpot or root.Position)
        if not m then
            if not State.TreeSig and #State.TreeList == 0 then
                -- pohon belum ter-load: terbang dulu ke papan zona
                local z = Core.FindZoneSign()
                if z and farFrom(root.Position, z) then
                    Core.Travel(z, "Terbang ke zona pohon", 8)
                    State.ChopSpot, State.TreeListAt = z, 0
                else
                    Core.SetStatus("Pohon tidak ketemu: tekan Scan")
                end
            else
                Core.SetStatus("Menunggu pohon tumbuh...")
            end
            task.wait(0.5)
            return false
        end
        local stand, center = Core.TreeStand(m, root.Position)
        t = { model = m, stand = stand, center = center, since = os.clock() }
        State.Target = t
    end

    if farFrom(root.Position, t.stand) then
        if not Core.Travel(t.stand, "Terbang ke pohon", 2) then return false end
    end
    if not t.arrivedAt then t.arrivedAt, t.since = os.clock(), os.clock() end
    local _, _, r = Core.GetChar()
    if not r then return false end
    local look = Vector3.new(t.center.X, r.Position.Y, t.center.Z)
    if (look - r.Position).Magnitude > 0.5 and r.CFrame.LookVector:Dot((look - r.Position).Unit) < 0.9 then
        r.CFrame = CFrame.lookAt(r.Position, look)
    end
    return true
end

function Core.CancelPick()
    State.Picking = false
    if Conn.Tap then Conn.Tap:Disconnect(); Conn.Tap = nil end
end

function Core.StartPick()
    Core.CancelPick()
    State.Picking = true
    local function choose(ray)
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = { LP.Character }
        local hit = workspace:Raycast(ray.Origin, ray.Direction * 500, params)
        if hit and Core.MarkTree(hit.Instance) then
            Core.CancelPick()
            Core.SetStatus("Pohon ditandai. Tekan START.")
            UI.Sync()
        else
            print("[PaiStore] Tap gagal: " .. (hit and hit.Instance:GetFullName() or "tidak kena apa-apa"))
            Core.SetStatus("Itu bukan pohon, tap batangnya lagi")
        end
    end
    if UIS.TouchEnabled then
        Conn.Tap = UIS.TouchTapInWorld:Connect(function(pos, onUI)
            if not onUI then choose(workspace.CurrentCamera:ViewportPointToRay(pos.X, pos.Y)) end
        end)
    else
        Conn.Tap = UIS.InputBegan:Connect(function(input, onUI)
            if not onUI and input.UserInputType == Enum.UserInputType.MouseButton1 then
                choose(workspace.CurrentCamera:ScreenPointToRay(input.Position.X, input.Position.Y))
            end
        end)
    end
    Core.SetStatus("Sekarang tap batang pohon yang mau ditebang")
end

-- ================= BUAH =================

local function listTools()
    local out = {}
    local function add(c)
        if not c then return end
        for _, t in ipairs(c:GetChildren()) do
            if t:IsA("Tool") then out[#out + 1] = t end
        end
    end
    add(LP.Character)
    add(LP:FindFirstChild("Backpack"))
    return out
end

local function toolSet()
    local set = {}
    for _, t in ipairs(listTools()) do set[t] = true end
    return set
end

function Core.TrackBoards()
    if Conn.BAdd then return end
    local function add(d)
        if d:IsA("BillboardGui") then State.Boards[d] = os.clock() end
    end
    Conn.BAdd = workspace.DescendantAdded:Connect(add)
    for _, d in ipairs(workspace:GetDescendants()) do add(d) end
    local pg = LP:FindFirstChild("PlayerGui")
    if pg then
        Conn.BAddGui = pg.DescendantAdded:Connect(add)
        for _, d in ipairs(pg:GetDescendants()) do add(d) end
    end
end

-- Label buah di tanah: nama + "+950K XP". Return nama buah, atau nil kalau bukan.
local function boardFruitName(bb)
    local parts = {}
    for _, d in ipairs(bb:GetDescendants()) do
        if d:IsA("TextLabel") or d:IsA("TextButton") then
            parts[#parts + 1] = (string.gsub(d.Text, "<[^>]+>", ""))
        end
    end
    local text = string.lower(table.concat(parts, " "))
    local pat = "%+%s*[%d%.,]+%s*%a?%s*xp"
    if not string.find(text, pat) then return nil end
    local rest = string.gsub(text, pat, "")
    return string.match(rest, "%a%a%a+")
end

local function boardPart(bb)
    local a = bb.Adornee or bb.Parent
    if a and a:IsA("Attachment") then a = a.Parent end
    if a and a:IsA("Model") then a = a.PrimaryPart or a:FindFirstChildWhichIsA("BasePart", true) end
    if a and a:IsA("BasePart") and a:IsDescendantOf(workspace) then return a end
    return nil
end

function Core.FindZoneSign()
    if os.clock() < State.ZoneSignAt then return State.ZoneSign end
    State.ZoneSignAt = os.clock() + 10
    local all = workspace:GetDescendants()
    for _, kw in ipairs(Config.ZoneWords) do
        for _, d in ipairs(all) do
            if d:IsA("TextLabel") and string.find(string.lower(d.Text), kw, 1, true) then
                local gui = d:FindFirstAncestorWhichIsA("LayerCollector")
                local part = gui and boardPart(gui)
                if part then State.ZoneSign = part.Position; return part.Position end
            end
        end
    end
    return nil
end

function Core.FindFruit(root)
    local now = os.clock()
    local best, bestD = nil, Config.PickRadius
    for bb, since in pairs(State.Boards) do
        if not bb:IsDescendantOf(game) then
            State.Boards[bb] = nil
        elseif bb.Enabled and now - since > 0.5 and not (State.Skip[bb] and now < State.Skip[bb]) then
            local part = boardPart(bb)
            if part then
                local d = (part.Position - root.Position).Magnitude
                if d <= bestD and math.abs(part.Position.Y - root.Position.Y) <= 12 then
                    local m = part:FindFirstAncestorOfClass("Model")
                    local held = m and m:FindFirstChildOfClass("Humanoid")
                    local label = string.lower(part.Name .. " " .. part.Parent.Name)
                    local name = not held and boardFruitName(bb)
                    if name and not containsAny(label, { "egg", "telur" }) then
                        best, bestD = { bb = bb, part = part, name = name, pos = part.Position }, d
                    end
                end
            end
        end
    end
    return best
end

-- Pegang buah, lalu tekan prompt Feed di dekat Base
function Core.Feed(before, name)
    local token = State.Token
    if not State.Base then Core.AutoBase() end
    if not State.Base then return end
    local fruits = {}
    for _, tool in ipairs(listTools()) do
        local low = string.lower(tool.Name)
        if not string.find(low, "axe", 1, true) and ((not before[tool]) or containsAny(low, Config.FruitNames)
            or (name and string.find(low, name, 1, true))) then
            fruits[#fruits + 1] = tool
        end
    end
    if not Core.Travel(State.Base, "Bawa ke incubator", 3) then return end
    for i = 1, math.max(math.min(#fruits, 5), 1) do
        if not State.Running or State.Token ~= token then return end
        local _, hum = Core.GetChar()
        if not hum then return end
        local tool = fruits[i]
        if tool and tool.Parent then
            pcall(function() hum:EquipTool(tool) end)
            task.wait(0.3)
        end
        local feed, fpos = Core.FindPrompt(Config.FeedKeywords, State.Base, Config.FeedRadius, nil)
        if not feed then
            if not State.Scanned then State.Scanned = true; Core.Scan() end
            Core.SetStatus("Prompt Feed tidak ketemu (cek console F9)")
            task.wait(1.5)
            return
        end
        if not Core.Travel(fpos + Vector3.new(0, 3, 0), "Ke telur", 3) then return end
        for _ = 1, Config.FeedTries do
            Core.FirePrompt(feed)
            task.wait(0.4)
        end
        State.Fed = State.Fed + 1
        State.FedSinceEgg = State.FedSinceEgg + 1
    end
    Core.EggStep()
end

function Core.PickFruit(fr)
    local token = State.Token
    local t = State.Target
    if t and t.arrivedAt and os.clock() - t.arrivedAt > 1 and (fr.pos - t.center).Magnitude <= 30 then
        State.TreeSkip[t.model] = os.clock() + 60   -- sudah jatuh buahnya: pindah pohon
        State.Target = nil
    end
    local before = toolSet()
    if not Core.Travel(fr.pos + Vector3.new(0, 2, 0), "Ke buah " .. fr.name, 1.5) then return end

    local function taken()
        local p = fr.part
        if not fr.bb:IsDescendantOf(game) or not fr.bb.Enabled or not p:IsDescendantOf(workspace) then return true end
        if LP.Character and p:IsDescendantOf(LP.Character) then return true end
        if (p.Position - fr.pos).Magnitude > 8 then return true end
        for _, tool in ipairs(listTools()) do
            if not before[tool] then return true end
        end
        return false
    end

    local holder = fr.part.Parent
    if not holder or holder == workspace or not holder:IsA("Model") then holder = fr.part end

    for _ = 1, 5 do
        if not State.Running or State.Token ~= token then return end
        if taken() then break end
        local _, _, r = Core.GetChar()
        if not r then return end
        r.CFrame = CFrame.new(fr.part.Position + Vector3.new(0, 1.5, 0))
        if typeof(firetouchinterest) == "function" then
            pcall(function()
                firetouchinterest(r, fr.part, 0)
                firetouchinterest(r, fr.part, 1)
            end)
        end
        for pr in pairs(State.Prompts) do
            local pos = pr.Parent and pr.Enabled and Core.PromptPos(pr)
            if pos and (pos - fr.part.Position).Magnitude <= 6 and not containsAny(Core.PromptText(pr),
                { "feed", "beri makan", "hatch", "tetas", "buy", "beli", "sell", "jual", "shop", "trade" }) then
                Core.FirePrompt(pr)
            end
        end
        local cd = holder:FindFirstChildWhichIsA("ClickDetector", true)
        if cd and typeof(fireclickdetector) == "function" then pcall(function() fireclickdetector(cd) end) end
        task.wait(0.3)
    end

    if not taken() then
        State.Skip[fr.bb] = os.clock() + 15
        print("[PaiStore] Buah gagal diambil: " .. holder:GetFullName() .. " (" .. holder.ClassName .. ")")
        for i, d in ipairs(holder:GetDescendants()) do
            if i > 20 then break end
            print("[PaiStore]   " .. d.ClassName .. " " .. d.Name)
        end
        Core.SetStatus("Buah gagal diambil (cek console F9)")
        task.wait(1)
        return
    end
    State.Picked = State.Picked + 1
    task.wait(0.3)
    Core.Feed(before, fr.name)
end

-- ================= EGG: ambil -> taruh di kandang -> hatch =================

function Core.EggPrompt(kind)
    if not State.Base then return nil end
    local best, bestD, bestPos = nil, Config.EggRadius, nil
    local takeWords = { "take", "ambil", "pick", "angkat", "collect", "claim", "get", "grab", "pickup" }
    for p in pairs(State.Prompts) do
        if p.Parent and p.Enabled and not (State.Skip[p] and os.clock() < State.Skip[p]) then
            local text = Core.PromptText(p)
            local hasEgg = containsAny(text, { "egg", "telur" })
            local ok = false
            if kind == "take" then
                -- Nama prompt game bisa berbeda-beda; tetap wajib mengandung kata egg/telur.
                ok = hasEgg and containsAny(text, takeWords)
            else
                ok = containsAny(text, Config.HatchKeywords)
            end
            local pos = ok and not containsAny(text, Config.EggAvoid) and Core.PromptPos(p)
            if pos then
                local d = (pos - State.Base).Magnitude
                if d <= bestD then
                    best, bestD, bestPos = p, d, pos
                end
            end
        end
    end
    return best, bestPos
end

function Core.FindPen()
    -- Posisi manual dari tombol Set Kandang selalu diprioritaskan.
    if State.Pen then return State.Pen end
    if not State.Base then return nil end

    local best, bestD = nil, 140
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("Model") or d:IsA("BasePart") then
            local n = string.lower(d.Name)
            local isPen = n == "pen" or containsAny(n, {
                "animalpen", "animal pen", "petpen", "pet pen", "penfloor", "penarea", "kandang"
            })
            if isPen then
                local ok, pos = pcall(function()
                    return d:IsA("BasePart") and d.Position or d:GetPivot().Position
                end)
                if ok and pos then
                    local dist = (pos - State.Base).Magnitude
                    if dist < bestD then
                        best, bestD = Vector3.new(pos.X, State.Base.Y, pos.Z), dist
                    end
                end
            end
        end
    end

    if not best then
        -- Beberapa game tidak memakai nama object "Pen". Cari Billboard bertuliskan Animal Pen.
        for _, d in ipairs(workspace:GetDescendants()) do
            if d:IsA("TextLabel") and string.find(string.lower(d.Text), "animal pen", 1, true) then
                local gui = d:FindFirstAncestorWhichIsA("LayerCollector")
                local part = gui and boardPart(gui)
                if part then
                    local dist = (part.Position - State.Base).Magnitude
                    if dist < bestD then
                        best = Vector3.new(part.Position.X, State.Base.Y, part.Position.Z)
                        bestD = dist
                    end
                end
            end
        end
    end

    -- Jangan menjatuhkan egg di incubator jika lokasi pen belum ditemukan.
    -- Game ini mengharuskan egg ditempatkan di Animal Pen agar timer hatch dimulai.
    return best
end

-- Game meminta "klik di kandang": arahkan kamera ke titik itu lalu tap tengah layar
function Core.ClickWorld(point, tool)
    local cam = workspace.CurrentCamera
    local oldType = cam.CameraType
    cam.CameraType = Enum.CameraType.Scriptable
    cam.CFrame = CFrame.lookAt(point + Vector3.new(0, 14, 8), point)
    task.wait(0.2)
    local x, y = math.floor(cam.ViewportSize.X / 2), math.floor(cam.ViewportSize.Y / 2)
    if tool then pcall(function() tool:Activate() end) end
    if VIM then
        pcall(function()
            if UIS.TouchEnabled then
                VIM:SendTouchEvent(94, 0, x, y)
                task.wait(0.05)
                VIM:SendTouchEvent(94, 2, x, y)
            else
                VIM:SendMouseButtonEvent(x, y, 0, true, game, 0)
                task.wait(0.05)
                VIM:SendMouseButtonEvent(x, y, 0, false, game, 0)
            end
        end)
    end
    task.wait(0.15)
    cam.CameraType = oldType
end

function Core.PlaceInPen(tool)
    if not tool or not tool.Parent then return false end
    if not State.Base then
        Core.SetStatus("Base belum disetel: berdiri di incubator lalu tekan Set Base")
        return false
    end

    local pen = Core.FindPen()
    if not pen then
        Core.SetStatus("Animal Pen belum terdeteksi: berdiri di dalam kandang lalu tekan Set Kandang")
        return false
    end
    local function held()
        local backpack = LP:FindFirstChild("Backpack")
        return tool and tool.Parent and (tool.Parent == LP.Character or tool.Parent == backpack)
    end

    -- Jangan mengacak posisi terlalu jauh; klik area tengah kandang lebih konsisten.
    local offsets = {
        Vector3.new(0, 0, 0), Vector3.new(3, 0, 0), Vector3.new(-3, 0, 0),
        Vector3.new(0, 0, 3), Vector3.new(0, 0, -3)
    }
    for i, offset in ipairs(offsets) do
        if not State.Running then return false end
        if not held() then return true end

        local spot = pen + offset
        if not Core.Travel(spot + Vector3.new(0, 3, 5), "Kembali ke Base / kandang", 3) then
            return false
        end

        local _, hum = Core.GetChar()
        if not hum then return false end
        pcall(function() hum:EquipTool(tool) end)
        task.wait(0.25)
        Core.ClickWorld(spot + Vector3.new(0, 1, 0), tool)

        local deadline = os.clock() + 1.8
        repeat
            task.wait(0.15)
            if not held() then return true end
        until os.clock() >= deadline

        if Core.FindGuiText({ "pen is full", "kandang penuh" }, true) then
            Core.SetStatus("Kandang penuh; egg tetap disimpan di inventory")
            return false
        end
    end
    Core.SetStatus("Egg belum berhasil ditaruh; akan dicoba lagi")
    return false
end

local function newTool(before)
    for _, t in ipairs(listTools()) do
        if not before[t] then return t end
    end
    return nil
end

local function findEggTool()
    for _, t in ipairs(listTools()) do
        if containsAny(string.lower(t.Name), { "egg", "telur" }) then return t end
    end
    return nil
end

-- Egg di kandang yang labelnya "Click to hatch!"
function Core.FindHatchReady()
    if not State.Base then return nil end
    local now = os.clock()
    for bb in pairs(State.Boards) do
        if bb:IsDescendantOf(game) and bb.Enabled and not (State.Skip[bb] and now < State.Skip[bb]) then
            for _, d in ipairs(bb:GetDescendants()) do
                if (d:IsA("TextLabel") or d:IsA("TextButton")) and guiVisible(d)
                    and containsAny(string.lower(d.Text), Config.HatchTextKeywords) then
                    local part = boardPart(bb)
                    if part and (part.Position - State.Base).Magnitude <= Config.PenRadius then
                        return bb, part, d
                    end
                end
            end
        end
    end
    return nil
end

function Core.HatchAt(bb, part, label)
    if not bb or not part or not label then return false end
    State.Skip[bb] = os.clock() + 3
    if not Core.Travel(part.Position + Vector3.new(0, 3, 5), "Kembali ke egg untuk Hatch", 4) then return false end

    local _, hum = Core.GetChar()
    if not hum then return false end
    pcall(function() hum:UnequipTools() end)
    local before = toolSet()
    local holder = (part.Parent and part.Parent:IsA("Model")) and part.Parent or part
    local cd = holder:FindFirstChildWhichIsA("ClickDetector", true)

    for attempt = 1, 3 do
        if not State.Running then return false end
        if cd and typeof(fireclickdetector) == "function" then
            pcall(function() fireclickdetector(cd) end)
        end
        Core.ClickWorld(part.Position, nil)
        task.wait(0.8)
        local stillReady = label:IsDescendantOf(game)
            and containsAny(string.lower(label.Text), Config.HatchTextKeywords)
        local pet = newTool(before)
        if not stillReady or pet then
            State.Hatched = State.Hatched + 1
            if pet then Core.PlaceInPen(pet) end
            Core.SetStatus("Egg berhasil di-Hatch")
            return true
        end
    end

    State.Skip[bb] = os.clock() + 5
    Core.SetStatus("Tombol Hatch belum merespons; akan dicoba ulang")
    return false
end

function Core.EggStep()
    if not Config.AutoHatch or not State.Running then return false end
    if not State.Base then
        Core.SetStatus("Base belum ditemukan; set Base di area incubator")
        return false
    end

    -- Prioritas 1: hatch egg yang sudah siap di kandang.
    local bb, part, label = Core.FindHatchReady()
    if bb then
        Core.HatchAt(bb, part, label)
        return true
    end

    -- Prioritas 2: prompt Hatch yang tersedia di sekitar Base.
    local hp, hpos = Core.EggPrompt("hatch")
    if hp and hpos then
        State.Skip[hp] = os.clock() + 4
        local before = toolSet()
        if Core.Travel(hpos + Vector3.new(0, 3, 0), "Kembali ke Base untuk Hatch", 4) then
            for _ = 1, 3 do
                if not hp.Parent or not hp.Enabled then break end
                Core.FirePrompt(hp)
                task.wait(0.6)
            end
            local pet = newTool(before)
            if pet then
                State.Hatched = State.Hatched + 1
                Core.PlaceInPen(pet)
            end
        end
        return true
    end

    if os.clock() < State.PenWaitUntil then return false end

    -- Prioritas 3: bila egg sudah ada di backpack, langsung bawa ke Base/kandang.
    local egg = findEggTool()
    if egg then
        State.EggPending = true
        Core.SetStatus("Egg ditemukan: kembali ke Base / kandang...")
        if Core.PlaceInPen(egg) then
            State.EggPending = false
            State.FedSinceEgg = 0
            State.PenWaitUntil = 0
            return true
        end
        State.PenWaitUntil = os.clock() + Config.PenRetry
        return true
    end

    -- Prioritas 4: ambil egg dari incubator setelah jumlah feed terpenuhi.
    if State.FedSinceEgg >= Config.EggEvery then
        local tp, tpos = Core.EggPrompt("take")
        if tp and tpos then
            State.Skip[tp] = os.clock() + 3
            local before = toolSet()
            if Core.Travel(tpos + Vector3.new(0, 3, 0), "Kembali ke Base untuk mengambil Egg", 4) then
                Core.SetStatus("Mengambil egg...")
                Core.FirePrompt(tp)
                local deadline = os.clock() + Config.EggTakeWait
                repeat
                    task.wait(0.2)
                    egg = findEggTool()
                    if egg then break end
                until os.clock() >= deadline

                -- Beberapa game memunculkan Tool dengan jeda; jangan mengambil Tool acak.
                if egg then
                    State.FedSinceEgg = 0
                    State.EggPending = true
                    Core.SetStatus("Egg berhasil diambil; menuju kandang...")
                    if Core.PlaceInPen(egg) then
                        State.EggPending = false
                        State.PenWaitUntil = 0
                    else
                        State.PenWaitUntil = os.clock() + Config.PenRetry
                    end
                else
                    State.Skip[tp] = os.clock() + 2
                    Core.SetStatus("Prompt egg ditekan, tetapi Tool egg belum muncul")
                end
            end
            return true
        else
            Core.SetStatus("Feed cukup; prompt Take / Collect Egg belum terdeteksi")
        end
    end
    return false
end

-- Tekan tombol "Base / Pangkalan" milik game agar posisi plot tersimpan sendiri
local function nearIncubator(pos)
    for _, d in ipairs(workspace:GetDescendants()) do
        if (d:IsA("Model") or d:IsA("BasePart")) and containsAny(string.lower(d.Name), { "incubator", "pedestal" }) then
            local p = d:IsA("BasePart") and d.Position or d:GetPivot().Position
            if (p - pos).Magnitude <= 80 then return true end
        end
    end
    return false
end

function Core.AutoBase()
    if State.Base then return end
    local pg = LP:FindFirstChild("PlayerGui")
    local _, _, root = Core.GetChar()
    if not pg or not root then return end
    local old = root.Position
    for _, d in ipairs(pg:GetDescendants()) do
        if (d:IsA("TextLabel") or d:IsA("TextButton")) and guiVisible(d) then
            local text = string.gsub(string.gsub(string.lower(d.Text), "<[^>]+>", ""), "[^%a]", "")
            if text == "base" or text == "pangkalan" then
                Core.SetStatus("Mencari Base otomatis...")
                Core.ClickGui(d)
                task.wait(2.5)
                local _, _, r = Core.GetChar()
                if r and ((r.Position - old).Magnitude > 15 or nearIncubator(r.Position)) then
                    State.Base = r.Position
                    UI.Sync()
                    return
                end
            end
        end
    end
    Core.SetStatus("Base otomatis gagal: berdiri di incubator, tekan Set Base")
    task.wait(2)
end


function Core.EnsureBase()
    if State.Base then return true end
    local now = os.clock()
    if now < State.NextBaseAt then return false end
    State.NextBaseAt = now + Config.BaseRetryEvery
    pcall(Core.AutoBase)
    if not State.Base then
        Core.SetStatus("Base belum terdeteksi: berdiri di incubator lalu tekan Set Base")
    end
    return State.Base ~= nil
end

-- ================= AUTO FARM =================

-- Ambil satu buah -> bawa ke incubator -> feed -> kembali ke Titik Chop
function Core.PickCycle(pr, pos, root)
    local token = State.Token
    Core.SetStatus("Ambil buah...")
    local before = toolSet()
    if not Core.Travel(pos + Vector3.new(0, 3, 0), "Ke buah") then return end
    local taken = false
    for _ = 1, 4 do
        if not State.Running or State.Token ~= token then return end
        Core.FirePrompt(pr)
        task.wait(0.25)
        if (not pr.Parent) or (not pr.Enabled) then taken = true; break end
    end
    if not taken then
        State.Skip[pr] = os.clock() + 15
        Core.SetStatus("Buah tidak bisa diambil, lanjut...")
        return
    end
    State.Picked = State.Picked + 1
    Core.Feed(before, nil)
end

function Core.Step()
    local char, hum, root = Core.GetChar()
    if not root then
        Core.SetStatus("Menunggu respawn...")
        task.wait(0.5)
        return
    end
    local now = os.clock()

    -- AutoHatch harus didahulukan supaya buah yang terus muncul tidak menahan proses egg.
    if Config.AutoHatch then
        if not State.Base then Core.EnsureBase() end
        if State.Base and now >= State.NextHatchAt then
            State.NextHatchAt = now + 1.2
            if Core.EggStep() then return end
        end
    end

    if Config.AutoFarm then
        local fr = Core.FindFruit(root)
        if fr then
            Core.PickFruit(fr)
            return
        end
        local pr, pos = Core.FindPrompt(Config.PickKeywords, root.Position, Config.PickRadius, Config.PickAvoid)
        if pr and pos then
            Core.PickCycle(pr, pos, root)
            return
        end
    end

    if Config.AutoEquipBest and now >= State.NextBestAt then
        State.NextBestAt = now + Config.EquipBestEvery
        local b = Core.FindGuiText(Config.EquipBestKeywords, false)
        if b then Core.ClickGui(b) end
    end

    if Config.AutoSwing then
        if not Core.GoToTree(root) then return end
        State.SwingNote = Core.EnsureSwing()
        Core.SetStatus(State.Target and "Menebang pohon..." or "Pohon tak terdeteksi, tekan Scan")
    else
        Core.SetStatus("Menunggu... (aktifkan Auto Swing / Auto Farm)")
    end
end

-- ================= SCAN (DUMP KE CONSOLE) =================

function Core.Scan()
    Core.TrackPrompts()
    local _, _, root = Core.GetChar()
    local rp = root and root.Position or Vector3.zero
    local out, rawprint = {}, print
    local function print(x)
        out[#out + 1] = tostring(x)
        rawprint(x)
    end
    print("========== [PaiStore Scan] PlaceId " .. tostring(game.PlaceId) .. " ==========")

    local rows = {}
    for p in pairs(State.Prompts) do
        local pos = p.Parent and Core.PromptPos(p)
        if pos then
            rows[#rows + 1] = { d = (pos - rp).Magnitude, t = string.format("action='%s' object='%s' name=%s parent=%s enabled=%s hold=%s",
                tostring(p.ActionText), tostring(p.ObjectText), p.Name, p.Parent and p.Parent.Name or "?",
                tostring(p.Enabled), tostring(p.HoldDuration)) }
        end
    end
    table.sort(rows, function(a, b) return a.d < b.d end)
    print("-- ProximityPrompt terdekat (maks 40) --")
    for i = 1, math.min(#rows, 40) do print(string.format("[%d studs] %s", math.floor(rows[i].d), rows[i].t)) end

    print("-- Tool di karakter/backpack --")
    local function listTools(c)
        if not c then return end
        for _, t in ipairs(c:GetChildren()) do
            if t:IsA("Tool") then print("tool: " .. t.Name .. " | tip=" .. tostring(t.ToolTip)) end
        end
    end
    listTools(LP.Character)
    listTools(LP:FindFirstChild("Backpack"))

    print("-- Tombol/teks UI yang terlihat (maks 60) --")
    local pg = LP:FindFirstChild("PlayerGui")
    local n = 0
    if pg then
        for _, d in ipairs(pg:GetDescendants()) do
            if n >= 60 then break end
            if d:IsA("TextButton") and d.Text ~= "" and guiVisible(d) and not (UI.Gui and d:IsDescendantOf(UI.Gui)) then
                n = n + 1
                print("button: '" .. d.Text .. "' (" .. d.Name .. ")")
            end
        end
    end

    print("-- Remote di ReplicatedStorage (maks 80) --")
    local c = 0
    for _, d in ipairs(RS:GetDescendants()) do
        if c >= 80 then break end
        if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
            c = c + 1
            print(d.ClassName .. ": " .. d:GetFullName())
        end
    end
    print("-- Model sekitar (<= 80 studs, maks 60) --")
    local m = 0
    for _, d in ipairs(workspace:GetDescendants()) do
        if m >= 60 then break end
        if d:IsA("Model") and not d:FindFirstChildOfClass("Humanoid") and (d:GetPivot().Position - rp).Magnitude <= 80 then
            m = m + 1
            print(d:GetFullName())
        end
    end
    print("-- Pohon terdeteksi otomatis (maks 15) --")
    for i, t in ipairs(Core.AutoTrees(rp)) do
        if i > 15 then break end
        print(t:GetFullName())
    end
    print("-- Label di dunia (maks 30) --")
    Core.TrackBoards()
    local k = 0
    for bb in pairs(State.Boards) do
        if k >= 30 then break end
        local texts = {}
        for _, d in ipairs(bb:GetDescendants()) do
            if d:IsA("TextLabel") and d.Text ~= "" then texts[#texts + 1] = d.Text end
        end
        if #texts > 0 then k = k + 1; print(bb:GetFullName() .. " = " .. table.concat(texts, " | ")) end
    end
    print("========== [PaiStore Scan] selesai ==========")
    if typeof(setclipboard) == "function" and pcall(setclipboard, table.concat(out, "\n")) then
        Core.SetStatus("Scan disalin. Tempel di chat.")
    else
        Core.SetStatus("Scan selesai: lihat console (F9 / Delta console)")
    end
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

function UI.Sync()
    if not UI.Main then return end
    UI.StartBtn.Text = State.Running and "STOP" or "START"
    UI.StartBtn.BackgroundColor3 = State.Running and C.Stop or C.On
    UI.SwingBtn.Text = "Auto Swing: " .. (Config.AutoSwing and "ON" or "OFF")
    UI.SwingBtn.BackgroundColor3 = Config.AutoSwing and C.On or C.Off
    UI.FarmBtn.Text = "Auto Farm: " .. (Config.AutoFarm and "ON" or "OFF")
    UI.FarmBtn.BackgroundColor3 = Config.AutoFarm and C.On or C.Off
    UI.HatchBtn.Text = "Auto Hatch: " .. (Config.AutoHatch and "ON" or "OFF")
    UI.HatchBtn.BackgroundColor3 = Config.AutoHatch and C.On or C.Off
    UI.BestBtn.Text = "Equip Best: " .. (Config.AutoEquipBest and "AUTO" or "OFF")
    UI.BestBtn.BackgroundColor3 = Config.AutoEquipBest and C.On or C.Off
    UI.SpotBtn.Text = State.ChopSpot and "Titik Chop: SET" or "Set Titik Chop"
    UI.SpotBtn.BackgroundColor3 = State.ChopSpot and C.On or C.Accent
    UI.BaseBtn.Text = State.Base and "Base: SET" or "Set Base"
    UI.BaseBtn.BackgroundColor3 = State.Base and C.On or C.Accent
    UI.TreeBtn.Text = State.TreeSig and "Pohon: MANUAL (tekan utk AUTO)" or "Pohon: AUTO (tekan utk tandai)"
    UI.TreeBtn.BackgroundColor3 = State.TreeSig and C.On or C.Accent
    UI.SpeedLabel.Text = tostring(Config.TravelSpeed)
end

function UI.Build()
    local gui = UI.New("ScreenGui", { Name = "PaiStore_Chop", ResetOnSpawn = false, DisplayOrder = 999, IgnoreGuiInset = true }, nil)
    local parent = nil
    if typeof(gethui) == "function" then pcall(function() parent = gethui() end) end
    if not parent then pcall(function() parent = game:GetService("CoreGui") end) end
    if not parent then parent = LP:WaitForChild("PlayerGui") end
    gui.Parent = parent
    UI.Gui = gui

    local W = 256
    local vh = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize.Y) or 600
    local H = math.floor(math.clamp(vh * 0.8, 240, 400))
    local main = UI.New("Frame", {
        Name = "Main", Size = UDim2.fromOffset(W, H), Position = UDim2.new(0, 12, 0.16, 0),
        BackgroundColor3 = C.Bg, BorderSizePixel = 0, ClipsDescendants = true,
    }, gui)
    UI.New("UICorner", { CornerRadius = UDim.new(0, 10) }, main)
    UI.New("UIStroke", { Color = C.Accent, Thickness = 1.5, Transparency = 0.2 }, main)
    UI.Main = main

    local header = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = C.Panel, BorderSizePixel = 0 }, main)
    UI.New("UICorner", { CornerRadius = UDim.new(0, 10) }, header)
    local title = UI.Label(header, "PaiStore.id", UDim2.new(0, 10, 0, 0), UDim2.new(0, 110, 1, 0), 16, Color3.new(1, 1, 1), true)
    UI.New("UIGradient", {
        Color = ColorSequence.new(Color3.fromRGB(255, 120, 200), Color3.fromRGB(139, 92, 246)),
    }, title)
    UI.Label(header, "Chop & Grow an Egg - v5", UDim2.new(0, 100, 0, 0), UDim2.new(1, -140, 1, 0), 10, C.Dim, false)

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
    local half = UDim2.new(0.5, -3, 0, 28)

    UI.StatusLabel = UI.Label(body, "Siap. Tekan START.", UDim2.new(0, 0, 0, row(34)), UDim2.new(1, 0, 0, 34), 12, C.Text, false)

    UI.StartBtn = UI.Btn(body, "START", UDim2.new(0, 0, 0, row(34)), UDim2.new(1, 0, 0, 34), C.On, function()
        if State.Running then Core.Stop("Berhenti") else Core.Start() end
    end)

    local r1 = row(28)
    UI.SwingBtn = UI.Btn(body, "Auto Swing", UDim2.new(0, 0, 0, r1), half, C.On, function()
        Config.AutoSwing = not Config.AutoSwing; UI.Sync()
    end)
    UI.FarmBtn = UI.Btn(body, "Auto Farm", UDim2.new(0.5, 3, 0, r1), half, C.On, function()
        Config.AutoFarm = not Config.AutoFarm; UI.Sync()
    end)

    local r2 = row(28)
    UI.HatchBtn = UI.Btn(body, "Auto Hatch", UDim2.new(0, 0, 0, r2), half, C.Off, function()
        Config.AutoHatch = not Config.AutoHatch; UI.Sync()
    end)
    UI.BestBtn = UI.Btn(body, "Equip Best", UDim2.new(0.5, 3, 0, r2), half, C.Off, function()
        Config.AutoEquipBest = not Config.AutoEquipBest
        State.NextBestAt = 0
        if Config.AutoEquipBest then
            task.spawn(function()
                local b = Core.FindGuiText(Config.EquipBestKeywords, false)
                if b then Core.ClickGui(b) else Core.SetStatus("Tombol Equip Best tidak ketemu (buka menu pen)") end
            end)
        end
        UI.Sync()
    end)

    local r3 = row(28)
    UI.SpotBtn = UI.Btn(body, "Set Titik Chop", UDim2.new(0, 0, 0, r3), half, C.Accent, function()
        local _, _, root = Core.GetChar()
        if root then State.ChopSpot = root.Position; State.SpotManual = true; State.ZonePos = nil; State.TreeListAt = 0; Core.SetStatus("Titik Chop disimpan."); UI.Sync() end
    end)
    UI.BaseBtn = UI.Btn(body, "Set Base", UDim2.new(0.5, 3, 0, r3), half, C.Accent, function()
        local _, _, root = Core.GetChar()
        if root then State.Base = root.Position; State.NextBaseAt = os.clock() + Config.BaseRetryEvery; Core.SetStatus("Base disimpan. Pastikan posisi ini dekat incubator."); UI.Sync() end
    end)

    UI.TreeBtn = UI.Btn(body, "Tandai Pohon", UDim2.new(0, 0, 0, row(28)), UDim2.new(1, 0, 0, 28), C.Accent, function()
        if State.TreeSig then
            State.TreeScope, State.TreeSig, State.Target, State.TreeListAt = nil, nil, nil, 0
            Core.SetStatus("Pohon dicari otomatis.")
            UI.Sync()
        else
            Core.StartPick()
        end
    end)

    local rEgg = row(28)
    local eggBtn
    eggBtn = UI.Btn(body, "Egg: tiap 3 buah", UDim2.new(0, 0, 0, rEgg), half, C.Panel, function()
        local nextOf = { [1] = 3, [3] = 5, [5] = 10, [10] = 1 }
        Config.EggEvery = nextOf[Config.EggEvery] or 3
        eggBtn.Text = "Egg: tiap " .. Config.EggEvery .. " buah"
    end)
    UI.Btn(body, "Set Kandang", UDim2.new(0.5, 3, 0, rEgg), half, C.Accent, function()
        local _, _, root = Core.GetChar()
        if root then State.Pen = root.Position; Core.SetStatus("Titik kandang disimpan.") end
    end)

    local r4 = row(28)
    UI.Btn(body, "-", UDim2.new(0, 0, 0, r4), UDim2.new(0, 34, 0, 28), C.Panel, function()
        Config.TravelSpeed = math.max(Config.TravelMin, Config.TravelSpeed - 20); UI.Sync()
    end)
    UI.SpeedLabel = UI.Label(body, "150", UDim2.new(0, 38, 0, r4), UDim2.new(0, 44, 0, 28), 13, C.Text, true)
    UI.SpeedLabel.TextXAlignment = Enum.TextXAlignment.Center
    UI.Btn(body, "+", UDim2.new(0, 86, 0, r4), UDim2.new(0, 34, 0, 28), C.Panel, function()
        Config.TravelSpeed = math.min(Config.TravelMax, Config.TravelSpeed + 20); UI.Sync()
    end)
    UI.Label(body, "kecepatan terbang", UDim2.new(0, 126, 0, r4), UDim2.new(1, -126, 0, 28), 10, C.Dim, false)

    local r5 = row(28)
    UI.Btn(body, "Scan (salin hasil)", UDim2.new(0, 0, 0, r5), UDim2.new(1, 0, 0, 28), C.Panel, function()
        task.spawn(Core.Scan)
    end)

    UI.FooterLabel = UI.Label(body, "Buah 0 | Feed 0 | Hatch 0", UDim2.new(0, 0, 0, row(16)), UDim2.new(1, 0, 0, 16), 10, C.Dim, false)
    UI.FooterLabel.TextXAlignment = Enum.TextXAlignment.Center
    UI.DebugLabel = UI.Label(body, "debug: -", UDim2.new(0, 0, 0, row(64)), UDim2.new(1, 0, 0, 64), 10, C.Dim, false)
    UI.DebugLabel.TextYAlignment = Enum.TextYAlignment.Top
    body.CanvasSize = UDim2.new(0, 0, 0, y + 4)

    local minimized = false
    UI.Btn(header, "-", UDim2.new(1, -30, 0, 5), UDim2.new(0, 24, 0, 24), C.Off, function()
        minimized = not minimized
        main.Size = minimized and UDim2.fromOffset(W, 34) or UDim2.fromOffset(W, H)
    end)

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

env.PaiStoreChopStop = function()
    pcall(function() Core.Stop("Dihentikan") end)
    for k, c in pairs(Conn) do
        pcall(function() c:Disconnect() end)
        Conn[k] = nil
    end
    if UI.Gui then pcall(function() UI.Gui:Destroy() end) end
end

UI.Build()
print(string.format("[PaiStore] Chop a Tree and Grow an Egg loaded (PlaceId %d)", game.PlaceId))
