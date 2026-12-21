-- Candy Cane Chase Visual Scanner
-- Read-only: tracks FloatingCollectable pivots before/after they disappear.
-- Does NOT move the player or fire Collect/Claim remotes.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Http = game:GetService("HttpService")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer

local running, monitoring = true, true
local eventFolder, visualFolder
local eventConnections = {}
local records, byModel = {}, {}
local nextId = 0
local rainData, rainId
local counters = {}
local status = "Starting..."
local lastCounterScan, lastUi = 0, 0

local function connect(signal, callback)
    local c = signal:Connect(callback)
    table.insert(eventConnections, c)
    return c
end

local function eventPath()
    local ge = RS:FindFirstChild("GameEvents")
    local ev = ge and ge:FindFirstChild("Events")
    local xmas = ev and ev:FindFirstChild("Christmas2026Event")
    return xmas and xmas:FindFirstChild("CandyCaneChase")
end

local function readRainData()
    rainData, rainId = nil, nil
    if not eventFolder then return end
    rainId = eventFolder:GetAttribute("RainId")
    local raw = eventFolder:GetAttribute("RainData")
    if type(raw) == "string" and raw ~= "" then
        local ok, decoded = pcall(function() return Http:JSONDecode(raw) end)
        if ok and type(decoded) == "table" then
            rainData = decoded
            rainId = decoded.Id or rainId
        end
    end
end

local function dropFields(drop)
    if type(drop) ~= "table" then return end
    return tonumber(drop.timestamp or drop.Timestamp or drop[1]),
        tonumber(drop.X or drop.x or drop[2]), tonumber(drop.Z or drop.z or drop[3])
end

local function nearestDrop(pos)
    if not rainData or type(rainData.Drops) ~= "table" then return nil, nil, nil end
    local bestIndex, bestDist, bestTime
    for i, drop in ipairs(rainData.Drops) do
        local timestamp, x, z = dropFields(drop)
        if x and z then
            local dx, dz = pos.X - x, pos.Z - z
            local d = math.sqrt(dx * dx + dz * dz)
            if not bestDist or d < bestDist then
                bestIndex, bestDist, bestTime = i, d, timestamp
            end
        end
    end
    if bestDist and bestDist <= 12 then return bestIndex, bestDist, bestTime end
    return nil, bestDist, bestTime
end

local function pivotText(cf)
    if not cf then return "not captured" end
    local a = {cf:GetComponents()}
    local out = {}
    for i, n in ipairs(a) do out[i] = string.format("%.6f", n) end
    return table.concat(out, ", ")
end

local function capture(model)
    if not model or not model:IsA("Model") or model.Name ~= "FloatingCollectable" then return end
    local r = byModel[model]
    if not r then
        nextId += 1
        r = {id = nextId, model = model, first = os.date("%H:%M:%S"), state = "ACTIVE"}
        byModel[model] = r
        table.insert(records, r)
    end
    local ok, cf = pcall(function() return model:GetPivot() end)
    if ok and cf then
        r.cframe = cf
        r.position = cf.Position
        r.dropIndex, r.dropDistance, r.dropTime = nearestDrop(cf.Position)
    end
    if not r.parts then
        local count, visible = 0, 0
        for _, d in ipairs(model:GetDescendants()) do
            if d:IsA("BasePart") then
                count += 1
                if d.Transparency < 1 and d.Size.Magnitude > 0.05 then visible += 1 end
            end
        end
        r.parts, r.visibleParts = count, visible
    end
    r.state, r.removed = "ACTIVE", nil
end

local function removed(model)
    local r = byModel[model]
    if not r then capture(model); r = byModel[model] end
    if r and r.state == "ACTIVE" then
        r.state = "REMOVED - cause unknown"
        r.removed = os.date("%H:%M:%S")
    end
end

local function scanVisuals()
    if not visualFolder then return end
    for _, child in ipairs(visualFolder:GetChildren()) do capture(child) end
end

