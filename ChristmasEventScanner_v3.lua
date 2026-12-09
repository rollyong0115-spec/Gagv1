-- GAG CHRISTMAS EVENT SCANNER (READ-ONLY)
-- Focus: Glacier Egg, Festive Wrapped Seed Pack, Wrapped Crate.
-- This scanner only reads visible client UI and ReplicatedStorage object names.
-- It NEVER fires remotes, buys items, collects crops, or changes inventory.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local TARGETS = {
    ["glacier egg"] = true,
    ["festive wrapped seed pack"] = true,
    ["wrapped crate"] = true,
}

local old = playerGui:FindFirstChild("GAG_Christmas_ReadOnly_Scanner")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "GAG_Christmas_ReadOnly_Scanner"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999
gui.Parent = playerGui

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(300, 150)
frame.Position = UDim2.new(0.5, -150, 0.5, -75)
frame.BackgroundColor3 = Color3.fromRGB(24, 20, 34)
frame.BorderSizePixel = 0
frame.Active = true
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -12, 0, 28)
title.Position = UDim2.fromOffset(6, 4)
title.BackgroundTransparency = 1
title.Text = "CHRISTMAS EVENT SCANNER"
title.TextColor3 = Color3.fromRGB(245, 235, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 12
title.Parent = frame

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -12, 0, 34)
status.Position = UDim2.fromOffset(6, 34)
status.BackgroundTransparency = 1
status.Text = "Read-only scanner. Open Jingle Bells Shop, then Scan."
status.TextWrapped = true
status.TextColor3 = Color3.fromRGB(190, 180, 205)
status.Font = Enum.Font.Gotham
status.TextSize = 10
status.Parent = frame

local function makeButton(text, x, width, color)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(width, -6, 0, 30)
    b.Position = UDim2.new(x, 3, 1, -38)
    b.BackgroundColor3 = color
    b.Text = text
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 10
    b.Parent = frame
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    return b
end

local scanButton = makeButton("SCAN", 0, 0.34, Color3.fromRGB(135, 75, 205))
local copyButton = makeButton("COPY", 0.34, 0.33, Color3.fromRGB(65, 90, 130))
local closeButton = makeButton("CLOSE", 0.67, 0.33, Color3.fromRGB(125, 55, 75))

local report = ""
local function safeText(value)
    value = tostring(value or ""):gsub("[%c]", " ")
    if #value > 180 then value = value:sub(1, 180) .. "..." end
    return value
end

local function pathOf(object)
    local parts = {}
    local node = object
    for _ = 1, 10 do
        if not node then break end
        table.insert(parts, 1, node.Name)
        node = node.Parent
    end
    return table.concat(parts, "/")
end

local function isVisible(object)
    local node = object
    while node and node ~= playerGui do
        if node:IsA("GuiObject") and not node.Visible then return false end
        node = node.Parent
    end
    return true
end

