-- Eclipse by sunrile
-- Right Ctrl — открыть / скрыть меню

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Stats = game:GetService("Stats")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local Config = { ToggleKey = Enum.KeyCode.RightControl }

local C = {
    bg = Color3.fromRGB(10, 10, 12),
    panel = Color3.fromRGB(18, 18, 21),
    card = Color3.fromRGB(24, 24, 28),
    line = Color3.fromRGB(45, 45, 52),
    text = Color3.fromRGB(235, 235, 235),
    dim = Color3.fromRGB(130, 130, 140),
    off = Color3.fromRGB(55, 55, 62),
    white = Color3.fromRGB(255, 255, 255),
}

-- Standalone Roblox Studio UI preview.
local previous = PlayerGui:FindFirstChild("Eclipse")
if previous then previous:Destroy() end

local connections = {}
local unloaded = false
local gui

local function connect(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(connections, connection)
    return connection
end

local function unloadAll()
    if unloaded then
        return
    end

    unloaded = true

    for _, connection in ipairs(connections) do
        connection:Disconnect()
    end

    table.clear(connections)

    if gui then
        gui:Destroy()
    end

end

local function create(className, properties, parent)
    local object = Instance.new(className)

    for property, value in pairs(properties) do
        object[property] = value
    end

    object.Parent = parent
    return object
end

local function corner(parent, radius)
    return create("UICorner", {
        CornerRadius = UDim.new(0, radius),
    }, parent)
end

local function stroke(parent, color, thickness)
    return create("UIStroke", {
        Color = color,
        Thickness = thickness or 1,
    }, parent)
end

-- ScreenGui.
gui = Instance.new("ScreenGui")
gui.Name = "Eclipse"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 9999

gui.Parent = PlayerGui

--------------------------------------------------
-- ВАТЕРМАРКА СЛЕВА
--------------------------------------------------

local watermark = create("Frame", {
    Name = "Watermark",
    Size = UDim2.new(0, 360, 0, 42),
    Position = UDim2.new(0, 10, 0, 10),
    BackgroundColor3 = C.panel,
    BorderSizePixel = 0,
    ZIndex = 100,
}, gui)

corner(watermark, 8)
stroke(watermark, C.line)

local avatar = create("ImageLabel", {
    Name = "Avatar",
    Size = UDim2.new(0, 30, 0, 30),
    Position = UDim2.new(0, 6, 0.5, -15),
    BackgroundColor3 = C.card,
    BorderSizePixel = 0,
    ZIndex = 101,
}, watermark)

corner(avatar, 15)

task.spawn(function()
    local ok, image = pcall(function()
        return Players:GetUserThumbnailAsync(
            LocalPlayer.UserId,
            Enum.ThumbnailType.HeadShot,
            Enum.ThumbnailSize.Size150x150
        )
    end)

    if ok and avatar.Parent then
        avatar.Image = image
    end
end)

local watermarkText = create("TextLabel", {
    Name = "Info",
    Size = UDim2.new(1, -48, 1, 0),
    Position = UDim2.new(0, 42, 0, 0),
    BackgroundTransparency = 1,
    Text = "Eclipse  |  " .. LocalPlayer.Name .. "  |  ... FPS  |  ... ms",
    TextColor3 = C.text,
    Font = Enum.Font.GothamMedium,
    TextSize = 12,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
    ZIndex = 101,
}, watermark)

local frames = 0
local elapsed = 0

connect(RunService.RenderStepped, function(dt)
    frames += 1
    elapsed += dt

    if elapsed < 1 then
        return
    end

    local fps = math.round(frames / elapsed)
    frames = 0
    elapsed = 0

    local pingText = "?"

    local ok, ping = pcall(function()
        return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
    end)

    if ok and type(ping) == "number" then
        pingText = tostring(math.round(ping))
    end

    watermarkText.Text = string.format(
        "Eclipse  |  %s  |  %d FPS  |  %s ms",
        LocalPlayer.Name,
        fps,
        pingText
    )
end)

--------------------------------------------------
-- КНОПКА UNLOAD
--------------------------------------------------

local unloadBtn = create("TextButton", {
    Size = UDim2.new(0, 110, 0, 26),
    Position = UDim2.new(0.5, -55, 0, 8),
    BackgroundColor3 = Color3.fromRGB(30, 30, 36),
    BorderSizePixel = 0,
    Text = "Unload",
    TextColor3 = C.text,
    Font = Enum.Font.GothamBold,
    TextSize = 12,
    ZIndex = 9999,
}, gui)

corner(unloadBtn, 6)
stroke(unloadBtn, C.line)
connect(unloadBtn.Activated, unloadAll)

--------------------------------------------------
-- ГЛАВНОЕ ОКНО
--------------------------------------------------

local main = create("Frame", {
    Name = "Main",
    Size = UDim2.new(0, 600, 0, 460),
    Position = UDim2.new(0.5, -300, 0.5, -230),
    BackgroundColor3 = C.bg,
    BorderSizePixel = 0,
    Visible = true,
    ZIndex = 10,
}, gui)

corner(main, 8)
stroke(main, C.line)

local header = create("Frame", {
    Size = UDim2.new(1, 0, 0, 52),
    BackgroundColor3 = Color3.fromRGB(16, 16, 19),
    BorderSizePixel = 0,
    ZIndex = 20,
}, main)

create("TextLabel", {
    Size = UDim2.new(0, 40, 0, 40),
    Position = UDim2.new(0, 14, 0, 6),
    BackgroundTransparency = 1,
    Text = "◐",
    TextColor3 = C.white,
    Font = Enum.Font.GothamBlack,
    TextSize = 26,
    ZIndex = 21,
}, header)

create("TextLabel", {
    Size = UDim2.new(0, 200, 0, 40),
    Position = UDim2.new(0, 58, 0, 6),
    BackgroundTransparency = 1,
    Text = "Eclipse",
    TextColor3 = C.text,
    Font = Enum.Font.GothamBold,
    TextSize = 18,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 21,
}, header)

local closeBtn = create("TextButton", {
    Size = UDim2.new(0, 30, 0, 30),
    Position = UDim2.new(1, -42, 0, 11),
    BackgroundTransparency = 1,
    Text = "✕",
    TextColor3 = C.dim,
    Font = Enum.Font.GothamBold,
    TextSize = 16,
    ZIndex = 40,
}, header)

connect(closeBtn.Activated, function()
    main.Visible = false
end)

local content = create("Frame", {
    Size = UDim2.new(1, -84, 1, -76),
    Position = UDim2.new(0, 70, 0, 58),
    BackgroundTransparency = 1,
    ZIndex = 11,
}, main)

--------------------------------------------------
-- ЭЛЕМЕНТЫ МЕНЮ
--------------------------------------------------

local function makeSection(parent, name, x, y, width, height)
    local section = create("Frame", {
        Size = UDim2.new(0, width, 0, height),
        Position = UDim2.new(0, x, 0, y),
        BackgroundColor3 = C.panel,
        BorderSizePixel = 0,
        ZIndex = 12,
    }, parent)

    corner(section, 8)
    stroke(section, C.line)

    create("TextLabel", {
        Size = UDim2.new(1, -20, 0, 22),
        Position = UDim2.new(0, 10, 0, 8),
        BackgroundTransparency = 1,
        Text = name,
        TextColor3 = C.dim,
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 13,
    }, section)

    return section
end

local function makeToggle(parent, label, y, state, onChanged)
    local row = create("Frame", {
        Size = UDim2.new(1, -20, 0, 32),
        Position = UDim2.new(0, 10, 0, y),
        BackgroundColor3 = C.card,
        BorderSizePixel = 0,
        ZIndex = 13,
    }, parent)

    corner(row, 6)

    create("TextLabel", {
        Size = UDim2.new(1, -50, 1, 0),
        Position = UDim2.new(0, 10, 0, 0),
        BackgroundTransparency = 1,
        Text = label,
        TextColor3 = C.text,
        Font = Enum.Font.Gotham,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 14,
    }, row)

    local knob = create("Frame", {
        Size = UDim2.new(0, 34, 0, 18),
        Position = UDim2.new(1, -44, 0.5, -9),
        BorderSizePixel = 0,
        ZIndex = 14,
    }, row)

    corner(knob, 9)

    local dot = create("Frame", {
        Size = UDim2.new(0, 14, 0, 14),
        BorderSizePixel = 0,
        ZIndex = 15,
    }, knob)

    corner(dot, 7)

    local function update()
        knob.BackgroundColor3 = state and C.white or C.off
        dot.BackgroundColor3 = state and C.bg or C.text
        dot.Position = state
            and UDim2.new(1, -16, 0.5, -7)
            or UDim2.new(0, 2, 0.5, -7)
    end

    local button = create("TextButton", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Text = "",
        ZIndex = 16,
    }, row)

    update()

    connect(button.Activated, function()
        state = not state
        update()

        if onChanged then
            onChanged(state)
        end
    end)

    return row
