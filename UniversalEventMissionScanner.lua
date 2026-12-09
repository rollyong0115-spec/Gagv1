-- GAG UNIVERSAL EVENT & MISSION SCANNER
-- Reusable, read-only diagnostic for Grow a Garden.
-- Scans loaded client UI, event/mission text, inventory names, and replicated object names.
-- It DOES NOT fire remotes, purchase items, collect crops, submit quests, or change game state.
-- Run from the executor. Press SCAN after opening the event/mission UI.
-- After each game update or event change, run this same file again.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer
if not player then
    warn("[GAG Scanner] LocalPlayer unavailable.")
    return
end

local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 10)
if not playerGui then
    warn("[GAG Scanner] PlayerGui unavailable.")
    return
end

local GUI_NAME = "GAG_Universal_Event_Mission_Scanner"
local previous = playerGui:FindFirstChild(GUI_NAME)
if previous then previous:Destroy() end

local KEYWORDS = {
    "event", "quest", "mission", "objective", "task", "challenge",
    "reward", "claim", "progress", "calendar", "shop", "stock",
    "seed", "egg", "crate", "gift", "submit", "donate", "deliver",
    "collect", "harvest", "plant", "trade", "sell", "winter",
    "christmas", "halloween", "easter", "summer", "honey", "bee",
    "anubis", "fairy", "admin", "mutation"
}

local function safeString(value)
    local ok, result = pcall(tostring, value)
    return ok and result or "<unreadable>"
end

local function containsKeyword(value)
    local lower = string.lower(safeString(value))
    for _, word in ipairs(KEYWORDS) do
        if string.find(lower, word, 1, true) then
            return word
        end
    end
    return nil
end

local function getPath(obj)
    local ok, path = pcall(function() return obj:GetFullName() end)
    return ok and path or obj.Name
end

local gui = Instance.new("ScreenGui")
gui.Name = GUI_NAME
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 10000
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local frame = Instance.new("Frame")
frame.Name = "Main"
frame.Size = UDim2.new(0, 390, 0, 430)
frame.Position = UDim2.new(0.5, -195, 0.5, -215)
frame.BackgroundColor3 = Color3.fromRGB(22, 25, 34)
frame.BorderSizePixel = 0
frame.Active = true
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -16, 0, 34)
title.Position = UDim2.fromOffset(8, 5)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.TextColor3 = Color3.fromRGB(245, 245, 255)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "GAG UNIVERSAL EVENT SCANNER"
title.Parent = frame

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -16, 0, 30)
status.Position = UDim2.fromOffset(8, 39)
status.BackgroundTransparency = 1
status.Font = Enum.Font.Gotham
status.TextSize = 11
status.TextColor3 = Color3.fromRGB(190, 205, 220)
status.TextXAlignment = Enum.TextXAlignment.Left
status.TextWrapped = true
status.Text = "Read-only scanner ready. Open an event or mission, then press SCAN."
status.Parent = frame

local function makeButton(name, label, x, width)
    local b = Instance.new("TextButton")
    b.Name = name
    b.Size = UDim2.new(0, width, 0, 30)
    b.Position = UDim2.fromOffset(x, 72)
    b.BackgroundColor3 = Color3.fromRGB(55, 75, 110)
    b.BorderSizePixel = 0
    b.Font = Enum.Font.GothamBold
    b.TextSize = 12
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Text = label
    b.Parent = frame
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    return b
end

local scanButton = makeButton("Scan", "SCAN", 8, 82)
local copyButton = makeButton("Copy", "COPY REPORT", 96, 112)
local closeButton = makeButton("Close", "CLOSE", 320, 62)
closeButton.BackgroundColor3 = Color3.fromRGB(125, 55, 65)

local output = Instance.new("TextBox")
output.Name = "Report"
output.Size = UDim2.new(1, -16, 1, -116)
output.Position = UDim2.fromOffset(8, 108)
output.BackgroundColor3 = Color3.fromRGB(12, 15, 22)
output.BorderSizePixel = 0
output.ClearTextOnFocus = false
output.MultiLine = true
output.TextEditable = false
output.TextXAlignment = Enum.TextXAlignment.Left
output.TextYAlignment = Enum.TextYAlignment.Top
output.Font = Enum.Font.Code
output.TextSize = 11
output.TextColor3 = Color3.fromRGB(220, 230, 240)
output.TextWrapped = false
output.Text = "Press SCAN to inspect the currently loaded event and mission information."
output.Parent = frame
Instance.new("UICorner", output).CornerRadius = UDim.new(0, 6)

-- Basic drag support for desktop and touch.
local dragging, dragStart, startPosition
title.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = frame.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)
game:GetService("UserInputService").InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        frame.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X,
            startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
    end
end)

local lastReport = ""