local function scanCounters()
    counters = {}
    for _, root in ipairs({player, player:FindFirstChild("PlayerGui")}) do
        if root then
            for _, obj in ipairs(root:GetDescendants()) do
                local name = string.lower(obj.Name)
                if string.find(name, "raincollected", 1, true)
                    or string.find(name, "candycanes", 1, true)
                    or string.find(name, "candy_canes", 1, true) then
                    local value = obj:IsA("ValueBase") and tostring(obj.Value) or obj.ClassName
                    table.insert(counters, obj:GetFullName() .. " = " .. value)
                end
            end
        end
    end
    for k, v in pairs(player:GetAttributes()) do
        local name = string.lower(tostring(k))
        if string.find(name, "rain", 1, true) or string.find(name, "candy", 1, true) then
            table.insert(counters, "Player attribute " .. tostring(k) .. " = " .. tostring(v))
        end
    end
    lastCounterScan = os.clock()
end

local function report()
    readRainData()
    local active, gone = 0, 0
    for _, r in ipairs(records) do
        if r.state == "ACTIVE" and r.model and r.model.Parent == visualFolder then active += 1
        elseif r.state ~= "ACTIVE" then gone += 1 end
    end
    local lines = {
        "========== CANDY CANE CHASE VISUAL SCANNER ==========" ,
        "Time: " .. os.date("%Y-%m-%d %H:%M:%S"),
        "Monitor: " .. (monitoring and "ON" or "OFF") .. " | Status: " .. status,
        "", "[EVENT]",
        "Folder: " .. (eventFolder and eventFolder:GetFullName() or "NOT FOUND"),
        "Phase: " .. tostring(eventFolder and eventFolder:GetAttribute("Phase")),
        "PhaseEndsAt: " .. tostring(eventFolder and eventFolder:GetAttribute("PhaseEndsAt")),
        "RainId: " .. tostring(rainId),
        "RewardCost: " .. tostring(eventFolder and eventFolder:GetAttribute("RewardCost")),
        "RainData decoded: " .. tostring(rainData ~= nil),
        "Drop count: " .. tostring(rainData and rainData.Drops and #rainData.Drops or "unavailable"),
        "RainData Start/End/Y: " .. tostring(rainData and rainData.Start) .. " / " .. tostring(rainData and rainData.End) .. " / " .. tostring(rainData and rainData.Y),
        "", "[VISUALS]",
        "Folder: " .. (visualFolder and visualFolder:GetFullName() or "NOT FOUND"),
        "Currently present: " .. active .. " | Removed after capture: " .. gone .. " | Total records: " .. #records,
        "", "[VISIBLE COUNTER CANDIDATES]"
    }
    if #counters == 0 then table.insert(lines, "No matching ValueBase or player attribute found.") end
    for _, value in ipairs(counters) do table.insert(lines, value) end
    table.insert(lines, "")
    table.insert(lines, "[CAPTURED CANES - newest first]")
    for i = #records, math.max(1, #records - 99), -1 do
        local r = records[i]
        table.insert(lines, string.format("#%03d | %s | first seen %s", r.id, r.state, r.first))
        table.insert(lines, "  Last WorldPivot CFrame: " .. pivotText(r.cframe))
        table.insert(lines, string.format("  Parts: %s total / %s visible", tostring(r.parts or "?"), tostring(r.visibleParts or "?")))
        if r.dropIndex then
            table.insert(lines, string.format("  Nearest RainData drop: #%d | XZ gap %.3f | timestamp %s", r.dropIndex, r.dropDistance, tostring(r.dropTime)))
        else
            table.insert(lines, "  Nearest RainData drop: no match within 12 studs; closest gap " .. tostring(r.dropDistance))
        end
        if r.removed then table.insert(lines, "  Disappeared at: " .. r.removed .. " (could be collected, expired, or cleaned up)") end
    end
    table.insert(lines, "")
    table.insert(lines, "NOTE: disappearance is NOT treated as proof of server collection.")
    table.insert(lines, "Read-only scanner. It does not fire remotes or move your character.")
    table.insert(lines, "=====================================================")
    return table.concat(lines, "\n")
end

-- UI
local gui = Instance.new("ScreenGui")
gui.Name = "CandyCaneChaseVisualScanner"
gui.ResetOnSpawn = false
local okCore = pcall(function() gui.Parent = game:GetService("CoreGui") end)
if not okCore or not gui.Parent then gui.Parent = player:WaitForChild("PlayerGui") end

local main = Instance.new("Frame")
main.Size = UDim2.new(0.92, 0, 0, 390)
main.Position = UDim2.new(0.5, 0, 0.52, 0)
main.AnchorPoint = Vector2.new(0.5, 0.5)
main.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
main.BorderSizePixel = 0
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 9)
local limit = Instance.new("UISizeConstraint", main)
limit.MinSize = Vector2.new(280, 320)
limit.MaxSize = Vector2.new(500, 500)

