-- SPACE SAILOR UTILITIES - FULL MERGED SCRIPT (TAB 1 + TAB 2 UMBRIEL / SEDNA / CRATE FARM)

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local PhysicsService = game:GetService("PhysicsService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui", 10)

-- =====================================================================
-- CLEANUP OLD GUIS / CONNECTIONS / TASKS BEFORE INITIALIZING
-- =====================================================================
if PlayerGui:FindFirstChild("FreezeRocketGui") then
    PlayerGui.FreezeRocketGui:Destroy()
end
if PlayerGui:FindFirstChild("UmbrielFarmOnlyGui") then
    PlayerGui.UmbrielFarmOnlyGui:Destroy()
end
if PlayerGui:FindFirstChild("SpaceSailorKamuiMenu") then
    PlayerGui["SpaceSailorKamuiMenu"]:Destroy()
end

if _G.RocketFreezeConn then
    _G.RocketFreezeConn:Disconnect()
    _G.RocketFreezeConn = nil
end
if _G.UmbrielFarmTask then
    task.cancel(_G.UmbrielFarmTask)
    _G.UmbrielFarmTask = nil
end
if _G.UmbrielCharNoclipConn then
    _G.UmbrielCharNoclipConn:Disconnect()
    _G.UmbrielCharNoclipConn = nil
end
if _G.HidePopupConn then
    _G.HidePopupConn:Disconnect()
    _G.HidePopupConn = nil
end
if _G.HidePopupTask then
    task.cancel(_G.HidePopupTask)
    _G.HidePopupTask = nil
end
if _G.RemoteDetonateRunning then
    _G.RemoteDetonateRunning = false
    task.wait(0.1)
end

-- =====================================================================
-- SHARED STATE & CONFIG
-- =====================================================================
_G.RocketConfig = _G.RocketConfig or {
    Enabled = false,
    Speed = 100,
    GodMode = false,
    ESPEnabled = false,
    OrbESPActive = false,
    VacuumEnabled = false,
    RemoteBombActive = false
}

_G.SavedPositions = _G.SavedPositions or {}
_G.ActiveESP = _G.ActiveESP or {}
_G.OrbObjectsESP = _G.OrbObjectsESP or {}
_G.MyVisitedShips = _G.MyVisitedShips or {}

_G.AutoFarmUmbriel = false
_G.RocketFlySpeed = _G.RocketFlySpeed or 80
_G.CrateFarmSelected = _G.CrateFarmSelected or { Rare = false, Epic = false, Legendary = false, Mythic = false }
_G.BoundRocketModel = nil
_G.FrozenRocketModel = nil

local RocketConfig = _G.RocketConfig

local CelestialBodies = {
    ["Sun"]       = {Path = "Workspace.Planets.Sun",       PrimaryPart = "Core"},
    ["Moon"]      = {Path = "Workspace.Planets.Moon",      PrimaryPart = "Center"},
    ["ISS"]       = {Path = "Workspace.Planetoids.ISS",    PrimaryPart = "Skin"},
    ["Earth"]     = {Path = "Workspace.Planets.Earth",     PrimaryPart = "Center"},
    ["Jupiter"]   = {Path = "Workspace.Planets.Jupiter",   PrimaryPart = "Core"},
    ["Venus"]     = {Path = "Workspace.Planets.Venus",     PrimaryPart = "Center"},
    ["Mercury"]   = {Path = "Workspace.Planets.Mercury",   PrimaryPart = "Center"},
    ["Uranus"]    = {Path = "Workspace.Planets.Uranus",    PrimaryPart = "Core"},
    ["Neptune"]   = {Path = "Workspace.Planets.Neptune",   PrimaryPart = "Core"},
    ["Saturn"]    = {Path = "Workspace.Planets.Saturn",    PrimaryPart = "Core"},
    ["Gonggong"]  = {Path = "Workspace.Planets.Gonggong",  PrimaryPart = "Center"},
    ["Miranda"]   = {Path = "Workspace.Planets.Miranda",   PrimaryPart = "Center"},
    ["Triton"]    = {Path = "Workspace.Planets.Triton",    PrimaryPart = "Center"},
    ["Mars"]      = {Path = "Workspace.Planets.Mars",      PrimaryPart = "Center"},
    ["Phobos"]    = {Path = "Workspace.Planetoids.Phobos", PrimaryPart = "Skin"},
    ["Deimos"]    = {Path = "Workspace.Planetoids.Deimos", PrimaryPart = "Skin"},
    ["Ganymede"]  = {Path = "Workspace.Planets.Ganymede",  PrimaryPart = "Center"},
    ["Europa"]    = {Path = "Workspace.Planets.Europa",    PrimaryPart = "Center"},
    ["Pluto"]     = {Path = "Workspace.Planets.Pluto",     PrimaryPart = "Center"},
    ["Charon"]    = {Path = "Workspace.Planets.Charon",    PrimaryPart = "Center"},
    ["Titan"]     = {Path = "Workspace.Planets.Titan",     PrimaryPart = "Center"},
    ["Enceladus"] = {Path = "Workspace.Planets.Enceladus", PrimaryPart = "Center"},
    ["Callisto"]  = {Path = "Workspace.Planets.Callisto",  PrimaryPart = "Center"},
    ["Io"]        = {Path = "Workspace.Planets.Io",        PrimaryPart = "Center"},
    ["Haumea"]    = {Path = "Workspace.Planets.Haumea",    PrimaryPart = "Center"},
    ["Makemake"]  = {Path = "Workspace.Planets.Makemake",  PrimaryPart = "Center"},
    ["Eris"]      = {Path = "Workspace.Planets.Eris",      PrimaryPart = "Center"},
    ["Sedna"]     = {Path = "Workspace.Planets.Sedna",     PrimaryPart = "Center"},
    ["Mimas"]     = {Path = "Workspace.Planets.Mimas",     PrimaryPart = "Center"},
    ["Planet X"]  = {Path = "Workspace.Planets.Planet X",  PrimaryPart = "Core"},
    ["Umbriel"]   = {Path = "Workspace.Planets.Umbriel",   PrimaryPart = "Center"},
    ["Ceres"]     = {Path = "Workspace.Planets.Ceres",     PrimaryPart = "Center"},
    ["Icarus"]    = {Path = "Workspace.Planetoids.Icarus", PrimaryPart = "Skin"},
    ["Voyager"]   = {Path = "Workspace.Planetoids.Voyager", PrimaryPart = "Skin"},
    ["Voyager 2"] = {Path = "Workspace.Planetoids.Voyager 2", PrimaryPart = "Skin"},
}

-- =====================================================================
-- UMBRIER FARM API
-- =====================================================================
_G.UmbrielFarmApi = _G.UmbrielFarmApi or {}
local Api = _G.UmbrielFarmApi

Api.TARGET_MINERAL_NAMES = {
    "Platinum Nugget 2",
    "Warp Stone 3",
    "Nitrogen Ice 5",
    "Stellar Amorphite 4",
}

local frozenRocket = nil
local savedRocketState = nil

local function isValidRocketModel(model)
    if not model or not model:IsA("Model") or not model.Parent then
        return false
    end
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("BasePart") then
            return true
        end
    end
    return false
end

local function isClientRocketModel(model)
    if not isValidRocketModel(model) then return false end
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("LinearVelocity") or d:IsA("AngularVelocity") or d:IsA("AlignOrientation") or d:IsA("VehicleSeat") or d:IsA("Seat") then
            return true
        end
    end
    return true
end

local EARTH_POS = Vector3.new(-3298.27, 28.55, -1408.00)
local EARTH_RADIUS = 50

local function isPlayerAtEarth()
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")

    if not hrp then
        return false
    end

    return (hrp.Position - EARTH_POS).Magnitude <= 500
end

local function isShipAtEarth(ship)
    if not ship or not ship:IsA("Model") or not ship.Parent then
        return false
    end

    return (ship:GetPivot().Position - EARTH_POS).Magnitude <= EARTH_RADIUS
end

-- =========================================================
-- TRACK NEW ROCKETS AT EARTH
-- =========================================================
_G.PendingEarthRocket = nil

local rocketsFolder = Workspace:WaitForChild("Rockets")

rocketsFolder.ChildAdded:Connect(function(ship)
    task.delay(0.5, function()
        if not _G.AutoFarmUmbriel then return end
        if not isValidRocketModel(ship) then return end
        if not isShipAtEarth(ship) then return end

        if ship ~= _G.BoundRocketModel then
            _G.PendingEarthRocket = ship
            print("[RocketSwitch] Phát hiện tàu mới:", ship.Name)
        end
    end)
end)

function Api.getClientRocket()
    local atEarth = isPlayerAtEarth()

    -- Đã có tàu được khóa thì chỉ dùng đúng tàu đó.
    if _G.BoundRocketModel then
        if isValidRocketModel(_G.BoundRocketModel) then
       _G.OldRocketModel =
       _G.BoundRocketModel
            return _G.BoundRocketModel
        end

        -- Mất tàu khi đang ngoài Trái Đất: không tìm tàu khác.
        if not atEarth then
            return nil
        end

        -- Chỉ xóa liên kết cũ khi đã trở về Trái Đất.
        _G.BoundRocketModel = nil
        _G.BoundRocketSpawnPos = nil
    end

    -- Không được chọn tàu mới khi đang ở ngoài Trái Đất.
    if not atEarth then
        return nil
    end

    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local origin = hrp and hrp.Position or EARTH_POS

    -- Ưu tiên tàu người chơi đang ngồi, nếu nó ở gần Trái Đất.
    local hum = char and char:FindFirstChildWhichIsA("Humanoid")
    if hum and hum.SeatPart then
        local seatModel = hum.SeatPart:FindFirstAncestorOfClass("Model")

        if isClientRocketModel(seatModel) and isShipAtEarth(seatModel) then
    _G.BoundRocketModel = seatModel
    _G.BoundRocketSpawnPos = seatModel:GetPivot().Position
    return seatModel
end
    end

    -- Nếu chưa ngồi tàu thì tìm tàu gần nhất ở Trái Đất.
    local rocketsFolder = Workspace:FindFirstChild("Rockets")

    if rocketsFolder then
        local nearest = nil
        local minDist = math.huge

        for _, rocket in ipairs(rocketsFolder:GetChildren()) do
            if isClientRocketModel(rocket) and isShipAtEarth(rocket) then
                local dist = (rocket:GetPivot().Position - origin).Magnitude

                if dist < minDist then
                    minDist = dist
                    nearest = rocket
                end
            end
        end

        if nearest then
    _G.BoundRocketModel = nearest
    _G.BoundRocketSpawnPos = nearest:GetPivot().Position
    return nearest
end
    end

    return nil
end

function Api.freezeRocketClient(rocket, noclip)
    if not isValidRocketModel(rocket) then return end

    if frozenRocket == rocket then
        -- Đúng tàu đang Freeze: giữ nguyên trạng thái và dữ liệu gốc.
        return
    end

    if frozenRocket then
        -- Chọn tàu khác: khôi phục tàu cũ trước.
        Api.unfreezeRocketClient()
    end

    frozenRocket = rocket
    _G.FrozenRocketModel = rocket
    savedRocketState = {}

    for _, desc in ipairs(rocket:GetDescendants()) do
        if desc:IsA("BasePart") then
            savedRocketState[desc] = {
                Anchored = desc.Anchored,
                CanCollide = desc.CanCollide
            }
            desc.Anchored = true
            desc.AssemblyLinearVelocity = Vector3.zero
            desc.AssemblyAngularVelocity = Vector3.zero
            if noclip then
                desc.CanCollide = false
            end
        elseif desc:IsA("LinearVelocity") or desc:IsA("AngularVelocity") or desc:IsA("AlignOrientation") then
            savedRocketState[desc] = desc.Enabled
            desc.Enabled = false
        end
    end

    _G.RocketFreezeConn = RunService.Heartbeat:Connect(function()
        if not _G.AutoFarmUmbriel or not isValidRocketModel(rocket) then return end
        for _, desc in ipairs(rocket:GetDescendants()) do
            if desc:IsA("BasePart") then
                if not desc.Anchored then desc.Anchored = true end
                if noclip and desc.CanCollide then desc.CanCollide = false end
                desc.AssemblyLinearVelocity = Vector3.zero
                desc.AssemblyAngularVelocity = Vector3.zero
            elseif desc:IsA("LinearVelocity") or desc:IsA("AngularVelocity") or desc:IsA("AlignOrientation") then
                if desc.Enabled then desc.Enabled = false end
            end
        end
    end)
end

function Api.unfreezeRocketClient()
    if _G.RocketFreezeConn then
        _G.RocketFreezeConn:Disconnect()
        _G.RocketFreezeConn = nil
    end
    if frozenRocket and savedRocketState then
        for obj, oldVal in pairs(savedRocketState) do
            if obj and obj.Parent then
                if obj:IsA("BasePart") and type(oldVal) == "table" then
                    obj.Anchored = oldVal.Anchored
                    obj.CanCollide = oldVal.CanCollide
                elseif obj:IsA("LinearVelocity") or obj:IsA("AngularVelocity") or obj:IsA("AlignOrientation") then
                    obj.Enabled = oldVal
                end
            end
        end
    end
    frozenRocket = nil
    savedRocketState = nil
    _G.FrozenRocketModel = nil
end

function Api.setCharNoclip(enabled)
    if _G.UmbrielCharNoclipConn then
        _G.UmbrielCharNoclipConn:Disconnect()
        _G.UmbrielCharNoclipConn = nil
    end
    if enabled then
        _G.UmbrielCharNoclipConn = RunService.Stepped:Connect(function()
            local char = LocalPlayer.Character
            if not char then return end
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CanCollide = false
                end
            end
        end)
    end
end

function Api.getRocketHalfBackPos(rocket)
    if not isValidRocketModel(rocket) then return nil end
    local pivot = rocket:GetPivot()
    local _, size = rocket:GetBoundingBox()
    local halfBackOffset = math.clamp(size.Z * 0.18, 1.5, 8)
    return pivot.Position - (pivot.LookVector * halfBackOffset) + Vector3.new(0, 1.5, 0)
end

function Api.getSeatedModel()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildWhichIsA("Humanoid")
    if hum and hum.SeatPart then
        return hum.SeatPart:FindFirstAncestorOfClass("Model")
    end
    return nil
end

function Api.isSeatedInRocket(rocket)
    local seatModel = Api.getSeatedModel()
    if not seatModel then return false end
    if not rocket then return true end
    return seatModel == rocket or seatModel:IsDescendantOf(rocket)
end

function Api.invokeGetOut()
    local events = ReplicatedStorage:FindFirstChild("Events")
    local commonFunc = events and events:FindFirstChild("CommonFunction")
    if commonFunc and commonFunc:IsA("RemoteFunction") then
        pcall(function()
            commonFunc:InvokeServer("getOut", {})
        end)
        return true
    end
    return false
end

local resetCharacterAndWaitRespawn

function Api.boardRocketAndWait2s(rocket, maxWaitSeconds)
    if not isValidRocketModel(rocket) then return false end

    local spawnPos = _G.BoundRocketSpawnPos
    if not spawnPos then
        warn("Missing bound rocket spawn position")
        return false
    end

    local boardStartedAt = os.clock()
    while _G.AutoFarmUmbriel
        and isValidRocketModel(rocket)
        and (not maxWaitSeconds or os.clock() - boardStartedAt < maxWaitSeconds) do
        local seatedModel = Api.getSeatedModel()

        if seatedModel then
            if seatedModel == rocket or seatedModel:IsDescendantOf(rocket) then
                break
            end

            local seatedPos = seatedModel:GetPivot().Position
            local distance = (seatedPos - spawnPos).Magnitude

            if distance > 50 then
    Api.invokeGetOut()

    repeat
        task.wait(0.1)
        seatedModel = Api.getSeatedModel()
    until not _G.AutoFarmUmbriel
        or not seatedModel
        or (maxWaitSeconds and os.clock() - boardStartedAt >= maxWaitSeconds)

    if not _G.AutoFarmUmbriel then
        return false
    end

    -- Khi Sedna dùng timeout, trả quyền xử lý phục hồi cho Watchdog,
    -- không tự reset lồng bên trong hàm lên tàu.
    if maxWaitSeconds and os.clock() - boardStartedAt >= maxWaitSeconds then
        return false
    end

    -- Chờ 3 giây rồi reset nhân vật
    task.wait(3)

    if not _G.AutoFarmUmbriel then
        return false
    end

    local newChar = resetCharacterAndWaitRespawn()

    if not newChar or not _G.AutoFarmUmbriel then
        return false
    end

    -- Chờ nhân vật hồi sinh ổn định
    task.wait(1)

            else
                task.wait(1.0)
                continue
            end
        end

        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local targetPos = Api.getRocketHalfBackPos(rocket)

        if hrp and targetPos then
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.CFrame = CFrame.new(targetPos)
        end

        task.wait(1.0)
    end

    if not _G.AutoFarmUmbriel or not Api.isSeatedInRocket(rocket) then
        return false
    end

    task.wait(2)
    return _G.AutoFarmUmbriel and Api.isSeatedInRocket(rocket)
end

function Api.boardRocketForReturn(rocket)
    if not isValidRocketModel(rocket) then
        return false
    end

    local startTime = os.clock()
    local requestedGetOut = false
    local stableTime = 0

    while _G.AutoFarmUmbriel
        and isValidRocketModel(rocket)
        and os.clock() - startTime < 12 do

        local seatedModel = Api.getSeatedModel()

        if seatedModel then
            if seatedModel == rocket
                or seatedModel:IsDescendantOf(rocket) then

                stableTime += 0.15

                if stableTime >= 0.6 then
                    task.wait(1)

                    return _G.AutoFarmUmbriel
                        and isValidRocketModel(rocket)
                        and Api.isSeatedInRocket(rocket)
                end
            else
                stableTime = 0

                -- Chỉ yêu cầu rời tàu khác một lần
                if not requestedGetOut then
                    Api.invokeGetOut()
                    requestedGetOut = true
                end
            end
        else
            requestedGetOut = false
            stableTime = 0

            -- Chỉ đưa nhân vật đến vị trí lên tàu khi đã rời ghế
            local char = LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local targetPos = Api.getRocketHalfBackPos(rocket)

            if hrp and targetPos then
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.CFrame = CFrame.new(targetPos)
            end
        end

        task.wait(0.15)
    end

    return false
end

function Api.getEarthPos()
    local planets = Workspace:FindFirstChild("Planets")
    local earth = planets and planets:FindFirstChild("Earth")
    if earth then
        return earth:IsA("Model") and earth:GetPivot().Position or earth.Position
    end
    return nil
end

function Api.getUmbrielModel()
    local planets = Workspace:FindFirstChild("Planets")
    return planets and planets:FindFirstChild("Umbriel")
end

function Api.getMineralsFolder()
    local umbriel = Api.getUmbrielModel()
    return umbriel and umbriel:FindFirstChild("Minerals")
end

function Api.getMineralInfo(obj)
    if not obj or not obj.Parent then return nil, nil end
    if obj:IsA("BasePart") then
        return obj.Position, obj.Size
    elseif obj:IsA("Model") then
        local cf, size = obj:GetBoundingBox()
        return cf.Position, size
    end
    local part = obj:FindFirstChildWhichIsA("BasePart", true)
    return part and part.Position or nil, part and part.Size or Vector3.new(4, 4, 4)
end

function Api.getMineralPos(obj)
    return select(1, Api.getMineralInfo(obj))
end

function Api.tpRocketAndCharTo(rocket, destPos)
    if not destPos or not isValidRocketModel(rocket) then
        return false
    end

    -- Chỉ TP khi nhân vật đang ngồi đúng tàu.
    if not Api.isSeatedInRocket(rocket) then
        return false
    end

    local originPivot = rocket:GetPivot()

    for attempt = 1, 3 do
        if not _G.AutoFarmUmbriel or not isValidRocketModel(rocket) then
            break
        end

        for _ = 1, 5 do
            if not _G.AutoFarmUmbriel or not isValidRocketModel(rocket) then
                break
            end

            rocket:PivotTo(CFrame.new(destPos))
            RunService.Heartbeat:Wait()
        end

        if not _G.AutoFarmUmbriel or not isValidRocketModel(rocket) then
            break
        end

        task.wait(0.2)

        local rocketPos = rocket:GetPivot().Position
        local rocketArrived = (rocketPos - destPos).Magnitude <= 120

        -- Chờ trạng thái ngồi được đồng bộ sau dịch chuyển.
        local seatDeadline = os.clock() + 1.5

        while rocketArrived
            and _G.AutoFarmUmbriel
            and isValidRocketModel(rocket)
            and not Api.isSeatedInRocket(rocket)
            and os.clock() < seatDeadline do
            task.wait(0.1)
        end

        if rocketArrived
            and Api.isSeatedInRocket(rocket) then
            return true
        end

        task.wait(0.3)
    end

    -- TP thất bại: khôi phục tàu về vị trí ban đầu.
    if isValidRocketModel(rocket) then
        for _ = 1, 5 do
            rocket:PivotTo(originPivot)
            RunService.Heartbeat:Wait()
        end
    end

    return false
end

function Api.leavePlanetAway(rocket, planetPos)
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local basePos = (hrp and hrp.Position) or (isValidRocketModel(rocket) and rocket:GetPivot().Position) or Vector3.zero

    local awayDir = Vector3.new(0, 1, 0)
    if planetPos then
        local delta = basePos - planetPos
        if delta.Magnitude > 1 then
            awayDir = delta.Unit
        end
    end

    local escapePos = basePos + (awayDir * 700) + Vector3.new(0, 250, 0)
    Api.tpRocketAndCharTo(rocket, escapePos)
    task.wait(0.35)
end

function Api.getUmbrielTargetPos()
    local mineralsFolder = Api.getMineralsFolder()
    if mineralsFolder then
        for _, obj in ipairs(mineralsFolder:GetChildren()) do
            local pos = Api.getMineralPos(obj)
            if pos then
                return pos + Vector3.new(0, 22, 0)
            end
        end
    end

    local umbriel = Api.getUmbrielModel()
    if umbriel then
        if umbriel:IsA("Model") then
            if umbriel.PrimaryPart then
                return umbriel.PrimaryPart.Position + Vector3.new(0, umbriel.PrimaryPart.Size.Y * 0.5 + 15, 0)
            end
            return umbriel:GetPivot().Position + Vector3.new(0, 25, 0)
        elseif umbriel:IsA("BasePart") then
            return umbriel.Position + Vector3.new(0, umbriel.Size.Y * 0.5 + 15, 0)
        end
    end
    return nil
end

function Api.hasArrivedAtUmbriel(rocket, destPos)
    if not destPos or not isValidRocketModel(rocket) then
        return false
    end

    if not Api.isSeatedInRocket(rocket) then
        return false
    end

    local rocketPos = rocket:GetPivot().Position
    if (rocketPos - destPos).Magnitude > 120 then
        return false
    end

    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end

    -- Nhân vật phải thực sự đi cùng tàu.
    return (hrp.Position - rocketPos).Magnitude <= 120
        and Api.getUmbrielModel() ~= nil
end

function Api.getOutOfRocket(rocket, umbrielDest)
    if not Api.hasArrivedAtUmbriel(rocket, umbrielDest) then
        return false
    end

    if not Api.invokeGetOut() then
        return false
    end

    local deadline = os.clock() + 3

    repeat
        task.wait(0.1)

        if not _G.AutoFarmUmbriel then
            return false
        end

    until not Api.isSeatedInRocket(rocket)
        or os.clock() >= deadline

    return not Api.isSeatedInRocket(rocket)