end

local function makeSlider(parent, label, y, value, min, max, onChanged)
    local row = create("Frame", {
        Size = UDim2.new(1, -20, 0, 32),
        Position = UDim2.new(0, 10, 0, y),
        BackgroundColor3 = C.card,
        BorderSizePixel = 0,
        ZIndex = 13,
    }, parent)

    corner(row, 6)

    create("TextLabel", {
        Size = UDim2.new(0, 110, 1, 0),
        Position = UDim2.new(0, 10, 0, 0),
        BackgroundTransparency = 1,
        Text = label,
        TextColor3 = C.text,
        Font = Enum.Font.Gotham,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 14,
    }, row)

    local bar = create("Frame", {
        Size = UDim2.new(0, 90, 0, 4),
        Position = UDim2.new(1, -140, 0.5, -2),
        BackgroundColor3 = C.off,
        BorderSizePixel = 0,
        ZIndex = 14,
    }, row)

    corner(bar, 2)

    local fill = create("Frame", {
        BackgroundColor3 = C.white,
        BorderSizePixel = 0,
        ZIndex = 15,
    }, bar)

    corner(fill, 2)

    local valueLabel = create("TextLabel", {
        Size = UDim2.new(0, 40, 1, 0),
        Position = UDim2.new(1, -42, 0, 0),
        BackgroundTransparency = 1,
        TextColor3 = C.dim,
        Font = Enum.Font.Gotham,
        TextSize = 12,
        ZIndex = 14,
    }, row)

    local function update()
        fill.Size = UDim2.new((value - min) / (max - min), 0, 1, 0)
        valueLabel.Text = tostring(value)
    end

    local button = create("TextButton", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Text = "",
        ZIndex = 16,
    }, row)

    update()

    connect(button.Activated, function()
        value = value >= max and min or math.min(value + 5, max)
        update()

        if onChanged then
            onChanged(value)
        end
    end)

    return row
