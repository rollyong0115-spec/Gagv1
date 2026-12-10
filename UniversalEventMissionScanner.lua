-- GAG WEEKLY UPDATE / CHRISTMAS EVENT SCANNER
-- Focused, read-only scanner for the currently loaded Christmas 2026 update UI.
-- Distinguishes visible UI from hidden leftovers and explicit ended/claimed states.
-- It does NOT fire remotes, invoke functions, buy, collect, submit, or mutate game state.
-- Run after opening the current event panels. Press SCAN again after switching panels.

local Players = game:GetService("Players")
local player = Players.LocalPlayer
if not player then warn("[GAG Weekly Scanner] LocalPlayer unavailable."); return end
local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 10)
if not playerGui then warn("[GAG Weekly Scanner] PlayerGui unavailable."); return end

local GUI_NAME = "GAG_Weekly_Update_Scanner"
local old = playerGui:FindFirstChild(GUI_NAME)
if old then old:Destroy() end

local TARGETS = {
    "christmas", "christmas2026", "jingle", "bell", "advent", "elf",
    "festive", "north star", "nutcracker", "frostspice", "incubator",
    "wrapped", "glacier", "snowy", "winter", "gift", "present"
}
local MISSION_WORDS = {
    "quest", "mission", "objective", "task", "progress", "complete",
    "claim", "reward", "submit", "deliver", "collect", "harvest", "plant"
}
local SHOP_WORDS = {
    "shop", "stock", "buy", "price", "cost", "sold out", "robux", "seed", "egg", "crate"
}
local function lower(v) return string.lower(tostring(v or "")) end
local function hasAny(s, words)
    s = lower(s)
    for _, w in ipairs(words) do
        if string.find(s, w, 1, true) then return w end
    end
    return nil
end
local function pathOf(obj)
    local ok, v = pcall(function() return obj:GetFullName() end)
    return ok and v or obj.Name
end
local function isVisible(obj)
    local node = obj
    while node and node ~= playerGui do
        if node:IsA("GuiObject") and not node.Visible then return false end
        if node:IsA("ScreenGui") and not node.Enabled then return false end
        node = node.Parent
    end
    return true
end
local function getText(obj)
    if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
        local ok, v = pcall(function() return obj.Text end)
        if ok then return tostring(v) end
    end
    return ""
end

local gui = Instance.new("ScreenGui")
gui.Name = GUI_NAME
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 10000
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 410, 0, 440)
frame.Position = UDim2.new(0.5, -205, 0.5, -220)
frame.BackgroundColor3 = Color3.fromRGB(22, 25, 34)
frame.BorderSizePixel = 0
frame.Active = true
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -16, 0, 32)
title.Position = UDim2.fromOffset(8, 5)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.TextColor3 = Color3.fromRGB(245, 245, 255)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "GAG WEEKLY UPDATE SCANNER"
title.Parent = frame

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -16, 0, 32)
status.Position = UDim2.fromOffset(8, 37)
status.BackgroundTransparency = 1
status.Font = Enum.Font.Gotham
status.TextSize = 11
status.TextColor3 = Color3.fromRGB(190, 205, 220)
status.TextWrapped = true
status.TextXAlignment = Enum.TextXAlignment.Left
status.Text = "Open the current Christmas event panel, then press SCAN."
status.Parent = frame

local function button(name, label, x, width, color)
    local b = Instance.new("TextButton")
    b.Name = name
    b.Size = UDim2.fromOffset(width, 30)
    b.Position = UDim2.fromOffset(x, 72)
    b.BackgroundColor3 = color or Color3.fromRGB(55, 75, 110)
    b.BorderSizePixel = 0
    b.Font = Enum.Font.GothamBold
    b.TextSize = 12
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Text = label
    b.Parent = frame
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    return b
end
local scanButton = button("Scan", "SCAN", 8, 82)
local copyButton = button("Copy", "COPY REPORT", 96, 112)
local closeButton = button("Close", "CLOSE", 338, 64, Color3.fromRGB(125, 55, 65))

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
output.Text = "Press SCAN to inspect the current weekly event."
output.Parent = frame
Instance.new("UICorner", output).CornerRadius = UDim.new(0, 6)

local dragging, dragStart, startPos
title.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging, dragStart, startPos = true, input.Position, frame.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)
game:GetService("UserInputService").InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local d = input.Position - dragStart
        frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end
end)