end

function Api.keepOutOfRocketUntilReady(rocket, count)
    if count >= 4 or not isValidRocketModel(rocket) then return end
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then
        local rPos = rocket:GetPivot().Position
        local delta = hrp.Position - rPos
        if delta.Magnitude < 16 then
            local pushDir = delta.Magnitude > 0.1 and delta.Unit or Vector3.new(0, 0, 1)
            hrp.CFrame = CFrame.new(rPos + (pushDir * 18) + Vector3.new(0, 3, 0))
        end
    end
end

local function getPlanetTargetPrimary(planetName)
    local config = CelestialBodies[planetName]
    if not config then
        warn("[PlanetTP] Không tìm thấy cấu hình:", planetName)
        return nil
    end

    local current = game
    for partName in string.gmatch(config.Path, "[^%.]+") do
        current = current:FindFirstChild(partName)
        if not current then
            warn("[PlanetTP] Không tìm thấy đường dẫn:", config.Path)
            return nil
        end
    end

    if current:IsA("BasePart") then
        return current
    end

    local targetPrimary = current:FindFirstChild(config.PrimaryPart, true)

    if not targetPrimary or not targetPrimary:IsA("BasePart") then
        warn("[PlanetTP] Không tìm thấy PrimaryPart:", config.PrimaryPart)
        return nil
    end

    return targetPrimary
end

local function getPlanetDestination(planetName)
    local targetPrimary = getPlanetTargetPrimary(planetName)
    if not targetPrimary then
        return nil
    end

    local H = 50

    if planetName == "Sun"
        or planetName == "Jupiter"
        or planetName == "Uranus"
        or planetName == "Neptune"
        or planetName == "Saturn" then
        H = 500

    elseif planetName == "Haumea" then
        H = 80
    elseif planetName == "Planet X" then
        H = 350
    elseif planetName == "Sedna" then
        H = 90
    elseif planetName == "Phobos" or
           planetName == "Deimos" then
        H = 80
    end

    return targetPrimary.Position + Vector3.new(0, H, 0)
end

-- Freeze Manager riêng cho Planet TP
local PlanetTPFrozenRocketModel = nil
local PlanetTPFrozenRocketState = nil
local PlanetTPFreezeConn = nil

local function planetTPFreezeShuttle(rocket)
    if not isValidRocketModel(rocket) then
        return false
    end

    if PlanetTPFrozenRocketModel == rocket then
        return true
    end

    if PlanetTPFrozenRocketModel then
        -- Khôi phục tàu Planet TP cũ trước khi đổi tàu
        if PlanetTPFreezeConn then
            PlanetTPFreezeConn:Disconnect()
            PlanetTPFreezeConn = nil
        end

        if PlanetTPFrozenRocketState then
            for obj, oldVal in pairs(PlanetTPFrozenRocketState) do
                if obj and obj.Parent then
                    if obj:IsA("BasePart") and type(oldVal) == "table" then
                        obj.Anchored = oldVal.Anchored
                        obj.CanCollide = oldVal.CanCollide
                    elseif obj:IsA("LinearVelocity")
                        or obj:IsA("AngularVelocity")
                        or obj:IsA("AlignOrientation") then
                        obj.Enabled = oldVal
                    end
                end
            end
        end

        PlanetTPFrozenRocketModel = nil
        PlanetTPFrozenRocketState = nil
    end

    PlanetTPFrozenRocketModel = rocket
    PlanetTPFrozenRocketState = {}

    for _, desc in ipairs(rocket:GetDescendants()) do
        if desc:IsA("BasePart") then
            PlanetTPFrozenRocketState[desc] = {
                Anchored = desc.Anchored,
                CanCollide = desc.CanCollide
            }

            desc.Anchored = true
            desc.AssemblyLinearVelocity = Vector3.zero
            desc.AssemblyAngularVelocity = Vector3.zero

        elseif desc:IsA("LinearVelocity")
            or desc:IsA("AngularVelocity")
            or desc:IsA("AlignOrientation") then

            PlanetTPFrozenRocketState[desc] = desc.Enabled
            desc.Enabled = false
        end
    end

    PlanetTPFreezeConn = RunService.Heartbeat:Connect(function()
        if PlanetTPFrozenRocketModel ~= rocket
            or not isValidRocketModel(rocket) then
            return
        end

        for _, desc in ipairs(rocket:GetDescendants()) do
            if desc:IsA("BasePart") then
                if not desc.Anchored then
                    desc.Anchored = true
                end

                desc.AssemblyLinearVelocity = Vector3.zero
                desc.AssemblyAngularVelocity = Vector3.zero

            elseif desc:IsA("LinearVelocity")
                or desc:IsA("AngularVelocity")
                or desc:IsA("AlignOrientation") then

                if desc.Enabled then
                    desc.Enabled = false
                end
            end
        end
    end)

    return true
end

local function planetTPUnfreezeShuttle()
    if PlanetTPFreezeConn then
        PlanetTPFreezeConn:Disconnect()
        PlanetTPFreezeConn = nil
    end

    if PlanetTPFrozenRocketState then
        for obj, oldVal in pairs(PlanetTPFrozenRocketState) do
            if obj and obj.Parent then
                if obj:IsA("BasePart") and type(oldVal) == "table" then
                    obj.Anchored = oldVal.Anchored
                    obj.CanCollide = oldVal.CanCollide

                elseif obj:IsA("LinearVelocity")
                    or obj:IsA("AngularVelocity")
                    or obj:IsA("AlignOrientation") then

                    obj.Enabled = oldVal
                end
            end
        end
    end

    PlanetTPFrozenRocketModel = nil
    PlanetTPFrozenRocketState = nil
end

local function planetTPPrepareShuttle(rocket)
    if not isValidRocketModel(rocket) then
        warn("[PlanetTP] Shuttle không hợp lệ")
        return false
    end

    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")

    if not hrp then
        warn("[PlanetTP] Không tìm thấy nhân vật")
        return false
    end

    -- Đóng băng đúng Shuttle được chọn
    if not planetTPFreezeShuttle(rocket) then
        warn("[PlanetTP] Không thể Freeze Shuttle")
        return false
    end

    -- Tính vị trí trước mặt nhân vật
    local frontPos =
        hrp.Position
        + hrp.CFrame.LookVector * 15
        + Vector3.new(0, 7.5, 0)

    -- Giữ nguyên hướng Shuttle
    local oldPivot = rocket:GetPivot()
    local rotation = oldPivot - oldPivot.Position

    -- Kéo Shuttle đến trước mặt
    rocket:PivotTo(CFrame.new(frontPos) * rotation)

    -- Chờ Shuttle ổn định
    task.wait(2)

    -- Chờ người chơi tự lên đúng Shuttle
    local startTime = os.clock()

    while isValidRocketModel(rocket)
        and os.clock() - startTime < 30 do

        if Api.isSeatedInRocket(rocket) then
            return true
        end

        task.wait(0.1)
    end

    warn("[PlanetTP] Người chơi chưa lên Shuttle")
    return false
end

local function planetTPTeleportShuttle(rocket, destPos)
    if not destPos or not isValidRocketModel(rocket) then
        warn("[PlanetTP] Shuttle hoặc tọa độ đích không hợp lệ")
        return false
    end

    if not Api.isSeatedInRocket(rocket) then
        warn("[PlanetTP] Nhân vật chưa ngồi đúng Shuttle")
        return false
    end

    -- Giữ nguyên hướng Shuttle
    local oldPivot = rocket:GetPivot()
    local rotation = oldPivot - oldPivot.Position
    local targetPivot = CFrame.new(destPos) * rotation

    -- Thử dịch chuyển tối đa 3 lượt
    for attempt = 1, 3 do
        if not isValidRocketModel(rocket) then
            return false
        end

        if not Api.isSeatedInRocket(rocket) then
            warn("[PlanetTP] Nhân vật đã rời Shuttle")
            return false
        end

        -- Lặp PivotTo 5 lần để đồng bộ dịch chuyển
        for _ = 1, 5 do
            if not isValidRocketModel(rocket)
                or not Api.isSeatedInRocket(rocket) then
                return false
            end

            rocket:PivotTo(targetPivot)
            RunService.Heartbeat:Wait()
        end

        task.wait(0.2)

        local currentPos = rocket:GetPivot().Position
        local arrived = (currentPos - destPos).Magnitude <= 120

        if arrived and Api.isSeatedInRocket(rocket) then
            return true
        end

        task.wait(0.3)
    end

    warn("[PlanetTP] Dịch chuyển Shuttle thất bại")
    return false
end

local function planetTPLeaveCurrentPlanet(rocket, planetPos)
    if not isValidRocketModel(rocket)
        or not Api.isSeatedInRocket(rocket) then

        warn("[PlanetTP] Không thể thoát hành tinh: chưa ngồi trên Shuttle")
        return false
    end

    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")

    local basePos =
        (hrp and hrp.Position)
        or rocket:GetPivot().Position

    -- Giữ nguyên cách tính hướng thoát của Farm.
    local awayDir = Vector3.new(0, 1, 0)

    if planetPos then
        local delta = basePos - planetPos

        if delta.Magnitude > 1 then
            awayDir = delta.Unit
        end
    end

    local escapePos =
        basePos
        + awayDir * 700
        + Vector3.new(0, 250, 0)

    warn("[PlanetTP] Đang rời hành tinh hiện tại...")

    -- Dùng helper Planet TP, không gọi hàm Farm bị khóa.
    if not planetTPTeleportShuttle(rocket, escapePos) then
        warn("[PlanetTP] Không thể thoát khỏi hành tinh hiện tại")
        return false
    end

    task.wait(0.35)

    return isValidRocketModel(rocket)
        and Api.isSeatedInRocket(rocket)
end

local PlanetTPBusy = false
local PlanetTPReleaseToken = 0
local PlanetTPQueuedPlanet = nil

local function planetTPExitShuttle(rocket)
    if not isValidRocketModel(rocket) then
        warn("[PlanetTP] Shuttle không hợp lệ")
        return false
    end

    -- Xác nhận đúng Shuttle Planet TP đang Freeze
    if PlanetTPFrozenRocketModel ~= rocket then
        warn("[PlanetTP] Không khớp Shuttle Planet TP đang Freeze")
        return false
    end

    warn("[PlanetTP] Đã đến nơi. Chờ người chơi tự rời Shuttle...")

    -- Chờ người chơi tự GetOut
    while isValidRocketModel(rocket)
        and Api.isSeatedInRocket(rocket) do
        task.wait(0.1)
    end

    if not isValidRocketModel(rocket) then
        warn("[PlanetTP] Shuttle không còn hợp lệ")
        return false
    end

    -- Đếm đủ 4 giây sau khi người chơi rời ghế.
    -- Nếu ngồi lại trong lúc đếm, chờ rời ghế rồi đếm lại.
    while true do
        local stillSeated = false

        for _ = 1, 100 do
            task.wait(0.1)

            if not isValidRocketModel(rocket) then
                warn("[PlanetTP] Shuttle không còn hợp lệ")
                return false
            end

            if Api.isSeatedInRocket(rocket) then
                stillSeated = true
                break
            end
        end

        if not stillSeated then
            break
        end

        warn("[PlanetTP] Người chơi đã ngồi lại, chờ rời ghế...")
        while isValidRocketModel(rocket)
            and Api.isSeatedInRocket(rocket) do
            task.wait(0.1)
        end
    end

    -- Xác nhận lại đúng Shuttle Planet TP đang Freeze
    if PlanetTPFrozenRocketModel ~= rocket then
        warn("[PlanetTP] Shuttle Planet TP đã thay đổi")
        return false
    end

    -- Có chuyến tiếp theo: giữ nguyên Freeze
    if PlanetTPQueuedPlanet then
        print("[PlanetTP] Có chuyến tiếp theo, giữ Shuttle Freeze")
        return true
    end

    -- Không có chuyến tiếp theo: nâng và giải phóng Freeze
    local currentPivot = rocket:GetPivot()
    rocket:PivotTo(currentPivot + Vector3.new(0, 10000, 0))

    planetTPUnfreezeShuttle()

    return true
end

local function getCurrentPlanetPosition()
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local planets = Workspace:FindFirstChild("Planets")

    if not hrp or not planets then
        return nil
    end

    local nearestPart = nil
    local nearestDistance = math.huge

    for _, planet in ipairs(planets:GetChildren()) do
        local part = nil

        if planet:IsA("Model") then
            part = planet.PrimaryPart
                or planet:FindFirstChildWhichIsA("BasePart", true)
        elseif planet:IsA("BasePart") then
            part = planet
        end

        if part then
            local distance = (hrp.Position - part.Position).Magnitude

            if distance < nearestDistance then
                nearestDistance = distance
                nearestPart = part
            end
        end
    end

    return nearestPart and nearestPart.Position or nil
end

-- Planet TP Shuttle Manager: độc lập với Farm
local PlanetTPBoundShuttle = nil
local PlanetTPBoundSpawnPos = nil

local PlanetTPReferenceSpawnPos = Vector3.new(
    -3298.232666015625,
    45.5761833190918,
    -1409.7532958984375
)

-- Lưu tọa độ spawn theo từng Model
local PlanetTPSpawnPositions = setmetatable({}, {__mode = "k"})

local function isPlanetTPShuttle(rocket)
    return rocket
        and rocket:IsA("Model")
        and string.match(rocket.Name, "^Shuttle%d+$") ~= nil
end

-- Ghi nhận Shuttle mới khi Model đã được tạo đủ
local function trackPlanetTPShuttle(rocket)
    if not isPlanetTPShuttle(rocket) then
        return
    end

    local rocketsFolder = Workspace:FindFirstChild("Rockets")
    if not rocketsFolder then
        return
    end

    local deadline = os.clock() + 5

    repeat
        if rocket.Parent ~= rocketsFolder then
            return
        end

        if isValidRocketModel(rocket) then
            local spawnPos = rocket:GetPivot().Position
            PlanetTPSpawnPositions[rocket] = spawnPos

            print("[PlanetTP] Đã ghi nhận:", rocket.Name)
            print("[PlanetTP] Khoảng cách mốc:",
                (spawnPos - PlanetTPReferenceSpawnPos).Magnitude)
            return
        end

        task.wait(0.1)
    until os.clock() >= deadline

    warn("[PlanetTP] Không thể ghi nhận Shuttle:", rocket.Name)
end

-- Kết nối theo dõi Shuttle
local planetTPFolder = Workspace:FindFirstChild("Rockets")

if planetTPFolder then
    planetTPFolder.ChildAdded:Connect(trackPlanetTPShuttle)

    -- Ghi nhận các Shuttle đã tồn tại
    for _, rocket in ipairs(planetTPFolder:GetChildren()) do
        if isPlanetTPShuttle(rocket) then
            task.spawn(trackPlanetTPShuttle, rocket)
        end
    end
else
    warn("[PlanetTP] Không tìm thấy Workspace.Rockets")
end

-- Chọn Shuttle cho Planet TP
local function getNearestPlanetTPShuttle()
    local rocketsFolder = Workspace:FindFirstChild("Rockets")

    if not rocketsFolder then
        warn("[PlanetTP] Không tìm thấy Workspace.Rockets")
        return nil
    end

    -- Tìm Shuttle mới có tọa độ spawn trong phạm vi 50 studs
    local bestShuttle = nil
    local bestDistance = 50

    for _, rocket in ipairs(rocketsFolder:GetChildren()) do
        if isPlanetTPShuttle(rocket)
            and isValidRocketModel(rocket)
            and rocket ~= PlanetTPBoundShuttle then

            local spawnPos = PlanetTPSpawnPositions[rocket]

-- Nếu chưa được tracker ghi nhận, thử ghi nhận ngay
if not spawnPos and isValidRocketModel(rocket) then
    spawnPos = rocket:GetPivot().Position
    PlanetTPSpawnPositions[rocket] = spawnPos
end

if spawnPos then
                local distance =
                    (spawnPos - PlanetTPReferenceSpawnPos).Magnitude

                if distance <= bestDistance then
                    bestDistance = distance
                    bestShuttle = rocket
                end
            end
        end
    end

    -- Có Shuttle mới hợp lệ thì chuyển bind
    if bestShuttle then
        PlanetTPBoundShuttle = bestShuttle
        PlanetTPBoundSpawnPos = PlanetTPSpawnPositions[bestShuttle]

        print("[PlanetTP] Đã bind Shuttle mới:", bestShuttle.Name)
        print("[PlanetTP] Khoảng cách:", bestDistance)

        return bestShuttle
    end

    -- Giữ nguyên Model đã bind nếu nó vẫn tồn tại
    if PlanetTPBoundShuttle
        and PlanetTPBoundShuttle.Parent == rocketsFolder
        and isValidRocketModel(PlanetTPBoundShuttle) then

        return PlanetTPBoundShuttle
    end

    warn("[PlanetTP] Không tìm thấy Shuttle phù hợp")
    return nil
end

local function runPlanetTP(planetName)
    if PlanetTPBusy then
        warn("[PlanetTP] Đang có chuyến TP khác chạy")
        return false
    end

    if _G.AutoFarmUmbriel then
        warn("[PlanetTP] Hãy tắt Farm trước")
        return false
    end

    local rocket = getNearestPlanetTPShuttle()

    if not isValidRocketModel(rocket) then
        warn("[PlanetTP] Không tìm thấy Shuttle")
        return false
    end

    -- Chỉ kiểm tra Freeze thuộc hệ thống Planet TP
if PlanetTPFrozenRocketModel
    and PlanetTPFrozenRocketModel ~= rocket then

    warn("[PlanetTP] Đang có Shuttle khác được Planet TP Freeze")
    return false
end

    PlanetTPBusy = true

    local success, result = pcall(function()

        -- Bước 1: Chuẩn bị Shuttle và lên tàu
        if not planetTPPrepareShuttle(rocket) then
            return false
        end

        if not isValidRocketModel(rocket)
            or not Api.isSeatedInRocket(rocket) then

            warn("[PlanetTP] Chưa xác nhận được ghế trên Shuttle")
            return false
        end

        -- Bước 2: Thoát khỏi hành tinh hiện tại
        local currentPlanetPos = getCurrentPlanetPosition()

        if not planetTPLeaveCurrentPlanet(
            rocket,
            currentPlanetPos
        ) then
            return false
        end

        -- Bước 3: Chờ hành tinh đích được tải
        warn("[PlanetTP] Đang tìm vị trí hành tinh đích...")

        local destPos = nil
        local startTime = os.clock()

        while os.clock() - startTime < 20 do
            if not isValidRocketModel(rocket)
                or not Api.isSeatedInRocket(rocket) then
                return false
            end

            destPos = getPlanetDestination(planetName)

            if destPos then
                break
            end

            task.wait(0.5)
        end

        if not destPos then
            warn("[PlanetTP] Không lấy được vị trí thật của hành tinh đích")
            return false
        end

        -- Bước 4: TP Shuttle đến hành tinh đích
        if not planetTPTeleportShuttle(rocket, destPos) then
            return false
        end

        -- Bước 5: GetOut và xử lý Freeze
        return planetTPExitShuttle(rocket)
    end)

    -- Kết thúc chuyến hiện tại
PlanetTPBusy = false

-- Nếu thất bại và nhân vật không còn ngồi trên tàu,
-- giải phóng Freeze riêng của Planet TP.
if not (success and result == true) then
    if not Api.isSeatedInRocket(rocket) then
        planetTPUnfreezeShuttle()
    end
end

    -- Chỉ lấy chuyến tiếp theo nếu chuyến hiện tại thành công
    if success and result == true then
        local queuedPlanet = PlanetTPQueuedPlanet
        PlanetTPQueuedPlanet = nil

        if queuedPlanet then
            print("[PlanetTP] Bắt đầu chuyến tiếp theo:", queuedPlanet)

            task.defer(function()
                runPlanetTP(queuedPlanet)
            end)
        end
    else
        -- Chuyến thất bại: hủy hàng đợi
        PlanetTPQueuedPlanet = nil

        if not success then
            warn("[PlanetTP] Lỗi:", result)
        end
    end

    return success and result == true
end

-- =====================================================================
-- UI BUILD (WITH TOP-LEFT TAB SWITCHER: TAB 1 CHỨC NĂNG | TAB 2 FARM)
-- =====================================================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "SpaceSailorKamuiMenu"
ScreenGui.ResetOnSpawn = false
ScreenGui.DisplayOrder = 10
ScreenGui.Parent = PlayerGui

local function makeDraggable(uiComponent)
    local dragging, dragInput, dragStart, startPos
    uiComponent.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true; dragStart = input.Position; startPos = uiComponent.Position
            input.Changed:Connect(function() if input.UserInputState == Enum.UserInputState.End then dragging = false end end)
        end
    end)
    uiComponent.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            local targetPos = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
            TweenService:Create(uiComponent, TweenInfo.new(0.1), {Position = targetPos}):Play()
        end
    end)
end

local ToggleButton = Instance.new("TextButton")
ToggleButton.Name = "ToggleButton"
ToggleButton.Size = UDim2.new(0, 110, 0, 45)
ToggleButton.Position = UDim2.new(0.05, 0, 0.1, 0)
ToggleButton.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
ToggleButton.Text = "Mở Menu"
ToggleButton.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleButton.Font = Enum.Font.SourceSansBold
ToggleButton.TextSize = 16
ToggleButton.ZIndex = 5
ToggleButton.Parent = ScreenGui
Instance.new("UICorner", ToggleButton).CornerRadius = UDim.new(0, 8)
makeDraggable(ToggleButton)

local QuickSpeedButton = Instance.new("TextButton")
QuickSpeedButton.Name = "QuickSpeedButton"
QuickSpeedButton.Size = UDim2.new(0, 55, 0, 55)
QuickSpeedButton.Position = UDim2.new(0.85, 0, 0.4, 0)
QuickSpeedButton.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
QuickSpeedButton.Text = "SPEED\nOFF"
QuickSpeedButton.TextColor3 = Color3.fromRGB(255, 255, 255)
QuickSpeedButton.Font = Enum.Font.SourceSansBold
QuickSpeedButton.TextSize = 12
QuickSpeedButton.ZIndex = 5
QuickSpeedButton.Parent = ScreenGui
Instance.new("UICorner", QuickSpeedButton).CornerRadius = UDim.new(1, 0)
makeDraggable(QuickSpeedButton)

local RemoteDetonateBtn = Instance.new("TextButton")
RemoteDetonateBtn.Name = "RemoteDetonateBtn"
RemoteDetonateBtn.Size = UDim2.new(0, 55, 0, 55)
RemoteDetonateBtn.Position = UDim2.new(0.85, 0, 0.4, 60)
RemoteDetonateBtn.BackgroundColor3 = Color3.fromRGB(200, 0, 0)
RemoteDetonateBtn.Text = "DETONATE\nWARP"
RemoteDetonateBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
RemoteDetonateBtn.Font = Enum.Font.SourceSansBold
RemoteDetonateBtn.TextSize = 9
RemoteDetonateBtn.ZIndex = 5
RemoteDetonateBtn.Visible = false
RemoteDetonateBtn.Parent = ScreenGui
Instance.new("UICorner", RemoteDetonateBtn).CornerRadius = UDim.new(1, 0)
makeDraggable(RemoteDetonateBtn)

local MainMenu = Instance.new("Frame")
MainMenu.Name = "MainMenu"
MainMenu.Size = UDim2.new(0, 440, 0, 350)
MainMenu.Position = UDim2.new(0.5, -220, 0.5, -175)
MainMenu.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
MainMenu.Visible = false
MainMenu.ZIndex = 2
MainMenu.Parent = ScreenGui
Instance.new("UICorner", MainMenu).CornerRadius = UDim.new(0, 12)
makeDraggable(MainMenu)

