-- GAG NAUGHTY OR NICE EVENT SCANNER
-- Focused, READ-ONLY scanner for the Mrs. Claus Naughty or Nice board.
-- Scans PlayerGui and world SurfaceGui/BillboardGui text. Does not fire remotes,
-- invoke functions, submit crops, buy, collect, or change gameplay state.
-- Open the Naughty or Nice board before pressing SCAN.

local Players = game:GetService("Players")
local player = Players.LocalPlayer
if not player then warn("[Naughty or Nice Scanner] LocalPlayer unavailable."); return end
local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 10)
if not playerGui then warn("[Naughty or Nice Scanner] PlayerGui unavailable."); return end

local GUI_NAME = "GAG_NaughtyOrNice_Scanner"
local old = playerGui:FindFirstChild(GUI_NAME)
if old then old:Destroy() end

local function lower(v) return string.lower(tostring(v or "")) end
local function pathOf(obj)
    local ok, v = pcall(function() return obj:GetFullName() end)
    return ok and v or tostring(obj)
end
local function readText(obj)
    if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
        local ok, v = pcall(function() return obj.Text end)
        if ok then return tostring(v) end
    end
    return ""
end
local function visibleInTree(obj)
    local node = obj
    while node do
        if node:IsA("GuiObject") and not node.Visible then return false end
        if (node:IsA("ScreenGui") or node:IsA("SurfaceGui") or node:IsA("BillboardGui")) and not node.Enabled then return false end
        node = node.Parent
    end
    return true
end

local gui = Instance.new("ScreenGui")
gui.Name = GUI_NAME
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 10001
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 460, 0, 460)
frame.Position = UDim2.new(0.5, -230, 0.5, -230)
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
title.Text = "GAG NAUGHTY OR NICE SCANNER"
title.Parent = frame

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -16, 0, 32)
status.Position = UDim2.fromOffset(8, 35)
status.BackgroundTransparency = 1
status.Font = Enum.Font.Gotham
status.TextSize = 11
status.TextColor3 = Color3.fromRGB(190, 205, 220)
status.TextWrapped = true
status.TextXAlignment = Enum.TextXAlignment.Left
status.Text = "Open Mrs. Claus's board, then press SCAN."
status.Parent = frame

local function makeButton(name, label, x, width, color)
    local b = Instance.new("TextButton")
    b.Name = name
    b.Size = UDim2.fromOffset(width, 30)
    b.Position = UDim2.fromOffset(x, 70)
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
local scanButton = makeButton("Scan", "SCAN", 8, 76)
local copyButton = makeButton("Copy", "COPY REPORT", 90, 112)
local closeButton = makeButton("Close", "CLOSE", 388, 64, Color3.fromRGB(125, 55, 65))

