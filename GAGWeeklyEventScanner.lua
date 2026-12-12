-- GAG UNIVERSAL WEEKLY EVENT SCANNER
-- Read-only discovery of current and newly added event UI/data.
-- No remotes are fired or invoked. No purchases, claims, or gameplay changes.
-- Rescan after weekly updates and after opening event panels.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer
if not player then warn("[GAG Event Scanner] LocalPlayer unavailable."); return end

local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 10)
if not playerGui then warn("[GAG Event Scanner] PlayerGui unavailable."); return end

local GUI_NAME = "GAG_Universal_Weekly_Event_Scanner"
local previousGui = playerGui:FindFirstChild(GUI_NAME)
if previousGui then previousGui:Destroy() end

local EVENT_WORDS = {
    "event", "festival", "festive", "christmas", "halloween", "easter",
    "summer", "winter", "spring", "fall", "lunar", "moon", "bee",
    "honey", "fairy", "zen", "safari", "jungle", "beanstalk", "market",
    "harvest", "valentine", "newyear", "anniversary", "update", "prehistoric",
    "dino", "digging", "wasp", "advent", "jingle", "stocking", "queen", "moonlit"
}
local ACTIVITY_WORDS = {
    "quest", "mission", "objective", "task", "progress", "requirement",
    "reward", "claim", "collect", "harvest", "plant", "deliver", "submit",
    "shop", "stock", "buy", "price", "cost", "egg", "seed", "crate",
    "pack", "pet", "token", "ticket", "currency", "restock", "timer",
    "hatch", "compressor", "earn", "trade", "power", "grow", "defeat",
    "waves", "pollinate", "convert", "upgrade", "unlock", "advent", "jingle"
}
local function lower(v) return string.lower(tostring(v or "")) end
local function hasAny(value, words)
    local s = lower(value)
    for _, word in ipairs(words) do
        if string.find(s, word, 1, true) then return word end
    end
    return nil
end
local function safePath(obj)
    local ok, value = pcall(function() return obj:GetFullName() end)
    return ok and value or tostring(obj.Name)
end
local function visible(obj)
    local node = obj
    while node and node ~= playerGui do
        if node:IsA("GuiObject") and not node.Visible then return false end
        if node:IsA("ScreenGui") and not node.Enabled then return false end
        node = node.Parent
    end
    return true
end
local function textOf(obj)
    if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
        local ok, value = pcall(function() return obj.Text end)
        if ok then return tostring(value) end
    end
    return ""
end


local eventNameWords = {
    "christmas", "festive", "advent", "jingle", "stocking",
    "honey", "queenbee", "wasp", "bizzybee", "dino", "prehistoric",
    "digging", "lunar", "moonlit", "harvest", "summer", "fallmarket",
    "easter", "safari", "fairy", "zen", "valentine", "newyear",
    "anniversary", "beanstalk", "campfire", "anubis", "halloween",
    "winter", "spring", "jungle", "team event", "seasonpass"
}
local missionActionWords = {
    "collect", "harvest", "plant", "deliver", "submit", "hatch",
    "compress", "earn", "trade", "power", "grow", "defeat",
    "pollinate", "convert", "upgrade", "unlock", "feed", "discover",
    "complete", "water", "craft", "catch", "win", "survive",
    "open", "use", "give", "donate", "sell", "place", "raise"
}
local missionLabelWords = {"quest", "mission", "objective", "task", "progress", "requirement"}
local excludedRootWords = {
    "backpack", "inventory", "activepet", "petui", "trade", "hud",
    "experience", "hotbar", "leaderboard", "settings", "notification",
    "chat", "giftui", "tutorial", "adminpanel", "gag_christmas_event_hub", "partyinvite", "jeepcontroller", "seasonpassboost"
}
local function eventLower(value)
    return string.lower(tostring(value or ""))
end
local function eventHasWord(value, words)
    local lowered = eventLower(value)
    for _, word in ipairs(words) do
        if string.find(lowered, word, 1, true) then return true end
    end
    return false
end
local function eventIsEventRoot(object, playerGui)
    if not object or object.Parent ~= playerGui then return false end
    local name = eventLower(object.Name)
    if eventHasWord(name, excludedRootWords) then return false end
    if name == "events" or name == "event" or name == "eventsfolder" then return false end
    -- Require a specific event family name; generic "event", "quest", and "mission"
    -- containers are intentionally not accepted as event roots.
    return eventHasWord(name, eventNameWords)
end
local function eventVisible(object, playerGui)
    local node = object
    while node and node ~= playerGui do
        if node:IsA("GuiObject") and not node.Visible then return false end
        if node:IsA("ScreenGui") and not node.Enabled then return false end
        node = node.Parent
    end
    return true
