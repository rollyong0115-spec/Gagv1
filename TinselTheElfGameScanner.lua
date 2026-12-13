-- TINSEL THE ELF | READ-ONLY GAME SCANNER
-- Scans visible Christmas UI, replicated event/data instances, attributes,
-- ValueObjects, and (when supported by the executor) ModuleScript source text.
-- This scanner never fires remotes, invokes game modules, purchases, collects,
-- sells, submits gifts, or changes game state.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local GUI_NAME = "TinselTheElfGameScanner"
local old = playerGui:FindFirstChild(GUI_NAME)
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = GUI_NAME
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local frame = Instance.new("Frame")
frame.Name = "Main"
frame.Size = UDim2.new(0.88, 0, 0.72, 0)
frame.Position = UDim2.new(0.06, 0, 0.14, 0)
frame.BackgroundColor3 = Color3.fromRGB(22, 25, 34)
frame.BorderSizePixel = 0
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -44, 0, 34)
title.Position = UDim2.fromOffset(12, 5)
title.BackgroundTransparency = 1
title.Text = "TINSEL THE ELF | GAME SCANNER"
title.TextColor3 = Color3.fromRGB(255, 220, 140)
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = frame

local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(30, 28)
close.Position = UDim2.new(1, -36, 0, 7)
close.Text = "X"
close.Font = Enum.Font.GothamBold
close.TextSize = 13
close.TextColor3 = Color3.new(1, 1, 1)
close.BackgroundColor3 = Color3.fromRGB(150, 55, 60)
close.Parent = frame
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 6)

local report = Instance.new("TextBox")
report.Name = "Report"
report.Size = UDim2.new(1, -20, 1, -104)
report.Position = UDim2.fromOffset(10, 42)
report.BackgroundColor3 = Color3.fromRGB(13, 16, 23)
report.TextColor3 = Color3.fromRGB(225, 230, 240)
report.PlaceholderText = "Press SCAN GAME to inspect Christmas event data..."
report.PlaceholderColor3 = Color3.fromRGB(130, 140, 155)
report.Font = Enum.Font.Code
report.TextSize = 11
report.TextXAlignment = Enum.TextXAlignment.Left
report.TextYAlignment = Enum.TextYAlignment.Top
report.ClearTextOnFocus = false
report.MultiLine = true
report.TextWrapped = false
report.TextEditable = true
report.Parent = frame
Instance.new("UICorner", report).CornerRadius = UDim.new(0, 6)

local function makeButton(text, x, width, color)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(width, -6, 0, 34)
    b.Position = UDim2.new(x, 3, 1, -44)
    b.BackgroundColor3 = color
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 11
    b.Text = text
    b.Parent = frame
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    return b
end

local scanButton = makeButton("SCAN GAME", 0, 0.34, Color3.fromRGB(45, 115, 85))
local copyButton = makeButton("COPY REPORT", 0.34, 0.33, Color3.fromRGB(55, 90, 145))
local clearButton = makeButton("CLEAR", 0.67, 0.33, Color3.fromRGB(90, 90, 105))

local function safeGet(object, property)
    local ok, value = pcall(function() return object[property] end)
    if ok then return value end
    return nil
end

local function lower(value)
    return string.lower(tostring(value or ""))
end

local terms = {
    "christmas", "tinsel", "gift", "elf", "jingle", "present",
    "seed", "crop", "plant", "fruit", "submit", "sell",
    "point", "score", "weight", "rarity", "mutation", "value",
    "requirement", "progress", "stage", "reward"
}

local function relevant(value)
    local s = lower(value)
    for _, term in ipairs(terms) do
        if string.find(s, term, 1, true) then return true end
    end
    return false
end

local output = {}
local seen = {}
local totalHits = 0
local MAX_LINES = 650
local MAX_REPORT_CHARS = 90000
local function setReportText(value)
    value = tostring(value or "")
    if #value > 90000 then
        value = string.sub(value, 1, 89880) .. "\n[OUTPUT CUT OFF SAFELY]"
    end
    report.Text = value
end

local function add(line)
    if #output >= MAX_LINES then return end
    line = tostring(line)
    if not seen[line] then
        seen[line] = true
        table.insert(output, line)
        totalHits += 1
    end
end

