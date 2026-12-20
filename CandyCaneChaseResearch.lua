-- GAG CANDY CANE CHASE RESEARCH SCANNER (READ-ONLY)
-- Captures the live CandyCaneChase event ID and progress from client-visible DataStream events.
-- Scans Workspace for Candy/Cane-named objects and reports their paths/positions.
-- Does NOT move the character, teleport, fire Collect, or invoke Claim.
-- Use only in a place you own or are authorized to inspect.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local workspaceRef = game:GetService("Workspace")

local old = playerGui:FindFirstChild("GAG_CandyCane_Research_Scanner")
if old then old:Destroy() end

local env = _G
pcall(function()
    if type(getgenv) == "function" then
        local g = getgenv()
        if type(g) == "table" then env = g end
    end
end)
if type(env.GAG_CandyCane_Research_Close) == "function" then
    pcall(env.GAG_CandyCane_Research_Close)
end

local state = {
    alive = true,
    active = false,
    activeText = "Waiting for RainStarted",
    rainId = "Unknown",
    candyCanes = "Unknown",
    rainCollected = "Unknown",
    rewardsClaimed = "Unknown",
    lastEffect = "None",
    lastNotification = "None",
    lastUpdate = "No matching DataStream update yet",
    scanAt = "Not scanned",
    objectCount = 0,
    connections = {},
    report = "",
}

local function connect(signal, callback)
    local ok, connection = pcall(function()
        return signal:Connect(callback)
    end)
    if ok and connection then
        table.insert(state.connections, connection)
    end
end

local function safeText(value)
    local s = tostring(value or ""):gsub("[%c]", " ")
    if #s > 220 then s = s:sub(1, 220) .. "..." end
    return s
end

local function pathOf(object)
    local parts = {}
    local node = object
    for _ = 1, 12 do
        if not node then break end
        table.insert(parts, 1, node.Name)
        node = node.Parent
    end
    if node then table.insert(parts, 1, "...") end
    return table.concat(parts, "/")
end

local function positionOf(object)
    local ok, position = pcall(function()
        if object:IsA("BasePart") then
            return object.Position
        elseif object:IsA("Model") then
            return object:GetPivot().Position
        end
        return nil
    end)
    if ok and position then
        return string.format("%.1f, %.1f, %.1f", position.X, position.Y, position.Z)
    end
    return "No BasePart/Model position"
end

local function make(className, properties, parent)
    local object = Instance.new(className)
    for key, value in pairs(properties or {}) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

local gui = make("ScreenGui", {
    Name = "GAG_CandyCane_Research_Scanner",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 990,
}, playerGui)

local frame = make("Frame", {
    Size = UDim2.fromOffset(350, 285),
    Position = UDim2.new(0.5, -175, 0.5, -142),
    BackgroundColor3 = Color3.fromRGB(25, 18, 28),
    BorderSizePixel = 0,
    Active = true,
}, gui)
make("UICorner", {CornerRadius = UDim.new(0, 10)}, frame)
make("UIStroke", {Color = Color3.fromRGB(165, 73, 91), Thickness = 1}, frame)

local header = make("Frame", {
    Size = UDim2.new(1, 0, 0, 34),
    BackgroundColor3 = Color3.fromRGB(52, 27, 39),
    BorderSizePixel = 0,
    Active = true,
}, frame)
make("UICorner", {CornerRadius = UDim.new(0, 10)}, header)
make("TextLabel", {
    Position = UDim2.fromOffset(10, 0),
    Size = UDim2.new(1, -48, 1, 0),
    BackgroundTransparency = 1,
    Text = "CANDY CANE CHASE | RESEARCH",
    TextColor3 = Color3.fromRGB(255, 238, 242),
    Font = Enum.Font.GothamBold,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
}, header)

local close = make("TextButton", {
    Position = UDim2.new(1, -31, 0, 4),
    Size = UDim2.fromOffset(25, 25),
    BackgroundColor3 = Color3.fromRGB(135, 47, 69),
    Text = "X",
    TextColor3 = Color3.new(1, 1, 1),
    Font = Enum.Font.GothamBold,
    TextSize = 12,
}, header)
make("UICorner", {CornerRadius = UDim.new(0, 6)}, close)

local status = make("TextLabel", {
    Position = UDim2.fromOffset(10, 40),
    Size = UDim2.new(1, -20, 0, 56),
    BackgroundColor3 = Color3.fromRGB(39, 28, 42),
    BorderSizePixel = 0,
    Text = "Waiting for Candy Cane rain...",
    TextColor3 = Color3.fromRGB(235, 220, 232),
    TextWrapped = true,
    Font = Enum.Font.Gotham,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left,
}, frame)
make("UICorner", {CornerRadius = UDim.new(0, 7)}, status)

