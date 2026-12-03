-- NEWTJ WAR-only | Standalone team-color ESP + player list
-- Delta / Android tablet friendly. No Farm, Warp, attack, or server Remote dependency.
-- Team colors: blue = same team, orange = enemy or unavailable team data.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local LocalPlayer = Players.LocalPlayer

if not LocalPlayer then
    warn("[NEWTJ WAR] LocalPlayer unavailable. Run this from a client context.")
    return
end

local GUI_NAME = "NEWTJ_WAR_Standalone"
local HIGHLIGHT_NAME = "NEWTJ_WAR_Highlight"
local PART_ESP_NAME = "NEWTJ_WAR_PartESP"
local BILLBOARD_NAME = "NEWTJ_WAR_TeamTag"
local running = true
local espEnabled = false
local listVisible = false
local connections = {}
local playerBindings = {}
local characterBindings = {}
local characterTokens = {}

local TEAM_COLORS = {
    Ally = Color3.fromRGB(70, 170, 255),
    Enemy = Color3.fromRGB(255, 145, 45)
}

local oldGui
pcall(function()
    oldGui = CoreGui:FindFirstChild(GUI_NAME)
    if oldGui then oldGui:Destroy() end
end)
pcall(function()
    local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    oldGui = playerGui and playerGui:FindFirstChild(GUI_NAME)
    if oldGui then oldGui:Destroy() end
end)

local function connect(signal, callback)
    local ok, connection = pcall(function()
        return signal:Connect(callback)
    end)
    if ok and connection then
        table.insert(connections, connection)
    end
    return connection
end

local function makeDraggable(frame, handle)
    local dragging = false
    local dragInput
    local dragStart
    local startPosition

    connect(handle.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPosition = frame.Position
            dragInput = input
        end
    end)

    connect(handle.InputEnded, function(input)
        if input == dragInput then
            dragging = false
            dragInput = nil
        end
    end)

    connect(UserInputService.InputChanged, function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            frame.Position = UDim2.new(
                startPosition.X.Scale, startPosition.X.Offset + delta.X,
                startPosition.Y.Scale, startPosition.Y.Offset + delta.Y
            )
        end
    end)
end

local function make(className, properties, parent)
    local object = Instance.new(className)
    for key, value in pairs(properties) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

local function rounded(parent, radius)
    make("UICorner", {CornerRadius = UDim.new(0, radius)}, parent)
end

local gui = make("ScreenGui", {
    Name = GUI_NAME,
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 9000,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling
}, nil)

local parented = false
pcall(function()
    if type(gethui) == "function" then
        gui.Parent = gethui()
        parented = gui.Parent ~= nil
    end
end)
if not parented then
    pcall(function()
        gui.Parent = CoreGui
        parented = gui.Parent ~= nil
    end)
end
if not parented then
    local playerGui = LocalPlayer:WaitForChild("PlayerGui", 10)
    if playerGui then
        gui.Parent = playerGui
        parented = true
    end
end
if not parented then
    gui:Destroy()
    warn("[NEWTJ WAR] Could not attach UI.")
    return
end

local panel = make("Frame", {
    Name = "WARPanel",
    Size = UDim2.fromOffset(196, 100),
    Position = UDim2.new(0, 18, 0.35, 0),
    BackgroundColor3 = Color3.fromRGB(35, 47, 42),
    BorderSizePixel = 0,
    Active = true
}, gui)
rounded(panel, 12)
make("UIStroke", {Color = Color3.fromRGB(110, 255, 135), Thickness = 1.5}, panel)

local header = make("Frame", {
    Name = "Header",
    Size = UDim2.new(1, 0, 0, 30),
    BackgroundColor3 = Color3.fromRGB(48, 75, 57),
    BorderSizePixel = 0,
    Active = true
}, panel)
rounded(header, 10)
make("TextLabel", {
    Size = UDim2.new(1, -70, 1, 0),
    Position = UDim2.fromOffset(10, 0),
    BackgroundTransparency = 1,
    Text = "WAR TEAM ESP",
    TextColor3 = Color3.fromRGB(255, 255, 255),
    TextSize = 14,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left
}, header)
local closeButton = make("TextButton", {
    Size = UDim2.fromOffset(26, 24),
    Position = UDim2.new(1, -30, 0, 3),
    BackgroundColor3 = Color3.fromRGB(170, 65, 65),
    Text = "×",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 19,
    Font = Enum.Font.GothamBold
}, header)
rounded(closeButton, 7)
makeDraggable(panel, header)

