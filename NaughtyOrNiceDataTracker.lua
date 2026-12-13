-- GAG NAUGHTY OR NICE DATA TRACKER
-- READ-ONLY: reads locally exposed player data through ReplicatedStorage.Modules.DataService.
-- Does not fire remotes, submit crops, buy, collect, or change gameplay state.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
if not player then warn("[GAG N&N Tracker] LocalPlayer unavailable"); return end

local GUI_NAME = "GAG_NaughtyOrNice_DataTracker"
local playerGui = player:WaitForChild("PlayerGui")
local old = playerGui:FindFirstChild(GUI_NAME)
if old then old:Destroy() end

local function safeCall(fn, ...)
    local ok, result = pcall(fn, ...)
    if ok then return result end
    return nil
end

local function findNaughtyData(root, depth, seen)
    if type(root) ~= "table" or depth > 5 or seen[root] then return nil end
    seen[root] = true
    if type(root.NaughtyOrNice) == "table" then return root.NaughtyOrNice end
    for k, v in pairs(root) do
        if type(k) == "string" and string.lower(k) == "naughtyornice" and type(v) == "table" then
            return v
        end
    end
    for _, v in pairs(root) do
        if type(v) == "table" then
            local found = findNaughtyData(v, depth + 1, seen)
            if found then return found end
        end
    end
    return nil
end

local dataService
local serviceError
do
    local modules = ReplicatedStorage:FindFirstChild("Modules")
    local module = modules and modules:FindFirstChild("DataService")
    if module and module:IsA("ModuleScript") then
        local ok, result = pcall(require, module)
        if ok then dataService = result else serviceError = tostring(result) end
    else
        serviceError = "ReplicatedStorage.Modules.DataService not found"
    end
end

local function getSnapshot()
    if type(dataService) ~= "table" then
        return nil, serviceError or "DataService did not return a table"
    end
    local root
    if type(dataService.GetData) == "function" then
        root = safeCall(dataService.GetData, dataService)
    end
    if type(root) ~= "table" and type(dataService.GetDataTable) == "function" then
        root = safeCall(dataService.GetDataTable, dataService)
    end
    local event = type(root) == "table" and findNaughtyData(root, 0, {}) or nil
    if not event and type(dataService.GetPath) == "function" then
        local pathValue = safeCall(dataService.GetPath, dataService, "NaughtyOrNice")
        if type(pathValue) == "table" then event = pathValue end
    end
    if not event and type(dataService.GetPath) == "function" then
        local pathValue = safeCall(dataService.GetPath, dataService, "NaughtyOrNice/")
        if type(pathValue) == "table" then event = pathValue end
    end
    if event then return event, nil end
    local methods = {}
    for k, v in pairs(dataService) do
        if type(k) == "string" and type(v) == "function" then table.insert(methods, k) end
    end
    table.sort(methods)
    return nil, "NaughtyOrNice data not exposed by the checked read methods. DataService methods: " .. table.concat(methods, ", ")
end

local gui = Instance.new("ScreenGui")
gui.Name = GUI_NAME
gui.ResetOnSpawn = false
gui.DisplayOrder = 10002
gui.Parent = playerGui

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(430, 350)
frame.Position = UDim2.new(0.5, -215, 0.5, -175)
frame.BackgroundColor3 = Color3.fromRGB(22, 25, 34)
frame.BorderSizePixel = 0
frame.Active = true
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -16, 0, 30)
title.Position = UDim2.fromOffset(8, 5)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.TextColor3 = Color3.fromRGB(245, 245, 255)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "GAG NAUGHTY OR NICE DATA TRACKER"
title.Parent = frame

local refresh = Instance.new("TextButton")
refresh.Size = UDim2.fromOffset(90, 28)
refresh.Position = UDim2.fromOffset(8, 38)
refresh.BackgroundColor3 = Color3.fromRGB(55, 85, 125)
refresh.TextColor3 = Color3.new(1,1,1)
refresh.Font = Enum.Font.GothamBold
refresh.TextSize = 12
refresh.Text = "REFRESH"
refresh.Parent = frame

local copy = Instance.new("TextButton")
copy.Size = UDim2.fromOffset(110, 28)
copy.Position = UDim2.fromOffset(106, 38)
copy.BackgroundColor3 = Color3.fromRGB(55, 85, 125)
copy.TextColor3 = Color3.new(1,1,1)
copy.Font = Enum.Font.GothamBold
copy.TextSize = 12
copy.Text = "COPY REPORT"
copy.Parent = frame