end

local pages = {}
local names = {"Combat", "Movement", "Visuals", "Utilities", "Misc", "Settings"}
for i, name in ipairs(names) do
    local page = create("Frame", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        Visible = i == 1, ZIndex = 11,
    }, content)
    pages[i] = page
    local section = makeSection(page, string.upper(name), 0, 0, 250, 140)
    create("TextLabel", {
        Size = UDim2.new(1, -20, 0, 30), Position = UDim2.fromOffset(10, 35),
        BackgroundTransparency = 1, Text = "Interface preview",
        TextColor3 = C.dim, Font = Enum.Font.Gotham, TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 13,
    }, section)
end

create("TextLabel", {
    Size = UDim2.new(1, 0, 0, 18),
    Position = UDim2.new(0, 0, 1, -20),
    BackgroundTransparency = 1,
    Text = "by sunrile   •   Toggle GUI: RightCtrl",
    TextColor3 = C.dim,
    Font = Enum.Font.Gotham,
    TextSize = 11,
    ZIndex = 12,
}, main)

--------------------------------------------------
-- БОКОВАЯ ПАНЕЛЬ
--------------------------------------------------

local sidebar = create("Frame", {
    Size = UDim2.new(0, 64, 1, -64),
    Position = UDim2.new(0, 0, 0, 56),
    BackgroundTransparency = 1,
    ZIndex = 30,
}, main)

local tabDefs = {
    {name = "Combat", symbol = "◉"},
    {name = "Movement", symbol = "➤"},
    {name = "Visuals", symbol = "◉"},
    {name = "Utilities", symbol = "▦"},
    {name = "Misc", symbol = "⚙"},
    {name = "Settings", symbol = "⋯"},
}

-- Embedded icon: horizontal pixel runs, no uploaded assets required.
local combatRuns = {
    {9,7,5,1}, {7,8,11,1}, {5,9,4,1}, {9,9,3,2}, {12,9,9,1}, {4,10,3,1}, {7,10,3,2}, {10,10,2,1},
    {12,10,2,2}, {14,10,10,1}, {4,11,2,1}, {6,11,3,2}, {9,11,5,1}, {14,11,2,2}, {16,11,6,1}, {3,12,2,1},
    {5,12,8,2}, {13,12,2,1}, {15,12,1,2}, {16,12,6,1}, {3,13,2,1}, {5,13,9,2}, {14,13,2,1}, {16,13,1,2},
    {17,13,6,1}, {3,14,1,1}, {4,14,10,2}, {14,14,2,1}, {16,14,1,2}, {17,14,8,1}, {3,15,1,1}, {4,15,13,2},
    {17,15,10,1}, {3,16,1,1}, {4,16,13,2}, {17,16,3,1}, {3,17,1,1}, {4,17,13,2}, {17,17,3,1}, {3,18,2,1},
    {5,18,12,2}, {17,18,5,1}, {3,19,2,1}, {5,19,11,2}, {16,19,7,1}, {4,20,2,1}, {6,20,9,2}, {15,20,10,1},
    {4,21,3,1}, {7,21,7,2}, {14,21,12,1}, {5,22,5,1}, {10,22,2,2}, {12,22,16,1}, {7,23,8,1}, {27,23,2,1},
    {9,24,3,1}
}
local function makeCombatIcon(parent)
    local holder = create("Frame", {
        Name = "CombatIcon", Size = UDim2.fromOffset(32,32),
        Position = UDim2.new(0.5,-16,0.5,-16),
        BackgroundTransparency = 1, ZIndex = 32,
    }, parent)
    local lightParts = {}
    for _, run in ipairs(combatRuns) do
        local part = create("Frame", {
            Position = UDim2.fromOffset(run[1],run[2]),
            Size = UDim2.fromOffset(run[3],1),
            BackgroundColor3 = run[4] == 1 and C.white or C.bg,
            BorderSizePixel = 0, ZIndex = 33,
        }, holder)
        if run[4] == 1 then table.insert(lightParts,part) end
    end
    return lightParts
