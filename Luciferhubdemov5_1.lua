--[[
    LUCIFER HUB  •  Blox Fruits (Sea 1 / 2 / 3)  •  Delta X / Arceus X
    ───────────────────────────────────────────────────────────────────
    1) Auto Farm Level  : check level → chọn quest/đảo → nhận quest → bay tới quái
                          → khóa mục tiêu tới khi chết → tự đánh (Võ / Kiếm / Súng / Trái)
    2) Fruit            : ESP • Auto Random (Lv50, mỗi 2 giờ) • Auto cất trái • Bay nhặt trái
    3) Auto Code        : nhập danh sách code
    4) Anti AFK
    5) Auto Stats       : tự cộng điểm kỹ năng

    v5.1: bỏ click ảo • bỏ hitbox lớn • bỏ ghi đè CombatController • sửa nhấp nháy khi đứng đánh
          sửa đọc banner quest • tối ưu Auto Farm Level
]]

if not game:IsLoaded() then game.Loaded:Wait() end

-- ════════════════════════════ EXECUTOR / SERVICES ════════════════════════════
local cloneref = cloneref or function(o) return o end
local function Svc(name) return cloneref(game:GetService(name)) end

local function GetGEnv()
    if type(getgenv) == "function" then
        local ok, g = pcall(getgenv)
        if ok and type(g) == "table" then return g end
    end
    return _G
end

local function DetectExecutor()
    if type(identifyexecutor) == "function" then
        local ok, name = pcall(identifyexecutor)
        if ok and type(name) == "string" and name ~= "" then
            return name
        end
    end
    if type(getexecutorname) == "function" then
        local ok, name = pcall(getexecutorname)
        if ok and type(name) == "string" and name ~= "" then
            return name
        end
    end
    return "Delta X"
end

local EXEC_NAME = DetectExecutor()

local Players = Svc("Players")
local Workspace = Svc("Workspace")
local ReplicatedStorage = Svc("ReplicatedStorage")
local RunService = Svc("RunService")
local UserInputService = Svc("UserInputService")
local TweenService = Svc("TweenService")
local VirtualUser = Svc("VirtualUser")
local CoreGui = Svc("CoreGui")
local VIM
pcall(function() VIM = Svc("VirtualInputManager") end)

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
    Players.PlayerAdded:Wait()
    LocalPlayer = Players.LocalPlayer
end
local function Cam() return Workspace.CurrentCamera end

-- ════════════════════════════ GAME / REMOTES ════════════════════════════
local PID = game.PlaceId
local WORLD = 0
if PID == 2753915549 or PID == 85211729168715 then
    WORLD = 1
elseif PID == 4442272183 or PID == 79091703265657 then
    WORLD = 2
elseif PID == 7449423635 or PID == 100117331123089 then
    WORLD = 3
else
    pcall(function()
        local map = Workspace:FindFirstChild("Map")
        if map then
            if map:FindFirstChild("TikiOutpost") or map:FindFirstChild("PortTown") or map:FindFirstChild("Hydra") then
                WORLD = 3
            elseif map:FindFirstChild("Cafe") or map:FindFirstChild("Kingdom of Rose") or map:FindFirstChild("GreenZone") then
                WORLD = 2
            elseif map:FindFirstChild("Jungle") or map:FindFirstChild("MarineStarter") or map:FindFirstChild("PirateVillage") then
                WORLD = 1
            end
        end
    end)
end
if WORLD == 0 then
    warn("[Lucifer] Script chỉ chạy trong Blox Fruits.")
    return
end

local Remotes = ReplicatedStorage:WaitForChild("Remotes", 20)
local CommF = Remotes and Remotes:WaitForChild("CommF_", 20)
if not CommF then
    warn("[Lucifer] Không tìm thấy CommF_, script dừng.")
    return
end
local RedeemRemote = Remotes:FindFirstChild("Redeem")

-- ════════════════════════════ NET / COMBAT REMOTES (CHUẨN BLOX FRUITS) ════════════════════════════
local RegisterAttack, RegisterHit, CombatFramework, CombatController, NetSeedVal
local NetNames = {}

local function FindCombatController()
    if CombatController and type(CombatController) == "table" then
        return CombatController
    end
    pcall(function()
        local ps = LocalPlayer:FindFirstChild("PlayerScripts")
        local cfMod = ps and ps:FindFirstChild("CombatFramework")
        if cfMod and type(require) == "function" then
            local ok, cf = pcall(require, cfMod)
            if ok and type(cf) == "table" then
                CombatFramework = cf
                if type(debug) == "table" and type(debug.getupvalues) == "function" and type(cf.activeController) == "function" then
                    local okUp, ups = pcall(debug.getupvalues, cf.activeController)
                    if okUp and type(ups) == "table" then
                        for _, v in ipairs(ups) do
                            if type(v) == "table" and (v.blades ~= nil or v.currentWeaponModel ~= nil or v.attack ~= nil) then
                                CombatController = v
                                break
                            end
                        end
                    end
                elseif type(cf.activeController) == "table" then
                    CombatController = cf.activeController
                end
            end
        end
    end)
    if not CombatController and type(getgc) == "function" then
        pcall(function()
            for _, obj in ipairs(getgc(true)) do
                if type(obj) == "table" and rawget(obj, "activeController") ~= nil then
                    local ac = rawget(obj, "activeController")
                    if type(ac) == "table" and (rawget(ac, "blades") ~= nil or rawget(ac, "hitboxMagnitude") ~= nil) then
                        CombatController = ac
                        break
                    end
                end
            end
        end)
    end
    return CombatController
end