local minimizeButton = make("TextButton", {
    Name = "MinimizeButton",
    Size = UDim2.fromOffset(26, 24),
    Position = UDim2.new(1, -60, 0, 3),
    BackgroundColor3 = Color3.fromRGB(95, 115, 90),
    Text = "−",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 20,
    Font = Enum.Font.GothamBold
}, header)
rounded(minimizeButton, 7)

local function makeButton(text, x, y, width)
    local button = make("TextButton", {
        Size = UDim2.fromOffset(width, 36),
        Position = UDim2.fromOffset(x, y),
        BackgroundColor3 = Color3.fromRGB(75, 83, 78),
        Text = text,
        TextColor3 = Color3.new(1, 1, 1),
        TextSize = 13,
        Font = Enum.Font.GothamBold,
        AutoButtonColor = true
    }, panel)
    rounded(button, 8)
    return button
end

local espButton = makeButton("TEAM ESP: OFF", 8, 40, 86)
local listButton = makeButton("PLAYERS", 102, 40, 86)
local status = make("TextLabel", {
    Size = UDim2.new(1, -16, 0, 14),
    Position = UDim2.fromOffset(8, 80),
    BackgroundTransparency = 1,
    Text = "Client-only • team colors",
    TextColor3 = Color3.fromRGB(220, 230, 220),
    TextSize = 9,
    Font = Enum.Font.Gotham,
    TextXAlignment = Enum.TextXAlignment.Left
}, panel)

local listFrame = make("Frame", {
    Name = "PlayerList",
    Size = UDim2.fromOffset(252, 300),
    Position = UDim2.new(0, 248, 0.35, 0),
    BackgroundColor3 = Color3.fromRGB(32, 43, 38),
    BorderSizePixel = 0,
    Visible = false,
    Active = true
}, gui)
rounded(listFrame, 10)
make("UIStroke", {Color = Color3.fromRGB(110, 255, 135), Thickness = 1.2}, listFrame)
local listHeader = make("TextLabel", {
    Size = UDim2.new(1, -16, 0, 32),
    Position = UDim2.fromOffset(8, 2),
    BackgroundTransparency = 1,
    Text = "PLAYERS IN SERVER",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 13,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
    Active = true
}, listFrame)
makeDraggable(listFrame, listHeader)

local launcher = make("TextButton", {
    Name = "WARFloatingShortcut",
    Size = UDim2.fromOffset(46, 46),
    Position = UDim2.new(0, 18, 0.35, 0),
    BackgroundColor3 = Color3.fromRGB(48, 110, 68),
    Text = "WAR",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 12,
    Font = Enum.Font.GothamBold,
    Visible = false,
    Active = true,
    AutoButtonColor = true
}, gui)
rounded(launcher, 14)
make("UIStroke", {Color = Color3.fromRGB(110, 255, 135), Thickness = 1.5}, launcher)
makeDraggable(launcher, launcher)

connect(minimizeButton.Activated, function()
    launcher.Position = UDim2.new(
        panel.Position.X.Scale, panel.Position.X.Offset,
        panel.Position.Y.Scale, panel.Position.Y.Offset
    )
    panel.Visible = false
    listFrame.Visible = false
    launcher.Visible = true
end)

connect(launcher.Activated, function()
    panel.Visible = true
    listFrame.Visible = listVisible
    launcher.Visible = false
end)
local scrolling = make("ScrollingFrame", {
    Size = UDim2.new(1, -14, 1, -42),
    Position = UDim2.fromOffset(7, 36),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 5,
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y
}, listFrame)
make("UIListLayout", {
    Padding = UDim.new(0, 5),
    SortOrder = Enum.SortOrder.LayoutOrder
}, scrolling)

local function getTeamState(player)
    if LocalPlayer.Team ~= nil and player.Team ~= nil
        and player.Team == LocalPlayer.Team then
        return "ALLY", TEAM_COLORS.Ally
    end
    return "ENEMY", TEAM_COLORS.Enemy
end

local function removeVisuals(character)
    if not character then return end
    for _, item in ipairs(character:GetDescendants()) do
        if item.Name == HIGHLIGHT_NAME or item.Name == PART_ESP_NAME
            or item.Name == BILLBOARD_NAME then
            item:Destroy()
        end
    end
end