-- Nút nhỏ góc trên bên trái của menu để chuyển Tab 1 (Chức Năng) <-> Tab 2 (Farm)
local TabSwitchBtn = Instance.new("TextButton")
TabSwitchBtn.Name = "TabSwitchBtn"
TabSwitchBtn.Size = UDim2.new(0, 92, 0, 26)
TabSwitchBtn.Position = UDim2.new(0, 10, 0, 7)
TabSwitchBtn.BackgroundColor3 = Color3.fromRGB(55, 55, 75)
TabSwitchBtn.Text = "Tab 2: Farm"
TabSwitchBtn.TextColor3 = Color3.fromRGB(255, 230, 120)
TabSwitchBtn.Font = Enum.Font.SourceSansBold
TabSwitchBtn.TextSize = 12
TabSwitchBtn.ZIndex = 6
TabSwitchBtn.Parent = MainMenu
Instance.new("UICorner", TabSwitchBtn).CornerRadius = UDim.new(0, 6)

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Size = UDim2.new(1, 0, 0, 40)
TitleLabel.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
TitleLabel.Text = "SPACE SAILOR UTILITIES"
TitleLabel.TextColor3 = Color3.fromRGB(0, 255, 128)
TitleLabel.Font = Enum.Font.SourceSansBold
TitleLabel.TextSize = 15
TitleLabel.ZIndex = 3
TitleLabel.Parent = MainMenu
Instance.new("UICorner", TitleLabel).CornerRadius = UDim.new(0, 12)

-- ---------------- TAB 1: CHỨC NĂNG ----------------
local Tab1Container = Instance.new("Frame")
Tab1Container.Name = "Tab1Container"
Tab1Container.Size = UDim2.new(1, 0, 1, -40)
Tab1Container.Position = UDim2.new(0, 0, 0, 40)
Tab1Container.BackgroundTransparency = 1
Tab1Container.Visible = true
Tab1Container.ZIndex = 3
Tab1Container.Parent = MainMenu

local Divider = Instance.new("Frame")
Divider.Size = UDim2.new(0, 2, 1, -10)
Divider.Position = UDim2.new(0.5, -1, 0, 5)
Divider.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
Divider.ZIndex = 3
Divider.Parent = Tab1Container

local LeftFrame = Instance.new("Frame")
LeftFrame.Size = UDim2.new(0.5, -20, 1, -10)
LeftFrame.Position = UDim2.new(0, 15, 0, 5)
LeftFrame.BackgroundTransparency = 1
LeftFrame.ZIndex = 3
LeftFrame.Parent = Tab1Container

local SpeedButton = Instance.new("TextButton")
SpeedButton.Size = UDim2.new(1, 0, 0, 32)
SpeedButton.Position = UDim2.new(0, 0, 0, 5)
SpeedButton.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
SpeedButton.Text = "Rocket Speed: OFF"
SpeedButton.TextColor3 = Color3.fromRGB(255, 255, 255)
SpeedButton.Font = Enum.Font.SourceSansBold
SpeedButton.TextSize = 13
SpeedButton.ZIndex = 4
SpeedButton.Parent = LeftFrame
Instance.new("UICorner", SpeedButton).CornerRadius = UDim.new(0, 6)

local GodButton = Instance.new("TextButton")
GodButton.Size = UDim2.new(1, 0, 0, 32)
GodButton.Position = UDim2.new(0, 0, 0, 42)
GodButton.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
GodButton.Text = "Anti-Crash (God): OFF"
GodButton.TextColor3 = Color3.fromRGB(255, 255, 255)
GodButton.Font = Enum.Font.SourceSansBold
GodButton.TextSize = 13
GodButton.ZIndex = 4
GodButton.Parent = LeftFrame
Instance.new("UICorner", GodButton).CornerRadius = UDim.new(0, 6)

local ESPButton = Instance.new("TextButton")
ESPButton.Size = UDim2.new(0.38, 0, 0, 32)
ESPButton.Position = UDim2.new(0, 0, 0, 79)
ESPButton.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
ESPButton.Text = "Crate ESP: OFF"
ESPButton.TextColor3 = Color3.fromRGB(255, 255, 255)
ESPButton.Font = Enum.Font.SourceSansBold
ESPButton.TextSize = 12
ESPButton.ZIndex = 4
ESPButton.Parent = LeftFrame
Instance.new("UICorner", ESPButton).CornerRadius = UDim.new(0, 6)

local OrbESPButton = Instance.new("TextButton")
OrbESPButton.Size = UDim2.new(0.38, 0, 0, 32)
OrbESPButton.Position = UDim2.new(0.40, 0, 0, 79)
OrbESPButton.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
OrbESPButton.Text = "Orb ESP: OFF"
OrbESPButton.TextColor3 = Color3.fromRGB(255, 255, 255)
OrbESPButton.Font = Enum.Font.SourceSansBold
OrbESPButton.TextSize = 12
OrbESPButton.ZIndex = 4
OrbESPButton.Parent = LeftFrame
Instance.new("UICorner", OrbESPButton).CornerRadius = UDim.new(0, 6)

local CustomESPTabButton = Instance.new("TextButton")
CustomESPTabButton.Name = "CustomESPTabButton"
CustomESPTabButton.Size = UDim2.new(0.19, 0, 0, 32)
CustomESPTabButton.Position = UDim2.new(0.80, 0, 0, 79)
CustomESPTabButton.BackgroundColor3 = Color3.fromRGB(235, 190, 45)
CustomESPTabButton.Text = "ESP +"
CustomESPTabButton.TextColor3 = Color3.fromRGB(30, 30, 30)
CustomESPTabButton.Font = Enum.Font.SourceSansBold
CustomESPTabButton.TextSize = 12
CustomESPTabButton.ZIndex = 4
CustomESPTabButton.Parent = LeftFrame
Instance.new("UICorner", CustomESPTabButton).CornerRadius = UDim.new(0, 6)

-- ================= VACUUM + ARTIFACT BUTTONS =================

local FlashButton = Instance.new("TextButton")
FlashButton.Size = UDim2.new(0.5, -3, 0, 32)
FlashButton.Position = UDim2.new(0, 0, 0, 116)
FlashButton.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
FlashButton.Text = "Smart Vacuum: OFF"
FlashButton.TextColor3 = Color3.fromRGB(255, 255, 255)
FlashButton.Font = Enum.Font.SourceSansBold
FlashButton.TextSize = 12
FlashButton.ZIndex = 4
FlashButton.Parent = LeftFrame
Instance.new("UICorner", FlashButton).CornerRadius = UDim.new(0, 6)

local ArtifactButton = Instance.new("TextButton")
ArtifactButton.Size = UDim2.new(0.5, -3, 0, 32)
ArtifactButton.Position = UDim2.new(0.5, 3, 0, 116)
ArtifactButton.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
ArtifactButton.Text = "Artifact Farm: OFF"
ArtifactButton.TextColor3 = Color3.fromRGB(255, 255, 255)
ArtifactButton.Font = Enum.Font.SourceSansBold
ArtifactButton.TextSize = 12
ArtifactButton.ZIndex = 4
ArtifactButton.Parent = LeftFrame
Instance.new("UICorner", ArtifactButton).CornerRadius = UDim.new(0, 6)

local ShipTPButton = Instance.new("TextButton")
ShipTPButton.Name = "ShipTPButton"
ShipTPButton.Size = UDim2.new(1, 0, 0, 32)
ShipTPButton.Position = UDim2.new(0, 0, 0, 153)
ShipTPButton.BackgroundColor3 = Color3.fromRGB(55, 90, 160)
ShipTPButton.Text = "Get a Rockets"
ShipTPButton.TextColor3 = Color3.fromRGB(255, 255, 255)
ShipTPButton.Font = Enum.Font.SourceSansBold
ShipTPButton.TextSize = 13
ShipTPButton.ZIndex = 4
ShipTPButton.Parent = LeftFrame
Instance.new("UICorner", ShipTPButton).CornerRadius = UDim.new(0, 6)

local RemoteBombToggleBtn = Instance.new("TextButton")
RemoteBombToggleBtn.Size = UDim2.new(1, 0, 0, 32)
RemoteBombToggleBtn.Position = UDim2.new(0, 0, 0, 190)
RemoteBombToggleBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
RemoteBombToggleBtn.Text = "Remote Bomb: OFF"
RemoteBombToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
RemoteBombToggleBtn.Font = Enum.Font.SourceSansBold
RemoteBombToggleBtn.TextSize = 13
RemoteBombToggleBtn.ZIndex = 4
RemoteBombToggleBtn.Parent = LeftFrame
Instance.new("UICorner", RemoteBombToggleBtn).CornerRadius = UDim.new(0, 6)

local LeftInputLabel = Instance.new("TextLabel")
LeftInputLabel.Size = UDim2.new(1, 0, 0, 20)
LeftInputLabel.Position = UDim2.new(0, 0, 0, 232)
LeftInputLabel.BackgroundTransparency = 1
LeftInputLabel.Text = "Giá trị tốc độ tên lửa:"
LeftInputLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
LeftInputLabel.Font = Enum.Font.SourceSans
LeftInputLabel.TextSize = 13
LeftInputLabel.TextXAlignment = Enum.TextXAlignment.Left
LeftInputLabel.ZIndex = 4
LeftInputLabel.Parent = LeftFrame

local SpeedInput = Instance.new("TextBox")
SpeedInput.Size = UDim2.new(1, 0, 0, 35)
SpeedInput.Position = UDim2.new(0, 0, 0, 257)
SpeedInput.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
SpeedInput.Text = tostring(RocketConfig.Speed)
SpeedInput.TextColor3 = Color3.fromRGB(255, 255, 255)
SpeedInput.Font = Enum.Font.SourceSansBold
SpeedInput.TextSize = 14
SpeedInput.ZIndex = 4
SpeedInput.Parent = LeftFrame
Instance.new("UICorner", SpeedInput).CornerRadius = UDim.new(0, 6)

local RightFrame = Instance.new("Frame")
RightFrame.Size = UDim2.new(0.5, -20, 1, -10)
RightFrame.Position = UDim2.new(0.5, 5, 0, 5)
RightFrame.BackgroundTransparency = 1
RightFrame.ZIndex = 3
RightFrame.Parent = Tab1Container

-- ================= CUSTOM ESP TAB =================

local CustomESPContainer = Instance.new("Frame")
CustomESPContainer.Name = "CustomESPContainer"
CustomESPContainer.Size = UDim2.new(1, 0, 1, -40)
CustomESPContainer.Position = UDim2.new(0, 0, 0, 40)
CustomESPContainer.BackgroundTransparency = 1
CustomESPContainer.Visible = false
CustomESPContainer.ZIndex = 3
CustomESPContainer.Parent = MainMenu

-- Tiêu đề
local CustomESPTitle = Instance.new("TextLabel")
CustomESPTitle.Size = UDim2.new(1, -30, 0, 30)
CustomESPTitle.Position = UDim2.new(0, 15, 0, 12)
CustomESPTitle.BackgroundTransparency = 1
CustomESPTitle.Text = "CUSTOM ESP"
CustomESPTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
CustomESPTitle.Font = Enum.Font.SourceSansBold
CustomESPTitle.TextSize = 16
CustomESPTitle.TextXAlignment = Enum.TextXAlignment.Left
CustomESPTitle.ZIndex = 4
CustomESPTitle.Parent = CustomESPContainer

-- Nhãn ô nhập
local CustomESPInputLabel = Instance.new("TextLabel")
CustomESPInputLabel.Size = UDim2.new(1, -30, 0, 22)
CustomESPInputLabel.Position = UDim2.new(0, 15, 0, 55)
CustomESPInputLabel.BackgroundTransparency = 1
CustomESPInputLabel.Text = "Tên đối tượng hoặc đường dẫn Workspace:"
CustomESPInputLabel.TextColor3 = Color3.fromRGB(205, 205, 215)
CustomESPInputLabel.Font = Enum.Font.SourceSans
CustomESPInputLabel.TextSize = 13
CustomESPInputLabel.TextXAlignment = Enum.TextXAlignment.Left
CustomESPInputLabel.ZIndex = 4
CustomESPInputLabel.Parent = CustomESPContainer

-- Ô nhập
local CustomESPInput = Instance.new("TextBox")
CustomESPInput.Name = "CustomESPInput"
CustomESPInput.Size = UDim2.new(1, -142, 0, 30)
CustomESPInput.Position = UDim2.new(0, 15, 0, 82)
CustomESPInput.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
CustomESPInput.Text = ""
CustomESPInput.PlaceholderText = "Nhập tên hoặc Workspace.Path..."
CustomESPInput.PlaceholderColor3 = Color3.fromRGB(145, 145, 155)
CustomESPInput.ClearTextOnFocus = false
CustomESPInput.TextColor3 = Color3.fromRGB(255, 255, 255)
CustomESPInput.Font = Enum.Font.SourceSans
CustomESPInput.TextSize = 13
CustomESPInput.TextXAlignment = Enum.TextXAlignment.Left
CustomESPInput.ZIndex = 4
CustomESPInput.Parent = CustomESPContainer
Instance.new("UICorner", CustomESPInput).CornerRadius = UDim.new(0, 6)

local CustomESPClearButton = Instance.new("TextButton")
CustomESPClearButton.Name = "CustomESPClearButton"
CustomESPClearButton.Size = UDim2.new(0, 26, 0, 30)
CustomESPClearButton.Position = UDim2.new(1, -122, 0, 82)
CustomESPClearButton.BackgroundColor3 = Color3.fromRGB(170, 55, 55)
CustomESPClearButton.Text = "✕"
CustomESPClearButton.TextColor3 = Color3.fromRGB(255, 255, 255)
CustomESPClearButton.Font = Enum.Font.SourceSansBold
CustomESPClearButton.TextSize = 16
CustomESPClearButton.ZIndex = 5
CustomESPClearButton.Parent = CustomESPContainer

Instance.new("UICorner", CustomESPClearButton).CornerRadius = UDim.new(0, 6)

CustomESPClearButton.MouseButton1Click:Connect(function()
    CustomESPInput.Text = ""
end)

-- Nút kích hoạt
local CustomESPButton = Instance.new("TextButton")
CustomESPButton.Name = "CustomESPButton"
CustomESPButton.Size = UDim2.new(1, -30, 0, 36)
CustomESPButton.Position = UDim2.new(0, 15, 0, 132)
CustomESPButton.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
CustomESPButton.Text = "ESP: OFF"
CustomESPButton.TextColor3 = Color3.fromRGB(255, 255, 255)
CustomESPButton.Font = Enum.Font.SourceSansBold
CustomESPButton.TextSize = 13
CustomESPButton.ZIndex = 4
CustomESPButton.Parent = CustomESPContainer
Instance.new("UICorner", CustomESPButton).CornerRadius = UDim.new(0, 6)

-- Nút thêm đối tượng vào danh sách ESP
local CustomESPAddButton = Instance.new("TextButton")
CustomESPAddButton.Name = "CustomESPAddButton"
CustomESPAddButton.Size = UDim2.new(0, 76, 0, 30)
CustomESPAddButton.Position = UDim2.new(1, -91, 0, 82)
CustomESPAddButton.BackgroundColor3 = Color3.fromRGB(55, 95, 155)
CustomESPAddButton.Text = "THÊM ESP"
CustomESPAddButton.TextColor3 = Color3.fromRGB(255, 255, 255)
CustomESPAddButton.Font = Enum.Font.SourceSansBold
CustomESPAddButton.TextSize = 13
CustomESPAddButton.ZIndex = 4
CustomESPAddButton.Parent = CustomESPContainer
Instance.new("UICorner", CustomESPAddButton).CornerRadius = UDim.new(0, 6)

-- Nút mở danh sách ESP đã lưu
local SavedESPDropdownButton = Instance.new("TextButton")
SavedESPDropdownButton.Name = "SavedESPDropdownButton"
SavedESPDropdownButton.Size = UDim2.new(1, -30, 0, 30)
SavedESPDropdownButton.Position = UDim2.new(0, 15, 0, 175)
SavedESPDropdownButton.ZIndex = 5
SavedESPDropdownButton.BackgroundColor3 = Color3.fromRGB(55, 65, 85)
SavedESPDropdownButton.Text = "ESP ĐÃ LƯU  ▼"
SavedESPDropdownButton.TextColor3 = Color3.fromRGB(255, 255, 255)
SavedESPDropdownButton.Font = Enum.Font.SourceSansBold
SavedESPDropdownButton.TextSize = 14
SavedESPDropdownButton.Parent = CustomESPContainer
Instance.new("UICorner", SavedESPDropdownButton).CornerRadius = UDim.new(0, 6)

-- Khung danh sách
local SavedESPList = Instance.new("ScrollingFrame")
SavedESPList.Name = "SavedESPList"
SavedESPList.Size = UDim2.new(1, -30, 0, 75)
SavedESPList.Position = UDim2.new(0, 15, 0, 210)
SavedESPList.ZIndex = 5
SavedESPList.BackgroundColor3 = Color3.fromRGB(35, 40, 50)
SavedESPList.ScrollBarThickness = 4
SavedESPList.CanvasSize = UDim2.new(0, 0, 0, 0)
SavedESPList.Visible = false
SavedESPList.Parent = CustomESPContainer
Instance.new("UICorner", SavedESPList).CornerRadius = UDim.new(0, 6)

local SavedESPLayout = Instance.new("UIListLayout")
SavedESPLayout.Padding = UDim.new(0, 4)
SavedESPLayout.SortOrder = Enum.SortOrder.LayoutOrder
SavedESPLayout.Parent = SavedESPList

SavedESPLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    SavedESPList.CanvasSize = UDim2.new(
        0, 0, 0, SavedESPLayout.AbsoluteContentSize.Y + 5
    )
end)

SavedESPDropdownButton.MouseButton1Click:Connect(function()
    SavedESPList.Visible = not SavedESPList.Visible

    SavedESPDropdownButton.Text = SavedESPList.Visible
        and "ESP ĐÃ LƯU  ▲"
        or "ESP ĐÃ LƯU  ▼"
end)

-- Nút quay lại
local CustomESPBackButton = Instance.new("TextButton")
CustomESPBackButton.Name = "CustomESPBackButton"
CustomESPBackButton.Size = UDim2.new(0, 120, 0, 30)
CustomESPBackButton.Position = UDim2.new(0, 15, 0, 265)
CustomESPBackButton.BackgroundColor3 = Color3.fromRGB(55, 55, 75)
CustomESPBackButton.Text = "← Tab 1"
CustomESPBackButton.TextColor3 = Color3.fromRGB(255, 230, 120)
CustomESPBackButton.Font = Enum.Font.SourceSansBold
CustomESPBackButton.TextSize = 12
CustomESPBackButton.ZIndex = 4
CustomESPBackButton.Parent = CustomESPContainer
Instance.new("UICorner", CustomESPBackButton).CornerRadius = UDim.new(0, 6)

-- ================= PLANET TP UI =================

local PlanetTPNames = {
    "Sun", "Moon", "ISS", "Earth", "Jupiter", "Venus",
    "Mercury", "Uranus", "Neptune", "Saturn",
    "Gonggong", "Miranda", "Triton", "Mars", "Phobos", "Deimos",
    "Ganymede", "Europa", "Pluto", "Charon",
    "Titan", "Enceladus", "Callisto", "Io",
    "Haumea", "Icarus", "Makemake", "Eris", "Sedna",
    "Mimas", "Planet X", "Umbriel", "Ceres",
    "Voyager", "Voyager 2",
}

local SelectedPlanet = "Earth"

-- Dropdown button
local PlanetTPDropdown = Instance.new("TextButton")
PlanetTPDropdown.Name = "PlanetTPDropdown"
PlanetTPDropdown.Size = UDim2.new(1, -3, 0, 32)
PlanetTPDropdown.Position = UDim2.new(0, 0, 0, 40)
PlanetTPDropdown.BackgroundColor3 = Color3.fromRGB(12, 25, 55)
PlanetTPDropdown.TextColor3 = Color3.fromRGB(180, 220, 255)
PlanetTPDropdown.Font = Enum.Font.GothamBold
PlanetTPDropdown.TextSize = 13
PlanetTPDropdown.Text = "Planet: Earth ▼"
PlanetTPDropdown.Parent = RightFrame
PlanetTPDropdown.ZIndex = 4

local DropdownCorner = Instance.new("UICorner")
DropdownCorner.CornerRadius = UDim.new(0, 8)
DropdownCorner.Parent = PlanetTPDropdown

local DropdownStroke = Instance.new("UIStroke")
DropdownStroke.Color = Color3.fromRGB(45, 130, 220)
DropdownStroke.Thickness = 1.5
DropdownStroke.Parent = PlanetTPDropdown

-- Dropdown list (opens upward)
local PlanetTPList = Instance.new("ScrollingFrame")
PlanetTPList.Name = "PlanetTPList"
PlanetTPList.Size = UDim2.new(1, -4, 0, 0)
PlanetTPList.Position = UDim2.new(0, 0, 0, 80)
PlanetTPList.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
PlanetTPList.BorderSizePixel = 0
PlanetTPList.ScrollBarThickness = 4
PlanetTPList.CanvasSize = UDim2.new(0, 0, 0, 0)
PlanetTPList.AutomaticCanvasSize = Enum.AutomaticSize.Y
PlanetTPList.ScrollingDirection = Enum.ScrollingDirection.Y
PlanetTPList.ScrollBarThickness = 5
PlanetTPList.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable
PlanetTPList.AutomaticCanvasSize = Enum.AutomaticSize.None
PlanetTPList.Visible = false
PlanetTPList.ZIndex = 30
PlanetTPList.Parent = RightFrame
Instance.new("UICorner", PlanetTPList).CornerRadius = UDim.new(0, 6)

local PlanetTPLayout = Instance.new("UIListLayout")
PlanetTPLayout.Padding = UDim.new(0, 2)
PlanetTPLayout.SortOrder = Enum.SortOrder.LayoutOrder
PlanetTPLayout.Parent = PlanetTPList
PlanetTPList.AutomaticCanvasSize = Enum.AutomaticSize.None

PlanetTPLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    PlanetTPList.CanvasSize = UDim2.new(
        0, 0,
        0, PlanetTPLayout.AbsoluteContentSize.Y + 10
    )
end)

-- Smooth Planet Dropdown
local TweenService = game:GetService("TweenService")

local dropdownOpen = false
local dropdownTween

local dropdownTweenInfo = TweenInfo.new(
    0.20,
    Enum.EasingStyle.Quart,
    Enum.EasingDirection.Out
)

local PlanetTPButton

local function closePlanetDropdown()
    dropdownOpen = false

    if dropdownTween then
        dropdownTween:Cancel()
    end

    dropdownTween = TweenService:Create(
        PlanetTPList,
        dropdownTweenInfo,
        {
            Size = UDim2.new(1, -4, 0, 0),
            BackgroundTransparency = 1
        }
    )

    dropdownTween:Play()

    dropdownTween.Completed:Connect(function(state)
        if state == Enum.PlaybackState.Completed and not dropdownOpen then
            PlanetTPList.Visible = false
            PlanetTPButton.Visible = true
        end
    end)
end