local function addTextDescendants(root, lines, seen, maxCount)
    for _, obj in ipairs(root:GetDescendants()) do
        if #lines >= maxCount then break end
        if (obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox"))
            and isVisible(obj) then
            local value = safeText(obj.Text)
            if value ~= "" then
                local line = "UI | " .. pathOf(obj) .. " | " .. value
                if not seen[line] then
                    seen[line] = true
                    table.insert(lines, line)
                end
            end
        end
    end
end

local function scan()
    local lines = {}
    local seen = {}
    local hits = {}
    local lowerTargets = {"glacier egg", "festive wrapped seed pack", "wrapped crate"}

    table.insert(lines, "=== GAG CHRISTMAS EVENT READ-ONLY SCAN ===")
    table.insert(lines, "Time: " .. os.date("%Y-%m-%d %H:%M:%S"))
    table.insert(lines, "Targets: Glacier Egg | Festive Wrapped Seed Pack | Wrapped Crate")
    table.insert(lines, "")

    for _, obj in ipairs(playerGui:GetDescendants()) do
        if (obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox"))
            and isVisible(obj) then
            local value = safeText(obj.Text)
            local lower = string.lower(value)
            for _, target in ipairs(lowerTargets) do
                if string.find(lower, target, 1, true) then
                    table.insert(hits, obj)
                    table.insert(lines, "MATCH | " .. pathOf(obj) .. " | " .. value)
                    -- Capture nearby ancestor scopes so item-card, stock, and price
                    -- labels can be identified without assuming the game's hierarchy.
                    local ancestor = obj.Parent
                    for depth = 1, 4 do
                        if not ancestor or ancestor == playerGui then break end
                        table.insert(lines, "SCOPE " .. depth .. " | " .. pathOf(ancestor))
                        addTextDescendants(ancestor, lines, seen, 90)
                        ancestor = ancestor.Parent
                    end
                    table.insert(lines, "")
                    break
                end
            end
        end
    end

    if #hits == 0 then
        table.insert(lines, "NO TARGET ITEM TEXT FOUND.")
        table.insert(lines, "Open the Jingle Bells tab and make sure the three item cards are visible.")
    end


    table.insert(lines, "")
    table.insert(lines, "=== CHRISTMAS SHOP CARD DETAILS ===")
    local eventRoot = playerGui:FindFirstChild("Events")
    local christmasRoot = eventRoot and eventRoot:FindFirstChild("Christmas2026Event")
    local shopGui = christmasRoot and christmasRoot:FindFirstChild("Christmas2026EventShop_UI")
    local scroll = shopGui and shopGui:FindFirstChild("Frame")
    scroll = scroll and scroll:FindFirstChild("ScrollingFrame")
    if not scroll then
        table.insert(lines, "Christmas2026EventShop_UI/Frame/ScrollingFrame not found. Open the Jingle Bells shop tab.")
    else
        local cardCount = 0
        for _, card in ipairs(scroll:GetChildren()) do
            local cardName = string.lower(card.Name)
            if TARGETS[cardName] then
                cardCount += 1
                table.insert(lines, "CARD | " .. card.Name .. " | " .. card.ClassName .. " | " .. pathOf(card))
                local count = 0
                for _, child in ipairs(card:GetDescendants()) do
                    if count >= 180 then break end
                    count += 1
                    local parts = {"NODE", pathOf(child), child.ClassName}
                    if child:IsA("TextLabel") or child:IsA("TextButton") or child:IsA("TextBox") then
                        table.insert(parts, "Text=" .. safeText(child.Text))
                        table.insert(parts, "Visible=" .. tostring(child.Visible))
                    elseif child:IsA("GuiObject") then
                        table.insert(parts, "Visible=" .. tostring(child.Visible))
                    end
                    if child:IsA("ImageLabel") or child:IsA("ImageButton") then
                        table.insert(parts, "Image=" .. safeText(child.Image))
                    end
                    if child:IsA("ValueBase") then
                        table.insert(parts, "Value=" .. safeText(child.Value))
                    end
                    local attrs = child:GetAttributes()
                    for key, value in pairs(attrs) do
                        table.insert(parts, "Attr." .. tostring(key) .. "=" .. safeText(value))
                    end
                    table.insert(lines, table.concat(parts, " | "))
                end
            end
        end
        if cardCount == 0 then
            table.insert(lines, "No target-named item cards found as direct children of the event shop ScrollingFrame.")
        end
    end

    table.insert(lines, "")
    table.insert(lines, "=== END CHRISTMAS SHOP CARD DETAILS ===")

    table.insert(lines, "")
    table.insert(lines, "=== RELEVANT REPLICATEDSTORAGE OBJECT NAMES (READ-ONLY) ===")
    local gameEvents = RS:FindFirstChild("GameEvents")
    if gameEvents then
        local found = 0
        for _, obj in ipairs(gameEvents:GetDescendants()) do
            local name = string.lower(obj.Name)
            if string.find(name, "buyeventshopstock", 1, true)
                or string.find(name, "christmas", 1, true)
                or string.find(name, "eventshop", 1, true) then
                table.insert(lines, "OBJECT | " .. pathOf(obj) .. " | " .. obj.ClassName)
                found += 1
                if found >= 80 then break end
            end
        end
        if found == 0 then table.insert(lines, "No matching event/shop objects found under GameEvents.") end
    else
        table.insert(lines, "ReplicatedStorage.GameEvents not found.")
    end

    table.insert(lines, "")
    table.insert(lines, "=== END SCAN ===")
    report = table.concat(lines, "\n")
    status.Text = "Scan complete: " .. #hits .. " target text match(es). Use COPY and send the report."
    print(report)
end

scanButton.MouseButton1Click:Connect(scan)
copyButton.MouseButton1Click:Connect(function()
    if report == "" then
        status.Text = "Scan first."
        return
    end
    local copied = false
    local env = _G
    pcall(function()
        if type(getgenv) == "function" then
            local g = getgenv()
            if type(g) == "table" then env = g end
        end
    end)
    for _, name in ipairs({"setclipboard", "toclipboard"}) do
        if type(env[name]) == "function" then
            local ok = pcall(env[name], report)
            if ok then copied = true break end
        end
    end
    status.Text = copied and "Report copied. Paste it here." or "Clipboard unavailable; report printed to executor output."
end)
closeButton.MouseButton1Click:Connect(function()
    gui:Destroy()
end)

print("[GAG Christmas Scanner] Loaded. Open Jingle Bells Shop and press SCAN.")