end

local tabButtons = {}

for i, def in ipairs(tabDefs) do
    local button = create("TextButton", {
        Size = UDim2.new(0, 44, 0, 44),
        Position = UDim2.new(0, 10, 0, 10 + (i - 1) * 52),
        BackgroundColor3 = i == 1 and C.card or C.panel,
        BorderSizePixel = 0,
        Text = i == 1 and "" or def.symbol,
        TextColor3 = i == 1 and C.white or C.dim,
        Font = Enum.Font.GothamBold,
        TextSize = 18,
        ClipsDescendants = false,
        ZIndex = 31,
    }, sidebar)

    corner(button, 8)
    local iconParts = i == 1 and makeCombatIcon(button) or nil

    local outline = stroke(
        button,
        i == 1 and C.white or C.line,
        i == 1 and 1.5 or 1
    )

    local tip = create("TextLabel", {
        Size = UDim2.new(0, 80, 0, 22),
        Position = UDim2.new(1, 6, 0.5, -11),
        BackgroundColor3 = C.card,
        BorderSizePixel = 0,
        Text = def.name,
        TextColor3 = C.text,
        Font = Enum.Font.Gotham,
        TextSize = 11,
        Visible = false,
        ZIndex = 40,
    }, button)

    corner(tip, 5)

    connect(button.MouseEnter, function()
        tip.Visible = true
    end)

    connect(button.MouseLeave, function()
        tip.Visible = false
    end)

    tabButtons[i] = {
        button = button,
        outline = outline,
        iconParts = iconParts,
    }

    connect(button.Activated, function()
        for j, tab in ipairs(tabButtons) do
            local selected = j == i
            tab.button.BackgroundColor3 = selected and C.card or C.panel
            tab.button.TextColor3 = selected and C.white or C.dim
            tab.outline.Color = selected and C.white or C.line
            tab.outline.Thickness = selected and 1.5 or 1
            pages[j].Visible = selected
            if tab.iconParts then
                for _, part in ipairs(tab.iconParts) do
                    part.BackgroundColor3 = selected and C.white or C.dim
                end
            end
        end
    end)
end

--------------------------------------------------
-- ПЕРЕТАСКИВАНИЕ
--------------------------------------------------

local dragging = false
local dragStartMouse
local startMainPos

connect(UserInputService.InputBegan, function(input)
    if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
        return
    end

    if not main.Visible then
        return
    end

    local pos = input.Position
    local abs = header.AbsolutePosition
    local size = header.AbsoluteSize

    local closePos = closeBtn.AbsolutePosition
    local closeSize = closeBtn.AbsoluteSize

    local overClose = pos.X >= closePos.X
        and pos.X <= closePos.X + closeSize.X
        and pos.Y >= closePos.Y
        and pos.Y <= closePos.Y + closeSize.Y

    if not overClose
        and pos.X >= abs.X
        and pos.X <= abs.X + size.X
        and pos.Y >= abs.Y
        and pos.Y <= abs.Y + size.Y then
        dragging = true
        dragStartMouse = UserInputService:GetMouseLocation()
        startMainPos = main.Position
    end
end)

connect(UserInputService.InputEnded, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = false
    end
end)

connect(RunService.RenderStepped, function()
    if not dragging or not main.Visible then
        return
    end

    local mouse = UserInputService:GetMouseLocation()
    local delta = mouse - dragStartMouse

    main.Position = UDim2.new(
        startMainPos.X.Scale,
        startMainPos.X.Offset + delta.X,
        startMainPos.Y.Scale,
        startMainPos.Y.Offset + delta.Y
    )
end)

--------------------------------------------------
-- RIGHT CTRL
--------------------------------------------------

connect(UserInputService.InputBegan, function(input)
    if input.KeyCode ~= Config.ToggleKey then
        return
    end

    if UserInputService:GetFocusedTextBox() then
        return
    end

    dragging = false
    main.Visible = not main.Visible
end)

--------------------------------------------------