PlanetTPDropdown.MouseButton1Click:Connect(function()
    if dropdownOpen then
        closePlanetDropdown()
    else
        dropdownOpen = true

        if dropdownTween then
            dropdownTween:Cancel()
        end

        PlanetTPButton.Visible = false
        PlanetTPList.Visible = true
        PlanetTPList.Size = UDim2.new(1, -4, 0, 0)
        PlanetTPList.BackgroundTransparency = 1

        dropdownTween = TweenService:Create(
            PlanetTPList,
            dropdownTweenInfo,
            {
                Size = UDim2.new(1, -4, 0, 210),
                BackgroundTransparency = 0
            }
        )

        dropdownTween:Play()
    end
end)

-- Modern Planet Options
for index, planetName in ipairs(PlanetTPNames) do
    local option = Instance.new("TextButton")
    option.Name = "PlanetOption_" .. tostring(index)
    option.Size = UDim2.new(1, -10, 0, 30)
    option.BackgroundColor3 = Color3.fromRGB(24, 38, 62)
    option.BackgroundTransparency = 0
    option.BorderSizePixel = 0

    option.Text = "   " .. planetName
    option.TextColor3 = Color3.fromRGB(210, 225, 245)
    option.Font = Enum.Font.GothamMedium
    option.TextSize = 13
    option.TextXAlignment = Enum.TextXAlignment.Left

    option.LayoutOrder = index
    option.ZIndex = 31
    option.AutoButtonColor = false
    option.Parent = PlanetTPList

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 7)
    corner.Parent = option

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(55, 95, 145)
    stroke.Thickness = 1
    stroke.Transparency = 0.55
    stroke.Parent = option

    option.MouseEnter:Connect(function()
        TweenService:Create(option, TweenInfo.new(
            0.12,
            Enum.EasingStyle.Sine,
            Enum.EasingDirection.Out
        ), {
            BackgroundColor3 = Color3.fromRGB(35, 85, 135),
            TextColor3 = Color3.fromRGB(255, 255, 255)
        }):Play()
    end)

    option.MouseLeave:Connect(function()
        TweenService:Create(option, TweenInfo.new(
            0.15,
            Enum.EasingStyle.Sine,
            Enum.EasingDirection.Out
        ), {
            BackgroundColor3 = Color3.fromRGB(24, 38, 62),
            TextColor3 = Color3.fromRGB(210, 225, 245)
        }):Play()
    end)

    option.MouseButton1Click:Connect(function()
        SelectedPlanet = planetName
        PlanetTPDropdown.Text = "Planet: " .. planetName .. " ▼"
        closePlanetDropdown()
    end)
end

-- Planet TP button
PlanetTPButton = Instance.new("TextButton")
PlanetTPButton.Name = "PlanetTPButton"
PlanetTPButton.Size = UDim2.new(1, -3, 0, 32)
PlanetTPButton.Position = UDim2.new(0, 0, 0, 80)
PlanetTPButton.BackgroundColor3 = Color3.fromRGB(25, 110, 200)
PlanetTPButton.TextColor3 = Color3.fromRGB(255, 255, 255)
PlanetTPButton.Font = Enum.Font.GothamBold
PlanetTPButton.TextSize = 14
PlanetTPButton.Text = "PLANET TP"
PlanetTPButton.Parent = RightFrame
PlanetTPButton.ZIndex = 4

local ButtonCorner = Instance.new("UICorner")
ButtonCorner.CornerRadius = UDim.new(0, 8)
ButtonCorner.Parent = PlanetTPButton

local ButtonStroke = Instance.new("UIStroke")
ButtonStroke.Color = Color3.fromRGB(100, 190, 255)
ButtonStroke.Thickness = 1.5
ButtonStroke.Parent = PlanetTPButton

-- Run Planet TP
PlanetTPButton.MouseButton1Click:Connect(function()
    if PlanetTPBusy then
        PlanetTPQueuedPlanet = SelectedPlanet
        print("[PlanetTP] Đã xếp hàng:", SelectedPlanet)
        return
    end

    PlanetTPButton.Active = true
    PlanetTPButton.Text = "TP..."
    PlanetTPButton.BackgroundColor3 = Color3.fromRGB(180, 110, 30)

    task.spawn(function()
        local success, err = pcall(function()
            return runPlanetTP(SelectedPlanet)
        end)

        if success and err == true then
            print("[PlanetTP] Hoàn thành:", SelectedPlanet)
        else
            warn("[PlanetTP] Thất bại:", SelectedPlanet, err)
        end

        PlanetTPButton.Text = "PLANET TP"
        PlanetTPButton.BackgroundColor3 = Color3.fromRGB(30, 110, 180)
        PlanetTPButton.Active = true
    end)
end)

local PosNameInput = Instance.new("TextBox")
PosNameInput.Size = UDim2.new(0, 90, 0, 35)
PosNameInput.Position = UDim2.new(0, 0, 0, 40)
PosNameInput.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
PosNameInput.Text = ""
PosNameInput.PlaceholderText = "Tên vị trí..."
PosNameInput.TextColor3 = Color3.fromRGB(255, 255, 255)
PosNameInput.Font = Enum.Font.SourceSans
PosNameInput.TextSize = 13
PosNameInput.ZIndex = 4
PosNameInput.Parent = RightFrame
Instance.new("UICorner", PosNameInput).CornerRadius = UDim.new(0, 6)

local SavePosButton = Instance.new("TextButton")
SavePosButton.Size = UDim2.new(0, 55, 0, 35)
SavePosButton.Position = UDim2.new(0, 95, 0, 40)
SavePosButton.BackgroundColor3 = Color3.fromRGB(0, 120, 200)
SavePosButton.Text = "Lưu"
SavePosButton.TextColor3 = Color3.fromRGB(255, 255, 255)
SavePosButton.Font = Enum.Font.SourceSansBold
SavePosButton.TextSize = 13
SavePosButton.ZIndex = 4
SavePosButton.Parent = RightFrame
Instance.new("UICorner", SavePosButton).CornerRadius = UDim.new(0, 6)

local DeleteAllButton = Instance.new("TextButton")
DeleteAllButton.Size = UDim2.new(0, 55, 0, 35)
DeleteAllButton.Position = UDim2.new(0, 155, 0, 40)
DeleteAllButton.BackgroundColor3 = Color3.fromRGB(130, 30, 30)
DeleteAllButton.Text = "Xóa Hết"
DeleteAllButton.TextColor3 = Color3.fromRGB(255, 200, 200)
DeleteAllButton.Font = Enum.Font.SourceSansBold
DeleteAllButton.TextSize = 11
DeleteAllButton.ZIndex = 4
DeleteAllButton.Parent = RightFrame
Instance.new("UICorner", DeleteAllButton).CornerRadius = UDim.new(0, 6)

local PosScrollView = Instance.new("ScrollingFrame")
PosScrollView.Size = UDim2.new(1, 0, 0, 205)
PosScrollView.Position = UDim2.new(0, 0, 0, 85)
PosScrollView.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
PosScrollView.BorderSizePixel = 0
PosScrollView.ScrollBarThickness = 4
PosScrollView.CanvasSize = UDim2.new(0, 0, 0, 0)
PosScrollView.ZIndex = 4
PosScrollView.Parent = RightFrame
Instance.new("UICorner", PosScrollView).CornerRadius = UDim.new(0, 6)

local UIListLayout = Instance.new("UIListLayout")
UIListLayout.Parent = PosScrollView
UIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
UIListLayout.Padding = UDim.new(0, 4)

-- TP MODE SWITCH
local TPMode = "Saved"

local TPModeSwitchBtn = Instance.new("TextButton")
TPModeSwitchBtn.Name = "TPModeSwitchBtn"
TPModeSwitchBtn.Size = UDim2.new(1, 0, 0, 30)
TPModeSwitchBtn.Position = UDim2.new(0, 0, 0, 0)
TPModeSwitchBtn.BackgroundColor3 = Color3.fromRGB(65, 75, 100)
TPModeSwitchBtn.Text = "Chế độ: Saved Position  ⇄  Planet TP"
TPModeSwitchBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
TPModeSwitchBtn.Font = Enum.Font.SourceSansBold
TPModeSwitchBtn.TextSize = 12
TPModeSwitchBtn.ZIndex = 10
TPModeSwitchBtn.Parent = RightFrame
Instance.new("UICorner", TPModeSwitchBtn).CornerRadius = UDim.new(0, 6)

local function UpdateTPMode()
    local savedMode = TPMode == "Saved"

    PosNameInput.Visible = savedMode
    SavePosButton.Visible = savedMode
    DeleteAllButton.Visible = savedMode
    PosScrollView.Visible = savedMode

    PlanetTPDropdown.Visible = not savedMode
    PlanetTPButton.Visible = not savedMode
    PlanetTPList.Visible = false
end

TPModeSwitchBtn.MouseButton1Click:Connect(function()
    TPMode = TPMode == "Saved" and "Planet" or "Saved"
    UpdateTPMode()
end)

UpdateTPMode()

-- ---------------- TAB 2: CHỨC NĂNG FARM ----------------
local Tab2Container = Instance.new("Frame")
Tab2Container.Name = "Tab2Container"
Tab2Container.Size = UDim2.new(1, 0, 1, -40)
Tab2Container.Position = UDim2.new(0, 0, 0, 40)
Tab2Container.BackgroundTransparency = 1
Tab2Container.Visible = false
Tab2Container.ZIndex = 3
Tab2Container.Parent = MainMenu

local FarmPanel = Instance.new("Frame")
FarmPanel.Name = "FarmPanel"
FarmPanel.Size = UDim2.new(1, -30, 1, -24)
FarmPanel.Position = UDim2.new(0, 15, 0, 12)
FarmPanel.BackgroundColor3 = Color3.fromRGB(28, 28, 36)
FarmPanel.ZIndex = 4
FarmPanel.Parent = Tab2Container
Instance.new("UICorner", FarmPanel).CornerRadius = UDim.new(0, 10)

local FarmHeader = Instance.new("TextLabel")
FarmHeader.Size = UDim2.new(1, -20, 0, 30)
FarmHeader.Position = UDim2.new(0, 10, 0, 10)
FarmHeader.BackgroundTransparency = 1
FarmHeader.Text = "TAB 2 - AUTO FARM"
FarmHeader.TextColor3 = Color3.fromRGB(190, 130, 255)
FarmHeader.Font = Enum.Font.SourceSansBold
FarmHeader.TextSize = 16
FarmHeader.ZIndex = 5
FarmHeader.Parent = FarmPanel

local FarmStatusLabel = Instance.new("TextLabel")
FarmStatusLabel.Size = UDim2.new(1, -20, 0, 75)
FarmStatusLabel.Position = UDim2.new(0, 10, 0, 45)
FarmStatusLabel.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
FarmStatusLabel.Text = "Trạng thái: Đang tắt\n• Chọn chế độ farm bên dưới\n• Tàu bind được giữ nguyên trong mỗi chuyến"
FarmStatusLabel.TextColor3 = Color3.fromRGB(220, 220, 230)
FarmStatusLabel.Font = Enum.Font.SourceSans
FarmStatusLabel.TextSize = 13
FarmStatusLabel.TextWrapped = true
FarmStatusLabel.ZIndex = 5
FarmStatusLabel.Parent = FarmPanel
Instance.new("UICorner", FarmStatusLabel).CornerRadius = UDim.new(0, 8)

local FarmModeButton = Instance.new("TextButton")
FarmModeButton.Name = "FarmModeButton"
FarmModeButton.Size = UDim2.new(0, 210, 0, 30)
FarmModeButton.Position = UDim2.new(0.5, -105, 0, 126)
FarmModeButton.BackgroundColor3 = Color3.fromRGB(45, 75, 105)
FarmModeButton.Text = "Chế độ: Umbriel  ⇄  Crate"
FarmModeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
FarmModeButton.Font = Enum.Font.SourceSansBold
FarmModeButton.TextSize = 13
FarmModeButton.ZIndex = 5
FarmModeButton.Parent = FarmPanel
Instance.new("UICorner", FarmModeButton).CornerRadius = UDim.new(0, 8)

local FarmToggleButton = Instance.new("TextButton")
FarmToggleButton.Name = "FarmToggleButton"
FarmToggleButton.Size = UDim2.new(0, 210, 0, 42)
FarmToggleButton.Position = UDim2.new(0.5, -105, 0, 164)
FarmToggleButton.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
FarmToggleButton.Text = "Farm Umbriel: OFF"
FarmToggleButton.TextColor3 = Color3.fromRGB(255, 255, 255)
FarmToggleButton.Font = Enum.Font.SourceSansBold
FarmToggleButton.TextSize = 15
FarmToggleButton.ZIndex = 5
FarmToggleButton.Parent = FarmPanel
Instance.new("UICorner", FarmToggleButton).CornerRadius = UDim.new(0, 8)

local CrateChecks = {}
local crateCheckNames = {"Rare", "Epic", "Legendary", "Mythic"}
for i, crateType in ipairs(crateCheckNames) do
    local check = Instance.new("TextButton")
    check.Name = "CrateCheck_" .. crateType
    check.Size = UDim2.new(0, 94, 0, 25)
    check.Position = UDim2.new(0, 10 + (i - 1) * 99, 0, 211)
    check.BackgroundColor3 = Color3.fromRGB(55, 55, 65)
    check.TextColor3 = Color3.fromRGB(230, 230, 240)
    check.Font = Enum.Font.SourceSansBold
    check.TextSize = 12
    check.ZIndex = 5
    check.Parent = FarmPanel
    Instance.new("UICorner", check).CornerRadius = UDim.new(0, 5)
    CrateChecks[crateType] = check
end

local BackToTab1Button = Instance.new("TextButton")
BackToTab1Button.Name = "BackToTab1Button"
BackToTab1Button.Size = UDim2.new(0, 150, 0, 32)
BackToTab1Button.Position = UDim2.new(0.5, -75, 1, -46)
BackToTab1Button.BackgroundColor3 = Color3.fromRGB(40, 90, 140)
BackToTab1Button.Text = "← Quay lại Tab 1"
BackToTab1Button.TextColor3 = Color3.fromRGB(255, 255, 255)
BackToTab1Button.Font = Enum.Font.SourceSansBold
BackToTab1Button.TextSize = 13
BackToTab1Button.ZIndex = 5
BackToTab1Button.Parent = FarmPanel
Instance.new("UICorner", BackToTab1Button).CornerRadius = UDim.new(0, 6)

local activeTabIndex = 1
local function setActiveTab(tabIndex)
    activeTabIndex = tabIndex
    if tabIndex == 2 then
        Tab1Container.Visible = false
        CustomESPContainer.Visible = false
        Tab2Container.Visible = true
        TabSwitchBtn.Text = "Tab 1: Chức Năng"
        TabSwitchBtn.BackgroundColor3 = Color3.fromRGB(45, 95, 70)
        TabSwitchBtn.TextColor3 = Color3.fromRGB(160, 255, 195)
        TitleLabel.Text = "SPACE SAILOR - TAB 2: FARM"
    else
        Tab1Container.Visible = true
        Tab2Container.Visible = false
        CustomESPContainer.Visible = false
        TabSwitchBtn.Text = "Tab 2: Farm"
        TabSwitchBtn.BackgroundColor3 = Color3.fromRGB(55, 55, 75)
        TabSwitchBtn.TextColor3 = Color3.fromRGB(255, 230, 120)
        TitleLabel.Text = "SPACE SAILOR UTILITIES"
    end
end

TabSwitchBtn.MouseButton1Click:Connect(function()
    setActiveTab(activeTabIndex == 1 and 2 or 1)
end)

-- ========== CUSTOM ESP SYSTEM ==========

local CustomESPActive = false
local CustomESPObjects = {}

-- Tìm object theo đường dẫn, không phân biệt hoa/thường
local function findCustomESPByPath(path)
    path = tostring(path or "")
    path = string.gsub(path, "^%s*(.-)%s*$", "%1")
    path = string.gsub(path, "^game%.", "")

    if path == "" then
        return nil
    end

    local parts = string.split(path, ".")
    local current = workspace
    local startIndex = 1

    if parts[1] and string.lower(parts[1]) == "workspace" then
        startIndex = 2
    end

    for i = startIndex, #parts do
        local wantedName = string.lower(parts[i])
        local found = nil

        if wantedName == "" then
            return nil
        end

        for _, child in ipairs(current:GetChildren()) do
            if string.lower(child.Name) == wantedName then
                found = child
                break
            end
        end

        if not found then
            return nil
        end

        current = found
    end

    return current
end

-- Tìm tất cả object có tên trùng khớp
-- Tìm tất cả object có tên chứa từ khoá
local function findCustomESPByName(name)
    local results = {}
    local searchName = string.lower(name)

    for _, obj in ipairs(workspace:GetDescendants()) do
        if string.find(string.lower(obj.Name), searchName, 1, true) then
            table.insert(results, obj)
        end
    end

    return results
end

-- Tạo ESP cho một object
local function createCustomESP(obj)
    if not obj or not obj.Parent then
        return
    end

    local adornee = obj

    -- Nếu object không phải BasePart hoặc Model,
    -- thử tìm một phần tử có thể hiển thị ESP bên trong
    if not obj:IsA("BasePart") and not obj:IsA("Model") then
        adornee = obj:FindFirstChildWhichIsA("BasePart", true)
            or obj:FindFirstChildWhichIsA("Model", true)
    end

    if not adornee then
        return
    end

    local highlight = Instance.new("Highlight")
    highlight.Name = "CustomESP_Highlight"
    highlight.Adornee = adornee
    highlight.FillColor = Color3.fromRGB(255, 105, 180)
    highlight.OutlineColor = Color3.fromRGB(255, 105, 180)
    highlight.FillTransparency = 0.85
    highlight.OutlineTransparency = 0
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.Parent = adornee

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "CustomESP_Label"
    billboard.Adornee = adornee
    billboard.Size = UDim2.new(0, 180, 0, 30)
    billboard.StudsOffset = Vector3.new(0, 3, 0)
    billboard.AlwaysOnTop = true
    billboard.Parent = adornee

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.Text = obj.Name
    label.TextColor3 = Color3.fromRGB(255, 105, 180)
    label.TextStrokeTransparency = 0.25
    label.Font = Enum.Font.SourceSansBold
    label.TextSize = 14
    label.Parent = billboard

    table.insert(CustomESPObjects, highlight)
    table.insert(CustomESPObjects, billboard)
end

-- Xoá toàn bộ Custom ESP
local function clearAllCustomESP()
    for _, espObject in ipairs(CustomESPObjects) do
        if espObject and espObject.Parent then
            espObject:Destroy()
        end
    end

    table.clear(CustomESPObjects)
end

-- Danh sách ESP đã lưu
local SavedCustomESP = {}

-- Bật / tắt toàn bộ Custom ESP
local function setCustomESPEnabled(enabled)
    CustomESPActive = enabled

    -- Xoá ESP đang hiển thị
    clearAllCustomESP()

    -- Xoá danh sách ESP cũ của từng mục
    for _, entry in ipairs(SavedCustomESP) do
        table.clear(entry.ESPObjects)
    end

    -- Nếu bật thì tạo lại ESP cho các mục đã lưu
    if enabled then
        for _, entry in ipairs(SavedCustomESP) do
            for _, obj in ipairs(entry.Objects) do
                if obj and obj.Parent then
                    local oldCount = #CustomESPObjects

                    createCustomESP(obj)

                    -- Lưu ESP vừa tạo vào đúng mục
                    for i = oldCount + 1, #CustomESPObjects do
                        table.insert(entry.ESPObjects, CustomESPObjects[i])
                    end
                end
            end
        end
    end

    CustomESPButton.Text = enabled and "ESP: ON" or "ESP: OFF"
    CustomESPButton.BackgroundColor3 = enabled
        and Color3.fromRGB(45, 150, 75)
        or Color3.fromRGB(180, 50, 50)
end

-- Tự quét mục tiêu mới và thử lại ESP chưa được tạo
local function refreshCustomESP()
    if not CustomESPActive then
        return
    end

    for _, entry in ipairs(SavedCustomESP) do
        local results = {}

        if string.find(entry.Name, ".", 1, true) then
            local obj = findCustomESPByPath(entry.Name)

            if obj then
                table.insert(results, obj)
            end
        else
            results = findCustomESPByName(entry.Name)
        end

        -- Lưu mục tiêu mới
        for _, obj in ipairs(results) do
            if obj and obj.Parent
                and not table.find(entry.Objects, obj) then

                table.insert(entry.Objects, obj)
            end
        end

        -- Thử tạo ESP cho những mục tiêu chưa có ESP
        for _, obj in ipairs(entry.Objects) do
            if obj and obj.Parent then
                local adornee = obj

                if not obj:IsA("BasePart")
                    and not obj:IsA("Model") then

                    adornee =
                        obj:FindFirstChildWhichIsA("BasePart", true)
                        or obj:FindFirstChildWhichIsA("Model", true)
                end

                if adornee then
                    local hasHighlight = false
                    local hasBillboard = false

                    for _, esp in ipairs(CustomESPObjects) do
                        if esp and esp.Parent
                            and esp.Adornee == adornee then

                            if esp:IsA("Highlight") then
                                hasHighlight = true
                            elseif esp:IsA("BillboardGui") then
                                hasBillboard = true
                            end
                        end
                    end

                    if not hasHighlight or not hasBillboard then
                        -- Xóa bộ ESP còn sót nếu chỉ có một phần
                        for _, esp in ipairs(CustomESPObjects) do
                            if esp and esp.Parent
                                and esp.Adornee == adornee then

                                esp:Destroy()
                            end
                        end

                        local oldCount = #CustomESPObjects

                        createCustomESP(obj)

                        for i = oldCount + 1, #CustomESPObjects do
                            table.insert(
                                entry.ESPObjects,
                                CustomESPObjects[i]
                            )
                        end
                    end
                end
            end
        end
    end
end

task.spawn(function()
    while true do
        task.wait(2)

        if CustomESPActive then
            refreshCustomESP()
        end
    end
end)

-- Tạo một mục ESP đã lưu
local function saveCustomESP(displayName, objects)
    local entry = {
        Name = displayName,
        Objects = {},
        ESPObjects = {}
    }

    for _, obj in ipairs(objects) do
        if obj and obj.Parent then
            table.insert(entry.Objects, obj)
        end
    end

    if #entry.Objects > 0 then
        table.insert(SavedCustomESP, entry)
        return true
    end

    return false
end

-- Xoá một mục ESP đã lưu
local function removeSavedCustomESP(index)
    local entry = SavedCustomESP[index]
    if not entry then
        return
    end

    for _, espObject in ipairs(entry.ESPObjects) do
        if espObject and espObject.Parent then
            espObject:Destroy()
        end

        local position = table.find(CustomESPObjects, espObject)
        if position then
            table.remove(CustomESPObjects, position)
        end
    end

    table.remove(SavedCustomESP, index)
end

-- Cập nhật danh sách ESP đã lưu
local function refreshSavedESPList()
    -- Xoá các hàng cũ
    for _, child in ipairs(SavedESPList:GetChildren()) do
        if child:IsA("Frame") then
            child:Destroy()
        end
    end

    -- Tạo lại từng hàng
    for index, entry in ipairs(SavedCustomESP) do
        local row = Instance.new("Frame")
        row.Name = "SavedESP_Row"
        row.Size = UDim2.new(1, -8, 0, 30)
        row.BackgroundColor3 = Color3.fromRGB(55, 60, 75)
        row.LayoutOrder = index
        row.ZIndex = 6
        row.Parent = SavedESPList

        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 5)

        local nameLabel = Instance.new("TextLabel")
        nameLabel.Size = UDim2.new(1, -48, 1, 0)
        nameLabel.Position = UDim2.new(0, 8, 0, 0)
        nameLabel.BackgroundTransparency = 1
        nameLabel.Text = entry.Name
        nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
        nameLabel.Font = Enum.Font.SourceSans
        nameLabel.TextSize = 13
        nameLabel.TextXAlignment = Enum.TextXAlignment.Left
        nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
        nameLabel.ZIndex = 7
        nameLabel.Parent = row

        local deleteButton = Instance.new("TextButton")
        deleteButton.Size = UDim2.new(0, 38, 0, 24)
        deleteButton.Position = UDim2.new(1, -42, 0.5, -12)
        deleteButton.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
        deleteButton.Text = "X"
        deleteButton.TextColor3 = Color3.fromRGB(255, 255, 255)
        deleteButton.Font = Enum.Font.SourceSansBold
        deleteButton.TextSize = 13
        deleteButton.ZIndex = 7
        deleteButton.Parent = row

        Instance.new("UICorner", deleteButton).CornerRadius = UDim.new(0, 5)

        deleteButton.MouseButton1Click:Connect(function()
            removeSavedCustomESP(index)
            refreshSavedESPList()
        end)
    end
