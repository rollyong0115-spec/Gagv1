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
local MAX_LINES = 1400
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

local function scanRoot(root, rootName)
    if not root then
        add("ROOT MISSING | " .. rootName)
        return
    end
    add("---- ROOT: " .. rootName .. " ----")
    local descendants = root:GetDescendants()
    add("DESCENDANT COUNT | " .. rootName .. " | " .. #descendants)
    for _, object in ipairs(descendants) do
        if #output >= MAX_LINES - 5 then break end
        pcall(describeInstance, object, rootName)
    end
end

local function scanModuleSources()
    local getter = safeGet(_G, "getscriptsource")
    if type(getter) ~= "function" then
        local ok, genv = pcall(function()
            return type(getgenv) == "function" and getgenv() or nil
        end)
        if ok and type(genv) == "table" then getter = genv.getscriptsource end
    end
    if type(getter) ~= "function" then
        add("SOURCE SCAN | getscriptsource is not available in this executor; module names/instances were still scanned.")
        return
    end

    add("---- MODULE SOURCE SEARCH (READ-ONLY) ----")
    local modules = {}
    for _, object in ipairs(ReplicatedStorage:GetDescendants()) do
        if object:IsA("ModuleScript") then
            table.insert(modules, object)
            if #modules >= 500 then break end
        end
    end
    add("MODULES CONSIDERED | " .. #modules .. " (maximum 500)")
    local scanned = 0
    local hits = 0
    for _, module in ipairs(modules) do
        if scanned >= 350 or hits >= 350 then break end
        local ok, source = pcall(getter, module)
        if ok and type(source) == "string" then
            scanned += 1
            local sourceLower = lower(source)
            if relevant(module.Name) or string.find(sourceLower, "christmas", 1, true)
                or string.find(sourceLower, "gift", 1, true)
                or string.find(sourceLower, "jingle", 1, true)
                or string.find(sourceLower, "submit", 1, true) then
                add("MODULE SOURCE | " .. module:GetFullName())
                local lineNumber = 0
                for line in string.gmatch(source .. "\n", "(.-)\n") do
                    lineNumber += 1
                    local l = lower(line)
                    if relevant(l) then
                        add("  L" .. lineNumber .. " | " .. string.sub(line, 1, 260))
                        hits += 1
                        if hits >= 350 then break end
                    end
                end
            end
        end
    end
    add("SOURCE SCAN COMPLETE | modules read: " .. scanned .. " | matching lines: " .. hits)
end

local function runScan()
    output = {}
    seen = {}
    totalHits = 0
    add("TINSEL THE ELF GAME SCAN")
    add("Player: " .. player.Name .. " | " .. os.date("%Y-%m-%d %H:%M:%S"))
    add("MODE: READ-ONLY. No remotes, purchases, collection, selling, or gift submissions.")
    add("Search terms: Christmas, gift, seed, crop, points, weight, rarity, mutation, progress.")
    scanRoot(playerGui, "PlayerGui")
    scanRoot(ReplicatedStorage, "ReplicatedStorage")
    local eventModel = Workspace:FindFirstChild("Christmas2026EventModel", true)
    scanRoot(eventModel, "Christmas2026EventModel")
    scanModuleSources()
    add("---- SCAN SUMMARY ----")
    add("Unique report lines: " .. totalHits)
    add("If source access is unavailable or scoring is server-only, the report will say so; unknown values are not guessed.")
    report.Text = table.concat(output, "\n")
    report.CursorPosition = 1
end

scanButton.MouseButton1Click:Connect(function()
    scanButton.Text = "SCANNING..."
    scanButton.Active = false
    task.spawn(function()
        local ok, err = pcall(runScan)
        if not ok then
            report.Text = "SCAN ERROR\n" .. tostring(err) .. "\nNo gameplay actions were performed."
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
    report.Text = ""
end)

close.MouseButton1Click:Connect(function()
    gui:Destroy()
end)

add("Ready. Press SCAN GAME. The scan is read-only.")
report.Text = table.concat(output, "\n")
