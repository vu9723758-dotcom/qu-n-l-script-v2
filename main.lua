-- ============================================================================
-- DYNAMIC HUB - SCRIPT MANAGER & ACCOUNT EXECUTOR (INTEGRATED EDITION)
-- ============================================================================
local ENV = (type(getgenv) == "function" and getgenv()) or _G
if ENV.KillUI == nil then
    ENV.KillUI = 10 -- Nhập số giây muốn tự động tắt UI (0 = không tự tắt)
end

-- Chống xung đột (Anti-Duplicate): Deep Kill phiên bản cũ nếu đang chạy
if type(ENV.DynamicHubKill) == "function" then
    pcall(ENV.DynamicHubKill, true)
end

-- 1. CẤU HÌNH & KHỞI TẠO (GIỮ NGUYÊN UI GỐC)
local IMG_LINK = "https://roblox.com" -- Dán link/ID ảnh nút Menu
local TITLE = "Vu HUN"           -- Tên UI

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local RbxAnalyticsService = game:GetService("RbxAnalyticsService")

local LocalPlayer = Players.LocalPlayer or Players:GetPropertyChangedSignal("LocalPlayer"):Wait() and Players.LocalPlayer
local parentGui = (typeof(gethui) == "function" and gethui())
    or (pcall(function() return CoreGui.Name end) and CoreGui)
    or LocalPlayer:WaitForChild("PlayerGui")

if parentGui:FindFirstChild("DynamicIslandUI") then
    parentGui.DynamicIslandUI:Destroy()
end

-- Bảng quản lý tài nguyên tập trung cho Deep Kill
local Connections = {}
local Threads = {}
ENV.DynamicHubConnections = Connections
ENV.DynamicHubActive = true

local isKilled = false
local countdownThread = nil

local function trackConn(conn)
    if conn then
        table.insert(Connections, conn)
    end
    return conn
end

local function trackThread(th)
    if th then
        table.insert(Threads, th)
    end
    return th
end

local isMobile = UIS.TouchEnabled and not UIS.KeyboardEnabled
local imgId = "rbxassetid://" .. (string.match(tostring(IMG_LINK), "%d+") or "6031280882")
local sg = Instance.new("ScreenGui", parentGui)
sg.Name, sg.ResetOnSpawn, sg.ZIndexBehavior = "DynamicIslandUI", false, Enum.ZIndexBehavior.Sibling

-- 2. HÀM HỖ TRỢ & KÉO THẢ (ĐÃ GẮN TRACKING CONNECTION)
local function corner(o, r)
    local c = Instance.new("UICorner", o)
    c.CornerRadius = UDim.new(0, r)
    return c
end

local function stroke(o, t, tr, col)
    local s = Instance.new("UIStroke", o)
    s.Color = col or Color3.new(1, 1, 1)
    s.Thickness = t
    s.Transparency = tr
    return s
end

local function tween(o, p, t, st, d)
    local a = TweenService:Create(o, TweenInfo.new(t or 0.4, st or Enum.EasingStyle.Back, d or Enum.EasingDirection.Out), p)
    a:Play()
    return a
end

local function drag(obj, clickFn)
    local dr, mv, di, ds, sp
    trackConn(obj.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dr, mv, ds, sp = true, false, i.Position, obj.Position
        end
    end))
    trackConn(obj.InputChanged:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
            di = i
        end
    end))
    trackConn(UIS.InputChanged:Connect(function(i)
        if i == di and dr and (i.Position - ds).Magnitude > 6 then
            mv = true
            local d = i.Position - ds
            obj.Position = UDim2.new(sp.X.Scale, sp.X.Offset + d.X, sp.Y.Scale, sp.Y.Offset + d.Y)
        end
    end))
    trackConn(obj.InputEnded:Connect(function(i)
        if (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) and dr then
            dr = false
            if not mv and clickFn then clickFn() end
        end
    end))
end

-- 3. KÍCH THƯỚC & NÚT MENU TRÒN (GIỮ NGUYÊN)
local bSz = isMobile and 48 or 54
local savedSz = UDim2.new(0, isMobile and 310 or 400, 0, isMobile and 195 or 250)
local maxSz   = UDim2.new(0, isMobile and 440 or 580, 0, isMobile and 280 or 400)
local miniSz  = UDim2.new(0, isMobile and 245 or 280, 0, 44)
local isMax, isMini, isOpen = false, false, true

local menuBtn = Instance.new("ImageButton", sg)
menuBtn.Size, menuBtn.Position, menuBtn.BackgroundColor3 = UDim2.new(0, bSz, 0, bSz), UDim2.new(0.05, 0, 0.25, 0), Color3.fromRGB(15, 15, 18)
menuBtn.Image, menuBtn.ScaleType, menuBtn.AutoButtonColor = imgId, Enum.ScaleType.Crop, false
corner(menuBtn, bSz / 2)
stroke(menuBtn, 1.5, 0.7)

-- 4. KHUNG CHÍNH & THANH TIÊU ĐỀ (GIỮ NGUYÊN)
local main = Instance.new("Frame", sg)
main.AnchorPoint, main.Position, main.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0.05, 0), savedSz
main.BackgroundColor3, main.ClipsDescendants = Color3.fromRGB(12, 12, 14), true
local mainCorner = corner(main, 28)
stroke(main, 1, 0.85)
drag(main)

local top = Instance.new("Frame", main)
top.Size, top.BackgroundTransparency = UDim2.new(1, 0, 0, 44), 1

local lbl = Instance.new("TextLabel", top)
lbl.Text = "  " .. TITLE .. " • " .. (isMobile and "Mobile" or "PC")
lbl.Size, lbl.Position, lbl.BackgroundTransparency = UDim2.new(0.65, 0, 1, 0), UDim2.new(0, 10, 0, 0), 1
lbl.TextColor3, lbl.Font, lbl.TextSize, lbl.TextXAlignment = Color3.fromRGB(240, 240, 245), Enum.Font.GothamBold, 13, Enum.TextXAlignment.Left

local ctrls = Instance.new("Frame", top)
ctrls.Size, ctrls.Position, ctrls.BackgroundTransparency = UDim2.new(0, 90, 0, 28), UDim2.new(1, -100, 0.5, -14), 1
local list = Instance.new("UIListLayout", ctrls)
list.FillDirection, list.HorizontalAlignment, list.Padding = Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right, UDim.new(0, 8)

local function ctrlBtn(col, txt)
    local b = Instance.new("TextButton", ctrls)
    b.Size, b.BackgroundColor3, b.Text, b.TextColor3 = UDim2.new(0, 22, 0, 22), col, txt, Color3.fromRGB(20, 20, 20)
    b.Font, b.TextSize, b.AutoButtonColor = Enum.Font.GothamBold, 12, false
    corner(b, 11)
    return b
end
local miniB = ctrlBtn(Color3.fromRGB(255, 189, 46), "-")
local maxB  = ctrlBtn(Color3.fromRGB(39, 201, 63), "+")
local clsB  = ctrlBtn(Color3.fromRGB(255, 95, 86), "×")

-- 5. NỘI DUNG & KÉO ĐỔI KÍCH THƯỚC (GIỮ NGUYÊN)
local content = Instance.new("Frame", main)
content.Size, content.Position, content.BackgroundColor3 = UDim2.new(1, -24, 1, -54), UDim2.new(0, 12, 0, 44), Color3.fromRGB(20, 20, 24)
content.ClipsDescendants = true
corner(content, 20)

local rszBtn = Instance.new("TextButton", main)
rszBtn.Size, rszBtn.Position = UDim2.new(0, 24, 0, 24), UDim2.new(1, -26, 1, -26)
rszBtn.BackgroundColor3, rszBtn.BackgroundTransparency, rszBtn.Text = Color3.new(1, 1, 1), 0.85, "◢"
rszBtn.TextColor3, rszBtn.Font, rszBtn.TextSize, rszBtn.AutoButtonColor = Color3.fromRGB(220, 220, 230), Enum.Font.GothamBold, 11, false
rszBtn.ZIndex = 6
corner(rszBtn, 12)

