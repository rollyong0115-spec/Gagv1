-- GAG READ-ONLY EXPLORER LITE
-- Dex-inspired UI hierarchy viewer for learning and event-panel inspection.
-- Scope: LocalPlayer.PlayerGui UI objects only.
-- Read-only: does not inspect scripts/remotes, access CoreGui, call HTTP,
-- fire/invoke remotes, change game objects, or alter gameplay state.

local Players = game:GetService("Players")
local player = Players.LocalPlayer
if not player then
    warn("[GAG Explorer Lite] LocalPlayer unavailable.")
    return
end

local playerGui = player:FindFirstChildOfClass("PlayerGui")
    or player:WaitForChild("PlayerGui", 10)
if not playerGui then
    warn("[GAG Explorer Lite] PlayerGui unavailable.")
    return
end

local GUI_NAME = "GAG_ReadOnly_Explorer_Lite"
local previous = playerGui:FindFirstChild(GUI_NAME)
if previous then previous:Destroy() end

local MAX_RESULTS = 800
local MAX_TEXT = 100

local function safeText(object)
    if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
        local ok, value = pcall(function() return object.Text end)
        if ok then
            value = tostring(value or ""):gsub("[%c]", " ")
            value = value:gsub("%s+", " ")
            if #value > MAX_TEXT then value = value:sub(1, MAX_TEXT) .. "..." end
            return value
        end
    end
    return ""
end

local function effectiveVisible(object)
    local node = object
    while node and node ~= playerGui do
        if node:IsA("GuiObject") and not node.Visible then
            return false
        end
        if node:IsA("ScreenGui") and not node.Enabled then
            return false
        end
        node = node.Parent
    end
    return true
end

local function safePath(object)
    local ok, value = pcall(function() return object:GetFullName() end)
    return ok and value or object.Name
end

local function clean(value)
    return tostring(value or ""):gsub("[%c]", " "):gsub("%s+", " ")
end

-- Build a compact, touch-friendly window.
local screen = Instance.new("ScreenGui")
screen.Name = GUI_NAME
screen.ResetOnSpawn = false
screen.IgnoreGuiInset = true
screen.DisplayOrder = 10000
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screen.Parent = playerGui

local frame = Instance.new("Frame")
frame.Name = "ExplorerWindow"
frame.Size = UDim2.new(0.94, 0, 0.82, 0)
frame.Position = UDim2.new(0.03, 0, 0.09, 0)
frame.BackgroundColor3 = Color3.fromRGB(20, 23, 32)
frame.BorderSizePixel = 0
frame.Parent = screen
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -16, 0, 30)
title.Position = UDim2.fromOffset(8, 5)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.TextColor3 = Color3.fromRGB(240, 244, 255)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "GAG EXPLORER LITE  |  READ-ONLY"
title.Parent = frame

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -16, 0, 30)
status.Position = UDim2.fromOffset(8, 34)
status.BackgroundTransparency = 1
status.Font = Enum.Font.Gotham
status.TextSize = 10
status.TextColor3 = Color3.fromRGB(175, 195, 215)
status.TextWrapped = true
status.TextXAlignment = Enum.TextXAlignment.Left
status.Text = "Scope: your PlayerGui UI only. Press SCAN."
status.Parent = frame

local search = Instance.new("TextBox")
search.Name = "Search"
search.Size = UDim2.new(1, -16, 0, 34)
search.Position = UDim2.fromOffset(8, 66)
search.BackgroundColor3 = Color3.fromRGB(34, 39, 53)
search.BorderSizePixel = 0
search.ClearTextOnFocus = false
search.Font = Enum.Font.Gotham
search.TextSize = 13
search.TextColor3 = Color3.fromRGB(240, 244, 255)
search.PlaceholderColor3 = Color3.fromRGB(145, 155, 175)
search.PlaceholderText = "Filter by name, class, or visible text (e.g. christmas)"
search.Text = ""
search.TextXAlignment = Enum.TextXAlignment.Left
search.Parent = frame
Instance.new("UICorner", search).CornerRadius = UDim.new(0, 6)

local function makeButton(name, label, xScale, width, color)
    local button = Instance.new("TextButton")
    button.Name = name
    button.Size = UDim2.new(0, width, 0, 30)
    button.Position = UDim2.new(xScale, 0, 0, 106)
    button.BackgroundColor3 = color or Color3.fromRGB(57, 82, 125)
    button.BorderSizePixel = 0
    button.Font = Enum.Font.GothamBold
    button.TextSize = 11
    button.TextColor3 = Color3.new(1, 1, 1)
    button.Text = label
    button.Parent = frame
    Instance.new("UICorner", button).CornerRadius = UDim.new(0, 6)
    return button
end