end

-- Nút thêm đối tượng vào danh sách
CustomESPAddButton.MouseButton1Click:Connect(function()
    local inputText = CustomESPInput.Text
    inputText = string.gsub(inputText, "^%s*(.-)%s*$", "%1")

    if inputText == "" then
        return
    end

    local results = {}

    -- Có dấu chấm thì tìm theo đường dẫn
    if string.find(inputText, ".", 1, true) then
        local obj = findCustomESPByPath(inputText)

        if obj then
            table.insert(results, obj)
        end
    else
        -- Không có dấu chấm thì tìm theo tên
        results = findCustomESPByName(inputText)
    end

if #results == 0 then
    CustomESPAddButton.Text = "KHÔNG TÌM THẤY"

    task.delay(1.5, function()
        CustomESPAddButton.Text = "THÊM ESP"
    end)

    return
end

    local success = saveCustomESP(inputText, results)

    if success then
        refreshSavedESPList()

        -- Nếu ESP đang bật thì cập nhật hiển thị
        if CustomESPActive then
            setCustomESPEnabled(true)
        end

        CustomESPAddButton.Text = "ĐÃ THÊM ESP"
           task.delay(1.5, function()
            CustomESPAddButton.Text = "THÊM ESP"
        end)
    end
end)

-- Nút bật / tắt Custom ESP
CustomESPButton.MouseButton1Click:Connect(function()
    setCustomESPEnabled(not CustomESPActive)
end)

-- Mở tab Custom ESP
CustomESPTabButton.MouseButton1Click:Connect(function()
    if activeTabIndex ~= 1 then return end

    Tab1Container.Visible = false
    CustomESPContainer.Visible = true
end)

-- Quay lại Tab 1
CustomESPBackButton.MouseButton1Click:Connect(function()
    CustomESPContainer.Visible = false

    if activeTabIndex == 1 then
        Tab1Container.Visible = true
    end
end)

BackToTab1Button.MouseButton1Click:Connect(function()
    setActiveTab(1)
end)

_G.KamuiUIElements = {
    ScreenGui = ScreenGui, MainMenu = MainMenu, ToggleButton = ToggleButton,
    TabSwitchBtn = TabSwitchBtn, Tab1Container = Tab1Container, Tab2Container = Tab2Container,
    FarmToggleButton = FarmToggleButton, FarmStatusLabel = FarmStatusLabel,
    QuickSpeedButton = QuickSpeedButton, RemoteDetonateBtn = RemoteDetonateBtn,
    SpeedButton = SpeedButton, GodButton = GodButton, ESPButton = ESPButton,
    OrbESPButton = OrbESPButton, FlashButton = FlashButton, RemoteBombToggleBtn = RemoteBombToggleBtn,
    SpeedInput = SpeedInput, PosNameInput = PosNameInput, SavePosButton = SavePosButton,
    DeleteAllButton = DeleteAllButton, PosScrollView = PosScrollView, UIListLayout = UIListLayout
}

-- =====================================================================
-- POPUP FILTER & UNDERGROUND SUPPORT PART LOGIC
-- =====================================================================
local IGNORED_GUI_NAMES = {
    ["SpaceSailorKamuiMenu"] = true,
    ["UmbrielFarmOnlyGui"] = true,
    ["Chat"] = true,
    ["BubbleChat"] = true,
    ["Backpack"] = true,
    ["TouchGui"] = true,
}

local function isProtectedGui(obj)
    if not obj then return true end
    local cur = obj
    while cur and cur ~= PlayerGui do
        if IGNORED_GUI_NAMES[cur.Name] then
            return true
        end
        cur = cur.Parent
    end
    return false
end

local function hidePopupObject(obj)
    if not _G.AutoFarmUmbriel or isProtectedGui(obj) then return end

if obj:IsA("ScreenGui") and obj.Name == "DialogNPCGui" then
    obj.Enabled = false
    elseif obj:IsA("Frame") or obj:IsA("CanvasGroup") or obj:IsA("ImageLabel") then
        local n = string.lower(obj.Name)
        if string.find(n, "notify", 1, true)
            or string.find(n, "notif", 1, true)
            or string.find(n, "popup", 1, true)
            or string.find(n, "alert", 1, true)
            or string.find(n, "banner", 1, true)
            or string.find(n, "toast", 1, true)
            or string.find(n, "sell", 1, true)
            or string.find(n, "planet", 1, true)
            or string.find(n, "travel", 1, true)
            or string.find(n, "dialogframe", 1, true)
        then
            obj.Visible = false
        end
    elseif obj:IsA("TextLabel") then
        local t = string.lower(tostring(obj.Text))
        if string.find(t, "bạn đã bán", 1, true) then
            local frame = obj:FindFirstAncestorWhichIsA("Frame")
            if frame and not isProtectedGui(frame) then
                frame.Visible = false
            end
        end
    end
end

local watchedTextLabels = {}
local watchedDialogGuis = {}

local function watchTextLabel(obj)
    if not obj:IsA("TextLabel") or watchedTextLabels[obj] then
        return
    end

    watchedTextLabels[obj] = true

    obj:GetPropertyChangedSignal("Text"):Connect(function()
        if _G.AutoFarmUmbriel then
            hidePopupObject(obj)
        end
    end)
end

local function watchDialogGui(gui)
    if not gui:IsA("ScreenGui")
        or gui.Name ~= "DialogNPCGui"
        or watchedDialogGuis[gui] then
        return
    end

    watchedDialogGuis[gui] = true

    gui:GetPropertyChangedSignal("Enabled"):Connect(function()
        if _G.AutoFarmUmbriel and gui.Enabled then
            gui.Enabled = false
        end
    end)

    if _G.AutoFarmUmbriel then
        gui.Enabled = false
    end
end

for _, obj in ipairs(PlayerGui:GetDescendants()) do
    watchTextLabel(obj)

    if obj:IsA("ScreenGui") then
        watchDialogGui(obj)
    end
end

_G.HidePopupConn = PlayerGui.DescendantAdded:Connect(function(desc)
    task.defer(function()
        watchTextLabel(desc)

        if desc:IsA("ScreenGui") then
            watchDialogGui(desc)
        end

        hidePopupObject(desc)
    end)
end)

-- Kiểm tra DialogNPCGui đã tồn tại từ trước
local dialogGui = PlayerGui:FindFirstChild("DialogNPCGui")

if dialogGui then
    hidePopupObject(dialogGui)
end

local supportPart = nil
local supportCharacter = nil
local supportDescendantConn = nil
local savedCharacterCollisionGroups = {}
local supportCollisionReady = false

local SUPPORT_GROUP = "FarmSafetyPlatform"
local CHARACTER_SUPPORT_GROUP = "FarmSafetyCharacter"

local function ensureCollisionGroup(groupName)
    for _, info in ipairs(PhysicsService:GetRegisteredCollisionGroups()) do
        if info.name == groupName then
            return true
        end
    end

    local ok = pcall(function()
        PhysicsService:RegisterCollisionGroup(groupName)
    end)
    if ok then return true end

    -- Registration may have raced with another script; verify it exists now.
    for _, info in ipairs(PhysicsService:GetRegisteredCollisionGroups()) do
        if info.name == groupName then
            return true
        end
    end
    return false
end

local function prepareSupportCollisionGroups()
    if not ensureCollisionGroup(SUPPORT_GROUP)
        or not ensureCollisionGroup(CHARACTER_SUPPORT_GROUP) then
        return false
    end

    -- The platform ignores every registered group except the farm character.
    for _, info in ipairs(PhysicsService:GetRegisteredCollisionGroups()) do
        pcall(function()
            PhysicsService:CollisionGroupSetCollidable(
                SUPPORT_GROUP, info.name, false
            )
        end)
    end

    local ok = pcall(function()
        PhysicsService:CollisionGroupSetCollidable(
            SUPPORT_GROUP, CHARACTER_SUPPORT_GROUP, true
        )
    end)

    return ok
end

local function assignCharacterSupportGroup(part)
    if not part or not part:IsA("BasePart") then return end
    if savedCharacterCollisionGroups[part] == nil then
        savedCharacterCollisionGroups[part] = part.CollisionGroup
    end
    pcall(function()
        part.CollisionGroup = CHARACTER_SUPPORT_GROUP
    end)
end

local function turnOffSupportPart()
    if supportDescendantConn then
        supportDescendantConn:Disconnect()
        supportDescendantConn = nil
    end

    for part, oldGroup in pairs(savedCharacterCollisionGroups) do
        if part and part.Parent then
            pcall(function()
                part.CollisionGroup = oldGroup
            end)
        end
    end
    table.clear(savedCharacterCollisionGroups)

    if supportPart then
        supportPart.CanCollide = false
        supportPart.Anchored = true
        if supportPart.Parent then
            supportPart:Destroy()
        end
        supportPart = nil
    end

    supportCharacter = nil
    supportCollisionReady = false
end

local function updateSupportPart(hrpPos)
    if not hrpPos then return end

    local character = LocalPlayer.Character
    if not character then return end

    if not supportPart or not supportPart.Parent then
        turnOffSupportPart()

        supportCollisionReady = prepareSupportCollisionGroups()
        if not supportCollisionReady then
            warn("[Farm Safety Platform] Could not configure collision groups; platform disabled to avoid colliding with the world.")
            return
        end

        supportCharacter = character
        for _, descendant in ipairs(character:GetDescendants()) do
            assignCharacterSupportGroup(descendant)
        end

        supportDescendantConn = character.DescendantAdded:Connect(function(descendant)
            assignCharacterSupportGroup(descendant)
        end)

        supportPart = Instance.new("Part")
        supportPart.Name = "FarmCharacterSafetyPlatform"
        supportPart.Size = Vector3.new(7, 0.5, 7)
        supportPart.Anchored = true
        supportPart.CanCollide = true
        supportPart.Transparency = 1
        supportPart.CollisionGroup = SUPPORT_GROUP
        supportPart.Parent = Workspace
    elseif supportCharacter ~= character then
        turnOffSupportPart()
        updateSupportPart(hrpPos)
        return
    end

    supportPart.CanCollide = supportCollisionReady
    supportPart.CFrame = CFrame.new(hrpPos - Vector3.new(0, 3.1, 0))
end

local function getUnderMineralStandPos(rockObj)
    local pos, size = Api.getMineralInfo(rockObj)
    if not pos then return nil end
    local halfHeight = (size and size.Y or 4) * 0.5
    local targetY = (pos.Y - halfHeight) - (2.5 + 1.5)
    return Vector3.new(pos.X, targetY, pos.Z)
end

local function getShopObjAndSellerPos()
    local planets = Workspace:FindFirstChild("Planets")
    local earth = planets and planets:FindFirstChild("Earth")
    local buildings = earth and earth:FindFirstChild("Buildings")
    local shop = buildings and buildings:FindFirstChild("Shop")
    if not shop then
        return nil, nil
    end

    for _, desc in ipairs(shop:GetDescendants()) do
        if desc:IsA("ProximityPrompt") or desc:IsA("ClickDetector") then
            local parent = desc.Parent
            if parent and parent:IsA("BasePart") then
                return shop, parent.Position + Vector3.new(0, 2.5, 0)
            elseif parent and parent:IsA("Model") then
                return shop, parent:GetPivot().Position + Vector3.new(0, 2.5, 0)
            end
        end
    end

    if shop:IsA("BasePart") then
        return shop, shop.Position + Vector3.new(0, shop.Size.Y * 0.5 + 2.5, 0)
    elseif shop:IsA("Model") then
        if shop.PrimaryPart then
            return shop, shop.PrimaryPart.Position + Vector3.new(0, 2.5, 0)
        end
        local largestPart, maxVol = nil, 0
        for _, d in ipairs(shop:GetDescendants()) do
            if d:IsA("BasePart") then
                local vol = d.Size.X * d.Size.Y * d.Size.Z
                if vol > maxVol then
                    maxVol = vol
                    largestPart = d
                end
            end
        end
        if largestPart then
            return shop, largestPart.Position + Vector3.new(0, largestPart.Size.Y * 0.5 + 2.5, 0)
        end
        return shop, shop:GetPivot().Position + Vector3.new(0, 2.5, 0)
    end

    return shop, nil
end

local function findNearestTargetMineral(preferredName)
    local mineralsFolder = Api.getMineralsFolder()
    if not mineralsFolder then return nil, nil end

    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local refPos = hrp and hrp.Position or Vector3.zero

    local bestObj, bestPos, minDist = nil, nil, math.huge

    for _, obj in ipairs(mineralsFolder:GetChildren()) do
        local nameMatch = false
        if preferredName then
            nameMatch = (obj.Name == preferredName)
        else
            for _, allowedName in ipairs(Api.TARGET_MINERAL_NAMES) do
                if obj.Name == allowedName then
                    nameMatch = true
                    break
                end
            end
        end

        if nameMatch then
            local pos = Api.getMineralPos(obj)
            if pos then
                local dist = (pos - refPos).Magnitude
                if dist < minDist then
                    minDist = dist
                    bestObj = obj
                    bestPos = pos
                end
            end
        end
    end

    return bestObj, bestPos
end

local function flyCharTo(targetPos, ignoreRocketGuard, rocket, count, useUndergroundSupport)
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp or not targetPos then return end

    local speed = math.max(tonumber(_G.RocketFlySpeed) or 80, 130)
    local timeout = 0
    while _G.AutoFarmUmbriel and timeout < 15 do
        char = LocalPlayer.Character
        hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then break end

        if not ignoreRocketGuard then
            Api.keepOutOfRocketUntilReady(rocket, count)
        end

        local diff = targetPos - hrp.Position
        if diff.Magnitude <= 3.5 then
            hrp.CFrame = CFrame.new(targetPos)
            hrp.AssemblyLinearVelocity = Vector3.zero
            if useUndergroundSupport then
                updateSupportPart(targetPos)
            end
            break
        end

        local dt = RunService.Heartbeat:Wait()
        local step = math.min(speed * dt, diff.Magnitude)
        local nextPos = hrp.Position + (diff.Unit * step)
        hrp.CFrame = CFrame.new(nextPos)
        hrp.AssemblyLinearVelocity = Vector3.zero
        if useUndergroundSupport then
            updateSupportPart(nextPos)
        end
        timeout += dt
    end
end

resetCharacterAndWaitRespawn = function()
    turnOffSupportPart()
    local oldChar = LocalPlayer.Character
    if oldChar then
        local hum = oldChar:FindFirstChildWhichIsA("Humanoid")
        if hum then
            hum.Health = 0
        else
            oldChar:BreakJoints()
        end
    end

    local newChar = LocalPlayer.CharacterAdded:Wait()
    if not _G.AutoFarmUmbriel then return nil end

    newChar:WaitForChild("HumanoidRootPart", 10)
    newChar:WaitForChild("Humanoid", 10)
    task.wait(1)
    return newChar
end

local function forceGoToEarthShopAndSell(rocket)
    turnOffSupportPart()
    local shopObj, sellerPos = getShopObjAndSellerPos()
    local fallbackEarthPos = Api.getEarthPos()
    local dest = sellerPos or (fallbackEarthPos and (fallbackEarthPos + Vector3.new(0, 5, 0)))
    if not dest then return end

    local hasRocket = rocket and rocket.Parent ~= nil
    if hasRocket then
    local shipDockPos = Vector3.new(-3209.1640625, 16.83357048034668, -1271.7335205078125)
        Api.tpRocketAndCharTo(rocket, shipDockPos)
    else
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp then
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.CFrame = CFrame.new(dest + Vector3.new(24, 10, 24))
        end
    end

    task.wait(4)
    if not _G.AutoFarmUmbriel then return end

    if Api.isSeatedInRocket(nil) then
        Api.invokeGetOut()
        task.wait(0.35)
    end

    Api.setCharNoclip(true)
    shopObj, sellerPos = getShopObjAndSellerPos()
    local finalShopPos = sellerPos or dest
    flyCharTo(finalShopPos, true, rocket, 4, false)

    local sellHold = 0
    while _G.AutoFarmUmbriel and sellHold < 1.5 do
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp then
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.CFrame = CFrame.new(finalShopPos)
        end
        sellHold += 0.3
        task.wait(0.3)
    end

    if _G.AutoFarmUmbriel then
    task.wait(0.5)

    if _G.AutoFarmUmbriel then
        Api.setCharNoclip(false)
        resetCharacterAndWaitRespawn()
    end
end
end

local selectedFarmMode = "Umbriel"

local FARM_MODE_ORDER = {"Umbriel", "Sedna", "Crate"}

