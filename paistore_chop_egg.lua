--[[
    PaiStore.id - CHOP A TREE AND GROW AN EGG | Auto Swing + Auto Fruit + Auto Feed Egg + Auto Hatch
    Single File | Pure ASCII | Delta / Android friendly | UI: PaiStore.id

    CARA PAKAI:
    1) Berdiri di dekat pohon di zona yang kuat kamu chop -> tekan "Set Titik Chop".
    2) Berdiri di dekat incubator (tempat kasih makan egg) di plot kamu -> tekan "Set Base".
    3) Aktifkan toggle yang diinginkan, lalu START.
    Tombol "Scan" mencetak ke console semua prompt (E), tombol UI, dan remote yang ada. Kalau ada fitur yang tidak
    jalan karena nama prompt beda, kirim hasil Scan ke Claude supaya keyword-nya disesuaikan.

    ALUR AUTO FARM: swing axe di Titik Chop -> buah jatuh -> terbang ke buah, tekan E -> terbang ke incubator (Base),
    tekan E (Feed) -> balik ke Titik Chop.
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
    AutoHatch = false,             -- tekan E pada egg yang siap di-hatch (berdiri dekat animal pen)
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
    PickKeywords = { "pick", "grab" },
    PickAvoid = { "egg", "feed", "hatch", "trade", "buy", "sell", "shop", "pet", "mount" },
    FeedKeywords = { "feed" },
    HatchKeywords = { "hatch" },
    AutoSwingKeywords = { "auto swing", "click to start" },
    EquipBestKeywords = { "equip best" },
}