local function RefreshNetRemotes()
    pcall(function()
        local modules = ReplicatedStorage:FindFirstChild("Modules")
        local net = modules and modules:FindFirstChild("Net")
        if not net then return end
        table.clear(NetNames)
        for _, c in ipairs(net:GetChildren()) do
            if c:IsA("RemoteEvent") or c:IsA("RemoteFunction") then
                NetNames[#NetNames + 1] = c.Name
            elseif c:IsA("Folder") or c:IsA("ModuleScript") then
                for _, sub in ipairs(c:GetChildren()) do
                    if sub:IsA("RemoteEvent") or sub:IsA("RemoteFunction") then
                        NetNames[#NetNames + 1] = c.Name .. "/" .. sub.Name
                    end
                end
            end
        end
        RegisterAttack = net:FindFirstChild("RE/RegisterAttack") or net:FindFirstChild("RegisterAttack")
        RegisterHit = net:FindFirstChild("RE/RegisterHit") or net:FindFirstChild("RegisterHit")
        if not (RegisterAttack and RegisterHit) then
            for _, d in ipairs(net:GetDescendants()) do
                if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
                    local n = string.lower(d.Name)
                    if not RegisterAttack and string.find(n, "registerattack", 1, true) then RegisterAttack = d end
                    if not RegisterHit and string.find(n, "registerhit", 1, true) then RegisterHit = d end
                end
            end
        end
        local seedObj = net:FindFirstChild("seed") or ReplicatedStorage:FindFirstChild("seed", true)
        if seedObj and seedObj:IsA("ValueBase") then
            NetSeedVal = seedObj
        end
    end)
    FindCombatController()
end
RefreshNetRemotes()

-- ════════════════════════════ STATE / CONFIG ════════════════════════════
local S = {
    Running = true,
    Paused = false,
    Status = "Sẵn sàng",
    QuestInfo = "Chưa bật Auto Farm",
    Attacking = false,
    Target = nil,
    Anchor = nil,
    AnchorMob = nil,
    FarmOn = false,
    WeaponMissing = false,
    QuestFail = 0, QuestFailAt = 0,
    LastQuest = 0, LastAbandon = 0, LastEntrance = 0, LastTravel = 0,
    LastEquip = 0, LastHaki = 0, LastSkill = 0, SkillIdx = 1,
    LastActivateAt = 0,
    FruitCount = 0,
    LastRandom = 0, RandomRetryAt = 0, ForceRandom = false,
    CodesBusy = false,
    StatPending = nil, StatPendingAt = 0, StatFails = 0, StatSingle = false,
    QuestMob = nil,
    AtkNote = "", EquipNote = "",
    LastDamageAt = 0, ProfileIdx = 1, ProfileSince = 0, WasAttacking = false,
    InSafeZone = false,
    SkillNext = {},
    QuestKey = nil,
    QuestProgress = "",
    ProfName = "BloxNet", ProfStat = {},
    AtkDetail = "", LastDist = 0,
    LastCapSeen = 0, CapPrinted = false,
    GameFnChecked = false, GameFnCached = nil,
    ToolReadyAt = 0, LastToolInst = nil,
    CharParts = {}, LastChar = nil,
    LastNetRefresh = 0,
    SeaSafeY = 42,
    LastSafePos = nil,
    StuckTimer = 0,
    LastStuckCheck = 0,
    LastStuckPos = nil,
    LastSubmarine = 0,
    SubmarineNpcPos = nil,
    SubmarineTries = 0,
    SubmarineBypassUntil = 0,
    ClearingTiki = false,
    TikiClearUntil = 0,
    TikiClearTarget = nil,
    HitSeq = 0,
}

local Move = { Active = false, Pos = nil, Face = nil }

local Cfg = {
    AutoFarm = false,
    Weapon = "Melee",
    Speed = 250,
    CaptureHook = true,
    FastAttack = true,
    Haki = true,
    NoClip = true,
    UseSkills = true,
    AutoSea = false,
    FruitESP = false,
    RandomFruit = false,
    StoreFruit = false,
    FlyFruit = false,
    AutoCode = false,
    CodeReset = false,
    AntiAFK = true,
    AutoStats = false,
    Stats = { Melee = true },
}

local Conns, Insts, ESP = {}, {}, {}

local SyncAutoFarmUI = function(_) end
local SyncFlyFruitUI = function(_) end
local ResetUIPositions = function() end
local Toast = function(_) end
local SetStatus = function(t) if S.Running then S.Status = t end end

local function Track(c)
    if not S.Running then
        pcall(function() c:Disconnect() end)
        return c
    end
    Conns[#Conns + 1] = c
    return c
end

local function ClearMove()
    Move.Active = false
    Move.Pos = nil
    Move.Face = nil
    S.StuckTimer = 0
    S.LastStuckCheck = 0
    S.LastStuckPos = nil
end

local function ReleaseFlyPause(turnOffCfg)
    local wasPaused = S.Paused
    S.Paused = false
    ClearMove()
    if turnOffCfg and Cfg.FlyFruit then
        Cfg.FlyFruit = false
    end
    pcall(SyncFlyFruitUI, Cfg.FlyFruit)
    if wasPaused and Cfg.AutoFarm and S.Running then
        SetStatus("Đang tiếp tục Auto Farm...")
    end
end

local function Cleanup()
    S.Running = false
    S.Paused = false
    S.FarmOn = false
    S.Attacking = false
    S.WasAttacking = false
    S.ClearingTiki = false
    S.TikiClearTarget = nil
    S.Target = nil
    S.Anchor = nil
    S.AnchorMob = nil
    S.CodesBusy = false
    S.ForceRandom = false
    ClearMove()
    for _, c in ipairs(Conns) do pcall(function() c:Disconnect() end) end
    table.clear(Conns)
    for h, bb in pairs(ESP) do
        pcall(function() bb:Destroy() end)
        ESP[h] = nil
    end
    for _, i in ipairs(Insts) do pcall(function() i:Destroy() end) end
    table.clear(Insts)
    local ge = GetGEnv()
    if ge.LuciferBFCap then ge.LuciferBFCap.on = false end
    local char = LocalPlayer.Character
    if char then
        local hr = char:FindFirstChild("HumanoidRootPart")
        for _, name in ipairs({ "LuciferHold", "LuciferGyro" }) do
            local obj = hr and hr:FindFirstChild(name)
            if obj then pcall(function() obj:Destroy() end) end
        end
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
                pcall(function() p.CanCollide = true end)
            end
        end
    end
end

local env = GetGEnv()
if env.LuciferBFCleanup then pcall(env.LuciferBFCleanup) end
env.LuciferBFCleanup = Cleanup

-- ════════════════════════════ HELPERS ════════════════════════════
local function GetRoot(char)
    if not char then return nil end
    return char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso")
end
local function GetHum(char) return char and char:FindFirstChildOfClass("Humanoid") end
local function Alive(m)
    if not m or not m.Parent then return false end
    local char = LocalPlayer.Character
    if m == char or Players:GetPlayerFromCharacter(m) then return false end
    local h = GetHum(m)
    local r = GetRoot(m)
    return h ~= nil and r ~= nil and h.Health > 0 and h:GetState() ~= Enum.HumanoidStateType.Dead
end

local function IsValidVector3(v)
    return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z
        and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end

local function IsUnderwaterY(y)
    return type(y) == "number" and y < 2.0 and y > -1500.0
end

local function SanitizeGoalPos(pos, curPos)
    if not IsValidVector3(pos) then return nil end
    local safe = pos
    if curPos and IsValidVector3(curPos) then
        local horizDist = Vector3.new(safe.X - curPos.X, 0, safe.Z - curPos.Z).Magnitude
        if horizDist > 35 and IsUnderwaterY(safe.Y) then
            safe = Vector3.new(safe.X, math.max(S.SeaSafeY, 36), safe.Z)
        end
    end
    return safe
end

local function ComputeTransitPos(curPos, goalPos)
    if not IsValidVector3(curPos) or not IsValidVector3(goalPos) then return goalPos end
    local horizDelta = Vector3.new(goalPos.X - curPos.X, 0, goalPos.Z - curPos.Z)
    local horizDist = horizDelta.Magnitude
    local cruiseY = math.max(S.SeaSafeY, 36)

    if goalPos.Y < -1500 then
        if horizDist > 45 then
            return Vector3.new(goalPos.X, math.max(curPos.Y, cruiseY), goalPos.Z)
        end
        return goalPos
    end

    if horizDist > 65 and curPos.Y < 18 then
        return Vector3.new(curPos.X, cruiseY, curPos.Z)
    end

    if horizDist > 90 and goalPos.Y >= -1500 then
        local targetY = math.max(goalPos.Y, cruiseY)
        return Vector3.new(goalPos.X, targetY, goalPos.Z)
    end

    return goalPos
end

local function DataValue(name, default)
    local d = LocalPlayer:FindFirstChild("Data")
    local v = d and d:FindFirstChild(name)
    if v and v.Value ~= nil then return v.Value end
    return default
end
local function GetLevel()
    local lv = tonumber(DataValue("Level", nil))
    if lv then return lv end
    local ls = LocalPlayer:FindFirstChild("leaderstats")
    local lsv = ls and (ls:FindFirstChild("Level") or ls:FindFirstChild("Lv"))
    return (lsv and tonumber(lsv.Value)) or 1
end

local function Invoke(...)
    if not S.Running then return end
    local args = table.pack(...)
    task.spawn(function()
        if not S.Running then return end
        pcall(function() CommF:InvokeServer(table.unpack(args, 1, args.n)) end)
    end)
end
local function InvokeSync(...)
    if not S.Running then return false end
    return pcall(CommF.InvokeServer, CommF, ...)
end

local function FmtTime(sec)
    if sec < 0 then sec = 0 end
    return string.format("%02d:%02d:%02d", math.floor(sec / 3600), math.floor(sec % 3600 / 60), math.floor(sec % 60))
end

local function Loop(interval, fn)
    task.spawn(function()
        while S.Running do
            local ok, err = pcall(fn)
            if not S.Running then break end
            if not ok then
                warn("[Lucifer] " .. tostring(err))
                task.wait(math.min(interval, 0.25))
            else
                task.wait(interval)
            end
        end
    end)
end

local function ForEachTool(fn)
    local char = LocalPlayer.Character
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    if char then
        for _, t in ipairs(char:GetChildren()) do
            if t:IsA("Tool") then fn(t) end
        end
    end
    if bp then
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") then fn(t) end
        end
    end
end

local function IsPhysicalFruit(t)
    return (t.ToolTip == "Blox Fruit" or t:FindFirstChild("EatRemote") ~= nil) and string.find(t.Name, "Fruit", 1, true) ~= nil
end

local function CountFruits()
    local n = 0
    ForEachTool(function(t) if IsPhysicalFruit(t) then n = n + 1 end end)
    return n
end

-- ════════════════════════════ QUEST DATABASE (Sea 1 / 2 / 3) ════════════════════════════
local QuestDB = {
    {W=1,Min=1,Max=9,Mob="Bandit",Quest="BanditQuest1",Lv=1,CQ=Vector3.new(1059.37,15.45,1550.42),CM=Vector3.new(1045.96,27,1560.82)},
    {W=1,Min=10,Max=14,Mob="Monkey",Quest="JungleQuest",Lv=1,CQ=Vector3.new(-1598.09,35.55,153.38),CM=Vector3.new(-1448.52,67.85,11.47)},
    {W=1,Min=15,Max=29,Mob="Gorilla",Quest="JungleQuest",Lv=2,CQ=Vector3.new(-1598.09,35.55,153.38),CM=Vector3.new(-1129.88,40.46,-525.42)},
    {W=1,Min=30,Max=39,Mob="Pirate",Quest="BuggyQuest1",Lv=1,CQ=Vector3.new(-1141.07,4.1,3831.55),CM=Vector3.new(-1103.51,13.75,3896.09)},
    {W=1,Min=40,Max=59,Mob="Brute",Quest="BuggyQuest1",Lv=2,CQ=Vector3.new(-1141.07,4.1,3831.55),CM=Vector3.new(-1140.08,14.81,4322.92)},
    {W=1,Min=60,Max=74,Mob="Desert Bandit",Quest="DesertQuest",Lv=1,CQ=Vector3.new(894.49,5.14,4392.43),CM=Vector3.new(924.8,6.45,4481.59)},
    {W=1,Min=75,Max=89,Mob="Desert Officer",Quest="DesertQuest",Lv=2,CQ=Vector3.new(894.49,5.14,4392.43),CM=Vector3.new(1608.28,8.61,4371.01)},
    {W=1,Min=90,Max=99,Mob="Snow Bandit",Quest="SnowQuest",Lv=1,CQ=Vector3.new(1389.74,88.15,-1298.91),CM=Vector3.new(1354.35,87.27,-1393.95)},
    {W=1,Min=100,Max=119,Mob="Snowman",Quest="SnowQuest",Lv=2,CQ=Vector3.new(1389.74,88.15,-1298.91),CM=Vector3.new(1201.64,144.58,-1550.07)},
    {W=1,Min=120,Max=149,Mob="Chief Petty Officer",Quest="MarineQuest2",Lv=1,CQ=Vector3.new(-5039.59,27.35,4324.68),CM=Vector3.new(-4881.23,22.65,4273.75)},
    {W=1,Min=150,Max=174,Mob="Sky Bandit",Quest="SkyQuest",Lv=1,CQ=Vector3.new(-4839.53,716.37,-2619.44),CM=Vector3.new(-4953.21,295.74,-2899.23)},
    {W=1,Min=175,Max=189,Mob="Dark Master",Quest="SkyQuest",Lv=2,CQ=Vector3.new(-4839.53,716.37,-2619.44),CM=Vector3.new(-5259.84,391.4,-2229.04)},
    {W=1,Min=190,Max=209,Mob="Prisoner",Quest="PrisonerQuest",Lv=1,CQ=Vector3.new(5308.93,1.66,475.12),CM=Vector3.new(5098.97,-0.32,474.24)},
    {W=1,Min=210,Max=249,Mob="Dangerous Prisoner",Quest="PrisonerQuest",Lv=2,CQ=Vector3.new(5308.93,1.66,475.12),CM=Vector3.new(5654.56,15.63,866.3)},
    {W=1,Min=250,Max=274,Mob="Toga Warrior",Quest="ColosseumQuest",Lv=1,CQ=Vector3.new(-1580.05,6.35,-2986.48),CM=Vector3.new(-1820.21,51.68,-2740.67)},
    {W=1,Min=275,Max=299,Mob="Gladiator",Quest="ColosseumQuest",Lv=2,CQ=Vector3.new(-1580.05,6.35,-2986.48),CM=Vector3.new(-1292.84,56.38,-3339.03)},
    {W=1,Min=300,Max=324,Mob="Military Soldier",Quest="MagmaQuest",Lv=1,CQ=Vector3.new(-5313.37,10.95,8515.29),CM=Vector3.new(-5411.16,11.08,8454.29)},
    {W=1,Min=325,Max=374,Mob="Military Spy",Quest="MagmaQuest",Lv=2,CQ=Vector3.new(-5313.37,10.95,8515.29),CM=Vector3.new(-5802.87,86.26,8828.86)},
    {W=1,Min=375,Max=399,Mob="Fishman Warrior",Quest="FishmanQuest",Lv=1,CQ=Vector3.new(61122.65,18.5,1569.4),CM=Vector3.new(60878.3,18.48,1543.76),E=Vector3.new(61163.85,11.68,1819.78)},
    {W=1,Min=400,Max=449,Mob="Fishman Commando",Quest="FishmanQuest",Lv=2,CQ=Vector3.new(61122.65,18.5,1569.4),CM=Vector3.new(61922.63,18.48,1493.93),E=Vector3.new(61163.85,11.68,1819.78)},
    {W=1,Min=450,Max=474,Mob="God's Guard",Quest="SkyExp1Quest",Lv=1,CQ=Vector3.new(-4721.89,843.87,-1949.97),CM=Vector3.new(-4710.04,845.28,-1927.31),E=Vector3.new(-4607.82,872.54,-1667.56)},
    {W=1,Min=475,Max=524,Mob="Shanda",Quest="SkyExp1Quest",Lv=2,CQ=Vector3.new(-7859.1,5544.19,-381.48),CM=Vector3.new(-7678.49,5566.4,-497.22),E=Vector3.new(-7894.62,5547.14,-380.29)},
    {W=1,Min=525,Max=549,Mob="Royal Squad",Quest="SkyExp2Quest",Lv=1,CQ=Vector3.new(-7906.82,5634.66,-1411.99),CM=Vector3.new(-7624.25,5658.13,-1467.35)},
    {W=1,Min=550,Max=624,Mob="Royal Soldier",Quest="SkyExp2Quest",Lv=2,CQ=Vector3.new(-7906.82,5634.66,-1411.99),CM=Vector3.new(-7836.75,5645.66,-1790.62)},
    {W=1,Min=625,Max=649,Mob="Galley Pirate",Quest="FountainQuest",Lv=1,CQ=Vector3.new(5259.82,37.35,4050.03),CM=Vector3.new(5551.02,78.9,3930.41)},
    {W=1,Min=650,Max=99999,Mob="Galley Captain",Quest="FountainQuest",Lv=2,CQ=Vector3.new(5259.82,37.35,4050.03),CM=Vector3.new(5441.95,42.5,4950.09)},
    {W=2,Min=700,Max=724,Mob="Raider",Quest="Area1Quest",Lv=1,CQ=Vector3.new(-429.54,71.77,1836.18),CM=Vector3.new(-728.33,52.78,2345.77)},
    {W=2,Min=725,Max=774,Mob="Mercenary",Quest="Area1Quest",Lv=2,CQ=Vector3.new(-429.54,71.77,1836.18),CM=Vector3.new(-1004.32,80.16,1424.62)},
    {W=2,Min=775,Max=799,Mob="Swan Pirate",Quest="Area2Quest",Lv=1,CQ=Vector3.new(638.44,71.77,918.28),CM=Vector3.new(1068.66,137.61,1322.11)},
    {W=2,Min=800,Max=874,Mob="Factory Staff",Quest="Area2Quest",Lv=2,CQ=Vector3.new(632.7,73.11,918.67),CM=Vector3.new(73.08,81.86,-27.47)},
    {W=2,Min=875,Max=899,Mob="Marine Lieutenant",Quest="MarineQuest3",Lv=1,CQ=Vector3.new(-2440.8,71.71,-3216.07),CM=Vector3.new(-2821.37,75.9,-3070.09)},
    {W=2,Min=900,Max=949,Mob="Marine Captain",Quest="MarineQuest3",Lv=2,CQ=Vector3.new(-2440.8,71.71,-3216.07),CM=Vector3.new(-1861.23,80.18,-3254.7)},
    {W=2,Min=950,Max=974,Mob="Zombie",Quest="ZombieQuest",Lv=1,CQ=Vector3.new(-5497.06,47.59,-795.24),CM=Vector3.new(-5657.78,78.97,-928.69)},
    {W=2,Min=975,Max=999,Mob="Vampire",Quest="ZombieQuest",Lv=2,CQ=Vector3.new(-5497.06,47.59,-795.24),CM=Vector3.new(-6037.67,32.18,-1340.66)},
    {W=2,Min=1000,Max=1049,Mob="Snow Trooper",Quest="SnowMountainQuest",Lv=1,CQ=Vector3.new(609.86,400.12,-5372.26),CM=Vector3.new(549.15,427.39,-5563.7)},
    {W=2,Min=1050,Max=1099,Mob="Winter Warrior",Quest="SnowMountainQuest",Lv=2,CQ=Vector3.new(609.86,400.12,-5372.26),CM=Vector3.new(1142.75,475.64,-5199.42)},
    {W=2,Min=1100,Max=1124,Mob="Lab Subordinate",Quest="IceSideQuest",Lv=1,CQ=Vector3.new(-6064.07,15.24,-4902.98),CM=Vector3.new(-5707.47,15.95,-4513.39)},
    {W=2,Min=1125,Max=1174,Mob="Horned Warrior",Quest="IceSideQuest",Lv=2,CQ=Vector3.new(-6064.07,15.24,-4902.98),CM=Vector3.new(-6341.37,15.95,-5723.16)},
    {W=2,Min=1175,Max=1199,Mob="Magma Ninja",Quest="FireSideQuest",Lv=1,CQ=Vector3.new(-5428.03,15.06,-5299.43),CM=Vector3.new(-5449.67,76.66,-5808.2)},
    {W=2,Min=1200,Max=1249,Mob="Lava Pirate",Quest="FireSideQuest",Lv=2,CQ=Vector3.new(-5428.03,15.06,-5299.43),CM=Vector3.new(-5213.33,49.74,-4701.45)},
    {W=2,Min=1250,Max=1274,Mob="Ship Deckhand",Quest="ShipQuest1",Lv=1,CQ=Vector3.new(1037.8,125.09,32911.6),CM=Vector3.new(1212.01,150.79,33059.25),E=Vector3.new(923.21,126.98,32852.83)},
    {W=2,Min=1275,Max=1299,Mob="Ship Engineer",Quest="ShipQuest1",Lv=2,CQ=Vector3.new(1037.8,125.09,32911.6),CM=Vector3.new(919.48,43.54,32779.97),E=Vector3.new(923.21,126.98,32852.83)},
    {W=2,Min=1300,Max=1324,Mob="Ship Steward",Quest="ShipQuest2",Lv=1,CQ=Vector3.new(968.81,125.09,33244.12),CM=Vector3.new(919.44,129.56,33436.04),E=Vector3.new(923.21,126.98,32852.83)},
    {W=2,Min=1325,Max=1349,Mob="Ship Officer",Quest="ShipQuest2",Lv=2,CQ=Vector3.new(968.81,125.09,33244.12),CM=Vector3.new(1036.02,181.44,33315.73),E=Vector3.new(923.21,126.98,32852.83)},
    {W=2,Min=1350,Max=1374,Mob="Arctic Warrior",Quest="FrostQuest",Lv=1,CQ=Vector3.new(5667.66,26.8,-6486.09),CM=Vector3.new(5966.25,62.97,-6179.38),E=Vector3.new(-6508.56,5000.03,-132.84)},
    {W=2,Min=1375,Max=1424,Mob="Snow Lurker",Quest="FrostQuest",Lv=2,CQ=Vector3.new(5667.66,26.8,-6486.09),CM=Vector3.new(5407.07,69.19,-6880.88)},
    {W=2,Min=1425,Max=1449,Mob="Sea Soldier",Quest="ForgottenQuest",Lv=1,CQ=Vector3.new(-3054.44,235.54,-10142.82),CM=Vector3.new(-3028.22,64.67,-9775.43)},
    {W=2,Min=1450,Max=99999,Mob="Water Fighter",Quest="ForgottenQuest",Lv=2,CQ=Vector3.new(-3054.44,235.54,-10142.82),CM=Vector3.new(-3352.9,285.02,-10534.84)},
    {W=3,Min=1500,Max=1524,Mob="Pirate Millionaire",Quest="PiratePortQuest",Lv=1,CQ=Vector3.new(-450.1,107.68,5950.73),CM=Vector3.new(-246,47.31,5584.1)},
    {W=3,Min=1525,Max=1574,Mob="Pistol Billionaire",Quest="PiratePortQuest",Lv=2,CQ=Vector3.new(-450.1,107.68,5950.73),CM=Vector3.new(-54.81,83.77,5947.84)},
    {W=3,Min=1575,Max=1599,Mob="Dragon Crew Warrior",Quest="DragonCrewQuest",Lv=1,CQ=Vector3.new(6750.49,127.45,-711.03),CM=Vector3.new(6709.76,52.34,-1139.03)},
    {W=3,Min=1600,Max=1624,Mob="Dragon Crew Archer",Quest="DragonCrewQuest",Lv=2,CQ=Vector3.new(6750.49,127.45,-711.03),CM=Vector3.new(6668.76,481.38,329.12)},
    {W=3,Min=1625,Max=1649,Mob="Hydra Enforcer",Quest="VenomCrewQuest",Lv=1,CQ=Vector3.new(5206.4,1004.1,748.35),CM=Vector3.new(4547.12,1003.1,334.19)},
    {W=3,Min=1650,Max=1699,Mob="Venomous Assailant",Quest="VenomCrewQuest",Lv=2,CQ=Vector3.new(5206.4,1004.1,748.35),CM=Vector3.new(4674.93,1134.83,996.31)},
    {W=3,Min=1700,Max=1724,Mob="Marine Commodore",Quest="MarineTreeIsland",Lv=1,CQ=Vector3.new(2481.09,74.27,-6779.64),CM=Vector3.new(2577.25,75.61,-7739.87)},
    {W=3,Min=1725,Max=1774,Mob="Marine Rear Admiral",Quest="MarineTreeIsland",Lv=2,CQ=Vector3.new(2481.09,74.27,-6779.64),CM=Vector3.new(3761.81,123.91,-6823.52)},
    {W=3,Min=1775,Max=1799,Mob="Fishman Raider",Quest="DeepForestIsland3",Lv=1,CQ=Vector3.new(-10581.66,330.87,-8761.19),CM=Vector3.new(-10407.53,331.76,-8368.52)},
    {W=3,Min=1800,Max=1824,Mob="Fishman Captain",Quest="DeepForestIsland3",Lv=2,CQ=Vector3.new(-10581.66,330.87,-8761.19),CM=Vector3.new(-10994.7,352.38,-9002.11)},
    {W=3,Min=1825,Max=1849,Mob="Forest Pirate",Quest="DeepForestIsland",Lv=1,CQ=Vector3.new(-13234.04,331.49,-7625.4),CM=Vector3.new(-13274.48,332.38,-7769.58)},
    {W=3,Min=1850,Max=1899,Mob="Mythological Pirate",Quest="DeepForestIsland",Lv=2,CQ=Vector3.new(-13234.04,331.49,-7625.4),CM=Vector3.new(-13680.61,501.08,-6991.19)},
    {W=3,Min=1900,Max=1924,Mob="Jungle Pirate",Quest="DeepForestIsland2",Lv=1,CQ=Vector3.new(-12680.38,389.97,-9902.02),CM=Vector3.new(-12256.16,331.74,-10485.84)},
    {W=3,Min=1925,Max=1974,Mob="Musketeer Pirate",Quest="DeepForestIsland2",Lv=2,CQ=Vector3.new(-12680.38,389.97,-9902.02),CM=Vector3.new(-13457.9,391.55,-9859.18)},
    {W=3,Min=1975,Max=1999,Mob="Reborn Skeleton",Quest="HauntedQuest1",Lv=1,CQ=Vector3.new(-9479.22,141.22,5566.09),CM=Vector3.new(-8763.72,165.72,6159.86)},
    {W=3,Min=2000,Max=2024,Mob="Living Zombie",Quest="HauntedQuest1",Lv=2,CQ=Vector3.new(-9479.22,141.22,5566.09),CM=Vector3.new(-10144.13,138.63,5838.09)},
    {W=3,Min=2025,Max=2049,Mob="Demonic Soul",Quest="HauntedQuest2",Lv=1,CQ=Vector3.new(-9516.99,172.02,6078.47),CM=Vector3.new(-9505.87,172.1,6158.99)},
    {W=3,Min=2050,Max=2074,Mob="Posessed Mummy",Quest="HauntedQuest2",Lv=2,CQ=Vector3.new(-9516.99,172.02,6078.47),CM=Vector3.new(-9582.02,6.25,6205.48)},
    {W=3,Min=2075,Max=2099,Mob="Peanut Scout",Quest="NutsIslandQuest",Lv=1,CQ=Vector3.new(-2104.39,38.1,-10194.22),CM=Vector3.new(-2143.24,47.72,-10030)},
    {W=3,Min=2100,Max=2124,Mob="Peanut President",Quest="NutsIslandQuest",Lv=2,CQ=Vector3.new(-2104.39,38.1,-10194.22),CM=Vector3.new(-1859.35,38.1,-10422.43)},
    {W=3,Min=2125,Max=2149,Mob="Ice Cream Chef",Quest="IceCreamIslandQuest",Lv=1,CQ=Vector3.new(-820.65,65.82,-10965.8),CM=Vector3.new(-872.25,65.82,-10919.96)},
    {W=3,Min=2150,Max=2199,Mob="Ice Cream Commander",Quest="IceCreamIslandQuest",Lv=2,CQ=Vector3.new(-820.65,65.82,-10965.8),CM=Vector3.new(-558.06,112.05,-11290.77)},
    {W=3,Min=2200,Max=2224,Mob="Cookie Crafter",Quest="CakeQuest1",Lv=1,CQ=Vector3.new(-2021.32,37.8,-12028.73),CM=Vector3.new(-2374.14,37.8,-12125.31)},
    {W=3,Min=2225,Max=2249,Mob="Cake Guard",Quest="CakeQuest1",Lv=2,CQ=Vector3.new(-2021.32,37.8,-12028.73),CM=Vector3.new(-1598.31,43.77,-12244.58)},
    {W=3,Min=2250,Max=2274,Mob="Baking Staff",Quest="CakeQuest2",Lv=1,CQ=Vector3.new(-1927.92,37.8,-12842.54),CM=Vector3.new(-1887.81,77.62,-12998.35)},
    {W=3,Min=2275,Max=2299,Mob="Head Baker",Quest="CakeQuest2",Lv=2,CQ=Vector3.new(-1927.92,37.8,-12842.54),CM=Vector3.new(-2216.19,82.88,-12869.29)},
    {W=3,Min=2300,Max=2324,Mob="Cocoa Warrior",Quest="ChocQuest1",Lv=1,CQ=Vector3.new(233.23,29.88,-12201.23),CM=Vector3.new(-21.55,80.57,-12352.39)},
    {W=3,Min=2325,Max=2349,Mob="Chocolate Bar Battler",Quest="ChocQuest1",Lv=2,CQ=Vector3.new(233.23,29.88,-12201.23),CM=Vector3.new(582.59,77.19,-12463.16)},
    {W=3,Min=2350,Max=2374,Mob="Sweet Thief",Quest="ChocQuest2",Lv=1,CQ=Vector3.new(150.51,30.69,-12774.5),CM=Vector3.new(165.19,76.06,-12600.84)},
    {W=3,Min=2375,Max=2399,Mob="Candy Rebel",Quest="ChocQuest2",Lv=2,CQ=Vector3.new(150.51,30.69,-12774.5),CM=Vector3.new(134.87,77.25,-12876.55)},
    {W=3,Min=2400,Max=2424,Mob="Candy Pirate",Quest="CandyQuest1",Lv=1,CQ=Vector3.new(-1150.04,20.38,-14446.33),CM=Vector3.new(-1310.5,26.02,-14562.4)},
    {W=3,Min=2425,Max=2449,Mob="Snow Demon",Quest="CandyQuest1",Lv=2,CQ=Vector3.new(-1150.04,20.38,-14446.33),CM=Vector3.new(-880.2,71.25,-14538.61)},
    {W=3,Min=2450,Max=2474,Mob="Isle Outlaw",Quest="TikiQuest1",Lv=1,CQ=Vector3.new(-16547.75,61.14,-173.41),CM=Vector3.new(-16442.81,116.14,-264.46)},
    {W=3,Min=2475,Max=2524,Mob="Island Boy",Quest="TikiQuest1",Lv=2,CQ=Vector3.new(-16547.75,61.14,-173.41),CM=Vector3.new(-16901.26,84.07,-192.89)},
    {W=3,Min=2525,Max=2549,Mob="Isle Champion",Quest="TikiQuest2",Lv=2,CQ=Vector3.new(-16539.08,55.69,1051.57),CM=Vector3.new(-16641.68,235.78,1031.28)},
    {W=3,Min=2550,Max=2574,Mob="Serpent Hunter",Quest="TikiQuest3",Lv=1,CQ=Vector3.new(-16665.19,104.6,1579.69),CM=Vector3.new(-16521.06,106.09,1488.78)},
    {W=3,Min=2575,Max=2599,Mob="Skull Slayer",Quest="TikiQuest3",Lv=2,CQ=Vector3.new(-16665.19,104.6,1579.69),CM=Vector3.new(-16855.04,122.46,1478.15)},
    {W=3,Min=2600,Max=2624,Mob="Reef Bandit",Quest="SubmergedQuest1",Lv=1,CQ=Vector3.new(11240,-2150,11120),CM=Vector3.new(11265,-2150,11160)},
    {W=3,Min=2625,Max=2649,Mob="Coral Pirate",Quest="SubmergedQuest1",Lv=2,CQ=Vector3.new(11240,-2150,11120),CM=Vector3.new(11310,-2150,11190)},
    {W=3,Min=2650,Max=2674,Mob="Sea Chanter",Quest="SubmergedQuest2",Lv=1,CQ=Vector3.new(11340,-2150,11220),CM=Vector3.new(11380,-2150,11260)},
    {W=3,Min=2675,Max=2699,Mob="Ocean Prophet",Quest="SubmergedQuest2",Lv=2,CQ=Vector3.new(11340,-2150,11220),CM=Vector3.new(11420,-2150,11300)},
    {W=3,Min=2700,Max=2724,Mob="High Disciple",Quest="SubmergedQuest3",Lv=1,CQ=Vector3.new(11450,-2150,11330),CM=Vector3.new(11490,-2150,11370)},
    {W=3,Min=2725,Max=99999,Mob="Grand Devotee",Quest="SubmergedQuest3",Lv=2,CQ=Vector3.new(11450,-2150,11330),CM=Vector3.new(11530,-2150,11410)},
}

do
    local skyGate
    for _, q in ipairs(QuestDB) do
        if q.Mob == "Shanda" and q.E then skyGate = q.E end
    end
    for _, q in ipairs(QuestDB) do
        if q.Quest == "SkyExp2Quest" and not q.E then q.E = skyGate end
    end
end

local SeaMobsByWorld = { [1] = {}, [2] = {}, [3] = {} }
for _, item in ipairs(QuestDB) do
    local bucket = SeaMobsByWorld[item.W]
    if bucket then
        bucket[#bucket + 1] = { mob = item.Mob, lower = string.lower(item.Mob) }
    end
end
for _, bucket in pairs(SeaMobsByWorld) do
    table.sort(bucket, function(a, b) return #a.lower > #b.lower end)
end

local function SeaForLevel(lv)
    if lv < 700 then return 1 elseif lv < 1500 then return 2 end
    return 3
end
local SeaRemote = { [1] = "TravelMain", [2] = "TravelDressrosa", [3] = "TravelZou" }

local function PickQuest(lv)
    local best
    for _, q in ipairs(QuestDB) do
        if q.W == WORLD and lv >= q.Min and (not best or q.Min > best.Min) then best = q end
    end
    if not best then
        for _, q in ipairs(QuestDB) do
            if q.W == WORLD then
                best = q
                break
            end
        end
    end
    return best
end

-- ── Kiểm tra Quest trên GUI ──
local function QuestKey(q) return q.Quest .. ":" .. q.Lv end

local function IsGuiVisible(obj, stopAt)
    local cur = obj
    while cur and cur ~= stopAt do
        if cur:IsA("GuiObject") and not cur.Visible then
            return false
        end
        cur = cur.Parent
    end
    return true
end

local BannerBuf = {}
local function ReadQuestBanner(frame)
    table.clear(BannerBuf)
    for _, d in ipairs(frame:GetDescendants()) do
        if d:IsA("TextLabel") and IsGuiVisible(d, frame) then
            local ok, ct = pcall(function() return d.ContentText end)
            local txt = (ok and type(ct) == "string" and ct ~= "") and ct or d.Text
            if type(txt) == "string" and txt ~= "" then
                BannerBuf[#BannerBuf + 1] = txt
            end
        end
    end
    return table.concat(BannerBuf, " | ")
end

local function FindWord(lowerBanner, word)
    local s, e = string.find(lowerBanner, word, 1, true)
    while s do
        local beforeCh = (s > 1) and string.sub(lowerBanner, s - 1, s - 1) or " "
        local leftOk = not string.match(beforeCh, "[%w_]")
        if leftOk then
            local rest = string.sub(lowerBanner, e + 1, e + 3)
            local afterCh = string.sub(rest, 1, 1)
            -- chấp nhận số nhiều: Bandits / Zombies / ...
            if afterCh == "" or not string.match(afterCh, "[%w_]")
                or string.match(rest, "^e?s[^%w_]") or string.match(rest, "^e?s$") then
                return true
            end
        end
        s, e = string.find(lowerBanner, word, e + 1, true)
    end
    return false
end

local function ContainsMobName(lowerBanner, lowerMob)
    if lowerMob == "" or lowerBanner == "" then return false end
    if FindWord(lowerBanner, lowerMob) then return true end
    -- số nhiều bất quy tắc: Snowman -> Snowmen
    if string.sub(lowerMob, -3) == "man" then
        return FindWord(lowerBanner, string.sub(lowerMob, 1, -4) .. "men")
    end
    return false
end

local function DetectBannerMob(lowerBanner, world)
    local bucket = SeaMobsByWorld[world]
    if not bucket then return nil end
    for _, entry in ipairs(bucket) do
        if ContainsMobName(lowerBanner, entry.lower) then
            return entry.mob
        end
    end
    return nil
end

local function QuestState(q)
    local gui = LocalPlayer:FindFirstChild("PlayerGui")
    local main = gui and gui:FindFirstChild("Main")
    local frame = main and main:FindFirstChild("Quest")
    local key = QuestKey(q)

    if not frame or not frame.Visible then
        S.QuestKey = nil
        S.QuestProgress = ""
        S.BannerTxt = nil
        return "none"
    end

    -- Cache banner 0.2s: FarmTick chạy 12 lần/giây, không cần quét GUI mỗi lần
    local nowB = os.clock()
    local banner
    if S.BannerTxt and nowB - (S.BannerAt or 0) < 0.2 then
        banner = S.BannerTxt
    else
        banner = ReadQuestBanner(frame)
        S.BannerTxt, S.BannerAt = banner, nowB
    end
    -- Banner vừa hiện nhưng chữ chưa kịp load: coi như ổn, không bỏ quest
    if banner == "" then
        return "ok"
    end
    local curStr, maxStr = string.match(banner, "(%d+)%s*/%s*(%d+)")
    local curN, maxN = tonumber(curStr), tonumber(maxStr)
    if curN and maxN then
        S.QuestProgress = curN .. "/" .. maxN
    else
        S.QuestProgress = ""
    end

    if curN and maxN and maxN > 0 and curN >= maxN then
        S.QuestKey = nil
        S.QuestProgress = ""
        return "none"
    end

    local lowerBanner = string.lower(banner)
    local detectedMob = DetectBannerMob(lowerBanner, WORLD)
    local matchedByName = (detectedMob == q.Mob)
    local matchedByKey = (S.QuestKey == key)

    if matchedByName or (matchedByKey and not detectedMob) then
        S.QuestKey = key
        return "ok"
    end

    if detectedMob and detectedMob ~= q.Mob then
        return "other"
    end

    if curN and maxN and curN < maxN and S.QuestKey == nil then
        S.QuestKey = key
        return "ok"
    end

    return "other"
end

-- ════════════════════════════ MOVEMENT / NOCLIP ════════════════════════════
local function SetHold(root, on)
    if not root or not root.Parent then return end
    local hold = root:FindFirstChild("LuciferHold")
    local gyro = root:FindFirstChild("LuciferGyro")
    if on then
        if not hold then
            hold = Instance.new("BodyVelocity")
            hold.Name = "LuciferHold"
            hold.MaxForce = Vector3.new(1e6, 1e6, 1e6)
            hold.Velocity = Vector3.zero
            hold.Parent = root
        else
            hold.MaxForce = Vector3.new(1e6, 1e6, 1e6)
            hold.Velocity = Vector3.zero
        end
        if not gyro then
            gyro = Instance.new("BodyGyro")
            gyro.Name = "LuciferGyro"
            gyro.MaxTorque = Vector3.new(1e5, 1e5, 1e5)
            gyro.P = 1e4
            gyro.D = 500
            gyro.CFrame = root.CFrame
            gyro.Parent = root
        end
    else
        if hold then hold:Destroy() end
        if gyro then gyro:Destroy() end
    end
end

local function RefreshCharParts(char)
    table.clear(S.CharParts)
    S.LastChar = char
    if not char then return end
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") then
            S.CharParts[#S.CharParts + 1] = p
        end
    end
end

local function BindCharacter(char)
    if not S.Running then return end
    S.Target = nil
    S.Anchor = nil
    S.AnchorMob = nil
    S.ClearingTiki = false
    S.TikiClearTarget = nil
    S.Attacking = false
    S.WasAttacking = false
    S.LastToolInst = nil
    S.ToolReadyAt = 0
    S.LastEquip = 0
    S.LastSafePos = nil
    S.StuckTimer = 0
    S.LastStuckCheck = 0
    S.LastStuckPos = nil
    RefreshCharParts(char)
    if char then
        Track(char.DescendantAdded:Connect(function(inst)
            if S.Running and S.LastChar == char and inst:IsA("BasePart") then
                S.CharParts[#S.CharParts + 1] = inst
            end
        end))
    end
end

if LocalPlayer.Character then BindCharacter(LocalPlayer.Character) end
Track(LocalPlayer.CharacterAdded:Connect(BindCharacter))

Track(RunService.Heartbeat:Connect(function(dt)
    if not S.Running then return end
    local char = LocalPlayer.Character
    local root = GetRoot(char)
    if not root or not root.Parent then return end
    local hum = GetHum(char)

    if not Move.Active or not Move.Pos or not IsValidVector3(Move.Pos) then
        -- Đang đứng đánh: giữ LuciferHold/LuciferGyro (FarmTick tự bật/tắt) để không nhấp nháy mỗi frame
        if not (S.Attacking and Cfg.AutoFarm and not S.Paused) then
            SetHold(root, false)
        end
        return
    end

    if hum then
        pcall(function()
            local st = hum:GetState()
            if st == Enum.HumanoidStateType.Swimming or st == Enum.HumanoidStateType.FallingDown or st == Enum.HumanoidStateType.Ragdoll then
                hum:ChangeState(Enum.HumanoidStateType.Running)
            end
            hum.PlatformStand = false
        end)
    end

    SetHold(root, true)

    local cur = root.Position
    if not IsValidVector3(cur) then
        SetHold(root, false)
        return
    end

    if cur.Y > 8 then
        S.LastSafePos = cur
    end

    local now = os.clock()
    if S.LastStuckCheck == 0 or not S.LastStuckPos then
        S.LastStuckCheck = now
        S.LastStuckPos = cur
    elseif now - S.LastStuckCheck >= 1.25 then
        local moved = (cur - S.LastStuckPos).Magnitude
        if moved < 6 then
            S.StuckTimer = S.StuckTimer + (now - S.LastStuckCheck)
        else
            S.StuckTimer = 0
        end
        S.LastStuckCheck = now
        S.LastStuckPos = cur
        if S.StuckTimer >= 2.2 then
            S.StuckTimer = 0
            local liftY = math.max(cur.Y + 24, S.SeaSafeY + 12)
            cur = Vector3.new(cur.X, liftY, cur.Z)
        end
    end

    local desiredGoal = SanitizeGoalPos(Move.Pos, cur) or Move.Pos
    local stepGoal = ComputeTransitPos(cur, desiredGoal)
    local delta = stepGoal - cur
    local dist = delta.Magnitude
    local step = math.max(Cfg.Speed, 20) * math.min(dt, 0.1)
    local newPos = stepGoal
    if dist > step and dist > 0 then
        newPos = cur + delta.Unit * step
    end

    local rot = root.CFrame.Rotation
    if Move.Face and IsValidVector3(Move.Face) and (Move.Face - newPos).Magnitude > 0.25 then
        rot = CFrame.lookAt(newPos, Move.Face).Rotation
    end

    local finalCF = CFrame.new(newPos) * rot
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
    local gyro = root:FindFirstChild("LuciferGyro")
    if gyro and gyro:IsA("BodyGyro") then
        gyro.CFrame = finalCF
    end
    root.CFrame = finalCF
end))

Track(RunService.Stepped:Connect(function()
    if not S.Running then return end
    if Move.Active and Cfg.NoClip then
        local char = LocalPlayer.Character
        if char then
            if S.LastChar ~= char then RefreshCharParts(char) end
            for _, p in ipairs(S.CharParts) do
                if p.Parent and p.CanCollide then p.CanCollide = false end
            end
        end
    end
end))

-- ════════════════════════════ MOB / COMBAT (SINGLE-TARGET LOCK, NO BRING) ════════════════════════════
local ATTACK_HEIGHT = 7.5
local ATTACK_RADIUS = 5.2
local ATTACK_DISTANCE = 18
local ATTACK_RANGE = 32

local function IsValidQuestMob(mob, expectedMobName)
    if not Alive(mob) then return false end
    if expectedMobName and mob.Name ~= expectedMobName then return false end
    local hum = GetHum(mob)
    local root = GetRoot(mob)
    if not hum or not root or hum.Health <= 0 or not IsValidVector3(root.Position) then
        return false
    end
    local maxHp = tonumber(hum.MaxHealth) or 0
    if maxHp <= 0 then return false end
    return true
end

local function ComputeStandPosition(mobRoot, fallbackPos, mobObj)
    if not mobRoot or not mobRoot.Parent or not IsValidVector3(mobRoot.Position) then
        return fallbackPos
    end
    local basePos = mobRoot.Position
    -- Dùng góc cố định theo object quái để đứng ổn định trên đầu/lưng quái, không xoay lắc loạn xạ
    local keyNum = 0
    if mobObj then
        local s = tostring(mobObj.Name or "mob")
        for i = 1, #s do keyNum = (keyNum * 37 + string.byte(s, i)) % 65535 end
    end
    local angle = ((keyNum % 360) / 360) * math.pi * 2
    local ox = math.cos(angle) * ATTACK_RADIUS
    local oz = math.sin(angle) * ATTACK_RADIUS
    local rawPos = Vector3.new(basePos.X + ox, basePos.Y + ATTACK_HEIGHT, basePos.Z + oz)
    return SanitizeGoalPos(rawPos, fallbackPos) or rawPos
end

local function FindNearestMob(name, fromPos, maxDist)
    local enemies = Workspace:FindFirstChild("Enemies")
    local container = enemies or Workspace
    local best, bestD = nil, maxDist or 5000
    for _, mob in ipairs(container:GetChildren()) do
        if (not name or mob.Name == name) and Alive(mob) then
            local r = GetRoot(mob)
            if r and IsValidVector3(r.Position) then
                local d = (r.Position - fromPos).Magnitude
                if d < bestD then
                    best, bestD = mob, d
                end
            end
        end
    end
    return best
end

local HitListBuf, HitDistBuf = {}, {}
local function GetHitTargets(root, range)
    table.clear(HitListBuf)
    table.clear(HitDistBuf)

    local locked = S.ClearingTiki and S.TikiClearTarget or S.Target
    if locked and Alive(locked) then
        local lr = GetRoot(locked)
        if lr and IsValidVector3(lr.Position) then
            local ld = (lr.Position - root.Position).Magnitude
            if ld <= range then
                HitListBuf[1] = locked
                HitDistBuf[locked] = ld
            end
        end
    end

    local enemies = Workspace:FindFirstChild("Enemies")
    if not enemies then return HitListBuf end
    local name = S.ClearingTiki and nil or S.QuestMob
    for _, mob in ipairs(enemies:GetChildren()) do
        if mob ~= locked and (not name or mob.Name == name) and Alive(mob) then
            local r = GetRoot(mob)
            if r and IsValidVector3(r.Position) then
                local d = (r.Position - root.Position).Magnitude
                if d <= range then
                    HitListBuf[#HitListBuf + 1] = mob
                    HitDistBuf[mob] = d
                end
            end
        end
    end
    if #HitListBuf > 2 then
        table.sort(HitListBuf, function(a, b)
            if a == locked then return true end
            if b == locked then return false end
            return HitDistBuf[a] < HitDistBuf[b]
        end)
    end
    for i = #HitListBuf, 6, -1 do HitListBuf[i] = nil end
    return HitListBuf
end

-- ── Hook gói đánh thật của game (Delta X / Arceus X compatible) ──
local Cap = env.LuciferBFCap
if not Cap then
    Cap = { on = false, installed = false, hookOk = nil, hit = nil, atk = nil, hitAt = 0, atkAt = 0 }
    env.LuciferBFCap = Cap
end
Cap.RegisterHit, Cap.RegisterAttack = RegisterHit, RegisterAttack
Cap.hit, Cap.atk, Cap.hitAt, Cap.atkAt = nil, nil, 0, 0

local function GetHookMetaMethod()
    return hookmetamethod or (hookfunc and hookfunction and nil)
end

local function GetNamecallMethodSafe()
    if type(getnamecallmethod) == "function" then return getnamecallmethod() end
    if type(get_namecall_method) == "function" then return get_namecall_method() end
    return nil
end

local function CheckCallerSafe()
    if type(checkcaller) == "function" then
        local ok, res = pcall(checkcaller)
        if ok then return res end
    end
    return false
end

local function WrapClosureSafe(fn)
    local wrap = newcclosure or new_c_closure
    if type(wrap) == "function" then
        local ok, wrapped = pcall(wrap, fn)
        if ok and type(wrapped) == "function" then return wrapped end
    end
    return fn
end

local function InstallHook()
    if Cap.installed then return end
    local hmeta = GetHookMetaMethod()
    if type(hmeta) ~= "function" then
        Cap.hookOk = false
        return
    end
    local ok = pcall(function()
        local old
        local function handler(self, ...)
            local method = GetNamecallMethodSafe()
            if Cap.on and method == "FireServer" and (self == Cap.RegisterHit or self == Cap.RegisterAttack) then
                if not CheckCallerSafe() then
                    if self == Cap.RegisterHit then
                        Cap.hit = table.pack(...)
                        Cap.hitAt = os.clock()
                    else
                        Cap.atk = table.pack(...)
                        Cap.atkAt = os.clock()
                    end
                end
            end
            return old(self, ...)
        end
        old = hmeta(game, "__namecall", WrapClosureSafe(handler))
    end)
    Cap.installed = ok
    Cap.hookOk = ok
end

local function DescribeArg(v)
    local t = typeof(v)
    if t == "Instance" then return v.ClassName .. ":" .. v.Name end
    if t == "table" then return "table(" .. #v .. ")" end
    if t == "string" then return "str(" .. #v .. ")" end
    return t
end

local CapDescBuf = {}
local function CapSummary()
    local cap = Cap.hit
    if not cap then return "—" end
    table.clear(CapDescBuf)
    for i = 1, cap.n do CapDescBuf[i] = DescribeArg(cap[i]) end
    return table.concat(CapDescBuf, " | ")
end

local function HookLine()
    if not Cfg.CaptureHook then return "Hook: tắt (tự đánh Net trực tiếp)" end
    if Cap.hookOk == false then return "Hook: không khả dụng trên " .. EXEC_NAME .. " (tự đánh Net trực tiếp)" end
    if Cap.hit then
        return string.format("Gói thật (%.0fs trước): %s", os.clock() - Cap.hitAt, CapSummary())
    end
    return "Hook: đang tự đánh trực tiếp (tự học thêm nếu có gói thật)"
end

-- ── Vũ khí ──
local WEAPON_VN = { Melee = "Võ", Sword = "Kiếm", Gun = "Súng", ["Blox Fruit"] = "Trái" }

local function WeaponMatches(tool, wtype)
    local tip = tool.ToolTip
    if wtype == "Melee" then return tip == "Melee" or tool.Name == "Combat" end
    if wtype == "Blox Fruit" then
        return tip == "Blox Fruit" and not string.find(tool.Name, "Fruit", 1, true) and not tool:FindFirstChild("EatRemote")
    end
    return tip == wtype
end

local function FindWeapon(wtype)
    local char = LocalPlayer.Character
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    if char then
        for _, t in ipairs(char:GetChildren()) do
            if t:IsA("Tool") and WeaponMatches(t, wtype) then return t end
        end
    end
    if bp then
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") and WeaponMatches(t, wtype) then return t end
        end
    end
    return nil
end

local function FindAnyUsableTool()
    local char = LocalPlayer.Character
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    if char then
        for _, t in ipairs(char:GetChildren()) do
            if t:IsA("Tool") and not IsPhysicalFruit(t) then return t end
        end
    end
    if bp then
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") and not IsPhysicalFruit(t) then return t end
        end
    end
    return nil
end

local function EnsureWeapon()
    local char = LocalPlayer.Character
    local hum = GetHum(char)
    if not char or not hum or hum.Health <= 0 then
        S.LastToolInst = nil
        return nil
    end
    local want = Cfg.Weapon
    local tool = FindWeapon(want)
    local fallback = false
    if not tool then
        for _, w in ipairs({ "Melee", "Sword", "Gun", "Blox Fruit" }) do
            if w ~= want then
                tool = FindWeapon(w)
                if tool then
                    fallback = true
                    break
                end
            end
        end
    end
    if not tool then
        tool = FindAnyUsableTool()
        if tool then fallback = true end
    end
    if not tool then
        S.WeaponMissing = true
        S.LastToolInst = nil
        S.EquipNote = "Không có vũ khí nào để equip"
        return nil
    end
    S.WeaponMissing = fallback
    S.EquipNote = fallback and ("Thiếu " .. (WEAPON_VN[want] or want) .. " → đang dùng " .. tool.Name) or ""

    if tool.Parent ~= char then
        S.LastToolInst = nil
        if os.clock() - S.LastEquip > 0.16 then
            S.LastEquip = os.clock()
            pcall(function() hum:EquipTool(tool) end)
        end
        S.EquipNote = "Đang equip " .. tool.Name
        return nil
    end

    if S.LastToolInst ~= tool then
        S.LastToolInst = tool
        S.ToolReadyAt = os.clock() + 0.06
    end
    return tool
end

local function UpdateHaki()
    if not Cfg.Haki then return end
    local char = LocalPlayer.Character
    if not char or char:FindFirstChild("HasBuso") then return end
    if os.clock() - S.LastHaki < 3 then return end
    S.LastHaki = os.clock()
    Invoke("Buso")
end

-- ── Skill Z/X/C/V ──
local SkillKeys = { "Z", "X", "C", "V" }
local SkillCD = { Z = 3.5, X = 4.5, C = 5.5, V = 6.5 }

local function IsSlotCoolingDown(slot)
    local cooling = false
    pcall(function()
        if slot:GetAttribute("Cooldown") == true or slot:GetAttribute("OnCooldown") == true then
            cooling = true
        end
    end)
    if cooling then return true end
    for _, d in ipairs(slot:GetDescendants()) do
        if d:IsA("GuiObject") then
            local lname = string.lower(d.Name)
            local isCdNode = (lname == "cooldown" or lname == "oncooldown" or lname == "cd"
                or string.find(lname, "cooldown", 1, true) or string.find(lname, "oncooldown", 1, true))
                and not string.find(lname, "icon", 1, true)
                and not string.find(lname, "key", 1, true)
                and not string.find(lname, "title", 1, true)
                and not string.find(lname, "label", 1, true)
            if isCdNode and IsGuiVisible(d, slot) then
                if d:IsA("TextLabel") then
                    local txt = tostring(d.Text or "")
                    local num = tonumber(string.match(txt, "%d+%.?%d*"))
                    if num and num > 0 then
                        cooling = true
                        break
                    end
                elseif d:IsA("Frame") or d:IsA("ImageLabel") then
                    if d.Size.X.Scale > 0.08 or d.Size.Y.Scale > 0.08 or d.Size.X.Offset > 4 or d.Size.Y.Offset > 4 then
                        cooling = true
                        break
                    end
                end
            end
        end
    end
    return cooling
end

local function SkillAvailable(tool, key)
    if not tool or not tool.Parent then return false end
    local gui = LocalPlayer:FindFirstChild("PlayerGui")
    local main = gui and gui:FindFirstChild("Main")
    local skills = main and main:FindFirstChild("Skills")
    if not skills then return true end
    local holder = skills:FindFirstChild(tool.Name)
    if not holder then
        for _, child in ipairs(skills:GetChildren()) do
            if string.find(string.lower(child.Name), string.lower(tool.Name), 1, true) then
                holder = child
                break
            end
        end
    end
    local slot = holder and holder:FindFirstChild(key)
    if not slot then return false end
    local ok, visible = pcall(function() return IsGuiVisible(slot, skills) end)
    if not (ok and visible ~= false) then return false end
    if IsSlotCoolingDown(slot) then return false end
    return true
end

local function PressKey(name)
    if not S.Running then return end
    local keyCode = Enum.KeyCode[name]
    if not keyCode then return end
    task.spawn(function()
        if not S.Running then return end
        if VIM and type(VIM.SendKeyEvent) == "function" then
            local ok = pcall(function()
                VIM:SendKeyEvent(true, keyCode, false, game)
                task.wait(0.05)
                if S.Running then VIM:SendKeyEvent(false, keyCode, false, game) end
            end)
            if ok then return end
        end
        pcall(function()
            if keypress then keypress(keyCode) end
            task.wait(0.05)
            if keyrelease then keyrelease(keyCode) end
        end)
    end)
end

local function FruitClick(tool, aimPos, root)
    if not (tool and aimPos and root and root.Parent) then return end
    local rem = tool:FindFirstChild("LeftClickRemote")
    if not rem or not (rem:IsA("RemoteEvent") or rem:IsA("RemoteFunction")) then return end
    local delta = aimPos - root.Position
    local dist = delta.Magnitude
    if dist > 0.1 and dist <= 250 and dist == dist then
        local dir = delta / dist
        if rem:IsA("RemoteEvent") then
            pcall(function() rem:FireServer(dir, 1) end)
        else
            pcall(function() rem:InvokeServer(dir, 1) end)
        end
    end
end

-- ══════════════════════════════════════════════════════════════════════════════
-- ── HỆ THỐNG TẤN CÔNG CHUẨN BLOX FRUITS ──
-- ══════════════════════════════════════════════════════════════════════════════
local function PickPart(mob, preferName)
    if preferName and mob:FindFirstChild(preferName) then
        return mob:FindFirstChild(preferName)
    end
    return mob:FindFirstChild("RightLowerLeg")
        or mob:FindFirstChild("LeftLowerLeg")
        or mob:FindFirstChild("UpperTorso")
        or mob:FindFirstChild("Torso")
        or mob:FindFirstChild("HumanoidRootPart")
        or mob:FindFirstChild("Head")
        or GetRoot(mob)
end

local function ComputeHitToken()
    S.HitSeq = (S.HitSeq + 1) % 65535
    local uid = math.abs(tonumber(LocalPlayer.UserId) or 123456)
    local seedNum = 0
    if NetSeedVal and NetSeedVal.Parent then
        local sv = NetSeedVal.Value
        if type(sv) == "number" then
            seedNum = math.floor(sv)
        elseif type(sv) == "string" then
            for i = 1, math.min(#sv, 12) do
                seedNum = (seedNum * 31 + string.byte(sv, i)) % 2147483647
            end
        end
    end
    local tickPart = math.floor(os.clock() * 1000) % 65535
    local raw = (uid % 65535) * 65536 + ((seedNum + tickPart + S.HitSeq) % 65535)
    return string.format("%08x", math.abs(raw) % 0xFFFFFFFF)
end

local function GameSender()
    if S.GameFnChecked then return S.GameFnCached end
    S.GameFnChecked = true
    local ok, fn = pcall(function()
        local getREnv = getrenv or get_renv
        if type(getREnv) ~= "function" then return nil end
        local renv = getREnv()
        return renv and renv._G and renv._G.SendHitsToServer
    end)
    if ok and type(fn) == "function" then
        S.GameFnCached = fn
    else
        S.GameFnCached = nil
    end
    return S.GameFnCached
end

local NetPairsBuf = {}
local function BuildHitPairs(targets, preferName)
    table.clear(NetPairsBuf)
    for _, mob in ipairs(targets) do
        if Alive(mob) then
            local part = PickPart(mob, preferName)
            if part and part:IsA("BasePart") then
                NetPairsBuf[#NetPairsBuf + 1] = { mob, part }
            end
        end
    end
    return NetPairsBuf
end

local function FireRegisterAttack()
    if not RegisterAttack then return false end
    local capAtk = Cap.atk
    if Cap.on and capAtk and (os.clock() - Cap.atkAt) <= 15 and capAtk.n > 0 then
        local ok = pcall(function()
            RegisterAttack:FireServer(table.unpack(capAtk, 1, capAtk.n))
        end)
        if ok then return true end
    end
    local ok = pcall(function() RegisterAttack:FireServer(0.4) end)
    if not ok then
        ok = pcall(function() RegisterAttack:FireServer(0) end)
    end
    if not ok then
        ok = pcall(function() RegisterAttack:FireServer() end)
    end
    return ok
end

local function FireBloxNet(targets)
    if not RegisterHit then return false end
    local pairsList = BuildHitPairs(targets)
    if #pairsList == 0 then return false end

    FireRegisterAttack()

    local primaryPart = pairsList[1][2]
    local token = ComputeHitToken()

    local ok4 = pcall(function()
        RegisterHit:FireServer(primaryPart, pairsList, nil, token)
    end)
    if ok4 then return true end

    local ok2 = pcall(function()
        RegisterHit:FireServer(primaryPart, pairsList)
    end)
    return ok2
end

local function NetReplay(targets)
    local cap = Cap.hit
    if not cap or not RegisterHit or (os.clock() - Cap.hitAt) > 15 then return false end
    FireRegisterAttack()
    local pname = (typeof(cap[1]) == "Instance") and cap[1].Name or nil
    local pairsList = BuildHitPairs(targets, pname)
    if #pairsList == 0 then return false end

    local sample = cap[2]
    if type(sample) == "table" then
        local isPairs = (type(sample[1]) == "table")
        local payload = {}
        for i, entry in ipairs(pairsList) do
            payload[i] = isPairs and entry or entry[2]
        end
        local totalArgs = math.max(cap.n, 2)
        local args = table.pack(table.unpack(cap, 1, totalArgs))
        args[1] = pairsList[1][2]
        args[2] = payload
        return pcall(function()
            RegisterHit:FireServer(table.unpack(args, 1, totalArgs))
        end)
    else
        local sent = 0
        for _, entry in ipairs(pairsList) do
            local totalArgs = math.max(cap.n, 2)
            local args = table.pack(table.unpack(cap, 1, totalArgs))
            args[1] = entry[2]
            if type(args[2]) == "table" then args[2] = {} end
            pcall(function()
                RegisterHit:FireServer(table.unpack(args, 1, totalArgs))
            end)
            sent = sent + 1
        end
        return sent > 0
    end
end

local function NetGameFn(targets)
    local fn = GameSender()
    if not fn then return false end
    local pairsList = BuildHitPairs(targets)
    if #pairsList == 0 then return false end
    FireRegisterAttack()
    local ok = pcall(fn, pairsList[1][2], pairsList)
    if not ok then
        S.GameFnCached = nil
    end
    return ok
end

local function TriggerCombatController(targets)
    local cc = FindCombatController()
    if not cc then return false end
    local hitOk = false
    pcall(function()
        if type(cc.attack) == "function" then
            cc:attack()
            hitOk = true
        end
    end)
    if RegisterHit and #targets > 0 then
        FireBloxNet(targets)
    end
    return hitOk
end

local function AutoNetStrike(targets)
    if Cap.hit ~= nil and (os.clock() - Cap.hitAt) <= 15 then
        if NetReplay(targets) then return true end
    end
    if GameSender() ~= nil then
        if NetGameFn(targets) then return true end
    end
    if FireBloxNet(targets) then return true end
    return TriggerCombatController(targets)
end

-- ── Phát hiện sát thương ──
local HpTrack = setmetatable({}, { __mode = "k" })
local function CheckDamage(targets)
    for _, mob in ipairs(targets) do
        local h = GetHum(mob)
        if h then
            local prev = HpTrack[mob]
            if prev and h.Health < prev - 0.01 then
                S.LastDamageAt = os.clock()
                S.ProfStat[S.ProfName] = "✓"
            end
            HpTrack[mob] = h.Health
        end
    end
end

local PROFILE_TIME = 2.8

local AtkProfiles = {
    { name = "BloxNet", net = true },
    { name = "GameFn", gamefn = true },
    { name = "Controller", ctrl = true },
}

local function ProfileAvailable(p)
    if p.net then return Cfg.FastAttack and (RegisterAttack ~= nil or RegisterHit ~= nil) end
    if p.gamefn then return Cfg.FastAttack and GameSender() ~= nil end
    if p.ctrl then return FindCombatController() ~= nil end
    return true
end

local ActiveProfBuf = {}
local function ActiveProfiles()
    table.clear(ActiveProfBuf)
    for _, p in ipairs(AtkProfiles) do
        if ProfileAvailable(p) then ActiveProfBuf[#ActiveProfBuf + 1] = p end
    end
    if #ActiveProfBuf == 0 then
        ActiveProfBuf[1] = AtkProfiles[#AtkProfiles]
    end
    return ActiveProfBuf
end

local function CurrentProfile(profiles)
    for _, p in ipairs(profiles) do
        if p.name == S.ProfName then return p end
    end
    S.ProfName = profiles[1].name
    S.ProfileSince = os.clock()
    return profiles[1]
end

local function RotateProfile(profiles)
    if S.ProfStat[S.ProfName] ~= "✓" then S.ProfStat[S.ProfName] = "✗" end
    local idx = 1
    for i, p in ipairs(profiles) do
        if p.name == S.ProfName then
            idx = i
            break
        end
    end
    local nextIdx = idx % #profiles + 1
    if nextIdx == 1 then table.clear(S.ProfStat) end
    S.ProfName = profiles[nextIdx].name
    S.ProfileSince = os.clock()
    S.LastDamageAt = os.clock()
end

local ATTACK_DELAY = 0.08
Loop(ATTACK_DELAY, function()
    if not S.Running then return end
    if not (Cfg.AutoFarm and S.Attacking) or S.Paused then
        S.WasAttacking = false
        return
    end
    local char = LocalPlayer.Character
    local root = GetRoot(char)
    local hum = GetHum(char)
    if not root or not hum or hum.Health <= 0 then
        S.WasAttacking = false
        return
    end

    if not (RegisterAttack and RegisterHit) and (os.clock() - S.LastNetRefresh > 3) then
        S.LastNetRefresh = os.clock()
        RefreshNetRemotes()
        Cap.RegisterHit, Cap.RegisterAttack = RegisterHit, RegisterAttack
    end

    local tool = EnsureWeapon()
    if not tool then
        S.AtkNote = S.EquipNote ~= "" and S.EquipNote or "Chưa có vũ khí"
        return
    end

    local targets = GetHitTargets(root, ATTACK_RANGE)
    if #targets == 0 then
        S.WasAttacking = false
        S.AtkNote = "Đang áp sát " .. tostring(S.ClearingTiki and "kẻ địch Tiki" or S.QuestMob)
        return
    end

    local first = targets[1]
    local h = GetHum(first)
    local fr = GetRoot(first)
    if not h or h.Health <= 0 or not fr then
        S.WasAttacking = false
        return
    end

    local now = os.clock()
    local profiles = ActiveProfiles()
    if not S.WasAttacking then
        S.WasAttacking = true
        S.LastDamageAt = now
        S.ProfileSince = now
        S.ProfName = profiles[1].name
    end

    if Cap.hitAt > S.LastCapSeen then
        S.LastCapSeen = Cap.hitAt
        if not S.CapPrinted then
            S.CapPrinted = true
            print("[Lucifer] Gói RegisterHit thật: " .. CapSummary())
            Toast("Đã đồng bộ gói đánh chuẩn của game")
        end
    end

    if (now - S.LastDamageAt > PROFILE_TIME) and (now - S.ProfileSince > PROFILE_TIME) then
        RotateProfile(profiles)
    end
    local prof = CurrentProfile(profiles)

    local aimPos = fr.Position
    if IsValidVector3(aimPos) then
        pcall(function()
            local curPos = root.Position
            local lookTarget = Vector3.new(aimPos.X, curPos.Y, aimPos.Z)
            if (lookTarget - curPos).Magnitude > 0.25 then
                local targetCF = CFrame.lookAt(curPos, lookTarget)
                root.CFrame = root.CFrame:Lerp(targetCF, 0.45)
            end
        end)
        if (Cfg.Weapon == "Gun" or Cfg.Weapon == "Blox Fruit") then
            local c = Cam()
            if c then
                local _, onScreen = c:WorldToViewportPoint(aimPos)
                if not onScreen then
                    c.CFrame = c.CFrame:Lerp(CFrame.lookAt(c.CFrame.Position, aimPos), 0.35)
                end
            end
        end
    end

    -- 1. Kích hoạt Tool (bắt buộc để server nhận diện player đang vung vũ khí)
    if tool.Parent == char and now >= S.ToolReadyAt and (now - S.LastActivateAt >= 0.07) then
        S.LastActivateAt = now
        pcall(function() tool:Activate() end)
    end
    if tool.ToolTip == "Blox Fruit" then FruitClick(tool, aimPos, root) end

    -- 2. Gửi gói đánh qua Net / Controller tùy chế độ
    if Cfg.FastAttack then
        if prof.net then
            AutoNetStrike(targets)
        elseif prof.gamefn then
            if not NetGameFn(targets) then FireBloxNet(targets) end
        elseif prof.ctrl then
            TriggerCombatController(targets)
        end
    end

    if Cfg.Weapon == "Blox Fruit" and Cfg.UseSkills then
        for _, key in ipairs(SkillKeys) do
            if (S.SkillNext[key] or 0) <= now and SkillAvailable(tool, key) then
                S.SkillNext[key] = now + SkillCD[key]
                PressKey(key)
                break
            end
        end
    end

    CheckDamage(targets)
    local hp = math.floor(h.Health)
    local maxhp = math.floor(h.MaxHealth)
    S.LastDist = (root.Position - fr.Position).Magnitude
    S.AtkNote = string.format("[%s] %s HP %d/%d", prof.name, first.Name, hp, maxhp)
end)

local DiagLinesBuf, DiagStatBuf = {}, {}
Loop(0.4, function()
    if not S.Running then return end
    if not Cfg.AutoFarm then
        S.AtkDetail = ""
        return
    end
    table.clear(DiagLinesBuf)
    if S.WasAttacking then
        local since = os.clock() - S.LastDamageAt
        local dmg = (since < 1.8) and "Dame: máu quái ĐANG GIẢM ✓" or string.format("Dame: đang dò nhịp (%.1fs)", since)
        DiagLinesBuf[#DiagLinesBuf + 1] = string.format("%s • cách quái %.1fm", dmg, S.LastDist)
        table.clear(DiagStatBuf)
        for _, p in ipairs(ActiveProfiles()) do DiagStatBuf[#DiagStatBuf + 1] = p.name .. (S.ProfStat[p.name] or "") end
        DiagLinesBuf[#DiagLinesBuf + 1] = "Cách đánh: " .. table.concat(DiagStatBuf, " ")
    end
    DiagLinesBuf[#DiagLinesBuf + 1] = HookLine()
    DiagLinesBuf[#DiagLinesBuf + 1] = "Net: Attack " .. (RegisterAttack and "✓" or "✗") .. " Hit " .. (RegisterHit and "✓" or "✗") .. " • " .. #NetNames .. " remote"
    S.AtkDetail = table.concat(DiagLinesBuf, "\n")
end)

local SafeRootsBuf = {}
Loop(3, function()
    if not S.Running then return end
    if not Cfg.AutoFarm then
        S.InSafeZone = false
        return
    end
    local gui = LocalPlayer:FindFirstChild("PlayerGui")
    local main = gui and gui:FindFirstChild("Main")
    if not main then
        S.InSafeZone = false
        return
    end
    table.clear(SafeRootsBuf)
    for _, name in ipairs({ "SafeZone", "SafeZoneFrame", "Banner", "Notification", "Top" }) do
        local sub = main:FindFirstChild(name)
        if sub then SafeRootsBuf[#SafeRootsBuf + 1] = sub end
    end
    local searchList = (#SafeRootsBuf > 0) and SafeRootsBuf or { main }
    local found = false
    for _, container in ipairs(searchList) do
        for _, d in ipairs(container:GetDescendants()) do
            if d:IsA("TextLabel") and d.Text ~= "" then
                local ltxt = string.lower(d.Text)
                if string.find(ltxt, "safe zone", 1, true) or string.find(ltxt, "an toàn", 1, true) then
                    if IsGuiVisible(d, container.Parent) then
                        found = true
                        break
                    end
                end
            end
        end
        if found then break end
    end
    S.InSafeZone = found
end)

-- ════════════════════════════ AUTO FARM LEVEL ════════════════════════════
local QUEST_FAIL_COOLDOWN = 3.5
local QUEST_START_DIST = 14

local function StopFarm(syncUI)
    S.FarmOn = false
    S.Attacking = false
    S.WasAttacking = false
    S.ClearingTiki = false
    S.TikiClearTarget = nil
    S.Target = nil
    S.Anchor = nil
    S.AnchorMob = nil
    S.QuestMob = nil
    S.QuestProgress = ""
    S.AtkNote = ""
    S.EquipNote = ""
    S.QuestInfo = "Chưa bật Auto Farm"
    Cap.on = false
    S.ProfName, S.AtkDetail = "BloxNet", ""
    table.clear(S.ProfStat)
    if not S.Paused then
        ClearMove()
        SetStatus("Tắt")
    end
    if syncUI then
        Cfg.AutoFarm = false
        pcall(SyncAutoFarmUI, false)
    end
end

local function GoTo(pos)
    if not S.Running or S.Paused or not IsValidVector3(pos) then return end
    local root = GetRoot(LocalPlayer.Character)
    local curPos = root and root.Position
    local safePos = SanitizeGoalPos(pos, curPos)
    if not safePos then return end
    if Move.Pos and IsValidVector3(Move.Pos) and (Move.Pos - safePos).Magnitude > 40 then
        S.StuckTimer = 0
        S.LastStuckCheck = 0
        S.LastStuckPos = nil
    end
    Move.Pos = safePos
    Move.Active = true
end

local SUB_PORT_01_POS = Vector3.new(-16269.41, 23.98, 1371.66)
local function IsSubmergedTarget(q, pos)
    if q and type(q.Quest) == "string" and string.find(q.Quest, "Submerged", 1, true) then
        return true
    end
    if pos and IsValidVector3(pos) and pos.Y < -1500 then
        return true
    end
    return false
end

local function FindSubmarineWorker()
    local bestPart, bestModel, bestD = nil, nil, math.huge
    local function scanContainer(container)
        if not container then return end
        for _, inst in ipairs(container:GetDescendants()) do
            if inst:IsA("Model") then
                local lname = string.lower(inst.Name)
                if string.find(lname, "submarine", 1, true) or string.find(lname, "sub worker", 1, true) or string.find(lname, "công nhân tàu ngầm", 1, true) then
                    local part = GetRoot(inst) or inst:FindFirstChildWhichIsA("BasePart")
                    if part and IsValidVector3(part.Position) and part.Position.Y > -500 then
                        local d = (part.Position - SUB_PORT_01_POS).Magnitude
                        if d < bestD then
                            bestPart, bestModel, bestD = part, inst, d
                        end
                    end
                end
            end
        end
    end
    scanContainer(Workspace:FindFirstChild("NPCs"))
    if not bestPart then
        local map = Workspace:FindFirstChild("Map")
        scanContainer(map and map:FindFirstChild("TikiOutpost"))
    end
    return bestPart, bestModel
end

local function TriggerPromptSafe(prompt)
    local firePrompt = fireproximityprompt or fire_proximity_prompt
    if type(firePrompt) == "function" then
        local ok = pcall(firePrompt, prompt)
        if ok then return true end
    end
    pcall(function()
        prompt:InputHoldBegin()
        task.wait(0.05)
        prompt:InputHoldEnd()
    end)
    return true
end

local function TriggerClickSafe(cd)
    local fireClick = fireclickdetector or fire_click_detector
    if type(fireClick) == "function" then
        pcall(fireClick, cd)
    end
end

local function TriggerBtnSafe(btn)
    local fireSig = firesignal or fire_signal
    if type(fireSig) == "function" then
        pcall(fireSig, btn.Activated)
    end
end

local function ClickSubmarineConfirmGui()
    local gui = LocalPlayer:FindFirstChild("PlayerGui")
    if not gui then return false end
    local clicked = false
    for _, d in ipairs(gui:GetDescendants()) do
        if d:IsA("TextButton") and IsGuiVisible(d, gui) then
            local rawTxt = tostring(d.Text or "")
            local t = string.lower(rawTxt)
            local isOption = (t == "có" or string.find(t, "yes", 1, true) or string.find(t, "travel", 1, true)
                or string.find(t, "submerged", 1, true) or string.find(t, "đồng ý", 1, true))
                and not string.find(t, "bỏ qua", 1, true) and not string.find(t, "no", 1, true) and not string.find(t, "cancel", 1, true)
            if isOption then
                TriggerBtnSafe(d)
                pcall(function()
                    if d.MouseButton1Click then
                        local fs = firesignal or fire_signal
                        if type(fs) == "function" then fs(d.MouseButton1Click) end
                    end
                end)
                clicked = true
            end
        end
    end
    return clicked
end

local function InteractSubmarineWorker(npcModel, npcPos)
    if ClickSubmarineConfirmGui() then
        return true
    end

    if npcModel then
        for _, d in ipairs(npcModel:GetDescendants()) do
            if d:IsA("ProximityPrompt") then
                TriggerPromptSafe(d)
            elseif d:IsA("ClickDetector") then
                TriggerClickSafe(d)
            end
        end
    end

    Invoke("SubmarineWorker", "Travel")
    Invoke("SubmarineWorker")
    Invoke("SubmergedIsland", "Travel")
    Invoke("TravelSubmerged")
    Invoke("Submarine", "SubmergedIsland")
    if npcPos and IsValidVector3(npcPos) then
        Invoke("requestEntrance", npcPos)
    end
    return false
end

local function EnsureSubmergedIsland(root, q, destPos)
    if WORLD ~= 3 then return false end
    if not IsSubmergedTarget(q, destPos) then
        S.ClearingTiki = false
        S.TikiClearTarget = nil
        S.SubmarineTries = 0
        return false
    end
    if root.Position.Y < -1500 then
        S.ClearingTiki = false
        S.TikiClearTarget = nil
        S.SubmarineTries = 0
        S.SubmarineBypassUntil = 0
        return false
    end

    local now = os.clock()
    if now < S.SubmarineBypassUntil then
        return false
    end

    if QuestState(q) == "ok" and FindNearestMob(q.Mob, root.Position, 350) then
        return false
    end

    if (root.Position - SUB_PORT_01_POS).Magnitude > 10000 and now - S.LastEntrance > 8 then
        S.LastEntrance = now
        S.Attacking = false
        S.WasAttacking = false
        SetStatus("Đang dịch chuyển tới Tiki Outpost (SUB PORT 01)...")
        Invoke("requestEntrance", SUB_PORT_01_POS)
        return true
    end

    local npcPart, npcModel = FindSubmarineWorker()
    local targetNpcPos = (npcPart and npcPart.Position) or S.SubmarineNpcPos or SUB_PORT_01_POS
    if npcPart and IsValidVector3(npcPart.Position) then
        S.SubmarineNpcPos = npcPart.Position
    end

    S.Attacking = false
    S.WasAttacking = false
    S.Target = nil
    S.Anchor = nil
    S.AnchorMob = nil

    local goal = SanitizeGoalPos(targetNpcPos + Vector3.new(0, 2.5, 0), root.Position) or (targetNpcPos + Vector3.new(0, 2.5, 0))
    GoTo(goal)
    Move.Face = targetNpcPos
    local dist = (root.Position - targetNpcPos).Magnitude
    SetStatus(string.format("Tới Công nhân Tàu Ngầm (SUB PORT 01) • %dm", math.floor(dist)))
    S.AtkNote = "Tìm Submarine Worker ở Tiki Outpost để xuống Đảo Chìm"

    if dist <= 18 and now - S.LastSubmarine > 2.2 then
        S.LastSubmarine = now
        S.SubmarineTries = S.SubmarineTries + 1
        SetStatus("Đang tương tác với Công nhân Tàu Ngầm...")
        InteractSubmarineWorker(npcModel, targetNpcPos)
        if S.SubmarineTries >= 3 then
            S.SubmarineTries = 0
            S.SubmarineBypassUntil = now + 10
            ClearMove()
            return false
        end
    end
    return true
end

local function FarEntrance(root, pos, q)
    if not S.Running or S.Paused or not IsValidVector3(pos) then return false end
    if EnsureSubmergedIsland(root, q, pos) then
        return true
    end
    if q.E and IsValidVector3(q.E) and (root.Position - pos).Magnitude > 10000 and os.clock() - S.LastEntrance > 6 then
        S.LastEntrance = os.clock()
        S.Attacking = false
        S.WasAttacking = false
        SetStatus("Đang dịch chuyển tới đảo...")
        Invoke("requestEntrance", q.E)
        return true
    end
    return false
end

local function FarmTick()
    if not S.Running then return end
    if S.Paused then return end
    if not Cfg.AutoFarm then
        if S.FarmOn then StopFarm(false) end
        return
    end
    S.FarmOn = true
    Cap.on = Cfg.CaptureHook
    if Cfg.CaptureHook and Cap.hookOk == nil then InstallHook() end

    local char = LocalPlayer.Character
    local root, hum = GetRoot(char), GetHum(char)
    if not root or not hum or hum.Health <= 0 then
        S.Attacking = false
        S.WasAttacking = false
        S.ClearingTiki = false
        S.TikiClearTarget = nil
        S.Target = nil
        S.Anchor = nil
        S.AnchorMob = nil
        ClearMove()
        SetStatus("Đang hồi sinh...")
        return
    end

    local lv = GetLevel()
    local want = SeaForLevel(lv)
    if want ~= WORLD and Cfg.AutoSea then
        S.Attacking = false
        S.WasAttacking = false
        if os.clock() - S.LastTravel > 25 then
            S.LastTravel = os.clock()
            SetStatus("Lv " .. lv .. " → qua Sea " .. want .. "...")
            Invoke(SeaRemote[want])
        end
        return
    end

    local q = PickQuest(lv)
    if not q then
        S.Attacking = false
        SetStatus("Không có quest cho Sea này")
        return
    end
    if lv < q.Min then
        S.Attacking = false
        S.WasAttacking = false
        S.AtkNote = "Level chưa đủ cho quest đầu của Sea " .. WORLD
        SetStatus("Lv " .. tostring(lv) .. " chưa đủ (cần Lv " .. q.Min .. ") — bật 'Tự qua Sea theo level'")
        return
    end

    if S.QuestMob ~= q.Mob then
        S.QuestMob = q.Mob
        S.Target = nil
        S.Anchor = nil
        S.AnchorMob = nil
    end

    EnsureWeapon()
    UpdateHaki()

    if S.QuestFail > 0 and (os.clock() - S.QuestFailAt > QUEST_FAIL_COOLDOWN) then
        S.QuestFail = 0
    end

    local state = QuestState(q)
    local progTag = (S.QuestProgress ~= "") and (" [" .. S.QuestProgress .. "]") or ""
    S.QuestInfo = string.format("Sea %d • Lv %s • %s (%s-%s)%s", WORLD, tostring(lv), q.Mob, tostring(q.Min), q.Max >= 99999 and "∞" or tostring(q.Max), progTag)

    if state == "other" then
        S.Attacking = false
        S.WasAttacking = false
        S.Target = nil
        S.Anchor = nil
        S.AnchorMob = nil
        Move.Face = nil
        if os.clock() - S.LastAbandon > 2 then
            S.LastAbandon = os.clock()
            Invoke("AbandonQuest")
            S.QuestKey = nil
            S.QuestProgress = ""
        end
        return
    end

    if state == "none" and S.QuestFail < 4 then
        S.Attacking = false
        S.WasAttacking = false
        S.Target = nil
        S.Anchor = nil
        S.AnchorMob = nil
        if not (os.clock() < S.SubmarineBypassUntil and IsSubmergedTarget(q, q.CQ)) and FarEntrance(root, q.CQ, q) then return end

        local npcGoal = q.CQ + Vector3.new(0, 2.5, 0)
        GoTo(npcGoal)
        Move.Face = q.CQ
        SetStatus("Quay lại nhận quest: " .. q.Quest)
        S.AtkNote = "Đang bay tới NPC nhận quest " .. q.Quest

        local distToNpc = (root.Position - q.CQ).Magnitude
        if distToNpc <= QUEST_START_DIST and os.clock() - S.LastQuest > 1.4 then
            if QuestState(q) == "none" then
                S.LastQuest = os.clock()
                Invoke("StartQuest", q.Quest, q.Lv)
                S.QuestFail = S.QuestFail + 1
                S.QuestFailAt = os.clock()
            end
        end
        return
    end
    if state == "ok" then S.QuestFail = 0 end

    -- Giữ chặt 1 mục tiêu duy nhất cho tới khi chết/mất thật sự; chỉ đổi khi mục tiêu hiện tại không còn sống
    local target = S.Target
    if target and not IsValidQuestMob(target, q.Mob) then
        target = nil
        S.Target = nil
        S.Anchor = nil
        S.AnchorMob = nil
    end
    if not target then
        target = FindNearestMob(q.Mob, root.Position, 5000)
        S.Target = target
    end

    if target then
        local tr = GetRoot(target)
        local th = GetHum(target)
        if not tr or not th or th.Health <= 0 or not IsValidVector3(tr.Position) then
            S.Target = nil
            S.Anchor = nil
            S.AnchorMob = nil
            S.Attacking = false
            return
        end

        S.Anchor = tr.Position
        S.AnchorMob = q.Mob

        if not (os.clock() < S.SubmarineBypassUntil and IsSubmergedTarget(q, tr.Position)) and FarEntrance(root, tr.Position, q) then return end

        local standPos = ComputeStandPosition(tr, root.Position, target)
        local distToMob = (tr.Position - root.Position).Magnitude
        local distToStand = (standPos - root.Position).Magnitude

        if distToMob > ATTACK_DISTANCE or distToStand > 9.5 then
            GoTo(standPos)
            Move.Face = tr.Position
            S.Attacking = false
            local note = "Bay tới " .. q.Mob .. " (" .. math.floor(distToMob) .. "m)"
            S.AtkNote = note
            SetStatus(note)
        else
            -- Đứng ổn định phía trên quái, không giật snap CFrame liên tục; tuyệt đối không kéo quái
            ClearMove()
            SetHold(root, true)
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
            if distToStand > 1.35 then
                local stepPos = root.Position:Lerp(standPos, 0.35)
                local lookFlat = Vector3.new(tr.Position.X, stepPos.Y, tr.Position.Z)
                if (lookFlat - stepPos).Magnitude > 0.25 then
                    root.CFrame = CFrame.lookAt(stepPos, lookFlat)
                else
                    root.CFrame = CFrame.new(stepPos) * root.CFrame.Rotation
                end
            else
                local lookFlat = Vector3.new(tr.Position.X, root.Position.Y, tr.Position.Z)
                if (lookFlat - root.Position).Magnitude > 0.25 then
                    root.CFrame = root.CFrame:Lerp(CFrame.lookAt(root.Position, lookFlat), 0.35)
                end
            end
            local gyro = root:FindFirstChild("LuciferGyro")
            if gyro and gyro:IsA("BodyGyro") then
                gyro.CFrame = root.CFrame
            end
            S.Attacking = true
            SetStatus("Farm " .. q.Mob .. progTag .. " • " .. S.AtkNote)
        end
    else
        S.Target = nil
        S.Anchor = nil
        S.AnchorMob = nil
        S.Attacking = false
        Move.Face = nil
        if not (os.clock() < S.SubmarineBypassUntil and IsSubmergedTarget(q, q.CM)) and FarEntrance(root, q.CM, q) then return end
        local mobSpot = SanitizeGoalPos(q.CM + Vector3.new(0, 14, 0), root.Position) or (q.CM + Vector3.new(0, 14, 0))
        GoTo(mobSpot)
        S.AtkNote = "Chờ " .. q.Mob .. " xuất hiện"
        SetStatus("Chờ " .. q.Mob .. " xuất hiện...")
    end
end

Loop(0.08, FarmTick)

-- ════════════════════════════ FRUIT ════════════════════════════
local FruitListBuf = {}
local function GetFruits()
    table.clear(FruitListBuf)
    for _, inst in ipairs(Workspace:GetChildren()) do
        if string.find(inst.Name, "Fruit", 1, true) and (inst:IsA("Tool") or inst:IsA("Model"))
            and not inst:FindFirstChildOfClass("Humanoid") and not Players:GetPlayerFromCharacter(inst) then
            local h = inst:FindFirstChild("Handle") or inst:FindFirstChildWhichIsA("BasePart")
            if h and h:IsA("BasePart") then FruitListBuf[#FruitListBuf + 1] = inst end
        end
    end
    return FruitListBuf
end

local FruitSkip = {}
local function NearestFruit(fromPos)
    local best, bestD = nil, math.huge
    for _, f in ipairs(GetFruits()) do
        if not FruitSkip[f] or FruitSkip[f] < os.clock() then
            local h = f:FindFirstChild("Handle") or f:FindFirstChildWhichIsA("BasePart")
            if h then
                local d = (h.Position - fromPos).Magnitude
                if d < bestD then best, bestD = f, d end
            end
        end
    end
    return best
end

local EspSeenBuf = {}
Loop(0.5, function()
    if not S.Running then return end
    local fruits = GetFruits()
    S.FruitCount = #fruits
    table.clear(EspSeenBuf)
    if Cfg.FruitESP then
        local root = GetRoot(LocalPlayer.Character)
        for _, f in ipairs(fruits) do
            local h = f:FindFirstChild("Handle") or f:FindFirstChildWhichIsA("BasePart")
            if h then
                EspSeenBuf[h] = true
                local bb = ESP[h]
                if not bb or not bb.Parent then
                    bb = Instance.new("BillboardGui")
                    bb.Name = "LuciferESP"
                    bb.Adornee = h
                    bb.AlwaysOnTop = true
                    bb.Size = UDim2.fromOffset(150, 40)
                    bb.StudsOffset = Vector3.new(0, 3, 0)
                    local lbl = Instance.new("TextLabel")
                    lbl.Name = "L"
                    lbl.Size = UDim2.fromScale(1, 1)
                    lbl.BackgroundTransparency = 1
                    lbl.TextColor3 = Color3.fromRGB(255, 120, 70)
                    lbl.TextStrokeTransparency = 0.3
                    lbl.Font = Enum.Font.GothamBold
                    lbl.TextSize = 13
                    lbl.Parent = bb
                    bb.Parent = h
                    ESP[h] = bb
                end
                local lbl = bb:FindFirstChild("L")
                if lbl then
                    local d = root and math.floor((root.Position - h.Position).Magnitude / 3) or 0
                    lbl.Text = f.Name .. "\n" .. d .. "m"
                end
            end
        end
    end
    for h, bb in pairs(ESP) do
        if not EspSeenBuf[h] then
            pcall(function() bb:Destroy() end)
            ESP[h] = nil
        end
    end
end)

local function TouchPartSafe(root, part)
    local fireTouch = firetouchinterest or fire_touch_interest
    if type(fireTouch) == "function" then
        pcall(fireTouch, root, part, 0)
        pcall(fireTouch, root, part, 1)
    end
end

Loop(0.25, function()
    if not S.Running then return end
    if not Cfg.FlyFruit then
        if S.Paused then
            ReleaseFlyPause(false)
        end
        return
    end
    local root = GetRoot(LocalPlayer.Character)
    if not root then return end
    local fruit = NearestFruit(root.Position)
    if not fruit then
        if S.Paused then ReleaseFlyPause(false) end
        return
    end

    S.Paused = true
    S.Attacking = false
    S.WasAttacking = false
    local picked = false
    local fruitName = fruit.Name
    local ok, err = pcall(function()
        Toast("Bay tới " .. fruitName)
        local t0 = os.clock()
        while S.Running and Cfg.FlyFruit and (os.clock() - t0 < 75) do
            if not fruit or fruit.Parent ~= Workspace then
                picked = true
                break
            end
            local handle = fruit:FindFirstChild("Handle") or fruit:FindFirstChildWhichIsA("BasePart")
            local r = GetRoot(LocalPlayer.Character)
            if handle and r and IsValidVector3(handle.Position) then
                SetStatus("Bay tới trái: " .. fruitName)
                local safeFruitPos = SanitizeGoalPos(handle.Position, r.Position) or handle.Position
                Move.Pos = safeFruitPos
                Move.Face = handle.Position
                Move.Active = true
                local dist = (r.Position - handle.Position).Magnitude
                if dist < 9 then
                    TouchPartSafe(r, handle)
                    if dist < 4.5 and (not fruit.Parent or fruit.Parent ~= Workspace) then
                        picked = true
                        break
                    end
                end
            elseif not handle then
                picked = true
                break
            end
            task.wait(0.08)
        end
    end)
    if not ok then warn("[Lucifer] " .. tostring(err)) end
    local stillFly = Cfg.FlyFruit and S.Running
    if not picked and fruit and stillFly then
        FruitSkip[fruit] = os.clock() + 120
    end
    ReleaseFlyPause(picked)
    if not S.Running then return end
    if picked then
        Toast("Đã nhặt " .. fruitName .. " — tiếp tục các chức năng khác")
    elseif not stillFly then
        SetStatus("Đã tắt bay nhặt trái")
    end
end)

Loop(1.5, function()
    if not S.Running or not Cfg.StoreFruit or S.Paused then return end
    ForEachTool(function(t)
        if IsPhysicalFruit(t) then
            InvokeSync("StoreFruit", t:GetAttribute("OriginalName") or t.Name, t)
        end
    end)
end)

local TIMER_FILE = "LuciferBF_FruitTimer.txt"
local OLD_TIMER_FILE = "DarkwenBF_FruitTimer.txt"
pcall(function()
    if type(isfile) == "function" and type(readfile) == "function" then
        for _, f in ipairs({ TIMER_FILE, OLD_TIMER_FILE }) do
            if isfile(f) then
                local v = tonumber(readfile(f))
                if v and v > S.LastRandom then S.LastRandom = v end
            end
        end
    end
end)
do
    local v = tonumber(env.LuciferBFLastRandom)
    if v and v > S.LastRandom then S.LastRandom = v end
end
local function SaveTimer(t)
    S.LastRandom = t
    env.LuciferBFLastRandom = t
    pcall(function() if type(writefile) == "function" then writefile(TIMER_FILE, tostring(t)) end end)
end

local RANDOM_COOLDOWN = 7200
local RANDOM_MIN_LEVEL = 50

Loop(4, function()
    if not S.Running or S.Paused then return end
    local force = S.ForceRandom
    if not (Cfg.RandomFruit or force) then return end
    local lv = GetLevel()
    if lv < RANDOM_MIN_LEVEL then
        if force then
            S.ForceRandom = false
            Toast("Cần Lv " .. RANDOM_MIN_LEVEL .. " để random trái (hiện Lv " .. lv .. ")")
        end
        return
    end
    local now = os.time()
    local due = now >= S.LastRandom + RANDOM_COOLDOWN and now >= S.RandomRetryAt
    if not (due or force) then return end
    S.ForceRandom = false

    local beli0, fruits0 = tonumber(DataValue("Beli", 0)) or 0, CountFruits()
    local okInvoke = InvokeSync("Cousin", "Buy")
    task.wait(1.2)
    if not S.Running then return end
    local beli1 = tonumber(DataValue("Beli", 0)) or 0
    if okInvoke and (beli1 < beli0 or CountFruits() > fruits0) then
        SaveTimer(now)
        Toast("Random trái thành công! Lần sau sau 2 giờ")
    else
        S.RandomRetryAt = now + 600
        Toast("Random chưa được (cooldown / thiếu Beli) — thử lại sau 10 phút")
    end
end)

-- ════════════════════════════ AUTO CODE ════════════════════════════
local Codes = {
    "EASTEREXP", "LIGHTNINGABUSE", "1LOSTADMIN", "SUB2GAMERROBOT_EXP1", "Sub2OfficialNoobie",
    "BIGNEWS", "Axiore", "TantaiGaming", "StrawHatMaine", "Sub2NoobMaster123", "Sub2UncleKizaru",
    "Sub2Daigrock", "Sub2Fer999", "Sub2CaptainMaui", "kittgaming", "Bluxxy", "Magicbus", "JCWK",
    "Starcodeheo", "TheGreatAce", "Chandler", "Fudd10", "fudd10_v2", "Enyu_is_Pro", "NOOB2ADMIN",
    "EXP_5B", "3BVISITS", "UPD16", "UPD15", "UPD14", "UPDATE11", "UPDATE10", "1BILLION", "2BILLION",
    "THIRDSEA", "ShutDownFix2", "XMASEXP", "CONTROL", "youtuber_shipbattle", "STAFFBATTLE",
    "NOMOREHACK", "BANEXPLOIT", "WildDares", "BossBuild", "GetPranked", "EARN_FRUITS", "FIGHT4FRUIT",
    "NOEXPLOITER", "CODESLIDE", "ADMINHACKED", "ADMINDARES", "fruitconcepts", "krazydares",
    "TRIPLEABUSE", "SEATROLLING", "24NOADMIN", "REWARDFUN", "NEWTROLL", "SECRET_ADMIN",
}
local ResetCodes = { "KITT_RESET", "SUB2GAMERROBOT_RESET1", "1MLIKES_RESET", "POINTSRESET", "XMASRESET", "JULYUPDATE_RESET" }

local function RedeemList(list)
    local remote = RedeemRemote or (Remotes and Remotes:FindFirstChild("Redeem"))
    for _, code in ipairs(list) do
        if not S.Running then break end
        if remote and (remote:IsA("RemoteFunction") or remote:IsA("RemoteEvent")) then
            pcall(function()
                if remote:IsA("RemoteFunction") then
                    remote:InvokeServer(code)
                else
                    remote:FireServer(code)
                end
            end)
        else
            pcall(function() CommF:InvokeServer("RedeemCode", code) end)
        end
        task.wait(0.35)
    end
end

local CodeBatchBuf = {}
local function RunCodes()
    if not S.Running then return end
    if S.CodesBusy then
        Toast("Đang nhập code, đợi chút...")
        return
    end
    S.CodesBusy = true
    task.spawn(function()
        local ok, err = pcall(function()
            table.clear(CodeBatchBuf)
            for _, c in ipairs(Codes) do CodeBatchBuf[#CodeBatchBuf + 1] = c end
            if Cfg.CodeReset then
                for _, c in ipairs(ResetCodes) do CodeBatchBuf[#CodeBatchBuf + 1] = c end
            end
            Toast("Đang nhập " .. #CodeBatchBuf .. " code...")
            RedeemList(CodeBatchBuf)
        end)
        S.CodesBusy = false
        if not S.Running then return end
        if ok then
            Toast("Xong! Code hết hạn sẽ tự bị bỏ qua")
        else
            warn("[Lucifer] RunCodes lỗi: " .. tostring(err))
            Toast("Đã dừng nhập code (có lỗi xảy ra)")
        end
    end)
end

-- ════════════════════════════ ANTI AFK ════════════════════════════
local function AntiAfkClick()
    if not S.Running then return end
    local vuOk = pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new(0, 0))
    end)
    if not vuOk then
        if VIM and type(VIM.SendMouseButtonEvent) == "function" then
            pcall(function()
                VIM:SendMouseButtonEvent(100, 100, 1, true, game, 0)
                task.wait(0.05)
                if S.Running then
                    VIM:SendMouseButtonEvent(100, 100, 1, false, game, 0)
                end
            end)
        end
    end
end
Track(LocalPlayer.Idled:Connect(function()
    if S.Running and Cfg.AntiAFK then AntiAfkClick() end
end))
Loop(240, function()
    if S.Running and Cfg.AntiAFK then AntiAfkClick() end
end)

-- ════════════════════════════ AUTO STATS ════════════════════════════
local StatOrder = { "Melee", "Defense", "Sword", "Gun", "Blox Fruit" }
local StatRemote = { Melee = "Melee", Defense = "Defense", Sword = "Sword", Gun = "Gun", ["Blox Fruit"] = "Demon Fruit" }
local STAT_WAIT_CONFIRM = 0.85

local StatPicksBuf = {}
Loop(0.45, function()
    if not S.Running or not Cfg.AutoStats or S.Paused then return end
    local points = tonumber(DataValue("Points", 0)) or 0
    if points <= 0 then
        S.StatPending = nil
        S.StatPendingAt = 0
        return
    end
    table.clear(StatPicksBuf)
    for _, name in ipairs(StatOrder) do
        if Cfg.Stats[name] then StatPicksBuf[#StatPicksBuf + 1] = name end
    end
    if #StatPicksBuf == 0 then return end

    local now = os.clock()
    if S.StatPending and (now - S.StatPendingAt) >= STAT_WAIT_CONFIRM then
        if points >= S.StatPending then
            S.StatFails = S.StatFails + 1
            if S.StatFails >= 2 then S.StatSingle = true end
        else
            S.StatFails = 0
        end
        S.StatPending = nil
    end

    if S.StatPending ~= nil then
        return
    end

    S.StatPending = points
    S.StatPendingAt = now

    if S.StatSingle then
        local budget = math.min(5, points)
        for i = 1, budget do
            local curPts = tonumber(DataValue("Points", 0)) or 0
            if curPts <= 0 or not Cfg.AutoStats or not S.Running then break end
            local statName = StatPicksBuf[((i - 1) % #StatPicksBuf) + 1]
            InvokeSync("AddPoint", StatRemote[statName], 1)
            task.wait(0.08)
        end
    else
        local remaining = points
        for idx, name in ipairs(StatPicksBuf) do
            if remaining <= 0 or not Cfg.AutoStats or not S.Running then break end
            local leftPicks = #StatPicksBuf - idx + 1
            local each = math.max(1, math.floor(remaining / leftPicks))
            if each > remaining then each = remaining end
            InvokeSync("AddPoint", StatRemote[name], each)
            remaining = remaining - each
        end
    end
end)

-- ════════════════════════════ UI ════════════════════════════
local T = {
    BG = Color3.fromRGB(13, 13, 17),
    Side = Color3.fromRGB(20, 20, 27),
    Card = Color3.fromRGB(26, 26, 35),
    Card2 = Color3.fromRGB(35, 35, 47),
    Stroke = Color3.fromRGB(52, 52, 68),
    Text = Color3.fromRGB(242, 242, 247),
    Sub = Color3.fromRGB(143, 143, 160),
    Accent = Color3.fromRGB(229, 57, 53),
    Accent2 = Color3.fromRGB(255, 122, 64),
    Off = Color3.fromRGB(58, 58, 72),
    Good = Color3.fromRGB(80, 220, 120),
    White = Color3.fromRGB(255, 255, 255),
}

local function Make(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end
local function Round(o, r) return Make("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
local function Stroke(o, color, th, tr)
    return Make("UIStroke", {
        Color = color or T.Stroke, Thickness = th or 1, Transparency = tr or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, o)
end
local function Label(parent, o)
    return Make("TextLabel", {
        BackgroundTransparency = 1,
        Text = o.Text or "",
        Font = o.Font or Enum.Font.Gotham,
        TextSize = o.Size or 12,
        TextColor3 = o.Color or T.Text,
        TextXAlignment = o.Align or Enum.TextXAlignment.Left,
        TextYAlignment = o.YAlign or Enum.TextYAlignment.Center,
        TextWrapped = o.Wrap or false,
        TextTruncate = o.Wrap and Enum.TextTruncate.None or Enum.TextTruncate.AtEnd,
        Size = o.W or UDim2.new(1, 0, 0, 16),
        Position = o.Pos or UDim2.new(),
        ZIndex = o.Z or 1,
    }, parent)
end

local function GuiParent()
    local getHUI = gethui or get_hui
    if type(getHUI) == "function" then
        local ok, h = pcall(getHUI)
        if ok and typeof(h) == "Instance" then return h end
    end
    local ok2 = pcall(function() return CoreGui.Name end)
    if ok2 then return CoreGui end
    return LocalPlayer:WaitForChild("PlayerGui")
end

local Screen = Make("ScreenGui", {
    Name = "LuciferBF", ResetOnSpawn = false, DisplayOrder = 999,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, IgnoreGuiInset = true,
})
if not pcall(function() Screen.Parent = GuiParent() end) or not Screen.Parent then
    Screen.Parent = LocalPlayer:WaitForChild("PlayerGui")
end
Insts[#Insts + 1] = Screen

local function MakeDraggable(handle, frame)
    local st = { Moved = false }
    local dragging, dragStart, startPos = false, nil, nil
    local function isPointer(i)
        return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
    end
    Track(handle.InputBegan:Connect(function(i)
        if not S.Running then return end
        if isPointer(i) then
            dragging, st.Moved = true, false
            dragStart, startPos = i.Position, frame.Position
        end
    end))
    Track(UserInputService.InputChanged:Connect(function(i)
        if not S.Running or not dragging then return end
        if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
        local d = i.Position - dragStart
        if d.Magnitude > 6 then st.Moved = true end
        frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end))
    Track(UserInputService.InputEnded:Connect(function(i)
        if isPointer(i) then dragging = false end
    end))
    return st
end

local ToastFrame = Make("Frame", {
    AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16),
    Size = UDim2.fromOffset(300, 36), BackgroundColor3 = T.Card, BorderSizePixel = 0,
    Visible = false, ZIndex = 50,
}, Screen)
Round(ToastFrame, 10)
Stroke(ToastFrame, T.Accent, 1, 0.3)
local ToastText = Make("TextLabel", {
    Size = UDim2.new(1, -16, 1, 0), Position = UDim2.fromOffset(8, 0), BackgroundTransparency = 1,
    TextColor3 = T.Text, Font = Enum.Font.GothamMedium, TextSize = 12, TextWrapped = true, ZIndex = 51, Text = "",
}, ToastFrame)
local toastId = 0
Toast = function(msg)
    if not S.Running then return end
    toastId = toastId + 1
    local my = toastId
    ToastText.Text = tostring(msg)
    ToastFrame.Visible = true
    task.delay(3.2, function()
        if S.Running and toastId == my and ToastFrame.Parent then ToastFrame.Visible = false end
    end)
end

local vp = Cam() and Cam().ViewportSize or Vector2.new(800, 400)
local W = math.clamp(vp.X - 24, 330, 580)
local H = math.clamp(vp.Y - 36, 250, 380)
local compact = W < 420
local SW = compact and 50 or 108

local Main = Make("Frame", {
    Name = "Main", Size = UDim2.fromOffset(W, H), AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = T.BG, BorderSizePixel = 0,
}, Screen)
Round(Main, 14)
Stroke(Main, T.Stroke, 1, 0.1)

local Header = Make("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1 }, Main)
local Mark = Make("Frame", {
    Size = UDim2.fromOffset(4, 22), Position = UDim2.fromOffset(14, 11),
    BackgroundColor3 = T.Accent, BorderSizePixel = 0,
}, Header)
Round(Mark, 2)
Make("UIGradient", {
    Rotation = 90,
    Color = ColorSequence.new(T.Accent, T.Accent2),
}, Mark)
Label(Header, { Text = "LUCIFER HUB", Font = Enum.Font.GothamBlack, Size = 15, W = UDim2.new(1, -120, 0, 20), Pos = UDim2.fromOffset(26, 5) })
Label(Header, { Text = "Blox Fruits • Sea " .. WORLD .. " • " .. EXEC_NAME, Size = 10, Color = T.Sub, W = UDim2.new(1, -120, 0, 14), Pos = UDim2.fromOffset(26, 25) })

local function HeaderBtn(text, xOff, color)
    local b = Make("TextButton", {
        Size = UDim2.fromOffset(30, 30), Position = UDim2.new(1, xOff, 0, 7),
        BackgroundColor3 = T.Card, Text = text, TextColor3 = color, Font = Enum.Font.GothamBold,
        TextSize = 16, AutoButtonColor = false,
    }, Header)
    Round(b, 8)
    return b
end
local MinBtn = HeaderBtn("–", -74, T.Text)
local CloseBtn = HeaderBtn("×", -40, T.Accent)
MakeDraggable(Header, Main)

local bodyH = H - 44 - 40
local Side = Make("Frame", {
    Size = UDim2.fromOffset(SW, bodyH), Position = UDim2.fromOffset(8, 46),
    BackgroundColor3 = T.Side, BorderSizePixel = 0,
}, Main)
Round(Side, 12)
Make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, Side)
Make("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, Side)

local Content = Make("Frame", {
    Size = UDim2.fromOffset(W - SW - 24, bodyH), Position = UDim2.fromOffset(SW + 16, 46),
    BackgroundTransparency = 1,
}, Main)

local Footer = Make("Frame", {
    Size = UDim2.new(1, -16, 0, 28), Position = UDim2.new(0, 8, 1, -34),
    BackgroundColor3 = T.Side, BorderSizePixel = 0,
}, Main)
Round(Footer, 9)
local Dot = Make("Frame", {
    Size = UDim2.fromOffset(8, 8), Position = UDim2.fromOffset(12, 0.5, -4),
    BackgroundColor3 = T.Off, BorderSizePixel = 0,
}, Footer)
Round(Dot, 4)
local StatusLbl = Label(Footer, { Text = S.Status, Size = 11, Color = T.Sub, W = UDim2.new(1, -90, 1, 0), Pos = UDim2.fromOffset(28, 0) })
local LvLbl = Label(Footer, { Text = "Lv ?", Size = 11, Font = Enum.Font.GothamBold, Color = T.Accent2, Align = Enum.TextXAlignment.Right, W = UDim2.fromOffset(60, 28), Pos = UDim2.new(1, -70, 0, 0) })

local Pages, TabBtns = {}, {}
local function SelectTab(idx)
    for i, P in ipairs(Pages) do
        P.Frame.Visible = (i == idx)
        local tab = TabBtns[i]
        if tab and tab.Btn then
            local active = (i == idx)
            tab.Btn.BackgroundTransparency = active and 0 or 1
            tab.Btn.TextColor3 = active and T.White or T.Sub
        end
    end
end

local function AddPage(name, icon)
    local idx = #Pages + 1
    local btn = Make("TextButton", {
        Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = T.Accent, BackgroundTransparency = 1,
        Text = compact and icon or (icon .. "  " .. name), TextColor3 = T.Sub,
        Font = Enum.Font.GothamSemibold, TextSize = compact and 16 or 12, AutoButtonColor = false, LayoutOrder = idx,
    }, Side)
    Round(btn, 9)
    TabBtns[idx] = { Btn = btn }
    local scroll = Make("ScrollingFrame", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 3, ScrollBarImageColor3 = T.Accent, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, Visible = false,
    }, Content)
    Make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
    Make("UIPadding", { PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8) }, scroll)
    local P = { Frame = scroll, n = 0 }
    Pages[idx] = P
    Track(btn.Activated:Connect(function() SelectTab(idx) end))
    return P
end

local ToggleSyncMap = {}
local function Row(P, h)
    P.n = P.n + 1
    local f = Make("Frame", { Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = T.Card, BorderSizePixel = 0, LayoutOrder = P.n }, P.Frame)
    Round(f, 10)
    return f
end

local function Section(P, text)
    P.n = P.n + 1
    local l = Label(P.Frame, { Text = text, Font = Enum.Font.GothamBold, Size = 10, Color = T.Sub, W = UDim2.new(1, 0, 0, 18) })
    l.LayoutOrder = P.n
end

local function Toggle(P, title, desc, key, cb)
    local row = Row(P, 54)
    Label(row, { Text = title, Font = Enum.Font.GothamSemibold, Size = 13, W = UDim2.new(1, -76, 0, 18), Pos = UDim2.fromOffset(12, 7) })
    Label(row, { Text = desc, Size = 10, Color = T.Sub, Wrap = true, YAlign = Enum.TextYAlignment.Top, W = UDim2.new(1, -76, 0, 26), Pos = UDim2.fromOffset(12, 25) })
    local track = Make("TextButton", {
        Size = UDim2.fromOffset(44, 24), Position = UDim2.new(1, -56, 0.5, -12),
        BackgroundColor3 = T.Off, Text = "", AutoButtonColor = false,
    }, row)
    Round(track, 12)
    local knob = Make("Frame", { Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = T.White, BorderSizePixel = 0 }, track)
    Round(knob, 9)
    local function render(instant)
        if not track or not track.Parent or not knob or not knob.Parent then return end
        local info = TweenInfo.new(instant and 0 or 0.16, Enum.EasingStyle.Quad)
        local on = Cfg[key] == true
        TweenService:Create(track, info, { BackgroundColor3 = on and T.Accent or T.Off }):Play()
        TweenService:Create(knob, info, { Position = on and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3) }):Play()
    end
    ToggleSyncMap[key] = render
    Track(track.Activated:Connect(function()
        Cfg[key] = not Cfg[key]
        render(false)
        if cb then task.spawn(cb, Cfg[key]) end
    end))
    render(true)
end

SyncAutoFarmUI = function(on)
    Cfg.AutoFarm = (on == true)
    local fn = ToggleSyncMap["AutoFarm"]
    if fn then fn(false) end
end

SyncFlyFruitUI = function(on)
    Cfg.FlyFruit = (on == true)
    local fn = ToggleSyncMap["FlyFruit"]
    if fn then fn(false) end
end

local function Segment(P, title, options, key)
    local row = Row(P, 68)
    Label(row, { Text = title, Font = Enum.Font.GothamSemibold, Size = 13, W = UDim2.new(1, -24, 0, 18), Pos = UDim2.fromOffset(12, 8) })
    local holder = Make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -24, 0, 30), Position = UDim2.fromOffset(12, 30) }, row)
    Make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, holder)
    local n = #options
    local btns = {}
    local function render()
        for _, b in ipairs(btns) do
            local on = Cfg[key] == b.value
            b.btn.BackgroundColor3 = on and T.Accent or T.Card2
            b.btn.TextColor3 = on and T.White or T.Sub
        end
    end
    for i, opt in ipairs(options) do
        local b = Make("TextButton", {
            Size = UDim2.new(1 / n, -(6 * (n - 1)) / n, 1, 0), BackgroundColor3 = T.Card2, Text = opt[1],
            TextColor3 = T.Sub, Font = Enum.Font.GothamSemibold, TextSize = 12, AutoButtonColor = false, LayoutOrder = i,
        }, holder)
        Round(b, 8)
        btns[#btns + 1] = { btn = b, value = opt[2] }
        Track(b.Activated:Connect(function()
            Cfg[key] = opt[2]
            S.LastToolInst = nil
            render()
        end))
    end
    render()
end

local function Chips(P, title, options, tbl)
    local row = Row(P, 68)
    Label(row, { Text = title, Font = Enum.Font.GothamSemibold, Size = 13, W = UDim2.new(1, -24, 0, 18), Pos = UDim2.fromOffset(12, 8) })
    local holder = Make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -24, 0, 30), Position = UDim2.fromOffset(12, 30) }, row)
    Make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, holder)
    local n = #options
    for i, opt in ipairs(options) do
        local b = Make("TextButton", {
            Size = UDim2.new(1 / n, -(5 * (n - 1)) / n, 1, 0), BackgroundColor3 = T.Card2, Text = opt[1],
            TextColor3 = T.Sub, Font = Enum.Font.GothamSemibold, TextSize = 11, AutoButtonColor = false, LayoutOrder = i,
        }, holder)
        Round(b, 8)
        local function render()
            local on = tbl[opt[2]] == true
            b.BackgroundColor3 = on and T.Accent or T.Card2
            b.TextColor3 = on and T.White or T.Sub
        end
        Track(b.Activated:Connect(function()
            tbl[opt[2]] = not tbl[opt[2]]
            render()
        end))
        render()
    end
end

local function Slider(P, title, min, max, step, key, suffix)
    local row = Row(P, 60)
    Label(row, { Text = title, Font = Enum.Font.GothamSemibold, Size = 13, W = UDim2.new(1, -100, 0, 18), Pos = UDim2.fromOffset(12, 8) })
    local val = Label(row, { Text = "", Font = Enum.Font.GothamBold, Size = 12, Color = T.Accent2, Align = Enum.TextXAlignment.Right, W = UDim2.fromOffset(80, 18), Pos = UDim2.new(1, -92, 0, 8) })
    local bar = Make("Frame", { Size = UDim2.new(1, -24, 0, 6), Position = UDim2.fromOffset(12, 40), BackgroundColor3 = T.Off, BorderSizePixel = 0, ZIndex = 2 }, row)
    Round(bar, 3)
    local fill = Make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.Accent, BorderSizePixel = 0, ZIndex = 3 }, bar)
    Round(fill, 3)
    local knob = Make("Frame", {
        Size = UDim2.fromOffset(16, 16), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0),
        BackgroundColor3 = T.White, BorderSizePixel = 0, ZIndex = 4,
    }, bar)
    Round(knob, 8)
    local hit = Make("TextButton", {
        Size = UDim2.new(1, -16, 0, 32), Position = UDim2.fromOffset(8, 24),
        BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 6,
    }, row)
    local function render()
        local a = (Cfg[key] - min) / (max - min)
        fill.Size = UDim2.fromScale(a, 1)
        knob.Position = UDim2.new(a, 0, 0.5, 0)
        val.Text = tostring(Cfg[key]) .. (suffix or "")
    end
    local dragging = false
    local function setX(x)
        local a = math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
        local v = min + math.floor((a * (max - min)) / step + 0.5) * step
        Cfg[key] = math.clamp(v, min, max)
        render()
    end
    local function isPointer(i)
        return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
    end
    Track(hit.InputBegan:Connect(function(i)
        if not S.Running then return end
        if isPointer(i) then
            dragging = true
            P.Frame.ScrollingEnabled = false
            setX(i.Position.X)
        end
    end))
    Track(UserInputService.InputChanged:Connect(function(i)
        if S.Running and dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            setX(i.Position.X)
        end
    end))
    Track(UserInputService.InputEnded:Connect(function(i)
        if dragging and isPointer(i) then
            dragging = false
            if P.Frame and P.Frame.Parent then P.Frame.ScrollingEnabled = true end
        end
    end))
    render()
end

local function Button(P, title, desc, cb)
    local row = Row(P, 48)
    Label(row, { Text = title, Font = Enum.Font.GothamSemibold, Size = 13, W = UDim2.new(1, -50, 0, 18), Pos = UDim2.fromOffset(12, 7) })
    Label(row, { Text = desc, Size = 10, Color = T.Sub, W = UDim2.new(1, -50, 0, 14), Pos = UDim2.fromOffset(12, 26) })
    Label(row, { Text = "›", Font = Enum.Font.GothamBold, Size = 22, Color = T.Accent, Align = Enum.TextXAlignment.Center, W = UDim2.fromOffset(30, 48), Pos = UDim2.new(1, -38, 0, 0) })
    local b = Make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 3 }, row)
    Track(b.Activated:Connect(function()
        row.BackgroundColor3 = T.Card2
        task.delay(0.12, function()
            if S.Running and row and row.Parent then row.BackgroundColor3 = T.Card end
        end)
        task.spawn(cb)
    end))
end

local function Input(P, title, placeholder, btnText, cb)
    local row = Row(P, 64)
    Label(row, { Text = title, Font = Enum.Font.GothamSemibold, Size = 13, W = UDim2.new(1, -24, 0, 18), Pos = UDim2.fromOffset(12, 7) })
    local box = Make("TextBox", {
        Size = UDim2.new(1, -112, 0, 28), Position = UDim2.fromOffset(12, 28), BackgroundColor3 = T.Card2,
        TextColor3 = T.Text, PlaceholderText = placeholder, PlaceholderColor3 = T.Sub, Text = "",
        Font = Enum.Font.Gotham, TextSize = 12, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
    }, row)
    Round(box, 8)
    Make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, box)
    local b = Make("TextButton", {
        Size = UDim2.fromOffset(80, 28), Position = UDim2.new(1, -92, 0, 28), BackgroundColor3 = T.Accent,
        Text = btnText, TextColor3 = T.White, Font = Enum.Font.GothamBold, TextSize = 12, AutoButtonColor = false,
    }, row)
    Round(b, 8)
    Track(b.Activated:Connect(function()
        if cb then task.spawn(cb, box.Text) end
    end))
end

local function InfoRow(P, h, text)
    local row = Row(P, h)
    local l = Label(row, { Text = text, Size = 11, Color = T.Sub, Wrap = true, YAlign = Enum.TextYAlignment.Top, W = UDim2.new(1, -24, 1, -16), Pos = UDim2.fromOffset(12, 8) })
    return l
end

-- ── Trang FARM ──
local PFarm = AddPage("Farm", "⚔")
Section(PFarm, "AUTO FARM LEVEL")
Toggle(PFarm, "Auto Farm Level", "Tự check level • nhận quest • khóa mục tiêu tới khi chết • tự đánh", "AutoFarm", function(on)
    if on then
        SetStatus("Đang khởi động...")
        Toast("Auto Farm: BẬT (Sea " .. WORLD .. ")")
    else
        StopFarm(false)
        Toast("Auto Farm: TẮT")
    end
end)
local FarmInfo = InfoRow(PFarm, 42, S.QuestInfo)
local DiagInfo = InfoRow(PFarm, 122, "")
Segment(PFarm, "Vũ khí để đánh", { { "Võ", "Melee" }, { "Kiếm", "Sword" }, { "Súng", "Gun" }, { "Trái", "Blox Fruit" } }, "Weapon")
Slider(PFarm, "Tốc độ bay", 100, 400, 10, "Speed", "")
Section(PFarm, "NÂNG CAO")
Toggle(PFarm, "Đồng bộ gói đánh (hook)", "Tự động đồng bộ gói RegisterHit nếu phát hiện; không chặn tự đánh", "CaptureHook")
Toggle(PFarm, "Fast Attack (Net)", "Tự đánh liên tục tool:Activate + Net không cần chạm tay", "FastAttack")
Toggle(PFarm, "Auto Haki", "Tự bật Buso Haki", "Haki")
Toggle(PFarm, "NoClip khi bay", "Xuyên vật cản khi di chuyển", "NoClip")
Toggle(PFarm, "Dùng skill Z/X/C/V", "Chỉ áp dụng khi chọn vũ khí là Trái", "UseSkills")
Toggle(PFarm, "Tự qua Sea theo level", "Lv 700 → Sea 2, Lv 1500 → Sea 3 (cần đủ điều kiện mở Sea)", "AutoSea")

-- ── Trang FRUIT ──
local PFruit = AddPage("Fruit", "🍎")
Section(PFruit, "TRÁI ÁC QUỶ (bật riêng từng mục)")
Toggle(PFruit, "ESP Trái", "Hiện tên + khoảng cách mọi trái đang có trên map", "FruitESP")
Toggle(PFruit, "Auto Random Fruit", "Cần Lv 50 • random xong lặp lại mỗi 2 giờ", "RandomFruit")
Toggle(PFruit, "Tự cất trái vào túi", "Cất trái trong balo vào kho (Store)", "StoreFruit")
Toggle(PFruit, "Bay tới trái trên map", "Tạm dừng mọi chức năng khác tới khi nhặt xong", "FlyFruit", function(on)
    if not on and S.Paused then
        ReleaseFlyPause(false)
    end
end)
local FruitInfo = InfoRow(PFruit, 56, "")
Button(PFruit, "Random trái ngay", "Thử random một lần (cần Lv 50 + đủ Beli + hết cooldown)", function()
    S.ForceRandom = true
    Toast("Đang thử random trái...")
end)

-- ── Trang STATS ──
local PStats = AddPage("Stats", "📈")
Section(PStats, "TỰ ĐỘNG NÂNG ĐIỂM")
Toggle(PStats, "Auto Stats", "Tự cộng toàn bộ điểm vào chỉ số đã chọn", "AutoStats")
Chips(PStats, "Chỉ số (chọn nhiều được)", { { "Melee", "Melee" }, { "Def", "Defense" }, { "Sword", "Sword" }, { "Gun", "Gun" }, { "Fruit", "Blox Fruit" } }, Cfg.Stats)
InfoRow(PStats, 40, "Nhiều chỉ số được chọn → điểm chia đều giữa các chỉ số đó.")

-- ── Trang TIỆN ÍCH ──
local PMisc = AddPage("Tiện ích", "🧰")
Section(PMisc, "CODE")
Toggle(PMisc, "Auto Nhập Code", "Bật là nhập hết danh sách code ngay", "AutoCode", function(on)
    if on then RunCodes() end
end)
Button(PMisc, "Nhập code ngay", "Chạy lại toàn bộ danh sách", RunCodes)
Input(PMisc, "Nhập code của bạn", "Dán code vào đây", "Nhập", function(text)
    text = tostring(text or ""):gsub("%s+", "")
    if text == "" then
        Toast("Chưa nhập code")
        return
    end
    task.spawn(function()
        RedeemList({ text })
        if S.Running then Toast("Đã gửi code: " .. text) end
    end)
end)
Toggle(PMisc, "Gồm code RESET điểm", "CẨN THẬN: code reset sẽ xoá điểm kỹ năng đã cộng", "CodeReset")
Section(PMisc, "KHÁC")
Toggle(PMisc, "Anti AFK", "Chống bị kick khi treo máy", "AntiAFK")
Button(PMisc, "Căn giữa giao diện", "Đưa cửa sổ chính & nút nổi về vị trí an toàn trên màn hình", function()
    ResetUIPositions()
    Toast("Đã căn giữa giao diện")
end)
Button(PMisc, "Gỡ script", "Tắt mọi chức năng và xoá menu", function()
    Cleanup()
end)

SelectTab(1)

local Launcher = Make("TextButton", {
    Size = UDim2.fromOffset(44, 44), Position = UDim2.new(0, 14, 0, 70), BackgroundColor3 = T.Accent,
    Text = "L", TextColor3 = T.White, Font = Enum.Font.GothamBlack, TextSize = 20, AutoButtonColor = false, Visible = false,
}, Screen)
Round(Launcher, 22)
Stroke(Launcher, T.White, 1, 0.7)
local launcherDrag = MakeDraggable(Launcher, Launcher)

ResetUIPositions = function()
    local curVp = Cam() and Cam().ViewportSize or vp
    local nw = math.clamp(curVp.X - 24, 330, 580)
    local nh = math.clamp(curVp.Y - 36, 250, 380)
    Main.Size = UDim2.fromOffset(nw, nh)
    Main.AnchorPoint = Vector2.new(0.5, 0.5)
    Main.Position = UDim2.fromScale(0.5, 0.5)
    Launcher.AnchorPoint = Vector2.new(0, 0)
    Launcher.Position = UDim2.new(0, 14, 0, math.clamp(70, 12, math.max(12, curVp.Y - 60)))
end

local function ShowMain(show)
    if show then ResetUIPositions() end
    Main.Visible = show
    Launcher.Visible = not show
end
Track(Launcher.Activated:Connect(function()
    if launcherDrag.Moved then
        launcherDrag.Moved = false
        return
    end
    ShowMain(true)
end))
Track(MinBtn.Activated:Connect(function() ShowMain(false) end))

local closeArmed = false
Track(CloseBtn.Activated:Connect(function()
    if closeArmed then
        Cleanup()
        return
    end
    closeArmed = true
    CloseBtn.Text = "?"
    Toast("Bấm × lần nữa để gỡ script")
    task.delay(2.5, function()
        closeArmed = false
        if S.Running and CloseBtn and CloseBtn.Parent then CloseBtn.Text = "×" end
    end)
end))

Loop(0.4, function()
    if not S.Running then return end
    StatusLbl.Text = S.Status
    LvLbl.Text = "Lv " .. tostring(GetLevel())
    Dot.BackgroundColor3 = (Cfg.AutoFarm or S.Paused) and T.Good or T.Off
    FarmInfo.Text = S.QuestInfo
    local diag = (S.AtkNote ~= "") and S.AtkNote or "—"
    if S.AtkDetail ~= "" then diag = diag .. "\n" .. S.AtkDetail end
    if S.EquipNote ~= "" then diag = diag .. "\n" .. S.EquipNote end
    if S.InSafeZone then diag = diag .. "\n⚠ Đang ở Safe Zone" end
    DiagInfo.Text = diag

    local remain = (S.LastRandom + RANDOM_COOLDOWN) - os.time()
    local rnd
    if GetLevel() < RANDOM_MIN_LEVEL then
        rnd = "chưa đủ Lv " .. RANDOM_MIN_LEVEL
    elseif remain <= 0 then
        rnd = "sẵn sàng"
    else
        rnd = FmtTime(remain)
    end
    FruitInfo.Text = "Trái đang có trên map: " .. S.FruitCount .. "\nRandom tiếp theo: " .. rnd
end)

print("[Lucifer] Hub đã tải • Sea " .. WORLD .. " • " .. EXEC_NAME)
Toast("Lucifer Hub đã sẵn sàng • Sea " .. WORLD .. " • " .. EXEC_NAME)