local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(64, 28)
close.Position = UDim2.new(1, -72, 0, 38)
close.BackgroundColor3 = Color3.fromRGB(125, 55, 65)
close.TextColor3 = Color3.new(1,1,1)
close.Font = Enum.Font.GothamBold
close.TextSize = 12
close.Text = "CLOSE"
close.Parent = frame

local output = Instance.new("TextBox")
output.Name = "Report"
output.Size = UDim2.new(1, -16, 1, -78)
output.Position = UDim2.fromOffset(8, 72)
output.BackgroundColor3 = Color3.fromRGB(12, 15, 22)
output.BorderSizePixel = 0
output.ClearTextOnFocus = false
output.MultiLine = true
output.TextEditable = false
output.TextXAlignment = Enum.TextXAlignment.Left
output.TextYAlignment = Enum.TextYAlignment.Top
output.Font = Enum.Font.Code
output.TextSize = 12
output.TextColor3 = Color3.fromRGB(220, 230, 240)
output.TextWrapped = true
output.Parent = frame
Instance.new("UICorner", output).CornerRadius = UDim.new(0, 6)

local lastReport = ""
local function refreshReport()
    local event, err = getSnapshot()
    local lines = {
        "GAG NAUGHTY OR NICE DATA REPORT",
        "Player: " .. player.Name .. " | " .. os.date("%Y-%m-%d %H:%M:%S"),
        "MODE: READ-ONLY. No remotes or gameplay actions.",
        ""
    }
    if not event then
        table.insert(lines, "DATA NOT FOUND")
        table.insert(lines, tostring(err))
        table.insert(lines, "")
        table.insert(lines, "Send this report so the DataService accessor can be matched to your game version.")
    else
        table.insert(lines, "[NAUGHTY OR NICE]")
        local request = type(event.Request) == "table" and event.Request or {}
        table.insert(lines, "Plant: " .. tostring(request.Plant or "unknown"))
        table.insert(lines, "Minimum Weight: " .. tostring(request.Weight or "unknown"))
        table.insert(lines, "Delivered: " .. tostring(event.Delivered or "unknown"))
        table.insert(lines, "Runs Completed: " .. tostring(event.RunsCompleted or "unknown"))
        table.insert(lines, "Last Spot: " .. tostring(event.LastSpot or "unknown"))
        table.insert(lines, "Run Ends At: " .. tostring(event.RunEndsAt or "unknown"))
        table.insert(lines, "Cooldown Ends At: " .. tostring(event.CooldownEndsAt or "unknown"))
        table.insert(lines, "")
        table.insert(lines, "[RAW EVENT FIELDS]")
        local keys = {}
        for k in pairs(event) do table.insert(keys, tostring(k)) end
        table.sort(keys)
        for _, k in ipairs(keys) do
            local v = event[k]
            if type(v) == "table" then
                local sub = {}
                for sk, sv in pairs(v) do table.insert(sub, tostring(sk) .. "=" .. tostring(sv)) end
                table.sort(sub)
                table.insert(lines, k .. " = {" .. table.concat(sub, ", ") .. "}")
            else
                table.insert(lines, k .. " = " .. tostring(v))
            end
        end
    end
    lastReport = table.concat(lines, "\n")
    output.Text = lastReport
    print(lastReport)
end

refresh.MouseButton1Click:Connect(function()
    local ok, err = pcall(refreshReport)
    if not ok then output.Text = "Tracker error: " .. tostring(err) end
end)
copy.MouseButton1Click:Connect(function()
    local clip
    pcall(function()
        if type(getgenv) == "function" then
            local env = getgenv()
            clip = env.setclipboard or env.toclipboard
        end
    end)
    if not clip then pcall(function() clip = setclipboard end) end
    if type(clip) == "function" then
        local ok = pcall(clip, lastReport)
        if not ok then warn("[GAG N&N Tracker] Clipboard copy failed") end
    else
        warn("[GAG N&N Tracker] Clipboard unavailable; copy from report box")
    end
end)
close.MouseButton1Click:Connect(function() gui:Destroy() end)

refreshReport()
print("[GAG N&N Tracker] Loaded. Read-only.")
