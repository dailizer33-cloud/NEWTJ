-- NEWTJ MM2-only | Standalone client role ESP + player list
-- Delta / Android tablet friendly. No Farm, Warp, attack, or server Remote dependency.
-- Role labels use replicated Role attributes/StringValues when available; tool detection is heuristic only.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local LocalPlayer = Players.LocalPlayer

if not LocalPlayer then
    warn("[NEWTJ MM2] LocalPlayer unavailable. Run this from a client context.")
    return
end

local GUI_NAME = "NEWTJ_MM2_Standalone"
local HIGHLIGHT_NAME = "NEWTJ_MM2_Highlight"
local BILLBOARD_NAME = "NEWTJ_MM2_RoleTag"
local running = true
local espEnabled = false
local listVisible = false
local connections = {}
local roleCache = {}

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
    warn("[NEWTJ MM2] Could not attach UI.")
    return
end

local panel = make("Frame", {
    Name = "MM2Panel",
    Size = UDim2.fromOffset(220, 112),
    Position = UDim2.new(0, 18, 0.35, 0),
    BackgroundColor3 = Color3.fromRGB(35, 47, 42),
    BorderSizePixel = 0,
    Active = true
}, gui)
rounded(panel, 12)
make("UIStroke", {Color = Color3.fromRGB(110, 255, 135), Thickness = 1.5}, panel)

local header = make("Frame", {
    Name = "Header",
    Size = UDim2.new(1, 0, 0, 34),
    BackgroundColor3 = Color3.fromRGB(48, 75, 57),
    BorderSizePixel = 0,
    Active = true
}, panel)
rounded(header, 10)
local title = make("TextLabel", {
    Size = UDim2.new(1, -42, 1, 0),
    Position = UDim2.fromOffset(10, 0),
    BackgroundTransparency = 1,
    Text = "MM2 ROLE TOOLS",
    TextColor3 = Color3.fromRGB(255, 255, 255),
    TextSize = 14,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left
}, header)
local closeButton = make("TextButton", {
    Size = UDim2.fromOffset(28, 26),
    Position = UDim2.new(1, -32, 0, 4),
    BackgroundColor3 = Color3.fromRGB(170, 65, 65),
    Text = "×",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 20,
    Font = Enum.Font.GothamBold
}, header)
rounded(closeButton, 7)
makeDraggable(panel, header)