local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 36)
header.BackgroundColor3 = Color3.fromRGB(34, 39, 49)
header.BorderSizePixel = 0
header.Parent = main
Instance.new("UICorner", header).CornerRadius = UDim.new(0, 9)
local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.new(0, 9, 0, 0)
title.Size = UDim2.new(1, -48, 1, 0)
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.new(1, 1, 1)
title.Text = "Candy Cane Chase • Visual Scanner"
title.Parent = header
local close = Instance.new("TextButton")
close.Size = UDim2.new(0, 32, 0, 28)
close.Position = UDim2.new(1, -35, 0, 4)
close.BackgroundColor3 = Color3.fromRGB(145, 50, 55)
close.Text = "X"
close.TextColor3 = Color3.new(1, 1, 1)
close.Font = Enum.Font.GothamBold
close.TextSize = 17
close.Parent = header
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 6)

local statusLabel = Instance.new("TextLabel")
statusLabel.BackgroundTransparency = 1
statusLabel.Position = UDim2.new(0, 8, 0, 40)
statusLabel.Size = UDim2.new(1, -16, 0, 30)
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextSize = 10
statusLabel.TextWrapped = true
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.TextColor3 = Color3.fromRGB(196, 205, 218)
statusLabel.Parent = main

local buttons = Instance.new("Frame")
buttons.BackgroundTransparency = 1
buttons.Position = UDim2.new(0, 7, 0, 73)
buttons.Size = UDim2.new(1, -14, 0, 62)
buttons.Parent = main
local grid = Instance.new("UIGridLayout", buttons)
grid.CellSize = UDim2.new(0.25, -4, 0, 27)
grid.CellPadding = UDim2.new(0, 4, 0, 5)
local function makeButton(label, order, color)
    local b = Instance.new("TextButton")
    b.LayoutOrder = order
    b.BackgroundColor3 = color or Color3.fromRGB(48, 61, 80)
    b.BorderSizePixel = 0
    b.Text = label
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 9
    b.Parent = buttons
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    return b
end
local monitorBtn = makeButton("MONITOR: ON", 1, Color3.fromRGB(35, 105, 75))
local snapBtn = makeButton("SNAPSHOT", 2)
local copyBtn = makeButton("COPY REPORT", 3, Color3.fromRGB(40, 88, 135))
local clearBtn = makeButton("CLEAR LOG", 4, Color3.fromRGB(105, 72, 48))

local output = Instance.new("TextBox")
output.Position = UDim2.new(0, 8, 0, 141)
output.Size = UDim2.new(1, -16, 1, -149)
output.BackgroundColor3 = Color3.fromRGB(9, 11, 15)
output.BorderSizePixel = 0
output.ClearTextOnFocus = false
output.MultiLine = true
output.TextEditable = false
output.TextXAlignment = Enum.TextXAlignment.Left
output.TextYAlignment = Enum.TextYAlignment.Top
output.TextWrapped = false
output.Font = Enum.Font.Code
output.TextSize = 9
output.TextColor3 = Color3.fromRGB(222, 229, 239)
output.Text = "Waiting for event folder..."
output.Parent = main
Instance.new("UICorner", output).CornerRadius = UDim.new(0, 6)