local outputScroll = make("ScrollingFrame", {
    Position = UDim2.fromOffset(10, 102),
    Size = UDim2.new(1, -20, 1, -150),
    BackgroundColor3 = Color3.fromRGB(17, 16, 22),
    BorderSizePixel = 0,
    ScrollBarThickness = 4,
    CanvasSize = UDim2.fromOffset(0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, frame)
make("UICorner", {CornerRadius = UDim.new(0, 7)}, outputScroll)
local output = make("TextLabel", {
    Position = UDim2.fromOffset(7, 6),
    Size = UDim2.new(1, -14, 0, 20),
    AutomaticSize = Enum.AutomaticSize.Y,
    BackgroundTransparency = 1,
    Text = "Press SCAN WORLD to inspect client-visible objects.",
    TextColor3 = Color3.fromRGB(210, 206, 218),
    TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top,
    Font = Enum.Font.Code,
    TextSize = 9,
}, outputScroll)

local scanButton = make("TextButton", {
    Position = UDim2.new(0, 10, 1, -39),
    Size = UDim2.new(0.34, -7, 0, 29),
    BackgroundColor3 = Color3.fromRGB(111, 65, 150),
    Text = "SCAN WORLD",
    TextColor3 = Color3.new(1, 1, 1),
    Font = Enum.Font.GothamBold,
    TextSize = 9,
}, frame)
make("UICorner", {CornerRadius = UDim.new(0, 6)}, scanButton)

local copyButton = make("TextButton", {
    Position = UDim2.new(0.34, 0, 1, -39),
    Size = UDim2.new(0.33, -4, 0, 29),
    BackgroundColor3 = Color3.fromRGB(57, 91, 129),
    Text = "COPY",
    TextColor3 = Color3.new(1, 1, 1),
    Font = Enum.Font.GothamBold,
    TextSize = 9,
}, frame)
make("UICorner", {CornerRadius = UDim.new(0, 6)}, copyButton)

local stopButton = make("TextButton", {
    Position = UDim2.new(0.67, 0, 1, -39),
    Size = UDim2.new(0.33, -10, 0, 29),
    BackgroundColor3 = Color3.fromRGB(112, 48, 62),
    Text = "CLOSE",
    TextColor3 = Color3.new(1, 1, 1),
    Font = Enum.Font.GothamBold,
    TextSize = 9,
}, frame)
make("UICorner", {CornerRadius = UDim.new(0, 6)}, stopButton)

local function updateStatus()
    status.Text = "Rain: " .. state.activeText
        .. " | ID: " .. safeText(state.rainId)
        .. "\nCandy Canes: " .. safeText(state.candyCanes)
        .. " | Rain Collected: " .. safeText(state.rainCollected)
        .. " | Rewards Claimed: " .. safeText(state.rewardsClaimed)
end

local function handleEffect(effectName, details)
    effectName = tostring(effectName or "Unknown")
    state.lastEffect = effectName
    if string.find(string.lower(effectName), "rainstarted", 1, true) then
        state.active = true
        state.activeText = "ACTIVE"
        if type(details) == "table" and details.Id ~= nil then
            state.rainId = tostring(details.Id)
        end
    elseif string.find(string.lower(effectName), "rainstopped", 1, true)
        or string.find(string.lower(effectName), "rainended", 1, true)
        or string.find(string.lower(effectName), "stopped", 1, true)
        or string.find(string.lower(effectName), "ended", 1, true) then
        state.active = false
        state.activeText = "ENDED: " .. effectName
    end
    updateStatus()
end

local events = RS:FindFirstChild("GameEvents")
local eventRoot = events
    and events:FindFirstChild("Events")
    and events.Events:FindFirstChild("Christmas2026Event")
local chase = eventRoot and eventRoot:FindFirstChild("CandyCaneChase")
local effectRemote = chase and chase:FindFirstChild("Effect")
local dataStream = events and events:FindFirstChild("DataStream")
local notification = events and events:FindFirstChild("Notification")

if effectRemote and effectRemote:IsA("RemoteEvent") then
    connect(effectRemote.OnClientEvent, handleEffect)
else
    state.lastEffect = "Effect RemoteEvent not found at startup"
end

if dataStream and dataStream:IsA("RemoteEvent") then
    connect(dataStream.OnClientEvent, function(action, schema, updates)
        if action ~= "UpdateData" or type(updates) ~= "table" then return end
        local changed = false
        for _, item in ipairs(updates) do
            if type(item) == "table" then
                local key = tostring(item[1] or "")
                local value = item[2]
                if key:find("/CandyCaneChase/CandyCanes", 1, true) then
                    state.candyCanes = tostring(value)
                    changed = true
                elseif key:find("/CandyCaneChase/RainCollected", 1, true) then
                    state.rainCollected = tostring(value)
                    changed = true
                elseif key:find("/CandyCaneChase/RainId", 1, true) then
                    state.rainId = tostring(value)
                    changed = true
                elseif key:find("/CandyCaneChase/RewardsClaimed", 1, true) then
                    state.rewardsClaimed = tostring(value)
                    changed = true
                end
            end
        end
        if changed then
            state.lastUpdate = "DataStream / " .. tostring(schema or "unknown schema")
            updateStatus()
        end
    end)
else
    state.lastUpdate = "DataStream RemoteEvent not found at startup"
end

if notification and notification:IsA("RemoteEvent") then
    connect(notification.OnClientEvent, function(message)
        local plain = tostring(message or ""):gsub("<[^>]->", "")
        local lower = plain:lower()
        if lower:find("candy cane", 1, true) then
            state.lastNotification = safeText(plain)
            if lower:find("raining candy canes", 1, true) then
                state.active = true
                state.activeText = "ACTIVE"
            elseif lower:find("stopped falling", 1, true) then
                state.active = false
                state.activeText = "STOPPED FALLING"
            end
            updateStatus()
        end
    end)
end

local function scanWorld()
    local lines = {}
    local descendants = workspaceRef:GetDescendants()
    local checked = 0
    local seen = {}
    table.insert(lines, "=== CANDY CANE CHASE READ-ONLY SCAN ===")
    table.insert(lines, "Time: " .. os.date("%Y-%m-%d %H:%M:%S"))
    table.insert(lines, "Rain active: " .. tostring(state.active))
    table.insert(lines, "Rain ID: " .. safeText(state.rainId))
    table.insert(lines, "CandyCanes: " .. safeText(state.candyCanes))
    table.insert(lines, "RainCollected: " .. safeText(state.rainCollected))
    table.insert(lines, "Last effect: " .. safeText(state.lastEffect))
    table.insert(lines, "Last notification: " .. safeText(state.lastNotification))
    table.insert(lines, "Last DataStream update: " .. safeText(state.lastUpdate))
    table.insert(lines, "")
    table.insert(lines, "=== WORLD OBJECT CANDIDATES ===")

    for _, object in ipairs(descendants) do
        checked += 1
        local lower = string.lower(object.Name)
        if lower:find("candy", 1, true) or lower:find("cane", 1, true) then
            local kind = object:IsA("BasePart") or object:IsA("Model")
            if kind then
                local line = pathOf(object) .. " | " .. object.ClassName
                    .. " | Position: " .. positionOf(object)
                if not seen[line] then
                    seen[line] = true
                    table.insert(lines, line)
                    state.objectCount += 1
                end
                for key, value in pairs(object:GetAttributes()) do
                    table.insert(lines, "  Attribute " .. tostring(key) .. "=" .. safeText(value))
                end
                if state.objectCount >= 120 then
                    table.insert(lines, "Stopped listing after 120 candidates.")
                    break
                end
            end
        end
    end

    if state.objectCount == 0 then
        table.insert(lines, "No Workspace BasePart/Model named with 'Candy' or 'Cane' was found.")
        table.insert(lines, "This does not prove no candy canes exist; the game may use generic instance names.")
    end
    table.insert(lines, "")
    table.insert(lines, "Objects checked: " .. tostring(checked))
    table.insert(lines, "=== END SCAN ===")
    state.scanAt = os.date("%H:%M:%S")
    state.report = table.concat(lines, "\n")
    output.Text = state.report
    updateStatus()
    print(state.report)
end

state.objectCount = 0
connect(scanButton.MouseButton1Click, function()
    state.objectCount = 0
    scanWorld()
end)

connect(copyButton.MouseButton1Click, function()
    if state.report == "" then
        output.Text = "Press SCAN WORLD first."
        return
    end
    local copied = false
    for _, name in ipairs({"setclipboard", "toclipboard"}) do
        if type(env[name]) == "function" then
            local ok = pcall(env[name], state.report)
            if ok then copied = true break end
        end
    end
    output.Text = copied and (state.report .. "\n\n[Copied to clipboard.]")
        or (state.report .. "\n\n[Clipboard unavailable; report printed to executor output.]")
    if not copied then print(state.report) end
end)

local function cleanup()
    if not state.alive then return end
    state.alive = false
    for _, connection in ipairs(state.connections) do
        pcall(function() connection:Disconnect() end)
    end
    table.clear(state.connections)
    if gui then gui:Destroy() end
    if env.GAG_CandyCane_Research_Close then
        env.GAG_CandyCane_Research_Close = nil
    end
end

env.GAG_CandyCane_Research_Close = cleanup
connect(close.MouseButton1Click, cleanup)
connect(stopButton.MouseButton1Click, cleanup)

updateStatus()
print("[GAG Candy Cane Research] Loaded. Read-only; press SCAN WORLD during the rain.")