local function getNextFarmMode(mode)
    for index, name in ipairs(FARM_MODE_ORDER) do
        if name == mode then
            return FARM_MODE_ORDER[index % #FARM_MODE_ORDER + 1]
        end
    end
    return FARM_MODE_ORDER[1]
end

local function refreshFarmModeUI()
    local nextMode = getNextFarmMode(selectedFarmMode)
    FarmModeButton.Text = "Chế độ: " .. selectedFarmMode .. "  →  " .. nextMode
    FarmToggleButton.Text = "Farm " .. selectedFarmMode .. ": OFF"
    for crateType, check in pairs(CrateChecks) do
        local enabled = _G.CrateFarmSelected[crateType] == true
        check.Text = (enabled and "☑ " or "☐ ") .. crateType
        check.BackgroundColor3 = enabled
            and Color3.fromRGB(45, 115, 75)
            or Color3.fromRGB(55, 55, 65)
        check.Visible = selectedFarmMode == "Crate"
    end
end

local function setFarmButtonVisual(btn, isOn, statusText)
    if btn then
        if isOn then
            local icons = {Umbriel = " 🪐", Sedna = " ❄️", Crate = " 📦"}
            btn.Text = "Farm " .. selectedFarmMode .. ": ON" .. (icons[selectedFarmMode] or "")
            btn.BackgroundColor3 = Color3.fromRGB(160, 70, 220)
        else
            btn.Text = "Farm " .. selectedFarmMode .. ": OFF"
            btn.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
        end
    end
    if FarmStatusLabel and statusText then
        FarmStatusLabel.Text = statusText
    end
end

-- =========================================================
-- SWITCH TO NEW EARTH ROCKET AFTER SELL + FARM RESET
-- =========================================================
local function switchToPendingEarthRocket(btn)
    local newRocket = _G.PendingEarthRocket

    -- Lưu riêng danh tính hai tàu
    local oldRocket = _G.OldRocketModel or _G.FrozenRocketModel

    _G.OldRocketModel = oldRocket
    _G.NewRocketModel = newRocket

    if not _G.AutoFarmUmbriel then return nil end
    if not isPlayerAtEarth() then return nil end

    if not isValidRocketModel(newRocket)
        or not isShipAtEarth(newRocket) then
        _G.PendingEarthRocket = nil
        return nil
    end

    if newRocket == _G.BoundRocketModel then
        _G.PendingEarthRocket = nil
        return _G.BoundRocketModel
    end

    setFarmButtonVisual(
        btn,
        true,
        "Phát hiện tàu mới! Đang chuyển tàu..."
    )

    -- GetOut nếu nhân vật vẫn đang ngồi tàu
    if Api.isSeatedInRocket(nil) then
        Api.invokeGetOut()

        local elapsed = 0
        while _G.AutoFarmUmbriel
            and Api.isSeatedInRocket(nil)
            and elapsed < 5 do
            task.wait(0.1)
            elapsed += 0.1
        end

        -- Chỉ reset thêm nếu GetOut không thành công
        if _G.AutoFarmUmbriel and Api.isSeatedInRocket(nil) then
            task.wait(3)
            local newChar = resetCharacterAndWaitRespawn()

            if not newChar or not _G.AutoFarmUmbriel then
                return nil
            end
        end
    end

    if not _G.AutoFarmUmbriel then return nil end

    -- Kiểm tra tàu mới lần cuối
    if not isValidRocketModel(newRocket)
        or not isShipAtEarth(newRocket) then
        _G.PendingEarthRocket = nil
        return nil
    end

-- Đưa tàu cũ ra xa sau khi xác nhận tàu mới
if oldRocket
    and oldRocket ~= newRocket
    and isValidRocketModel(oldRocket) then

    oldRocket:PivotTo(
        oldRocket:GetPivot() + Vector3.new(0, 10000, 0)
    )

    print("[RocketSwitch] Đã đưa tàu cũ ra xa:", oldRocket.Name)
end

-- Gỡ Freeze tàu cũ
Api.unfreezeRocketClient()
print("[RocketSwitch] Frozen is old?",
    _G.FrozenRocketModel == oldRocket)

    -- Bind tàu mới
    _G.BoundRocketModel = newRocket
    _G.OldRocketModel = newRocket
    _G.BoundRocketSpawnPos = newRocket:GetPivot().Position
    _G.PendingEarthRocket = nil

    -- Freeze tàu mới
    Api.freezeRocketClient(newRocket, true)

    -- Lên đúng tàu mới
    if not Api.boardRocketAndWait2s(newRocket) then
        return nil
    end

    print("[RocketSwitch] Đã chuyển sang tàu mới:", newRocket.Name)

    return newRocket
end

local function waitForFarmRocket(btn, maxWaitSeconds)
    -- Timeout chỉ tính khi nhân vật đang ở ngoài Trái Đất.
    -- Ở Earth vẫn phải chờ Shuttle xuất hiện như logic cũ, không giới hạn thời gian.
    local outsideEarthWaitStartedAt = nil

    while _G.AutoFarmUmbriel do
        local atEarthNow = isPlayerAtEarth()

        if atEarthNow then
            -- Khi đã về Earth, tắt đồng hồ timeout để tiếp tục chờ Shuttle bình thường.
            outsideEarthWaitStartedAt = nil
        elseif maxWaitSeconds then
            outsideEarthWaitStartedAt = outsideEarthWaitStartedAt or os.clock()

            if os.clock() - outsideEarthWaitStartedAt >= maxWaitSeconds then
                return nil
            end
        end

        -- Chỉ tìm tàu mới khi người chơi đang ở Trái Đất.
        if atEarthNow then
            if _G.BoundRocketModel and not isValidRocketModel(_G.BoundRocketModel) then
                _G.BoundRocketModel = nil
            end

            local rocket = Api.getClientRocket()

            if rocket then
                return rocket
            end

            setFarmButtonVisual(
                btn,
                true,
                "Trạng thái: Đang chờ tàu tại Trái Đất..."
            )

            task.wait(1)

        else
            -- Đang ngoài Trái Đất mà mất tàu: chờ 3 giây.
            setFarmButtonVisual(
                btn,
                true,
                "Trạng thái: Mất tàu! Đang chờ khôi phục..."
            )

            local waitTime = 0

            while _G.AutoFarmUmbriel
                and not isPlayerAtEarth()
                and waitTime < 3 do

                if _G.BoundRocketModel
                    and isValidRocketModel(_G.BoundRocketModel) then
                    return _G.BoundRocketModel
                end

                task.wait(0.25)
                waitTime += 0.25
            end

            if not _G.AutoFarmUmbriel then
                return nil
            end

            -- Vẫn chưa có tàu và vẫn ở ngoài không gian: hồi sinh.
            if not isPlayerAtEarth()
                and (not _G.BoundRocketModel
                or not isValidRocketModel(_G.BoundRocketModel)) then

                setFarmButtonVisual(
                    btn,
                    true,
                    "Trạng thái: Đang trở về Trái Đất..."
                )

                resetCharacterAndWaitRespawn()

                if not _G.AutoFarmUmbriel then
                    return nil
                end

                -- Chỉ bỏ liên kết tàu cũ sau khi đã về Trái Đất.
                local earthWait = 0

                while _G.AutoFarmUmbriel
                    and not isPlayerAtEarth()
                    and earthWait < 10 do

                    task.wait(0.25)
                    earthWait += 0.25
                end

                if isPlayerAtEarth() then
                    _G.BoundRocketModel = nil
                end
            end
        end
    end

    return nil
end

-- =====================================================================
-- CRATE FARM HELPERS
-- =====================================================================
local CRATE_TOOL_NAMES = {
    Rare = "Rare Crate",
    Epic = "Epic Crate",
    Legendary = "Legendary Crate",
    Mythic = "Mythic Crate",
}

local function getOwnedCrateTool(crateName)
    local char = LocalPlayer.Character
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    local tool = char and char:FindFirstChild(crateName)
    if tool and tool:IsA("Tool") then return tool end
    tool = backpack and backpack:FindFirstChild(crateName)
    if tool and tool:IsA("Tool") then return tool end
    return nil
end

local function getWorldCratePosition(obj)
    if not obj or not obj.Parent then return nil end
    if obj:IsA("BasePart") then return obj.Position end
    if obj:IsA("Model") then return obj:GetPivot().Position end
    local handle = obj:FindFirstChild("Handle", true)
    if handle and handle:IsA("BasePart") then return handle.Position end
    local part = obj:FindFirstChildWhichIsA("BasePart", true)
    return part and part.Position or nil
end

local function isInAnyPlayerCharacter(obj)
    for _, player in ipairs(Players:GetPlayers()) do
        local char = player.Character
        if char and obj:IsDescendantOf(char) then
            return true
        end
    end
    return false
end

local function isCrateInExcludedArea(obj)
    local current = obj.Parent
    while current and current ~= Workspace do
        local name = string.lower(current.Name)
        -- Bỏ qua crate trưng bày ở khu NPC/shop, lobby và safezone.
        if string.find(name, "shop")
            or string.find(name, "lobby")
            or string.find(name, "safezone") then
            return true
        end
        current = current.Parent
    end
    return false
end

local function findNearestWorldCrate(selectedNames, fromPos)
    local wanted = {}
    for _, name in ipairs(selectedNames) do wanted[name] = true end

    local bestObj, bestName, bestPos, bestDistance = nil, nil, nil, math.huge
    for _, obj in ipairs(Workspace:GetDescendants()) do
        -- Quét BasePart và lấy Position giống cách Crate ESP đang làm.
        if obj:IsA("BasePart")
            and wanted[obj.Name]
            and obj.Transparency < 1
            and obj.CanCollide == true
            and not isInAnyPlayerCharacter(obj)
            and not isCrateInExcludedArea(obj) then

            local pos = obj.Position
            local distance = (pos - fromPos).Magnitude
            if distance < bestDistance then
                bestObj = obj
                bestName = obj.Name
                bestPos = pos
                bestDistance = distance
            end
        end
    end
    return bestObj, bestName, bestPos
end

local function getSelectedCrateNames()
    local names = {}
    for _, crateType in ipairs({"Rare", "Epic", "Legendary", "Mythic"}) do
        if _G.CrateFarmSelected[crateType] then
            table.insert(names, CRATE_TOOL_NAMES[crateType])
        end
    end
    return names
end

-- =====================================================================
-- AUTO DIG PICKAXE - CRATE FARM ONLY
-- =====================================================================

local function findCrateFarmPickaxe()
    local char = LocalPlayer.Character
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")

    -- Tim trong Character truoc
    if char then
        for _, tool in ipairs(char:GetChildren()) do
            if tool:IsA("Tool")
                and tool.Name:lower():find("pickaxe", 1, true) then
                return tool
            end
        end
    end

    -- Neu chua equip thi tim trong Backpack
    if backpack then
        for _, tool in ipairs(backpack:GetChildren()) do
            if tool:IsA("Tool")
                and tool.Name:lower():find("pickaxe", 1, true) then
                return tool
            end
        end
    end

    return nil
end

local function equipAndActivateCratePickaxe()
    local char = LocalPlayer.Character
    local humanoid = char and char:FindFirstChildOfClass("Humanoid")

    if not char or not humanoid then
        return false
    end

    local pickaxe = findCrateFarmPickaxe()
    if not pickaxe then
        return false
    end

    -- Tu dong trang bi Pickaxe
    if pickaxe.Parent ~= char then
        humanoid:EquipTool(pickaxe)
        return true
    end

    -- Kich hoat Pickaxe khi da trang bi
    pickaxe:Activate()
    return true
end

local function isWorldCrateStillScannable(crateObj, crateName)
    if not crateObj or not crateObj.Parent then
        return false
    end

    return crateObj:IsA("BasePart")
        and crateObj:IsDescendantOf(Workspace)
        and crateObj.Name == crateName
        and crateObj.Transparency < 1
        and crateObj.CanCollide == true
        and not isInAnyPlayerCharacter(crateObj)
        and not isCrateInExcludedArea(crateObj)
end

local function forceGoToCrateSellZone(rocket, crateName)
    if not isValidRocketModel(rocket) then
        return false
    end

    -- Buoc 1: Dua tau ve gan Earth
    local earthPos = Api.getEarthPos() or EARTH_POS

    local arrived = Api.tpRocketAndCharTo(
        rocket,
        earthPos + Vector3.new(0, 80, 0)
    )

    if not arrived then
        task.wait(1)

        earthPos = Api.getEarthPos() or EARTH_POS

        arrived = Api.tpRocketAndCharTo(
            rocket,
            earthPos + Vector3.new(0, 80, 0)
        )
    end

    if not arrived or not _G.AutoFarmUmbriel then
        return false
    end

    -- Buoc 2: Cho ShopCrates duoc Streaming vao client
    local sellZone = nil
    local elapsed = 0

    while _G.AutoFarmUmbriel and elapsed < 20 do
        local planets = Workspace:FindFirstChild("Planets")
        local earth = planets and planets:FindFirstChild("Earth")
        local buildings = earth and earth:FindFirstChild("Buildings")
        local shopCrates = buildings and buildings:FindFirstChild("ShopCrates")
        local candidate = shopCrates and shopCrates:FindFirstChild("SellZoneTouch")

        if candidate and candidate:IsA("BasePart") then
            sellZone = candidate
            break
        end

        setFarmButtonVisual(
            FarmToggleButton,
            true,
            "Dang cho khu ban crate tai Earth tai..."
        )

        task.wait(0.5)
        elapsed += 0.5
    end

    if not _G.AutoFarmUmbriel or not sellZone then
        return false
    end

    -- Buoc 3: Dua tau den gan SellZoneTouch
    local dockPos = Vector3.new(-3209.1640625, 16.83357048034668, -1271.7335205078125)

    if not Api.tpRocketAndCharTo(rocket, dockPos) then
        return false
    end

    task.wait(2)
    if not _G.AutoFarmUmbriel then
        return false
    end

    -- Buoc 4: Xuong tau va di vao vung ban
    if Api.isSeatedInRocket(nil) then
        Api.invokeGetOut()
        task.wait(0.35)
    end

    Api.setCharNoclip(true)
    flyCharTo(sellZone.Position, true, rocket, 0, false)

    -- Buoc 5: Cho xac nhan crate da duoc ban
    elapsed = 0

    while _G.AutoFarmUmbriel and elapsed < 12 do
        if not getOwnedCrateTool(crateName) then
            Api.setCharNoclip(false)
            return true
        end

        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")

        if hrp then
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.CFrame = CFrame.new(sellZone.Position)
        end

        task.wait(0.25)
        elapsed += 0.25
    end

    Api.setCharNoclip(false)
    return not getOwnedCrateTool(crateName)
end

local function runCrateFarm(btn, rocket)
    Api.freezeRocketClient(rocket, true)
    Api.setCharNoclip(true)

    while _G.AutoFarmUmbriel do
        local selectedNames = getSelectedCrateNames()
        if #selectedNames == 0 then
            setFarmButtonVisual(btn, true, "Crate Farm: Hãy tích ít nhất một loại crate.")
            task.wait(1)
            continue
        end

        if not _G.BoundRocketModel or not isValidRocketModel(_G.BoundRocketModel) then
            rocket = waitForFarmRocket(btn)
            if not rocket or not _G.AutoFarmUmbriel then break end
        else
            rocket = _G.BoundRocketModel
        end

        Api.freezeRocketClient(rocket, true)

        -- Luôn lên đúng tàu và bay ra ngoài trước để Workspace stream crate vào client.
        local boarded = false
        for attempt = 1, 3 do
            if not _G.AutoFarmUmbriel then break end
            if not isValidRocketModel(rocket) then break end
            if Api.boardRocketAndWait2s(rocket) then
                boarded = true
                break
            end
            task.wait(1)
        end
        if not _G.AutoFarmUmbriel then break end
        if not boarded then
            rocket = waitForFarmRocket(btn)
            if not rocket or not _G.AutoFarmUmbriel then break end
            continue
        end

        Api.leavePlanetAway(rocket, Api.getEarthPos())
        if not _G.AutoFarmUmbriel then break end
        if not isValidRocketModel(rocket) then
            rocket = waitForFarmRocket(btn)
            if not rocket or not _G.AutoFarmUmbriel then break end
            continue
        end

        -- Quét giống ESP sau khi đã ra ngoài không gian; không bay nhầm crate trưng bày ở NPC.
        setFarmButtonVisual(btn, true, "Crate Farm: Đang quét crate đã chọn ngoài không gian...")
        local crateObj, crateName, cratePos
        repeat
            if not _G.AutoFarmUmbriel then break end
            crateObj, crateName, cratePos = findNearestWorldCrate(selectedNames, rocket:GetPivot().Position)
            if not crateObj or not cratePos then task.wait(1) end
        until crateObj and cratePos or not _G.AutoFarmUmbriel
        if not _G.AutoFarmUmbriel then break end

        setFarmButtonVisual(btn, true, "Crate Farm: Đang tiếp cận " .. crateName .. "...")
        if not crateObj.Parent then
            crateObj, crateName, cratePos = findNearestWorldCrate(selectedNames, rocket:GetPivot().Position)
        else
            cratePos = crateObj.Position
        end
        if not crateObj or not cratePos then
            task.wait(0.5)
            continue
        end

        local rocketTarget = cratePos + Vector3.new(0, 10, 0)
        if not Api.tpRocketAndCharTo(rocket, rocketTarget) then
            task.wait(1)
            continue
        end
        task.wait(2)
        if not _G.AutoFarmUmbriel then break end

        if Api.isSeatedInRocket(rocket) then
            Api.invokeGetOut()
        end
        task.wait(0.5)

        local Event = game:GetService("ReplicatedStorage").Events.CommonFunction
Event:InvokeServer("ropeCut", {})

                -- Bay toi crate va bat dau tu dong dao bang Pickaxe.
        local char = LocalPlayer.Character
local hrp = char and char:FindFirstChild("HumanoidRootPart")
if not hrp or not crateObj or not crateObj.Parent then
    break
end

local toCrate = Vector3.new(
    cratePos.X - hrp.Position.X,
    0,
    cratePos.Z - hrp.Position.Z
)

if toCrate.Magnitude < 0.1 then
    toCrate = Vector3.new(0, 0, 1)
end

local awayFromCrate = -toCrate.Unit
local standDistance = math.max(crateObj.Size.X, crateObj.Size.Z) * 0.5 + 0.5

local standPos = Vector3.new(
    cratePos.X,
    cratePos.Y,
    cratePos.Z
) + awayFromCrate * standDistance

flyCharTo(standPos, true, rocket, 0, false)

        if not _G.AutoFarmUmbriel then break end

        local digDone = false

        while _G.AutoFarmUmbriel do
            -- Chi kiem tra crate muc tieu cua chuyen nay.
            if not isWorldCrateStillScannable(crateObj, crateName) then
                digDone = true
                break
            end
            
            -- Giu nhan vat dung yen va luon quay mat ve crate.
local char = LocalPlayer.Character
local hrp = char and char:FindFirstChild("HumanoidRootPart")

if hrp then
    local currentCratePos = crateObj.Position

    local lookAtPos = Vector3.new(
        currentCratePos.X,
        standPos.Y,
        currentCratePos.Z
    )

    hrp.CFrame = CFrame.lookAt(standPos, lookAtPos)
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero
end

            -- Cho Pickaxe neu chua tim thay.
            if not findCrateFarmPickaxe() then
                setFarmButtonVisual(btn, true, "Không tìm thấy Pickaxe. Đang chờ...")
                task.wait(1)
            else
                setFarmButtonVisual(btn, true, "Đang đào " .. crateName .. " bằng Pickaxe...")
                equipAndActivateCratePickaxe()
                task.wait(0.5)
            end
        end

        if not _G.AutoFarmUmbriel then break end
        if not digDone then break end

        -- Cho game cap nhat vat pham truoc khi quay ve.
        task.wait(0.5)

        Api.setCharNoclip(false)
        setFarmButtonVisual(btn, true, "Đã đào xong " .. crateName .. ". Đang quay về Earth...")

        Api.setCharNoclip(false)
        setFarmButtonVisual(btn, true, "Đã lấy " .. crateName .. ". Đang quay về Earth...")

        local returnBoarded = false
        for attempt = 1, 3 do
            if not _G.AutoFarmUmbriel then break end
            if not isValidRocketModel(rocket) then break end
            if Api.boardRocketForReturn(rocket) then
                returnBoarded = true
                break
            end
            task.wait(1)
        end
        if not _G.AutoFarmUmbriel then break end
        if not returnBoarded then
            if not isPlayerAtEarth() then
                resetCharacterAndWaitRespawn()
            end
            task.wait(0.5)
            continue
        end

                -- Rời khu vực crate trước khi quay về Earth.
        Api.leavePlanetAway(rocket, cratePos)
        if not _G.AutoFarmUmbriel then break end
        if not isValidRocketModel(rocket) then
            rocket = waitForFarmRocket(btn)
            if not rocket or not _G.AutoFarmUmbriel then break end
            continue
        end

        local sold = false
        while _G.AutoFarmUmbriel and not sold do
            setFarmButtonVisual(btn, true, "Đang bán " .. crateName .. " tại SellZoneTouch...")
            sold = forceGoToCrateSellZone(rocket, crateName)
            if not sold and _G.AutoFarmUmbriel then
                setFarmButtonVisual(btn, true, "Chưa xác nhận bán " .. crateName .. ". Đang thử lại vùng bán...")
                task.wait(2)
            end
        end
        if not _G.AutoFarmUmbriel then break end

if sold then
    setFarmButtonVisual(btn, true, "Đã bán " .. crateName .. ". Đang reset...")
    resetCharacterAndWaitRespawn()

    if not _G.AutoFarmUmbriel then break end

    setFarmButtonVisual(btn, true, "Đã reset. Đang chờ 5 giây...")
    task.wait(5)

    if not _G.AutoFarmUmbriel then break end

-- Kiểm tra và đổi tàu mới sau khi sell + reset
if _G.PendingEarthRocket then
    local switchedRocket = switchToPendingEarthRocket(btn)

    if switchedRocket then
        rocket = switchedRocket
    else
        rocket = _G.BoundRocketModel or rocket
    end
else
    rocket = _G.BoundRocketModel or rocket
        end
     end
   end
end


-- =====================================================================
-- SEDNA FARM HELPERS
-- =====================================================================

local function getSednaModel()
    local planets = Workspace:FindFirstChild("Planets")
    return planets and planets:FindFirstChild("Sedna")
end

-- Tim truc tiep cac MeshPart A1-A5 trong Workspace.Planets.Sedna.Artifacts.
-- Moi lan quet deu doc Position hien tai; khong phu thuoc Custom ESP hay toa do co dinh.
local function findNearestSednaArtifact(processedArtifacts)
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local fromPos = hrp and hrp.Position or Vector3.zero

    local sedna = getSednaModel()
    local artifactsFolder = sedna and sedna:FindFirstChild("Artifacts")
    if not artifactsFolder then
        return nil, nil, nil, 0, 0
    end

    local bestArtifact, bestPos
    local bestDistance = math.huge
    local artifactCount = 0
    local promptCount = 0

    for _, artifact in ipairs(artifactsFolder:GetChildren()) do
        if artifact:IsA("BasePart") then
            artifactCount += 1

            local prompt = artifact:FindFirstChild("PPrompt", true)
            if prompt and prompt:IsA("ProximityPrompt") then
                promptCount += 1

                local alreadyProcessed = processedArtifacts
                    and (processedArtifacts[artifact] or processedArtifacts[artifact.Name])

                -- Khong yeu cau Prompt.Enabled o giai doan chon muc tieu:
                -- mot so PPrompt chi duoc bat khi nguoi choi den gan Artifact.
                -- Chi can Prompt ton tai; viec Enabled duoc kiem tra sau khi bay toi.
                if not alreadyProcessed then
                    local pos = artifact.Position
                    local distance = (pos - fromPos).Magnitude

                    if distance < bestDistance then
                        bestArtifact = artifact
                        bestPos = pos
                        bestDistance = distance
                    end
                end
            end
        end
    end

    -- Tra ve MeshPart nhu Adornee; Prompt duoc tim rieng sau khi den noi.
    return bestArtifact, bestArtifact, bestPos, artifactCount, promptCount
end

local function getSednaPromptWorldPosition(prompt)
    if not prompt or not prompt.Parent then return nil end

    local parent = prompt.Parent
    if parent:IsA("Attachment") then
        return parent.WorldPosition
    elseif parent:IsA("BasePart") then
        return parent.Position
    end

    local part = parent:FindFirstChildWhichIsA("BasePart", true)
    if part then
        return part.Position
    end

    local ancestor = parent.Parent
    while ancestor and ancestor ~= Workspace do
        if ancestor:IsA("BasePart") then
            return ancestor.Position
        elseif ancestor:IsA("Model") then
            local ok, pivot = pcall(function()
                return ancestor:GetPivot()
            end)
            if ok and pivot then
                return pivot.Position
            end
        end
        ancestor = ancestor.Parent
    end

    return nil
end

-- Uu tien Prompt nam trong Artifact/Adornee. Neu Prompt duoc dat ben ngoai
-- container Artifact, tim Prompt Enabled gan vi tri Artifact sau khi da bay toi.
local function findSednaPromptNearArtifact(artifact, adornee, artifactPos)
    if not artifactPos then return nil end

    local bestPrompt, bestDistance = nil, math.huge
    local seenPrompts = {}

    local function considerPrompt(prompt, directMatch)
        if not prompt or not prompt:IsA("ProximityPrompt")
            or not prompt.Parent or not prompt.Enabled
            or seenPrompts[prompt] then
            return
        end

        seenPrompts[prompt] = true
        local promptPos = getSednaPromptWorldPosition(prompt)
        if not promptPos then return end

        local distance = (promptPos - artifactPos).Magnitude
        local maxDistance = math.max(18, (prompt.MaxActivationDistance or 0) + 8)
        if directMatch or distance <= maxDistance then
            if distance < bestDistance then
                bestPrompt = prompt
                bestDistance = distance
            end
        end
    end

    local function scanDirect(root)
        if not root then return end
        if root:IsA("ProximityPrompt") then
            considerPrompt(root, true)
        end
        for _, item in ipairs(root:GetDescendants()) do
            if item:IsA("ProximityPrompt") then
                considerPrompt(item, true)
            end
        end
    end

    scanDirect(artifact)
    if adornee ~= artifact then
        scanDirect(adornee)
    end

    if bestPrompt then
        return bestPrompt, bestDistance
    end

    -- Prompt co the la sibling/nam tren container khac, nen quet gan vi tri.
    local sedna = getSednaModel()
    local promptRoot = sedna or Workspace
    for _, item in ipairs(promptRoot:GetDescendants()) do
        if item:IsA("ProximityPrompt") then
            considerPrompt(item, false)
        end
    end

    -- Mot so game dat prompt o container khac ngoai model Sedna.
    if not bestPrompt and sedna then
        for _, item in ipairs(Workspace:GetDescendants()) do
            if item:IsA("ProximityPrompt") then
                considerPrompt(item, false)
            end
        end
    end

    return bestPrompt, bestDistance
end

local function findSednaDrillTool()
    local char = LocalPlayer.Character
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")

    if char then
        for _, item in ipairs(char:GetChildren()) do
            if item:IsA("Tool")
                and string.find(string.lower(item.Name), "drill", 1, true) then
                return item
            end
        end
    end

    if backpack then
        for _, item in ipairs(backpack:GetChildren()) do
            if item:IsA("Tool")
                and string.find(string.lower(item.Name), "drill", 1, true) then
                return item
            end
        end
    end

    return nil
end

local function equipSednaDrill()
    local char = LocalPlayer.Character
    local humanoid = char and char:FindFirstChildOfClass("Humanoid")
    if not char or not humanoid then return false end

    local drill = findSednaDrillTool()
    if not drill then return false end

    if drill.Parent ~= char then
        local ok = pcall(function()
            humanoid:EquipTool(drill)
        end)
        if not ok then return false end
    end

    local deadline = os.clock() + 2
    repeat
        task.wait(0.1)
        char = LocalPlayer.Character
        if not char then return false end
        if drill.Parent == char then
            return true
        end
    until os.clock() >= deadline

    return false
end

local function runSednaFarm(btn, rocket)
    local sednaSupportFollowConn = nil
    -- Giữ nhân vật tại điểm đứng trong lúc chờ/tương tác Prompt, giống Umbriel.
    local sednaHoldPosition = nil

    local function stopSednaSupportFollow()
        if sednaSupportFollowConn then
            sednaSupportFollowConn:Disconnect()
            sednaSupportFollowConn = nil
        end
        sednaHoldPosition = nil
    end

    -- Watchdog chỉ theo dõi các giai đoạn ngoài Prompt Handler.
    local noArtifactSince = nil
    local drillMissingSince = nil
    local getOutFailCount = 0
    local destinationFailCount = 0
    local arrivalFailCount = 0
    local watchdogResetCount = 0
    local watchdogRestartTrip = false

    local function sednaWatchdogReset(reason)
        if not _G.AutoFarmUmbriel then return false end

        -- Tránh reset lặp vô hạn nếu hai lần phục hồi liên tiếp đều không hiệu quả.
        if watchdogResetCount >= 2 then
            setFarmButtonVisual(btn, true,
                "Farm Sedna: Watchdog đã reset 2 lần nhưng vẫn kẹt. Đã dừng farm.")
            stopSednaSupportFollow()
            turnOffSupportPart()
            Api.setCharNoclip(false)
            Api.unfreezeRocketClient()
            _G.AutoFarmUmbriel = false
            return false
        end

        watchdogResetCount += 1
        setFarmButtonVisual(btn, true,
            "Farm Sedna: Kẹt (" .. reason .. "), đang reset nhân vật...")

        -- Dọn trạng thái cũ trước khi hồi sinh.
        sednaHoldPosition = nil
        stopSednaSupportFollow()
        turnOffSupportPart()
        Api.setCharNoclip(false)
        Api.unfreezeRocketClient()

        -- Giữ lại Shuttle còn hợp lệ nếu vẫn đang ở ngoài Earth;
        -- nếu respawn về Earth thì tìm tàu Earth mới.
        local retainedRocket = isValidRocketModel(rocket) and rocket
            or (isValidRocketModel(_G.BoundRocketModel) and _G.BoundRocketModel or nil)

        local newChar = resetCharacterAndWaitRespawn()
        if not newChar or not _G.AutoFarmUmbriel then
            return false
        end

        if isPlayerAtEarth() then
            rocket = nil
            _G.BoundRocketModel = nil
            _G.BoundRocketSpawnPos = nil
        else
            rocket = retainedRocket
            _G.BoundRocketModel = retainedRocket
            if retainedRocket then
                _G.BoundRocketSpawnPos = retainedRocket:GetPivot().Position
            else
                _G.BoundRocketSpawnPos = nil
            end
        end

        noArtifactSince = nil
        drillMissingSince = nil
        getOutFailCount = 0
        destinationFailCount = 0
        arrivalFailCount = 0
        task.wait(1)

        watchdogRestartTrip = true
        return true
    end
    
    while _G.AutoFarmUmbriel do
        watchdogRestartTrip = false

        if not isValidRocketModel(rocket) then
            rocket = waitForFarmRocket(btn, 20)
            if not rocket then
                if sednaWatchdogReset("không tìm thấy Shuttle trong 20 giây") then
                    watchdogRestartTrip = false
                    continue
                end
                break
            end
            if not _G.AutoFarmUmbriel then break end
        end

        Api.freezeRocketClient(rocket, true)
        Api.setCharNoclip(true)
        setFarmButtonVisual(btn, true, "Farm Sedna: Đang lên Shuttle...")

        local boarded = false
        for attempt = 1, 3 do
            if not _G.AutoFarmUmbriel then break end
            if isValidRocketModel(rocket) and Api.boardRocketAndWait2s(rocket, 10) then
                boarded = true
                break
            end
            task.wait(1)
        end
        if not _G.AutoFarmUmbriel then break end
        if not boarded then
            if sednaWatchdogReset("không lên được Shuttle đi Sedna sau 3 lần thử") then
                watchdogRestartTrip = false
                continue
            end
            break
        end

        Api.leavePlanetAway(rocket, Api.getEarthPos())
        if not _G.AutoFarmUmbriel then break end

        local sednaDest
        local destinationDeadline = os.clock() + 10
        repeat
            sednaDest = getPlanetDestination("Sedna")
            if sednaDest then break end
            task.wait(0.25)
        until not _G.AutoFarmUmbriel or os.clock() >= destinationDeadline

        if not _G.AutoFarmUmbriel then break end
        local movedToSedna = sednaDest and Api.tpRocketAndCharTo(rocket, sednaDest)
        if not movedToSedna then
            destinationFailCount += 1
            setFarmButtonVisual(btn, true, "Farm Sedna: Không lấy được tọa độ Sedna, đang thử lại...")
            if destinationFailCount >= 3 then
                if sednaWatchdogReset("không xác định/di chuyển tới Sedna sau 3 lần") then
                    watchdogRestartTrip = false
                    continue
                end
                break
            end
            task.wait(1)
            continue
        end
        destinationFailCount = 0

        local arrived = false
        local arrivalDeadline = os.clock() + 8
        while _G.AutoFarmUmbriel and os.clock() < arrivalDeadline do
            if not isValidRocketModel(rocket) then break end
            local rocketPos = rocket:GetPivot().Position
            local char = LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if Api.isSeatedInRocket(rocket)
                and (rocketPos - sednaDest).Magnitude <= 120
                and hrp and (hrp.Position - rocketPos).Magnitude <= 120 then
                arrived = true
                break
            end
            task.wait(0.2)
        end

        if not _G.AutoFarmUmbriel then break end
        if not arrived then
            arrivalFailCount += 1
            setFarmButtonVisual(btn, true, "Farm Sedna: Chưa xác nhận đến nơi, đang thử lại...")
            if arrivalFailCount >= 3 then
                if sednaWatchdogReset("không xác nhận được đã tới Sedna sau 3 lần") then
                    watchdogRestartTrip = false
                    continue
                end
                break
            end
            task.wait(1)
            continue
        end
        arrivalFailCount = 0

        -- Cho Shuttle/nhan vat on dinh sau teleport truoc khi roi tau.
        setFarmButtonVisual(btn, true, "Farm Sedna: Đã đến nơi, chờ 3 giây trước khi GetOut...")
        task.wait(3)
        if not _G.AutoFarmUmbriel then break end

        if not Api.invokeGetOut() then
            getOutFailCount += 1
            setFarmButtonVisual(btn, true, "Farm Sedna: Không thể rời Shuttle, đang thử lại...")
            if getOutFailCount >= 3 then
                if sednaWatchdogReset("không thể gọi GetOut sau 3 lần") then
                    watchdogRestartTrip = false
                    continue
                end
                break
            end
            task.wait(1)
            continue
        end

        local getOutDeadline = os.clock() + 4
        while _G.AutoFarmUmbriel and Api.isSeatedInRocket(rocket)
            and os.clock() < getOutDeadline do
            task.wait(0.1)
        end
        if not _G.AutoFarmUmbriel then break end
        if Api.isSeatedInRocket(rocket) then
            getOutFailCount += 1
            if getOutFailCount >= 3 then
                if sednaWatchdogReset("vẫn mắc kẹt trên Shuttle sau 3 lần GetOut") then
                    watchdogRestartTrip = false
                    continue
                end
                break
            end
            task.wait(1)
            continue
        end
        getOutFailCount = 0
        
                -- Bat platform va theo doi HRP lien tuc trong suot qua trinh farm.
        stopSednaSupportFollow()

        local supportChar = LocalPlayer.Character
        local supportHrp = supportChar
            and supportChar:FindFirstChild("HumanoidRootPart")

        if supportHrp then
            updateSupportPart(supportHrp.Position)
        end

        sednaSupportFollowConn = RunService.Heartbeat:Connect(function()
            if not _G.AutoFarmUmbriel then
                stopSednaSupportFollow()
                return
            end

            local currentChar = LocalPlayer.Character
            local currentHrp = currentChar
                and currentChar:FindFirstChild("HumanoidRootPart")

            if currentHrp then
                if sednaHoldPosition then
                    -- Sao chép cách Umbriel giữ HRP đứng yên khi đào.
                    currentHrp.CFrame = CFrame.new(sednaHoldPosition)
                    currentHrp.AssemblyLinearVelocity = Vector3.zero
                    currentHrp.AssemblyAngularVelocity = Vector3.zero
                    updateSupportPart(sednaHoldPosition)
                else
                    -- Khi đang bay, để sàn theo vị trí HRP như trước.
                    updateSupportPart(currentHrp.Position)
                end
            end
        end)

        local completed = 0
        local processedArtifacts = {}
        while _G.AutoFarmUmbriel and completed < 4 do
            if not equipSednaDrill() then
                drillMissingSince = drillMissingSince or os.clock()
                setFarmButtonVisual(btn, true, "Farm Sedna: Không tìm thấy Tool 'Drill' trong Backpack...")
                if os.clock() - drillMissingSince >= 20 then
                    if sednaWatchdogReset("không tìm thấy Drill trong 20 giây") then
                        break
                    end
                    break
                end
                task.wait(1)
                continue
            end
            drillMissingSince = nil

            -- Giai doan 1: doc truc tiep MeshPart trong Sedna.Artifacts.
            -- Khong can Custom ESP; quet lai sau moi lan tuong tac.
            local artifact, adornee, artifactPos, artifactCount, promptCount =
                findNearestSednaArtifact(processedArtifacts)
            if not artifact or not adornee or not artifactPos then
                noArtifactSince = noArtifactSince or os.clock()
                setFarmButtonVisual(btn, true, string.format(
                    "Farm Sedna: Chưa thấy Artifact khả dụng (MeshPart=%d, Prompt=%d) | %d/4...",
                    artifactCount or 0, promptCount or 0, completed
                ))
                if os.clock() - noArtifactSince >= 30 then
                    if sednaWatchdogReset("không phát hiện Artifact trong 30 giây") then
                        break
                    end
                    break
                end
                task.wait(0.75)
                continue
            end
            noArtifactSince = nil

            setFarmButtonVisual(btn, true, string.format(
                "Farm Sedna: Đang bay tới Artifact (%d/4)...", completed + 1
            ))
            -- Tắt khóa cũ khi bay; sau khi tới nơi sẽ chốt điểm đứng mới.
            sednaHoldPosition = nil
            local artifactStandPos = artifactPos + Vector3.new(0, 2.5, 0)
            flyCharTo(artifactStandPos, true, rocket, completed, true)
            if not _G.AutoFarmUmbriel then break end

            local flightChar = LocalPlayer.Character
            local flightHrp = flightChar and flightChar:FindFirstChild("HumanoidRootPart")
            if not flightHrp
                or (flightHrp.Position - artifactStandPos).Magnitude > 8 then
                if sednaWatchdogReset("không bay tới được Artifact") then
                    break
                end
                break
            end

            -- Umbriel giữ HRP tại standPos và xóa vận tốc trong lúc đào.
            -- Sedna cũng giữ cố định tại đây xuyên suốt thời gian tương tác Prompt.
            local arrivedChar = LocalPlayer.Character
            local arrivedHrp = arrivedChar and arrivedChar:FindFirstChild("HumanoidRootPart")
            if arrivedHrp then
                sednaHoldPosition = artifactStandPos
                arrivedHrp.CFrame = CFrame.new(sednaHoldPosition)
                arrivedHrp.AssemblyLinearVelocity = Vector3.zero
                arrivedHrp.AssemblyAngularVelocity = Vector3.zero
                updateSupportPart(sednaHoldPosition)
            end

            -- Giai doan 2: den gan Artifact roi moi tim Prompt (de ho tro streaming muon).
            local prompt = nil
            local promptDeadline = os.clock() + 6
            repeat
                prompt = findSednaPromptNearArtifact(artifact, adornee, artifactPos)
                if prompt then break end
                setFarmButtonVisual(btn, true,
                    string.format("Farm Sedna: Đã tới Artifact, đang chờ Prompt (%d/4)...", completed)
                )
                task.wait(0.25)
            until not _G.AutoFarmUmbriel or os.clock() >= promptDeadline

            if not _G.AutoFarmUmbriel then break end

            -- Prompt co the nam ngoai container, nen tim lai mot lan bang vi tri gan nhat.
            if not prompt then
                prompt = findSednaPromptNearArtifact(artifact, adornee, artifactPos)
            end

            -- Fire Prompt co retry: pcall thanh cong chi co nghia la ham khong nem loi,
            -- KHONG dam bao game/server da nhan tuong tac. Khong danh dau Artifact xong
            -- chi sau mot lan goi; neu van con va Prompt van bat thi thu lai cung muc tieu.
            -- Fire Prompt: 2 luot, moi luot toi da 6 lan thu.
            local promptConfirmed = false
            local promptFiredAtLeastOnce = false
            local attemptsPerRound = 6
            local maxPromptRounds = 2
            local totalPromptAttempts = 0

            local artifactsFolder = getSednaModel()
            artifactsFolder = artifactsFolder and artifactsFolder:FindFirstChild("Artifacts")

            for promptRound = 1, maxPromptRounds do
                if not _G.AutoFarmUmbriel or promptConfirmed then break end

                for promptAttempt = 1, attemptsPerRound do
                    if not _G.AutoFarmUmbriel or promptConfirmed then break end

                    local artifactStillPresent = artifact
                        and artifact.Parent
                        and artifactsFolder
                        and artifact:IsDescendantOf(artifactsFolder)

                    if not artifactStillPresent then
                        promptConfirmed = true
                        break
                    end

                    local refreshedPrompt = findSednaPromptNearArtifact(
                            artifact, adornee, artifactPos
                          )

                    if refreshedPrompt then
                        prompt = refreshedPrompt
                    elseif not prompt or not prompt.Parent then
                        prompt = artifact:FindFirstChild("PPrompt", true)
                    end

                    if prompt and prompt.Parent and prompt:IsA("ProximityPrompt") then
                        if not prompt.Enabled then
                   local refreshedPrompt = findSednaPromptNearArtifact(
                        artifact, adornee, artifactPos
                      )

                        if refreshedPrompt then
                         prompt = refreshedPrompt
                    end

                         task.wait(0.4)

                        elseif type(fireproximityprompt) == "function" then
                            totalPromptAttempts += 1

                            setFarmButtonVisual(btn, true, string.format(
                                "Farm Sedna: Lượt %d/2 - Thử %d/6 | Artifact %d/4...",
                                promptRound, promptAttempt, completed + 1
                            ))

                            local ok = pcall(function()
                                fireproximityprompt(prompt)
                            end)

                            if ok then
                                promptFiredAtLeastOnce = true
                            end

                            task.wait(0.7)

                            local stillInFolder = artifact.Parent
                                and artifactsFolder
                                and artifact:IsDescendantOf(artifactsFolder)

                            if not stillInFolder or not prompt.Parent then
                               promptConfirmed = true
                               break
                            end
                        else
                            setFarmButtonVisual(btn, true,
                                "Farm Sedna: Không có fireproximityprompt..."
                            )
                            task.wait(0.4)
                        end
                    else
                        setFarmButtonVisual(btn, true, string.format(
                            "Farm Sedna: Đang chờ Prompt - lượt %d/2 (%d/6)...",
                            promptRound, promptAttempt
                        ))
                        task.wait(0.4)
                    end
                end

                if not promptConfirmed and promptRound < maxPromptRounds
                    and _G.AutoFarmUmbriel then
                    setFarmButtonVisual(btn, true,
                        "Farm Sedna: Hết lượt 1, chờ thử lượt 2..."
                    )
                    task.wait(1.5)
                end
            end

            if promptConfirmed then
                processedArtifacts[artifact] = true
                processedArtifacts[artifact.Name] = true
                completed += 1
                task.wait(3)

            elseif _G.AutoFarmUmbriel then
                -- Het 2 luot x 6 lan: bo qua nhung van tinh vao 4/4.
                processedArtifacts[artifact] = true
                processedArtifacts[artifact.Name] = true
                completed += 1

                setFarmButtonVisual(btn, true, string.format(
                    "Farm Sedna: Bỏ qua Artifact sau 2 lượt x 6 lần | %d/4...",
                    completed
                ))
                task.wait(0.8)
            end

            -- Chỉ coi là có tiến triển sau khi Prompt Handler kết thúc slot.
            watchdogResetCount = 0
        end

        if watchdogRestartTrip then
            watchdogRestartTrip = false
            continue
        end

        if not _G.AutoFarmUmbriel then break end
        if completed < 4 then break end

        setFarmButtonVisual(btn, true, "Farm Sedna: Đủ 4 Artifact, đang lên Shuttle về Earth...")
        sednaHoldPosition = nil
        stopSednaSupportFollow()
        turnOffSupportPart()
        Api.setCharNoclip(false)

        local returnBoarded = false
        for attempt = 1, 3 do
            if not _G.AutoFarmUmbriel then break end
            if isValidRocketModel(rocket) and Api.boardRocketForReturn(rocket) then
                returnBoarded = true
                break
            end
            task.wait(1)
        end
        if not _G.AutoFarmUmbriel then break end
        if not returnBoarded then
            if sednaWatchdogReset("không lên được Shuttle về Earth sau 3 lần") then
                watchdogRestartTrip = false
                continue
            end
            break
        end

        local sednaModel = getSednaModel()
        local sednaPos = sednaModel and (
            sednaModel:IsA("Model") and sednaModel:GetPivot().Position
            or sednaModel:IsA("BasePart") and sednaModel.Position
        )
        Api.leavePlanetAway(rocket, sednaPos)

        if not _G.AutoFarmUmbriel then break end
        setFarmButtonVisual(btn, true, "Farm Sedna: Đang về shop Earth để bán...")
        forceGoToEarthShopAndSell(rocket)
        if not _G.AutoFarmUmbriel then break end

        if _G.PendingEarthRocket then
            local switchedRocket = switchToPendingEarthRocket(btn)
            rocket = switchedRocket or _G.BoundRocketModel or rocket
        else
            rocket = _G.BoundRocketModel or rocket
        end

        task.wait(0.5)
    end
end

local function stopFarm()
    _G.AutoFarmUmbriel = false
    _G.BoundRocketModel = nil
    turnOffSupportPart()
    if _G.UmbrielFarmTask then
        task.cancel(_G.UmbrielFarmTask)
        _G.UmbrielFarmTask = nil
    end
    Api.setCharNoclip(false)
    Api.unfreezeRocketClient()
    local offMessages = {
        Umbriel = "Trạng thái: Đang tắt\n• Farm 4 khoáng sản Umbriel\n• Tự lọc popup/bảng bán quặng & giữ nguyên tool",
        Sedna = "Trạng thái: Đang tắt\n• Trang bị Drill và tương tác 4 Artifact tại Sedna\n• Quay về Earth bán rồi lặp lại",
        Crate = "Trạng thái: Đang tắt\n• Chọn loại crate muốn farm\n• Mỗi chuyến lấy 1 crate rồi quay về bán"
    }
    setFarmButtonVisual(FarmToggleButton, false, offMessages[selectedFarmMode])
end

local function startFarm(btn)
    stopFarm()
    _G.AutoFarmUmbriel = true
local dialogGui = PlayerGui:FindFirstChild("DialogNPCGui")
if dialogGui then
    watchDialogGui(dialogGui)
    dialogGui.Enabled = false
end

    local runningMessages = {
        Umbriel = "Trạng thái: Đang chạy Farm Umbriel...",
        Sedna = "Trạng thái: Đang chạy Farm Sedna...",
        Crate = "Trạng thái: Đang chạy Crate Farm..."
    }
    setFarmButtonVisual(btn, true, runningMessages[selectedFarmMode])

        local rocket = nil

    _G.UmbrielFarmTask = task.spawn(function()
        while _G.AutoFarmUmbriel and not rocket do
            rocket = waitForFarmRocket(btn)
        end

        if not _G.AutoFarmUmbriel then
            return
        end

        Api.freezeRocketClient(rocket, true)
        Api.setCharNoclip(true)

        if selectedFarmMode == "Crate" then
            runCrateFarm(btn, rocket)
            if not _G.AutoFarmUmbriel then
                stopFarm()
            end
            return
        elseif selectedFarmMode == "Sedna" then
            runSednaFarm(btn, rocket)
            if not _G.AutoFarmUmbriel then
                stopFarm()
            end
            return
        end

                while _G.AutoFarmUmbriel do
            -- Luôn kiểm tra đúng con tàu đã khóa.
            if not _G.BoundRocketModel
                or not isValidRocketModel(_G.BoundRocketModel) then

                rocket = waitForFarmRocket(btn)

                if not rocket or not _G.AutoFarmUmbriel then
                    break
                end
            else
                rocket = _G.BoundRocketModel
            end

            Api.freezeRocketClient(rocket, true)

            if not _G.AutoFarmUmbriel then break end
            Api.setCharNoclip(true)
            setFarmButtonVisual(btn, true, "Trạng thái: Đang lên tàu & rời hành tinh...")

                        if not rocket or not isValidRocketModel(rocket) then
                rocket = waitForFarmRocket(btn)
                if not rocket or not _G.AutoFarmUmbriel then break end
            end

            local boarded = false

            for attempt = 1, 3 do
                if not _G.AutoFarmUmbriel then break end

                if not isValidRocketModel(rocket) then
                    break
                end

                if Api.boardRocketAndWait2s(rocket) then
                    boarded = true
                    break
                end

                task.wait(1)
            end

            if not _G.AutoFarmUmbriel then break end

            if not boarded then
                -- Không đổi sang tàu khác; chờ phục hồi.
                rocket = waitForFarmRocket(btn)
                if not rocket or not _G.AutoFarmUmbriel then break end
                continue
            end

            Api.leavePlanetAway(rocket, Api.getEarthPos())
            if not _G.AutoFarmUmbriel then break end

            if not isValidRocketModel(rocket) then
                break
            end

            setFarmButtonVisual(btn, true, "Trạng thái: Đang bay tới Umbriel...")
            local umbrielDest = Api.getUmbrielTargetPos()

            if not isValidRocketModel(rocket) then
                continue
            end
         
local tpSuccess = Api.tpRocketAndCharTo(rocket, umbrielDest)

if not _G.AutoFarmUmbriel then break end

if not tpSuccess then
    setFarmButtonVisual(btn, true,
        "Trạng thái: TP lỗi, đang khôi phục tàu...")

    task.wait(1)
    continue
end

local arrivalDeadline = os.clock() + 5
local arrived = false

while _G.AutoFarmUmbriel
    and os.clock() < arrivalDeadline do

    if not isValidRocketModel(rocket) then
        break
    end

    if Api.hasArrivedAtUmbriel(rocket, umbrielDest) then
        arrived = true
        break
    end

    task.wait(0.2)
end

if not _G.AutoFarmUmbriel then break end

if not arrived then
    setFarmButtonVisual(btn, true,
        "Trạng thái: Chưa đồng bộ, đang thử phục hồi...")

    task.wait(1)
    continue
end
task.wait(2)

if not _G.AutoFarmUmbriel then break end
if not Api.getOutOfRocket(rocket, umbrielDest) then
    setFarmButtonVisual(btn, true,
        "Trạng thái: Chưa rời tàu, đang thử lại...")

    task.wait(1)
    continue
end

            local count = 0
                        for idx = 1, 4 do
    if not _G.AutoFarmUmbriel then break end

    if not isValidRocketModel(rocket) then
        break
    end

                setFarmButtonVisual(btn, true, string.format("Trạng thái: Đang đào quặng (%d/4)...", idx))
                Api.keepOutOfRocketUntilReady(rocket, count)

                local targetName = Api.TARGET_MINERAL_NAMES[idx]
                local rockObj = findNearestTargetMineral(targetName)
                if not rockObj then
                    rockObj = findNearestTargetMineral(nil)
                end

                local standPos = getUnderMineralStandPos(rockObj)
                if standPos then
                    flyCharTo(standPos, false, rocket, count, true)
                end

                local wait5s = 0
                while _G.AutoFarmUmbriel and wait5s < 5 do
                    Api.keepOutOfRocketUntilReady(rocket, count)
                    local char = LocalPlayer.Character
                    local hrp = char and char:FindFirstChild("HumanoidRootPart")
                    if standPos and hrp then
                        hrp.AssemblyLinearVelocity = Vector3.zero
                        hrp.CFrame = CFrame.new(standPos)
                        updateSupportPart(standPos)
                    end
                    wait5s += 0.25
                    task.wait(0.25)
                end

                count += 1
            end

            if not _G.AutoFarmUmbriel then break end

            if not isValidRocketModel(rocket) then
                continue
            end

            if count >= 4 then
                turnOffSupportPart()
                Api.setCharNoclip(false)
                setFarmButtonVisual(btn, true, "Trạng thái: Đủ 4 cục, đang về Trái Đất bán...")
                                if not isValidRocketModel(rocket) then
                    rocket = waitForFarmRocket(btn)
                    if not rocket or not _G.AutoFarmUmbriel then break end
                    continue
                end

                local boarded = false

                for attempt = 1, 3 do
                    if not _G.AutoFarmUmbriel then break end
                    if not isValidRocketModel(rocket) then break end

                    if Api.boardRocketForReturn(rocket) then
                        boarded = true
                        break
                    end

                    task.wait(1)
                end

                if not _G.AutoFarmUmbriel then break end

if not boarded then
    if not isPlayerAtEarth() then
        resetCharacterAndWaitRespawn()
    end

    if not _G.AutoFarmUmbriel then break end
    continue
end

                local umbrielModel = Api.getUmbrielModel()
                local umbrielPos = umbrielModel
                    and (umbrielModel:IsA("Model")
                    and umbrielModel:GetPivot().Position
                    or umbrielModel.Position)

                Api.leavePlanetAway(rocket, umbrielPos)

                if not _G.AutoFarmUmbriel then break end

                if not isValidRocketModel(rocket) then
                    rocket = waitForFarmRocket(btn)
                    if not rocket or not _G.AutoFarmUmbriel then break end
                    continue
                end

                forceGoToEarthShopAndSell(rocket)
                if not _G.AutoFarmUmbriel then break end

if _G.PendingEarthRocket then
    local switchedRocket = switchToPendingEarthRocket(btn)

    if switchedRocket then
        rocket = switchedRocket
    else
        rocket = _G.BoundRocketModel or rocket
    end
else
    rocket = _G.BoundRocketModel or rocket
end

            end

            task.wait(0.5)
        end

        if not _G.AutoFarmUmbriel then
            stopFarm()
        end
    end)
end

FarmModeButton.MouseButton1Click:Connect(function()
    if _G.AutoFarmUmbriel then
        return
    end
    selectedFarmMode = getNextFarmMode(selectedFarmMode)
    refreshFarmModeUI()
    local modeDescriptions = {
        Umbriel = "Trạng thái: Đang tắt\n• Farm 4 khoáng sản Umbriel\n• Giữ nguyên tàu bind và cơ chế bán cũ",
        Sedna = "Trạng thái: Đang tắt\n• Trang bị Drill, tương tác 4 Artifact\n• Quay về Earth bán rồi lặp lại",
        Crate = "Trạng thái: Đang tắt\n• Chọn Rare / Epic / Legendary / Mythic\n• Mỗi chuyến lấy 1 crate rồi quay về bán"
    }
    FarmStatusLabel.Text = modeDescriptions[selectedFarmMode]
end)

for crateType, check in pairs(CrateChecks) do
    check.MouseButton1Click:Connect(function()
        if _G.AutoFarmUmbriel then return end
        _G.CrateFarmSelected[crateType] = not _G.CrateFarmSelected[crateType]
        refreshFarmModeUI()
    end)
end

refreshFarmModeUI()

FarmToggleButton.MouseButton1Click:Connect(function()
    if not _G.AutoFarmUmbriel then
        if selectedFarmMode == "Crate" and #getSelectedCrateNames() == 0 then
            FarmStatusLabel.Text = "Chưa chọn crate! Hãy tích ít nhất một loại trước khi farm."
            return
        end
        startFarm(FarmToggleButton)
    else
        stopFarm()
    end
end)

-- =====================================================================
-- TAB 1 LOGIC (SAVED POSITIONS, SPEED, GODMODE, VACUUM, BOMB, ESP)
-- =====================================================================
local RocketEvent = ReplicatedStorage:WaitForChild("Events"):WaitForChild("RocketEvent")
local RocketsFolder = Workspace:FindFirstChild("Rockets")
_G.RemoteDetonateRunning = true

local function refreshPosList()
    for _, child in pairs(PosScrollView:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end

    for index, data in ipairs(_G.SavedPositions) do
        local itemFrame = Instance.new("Frame")
        itemFrame.Size = UDim2.new(1, -6, 0, 32)
        itemFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
        itemFrame.ZIndex = 4
        itemFrame.LayoutOrder = index
        itemFrame.Parent = PosScrollView
        Instance.new("UICorner", itemFrame).CornerRadius = UDim.new(0, 4)

        local nameLabel = Instance.new("TextLabel")
        nameLabel.Size = UDim2.new(0, 100, 1, 0)
        nameLabel.Position = UDim2.new(0, 6, 0, 0)
        nameLabel.BackgroundTransparency = 1
        nameLabel.Text = data.Name
        nameLabel.TextColor3 = Color3.fromRGB(230, 230, 230)
        nameLabel.Font = Enum.Font.SourceSansBold
        nameLabel.TextSize = 12
        nameLabel.TextXAlignment = Enum.TextXAlignment.Left
        nameLabel.ZIndex = 5
        nameLabel.Parent = itemFrame

        local tpBtn = Instance.new("TextButton")
        tpBtn.Size = UDim2.new(0, 40, 0, 24)
        tpBtn.Position = UDim2.new(1, -90, 0.5, -12)
        tpBtn.BackgroundColor3 = Color3.fromRGB(40, 140, 80)
        tpBtn.Text = "TP"
        tpBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        tpBtn.Font = Enum.Font.SourceSansBold
        tpBtn.TextSize = 11
        tpBtn.ZIndex = 5
        tpBtn.Parent = itemFrame
        Instance.new("UICorner", tpBtn).CornerRadius = UDim.new(0, 4)

        tpBtn.MouseButton1Click:Connect(function()
            local char = LocalPlayer.Character
            local root = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("PrimaryPart"))
            if root then root.CFrame = data.CFrame end
        end)

        local delBtn = Instance.new("TextButton")
        delBtn.Size = UDim2.new(0, 40, 0, 24)
        delBtn.Position = UDim2.new(1, -45, 0.5, -12)
        delBtn.BackgroundColor3 = Color3.fromRGB(160, 40, 40)
        delBtn.Text = "Xóa"
        delBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        delBtn.Font = Enum.Font.SourceSansBold
        delBtn.TextSize = 11
        delBtn.ZIndex = 5
        delBtn.Parent = itemFrame
        Instance.new("UICorner", delBtn).CornerRadius = UDim.new(0, 4)

        delBtn.MouseButton1Click:Connect(function()
            table.remove(_G.SavedPositions, index)
            refreshPosList()
        end)
    end
    PosScrollView.CanvasSize = UDim2.new(0, 0, 0, UIListLayout.AbsoluteContentSize.Y + 10)
end

SavePosButton.MouseButton1Click:Connect(function()
    local char = LocalPlayer.Character
    local root = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("PrimaryPart"))
    if root then
        local text = PosNameInput.Text
        local finalName = (text ~= "") and text or ("Vị trí " .. tostring(math.random(100, 999)))
        table.insert(_G.SavedPositions, { Name = finalName, CFrame = root.CFrame })
        PosNameInput.Text = ""
        refreshPosList()
    end
end)

