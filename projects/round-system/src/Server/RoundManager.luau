local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(
    ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RoundConfig")
)

local RandomGenerator = Random.new()

local RoundManager = {}

local STATES = {
    WAITING = "Waiting",
    INTERMISSION = "Intermission",
    IN_PROGRESS = "InProgress",
    ENDING = "Ending",
}

local currentState = STATES.WAITING
local activePlayers = {}
local currentMap = nil
local roundRunning = false

local function setState(state)
    currentState = state
    Workspace:SetAttribute("RoundState", state)

    print("[RoundManager] State changed:", state)
end

local function setTimer(value)
    Workspace:SetAttribute("TimeRemaining", value)
end

local function getPlayers()
    return Players:GetPlayers()
end

local function getPlayerCount()
    return #getPlayers()
end

local function isActive(player)
    return activePlayers[player] == true
end

local function getAlivePlayers()
    local alive = {}

    for player, active in pairs(activePlayers) do
        if active and player.Parent == Players then
            local character = player.Character
            local humanoid = character
                and character:FindFirstChildOfClass("Humanoid")

            if humanoid and humanoid.Health > 0 then
                table.insert(alive, player)
            end
        end
    end

    return alive
end

local function eliminatePlayer(player)
    if not isActive(player) then
        return
    end

    activePlayers[player] = false

    print("[RoundManager] Player eliminated:", player.Name)
end

local function getLobbySpawn()
    local spawn = Workspace:FindFirstChild(
        Config.LOBBY_SPAWN_NAME
    )

    if spawn and spawn:IsA("BasePart") then
        return spawn
    end

    warn("[RoundManager] LobbySpawn is missing or invalid.")
    return nil
end