end
local function eventCleanText(value)
    local clean = tostring(value or "")
    clean = clean:gsub("<[^>]->", " ")
    clean = clean:gsub("&nbsp;", " "):gsub("&amp;", "&"):gsub("&lt;", "<"):gsub("&gt;", ">")
    clean = clean:gsub("[%c]", " "):gsub("%s+", " ")
    clean = clean:match("^%s*(.-)%s*$") or ""
    if #clean > 180 then clean = clean:sub(1, 180) .. "..." end
    return clean
end
local function eventProgress(value)
    local current, total = tostring(value or ""):match("(%d[%d,%.]*)%s*/%s*(%d[%d,%.]*)")
    if not current or not total then return nil end
    local a = tonumber((current:gsub(",", "")))
    local b = tonumber((total:gsub(",", "")))
    -- 0/0 is an empty counter, not evidence of a completed objective.
    if a and b and b > 0 then return a, b end
    return nil
end
local function eventIsMission(value)
    local low = eventLower(value)
    local current, total = eventProgress(value)
    local hasAction = eventHasWord(low, missionActionWords)
    local hasLabel = eventHasWord(low, missionLabelWords)
    -- Shop/item/reward descriptions and generic UI labels are not objectives,
    -- even when they contain verbs or begin with an action word.
    for _, prefix in ipairs({
        "plant this ", "use this ", "these seeds ", "a legendary ", "a pack of ",
        "contains a ", "scans and collects ", "occasionally ", "your bees ",
        "your bee ", "earn infinite rewards ", "sell your crops to make that moolah"
    }) do
        if low:sub(1, #prefix) == prefix then return false end
    end
    if low == "grow all" then return false end
    if low:find(" to get ", 1, true) and
        (low:find("seed pack", 1, true) or low:find("egg pack", 1, true) or low:find("reward", 1, true)) then
        return false
    end
    -- XP counters are useful season-pass progress; arbitrary boss HP/empty counters are not.
    if low:find("xp", 1, true) and current and total then return true end
    if current and total then return hasAction or hasLabel end
    -- Require an objective-like imperative, not product descriptions such as "Plant this seed".
    local startsWithAction = false
    for _, verb in ipairs(missionActionWords) do
        if low:match("^%s*" .. verb .. "%f[%A]") then startsWithAction = true break end
    end
    return startsWithAction and (#low <= 110 or hasLabel)
end
local function eventMissionIdentity(value)
    local low = eventLower(value)
    low = low:gsub("%d[%d,%.]*%s*/%s*%d[%d,%.]*", "#/#")
    low = low:gsub("%d[%d,%.]*", "#")
    return low
end

-- Build the scanner window.
local screen = Instance.new("ScreenGui")
screen.Name = GUI_NAME
screen.ResetOnSpawn = false
screen.IgnoreGuiInset = true
screen.DisplayOrder = 10000
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screen.Parent = playerGui

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 500, 0, 455)
frame.Position = UDim2.new(0.5, -250, 0.5, -227)
frame.BackgroundColor3 = Color3.fromRGB(23, 25, 35)
frame.BorderSizePixel = 0
frame.Active = true
frame.Parent = screen
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -16, 0, 32)
title.Position = UDim2.fromOffset(8, 5)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.TextColor3 = Color3.fromRGB(245, 245, 255)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "GAG UNIVERSAL WEEKLY EVENT SCANNER"
title.Parent = frame

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -16, 0, 30)
status.Position = UDim2.fromOffset(8, 36)
status.BackgroundTransparency = 1
status.Font = Enum.Font.Gotham
status.TextSize = 11
status.TextColor3 = Color3.fromRGB(190, 205, 220)
status.TextXAlignment = Enum.TextXAlignment.Left
status.TextWrapped = true
status.Text = "Ready. Open an event panel, then press SCAN."
status.Parent = frame

local function makeButton(name, label, x, width, color)
    local b = Instance.new("TextButton")
    b.Name = name
    b.Size = UDim2.fromOffset(width, 30)
    b.Position = UDim2.fromOffset(x, 70)
    b.BackgroundColor3 = color or Color3.fromRGB(65, 75, 115)
    b.BorderSizePixel = 0
    b.Font = Enum.Font.GothamBold
    b.TextSize = 12
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Text = label
    b.Parent = frame
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    return b
end

local scanButton = makeButton("Scan", "SCAN", 8, 75)
local copyButton = makeButton("Copy", "COPY REPORT", 90, 112)
local clearButton = makeButton("Clear", "CLEAR", 214, 75, Color3.fromRGB(125, 55, 65))
local closeButton = makeButton("Close", "CLOSE", 420, 70, Color3.fromRGB(125, 55, 65))