local rsz, rStart, sSize = false
trackConn(rszBtn.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        rsz, rStart, sSize, isMax, isMini = true, i.Position, main.AbsoluteSize, false, false
    end
end))
trackConn(UIS.InputChanged:Connect(function(i)
    if rsz and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
        local d = i.Position - rStart
        savedSz = UDim2.new(0, math.clamp(sSize.X + d.X * 2, 240, 750), 0, math.clamp(sSize.Y + d.Y, 140, 550))
        main.Size = savedSz
    end
end))
trackConn(UIS.InputEnded:Connect(function(i)
    if rsz and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
        rsz = false
    end
end))

-- 6. BẢNG HỎI TẮT SCRIPT (YES / NO - GIỮ NGUYÊN)
local overlay = Instance.new("Frame", main)
overlay.Size, overlay.BackgroundColor3, overlay.BackgroundTransparency, overlay.Visible, overlay.ZIndex = UDim2.new(1, 0, 1, 0), Color3.new(0, 0, 0), 0.35, false, 10
corner(overlay, 28)

local prompt = Instance.new("Frame", overlay)
prompt.AnchorPoint, prompt.Position, prompt.Size = Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, 0, 0, 0)
prompt.BackgroundColor3, prompt.ClipsDescendants, prompt.ZIndex = Color3.fromRGB(24, 24, 28), true, 11
corner(prompt, 20)
stroke(prompt, 1, 0.8)

local pTxt = Instance.new("TextLabel", prompt)
pTxt.Size, pTxt.Position, pTxt.BackgroundTransparency, pTxt.ZIndex = UDim2.new(1, -20, 0, 48), UDim2.new(0, 10, 0, 8), 1, 12
pTxt.Text, pTxt.TextColor3, pTxt.Font, pTxt.TextSize = "Bạn có chắc muốn tắt\nhoàn toàn Script không?", Color3.fromRGB(240, 240, 245), Enum.Font.GothamBold, 13

local function pBtn(txt, col, pos)
    local b = Instance.new("TextButton", prompt)
    b.Size, b.Position, b.BackgroundColor3, b.ZIndex = UDim2.new(0.42, 0, 0, 32), pos, col, 12
    b.Text, b.TextColor3, b.Font, b.TextSize, b.AutoButtonColor = txt, Color3.new(1, 1, 1), Enum.Font.GothamBold, 12, false
    corner(b, 12)
    return b
end
local yesB = pBtn("Yes", Color3.fromRGB(255, 85, 85), UDim2.new(0.06, 0, 1, -42))
local noB  = pBtn("No", Color3.fromRGB(65, 65, 75), UDim2.new(0.52, 0, 1, -42))