local State = {
    Running = false,
    Token = 0,
    ChopSpot = nil,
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
    NoclipParts = {},
    NoclipAt = 0,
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

function Core.Travel(goal, label)
    local token = State.Token
    State.Travelling = true
    local arrived = false
    for _ = 1, 80 do
        if not State.Running or State.Token ~= token then break end
        local _, _, root = Core.GetChar()
        if not root then break end
        local diff = goal - root.Position
        local dist = diff.Magnitude
        if dist <= 6 then arrived = true; break end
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
            if t:IsA("Tool") then return t end   -- cadangan: tool pertama di hotbar (slot 1)
        end
    end
    return nil
end

-- Axe di-equip + ayunan. Bila game punya tombol "Auto Swing", cukup nyalakan tombol itu.
function Core.EnsureSwing()
    local char, hum = Core.GetChar()
    if not char then return end
    local axe = Core.FindAxe(char)
    if not axe then
        Core.SetStatus("Axe tidak ditemukan di hotbar")
        return
    end
    if axe.Parent ~= char then
        pcall(function() hum:EquipTool(axe) end)
        task.wait(0.15)
    end

    local now = os.clock()
    if now >= State.NextGuiScanAt then
        State.NextGuiScanAt = now + 1.5
        State.AutoBtnObj = Core.FindGuiText({ "auto swing", "click to start" }, false)
    end
    local obj = State.AutoBtnObj
    if obj and obj.Parent then
        -- tombol game ada: tekan hanya saat teksnya masih "Click to start" (belum menyala)
        if string.find(string.lower(obj.Text), "click to start", 1, true) and now >= State.NextAutoClick then
            State.NextAutoClick = now + 3
            Core.ClickGui(obj)
        end
        return
    end
    if (now - State.LastSwingAt) >= Config.SwingGap then
        State.LastSwingAt = now
        pcall(function() axe:Activate() end)
    end
end

function Core.HeldNonAxe()
    local char = LP.Character
    if not char then return nil end
    for _, t in ipairs(char:GetChildren()) do
        if t:IsA("Tool") and not string.find(string.lower(t.Name), "axe", 1, true) then return t end
    end
    return nil
end

-- ================= AUTO FARM =================

-- Ambil satu buah -> bawa ke incubator -> feed -> kembali ke Titik Chop
function Core.PickCycle(pr, pos, root)
    local token = State.Token
    Core.SetStatus("Ambil buah...")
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

    if State.Base then
        local feed, fpos = Core.FindPrompt(Config.FeedKeywords, State.Base, Config.FeedRadius, nil)
        if feed and fpos then
            if Core.Travel(fpos + Vector3.new(0, 3, 0), "Bawa ke incubator") then
                for i = 1, Config.FeedTries do
                    if not State.Running or State.Token ~= token then return end
                    Core.FirePrompt(feed)
                    task.wait(0.4)
                end
                State.Fed = State.Fed + 1
            end
        else
            Core.SetStatus("Prompt Feed tidak ketemu dekat Base (cek Scan)")
            task.wait(1)
        end
    end

    if State.ChopSpot and State.Running and State.Token == token then
        Core.Travel(State.ChopSpot, "Kembali ke pohon")
    end
end

function Core.Step()
    local char, hum, root = Core.GetChar()
    if not root then
        Core.SetStatus("Menunggu respawn...")
        task.wait(0.5)
        return
    end
    local now = os.clock()

    if Config.AutoFarm then
        local pr, pos = Core.FindPrompt(Config.PickKeywords, root.Position, Config.PickRadius, Config.PickAvoid)
        if pr and pos then
            Core.PickCycle(pr, pos, root)
            return
        end
    end

    if Config.AutoHatch and now >= State.NextHatchAt then
        local hp = Core.FindPrompt(Config.HatchKeywords, root.Position, Config.HatchRadius, nil)
        if hp then
            State.NextHatchAt = now + 1.2
            Core.FirePrompt(hp)
            State.Hatched = State.Hatched + 1
        end
    end

    if Config.AutoEquipBest and now >= State.NextBestAt then
        State.NextBestAt = now + Config.EquipBestEvery
        local b = Core.FindGuiText(Config.EquipBestKeywords, false)
        if b then Core.ClickGui(b) end
    end

    if Config.AutoSwing then
        Core.EnsureSwing()
        Core.SetStatus(State.ChopSpot and "Swing di Titik Chop..." or "Swing (Titik Chop belum di-set)")
    else
        Core.SetStatus("Menunggu... (aktifkan Auto Swing / Auto Farm)")
    end
end

function Core.MainLoop(token)
    while State.Running and State.Token == token do
        local ok, err = pcall(Core.Step)
        if not ok then
            warn("[PaiStore] " .. tostring(err))
            task.wait(0.5)
        end
        if UI.FooterLabel then
            UI.FooterLabel.Text = string.format("Buah %d | Feed %d | Hatch %d", State.Picked, State.Fed, State.Hatched)
        end
        task.wait(0.05)
    end
end

function Core.Start()
    if State.Running then return end
    local _, _, root = Core.GetChar()
    if not root then Core.SetStatus("Karakter belum siap") return end
    if not State.ChopSpot then State.ChopSpot = root.Position end
    if Config.AutoFarm and not State.Base then
        Core.SetStatus("Set Base dulu (berdiri di incubator) agar buah bisa di-feed. Tanpa Base: hanya ambil buah.")
    end
    State.Running = true
    State.Token = State.Token + 1
    Core.TrackPrompts()
    Core.EnableNoclip()
    if not Conn.Idled then
        Conn.Idled = LP.Idled:Connect(function()
            pcall(function()
                VU:CaptureController()
                VU:ClickButton2(Vector2.new())
            end)
        end)
    end
    UI.Sync()
    task.spawn(Core.MainLoop, State.Token)
end

function Core.Stop(msg)
    State.Running = false
    State.Token = State.Token + 1
    State.Travelling = false
    Core.SetStatus(msg or "Berhenti")
    UI.Sync()
end

-- ================= SCAN (DUMP KE CONSOLE) =================

function Core.Scan()
    Core.TrackPrompts()
    local _, _, root = Core.GetChar()
    local rp = root and root.Position or Vector3.zero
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
    print("========== [PaiStore Scan] selesai ==========")
    Core.SetStatus("Scan selesai: lihat console (F9 / Delta console)")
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
    UI.Label(header, "Chop a Tree & Grow an Egg", UDim2.new(0, 100, 0, 0), UDim2.new(1, -140, 1, 0), 10, C.Dim, false)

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

    UI.StatusLabel = UI.Label(body, "Siap. Set Titik Chop + Base, lalu START.", UDim2.new(0, 0, 0, row(34)), UDim2.new(1, 0, 0, 34), 12, C.Text, false)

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
        if root then State.ChopSpot = root.Position; Core.SetStatus("Titik Chop disimpan."); UI.Sync() end
    end)
    UI.BaseBtn = UI.Btn(body, "Set Base", UDim2.new(0.5, 3, 0, r3), half, C.Accent, function()
        local _, _, root = Core.GetChar()
        if root then State.Base = root.Position; Core.SetStatus("Base (incubator) disimpan."); UI.Sync() end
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
    UI.Btn(body, "Scan (dump ke console)", UDim2.new(0, 0, 0, r5), UDim2.new(1, 0, 0, 28), C.Panel, function()
        task.spawn(Core.Scan)
    end)

    UI.FooterLabel = UI.Label(body, "Buah 0 | Feed 0 | Hatch 0", UDim2.new(0, 0, 0, row(16)), UDim2.new(1, 0, 0, 16), 10, C.Dim, false)
    UI.FooterLabel.TextXAlignment = Enum.TextXAlignment.Center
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