local function describeInstance(object, rootName)
    local path = object:GetFullName()
    local name = object.Name
    local class = object.ClassName
    local interesting = relevant(name) or relevant(path)
    local value
    if object:IsA("StringValue") or object:IsA("NumberValue")
        or object:IsA("IntValue") or object:IsA("BoolValue") then
        value = safeGet(object, "Value")
        if value ~= nil and (interesting or relevant(value)) then
            add("VALUE | " .. rootName .. " | " .. path .. " | " .. tostring(value))
        end
    end

    if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
        value = safeGet(object, "Text")
        if type(value) == "string" and value ~= "" and (interesting or relevant(value)) then
            add("UI TEXT | " .. rootName .. " | " .. path .. " | " .. value)
        end
    end

    if interesting then
        add("INSTANCE | " .. rootName .. " | " .. path .. " [" .. class .. "]")
    end

    local ok, attributes = pcall(function() return object:GetAttributes() end)
    if ok then
        for key, attributeValue in pairs(attributes) do
            if relevant(key) or relevant(attributeValue) or interesting then
                add("ATTRIBUTE | " .. path .. " | " .. tostring(key) .. " = " .. tostring(attributeValue))
            end
        end
    end
end

local function isDecemberPath(path)
    local p = lower(path)
    return string.find(p, "christmas2026event", 1, true) ~= nil
        or string.find(p, "christmas2026eventmodel", 1, true) ~= nil
        or string.find(p, "tinsel", 1, true) ~= nil
        or string.find(p, "christmas", 1, true) ~= nil
        or string.find(p, "jingle", 1, true) ~= nil
end

local function scanFiltered(root, rootName, predicate)
    if not root then
        add("ROOT MISSING | " .. rootName)
        return
    end
    add("---- DECEMBER EVENT ROOT: " .. rootName .. " ----")
    local descendants = root:GetDescendants()
    local checked, matched = 0, 0
    for _, object in ipairs(descendants) do
        checked += 1
        if predicate(object) then
            matched += 1
            if #output >= MAX_LINES - 8 then break end
            pcall(describeInstance, object, rootName)
        end
    end
    add("FILTER SUMMARY | " .. rootName .. " | inspected " .. checked .. " instances; matched " .. matched)
end

