-- VoidHub Lite: Chop a Tree and Grow an Egg
local GAME_ID    = 10774649708
local SCRIPT_URL = "https://raw.githubusercontent.com/femmehomme90-web/RayVoid_Scripts/main/Chop-a-Tree-and-Grow-an-Egg"

if game.GameId ~= GAME_ID then
    warn("[VoidLite] Script ini khusus Chop a Tree and Grow an Egg")
    return
end

local Players = game:GetService("Players")
local UIS     = game:GetService("UserInputService")
local Http    = game:GetService("HttpService")

local C = {
    bg = Color3.fromRGB(24, 24, 28), row = Color3.fromRGB(38, 38, 44),
    on = Color3.fromRGB(60, 160, 90), text = Color3.fromRGB(235, 235, 235),
    dim = Color3.fromRGB(150, 150, 160),
}

local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end

local function text(class, parent, str, props)
    local p = { Text = tostring(str or ""), Font = Enum.Font.Gotham, TextSize = 13,
        TextColor3 = C.text, BackgroundColor3 = C.row, BorderSizePixel = 0,
        Size = UDim2.new(1, -6, 0, 30), TextWrapped = true }
    if class == "TextButton" then p.AutoButtonColor = true end
    for k, v in pairs(props or {}) do p[k] = v end
    return new(class, p, parent)
end

local function list(parent, pad)
    return new("UIListLayout", { Padding = UDim.new(0, pad or 4), SortOrder = Enum.SortOrder.LayoutOrder }, parent)
end

local function fire(cb, ...)
    if type(cb) ~= "function" then return end
    local args, n = { ... }, select("#", ...)
    task.spawn(function()
        local ok, err = pcall(cb, (table.unpack or unpack)(args, 1, n))
        if not ok then warn("[VoidLite] callback error: " .. tostring(err)) end
    end)
end

local function screen(name, order)
    local sg = new("ScreenGui", { Name = name, ResetOnSpawn = false, DisplayOrder = order }, nil)
    local ok = pcall(function() sg.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
    if not ok then sg.Parent = Players.LocalPlayer:WaitForChild("PlayerGui") end
    return sg
end

local function draggable(handle, target)
    local start, origin, active
    handle.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
            active, start, origin = i, i.Position, target.Position
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if active and (i == active or i.UserInputType == Enum.UserInputType.MouseMovement) then
            local d = i.Position - start
            target.Position = UDim2.new(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y)
        end
    end)
    UIS.InputEnded:Connect(function(i)
        if i == active then active = nil end
    end)
end

-- fungsi yang tidak dikenal diabaikan, supaya script tidak crash
local warned = {}
local function tolerant(t)
    return setmetatable(t, { __index = function(_, key)
        if type(key) ~= "string" or not key:match("^%u%l+%u") then return nil end
        return function()
            if not warned[key] then warned[key] = true; warn("[VoidLite] belum didukung: " .. key) end
            return tolerant({ Set = function() end, Refresh = function() end })
        end
    end })
end

---------------------------------------------------------------- library
local Lib = tolerant({ Flags = {} })
local gui, main, reopen, notes
local saveFile = "VoidLite_ChopTree.json"

local function save()
    if not writefile then return end
    local data = {}
    for flag, o in pairs(Lib.Flags) do
        local v
        if o.Type == "Toggle" or o.Type == "Slider" or o.Type == "Input" then v = o.CurrentValue
        elseif o.Type == "Dropdown" then v = o.CurrentOption
        elseif o.Type == "Keybind" then v = o.CurrentKeybind
        elseif o.GetSelected then v = o:GetSelected()
        elseif o.Type == "MultiToggle" then v = o:GetValue() end
        data[flag] = v
    end
    pcall(function() writefile(saveFile, Http:JSONEncode(data)) end)
end

function Lib:LoadConfiguration()
    if not (readfile and isfile and isfile(saveFile)) then return end
    local ok, data = pcall(function() return Http:JSONDecode(readfile(saveFile)) end)
    if not ok then return end
    for flag, v in pairs(data) do
        local o = Lib.Flags[flag]
        if o then
            if o.SetSelected then o:SetSelected(v)
            elseif o.Type == "MultiToggle" then o:SetValue(v); fire(o.Callback, v)
            elseif o.Set then o:Set(v) end
        end
    end
end

