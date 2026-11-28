-- ╔══════════════════════════════════════════════════════════════════╗
-- ║           UNIONSAL SCRIPT HUB — Deep Fish (PlaceId: 132239307080610) ║
-- ║   Complete Automation Suite • ReplicatedStorage.Shared.Events (WARP) ║
-- ║   • Dual Auto Fish (Legit Native 100% Perfect & Instant Silent)      ║
-- ║   • Remote Auto Sell All (Direct Warp Invoke: 5, "Fish", nil)        ║
-- ║   • Instant Teleport Menu (All Islands & NPCs + Proximity Trigger)   ║
-- ║   • Auto Buy Rod & Bait • Auto Claim Rewards (Daily, Streak, Gift)   ║
-- ║   • Standalone Engine: Runs alone in executor OR via main.lua         ║
-- ╚══════════════════════════════════════════════════════════════════╝

getgenv()._UNIONSAL_CHILD_LOADED = true
getgenv()._NEMESIS_CHILD_LOADED = true

local SCRIPT_BASE_URL = "https://raw.githubusercontent.com/hendrawansuinto571-glitch/script/main/"

-- ══════════════════════════════════════════════════════════════════
-- 1. ROBLOX CORE SERVICES
-- ══════════════════════════════════════════════════════════════════
local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local TweenService      = game:GetService("TweenService")
local UserInputService  = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CoreGui           = game:GetService("CoreGui")
local VirtualUser       = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer

local function getCharacter()
    return LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
end

local function getHumanoid()
    local char = LocalPlayer.Character
    return char and char:FindFirstChildOfClass("Humanoid")
end

local function getRootPart()
    local char = LocalPlayer.Character
    return char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso"))
end

-- ══════════════════════════════════════════════════════════════════
-- 2. DIRECT REMOTE RESOLVER (berdasarkan recon, bukan WARP)
-- ══════════════════════════════════════════════════════════════════
local RE, RF = {}, {}
local function scanRemotes()
    local ev = ReplicatedStorage:FindFirstChild("Events")
    if not ev then return end
    local re = ev:FindFirstChild("RemoteEvents")
    if re then for _,o in ipairs(re:GetChildren()) do
        if o:IsA("RemoteEvent") then RE[o.Name] = o end
    end end
    local rf = ev:FindFirstChild("RemoteFunctions")
    if rf then for _,o in ipairs(rf:GetChildren()) do
        if o:IsA("RemoteFunction") then RF[o.Name] = o end
    end end
end
scanRemotes()

local function fireRE(name, ...)
    local re = RE[name] or ReplicatedStorage:FindFirstChild(name, true)
    if not re or not re:IsA("RemoteEvent") then return false end
    local ok = pcall(function(...) re:FireServer(...) end, ...)
    return ok
end

local function invokeRF(name, ...)
    local rf = RF[name] or ReplicatedStorage:FindFirstChild(name, true)
    if not rf or not rf:IsA("RemoteFunction") then return nil end
    local ok, res = pcall(function(...) return rf:InvokeServer(...) end, ...)
    return ok and res or nil
end

-- ══════════════════════════════════════════════════════════════════
-- 3. RESOLVE CLIENT GAME CONTROLLERS
-- ══════════════════════════════════════════════════════════════════
local function getControllers()
    local ps = LocalPlayer:FindFirstChild("PlayerScripts")
    local client = ps and ps:FindFirstChild("Client")
    local ctrlFolder = client and client:FindFirstChild("Controllers")
    if not ctrlFolder then return nil, nil end

    local fishingCtrl, throwCtrl = nil, nil
    pcall(function()
        local fObj = ctrlFolder:FindFirstChild("Fishing")
        if fObj and fObj:IsA("ModuleScript") then fishingCtrl = require(fObj) end
    end)
    pcall(function()
        local tcObj = ctrlFolder:FindFirstChild("ThrowCinematic")
        if tcObj and tcObj:IsA("ModuleScript") then throwCtrl = require(tcObj) end
    end)
    return fishingCtrl, throwCtrl
end

-- ══════════════════════════════════════════════════════════════════
-- 4. PRESETS & COORDINATES
-- ══════════════════════════════════════════════════════════════════
local Presets = {
    -- Islands / Major Areas
    ["Spawn Main Pier"]            = Vector3.new(-1250.0, 21.0, 150.0),
    ["World 1 -> Merchant Island"] = Vector3.new(-1744.1, 18.8, -155.5),
    ["World 1 -> FathomCove"]      = Vector3.new(-677.0, 38.7, -187.3),
    
    -- NPCs & Shops
    ["NPC_Sell (Jual Ikan)"]       = Vector3.new(-1226.8, 20.8, 144.6),
    ["NPC_Rods (Toko Pancing)"]    = Vector3.new(-1277.1, 20.5, 152.0),
    ["NPC_Baits (Toko Umpan)"]     = Vector3.new(-1180.9, 27.9, 137.3),
    ["NPC_Upgrades (Upgrade)"]     = Vector3.new(-1256.6, 22.8, 159.9),
    ["Rekin (Special NPC)"]        = Vector3.new(-1326.3, 18.6, 164.7),
    ["NPC_Harvest (Harvest)"]      = Vector3.new(-1174.9, 21.7, 29.6),
    ["NPC_Boat (Dock 1)"]          = Vector3.new(-1410.0, 20.2, 87.2),
    ["NPC_Offline (Offline Net)"]  = Vector3.new(-1191.4, 20.5, 99.5),
    ["NPC_Boat (Merchant Island)"] = Vector3.new(-1705.1, 20.2, -173.5),
    ["NPC_Fathom (Fathom Cove)"]   = Vector3.new(-681.3, 21.2, -284.6),
}

local BaitList = {
    "Worm", "Bread", "Shrimp", "Squid", "Golden Worm", "Magnet Bait",
    "Glow Bait", "Enchanted Bait", "Deep Sea Squid", "Shadow Bait"
}

local RodList = {
    "Starter Rod", "Bamboo Rod", "Fiberglass Rod", "Carbon Rod",
    "Pro Angler Rod", "Deep Sea Rod", "Abyssal Rod", "Golden Rod"
}

-- ══════════════════════════════════════════════════════════════════
-- 5. STATE SYSTEM
-- ══════════════════════════════════════════════════════════════════
local State = {
    -- Auto Fishing
    AutoFish            = false,
    FishMode            = "Legit",     -- "Legit" (Aman / 100% Perfect) or "Instant" (Fast Farm)
    InstantCatchDelay   = 0.35,
    CastPower           = 0.85,
    EquipRodAuto        = true,

    -- Auto Sell
    AutoSell            = false,
    AutoSellInterval    = 15,
    AutoSellOnCount     = 8,
    LastSellTime        = 0,
    TotalSoldCoins      = 0,

    -- Teleport
    SelectedLocation    = "Spawn Main Pier",

    -- Auto Buy
    SelectedBait        = "Worm",
    BaitBuyAmount       = 10,
    AutoBuyBait         = false,
    SelectedRod         = "Starter Rod",

    -- Rewards
    AutoClaimRewards    = false,

    -- Player & Utility
    WalkSpeed           = 16,
    JumpPower           = 50,
    Noclip              = false,
    WaterFloat          = false,
    AntiAFK             = true,

    -- Stats tracking
    FishCaughtCount     = 0,
    StatusParagraph     = nil,
    StatsParagraph      = nil,
}

local LogBuffer = {}
local function logMessage(msg)
    local line = string.format("[%s] %s", os.date("%H:%M:%S"), tostring(msg))
    print("[DeepFish] " .. line)
    table.insert(LogBuffer, 1, line)
    while #LogBuffer > 12 do
        table.remove(LogBuffer)
    end
    if State.StatusParagraph and State.StatusParagraph.Set then
        pcall(function()
            State.StatusParagraph:Set({
                Title = "Console / Activity Log",
                Content = table.concat(LogBuffer, "\n")
            })
        end)
    end