local function refresh()
    if not running then return end
    local active, removedCount = 0, 0
    for _, r in ipairs(records) do
        if r.state == "ACTIVE" and r.model and r.model.Parent == visualFolder then active += 1
        elseif r.state ~= "ACTIVE" then removedCount += 1 end
    end
    statusLabel.Text = string.format("%s | Active %d | Removed %d | Captured %d | %s", monitoring and "MONITOR ON" or "MONITOR OFF", active, removedCount, #records, status)
    output.Text = report()
end

local function copyReport()
    local text = report()
    local clip = setclipboard or toclipboard
    if type(clip) == "function" then
        local ok = pcall(clip, text)
        status = ok and "Report copied." or "Clipboard failed; select the report text."
    else
        status = "Clipboard API unavailable; select the report text."
        output.TextEditable = true
        output:CaptureFocus()
        output.TextEditable = false
    end
    refresh()
end

local function bindFolders()
    local newEvent = eventPath()
    if newEvent ~= eventFolder then
        eventFolder = newEvent
        if eventFolder then
            readRainData()
            for _, key in ipairs({"RainData", "RainId", "Phase", "PhaseEndsAt", "RewardCost", "FallTime"}) do
                connect(eventFolder:GetAttributeChangedSignal(key), function() readRainData() end)
            end
            status = "Event data connected."
        end
    end
    local newVisual = workspace:FindFirstChild("CandyCaneChaseVisuals")
    if newVisual ~= visualFolder then
        visualFolder = newVisual
        if visualFolder then
            scanVisuals()
            connect(visualFolder.ChildAdded, function(child)
                if monitoring and child:IsA("Model") and child.Name == "FloatingCollectable" then
                    capture(child)
                    task.defer(function()
                        if child.Parent == visualFolder then capture(child) end
                    end)
                end
            end)
            connect(visualFolder.ChildRemoved, function(child)
                if child:IsA("Model") and child.Name == "FloatingCollectable" then removed(child) end
            end)
            status = "Visual folder connected; preserving pivots."
        end
    end
end

connect(monitorBtn.MouseButton1Click, function()
    monitoring = not monitoring
    monitorBtn.Text = monitoring and "MONITOR: ON" or "MONITOR: OFF"
    if monitoring then scanVisuals(); status = "Monitoring resumed." else status = "Monitoring paused; records retained." end
    refresh()
end)
connect(snapBtn.MouseButton1Click, function()
    readRainData(); scanVisuals(); scanCounters(); status = "Manual snapshot completed."; refresh()
end)
connect(copyBtn.MouseButton1Click, copyReport)
connect(clearBtn.MouseButton1Click, function()
    records, byModel, nextId = {}, {}, 0
    scanVisuals(); status = "History cleared; active canes recaptured."; refresh()
end)

local drag, dragStart, frameStart, dragInput = false, nil, nil, nil
connect(header.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        drag, dragStart, frameStart = true, input.Position, main.Position
        input.Changed:Connect(function() if input.UserInputState == Enum.UserInputState.End then drag = false end end)
    end
end)
connect(header.InputChanged, function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end
end)
connect(UIS.InputChanged, function(input)
    if drag and input == dragInput then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(frameStart.X.Scale, frameStart.X.Offset + delta.X, frameStart.Y.Scale, frameStart.Y.Offset + delta.Y)
    end
end)

local function shutdown()
    if not running then return end
    running = false
    for _, c in ipairs(eventConnections) do pcall(function() c:Disconnect() end) end
    table.clear(eventConnections)
    gui:Destroy()
end
connect(close.MouseButton1Click, shutdown)

-- Child events capture canes immediately; sampling keeps the last pivot fresh while a cane falls.
task.spawn(function()
    scanCounters()
    while running do
        bindFolders()
        if monitoring then
            readRainData()
            scanVisuals()
            for _, r in ipairs(records) do
                if r.state == "ACTIVE" and r.model and r.model.Parent == visualFolder then capture(r.model) end
            end
        end
        if os.clock() - lastCounterScan >= 4 then scanCounters() end
        if os.clock() - lastUi >= 0.8 then refresh(); lastUi = os.clock() end
        task.wait(0.25)
    end
end)
refresh()