local lastReport = ""
local function scan()
    status.Text = "Scanning visible weekly event UI..."
    local lines, seen = {}, {}
    local counts = {active = 0, leftover = 0, uncertain = 0, mission = 0, shop = 0}
    local function add(s)
        if #lines < 520 and not seen[s] then seen[s] = true; table.insert(lines, s) end
    end
    add("GAG WEEKLY UPDATE SCAN")
    add("Player: " .. player.Name .. " | Time: " .. os.date("%Y-%m-%d %H:%M:%S"))
    add("MODE: READ-ONLY. No remote is fired or invoked.")
    add("STATUS RULE: ACTIVE = visible current-event UI evidence; LEFTOVER = hidden or explicitly ended; UNCERTAIN = name exists without clear live evidence.")
    add("")

    local roots = {}
    for _, obj in ipairs(playerGui:GetDescendants()) do
        if obj:IsA("ScreenGui") and hasAny(obj.Name, TARGETS) then
            table.insert(roots, obj)
        end
    end
    -- Also include nested event roots that may not be ScreenGuis.
    for _, obj in ipairs(playerGui:GetDescendants()) do
        if obj.Parent == playerGui and hasAny(obj.Name, TARGETS) and not obj:IsA("ScreenGui") then
            table.insert(roots, obj)
        end
    end

    local rootSeen = {}
    add("[SECTION] CHRISTMAS / WEEKLY UPDATE PANELS")
    if #roots == 0 then add("[UNCERTAIN] No Christmas/festive panel root found in PlayerGui. Open the event UI and scan again.") end
    for _, root in ipairs(roots) do
        if not rootSeen[root] then
            rootSeen[root] = true
            local visible = isVisible(root)
            local statusTag = visible and "ACTIVE CANDIDATE" or "OLD / LEFTOVER (HIDDEN)"
            local localTexts = {}
            for _, d in ipairs(root:GetDescendants()) do
                local t = getText(d)
                if t ~= "" then
                    table.insert(localTexts, t)
                    if #localTexts >= 100 then break end
                end
            end
            local joined = lower(table.concat(localTexts, " | "))
            local ended = string.find(joined, "event ended", 1, true)
                or string.find(joined, "ended!", 1, true)
                or string.find(joined, "event has ended", 1, true)
            local hasLiveAction = string.find(joined, "buy", 1, true)
                or string.find(joined, "claim", 1, true)
                or string.find(joined, "submit", 1, true)
                or string.find(joined, "available", 1, true)
                or string.find(joined, "stock", 1, true)
            if ended then
                statusTag = "OLD / ENDED"
                counts.leftover += 1
            elseif not visible then
                counts.leftover += 1
            elseif hasLiveAction then
                statusTag = "ACTIVE CANDIDATE"
                counts.active += 1
            else
                statusTag = "UNCERTAIN"
                counts.uncertain += 1
            end
            add("[" .. statusTag .. "] " .. pathOf(root) .. " | " .. root.ClassName)
            -- Only print useful text, not every repeated UI button name.
            local emitted = 0
            for _, d in ipairs(root:GetDescendants()) do
                local t = getText(d)
                if t ~= "" then
                    local relevant = hasAny(t, TARGETS) or hasAny(t, MISSION_WORDS) or hasAny(t, SHOP_WORDS)
                        or string.find(t, "%d+%s*/%s*%d+") ~= nil
                        or string.find(lower(t), "sold out", 1, true)
                    if relevant then
                        local tag = isVisible(d) and "VISIBLE TEXT" or "HIDDEN TEXT"
                        add("  [" .. tag .. "] " .. pathOf(d) .. " | " .. t)
                        emitted += 1
                        if emitted >= 35 then break end
                    end
                end
            end
        end
    end

    add("")
    add("[SECTION] CURRENT EVENT ITEMS / QUESTS / SHOP EVIDENCE")
    for _, obj in ipairs(playerGui:GetDescendants()) do
        local nm = lower(obj.Name)
        local tx = lower(getText(obj))
        local relevant = hasAny(nm, TARGETS) or hasAny(tx, TARGETS)
        if relevant and isVisible(obj) then
            local txt = getText(obj)
            if txt ~= "" and (hasAny(txt, MISSION_WORDS) or hasAny(txt, SHOP_WORDS) or hasAny(txt, TARGETS)
                or string.find(txt, "%d+%s*/%s*%d+") ~= nil) then
                if hasAny(txt, MISSION_WORDS) then counts.mission += 1 end
                if hasAny(txt, SHOP_WORDS) then counts.shop += 1 end
                add("[VISIBLE EVIDENCE] " .. pathOf(obj) .. " | " .. txt)
            elseif obj:IsA("GuiObject") then
                add("[VISIBLE ITEM/UI] " .. pathOf(obj) .. " | " .. obj.ClassName)
            end
        end
    end

    add("")
    add("[SECTION] SUMMARY")
    add("Visible active candidates=" .. counts.active .. " | hidden/ended panels=" .. counts.leftover
        .. " | uncertain panels=" .. counts.uncertain .. " | mission text hits=" .. counts.mission
        .. " | shop text hits=" .. counts.shop)
    add("IMPORTANT: A visible panel is only an active candidate, not proof the server accepts an action.")
    add("No matching panel does not prove the event is removed; it may need to be opened first.")
    lastReport = table.concat(lines, "\n")
    output.Text = lastReport
    status.Text = "Scan complete. Active candidates " .. counts.active .. " | leftover " .. counts.leftover .. " | uncertain " .. counts.uncertain
    print(lastReport)
end

scanButton.MouseButton1Click:Connect(function()
    local ok, err = pcall(scan)
    if not ok then status.Text = "Scan error: " .. tostring(err); warn("[GAG Weekly Scanner] " .. tostring(err)) end
end)
copyButton.MouseButton1Click:Connect(function()
    if lastReport == "" then status.Text = "Scan first."; return end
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
        status.Text = ok and "Report copied. Paste it into chat." or "Clipboard failed. Copy from report box or F9."
    else
        status.Text = "Clipboard unavailable. Copy report text from the box or F9."
    end
end)
closeButton.MouseButton1Click:Connect(function() gui:Destroy() end)

status.Text = "Ready. Open the current Christmas event panel, then press SCAN."
print("[GAG Weekly Scanner] Loaded. Read-only; open the current event UI and press SCAN.")