function Lib:Notify(cfg)
    cfg = cfg or {}
    if not notes or not notes.Parent then
        local sg = screen("Rayfield_Notes", 1001)
        notes = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0, 220, 1, -20),
            Position = UDim2.new(1, -230, 0, 10) }, sg)
        list(notes)
    end
    local n = text("TextLabel", notes, (cfg.Title or "Info") .. "\n" .. (cfg.Content or cfg.Message or ""),
        { Size = UDim2.new(1, 0, 0, 48), TextSize = 12 })
    task.delay(cfg.Duration or 3, function() n:Destroy() end)
end

function Lib:CreateWindow(s)
    s = s or {}
    if gui then gui:Destroy() end
    gui = screen("Rayfield_Lite", 999)
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
    local w, h = math.min(400, vp.X - 20), math.min(260, vp.Y - 20)

    main = new("Frame", { BackgroundColor3 = C.bg, BorderSizePixel = 0, Active = true,
        Size = UDim2.new(0, w, 0, h), Position = UDim2.new(0.5, -w / 2, 0.5, -h / 2) }, gui)
    local bar = text("TextLabel", main, "  " .. tostring(s.Name or "VoidHub") .. "  |  by AKkiwi",
        { Size = UDim2.new(1, -32, 0, 30), TextXAlignment = Enum.TextXAlignment.Left, BackgroundColor3 = C.bg })
    bar.Active = true
    draggable(bar, main)
    local mini = text("TextButton", main, "-", { Size = UDim2.new(0, 30, 0, 28), Position = UDim2.new(1, -31, 0, 1) })
    reopen = text("TextButton", gui, "VH", { Size = UDim2.new(0, 44, 0, 44), Position = UDim2.new(0, 10, 0.4, 0), Visible = false })
    draggable(reopen, reopen)
    mini.Activated:Connect(function() main.Visible = false; reopen.Visible = true end)
    reopen.Activated:Connect(function() main.Visible = true; reopen.Visible = false end)

    local tabs = new("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2,
        Position = UDim2.new(0, 4, 0, 34), Size = UDim2.new(0, 100, 1, -38),
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, main)
    list(tabs)

    local pages = {}
    local Window = tolerant({})

    function Window:CreateTab(name)
        local page = new("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4,
            Position = UDim2.new(0, 108, 0, 34), Size = UDim2.new(1, -112, 1, -38), Visible = #pages == 0,
            CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, main)
        list(page)
        local tb = text("TextButton", tabs, name, { BackgroundColor3 = #pages == 0 and C.on or C.row })
        local entry = { page = page, button = tb }
        table.insert(pages, entry)
        tb.Activated:Connect(function()
            for _, p in ipairs(pages) do
                p.page.Visible = p == entry
                p.button.BackgroundColor3 = p == entry and C.on or C.row
            end
        end)

        local Tab = tolerant({})
        local order = 0
        local function place(o) order = order + 1; o.LayoutOrder = order; return o end
        local function box()
            local f = place(new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -6, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y }, page))
            list(f)
            return f
        end
        local function register(cfg, o)
            if cfg.Flag then Lib.Flags[cfg.Flag] = o end
            return o
        end
        local function label(str) return place(text("TextLabel", page, str, { BackgroundTransparency = 1, TextColor3 = C.dim })) end
        local function button(str) return place(text("TextButton", page, str)) end

        function Tab:CreateSection(n)
            local l = label(n)
            return { Set = function(_, v) l.Text = v end }
        end
        function Tab:CreateDivider()
            local d = place(new("Frame", { BackgroundColor3 = C.row, BorderSizePixel = 0, Size = UDim2.new(1, -6, 0, 1) }, page))
            return { Set = function(_, v) d.Visible = v end }
        end
        function Tab:CreateLabel(str)
            local l = label(str)
            return { Set = function(_, v) l.Text = tostring(v) end }
        end
        function Tab:CreateParagraph(p)
            local l = label("")
            l.AutomaticSize = Enum.AutomaticSize.Y
            local title, content = p.Title or "", p.Content or ""
            local function draw() l.Text = title .. "\n" .. content end
            draw()
            return { Set = function(_, v) title = v.Title or title; content = v.Content or content; draw() end }
        end
        function Tab:CreateRichParagraph(p)
            local o = Tab:CreateParagraph(p)
            for _, child in ipairs(page:GetChildren()) do
                if child:IsA("TextLabel") and child.LayoutOrder == order then child.RichText = true end
            end
            return o
        end
        function Tab:CreateButton(cfg)
            local b = button(cfg.Name)
            b.Activated:Connect(function() fire(cfg.Callback) end)
            return { Set = function(_, v) b.Text = v end }
        end
        function Tab:CreateToggle(cfg)
            local b = button("")
            local o = { Type = "Toggle", CurrentValue = cfg.CurrentValue == true }
            local function draw()
                b.Text = cfg.Name .. (o.CurrentValue and "  [ON]" or "  [OFF]")
                b.BackgroundColor3 = o.CurrentValue and C.on or C.row
            end
            function o:Set(v) o.CurrentValue = v == true; draw(); fire(cfg.Callback, o.CurrentValue); save() end
            b.Activated:Connect(function() o:Set(not o.CurrentValue) end)
            draw()
            return register(cfg, o)
        end
        function Tab:CreateSlider(cfg)
            local lo, hi = cfg.Range[1], cfg.Range[2]
            local step = cfg.Increment or 1
            local o = { Type = "Slider", CurrentValue = cfg.CurrentValue or lo }
            local f = box()
            local l = text("TextLabel", f, "", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1 })
            local track = text("TextButton", f, "", { Size = UDim2.new(1, 0, 0, 16), AutoButtonColor = false })
            local fill = new("Frame", { BackgroundColor3 = C.on, BorderSizePixel = 0 }, track)
            local function draw()
                l.Text = cfg.Name .. ": " .. tostring(o.CurrentValue) .. " " .. (cfg.Suffix or "")
                fill.Size = UDim2.new(hi > lo and math.clamp((o.CurrentValue - lo) / (hi - lo), 0, 1) or 0, 0, 1, 0)
            end
            function o:Set(v)
                o.CurrentValue = math.clamp(tonumber(v) or lo, lo, hi); draw(); fire(cfg.Callback, o.CurrentValue); save()
            end
            local drag
            local function move(x)
                local a = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
                local v = math.clamp(math.floor((a * (hi - lo)) / step + 0.5) * step + lo, lo, hi)
                v = math.floor(v * 10000 + 0.5) / 10000
                if v ~= o.CurrentValue then o:Set(v) end
            end
            track.InputBegan:Connect(function(i)
                if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
                    drag = i; page.ScrollingEnabled = false; move(i.Position.X)
                end
            end)
            UIS.InputChanged:Connect(function(i)
                if drag and (i == drag or i.UserInputType == Enum.UserInputType.MouseMovement) then move(i.Position.X) end
            end)
            UIS.InputEnded:Connect(function(i)
                if i == drag then drag = nil; page.ScrollingEnabled = true end
            end)
            draw()
            return register(cfg, o)
        end
        function Tab:CreateDropdown(cfg)
            local function asList(v)
                if type(v) == "table" then return { (table.unpack or unpack)(v) } end
                return v ~= nil and { v } or {}
            end
            local o = { Type = "Dropdown", CurrentOption = asList(cfg.CurrentOption), Options = cfg.Options or {} }
            local f = box()
            local head = text("TextButton", f, "", { Size = UDim2.new(1, 0, 0, 30) })
            local items = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y, Visible = false }, f)
            list(items, 2)
            local function has(v) for i, x in ipairs(o.CurrentOption) do if x == v then return i end end end
            local draw
            draw = function()
                head.Text = cfg.Name .. ": " .. (#o.CurrentOption > 0 and table.concat(o.CurrentOption, ", ") or "-")
                for _, c in ipairs(items:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
                if not items.Visible then return end
                for i, opt in ipairs(o.Options) do
                    local b = text("TextButton", items, opt, { Size = UDim2.new(1, -8, 0, 26), LayoutOrder = i,
                        BackgroundColor3 = has(opt) and C.on or C.row })
                    b.Activated:Connect(function()
                        if cfg.MultipleOptions then
                            local at = has(opt)
                            if at then table.remove(o.CurrentOption, at) else table.insert(o.CurrentOption, opt) end
                        else
                            o.CurrentOption = { opt }; items.Visible = false
                        end
                        draw(); fire(cfg.Callback, o.CurrentOption); save()
                    end)
                end
            end
            function o:Set(v) o.CurrentOption = asList(v); draw(); fire(cfg.Callback, o.CurrentOption); save() end
            function o:Refresh(opts) o.Options = opts or {}; draw() end
            head.Activated:Connect(function() items.Visible = not items.Visible; draw() end)
            draw()
            return register(cfg, o)
        end
        function Tab:CreateInput(cfg)
            local o = { Type = "Input", CurrentValue = cfg.CurrentValue or "" }
            label(cfg.Name)
            local t = place(text("TextBox", page, o.CurrentValue,
                { PlaceholderText = cfg.PlaceholderText or "", ClearTextOnFocus = false }))
            function o:Set(v) t.Text = tostring(v); o.CurrentValue = t.Text; fire(cfg.Callback, t.Text); save() end
            t.FocusLost:Connect(function()
                o:Set(t.Text)
                if cfg.RemoveTextAfterFocusLost then t.Text = "" end
            end)
            return register(cfg, o)
        end
        function Tab:CreateKeybind(cfg)
            local o = { Type = "Keybind", CurrentKeybind = cfg.CurrentKeybind or "Q" }
            local b = button(cfg.Name .. " [" .. o.CurrentKeybind .. "]")
            function o:Set(v) o.CurrentKeybind = tostring(v); b.Text = cfg.Name .. " [" .. o.CurrentKeybind .. "]"; save() end
            -- di HP: tap tombol ini sama dengan menekan keybind
            b.Activated:Connect(function() if not cfg.HoldToInteract then fire(cfg.Callback, o.CurrentKeybind) end end)
            UIS.InputBegan:Connect(function(i, busy)
                if not busy and i.KeyCode.Name == o.CurrentKeybind then fire(cfg.Callback, cfg.HoldToInteract or o.CurrentKeybind) end
            end)
            UIS.InputEnded:Connect(function(i)
                if cfg.HoldToInteract and i.KeyCode.Name == o.CurrentKeybind then fire(cfg.Callback, false) end
            end)
            return register(cfg, o)
        end
        function Tab:CreateColorPicker(cfg)
            local colors = { Color3.new(1, 0, 0), Color3.new(0, 1, 0), Color3.new(0, 0.5, 1), Color3.new(1, 1, 0), Color3.new(1, 1, 1) }
            local o = { Type = "ColorPicker", Color = cfg.Color or colors[1] }
            local b, at = button(cfg.Name), 0
            b.BackgroundColor3 = o.Color
            function o:Set(v) o.Color = v; b.BackgroundColor3 = v; fire(cfg.Callback, v) end
            b.Activated:Connect(function() at = at % #colors + 1; o:Set(colors[at]) end)
            return o
        end
        function Tab:CreateProgressBar(cfg)
            local max, cur = cfg.Max or 100, cfg.Value or 0
            local l = label("")
            local function draw() l.Text = (cfg.Label or "Progress") .. ": " .. tostring(cur) .. (cfg.Suffix or "") end
            draw()
            return register(cfg, { Type = "ProgressBar",
                SetValue = function(_, v) cur = math.clamp(v, 0, max); draw() end,
                GetValue = function() return cur end })
        end

        -- daftar pilihan ON/OFF, dipakai MultiToggle dan CardGrid (tanpa gambar)
        local function checklist(f, names, selected, onPick, onMade)
            for i, n in ipairs(names) do
                local b = text("TextButton", f, n, { Size = UDim2.new(1, 0, 0, 28), LayoutOrder = i + 1,
                    BackgroundColor3 = selected[n] and C.on or C.row })
                b.Activated:Connect(function()
                    selected[n] = (not selected[n]) or nil
                    b.BackgroundColor3 = selected[n] and C.on or C.row
                    onPick()
                end)
                if onMade then fire(onMade, n, b) end
            end
        end
        local function clear(f)
            for _, c in ipairs(f:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
        end
        local function copyInto(dst, data)
            for k in pairs(dst) do dst[k] = nil end
            for k, v in pairs(data or {}) do dst[k] = v or nil end
        end

        function Tab:CreateMultiToggle(cfg)
            label(cfg.Label or "Pilihan")
            local f, sel = box(), {}
            local function draw() clear(f); checklist(f, cfg.Options or {}, sel, function() fire(cfg.Callback, sel); save() end) end
            draw()
            return register(cfg, { Type = "MultiToggle", Callback = cfg.Callback,
                GetValue = function() return sel end,
                SetValue = function(_, d) if type(d) == "table" then copyInto(sel, d); draw() end end })
        end
        function Tab:CreateCardGrid(cfg)
            local f, sel, names = box(), {}, {}
            for _, it in ipairs(cfg.Items or {}) do table.insert(names, it.Name) end
            local made = cfg.OnCardCreated
            local function draw() clear(f); checklist(f, names, sel, function() fire(cfg.Callback, sel); save() end, made) end
            draw()
            return register(cfg, { Type = "CardGrid",
                GetSelected = function() return sel end,
                SetSelected = function(_, d) if type(d) == "table" then copyInto(sel, d); draw(); fire(cfg.Callback, sel) end end })
        end
        function Tab:CreateFilteredCardGrid(cfg)
            local groups, at, sel = cfg.Groups or {}, 1, {}
            local head = button("")
            local f = box()
            local function draw()
                clear(f)
                local g = groups[at]
                if not g then return end
                head.Text = "Grup: " .. tostring(g.Label) .. "  >"
                local names = {}
                for _, it in ipairs(g.Items or {}) do table.insert(names, it.Name) end
                checklist(f, names, sel, function() fire(cfg.Callback, sel); save() end, cfg.OnCardCreated)
            end
            head.Activated:Connect(function() at = at % math.max(#groups, 1) + 1; draw() end)
            draw()
            local function changed() draw(); fire(cfg.Callback, sel); save() end
            return register(cfg, { Type = "FilteredCardGrid",
                GetSelected = function() return sel end,
                SetSelected = function(_, d) if type(d) == "table" then copyInto(sel, d); changed() end end,
                SelectAll = function(_, name)
                    for i, g in ipairs(groups) do
                        if (name and g.Label == name) or (not name and i == at) then
                            for _, it in ipairs(g.Items or {}) do sel[it.Name] = true end
                        end
                    end
                    changed()
                end,
                DeselectAll = function() copyInto(sel, {}); changed() end })
        end
        return Tab
    end
    return Window
end

function Lib:CreateFloatingButton(cfg)
    cfg = cfg or {}
    local sg = screen("Rayfield_Float", 1000)
    local b = text("TextButton", sg, cfg.Text or "*", { Size = cfg.Size or UDim2.new(0, 48, 0, 48),
        Position = cfg.Position or UDim2.new(0, 20, 0.6, 0) })
    b.Activated:Connect(function() fire(cfg.Callback) end)
    draggable(b, b)
    return { SetIcon = function() end, SetText = function(_, v) b.Text = v end,
        SetVisible = function(_, v) b.Visible = v end, Destroy = function() sg:Destroy() end }
end

function Lib:CreateOverlay(cfg)
    cfg = cfg or {}
    local sg = screen("Rayfield_Overlay", 998)
    local f = new("Frame", { BackgroundColor3 = C.bg, BorderSizePixel = 0, Active = true,
        Size = UDim2.new(0, cfg.Width or 160, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        Position = cfg.Position or UDim2.new(0, 20, 0, 120) }, sg)
    list(f, 2)
    draggable(f, f)
    local els = {}
    for i, it in ipairs(cfg.Items or {}) do
        if it.Type == "text" then
            local l = text("TextLabel", f, it.Text, { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 20),
                BackgroundTransparency = 1, TextColor3 = it.Color or C.text })
            if it.Id then els[it.Id] = l end
        elseif it.Type == "imagebutton" then
            local b = text("TextButton", f, it.Label or it.Id or "Tombol", { LayoutOrder = i })
            b.Activated:Connect(function() fire(it.Callback) end)
        end
    end
    return { SetText = function(_, id, v) if els[id] then els[id].Text = tostring(v) end end,
        SetColor = function(_, id, c) if els[id] then els[id].TextColor3 = c end end,
        SetImage = function() end, SetVisible = function(_, v) f.Visible = v end,
        Destroy = function() sg:Destroy() end }
end

function Lib:MainCredit() end
function Lib:ShowCredit(onClose) fire(onClose) end
function Lib:SetScriptName() end
function Lib:SetPremium() end
function Lib:SetTitle() end
function Lib:SetToggleKeybind() end
function Lib:SetVisibility(v) if main then main.Visible = v; reopen.Visible = not v end end
function Lib:IsVisible() return main ~= nil and main.Visible end
function Lib:Destroy() if gui then gui:Destroy(); gui, main = nil, nil end end
function Lib:DestroyAll() Lib:Destroy() end

---------------------------------------------------------------- tukar UI lama
local env = (getgenv and getgenv()) or _G
local realLoadstring = loadstring
local swapped = false

env.loadstring = function(src, ...)
    if type(src) == "string" and src:find("RayfieldLibrary", 1, true) and src:find("RAYVOID_BASE", 1, true) then
        swapped = true
        print("[VoidLite] UI ringan dipakai")
        return function() return Lib end
    end
    return realLoadstring(src, ...)
end

local ok, src = pcall(function() return game:HttpGet(SCRIPT_URL) end)
if not ok then env.loadstring = realLoadstring; warn("[VoidLite] gagal download script"); return end

-- lewati blok telemetry di awal file
local at = src:find("return(function(...)", 1, true)
if at then src = src:sub(at) end

local fn, err = realLoadstring(src)
if not fn then env.loadstring = realLoadstring; warn("[VoidLite] compile gagal: " .. tostring(err)); return end

task.delay(15, function()
    if not swapped then warn("[VoidLite] UI lama tidak berhasil ditukar, kirim log console ini") end
end)
fn()