DeleteAllButton.MouseButton1Click:Connect(function()
    table.clear(_G.SavedPositions)
    refreshPosList()
end)

local function updateSpeedUI()
    if RocketConfig.Enabled then
        SpeedButton.Text = "Rocket Speed: ON"
        SpeedButton.BackgroundColor3 = Color3.fromRGB(50, 180, 100)
        QuickSpeedButton.Text = "SPEED\nON"
        QuickSpeedButton.BackgroundColor3 = Color3.fromRGB(50, 180, 100)
    else
        SpeedButton.Text = "Rocket Speed: OFF"
        SpeedButton.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
        QuickSpeedButton.Text = "SPEED\nOFF"
        QuickSpeedButton.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
    end
end

-- ================= ROCKET SPEED UI =================

-- Ẩn nút tròn khi khởi động
QuickSpeedButton.Visible = false

local function updateSpeedUI()
    -- Nút menu: hiển thị trạng thái hiện/ẩn
    if QuickSpeedButton.Visible then
        SpeedButton.Text = "Rocket Speed: ON"
        SpeedButton.BackgroundColor3 = Color3.fromRGB(50, 180, 100)
    else
        SpeedButton.Text = "Rocket Speed: OFF"
        SpeedButton.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
    end

    -- Nút tròn: hiển thị trạng thái tốc độ thật
    if RocketConfig.Enabled then
        QuickSpeedButton.Text = "SPEED\nON"
        QuickSpeedButton.BackgroundColor3 = Color3.fromRGB(50, 180, 100)
    else
        QuickSpeedButton.Text = "SPEED\nOFF"
        QuickSpeedButton.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
    end