local function applyTeamVisual(player, character)
    if not espEnabled or player == LocalPlayer then return end
    character = character or player.Character
    if not character or player.Character ~= character then return end

    local _, color = getTeamState(player)

    -- Keep Highlight, and add per-part adornments like the proven Library ESP.
    local highlight = character:FindFirstChild(HIGHLIGHT_NAME)
    if not highlight then
        highlight = make("Highlight", {
            Name = HIGHLIGHT_NAME,
            Adornee = character,
            DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        }, character)
    end
    highlight.Adornee = character
    highlight.Enabled = true
    highlight.FillColor = color
    highlight.OutlineColor = color
    highlight.FillTransparency = 0.82
    highlight.OutlineTransparency = 0.05

    local anchor = character:FindFirstChild("Head")
        or character:FindFirstChild("HumanoidRootPart")
        or character:FindFirstChild("UpperTorso")
        or character:FindFirstChild("Torso")
    if not anchor then
        anchor = character:FindFirstChildWhichIsA("BasePart", true)
    end

    for _, part in ipairs(character:GetDescendants()) do
        if part:IsA("BasePart") then
            local adornment = part:FindFirstChild(PART_ESP_NAME)
            if not adornment then
                adornment = make("BoxHandleAdornment", {
                    Name = PART_ESP_NAME,
                    Adornee = part,
                    AlwaysOnTop = true,
                    ZIndex = 10,
                    Size = part.Size,
                    Transparency = 0.68
                }, part)
            end
            adornment.Adornee = part
            adornment.Size = part.Size
            adornment.Color3 = color
        end
    end

    if not anchor then return end
    local billboard = anchor:FindFirstChild(BILLBOARD_NAME)
    if not billboard then
        billboard = make("BillboardGui", {
            Name = BILLBOARD_NAME,
            Adornee = anchor,
            AlwaysOnTop = true,
            LightInfluence = 0,
            MaxDistance = 450,
            Size = UDim2.fromOffset(180, 26),
            StudsOffset = Vector3.new(0, 2.6, 0)
        }, anchor)
        make("TextLabel", {
            Name = "PlayerNameText",
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            TextStrokeTransparency = 0.25,
            TextStrokeColor3 = Color3.new(0, 0, 0),
            TextSize = 13,
            Font = Enum.Font.GothamBold
        }, billboard)
    end
    billboard.Adornee = anchor
    local label = billboard:FindFirstChild("PlayerNameText")
        or billboard:FindFirstChild("TeamText")
    if label then
        label.Name = "PlayerNameText"
        label.Text = player.DisplayName or player.Name
        label.TextColor3 = Color3.fromRGB(255, 255, 255)
    end
end

local function disconnectConnections(bindings)
    if not bindings then return end
    for _, connection in ipairs(bindings) do
        pcall(function() connection:Disconnect() end)
    end
end

local function disconnectCharacter(player)
    disconnectConnections(characterBindings[player])
    characterBindings[player] = nil
end

local function disconnectPlayer(player)
    disconnectConnections(playerBindings[player])
    disconnectCharacter(player)
    playerBindings[player] = nil
    characterTokens[player] = nil
end

local function trackPlayer(player, signal, callback)
    local connection = signal:Connect(callback)
    playerBindings[player] = playerBindings[player] or {}
    table.insert(playerBindings[player], connection)
    return connection
end

local function trackCharacter(player, signal, callback)
    local connection = signal:Connect(callback)
    characterBindings[player] = characterBindings[player] or {}
    table.insert(characterBindings[player], connection)
    return connection
end

local function watchCharacter(player, character)
    if not character then return end
    disconnectCharacter(player)
    characterTokens[player] = (characterTokens[player] or 0) + 1
    local token = characterTokens[player]
    removeVisuals(character)

    task.spawn(function()
        -- Highlight can be attached as soon as the Character exists.
        local deadline = os.clock() + 8
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        while not humanoid and os.clock() < deadline and player.Character == character do
            task.wait(0.15)
            humanoid = character:FindFirstChildOfClass("Humanoid")
        end
        if not running or not espEnabled or player.Character ~= character
            or characterTokens[player] ~= token then return end

        applyTeamVisual(player, character)

        if humanoid then
            trackCharacter(player, humanoid.Died, function()
                removeVisuals(character)
            end)
        end

        -- Head may stream/replicate after the rest of the character.
        local head = character:FindFirstChild("Head")
        local headDeadline = os.clock() + 8
        while not head and os.clock() < headDeadline
            and player.Character == character and characterTokens[player] == token do
            task.wait(0.15)
            head = character:FindFirstChild("Head")
        end
        if head and running and espEnabled and player.Character == character
            and characterTokens[player] == token then
            applyTeamVisual(player, character)
        end
    end)

    trackCharacter(player, character.DescendantAdded, function(child)
        if child:IsA("BasePart") or child.Name == "Humanoid" then
            task.defer(function()
                if running and espEnabled and player.Character == character
                    and characterTokens[player] == token then
                    applyTeamVisual(player, character)
                end
            end)
        end
    end)