local scanButton = makeButton("Scan", "SCAN", 0, 72)
local clearButton = makeButton("Clear", "CLEAR", 0, 72, Color3.fromRGB(105, 65, 75))
local closeButton = makeButton("Close", "CLOSE", 1, 72, Color3.fromRGB(105, 65, 75))
scanButton.Position = UDim2.fromOffset(8, 106)
clearButton.Position = UDim2.fromOffset(88, 106)
closeButton.Position = UDim2.new(1, -80, 0, 106)

local report = Instance.new("TextBox")
report.Name = "HierarchyReport"
report.Size = UDim2.new(1, -16, 1, -148)
report.Position = UDim2.fromOffset(8, 142)
report.BackgroundColor3 = Color3.fromRGB(10, 13, 20)
report.BorderSizePixel = 0
report.ClearTextOnFocus = false
report.MultiLine = true
report.TextEditable = true
report.TextXAlignment = Enum.TextXAlignment.Left
report.TextYAlignment = Enum.TextYAlignment.Top
report.Font = Enum.Font.Code
report.TextSize = 11
report.TextColor3 = Color3.fromRGB(218, 228, 240)
report.TextWrapped = false
report.Text = "GAG Explorer Lite\n\n1. Open the event panel in Grow a Garden.\n2. Enter a filter such as christmas, event, seed, pet, or mutation.\n3. Press SCAN.\n4. Copy the report text if you want help reviewing it.\n\nOnly PlayerGui UI objects are listed."
report.Parent = frame
Instance.new("UICorner", report).CornerRadius = UDim.new(0, 6)

local function scan()
    status.Text = "Scanning PlayerGui UI objects..."
    local query = string.lower(clean(search.Text))
    local lines = {
        "========== GAG EXPLORER LITE ==========",
        "MODE: READ-ONLY | SCOPE: LocalPlayer.PlayerGui UI objects",
        "Player: " .. player.Name .. " | Time: " .. os.date("%Y-%m-%d %H:%M:%S"),
        "Filter: " .. (query ~= "" and query or "(none)"),
        "No scripts, remotes, CoreGui, other players, or server-only data are inspected.",
        ""
    }
    local matched, visibleCount, hiddenCount, textCount = 0, 0, 0, 0
    local objects = playerGui:GetDescendants()

    for _, object in ipairs(objects) do
        if not object:IsDescendantOf(screen) and (object:IsA("ScreenGui") or object:IsA("GuiObject")) then
            local textValue = safeText(object)
            local path = safePath(object)
            local haystack = string.lower(table.concat({
                object.Name, object.ClassName, path, textValue
            }, " "))
            if query == "" or string.find(haystack, query, 1, true) then
                matched += 1
                local shown = effectiveVisible(object)
                if shown then visibleCount += 1 else hiddenCount += 1 end
                if textValue ~= "" then textCount += 1 end

                local depth = 0
                local node = object.Parent
                while node and node ~= playerGui do
                    depth += 1
                    node = node.Parent
                end
                local indent = string.rep("  ", math.min(depth, 12))
                local visibility = shown and "VISIBLE" or "HIDDEN"
                local line = string.format(
                    "%s[%s] %s <%s>",
                    indent, visibility, object.Name, object.ClassName
                )
                if textValue ~= "" then
                    line ..= " | Text: " .. textValue
                end
                line ..= "\n" .. indent .. "Path: " .. path
                lines[#lines + 1] = line
                if matched >= MAX_RESULTS then
                    lines[#lines + 1] = ""
                    lines[#lines + 1] = "[LIMIT] Result cap reached. Use a more specific filter."
                    break
                end
            end
        end
    end

    table.insert(lines, "")
    table.insert(lines, "========== SUMMARY ==========")
    table.insert(lines, "Matches: " .. matched .. " | Visible: " .. visibleCount
        .. " | Hidden/disabled: " .. hiddenCount .. " | Text-bearing: " .. textCount)
    table.insert(lines, "NOTE: Client-visible names are clues, not proof of an upcoming event.")
    table.insert(lines, "A missing result does not prove content is absent; it may not be loaded or exposed.")

    report.Text = table.concat(lines, "\n")
    status.Text = "Scan complete: " .. matched .. " matches. Filter: " .. (query ~= "" and query or "none")
    print(report.Text)
end

scanButton.MouseButton1Click:Connect(function()
    local ok, err = pcall(scan)
    if not ok then
        status.Text = "Scan error: " .. tostring(err)
        warn("[GAG Explorer Lite] " .. tostring(err))
    end
end)

clearButton.MouseButton1Click:Connect(function()
    search.Text = ""
    report.Text = "Filter cleared. Press SCAN to list PlayerGui UI objects."
    status.Text = "Ready. PlayerGui UI only."
end)

closeButton.MouseButton1Click:Connect(function()
    screen:Destroy()
end)

status.Text = "Ready. Open an event panel, enter a filter, then press SCAN."
print("[GAG Explorer Lite] Loaded. Read-only PlayerGui UI explorer.")
