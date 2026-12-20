-- SPACE SAILOR UTILITIES - FULL MERGED SCRIPT (TAB 1 + TAB 2 UMBRIEL / CRATE FARM)

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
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
    if frozenRocket then
    Api.unfreezeRocketClient()
end

if not isValidRocketModel(rocket) then return end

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

function Api.boardRocketAndWait2s(rocket)
    if not isValidRocketModel(rocket) then return false end

    local spawnPos = _G.BoundRocketSpawnPos
    if not spawnPos then
        warn("Missing bound rocket spawn position")
        return false
    end

    while _G.AutoFarmUmbriel and isValidRocketModel(rocket) do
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
    until not _G.AutoFarmUmbriel or not seatedModel

    if not _G.AutoFarmUmbriel then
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
ESPButton.Size = UDim2.new(0.48, 0, 0, 32)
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
OrbESPButton.Size = UDim2.new(0.48, 0, 0, 32)
OrbESPButton.Position = UDim2.new(0.52, 0, 0, 79)
OrbESPButton.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
OrbESPButton.Text = "Orb ESP: OFF"
OrbESPButton.TextColor3 = Color3.fromRGB(255, 255, 255)
OrbESPButton.Font = Enum.Font.SourceSansBold
OrbESPButton.TextSize = 12
OrbESPButton.ZIndex = 4
OrbESPButton.Parent = LeftFrame
Instance.new("UICorner", OrbESPButton).CornerRadius = UDim.new(0, 6)

local FlashButton = Instance.new("TextButton")
FlashButton.Size = UDim2.new(1, 0, 0, 32)
FlashButton.Position = UDim2.new(0, 0, 0, 116)
FlashButton.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
FlashButton.Text = "Smart Vacuum (Dig): OFF"
FlashButton.TextColor3 = Color3.fromRGB(255, 255, 255)
FlashButton.Font = Enum.Font.SourceSansBold
FlashButton.TextSize = 13
FlashButton.ZIndex = 4
FlashButton.Parent = LeftFrame
Instance.new("UICorner", FlashButton).CornerRadius = UDim.new(0, 6)

local RemoteBombToggleBtn = Instance.new("TextButton")
RemoteBombToggleBtn.Size = UDim2.new(1, 0, 0, 32)
RemoteBombToggleBtn.Position = UDim2.new(0, 0, 0, 153)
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
LeftInputLabel.Position = UDim2.new(0, 0, 0, 195)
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
SpeedInput.Position = UDim2.new(0, 0, 0, 220)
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

local TPModeToggle = Instance.new("TextButton")
TPModeToggle.Name = "TPModeToggle"
TPModeToggle.Size = UDim2.new(1, 0, 0, 28)
TPModeToggle.Position = UDim2.new(0, 0, 0, 2)
TPModeToggle.BackgroundColor3 = Color3.fromRGB(55, 85, 125)
TPModeToggle.Text = "Chuyển sang: TP Planets  ⇄"
TPModeToggle.TextColor3 = Color3.fromRGB(255, 255, 255)
TPModeToggle.Font = Enum.Font.SourceSansBold
TPModeToggle.TextSize = 12
TPModeToggle.ZIndex = 5
TPModeToggle.Parent = RightFrame
Instance.new("UICorner", TPModeToggle).CornerRadius = UDim.new(0, 6)

local PosNameInput = Instance.new("TextBox")
PosNameInput.Size = UDim2.new(0, 90, 0, 35)
PosNameInput.Position = UDim2.new(0, 0, 0, 38)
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
SavePosButton.Position = UDim2.new(0, 95, 0, 38)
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
DeleteAllButton.Position = UDim2.new(0, 155, 0, 38)
DeleteAllButton.BackgroundColor3 = Color3.fromRGB(130, 30, 30)
DeleteAllButton.Text = "Xóa Hết"
DeleteAllButton.TextColor3 = Color3.fromRGB(255, 200, 200)
DeleteAllButton.Font = Enum.Font.SourceSansBold
DeleteAllButton.TextSize = 11
DeleteAllButton.ZIndex = 4
DeleteAllButton.Parent = RightFrame
Instance.new("UICorner", DeleteAllButton).CornerRadius = UDim.new(0, 6)

local PosScrollView = Instance.new("ScrollingFrame")
PosScrollView.Size = UDim2.new(1, 0, 0, 180)
PosScrollView.Position = UDim2.new(0, 0, 0, 80)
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