end

local function bindPlayer(player)
    if player == LocalPlayer or playerBindings[player] then return end
    playerBindings[player] = {}

    trackPlayer(player, player.CharacterAdded, function(character)
        watchCharacter(player, character)
    end)
    trackPlayer(player, player.CharacterRemoving, function(character)
        removeVisuals(character)
        disconnectCharacter(player)
    end)
    trackPlayer(player, player:GetPropertyChangedSignal("Team"), function()
        if espEnabled and player.Character then
            applyTeamVisual(player, player.Character)
        end
    end)

    if player.Character then
        watchCharacter(player, player.Character)
    end
end

local function clearAllVisuals()
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            removeVisuals(player.Character)
        end
    end
end

local function updateList()
    for _, child in ipairs(scrolling:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end

    local others = {}
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            table.insert(others, player)
        end
    end
    table.sort(others, function(a, b)
        local aState = getTeamState(a)
        local bState = getTeamState(b)
        if aState ~= bState then return aState == "ALLY" end
        return a.Name:lower() < b.Name:lower()
    end)

    listHeader.Text = "PLAYERS IN SERVER (" .. tostring(#others) .. ")"
    for index, player in ipairs(others) do
        local state, color = getTeamState(player)
        local row = make("Frame", {
            Name = "PlayerRow",
            Size = UDim2.new(1, -2, 0, 42),
            BackgroundColor3 = Color3.fromRGB(54, 66, 59),
            BorderSizePixel = 0,
            LayoutOrder = index
        }, scrolling)
        rounded(row, 6)
        make("TextLabel", {
            Size = UDim2.new(0.57, -6, 1, 0),
            Position = UDim2.fromOffset(8, 0),
            BackgroundTransparency = 1,
            Text = player.DisplayName,
            TextColor3 = Color3.new(1, 1, 1),
            TextSize = 12,
            Font = Enum.Font.GothamBold,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd
        }, row)
        make("TextLabel", {
            Size = UDim2.new(0.43, -4, 1, 0),
            Position = UDim2.new(0.57, 0, 0, 0),
            BackgroundTransparency = 1,
            Text = state,
            TextColor3 = color,
            TextSize = 11,
            Font = Enum.Font.GothamBold,
            TextXAlignment = Enum.TextXAlignment.Right
        }, row)
    end
end

local function setESP(enabled)
    espEnabled = enabled
    espButton.Text = enabled and "TEAM ESP: ON" or "TEAM ESP: OFF"
    espButton.BackgroundColor3 = enabled
        and Color3.fromRGB(35, 145, 75)
        or Color3.fromRGB(75, 83, 78)

    if enabled then
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer then
                bindPlayer(player)
                if player.Character then watchCharacter(player, player.Character) end
            end
        end
        status.Text = "Team ESP active • Player Service events"
    else
        clearAllVisuals()
        status.Text = "Team ESP disabled"
    end
end

connect(espButton.Activated, function()
    setESP(not espEnabled)
end)

connect(listButton.Activated, function()
    listVisible = not listVisible
    listFrame.Visible = listVisible
    listButton.BackgroundColor3 = listVisible
        and Color3.fromRGB(35, 145, 75)
        or Color3.fromRGB(75, 83, 78)
    if listVisible then updateList() end
end)

connect(closeButton.Activated, function()
    running = false
    setESP(false)
    for _, connection in ipairs(connections) do
        pcall(function() connection:Disconnect() end)
    end
    for player in pairs(playerBindings) do
        disconnectPlayer(player)
    end
    gui:Destroy()
end)

-- Player Service lifecycle: bind current players, then future joins and respawns.
for _, player in ipairs(Players:GetPlayers()) do
    bindPlayer(player)
end

connect(Players.PlayerAdded, function(player)
    bindPlayer(player)
    task.defer(function()
        if running and listVisible then updateList() end
    end)
end)

connect(Players.PlayerRemoving, function(player)
    removeVisuals(player.Character)
    disconnectPlayer(player)
    task.defer(function()
        if running and listVisible then updateList() end
    end)
end)

-- Reconcile occasionally for characters/parts that stream in late; primary updates are event-driven.
task.spawn(function()
    while running and gui.Parent do
        task.wait(4)
        if espEnabled then
            for _, player in ipairs(Players:GetPlayers()) do
                if player ~= LocalPlayer then
                    bindPlayer(player)
                    if player.Character then
                        applyTeamVisual(player, player.Character)
                    end
                end
            end
        end
        if listVisible then updateList() end
    end
end)

print("[NEWTJ WAR] Standalone loaded. Team ESP and player list are ready.")