end

-- Nút menu chỉ hiện/ẩn nút tròn
SpeedButton.MouseButton1Click:Connect(function()
    QuickSpeedButton.Visible = not QuickSpeedButton.Visible
    updateSpeedUI()
end)

-- Nút tròn mới bật/tắt Rocket Speed
QuickSpeedButton.MouseButton1Click:Connect(function()
    RocketConfig.Enabled = not RocketConfig.Enabled
    updateSpeedUI()
end)

updateSpeedUI()

SpeedInput.FocusLost:Connect(function()
    local numericValue = tonumber(SpeedInput.Text)
    if numericValue then RocketConfig.Speed = numericValue else SpeedInput.Text = tostring(RocketConfig.Speed) end
end)

RunService.Heartbeat:Connect(function()
    local character = LocalPlayer.Character
    if not character then return end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if RocketConfig.Enabled and humanoid and humanoid.SeatPart then
        local seat = humanoid.SeatPart
        seat.AssemblyLinearVelocity = seat.CFrame.LookVector * RocketConfig.Speed
    end
end)

GodButton.MouseButton1Click:Connect(function()
    RocketConfig.GodMode = not RocketConfig.GodMode
    GodButton.Text = RocketConfig.GodMode and "GodMode: ON" or "Anti-Crash (God): OFF"
    GodButton.BackgroundColor3 = RocketConfig.GodMode and Color3.fromRGB(50, 180, 100) or Color3.fromRGB(180, 50, 50)
end)

local oldNamecall
oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
    local method = getnamecallmethod()
    local args = {...}
    if RocketConfig.GodMode and (method == "FireServer" or method == "fireServer") then
        if self.Name == "RocketEvent" and args[1] == "crash" then
            return nil
        end
    end
    return oldNamecall(self, ...)
end)

local function getMineralsDistance(part)
    if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
        return (LocalPlayer.Character.HumanoidRootPart.Position - part.Position).Magnitude
    end
    return 99999
end

-- ================= GET A ROCKETS =================

local ShipTP_SearchCenter = Vector3.new(
    -3085.445,
    28.567,
    -1342.884
)

local ShipTP_SearchRadius = 50
local ShipTP_UsedRockets = {}
local ShipTP_Busy = false

ShipTPButton.MouseButton1Click:Connect(function()
    if ShipTP_Busy then return end
    ShipTP_Busy = true

    local character = LocalPlayer.Character
    local hrp = character and character:FindFirstChild("HumanoidRootPart")

    if not hrp then
        ShipTPButton.Text = "Character Not Found"
        ShipTP_Busy = false
        return
    end

    local rocketsFolder = Workspace:FindFirstChild("Rockets")

    if not rocketsFolder then
        ShipTPButton.Text = "Rockets Not Found"
        ShipTP_Busy = false
        return
    end

    local nearestRocket = nil
    local nearestDistance = ShipTP_SearchRadius

    for _, rocket in ipairs(rocketsFolder:GetChildren()) do
        if isValidRocketModel(rocket)
            and not ShipTP_UsedRockets[rocket] then

            local distance =
                (rocket:GetPivot().Position - ShipTP_SearchCenter).Magnitude

            if distance <= nearestDistance then
                nearestDistance = distance
                nearestRocket = rocket
            end
        end
    end

    if nearestRocket then
        local oldPivot = nearestRocket:GetPivot()
        local rotation = oldPivot - oldPivot.Position

        local destination =
            hrp.Position
    + hrp.CFrame.LookVector * 10
    + Vector3.new(0, 8, 0)

        nearestRocket:PivotTo(CFrame.new(destination) * rotation)

        ShipTP_UsedRockets[nearestRocket] = true

        ShipTPButton.Text = "Moved: " .. nearestRocket.Name
    else
        ShipTPButton.Text = "No New Rocket Found"
    end

    task.wait(0.8)
    ShipTPButton.Text = "Get a Rockets"
    ShipTP_Busy = false
end)

FlashButton.MouseButton1Click:Connect(function()
    RocketConfig.VacuumEnabled = not RocketConfig.VacuumEnabled
    FlashButton.Text = RocketConfig.VacuumEnabled and "Smart Vacuum: ON" or "Smart Vacuum: OFF"
    FlashButton.BackgroundColor3 = RocketConfig.VacuumEnabled and Color3.fromRGB(50, 180, 100) or Color3.fromRGB(180, 50, 50)

    if RocketConfig.VacuumEnabled then
        task.spawn(function()
            local CommonLocalEvent = ReplicatedStorage:WaitForChild("Events", 10):WaitForChild("CommonLocalEvent", 10)
            while RocketConfig.VacuumEnabled do
                if CommonLocalEvent then
                    local count = 0
                    for _, folder in ipairs(Workspace:GetDescendants()) do
                        if not RocketConfig.VacuumEnabled then break end
                        if count >= 3 then break end
                        if folder:IsA("Folder") and folder.Name == "Minerals" then
                            for _, rock in ipairs(folder:GetChildren()) do
                                if count >= 3 then break end
                                if rock:IsA("BasePart") or rock:IsA("Model") then
                                    local targetPart = rock:IsA("Model") and (rock.PrimaryPart or rock:FindFirstChildWhichIsA("BasePart")) or rock
                                    if targetPart and getMineralsDistance(targetPart) < 25 then
                                        CommonLocalEvent:FireServer("mineral", { part = rock })
                                        count = count + 1
                                        task.wait(0.08)
                                    end
                                end
                            end
                        end
                    end
                end
                task.wait(0.5)
            end
        end)
    end
end)

-- ================= ARTIFACT AUTO FARM =================

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArtifactEvent = ReplicatedStorage
    :WaitForChild("Events")
    :WaitForChild("ArtifactEvent")

RocketConfig.ArtifactFarmEnabled = false

local function updateArtifactUI()
    if RocketConfig.ArtifactFarmEnabled then
        ArtifactButton.Text = "Artifact: ON"
        ArtifactButton.BackgroundColor3 = Color3.fromRGB(50, 180, 100)
    else
        ArtifactButton.Text = "Artifact: OFF"
        ArtifactButton.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
    end
end

ArtifactButton.MouseButton1Click:Connect(function()
    RocketConfig.ArtifactFarmEnabled =
        not RocketConfig.ArtifactFarmEnabled

    updateArtifactUI()
end)

updateArtifactUI()

-- AUTO FARM LOOP
task.spawn(function()
    while task.wait(1) do
        if RocketConfig.ArtifactFarmEnabled then
            ArtifactEvent:FireServer(
                "endDrilling",
                {
                    status = true
                }
            )
        end
    end
end)

local function updateRemoteBombUI()
    if RocketConfig.RemoteBombActive then
        RemoteBombToggleBtn.Text = "Remote Bomb: ON"
        RemoteBombToggleBtn.BackgroundColor3 = Color3.fromRGB(50, 180, 100)
        RemoteDetonateBtn.Visible = true
    else
        RemoteBombToggleBtn.Text = "Remote Bomb: OFF"
        RemoteBombToggleBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
        RemoteDetonateBtn.Visible = false
    end
end

RemoteBombToggleBtn.MouseButton1Click:Connect(function()
    RocketConfig.RemoteBombActive = not RocketConfig.RemoteBombActive
    updateRemoteBombUI()
end)

task.spawn(function()
    while _G.RemoteDetonateRunning do
        if RocketConfig.RemoteBombActive then
            local char = LocalPlayer.Character
            local humanoid = char and char:FindFirstChildOfClass("Humanoid")

            if humanoid and humanoid.SeatPart and RocketsFolder then
                for _, shipModel in pairs(RocketsFolder:GetChildren()) do
                    if shipModel:IsA("Model") and humanoid.SeatPart:IsDescendantOf(shipModel) then
                        if not table.find(_G.MyVisitedShips, shipModel) then
                            table.insert(_G.MyVisitedShips, shipModel)
                            print("📌 Đã ghi nhớ mục tiêu rải bom:", shipModel.Name)
                        end
                    end
                end
            end
        end
        task.wait(1)
    end
end)

RemoteDetonateBtn.MouseButton1Click:Connect(function()
    if #_G.MyVisitedShips == 0 then return end
    for i = #_G.MyVisitedShips, 1, -1 do
        local shipModel = _G.MyVisitedShips[i]
        if shipModel and shipModel.Parent then
            pcall(function()
                RocketEvent:FireServer("crash", { touchSpeed = 1000 })
            end)
        end
        table.remove(_G.MyVisitedShips, i)
    end
end)

local function clearAllCrateESP()
    for obj, espItems in pairs(_G.ActiveESP) do
        for _, item in pairs(espItems) do if item then item:Destroy() end end
    end
    table.clear(_G.ActiveESP)
end

local function isInShopOrLobby(object)
    local current = object.Parent
    while current and current ~= Workspace do
        local name = string.lower(current.Name)
        if string.find(name, "shop") or string.find(name, "lobby") or string.find(name, "safezone") then return true end
        current = current.Parent
    end
    return false
end

local function createCrateESP(part)
    if not part:IsA("BasePart") or _G.ActiveESP[part] then return end
    local espItems = {}
    local highlight = Instance.new("Highlight")
    highlight.FillColor = Color3.fromRGB(255, 100, 0)
    highlight.FillTransparency = 0.4
    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    highlight.OutlineTransparency = 0.2
    highlight.Adornee = part
    highlight.Parent = ScreenGui
    table.insert(espItems, highlight)

    local billboard = Instance.new("BillboardGui")
    billboard.Size = UDim2.new(0, 120, 0, 40)
    billboard.AlwaysOnTop = true
    billboard.ExtentsOffset = Vector3.new(0, 3, 0)
    billboard.Adornee = part
    billboard.Parent = ScreenGui
    table.insert(espItems, billboard)

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.TextColor3 = Color3.fromRGB(255, 230, 0)
    label.Font = Enum.Font.SourceSansBold
    label.TextSize = 13
    label.Parent = billboard
    table.insert(espItems, label)
    _G.ActiveESP[part] = espItems

    task.spawn(function()
        while part and part.Parent and RocketConfig.ESPEnabled and _G.ActiveESP[part] do
            if part.Transparency >= 1 or part.CanCollide == false then break end
            if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
                local myPos = LocalPlayer.Character.HumanoidRootPart.Position
                local dist = math.floor((part.Position - myPos).Magnitude)
                label.Text = string.format("%s\n[%dm]", part.Name, dist)
            end
            task.wait(0.3)
        end
        if _G.ActiveESP[part] then
            for _, item in pairs(_G.ActiveESP[part]) do if item then item:Destroy() end end
            _G.ActiveESP[part] = nil
        end
    end)
end

ESPButton.MouseButton1Click:Connect(function()
    RocketConfig.ESPEnabled = not RocketConfig.ESPEnabled
    ESPButton.Text = RocketConfig.ESPEnabled and "Crate: ON" or "Crate ESP: OFF"
    ESPButton.BackgroundColor3 = RocketConfig.ESPEnabled and Color3.fromRGB(50, 180, 100) or Color3.fromRGB(180, 50, 50)
    if not RocketConfig.ESPEnabled then clearAllCrateESP() end
end)

task.spawn(function()
    while true do
        if RocketConfig.ESPEnabled then
            local character = LocalPlayer.Character
            for _, obj in pairs(Workspace:GetDescendants()) do
                if obj:IsA("BasePart") and (not character or not obj:IsDescendantOf(character)) then
                    if string.find(string.lower(obj.Name), "crate") then
                        if obj.Transparency < 1 and obj.CanCollide == true and not isInShopOrLobby(obj) then createCrateESP(obj) end
                    end
                end
            end
        end
        task.wait(1.0)
    end
end)

local function clearAllOrbESP()
    for obj, espItems in pairs(_G.OrbObjectsESP) do
        for _, item in pairs(espItems) do if item then item:Destroy() end end
    end
    table.clear(_G.OrbObjectsESP)
end

local function isValidOrb(object)
    local current = object
    while current and current ~= Workspace do
        local nameLower = string.lower(current.Name)
        if string.find(nameLower, "rocket") or string.find(nameLower, "spawn") or
           string.find(nameLower, "fake") or string.find(nameLower, "shop") or
           string.find(nameLower, "lobby") or string.find(nameLower, "hole") then
            return false
        end
        current = current.Parent
    end
    return true
end

local function createOrbESP(part)
    if not part or not part:IsA("BasePart") or _G.OrbObjectsESP[part] then return end
    local espItems = {}

    local highlight = Instance.new("Highlight")
    highlight.FillColor = Color3.fromRGB(0, 100, 255)
    highlight.FillTransparency = 0.4
    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    highlight.OutlineTransparency = 0.1
    highlight.Adornee = part
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.Parent = ScreenGui
    table.insert(espItems, highlight)

    local billboard = Instance.new("BillboardGui")
    billboard.Size = UDim2.new(0, 120, 0, 40)
    billboard.AlwaysOnTop = true
    billboard.MaxDistance = math.huge
    billboard.Adornee = part
    billboard.Parent = ScreenGui
    table.insert(espItems, billboard)

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.TextColor3 = Color3.fromRGB(100, 200, 255)
    label.Font = Enum.Font.SourceSansBold
    label.TextSize = 13
    label.Parent = billboard
    table.insert(espItems, label)

    _G.OrbObjectsESP[part] = espItems

    task.spawn(function()
        while part and part.Parent and RocketConfig.OrbESPActive and _G.OrbObjectsESP[part] do
            if part.Transparency >= 1 then break end
            if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
                local myPos = LocalPlayer.Character.HumanoidRootPart.Position
                local dist = math.floor((part.Position - myPos).Magnitude)
                label.Text = string.format("%s\n[%dm]", part.Name, dist)
            end
            task.wait(0.2)
        end
        if _G.OrbObjectsESP[part] then
            for _, item in pairs(_G.OrbObjectsESP[part]) do if item then item:Destroy() end end
            _G.OrbObjectsESP[part] = nil
        end
    end)
end

OrbESPButton.MouseButton1Click:Connect(function()
    RocketConfig.OrbESPActive = not RocketConfig.OrbESPActive
    OrbESPButton.Text = RocketConfig.OrbESPActive and "Orb: ON" or "Orb ESP: OFF"
    OrbESPButton.BackgroundColor3 = RocketConfig.OrbESPActive and Color3.fromRGB(50, 180, 100) or Color3.fromRGB(180, 50, 50)
    if not RocketConfig.OrbESPActive then clearAllOrbESP() end
end)

task.spawn(function()
    while true do
        if RocketConfig.OrbESPActive then
            pcall(function()
                for _, obj in pairs(Workspace:GetDescendants()) do
                    if string.find(string.lower(obj.Name), "orb") then
                        local targetPart = obj:IsA("Model") and (obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")) or obj
                        if targetPart and targetPart:IsA("BasePart") and isValidOrb(targetPart) then createOrbESP(targetPart) end
                    end
                end
            end)
        end
        task.wait(1.5)
    end
end)

ToggleButton.MouseButton1Click:Connect(function()
    MainMenu.Visible = not MainMenu.Visible
    ToggleButton.Text = MainMenu.Visible and "Đóng Menu" or "Mở Menu"
    ToggleButton.TextColor3 = MainMenu.Visible and Color3.fromRGB(255, 100, 100) or Color3.fromRGB(255, 255, 255)
end)

setActiveTab(1)
refreshPosList()
updateSpeedUI()
updateRemoteBombUI()
print("=== SPACE SAILOR UTILITIES FULL SCRIPT (TAB 1 + TAB 2) LOADED ===")