local output = Instance.new("TextBox")
output.Name = "Report"
output.Size = UDim2.new(1, -16, 1, -112)
output.Position = UDim2.fromOffset(8, 106)
output.BackgroundColor3 = Color3.fromRGB(12, 15, 22)
output.BorderSizePixel = 0
output.ClearTextOnFocus = false
output.MultiLine = true
output.TextEditable = true
output.TextXAlignment = Enum.TextXAlignment.Left
output.TextYAlignment = Enum.TextYAlignment.Top
output.Font = Enum.Font.Code
output.TextSize = 11
output.TextColor3 = Color3.fromRGB(220, 230, 240)
output.TextWrapped = false
output.Text = "Press SCAN to inspect event UI and game folders."
output.Parent = frame
Instance.new("UICorner", output).CornerRadius = UDim.new(0, 6)

-- Drag support for mouse and touch.
local dragging, dragStart, startPosition
title.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging, dragStart, startPosition = true, input.Position, frame.Position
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
local previousSnapshot = _G.GAG_UniversalEventSnapshot or {}


local function scan()
    status.Text = "Scanning specific event interfaces..."
    local lines, snapshot, roots = {}, {}, {}
    local seen = {}
    local stats = {visible=0, hidden=0, ended=0, missions=0, storage=0, world=0}
    local function add(line)
        if #lines < 900 and not seen[line] then seen[line] = true; lines[#lines + 1] = line end
    end
    add("========== GAG UNIVERSAL WEEKLY EVENT SCAN ==========")
    add("Player: " .. player.Name .. " | Time: " .. os.date("%Y-%m-%d %H:%M:%S"))
    add("MODE: READ-ONLY. No remotes fired/invoked; no purchases or claims.")
    add("Generic Events containers, HUD, inventory, pet, and trade interfaces are excluded.")
    add("")

    for _, object in ipairs(playerGui:GetChildren()) do
        if eventIsEventRoot(object, playerGui) then roots[#roots + 1] = object end
    end
    table.sort(roots, function(a, b) return a.Name < b.Name end)
    add("[SECTION] SPECIFIC EVENT INTERFACES")
    if #roots == 0 then add("[INFO] No specifically named event interface found. Open an event panel and scan again.") end

    for _, root in ipairs(roots) do
        local shown = eventVisible(root, playerGui)
        local rootKey = safePath(root)
        local missionLines, missionSeen = {}, {}
        local ended = false
        for _, descendant in ipairs(root:GetDescendants()) do
            local value = textOf(descendant)
            local clean = eventCleanText(value)
            if clean ~= "" then
                local low = eventLower(clean)
                if low:find("event ended", 1, true) or low:find("event has ended", 1, true) or low:find("ended!", 1, true) then ended = true end
                if eventIsMission(clean) then
                    local identity = eventMissionIdentity(clean)
                    if not missionSeen[identity] then
                        missionSeen[identity] = true
                        missionLines[#missionLines + 1] = clean
                    end
                end
            end
        end
        local statusTag
        if ended then statusTag = "ENDED TEXT DETECTED"; stats.ended += 1
        elseif shown then statusTag = "VISIBLE CANDIDATE"; stats.visible += 1
        else statusTag = "HIDDEN / LEFTOVER"; stats.hidden += 1 end
        add("[" .. statusTag .. "] " .. rootKey)
        table.sort(missionLines)
        for _, mission in ipairs(missionLines) do
            local current, total = eventProgress(mission)
            local stateText = current and (current >= total and "COMPLETE TEXT" or "IN PROGRESS") or "PROGRESS UNKNOWN"
            add("  MISSION | " .. mission .. " | " .. stateText)
            local key = rootKey .. " | " .. eventMissionIdentity(mission)
            snapshot[key] = {text=mission, current=current, total=total}
            stats.missions += 1
        end
        if #missionLines == 0 then add("  No objective/progress lines detected.") end
        add("")
    end

    add("[SECTION] EVENT-RELATED STORAGE / WORLD NAMES (DISCOVERY ONLY)")
    for _, object in ipairs(ReplicatedStorage:GetDescendants()) do
        if eventHasWord(object.Name, eventNameWords) then
            add("[STORAGE] " .. safePath(object) .. " | " .. object.ClassName)
            stats.storage += 1
        end
    end
    for _, object in ipairs(Workspace:GetDescendants()) do
        if eventHasWord(object.Name, eventNameWords) then
            add("[WORLD] " .. safePath(object) .. " | " .. object.ClassName)
            stats.world += 1
        end
    end

    -- General quest/task evidence is reported separately from event-root missions.
    local questEvidence, questSeen = {}, {}
    for _, object in ipairs(playerGui:GetDescendants()) do
        if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
            local path = safePath(object)
            local lowPath = lower(path)
            local inQuestBranch =
                lowPath:find("quest", 1, true) or
                lowPath:find("tasks", 1, true) or
                lowPath:find("bonus", 1, true) or
                lowPath:find("seasonpass", 1, true)
            if inQuestBranch then
                local clean = eventCleanText(textOf(object))
                if clean ~= "" and eventIsMission(clean) then
                    local identity = path .. "|" .. eventMissionIdentity(clean)
                    if not questSeen[identity] then
                        questSeen[identity] = true
                        local progressText = "PROGRESS UNKNOWN"
                        local segment = object.Parent
                        if segment then
                            for _, sibling in ipairs(segment:GetDescendants()) do
                                local current, total = eventProgress(textOf(sibling))
                                if current and total then
                                    progressText = tostring(current) .. "/" .. tostring(total)
                                    break
                                end
                            end
                        end
                        questEvidence[#questEvidence + 1] = {
                            path=path, text=clean, progress=progressText,
                            visible=visible(object)
                        }
                    end
                end
            end
        end
    end
    table.sort(questEvidence, function(a, b) return a.path < b.path end)
    add("[SECTION] GENERAL QUEST EVIDENCE (SEPARATE FROM EVENTS)")
    for _, evidence in ipairs(questEvidence) do
        add("[QUEST] " .. evidence.path .. " | " .. evidence.text ..
            " | " .. evidence.progress .. " | " .. (evidence.visible and "VISIBLE" or "HIDDEN"))
    end
    if #questEvidence == 0 then add("[QUEST] No qualifying quest/task text found.") end
    add("")

    local added, removed, progressChanges = {}, {}, {}
    if previousSnapshot then
        for key, item in pairs(snapshot) do
            local old = previousSnapshot[key]
            if not old then table.insert(added, item.text)
            elseif item.current and old.current and item.current ~= old.current then
                table.insert(progressChanges, item.text .. " | " .. tostring(old.current) .. " -> " .. tostring(item.current))
            end
        end
        for key, item in pairs(previousSnapshot) do
            if not snapshot[key] then table.insert(removed, item.text) end
        end
        table.sort(added); table.sort(removed); table.sort(progressChanges)
        add("")
        add("[SECTION] SCAN-TO-SCAN MISSION CHANGES")
        add("New missions: " .. #added)
        for _, item in ipairs(added) do add("[NEW] " .. item) end
        add("Progress changes: " .. #progressChanges)
        for _, item in ipairs(progressChanges) do add("[PROGRESS] " .. item) end
        add("No longer detected: " .. #removed)
        for _, item in ipairs(removed) do add("[GONE] " .. item) end
    else
        add("")
        add("[SECTION] SCAN-TO-SCAN MISSION CHANGES")
        add("First scan establishes the baseline.")
    end
    previousSnapshot = snapshot
    _G.GAG_UniversalEventSnapshot = snapshot
    add("")
    add("[SUMMARY]")
    add("Specific event roots=" .. #roots .. " | visible=" .. stats.visible .. " | hidden=" .. stats.hidden .. " | ended=" .. stats.ended)
    add("Mission/progress lines=" .. stats.missions .. " | storage names=" .. stats.storage .. " | world names=" .. stats.world)
    add("Progress completion is shown only for readable numeric current/total pairs.")
    add("Visible UI is a candidate only; hidden UI may be leftover. No remote is ever invoked.")
    add("========== SCAN COMPLETE ==========")

    lastReport = table.concat(lines, "\\n")
    output.Text = lastReport
    status.Text = "Done | roots " .. #roots .. " | missions " .. stats.missions .. " | visible " .. stats.visible .. " | hidden " .. stats.hidden
    print(lastReport)
end

scanButton.MouseButton1Click:Connect(function()
    local ok, err = pcall(scan)
    if not ok then
        status.Text = "Scan error: " .. tostring(err)
        warn("[GAG Event Scanner] " .. tostring(err))
    end
end)

clearButton.MouseButton1Click:Connect(function()
    lastReport = ""
    output.Text = "Report cleared. Previous scan baseline is preserved; press SCAN for a new report."
    status.Text = "Report cleared | scan history preserved."
end)

copyButton.MouseButton1Click:Connect(function()
    if lastReport == "" then status.Text = "Run SCAN first."; return end
    local clipboard
    pcall(function()
        if type(getgenv) == "function" then
            local env = getgenv()
            clipboard = env.setclipboard or env.toclipboard
        end
    end)
    if not clipboard then pcall(function() clipboard = setclipboard or toclipboard end) end
    if type(clipboard) == "function" then
        local ok = pcall(clipboard, lastReport)
        status.Text = ok and "Report copied. Paste it into chat." or "Clipboard failed; copy from the report box."
    else
        status.Text = "Clipboard API unavailable; select and copy from the report box."
        output:CaptureFocus()
    end
end)

closeButton.MouseButton1Click:Connect(function()
    screen:Destroy()
end)

status.Text = "Ready. Open an event panel, then press SCAN."
print("[GAG Event Scanner] Loaded. Read-only universal weekly event scanner.")