local function showPrompt(state)
    if state then
        if isMini then
            isMini = false
            content.Visible, rszBtn.Visible = true, true
            tween(mainCorner, {CornerRadius = UDim.new(0, 28)}, 0.3)
            tween(main, {Size = savedSz}, 0.35)
        end
        overlay.Visible = true
        tween(prompt, {Size = UDim2.new(0, 230, 0, 110)}, 0.35)
    else
        tween(prompt, {Size = UDim2.new(0, 0, 0, 0)}, 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        trackThread(task.delay(0.25, function()
            if not isKilled and overlay then overlay.Visible = false end
        end))
    end
end

-- ============================================================================
-- 7. HỆ THỐNG FILESYSTEM, ĐA TÀI KHOẢN & DEEP KILL
-- ============================================================================
local ROOT_DIR    = "vudepzai"
local SCRIPTS_DIR = ROOT_DIR .. "/_scripts"
local ONLINE_DIR  = ROOT_DIR .. "/_online"

local HAS_FS = (type(writefile) == "function")
    and (type(readfile) == "function")
    and (type(isfile) == "function")
    and (type(makefolder) == "function")
    and (type(isfolder) == "function")
    and (type(listfiles) == "function")

local function safeBaseName(path)
    return tostring(path):match("([^/\\]+)$") or tostring(path)
end

local function sanitizeFileName(raw)
    local clean = tostring(raw or ""):gsub('[\\/:*?"<>|%c]', ""):gsub("^%s+", ""):gsub("%s+$", ""):gsub("^%.+", "")
    if clean == "" then return nil end
    if not (clean:lower():sub(-4) == ".lua" or clean:lower():sub(-4) == ".txt") then
        clean = clean .. ".lua"
    end
    return clean
end

local function ensureFolders()
    if not HAS_FS then return false end
    pcall(function()
        if not isfolder(ROOT_DIR) then makefolder(ROOT_DIR) end
        if not isfolder(SCRIPTS_DIR) then makefolder(SCRIPTS_DIR) end
        if not isfolder(ONLINE_DIR) then makefolder(ONLINE_DIR) end
    end)
    return true
end

local function safeRead(path)
    if not HAS_FS then return nil end
    local ok, exists = pcall(isfile, path)
    if not ok or not exists then return nil end
    local okR, data = pcall(readfile, path)
    return okR and data or nil
end

local function safeWrite(path, data)
    if not HAS_FS then return false end
    ensureFolders()
    local ok = pcall(writefile, path, tostring(data or ""))
    return ok
end

local function safeDelete(path)
    if not HAS_FS or type(delfile) ~= "function" then return false end
    local ok, exists = pcall(isfile, path)
    if ok and exists then
        return pcall(delfile, path)
    end
    return false
end

local function safeJSONDecode(str)
    if type(str) ~= "string" or str == "" then return nil end
    local ok, res = pcall(HttpService.JSONDecode, HttpService, str)
    return (ok and type(res) == "table") and res or nil
end

local function safeJSONEncode(tbl)
    local ok, res = pcall(HttpService.JSONEncode, HttpService, tbl)
    return ok and res or nil
end

local function getClientIdSafe()
    local ok, id = pcall(function()
        return RbxAnalyticsService:GetClientId()
    end)
    if ok and type(id) == "string" and id ~= "" then
        return id
    end
    return "DEV-" .. tostring(LocalPlayer.UserId)
end

local MY_NAME      = LocalPlayer.Name
local MY_DEVICE    = isMobile and "Mobile" or "PC"
local MY_CLIENT_ID = getClientIdSafe()
local MY_SHORT_ID  = string.sub(MY_CLIENT_ID:gsub("%-", ""), 1, 8):upper()

-- Quản lý kho Script (_scripts/)
local function getSavedScripts()
    local result = {}
    if not HAS_FS then return result end
    ensureFolders()
    local ok, files = pcall(listfiles, SCRIPTS_DIR)
    if not ok or type(files) ~= "table" then return result end
    for _, fullPath in ipairs(files) do
        local name = safeBaseName(fullPath)
        if name:lower():sub(-4) == ".lua" or name:lower():sub(-4) == ".txt" then
            local contentStr = safeRead(SCRIPTS_DIR .. "/" .. name) or ""
            table.insert(result, {
                Name = name,
                Size = #contentStr,
                Path = SCRIPTS_DIR .. "/" .. name,
            })
        end
    end
    table.sort(result, function(a, b) return a.Name:lower() < b.Name:lower() end)
    return result
end

-- Quản lý cấu hình tài khoản trong vudepzai/
local function getManualLuaPath(username)
    local candidates = {
        ROOT_DIR .. "/" .. username .. ".lua",
        ROOT_DIR .. "/@" .. username .. ".lua",
        ROOT_DIR .. "/" .. username .. ".txt",
        ROOT_DIR .. "/@" .. username .. ".txt",
    }
    for _, path in ipairs(candidates) do
        local ok, exists = pcall(isfile, path)
        if ok and exists then return path end
    end
    return nil
end

local function getAccountConfigPath(username)
    return ROOT_DIR .. "/" .. username .. ".json"
end

local function readAccountAssigned(username)
    local assignedMap = {}
    local assignedList = {}
    local autoKillFlag = true
    local raw = safeRead(getAccountConfigPath(username))
    local decoded = safeJSONDecode(raw)
    if decoded and type(decoded.AssignedScripts) == "table" then
        for _, sName in ipairs(decoded.AssignedScripts) do
            if type(sName) == "string" and not assignedMap[sName] then
                assignedMap[sName] = true
                table.insert(assignedList, sName)
            end
        end
        if decoded.AutoKillAfterRun ~= nil then
            autoKillFlag = decoded.AutoKillAfterRun == true
        end
    end
    return assignedList, assignedMap, autoKillFlag
end

local function saveAccountAssigned(username, assignedList)
    local cfgPath = getAccountConfigPath(username)
    if not assignedList or #assignedList == 0 then
        -- Không tạo file rác trong vudepzai/ cho tài khoản chưa gán script
        safeDelete(cfgPath)
        return true, 0
    end
    local payload = {
        Account = username,
        AssignedScripts = assignedList,
        AutoKillAfterRun = true,
    }
    local encoded = safeJSONEncode(payload)
    if encoded then
        return safeWrite(cfgPath, encoded), #assignedList
    end
    return false, 0
end

-- Đồng bộ Heartbeat đa tài khoản (_online/)
local function writeMyHeartbeat()
    if not HAS_FS or isKilled then return end
    local payload = safeJSONEncode({
        Account = MY_NAME,
        DeviceType = MY_DEVICE,
        ClientId = MY_CLIENT_ID,
        ShortId = MY_SHORT_ID,
        Timestamp = os.time(),
    })
    if payload then
        safeWrite(ONLINE_DIR .. "/" .. MY_NAME .. ".json", payload)
    end
end

local function getOnlineAccounts()
    local accounts = {}
    local seen = {}
    local now = os.time()

    if HAS_FS then
        ensureFolders()
        local ok, files = pcall(listfiles, ONLINE_DIR)
        if ok and type(files) == "table" then
            for _, fullPath in ipairs(files) do
                local name = safeBaseName(fullPath)
                if name:lower():sub(-5) == ".json" then
                    local data = safeJSONDecode(safeRead(ONLINE_DIR .. "/" .. name))
                    if data and type(data.Account) == "string" and type(data.Timestamp) == "number" then
                        if math.abs(now - data.Timestamp) <= 10 then
                            seen[data.Account] = true
                            table.insert(accounts, {
                                Account = data.Account,
                                DeviceType = data.DeviceType or "PC",
                                ClientId = data.ClientId or "",
                                ShortId = data.ShortId or "UNKNOWN",
                                IsSelf = (data.Account == MY_NAME),
                            })
                        end
                    end
                end
            end
        end
    end

    if not seen[MY_NAME] then
        table.insert(accounts, {
            Account = MY_NAME,
            DeviceType = MY_DEVICE,
            ClientId = MY_CLIENT_ID,
            ShortId = MY_SHORT_ID,
            IsSelf = true,
        })
    end

    table.sort(accounts, function(a, b)
        if a.IsSelf ~= b.IsSelf then return a.IsSelf end
        return a.Account:lower() < b.Account:lower()
    end)
    return accounts
end

-- Quy trình Deep Kill (Hủy toàn bộ tiến trình & dọn rác triệt để)
local function stopCountdown()
    if countdownThread then
        if countdownThread ~= coroutine.running() then
            pcall(task.cancel, countdownThread)
        end
        countdownThread = nil
    end
end

local function DeepKill(instant)
    if isKilled then return end
    isKilled = true
    ENV.DynamicHubActive = false

    -- 1. Hủy luồng đếm ngược & các luồng bất đồng bộ
    stopCountdown()
    local running = coroutine.running()
    for i = #Threads, 1, -1 do
        local th = Threads[i]
        Threads[i] = nil
        if th and th ~= running then
            pcall(task.cancel, th)
        end
    end

    -- 2. Ngắt toàn bộ kết nối sự kiện (RBXScriptConnection)
    for i = #Connections, 1, -1 do
        local c = Connections[i]
        Connections[i] = nil
        if c and c.Connected then
            pcall(function() c:Disconnect() end)
        end
    end

    -- 3. Dọn dẹp biến trạng thái trên getgenv (giữ lại getgenv().KillUI cấu hình người dùng)
    ENV.DynamicHubConnections = nil
    ENV.DynamicHubKill = nil
    ENV.DynamicHubActive = nil

    -- 4. Thu nhỏ mượt 0.25s rồi xóa sổ ScreenGui
    if instant then
        if sg and sg.Parent then
            pcall(function() sg:Destroy() end)
        end
    else
        pcall(function()
            tween(main, {Size = UDim2.new(0, 0, 0, 0)}, 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            tween(menuBtn, {Size = UDim2.new(0, 0, 0, 0)}, 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        end)
        task.delay(0.26, function()
            if sg and sg.Parent then
                pcall(function() sg:Destroy() end)
            end
        end)
    end
end
ENV.DynamicHubKill = DeepKill

-- Dọn file trạng thái online khi thoát game
trackConn(Players.PlayerRemoving:Connect(function(plr)
    if plr == LocalPlayer then
        safeDelete(ONLINE_DIR .. "/" .. MY_NAME .. ".json")
    end
end))

-- ============================================================================
-- 8. TÍCH HỢP GIAO DIỆN 3 TAB BÊN TRONG CONTENT FRAME
-- ============================================================================
local ACCENT = Color3.fromRGB(48, 130, 246)
local CARD_BG = Color3.fromRGB(28, 28, 34)
local INPUT_BG = Color3.fromRGB(14, 14, 18)

-- Thanh điều hướng Tab (Navigation Tabs)
local tabBar = Instance.new("Frame", content)
tabBar.Size = UDim2.new(1, -16, 0, 26)
tabBar.Position = UDim2.new(0, 8, 0, 6)
tabBar.BackgroundColor3 = INPUT_BG
corner(tabBar, 13)
stroke(tabBar, 1, 0.9)

local tabBarLayout = Instance.new("UIListLayout", tabBar)
tabBarLayout.FillDirection = Enum.FillDirection.Horizontal
tabBarLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
tabBarLayout.VerticalAlignment = Enum.VerticalAlignment.Center
tabBarLayout.Padding = UDim.new(0, 4)

local tabBarPad = Instance.new("UIPadding", tabBar)
tabBarPad.PaddingLeft, tabBarPad.PaddingRight = UDim.new(0, 3), UDim.new(0, 3)

local pagesHolder = Instance.new("Frame", content)
pagesHolder.Size = UDim2.new(1, -16, 1, -40)
pagesHolder.Position = UDim2.new(0, 8, 0, 36)
pagesHolder.BackgroundTransparency = 1
pagesHolder.ClipsDescendants = true

local function makeScrollPage(name)
    local sf = Instance.new("ScrollingFrame", pagesHolder)
    sf.Name = name
    sf.Size = UDim2.new(1, 0, 1, 0)
    sf.BackgroundTransparency = 1
    sf.BorderSizePixel = 0
    sf.ScrollBarThickness = 3
    sf.ScrollBarImageColor3 = Color3.fromRGB(90, 90, 105)
    sf.CanvasSize = UDim2.new(0, 0, 0, 0)
    sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
    sf.Visible = false

    local lay = Instance.new("UIListLayout", sf)
    lay.SortOrder = Enum.SortOrder.LayoutOrder
    lay.Padding = UDim.new(0, 6)

    local pad = Instance.new("UIPadding", sf)
    pad.PaddingBottom = UDim.new(0, 14)
    pad.PaddingRight = UDim.new(0, 5)
    return sf
end

local mainPage    = makeScrollPage("MainPage")
local accountPage = makeScrollPage("AccountPage")
local killPage    = makeScrollPage("KillPage")

local tabButtons = {}
local tabPages = {
    Main = mainPage,
    Account = accountPage,
    Kill = killPage,
}
local activeTab = "Main"

local refreshAccountList -- forward declaration

local function switchTab(key)
    activeTab = key
    for k, page in pairs(tabPages) do
        page.Visible = (k == key)
    end
    for k, btn in pairs(tabButtons) do
        local on = (k == key)
        tween(btn, {
            BackgroundColor3 = on and ACCENT or INPUT_BG,
            BackgroundTransparency = on and 0 or 1,
        }, 0.2, Enum.EasingStyle.Quad)
        btn.TextColor3 = on and Color3.new(1, 1, 1) or Color3.fromRGB(160, 160, 175)
    end
    if key == "Account" and refreshAccountList then
        refreshAccountList(true)
    end
end

local function createTabBtn(key, text, order)
    local b = Instance.new("TextButton", tabBar)
    b.LayoutOrder = order
    b.Size = UDim2.new(1 / 3, -4, 1, -4)
    b.BackgroundColor3 = INPUT_BG
    b.BackgroundTransparency = 1
    b.Text = text
    b.Font = Enum.Font.GothamBold
    b.TextSize = 11
    b.TextColor3 = Color3.fromRGB(160, 160, 175)
    b.AutoButtonColor = false
    corner(b, 10)
    tabButtons[key] = b
    trackConn(b.MouseButton1Click:Connect(function()
        switchTab(key)
    end))
end

createTabBtn("Main", "Main", 1)
createTabBtn("Account", "Account", 2)
createTabBtn("Kill", "Kill UI", 3)

-- ----------------------------------------------------------------------------
-- TAB 1: MAIN (QUẢN LÝ KHO SCRIPT)
-- ----------------------------------------------------------------------------
local formTop = Instance.new("Frame", mainPage)
formTop.LayoutOrder = 1
formTop.Size = UDim2.new(1, 0, 0, 26)
formTop.BackgroundTransparency = 1

local nameInput = Instance.new("TextBox", formTop)
nameInput.Size = UDim2.new(1, -78, 1, 0)
nameInput.BackgroundColor3 = INPUT_BG
nameInput.Text = ""
nameInput.PlaceholderText = "Tên script (vd: FarmLevel)"
nameInput.PlaceholderColor3 = Color3.fromRGB(115, 115, 130)
nameInput.TextColor3 = Color3.fromRGB(240, 240, 245)
nameInput.Font = Enum.Font.GothamMedium
nameInput.TextSize = 11
nameInput.TextXAlignment = Enum.TextXAlignment.Left
nameInput.ClearTextOnFocus = false
corner(nameInput, 8)
stroke(nameInput, 1, 0.88)
local nPad = Instance.new("UIPadding", nameInput)
nPad.PaddingLeft, nPad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)

local addScriptBtn = Instance.new("TextButton", formTop)
addScriptBtn.Size = UDim2.new(0, 72, 1, 0)
addScriptBtn.Position = UDim2.new(1, -72, 0, 0)
addScriptBtn.BackgroundColor3 = ACCENT
addScriptBtn.Text = "+ Add Script"
addScriptBtn.TextColor3 = Color3.new(1, 1, 1)
addScriptBtn.Font = Enum.Font.GothamBold
addScriptBtn.TextSize = 10
addScriptBtn.AutoButtonColor = false
corner(addScriptBtn, 8)

local codeBoxWrap = Instance.new("Frame", mainPage)
codeBoxWrap.LayoutOrder = 2
codeBoxWrap.Size = UDim2.new(1, 0, 0, 56)
codeBoxWrap.BackgroundColor3 = INPUT_BG
codeBoxWrap.ClipsDescendants = true
corner(codeBoxWrap, 8)
stroke(codeBoxWrap, 1, 0.88)

local codeInput = Instance.new("TextBox", codeBoxWrap)
codeInput.Size = UDim2.new(1, -12, 1, -8)
codeInput.Position = UDim2.new(0, 6, 0, 4)
codeInput.BackgroundTransparency = 1
codeInput.MultiLine = true
codeInput.ClearTextOnFocus = false
codeInput.TextWrapped = true
codeInput.Text = ""
codeInput.PlaceholderText = "Dán mã Lua hoặc loadstring(...) vào đây..."
codeInput.PlaceholderColor3 = Color3.fromRGB(110, 110, 125)
codeInput.TextColor3 = Color3.fromRGB(220, 235, 255)
codeInput.Font = Enum.Font.Code
codeInput.TextSize = 11
codeInput.TextXAlignment = Enum.TextXAlignment.Left
codeInput.TextYAlignment = Enum.TextYAlignment.Top

local mainHeaderRow = Instance.new("Frame", mainPage)
mainHeaderRow.LayoutOrder = 3
mainHeaderRow.Size = UDim2.new(1, 0, 0, 18)
mainHeaderRow.BackgroundTransparency = 1

local savedCountLbl = Instance.new("TextLabel", mainHeaderRow)
savedCountLbl.Size = UDim2.new(0.55, 0, 1, 0)
savedCountLbl.BackgroundTransparency = 1
savedCountLbl.Text = "Kho Script đã lưu (0)"
savedCountLbl.TextColor3 = Color3.fromRGB(185, 185, 200)
savedCountLbl.Font = Enum.Font.GothamBold
savedCountLbl.TextSize = 11
savedCountLbl.TextXAlignment = Enum.TextXAlignment.Left

local mainNoticeLbl = Instance.new("TextLabel", mainHeaderRow)
mainNoticeLbl.Size = UDim2.new(0.45, 0, 1, 0)
mainNoticeLbl.Position = UDim2.new(0.55, 0, 0, 0)
mainNoticeLbl.BackgroundTransparency = 1
mainNoticeLbl.Text = HAS_FS and "" or "Executor không hỗ trợ FS!"
mainNoticeLbl.TextColor3 = HAS_FS and Color3.fromRGB(80, 220, 130) or Color3.fromRGB(255, 100, 100)
mainNoticeLbl.Font = Enum.Font.GothamMedium
mainNoticeLbl.TextSize = 10
mainNoticeLbl.TextXAlignment = Enum.TextXAlignment.Right

local scriptsContainer = Instance.new("Frame", mainPage)
scriptsContainer.LayoutOrder = 4
scriptsContainer.Size = UDim2.new(1, 0, 0, 0)
scriptsContainer.AutomaticSize = Enum.AutomaticSize.Y
scriptsContainer.BackgroundTransparency = 1
local scriptsLayout = Instance.new("UIListLayout", scriptsContainer)
scriptsLayout.SortOrder = Enum.SortOrder.LayoutOrder
scriptsLayout.Padding = UDim.new(0, 5)

local function setMainNotice(msg, isErr)
    mainNoticeLbl.Text = msg
    mainNoticeLbl.TextColor3 = isErr and Color3.fromRGB(255, 100, 100) or Color3.fromRGB(80, 220, 130)
    trackThread(task.delay(2.5, function()
        if not isKilled and mainNoticeLbl and mainNoticeLbl.Text == msg then
            mainNoticeLbl.Text = ""
        end
    end))
end

local function refreshSavedScriptsUI()
    for _, ch in ipairs(scriptsContainer:GetChildren()) do
        if not ch:IsA("UIListLayout") then ch:Destroy() end
    end
    local listData = getSavedScripts()
    savedCountLbl.Text = string.format("Kho Script đã lưu (%d)", #listData)

    if #listData == 0 then
        local empty = Instance.new("TextLabel", scriptsContainer)
        empty.Size = UDim2.new(1, 0, 0, 24)
        empty.BackgroundTransparency = 1
        empty.Text = "Chưa có script nào trong vudepzai/_scripts/"
        empty.TextColor3 = Color3.fromRGB(125, 125, 140)
        empty.Font = Enum.Font.Gotham
        empty.TextSize = 11
        return
    end

    for idx, item in ipairs(listData) do
        local card = Instance.new("Frame", scriptsContainer)
        card.LayoutOrder = idx
        card.Size = UDim2.new(1, 0, 0, 28)
        card.BackgroundColor3 = CARD_BG
        corner(card, 9)
        stroke(card, 1, 0.92)

        local sizeTxt = item.Size >= 1024 and string.format("%.1fKB", item.Size / 1024) or (item.Size .. "B")

        local titleBtn = Instance.new("TextButton", card)
        titleBtn.Size = UDim2.new(1, -96, 1, 0)
        titleBtn.Position = UDim2.new(0, 8, 0, 0)
        titleBtn.BackgroundTransparency = 1
        titleBtn.Text = item.Name
        titleBtn.TextColor3 = Color3.fromRGB(235, 235, 245)
        titleBtn.Font = Enum.Font.GothamMedium
        titleBtn.TextSize = 11
        titleBtn.TextXAlignment = Enum.TextXAlignment.Left
        titleBtn.TextTruncate = Enum.TextTruncate.AtEnd
        titleBtn.AutoButtonColor = false

        -- Bấm vào tên script để nạp lại lên khung sửa nhanh
        trackConn(titleBtn.MouseButton1Click:Connect(function()
            nameInput.Text = item.Name
            codeInput.Text = safeRead(item.Path) or ""
            setMainNotice("Đã nạp để sửa", false)
        end))

        local szLbl = Instance.new("TextLabel", card)
        szLbl.Size = UDim2.new(0, 40, 1, 0)
        szLbl.Position = UDim2.new(1, -88, 0, 0)
        szLbl.BackgroundTransparency = 1
        szLbl.Text = sizeTxt
        szLbl.TextColor3 = Color3.fromRGB(130, 130, 145)
        szLbl.Font = Enum.Font.Gotham
        szLbl.TextSize = 10
        szLbl.TextXAlignment = Enum.TextXAlignment.Right

        local delBtn = Instance.new("TextButton", card)
        delBtn.Size = UDim2.new(0, 40, 0, 20)
        delBtn.Position = UDim2.new(1, -44, 0.5, -10)
        delBtn.BackgroundColor3 = Color3.fromRGB(215, 70, 75)
        delBtn.Text = "Xóa"
        delBtn.TextColor3 = Color3.new(1, 1, 1)
        delBtn.Font = Enum.Font.GothamBold
        delBtn.TextSize = 10
        delBtn.AutoButtonColor = false
        corner(delBtn, 6)

        trackConn(delBtn.MouseButton1Click:Connect(function()
            safeDelete(item.Path)
            refreshSavedScriptsUI()
            if refreshAccountList then refreshAccountList(true) end
            setMainNotice("Đã xóa " .. item.Name, false)
        end))
    end
end

trackConn(addScriptBtn.MouseButton1Click:Connect(function()
    if not HAS_FS then
        setMainNotice("Thiếu hàm FileSystem!", true)
        return
    end
    local cleanName = sanitizeFileName(nameInput.Text)
    if not cleanName then
        setMainNotice("Tên script không hợp lệ!", true)
        return
    end
    local codeStr = codeInput.Text or ""
    if codeStr:match("^%s*$") then
        setMainNotice("Nội dung code đang trống!", true)
        return
    end
    local ok = safeWrite(SCRIPTS_DIR .. "/" .. cleanName, codeStr)
    if ok then
        nameInput.Text = ""
        codeInput.Text = ""
        refreshSavedScriptsUI()
        if refreshAccountList then refreshAccountList(true) end
        setMainNotice("Đã lưu " .. cleanName, false)
    else
        setMainNotice("Lỗi khi ghi file!", true)
    end
end))

-- ----------------------------------------------------------------------------
-- TAB 2: ACCOUNT (ĐIỀU PHỐI TÀI KHOẢN & GÁN SCRIPT 1-NHIỀU)
-- ----------------------------------------------------------------------------
local accTopRow = Instance.new("Frame", accountPage)
accTopRow.LayoutOrder = 1
accTopRow.Size = UDim2.new(1, 0, 0, 22)
accTopRow.BackgroundTransparency = 1

local accCountLbl = Instance.new("TextLabel", accTopRow)
accCountLbl.Size = UDim2.new(1, -72, 1, 0)
accCountLbl.BackgroundTransparency = 1
accCountLbl.Text = "Đang Online (1) • ID #" .. MY_SHORT_ID
accCountLbl.TextColor3 = Color3.fromRGB(190, 190, 205)
accCountLbl.Font = Enum.Font.GothamBold
accCountLbl.TextSize = 11
accCountLbl.TextXAlignment = Enum.TextXAlignment.Left
accCountLbl.TextTruncate = Enum.TextTruncate.AtEnd

local refreshAccBtn = Instance.new("TextButton", accTopRow)
refreshAccBtn.Size = UDim2.new(0, 66, 1, 0)
refreshAccBtn.Position = UDim2.new(1, -66, 0, 0)
refreshAccBtn.BackgroundColor3 = CARD_BG
refreshAccBtn.Text = "↻ Làm mới"
refreshAccBtn.TextColor3 = Color3.fromRGB(220, 220, 235)
refreshAccBtn.Font = Enum.Font.GothamBold
refreshAccBtn.TextSize = 10
refreshAccBtn.AutoButtonColor = false
corner(refreshAccBtn, 7)
stroke(refreshAccBtn, 1, 0.88)

local accountsContainer = Instance.new("Frame", accountPage)
accountsContainer.LayoutOrder = 2
accountsContainer.Size = UDim2.new(1, 0, 0, 0)
accountsContainer.AutomaticSize = Enum.AutomaticSize.Y
accountsContainer.BackgroundTransparency = 1
local accountsLayout = Instance.new("UIListLayout", accountsContainer)
accountsLayout.SortOrder = Enum.SortOrder.LayoutOrder
accountsLayout.Padding = UDim.new(0, 6)

local expandedAccounts = {}
local lastAccountSignature = ""

local function buildSignature(onlineList, savedScripts)
    local parts = {}
    for _, acc in ipairs(onlineList) do
        table.insert(parts, acc.Account .. "|" .. acc.DeviceType .. "|" .. acc.ShortId)
    end
    table.insert(parts, "::")
    for _, s in ipairs(savedScripts) do
        table.insert(parts, s.Name)
    end
    return table.concat(parts, ";")
end

refreshAccountList = function(force)
    if isKilled then return end
    local onlineList = getOnlineAccounts()
    local savedScripts = getSavedScripts()
    local sig = buildSignature(onlineList, savedScripts)
    accCountLbl.Text = string.format("Đang Online (%d) • ID #%s", #onlineList, MY_SHORT_ID)

    if not force and sig == lastAccountSignature then
        return
    end
    lastAccountSignature = sig

    for _, ch in ipairs(accountsContainer:GetChildren()) do
        if not ch:IsA("UIListLayout") then ch:Destroy() end
    end

    for idx, acc in ipairs(onlineList) do
        local accName = acc.Account
        local assignedList, assignedMap = readAccountAssigned(accName)
        local manualLua = getManualLuaPath(accName)

        local card = Instance.new("Frame", accountsContainer)
        card.LayoutOrder = idx
        card.Size = UDim2.new(1, 0, 0, 0)
        card.AutomaticSize = Enum.AutomaticSize.Y
        card.BackgroundColor3 = CARD_BG
        corner(card, 10)
        stroke(card, 1, acc.IsSelf and 0.65 or 0.9, acc.IsSelf and ACCENT or Color3.new(1, 1, 1))

        local cardLayout = Instance.new("UIListLayout", card)
        cardLayout.SortOrder = Enum.SortOrder.LayoutOrder
        cardLayout.Padding = UDim.new(0, 4)

        local cardPad = Instance.new("UIPadding", card)
        cardPad.PaddingTop, cardPad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
        cardPad.PaddingLeft, cardPad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)

        -- Hàng thông tin tài khoản
        local header = Instance.new("Frame", card)
        header.LayoutOrder = 1
        header.Size = UDim2.new(1, 0, 0, 26)
        header.BackgroundTransparency = 1

        local infoWrap = Instance.new("Frame", header)
        infoWrap.Size = UDim2.new(1, -92, 1, 0)
        infoWrap.BackgroundTransparency = 1

        local userLbl = Instance.new("TextLabel", infoWrap)
        userLbl.Size = UDim2.new(1, 0, 0, 14)
        userLbl.BackgroundTransparency = 1
        userLbl.Text = "● @" .. accName .. (acc.IsSelf and " (Bạn)" or "")
        userLbl.TextColor3 = Color3.fromRGB(240, 240, 250)
        userLbl.Font = Enum.Font.GothamBold
        userLbl.TextSize = 11
        userLbl.TextXAlignment = Enum.TextXAlignment.Left
        userLbl.TextTruncate = Enum.TextTruncate.AtEnd

        local metaLbl = Instance.new("TextLabel", infoWrap)
        metaLbl.Size = UDim2.new(1, 0, 0, 12)
        metaLbl.Position = UDim2.new(0, 0, 0, 14)
        metaLbl.BackgroundTransparency = 1
        metaLbl.Text = string.format("[%s] • ID #%s", acc.DeviceType, acc.ShortId)
        metaLbl.TextColor3 = acc.DeviceType == "Mobile" and Color3.fromRGB(180, 145, 255) or Color3.fromRGB(115, 185, 255)
        metaLbl.Font = Enum.Font.GothamMedium
        metaLbl.TextSize = 9
        metaLbl.TextXAlignment = Enum.TextXAlignment.Left

        local dropBtn = Instance.new("TextButton", header)
        dropBtn.Size = UDim2.new(0, 88, 0, 22)
        dropBtn.Position = UDim2.new(1, -88, 0.5, -11)
        dropBtn.BackgroundColor3 = #assignedList > 0 and ACCENT or Color3.fromRGB(45, 45, 56)
        dropBtn.TextColor3 = Color3.new(1, 1, 1)
        dropBtn.Font = Enum.Font.GothamBold
        dropBtn.TextSize = 10
        dropBtn.AutoButtonColor = false
        corner(dropBtn, 7)

        local function updateDropLabel()
            local arrow = expandedAccounts[accName] and "▴" or "▾"
            dropBtn.Text = string.format("Script (%d) %s", #assignedList, arrow)
            dropBtn.BackgroundColor3 = #assignedList > 0 and ACCENT or Color3.fromRGB(45, 45, 56)
        end
        updateDropLabel()

        -- Cảnh báo nếu có file .lua thủ công ưu tiên
        if manualLua then
            local manualLbl = Instance.new("TextLabel", card)
            manualLbl.LayoutOrder = 2
            manualLbl.Size = UDim2.new(1, 0, 0, 14)
            manualLbl.BackgroundTransparency = 1
            manualLbl.Text = "⚡ Ưu tiên file thủ công: " .. safeBaseName(manualLua)
            manualLbl.TextColor3 = Color3.fromRGB(255, 200, 80)
            manualLbl.Font = Enum.Font.GothamMedium
            manualLbl.TextSize = 9
            manualLbl.TextXAlignment = Enum.TextXAlignment.Left
        end

        -- Dropdown chọn nhiều script (Multi-Select)
        local dropBody = Instance.new("Frame", card)
        dropBody.LayoutOrder = 3
        dropBody.Size = UDim2.new(1, 0, 0, 0)
        dropBody.AutomaticSize = Enum.AutomaticSize.Y
        dropBody.BackgroundColor3 = INPUT_BG
        dropBody.Visible = expandedAccounts[accName] == true
        corner(dropBody, 8)
        stroke(dropBody, 1, 0.92)

        local dropLayout = Instance.new("UIListLayout", dropBody)
        dropLayout.SortOrder = Enum.SortOrder.LayoutOrder
        dropLayout.Padding = UDim.new(0, 3)

        local dropPad = Instance.new("UIPadding", dropBody)
        dropPad.PaddingTop, dropPad.PaddingBottom = UDim.new(0, 5), UDim.new(0, 5)
        dropPad.PaddingLeft, dropPad.PaddingRight = UDim.new(0, 6), UDim.new(0, 6)

        local function syncAndSave()
            assignedList = {}
            for _, sItem in ipairs(savedScripts) do
                if assignedMap[sItem.Name] then
                    table.insert(assignedList, sItem.Name)
                end
            end
            saveAccountAssigned(accName, assignedList)
            updateDropLabel()
        end

        if #savedScripts == 0 then
            local noScr = Instance.new("TextLabel", dropBody)
            noScr.Size = UDim2.new(1, 0, 0, 20)
            noScr.BackgroundTransparency = 1
            noScr.Text = "Chưa có script nào ở tab Main."
            noScr.TextColor3 = Color3.fromRGB(130, 130, 145)
            noScr.Font = Enum.Font.Gotham
            noScr.TextSize = 10
        else
            for sIdx, sItem in ipairs(savedScripts) do
                local rowBtn = Instance.new("TextButton", dropBody)
                rowBtn.LayoutOrder = sIdx
                rowBtn.Size = UDim2.new(1, 0, 0, 22)
                rowBtn.BackgroundColor3 = assignedMap[sItem.Name] and Color3.fromRGB(32, 48, 72) or Color3.fromRGB(22, 22, 28)
                rowBtn.Text = ""
                rowBtn.AutoButtonColor = false
                corner(rowBtn, 6)

                local checkBox = Instance.new("TextLabel", rowBtn)
                checkBox.Size = UDim2.new(0, 16, 0, 16)
                checkBox.Position = UDim2.new(0, 4, 0.5, -8)
                checkBox.BackgroundColor3 = assignedMap[sItem.Name] and Color3.fromRGB(46, 204, 113) or Color3.fromRGB(40, 40, 50)
                checkBox.Text = assignedMap[sItem.Name] and "✓" or ""
                checkBox.TextColor3 = Color3.new(1, 1, 1)
                checkBox.Font = Enum.Font.GothamBold
                checkBox.TextSize = 10
                corner(checkBox, 4)

                local sLbl = Instance.new("TextLabel", rowBtn)
                sLbl.Size = UDim2.new(1, -28, 1, 0)
                sLbl.Position = UDim2.new(0, 24, 0, 0)
                sLbl.BackgroundTransparency = 1
                sLbl.Text = sItem.Name
                sLbl.TextColor3 = Color3.fromRGB(235, 235, 245)
                sLbl.Font = Enum.Font.GothamMedium
                sLbl.TextSize = 10
                sLbl.TextXAlignment = Enum.TextXAlignment.Left
                sLbl.TextTruncate = Enum.TextTruncate.AtEnd

                trackConn(rowBtn.MouseButton1Click:Connect(function()
                    assignedMap[sItem.Name] = not assignedMap[sItem.Name]
                    local on = assignedMap[sItem.Name] == true
                    checkBox.Text = on and "✓" or ""
                    checkBox.BackgroundColor3 = on and Color3.fromRGB(46, 204, 113) or Color3.fromRGB(40, 40, 50)
                    rowBtn.BackgroundColor3 = on and Color3.fromRGB(32, 48, 72) or Color3.fromRGB(22, 22, 28)
                    -- Lưu cấu hình ngay khi tích chọn
                    syncAndSave()
                end))
            end

            -- Hàng nút Lưu cấu hình & Bỏ chọn hết
            local actionRow = Instance.new("Frame", dropBody)
            actionRow.LayoutOrder = 999
            actionRow.Size = UDim2.new(1, 0, 0, 22)
            actionRow.BackgroundTransparency = 1

            local saveBtn = Instance.new("TextButton", actionRow)
            saveBtn.Size = UDim2.new(0.58, -2, 1, 0)
            saveBtn.BackgroundColor3 = Color3.fromRGB(39, 174, 96)
            saveBtn.Text = "Lưu cấu hình"
            saveBtn.TextColor3 = Color3.new(1, 1, 1)
            saveBtn.Font = Enum.Font.GothamBold
            saveBtn.TextSize = 10
            saveBtn.AutoButtonColor = false
            corner(saveBtn, 6)

            local clearBtn = Instance.new("TextButton", actionRow)
            clearBtn.Size = UDim2.new(0.42, -2, 1, 0)
            clearBtn.Position = UDim2.new(0.58, 2, 0, 0)
            clearBtn.BackgroundColor3 = Color3.fromRGB(65, 65, 78)
            clearBtn.Text = "Bỏ gán hết"
            clearBtn.TextColor3 = Color3.fromRGB(235, 235, 245)
            clearBtn.Font = Enum.Font.GothamBold
            clearBtn.TextSize = 10
            clearBtn.AutoButtonColor = false
            corner(clearBtn, 6)

            trackConn(saveBtn.MouseButton1Click:Connect(function()
                syncAndSave()
                saveBtn.Text = "✓ Đã lưu!"
                trackThread(task.delay(1.2, function()
                    if not isKilled and saveBtn and saveBtn.Parent then
                        saveBtn.Text = "Lưu cấu hình"
                    end
                end))
            end))

            trackConn(clearBtn.MouseButton1Click:Connect(function()
                table.clear(assignedMap)
                syncAndSave()
                refreshAccountList(true)
            end))
        end

        trackConn(dropBtn.MouseButton1Click:Connect(function()
            expandedAccounts[accName] = not expandedAccounts[accName]
            dropBody.Visible = expandedAccounts[accName] == true
            updateDropLabel()
        end))
    end
end

trackConn(refreshAccBtn.MouseButton1Click:Connect(function()
    writeMyHeartbeat()
    refreshAccountList(true)
end))

-- ----------------------------------------------------------------------------
-- TAB 3: KILL UI (BỘ ĐẾM NGƯỢC & HỦY TIẾN TRÌNH)
-- ----------------------------------------------------------------------------
local killSeconds = math.max(0, math.floor(tonumber(ENV.KillUI) or 0))
local autoKillEnabled = killSeconds > 0
local remainingTime = killSeconds

local toggleCard = Instance.new("Frame", killPage)
toggleCard.LayoutOrder = 1
toggleCard.Size = UDim2.new(1, 0, 0, 44)
toggleCard.BackgroundColor3 = CARD_BG
corner(toggleCard, 11)
stroke(toggleCard, 1, 0.9)

local killTitleLbl = Instance.new("TextLabel", toggleCard)
killTitleLbl.Size = UDim2.new(1, -66, 0, 18)
killTitleLbl.Position = UDim2.new(0, 10, 0, 5)
killTitleLbl.BackgroundTransparency = 1
killTitleLbl.Text = "Auto Kill UI"
killTitleLbl.TextColor3 = Color3.fromRGB(240, 240, 250)
killTitleLbl.Font = Enum.Font.GothamBold
killTitleLbl.TextSize = 12
killTitleLbl.TextXAlignment = Enum.TextXAlignment.Left

local killStatusLbl = Instance.new("TextLabel", toggleCard)
killStatusLbl.Size = UDim2.new(1, -66, 0, 16)
killStatusLbl.Position = UDim2.new(0, 10, 0, 23)
killStatusLbl.BackgroundTransparency = 1
killStatusLbl.Text = ""
killStatusLbl.TextColor3 = Color3.fromRGB(255, 200, 80)
killStatusLbl.Font = Enum.Font.GothamMedium
killStatusLbl.TextSize = 10
killStatusLbl.TextXAlignment = Enum.TextXAlignment.Left

-- Nút gạt Toggle Switch mượt
local switchBtn = Instance.new("TextButton", toggleCard)
switchBtn.Size = UDim2.new(0, 44, 0, 22)
switchBtn.Position = UDim2.new(1, -54, 0.5, -11)
switchBtn.BackgroundColor3 = autoKillEnabled and Color3.fromRGB(46, 204, 113) or Color3.fromRGB(65, 65, 78)
switchBtn.Text = ""
switchBtn.AutoButtonColor = false
corner(switchBtn, 11)

local switchKnob = Instance.new("Frame", switchBtn)
switchKnob.Size = UDim2.new(0, 18, 0, 18)
switchKnob.Position = autoKillEnabled and UDim2.new(1, -20, 0.5, -9) or UDim2.new(0, 2, 0.5, -9)
switchKnob.BackgroundColor3 = Color3.new(1, 1, 1)
corner(switchKnob, 9)

-- Ô chỉnh nhanh thời gian (giây)
local timeCard = Instance.new("Frame", killPage)
timeCard.LayoutOrder = 2
timeCard.Size = UDim2.new(1, 0, 0, 34)
timeCard.BackgroundColor3 = CARD_BG
corner(timeCard, 11)
stroke(timeCard, 1, 0.9)

local timeLbl = Instance.new("TextLabel", timeCard)
timeLbl.Size = UDim2.new(1, -134, 1, 0)
timeLbl.Position = UDim2.new(0, 10, 0, 0)
timeLbl.BackgroundTransparency = 1
timeLbl.Text = "Thời gian đếm ngược (giây):"
timeLbl.TextColor3 = Color3.fromRGB(215, 215, 228)
timeLbl.Font = Enum.Font.GothamMedium
timeLbl.TextSize = 11
timeLbl.TextXAlignment = Enum.TextXAlignment.Left

local timeInput = Instance.new("TextBox", timeCard)
timeInput.Size = UDim2.new(0, 50, 0, 22)
timeInput.Position = UDim2.new(1, -120, 0.5, -11)
timeInput.BackgroundColor3 = INPUT_BG
timeInput.Text = tostring(killSeconds > 0 and killSeconds or 10)
timeInput.TextColor3 = Color3.new(1, 1, 1)
timeInput.Font = Enum.Font.GothamBold
timeInput.TextSize = 11
timeInput.ClearTextOnFocus = false
corner(timeInput, 6)
stroke(timeInput, 1, 0.88)

local applyTimeBtn = Instance.new("TextButton", timeCard)
applyTimeBtn.Size = UDim2.new(0, 60, 0, 22)
applyTimeBtn.Position = UDim2.new(1, -66, 0.5, -11)
applyTimeBtn.BackgroundColor3 = ACCENT
applyTimeBtn.Text = "Áp dụng"
applyTimeBtn.TextColor3 = Color3.new(1, 1, 1)
applyTimeBtn.Font = Enum.Font.GothamBold
applyTimeBtn.TextSize = 10
applyTimeBtn.AutoButtonColor = false
corner(applyTimeBtn, 6)

-- Nút Deep Kill thủ công
local killNowBtn = Instance.new("TextButton", killPage)
killNowBtn.LayoutOrder = 3
killNowBtn.Size = UDim2.new(1, 0, 0, 30)
killNowBtn.BackgroundColor3 = Color3.fromRGB(215, 70, 75)
killNowBtn.Text = "Hủy UI & Dọn bộ nhớ ngay (Deep Kill)"
killNowBtn.TextColor3 = Color3.new(1, 1, 1)
killNowBtn.Font = Enum.Font.GothamBold
killNowBtn.TextSize = 11
killNowBtn.AutoButtonColor = false
corner(killNowBtn, 10)

local function updateSwitchVisual()
    tween(switchBtn, {
        BackgroundColor3 = autoKillEnabled and Color3.fromRGB(46, 204, 113) or Color3.fromRGB(65, 65, 78)
    }, 0.2, Enum.EasingStyle.Quad)
    tween(switchKnob, {
        Position = autoKillEnabled and UDim2.new(1, -20, 0.5, -9) or UDim2.new(0, 2, 0.5, -9)
    }, 0.2, Enum.EasingStyle.Quad)
end

local function updateKillStatusText(customText)
    if customText then
        killStatusLbl.Text = customText
        killStatusLbl.TextColor3 = Color3.fromRGB(120, 200, 255)
        return
    end
    if autoKillEnabled then
        killStatusLbl.Text = string.format("Tự động tắt sau: %ds...", remainingTime)
        killStatusLbl.TextColor3 = Color3.fromRGB(255, 200, 80)
    else
        killStatusLbl.Text = "Đang TẮT • Giữ giao diện hoạt động"
        killStatusLbl.TextColor3 = Color3.fromRGB(150, 150, 165)
    end
end

-- Bộ đếm ngược Event-driven bằng task.delay đệ quy (KHÔNG dùng while true do)
local function startCountdown(sec)
    stopCountdown()
    if isKilled or not autoKillEnabled then
        updateKillStatusText()
        return
    end
    remainingTime = math.max(0, math.floor(tonumber(sec) or killSeconds))
    if remainingTime <= 0 then
        DeepKill(false)
        return
    end
    updateKillStatusText()

    local function step()
        if isKilled or not autoKillEnabled then
            countdownThread = nil
            return
        end
        remainingTime -= 1
        updateKillStatusText()
        if remainingTime <= 0 then
            countdownThread = nil
            DeepKill(false)
        else
            countdownThread = task.delay(1, step)
        end
    end
    countdownThread = task.delay(1, step)
end

trackConn(switchBtn.MouseButton1Click:Connect(function()
    autoKillEnabled = not autoKillEnabled
    updateSwitchVisual()
    if autoKillEnabled then
        local parsed = math.max(1, math.floor(tonumber(timeInput.Text) or killSeconds or 10))
        killSeconds = parsed
        ENV.KillUI = parsed
        timeInput.Text = tostring(parsed)
        startCountdown(killSeconds)
    else
        stopCountdown()
        updateKillStatusText()
    end
end))

trackConn(applyTimeBtn.MouseButton1Click:Connect(function()
    local val = tonumber(timeInput.Text)
    if not val or val < 0 then
        timeInput.Text = tostring(killSeconds)
        return
    end
    killSeconds = math.floor(val)
    ENV.KillUI = killSeconds
    timeInput.Text = tostring(killSeconds)
    if killSeconds == 0 then
        autoKillEnabled = false
        stopCountdown()
        updateSwitchVisual()
        updateKillStatusText()
    elseif autoKillEnabled then
        startCountdown(killSeconds)
    else
        updateKillStatusText()
    end
end))

trackConn(killNowBtn.MouseButton1Click:Connect(function()
    showPrompt(true)
end))

-- ============================================================================
-- 9. SỰ KIỆN NÚT BẤM UI GỐC (GIỮ NGUYÊN & KẾT NỐI DEEP KILL)
-- ============================================================================
local function getTargetSize()
    return isMini and miniSz or (isMax and maxSz or savedSz)
end

local function toggleUI(state)
    isOpen = state
    if isOpen then
        main.Visible = true
        tween(main, {Size = getTargetSize()}, 0.45)
    else
        tween(main, {Size = UDim2.new(0, 0, 0, 0)}, 0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        trackThread(task.delay(0.3, function()
            if not isKilled and not isOpen and main then
                main.Visible = false
            end
        end))
    end
end

drag(menuBtn, function()
    tween(menuBtn, {Size = UDim2.new(0, bSz - 8, 0, bSz - 8)}, 0.1, Enum.EasingStyle.Quad)
    trackThread(task.delay(0.1, function()
        if not isKilled and menuBtn then
            tween(menuBtn, {Size = UDim2.new(0, bSz, 0, bSz)}, 0.3)
        end
    end))
    toggleUI(not isOpen)
end)

trackConn(miniB.MouseButton1Click:Connect(function()
    isMini = not isMini
    if isMini then
        isMax = false
        content.Visible, rszBtn.Visible = false, false
        tween(mainCorner, {CornerRadius = UDim.new(0, 22)}, 0.35)
        tween(main, {Size = miniSz}, 0.45)
    else
        content.Visible, rszBtn.Visible = true, true
        tween(mainCorner, {CornerRadius = UDim.new(0, 28)}, 0.35)
        tween(main, {Size = savedSz}, 0.45)
    end
end))

trackConn(maxB.MouseButton1Click:Connect(function()
    isMini, isMax = false, not isMax
    content.Visible, rszBtn.Visible = true, true
    tween(mainCorner, {CornerRadius = UDim.new(0, 28)}, 0.35)
    tween(main, {Size = getTargetSize()}, 0.45)
end))

trackConn(clsB.MouseButton1Click:Connect(function() showPrompt(true) end))
trackConn(noB.MouseButton1Click:Connect(function() showPrompt(false) end))
trackConn(yesB.MouseButton1Click:Connect(function()
    DeepKill(false)
end))

-- ============================================================================
-- 10. ĐỒNG BỘ HEARTBEAT EVENT-DRIVEN & AUTO-EXECUTE KHỞI CHẠY
-- ============================================================================
local function runLuaSource(source, chunkName)
    if type(source) ~= "string" or source == "" then return false end
    local okLoad, fn, err = pcall(loadstring, source, chunkName)
    if not okLoad or type(fn) ~= "function" then
        warn("[DynamicHub] Lỗi biên dịch " .. tostring(chunkName) .. ": " .. tostring(err or fn))
        return false
    end
    task.spawn(function()
        local okRun, runErr = pcall(fn)
        if not okRun then
            warn("[DynamicHub] Lỗi thực thi " .. tostring(chunkName) .. ": " .. tostring(runErr))
        end
    end)
    return true
end

local function executeAssignedForCurrentAccount()
    if not HAS_FS then return false, true end

    -- Ưu tiên 1: File thủ công vudepzai/<Username>.lua
    local manualPath = getManualLuaPath(MY_NAME)
    if manualPath then
        updateKillStatusText("Đang chạy file thủ công...")
        if type(loadfile) == "function" then
            local okLoad, fn = pcall(loadfile, manualPath)
            if okLoad and type(fn) == "function" then
                task.spawn(function()
                    local okRun, err = pcall(fn)
                    if not okRun then
                        warn("[DynamicHub] Lỗi chạy " .. manualPath .. ": " .. tostring(err))
                    end
                end)
                task.wait(0.1)
                return true, true
            end
        end
        local src = safeRead(manualPath)
        if src then
            runLuaSource(src, safeBaseName(manualPath))
            task.wait(0.1)
            return true, true
        end
    end

    -- Ưu tiên 2: File cấu hình vudepzai/<Username>.json
    local assignedList, _, autoKillFlag = readAccountAssigned(MY_NAME)
    if #assignedList > 0 then
        updateKillStatusText(string.format("Đang khởi chạy %d script...", #assignedList))
        for _, scriptName in ipairs(assignedList) do
            if isKilled then break end
            local src = safeRead(SCRIPTS_DIR .. "/" .. scriptName)
            if src then
                runLuaSource(src, scriptName)
                task.wait(0.1) -- Đảm bảo thứ tự khởi chạy mà không bị treo bởi script lặp vô hạn
            end
        end
        return true, autoKillFlag
    end

    return false, false
end

-- Khởi tạo dữ liệu ban đầu
ensureFolders()
writeMyHeartbeat()
switchTab("Main")
refreshSavedScriptsUI()
refreshAccountList(true)
updateSwitchVisual()
updateKillStatusText()

-- Đồng bộ Heartbeat mỗi 2.5 giây bằng sự kiện RunService.Heartbeat (không dùng while true do)
local lastSyncClock = os.clock()
trackConn(RunService.Heartbeat:Connect(function()
    if isKilled then return end
    local now = os.clock()
    if now - lastSyncClock < 2.5 then return end
    lastSyncClock = now
    writeMyHeartbeat()
    if activeTab == "Account" then
        refreshAccountList(false)
    end
end))

-- Luồng khởi chạy Auto-Execute & kích hoạt đếm ngược Kill UI
trackThread(task.spawn(function()
    local hadAssigned, shouldAutoKill = executeAssignedForCurrentAccount()
    if isKilled then return end

    if hadAssigned then
        if shouldAutoKill and autoKillEnabled then
            startCountdown(killSeconds)
        elseif shouldAutoKill and killSeconds <= 0 then
            -- Nếu cấu hình AutoKillAfterRun = true nhưng KillUI = 0, giữ nguyên trạng thái người dùng đặt
            updateKillStatusText("Đã chạy xong script gán")
        else
            updateKillStatusText()
        end
    else
        -- Chưa gán script: mở UI bình thường, chạy đếm ngược nếu KillUI > 0 (có thể gạt tắt ngay ở tab Kill UI)
        if autoKillEnabled then
            startCountdown(killSeconds)
        else
            updateKillStatusText()
        end
    end
end))