end

-- ══════════════════════════════════════════════════════════════════
-- 6. STANDALONE ZERO-DEPENDENCY GLASSMORPHIC UI ENGINE
--    (Used if main.lua / UnionsalHub is not loaded in executor)
-- ══════════════════════════════════════════════════════════════════
local StandaloneUIEngine = {}
do
    local THEME = {
        BgMain       = Color3.fromRGB(15, 12, 22),
        BgSidebar    = Color3.fromRGB(12, 10, 18),
        BgCard       = Color3.fromRGB(22, 17, 34),
        Stroke       = Color3.fromRGB(44, 36, 62),
        StrokeLight  = Color3.fromRGB(65, 52, 90),
        AccentPurple = Color3.fromRGB(135, 65, 235),
        AccentNeon   = Color3.fromRGB(175, 110, 255),
        TextWhite    = Color3.fromRGB(255, 255, 255),
        TextSec      = Color3.fromRGB(165, 155, 185),
        TextMuted    = Color3.fromRGB(110, 100, 135),
    }

    local function createCorner(r, p)
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, r)
        c.Parent = p
        return c
    end

    local function createStroke(col, th, p)
        local s = Instance.new("UIStroke")
        s.Color = col
        s.Thickness = th or 1
        s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        s.Parent = p
        return s
    end

    function StandaloneUIEngine:CreateWindow(cfg)
        cfg = cfg or {}
        local existingGui = CoreGui:FindFirstChild("Unionsal_DeepFish_Gui")
        if existingGui then existingGui:Destroy() end

        local ScreenGui = Instance.new("ScreenGui")
        ScreenGui.Name = "Unionsal_DeepFish_Gui"
        ScreenGui.ResetOnSpawn = false
        pcall(function() if syn and syn.protect_gui then syn.protect_gui(ScreenGui) end end)
        ScreenGui.Parent = CoreGui

        local MainFrame = Instance.new("Frame")
        MainFrame.Name = "MainFrame"
        MainFrame.Size = UDim2.new(0, 680, 0, 440)
        MainFrame.Position = UDim2.new(0.5, -340, 0.5, -220)
        MainFrame.BackgroundColor3 = THEME.BgMain
        MainFrame.BorderSizePixel = 0
        MainFrame.ClipsDescendants = true
        MainFrame.Parent = ScreenGui
        createCorner(10, MainFrame)
        createStroke(THEME.Stroke, 1, MainFrame)

        -- Draggable Window
        local dragging, dragInput, dragStart, startPos
        MainFrame.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                dragStart = input.Position
                startPos = MainFrame.Position
                input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End then dragging = false end
                end)
            end
        end)
        MainFrame.InputChanged:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
                dragInput = input
            end
        end)
        UserInputService.InputChanged:Connect(function(input)
            if input == dragInput and dragging then
                local delta = input.Position - dragStart
                MainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
            end
        end)

        -- Topbar
        local Topbar = Instance.new("Frame")
        Topbar.Size = UDim2.new(1, 0, 0, 42)
        Topbar.BackgroundColor3 = THEME.BgSidebar
        Topbar.BorderSizePixel = 0
        Topbar.Parent = MainFrame
        createCorner(10, Topbar)

        local TopTitle = Instance.new("TextLabel")
        TopTitle.Size = UDim2.new(0, 300, 1, 0)
        TopTitle.Position = UDim2.new(0, 14, 0, 0)
        TopTitle.BackgroundTransparency = 1
        TopTitle.Font = Enum.Font.GothamBold
        TopTitle.TextSize = 13
        TopTitle.TextColor3 = THEME.TextWhite
        TopTitle.TextXAlignment = Enum.TextXAlignment.Left
        TopTitle.Text = "unionsal <font color='#AF6EFF'>• Deep Fish</font> <font color='#6E6487'>v1.5</font>"
        TopTitle.RichText = true
        TopTitle.Parent = Topbar

        local CloseBtn = Instance.new("TextButton")
        CloseBtn.Size = UDim2.new(0, 28, 0, 28)
        CloseBtn.Position = UDim2.new(1, -34, 0, 7)
        CloseBtn.BackgroundColor3 = THEME.BgCard
        CloseBtn.Font = Enum.Font.GothamBold
        CloseBtn.Text = "×"
        CloseBtn.TextSize = 18
        CloseBtn.TextColor3 = THEME.TextSec
        CloseBtn.Parent = Topbar
        createCorner(6, CloseBtn)
        CloseBtn.MouseButton1Click:Connect(function() ScreenGui:Destroy() end)

        local Sidebar = Instance.new("ScrollingFrame")
        Sidebar.Size = UDim2.new(0, 160, 1, -48)
        Sidebar.Position = UDim2.new(0, 6, 0, 45)
        Sidebar.BackgroundColor3 = THEME.BgSidebar
        Sidebar.BorderSizePixel = 0
        Sidebar.ScrollBarThickness = 2
        Sidebar.Parent = MainFrame
        createCorner(8, Sidebar)

        local SidebarLayout = Instance.new("UIListLayout")
        SidebarLayout.Padding = UDim.new(0, 4)
        SidebarLayout.Parent = Sidebar

        local Container = Instance.new("Frame")
        Container.Size = UDim2.new(1, -178, 1, -48)
        Container.Position = UDim2.new(0, 172, 0, 45)
        Container.BackgroundColor3 = THEME.BgMain
        Container.BorderSizePixel = 0
        Container.Parent = MainFrame
        createCorner(8, Container)

        local Tabs = {}
        local WindowObj = {}

        function WindowObj:Notify(notifCfg)
            logMessage("[Notify] " .. tostring(notifCfg.Title or "") .. ": " .. tostring(notifCfg.Content or ""))
        end

        function WindowObj:CreateTab(name, icon, category)
            local TabBtn = Instance.new("TextButton")
            TabBtn.Size = UDim2.new(1, -12, 0, 32)
            TabBtn.BackgroundColor3 = THEME.BgCard
            TabBtn.BackgroundTransparency = 0.5
            TabBtn.Font = Enum.Font.GothamMedium
            TabBtn.Text = "  " .. name
            TabBtn.TextSize = 11
            TabBtn.TextColor3 = THEME.TextSec
            TabBtn.TextXAlignment = Enum.TextXAlignment.Left
            TabBtn.Parent = Sidebar
            createCorner(6, TabBtn)

            local TabPage = Instance.new("ScrollingFrame")
            TabPage.Size = UDim2.new(1, 0, 1, 0)
            TabPage.BackgroundTransparency = 1
            TabPage.ScrollBarThickness = 3
            TabPage.Visible = false
            TabPage.Parent = Container

            local PageLayout = Instance.new("UIListLayout")
            PageLayout.Padding = UDim.new(0, 6)
            PageLayout.Parent = TabPage

            local PagePad = Instance.new("UIPadding")
            PagePad.PaddingTop = UDim.new(0, 4)
            PagePad.PaddingLeft = UDim.new(0, 4)
            PagePad.PaddingRight = UDim.new(0, 8)
            PagePad.PaddingBottom = UDim.new(0, 8)
            PagePad.Parent = TabPage

            PageLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
                TabPage.CanvasSize = UDim2.new(0, 0, 0, PageLayout.AbsoluteContentSize.Y + 20)
            end)

            local function selectTab()
                for _, t in pairs(Tabs) do
                    t.Page.Visible = false
                    t.Btn.BackgroundColor3 = THEME.BgCard
                    t.Btn.TextColor3 = THEME.TextSec
                    t.Btn.BackgroundTransparency = 0.5
                end
                TabPage.Visible = true
                TabBtn.BackgroundColor3 = THEME.AccentPurple
                TabBtn.TextColor3 = THEME.TextWhite
                TabBtn.BackgroundTransparency = 0
            end

            TabBtn.MouseButton1Click:Connect(selectTab)
            local TabObj = { Btn = TabBtn, Page = TabPage }

            function TabObj:CreateSection(secName)
                local SecLabel = Instance.new("TextLabel")
                SecLabel.Size = UDim2.new(1, 0, 0, 24)
                SecLabel.BackgroundTransparency = 1
                SecLabel.Font = Enum.Font.GothamBold
                SecLabel.Text = secName:upper()
                SecLabel.TextSize = 10
                SecLabel.TextColor3 = THEME.AccentNeon
                SecLabel.TextXAlignment = Enum.TextXAlignment.Left
                SecLabel.Parent = TabPage
            end

            function TabObj:CreateParagraph(pCfg)
                pCfg = pCfg or {}
                local Card = Instance.new("Frame")
                Card.Size = UDim2.new(1, 0, 0, 56)
                Card.BackgroundColor3 = THEME.BgCard
                Card.Parent = TabPage
                createCorner(6, Card)

                local Title = Instance.new("TextLabel")
                Title.Size = UDim2.new(1, -16, 0, 18)
                Title.Position = UDim2.new(0, 8, 0, 6)
                Title.BackgroundTransparency = 1
                Title.Font = Enum.Font.GothamBold
                Title.Text = pCfg.Title or "Info"
                Title.TextSize = 12
                Title.TextColor3 = THEME.TextWhite
                Title.TextXAlignment = Enum.TextXAlignment.Left
                Title.Parent = Card

                local Content = Instance.new("TextLabel")
                Content.Size = UDim2.new(1, -16, 0, 26)
                Content.Position = UDim2.new(0, 8, 0, 24)
                Content.BackgroundTransparency = 1
                Content.Font = Enum.Font.Gotham
                Content.Text = pCfg.Content or ""
                Content.TextSize = 11
                Content.TextColor3 = THEME.TextSec
                Content.TextWrapped = true
                Content.TextXAlignment = Enum.TextXAlignment.Left
                Content.Parent = Card

                local PObj = {}
                function PObj:Set(newCfg)
                    if newCfg.Title then Title.Text = newCfg.Title end
                    if newCfg.Content then
                        Content.Text = newCfg.Content
                        local textHeight = string.len(newCfg.Content) > 60 and 42 or 26
                        Card.Size = UDim2.new(1, 0, 0, 24 + textHeight + 8)
                        Content.Size = UDim2.new(1, -16, 0, textHeight)
                    end
                end
                return PObj
            end

            function TabObj:CreateToggle(tCfg)
                tCfg = tCfg or {}
                local val = tCfg.CurrentValue or false

                local Card = Instance.new("Frame")
                Card.Size = UDim2.new(1, 0, 0, 38)
                Card.BackgroundColor3 = THEME.BgCard
                Card.Parent = TabPage
                createCorner(6, Card)

                local Title = Instance.new("TextLabel")
                Title.Size = UDim2.new(1, -60, 1, 0)
                Title.Position = UDim2.new(0, 10, 0, 0)
                Title.BackgroundTransparency = 1
                Title.Font = Enum.Font.GothamMedium
                Title.Text = tCfg.Name or "Toggle"
                Title.TextSize = 12
                Title.TextColor3 = THEME.TextWhite
                Title.TextXAlignment = Enum.TextXAlignment.Left
                Title.Parent = Card

                local Switch = Instance.new("TextButton")
                Switch.Size = UDim2.new(0, 38, 0, 20)
                Switch.Position = UDim2.new(1, -48, 0.5, -10)
                Switch.BackgroundColor3 = val and THEME.AccentPurple or THEME.Stroke
                Switch.Text = ""
                Switch.Parent = Card
                createCorner(10, Switch)

                local Knob = Instance.new("Frame")
                Knob.Size = UDim2.new(0, 14, 0, 14)
                Knob.Position = val and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7)
                Knob.BackgroundColor3 = THEME.TextWhite
                Knob.Parent = Switch
                createCorner(7, Knob)

                local function setVal(nVal)
                    val = nVal
                    Switch.BackgroundColor3 = val and THEME.AccentPurple or THEME.Stroke
                    Knob.Position = val and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7)
                    if tCfg.Callback then pcall(tCfg.Callback, val) end
                end

                Switch.MouseButton1Click:Connect(function() setVal(not val) end)
                local ToggleObj = {}
                function ToggleObj:Set(nVal) setVal(nVal) end
                return ToggleObj
            end

            function TabObj:CreateButton(bCfg)
                bCfg = bCfg or {}
                local Btn = Instance.new("TextButton")
                Btn.Size = UDim2.new(1, 0, 0, 34)
                Btn.BackgroundColor3 = THEME.BgCard
                Btn.Font = Enum.Font.GothamMedium
                Btn.Text = bCfg.Name or "Button"
                Btn.TextSize = 12
                Btn.TextColor3 = THEME.TextWhite
                Btn.Parent = TabPage
                createCorner(6, Btn)

                Btn.MouseButton1Click:Connect(function()
                    Btn.BackgroundColor3 = THEME.AccentPurple
                    task.delay(0.15, function() Btn.BackgroundColor3 = THEME.BgCard end)
                    if bCfg.Callback then pcall(bCfg.Callback) end
                end)
            end

            function TabObj:CreateSlider(sCfg)
                sCfg = sCfg or {}
                local minVal = (sCfg.Range and sCfg.Range[1]) or 0
                local maxVal = (sCfg.Range and sCfg.Range[2]) or 100
                local inc = sCfg.Increment or 1
                local curVal = sCfg.CurrentValue or minVal

                local Card = Instance.new("Frame")
                Card.Size = UDim2.new(1, 0, 0, 48)
                Card.BackgroundColor3 = THEME.BgCard
                Card.Parent = TabPage
                createCorner(6, Card)

                local Title = Instance.new("TextLabel")
                Title.Size = UDim2.new(1, -70, 0, 20)
                Title.Position = UDim2.new(0, 10, 0, 4)
                Title.BackgroundTransparency = 1
                Title.Font = Enum.Font.GothamMedium
                Title.Text = sCfg.Name or "Slider"
                Title.TextSize = 12
                Title.TextColor3 = THEME.TextWhite
                Title.TextXAlignment = Enum.TextXAlignment.Left
                Title.Parent = Card

                local ValLabel = Instance.new("TextLabel")
                ValLabel.Size = UDim2.new(0, 50, 0, 20)
                ValLabel.Position = UDim2.new(1, -60, 0, 4)
                ValLabel.BackgroundTransparency = 1
                ValLabel.Font = Enum.Font.GothamBold
                ValLabel.Text = tostring(curVal)
                ValLabel.TextSize = 12
                ValLabel.TextColor3 = THEME.AccentNeon
                ValLabel.TextXAlignment = Enum.TextXAlignment.Right
                ValLabel.Parent = Card

                local Bar = Instance.new("Frame")
                Bar.Size = UDim2.new(1, -20, 0, 6)
                Bar.Position = UDim2.new(0, 10, 0, 32)
                Bar.BackgroundColor3 = THEME.Stroke
                Bar.Parent = Card
                createCorner(3, Bar)

                local Fill = Instance.new("Frame")
                local pct = math.clamp((curVal - minVal) / (maxVal - minVal), 0, 1)
                Fill.Size = UDim2.new(pct, 0, 1, 0)
                Fill.BackgroundColor3 = THEME.AccentPurple
                Fill.Parent = Bar
                createCorner(3, Fill)

                local sliding = false
                local function updateSlider(input)
                    local barPos = Bar.AbsolutePosition.X
                    local barWidth = Bar.AbsoluteSize.X
                    local mouseX = input.Position.X
                    local ratio = math.clamp((mouseX - barPos) / barWidth, 0, 1)
                    local val = minVal + (maxVal - minVal) * ratio
                    val = math.floor(val / inc + 0.5) * inc
                    curVal = val
                    ValLabel.Text = tostring(curVal)
                    Fill.Size = UDim2.new(math.clamp((curVal - minVal) / (maxVal - minVal), 0, 1), 0, 1, 0)
                    if sCfg.Callback then pcall(sCfg.Callback, curVal) end
                end

                Bar.InputBegan:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        sliding = true
                        updateSlider(input)
                    end
                end)
                UserInputService.InputEnded:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        sliding = false
                    end
                end)
                UserInputService.InputChanged:Connect(function(input)
                    if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                        updateSlider(input)
                    end
                end)

                local SliderObj = {}
                function SliderObj:Set(nVal)
                    curVal = math.clamp(nVal, minVal, maxVal)
                    ValLabel.Text = tostring(curVal)
                    Fill.Size = UDim2.new((curVal - minVal) / (maxVal - minVal), 0, 1, 0)
                    if sCfg.Callback then pcall(sCfg.Callback, curVal) end
                end
                return SliderObj
            end

            function TabObj:CreateDropdown(dCfg)
                dCfg = dCfg or {}
                local options = dCfg.Options or {}
                local curOpt = dCfg.CurrentOption or (options[1] or "None")

                local Card = Instance.new("Frame")
                Card.Size = UDim2.new(1, 0, 0, 40)
                Card.BackgroundColor3 = THEME.BgCard
                Card.ClipsDescendants = true
                Card.Parent = TabPage
                createCorner(6, Card)

                local Title = Instance.new("TextLabel")
                Title.Size = UDim2.new(0.5, 0, 0, 40)
                Title.Position = UDim2.new(0, 10, 0, 0)
                Title.BackgroundTransparency = 1
                Title.Font = Enum.Font.GothamMedium
                Title.Text = dCfg.Name or "Dropdown"
                Title.TextSize = 12
                Title.TextColor3 = THEME.TextWhite
                Title.TextXAlignment = Enum.TextXAlignment.Left
                Title.Parent = Card

                local MainBtn = Instance.new("TextButton")
                MainBtn.Size = UDim2.new(0.48, -10, 0, 26)
                MainBtn.Position = UDim2.new(0.52, 0, 0, 7)
                MainBtn.BackgroundColor3 = THEME.BgSidebar
                MainBtn.Font = Enum.Font.Gotham
                MainBtn.Text = tostring(curOpt) .. " ▼"
                MainBtn.TextSize = 11
                MainBtn.TextColor3 = THEME.AccentNeon
                MainBtn.Parent = Card
                createCorner(4, MainBtn)

                local ListFrame = Instance.new("ScrollingFrame")
                ListFrame.Size = UDim2.new(1, -20, 0, 100)
                ListFrame.Position = UDim2.new(0, 10, 0, 42)
                ListFrame.BackgroundTransparency = 1
                ListFrame.ScrollBarThickness = 2
                ListFrame.Parent = Card

                local ListLayout = Instance.new("UIListLayout")
                ListLayout.Padding = UDim.new(0, 2)
                ListLayout.Parent = ListFrame

                local isOpen = false
                local function toggleDropdown()
                    isOpen = not isOpen
                    if isOpen then
                        local neededH = math.min(42 + (#options * 24) + 6, 150)
                        ListFrame.Size = UDim2.new(1, -20, 0, neededH - 44)
                        ListFrame.CanvasSize = UDim2.new(0, 0, 0, #options * 24)
                        Card.Size = UDim2.new(1, 0, 0, neededH)
                        MainBtn.Text = tostring(curOpt) .. " ▲"
                    else
                        Card.Size = UDim2.new(1, 0, 0, 40)
                        MainBtn.Text = tostring(curOpt) .. " ▼"
                    end
                end

                MainBtn.MouseButton1Click:Connect(toggleDropdown)

                for _, opt in ipairs(options) do
                    local OptBtn = Instance.new("TextButton")
                    OptBtn.Size = UDim2.new(1, 0, 0, 22)
                    OptBtn.BackgroundColor3 = THEME.BgSidebar
                    OptBtn.Font = Enum.Font.Gotham
                    OptBtn.Text = tostring(opt)
                    OptBtn.TextSize = 11
                    OptBtn.TextColor3 = (opt == curOpt) and THEME.AccentNeon or THEME.TextSec
                    OptBtn.Parent = ListFrame
                    createCorner(4, OptBtn)

                    OptBtn.MouseButton1Click:Connect(function()
                        curOpt = opt
                        MainBtn.Text = tostring(curOpt) .. " ▼"
                        toggleDropdown()
                        if dCfg.Callback then pcall(dCfg.Callback, curOpt) end
                    end)
                end

                local DropdownObj = {}
                function DropdownObj:Set(nOpt)
                    curOpt = nOpt
                    MainBtn.Text = tostring(curOpt) .. " ▼"
                    if dCfg.Callback then pcall(dCfg.Callback, curOpt) end
                end
                return DropdownObj
            end

            function TabObj:CreateInput(iCfg)
                iCfg = iCfg or {}
                local Card = Instance.new("Frame")
                Card.Size = UDim2.new(1, 0, 0, 42)
                Card.BackgroundColor3 = THEME.BgCard
                Card.Parent = TabPage
                createCorner(6, Card)

                local Title = Instance.new("TextLabel")
                Title.Size = UDim2.new(0.45, 0, 1, 0)
                Title.Position = UDim2.new(0, 10, 0, 0)
                Title.BackgroundTransparency = 1
                Title.Font = Enum.Font.GothamMedium
                Title.Text = iCfg.Name or "Input"
                Title.TextSize = 12
                Title.TextColor3 = THEME.TextWhite
                Title.TextXAlignment = Enum.TextXAlignment.Left
                Title.Parent = Card

                local Box = Instance.new("TextBox")
                Box.Size = UDim2.new(0.53, -10, 0, 26)
                Box.Position = UDim2.new(0.47, 0, 0, 8)
                Box.BackgroundColor3 = THEME.BgSidebar
                Box.Font = Enum.Font.Gotham
                Box.PlaceholderText = iCfg.PlaceholderText or "Ketik..."
                Box.PlaceholderColor3 = THEME.TextMuted
                Box.Text = ""
                Box.TextSize = 11
                Box.TextColor3 = THEME.TextWhite
                Box.ClearTextOnFocus = false
                Box.Parent = Card
                createCorner(4, Box)

                Box.FocusLost:Connect(function(enter)
                    if enter and iCfg.Callback then pcall(iCfg.Callback, Box.Text) end
                end)
            end

            table.insert(Tabs, TabObj)
            if #Tabs == 1 then selectTab() end
            return TabObj
        end
        return WindowObj
    end
end

-- ══════════════════════════════════════════════════════════════════
-- 7. LOAD UI FRAMEWORK (UNIONSAL HUB OR STANDALONE ENGINE)
-- ══════════════════════════════════════════════════════════════════
local Unionsal = getgenv().UnionsalHub or getgenv().NemesisHub
if not Unionsal or type(Unionsal.CreateWindow) ~= "function" then
    local okLocal, resLocal = pcall(function()
        if readfile and isfile and isfile("main.lua") then
            return loadstring(readfile("main.lua"))()
        end
    end)
    if okLocal and resLocal and type(resLocal.CreateWindow) == "function" then
        Unionsal = resLocal
    else
        local okWeb, resWeb = pcall(function()
            return loadstring(game:HttpGet(SCRIPT_BASE_URL .. "main.lua?v=" .. tostring(tick())))()
        end)
        if okWeb and resWeb and type(resWeb.CreateWindow) == "function" then
            Unionsal = resWeb
        else
            Unionsal = StandaloneUIEngine
        end
    end
end

-- ══════════════════════════════════════════════════════════════════
-- 8. CORE LOGIC: FISHING AUTOMATION (WARP + CONTROLLERS)
-- ══════════════════════════════════════════════════════════════════
local function equipFishingRod()
    local char = getCharacter()
    if not char then return nil end

    for _, item in ipairs(char:GetChildren()) do
        if item:IsA("Tool") and (item.Name:lower():find("rod") or item.Name:lower():find("pancing")) then
            return item
        end
    end

    local bp = LocalPlayer:FindFirstChild("Backpack")
    if bp then
        for _, item in ipairs(bp:GetChildren()) do
            if item:IsA("Tool") and (item.Name:lower():find("rod") or item.Name:lower():find("pancing")) then
                local hum = getHumanoid()
                if hum then
                    hum:EquipTool(item)
                else
                    item.Parent = char
                end
                return item
            end
        end
    end

    -- Panggil remote EquipTool jika belum pegang
    pcall(function()
        fireClientEvent("EquipTool", true, "Starter Rod")
    end)
    return nil
end

-- ── MODE 1: LEGIT AUTO FISH (NATIVE CONTROLLER + 100% PERFECT WIN) ───
-- Menggunakan sistem AutoFishing bawaan game + auto complete minigame tarikan 100%
-- Cari minigame di banyak path (tidak hanya Sub.CatchMinigame)
local function findMinigameObjects()
    local _, tc = getControllers()
    if not tc then return {} end
    local list, seen = {}, {}
    local function add(v) if v and not seen[v] then seen[v]=true; table.insert(list,v) end end
    if tc.Sub then
        add(tc.Sub.CatchMinigame); add(tc.Sub.Minigame); add(tc.Sub.Reel)
        add(tc.Sub.ReelMinigame); add(tc.Sub.FishMinigame)
        add(tc.Sub.FishingMinigame); add(tc.Sub.CatchGame); add(tc.Sub.Sub and tc.Sub.Sub.CatchMinigame)
    end
    add(tc.CatchMinigame); add(tc.Minigame); add(tc.Reel)
    add(tc.ReelMinigame); add(tc.FishMinigame); add(tc.CatchGame)
    return list
end

local function tryCompleteActiveMinigames()
    local did = false
    for _, mg in ipairs(findMinigameObjects()) do
        local okA, active = pcall(function()
            if type(mg.IsActive) == "function" then return mg:IsActive() end
            if type(mg.Active) == "boolean" then return mg.Active end
            return false
        end)
        if okA and active then
            -- Coba semua nama method completion
            for _, m in ipairs({"Finish","Complete","Win","Success","EndMinigame","End","Catch"}) do
                if type(mg[m]) == "function" then
                    local ok1 = pcall(function() mg[m](mg, true) end)
                    if not ok1 then pcall(function() mg[m](mg) end) end
                    did = true
                end
            end
            -- Coba set property
            pcall(function() mg.Progress = 1 end)
            pcall(function() mg.Percentage = 1 end)
            pcall(function() mg.Completed = true end)
            -- Fallback via Fishing remote
            fireRE("Fishing", "Complete", true)
            fireRE("Fishing", "Finish", true)
            fireRE("Fishing", true)
        end
    end
    return did
end

local fishHookedConn
local function setupLegitAutoFishing(enable)
    local fc = getControllers()
    if not fc then logMessage("Fishing controller tidak ditemukan"); return end
    pcall(function() fc.CanThrow = true end)

    if enable then
        local af = rawget(fc, "AutoFishing")
        if af and type(af.SetOn) == "function" then
            pcall(function() af:SetOn(true) end)
            logMessage("AutoFishing native: ON")
        else
            logMessage("AutoFishing module tidak ada — coba fire ThrowRod manual")
            fireRE("ThrowRod", true, State.CastPower, math.random(100000,999999))
        end

        if not fishHookedConn and RE.FishHooked then
            fishHookedConn = RE.FishHooked.OnClientEvent:Connect(function(...)
                if State.AutoFish and State.FishMode == "Legit" then
                    task.wait(0.05)
                    tryCompleteActiveMinigames()
                end
            end)
            logMessage("FishHooked di-hook")
        end
    else
        local af = rawget(fc, "AutoFishing")
        if af and type(af.SetOn) == "function" then pcall(function() af:SetOn(false) end) end
        if fishHookedConn then fishHookedConn:Disconnect(); fishHookedConn = nil end
    end
end

RunService.Heartbeat:Connect(function()
    if State.AutoFish and State.FishMode == "Legit" then
        tryCompleteActiveMinigames()
    end
end)
-- ── MODE 2: INSTANT / FAST FARM (DIRECT WARP NETWORKING) ────────
local instantFishBusy = false
local function runInstantFishStep()
    if instantFishBusy then return end
    instantFishBusy = true

    task.spawn(function()
        pcall(function()
            if State.EquipRodAuto then equipFishingRod() end
            local fc = getControllers()
            if fc then pcall(function() fc.CanThrow = true end) end

            local reqId = math.random(100000, 999999)
            local power = State.CastPower or 0.85

            -- 1. Throw
            fireRE("ThrowRod", true, power, reqId)
            task.wait(State.InstantCatchDelay or 0.35)

            -- 2. Hook (banyak game butuh ini sebelum catch)
            fireRE("FishHooked", true, reqId)
            task.wait(0.08)

            -- 3. Complete minigame kalau ada
            tryCompleteActiveMinigames()

            -- 4. Fishing remote fallback
            fireRE("Fishing", "Complete", true)
            task.wait(0.05)

            -- 5. Catch dengan beberapa signature
            fireRE("FishCaught", true, reqId, {1}, true)
            task.wait(0.05)
            fireRE("FishCaught", true, reqId)
            fireRE("FishCaught", true)

            -- 6. Reset kail
            fireRE("ReelBait", true, false)

            -- 7. End cinematic
            local _, tc = getControllers()
            if tc then
                for _, m in ipairs({"EndImmediate","End","Finish","Stop"}) do
                    if type(tc[m]) == "function" then pcall(function() tc[m](tc) end) end
                end
            end

            State.FishCaughtCount = State.FishCaughtCount + 1
            logMessage(string.format("Instant Catch #%d", State.FishCaughtCount))

            if State.AutoSell and (State.FishCaughtCount % (State.AutoSellOnCount or 8) == 0) then
                task.spawn(sellAllFishRemote)
            end
        end)
        task.wait(0.5)
        instantFishBusy = false
    end)
end

-- Main Auto Fishing Switcher
local function setAutoFish(enable)
    State.AutoFish = enable
    if enable then
        if State.EquipRodAuto then equipFishingRod() end
        if State.FishMode == "Legit" then
            setupLegitAutoFishing(true)
            logMessage("Auto Fish Aktif [Mode: Legit 100% Perfect Catch]")
        else
            setupLegitAutoFishing(false)
            logMessage("Auto Fish Aktif [Mode: Instant Fast Farm]")
        end
    else
        setupLegitAutoFishing(false)
        logMessage("Auto Fish Dinonaktifkan.")
    end
end

task.spawn(function()
    while true do
        if State.AutoFish and State.FishMode == "Instant" then
            runInstantFishStep()
        end
        task.wait(0.2)
    end
end)

-- ══════════════════════════════════════════════════════════════════
-- 9. CORE LOGIC: REMOTE AUTO SELL ALL (WARP INVOKE)
-- ══════════════════════════════════════════════════════════════════
function sellAllFishRemote()
    local rf = RF.SellAll or ReplicatedStorage:FindFirstChild("SellAll", true)
    if not rf or not rf:IsA("RemoteFunction") then
        logMessage("SellAll RemoteFunction tidak ditemukan!"); return false
    end

    -- Coba semua signature (server abaikan yang salah, tidak error)
    local sigs = {
        {"default", {}},
        {"Fish", {"Fish"}},
        {"All", {"All"}},
        {"1,Fish", {1, "Fish"}},
        {"5,Fish", {5, "Fish"}},
        {"5,Fish,nil", {5, "Fish", nil}},
        {"Fish,5", {"Fish", 5}},
    }
    for _, s in ipairs(sigs) do
        local label, args = s[1], s[2]
        local ok, res = pcall(function() return rf:InvokeServer(table.unpack(args)) end)
        if ok and res ~= nil then
            logMessage(string.format("SellAll[%s] OK → %s", label, tostring(res)))
            if type(res) == "table" and res.Amount then
                State.TotalSoldCoins = State.TotalSoldCoins + (res.Value or 0)
            end
            State.LastSellTime = tick()
            return true
        end
        task.wait(0.2)
    end
    logMessage("SellAll: semua signature tidak ada respon server (cek apakah kamu dekat NPC Sell)")
    State.LastSellTime = tick()
    return false
end
-- ══════════════════════════════════════════════════════════════════
-- 10. CORE LOGIC: TELEPORT MENU (ISLANDS & NPCS)
-- ══════════════════════════════════════════════════════════════════
local function teleportToPosition(targetPos, name)
    local hrp = getRootPart()
    if not hrp then
        logMessage("Gagal teleport: Karakter tidak ditemukan.")
        return
    end

    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.CFrame = CFrame.new(targetPos + Vector3.new(0, 3.5, 0))
    logMessage("Teleport berhasil ke: " .. tostring(name or "Tujuan"))

    -- Trigger proximity prompt otomatis jika ada NPC di dekat target
    task.delay(0.5, function()
        pcall(function()
            for _, obj in ipairs(workspace:GetDescendants()) do
                if obj:IsA("ProximityPrompt") and obj.Enabled then
                    local pPos = obj.Parent and (obj.Parent:IsA("BasePart") and obj.Parent.Position or (obj.Parent:IsA("Model") and obj.Parent:GetPivot().Position))
                    if pPos and (pPos - hrp.Position).Magnitude <= (obj.MaxActivationDistance + 4) then
                        fireproximityprompt(obj)
                        break
                    end
                end
            end
        end)
    end)
end

-- ══════════════════════════════════════════════════════════════════
-- 11. CORE LOGIC: AUTO BUY BAIT & ROD
-- ══════════════════════════════════════════════════════════════════
local function buyBaitRemote(baitName, count)
    logMessage(string.format("Beli umpan: %s x%d", baitName, count))
    local payloads = {
        {"Buy", baitName, count},
        {"Purchase", baitName, count},
        {"BuyBait", baitName, count},
        {baitName, count},
        {"Buy", baitName},
    }
    for _, p in ipairs(payloads) do
        if RE.BaitShop then pcall(function() RE.BaitShop:FireServer(table.unpack(p)) end) end
        if RE.Shop then pcall(function() RE.Shop:FireServer(table.unpack(p)) end) end
        task.wait(0.15)
    end
    logMessage("BaitShop: semua payload dikirim")
end

local function buyRodRemote(rodName)
    logMessage("Beli rod: " .. rodName)
    local payloads = {
        {"Buy", rodName}, {"Purchase", rodName}, {rodName}, {"BuyRod", rodName},
    }
    for _, p in ipairs(payloads) do
        if RE.RodShop then pcall(function() RE.RodShop:FireServer(table.unpack(p)) end) end
        if RE.Shop then pcall(function() RE.Shop:FireServer(table.unpack(p)) end) end
        task.wait(0.15)
    end
end

local function equipRodRemote(rodName)
    if RE.RodShop then pcall(function() RE.RodShop:FireServer("Equip", rodName) end) end
    if RE.EquipTool then pcall(function() RE.EquipTool:FireServer(true, rodName) end) end
    logMessage("Equip Rod: " .. rodName)
end

-- ══════════════════════════════════════════════════════════════════
-- 12. CORE LOGIC: AUTO CLAIM HADIAH
-- ══════════════════════════════════════════════════════════════════
local function claimAllRewards()
    logMessage("Mengklaim semua hadiah game...")
    pcall(function()
        fireClientEvent("DailyRewards", true, "Sync")
        for day = 1, 7 do
            fireClientEvent("DailyRewards", true, "Claim", day)
        end
        fireClientEvent("DailyClaimable", true, "Claim")
        fireClientEvent("DailyClaimable", true, "Sync")
        fireClientEvent("PlaytimeGift", true, "Claim")
        fireClientEvent("Streak", true)
        fireClientEvent("NextDayReward", true)
    end)
    logMessage("Klaim hadiah selesai!")
end

-- ══════════════════════════════════════════════════════════════════
-- 13. CHARACTER MODS: NOCLIP, SPEED, WATER FLOAT & ANTI-AFK
-- ══════════════════════════════════════════════════════════════════
RunService.Stepped:Connect(function()
    if State.Noclip then
        local char = LocalPlayer.Character
        if char then
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CanCollide = false
                end
            end
        end
    end
end)

RunService.Heartbeat:Connect(function()
    if State.WaterFloat then
        local hrp = getRootPart()
        if hrp and hrp.Position.Y < 18.0 then
            hrp.AssemblyLinearVelocity = Vector3.new(hrp.AssemblyLinearVelocity.X, 25, hrp.AssemblyLinearVelocity.Z)
        end
    end
end)

if State.AntiAFK then
    LocalPlayer.Idled:Connect(function()
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.zero)
            logMessage("Anti-AFK: Keystroke virtual dikirim.")
        end)
    end)
end

-- ══════════════════════════════════════════════════════════════════
-- 14. CHAT COMMAND PARSER (; ! /)
-- ══════════════════════════════════════════════════════════════════
local function executeCommand(raw)
    if not raw or type(raw) ~= "string" then return end
    raw = raw:gsub("^[;!/]", ""):gsub("^%s+", ""):gsub("%s+$", "")
    local args = {}
    for part in raw:gmatch("%S+") do table.insert(args, part) end
    if #args == 0 then return end

    local cmd = args[1]:lower()
    local sub = args[2] and args[2]:lower() or ""

    if cmd == "autofish" or cmd == "fish" then
        if sub == "instant" or sub == "fast" then
            State.FishMode = "Instant"
            setAutoFish(true)
        elseif sub == "legit" or sub == "safe" then
            State.FishMode = "Legit"
            setAutoFish(true)
        elseif sub == "off" or sub == "stop" then
            setAutoFish(false)
        else
            setAutoFish(not State.AutoFish)
        end
    elseif cmd == "sell" or cmd == "sellall" then
        sellAllFishRemote()
    elseif cmd == "tp" then
        local query = raw:sub(4):gsub("^%s+", ""):lower()
        local targetPos, targetName = nil, nil
        for name, pos in pairs(Presets) do
            if name:lower():find(query) then
                targetPos = pos
                targetName = name
                break
            end
        end
        if targetPos then
            teleportToPosition(targetPos, targetName)
        else
            logMessage("Lokasi TP tidak ditemukan untuk: " .. query)
        end
    elseif cmd == "claim" then
        claimAllRewards()
    elseif cmd == "speed" then
        local spd = tonumber(sub) or 16
        State.WalkSpeed = spd
        local hum = getHumanoid()
        if hum then hum.WalkSpeed = spd end
        logMessage("WalkSpeed diatur ke " .. tostring(spd))
    elseif cmd == "status" then
        local hrp = getRootPart()
        local posStr = hrp and string.format("%.1f, %.1f, %.1f", hrp.Position.X, hrp.Position.Y, hrp.Position.Z) or "-"
        logMessage(string.format("Fish: %s (%s) | Caught: %d | Pos: %s",
            State.AutoFish and "ON" or "OFF", State.FishMode, State.FishCaughtCount, posStr))
    end
end

LocalPlayer.Chatted:Connect(function(msg)
    if msg:sub(1,1) == ";" or msg:sub(1,1) == "!" then
        executeCommand(msg)
    end
end)

-- ══════════════════════════════════════════════════════════════════
-- 15. BUILD USER INTERFACE (UNIONSAL HUB)
-- ══════════════════════════════════════════════════════════════════
-- Catatan Struktur: Semua tab gameplay menggunakan Category "Main",
-- dan tab Settings menggunakan "Config" untuk mencegah duplikasi kategori pada sidebar!
local Window = Unionsal:CreateWindow({
    Name       = "unionsal",
    Subtitle   = ".gg/unionsal",
    GameName   = "Deep Fish",
    ScriptName = "deepfish.lua",
    Version    = "v1.5",
})

-- ── TAB 1: STATUS & DASHBOARD ────────────────────────────────────
local DashTab = Window:CreateTab("Status & Stats", "grid", "Main")

DashTab:CreateSection("Statistik & Performa Pemain")

State.StatsParagraph = DashTab:CreateParagraph({
    Title = "Data Mancing & Aktivitas",
    Content = "Memuat data game..."
})

task.spawn(function()
    while true do
        local hrp = getRootPart()
        local posStr = hrp and string.format("%.1f, %.1f, %.1f", hrp.Position.X, hrp.Position.Y, hrp.Position.Z) or "-"
        if State.StatsParagraph and State.StatsParagraph.Set then
            pcall(function()
                State.StatsParagraph:Set({
                    Title = "Data Mancing & Aktivitas",
                    Content = string.format("🐟 Total Ikan Didapat: %d\n⚡ Mode Aktif: %s (%s)\n📍 Posisi Karakter: %s\n💰 Auto Sell: %s (Hasil: %s koin)",
                        State.FishCaughtCount,
                        State.AutoFish and "ON" or "OFF",
                        State.FishMode,
                        posStr,
                        State.AutoSell and "Aktif" or "Nonaktif",
                        tostring(State.TotalSoldCoins))
                })
            end)
        end
        task.wait(1.5)
    end
end)

DashTab:CreateSection("Diagnostik & Cek Sistem")

DashTab:CreateButton({
    Name = "Uji Coba Jaringan WARP & Game Controllers",
    Callback = function()
        local fCtrl, tCtrl = getControllers()
        local warpOk = (SharedEvents ~= nil) and "OK (Tersambung)" or "Nil (Menggunakan Fallback)"
        local fCtrlOk = (fCtrl ~= nil) and "OK (Aktif)" or "Nil (Belum Dimuat)"
        local tCtrlOk = (tCtrl ~= nil) and "OK (Aktif)" or "Nil (Belum Dimuat)"
        logMessage(string.format("Diagnostik: WARP: %s | FishingCtrl: %s | ThrowCtrl: %s", warpOk, fCtrlOk, tCtrlOk))
        if fCtrl then
            fCtrl.CanThrow = true
            logMessage("CanThrow diatur ke TRUE (Bisa lempar di mana saja).")
        end
    end,
})

DashTab:CreateSection("Bar Perintah (Command Input)")

DashTab:CreateInput({
    Name = "Jalankan Command (; ! /)",
    PlaceholderText = "Contoh: autofish legit, autofish instant, sell, tp merchant",
    Callback = function(text)
        executeCommand(text)
    end,
})

DashTab:CreateButton({
    Name = "🔍 Diagnostic: Cek Semua Remotes",
    Callback = function()
        local reC, rfC = 0, 0
        for _ in pairs(RE) do reC = reC + 1 end
        for _ in pairs(RF) do rfC = rfC + 1 end
        logMessage(string.format("=== DIAGNOSTIC === RE:%d RF:%d", reC, rfC))

        local keys = {"ThrowRod","FishCaught","FishHooked","ReelBait","Fishing",
                      "BaitShop","RodShop","Shop","EquipTool","ConsumeBait"}
        for _, k in ipairs(keys) do
            logMessage(string.format("  RE[%s] = %s", k, RE[k] and "OK" or "MISSING"))
        end
        for _, k in ipairs({"SellAll","Sell"}) do
            logMessage(string.format("  RF[%s] = %s", k, RF[k] and "OK" or "MISSING"))
        end

        -- Cek minigame path
        local found = findMinigameObjects()
        logMessage(string.format("Minigame objects ditemukan: %d", #found))
        for i, mg in ipairs(found) do
            logMessage(string.format("  [%d] %s (IsActive=%s)", i,
                tostring(mg), tostring(type(mg.IsActive) == "function" and "function" or "?")))
        end
        logMessage("=== END DIAGNOSTIC ===")
    end,
})
-- ── TAB 2: AUTO FISHING ──────────────────────────────────────────
local FishTab = Window:CreateTab("Auto Fish", "sprout", "Main")

FishTab:CreateSection("Pengaturan Utama Auto Fishing")

FishTab:CreateToggle({
    Name = "Aktifkan Auto Fish (Mancing Otomatis)",
    CurrentValue = false,
    Callback = function(v)
        setAutoFish(v)
    end,
})

FishTab:CreateDropdown({
    Name = "Mode Pancingan (2 Mode Pilihan)",
    Options = { "Legit (Aman / 100% Perfect)", "Instant (Fast Farm / Silent)" },
    CurrentOption = "Legit (Aman / 100% Perfect)",
    Callback = function(opt)
        local wasRunning = State.AutoFish
        if opt:find("Instant") then
            State.FishMode = "Instant"
        else
            State.FishMode = "Legit"
        end
        logMessage("Mode Mancing diatur ke: " .. State.FishMode)
        if wasRunning then
            setAutoFish(true)
        end
    end,
})

FishTab:CreateSlider({
    Name = "Delay Instant Catch (Detik - Mode Instant)",
    Range = { 0.1, 1.5 },
    Increment = 0.05,
    CurrentValue = 0.35,
    Callback = function(v)
        State.InstantCatchDelay = v
    end,
})

FishTab:CreateSlider({
    Name = "Hook Power / Akurasi Lemparan",
    Range = { 0.5, 1.0 },
    Increment = 0.05,
    CurrentValue = 0.85,
    Callback = function(v)
        State.CastPower = v
    end,
})

FishTab:CreateToggle({
    Name = "Otomatis Equip Pancing (Auto Equip Rod)",
    CurrentValue = true,
    Callback = function(v)
        State.EquipRodAuto = v
        if v then equipFishingRod() end
    end,
})

-- ── TAB 3: AUTO SELL & TOKO ──────────────────────────────────────
local SellTab = Window:CreateTab("Auto Sell", "cart", "Main")

SellTab:CreateSection("Jual Ikan Otomatis (Remote Jarak Jauh)")

SellTab:CreateToggle({
    Name = "Auto Sell All (Jual Jarak Jauh Berkala)",
    CurrentValue = false,
    Callback = function(v)
        State.AutoSell = v
        logMessage("Auto Sell: " .. (v and "Aktif" or "Nonaktif"))
    end,
})

SellTab:CreateSlider({
    Name = "Interval Auto Sell (Detik)",
    Range = { 5, 60 },
    Increment = 5,
    CurrentValue = 15,
    Callback = function(v)
        State.AutoSellInterval = v
    end,
})

SellTab:CreateSlider({
    Name = "Jual Tiap Berapa Ekor Ikan (Mode Instant)",
    Range = { 4, 30 },
    Increment = 2,
    CurrentValue = 8,
    Callback = function(v)
        State.AutoSellOnCount = v
    end,
})

SellTab:CreateButton({
    Name = "Jual Semua Ikan Sekarang (Instant Sell All)",
    Callback = function()
        sellAllFishRemote()
    end,
})

-- ── TAB 4: TELEPORT MENU ─────────────────────────────────────────
local TpTab = Window:CreateTab("Teleport", "navigation", "Main")

TpTab:CreateSection("Pilihan Pulau & Lokasi Penting")

local locationNames = {}
for name, _ in pairs(Presets) do
    table.insert(locationNames, name)
end
table.sort(locationNames)

TpTab:CreateDropdown({
    Name = "Daftar Lokasi & NPC",
    Options = locationNames,
    CurrentOption = locationNames[1] or "Spawn Main Pier",
    Callback = function(loc)
        State.SelectedLocation = loc
    end,
})

TpTab:CreateButton({
    Name = "Teleport Ke Lokasi Terpilih",
    Callback = function()
        local pos = Presets[State.SelectedLocation]
        if pos then
            teleportToPosition(pos, State.SelectedLocation)
        end
    end,
})

TpTab:CreateSection("Shortcut Teleport Cepat")

TpTab:CreateButton({
    Name = "TP ke Toko Jual Ikan (NPC Sell)",
    Callback = function()
        teleportToPosition(Presets["NPC_Sell (Jual Ikan)"], "NPC Sell")
    end,
})

TpTab:CreateButton({
    Name = "TP ke Toko Umpan (NPC Baits)",
    Callback = function()
        teleportToPosition(Presets["NPC_Baits (Toko Umpan)"], "NPC Baits")
    end,
})

TpTab:CreateButton({
    Name = "TP ke Dermaga Utama (Spawn Pier)",
    Callback = function()
        teleportToPosition(Presets["Spawn Main Pier"], "Spawn Main Pier")
    end,
})

TpTab:CreateButton({
    Name = "TP ke Merchant Island",
    Callback = function()
        teleportToPosition(Presets["World 1 -> Merchant Island"], "Merchant Island")
    end,
})

TpTab:CreateButton({
    Name = "TP ke Fathom Cove",
    Callback = function()
        teleportToPosition(Presets["World 1 -> FathomCove"], "Fathom Cove")
    end,
})

-- ── TAB 5: AUTO BUY UMPAN & ROD ──────────────────────────────────
local ShopTab = Window:CreateTab("Auto Buy", "cart", "Main")

ShopTab:CreateSection("Toko Umpan (Bait Shop)")

ShopTab:CreateDropdown({
    Name = "Pilih Jenis Umpan",
    Options = BaitList,
    CurrentOption = "Worm",
    Callback = function(b)
        State.SelectedBait = b
    end,
})

ShopTab:CreateSlider({
    Name = "Jumlah Beli Sekaligus",
    Range = { 1, 50 },
    Increment = 1,
    CurrentValue = 10,
    Callback = function(amt)
        State.BaitBuyAmount = amt
    end,
})

ShopTab:CreateButton({
    Name = "Beli Umpan Terpilih Sekarang",
    Callback = function()
        buyBaitRemote(State.SelectedBait, State.BaitBuyAmount)
    end,
})

ShopTab:CreateSection("Toko Pancing (Rod Shop)")

ShopTab:CreateDropdown({
    Name = "Pilih Rod",
    Options = RodList,
    CurrentOption = "Starter Rod",
    Callback = function(r)
        State.SelectedRod = r
    end,
})

ShopTab:CreateButton({
    Name = "Beli Rod Terpilih",
    Callback = function()
        buyRodRemote(State.SelectedRod)
    end,
})

ShopTab:CreateButton({
    Name = "Equip Rod Terpilih",
    Callback = function()
        equipRodRemote(State.SelectedRod)
    end,
})

-- ── TAB 6: HADIAH & REWARDS ──────────────────────────────────────
local RewardTab = Window:CreateTab("Hadiah", "star", "Main")

RewardTab:CreateSection("Klaim Hadiah Otomatis")

RewardTab:CreateButton({
    Name = "Klaim Semua Hadiah (Daily, Streak, Gift)",
    Callback = function()
        claimAllRewards()
    end,
})

RewardTab:CreateToggle({
    Name = "Auto Klaim Tiap 60 Detik",
    CurrentValue = false,
    Callback = function(v)
        State.AutoClaimRewards = v
        logMessage("Auto Claim Rewards: " .. (v and "Aktif" or "Nonaktif"))
    end,
})

task.spawn(function()
    while true do
        if State.AutoClaimRewards then
            pcall(claimAllRewards)
            task.wait(60)
        else
            task.wait(2)
        end
    end
end)

-- ── TAB 7: KARAKTER & UTILITAS ───────────────────────────────────
local UtilTab = Window:CreateTab("Karakter & Misc", "user", "Main")

UtilTab:CreateSection("Modifikasi Karakter")

UtilTab:CreateSlider({
    Name = "Kecepatan Lari (WalkSpeed)",
    Range = { 16, 120 },
    Increment = 2,
    CurrentValue = 16,
    Callback = function(v)
        State.WalkSpeed = v
        local hum = getHumanoid()
        if hum then hum.WalkSpeed = v end
    end,
})

UtilTab:CreateSlider({
    Name = "Tinggi Lompat (JumpPower)",
    Range = { 50, 200 },
    Increment = 5,
    CurrentValue = 50,
    Callback = function(v)
        State.JumpPower = v
        local hum = getHumanoid()
        if hum then hum.JumpPower = v end
    end,
})

UtilTab:CreateToggle({
    Name = "Noclip (Tembus Objek / Dinding)",
    CurrentValue = false,
    Callback = function(v)
        State.Noclip = v
        logMessage("Noclip: " .. (v and "Aktif" or "Nonaktif"))
    end,
})

UtilTab:CreateToggle({
    Name = "Pelampung Air (Water Float / Anti-Tenggelam)",
    CurrentValue = false,
    Callback = function(v)
        State.WaterFloat = v
        logMessage("Water Float: " .. (v and "Aktif" or "Nonaktif"))
    end,
})

UtilTab:CreateToggle({
    Name = "Anti-AFK (Cegah Disconnect 20 Menit)",
    CurrentValue = true,
    Callback = function(v)
        State.AntiAFK = v
    end,
})

-- ── TAB 8: SETTINGS ──────────────────────────────────────────────
local SetTab = Window:CreateTab("Settings", "settings", "Config")

SetTab:CreateSection("Konfigurasi Script")

SetTab:CreateButton({
    Name = "Reload Jaringan & Controllers",
    Callback = function()
        pcall(initSharedEvents)
        pcall(resolveRawRemotes)
        local fCtrl, _ = getControllers()
        if fCtrl then fCtrl.CanThrow = true end
        logMessage("Jaringan & Controllers berhasil di-reload!")
    end,
})

-- Selesai!
Window:Notify({
    Title = "Deep Fish Hub Siap!",
    Content = "Script Deep Fish v1.5 siap digunakan. Pilih mode Auto Fish di tab menu.",
    Duration = 4,
})
logMessage("Unionsal Hub Deep Fish v1.5 berhasil dimuat dan siap digunakan!")