local function makeButton(text, x, y, width)
    local button = make("TextButton", {
        Size = UDim2.fromOffset(width, 42),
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

local espButton = makeButton("ROLE ESP: OFF", 10, 48, 96)
local listButton = makeButton("PLAYERS", 114, 48, 96)
local status = make("TextLabel", {
    Size = UDim2.new(1, -20, 0, 16),
    Position = UDim2.fromOffset(10, 92),
    BackgroundTransparency = 1,
    Text = "Client-only • waiting",
    TextColor3 = Color3.fromRGB(220, 230, 220),
    TextSize = 10,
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

local roleColors = {
    Murderer = Color3.fromRGB(255, 75, 80),
    Sheriff = Color3.fromRGB(80, 165, 255),
    Innocent = Color3.fromRGB(80, 225, 125),
    Unknown = Color3.fromRGB(255, 215, 100)
}

local function hasTool(player, names)
    local containers = {player.Character, player:FindFirstChildOfClass("Backpack")}
    for _, container in ipairs(containers) do
        if container then
            for _, item in ipairs(container:GetChildren()) do
                if item:IsA("Tool") and names[string.lower(item.Name)] then
                    return true
                end
            end
        end
    end
    return false
end

local function getRole(player)
    local value = player:GetAttribute("Role")
    if type(value) ~= "string" then
        local roleObject = player:FindFirstChild("Role")
        if roleObject and roleObject:IsA("StringValue") then
            value = roleObject.Value
        end
    end
    if type(value) == "string" then
        local normalized = string.lower(value)
        if normalized == "murderer" then return "Murderer", false end
        if normalized == "sheriff" then return "Sheriff", false end
        if normalized == "innocent" then return "Innocent", false end
    end

    local knife = hasTool(player, {knife = true, murdererknife = true})
    local gun = hasTool(player, {gun = true, sheriffgun = true, revolver = true})
    if knife and not gun then return "Murderer", true end
    if gun and not knife then return "Sheriff", true end
    return "Unknown", true
end

local function removeVisuals(character)
    if not character then return end
    for _, child in ipairs(character:GetChildren()) do
        if child.Name == HIGHLIGHT_NAME or child.Name == BILLBOARD_NAME then
            child:Destroy()
        end
    end
    local head = character:FindFirstChild("Head")
    if head then
        local tag = head:FindFirstChild(BILLBOARD_NAME)
        if tag then tag:Destroy() end
    end
end

local function applyRoleVisual(player)
    local character = player.Character
    if not character then return end
    local role, inferred = getRole(player)
    local color = roleColors[role] or roleColors.Unknown
    local highlight = character:FindFirstChild(HIGHLIGHT_NAME)
    if not highlight then
        highlight = make("Highlight", {
            Name = HIGHLIGHT_NAME,
            Adornee = character,
            DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        }, character)
    end
    highlight.Enabled = true
    highlight.FillColor = color
    highlight.OutlineColor = color
    highlight.FillTransparency = 0.72
    highlight.OutlineTransparency = 0.08

    local head = character:FindFirstChild("Head")
    if head then
        local billboard = head:FindFirstChild(BILLBOARD_NAME)
        if not billboard then
            billboard = make("BillboardGui", {
                Name = BILLBOARD_NAME,
                Adornee = head,
                AlwaysOnTop = true,
                LightInfluence = 0,
                MaxDistance = 450,
                Size = UDim2.fromOffset(180, 26),
                StudsOffset = Vector3.new(0, 3.2, 0)
            }, head)
            make("TextLabel", {
                Name = "RoleText",
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                TextStrokeTransparency = 0.35,
                TextStrokeColor3 = Color3.new(0, 0, 0),
                TextSize = 13,
                Font = Enum.Font.GothamBold
            }, billboard)
        end
        local label = billboard:FindFirstChild("RoleText")
        if label then
            label.Text = role .. (inferred and " ?" or "")
            label.TextColor3 = color
        end
    end
    roleCache[player] = {role = role, inferred = inferred}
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
        if player ~= LocalPlayer then table.insert(others, player) end
    end
    table.sort(others, function(a, b)
        local ar = getRole(a)
        local br = getRole(b)
        local order = {Murderer = 1, Sheriff = 2, Innocent = 3, Unknown = 4}
        if order[ar] ~= order[br] then return order[ar] < order[br] end
        return a.Name:lower() < b.Name:lower()
    end)
    listHeader.Text = "PLAYERS IN SERVER (" .. tostring(#others) .. ")"
    for index, player in ipairs(others) do
        local role, inferred = getRole(player)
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
            Text = role .. (inferred and " ?" or ""),
            TextColor3 = roleColors[role] or roleColors.Unknown,
            TextSize = 11,
            Font = Enum.Font.GothamBold,
            TextXAlignment = Enum.TextXAlignment.Right
        }, row)
    end
end

local function setESP(enabled)
    espEnabled = enabled
    espButton.Text = enabled and "ROLE ESP: ON" or "ROLE ESP: OFF"
    espButton.BackgroundColor3 = enabled and Color3.fromRGB(35, 145, 75) or Color3.fromRGB(75, 83, 78)
    if enabled then
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer then applyRoleVisual(player) end
        end
        status.Text = "Role ESP active • client only"
    else
        clearAllVisuals()
        status.Text = "Role ESP disabled"
    end
end

connect(espButton.Activated, function()
    setESP(not espEnabled)
end)
connect(listButton.Activated, function()
    listVisible = not listVisible
    listFrame.Visible = listVisible
    listButton.BackgroundColor3 = listVisible and Color3.fromRGB(35, 145, 75) or Color3.fromRGB(75, 83, 78)
    if listVisible then updateList() end
end)
connect(closeButton.Activated, function()
    running = false
    setESP(false)
    for _, connection in ipairs(connections) do
        pcall(function() connection:Disconnect() end)
    end
    gui:Destroy()
end)

connect(Players.PlayerAdded, function(player)
    connect(player.CharacterAdded, function()
        task.wait(0.6)
        if running and espEnabled then applyRoleVisual(player) end
    end)
    task.defer(function()
        if running and listVisible then updateList() end
    end)
end)
connect(Players.PlayerRemoving, function(player)
    roleCache[player] = nil
    task.defer(function()
        if running and listVisible then updateList() end
    end)
end)
for _, player in ipairs(Players:GetPlayers()) do
    if player ~= LocalPlayer then
        connect(player.CharacterAdded, function()
            task.wait(0.6)
            if running and espEnabled then applyRoleVisual(player) end
        end)
    end
end

task.spawn(function()
    while running and gui.Parent do
        task.wait(0.65)
        if espEnabled then
            for _, player in ipairs(Players:GetPlayers()) do
                if player ~= LocalPlayer and player.Character then
                    applyRoleVisual(player)
                end
            end
        end
    end
end)

task.spawn(function()
    while running and gui.Parent do
        task.wait(1.25)
        if listVisible then updateList() end
    end
end)

print("[NEWTJ MM2] Standalone loaded. Role ESP and player list are ready.")
