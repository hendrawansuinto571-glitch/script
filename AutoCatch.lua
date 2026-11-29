-- Auto Catch Pet
-- Taruh di StarterPlayerScripts sebagai LocalScript
-- Sesuaikan REMOTE_NAMES kalau catch-nya nggak jalan

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local remotes = ReplicatedStorage:WaitForChild("Remotes")

-- ================== KONFIGURASI ==================
-- Nama remote yang dipake buat catch.
-- Kalau nggak tau, tinggal coba satu-satu.
local REMOTE_NAMES = {
	"Catch",
	"Capture",
	"Lasso",
	"CatchPet",
	"StartCapture",
}

-- Raritas yang mau di-catch otomatis (set true/false)
local TARGET_RARITIES = {
	["Common"] = true,
	["Rare"] = true,
	["Mutation"] = true,
	["Secret"] = true,
	["Titanic"] = true,
}

-- Jarak teleport ke pet (studs)
local CATCH_DISTANCE = 8

-- Delay antar catch (detik)
local CATCH_COOLDOWN = 1.5

-- Auto teleport balik ke safe zone setelah catch
local AUTO_RETURN = true
-- ==================================================

-- Cari remote catch yang bener
local catchRemote
for _, name in ipairs(REMOTE_NAMES) do
	if remotes:FindFirstChild(name) then
		catchRemote = remotes[name]
		break
	end
end

-- Kalau belum ketemu, cari yang mirip
if not catchRemote then
	local allRemotes = {}
	for _, r in ipairs(remotes:GetChildren()) do
		table.insert(allRemotes, r.Name)
	end
	print("Remote yang tersedia: " .. table.concat(allRemotes, ", "))
end

-- Fungsi buat ngecek pet di workspace
local function findPets()
	local pets = {}
	-- Cari pet yang di-tag "PenPet" atau ada di folder tertentu
	for _, obj in ipairs(workspace:GetChildren()) do
		if obj:IsA("Model") and (obj:GetAttribute("PetName") or obj:GetAttribute("Owner") ~= nil) then
			table.insert(pets, obj)
		end
	end
	return pets
end

-- Teleport player ke pet
local function teleportToPet(pet)
	if not pet then return end
	local humanoidRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local petPart = pet.PrimaryPart or pet:FindFirstChildOfClass("BasePart")
	if not humanoidRoot or not petPart then return end
	local petPos = petPart.Position
	local offset = petPos - humanoidRoot.Position
	offset = offset.Unit * CATCH_DISTANCE
	humanoidRoot.CFrame = CFrame.new(petPos + offset, petPos + Vector3.new(0, 2, 0))
end

-- Fire remote catch
local function tryCatch(pet)
	if not catchRemote then
		warn("Remote catch belum ketemu!")
		return false
	end
	local petId = pet:GetAttribute("PetId") or pet:GetAttribute("PetName") or pet.Name
	local ok, result = pcall(function()
		return catchRemote:InvokeServer(petId)
	end)
	return ok and result ~= nil
end

-- Loop utama auto-catch
local lastCatchTime = 0
local catching = false

RunService.Heartbeat:Connect(function()
	if catching or os.clock() - lastCatchTime < CATCH_COOLDOWN then return end

	local pets = findPets()
	if #pets == 0 then return end

	-- Ambil pet terdekat
	local nearestPet
	local nearestDist = math.huge
	for _, pet in ipairs(pets) do
		local petPart = pet.PrimaryPart or pet:FindFirstChildOfClass("BasePart")
		local playerPart = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if petPart and playerPart then
			local dist = (petPart.Position - playerPart.Position).Magnitude
			if dist < nearestDist then
				nearestDist = dist
				nearestPet = pet
			end
		end
	end

	-- Kalau udah deket, catch
	if nearestPet and nearestDist <= CATCH_DISTANCE + 2 then
		catching = true
		local success = tryCatch(nearestPet)
		if success then
			lastCatchTime = os.clock()
			print("Pet di-catch: " .. (nearestPet:GetAttribute("PetName") or nearestPet.Name))
		end
		catching = false
	elseif nearestPet then
		-- Teleport ke pet
		teleportToPet(nearestPet)
	end
end)

print("AutoCatch aktif. Remote catch: " .. (catchRemote and catchRemote.Name or "belum ketemu"))