local function scanModuleSources(eventFolder)
    local getter = safeGet(_G, "getscriptsource")
    if type(getter) ~= "function" then
        local ok, genv = pcall(function()
            return type(getgenv) == "function" and getgenv() or nil
        end)
        if ok and type(genv) == "table" then getter = genv.getscriptsource end
    end
    if type(getter) ~= "function" then
        add("SOURCE SCAN | getscriptsource unavailable; event instances and values were scanned, but source formulas cannot be read by this executor.")
        return
    end

    add("---- DECEMBER EVENT MODULE SOURCE SEARCH ----")
    local candidates, candidateSet = {}, {}
    local function addModule(module)
        if module and module:IsA("ModuleScript") and not candidateSet[module] then
            candidateSet[module] = true
            table.insert(candidates, module)
        end
    end

    if eventFolder then
        for _, object in ipairs(eventFolder:GetDescendants()) do
            if object:IsA("ModuleScript") then addModule(object) end
        end
    end

    -- Only include clearly named Christmas/event-related modules under Modules.
    local modulesFolder = ReplicatedStorage:FindFirstChild("Modules")
    if modulesFolder then
        for _, object in ipairs(modulesFolder:GetDescendants()) do
            if object:IsA("ModuleScript") then
                local n = lower(object.Name)
                if string.find(n, "christmas", 1, true)
                    or string.find(n, "gift", 1, true)
                    or string.find(n, "elf", 1, true)
                    or string.find(n, "jingle", 1, true) then
                    addModule(object)
                end
            end
        end
    end

    add("EVENT MODULE CANDIDATES | " .. #candidates)
    local scanned, matchingLines = 0, 0
    for _, module in ipairs(candidates) do
        if scanned >= 100 or matchingLines >= 180 or #output >= MAX_LINES - 8 then break end
        local ok, source = pcall(getter, module)
        if ok and type(source) == "string" then
            scanned += 1
            local sourceLower = lower(source)
            local sourceRelevant = string.find(sourceLower, "christmas", 1, true)
                or string.find(sourceLower, "gift", 1, true)
                or string.find(sourceLower, "jingle", 1, true)
                or string.find(sourceLower, "tinsel", 1, true)
                or string.find(sourceLower, "elf", 1, true)
            if sourceRelevant then
                add("MODULE SOURCE | " .. module:GetFullName())
                local lineNumber = 0
                for line in string.gmatch(source .. "\n", "(.-)\n") do
                    lineNumber += 1
                    local l = lower(line)
                    if string.find(l, "christmas", 1, true)
                        or string.find(l, "gift", 1, true)
                        or string.find(l, "jingle", 1, true)
                        or string.find(l, "tinsel", 1, true)
                        or string.find(l, "elf", 1, true)
                        or string.find(l, "point", 1, true)
                        or string.find(l, "score", 1, true)
                        or string.find(l, "weight", 1, true)
                        or string.find(l, "rarity", 1, true)
                        or string.find(l, "seed", 1, true)
                        or string.find(l, "crop", 1, true) then
                        add("  L" .. lineNumber .. " | " .. string.sub(line, 1, 220))
                        matchingLines += 1
                        if matchingLines >= 180 or #output >= MAX_LINES - 8 then break end
                    end
                end
            end
        end
    end
    add("SOURCE SCAN COMPLETE | modules read: " .. scanned .. " | matching lines: " .. matchingLines)
end
local function runScan()
    output = {}
    seen = {}
    totalHits = 0
    add("TINSEL THE ELF | DECEMBER 2026 CHRISTMAS EVENT SCAN")
    add("Player: " .. player.Name .. " | " .. os.date("%Y-%m-%d %H:%M:%S"))
    add("MODE: READ-ONLY. No remotes, purchases, collection, selling, or gift submissions.")
    add("Scope: December Christmas event only; unrelated events and general game UI are excluded.")

    local eventFolder = ReplicatedStorage:FindFirstChild("GameEvents")
    eventFolder = eventFolder and eventFolder:FindFirstChild("Events")
    eventFolder = eventFolder and eventFolder:FindFirstChild("Christmas2026Event")
    local eventModel = Workspace:FindFirstChild("Christmas2026EventModel", true)

    -- Prioritize authoritative event data before any UI scan.
    scanFiltered(eventFolder, "ReplicatedStorage/GameEvents/Events/Christmas2026Event", function(object)
        return true
    end)
    scanFiltered(eventModel, "Workspace/Christmas2026EventModel", function(object)
        return true
    end)
    -- Only include clearly event-specific UI; generic Christmas-themed cosmetics,
    -- shop items, decorations, and unrelated HUD elements are intentionally excluded.
    scanFiltered(playerGui, "PlayerGui Tinsel/event-specific matches", function(object)
        local p = lower(object:GetFullName())
        return string.find(p, "christmas2026event", 1, true) ~= nil
            or string.find(p, "tinsel", 1, true) ~= nil
            or string.find(p, "giftv2", 1, true) ~= nil
            or string.find(p, "christmasgif", 1, true) ~= nil
            or string.find(p, "christmaself", 1, true) ~= nil
    end)
    scanModuleSources(eventFolder)

    add("---- SCAN SUMMARY ----")
    add("Unique report lines: " .. totalHits)
    add("Report is limited to December event paths and event-named modules.")
    add("If scoring is calculated only on the server, the exact formula may not be exposed to the client.")
    local result = table.concat(output, "\n")
    if #result > MAX_REPORT_CHARS then
        result = string.sub(result, 1, MAX_REPORT_CHARS - 120)
            .. "\n[REPORT TRUNCATED SAFELY AT " .. MAX_REPORT_CHARS .. " CHARACTERS]"
    end
    setReportText(result)
    report.CursorPosition = 1
end
scanButton.MouseButton1Click:Connect(function()
    scanButton.Text = "SCANNING..."
    scanButton.Active = false
    task.spawn(function()
        local ok, err = pcall(runScan)
        if not ok then
            setReportText(string.sub("SCAN ERROR\n" .. tostring(err) .. "\nNo gameplay actions were performed.", 1, 5000))
        end
        scanButton.Text = "SCAN GAME"
        scanButton.Active = true
    end)
end)

copyButton.MouseButton1Click:Connect(function()
    local clipboard = safeGet(_G, "toclipboard")
    if type(clipboard) ~= "function" then
        local ok, genv = pcall(function()
            return type(getgenv) == "function" and getgenv() or nil
        end)
        if ok and type(genv) == "table" then clipboard = genv.toclipboard end
    end
    if type(clipboard) == "function" then
        pcall(clipboard, report.Text)
        copyButton.Text = "COPIED"
        task.delay(1.5, function()
            if copyButton.Parent then copyButton.Text = "COPY REPORT" end
        end)
    else
        report:CaptureFocus()
        report.CursorPosition = #report.Text + 1
        copyButton.Text = "SELECT TEXT"
        task.delay(1.5, function()
            if copyButton.Parent then copyButton.Text = "COPY REPORT" end
        end)
    end
end)

clearButton.MouseButton1Click:Connect(function()
    setReportText("")
end)

close.MouseButton1Click:Connect(function()
    gui:Destroy()
end)

add("Ready. Press SCAN GAME. The scan is read-only.")
setReportText(table.concat(output, "\n"))