local function getRandomMap()
    local mapsFolder = ServerStorage:FindFirstChild(
        Config.MAPS_FOLDER
    )

    if not mapsFolder then
        warn("[RoundManager] Maps folder is missing.")
        return nil
    end

    local maps = {}

    for _, object in ipairs(mapsFolder:GetChildren()) do
        if object:IsA("Model") then
            table.insert(maps, object)
        end
    end

    if #maps == 0 then
        warn("[RoundManager] No map models found.")
        return nil
    end

    return maps[RandomGenerator:NextInteger(1, #maps)]
end

local function getSpawnPoints(map)
    local folder = map:FindFirstChild(Config.SPAWN_FOLDER)

    if not folder then
        warn("[RoundManager] SpawnPoints folder missing in map.")
        return {}
    end

    local spawnPoints = {}

    for _, object in ipairs(folder:GetChildren()) do
        if object:IsA("BasePart") then
            table.insert(spawnPoints, object)
        end
    end

    return spawnPoints
end


local function loadCharacter(player)
    local character = player.Character

    if character then
        local humanoid = character:FindFirstChildOfClass("Humanoid")

        if humanoid and humanoid.Health > 0 then
            return character
        end
    end

    local success, err = pcall(function()
        player:LoadCharacterAsync()
    end)

    if not success then
        warn("[RoundManager] Character load failed:", player.Name, err)
        return nil
    end

    -- Wait for the newly loaded character.
    local deadline = os.clock() + 10

    repeat
        character = player.Character

        if character then
            local humanoid = character:FindFirstChildOfClass("Humanoid")

            if humanoid and humanoid.Health > 0 then
                return character
            end
        end

        task.wait(0.1)
    until os.clock() >= deadline

    warn("[RoundManager] Character loading timed out:", player.Name)
    return nil
end


local function teleportPlayer(player, spawnPoint)
    local character = player.Character

    if not character or not spawnPoint then
        return false
    end

    local success, err = pcall(function()
        character:PivotTo(
            spawnPoint.CFrame
                + Vector3.new(0, Config.SPAWN_HEIGHT_OFFSET, 0)
        )
    end)

    if not success then
        warn("[RoundManager] Teleport failed:", err)
        return false
    end

    return true
end

local function cleanupMap()
    if currentMap then
        currentMap:Destroy()
        currentMap = nil
    end
end

local function returnPlayersToLobby()
    local lobbySpawn = getLobbySpawn()

    if not lobbySpawn then
        return
    end

    for _, player in ipairs(getPlayers()) do
        local character = player.Character

        if character then
            teleportPlayer(player, lobbySpawn)
        end
    end
end

local function setupPlayer(player, spawnPoint)
    local character = loadCharacter(player)

    if not character then
        eliminatePlayer(player)
        return false
    end

    if not teleportPlayer(player, spawnPoint) then
        eliminatePlayer(player)
        return false
    end

    local humanoid = character:FindFirstChildOfClass("Humanoid")

    if not humanoid then
        eliminatePlayer(player)
        return false
    end

    humanoid.Died:Connect(function()
        eliminatePlayer(player)
    end)

    return true
end

local function finishRound()
    setState(STATES.ENDING)

    local alivePlayers = getAlivePlayers()

    if #alivePlayers == 1 then
        local winner = alivePlayers[1]

        Workspace:SetAttribute("WinnerName", winner.Name)
        Workspace:SetAttribute("WinnerUserId", winner.UserId)

        print("[RoundManager] Winner:", winner.Name)
    else
        Workspace:SetAttribute("WinnerName", "Draw")
        Workspace:SetAttribute("WinnerUserId", 0)

        print("[RoundManager] Round ended in a draw.")
    end

    task.wait(Config.ROUND_END_DELAY)

    cleanupMap()
    table.clear(activePlayers)

    returnPlayersToLobby()

    setTimer(0)
end

local function startRound()
    if getPlayerCount() < Config.MIN_PLAYERS then
        return false
    end

    local mapTemplate = getRandomMap()

    if not mapTemplate then
        return false
    end

    cleanupMap()

    currentMap = mapTemplate:Clone()
    currentMap.Name = Config.ACTIVE_MAP_NAME
    currentMap.Parent = Workspace

    local spawnPoints = getSpawnPoints(currentMap)

    if #spawnPoints == 0 then
        warn("[RoundManager] Map has no valid spawn points.")
        cleanupMap()
        return false
    end

    local participants = getPlayers()

    table.clear(activePlayers)

    for _, player in ipairs(participants) do
        activePlayers[player] = true
    end

    setState(STATES.IN_PROGRESS)

    Workspace:SetAttribute("WinnerName", "")
    Workspace:SetAttribute("WinnerUserId", 0)

    for _, player in ipairs(participants) do
        if isActive(player) then
            local spawnPoint = spawnPoints[
                RandomGenerator:NextInteger(1, #spawnPoints)
            ]

            setupPlayer(player, spawnPoint)
        end
    end

    print("[RoundManager] Round started on:", currentMap.Name)

    local deadline = os.clock() + Config.ROUND_TIME

    while os.clock() < deadline do
        local remaining = math.max(
            0,
            math.ceil(deadline - os.clock())
        )

        setTimer(remaining)

        local alivePlayers = getAlivePlayers()

        if #alivePlayers <= 1 then
            break
        end

        task.wait(0.5)
    end

    finishRound()

    return true
end

local function runIntermission()
    setState(STATES.INTERMISSION)

    for remaining = Config.INTERMISSION_TIME, 1, -1 do
        if getPlayerCount() < Config.MIN_PLAYERS then
            setState(STATES.WAITING)
            setTimer(0)
            return false
        end

        Workspace:SetAttribute("IntermissionTime", remaining)
        task.wait(1)
    end

    Workspace:SetAttribute("IntermissionTime", 0)

    return true
end

function RoundManager.Start()
    if roundRunning then
        warn("[RoundManager] Round manager is already running.")
        return
    end

    roundRunning = true

    print("[RoundManager] System initialized.")

    while true do
        if getPlayerCount() < Config.MIN_PLAYERS then
            setState(STATES.WAITING)
            setTimer(0)
            task.wait(1)
        else
            local intermissionFinished = runIntermission()

            if intermissionFinished then
                startRound()
            end

            task.wait(1)
        end
    end
end

Players.PlayerRemoving:Connect(function(player)
    eliminatePlayer(player)
end)

Players.PlayerAdded:Connect(function(player)
    if currentState == STATES.IN_PROGRESS then
        task.defer(function()
            local lobbySpawn = getLobbySpawn()

            if lobbySpawn and player.Parent == Players then
                local character = player.Character
                    or player.CharacterAdded:Wait()

                if player.Parent == Players then
                    teleportPlayer(player, lobbySpawn)
                end
            end
        end)
    end
end)

return RoundManager