local function scan()
    status.Text = "Scanning loaded client data..."
    local lines = {}
    local counts = {ui = 0, storage = 0, world = 0, remotes = 0, inventory = 0}
    local seen = {}
    local maxLines = 900

    local function add(section, message)
        if #lines >= maxLines then return end
        local line = "[" .. section .. "] " .. safeString(message)
        if not seen[line] then
            seen[line] = true
            table.insert(lines, line)
        end
    end

    add("INFO", "GAG Universal Event & Mission Scanner")
    add("INFO", "Player: " .. player.Name)
    add("INFO", "Time: " .. os.date("%Y-%m-%d %H:%M:%S"))
    add("INFO", "Read-only scan. No remotes are invoked.")

    -- A) PlayerGui: capture event/mission-related UI names and text.
    add("SECTION", "PLAYER GUI / EVENT, QUEST, MISSION, OBJECTIVE, REWARD AND SHOP UI")
    for _, obj in ipairs(playerGui:GetDescendants()) do
        local matchedName = containsKeyword(obj.Name)
        local text = ""
        if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
            text = safeString(obj.Text)
        end
        local matchedText = containsKeyword(text)
        local progressText = string.find(text, "%d+%s*/%s*%d+") ~= nil
            or string.find(string.lower(text), "complete", 1, true) ~= nil
            or string.find(string.lower(text), "claim", 1, true) ~= nil
        if matchedName or matchedText or progressText then
            counts.ui += 1
            local visible = "n/a"
            pcall(function()
                if obj:IsA("GuiObject") then visible = safeString(obj.Visible) end
            end)
            add("UI", getPath(obj) .. " | " .. obj.ClassName .. " | Visible=" .. visible)
            if text ~= "" then add("TEXT", getPath(obj) .. " | " .. text) end
        end
    end
    if counts.ui == 0 then add("UI", "No keyword matches in currently loaded PlayerGui. Open the event panel and scan again.") end

    -- B) ReplicatedStorage: names and classes only; never execute ModuleScripts.
    add("SECTION", "REPLICATED STORAGE / EVENT ASSETS AND REMOTE NAMES")
    for _, obj in ipairs(ReplicatedStorage:GetDescendants()) do
        local match = containsKeyword(obj.Name)
        if match then
            counts.storage += 1
            add("STORAGE", getPath(obj) .. " | " .. obj.ClassName)
        end
        if (obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction")) then
            local lower = string.lower(obj.Name)
            if containsKeyword(lower) then
                counts.remotes += 1
                add("REMOTE NAME ONLY", getPath(obj) .. " | " .. obj.ClassName)
            end
        end
    end
    if counts.storage == 0 then add("STORAGE", "No event-related object names found under ReplicatedStorage.") end

    -- C) Workspace: only matching instance names, bounded output.
    add("SECTION", "WORKSPACE / EVENT OR MISSION OBJECT NAMES")
    local worldScanned = 0
    for _, obj in ipairs(Workspace:GetDescendants()) do
        worldScanned += 1
        if containsKeyword(obj.Name) then
            counts.world += 1
            add("WORLD", getPath(obj) .. " | " .. obj.ClassName)
        end
        if #lines >= maxLines then break end
    end
    if counts.world == 0 then add("WORLD", "No event-related Workspace instance names found.") end

    -- D) Inventory names: backpack and character tools.
    add("SECTION", "PLAYER INVENTORY / TOOL NAMES")
    local backpack = player:FindFirstChildOfClass("Backpack")
    local function listTools(container, label)
        if not container then return end
        for _, child in ipairs(container:GetChildren()) do
            if child:IsA("Tool") then
                counts.inventory += 1
                add("TOOL", label .. " | " .. child.Name)
            end
        end
    end
    listTools(backpack, "Backpack")
    listTools(player.Character, "Character")
    if counts.inventory == 0 then add("TOOL", "No Tool instances found in Backpack or Character.") end

    add("SECTION", "SCAN SUMMARY")
    add("SUMMARY", "UI matches=" .. counts.ui .. " | Storage names=" .. counts.storage
        .. " | Remote names=" .. counts.remotes .. " | Workspace names=" .. counts.world
        .. " | Tools=" .. counts.inventory .. " | Workspace instances visited=" .. worldScanned)
    add("INFO", "If a mission panel was closed during scanning, open it and press SCAN again.")
    add("INFO", "Remote names are identifiers only; this scanner never calls them.")
    lastReport = table.concat(lines, "\n")
    output.Text = lastReport
    status.Text = "Scan complete. UI " .. counts.ui .. " | storage " .. counts.storage
        .. " | remotes " .. counts.remotes .. " | world " .. counts.world .. ". Press COPY REPORT."
    print(lastReport)
end

scanButton.MouseButton1Click:Connect(function()
    local ok, err = pcall(scan)
    if not ok then
        status.Text = "Scan error: " .. safeString(err)
        warn("[GAG Scanner] " .. safeString(err))
    end
end)

copyButton.MouseButton1Click:Connect(function()
    if lastReport == "" then
        status.Text = "Scan first."
        return
    end
    local clipboard = nil
    pcall(function()
        if type(getgenv) == "function" then
            local env = getgenv()
            clipboard = env.setclipboard or env.toclipboard
        end
    end)
    if not clipboard then
        pcall(function() clipboard = setclipboard end)
    end
    if type(clipboard) == "function" then
        local ok = pcall(clipboard, lastReport)
        status.Text = ok and "Report copied. Paste it into chat." or "Clipboard failed. Copy from the report box or F9."
    else
        status.Text = "Clipboard API unavailable. Select/copy report text or use F9 Client output."
    end
end)

closeButton.MouseButton1Click:Connect(function()
    gui:Destroy()
end)

status.Text = "Scanner loaded. Open an event/mission panel, then press SCAN."
print("[GAG Universal Scanner] Loaded successfully. Open event/mission UI and press SCAN.")