-- Planet TP panel (shares the right side with Saved Positions; switched by one toggle button).
local PlanetTPPanel = Instance.new("Frame")
PlanetTPPanel.Name = "PlanetTPPanel"
PlanetTPPanel.Size = UDim2.new(1, 0, 1, -34)
PlanetTPPanel.Position = UDim2.new(0, 0, 0, 34)
PlanetTPPanel.BackgroundTransparency = 1
PlanetTPPanel.Visible = false
PlanetTPPanel.ZIndex = 4
PlanetTPPanel.Parent = RightFrame

local PlanetDropdownButton = Instance.new("TextButton")
PlanetDropdownButton.Name = "PlanetDropdownButton"
PlanetDropdownButton.Size = UDim2.new(1, 0, 0, 34)
PlanetDropdownButton.Position = UDim2.new(0, 0, 0, 4)
PlanetDropdownButton.BackgroundColor3 = Color3.fromRGB(35, 35, 48)
PlanetDropdownButton.Text = "Chọn Planet  ▼"
PlanetDropdownButton.TextColor3 = Color3.fromRGB(240, 240, 240)
PlanetDropdownButton.Font = Enum.Font.SourceSansBold
PlanetDropdownButton.TextSize = 13
PlanetDropdownButton.ZIndex = 6
PlanetDropdownButton.Parent = PlanetTPPanel
Instance.new("UICorner", PlanetDropdownButton).CornerRadius = UDim.new(0, 6)

local PlanetDropdownList = Instance.new("ScrollingFrame")
PlanetDropdownList.Name = "PlanetDropdownList"
PlanetDropdownList.Size = UDim2.new(1, 0, 0, 145)
PlanetDropdownList.Position = UDim2.new(0, 0, 0, 42)
PlanetDropdownList.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
PlanetDropdownList.BorderSizePixel = 0
PlanetDropdownList.ScrollBarThickness = 4
PlanetDropdownList.CanvasSize = UDim2.new(0, 0, 0, 0)
PlanetDropdownList.Visible = false
PlanetDropdownList.ZIndex = 7
PlanetDropdownList.Parent = PlanetTPPanel
Instance.new("UICorner", PlanetDropdownList).CornerRadius = UDim.new(0, 6)

local PlanetDropdownLayout = Instance.new("UIListLayout")
PlanetDropdownLayout.SortOrder = Enum.SortOrder.LayoutOrder
PlanetDropdownLayout.Padding = UDim.new(0, 2)
PlanetDropdownLayout.Parent = PlanetDropdownList

local PlanetTPButton = Instance.new("TextButton")
PlanetTPButton.Name = "PlanetTPButton"
PlanetTPButton.Size = UDim2.new(1, 0, 0, 34)
PlanetTPButton.Position = UDim2.new(0, 0, 0, 194)
PlanetTPButton.BackgroundColor3 = Color3.fromRGB(35, 125, 75)
PlanetTPButton.Text = "TP"
PlanetTPButton.TextColor3 = Color3.fromRGB(255, 255, 255)
PlanetTPButton.Font = Enum.Font.SourceSansBold
PlanetTPButton.TextSize = 14
PlanetTPButton.ZIndex = 6
PlanetTPButton.Parent = PlanetTPPanel
Instance.new("UICorner", PlanetTPButton).CornerRadius = UDim.new(0, 6)

local PlanetTPStatus = Instance.new("TextLabel")
PlanetTPStatus.Name = "PlanetTPStatus"
PlanetTPStatus.Size = UDim2.new(1, 0, 0, 42)
PlanetTPStatus.Position = UDim2.new(0, 0, 0, 234)
PlanetTPStatus.BackgroundTransparency = 1
PlanetTPStatus.Text = "Chọn hành tinh rồi nhấn TP."
PlanetTPStatus.TextColor3 = Color3.fromRGB(190, 190, 200)
PlanetTPStatus.Font = Enum.Font.SourceSans
PlanetTPStatus.TextSize = 11
PlanetTPStatus.TextWrapped = true
PlanetTPStatus.TextYAlignment = Enum.TextYAlignment.Top
PlanetTPStatus.ZIndex = 6
PlanetTPStatus.Parent = PlanetTPPanel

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
        Tab2Container.Visible = true
        TabSwitchBtn.Text = "Tab 1: Chức Năng"
        TabSwitchBtn.BackgroundColor3 = Color3.fromRGB(45, 95, 70)
        TabSwitchBtn.TextColor3 = Color3.fromRGB(160, 255, 195)
        TitleLabel.Text = "SPACE SAILOR - TAB 2: FARM"
    else
        Tab1Container.Visible = true
        Tab2Container.Visible = false
        TabSwitchBtn.Text = "Tab 2: Farm"
        TabSwitchBtn.BackgroundColor3 = Color3.fromRGB(55, 55, 75)
        TabSwitchBtn.TextColor3 = Color3.fromRGB(255, 230, 120)
        TitleLabel.Text = "SPACE SAILOR UTILITIES"
    end
