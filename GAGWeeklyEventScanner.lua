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
    status.Text = "Scanning event interfaces and related data..."
    local lines, seen = {}, {}
    local snapshot = {}
    local stats = {eventRoots = 0, visibleRoots = 0, hiddenRoots = 0, missionHits = 0, shopHits = 0, guiHits = 0, storageHits = 0, worldHits = 0}
    local function add(line)
        if #lines < 900 and not seen[line] then
            seen[line] = true
            lines[#lines + 1] = line
        end
    end
    local function record(category, obj, detail)
        local line = "[" .. category .. "] " .. safePath(obj) .. " | " .. detail
        snapshot[line] = true
        add(line)
    end

    add("========== GAG UNIVERSAL WEEKLY EVENT SCAN ==========")
    add("Player: " .. player.Name .. " | Time: " .. os.date("%Y-%m-%d %H:%M:%S"))
    add("MODE: READ-ONLY. No remotes fired/invoked; no purchases or claims.")
    add("Status is evidence only: visible panels are candidates, not proof server-side event status.")
    add("")

    -- Candidate roots include the game's Events folder, event-named ScreenGuis,
    -- and shop/quest interfaces whose names suggest event content.
    local roots, rootSet = {}, {}
    local function addRoot(obj)
        if obj and not rootSet[obj] then
            rootSet[obj] = true
            roots[#roots + 1] = obj
        end
    end

    local eventsFolder = playerGui:FindFirstChild("Events")
    if eventsFolder then addRoot(eventsFolder) end

    for _, obj in ipairs(playerGui:GetDescendants()) do
        if obj:IsA("ScreenGui") and hasAny(obj.Name, EVENT_WORDS) then
            addRoot(obj)
        elseif obj.Parent == playerGui and hasAny(obj.Name, EVENT_WORDS) then
            addRoot(obj)
        elseif obj.Parent == playerGui and (hasAny(obj.Name, {"eventshop", "event_shop", "quest", "mission"})) then
            addRoot(obj)
        end
    end

    add("[SECTION] EVENT ROOTS")
    if #roots == 0 then
        add("[INFO] No obvious event root found. Open an event UI and scan again.")
    end

    for _, root in ipairs(roots) do
        stats.eventRoots += 1
        local isShown = visible(root)
        if isShown then stats.visibleRoots += 1 else stats.hiddenRoots += 1 end
        local rootText = {}
        for _, descendant in ipairs(root:GetDescendants()) do
            local value = textOf(descendant)
            if value ~= "" and #rootText < 100 then rootText[#rootText + 1] = value end
        end
        local joined = lower(table.concat(rootText, " | "))
        local ended = string.find(joined, "event ended", 1, true)
            or string.find(joined, "event has ended", 1, true)
            or string.find(joined, "ended!", 1, true)
        local statusTag = ended and "ENDED TEXT DETECTED"
            or (isShown and "VISIBLE CANDIDATE" or "HIDDEN / LEFTOVER")
        record("EVENT ROOT " .. statusTag, root, "Class=" .. root.ClassName .. " | Visible=" .. tostring(isShown))

        local emitted = 0
        for _, descendant in ipairs(root:GetDescendants()) do
            local value = textOf(descendant)
            local relevant = value ~= "" and (hasAny(value, ACTIVITY_WORDS) or hasAny(value, EVENT_WORDS)
                or string.find(value, "%d+%s*/%s*%d+") ~= nil)
            if relevant then
                local tag = visible(descendant) and "VISIBLE TEXT" or "HIDDEN TEXT"
                record(tag, descendant, value)
                if hasAny(value, {"quest", "mission", "objective", "task", "progress", "requirement", "deliver", "harvest", "hatch", "compressor", "earn", "trade", "power", "grow", "defeat", "waves", "pollinate", "collect", "plant"}) then
                    stats.missionHits += 1
                end
                if hasAny(value, {"shop", "stock", "buy", "price", "cost", "restock"}) then
                    stats.shopHits += 1
                end
                emitted += 1
                if emitted >= 65 then break end
            end
        end
    end

    -- Event-by-event mission tracker. This groups observed objectives and
    -- progress under their owning UI root; it does not infer server activity.
    add("")
    add("[SECTION] EVENT-BY-EVENT MISSION TRACKER")
    local missionGroupCount, missionLineCount = 0, 0
    for _, root in ipairs(roots) do
        local rootName = tostring(root.Name)
        local shown = visible(root)
        local missionLines, missionSeen = {}, {}
        local endedText = false
        for _, descendant in ipairs(root:GetDescendants()) do
            local value = textOf(descendant)
            if value ~= "" then
                local low = lower(value)
                if string.find(low, "event ended", 1, true)
                    or string.find(low, "event has ended", 1, true)
                    or string.find(low, "ended!", 1, true) then
                    endedText = true
                end
                local hasProgress = string.find(value, "%d+%s*/%s*%d+") ~= nil
                local isMission = hasAny(value, {
                    "quest", "mission", "objective", "task", "progress",
                    "collect", "harvest", "plant", "deliver", "submit",
                    "hatch", "compressor", "earn", "trade", "power", "grow",
                    "defeat", "waves", "pollinate", "convert", "upgrade",
                    "unlock", "feed", "complete", "discover"
                }) ~= nil
                if hasProgress or isMission then
                    local clean = string.gsub(string.gsub(value, "[%c]", " "), "%s+", " ")
                    if #clean > 180 then clean = string.sub(clean, 1, 180) .. "..." end
                    if not missionSeen[clean] then
                        missionSeen[clean] = true
                        missionLines[#missionLines + 1] = clean
                    end
                end
            end
        end
        if #missionLines > 0 or endedText then
            missionGroupCount = missionGroupCount + 1
            table.sort(missionLines)
            local groupStatus = endedText and "ENDED TEXT DETECTED"
                or (shown and "VISIBLE CANDIDATE" or "HIDDEN / LEFTOVER")
            add("[" .. groupStatus .. "] " .. safePath(root))
            if #missionLines == 0 then
                add("  No clear mission/progress text found.")
            else
                for _, mission in ipairs(missionLines) do
                    add("  MISSION | " .. mission)
                    snapshot["MISSION | " .. safePath(root) .. " | " .. mission] = true
                    missionLineCount = missionLineCount + 1
                end
            end
        end
    end
    add("Mission groups=" .. missionGroupCount .. " | mission/progress lines=" .. missionLineCount)
    add("Status rule: visible = candidate only; hidden = leftover evidence; ended = explicit ended text.")
    add("Progress is observed UI text, not proof a task is currently completable.")
    add("")

    -- Event-related GUI labels and buttons outside the candidate roots.
    add("")
    add("[SECTION] EVENT ITEMS / MISSIONS / SHOP UI")
    for _, obj in ipairs(playerGui:GetDescendants()) do
        local name = lower(obj.Name)
        local value = lower(textOf(obj))
        local relevant = hasAny(name, EVENT_WORDS) or hasAny(value, EVENT_WORDS)
        if relevant then
            local detail = "Class=" .. obj.ClassName
            local visibleTag = visible(obj) and "VISIBLE" or "HIDDEN"
            local text = textOf(obj)
            if text ~= "" then detail = detail .. " | Text=" .. text end
            record("GUI " .. visibleTag, obj, detail)
            stats.guiHits += 1
        end
    end

    -- Search replicated data by event/activity-related names only. This is
    -- discovery, not proof that a remote is safe or should be called.
    add("")
    add("[SECTION] REPLICATED STORAGE EVENT-RELATED OBJECTS")
    for _, obj in ipairs(ReplicatedStorage:GetDescendants()) do
        if hasAny(obj.Name, EVENT_WORDS) or hasAny(obj.Name, ACTIVITY_WORDS) then
            record("REPLICATED OBJECT", obj, "Class=" .. obj.ClassName .. " | Name=" .. obj.Name)
            stats.storageHits += 1
        end
    end

    add("")
    add("[SECTION] WORKSPACE EVENT-RELATED OBJECTS")
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if hasAny(obj.Name, EVENT_WORDS) then
            record("WORLD OBJECT", obj, "Class=" .. obj.ClassName .. " | Name=" .. obj.Name)
            stats.worldHits += 1
        end
    end

    local added, removed = {}, {}
    for line in pairs(snapshot) do
        if not previousSnapshot[line] then added[#added + 1] = line end
    end
    for line in pairs(previousSnapshot) do
        if not snapshot[line] then removed[#removed + 1] = line end
    end
    table.sort(added)
    table.sort(removed)

    add("")
    add("[SECTION] SCAN-TO-SCAN CHANGES (THIS EXECUTOR SESSION)")
    add("New entries: " .. #added)
    for _, line in ipairs(added) do add("[NEW] " .. line) end
    add("Entries no longer detected: " .. #removed)
    for _, line in ipairs(removed) do add("[NO LONGER DETECTED] " .. line) end

    add("")
    add("[SECTION] PREVIOUS UPLOADED SCAN ANALYSIS (REFERENCE ONLY)")
    add("Source scan timestamp: 2026-12-12 20:56:45 | Player: Reformat15")
    add("These are findings from the uploaded report, not a claim about the game's live state now.")
    add("")
    add("[CHRISTMAS 2026 PART 1] Update-log text listed four objectives:")
    add(" - Power the Gifts using Festive plants from the Christmas Garden.")
    add(" - Grow Festive plants in the Christmas Garden.")
    add(" - Use Jingle Bells in the new event shop.")
    add(" - Check the Advent calendar every day for rewards.")
    add("Evidence note: ChristmasStockingUI was visible; Christmas 2026 shop and gift-reward interfaces were hidden in that scan.")
    add("")
    add("[DINO / PREHISTORIC QUESTS] Hidden DinoQuests_UI showed: Collect 15M Cash | progress 0/15,000,000.")
    add("[HONEY / QUEEN BEE QUESTS] Hidden TeamEventRewards_UI showed:")
    add(" - Hatch 3 bee eggs in your honey garden | 0/3.")
    add(" - Fill the honey compressor 15 times | 0/15.")
    add(" - Earn 1,500 Honey Coins | 0/1,500.")
    add("Honey Coin Shop evidence: Professor Bee X1 Stock; Honey Honey Daisy X3 Stock. The shop UI was hidden.")
    add("")
    add("[BIZZY BEES PART 4] Hidden intro UI described travelling through the portal, fighting wasp waves, earning rewards, and Bee Enchantments.")
    add("[WASP DUNGEON] Hidden UI explicitly displayed 'Event Ended!' and 0/100 waves; classify as ended evidence in that scan.")
    add("[DIGGING] Hidden Digging_UI displayed 24m 16s remaining. Treat as an unconfirmed/stale timer because its UI was hidden.")
    add("[SUMMER 2026] SummerChestHuntUI was a visible candidate. SummerHarvestUI was hidden and showed 403/416 discovered and 80,123/124,302 progress.")
    add("[OTHER VISIBLE CANDIDATES] SafariJeepControllerUI, EasterEggHuntUI, TeamEventPartyInvite_UI, BeeHoverUI, and BeeHealth_UI were visible candidates; the report did not prove their event missions were currently active.")
    add("[LUNAR GLOW] Hidden reward UI described trading Moonlit fruits for Lunar Points; progress 0/5.")
    add("[LEGACY / HIDDEN UI] Zen, Fall Market, Fairy, Christmas 2025, Harvest Moon, Campfire/Summer, Anubis shop, Halloween, and older Bizzy Bee interfaces appeared hidden. Hidden UI alone does not prove an event is active.")
    add("")
    add("[INTERPRETATION RULES]")
    add(" - VISIBLE CANDIDATE = interface visible in that scan only; confirm by opening the event and rescanning.")
    add(" - HIDDEN / LEFTOVER = interface exists but is hidden; do not mark active from this alone.")
    add(" - ENDED = explicit ended text was found; retain as ended evidence, not a live event.")
    add(" - A quest objective/progress pair is reported as observed UI text, not proof it can currently be completed.")
    add(" - Never invoke remotes from this scanner. It remains read-only.")
    add("")
    add("")
    add("[SECTION] LATEST UPLOADED SCAN ANALYSIS (REFERENCE ONLY)")
    add("Source scan timestamp: 2026-12-12 21:09:55 | Player: Reformat15")
    add("This is a historical snapshot from the uploaded report. It is not live event status.")
    add("")
    add("[CHRISTMAS 2026 ADVENT CALENDAR]")
    add(" - Advent2026Calendar_UI was present but hidden.")
    add(" - Reward labels observed: Day 2 = 2x Wrapped Crate; Day 5 = 1x Glacier Egg; Day 8 = 2x Glacier Egg; Day 11 = 3x Gumdrop Seed; Day 12 = 3x Wrapped Crate; Day 15 = 2x Glacier Egg; Day 17 = 1x Festive Fireplace.")
    add(" - Other day entries existed without a readable RewardName in this scan.")
    add(" - Claim, Claimed!, and CLAIMED labels coexist in UI templates; this scan cannot determine actual per-day claim state.")
    add(" - Hidden Advent bonus quest text showed Collect 15M Cash | 0/15,000,000.")
    add("")
    add("[CHRISTMAS 2026 INTERFACES]")
    add(" - ChristmasStockingUI was visible (BillboardGui candidate).")
    add(" - Advent2026Calendar_UI, ChristmasGiftsRewards_UI, and Christmas2026EventShop_UI were hidden.")
    add(" - Christmas shop UI showed a restock timer label of 4:30; because the panel was hidden, treat it as stale/unconfirmed.")
    add("")
    add("[HONEY COIN SHOP]")
    add(" - HoneyCoinShopEventShop_UI was hidden; categories included Honey Coins, Honey Seeds, and Normal Seeds, each showing a locked label that says Feed NPC to unlock.")
    add(" - Honey Honey Daisy showed X2 Stock.")
    add(" - Hive Crate and Professor Bee showed X0 Stock / NO STOCK.")
    add(" - Shop warning says Honey seeds can only be planted in the Honey garden and can be converted to normal seeds with the Honey Incubator.")
    add(" - Honey shop data is historical hidden-UI evidence, not proof that the shop is currently usable.")
    add("")
    add("[OTHER VISIBLE UI CANDIDATES]")
    add(" - ChristmasStockingUI, SafariJeepControllerUI, BeeHealth_UI, EasterEggHuntUI, TeamEventPartyInvite_UI, and BeeHoverUI were visible candidates in this scan.")
    add(" - The Events folder itself was visible; many nested event interfaces were hidden.")
    add("")
    add("[EXPLICIT ENDED EVIDENCE]")
    add(" - BizzyBeeWaspDungeon_UI timer text displayed Event Ended! while its interface was hidden.")
    add(" - Keep this separate from active candidates; a hidden ended panel is not an active event.")
    add("")
    add("[SUMMER 2026 HIDDEN PROGRESS]")
    add(" - SummerHarvestUI showed 403 / 416 Discovered and 80,123 / 124,302 progress.")
    add(" - Summer seed and Tide Token shop interfaces were hidden; their visible restock labels may be stale.")
    add("")
    add("[SCAN INTERPRETATION]")
    add(" - Do not infer actual claim state from template labels when Claim and Claimed labels both exist.")
    add(" - Do not treat a restock countdown inside a hidden shop as a live countdown.")
    add(" - Record stock only as observed text and preserve the UI visibility status alongside it.")
    add(" - Visible UI means candidate only; verify by opening the interface and scanning again.")
    add(" - Scanner remains read-only; never fire or invoke remotes.")
    add("")
    add("")
    add("[SECTION] SUMMARY")
    add("Event roots=" .. stats.eventRoots .. " | visible roots=" .. stats.visibleRoots .. " | hidden roots=" .. stats.hiddenRoots)
    add("GUI matches=" .. stats.guiHits .. " | mission-related text hits=" .. stats.missionHits .. " | shop-related text hits=" .. stats.shopHits)
    add("ReplicatedStorage matches=" .. stats.storageHits .. " | Workspace matches=" .. stats.worldHits)
    add("NOTE: First scan establishes the baseline. Run another scan after opening panels or after a weekly update to see differences.")
    add("NOTE: Hidden/removed UI can be leftover content; a visible panel is only a candidate until confirmed in-game.")
    add("========== SCAN COMPLETE ==========")

    previousSnapshot = snapshot
    _G.GAG_UniversalEventSnapshot = snapshot
    lastReport = table.concat(lines, "\n")
    output.Text = lastReport
    status.Text = "Done | event roots " .. stats.eventRoots .. " | new " .. #added .. " | removed " .. #removed
    print(lastReport)
end

scanButton.MouseButton1Click:Connect(function()
    local ok, err = pcall(scan)
    if not ok then
        status.Text = "Scan error: " .. tostring(err)
        warn("[GAG Event Scanner] " .. tostring(err))
    end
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
