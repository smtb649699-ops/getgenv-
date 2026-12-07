--==================================================
-- TIMEBOMB ANKLEBREAK
-- PROJECT TIMEBOMB
-- Standalone Executor-Compatible Luau
--==================================================

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local TeleportService = game:GetService("TeleportService")
local MarketplaceService = game:GetService("MarketplaceService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

--==================================================
-- CONFIGURATION
--==================================================

local HOP_INTERVAL = 30 * 60
local LOW_PLAYER_LIMIT = 2
local HOP_RETRY_COOLDOWN = 60
local AUTO_HOP = true

--==================================================
-- STATE
--==================================================

local StartedAt = os.clock()
local SessionKills = 0
local TotalKills = 0
local LastKills = nil

local HopBusy = false
local Alive = true
local CurrentPage = 1

local LastHop = os.clock()
local LastLowPlayerHop = 0

local PlaceId = game.PlaceId
local GameId = game.GameId
local JobId = game.JobId

local GameName = "Loading game..."

local Connections = {}
local TweenObjects = {}

--==================================================
-- GUI CLEANUP
--==================================================

local function disconnectAll()
    for _, connection in ipairs(Connections) do
        pcall(function()
            connection:Disconnect()
        end)
    end

    table.clear(Connections)

    for _, tween in ipairs(TweenObjects) do
        pcall(function()
            tween:Cancel()
        end)
    end

    table.clear(TweenObjects)
end

local function connect(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(Connections, connection)
    return connection
end

local old

pcall(function()
    old = CoreGui:FindFirstChild("TimebombAnklebreak")
end)

if old then
    old:Destroy()
end

--==================================================
-- GUI PARENT
--==================================================

local gui = Instance.new("ScreenGui")
gui.Name = "TimebombAnklebreak"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local parentSuccess = pcall(function()
    gui.Parent = CoreGui
end)

if not parentSuccess or not gui.Parent then
    pcall(function()
        if gethui then
            gui.Parent = gethui()
        end
    end)
end

if not gui.Parent then
    gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
end

--==================================================
-- HELPERS
--==================================================

local function create(class, props, parent)
    local obj = Instance.new(class)

    for key, value in pairs(props) do
        obj[key] = value
    end

    obj.Parent = parent
    return obj
end

local function corner(object, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 10)
    c.Parent = object
    return c
end

local function stroke(object, color, thickness)
    local s = Instance.new("UIStroke")
    s.Color = color
    s.Thickness = thickness or 1
    s.Parent = object
    return s
end

local function tween(object, duration, properties, style, direction)
    local t = TweenService:Create(
        object,
        TweenInfo.new(
            duration,
            style or Enum.EasingStyle.Quart,
            direction or Enum.EasingDirection.Out
        ),
        properties
    )

    table.insert(TweenObjects, t)
    t:Play()

    return t
end

--==================================================
-- COLORS
--==================================================

local BLUE = Color3.fromRGB(95, 175, 255)
local LIGHT_BLUE = Color3.fromRGB(220, 240, 255)
local WHITE = Color3.fromRGB(255, 255, 255)
local DARK = Color3.fromRGB(246, 250, 255)
local TEXT = Color3.fromRGB(35, 55, 75)
local MUTED = Color3.fromRGB(115, 135, 155)
local GREEN = Color3.fromRGB(35, 180, 105)
local RED = Color3.fromRGB(210, 75, 75)
local ORANGE = Color3.fromRGB(220, 150, 60)

--==================================================
-- MAIN WINDOW
--==================================================

local main = create("Frame", {
    Name = "Main",
    Size = UDim2.fromOffset(350, 440),
    Position = UDim2.new(0.5, -175, 0.5, -220),
    BackgroundColor3 = WHITE,
    BorderSizePixel = 0,
    ClipsDescendants = true,
}, gui)

corner(main, 14)
stroke(main, BLUE, 1.5)

local mainScale = create("UIScale", {
    Scale = 0.8
}, main)

--==================================================
-- HEADER
--==================================================

local header = create("Frame", {
    Size = UDim2.new(1, 0, 0, 72),
    BackgroundColor3 = DARK,
    BorderSizePixel = 0,
}, main)

local headerDrag = create("TextButton", {
    Size = UDim2.new(1, -85, 1, 0),
    BackgroundTransparency = 1,
    Text = "",
    AutoButtonColor = false,
}, header)

create("TextLabel", {
    Position = UDim2.fromOffset(14, 8),
    Size = UDim2.new(1, -20, 0, 20),
    BackgroundTransparency = 1,
    Text = "PROJECT TIMEBOMB",
    TextColor3 = BLUE,
    Font = Enum.Font.GothamBold,
    TextSize = 12,
    TextXAlignment = Enum.TextXAlignment.Left,
}, header)

create("TextLabel", {
    Position = UDim2.fromOffset(14, 29),
    Size = UDim2.new(1, -100, 0, 27),
    BackgroundTransparency = 1,
    Text = "TIMEBOMB ANKLEBREAK",
    TextColor3 = TEXT,
    Font = Enum.Font.GothamBold,
    TextSize = 17,
    TextXAlignment = Enum.TextXAlignment.Left,
}, header)

local minimize = create("TextButton", {
    Position = UDim2.new(1, -75, 0, 12),
    Size = UDim2.fromOffset(27, 27),
    BackgroundColor3 = LIGHT_BLUE,
    Text = "-",
    TextColor3 = TEXT,
    Font = Enum.Font.GothamBold,
    TextSize = 20,
    AutoButtonColor = false,
}, header)

corner(minimize, 7)

local close = create("TextButton", {
    Position = UDim2.new(1, -40, 0, 12),
    Size = UDim2.fromOffset(27, 27),
    BackgroundColor3 = Color3.fromRGB(255, 225, 225),
    Text = "X",
    TextColor3 = RED,
    Font = Enum.Font.GothamBold,
    TextSize = 12,
    AutoButtonColor = false,
}, header)

corner(close, 7)

--==================================================
-- PAGE CONTAINER
--==================================================

local pageContainer = create("Frame", {
    Position = UDim2.fromOffset(0, 78),
    Size = UDim2.new(1, 0, 1, -133),
    BackgroundTransparency = 1,
    ClipsDescendants = true,
}, main)

local pages = {}

local function createPage(index)
    local page = create("Frame", {
        Name = "Page" .. index,
        Size = UDim2.new(1, 0, 1, 0),
        Position = UDim2.new(index - 1, 0, 0, 0),
        BackgroundTransparency = 1,
    }, pageContainer)

    pages[index] = page
    return page
end

local mainPage = createPage(1)
local gamePage = createPage(2)
local settingsPage = createPage(3)

local function createCard(parent, y, height)
    local card = create("Frame", {
        Position = UDim2.fromOffset(12, y),
        Size = UDim2.new(1, -24, 0, height),
        BackgroundColor3 = DARK,
        BorderSizePixel = 0,
    }, parent)

    corner(card, 9)
    return card
end

local function createLabel(parent, text, position, size, color, textSize)
    return create("TextLabel", {
        Position = position,
        Size = size,
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = color or TEXT,
        Font = Enum.Font.GothamMedium,
        TextSize = textSize or 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextWrapped = true,
    }, parent)
end

--==================================================
-- PAGE 1: KILL TRACKER
--==================================================

createLabel(
    mainPage,
    "KILL STATISTICS",
    UDim2.fromOffset(15, 2),
    UDim2.new(1, -30, 0, 23),
    MUTED,
    11
)

local sessionCard = createCard(mainPage, 30, 65)

createLabel(
    sessionCard,
    "SESSION KILLS",
    UDim2.fromOffset(12, 8),
    UDim2.new(1, -24, 0, 18),
    MUTED,
    11
)

local sessionValue = createLabel(
    sessionCard,
    "0",
    UDim2.fromOffset(12, 27),
    UDim2.new(1, -24, 0, 30),
    BLUE,
    23
)

sessionValue.Font = Enum.Font.GothamBold

local totalCard = createCard(mainPage, 104, 65)

createLabel(
    totalCard,
    "TOTAL KILLS",
    UDim2.fromOffset(12, 8),
    UDim2.new(1, -24, 0, 18),
    MUTED,
    11
)

local totalValue = createLabel(
    totalCard,
    "0",
    UDim2.fromOffset(12, 27),
    UDim2.new(1, -24, 0, 30),
    TEXT,
    23
)

totalValue.Font = Enum.Font.GothamBold

local hourlyCard = createCard(mainPage, 178, 65)

createLabel(
    hourlyCard,
    "KILLS PER HOUR",
    UDim2.fromOffset(12, 8),
    UDim2.new(1, -24, 0, 18),
    MUTED,
    11
)

local hourlyValue = createLabel(
    hourlyCard,
    "0.0",
    UDim2.fromOffset(12, 27),
    UDim2.new(1, -24, 0, 30),
    BLUE,
    23
)

hourlyValue.Font = Enum.Font.GothamBold

local sessionTime = createLabel(
    mainPage,
    "SESSION TIME: 00:00:00",
    UDim2.fromOffset(15, 250),
    UDim2.new(1, -30, 0, 23),
    MUTED,
    11
)

local trackerStatus = createLabel(
    mainPage,
    "TRACKER: WAITING FOR LEADERSTATS",
    UDim2.fromOffset(15, 276),
    UDim2.new(1, -30, 0, 22),
    BLUE,
    10
)

--==================================================
-- PAGE 2: GAME INFORMATION
--==================================================

createLabel(
    gamePage,
    "GAME INFORMATION",
    UDim2.fromOffset(15, 2),
    UDim2.new(1, -30, 0, 23),
    MUTED,
    11
)

local thumbnail = create("ImageLabel", {
    Position = UDim2.fromOffset(15, 31),
    Size = UDim2.fromOffset(96, 96),
    BackgroundColor3 = LIGHT_BLUE,
    Image = "rbxthumb://type=GameIcon&id=" .. GameId .. "&w=512&h=512",
    ScaleType = Enum.ScaleType.Crop,
}, gamePage)

corner(thumbnail, 10)

local gameName = createLabel(
    gamePage,
    "Loading game...",
    UDim2.fromOffset(122, 38),
    UDim2.new(1, -137, 0, 55),
    TEXT,
    14
)

gameName.Font = Enum.Font.GothamBold

createLabel(
    gamePage,
    "CURRENT EXPERIENCE",
    UDim2.fromOffset(122, 94),
    UDim2.new(1, -137, 0, 20),
    MUTED,
    9
)

local function infoRow(y, titleText, value)
    local card = createCard(gamePage, y, 35)

    createLabel(
        card,
        titleText,
        UDim2.fromOffset(10, 3),
        UDim2.new(0.32, 0, 1, -6),
        MUTED,
        10
    )

    local valueLabel = createLabel(
        card,
        tostring(value),
        UDim2.new(0.32, 0, 0, 3),
        UDim2.new(0.68, -10, 1, -6),
        TEXT,
        9
    )

    valueLabel.TextXAlignment = Enum.TextXAlignment.Right

    return valueLabel
end

local placeValue = infoRow(135, "PLACE ID", PlaceId)
local gameIdValue = infoRow(176, "GAME ID", GameId)
local jobValue = infoRow(217, "JOB ID", JobId)
local playerValue = infoRow(258, "PLAYERS", "0 / 0")

--==================================================
-- PAGE 3: SETTINGS
--==================================================

createLabel(
    settingsPage,
    "SERVER SETTINGS",
    UDim2.fromOffset(15, 2),
    UDim2.new(1, -30, 0, 23),
    MUTED,
    11
)

local autoCard = createCard(settingsPage, 32, 65)

createLabel(
    autoCard,
    "AUTOMATIC SERVER HOP",
    UDim2.fromOffset(12, 7),
    UDim2.new(0.7, 0, 0, 20),
    TEXT,
    12
)

local autoStatus = createLabel(
    autoCard,
    "ENABLED",
    UDim2.fromOffset(12, 32),
    UDim2.new(0.7, 0, 0, 20),
    GREEN,
    11
)

local toggle = create("TextButton", {
    Position = UDim2.new(1, -82, 0, 16),
    Size = UDim2.fromOffset(68, 32),
    BackgroundColor3 = Color3.fromRGB(65, 190, 125),
    Text = "ON",
    TextColor3 = WHITE,
    Font = Enum.Font.GothamBold,
    TextSize = 12,
    AutoButtonColor = false,
}, autoCard)

corner(toggle, 8)

local intervalCard = createCard(settingsPage, 107, 58)

createLabel(
    intervalCard,
    "TIME INTERVAL",
    UDim2.fromOffset(12, 4),
    UDim2.new(1, -24, 0, 20),
    MUTED,
    10
)

createLabel(
    intervalCard,
    "30 MINUTES",
    UDim2.fromOffset(12, 26),
    UDim2.new(1, -24, 0, 23),
    TEXT,
    13
)

local playerCard = createCard(settingsPage, 174, 58)

createLabel(
    playerCard,
    "LOW PLAYER TRIGGER",
    UDim2.fromOffset(12, 4),
    UDim2.new(1, -24, 0, 20),
    MUTED,
    10
)

createLabel(
    playerCard,
    "2 OR FEWER PLAYERS",
    UDim2.fromOffset(12, 26),
    UDim2.new(1, -24, 0, 23),
    TEXT,
    13
)

local hopNow = create("TextButton", {
    Position = UDim2.fromOffset(12, 244),
    Size = UDim2.new(1, -24, 0, 43),
    BackgroundColor3 = BLUE,
    Text = "HOP NOW",
    TextColor3 = WHITE,
    Font = Enum.Font.GothamBold,
    TextSize = 13,
    AutoButtonColor = false,
}, settingsPage)

corner(hopNow, 9)

local hopInfo = createLabel(
    settingsPage,
    "AUTO HOP CHECKS EVERY 5 SECONDS",
    UDim2.fromOffset(15, 284),
    UDim2.new(1, -30, 0, 20),
    MUTED,
    9
)

--==================================================
-- NAVIGATION
--==================================================

local nav = create("Frame", {
    Position = UDim2.new(0, 0, 1, -49),
    Size = UDim2.new(1, 0, 0, 49),
    BackgroundColor3 = DARK,
    BorderSizePixel = 0,
}, main)

local navButtons = {}

local navNames = {
    "MAIN",
    "GAME INFO",
    "SETTINGS"
}

local function updateNav()
    for i, button in ipairs(navButtons) do
        local selected = CurrentPage == i

        button.BackgroundColor3 = selected and LIGHT_BLUE or DARK
        button.TextColor3 = selected and BLUE or MUTED
    end
end

local function goPage(index)
    if index < 1 or index > 3 then
        return
    end

    CurrentPage = index

    for i, page in ipairs(pages) do
        local target = UDim2.new(i - index, 0, 0, 0)

        tween(
            page,
            0.25,
            {Position = target},
            Enum.EasingStyle.Quart
        )
    end

    updateNav()
end

for i, name in ipairs(navNames) do
    local button = create("TextButton", {
        Position = UDim2.new((i - 1) / 3, 4, 0, 7),
        Size = UDim2.new(1 / 3, -8, 0, 35),
        BackgroundColor3 = DARK,
        Text = name,
        TextColor3 = MUTED,
        Font = Enum.Font.GothamBold,
        TextSize = 10,
        AutoButtonColor = false,
    }, nav)

    corner(button, 7)

    connect(button.MouseButton1Click, function()
        goPage(i)
    end)

    navButtons[i] = button
end

updateNav()

--==================================================
-- SWIPE NAVIGATION
--==================================================

local swipeStart = nil
local swipeInput = nil

connect(pageContainer.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.Touch then
        swipeStart = input.Position
        swipeInput = input
    end
end)

connect(UserInputService.InputEnded, function(input)
    if not swipeStart or input ~= swipeInput then
        return
    end

    local delta = input.Position.X - swipeStart.X

    if math.abs(delta) > 65 then
        if delta < 0 then
            goPage(math.min(CurrentPage + 1, 3))
        else
            goPage(math.max(CurrentPage - 1, 1))
        end
    end

    swipeStart = nil
    swipeInput = nil
end)

--==================================================
-- MAIN WINDOW DRAGGING
--==================================================

local dragging = false
local dragStart
local startPosition
local dragInput

connect(headerDrag.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        dragging = true
        dragStart = input.Position
        startPosition = main.Position
    end
end)

connect(headerDrag.InputChanged, function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then

        dragInput = input
    end
end)

connect(UserInputService.InputChanged, function(input)
    if not dragging then
        return
    end

    if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then

        if input.UserInputType == Enum.UserInputType.Touch
            or input == dragInput then

            local delta = input.Position - dragStart

            main.Position = UDim2.new(
                startPosition.X.Scale,
                startPosition.X.Offset + delta.X,
                startPosition.Y.Scale,
                startPosition.Y.Offset + delta.Y
            )
        end
    end
end)

connect(UserInputService.InputEnded, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        dragging = false
        dragInput = nil
    end
end)

--==================================================
-- FLOATING 2DMS ICON
--==================================================

local floating = create("TextButton", {
    Name = "2dms",
    Size = UDim2.fromOffset(54, 54),
    Position = UDim2.new(0, 18, 0.55, 0),
    BackgroundColor3 = Color3.fromRGB(230, 244, 255),
    Text = "2dms",
    TextColor3 = BLUE,
    Font = Enum.Font.GothamBold,
    TextSize = 13,
    AutoButtonColor = false,
    Visible = false,
}, gui)

corner(floating, 18)
stroke(floating, BLUE, 1.5)

local iconDragging = false
local iconMoved = false
local iconStart
local iconPosition
local iconInput

--==================================================
-- OPEN / CLOSE / MINIMIZE
--==================================================

local function openGUI()
    if not Alive then
        return
    end

    floating.Visible = false
    main.Visible = true

    mainScale.Scale = 0.75

    tween(
        mainScale,
        0.35,
        {Scale = 1},
        Enum.EasingStyle.Back
    )
end

local function minimizeGUI()
    if not Alive or not main.Visible then
        return
    end

    local t = tween(
        mainScale,
        0.2,
        {Scale = 0.75},
        Enum.EasingStyle.Quart,
        Enum.EasingDirection.In
    )

    t.Completed:Wait()

    if not Alive then
        return
    end

    main.Visible = false
    floating.Visible = true
end

local function closeGUI()
    if not Alive then
        return
    end

    Alive = false

    disconnectAll()

    gui:Destroy()
end

connect(minimize.MouseButton1Click, minimizeGUI)
connect(close.MouseButton1Click, closeGUI)

connect(floating.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        iconDragging = true
        iconMoved = false
        iconStart = input.Position
        iconPosition = floating.Position
        iconInput = input
    end
end)

connect(UserInputService.InputChanged, function(input)
    if not iconDragging then
        return
    end

    if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then

        if input.UserInputType == Enum.UserInputType.Touch
            or iconInput.UserInputType == Enum.UserInputType.MouseButton1 then

            local delta = input.Position - iconStart

            if delta.Magnitude > 7 then
                iconMoved = true
            end

            floating.Position = UDim2.new(
                iconPosition.X.Scale,
                iconPosition.X.Offset + delta.X,
                iconPosition.Y.Scale,
                iconPosition.Y.Offset + delta.Y
            )
        end
    end
end)

connect(UserInputService.InputEnded, function(input)
    if not iconDragging then
        return
    end

    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        if input.UserInputType == Enum.UserInputType.Touch
            or iconInput.UserInputType == Enum.UserInputType.MouseButton1 then

            iconDragging = false

            if not iconMoved then
                openGUI()
            end

            iconInput = nil
        end
    end
end)

--==================================================
-- KILL DETECTION
--==================================================

local function findKills()
    local stats = LocalPlayer:FindFirstChild("leaderstats")

    if not stats then
        return nil
    end

    for _, value in ipairs(stats:GetChildren()) do
        if string.lower(value.Name) == "kills" then
            if value:IsA("IntValue") or value:IsA("NumberValue") then
                return value
            end
        end
    end

    return nil
end

task.spawn(function()
    while Alive do
        local kills = findKills()

        if kills then
            local current = tonumber(kills.Value) or 0

            if LastKills == nil then
                LastKills = current
            elseif current > LastKills then
                SessionKills += current - LastKills
                LastKills = current
            elseif current < LastKills then
                -- Counter reset: establish a new baseline.
                LastKills = current
            end

            TotalKills = current

            trackerStatus.Text = "TRACKER: CONNECTED"
            trackerStatus.TextColor3 = GREEN
        else
            trackerStatus.Text = "TRACKER: WAITING FOR LEADERSTATS"
            trackerStatus.TextColor3 = ORANGE
            LastKills = nil
        end

        local elapsed = math.max(os.clock() - StartedAt, 1)
        local rate = SessionKills / (elapsed / 3600)

        sessionValue.Text = tostring(SessionKills)
        totalValue.Text = tostring(TotalKills)
        hourlyValue.Text = string.format("%.1f", rate)

        local hours = math.floor(elapsed / 3600)
        local minutes = math.floor((elapsed % 3600) / 60)
        local seconds = math.floor(elapsed % 60)

        sessionTime.Text = string.format(
            "SESSION TIME: %02d:%02d:%02d",
            hours,
            minutes,
            seconds
        )

        task.wait(1)
    end
end)

--==================================================
-- GAME INFORMATION
--==================================================

task.spawn(function()
    local success, result = pcall(function()
        return MarketplaceService:GetProductInfo(PlaceId)
    end)

    if not Alive then
        return
    end

    if success and result then
        GameName = result.Name or "Unknown Game"
    else
        GameName = "Unknown Game"
    end

    gameName.Text = GameName
end)

task.spawn(function()
    while Alive do
        local count = #Players:GetPlayers()
        local maximum = Players.MaxPlayers

        playerValue.Text = tostring(count) .. " / " .. tostring(maximum)

        placeValue.Text = tostring(PlaceId)
        gameIdValue.Text = tostring(GameId)
        jobValue.Text = tostring(JobId)

        task.wait(3)
    end
end)

--==================================================
-- TELEPORT STATUS HANDLING
--==================================================

connect(TeleportService.TeleportInitFailed, function(
    player,
    result,
    errorMessage,
    targetPlaceId
)
    if player ~= LocalPlayer then
        return
    end

    if targetPlaceId ~= PlaceId then
        return
    end

    HopBusy = false

    if Alive then
        hopInfo.Text = "TELEPORT FAILED: " .. tostring(result)
        hopInfo.TextColor3 = RED
    end
end)

--==================================================
-- TELEPORT REQUEST
--==================================================

local function hop()
    if not Alive or HopBusy then
        return
    end

    HopBusy = true
    LastHop = os.clock()

    hopInfo.Text = "TELEPORT REQUESTED..."
    hopInfo.TextColor3 = BLUE

    local success, err = pcall(function()
        TeleportService:Teleport(PlaceId, LocalPlayer)
    end)

    if not success then
        HopBusy = false
        hopInfo.Text = "TELEPORT ERROR: " .. tostring(err)
        hopInfo.TextColor3 = RED
        return
    end

    task.delay(15, function()
        if Alive and HopBusy then
            HopBusy = false
            hopInfo.Text = "REQUEST TIMED OUT - RETRY AVAILABLE"
            hopInfo.TextColor3 = ORANGE
        end
    end)
end

--==================================================
-- AUTO HOP SETTINGS
--==================================================

connect(toggle.MouseButton1Click, function()
    AUTO_HOP = not AUTO_HOP

    if AUTO_HOP then
        toggle.Text = "ON"
        toggle.BackgroundColor3 = Color3.fromRGB(65, 190, 125)

        autoStatus.Text = "ENABLED"
        autoStatus.TextColor3 = GREEN
    else
        toggle.Text = "OFF"
        toggle.BackgroundColor3 = RED

        autoStatus.Text = "DISABLED"
        autoStatus.TextColor3 = RED
    end
end)

connect(hopNow.MouseButton1Click, hop)

task.spawn(function()
    while Alive do
        if AUTO_HOP and not HopBusy then
            local count = #Players:GetPlayers()
            local now = os.clock()

            if count <= LOW_PLAYER_LIMIT then
                if now - LastLowPlayerHop >= HOP_RETRY_COOLDOWN then
                    LastLowPlayerHop = now
                    hopInfo.Text = "LOW PLAYER COUNT DETECTED"
                    hop()
                end

            elseif now - LastHop >= HOP_INTERVAL then
                hopInfo.Text = "30 MINUTE INTERVAL REACHED"
                hop()
            end
        end

        task.wait(5)
    end
end)

--==================================================
-- STARTUP ANIMATION
--==================================================

mainScale.Scale = 0.75

tween(
    mainScale,
    0.45,
    {Scale = 1},
    Enum.EasingStyle.Back
)

print("[PROJECT TIMEBOMB] TIMEBOMB ANKLEBREAK loaded")
print("[PROJECT TIMEBOMB] Place ID:", PlaceId)
print("[PROJECT TIMEBOMB] Game ID:", GameId)
print("[PROJECT TIMEBOMB] Job ID:", JobId)