end

TabSwitchBtn.MouseButton1Click:Connect(function()
    setActiveTab(activeTabIndex == 1 and 2 or 1)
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
    DeleteAllButton = DeleteAllButton, PosScrollView = PosScrollView, UIListLayout = UIListLayout,
    TPModeToggle = TPModeToggle, PlanetTPPanel = PlanetTPPanel,
    PlanetDropdownButton = PlanetDropdownButton, PlanetTPButton = PlanetTPButton,
    PlanetTPStatus = PlanetTPStatus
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
local function turnOffSupportPart()
    if supportPart then
        supportPart.CanCollide = false
        supportPart.Anchored = true
        if supportPart.Parent then
            supportPart:Destroy()
        end
        supportPart = nil
    end
end

local function updateSupportPart(hrpPos)
    if not hrpPos then return end
    if not supportPart or not supportPart.Parent then
        supportPart = Instance.new("Part")
        supportPart.Name = "UmbrielUndergroundSupportPart"
        supportPart.Size = Vector3.new(7, 0.5, 7)
        supportPart.Anchored = true
        supportPart.CanCollide = true
        supportPart.Transparency = 1
        supportPart.Parent = Workspace
    end
    supportPart.CanCollide = true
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

local function refreshFarmModeUI()
    FarmModeButton.Text = selectedFarmMode == "Umbriel"
        and "Chế độ: Umbriel  ⇄  Crate"
        or "Chế độ: Crate  ⇄  Umbriel"
    FarmToggleButton.Text = selectedFarmMode == "Umbriel"
        and "Farm Umbriel: OFF"
        or "Farm Crate: OFF"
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
            btn.Text = selectedFarmMode == "Umbriel"
                and "Farm Umbriel: ON 🪐"
                or "Farm Crate: ON 📦"
            btn.BackgroundColor3 = Color3.fromRGB(160, 70, 220)
        else
            btn.Text = selectedFarmMode == "Umbriel"
                and "Farm Umbriel: OFF"
                or "Farm Crate: OFF"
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

local function waitForFarmRocket(btn)
    while _G.AutoFarmUmbriel do

        -- Chỉ tìm tàu mới khi người chơi đang ở Trái Đất.
        if isPlayerAtEarth() then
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
    setFarmButtonVisual(FarmToggleButton, false, selectedFarmMode == "Umbriel"
        and "Trạng thái: Đang tắt\n• Farm 4 khoáng sản Umbriel\n• Tự lọc popup/bảng bán quặng & giữ nguyên tool"
        or "Trạng thái: Đang tắt\n• Chọn loại crate muốn farm\n• Mỗi chuyến lấy 1 crate rồi quay về bán")
end

local function startFarm(btn)
    stopFarm()
    _G.AutoFarmUmbriel = true
local dialogGui = PlayerGui:FindFirstChild("DialogNPCGui")
if dialogGui then
    watchDialogGui(dialogGui)
    dialogGui.Enabled = false
end

    setFarmButtonVisual(btn, true, selectedFarmMode == "Umbriel"
        and "Trạng thái: Đang chạy Farm Umbriel..."
        or "Trạng thái: Đang chạy Crate Farm...")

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
    selectedFarmMode = selectedFarmMode == "Umbriel" and "Crate" or "Umbriel"
    refreshFarmModeUI()
    FarmStatusLabel.Text = selectedFarmMode == "Umbriel"
        and "Trạng thái: Đang tắt\n• Farm 4 khoáng sản Umbriel\n• Giữ nguyên tàu bind và cơ chế bán cũ"
        or "Trạng thái: Đang tắt\n• Chọn Rare / Epic / Legendary / Mythic\n• Mỗi chuyến lấy 1 crate rồi quay về bán"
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

local planetTPMode = false
TPModeToggle.MouseButton1Click:Connect(function()
    planetTPMode = not planetTPMode
    PosNameInput.Visible = not planetTPMode
    SavePosButton.Visible = not planetTPMode
    DeleteAllButton.Visible = not planetTPMode
    PosScrollView.Visible = not planetTPMode
    PlanetTPPanel.Visible = planetTPMode
    TPModeToggle.Text = planetTPMode and "Chuyển sang: Saved Positions  ⇄" or "Chuyển sang: TP Planets  ⇄"
    TPModeToggle.BackgroundColor3 = planetTPMode and Color3.fromRGB(75, 105, 65) or Color3.fromRGB(55, 85, 125)
end)

-- =====================================================================
-- PLANET TP (dynamic Model Path + PrimaryPart; no hard-coded planet positions)
-- =====================================================================
local CelestialBodies = {
    { Name = "Sun", Path = "Workspace.Planets.Sun", PrimaryPart = "Core" },
    { Name = "Moon", Path = "Workspace.Planets.Moon", PrimaryPart = "Center" },
    { Name = "Earth", Path = "Workspace.Planets.Earth", PrimaryPart = "Center" },
    { Name = "Jupiter", Path = "Workspace.Planets.Jupiter", PrimaryPart = "Core" },
    { Name = "Venus", Path = "Workspace.Planets.Venus", PrimaryPart = "Center" },
    { Name = "Mercury", Path = "Workspace.Planets.Mercury", PrimaryPart = "Center" },
    { Name = "Uranus", Path = "Workspace.Planets.Uranus", PrimaryPart = "Core" },
    { Name = "Neptune", Path = "Workspace.Planets.Neptune", PrimaryPart = "Core" },
    { Name = "Saturn", Path = "Workspace.Planets.Saturn", PrimaryPart = "Core" },
    { Name = "Gonggong", Path = "Workspace.Planets.Gonggong", PrimaryPart = "Center" },
    { Name = "Miranda", Path = "Workspace.Planets.Miranda", PrimaryPart = "Center" },
    { Name = "Triton", Path = "Workspace.Planets.Triton", PrimaryPart = "Center" },
    { Name = "Mars", Path = "Workspace.Planets.Mars", PrimaryPart = "Center" },
    { Name = "Ganymede", Path = "Workspace.Planets.Ganymede", PrimaryPart = "Center" },
    { Name = "Europa", Path = "Workspace.Planets.Europa", PrimaryPart = "Center" },
    { Name = "Pluto", Path = "Workspace.Planets.Pluto", PrimaryPart = "Center" },
    { Name = "Charon", Path = "Workspace.Planets.Charon", PrimaryPart = "Center" },
    { Name = "Titan", Path = "Workspace.Planets.Titan", PrimaryPart = "Center" },
    { Name = "Enceladus", Path = "Workspace.Planets.Enceladus", PrimaryPart = "Center" },
    { Name = "Callisto", Path = "Workspace.Planets.Callisto", PrimaryPart = "Center" },
    { Name = "Io", Path = "Workspace.Planets.Io", PrimaryPart = "Center" },
    { Name = "Haumea", Path = "Workspace.Planets.Haumea", PrimaryPart = "Center" },
    { Name = "Makemake", Path = "Workspace.Planets.Makemake", PrimaryPart = "Center" },
    { Name = "Eris", Path = "Workspace.Planets.Eris", PrimaryPart = "Center" },
    { Name = "Sedna", Path = "Workspace.Planets.Sedna", PrimaryPart = "Center" },
    { Name = "Mimas", Path = "Workspace.Planets.Mimas", PrimaryPart = "Center" },
    { Name = "Planet X", Path = "Workspace.Planets.Planet X", PrimaryPart = "Core" },
    { Name = "Umbriel", Path = "Workspace.Planets.Umbriel", PrimaryPart = "Center" },
    { Name = "Ceres", Path = "Workspace.Planets.Ceres", PrimaryPart = "Center" },
}

local selectedPlanet = nil
local planetTPBusy = false
local planetRows = {}

local function resolvePlanetModel(planetData, timeout)
    local planetsFolder = Workspace:FindFirstChild("Planets")
    if not planetsFolder then
        planetsFolder = Workspace:WaitForChild("Planets", timeout or 10)
    end
    if not planetsFolder then return nil end

    -- Resolve only the configured direct path under Workspace.Planets.
    local model = planetsFolder:FindFirstChild(planetData.Name)
    local deadline = os.clock() + (timeout or 10)
    while (not model or model:GetFullName() ~= planetData.Path) and os.clock() < deadline do
        task.wait(0.15)
        model = planetsFolder:FindFirstChild(planetData.Name)
    end
    if not model or model:GetFullName() ~= planetData.Path then return nil end

    local primary = model:FindFirstChild(planetData.PrimaryPart, true)
    if not primary or not primary:IsA("BasePart") then return nil end
    return model, primary
end

-- Tự đưa nhân vật bay lên chạm đúng Shuttle; game tự xử lý cơ chế ngồi.
local function autoBoardPlanetTPShuttle(rocket, timeout)
    if not isValidRocketModel(rocket) then return false end

    local character = LocalPlayer.Character
    local humanoid = character and character:FindFirstChildWhichIsA("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not humanoid or not root then return false end

    -- Chọn Seat/VehicleSeat nằm bên trong đúng Model Shuttle, không dựa vào tên ghế.
    local seat = nil
    for _, obj in ipairs(rocket:GetDescendants()) do
        if obj:IsA("VehicleSeat") then
            seat = obj
            break
        elseif obj:IsA("Seat") and not seat then
            seat = obj
        end
    end
    if not seat then
        warn("Planet TP: Không tìm thấy Seat/VehicleSeat trong Shuttle.")
        return false
    end

    -- Đưa phần chân nhân vật chạm nhẹ mặt ghế để kích hoạt cơ chế tự ngồi của game.
    -- Không gọi Seat:Sit; game tự xử lý khi nhân vật tiếp xúc với Shuttle.
    local rootHalfHeight = root.Size.Y * 0.5
    local seatHalfHeight = seat.Size.Y * 0.5
    local approachPosition = seat.Position + Vector3.new(
        0,
        seatHalfHeight + rootHalfHeight - 0.12,
        0
    )
    local startCFrame = root.CFrame
    local targetCFrame = CFrame.new(approachPosition, approachPosition + startCFrame.LookVector)
    local distance = (approachPosition - root.Position).Magnitude
    local duration = math.clamp(distance / 55, 0.45, 3.5)
    local started = os.clock()

    -- Di chuyển mượt theo từng frame; dừng nếu nhân vật/ tàu thay đổi hoặc timeout.
    while os.clock() - started < duration do
        if not isValidRocketModel(rocket)
            or LocalPlayer.Character ~= character
            or not root.Parent
            or not seat.Parent then
            return false
        end

        local alpha = math.clamp((os.clock() - started) / duration, 0, 1)
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        root.CFrame = startCFrame:Lerp(targetCFrame, alpha)
        RunService.Heartbeat:Wait()
    end

    root.CFrame = targetCFrame
    task.wait(0.15)

    -- Chờ game tự kích hoạt cơ chế ngồi khi nhân vật chạm Shuttle.
    local deadline = os.clock() + (timeout or 5)
    repeat
        if Api.isSeatedInRocket(rocket) then
            local hum = character:FindFirstChildWhichIsA("Humanoid")
            return hum ~= nil and hum.SeatPart ~= nil and hum.SeatPart:IsDescendantOf(rocket)
        end
        task.wait(0.1)
    until os.clock() >= deadline

    return false
end

-- Tính điểm đến theo hình học hiện tại của Planet, không dùng tọa độ cố định.
-- 6 thiên thể đặc biệt: đặt tàu hoàn toàn bên ngoài bounding volume, không Raycast.
local PlanetTPOuterBodies = {
    ["Sun"] = true,
    ["Jupiter"] = true,
    ["Saturn"] = true,
    ["Uranus"] = true,
    ["Neptune"] = true,
    ["Planet X"] = true,
}

local function getPlanetTPDestination(model, primary, rocket)
    if not model or not primary or not rocket then return nil end

    -- Dùng bounding box thực tế của cả hai Model, nhưng chỉ lấy bán kính
    -- chiếu theo hướng đặt tàu thay vì lấy cạnh lớn nhất gây khoảng cách quá xa.
    local planetBoxCF, planetSize = model:GetBoundingBox()
    local rocketBoxCF, rocketSize = rocket:GetBoundingBox()
    local rocketPivot = rocket:GetPivot()

    local function projectedHalfExtent(boxCF, boxSize, direction)
        local half = boxSize * 0.5
        return math.abs(direction:Dot(boxCF.RightVector)) * half.X
            + math.abs(direction:Dot(boxCF.UpVector)) * half.Y
            + math.abs(direction:Dot(boxCF.LookVector)) * half.Z
    end

    local function makePivotForBoundingBoxCenter(targetCenter)
        -- Giữ nguyên độ lệch giữa Model pivot và tâm bounding box.
        local boxToPivot = rocketBoxCF:ToObjectSpace(rocketPivot)
        local targetBoxCF = CFrame.new(targetCenter) * rocketPivot.Rotation
        return targetBoxCF * boxToPivot
    end

    local planetCenter = planetBoxCF.Position
    local margin = 8

    if PlanetTPOuterBodies[model.Name] then
        -- Các thiên thể đặc biệt: luôn chọn phía trên (+Y), không phụ thuộc
        -- vị trí Shuttle cũ nên không thể đổi hướng ngẫu nhiên giữa các lần TP.
        local outward = Vector3.new(0, 1, 0)
        local planetExtent = projectedHalfExtent(planetBoxCF, planetSize, outward)
        local rocketExtent = projectedHalfExtent(rocketBoxCF, rocketSize, outward)
        local destination = planetCenter + outward * (planetExtent + rocketExtent + margin)
        return makePivotForBoundingBoxCenter(destination)
    end

    -- Các hành tinh còn lại: raycast từ phía trên tâm bounding box xuống bề mặt.
    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Include
    rayParams.FilterDescendantsInstances = { model }
    rayParams.IgnoreWater = true

    local rayOrigin = planetCenter + Vector3.new(0, planetSize.Y * 0.5 + 250, 0)
    local rayDirection = Vector3.new(0, -(planetSize.Y + 500), 0)
    local hit = Workspace:Raycast(rayOrigin, rayDirection, rayParams)

    if not hit or not hit.Instance or not hit.Instance:IsDescendantOf(model) then
        return nil
    end

    -- Chỉ chừa khoảng hở theo pháp tuyến của mặt đất; không dùng nửa cạnh
    -- lớn nhất của Shuttle nên tàu không bị đẩy lên trời quá cao.
    local normal = hit.Normal
    local rocketExtent = projectedHalfExtent(rocketBoxCF, rocketSize, normal)
    local safeCenter = hit.Position + normal * (rocketExtent + margin)

    return makePivotForBoundingBoxCenter(safeCenter)
end

for index, planetData in ipairs(CelestialBodies) do
    local option = Instance.new("TextButton")
    option.Name = "PlanetOption_" .. tostring(index)
    option.Size = UDim2.new(1, -6, 0, 25)
    option.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
    option.Text = planetData.Name
    option.TextColor3 = Color3.fromRGB(235, 235, 240)
    option.Font = Enum.Font.SourceSans
    option.TextSize = 12
    option.TextXAlignment = Enum.TextXAlignment.Left
    option.LayoutOrder = index
    option.ZIndex = 8
    option.Parent = PlanetDropdownList
    Instance.new("UICorner", option).CornerRadius = UDim.new(0, 4)
    option.MouseButton1Click:Connect(function()
        selectedPlanet = planetData
        PlanetDropdownButton.Text = planetData.Name .. "  ▼"
        PlanetDropdownList.Visible = false
    end)
    table.insert(planetRows, option)
end

PlanetDropdownLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    PlanetDropdownList.CanvasSize = UDim2.new(0, 0, 0, PlanetDropdownLayout.AbsoluteContentSize.Y + 6)
end)
PlanetDropdownButton.MouseButton1Click:Connect(function()
    PlanetDropdownList.Visible = not PlanetDropdownList.Visible
end)

local function getNearestShuttleForPlanetTP()
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil end

    local rocketsFolder = Workspace:FindFirstChild("Rockets")
    if not rocketsFolder then return nil end

    -- Only accept a Shuttle Model that is a direct child of Workspace.Rockets.
    -- This avoids matching nested Models that happen to share a Shuttle-like name.
    local nearest, nearestDistance = nil, math.huge
    for _, candidate in ipairs(rocketsFolder:GetChildren()) do
        if candidate:IsA("Model")
            and candidate.Parent == rocketsFolder
            and candidate.Name:match("^Shuttle%d*$")
            and isValidRocketModel(candidate) then
            local distance = (candidate:GetPivot().Position - hrp.Position).Magnitude
            if distance < nearestDistance then
                nearest = candidate
                nearestDistance = distance
            end
        end
    end
    return nearest
end

local function planetTPPivotTo(rocket, targetPivot)
    if not isValidRocketModel(rocket) then return false end
    if typeof(targetPivot) == "Vector3" then
        targetPivot = CFrame.new(targetPivot) * rocket:GetPivot().Rotation
    end
    if typeof(targetPivot) ~= "CFrame" then return false end

    for _ = 1, 5 do
        if not isValidRocketModel(rocket) then return false end
        rocket:PivotTo(targetPivot)
        RunService.Heartbeat:Wait()
    end
    task.wait(0.35)
    return isValidRocketModel(rocket)
        and (rocket:GetPivot().Position - targetPivot.Position).Magnitude <= 25
end

-- Chỉ xác nhận GetOut khi Humanoid hiện tại còn tồn tại và SeatPart thực sự nil.
-- Không phụ thuộc tên ghế (Seat4, Seat1, ...) hay số thứ tự ghế.
local function isPlayerOutOfSeatForPlanetTP()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildWhichIsA("Humanoid")
    if not hum then return false end
    return hum.SeatPart == nil
end

local function findNearestCurrentPlanet(position)
    local folder = Workspace:FindFirstChild("Planets")
    if not folder then return nil, nil end
    local nearestModel, nearestPart, nearestDistance
    for _, data in ipairs(CelestialBodies) do
        local model = folder:FindFirstChild(data.Name)
        if model and model:GetFullName() == data.Path then
            local part = model:FindFirstChild(data.PrimaryPart, true)
            if part and part:IsA("BasePart") then
                local distance = (part.Position - position).Magnitude
                if not nearestDistance or distance < nearestDistance then
                    nearestModel, nearestPart, nearestDistance = model, part, distance
                end
            end
        end
    end
    return nearestModel, nearestPart
end

local function planetTPLeaveCurrentPlanet(rocket)
    if not isValidRocketModel(rocket) or not Api.isSeatedInRocket(rocket) then
        return false
    end

    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local basePos = (hrp and hrp.Position) or rocket:GetPivot().Position
    local _, currentPlanetPart = findNearestCurrentPlanet(basePos)
    local awayDir = Vector3.new(0, 1, 0)
    if currentPlanetPart then
        local delta = basePos - currentPlanetPart.Position
        if delta.Magnitude > 1 then awayDir = delta.Unit end
    end

    -- Keep the same escape displacement used by the existing farm routine.
    local escapePos = basePos + (awayDir * 700) + Vector3.new(0, 250, 0)
    local escapePivot = CFrame.new(escapePos) * rocket:GetPivot().Rotation
    return planetTPPivotTo(rocket, escapePivot)
end

local function runPlanetTP()
    if planetTPBusy then return end
    if _G.AutoFarmUmbriel then
        PlanetTPStatus.Text = "Hãy tắt Farm trước khi dùng Planet TP."
        return
    end
    local targetPlanet = selectedPlanet
    if not targetPlanet then
        PlanetTPStatus.Text = "Chưa chọn Planet."
        return
    end

    local rocket = getNearestShuttleForPlanetTP()
    if not rocket then
        PlanetTPStatus.Text = "Không tìm thấy Shuttle trong Workspace.Rockets."
        return
    end

    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildWhichIsA("Humanoid")
    if not hrp or not hum then
        PlanetTPStatus.Text = "Không tìm thấy nhân vật."
        return
    end

    planetTPBusy = true
    PlanetTPButton.Active = false
    PlanetTPButton.AutoButtonColor = false
    PlanetTPStatus.Text = "Đang kéo Shuttle đến trước mặt..."

    task.spawn(function()
        local keepPlanetTPShuttleFrozen = false
        local ok, err = pcall(function()
            -- 1) Freeze the selected Shuttle before moving it.
            Api.freezeRocketClient(rocket, true)
            if not isValidRocketModel(rocket) then error("Shuttle không còn tồn tại.") end

            -- 2) Đưa Shuttle đến trước mặt 15 studs và cao hơn nhân vật 7.5 studs.
            local currentChar = LocalPlayer.Character
            local currentRoot = currentChar and currentChar:FindFirstChild("HumanoidRootPart")
            if not currentRoot then error("Không tìm thấy vị trí nhân vật.") end
            local frontCFrame = currentRoot.CFrame * CFrame.new(0, 7.5, -15)
            local shipPivot = CFrame.new(frontCFrame.Position) * rocket:GetPivot().Rotation
            if not planetTPPivotTo(rocket, shipPivot) then
                error("Không thể đưa Shuttle đến trước mặt nhân vật.")
            end

            -- 3) Tự bay nhân vật lên Shuttle rồi xác minh đã ngồi đúng ghế.
            PlanetTPStatus.Text = "Đang đưa nhân vật bay lên Shuttle..."
            local seatedModel = Api.getSeatedModel()
            if seatedModel and seatedModel ~= rocket and not seatedModel:IsDescendantOf(rocket) then
                Api.invokeGetOut()
                local exitDeadline = os.clock() + 5
                repeat
                    task.wait(0.1)
                    seatedModel = Api.getSeatedModel()
                until not seatedModel or os.clock() >= exitDeadline
            end

            if not Api.isSeatedInRocket(rocket) then
                local boarded = autoBoardPlanetTPShuttle(rocket, 6)
                if not boarded or not Api.isSeatedInRocket(rocket) then
                    error("Không thể tự đưa nhân vật lên đúng Shuttle hoặc xác minh ghế thất bại.")
                end
            end
            task.wait(0.35)

            -- 4) Leave the current planet first so the destination can stream to the client.
            PlanetTPStatus.Text = "Đang rời Planet hiện tại..."
            if not planetTPLeaveCurrentPlanet(rocket) then
                error("Không thể đưa Shuttle rời Planet hiện tại.")
            end
            task.wait(0.8)

            -- 5) Resolve đúng Model đích và tính vị trí an toàn từ kích thước/geometry hiện tại.
            PlanetTPStatus.Text = "Đang chờ tải " .. targetPlanet.Name .. "..."
            local targetModel, targetPrimary = resolvePlanetModel(targetPlanet, 20)
            if not targetModel or not targetPrimary then
                error("Client chưa tải được Model/PrimaryPart của " .. targetPlanet.Name .. ".")
            end
            if targetModel:GetFullName() ~= targetPlanet.Path then
                error("Đường dẫn Planet không khớp: " .. targetPlanet.Path)
            end

            local targetPivot = getPlanetTPDestination(targetModel, targetPrimary, rocket)
            if not targetPivot then
                error("Không tìm được bề mặt/điểm ngoài an toàn của " .. targetPlanet.Name .. "; đã hủy TP.")
            end

            if not Api.isSeatedInRocket(rocket) then
                error("Nhân vật không còn ngồi trên Shuttle.")
            end
            PlanetTPStatus.Text = "Đang TP đến vùng an toàn của " .. targetPlanet.Name .. "..."
            if not planetTPPivotTo(rocket, targetPivot) then
                error("TP đến vùng an toàn của Planet thất bại.")
            end
            if not Api.isSeatedInRocket(rocket) then
                error("Nhân vật đã rời ghế trước khi đến Planet.")
            end

            -- 6) Chờ 4 giây sau khi đến vùng đích rồi mới gọi đúng helper GetOut.
            task.wait(4)
            PlanetTPStatus.Text = "Đang GetOut..."
            local getOutRequested = Api.invokeGetOut()
            if not getOutRequested then
                keepPlanetTPShuttleFrozen = true
                error("Không gọi được GetOut; Shuttle được giữ Freeze tại Planet.")
            end

            -- Sau GetOut chờ thêm 4 giây, rồi mới xác minh nhân vật đã rời ghế.
            task.wait(4)
            if not isPlayerOutOfSeatForPlanetTP() then
                keepPlanetTPShuttleFrozen = true
                error("Sau 4 giây kể từ GetOut, nhân vật vẫn còn ngồi; không nâng tàu và không Unfreeze.")
            end

            -- 7) Chỉ khi đã xác nhận rời ghế mới đưa Shuttle lên cao 10.000 studs.
            PlanetTPStatus.Text = "Đã xác nhận GetOut. Đang đưa Shuttle lên cao..."
            if not isValidRocketModel(rocket) then
                error("Shuttle biến mất trước khi nâng tàu.")
            end
            local raisedPivot = rocket:GetPivot() + Vector3.new(0, 10000, 0)
            for _ = 1, 5 do
                rocket:PivotTo(raisedPivot)
                RunService.Heartbeat:Wait()
            end

            -- 8) Unfreeze sau khi tàu đã được đưa lên cao.
            Api.unfreezeRocketClient()
            PlanetTPStatus.Text = "Đã đến " .. targetPlanet.Name .. " thành công!"
        end)

        if not ok then
            -- Lỗi thông thường thì trả trạng thái Freeze; riêng lỗi GetOut thì giữ Freeze
            -- để tàu không tự bay khi nhân vật vẫn còn ngồi trên đó.
            if not keepPlanetTPShuttleFrozen then
                Api.unfreezeRocketClient()
            end
            PlanetTPStatus.Text = "Planet TP lỗi: " .. tostring(err)
        end
        planetTPBusy = false
        PlanetTPButton.Active = true
        PlanetTPButton.AutoButtonColor = true
    end)
end

PlanetTPButton.MouseButton1Click:Connect(runPlanetTP)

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

FlashButton.MouseButton1Click:Connect(function()
    RocketConfig.VacuumEnabled = not RocketConfig.VacuumEnabled
    FlashButton.Text = RocketConfig.VacuumEnabled and "Smart Vacuum: ON" or "Smart Vacuum (Dig): OFF"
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
