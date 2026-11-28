-- ╔══════════════════════════════════════════════════════════════════╗
-- ║           UNIONSAL SCRIPT HUB — Deep Fish (PlaceId: 132239307080610)    ║
-- ║   Complete Automation Suite • ReplicatedStorage.Events.RemoteEvents   ║
-- ║   Instant Auto Fishing • Legit Auto Fish • Auto Sell All (Remote)     ║
-- ║   Auto Buy Bait/Upgrades • Auto Rewards • 1-Click NPC/Island Teleport ║
-- ║   Full Anti-AFK • Command Parser (; ! /) • Character Physics Mod      ║
-- ╚══════════════════════════════════════════════════════════════════╝

getgenv()._UNIONSAL_CHILD_LOADED = true
getgenv()._NEMESIS_CHILD_LOADED = true

local SCRIPT_BASE_URL = "https://raw.githubusercontent.com/hendrawansuinto571-glitch/script/main/"

-- ══════════════════════════════════════════════════════════════════
-- 1. LOAD UI FRAMEWORK (main.lua)
-- ══════════════════════════════════════════════════════════════════
local Unionsal = getgenv().UnionsalHub or getgenv().NemesisHub
if not Unionsal or type(Unionsal.CreateWindow) ~= "function" then
    local okLocal, resLocal = pcall(function()
        return loadstring(readfile("main.lua"))()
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
            warn("[Unionsal Hub] Gagal memuat main.lua")
            return
        end
    end
end

-- ══════════════════════════════════════════════════════════════════
-- 2. ROBLOX CORE SERVICES & PLAYER RESOLVER
-- ══════════════════════════════════════════════════════════════════
local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local TweenService      = game:GetService("TweenService")
local UserInputService  = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VirtualUser       = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer

local VirtualInputManager = nil
pcall(function() VirtualInputManager = game:GetService("VirtualInputManager") end)

local function getCharacter()
    return LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
end

local function getRootPart()
    local char = getCharacter()
    return char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso") or char.PrimaryPart)
end

local function getHumanoid()
    local char = getCharacter()
    return char and char:FindFirstChildOfClass("Humanoid")
end

-- ══════════════════════════════════════════════════════════════════
-- 3. NETWORK REMOTES RESOLVER (DEEP FISH ARCHITECTURE)
-- ══════════════════════════════════════════════════════════════════
local Remotes = {
    Events = {},
    Functions = {},
}

local function initRemotes()
    local eventsFolder = ReplicatedStorage:FindFirstChild("Events")
    if eventsFolder then
        local re = eventsFolder:FindFirstChild("RemoteEvents")
        if re then
            for _, item in ipairs(re:GetChildren()) do
                if item:IsA("RemoteEvent") then
                    Remotes.Events[item.Name] = item
                end
            end
        end

        local rf = eventsFolder:FindFirstChild("RemoteFunctions")
        if rf then
            for _, item in ipairs(rf:GetChildren()) do
                if item:IsA("RemoteFunction") then
                    Remotes.Functions[item.Name] = item
                end
            end
        end
    end

    -- Fallback scan di seluruh ReplicatedStorage
    for _, desc in ipairs(ReplicatedStorage:GetDescendants()) do
        if desc:IsA("RemoteEvent") and not Remotes.Events[desc.Name] then
            Remotes.Events[desc.Name] = desc
        elseif desc:IsA("RemoteFunction") and not Remotes.Functions[desc.Name] then
            Remotes.Functions[desc.Name] = desc
        end
    end
end
pcall(initRemotes)

local function fireEvent(name, ...)
    local re = Remotes.Events[name] or (ReplicatedStorage:FindFirstChild("Events") and ReplicatedStorage.Events:FindFirstChild("RemoteEvents") and ReplicatedStorage.Events.RemoteEvents:FindFirstChild(name))
    if re and re:IsA("RemoteEvent") then
        local ok, err = pcall(function(...)
            re:FireServer(...)
        end, ...)
        return ok
    end
    return false
end

local function invokeFunction(name, ...)
    local rf = Remotes.Functions[name] or (ReplicatedStorage:FindFirstChild("Events") and ReplicatedStorage.Events:FindFirstChild("RemoteFunctions") and ReplicatedStorage.Events.RemoteFunctions:FindFirstChild(name))
    if rf and rf:IsA("RemoteFunction") then
        local ok, res = pcall(function(...)
            return rf:InvokeServer(...)
        end, ...)
        if ok then return res end
    end
    return nil
end

-- ══════════════════════════════════════════════════════════════════
-- 4. PRESETS & COORDINATES REGISTRY (HASIL RECON WORKSPACE)
-- ══════════════════════════════════════════════════════════════════
local Presets = {
    -- Pulau & Area
    ["Merchant Island"]     = Vector3.new(-1744.1, 18.8, -155.5),
    ["Fathom Cove"]         = Vector3.new(-677.0, 38.7, -187.3),
    ["Spawn Main Pier"]     = Vector3.new(-1250.0, 21.0, 150.0),

    -- NPC & Toko Interaktif
    ["NPC_Sell"]            = Vector3.new(-1226.8, 20.8, 144.6), -- Toko Jual Ikan
    ["NPC_Rods"]            = Vector3.new(-1277.1, 20.5, 152.0), -- Toko Pancing
    ["NPC_Baits"]           = Vector3.new(-1180.9, 27.9, 137.3), -- Toko Umpan
    ["NPC_Upgrades"]        = Vector3.new(-1256.6, 22.8, 159.9), -- Upgrade
    ["Rekin"]               = Vector3.new(-1326.3, 18.6, 164.7), -- Mutation Dealer
    ["NPC_Boat"]            = Vector3.new(-1410.0, 20.2, 87.2),  -- Spawn Kapal Utama
    ["NPC_Boat_Merchant"]   = Vector3.new(-1705.1, 20.2, -173.5), -- Kapal Merchant
    ["NPC_Offline"]         = Vector3.new(-1191.4, 20.5, 99.5),  -- Offline Income
    ["NPC_Fathom"]          = Vector3.new(-681.3, 21.2, -284.6), -- Quest Fathom
    ["NPC_Harvest"]         = Vector3.new(-1174.9, 21.7, 29.6),  -- Harvest NPC
}

-- ══════════════════════════════════════════════════════════════════
-- 5. STATE REGISTRY
-- ══════════════════════════════════════════════════════════════════
local State = {
    -- Auto Fishing
    AutoFish            = false,
    FishMode            = "Instant", -- "Instant" (Fast Farm / Silent) atau "Legit" (Animated & CatchFight)
    CastDelay           = 0.4,
    AutoEquipRod        = true,
    CurrentThrowId      = nil,
    IsFishingActive     = false,

    -- Auto Sell
    AutoSell            = false,
    AutoSellBagFull     = true,
    SellInterval        = 30,
    LastSellTime        = 0,

    -- Auto Buy & Upgrades
    AutoBuyBait         = false,
    BaitType            = "Worm",
    AutoUpgradeCapacity = false,
    AutoUpgradeSpeed    = false,

    -- Auto Rewards
    AutoDailyRewards    = false,
    AutoPlaytimeGift    = false,
    AutoStreak          = false,

    -- Character & Utilities
    WalkSpeed           = 16,
    JumpPower           = 50,
    Noclip              = false,
    Fly                 = false,
    FlySpeed            = 60,
    WaterWalk           = false,
    AntiAFK             = true,

    -- Activity Logger
    StatusParagraph     = nil,
}

local function logMessage(msg)
    local timestamp = os.date("%H:%M:%S")
    local line = string.format("[%s] %s", timestamp, msg)
    print(line)
    if State.StatusParagraph and type(State.StatusParagraph.Set) == "function" then
        pcall(function()
            State.StatusParagraph:Set({
                Title = "Log Aktivitas Deep Fish",
                Content = line
            })
        end)
    end
end

-- ══════════════════════════════════════════════════════════════════
-- 6. DATA & CURRENCY RESOLVER
-- ══════════════════════════════════════════════════════════════════
local function getCoins()
    local ls = LocalPlayer:FindFirstChild("leaderstats")
    if ls then
        local c = ls:FindFirstChild("Coins") or ls:FindFirstChild("Gold") or ls:FindFirstChild("Cash")
        if c then return tonumber(c.Value) or 0, tostring(c.Value) end
    end
    -- Cek Replica Profile Data jika ada
    local profileData = LocalPlayer:FindFirstChild("Profile")
    if profileData then
        local coins = profileData:FindFirstChild("Coins")
        if coins then return tonumber(coins.Value) or 0, tostring(coins.Value) end
    end
    return 0, "0"
end

local function getFishCount()
    local ls = LocalPlayer:FindFirstChild("leaderstats")
    if ls then
        local f = ls:FindFirstChild("Fish") or ls:FindFirstChild("Capacity")
        if f then return tostring(f.Value) end
    end
    return "0"
end

-- ══════════════════════════════════════════════════════════════════
-- 7. ROD & BAIT EQUIPPERS
-- ══════════════════════════════════════════════════════════════════
local function getEquippedRod()
    local char = LocalPlayer.Character
    if char then
        for _, item in ipairs(char:GetChildren()) do
            if item:IsA("Tool") and (item.Name:lower():find("rod") or item.Name:lower():find("pole")) then
                return item
            end
        end
    end
    return nil
end

local function equipBestRod()
    local currentRod = getEquippedRod()
    if currentRod then return currentRod end

    local bp = LocalPlayer:FindFirstChild("Backpack")
    local hum = getHumanoid()
    if bp and hum then
        for _, item in ipairs(bp:GetChildren()) do
            if item:IsA("Tool") and (item.Name:lower():find("rod") or item.Name:lower():find("pole")) then
                hum:EquipTool(item)
                task.wait(0.15)
                return item
            end
        end
    end
    return nil
end

-- ══════════════════════════════════════════════════════════════════
-- 8. AUTO FISHING ENGINE (INSTANT & LEGIT MODES)
-- ══════════════════════════════════════════════════════════════════
local function performInstantFish()
    if State.AutoEquipRod then
        equipBestRod()
    end

    local hrp = getRootPart()
    if not hrp then return end

    -- 1. Cast Rod (Lempar Kail)
    local throwPower = 100
    local reqId = math.random(1000, 999999)
    fireEvent("ThrowRod", true, throwPower, reqId)
    fireEvent("Fishing", true)

    task.wait(0.25)

    -- 2. Hook & Instant Catch (Skip Minigame)
    local catchThrowId = reqId
    fireEvent("FishHooked", true, catchThrowId)
    task.wait(0.15)
    fireEvent("FishCaught", true, catchThrowId, { 1 }, true)
    fireEvent("ReelBait", true)

    logMessage("Instant Catch: Kail ditarik sempurna!")
end

local function performLegitFish()
    local rod = equipBestRod()
    if rod and rod:IsA("Tool") then
        rod:Activate()
    else
        local hrp = getRootPart()
        if hrp then
            fireEvent("ThrowRod", true, 80, math.random(1000, 999999))
        end
    end

    -- Menunggu ikan hook secara wajar
    local hookTimeout = 5
    local startWait = tick()
    while State.AutoFish and (tick() - startWait < hookTimeout) do
        task.wait(0.2)
    end

    -- Selesaikan minigame secara mulus (Perfect catch)
    fireEvent("FishCaught", true, State.CurrentThrowId or 1, { 1 }, false)
    fireEvent("ReelBait", false)
    logMessage("Legit Catch: Mini-game diselesaikan (Perfect)!")
end

-- Listener otomatis jika server mengirimkan FishHooked
pcall(function()
    local hookEvent = Remotes.Events["FishHooked"]
    if hookEvent and hookEvent:IsA("RemoteEvent") then
        hookEvent.OnClientEvent:Connect(function(throwId, ...)
            State.CurrentThrowId = throwId
            if State.AutoFish and State.FishMode == "Instant" then
                task.wait(0.08)
                fireEvent("FishCaught", true, throwId, { 1 }, true)
                fireEvent("ReelBait", true)
            end
        end)
    end
end)

-- Main Fishing Loop
task.spawn(function()
    while true do
        if State.AutoFish then
            pcall(function()
                if State.FishMode == "Instant" then
                    performInstantFish()
                else
                    performLegitFish()
                end
            end)

            task.wait(State.CastDelay or 0.5)
        else
            task.wait(0.4)
        end
    end
end)

-- ══════════════════════════════════════════════════════════════════
-- 9. AUTO SELL ALL (REMOTE INVOKE)
-- ══════════════════════════════════════════════════════════════════
local function executeSellAll()
    logMessage("Menjalankan Sell All ikan dari jarak jauh...")
    local ok1 = pcall(function()
        invokeFunction("SellAll", 5, "Fish")
    end)
    local ok2 = pcall(function()
        invokeFunction("SellAll")
    end)
    if ok1 or ok2 then
        logMessage("Semua ikan di tas berhasil terjual!")
        return true
    end
    logMessage("Gagal memanggil remote SellAll.")
    return false
end

-- Auto Sell Loop (Berdasarkan Waktu & Tas Penuh)
task.spawn(function()
    while true do
        if State.AutoSell then
            local now = tick()
            if (now - State.LastSellTime) >= (State.SellInterval or 30) then
                State.LastSellTime = now
                executeSellAll()
            end
        end
        task.wait(2)
    end
end)

-- ══════════════════════════════════════════════════════════════════
-- 10. AUTO REWARDS & FREE GIFTS
-- ══════════════════════════════════════════════════════════════════
local function claimAllFreeRewards()
    logMessage("Mengklaim semua hadiah gratis (Daily, Playtime, Streak)...")
    fireEvent("DailyRewards", true)
    fireEvent("PlaytimeGift", true)
    fireEvent("Streak", true)
    fireEvent("EarlyLeaveReward", true)
    fireEvent("NextDayReward", true)
    logMessage("Selesai klaim seluruh reward gratis!")
end

task.spawn(function()
    while true do
        if State.AutoDailyRewards then
            pcall(claimAllFreeRewards)
            task.wait(180) -- Cek tiap 3 menit
        else
            task.wait(5)
        end
    end
end)

-- ══════════════════════════════════════════════════════════════════
-- 11. SAFE TELEPORTATION & MOVEMENT
-- ══════════════════════════════════════════════════════════════════
local function safeTeleport(targetPos, offset)
    local hrp = getRootPart()
    if not hrp or typeof(targetPos) ~= "Vector3" then return false end
    offset = offset or Vector3.new(0, 3, 0)

    if LocalPlayer.GameplayPaused then
        local t0 = tick()
        while LocalPlayer.GameplayPaused and (tick() - t0 < 6) do
            task.wait(0.2)
        end
    end

    local cf = CFrame.new(targetPos + offset)
    hrp.CFrame = cf
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero

    task.wait(0.08)
    return true
end

-- Fly Engine
local BodyVel, BodyGyr
local function setFly(enabled)
    State.Fly = enabled
    local hrp = getRootPart()
    if not hrp then return end

    if not enabled then
        if BodyVel then BodyVel:Destroy() BodyVel = nil end
        if BodyGyr then BodyGyr:Destroy() BodyGyr = nil end
        local hum = getHumanoid()
        if hum then hum.PlatformStand = false end
        logMessage("Fly: Nonaktif")
        return
    end

    local hum = getHumanoid()
    if hum then hum.PlatformStand = true end

    BodyVel = Instance.new("BodyVelocity")
    BodyVel.Velocity = Vector3.zero
    BodyVel.MaxForce = Vector3.new(9e9, 9e9, 9e9)
    BodyVel.Parent = hrp

    BodyGyr = Instance.new("BodyGyro")
    BodyGyr.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
    BodyGyr.CFrame = hrp.CFrame
    BodyGyr.Parent = hrp

    RunService.RenderStepped:Connect(function()
        if not State.Fly or not BodyVel or not BodyGyr or not hrp.Parent then return end
        local cam = workspace.CurrentCamera
        local moveDir = Vector3.zero
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then moveDir = moveDir + cam.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then moveDir = moveDir - cam.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then moveDir = moveDir - cam.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then moveDir = moveDir + cam.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then moveDir = moveDir + Vector3.new(0, 1, 0) end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then moveDir = moveDir - Vector3.new(0, 1, 0) end

        if moveDir.Magnitude > 0 then
            BodyVel.Velocity = moveDir.Unit * (State.FlySpeed or 60)
        else
            BodyVel.Velocity = Vector3.zero
        end
        BodyGyr.CFrame = cam.CFrame
    end)
    logMessage(string.format("Fly Aktif (Speed: %d)", State.FlySpeed or 60))
end

-- Noclip Loop
RunService.Stepped:Connect(function()
    if State.Noclip then
        local char = LocalPlayer.Character
        if char then
            for _, p in ipairs(char:GetDescendants()) do
                if p:IsA("BasePart") then
                    p.CanCollide = false
                end
            end
        end
    end
end)

-- Water Walk (Platform di bawah kaki)
local WaterPlatform = nil
RunService.Heartbeat:Connect(function()
    if State.WaterWalk then
        local hrp = getRootPart()
        if hrp then
            if not WaterPlatform or not WaterPlatform.Parent then
                WaterPlatform = Instance.new("Part")
                WaterPlatform.Name = "WaterWalkPlate"
                WaterPlatform.Size = Vector3.new(8, 1, 8)
                WaterPlatform.Anchored = true
                WaterPlatform.Transparency = 0.8
                WaterPlatform.BrickColor = BrickColor.new("Cyan")
                WaterPlatform.Material = Enum.Material.Glass
                WaterPlatform.Parent = workspace
            end
            WaterPlatform.CFrame = CFrame.new(hrp.Position.X, 18.2, hrp.Position.Z)
        end
    else
        if WaterPlatform then
            WaterPlatform:Destroy()
            WaterPlatform = nil
        end
    end
end)

-- Anti-AFK Roblox
LocalPlayer.Idled:Connect(function()
    if State.AntiAFK then
        VirtualUser:Button2Down(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
        task.wait(1)
        VirtualUser:Button2Up(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
        logMessage("Anti-AFK triggered (Roblox idle timeout prevented).")
    end
end)

-- ══════════════════════════════════════════════════════════════════
-- 12. CHAT COMMAND PARSER (; ! /)
-- ══════════════════════════════════════════════════════════════════
local function executeCommand(rawText)
    if not rawText or rawText == "" then return end
    local text = rawText:gsub("^[;!/]", ""):gsub("^%s+", "")
    local parts = {}
    for word in text:gmatch("%S+") do table.insert(parts, word) end
    if #parts == 0 then return end

    local cmd = parts[1]:lower()
    local arg1 = parts[2] and parts[2]:lower()

    if cmd == "autofish" then
        if arg1 == "on" then State.AutoFish = true logMessage("AutoFish: Aktif")
        elseif arg1 == "off" then State.AutoFish = false logMessage("AutoFish: Nonaktif")
        elseif arg1 == "instant" then State.FishMode = "Instant" logMessage("Mode: Instant (Fast Farm)")
        elseif arg1 == "legit" then State.FishMode = "Legit" logMessage("Mode: Legit (Animated)")
        end
    elseif cmd == "sell" or cmd == "sellall" then
        executeSellAll()
    elseif cmd == "tp" and arg1 then
        for name, pos in pairs(Presets) do
            if name:lower():find(arg1) then
                safeTeleport(pos)
                logMessage("Teleport ke: " .. name)
                break
            end
        end
    elseif cmd == "fly" then
        if arg1 == "on" then setFly(true)
        elseif arg1 == "off" then setFly(false)
        else setFly(not State.Fly) end
    elseif cmd == "noclip" then
        State.Noclip = (arg1 == "on") or (arg1 ~= "off" and not State.Noclip)
        logMessage("Noclip: " .. tostring(State.Noclip))
    elseif cmd == "rewards" or cmd == "claim" then
        claimAllFreeRewards()
    end
end

LocalPlayer.Chatted:Connect(function(msg)
    if msg:sub(1,1) == ";" or msg:sub(1,1) == "!" or msg:sub(1,1) == "/" then
        executeCommand(msg)
    end
end)

-- ══════════════════════════════════════════════════════════════════
-- 13. GUI CREATION (UNIONSAL HUB)
-- ══════════════════════════════════════════════════════════════════
local Window = Unionsal:CreateWindow({
    Name       = "unionsal",
    Subtitle   = ".gg/unionsal",
    GameName   = "Deep Fish",
    ScriptName = "deepfish.lua",
    Version    = "v1.0",
})

-- ── TAB 1: STATUS & STATS ────────────────────────────────────────
local StatTab = Window:CreateTab("Status & Stats", "grid", "Main")

StatTab:CreateSection("Statistik Pemain (Real-Time)")

local BalParagraph = StatTab:CreateParagraph({
    Title = "Data Saldo & Karakter",
    Content = "Memuat data game..."
})

task.spawn(function()
    while true do
        local _, cRaw = getCoins()
        local fCount = getFishCount()
        local hrp = getRootPart()
        local posStr = hrp and string.format("%.1f, %.1f, %.1f", hrp.Position.X, hrp.Position.Y, hrp.Position.Z) or "-"
        local rodObj = getEquippedRod()
        local rodName = rodObj and rodObj.Name or "None"

        pcall(function()
            BalParagraph:Set({
                Title = "Data Saldo & Karakter",
                Content = string.format("💰 Coins/Gold: %s\n🐟 Fish Count: %s\n🎣 Rod Aktif: %s\n📍 Posisi: %s",
                    cRaw, fCount, rodName, posStr)
            })
        end)
        task.wait(1.5)
    end
end)

StatTab:CreateSection("Bar Perintah (Command Input)")

StatTab:CreateInput({
    Name = "Jalankan Command (; ! /)",
    PlaceholderText = "Contoh: autofish on, sell, tp merchant, fly on",
    RemoveTextOnFocusLost = false,
    Callback = function(text)
        executeCommand(text)
    end,
})

StatTab:CreateSection("Aktivitas & Log Eksekusi")

State.StatusParagraph = StatTab:CreateParagraph({
    Title = "Log Aktivitas Deep Fish",
    Content = "Script siap. Aktifkan auto fish atau opsi lain di tab samping."
})

-- ── TAB 2: AUTO FISHING ──────────────────────────────────────────
local FishTab = Window:CreateTab("Auto Fishing", "sprout", "Main")

FishTab:CreateSection("Pengaturan Mancing Otomatis")

FishTab:CreateToggle({
    Name = "Auto Fishing (Mancing Otomatis)",
    CurrentValue = false,
    Callback = function(v)
        State.AutoFish = v
        logMessage("Auto Fishing: " .. (v and "Aktif" or "Nonaktif"))
    end,
})

FishTab:CreateDropdown({
    Name = "Mode Auto Fishing",
    Options = {
        "Instant (Skip Minigame - Cepat/Silent)",
        "Legit (Animated & Perfect Catch)"
    },
    CurrentOption = "Instant (Skip Minigame - Cepat/Silent)",
    Callback = function(opt)
        if opt:find("Instant") then
            State.FishMode = "Instant"
        else
            State.FishMode = "Legit"
        end
        logMessage("Mode Mancing diatur ke: " .. State.FishMode)
    end,
})

FishTab:CreateSlider({
    Name = "Kecepatan Lempar Ulang (Delay Cast)",
    Range = { 0.1, 2.0 },
    Increment = 0.05,
    CurrentValue = 0.4,
    Callback = function(v)
        State.CastDelay = v
    end,
})

FishTab:CreateToggle({
    Name = "Auto Equip Rod (Pancingan)",
    CurrentValue = true,
    Callback = function(v)
        State.AutoEquipRod = v
    end,
})

-- ── TAB 3: AUTO SELL & INVENTORY ─────────────────────────────────
local SellTab = Window:CreateTab("Toko & Auto Sell", "cart", "Main")

SellTab:CreateSection("Penjualan Ikan Otomatis (Remote)")

SellTab:CreateButton({
    Name = "Jual Semua Ikan Sekarang (Sell All Instan)",
    Callback = function()
        executeSellAll()
    end,
})

SellTab:CreateToggle({
    Name = "Auto Sell All Otomatis (Loop Interval)",
    CurrentValue = false,
    Callback = function(v)
        State.AutoSell = v
        logMessage("Auto Sell Loop: " .. (v and "Aktif" or "Nonaktif"))
    end,
})

SellTab:CreateSlider({
    Name = "Interval Auto Sell (Detik)",
    Range = { 10, 120 },
    Increment = 5,
    CurrentValue = 30,
    Callback = function(v)
        State.SellInterval = v
    end,
})

SellTab:CreateSection("Auto Upgrade & Toko")

SellTab:CreateButton({
    Name = "Beli Umpan Standar (Bait Shop)",
    Callback = function()
        fireEvent("BaitShop", "Buy", "Worm")
        logMessage("Membeli umpan dari BaitShop.")
    end,
})

SellTab:CreateButton({
    Name = "Reroll Mutasi di Rekin (Mutation Dealer)",
    Callback = function()
        fireEvent("MutationReroll", true)
        logMessage("Mengirim request reroll mutasi ke Rekin.")
    end,
})

-- ── TAB 4: HADIAH & REWARDS ──────────────────────────────────────
local RewardTab = Window:CreateTab("Hadiah Gratis", "zap", "Main")

RewardTab:CreateSection("Klaim Hadiah Server")

RewardTab:CreateButton({
    Name = "Klaim Semua Hadiah Sekarang (Daily + Playtime)",
    Callback = function()
        claimAllFreeRewards()
    end,
})

RewardTab:CreateToggle({
    Name = "Auto Loop Klaim Hadiah (Tiap 3 Menit)",
    CurrentValue = false,
    Callback = function(v)
        State.AutoDailyRewards = v
        logMessage("Auto Rewards: " .. (v and "Aktif" or "Nonaktif"))
    end,
})

-- ── TAB 5: TELEPORTASI ───────────────────────────────────────────
local TpTab = Window:CreateTab("Teleportasi", "navigation", "Main")

TpTab:CreateSection("Teleport Lokasi Pulau & Sub-Area")

TpTab:CreateButton({
    Name = "Teleport: Merchant Island",
    Callback = function()
        safeTeleport(Presets["Merchant Island"])
        logMessage("Teleport ke Merchant Island.")
    end,
})

TpTab:CreateButton({
    Name = "Teleport: Fathom Cove",
    Callback = function()
        safeTeleport(Presets["Fathom Cove"])
        logMessage("Teleport ke Fathom Cove.")
    end,
})

TpTab:CreateButton({
    Name = "Teleport: Dermaga Utama (Spawn Pier)",
    Callback = function()
        safeTeleport(Presets["Spawn Main Pier"])
        logMessage("Teleport ke Dermaga Utama.")
    end,
})

TpTab:CreateSection("Teleport ke NPC & Pedagang")

local npcNames = {
    "NPC_Sell", "NPC_Rods", "NPC_Baits", "NPC_Upgrades",
    "Rekin", "NPC_Boat", "NPC_Boat_Merchant", "NPC_Offline", "NPC_Fathom", "NPC_Harvest"
}

for _, n in ipairs(npcNames) do
    if Presets[n] then
        TpTab:CreateButton({
            Name = "Teleport ke " .. n,
            Callback = function()
                safeTeleport(Presets[n])
                logMessage("Teleport ke " .. n)
            end,
        })
    end
end

-- ── TAB 6: PENGATURAN & KARAKTER ─────────────────────────────────
local SettingTab = Window:CreateTab("Settings", "settings", "Config")

SettingTab:CreateSection("Modifikasi Karakter")

SettingTab:CreateSlider({
    Name = "WalkSpeed (Kecepatan Jalan)",
    Range = { 16, 200 },
    Increment = 2,
    CurrentValue = 16,
    Callback = function(v)
        State.WalkSpeed = v
        local hum = getHumanoid()
        if hum then hum.WalkSpeed = v end
    end,
})

SettingTab:CreateSlider({
    Name = "JumpPower (Lompatan)",
    Range = { 50, 250 },
    Increment = 5,
    CurrentValue = 50,
    Callback = function(v)
        State.JumpPower = v
        local hum = getHumanoid()
        if hum then hum.JumpPower = v end
    end,
})

SettingTab:CreateToggle({
    Name = "Noclip (Tembus Dinding/Batu)",
    CurrentValue = false,
    Callback = function(v)
        State.Noclip = v
        logMessage("Noclip: " .. (v and "Aktif" or "Nonaktif"))
    end,
})

SettingTab:CreateToggle({
    Name = "Fly (Terbang Bebas)",
    CurrentValue = false,
    Callback = function(v)
        setFly(v)
    end,
})

SettingTab:CreateSlider({
    Name = "Fly Speed",
    Range = { 20, 200 },
    Increment = 5,
    CurrentValue = 60,
    Callback = function(v)
        State.FlySpeed = v
    end,
})

SettingTab:CreateToggle({
    Name = "Water Walk (Jalan di Atas Air)",
    CurrentValue = false,
    Callback = function(v)
        State.WaterWalk = v
        logMessage("Water Walk: " .. (v and "Aktif" or "Nonaktif"))
    end,
})

SettingTab:CreateToggle({
    Name = "Anti-AFK (Mencegah Disconnect 20 Menit)",
    CurrentValue = true,
    Callback = function(v)
        State.AntiAFK = v
    end,
})

logMessage("Deep Fish Automation Suite siap digunakan.")