local output = Instance.new("TextBox")
output.Name = "Report"
output.Size = UDim2.new(1, -16, 1, -112)
output.Position = UDim2.fromOffset(8, 106)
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
output.Text = "Press SCAN to inspect the Naughty or Nice board."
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
    status.Text = "Scanning visible Mrs. Claus board and event UI..."
    local lines, seen = {}, {}
    local counts = {guiText = 0, worldText = 0, candidateRoots = 0, hidden = 0}
    local function add(line)
        if #lines < 420 and not seen[line] then
            seen[line] = true
            table.insert(lines, line)
        end
    end
    local function recordText(obj, source)
        local text = readText(obj)
        if text == "" then return end
        local visible = visibleInTree(obj)
        if not visible then counts.hidden += 1 end
        if source == "PlayerGui" then counts.guiText += 1 else counts.worldText += 1 end
        add("[" .. (visible and "VISIBLE" or "HIDDEN") .. " " .. source .. "] " .. pathOf(obj) .. " | " .. text)
    end

    add("GAG NAUGHTY OR NICE EVENT SCAN")
    add("Player: " .. player.Name .. " | " .. os.date("%Y-%m-%d %H:%M:%S"))
    add("MODE: READ-ONLY. No remotes, purchases, submissions, or gameplay actions.")
    add("")

    local guiRoots = {}
    for _, obj in ipairs(playerGui:GetDescendants()) do
        if obj:IsA("GuiObject") or obj:IsA("ScreenGui") then
            local name = lower(obj.Name)
            if string.find(name, "naughty", 1, true) or string.find(name, "nice", 1, true)
                or string.find(name, "claus", 1, true) then
                table.insert(guiRoots, obj)
            end
        end
    end
    add("[SECTION] PLAYER GUI TEXT")
    for _, obj in ipairs(playerGui:GetDescendants()) do
        local t = lower(readText(obj))
        if t ~= "" and (string.find(t, "naughty", 1, true) or string.find(t, "nice", 1, true)
            or string.find(t, "mrs. claus", 1, true) or string.find(t, "sprinkles", 1, true)
            or string.find(t, "candy cane", 1, true) or string.find(t, "sugarplum", 1, true)
            or string.find(t, "jingles", 1, true) or string.find(t, "talk", 1, true)
            or string.find(t, "begin", 1, true)) then
            recordText(obj, "PlayerGui")
        end
    end
    for _, root in ipairs(guiRoots) do
        counts.candidateRoots += 1
        add("[GUI ROOT] " .. pathOf(root) .. " | " .. root.ClassName)
        local emitted = 0
        for _, d in ipairs(root:GetDescendants()) do
            if readText(d) ~= "" then
                recordText(d, "PlayerGui")
                emitted += 1
                if emitted >= 60 then break end
            end
        end
    end

    add("")
    add("[SECTION] LIVE MRS. CLAUS REQUEST NOTIFICATIONS")
    local requestHits = 0
    for _, obj in ipairs(playerGui:GetDescendants()) do
        local t = readText(obj)
        local lt = lower(t)
        if t ~= "" and (string.find(lt, "mrs. claus", 1, true) or string.find(lt, "wants", 1, true)
            or string.find(lt, "kg+", 1, true) or string.find(lt, "naughty or nice", 1, true)) then
            requestHits += 1
            add("[LIVE REQUEST] [" .. (visibleInTree(obj) and "VISIBLE" or "HIDDEN") .. "] "
                .. pathOf(obj) .. " | " .. t)
        end
    end
    add("Live request notification matches=" .. requestHits)

    add("")
    add("[SECTION] ALL TEXT UNDER NAUGHTY OR NICE WORLD MODEL")
    local eventModel = workspace:FindFirstChild("Interaction")
    eventModel = eventModel and eventModel:FindFirstChild("NaughtyOrNiceModel")
    if eventModel then
        add("[EVENT MODEL] " .. pathOf(eventModel))
        local modelTextCount = 0
        for _, obj in ipairs(eventModel:GetDescendants()) do
            local t = readText(obj)
            if t ~= "" then
                modelTextCount += 1
                recordText(obj, "Workspace")
            end
            if obj:IsA("BasePart") then
                local attrs = obj:GetAttributes()
                for key, value in pairs(attrs) do
                    local lk = lower(key)
                    if string.find(lk, "name", 1, true) or string.find(lk, "fruit", 1, true)
                        or string.find(lk, "rank", 1, true) or string.find(lk, "require", 1, true)
                        or string.find(lk, "weight", 1, true) then
                        add("[MODEL ATTRIBUTE] " .. pathOf(obj) .. " | " .. key .. "=" .. tostring(value))
                    end
                end
            end
        end
        add("Text objects under event model=" .. modelTextCount)
    else
        add("Workspace.Interaction.NaughtyOrNiceModel was not found.")
    end

    add("")
    add("[SECTION] WORLD BOARD / SURFACE GUI / BILLBOARD GUI")
    local worldRoots = {}
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("SurfaceGui") or obj:IsA("BillboardGui") then
            local all = {}
            for _, d in ipairs(obj:GetDescendants()) do
                local t = readText(d)
                if t ~= "" then table.insert(all, t) end
            end
            local joined = lower(table.concat(all, " | "))
            if string.find(joined, "naughty", 1, true) or string.find(joined, "nice", 1, true)
                or string.find(joined, "mrs. claus", 1, true) or string.find(joined, "sprinkles", 1, true)
                or string.find(joined, "sugarplum", 1, true) then
                table.insert(worldRoots, obj)
            end
        end
    end
    for _, root in ipairs(worldRoots) do
        counts.candidateRoots += 1
        add("[WORLD GUI ROOT] " .. pathOf(root) .. " | " .. root.ClassName
            .. " | Adornee=" .. tostring(root.Adornee))
        local emitted = 0
        for _, d in ipairs(root:GetDescendants()) do
            if readText(d) ~= "" then
                recordText(d, "Workspace")
                emitted += 1
                if emitted >= 100 then break end
            end
        end
    end

    add("")
    add("[SECTION] SUMMARY")
    add("Candidate GUI roots=" .. counts.candidateRoots .. " | PlayerGui text hits=" .. counts.guiText
        .. " | world-board text hits=" .. counts.worldText .. " | hidden hits=" .. counts.hidden)
    add("If no board text appears, keep the board open and press SCAN again. Send this report unchanged.")
    add("This scanner only reads visible UI text and hierarchy; it does not activate event actions.")
    lastReport = table.concat(lines, "\n")
    output.Text = lastReport
    status.Text = "Scan complete. Roots " .. counts.candidateRoots .. " | GUI hits " .. counts.guiText .. " | world hits " .. counts.worldText
    print(lastReport)
end

scanButton.MouseButton1Click:Connect(function()
    local ok, err = pcall(scan)
    if not ok then status.Text = "Scan error: " .. tostring(err); warn("[Naughty or Nice Scanner] " .. tostring(err)) end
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
        status.Text = "Clipboard unavailable. Copy from report box or F9."
    end
end)
closeButton.MouseButton1Click:Connect(function() gui:Destroy() end)

status.Text = "Ready. Keep Mrs. Claus's board visible and press SCAN."
print("[Naughty or Nice Scanner] Loaded. Read-only; open the board and press SCAN.")
