-- ============================================================================
-- KHỞI TẠO DỊCH VỤ & MÔI TRƯỜNG
-- ============================================================================
repeat
    task.wait()
until game:IsLoaded()

while true do
    task.wait()
    if game:GetService("Players") and game:GetService("Players").LocalPlayer then
        break
    end
end

local obj = setmetatable({}, { __index = function(_, key)
    return game:GetService(key)
end })

local players = obj.Players
local replicatedStorage = obj.ReplicatedStorage
local workspace = obj.Workspace
local runService = obj.RunService
local httpService = obj.HttpService
local virtualInputManager = obj.VirtualInputManager
local starterGui = obj.StarterGui
local lighting = obj.Lighting

local localPlayer = players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local currentCamera = workspace.CurrentCamera
local tweenService = obj.TweenService

if not localPlayer then
    players:GetPropertyChangedSignal("LocalPlayer"):Wait()
    localPlayer = players.LocalPlayer
end

local genv = type(getgenv) == "function" and getgenv() or _G

local function getStatusConfig()
    local autoBountyConfig = type(genv.AutoBountyConfig) == "table" and genv.AutoBountyConfig or {}
    return type(autoBountyConfig.Status) == "table" and autoBountyConfig.Status or {}
end

-- ============================================================================
-- GIAO DIỆN HỆ THỐNG (COLOR ISLAND GUI)
-- ============================================================================
local uiLibrary = {}
local colorIslandGui = nil

local uiDimensions = {
    SleepWidth = 56,
    SleepDelay = 16,
    DormantWidth = 148,
    CompactWidth = 544,
    ExpandedWidth = 544,
    BarHeight = 56,
    BarHeightDetail = 76,
    TitleRow = 26,
    DetailRow = 19,
    TrackInset = 8,
    CardBlock = 232,
    TopOffset = 16,
    MinimumScale = 0.4,
    MaximumScale = 0.62,
    HoldDuration = 1.8,
    SuccessHold = 2.6,
    ErrorHold = 3,
    CardHold = 9,
    LogLimit = 60,
    QueueLimit = 12,
    ReaderMinWidth = 280,
    ReaderMaxWidth = 860,
    ReaderMinHeight = 240,
    ReaderMaxHeight = 560,
    ReaderWidthRatio = 0.92,
    ReaderHeightRatio = 0.8,
    ReaderNarrowUnder = 520,
    ReaderRowHeight = 34,
    ReaderRowHeightNarrow = 38,
}

local uiColors = {
    Shell = Color3.fromRGB(8, 8, 11),
    ShellTop = Color3.fromRGB(30, 30, 37),
    ShellBottom = Color3.fromRGB(11, 11, 15),
    Title = Color3.fromRGB(244, 244, 248),
    Body = Color3.fromRGB(206, 206, 214),
    Muted = Color3.fromRGB(140, 140, 152),
    Hairline = Color3.fromRGB(255, 255, 255),
    White = Color3.fromRGB(255, 255, 255),
    Black = Color3.fromRGB(0, 0, 0),
}

local logTypes = {
    Info = { Color = Color3.fromRGB(94, 200, 255), Glyph = "Dot", Live = "Pulse", Priority = 2 },
    Debug = { Color = Color3.fromRGB(142, 142, 152), Glyph = "Dot", Live = "Pulse", Priority = 1 },
    Working = { Color = Color3.fromRGB(48, 209, 122), Glyph = "Spinner", Live = "Equalizer", Priority = 1 },
    Travel = { Color = Color3.fromRGB(58, 140, 255), Glyph = "Spinner", Live = "Stream", Priority = 1 },
    Trial = { Color = Color3.fromRGB(186, 104, 255), Glyph = "Spinner", Live = "Equalizer", Priority = 1 },
    Combat = { Color = Color3.fromRGB(255, 148, 48), Glyph = "Spinner", Live = "Equalizer", Priority = 1 },
    Waiting = { Color = Color3.fromRGB(255, 206, 42), Glyph = "Breath", Live = "Pulse", Priority = 2 },
    Warning = { Color = Color3.fromRGB(255, 206, 42), Glyph = "Bang", Live = "Pulse", Priority = 3 },
    Success = { Color = Color3.fromRGB(48, 209, 122), Glyph = "Check", Live = "Pulse", Priority = 4 },
    Error = { Color = Color3.fromRGB(255, 82, 74), Glyph = "Cross", Live = "Pulse", Priority = 5 },
}

local function createSpring(val, stiffness, damping)
    return { Value = val, Target = val, Velocity = 0, Stiffness = stiffness, Damping = damping }
end

local function updateSpring(spring, dt)
    local step = math.min(dt, 0.1)
    while step > 0 do
        local delta = math.min(0.0041666666666666666, step)
        spring.Velocity = spring.Velocity + ((spring.Target - spring.Value) * spring.Stiffness + -spring.Velocity * spring.Damping) * delta
        spring.Value = spring.Value + spring.Velocity * delta
        step = step - delta
    end
end

local function createUICorner(parent, radius)
    local uiCorner = Instance.new("UICorner")
    uiCorner.CornerRadius = radius
    uiCorner.Parent = parent
    return uiCorner
end

local function createFrame(parent, name, zIndex)
    local frame = Instance.new("Frame")
    frame.Name = name
    frame.BackgroundColor3 = uiColors.White
    frame.BorderSizePixel = 0
    frame.ZIndex = zIndex or 2
    frame.Parent = parent
    return frame
end

local function createTextLabel(parent, name, font, textSize, textColor, xAlign, zIndex)
    local label = Instance.new("TextLabel")
    label.Name = name
    label.AutoLocalize = false
    label.BackgroundTransparency = 1
    label.Font = font
    label.Text = ""
    label.TextSize = textSize
    label.TextColor3 = textColor
    label.TextXAlignment = xAlign
    label.TextYAlignment = Enum.TextYAlignment.Center
    label.TextTruncate = Enum.TextTruncate.AtEnd
    label.ZIndex = zIndex or 4
    label.Parent = parent
    return label
end

local function formatTime(seconds)
    local maxSec = math.max(math.floor(seconds), 0)
    local hours = math.floor(maxSec / 3600)
    local mins = math.floor(maxSec % 3600 / 60)
    local secs = maxSec % 60
    if hours > 0 then
        return string.format("%d:%02d:%02d", hours, mins, secs)
    end
    return string.format("%02d:%02d", mins, secs)
end

local function formatPlural(count, singular, plural)
    return string.format("%d %s", count, count == 1 and singular or plural)
end

local function getLocalTime()
    local ok, res = pcall(function()
        return DateTime.now():FormatLocalTime("HH:mm:ss", "en-us")
    end)
    if ok and typeof(res) == "string" then
        return res
    end
    return "--:--:--"
end

uiLibrary.Build = function()
    local config = {
        AccentColor = Color3.fromRGB(58, 140, 255),
        AnimationSpeed = 1,
        ReduceMotion = false,
        Transparency = 0,
    }

    for k, v in pairs(getStatusConfig()) do
        config[k] = v
    end

    local reduceMotion = config.ReduceMotion == true
    local animSpeed = 1
    if typeof(config.AnimationSpeed) == "number" then
        animSpeed = math.clamp(config.AnimationSpeed, 0.25, 3)
    end

    local bgTrans = 0
    if typeof(config.Transparency) == "number" then
        bgTrans = math.clamp(config.Transparency, 0, 0.5)
    end

    local accentColor = typeof(config.AccentColor) == "Color3" and config.AccentColor or Color3.fromRGB(58, 140, 255)
    local guiParent = localPlayer:WaitForChild("PlayerGui")
    local existingGui = guiParent:FindFirstChild("ColorIslandGui")
    if existingGui then
        existingGui:Destroy()
    end

    local elements = {}
    local state = {
        Tier = "Dormant",
        Accent = accentColor,
        Glyph = "Dot",
        Live = "Pulse",
        Destroyed = false,
        HoldToken = 0,
        CardToken = 0,
        Pinned = false,
        Clock = 0,
        SessionStart = os.clock(),
        SessionEnd = nil,
        Complete = false,
        Title = "Idle",
        Detail = "",
        Retries = 0,
        Events = 0,
        Issues = 0,
        Progress = nil,
        CurrentPriority = -1,
        ReaderOpen = false,
        ReaderWidth = uiDimensions.ReaderMaxWidth,
        ReaderHeight = uiDimensions.ReaderMaxHeight,
        ReaderRowHeight = uiDimensions.ReaderRowHeight,
        ReaderNarrow = false,
        ReaderOriginX = 0,
        ReaderOriginY = 0,
        ReaderOriginWidth = 80,
        ReaderTargetX = 0,
        ReaderTargetY = 0,
    }

    local springs = {
        Width = createSpring(uiDimensions.DormantWidth, 200, 26),
        Height = createSpring(uiDimensions.BarHeight, 200, 26),
        Radius = createSpring(uiDimensions.BarHeight / 2, 220, 30),
        TitleAlpha = createSpring(0, 260, 30),
        CardAlpha = createSpring(0, 240, 30),
        Press = createSpring(1, 420, 26),
        Bloom = createSpring(0, 160, 26),
        Progress = createSpring(0, 180, 28),
        Reader = createSpring(0, 240, 24),
        Bar = createSpring(uiDimensions.BarHeight, 200, 26),
    }

    local logQueue = {}
    local priorityQueue = {}
    local connections = {}
    local flagProcessing = false

    local function addConnection(conn)
        table.insert(connections, conn)
        return conn
    end

    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "ColorIslandGui"
    screenGui.DisplayOrder = 999
    screenGui.IgnoreGuiInset = true
    screenGui.AutoLocalize = false
    screenGui.ResetOnSpawn = false
    screenGui.ScreenInsets = Enum.ScreenInsets.None
    screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

    local anchor = Instance.new("Frame")
    anchor.Name = "Anchor"
    anchor.AnchorPoint = Vector2.new(0.5, 0)
    anchor.Position = UDim2.new(0.5, 0, 0, uiDimensions.TopOffset)
    anchor.Size = UDim2.fromOffset(uiDimensions.CompactWidth, uiDimensions.BarHeight)
    anchor.BackgroundTransparency = 1
    anchor.BorderSizePixel = 0
    anchor.ZIndex = 1
    anchor.Parent = screenGui

    elements.Scale = Instance.new("UIScale")
    elements.Scale.Name = "ResponsiveScale"
    elements.Scale.Scale = uiDimensions.MaximumScale
    elements.Scale.Parent = anchor

    elements.Bloom = {}
    elements.BloomCorners = {}
    for i = 1, 5 do
        local bloomFrame = createFrame(anchor, "Bloom" .. i, 1)
        bloomFrame.AnchorPoint = Vector2.new(0.5, 0.5)
        bloomFrame.Position = UDim2.new(0.5, 0, 0, uiDimensions.BarHeight / 2)
        bloomFrame.BackgroundTransparency = 1
        elements.BloomCorners[i] = createUICorner(bloomFrame, UDim.new(0, 30))
        elements.Bloom[i] = bloomFrame
    end

    elements.Shell = createFrame(anchor, "Shell", 2)
    elements.Shell.AnchorPoint = Vector2.new(0.5, 0)
    elements.Shell.Position = UDim2.fromScale(0.5, 0)
    elements.Shell.BackgroundColor3 = uiColors.Shell
    elements.Shell.BackgroundTransparency = bgTrans
    elements.Shell.ClipsDescendants = true
    elements.ShellCorner = createUICorner(elements.Shell, UDim.new(1, 0))

    local uiGradient = Instance.new("UIGradient")
    uiGradient.Name = "Depth"
    uiGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, uiColors.ShellTop),
        ColorSequenceKeypoint.new(0.5, uiColors.ShellBottom),
        ColorSequenceKeypoint.new(1, uiColors.Shell)
    })
    uiGradient.Rotation = 90
    uiGradient.Parent = elements.Shell

    elements.Stroke = Instance.new("UIStroke")
    elements.Stroke.Name = "Edge"
    elements.Stroke.Color = uiColors.White
    elements.Stroke.Transparency = 0.92
    elements.Stroke.Thickness = 1
    elements.Stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    elements.Stroke.Parent = elements.Shell

    elements.Wash = createFrame(elements.Shell, "Wash", 3)
    elements.Wash.Size = UDim2.fromScale(1, 1)
    elements.Wash.BackgroundTransparency = 1
    elements.WashCorner = createUICorner(elements.Wash, UDim.new(0, 28))

    elements.Hairline = createFrame(elements.Shell, "Hairline", 4)
    elements.Hairline.AnchorPoint = Vector2.new(0.5, 0)
    elements.Hairline.Position = UDim2.new(0.5, 0, 0, 2)
    elements.Hairline.Size = UDim2.new(0.62, 0, 0, 1)
    elements.Hairline.BackgroundTransparency = 0.55

    local uiGradientFade = Instance.new("UIGradient")
    uiGradientFade.Name = "Fade"
    uiGradientFade.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.5, 0),
        NumberSequenceKeypoint.new(1, 1)
    })
    uiGradientFade.Parent = elements.Hairline

    elements.Content = Instance.new("Frame")
    elements.Content.Name = "Content"
    elements.Content.Size = UDim2.fromScale(1, 1)
    elements.Content.BackgroundTransparency = 1
    elements.Content.BorderSizePixel = 0
    elements.Content.ZIndex = 5
    elements.Content.Parent = elements.Shell

    elements.Header = Instance.new("Frame")
    elements.Header.Name = "Header"
    elements.Header.Size = UDim2.new(1, 0, 0, uiDimensions.BarHeight)
    elements.Header.BackgroundTransparency = 1
    elements.Header.BorderSizePixel = 0
    elements.Header.ZIndex = 5
    elements.Header.Parent = elements.Content

    elements.Slot = Instance.new("Frame")
    elements.Slot.Name = "IconSlot"
    elements.Slot.AnchorPoint = Vector2.new(0.5, 0.5)
    elements.Slot.Position = UDim2.fromOffset(32, uiDimensions.BarHeight / 2)
    elements.Slot.Size = UDim2.fromOffset(30, 30)
    elements.Slot.BackgroundTransparency = 1
    elements.Slot.BorderSizePixel = 0
    elements.Slot.ZIndex = 6
    elements.Slot.Parent = elements.Header

    elements.Halo = createFrame(elements.Slot, "Halo", 6)
    elements.Halo.AnchorPoint = Vector2.new(0.5, 0.5)
    elements.Halo.Position = UDim2.fromScale(0.5, 0.5)
    elements.Halo.Size = UDim2.fromOffset(30, 30)
    elements.Halo.BackgroundTransparency = 0.78
    createUICorner(elements.Halo, UDim.new(1, 0))

    elements.GlyphDot = createFrame(elements.Slot, "GlyphDot", 7)
    elements.GlyphDot.AnchorPoint = Vector2.new(0.5, 0.5)
    elements.GlyphDot.Position = UDim2.fromScale(0.5, 0.5)
    elements.GlyphDot.Size = UDim2.fromOffset(12, 12)
    createUICorner(elements.GlyphDot, UDim.new(1, 0))

    elements.GlyphSpin = Instance.new("Frame")
    elements.GlyphSpin.Name = "GlyphSpin"
    elements.GlyphSpin.AnchorPoint = Vector2.new(0.5, 0.5)
    elements.GlyphSpin.Position = UDim2.fromScale(0.5, 0.5)
    elements.GlyphSpin.Size = UDim2.fromOffset(20, 20)
    elements.GlyphSpin.BackgroundTransparency = 1
    elements.GlyphSpin.BorderSizePixel = 0
    elements.GlyphSpin.ZIndex = 7
    elements.GlyphSpin.Parent = elements.Slot

    elements.SpinRing = createFrame(elements.GlyphSpin, "Ring", 7)
    elements.SpinRing.Size = UDim2.fromScale(1, 1)
    elements.SpinRing.BackgroundTransparency = 1
    createUICorner(elements.SpinRing, UDim.new(1, 0))
    local spinStroke = Instance.new("UIStroke")
    spinStroke.Name = "RingStroke"
    spinStroke.Thickness = 2
    spinStroke.Transparency = 0.72
    spinStroke.Parent = elements.SpinRing
    elements.SpinStroke = spinStroke

    elements.SpinHead = createFrame(elements.GlyphSpin, "Head", 8)
    elements.SpinHead.AnchorPoint = Vector2.new(0.5, 0.5)
    elements.SpinHead.Position = UDim2.fromScale(0.5, 0)
    elements.SpinHead.Size = UDim2.fromOffset(6, 6)
    createUICorner(elements.SpinHead, UDim.new(1, 0))

    elements.GlyphCheck = Instance.new("Frame")
    elements.GlyphCheck.Name = "GlyphCheck"
    elements.GlyphCheck.AnchorPoint = Vector2.new(0.5, 0.5)
    elements.GlyphCheck.Position = UDim2.fromScale(0.5, 0.5)
    elements.GlyphCheck.Size = UDim2.fromOffset(20, 20)
    elements.GlyphCheck.BackgroundTransparency = 1
    elements.GlyphCheck.BorderSizePixel = 0
    elements.GlyphCheck.ZIndex = 7
    elements.GlyphCheck.Parent = elements.Slot

    elements.CheckShort = createFrame(elements.GlyphCheck, "Short", 8)
    elements.CheckShort.AnchorPoint = Vector2.new(0.5, 0.5)
    elements.CheckShort.Position = UDim2.fromOffset(6, 12)
    elements.CheckShort.Size = UDim2.fromOffset(8, 2.5)
    elements.CheckShort.Rotation = 45
    createUICorner(elements.CheckShort, UDim.new(1, 0))

    elements.CheckLong = createFrame(elements.GlyphCheck, "Long", 8)
    elements.CheckLong.AnchorPoint = Vector2.new(0.5, 0.5)
    elements.CheckLong.Position = UDim2.fromOffset(12, 9)
    elements.CheckLong.Size = UDim2.fromOffset(15, 2.5)
    elements.CheckLong.Rotation = -45
    createUICorner(elements.CheckLong, UDim.new(1, 0))

    elements.GlyphCross = Instance.new("Frame")
    elements.GlyphCross.Name = "GlyphCross"
    elements.GlyphCross.AnchorPoint = Vector2.new(0.5, 0.5)
    elements.GlyphCross.Position = UDim2.fromScale(0.5, 0.5)
    elements.GlyphCross.Size = UDim2.fromOffset(20, 20)
    elements.GlyphCross.BackgroundTransparency = 1
    elements.GlyphCross.BorderSizePixel = 0
    elements.GlyphCross.ZIndex = 7
    elements.GlyphCross.Parent = elements.Slot

    for i = 1, 2 do
        local crossLine = createFrame(elements.GlyphCross, "Stroke" .. i, 8)
        crossLine.AnchorPoint = Vector2.new(0.5, 0.5)
        crossLine.Position = UDim2.fromScale(0.5, 0.5)
        crossLine.Size = UDim2.fromOffset(15, 2.5)
        crossLine.Rotation = i == 1 and 45 or -45
        createUICorner(crossLine, UDim.new(1, 0))
    end

    elements.GlyphBang = Instance.new("Frame")
    elements.GlyphBang.Name = "GlyphBang"
    elements.GlyphBang.AnchorPoint = Vector2.new(0.5, 0.5)
    elements.GlyphBang.Position = UDim2.fromScale(0.5, 0.5)
    elements.GlyphBang.Size = UDim2.fromOffset(20, 20)
    elements.GlyphBang.BackgroundTransparency = 1
    elements.GlyphBang.BorderSizePixel = 0
    elements.GlyphBang.ZIndex = 7
    elements.GlyphBang.Parent = elements.Slot

    elements.BangStem = createFrame(elements.GlyphBang, "Stem", 8)
    elements.BangStem.AnchorPoint = Vector2.new(0.5, 0)
    elements.BangStem.Position = UDim2.fromOffset(10, 3)
    elements.BangStem.Size = UDim2.fromOffset(2.5, 9)
    createUICorner(elements.BangStem, UDim.new(1, 0))

    elements.BangDot = createFrame(elements.GlyphBang, "Tip", 8)
    elements.BangDot.AnchorPoint = Vector2.new(0.5, 0.5)
    elements.BangDot.Position = UDim2.fromOffset(10, 16)
    elements.BangDot.Size = UDim2.fromOffset(2.5, 2.5)
    createUICorner(elements.BangDot, UDim.new(1, 0))

    elements.Glyphs = {
        Dot = elements.GlyphDot,
        Breath = elements.GlyphDot,
        Spinner = elements.GlyphSpin,
        Check = elements.GlyphCheck,
        Cross = elements.GlyphCross,
        Bang = elements.GlyphBang,
    }

    elements.TitleClip = Instance.new("CanvasGroup")
    elements.TitleClip.Name = "TitleClip"
    elements.TitleClip.Position = UDim2.fromOffset(58, 9)
    elements.TitleClip.Size = UDim2.new(1, -150, 0, 26)
    elements.TitleClip.BackgroundTransparency = 1
    elements.TitleClip.GroupTransparency = 1
    elements.TitleClip.BorderSizePixel = 0
    elements.TitleClip.ClipsDescendants = true
    elements.TitleClip.ZIndex = 6
    elements.TitleClip.Parent = elements.Header

    elements.TitleA = createTextLabel(elements.TitleClip, "TitleA", Enum.Font.GothamSemibold, 20, uiColors.Title, Enum.TextXAlignment.Left, 6)
    elements.TitleA.Size = UDim2.fromScale(1, 1)
    elements.TitleB = createTextLabel(elements.TitleClip, "TitleB", Enum.Font.GothamSemibold, 20, uiColors.Title, Enum.TextXAlignment.Left, 6)
    elements.TitleB.Size = UDim2.fromScale(1, 1)
    elements.TitleB.TextTransparency = 1
    elements.ActiveTitle = elements.TitleA

    elements.Detail = createTextLabel(elements.Header, "Detail", Enum.Font.GothamMedium, 16, uiColors.Muted, Enum.TextXAlignment.Left, 6)
    elements.Detail.Position = UDim2.fromOffset(58, 36)
    elements.Detail.Size = UDim2.new(1, -150, 0, 19)

    elements.Trail = Instance.new("Frame")
    elements.Trail.Name = "Trail"
    elements.Trail.AnchorPoint = Vector2.new(1, 0.5)
    elements.Trail.Position = UDim2.new(1, -22, 0, uiDimensions.BarHeight / 2)
    elements.Trail.Size = UDim2.fromOffset(58, 30)
    elements.Trail.BackgroundTransparency = 1
    elements.Trail.BorderSizePixel = 0
    elements.Trail.ZIndex = 6
    elements.Trail.Parent = elements.Header

    elements.Bars = {}
    for i = 1, 4 do
        local bar = createFrame(elements.Trail, "Bar" .. i, 7)
        bar.AnchorPoint = Vector2.new(0.5, 0.5)
        bar.Position = UDim2.new(1, -6 - (4 - i) * 9, 0.5, 0)
        bar.Size = UDim2.fromOffset(3.5, 10)
        createUICorner(bar, UDim.new(1, 0))
        elements.Bars[i] = bar
    end

    elements.Pulse = createFrame(elements.Trail, "Pulse", 7)
    elements.Pulse.AnchorPoint = Vector2.new(1, 0.5)
    elements.Pulse.Position = UDim2.new(1, 0, 0.5, 0)
    elements.Pulse.Size = UDim2.fromOffset(8, 8)
    elements.Pulse.BackgroundTransparency = 1
    createUICorner(elements.Pulse, UDim.new(1, 0))

    elements.Pips = {}
    for i = 1, 3 do
        local pip = createFrame(elements.Header, "Pip" .. i, 7)
        pip.AnchorPoint = Vector2.new(0.5, 0.5)
        pip.Position = UDim2.new(1, -22 - (3 - i) * 7, 0, 12)
        pip.Size = UDim2.fromOffset(3.5, 3.5)
        pip.BackgroundTransparency = 1
        createUICorner(pip, UDim.new(1, 0))
        elements.Pips[i] = pip
    end

    elements.Track = createFrame(elements.Header, "Track", 6)
    elements.Track.Position = UDim2.fromOffset(58, 57)
    elements.Track.Size = UDim2.new(1, -80, 0, 2)
    elements.Track.BackgroundColor3 = Color3.fromRGB(52, 52, 58)
    elements.Track.BackgroundTransparency = 1
    elements.Track.ClipsDescendants = true
    createUICorner(elements.Track, UDim.new(1, 0))

    elements.Fill = createFrame(elements.Track, "Fill", 7)
    elements.Fill.Position = UDim2.fromScale(0, 0)
    elements.Fill.Size = UDim2.fromScale(0, 1)
    elements.Fill.BackgroundTransparency = 1
    createUICorner(elements.Fill, UDim.new(1, 0))

    elements.Comet = createFrame(elements.Track, "Comet", 7)
    elements.Comet.Position = UDim2.fromScale(-0.35, 0)
    elements.Comet.Size = UDim2.fromScale(0.35, 1)
    elements.Comet.BackgroundTransparency = 1
    createUICorner(elements.Comet, UDim.new(1, 0))

    local cometGradient = Instance.new("UIGradient")
    cometGradient.Name = "Fade"
    cometGradient.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.5, 0),
        NumberSequenceKeypoint.new(1, 1)
    })
    cometGradient.Parent = elements.Comet

    elements.Card = Instance.new("CanvasGroup")
    elements.Card.Name = "Card"
    elements.Card.Position = UDim2.fromOffset(26, uiDimensions.BarHeight + 8)
    elements.Card.Size = UDim2.new(1, -52, 0, uiDimensions.CardBlock - 24)
    elements.Card.BackgroundTransparency = 1
    elements.Card.GroupTransparency = 1
    elements.Card.BorderSizePixel = 0
    elements.Card.Visible = false
    elements.Card.ZIndex = 6
    elements.Card.Parent = elements.Content

    local cardRule = createFrame(elements.Card, "Rule", 6)
    cardRule.Size = UDim2.new(1, 0, 0, 1)
    cardRule.BackgroundTransparency = 0.94

    elements.Rows = {}
    for i = 1, 3 do
        local rowFrame = Instance.new("Frame")
        rowFrame.Name = "Row" .. i
        rowFrame.Position = UDim2.fromOffset(0, 12 + (i - 1) * 36)
        rowFrame.Size = UDim2.new(1, 0, 0, 32)
        rowFrame.BackgroundTransparency = 1
        rowFrame.BorderSizePixel = 0
        rowFrame.Visible = false
        rowFrame.ZIndex = 6
        rowFrame.Parent = elements.Card
        rowFrame.BackgroundColor3 = uiColors.White
        rowFrame.BackgroundTransparency = 0.965
        createUICorner(rowFrame, UDim.new(0, 12))

        local marker = createFrame(rowFrame, "Marker", 7)
        marker.AnchorPoint = Vector2.new(0.5, 0.5)
        marker.Position = UDim2.fromOffset(14, 16)
        marker.Size = UDim2.fromOffset(6, 6)
        createUICorner(marker, UDim.new(1, 0))

        local msgLabel = createTextLabel(rowFrame, "Message", Enum.Font.GothamMedium, 17, uiColors.Body, Enum.TextXAlignment.Left, 7)
        msgLabel.Position = UDim2.fromOffset(30, 0)
        msgLabel.Size = UDim2.new(1, -132, 1, 0)

        local stampLabel = createTextLabel(rowFrame, "Stamp", Enum.Font.Gotham, 15, uiColors.Muted, Enum.TextXAlignment.Right, 7)
        stampLabel.Position = UDim2.new(1, -98, 0, 0)
        stampLabel.Size = UDim2.fromOffset(86, 32)

        elements.Rows[i] = { Frame = rowFrame, Marker = marker, Message = msgLabel, Stamp = stampLabel }
    end

    elements.Empty = createTextLabel(elements.Card, "Empty", Enum.Font.GothamMedium, 17, uiColors.Muted, Enum.TextXAlignment.Center, 7)
    elements.Empty.Position = UDim2.fromOffset(0, 34)
    elements.Empty.Size = UDim2.new(1, 0, 0, 32)
    elements.Empty.Text = "No activity yet"

    elements.Stats = createTextLabel(elements.Card, "Stats", Enum.Font.Gotham, 15, uiColors.Muted, Enum.TextXAlignment.Left, 7)
    elements.Stats.Position = UDim2.fromOffset(2, 126)
    elements.Stats.Size = UDim2.new(1, -4, 0, 19)

    local function createButton(name, anchorPoint, position, text)
        local btn = Instance.new("TextButton")
        btn.Name = name
        btn.AutoLocalize = false
        btn.AnchorPoint = anchorPoint
        btn.Position = position
        btn.Size = UDim2.fromOffset(162, 34)
        btn.BackgroundColor3 = uiColors.White
        btn.BackgroundTransparency = 0.9
        btn.AutoButtonColor = false
        btn.Font = Enum.Font.GothamMedium
        btn.Text = text
        btn.TextSize = 16
        btn.TextColor3 = uiColors.Body
        btn.BorderSizePixel = 0
        btn.ZIndex = 8
        btn.Parent = elements.Card
        btn.BackgroundTransparency = 0.93
        createUICorner(btn, UDim.new(1, 0))
        local btnStroke = Instance.new("UIStroke")
        btnStroke.Color = uiColors.White
        btnStroke.Transparency = 0.9
        btnStroke.Thickness = 1
        btnStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        btnStroke.Parent = btn
        return btn
    end

    elements.Pin = createButton("Pin", Vector2.new(0, 1), UDim2.new(0, 0, 1, 0), "Keep open")
    elements.Open = createButton("Open", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, 0), "Read full log")
    elements.Clear = createButton("Clear", Vector2.new(1, 1), UDim2.new(1, 0, 1, 0), "Clear")

    -- Reader View Setup
    elements.ReaderRoot = Instance.new("Frame")
    elements.ReaderRoot.Name = "ReaderRoot"
    elements.ReaderRoot.Size = UDim2.fromScale(1, 1)
    elements.ReaderRoot.BackgroundTransparency = 1
    elements.ReaderRoot.BorderSizePixel = 0
    elements.ReaderRoot.Visible = false
    elements.ReaderRoot.ZIndex = 50
    elements.ReaderRoot.Parent = screenGui

    elements.ReaderDim = Instance.new("TextButton")
    elements.ReaderDim.Name = "Dim"
    elements.ReaderDim.AutoLocalize = false
    elements.ReaderDim.Size = UDim2.fromScale(1, 1)
    elements.ReaderDim.BackgroundColor3 = uiColors.Black
    elements.ReaderDim.BackgroundTransparency = 1
    elements.ReaderDim.AutoButtonColor = false
    elements.ReaderDim.Text = ""
    elements.ReaderDim.BorderSizePixel = 0
    elements.ReaderDim.ZIndex = 50
    elements.ReaderDim.Parent = elements.ReaderRoot

    elements.Reader = Instance.new("CanvasGroup")
    elements.Reader.Name = "Reader"
    elements.Reader.AnchorPoint = Vector2.new(0.5, 0.5)
    elements.Reader.Position = UDim2.fromScale(0.5, 0.5)
    elements.Reader.Size = UDim2.fromOffset(state.ReaderWidth, state.ReaderHeight)
    elements.Reader.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
    elements.Reader.GroupTransparency = 1
    elements.Reader.BorderSizePixel = 0
    elements.Reader.ZIndex = 51
    elements.Reader.Parent = elements.ReaderRoot
    createUICorner(elements.Reader, UDim.new(0, 26))

    elements.ReaderScale = Instance.new("UIScale")
    elements.ReaderScale.Name = "ReaderScale"
    elements.ReaderScale.Scale = 1
    elements.ReaderScale.Parent = elements.Reader

    local readerStroke = Instance.new("UIStroke")
    readerStroke.Color = uiColors.White
    readerStroke.Transparency = 0.92
    readerStroke.Thickness = 1
    readerStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    readerStroke.Parent = elements.Reader

    elements.ReaderTitle = createTextLabel(elements.Reader, "Title", Enum.Font.GothamSemibold, 23, uiColors.Title, Enum.TextXAlignment.Left, 52)
    elements.ReaderTitle.Position = UDim2.fromOffset(28, 22)
    elements.ReaderTitle.Size = UDim2.new(1, -140, 0, 30)
    elements.ReaderTitle.Text = "Log"

    elements.ReaderCount = createTextLabel(elements.Reader, "Count", Enum.Font.GothamMedium, 16, uiColors.Muted, Enum.TextXAlignment.Left, 52)
    elements.ReaderCount.Position = UDim2.fromOffset(28, 48)
    elements.ReaderCount.Size = UDim2.new(1, -140, 0, 21)

    elements.ReaderClose = Instance.new("TextButton")
    elements.ReaderClose.Name = "Close"
    elements.ReaderClose.AutoLocalize = false
    elements.ReaderClose.AnchorPoint = Vector2.new(1, 0)
    elements.ReaderClose.Position = UDim2.new(1, -24, 0, 24)
    elements.ReaderClose.Size = UDim2.fromOffset(96, 36)
    elements.ReaderClose.BackgroundColor3 = uiColors.White
    elements.ReaderClose.BackgroundTransparency = 0.9
    elements.ReaderClose.AutoButtonColor = false
    elements.ReaderClose.Font = Enum.Font.GothamMedium
    elements.ReaderClose.Text = "Close"
    elements.ReaderClose.TextSize = 16
    elements.ReaderClose.TextColor3 = uiColors.Body
    elements.ReaderClose.BorderSizePixel = 0
    elements.ReaderClose.ZIndex = 53
    elements.ReaderClose.Parent = elements.Reader
    elements.ReaderClose.BackgroundTransparency = 0.93
    createUICorner(elements.ReaderClose, UDim.new(1, 0))
    local closeStroke = Instance.new("UIStroke")
    closeStroke.Color = uiColors.White
    closeStroke.Transparency = 0.9
    closeStroke.Thickness = 1
    closeStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    closeStroke.Parent = elements.ReaderClose

    elements.ReaderRule = createFrame(elements.Reader, "Rule", 52)
    elements.ReaderRule.Position = UDim2.fromOffset(28, 76)
    elements.ReaderRule.Size = UDim2.new(1, -56, 0, 1)
    elements.ReaderRule.BackgroundTransparency = 0.94

    elements.ReaderList = Instance.new("ScrollingFrame")
    elements.ReaderList.Name = "List"
    elements.ReaderList.Position = UDim2.fromOffset(24, 88)
    elements.ReaderList.Size = UDim2.new(1, -48, 1, -128)
    elements.ReaderList.BackgroundTransparency = 1
    elements.ReaderList.BorderSizePixel = 0
    elements.ReaderList.ScrollBarThickness = 3
    elements.ReaderList.ScrollBarImageColor3 = uiColors.White
    elements.ReaderList.ScrollBarImageTransparency = 0.7
    elements.ReaderList.CanvasSize = UDim2.new()
    elements.ReaderList.ZIndex = 52
    elements.ReaderList.Parent = elements.Reader

    local listLayout = Instance.new("UIListLayout")
    listLayout.FillDirection = Enum.FillDirection.Vertical
    listLayout.SortOrder = Enum.SortOrder.LayoutOrder
    listLayout.Padding = UDim.new(0, 2)
    listLayout.Parent = elements.ReaderList

    elements.ReaderFoot = createTextLabel(elements.Reader, "Foot", Enum.Font.Gotham, 15, uiColors.Muted, Enum.TextXAlignment.Left, 52)
    elements.ReaderFoot.AnchorPoint = Vector2.new(0, 1)
    elements.ReaderFoot.Position = UDim2.new(0, 28, 1, -16)
    elements.ReaderFoot.Size = UDim2.new(1, -56, 0, 19)

    elements.ReaderEmpty = createTextLabel(elements.Reader, "Empty", Enum.Font.GothamMedium, 18, uiColors.Muted, Enum.TextXAlignment.Center, 52)
    elements.ReaderEmpty.AnchorPoint = Vector2.new(0.5, 0.5)
    elements.ReaderEmpty.Position = UDim2.fromScale(0.5, 0.5)
    elements.ReaderEmpty.Size = UDim2.new(1, 0, 0, 28)
    elements.ReaderEmpty.Text = "No activity yet"

    elements.ReaderRows = {}
    elements.Tap = Instance.new("TextButton")
    elements.Tap.Name = "Tap"
    elements.Tap.AutoLocalize = false
    elements.Tap.Size = UDim2.new(1, 0, 0, uiDimensions.BarHeight)
    elements.Tap.BackgroundTransparency = 1
    elements.Tap.Text = ""
    elements.Tap.AutoButtonColor = false
    elements.Tap.ZIndex = 9
    elements.Tap.Parent = elements.Shell

    local bindableEvents = {}
    for _, eventName in ipairs({
        "UpdateStatus", "AddLog", "UpdateCurrentStep", "UpdateRetry",
        "UpdateRecovery", "CompleteSession", "ResetSession", "UpdateTheme",
        "UpdateProgress", "DestroyUI",
    }) do
        local ev = Instance.new("BindableEvent")
        ev.Name = eventName
        ev.Parent = screenGui
        bindableEvents[eventName] = ev
    end

    screenGui.Parent = guiParent

    local function getLogKind(kind)
        if typeof(kind) == "string" and logTypes[kind] then
            return kind
        end
        return "Working"
    end

    local function getBarHeight(tier)
        if (tier == "Compact" or tier == "Expanded") and state.Detail ~= "" then
            return uiDimensions.BarHeightDetail
        end
        return uiDimensions.BarHeight
    end

    local function getTierMetrics(tier)
        local h = getBarHeight(tier)
        if tier == "Sleep" then
            return uiDimensions.SleepWidth, h, h / 2, 0, 0
        elseif tier == "Dormant" then
            return uiDimensions.DormantWidth, h, h / 2, 0, 0
        elseif tier == "Compact" then
            return uiDimensions.CompactWidth, h, h / 2, 1, 0
        end
        return uiDimensions.ExpandedWidth, h + uiDimensions.CardBlock, 28, 1, 1
    end

    local function setSpringDamping(fast)
        local damp = fast and 24 or 34
        springs.Width.Damping = damp
        springs.Height.Damping = damp
    end

    local function setTier(tier, instant)
        if state.Destroyed then return end
        local w, h, rad, tAlpha, cAlpha = getTierMetrics(tier)
        state.Tier = tier
        setSpringDamping(w > springs.Width.Value or h > springs.Height.Value)
        springs.Width.Target = w
        springs.Height.Target = h
        springs.Radius.Target = rad
        springs.TitleAlpha.Target = tAlpha
        springs.CardAlpha.Target = cAlpha

        if cAlpha > 0 then
            elements.Card.Visible = true
        end

        if instant or reduceMotion then
            for _, s in pairs(springs) do
                s.Value = s.Target
                s.Velocity = 0
            end
        end
    end

    local function triggerHoldTimeout(duration)
        state.HoldToken = state.HoldToken + 1
        local token = state.HoldToken
        local function checkValid()
            return not state.Destroyed and token == state.HoldToken and state.Tier ~= "Expanded" and not state.Pinned
        end

        task.delay(duration / animSpeed, function()
            if not checkValid() then return end
            setTier("Dormant")
            task.delay(uiDimensions.SleepDelay / animSpeed, function()
                if checkValid() then
                    setTier("Sleep")
                end
            end)
        end)
    end

    local function triggerCardTimeout()
        state.CardToken = state.CardToken + 1
        local token = state.CardToken
        task.delay(uiDimensions.CardHold / animSpeed, function()
            if state.Destroyed or token ~= state.CardToken or state.Tier ~= "Expanded" or state.Pinned then
                return
            end
            setTier("Dormant")
        end)
    end

    local function cancelCardTimeout()
        state.CardToken = state.CardToken + 1
    end

    local function applyTheme(accent)
        state.Accent = accent
        elements.Halo.BackgroundColor3 = accent
        elements.GlyphDot.BackgroundColor3 = accent
        elements.SpinStroke.Color = accent
        elements.SpinHead.BackgroundColor3 = accent:Lerp(uiColors.White, 0.5)
        elements.CheckShort.BackgroundColor3 = accent
        elements.CheckLong.BackgroundColor3 = accent
        elements.BangStem.BackgroundColor3 = accent
        elements.BangDot.BackgroundColor3 = accent
        elements.Wash.BackgroundColor3 = accent
        elements.Pulse.BackgroundColor3 = accent
        elements.Fill.BackgroundColor3 = accent:Lerp(uiColors.White, 0.2)
        elements.Comet.BackgroundColor3 = accent:Lerp(uiColors.White, 0.35)
        elements.Pin.TextColor3 = accent:Lerp(uiColors.White, 0.5)

        for _, child in ipairs(elements.GlyphCross:GetChildren()) do
            if child:IsA("Frame") then
                child.BackgroundColor3 = accent
            end
        end

        for _, bar in ipairs(elements.Bars) do
            bar.BackgroundColor3 = accent
        end

        for _, bloom in ipairs(elements.Bloom) do
            bloom.BackgroundColor3 = accent
        end
    end

    local function setGlyph(glyph)
        state.Glyph = glyph
        for _, g in pairs(elements.Glyphs) do
            g.Visible = false
        end
        if elements.Glyphs[glyph] then
            elements.Glyphs[glyph].Visible = true
        else
            elements.GlyphDot.Visible = true
        end
    end

    local function setTitleText(text)
        local active = elements.ActiveTitle
        local nextTitle = active == elements.TitleA and elements.TitleB or elements.TitleA
        nextTitle.Text = text
        elements.ActiveTitle = nextTitle

        if reduceMotion then
            nextTitle.Position = UDim2.fromOffset(0, 0)
            nextTitle.TextTransparency = 0
            active.TextTransparency = 1
            return
        end

        nextTitle.Position = UDim2.fromOffset(0, 16)
        nextTitle.TextTransparency = 1
        tweenService:Create(nextTitle, TweenInfo.new(0.26 / animSpeed, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            Position = UDim2.fromOffset(0, 0),
            TextTransparency = 0
        }):Play()
        tweenService:Create(active, TweenInfo.new(0.26 / animSpeed, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            Position = UDim2.fromOffset(0, -16),
            TextTransparency = 1
        }):Play()
    end

    local function updatePips()
        local activeCount = math.min(#priorityQueue, 3)
        for i, pip in ipairs(elements.Pips) do
            pip.BackgroundColor3 = state.Accent
            pip.BackgroundTransparency = i <= activeCount and 0.25 or 1
        end
    end

    local function updateCardRows()
        local totalLogs = #logQueue
        for i, row in ipairs(elements.Rows) do
            local logData = logQueue[totalLogs - i + 1]
            if logData then
                local msg = logData.Message
                if logData.Count > 1 then
                    msg = msg .. "  (" .. tostring(logData.Count) .. ")"
                end
                row.Marker.BackgroundColor3 = logData.Colour
                row.Message.Text = msg
                row.Stamp.Text = logData.Stamp
                row.Frame.Visible = true
            else
                row.Frame.Visible = false
            end
        end

        elements.Empty.Visible = totalLogs == 0
        local sessionEnd = state.SessionEnd or os.clock()
        elements.Stats.Text = string.format("Elapsed %s   |   %s   |   %s   |   %s",
            formatTime(sessionEnd - state.SessionStart),
            formatPlural(state.Events, "event", "events"),
            formatPlural(state.Issues, "issue", "issues"),
            formatPlural(state.Retries, "retry", "retries"))
    end

    local function updateReaderRowLayout(row)
        local narrow = state.ReaderNarrow
        local rowH = state.ReaderRowHeight
        row.Frame.Size = UDim2.new(1, -8, 0, rowH)
        row.Marker.Position = UDim2.fromOffset(narrow and 14 or 16, rowH / 2)
        row.Stamp.Position = UDim2.fromOffset(narrow and 26 or 32, 0)
        row.Stamp.Size = UDim2.fromOffset(narrow and 72 or 86, rowH)
        row.Stamp.TextSize = narrow and 15 or 16
        row.Kind.Visible = not narrow
        row.Kind.Position = UDim2.fromOffset(122, 0)
        row.Kind.Size = UDim2.fromOffset(84, rowH)
        row.Message.Position = UDim2.fromOffset(narrow and 106 or 214, 0)
        row.Message.Size = UDim2.new(1, narrow and -116 or -230, 0, rowH)
        row.Message.TextSize = narrow and 16 or 17
    end

    local function updateReaderLayout()
        local narrow = state.ReaderNarrow
        elements.ReaderTitle.Position = UDim2.fromOffset(narrow and 18 or 28, narrow and 15 or 22)
        elements.ReaderTitle.Size = UDim2.new(1, narrow and -110 or -140, 0, 30)
        elements.ReaderTitle.TextSize = narrow and 20 or 23
        elements.ReaderCount.Position = UDim2.fromOffset(narrow and 18 or 28, narrow and 43 or 53)
        elements.ReaderCount.Size = UDim2.new(1, narrow and -110 or -140, 0, 21)
        elements.ReaderClose.Position = UDim2.new(1, narrow and -16 or -24, 0, narrow and 16 or 24)
        elements.ReaderClose.Size = UDim2.fromOffset(narrow and 78 or 96, narrow and 32 or 36)
        elements.ReaderRule.Position = UDim2.fromOffset(narrow and 18 or 28, narrow and 68 or 82)
        elements.ReaderRule.Size = UDim2.new(1, narrow and -36 or -56, 0, 1)
        elements.ReaderList.Position = UDim2.fromOffset(narrow and 14 or 24, narrow and 78 or 94)
        elements.ReaderList.Size = UDim2.new(1, narrow and -28 or -48, 1, narrow and -112 or -136)
        elements.ReaderFoot.Position = UDim2.new(0, narrow and 18 or 28, 1, narrow and -12 or -16)
        elements.ReaderFoot.Size = UDim2.new(1, narrow and -36 or -56, 0, 19)
        elements.ReaderFoot.TextSize = narrow and 14 or 15

        for _, row in ipairs(elements.ReaderRows) do
            updateReaderRowLayout(row)
        end
    end

    local function getOrCreateReaderRow(index)
        if elements.ReaderRows[index] then
            return elements.ReaderRows[index]
        end
        local f = Instance.new("Frame")
        f.Name = "Entry" .. index
        f.BackgroundColor3 = uiColors.White
        f.BackgroundTransparency = 0.97
        f.BorderSizePixel = 0
        f.LayoutOrder = index
        f.ZIndex = 52
        f.Parent = elements.ReaderList
        createUICorner(f, UDim.new(0, 8))

        local marker = createFrame(f, "Marker", 53)
        marker.AnchorPoint = Vector2.new(0.5, 0.5)
        marker.Position = UDim2.fromOffset(16, uiDimensions.ReaderRowHeight / 2)
        marker.Size = UDim2.fromOffset(7, 7)
        createUICorner(marker, UDim.new(1, 0))

        local stamp = createTextLabel(f, "Stamp", Enum.Font.Gotham, 16, uiColors.Muted, Enum.TextXAlignment.Left, 53)
        stamp.Position = UDim2.fromOffset(32, 0)
        stamp.Size = UDim2.fromOffset(86, uiDimensions.ReaderRowHeight)

        local kind = createTextLabel(f, "Kind", Enum.Font.GothamMedium, 16, uiColors.Muted, Enum.TextXAlignment.Left, 53)
        kind.Position = UDim2.fromOffset(122, 0)
        kind.Size = UDim2.fromOffset(84, uiDimensions.ReaderRowHeight)

        local msg = createTextLabel(f, "Message", Enum.Font.GothamMedium, 17, uiColors.Body, Enum.TextXAlignment.Left, 53)
        msg.Position = UDim2.fromOffset(214, 0)
        msg.Size = UDim2.new(1, -230, 0, uiDimensions.ReaderRowHeight)

        local rowObj = { Frame = f, Marker = marker, Stamp = stamp, Kind = kind, Message = msg }
        elements.ReaderRows[index] = rowObj
        updateReaderRowLayout(rowObj)
        return rowObj
    end

    local function refreshReaderRows()
        local totalLogs = #logQueue
        for i = 1, totalLogs do
            local logData = logQueue[totalLogs - i + 1]
            local row = getOrCreateReaderRow(i)
            local msg = logData.Message
            if logData.Count > 1 then
                msg = msg .. "  (" .. tostring(logData.Count) .. ")"
            end
            row.Marker.BackgroundColor3 = logData.Colour
            row.Stamp.Text = logData.Stamp
            row.Kind.Text = logData.Kind
            row.Kind.TextColor3 = logData.Colour
            row.Message.Text = msg
            row.Frame.Visible = true
        end

        for i = totalLogs + 1, #elements.ReaderRows do
            elements.ReaderRows[i].Frame.Visible = false
        end

        elements.ReaderList.CanvasSize = UDim2.fromOffset(0, totalLogs * (state.ReaderRowHeight + 2))
        elements.ReaderEmpty.Visible = totalLogs == 0
        elements.ReaderCount.Text = formatPlural(totalLogs, "entry", "entries")
        local sessionEnd = state.SessionEnd or os.clock()
        elements.ReaderFoot.Text = string.format("Elapsed %s   |   %s   |   %s   |   %s",
            formatTime(sessionEnd - state.SessionStart),
            formatPlural(state.Events, "event", "events"),
            formatPlural(state.Issues, "issue", "issues"),
            formatPlural(state.Retries, "retry", "retries"))
    end

    local function setReaderOpen(isOpen)
        if state.Destroyed or state.ReaderOpen == isOpen then return end
        state.ReaderOpen = isOpen

        if isOpen then
            local absPos = elements.Open.AbsolutePosition
            local absSize = elements.Open.AbsoluteSize
            state.ReaderOriginX = absPos.X + absSize.X / 2
            state.ReaderOriginY = absPos.Y + absSize.Y / 2
            state.ReaderOriginWidth = math.max(absSize.X, 8)
            refreshReaderRows()
            elements.ReaderRoot.Visible = true
            elements.ReaderList.CanvasPosition = Vector2.new(0, 0)
            springs.Reader.Target = 1
            state.Pinned = false
            elements.Pin.Text = "Keep open"
            cancelCardTimeout()
            setTier("Sleep")
        else
            springs.Reader.Target = 0
            triggerHoldTimeout(0.25)
        end
    end

    local function flashWash(kind)
        if reduceMotion then return end
        elements.Wash.BackgroundTransparency = (kind == "Error" or kind == "Success") and 0.82 or 0.92
        tweenService:Create(elements.Wash, TweenInfo.new(0.5 / animSpeed, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            BackgroundTransparency = 1
        }):Play()
        springs.Bloom.Value = 1
        springs.Bloom.Velocity = 0
        springs.Bloom.Target = 0
    end

    local function displayLog(logItem)
        local t = logTypes[logItem.Kind] or logTypes.Working
        applyTheme(t.Color)
        setGlyph(t.Glyph)
        state.Live = t.Live
        state.Title = logItem.Message

        if typeof(logItem.Detail) == "string" then
            state.Detail = logItem.Detail
        end

        setTitleText(logItem.Message)
        elements.Detail.Text = state.Detail
        flashWash(logItem.Kind)
        updatePips()

        if state.Tier == "Expanded" then
            updateCardRows()
            triggerCardTimeout()
        else
            setTier("Compact")
            local hold = uiDimensions.HoldDuration
            if logItem.Kind == "Success" then
                hold = uiDimensions.SuccessHold
            elseif logItem.Kind == "Error" then
                hold = uiDimensions.ErrorHold
            end
            triggerHoldTimeout(hold)
        end
    end

    local function processQueue()
        if flagProcessing or state.Destroyed then return end
        flagProcessing = true

        task.spawn(function()
            while not state.Destroyed and #priorityQueue > 0 do
                local bestPriority = -1
                local bestIndex = 1

                for i, item in ipairs(priorityQueue) do
                    if item.Priority > bestPriority then
                        bestPriority = item.Priority
                        bestIndex = i
                    end
                end

                local currentItem = table.remove(priorityQueue, bestIndex)
                state.CurrentPriority = currentItem.Priority
                displayLog(currentItem)

                local duration = 0.45 / animSpeed
                local deadline = os.clock() + duration

                while true do
                    if os.clock() < deadline and not state.Destroyed then
                        local higherFound = false
                        for _, other in ipairs(priorityQueue) do
                            if currentItem.Priority < other.Priority then
                                higherFound = true
                                break
                            end
                        end
                        if not higherFound then
                            task.wait(0.05)
                            continue
                        end
                    end
                    break
                end
            end

            state.CurrentPriority = -1
            flagProcessing = false
            updatePips()
        end)
    end

    local function enqueuePriority(msg, kind, detail)
        table.insert(priorityQueue, {
            Message = msg,
            Kind = kind,
            Detail = detail,
            Priority = (logTypes[kind] or logTypes.Working).Priority
        })

        while uiDimensions.QueueLimit < #priorityQueue do
            local minPri = math.huge
            local minIdx = 1
            for i, item in ipairs(priorityQueue) do
                if item.Priority < minPri then
                    minPri = item.Priority
                    minIdx = i
                end
            end
            table.remove(priorityQueue, minIdx)
        end

        updatePips()
        processQueue()
    end

    local function pushLog(msg, kind, detail)
        if state.Destroyed or typeof(msg) ~= "string" or msg == "" then return end
        local validKind = getLogKind(kind)
        local colorVal = logTypes[validKind].Color
        local lastLog = logQueue[#logQueue]

        if lastLog and lastLog.Message == msg and lastLog.Kind == validKind then
            lastLog.Count = lastLog.Count + 1
            lastLog.Stamp = getLocalTime()
        else
            table.insert(logQueue, { Message = msg, Kind = validKind, Colour = colorVal, Stamp = getLocalTime(), Count = 1 })
        end

        state.Events = state.Events + 1
        if validKind == "Error" or validKind == "Warning" then
            state.Issues = state.Issues + 1
        end

        while #logQueue > uiDimensions.LogLimit do
            table.remove(logQueue, 1)
        end

        if state.Tier == "Expanded" then
            updateCardRows()
        end
        if state.ReaderOpen then
            refreshReaderRows()
        end

        enqueuePriority(msg, validKind, detail)
    end

    -- Render Loop
    addConnection(runService.RenderStepped:Connect(function(dt)
        if state.Destroyed then return end
        state.Clock = state.Clock + dt * animSpeed
        local barH = getBarHeight(state.Tier)
        local isExpanded = state.Tier == "Expanded"
        springs.Bar.Target = barH
        springs.Height.Target = isExpanded and barH + uiDimensions.CardBlock or barH
        springs.Radius.Target = isExpanded and 28 or barH / 2

        for _, spring in pairs(springs) do
            updateSpring(spring, dt)
        end

        local wVal = springs.Width.Value
        local hVal = springs.Height.Value
        local barVal = math.max(springs.Bar.Value, 1)
        local radVal = math.max(springs.Radius.Value, 1)

        elements.Shell.Size = UDim2.fromOffset(math.max(wVal, 1), math.max(hVal, 1))
        elements.ShellCorner.CornerRadius = UDim.new(0, radVal)
        elements.WashCorner.CornerRadius = UDim.new(0, radVal)
        elements.Scale.Scale = (state.ResponsiveScale or uiDimensions.MaximumScale) * springs.Press.Value

        local titleRow = uiDimensions.TitleRow
        elements.TitleClip.Size = UDim2.fromOffset(math.max(wVal - 150, 0), titleRow)
        elements.Detail.Size = UDim2.fromOffset(math.max(wVal - 150, 0), uiDimensions.DetailRow)
        elements.Track.Size = UDim2.fromOffset(math.max(wVal - 80, 0), 2)

        local tAlphaVal = math.clamp(springs.TitleAlpha.Value, 0, 1)
        local showDetail = state.Detail ~= "" and tAlphaVal > 0.02
        local trackTop = barVal - uiDimensions.TrackInset
        local headerH = uiDimensions.TitleRow

        if showDetail then
            headerH = headerH + 2 + uiDimensions.DetailRow
        end

        local contentOffset = ((showDetail and trackTop - 2 or barVal) - headerH) / 2
        elements.Header.Size = UDim2.new(1, 0, 0, barVal)
        elements.Tap.Size = UDim2.new(1, 0, 0, barVal)
        elements.Trail.Position = UDim2.new(1, -22, 0, barVal / 2)
        elements.Card.Position = UDim2.fromOffset(26, barVal + 8)
        elements.TitleClip.Position = UDim2.fromOffset(58, contentOffset)
        elements.Detail.Position = UDim2.fromOffset(58, contentOffset + uiDimensions.TitleRow + 2)
        elements.Track.Position = UDim2.fromOffset(58, trackTop)

        elements.TitleClip.Visible = tAlphaVal > 0.02
        elements.TitleClip.GroupTransparency = 1 - tAlphaVal
        elements.Detail.TextTransparency = 1 - tAlphaVal
        elements.Detail.Visible = showDetail
        elements.Track.BackgroundTransparency = 1 - tAlphaVal * 0.65

        local cAlphaVal = math.clamp(springs.CardAlpha.Value, 0, 1)
        elements.Card.GroupTransparency = 1 - cAlphaVal
        elements.Card.Visible = cAlphaVal > 0.02

        local rAlphaVal = math.clamp(springs.Reader.Value, 0, 1)
        elements.ReaderRoot.Visible = rAlphaVal > 0.01
        elements.Reader.GroupTransparency = 1 - rAlphaVal
        elements.ReaderDim.BackgroundTransparency = 1 - rAlphaVal * 0.55
        elements.Reader.Size = UDim2.fromOffset(state.ReaderWidth, state.ReaderHeight)

        local readerCurve = rAlphaVal * rAlphaVal * (3 - 2 * rAlphaVal)
        local readerRatio = math.clamp(state.ReaderOriginWidth / math.max(state.ReaderWidth, 1), 0.05, 0.6)
        elements.ReaderScale.Scale = readerRatio + (1 - readerRatio) * readerCurve
        elements.Reader.Position = UDim2.fromOffset(
            state.ReaderOriginX + (state.ReaderTargetX - state.ReaderOriginX) * readerCurve,
            state.ReaderOriginY + (state.ReaderTargetY - state.ReaderOriginY) * readerCurve
        )

        local sineVal = 0.5 + 0.5 * math.sin(state.Clock * 1.6)
        local bloomVal = math.clamp(springs.Bloom.Value, 0, 1)

        for i, bloom in ipairs(elements.Bloom) do
            local offset = i * 5
            bloom.Position = UDim2.new(0.5, 0, 0, hVal / 2)
            bloom.Size = UDim2.fromOffset(wVal + offset, hVal + offset)
            bloom.BackgroundTransparency = math.clamp(0.965 - i * 0.004 - bloomVal * 0.05 - sineVal * 0.006, 0, 1)
            elements.BloomCorners[i].CornerRadius = UDim.new(0, radVal + offset / 2)
        end

        if state.Glyph == "Spinner" then
            elements.GlyphSpin.Rotation = state.Clock * 220 % 360
        elseif state.Glyph == "Breath" or state.Glyph == "Dot" then
            local sz = 11 + sineVal * 3
            elements.GlyphDot.Size = UDim2.fromOffset(sz, sz)
        end

        elements.Halo.BackgroundTransparency = 0.82 - sineVal * 0.08
        local isLiveEqualizer = state.Live == "Equalizer" or state.Live == "Stream"

        for i, bar in ipairs(elements.Bars) do
            local showBar = isLiveEqualizer and tAlphaVal > 0.02
            bar.BackgroundTransparency = showBar and 0 or 1
            if showBar then
                if state.Live == "Stream" then
                    bar.Size = UDim2.fromOffset(3.5, 6 + 10 * math.abs(math.sin((state.Clock * 2.2 + i * 0.25) % 1 * 3.1415926535897931)))
                else
                    bar.Size = UDim2.fromOffset(3.5, 7 + 9 * (0.5 + 0.5 * math.sin(state.Clock * 5.5 + i * 1.1)))
                end
            end
        end

        elements.Slot.Position = UDim2.fromOffset(32 + (wVal / 2 - 32) * math.clamp((uiDimensions.DormantWidth - wVal) / (uiDimensions.DormantWidth - uiDimensions.SleepWidth), 0, 1), barVal / 2)

        if tAlphaVal < 0.98 and wVal > 108 then
            local pSize = 7 + sineVal * 3
            elements.Pulse.Size = UDim2.fromOffset(pSize, pSize)
            elements.Pulse.BackgroundTransparency = math.clamp(tAlphaVal + 0.12 + sineVal * 0.28, 0, 1)
        else
            elements.Pulse.BackgroundTransparency = 1
        end

        if state.Progress then
            elements.Fill.Size = UDim2.fromScale(math.clamp(springs.Progress.Value, 0, 1), 1)
            elements.Fill.BackgroundTransparency = 1 - tAlphaVal * 0.9
            elements.Comet.BackgroundTransparency = 1
        else
            elements.Fill.BackgroundTransparency = 1
            if tAlphaVal > 0.02 and not reduceMotion then
                elements.Comet.Position = UDim2.fromScale(state.Clock * 0.55 % 1.35 - 0.35, 0)
                elements.Comet.BackgroundTransparency = 0.1
            else
                elements.Comet.BackgroundTransparency = 1
            end
        end
    end))

    local function updateViewportSize()
        local cam = workspace.CurrentCamera
        if not cam then
            state.ResponsiveScale = uiDimensions.MaximumScale
            return
        end
        state.ResponsiveScale = math.clamp(math.max(cam.ViewportSize.X - 28, 1) / uiDimensions.CompactWidth, uiDimensions.MinimumScale, uiDimensions.MaximumScale)
        state.ReaderWidth = math.clamp(math.floor(cam.ViewportSize.X * uiDimensions.ReaderWidthRatio), uiDimensions.ReaderMinWidth, uiDimensions.ReaderMaxWidth)
        state.ReaderHeight = math.clamp(math.floor(cam.ViewportSize.Y * uiDimensions.ReaderHeightRatio), uiDimensions.ReaderMinHeight, uiDimensions.ReaderMaxHeight)
        state.ReaderTargetX = cam.ViewportSize.X / 2
        state.ReaderTargetY = cam.ViewportSize.Y / 2
        local narrow = state.ReaderWidth < uiDimensions.ReaderNarrowUnder

        if narrow ~= state.ReaderNarrow then
            state.ReaderNarrow = narrow
            state.ReaderRowHeight = narrow and uiDimensions.ReaderRowHeightNarrow or uiDimensions.ReaderRowHeight
            updateReaderLayout()
            if state.ReaderOpen then
                refreshReaderRows()
            end
        end
    end

    local function triggerPressAnimation()
        if reduceMotion then return end
        springs.Press.Value = 0.955
        springs.Press.Velocity = 0
        springs.Press.Target = 1
    end

    -- UI Connections
    addConnection(elements.Tap.Activated:Connect(function()
        triggerPressAnimation()
        if state.Tier == "Expanded" then
            state.Pinned = false
            elements.Pin.Text = "Keep open"
            cancelCardTimeout()
            setTier("Dormant")
            return
        end
        updateCardRows()
        setTier("Expanded")
        triggerCardTimeout()
    end))

    addConnection(elements.Pin.Activated:Connect(function()
        triggerPressAnimation()
        state.Pinned = not state.Pinned
        elements.Pin.Text = state.Pinned and "Pinned" or "Keep open"
        if state.Pinned then
            cancelCardTimeout()
        else
            triggerCardTimeout()
        end
    end))

    addConnection(elements.Open.Activated:Connect(function()
        triggerPressAnimation()
        setReaderOpen(true)
    end))

    addConnection(elements.ReaderClose.Activated:Connect(function() setReaderOpen(false) end))
    addConnection(elements.ReaderDim.Activated:Connect(function() setReaderOpen(false) end))

    addConnection(elements.Clear.Activated:Connect(function()
        triggerPressAnimation()
        triggerCardTimeout()
        logQueue = {}
        state.Events = 0
        state.Issues = 0
        updateCardRows()
        if state.ReaderOpen then
            refreshReaderRows()
        end
    end))

    addConnection(bindableEvents.AddLog.Event:Connect(function(m, k, d) pushLog(tostring(m), k, d) end))
    addConnection(bindableEvents.UpdateStatus.Event:Connect(function(m, k, d) pushLog(tostring(m), k, d) end))
    addConnection(bindableEvents.UpdateCurrentStep.Event:Connect(function(detail)
        if typeof(detail) == "string" then
            state.Detail = detail
            elements.Detail.Text = detail
        end
    end))

    addConnection(bindableEvents.UpdateRetry.Event:Connect(function(arg1, arg2)
        local retries = tonumber(arg1) or 0
        state.Retries = math.max(state.Retries, retries)
        local str = string.format("Retry %d", retries)
        if tonumber(arg2) then
            str = string.format("Retry %d in %ds", retries, tonumber(arg2))
        end
        pushLog(str, "Warning")
    end))

    addConnection(bindableEvents.UpdateRecovery.Event:Connect(function(arg1, arg2)
        local str = tostring(arg1)
        if typeof(arg2) == "string" and arg2 ~= "" then
            str = str .. " -> " .. arg2
        end
        pushLog(str, "Warning")
    end))

    addConnection(bindableEvents.CompleteSession.Event:Connect(function()
        if state.Complete then return end
        state.Complete = true
        state.SessionEnd = os.clock()
        pushLog("Session complete", "Success")
    end))

    addConnection(bindableEvents.ResetSession.Event:Connect(function()
        logQueue = {}
        priorityQueue = {}
        state.Events = 0
        state.Issues = 0
        state.Retries = 0
        state.Complete = false
        state.SessionStart = os.clock()
        state.SessionEnd = nil
        state.Pinned = false
        elements.Pin.Text = "Keep open"
        setReaderOpen(false)
        updateCardRows()
        setTier("Dormant")
        pushLog("New session", "Info")
    end))

    addConnection(bindableEvents.UpdateProgress.Event:Connect(function(val)
        if typeof(val) ~= "number" then
            state.Progress = nil
            return
        end
        local pVal = math.clamp(val, 0, 1)
        if not state.Progress then
            springs.Progress.Value = pVal
            springs.Progress.Velocity = 0
        end
        state.Progress = pVal
        springs.Progress.Target = pVal
    end))

    addConnection(bindableEvents.UpdateTheme.Event:Connect(function(col)
        if typeof(col) == "Color3" then
            accentColor = col
            applyTheme(col)
        end
    end))

    local function cleanupUI()
        if state.Destroyed then return end
        state.Destroyed = true
        state.HoldToken = state.HoldToken + 1
        for _, conn in ipairs(connections) do
            pcall(function() conn:Disconnect() end)
        end
        connections = {}
    end

    addConnection(bindableEvents.DestroyUI.Event:Connect(function()
        cleanupUI()
        screenGui:Destroy()
    end))

    addConnection(screenGui.Destroying:Connect(cleanupUI))
    addConnection(runService.RenderStepped:Connect(function() end))
    addConnection(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(updateViewportSize))

    updateViewportSize()
    updateReaderLayout()
    applyTheme(accentColor)
    setGlyph("Dot")
    updateCardRows()
    updatePips()
    setTier("Dormant", true)
    elements.TitleA.Text = "Idle"
    elements.TitleA.TextTransparency = 1

    local cam = workspace.CurrentCamera
    if cam then
        addConnection(cam:GetPropertyChangedSignal("ViewportSize"):Connect(updateViewportSize))
    end
end

uiLibrary.Start = function()
    if colorIslandGui and colorIslandGui.Parent then
        return true, nil
    end
    local ok, res = pcall(uiLibrary.Build)
    if not ok then
        return false, "ColorIsland failed to load: " .. tostring(res)
    end
    local guiParent = localPlayer:FindFirstChild("PlayerGui")
    colorIslandGui = guiParent and guiParent:FindFirstChild("ColorIslandGui")
    if not colorIslandGui then
        return false, "ColorIsland was not created"
    end
    return true, nil
end

uiLibrary.Fire = function(eventName, ...)
    if not colorIslandGui or not colorIslandGui.Parent then
        return false
    end
    local ev = colorIslandGui:FindFirstChild(eventName)
    if not ev or not ev:IsA("BindableEvent") then
        return false
    end
    return pcall(ev.Fire, ev, ...)
end

uiLibrary.Log = function(msg, kind, detail) return uiLibrary.Fire("AddLog", tostring(msg), kind, detail) end
uiLibrary.Step = function(msg) return uiLibrary.Fire("UpdateCurrentStep", tostring(msg or "")) end
uiLibrary.Progress = function(val) return uiLibrary.Fire("UpdateProgress", val) end
uiLibrary.Retry = function(r, t) return uiLibrary.Fire("UpdateRetry", r, t) end
uiLibrary.Recovery = function(m, r) return uiLibrary.Fire("UpdateRecovery", tostring(m), r) end
uiLibrary.Theme = function(col) return uiLibrary.Fire("UpdateTheme", col) end
uiLibrary.Reset = function() return uiLibrary.Fire("ResetSession") end
uiLibrary.Complete = function() return uiLibrary.Fire("CompleteSession") end
uiLibrary.Destroy = function() return uiLibrary.Fire("DestroyUI") end

local ui = uiLibrary

local function printLogStr(...)
    local pack = table.pack(...)
    for i = 1, pack.n do
        pack[i] = tostring(pack[i])
    end
    return table.concat(pack, " ", 1, pack.n)
end

local function logMessage(kind, ...)
    local str = printLogStr(...)
    print("[AutoBounty]", str)
    ui.Log(str, kind)
    return str
end

local function stepMessage(...)
    local str = printLogStr(...)
    print("[AutoBounty]", str)
    ui.Step(str)
    return str
end

local function infoMessage(...)
    local pack = table.pack(...)
    return logMessage("Info", table.unpack(pack, 1, pack.n))
end

local uiSuccess, uiErr = ui.Start()
if not uiSuccess then
    warn("[AutoBounty] status ui failed:", uiErr)
end

-- ============================================================================
-- HỆ THỐNG AUTO BOUNTY CHÍNH
-- ============================================================================
local function autoJoinTeam()
    local cfg = (type(getgenv) == "function" and getgenv() or _G).AutoBountyConfig
    local teamName = "Pirates"
    if type(cfg) == "table" and type(cfg.Team) == "string" and cfg.Team ~= "" then
        teamName = cfg.Team
    end

    if localPlayer.Team then
        infoMessage("team already", tostring(localPlayer.Team))
        return true
    end

    local remotes = replicatedStorage:WaitForChild("Remotes", 30)
    remotes = remotes and remotes:WaitForChild("CommF_", 30)
    if not remotes then
        logMessage("Error", "join team failed, no CommF_")
        return false
    end

    for i = 1, 100 do
        pcall(function()
            local chooseTeam = playerGui:FindFirstChild("Main")
            chooseTeam = chooseTeam and chooseTeam:FindFirstChild("ChooseTeam")
            chooseTeam = chooseTeam and chooseTeam:FindFirstChild("Container")
            chooseTeam = chooseTeam and chooseTeam:FindFirstChild(teamName)
            chooseTeam = chooseTeam and chooseTeam:FindFirstChild("Frame")
            chooseTeam = chooseTeam and chooseTeam:FindFirstChild("TextButton")

            if chooseTeam and type(getconnections) == "function" then
                for _, conn in pairs(getconnections(chooseTeam.Activated)) do
                    conn.Function()
                end
            end
            remotes:InvokeServer("SetTeam", teamName)
        end)

        task.wait(0.3)
        if localPlayer.Team then
            logMessage("Success", "team joined", tostring(localPlayer.Team), i)
            return true
        end
    end

    logMessage("Warning", "join team timed out, wanted", teamName)
    return false
end

autoJoinTeam()

local character = localPlayer.Character or localPlayer.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")
local humanoidRootPart = character:WaitForChild("HumanoidRootPart")

localPlayer.CharacterAdded:Connect(function(newChar)
    character = newChar
    humanoid = newChar:WaitForChild("Humanoid")
    humanoidRootPart = newChar:WaitForChild("HumanoidRootPart")
end)

-- Resolution of critical instances
local missingInstances = {}
local function resolveInstance(parent, name, timeout)
    if not parent then
        missingInstances[#missingInstances + 1] = tostring(name)
        return nil
    end
    local inst = parent:WaitForChild(name, timeout or 10)
    if not inst then
        missingInstances[#missingInstances + 1] = parent:GetFullName() .. "." .. name
    end
    return inst
end

local playerData = resolveInstance(localPlayer, "Data")
resolveInstance(playerData, "Level")
local leaderstatsBounty = resolveInstance(resolveInstance(localPlayer, "leaderstats"), "Bounty/Honor")
local remotesFolder = resolveInstance(replicatedStorage, "Remotes")
local commF = resolveInstance(remotesFolder, "CommF_")
local commE = resolveInstance(remotesFolder, "CommE")
local modulesFolder = resolveInstance(replicatedStorage, "Modules")
resolveInstance(modulesFolder, "Net")
resolveInstance(workspace, "Map")
resolveInstance(workspace, "NPCs")
resolveInstance(workspace, "Characters")
local worldOrigin = resolveInstance(workspace, "_WorldOrigin")
local safeZones = resolveInstance(worldOrigin, "SafeZones")
local currentMapAttr = workspace:GetAttribute("MAP")
local gameJobId = game.JobId

if #missingInstances > 0 then
    logMessage("Warning", "missing instances:", table.concat(missingInstances, ", "))
end

infoMessage("stage 1 - instances resolved")

-- Cấu hình mặc định nội bộ
local genvConfig = type(getgenv) == "function" and getgenv() or _G
local defaultRuntimeConfig = {
    Enabled = false,
    Team = "Pirates",
    Debug = false,
    Settings = {
        SpectateTarget = false,
        ESPTarget = true,
        CameraLock = true,
        BigHitbox = true,
        NoCooldown = true,
        Aimbot = true,
        SkipV4Player = true,
        SkipFruit = {
            "Portal-Portal", "Buddha-Buddha", "Kitsune-Kitsune",
            "Dragon-Dragon", "Pain-Pain", "Ice-Ice", "Dough-Dough",
            "T-Rex-T-Rex", "Yeti-Yeti",
        },
        LevelBand = 0.75,
        LowHealth = { Min = 4000, Max = 6000 },
        Others = { AutoAwakeningV4 = true, AutoTurnRaceV3 = true, AutoKen = true },
    },
    Weapon = {
        Melee = {
            Enabled = true,
            Delay = 0.1,
            Skills = { Z = { Enabled = true, Hold = 0 }, X = { Enabled = true, Hold = 0 }, C = { Enabled = true, Hold = 0 } },
        },
        Sword = {
            Enabled = true,
            Delay = 0.1,
            Skills = { Z = { Enabled = true, Hold = 0 }, X = { Enabled = true, Hold = 0 } },
        },
        Gun = {
            Enabled = true,
            Delay = 0.1,
            Skills = { Z = { Enabled = true, Hold = 0 }, X = { Enabled = true, Hold = 0 } },
        },
        ["Blox Fruit"] = {
            Enabled = true,
            Delay = 0.1,
            Skills = {
                Z = { Enabled = true, Hold = 0 },
                X = { Enabled = true, Hold = 0 },
                C = { Enabled = true, Hold = 0 },
                V = { Enabled = false, Hold = 0 },
                F = { Enabled = true, Hold = 0 },
            },
        },
    },
    Server = { StopAtBounty = 0, HopDelay = 5, HopCooldown = 15 },
    Webhook = { Enabled = false, Url = "" },
    Status = {
        AccentColor = Color3.fromRGB(58, 140, 255),
        AnimationSpeed = 1,
        ReduceMotion = false,
        Transparency = 0,
    },
}

local function mergeConfig(target, defaults)
    for k, v in pairs(defaults) do
        if type(v) == "table" and #v == 0 then
            if type(target[k]) ~= "table" then
                target[k] = {}
            end
            mergeConfig(target[k], v)
        elseif target[k] == nil then
            target[k] = v
        end
    end
    return target
end

local userConfig = type(genvConfig.AutoBountyConfig) == "table" and genvConfig.AutoBountyConfig or {}
mergeConfig(userConfig, defaultRuntimeConfig)
genvConfig.AutoBountyConfig = userConfig
infoMessage("stage 2 - config ready, team:", tostring(userConfig.Team))

local autoBounty = {}
local runtimeState = {
    Active = false,
    Connection = nil,
    Job = nil,
    WatcherConnections = {},
    Target = nil,
    TargetClock = 0,
    NextScanClock = 0,
    NextAttackClock = 0,
    NextHopClock = 0,
    StartBounty = 0,
    Kills = 0,
    Targets = {},
    Blacklisted = {},
    Deaths = {},
    Motion = setmetatable({}, { __mode = "k" }),
    NoClipParts = {},
    Rejects = {},
    LastReject = nil,
    LastThreat = nil,
    CombatLabel = nil,
    LastTargetHealth = 0,
    LastOwnHealth = 0,
    SafeZoneParts = {},
    SafeZoneCount = -1,
    Areas = {},
    AreaCount = -1,
    SkipFruits = {},
    SkipFruitSource = nil,
    SkipFruitCount = -1,
    Tweening = false,
    TweenNumber = 0,
    LastCFrame = nil,
    NoTargetClock = 0,
    NextRaceClock = 0,
    NextPvpClock = 0,
    NextBusoClock = 0,
    NextKenClock = 0,
    NextHeartbeat = 0,
    NextHitboxClock = 0,
    NextCombatLog = 0,
    IdleGoalY = 0,
    LastGlide = 0,
    DiveUntil = 0,
    NextDive = 0,
    Panic = false,
    Hooked = false,
    AimHits = 0,
    Hits = 0,
    MeleePatched = false,
    CooldownPatched = false,
    Global = nil,
    AttackMelee = nil,
    Controller = nil,
    AntiAfk = nil,
    Hopping = false,
    Transit = false,
    NextTransitClock = 0,
    NotifyConnection = nil,
    ESP = nil,
    ESPConnection = nil,
    EffectConnection = nil,
    CameraConnection = nil,
    NextEntranceClock = 0,
}

local prevRuntime = genvConfig.AutoBountyRuntime
if type(prevRuntime) == "table" then
    prevRuntime.Active = false
    for _, connName in ipairs({ "NotifyConnection", "ESPConnection", "EffectConnection", "CameraConnection", "AntiAfk" }) do
        pcall(function() prevRuntime[connName]:Disconnect() end)
    end
    if type(prevRuntime.ESP) == "table" then
        for _, espObj in pairs(prevRuntime.ESP) do
            pcall(function() espObj:Remove() end)
        end
    end
    infoMessage("stopped previous instance")
end

genvConfig.AutoBountyRuntime = runtimeState

local function debugPrint(...)
    if userConfig.Debug then
        print("[AutoBounty]", ...)
    end
end

-- Tables & Constants for gameplay logic
local skillKeys = { "Z", "X", "C", "V", "F" }
local weaponCategories = { "Melee", "Sword", "Gun", "Blox Fruit" }
local validMeleeTypes = { Melee = true, Sword = true, ["Demon Fruit"] = true }
local blockedRaces = { Fishman = true }
local blockedAreasMap = { ["prehistoric island"] = true, ["kitsune island"] = true }
local marineTeam = { Marines = true }
local remoteTypes = { RemoteEvent = true, LeftClickRemote = true }
local skipRejectReasons = { underwater = true, toohigh = true }

local bodyMovers = {
    BodyVelocity = true, BodyGyro = true, BodyPosition = true,
    AlignPosition = true, AlignOrientation = true, LinearVelocity = true, VectorForce = true,
}

local visualEffects = {
    ParticleEmitter = true, Trail = true, Beam = true, Smoke = true,
    Fire = true, Sparkles = true, ForceField = true, Explosion = true,
    Highlight = true, PointLight = true, SpotLight = true, SurfaceLight = true,
}

local seaPortals = ({
    Sea1 = {
        ["Sky Arena 1"] = Vector3.new(-4654, 872, -1759),
        ["Sky Arena 2"] = Vector3.new(-7894, 5547, -380),
        ["UnderWater City 1"] = Vector3.new(3876, 35, -1939),
        ["UnderWater City 2"] = Vector3.new(61163, 11, 1819),
    },
    Sea2 = {
        Mansion = Vector3.new(-288, 305, 613),
        ["Swan Room"] = Vector3.new(2284, 15, 897),
        ["Out Ship"] = Vector3.new(-6518, 83, -145),
        ["In Ship"] = Vector3.new(923, 125, 32883),
    },
    Sea3 = {
        Mansion = Vector3.new(-12550, 337, -7476),
        ["Castle On The Sea"] = Vector3.new(-5073, 314, -3152),
        ["Hydra Island"] = Vector3.new(5681, 1013, -313),
        ["Temple Of Time"] = Vector3.new(28294, 14896, 103),
    },
})[currentMapAttr]

infoMessage("sea:", tostring(currentMapAttr), "portals:", seaPortals ~= nil)

-- Submerged Island (Sea3): NPC coordinates and interaction range, config area
local submergedWorkerCFrame = CFrame.new(-16267.8, 25.4, 1373.2)   -- Submarine Worker (enter)
local submergedExitCFrame = CFrame.new(11426, -2155, 9732)         -- Submarine Transportation (leave)
local submergedNpcRange = 80

autoBounty.ToCFrame = function(arg)
    local t = typeof(arg)
    if t == "CFrame" then return arg end
    if t == "Vector3" then return CFrame.new(arg) end
    if t == "Instance" then
        if arg:IsA("BasePart") then return arg.CFrame end
        if arg:IsA("Model") then return arg:GetPivot() end
    end
    return nil
end

autoBounty.GetAliveParts = function(char)
    if not char or not char.Parent then return nil end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return nil end
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return nil end
    return hum, root
end

autoBounty.IsAlive = function(char)
    return autoBounty.GetAliveParts(char) ~= nil
end

autoBounty.GetBounty = function()
    return leaderstatsBounty and leaderstatsBounty.Value or 0
end

autoBounty.GetLevel = function(playerObj, customData)
    local d = customData or playerObj and playerObj:FindFirstChild("Data")
    d = d and d:FindFirstChild("Level")
    if not d then return 0 end
    return tonumber(d.Value) or 0
end

autoBounty.InLevelBand = function(targetLevel)
    local band = userConfig.Settings.LevelBand
    if type(band) ~= "number" or band <= 0 or band >= 1 then return true end
    local myLevel = autoBounty.GetLevel(localPlayer, playerData)
    if myLevel <= 0 or targetLevel <= 0 then return true end
    return targetLevel >= myLevel * band and targetLevel <= myLevel / band
end

autoBounty.GetSafeZoneParts = function()
    local parts = runtimeState.SafeZoneParts
    if not safeZones then return parts end
    local children = safeZones:GetChildren()

    if #children ~= runtimeState.SafeZoneCount then
        table.clear(parts)
        for i = 1, #children do
            local v = children[i]
            if v:IsA("BasePart") then
                parts[#parts + 1] = v
            elseif v:IsA("Model") then
                local primary = v.PrimaryPart or v:FindFirstChildWhichIsA("BasePart")
                if primary then parts[#parts + 1] = primary end
            end
        end
        runtimeState.SafeZoneCount = #children
        infoMessage("safe zones:", #parts)
    end
    return parts
end

autoBounty.InSafeZone = function(pos)
    local parts = autoBounty.GetSafeZoneParts()
    for i = 1, #parts do
        local part = parts[i]
        if part.Parent then
            local rel = part.CFrame:PointToObjectSpace(pos)
            local sz = part.Size
            local limitX = sz.X * 0.5 + 50
            if math.abs(rel.X) <= limitX then
                local limitZ = sz.Z * 0.5 + 50
                if math.abs(rel.Z) <= limitZ then
                    local limitY = sz.Y * 0.5 + 50
                    if math.abs(rel.Y) <= limitY then
                        return true
                    end
                end
            end
        end
    end
    return false
end

autoBounty.GetAreas = function()
    local areas = runtimeState.Areas
    local locations = worldOrigin and worldOrigin:FindFirstChild("Locations")
    if not locations then return areas end
    local children = locations:GetChildren()

    if #children ~= runtimeState.AreaCount then
        table.clear(areas)
        for i = 1, #children do
            local part = children[i]
            local mesh = part:FindFirstChild("Mesh")
            if mesh and part:IsA("BasePart") then
                local scaleX = mesh.Scale.X
                areas[#areas + 1] = { Name = part.Name, Position = part.Position, RadiusSquared = scaleX * scaleX }
            end
        end
        runtimeState.AreaCount = #children
        infoMessage("areas:", #areas)
    end
    return areas
end

autoBounty.InArea = function(pos)
    local areas = autoBounty.GetAreas()
    for i = 1, #areas do
        local area = areas[i]
        local diff = area.Position - pos
        if diff.X * diff.X + diff.Y * diff.Y + diff.Z * diff.Z <= area.RadiusSquared then
            return area.Name
        end
    end
    return nil
end

autoBounty.IsBlockedArea = function(name)
    if not name then return false end
    local lowerName = string.lower(name)
    return blockedAreasMap[lowerName] == true or string.find(lowerName, "trial") ~= nil
end

-- strict: Locations entry name contains "Submerged". loose (own position only): also Sea3 and Y <= -500.
autoBounty.InSubmerged = function(pos, loose)
    local area = autoBounty.InArea(pos)
    if area and string.find(string.lower(area), "submerged", 1, true) then return true end
    return loose == true and currentMapAttr == "Sea3" and pos.Y <= -500
end

autoBounty.GetSkipFruits = function()
    local skipFruitList = userConfig.Settings.SkipFruit
    if type(skipFruitList) ~= "table" then return nil end

    if runtimeState.SkipFruitSource ~= skipFruitList or #skipFruitList ~= runtimeState.SkipFruitCount then
        table.clear(runtimeState.SkipFruits)
        for i = 1, #skipFruitList do
            runtimeState.SkipFruits[skipFruitList[i]] = true
        end
        runtimeState.SkipFruitSource = skipFruitList
        runtimeState.SkipFruitCount = #skipFruitList
    end
    return runtimeState.SkipFruits
end

autoBounty.GetFruitName = function(playerObj, charObj, customData)
    local d = customData or playerObj:FindFirstChild("Data")
    d = d and d:FindFirstChild("DevilFruit")
    if d and d.Value ~= "" then return d.Value end
    local backpack = playerObj:FindFirstChild("Backpack")
    if backpack then
        for _, tool in ipairs(backpack:GetChildren()) do
            if tool:IsA("Tool") and tool.ToolTip == "Blox Fruit" then
                return tool.Name
            end
        end
    end
    return nil
end

autoBounty.HasThreatNearby = function(pos, ignorePlayer)
    local skipFruits = autoBounty.GetSkipFruits()
    if not skipFruits then return false end
    local allPlayers = players:GetPlayers()

    for i = 1, #allPlayers do
        local p = allPlayers[i]
        if p ~= localPlayer and p ~= ignorePlayer then
            local char = p.Character
            local hum, root = autoBounty.GetAliveParts(char)
            if hum then
                local distVec = root.Position - pos
                if distVec.X * distVec.X + distVec.Y * distVec.Y + distVec.Z * distVec.Z <= 90000 then
                    local fruitName = autoBounty.GetFruitName(p, char)
                    if fruitName and skipFruits[fruitName] then
                        return true, p.Name, fruitName
                    end
                end
            end
        end
    end
    return false
end

autoBounty.HasBodyMover = function(char)
    local parts = { char:FindFirstChild("HumanoidRootPart"), char:FindFirstChild("Head"), char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso") }
    for i = 1, #parts do
        local part = parts[i]
        if part then
            for _, child in ipairs(part:GetChildren()) do
                if bodyMovers[child.ClassName] then
                    return true, child.ClassName
                end
            end
        end
    end
    return false
end

autoBounty.TrackMotion = function(playerObj, rootPart)
    local motion = runtimeState.Motion[playerObj]
    local now = os.clock()
    if not motion then
        local dataObj = { Position = rootPart.Position, Clock = now, Score = 0 }
        runtimeState.Motion[playerObj] = dataObj
        return dataObj
    end

    local timeDiff = now - motion.Clock
    if timeDiff < 0.25 then return motion end
    local speed = (rootPart.Position - motion.Position).Magnitude / timeDiff

    if speed >= 70 and (rootPart.AssemblyLinearVelocity or rootPart.Velocity).Magnitude <= speed * 0.35 then
        motion.Score = math.min(motion.Score + 1, 8)
    else
        motion.Score = math.max(motion.Score - 1, 0)
    end

    motion.Position = rootPart.Position
    motion.Clock = now
    return motion
end

autoBounty.IsLikelyBot = function(playerObj, char, rootPart)
    local hasMover, moverName = autoBounty.HasBodyMover(char)
    if hasMover then return true, moverName end
    if 4 <= autoBounty.TrackMotion(playerObj, rootPart).Score then
        return true, "teleporting"
    end
    return false
end

autoBounty.GetTeamName = function()
    if localPlayer.Team then return localPlayer.Team.Name end
    return userConfig.Team
end

autoBounty.HasItem = function(itemName)
    local backpack = localPlayer:FindFirstChild("Backpack")
    if backpack and backpack:FindFirstChild(itemName) then return true end
    return character ~= nil and character:FindFirstChild(itemName) ~= nil
end

autoBounty.GetPortal = function(targetPos)
    if not seaPortals then return nil end
    if currentMapAttr == "Sea3" and not autoBounty.HasItem("Valkyrie Helm") then return nil end
    local _, root = autoBounty.GetAliveParts(character)
    if not root then return nil end

    local bestDist = math.huge
    local bestPortal = nil
    for _, portalPos in pairs(seaPortals) do
        local dist = (portalPos - targetPos).Magnitude
        if dist <= bestDist then
            bestDist = dist
            bestPortal = portalPos
        end
    end

    if bestPortal and bestDist + 250 <= (targetPos - root.Position).Magnitude then
        return bestPortal
    end
    return nil
end

autoBounty.GetCombatLabel = function()
    local label = runtimeState.CombatLabel
    if label and label.Parent then return label end
    local main = playerGui:FindFirstChild("Main")
    if not main then return nil end
    local found = main:FindFirstChild("BottomHUDList")
    found = found and found:FindFirstChild("InCombat") or main:FindFirstChild("InCombat") or main:FindFirstChild("InCombat", true)
    runtimeState.CombatLabel = found
    if found then infoMessage("combat label:", found:GetFullName()) end
    return found
end

autoBounty.IsFighting = function()
    local label = autoBounty.GetCombatLabel()
    return label ~= nil and label.Visible and label.Text:lower():find("risk!")
end

autoBounty.InCombat = function()
    return autoBounty.IsFighting()
end

autoBounty.RequestEntrance = function(portalPos)
    if not commF or os.clock() - runtimeState.NextEntranceClock < 1 then return false end
    if autoBounty.InCombat() then return false end
    runtimeState.NextEntranceClock = os.clock()
    logMessage("Travel", "entrance", math.floor(portalPos.X), math.floor(portalPos.Z))
    pcall(function() commF:InvokeServer("requestEntrance", portalPos) end)
    return true
end

autoBounty.BlacklistTarget = function(playerObj, reason, duration)
    if not playerObj then return false end
    runtimeState.Blacklisted[playerObj] = duration == math.huge and math.huge or (os.clock() + (duration or 45))
    runtimeState.Deaths[playerObj] = nil
    if runtimeState.Target == playerObj then runtimeState.Target = nil end
    logMessage("Warning", "skip", playerObj.Name, "reason:", reason or "unknown")
    return true
end

autoBounty.ClearBlacklist = function()
    local cleared = 0
    for k, v in pairs(runtimeState.Blacklisted) do
        if v ~= math.huge then
            runtimeState.Blacklisted[k] = nil
            cleared = cleared + 1
        end
    end
    return cleared
end

autoBounty.Reject = function(reason)
    runtimeState.Rejects[reason] = (runtimeState.Rejects[reason] or 0) + 1
    runtimeState.LastReject = reason
    return nil
end

autoBounty.FormatRejects = function()
    local list = {}
    for k, count in pairs(runtimeState.Rejects) do
        list[#list + 1] = k .. "=" .. count
    end
    if #list == 0 then return "none" end
    table.sort(list)
    return table.concat(list, " ")
end

autoBounty.IsValidTarget = function(playerObj, myPos, maxDistSq, myTeamName)
    if playerObj == localPlayer or not playerObj.Parent then return nil end
    local blTime = runtimeState.Blacklisted[playerObj]
    if blTime then
        if os.clock() < blTime then return autoBounty.Reject("blacklist") end
        runtimeState.Blacklisted[playerObj] = nil
    end

    if playerObj:GetAttribute("PvpDisabled") then return autoBounty.Reject("pvpdisabled") end
    if playerObj:GetAttribute("IslandRaiding") then return autoBounty.Reject("raiding") end
    if myTeamName and marineTeam[myTeamName] and playerObj.Team and playerObj.Team.Name == myTeamName then
        return autoBounty.Reject("sameteam")
    end

    local char = playerObj.Character
    local hum, root = autoBounty.GetAliveParts(char)
    if not hum then return autoBounty.Reject("dead") end
    if hum.Sit then return autoBounty.Reject("sitting") end

    local targetSub = autoBounty.InSubmerged(root.Position)
    if root.Position.Y <= -500 and not targetSub then
        autoBounty.BlacklistTarget(playerObj, "underwater")
        return autoBounty.Reject("underwater")
    end
    if root.Position.Y >= 13000 then
        autoBounty.BlacklistTarget(playerObj, "too high")
        return autoBounty.Reject("toohigh")
    end

    local diff = root.Position - myPos
    local distSq = diff.X * diff.X + diff.Y * diff.Y + diff.Z * diff.Z
    if autoBounty.InSubmerged(myPos, true) ~= targetSub then
        distSq = maxDistSq
    elseif maxDistSq < distSq then
        return autoBounty.Reject("range")
    end

    local settings = userConfig.Settings
    local raceTransformed = char:FindFirstChild("RaceTransformed")
    if settings.SkipV4Player and raceTransformed and raceTransformed.Value then
        return autoBounty.Reject("v4")
    end

    local d = playerObj:FindFirstChild("Data")
    local race = d and d:FindFirstChild("Race")
    if race and blockedRaces[race.Value] then return autoBounty.Reject("race") end

    if not autoBounty.InLevelBand(autoBounty.GetLevel(playerObj, d)) then return autoBounty.Reject("level") end

    local skipFruits = autoBounty.GetSkipFruits()
    if skipFruits then
        local fName = autoBounty.GetFruitName(playerObj, char, d)
        if fName and skipFruits[fName] then return autoBounty.Reject("fruit") end
    end

    if autoBounty.InSafeZone(root.Position) then return autoBounty.Reject("safezone") end
    local area = autoBounty.InArea(root.Position)
    if autoBounty.IsBlockedArea(area) then return autoBounty.Reject("area") end

    local hasThreat, tName, tFruit = autoBounty.HasThreatNearby(root.Position, playerObj)
    if hasThreat then
        runtimeState.LastThreat = tName .. " " .. tFruit
        return autoBounty.Reject("threat")
    end

    return hum, root, distSq
end

autoBounty.GetTargets = function(maxDist)
    local targets = runtimeState.Targets
    table.clear(targets)
    local _, root = autoBounty.GetAliveParts(character)
    if not root then return targets end
    local myPos = root.Position
    maxDist = maxDist or 15000
    local maxDistSq = maxDist * maxDist
    local myTeam = autoBounty.GetTeamName()
    local allPlayers = players:GetPlayers()

    for i = 1, #allPlayers do
        local p = allPlayers[i]
        local hum, r, dSq = autoBounty.IsValidTarget(p, myPos, maxDistSq, myTeam)
        if hum then
            targets[#targets + 1] = {
                Player = p,
                Character = p.Character,
                Humanoid = hum,
                Root = r,
                Distance = math.sqrt(dSq),
            }
        end
    end

    table.sort(targets, function(a, b) return a.Distance < b.Distance end)
    return targets
end

autoBounty.GetTarget = function(maxDist)
    local _, root = autoBounty.GetAliveParts(character)
    if not root then
        runtimeState.Target = nil
        return nil
    end
    local myPos = root.Position
    maxDist = maxDist or 15000
    local maxDistSq = maxDist * maxDist
    local myTeam = autoBounty.GetTeamName()
    local target = runtimeState.Target

    if target then
        runtimeState.LastReject = nil
        local hum, r = autoBounty.IsValidTarget(target, myPos, maxDistSq, myTeam)
        if hum then return target, r, hum end

        local lastRej = runtimeState.LastReject or "unknown"
        if lastRej == "dead" then
            local deaths = (runtimeState.Deaths[target] or 0) + 1
            runtimeState.Deaths[target] = deaths
            if 5 <= deaths then
                autoBounty.BlacklistTarget(target, "died " .. deaths .. "x")
            else
                logMessage("Waiting", "skip", target.Name, "reason: dead", deaths .. "/5")
            end
        elseif lastRej == "threat" then
            logMessage("Warning", "skip", target.Name, "reason: threat", runtimeState.LastThreat or "?")
        elseif not skipRejectReasons[lastRej] then
            logMessage("Warning", "skip", target.Name, "reason:", lastRej)
        end
        runtimeState.Target = nil
    end

    table.clear(runtimeState.Rejects)
    local allPlayers = players:GetPlayers()
    local bestDistSq = math.huge
    local bestPlayer, bestRoot, bestHum = nil, nil, nil

    for i = 1, #allPlayers do
        local p = allPlayers[i]
        local hum, r, dSq = autoBounty.IsValidTarget(p, myPos, maxDistSq, myTeam)
        if hum and dSq < bestDistSq then
            bestDistSq = dSq
            bestPlayer = p
            bestRoot = r
            bestHum = hum
        end
    end

    runtimeState.Target = bestPlayer
    runtimeState.TargetClock = os.clock()

    if bestPlayer then
        local isBot, botReason = autoBounty.IsLikelyBot(bestPlayer, bestPlayer.Character, bestRoot)
        runtimeState.LastTargetHealth = bestHum.Health
        runtimeState.LastOwnHealth = 0
        logMessage("Combat", "new target", bestPlayer.Name, "lv" .. autoBounty.GetLevel(bestPlayer), math.floor(math.sqrt(bestDistSq)) .. " studs", isBot and "bot? " .. botReason or "")
    end

    return bestPlayer, bestRoot, bestHum
end

autoBounty.NoStun = function()
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then return false end
    for _, child in ipairs(root:GetChildren()) do
        if child.Name == "BodyGyro" or child.Name == "BodyPosition" then
            child:Destroy()
        end
    end
    return true
end

autoBounty.UseNoClip = function()
    if not character then return false end
    local parts = runtimeState.NoClipParts
    if #parts > 0 then return true end
    for _, desc in ipairs(character:GetDescendants()) do
        if desc:IsA("BasePart") and desc.CanCollide then
            desc.CanCollide = false
            parts[#parts + 1] = desc
        end
    end
    return true
end

autoBounty.AddBodyVelocity = function(enabled)
    local hum, root = autoBounty.GetAliveParts(character)
    if not hum then return false end
    local head = character:FindFirstChild("Head") or root

    if enabled then
        if hum.Sit then hum.Sit = false end
        if not head:FindFirstChild("BodyVelocity") then
            local bv = Instance.new("BodyVelocity")
            bv.Name = "BodyVelocity"
            bv.MaxForce = Vector3.new(40000, 40000, 40000)
            bv.Velocity = Vector3.zero
            bv.P = 15000
            bv.Parent = head
        end
        return true
    end

    local bv = head:FindFirstChild("BodyVelocity")
    if bv then bv:Destroy() end

    local parts = runtimeState.NoClipParts
    for i = #parts, 1, -1 do
        local p = parts[i]
        if p and p.Parent then p.CanCollide = true end
        parts[i] = nil
    end
    return true
end

autoBounty.PrepareCharacter = function()
    autoBounty.AddBodyVelocity(true)
    autoBounty.UseNoClip()
    return true
end

autoBounty.StopTween = function()
    runtimeState.Tweening = false
    runtimeState.TweenNumber = runtimeState.TweenNumber + 1
    runtimeState.LastCFrame = nil
end

autoBounty.Tweento = function(targetCFrame, speed)
    local cf = autoBounty.ToCFrame(targetCFrame)
    if not cf then return false end
    local hum, root = autoBounty.GetAliveParts(character)
    if not hum then
        runtimeState.Tweening = false
        return false
    end

    local lastCf = runtimeState.LastCFrame
    if runtimeState.Tweening and lastCf and (lastCf.Position - cf.Position).Magnitude <= 10 then
        return true
    end

    local dist = (cf.Position - root.Position).Magnitude
    if dist <= 0 then return true end

    autoBounty.NoStun()
    autoBounty.PrepareCharacter()
    runtimeState.TweenNumber = runtimeState.TweenNumber + 1
    runtimeState.LastCFrame = cf
    runtimeState.Tweening = true
    local tweenNum = runtimeState.TweenNumber
    local startCf = root.CFrame
    local spd = speed or 300
    local elapsed = 0

    task.spawn(function()
        while runtimeState.Tweening and runtimeState.TweenNumber == tweenNum and elapsed < dist and root.Parent and hum.Health > 0 do
            elapsed = elapsed + spd * task.wait()
            root.CFrame = startCf:Lerp(cf, math.clamp(elapsed / dist, 0, 1))
        end
        if runtimeState.TweenNumber == tweenNum then
            runtimeState.Tweening = false
            runtimeState.LastCFrame = nil
        end
    end)
    return true
end

autoBounty.TransitSubmerged = function(goingIn)
    if runtimeState.Transit then return true end
    if os.clock() < runtimeState.NextTransitClock then return false end
    runtimeState.Transit = true
    runtimeState.NextTransitClock = os.clock() + 8
    autoBounty.StopTween()
    logMessage("Travel", goingIn and "entering Submerged Island" or "leaving Submerged Island")

    task.spawn(function()
        pcall(function()
            local netFolder = modulesFolder and modulesFolder:FindFirstChild("Net")
            local remote = netFolder and netFolder:WaitForChild(goingIn and "RF/SubmarineWorkerSpeak" or "RF/SubmarineTransportation", 3)
            if not remote then
                logMessage("Error", "submarine remote missing")
                return
            end
            task.wait(1)
            if goingIn then
                remote:InvokeServer("TravelToSubmergedIsland")
            else
                remote:InvokeServer("InitiateTeleport", "Tiki Outpost")
            end

            local deadline = os.clock() + 10
            while os.clock() < deadline do
                task.wait(0.25)
                local _, r = autoBounty.GetAliveParts(character)
                if not r then break end
                if autoBounty.InSubmerged(r.Position, true) == goingIn then
                    logMessage("Travel", goingIn and "inside Submerged Island" or "left Submerged Island")
                    break
                end
            end
        end)
        runtimeState.Transit = false
        runtimeState.TargetClock = os.clock()
    end)
    return true
end

autoBounty.Travel = function(targetPos, speed)
    if runtimeState.Transit then return true end
    local cf = autoBounty.ToCFrame(targetPos)
    if not cf then return false end
    local _, root = autoBounty.GetAliveParts(character)
    if not root then return false end

    local pos = cf.Position

    if currentMapAttr == "Sea3" then
        local posSub = autoBounty.InSubmerged(pos)
        if autoBounty.InSubmerged(root.Position, true) ~= posSub then
            local npcCf = posSub and submergedWorkerCFrame or submergedExitCFrame
            if (npcCf.Position - root.Position).Magnitude <= submergedNpcRange then
                return autoBounty.TransitSubmerged(posSub)
            end
            return autoBounty.Tweento(npcCf, speed)
        end
    end

    local dist = (pos - root.Position).Magnitude
    if dist <= 25 then
        autoBounty.StopTween()
        root.CFrame = cf
        return true
    end

    local portal = autoBounty.GetPortal(pos)
    if portal then
        autoBounty.RequestEntrance(portal)
        return true
    end

    return autoBounty.Tweento(cf, speed)
end

autoBounty.GetWeaponName = function(category)
    local backpack = localPlayer:FindFirstChild("Backpack")
    if backpack then
        for _, tool in ipairs(backpack:GetChildren()) do
            if tool:IsA("Tool") and tool.ToolTip == category then
                return tool.Name
            end
        end
    end
    if character then
        local equipped = character:FindFirstChildOfClass("Tool")
        if equipped and equipped.ToolTip == category then return equipped.Name end
    end
    return nil
end

autoBounty.EquipWeapon = function(category)
    local weaponName = autoBounty.GetWeaponName(category)
    if not weaponName then return false end
    if character and character:FindFirstChild(weaponName) then return true end

    local backpack = localPlayer:FindFirstChild("Backpack")
    backpack = backpack and backpack:FindFirstChild(weaponName)
    if backpack and humanoid then
        humanoid:EquipTool(backpack)
        return true
    end
    return false
end

autoBounty.GetSkill = function(category)
    local catConfig = userConfig.Weapon[category]
    if not catConfig or not catConfig.Enabled then return nil end
    local weaponName = autoBounty.GetWeaponName(category)
    if not weaponName then return nil end

    local mainSkills = playerGui:FindFirstChild("Main")
    mainSkills = mainSkills and mainSkills:FindFirstChild("Skills")
    mainSkills = mainSkills and mainSkills:FindFirstChild(weaponName)

    for i = 1, #skillKeys do
        local key = skillKeys[i]
        local skillCfg = catConfig.Skills[key]
        if skillCfg and skillCfg.Enabled then
            if not mainSkills then return key, skillCfg.Hold or 0, false end
            local skillFrame = mainSkills:FindFirstChild(key)
            local cooldown = skillFrame and skillFrame:FindFirstChild("Cooldown")
            local title = skillFrame and skillFrame:FindFirstChild("Title")
            if cooldown and title and cooldown.AbsoluteSize.X <= 5 and title.TextColor3 == Color3.fromRGB(255, 255, 255) then
                return key, skillCfg.Hold or 0, true
            end
        end
    end
    return nil
end

autoBounty.GetReadyWeapon = function()
    for i = 1, #weaponCategories do
        local cat = weaponCategories[i]
        local key, hold, ready = autoBounty.GetSkill(cat)
        if key then return cat, key, hold, ready end
    end
    return nil
end

autoBounty.SendKey = function(key, holdTime)
    if not key then return false end
    if type(set_thread_identity) == "function" then
        pcall(set_thread_identity, 8)
    end
    task.spawn(function()
        virtualInputManager:SendKeyEvent(true, key, false, game)
        if holdTime and holdTime > 0 then
            task.wait(holdTime)
        else
            task.wait()
        end
        virtualInputManager:SendKeyEvent(false, key, false, game)
    end)
    return true
end

autoBounty.Notify = function(title, text)
    debugPrint(title, text)
    ui.Log(text, "Info")
    pcall(function()
        starterGui:SetCore("SendNotification", { Title = title, Text = text, Duration = 4 })
    end)
end

autoBounty.CheckNotify = function(keyword)
    local notifs = playerGui:FindFirstChild("Notifications")
    if not notifs then return nil end
    local kw = string.lower(keyword)
    for _, child in ipairs(notifs:GetChildren()) do
        if child:IsA("TextLabel") and child.Text and string.find(string.lower(child.Text), kw) then
            return child
        end
    end
    return nil
end

autoBounty.FindPlayerByName = function(name)
    if not name or name == "" then return nil end
    for _, p in ipairs(players:GetPlayers()) do
        if p.Name == name then return p end
    end
    return nil
end

autoBounty.ReadNotification = function(notifLabel)
    if not notifLabel:IsA("TextLabel") or not notifLabel.Text or notifLabel.Text == "" then return false end
    local text = notifLabel.Text
    local killer = string.match(text, "from killing%s+([%w_]+)")

    if killer then
        runtimeState.Kills = runtimeState.Kills + 1
        logMessage("Success", "killed", killer, "total:", runtimeState.Kills)
        autoBounty.UpdateProgress()
        autoBounty.SendWebhook(autoBounty.FindPlayerByName(killer))
        local target = runtimeState.Target
        if target and target.Name == killer then
            runtimeState.Target = nil
            autoBounty.StopTween()
        end
        return true
    end

    local victim = string.match(text, "from dying to%s+([%w_]+)")
    if victim then
        local pObj = autoBounty.FindPlayerByName(victim)
        logMessage("Error", "died to", victim)
        if pObj then autoBounty.BlacklistTarget(pObj, "killed me", 600) end
        autoBounty.StopTween()
        return true
    end
    return false
end

autoBounty.WatchNotifications = function()
    if runtimeState.NotifyConnection then return false end
    local notifs = playerGui:FindFirstChild("Notifications")
    if not notifs then return false end

    runtimeState.NotifyConnection = notifs.ChildAdded:Connect(function(child)
        task.defer(function() pcall(autoBounty.ReadNotification, child) end)
    end)
    infoMessage("watching notifications")
    return true
end

autoBounty.IsHudVisible = function(hudName)
    local main = playerGui:FindFirstChild("Main")
    local hud = main and main:FindFirstChild("BottomHUDList")
    hud = hud and hud:FindFirstChild(hudName) or main and main:FindFirstChild(hudName)
    return hud ~= nil and hud.Visible
end

autoBounty.FireRemote = function(...)
    if not commF then return false end
    local pack = table.pack(...)
    task.spawn(function()
        pcall(function() commF:InvokeServer(table.unpack(pack, 1, pack.n)) end)
    end)
    return true
end

autoBounty.EnablePvp = function()
    if os.clock() - runtimeState.NextPvpClock < 3 then return false end
    if not autoBounty.IsHudVisible("PvpDisabled") then return false end
    runtimeState.NextPvpClock = os.clock()
    return autoBounty.FireRemote("EnablePvp")
end

autoBounty.EnableBuso = function()
    if os.clock() - runtimeState.NextBusoClock < 5 then return false end
    if not character or character:FindFirstChild("HasBuso") then return false end
    runtimeState.NextBusoClock = os.clock()
    return autoBounty.FireRemote("Buso")
end

autoBounty.RequireModule = function(mod)
    if not mod or not mod:IsA("ModuleScript") then return nil end
    local ok, res = pcall(require, mod)
    return ok and res or nil
end

autoBounty.GetObservation = function()
    local global = runtimeState.Global
    if not global then
        global = autoBounty.RequireModule(replicatedStorage:FindFirstChild("Global"))
        if type(global) ~= "table" then return nil end
        runtimeState.Global = global
    end
    local om = global.OM
    if type(om) ~= "table" then return nil end
    return om
end

autoBounty.IsKenActive = function()
    local om = autoBounty.GetObservation()
    if om then return om.active == true end
    local events = replicatedStorage:FindFirstChild("Events")
    local checkKen = events and events:FindFirstChild("IsObservationActive")
    if not checkKen then return false end
    local ok, res = pcall(function() return checkKen:Invoke() end)
    return ok and res == true
end

autoBounty.ActiveKen = function()
    local others = userConfig.Settings.Others
    if not others or not others.AutoKen or not commE then return false end
    if os.clock() - runtimeState.NextKenClock < 0.5 then return false end
    if not character or character:FindFirstChild("KenDisabled") then return false end
    if not autoBounty.GetAliveParts(character) then return false end

    local ok, res = pcall(function() return character:HasTag("Ken") end)
    if ok and not res then return false end
    if autoBounty.IsKenActive() then return false end

    local om = autoBounty.GetObservation()
    if not om then return false end
    runtimeState.NextKenClock = os.clock()

    pcall(function()
        om:setActive(true)
        local visionRadius = localPlayer:FindFirstChild("VisionRadius")
        if visionRadius then om.radius = visionRadius.Value end
        commE:FireServer("Ken", true)
    end)
    return true
end

autoBounty.TurnRace = function()
    local others = userConfig.Settings.Others
    if not others or not character then return false end

    if others.AutoAwakeningV4 then
        local energy = character:FindFirstChild("RaceEnergy")
        local transformed = character:FindFirstChild("RaceTransformed")
        if energy and transformed and energy.Value >= 1 and not transformed.Value then
            task.spawn(function()
                pcall(function()
                    local bp = localPlayer:FindFirstChild("Backpack")
                    bp = bp and bp:FindFirstChild("Awakening")
                    if bp and bp:FindFirstChild("RemoteFunction") then
                        bp.RemoteFunction:InvokeServer(true)
                    end
                end)
            end)
        end
    end

    local autoTurnV3 = others.AutoTurnRaceV3 and commE
    if autoTurnV3 then
        if os.clock() - runtimeState.NextRaceClock >= 1 then
            runtimeState.NextRaceClock = os.clock()
            pcall(function() commE:FireServer("ActivateAbility") end)
        end
    end
    return true
end

autoBounty.SetTeam = function()
    local team = userConfig.Team
    if not team or team == "" then return true end
    if localPlayer.Team and localPlayer.Team.Name == team then return true end

    for i = 1, 10 do
        pcall(function()
            local chooseTeam = playerGui:FindFirstChild("Main")
            chooseTeam = chooseTeam and chooseTeam:FindFirstChild("ChooseTeam")
            chooseTeam = chooseTeam and chooseTeam:FindFirstChild("Container")
            chooseTeam = chooseTeam and chooseTeam:FindFirstChild(team)
            chooseTeam = chooseTeam and chooseTeam:FindFirstChild("Frame")
            chooseTeam = chooseTeam and chooseTeam:FindFirstChild("TextButton")

            if chooseTeam and type(getconnections) == "function" then
                for _, conn in pairs(getconnections(chooseTeam.Activated)) do
                    conn.Function()
                end
            else
                commF:InvokeServer("SetTeam", team)
            end
        end)
        task.wait(0.3)
        if localPlayer.Team and localPlayer.Team.Name == team then
            logMessage("Success", "team set", team, i)
            return true
        end
    end
    logMessage("Warning", "team not set, current:", tostring(localPlayer.Team))
    return false
end

autoBounty.UpdateCamera = function(camSubject)
    if not userConfig.Settings.SpectateTarget then
        if currentCamera.CameraSubject ~= humanoid and humanoid then
            currentCamera.CameraSubject = humanoid
        end
        return false
    end
    if camSubject == nil then
        if currentCamera.CameraSubject ~= humanoid and humanoid then
            currentCamera.CameraSubject = humanoid
            return true
        end
    end
    camSubject = camSubject and camSubject:FindFirstChildOfClass("Humanoid")
    if camSubject and currentCamera.CameraSubject ~= camSubject then
        currentCamera.CameraSubject = camSubject
        return true
    end
    return true
end

autoBounty.HandlePanic = function()
    local lowHealthCfg = userConfig.Settings.LowHealth
    local hum = autoBounty.GetAliveParts(character)
    if type(lowHealthCfg) ~= "table" or not hum then
        runtimeState.Panic = false
        return false
    end

    local maxHp = hum.MaxHealth
    local hp = hum.Health
    local minHp = math.min(lowHealthCfg.Min or 0, maxHp * 0.25)
    local maxHpLimit = math.min(lowHealthCfg.Max or 0, maxHp * 0.9)

    if runtimeState.Panic then
        if hp >= maxHpLimit then
            runtimeState.Panic = false
            logMessage("Success", "panic off", math.floor(hp), "/", math.floor(maxHpLimit))
            return false
        end
    else
        if not (hp < minHp) then return false end
        runtimeState.Panic = true
        logMessage("Warning", "panic on", math.floor(hp), "/", math.floor(minHp))
    end

    autoBounty.StopTween()
    autoBounty.PrepareCharacter()
    local target = runtimeState.Target
    local _, targetRoot = autoBounty.GetAliveParts(target and target.Character)
    local _, myRoot = autoBounty.GetAliveParts(character)
    local pos = targetRoot and targetRoot.Position or myRoot.Position
    myRoot.CFrame = CFrame.new(pos.X, pos.Y + 3636, pos.Z)
    return true
end

autoBounty.BigHitbox = function()
    if not userConfig.Settings.BigHitbox then return false end
    if os.clock() - runtimeState.NextHitboxClock < 2 then return false end
    runtimeState.NextHitboxClock = os.clock()
    return autoBounty.PatchMeleeData()
end

autoBounty.PatchMeleeData = function()
    if runtimeState.MeleePatched then return true end
    local weaponData = autoBounty.RequireModule(modulesFolder and modulesFolder:FindFirstChild("WeaponData"))
    if type(weaponData) ~= "table" then return false end

    local patchedCount = 0
    for _, dat in pairs(weaponData) do
        if type(dat) == "table" and validMeleeTypes[dat.WeaponType] then
            pcall(function()
                dat.HitboxMagnitude = 45
                dat.ValidateFrontHits = false
            end)
            patchedCount = patchedCount + 1
        end
    end

    if patchedCount == 0 then return false end
    local combatUtil = autoBounty.RequireModule(modulesFolder and modulesFolder:FindFirstChild("CombatUtil"))
    if type(combatUtil) == "table" and type(combatUtil.CanCharacterMeleeAoe) == "function" then
        pcall(function()
            combatUtil.CanCharacterMeleeAoe = function() return 100 end
        end)
    end

    runtimeState.MeleePatched = true
    infoMessage("melee patched", patchedCount)
    return true
end

autoBounty.ReplaceMethod = function(tbl, key, replacementFunc)
    if type(tbl) ~= "table" or type(tbl[key]) ~= "function" then return false end
    local original = tbl[key]
    return pcall(function() tbl[key] = replacementFunc(original) end)
end

autoBounty.PatchCooldown = function()
    if runtimeState.CooldownPatched then return true end
    local combatUtil = autoBounty.RequireModule(modulesFolder and modulesFolder:FindFirstChild("CombatUtil"))
    if type(combatUtil) ~= "table" then return false end

    autoBounty.ReplaceMethod(combatUtil, "CanAttack", function(orig)
        return function(a, b, c)
            if b == character then return true end
            return orig(a, b, c)
        end
    end)

    autoBounty.ReplaceMethod(combatUtil, "GetComboPaddingTime", function()
        return function() return 0 end
    end)

    autoBounty.ReplaceMethod(combatUtil, "GetAttackCancelMultiplier", function()
        return function() return 0.01 end
    end)

    runtimeState.CooldownPatched = true
    infoMessage("cooldown patched")
    return true
end

autoBounty.ReleaseAttackLock = function()
    local getup = getupvalues or debug and debug.getupvalues
    local setup = setupvalue or debug and debug.setupvalue
    if type(getup) ~= "function" or type(setup) ~= "function" then return false end
    local attackMelee = autoBounty.GetAttackMelee()
    if not attackMelee then return false end

    local ok, upvalues = pcall(getup, attackMelee)
    if not ok or type(upvalues) ~= "table" then return false end

    for k, v in pairs(upvalues) do
        if v == true then
            pcall(setup, attackMelee, k, false)
        elseif v == 0.8 then
            pcall(setup, attackMelee, k, 0.01)
        end
    end
    return true
end

autoBounty.TapCooldown = function()
    local global = runtimeState.Global
    if not global then
        global = autoBounty.RequireModule(replicatedStorage:FindFirstChild("Global"))
        if type(global) ~= "table" then return false end
        runtimeState.Global = global
    end
    return pcall(function() global.tapCooldown = 0 end)
end

autoBounty.NoCooldown = function()
    if not userConfig.Settings.NoCooldown then return false end
    autoBounty.PatchCooldown()
    autoBounty.TapCooldown()
    autoBounty.ReleaseAttackLock()
    return true
end

autoBounty.GetAttackMelee = function()
    if runtimeState.AttackMelee then return runtimeState.AttackMelee end
    local controller = runtimeState.Controller
    if not controller then
        controller = autoBounty.RequireModule(replicatedStorage:FindFirstChild("CombatController", true))
        if type(controller) ~= "table" or type(controller.Attack) ~= "function" then return nil end
        runtimeState.Controller = controller
    end

    if type(getfenv) ~= "function" then return nil end
    local ok, attackMelee = pcall(function() return getfenv(controller.Attack).attackMelee end)
    if ok and type(attackMelee) == "function" then
        runtimeState.AttackMelee = attackMelee
        infoMessage("attackMelee resolved")
        return attackMelee
    end
    return nil
end

autoBounty.Swing = function()
    local tool = character and character:FindFirstChildOfClass("Tool")
    if not tool then return false end
    local attackMelee = autoBounty.GetAttackMelee()
    if attackMelee and pcall(attackMelee, tool) then
        runtimeState.Hits = runtimeState.Hits + 1
        return true
    end

    local controller = runtimeState.Controller
    if not controller then return false end
    local ok = pcall(function() controller:Attack(tool, { UserInputType = Enum.UserInputType.MouseButton1 }) end)
    if ok then runtimeState.Hits = runtimeState.Hits + 1 end
    return ok
end

autoBounty.AttackM1 = function(targetRoot)
    local tool = character and character:FindFirstChildOfClass("Tool")
    local leftClickRemote = tool and tool:FindFirstChild("LeftClickRemote")
    if not leftClickRemote or not leftClickRemote:IsA("RemoteEvent") then return false end
    local pos = targetRoot and targetRoot.Position or Vector3.new(0, -500, 0)

    task.spawn(function()
        leftClickRemote:FireServer(pos, math.random(1, 4), true)
        task.wait(0.01)
        leftClickRemote:FireServer(false)
    end)
    return true
end

autoBounty.WantDive = function()
    local now = os.clock()
    if now < runtimeState.DiveUntil then return true end
    if runtimeState.NextDive <= now then
        runtimeState.DiveUntil = now + 0.45
        runtimeState.NextDive = now + 0.45 + 0.6
        return true
    end
    return false
end

autoBounty.GetCombatCFrame = function(targetRoot)
    local vel = targetRoot.AssemblyLinearVelocity or targetRoot.Velocity
    local flatVel = Vector3.new(vel.X, 0, vel.Z)
    local speed = flatVel.Magnitude
    local offset = Vector3.zero

    if 8 <= speed then
        offset = flatVel.Unit * math.clamp(speed * 0.45, 8, 45)
    end

    local t = os.clock() * 3.5
    local isDiving = os.clock() < runtimeState.DiveUntil
    local hOffset = isDiving and 3 or 14
    local rOffset = isDiving and 6 or 10

    local goalPos = targetRoot.Position + offset + Vector3.new(math.cos(t) * rOffset, hOffset, math.sin(t) * rOffset)
    local diff = goalPos - targetRoot.Position
    if diff.Magnitude > 55 then
        goalPos = targetRoot.Position + diff.Unit * 55
    end
    return CFrame.new(goalPos, targetRoot.Position)
end

autoBounty.Glide = function(targetCf)
    local hum, root = autoBounty.GetAliveParts(character)
    if not hum then return false end
    local cf = autoBounty.ToCFrame(targetCf)
    if not cf then return false end

    autoBounty.StopTween()
    autoBounty.PrepareCharacter()
    local now = os.clock()
    local dt = math.clamp(now - runtimeState.LastGlide, 0, 0.1)
    runtimeState.LastGlide = now

    local diff = cf.Position - root.Position
    local dist = diff.Magnitude
    local stepDist = 320 * dt

    if dist <= stepDist or dist <= 0 then
        root.CFrame = cf
    else
        root.CFrame = CFrame.new(root.Position + diff.Unit * stepDist) * (cf - cf.Position)
    end
    return true
end

autoBounty.Engage = function(targetPlayer, targetRoot, targetHum)
    local _, root = autoBounty.GetAliveParts(character)
    if not root then return false end

    if 200 <= (targetRoot.Position - root.Position).Magnitude then
        autoBounty.Travel(targetRoot.CFrame * CFrame.new(0, 25, 0))
        return true
    end

    local weaponCat, skillKey, holdTime, isReady = autoBounty.GetReadyWeapon()
    if not weaponCat then
        if targetHum and targetHum.Health < 4500 then
            autoBounty.Glide(targetRoot.CFrame * CFrame.new(0, 50, 0))
            return true
        end
        local wantDive = autoBounty.WantDive()
        autoBounty.Glide(autoBounty.GetCombatCFrame(targetRoot))
        autoBounty.EquipWeapon("Melee")
        if wantDive and not autoBounty.Swing() then
            autoBounty.AttackM1(targetRoot)
        end
        return true
    end

    autoBounty.TurnRace()
    if not autoBounty.EquipWeapon(weaponCat) then
        debugPrint("equip failed", weaponCat)
        return false
    end

    if not isReady then
        debugPrint("equipped", weaponCat)
        return true
    end

    local wantDive = autoBounty.WantDive()
    autoBounty.Glide(autoBounty.GetCombatCFrame(targetRoot))
    if wantDive then
        autoBounty.SendKey(skillKey, holdTime)
    end
    return true
end

autoBounty.TrackFight = function(lastTargetHp, trackCheck)
    local hum = autoBounty.GetAliveParts(character)
    lastTargetHp = lastTargetHp and lastTargetHp.Health or 0
    local myHp = hum and hum.Health or 0
    trackCheck = trackCheck and (lastTargetHp < runtimeState.LastTargetHealth or myHp < runtimeState.LastOwnHealth)
    runtimeState.LastTargetHealth = lastTargetHp
    runtimeState.LastOwnHealth = myHp
    return trackCheck or autoBounty.IsFighting()
end

autoBounty.HandleTargetLoss = function(targetPlayer, targetRoot, targetHum)
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root or not targetPlayer then return false end
    local inRange = (targetRoot.Position - root.Position).Magnitude <= 100

    if autoBounty.TrackFight(targetHum, inRange) then
        runtimeState.TargetClock = os.clock()
    end

    if inRange then
        if autoBounty.IsHudVisible("SafeZone") then
            autoBounty.BlacklistTarget(targetPlayer, "safezone hud")
            autoBounty.StopTween()
            return true
        end
        local safeNotif = autoBounty.CheckNotify("safe") or autoBounty.CheckNotify("player")
        if safeNotif then
            safeNotif:Destroy()
            autoBounty.BlacklistTarget(targetPlayer, "escaped")
            autoBounty.StopTween()
            return true
        end
    end

    if 30 <= os.clock() - runtimeState.TargetClock then
        autoBounty.BlacklistTarget(targetPlayer, "timeout, banned", math.huge)
        autoBounty.StopTween()
        return true
    end
    return false
end

autoBounty.SendWebhook = function(targetPlayer)
    local webhook = userConfig.Webhook
    if not webhook or not webhook.Enabled or not webhook.Url or webhook.Url == "" then return false end
    local reqFunc = http_request or request or (syn and syn.request)
    if type(reqFunc) ~= "function" then return false end

    local targetName = targetPlayer and targetPlayer.Name or "?"
    local startBounty = runtimeState.StartBounty
    local curBounty = autoBounty.GetBounty()
    local earned = curBounty - startBounty

    local bodyData = {
        embeds = {
            {
                title = "Auto Bounty",
                description = string.format("Target: **%s**\nKills: **%d**\nBounty: **%s**\nEarned: **%s**",
                    targetName, runtimeState.Kills, tostring(curBounty), tostring(earned)),
                color = 2895667
            }
        }
    }

    task.spawn(function()
        pcall(reqFunc, {
            Url = webhook.Url,
            Method = "POST",
            Headers = { ["Content-Type"] = "application/json" },
            Body = httpService:JSONEncode(bodyData),
        })
    end)
    return true
end

autoBounty.FlyUp = function(targetY)
    local hum, root = autoBounty.GetAliveParts(character)
    if not root then return false end
    if hum.Sit then hum.Sit = false end
    if targetY - 25 <= root.Position.Y then return true end
    return autoBounty.Tweento(CFrame.new(root.Position.X, targetY, root.Position.Z), 400)
end

autoBounty.HopServer = function()
    if os.clock() - runtimeState.NextHopClock < (userConfig.Server.HopCooldown or 15) then return false end
    if autoBounty.InCombat() then
        if os.clock() - runtimeState.NextCombatLog >= 3 then
            runtimeState.NextCombatLog = os.clock()
            logMessage("Waiting", "hop blocked, in combat")
        end
        return false
    end

    runtimeState.NextHopClock = os.clock()
    runtimeState.Hopping = true
    autoBounty.StopTween()
    autoBounty.NoStun()
    autoBounty.UpdateCamera(nil)
    autoBounty.Notify("Auto Bounty", "Hop server")

    local _, root = autoBounty.GetAliveParts(character)
    local targetY = (root and root.Position.Y or 0) + math.random(700, 1200)

    task.spawn(function()
        local limitTime = os.clock() + 30
        while runtimeState.Hopping and os.clock() < limitTime do
            autoBounty.FlyUp(targetY)
            task.wait()
        end
        runtimeState.Hopping = false
    end)

    task.spawn(function()
        autoBounty.FlyUp(targetY)
        task.wait(0.5)

        if autoBounty.InCombat() then
            logMessage("Waiting", "hop aborted, in combat")
            runtimeState.Hopping = false
            return
        end

        local successHop = false
        pcall(function()
            local serverBrowser = replicatedStorage:WaitForChild("__ServerBrowser")
            for i = 1, 100 do
                local response = serverBrowser:InvokeServer(i)
                if type(response) == "table" then
                    for jobIdVal, dataVal in next, response, nil do
                        if jobIdVal ~= gameJobId and type(dataVal) == "table" and dataVal.Count and dataVal.Count <= 12 then
                            logMessage("Travel", "teleport to", jobIdVal, dataVal.Count, "height", targetY)
                            successHop = true
                            serverBrowser:InvokeServer("teleport", jobIdVal)
                        end
                    end
                    continue
                end
                break
            end
        end)

        if not successHop then
            logMessage("Warning", "hop failed, no server found")
            runtimeState.Hopping = false
        end
    end)
    return true
end

autoBounty.HandleNoTarget = function()
    if runtimeState.NoTargetClock == 0 then
        local _, root = autoBounty.GetAliveParts(character)
        runtimeState.NoTargetClock = os.clock()
        runtimeState.IdleGoalY = root and root.Position.Y + 900 or 0
        logMessage("Waiting", "no target, rising to", math.floor(runtimeState.IdleGoalY))
        return false
    end

    autoBounty.UpdateCamera(nil)
    autoBounty.FlyUp(runtimeState.IdleGoalY)
    local elapsed = os.clock() - runtimeState.NoTargetClock
    local rejects = runtimeState.Rejects
    if (rejects.dead or 0) + (rejects.blacklist or 0) > 0 and elapsed < 12 then
        return false
    end

    local cleared = autoBounty.ClearBlacklist()
    if cleared > 0 then
        runtimeState.NoTargetClock = os.clock()
        infoMessage("blacklist cleared", cleared, "retry")
        return false
    end

    if elapsed >= (userConfig.Server.HopDelay or 5) then
        runtimeState.NoTargetClock = 0
        autoBounty.HopServer()
        return true
    end
    return false
end

autoBounty.Aimbot = function()
    if runtimeState.Hooked then return false end
    if type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" or type(newcclosure) ~= "function" then
        logMessage("Warning", "aim hook unsupported, missing executor functions")
        return false
    end

    local oldHook
    local function namecallHook(self, ...)
        local args = table.pack(...)
        if getnamecallmethod() == "FireServer" and typeof(self) == "Instance" then
            local name = self.Name
            if name == "RE/RegisterAttack" and userConfig.Settings.NoCooldown then
                return oldHook(self, 0)
            end
            if remoteTypes[name] then
                local targetChar = runtimeState.Target
                targetChar = targetChar and targetChar.Character
                if targetChar then
                    targetChar = targetChar:FindFirstChild("HumanoidRootPart")
                end
                if targetChar then
                    local callArgs = table.pack(...)
                    if typeof(callArgs[1]) == "Vector3" then
                        callArgs[1] = targetChar.Position
                        runtimeState.AimHits = runtimeState.AimHits + 1
                        return oldHook(self, table.unpack(callArgs, 1, callArgs.n))
                    end
                end
            end
        end
        return oldHook(self, table.unpack(args, 1, args.n))
    end

    oldHook = hookmetamethod(game, "__namecall", newcclosure(namecallHook))
    runtimeState.Hooked = true
    return true
end

autoBounty.CreateESP = function()
    if runtimeState.ESP then return true end
    if not Drawing or type(Drawing.new) ~= "function" then
        logMessage("Warning", "esp unavailable, no Drawing api")
        return false
    end

    local line = Drawing.new("Line")
    line.Thickness = 1.5
    line.Color = Color3.fromRGB(255, 255, 255)
    line.Transparency = 1
    line.Visible = false

    local square = Drawing.new("Square")
    square.Thickness = 1.5
    square.Color = Color3.fromRGB(255, 255, 255)
    square.Filled = false
    square.Transparency = 1
    square.Visible = false

    local text = Drawing.new("Text")
    text.Size = 14
    text.Color = Color3.fromRGB(255, 255, 255)
    text.Center = true
    text.Outline = true
    text.Visible = false

    runtimeState.ESP = { Line = line, Box = square, Label = text }
    return true
end

autoBounty.HideESP = function()
    local esp = runtimeState.ESP
    if not esp then return false end
    esp.Line.Visible = false
    esp.Box.Visible = false
    esp.Label.Visible = false
    return false
end

autoBounty.UpdateESP = function()
    local esp = runtimeState.ESP
    if not esp then return false end
    if not userConfig.Settings.ESPTarget then return autoBounty.HideESP() end

    local target = runtimeState.Target
    local hum, root = autoBounty.GetAliveParts(target and target.Character)
    if not hum then return autoBounty.HideESP() end

    local topPos, onScreen = currentCamera:WorldToViewportPoint(root.Position + Vector3.new(0, 3, 0))
    local botPos = currentCamera:WorldToViewportPoint(root.Position - Vector3.new(0, 3.5, 0))
    if not onScreen then return autoBounty.HideESP() end

    local height = math.abs(topPos.Y - botPos.Y)
    local width = height * 0.55
    local vpSize = currentCamera.ViewportSize

    esp.Box.Size = Vector2.new(width, height)
    esp.Box.Position = Vector2.new(topPos.X - width * 0.5, topPos.Y)
    esp.Box.Visible = true

    esp.Line.From = Vector2.new(vpSize.X * 0.5, vpSize.Y)
    esp.Line.To = Vector2.new(topPos.X, botPos.Y)
    esp.Line.Visible = true

    local _, myRoot = autoBounty.GetAliveParts(character)
    local dist = myRoot and (root.Position - myRoot.Position).Magnitude or 0
    esp.Label.Text = string.format("%s | %d studs | %d hp", target.Name, math.floor(dist), math.floor(hum.Health))
    esp.Label.Position = Vector2.new(topPos.X, topPos.Y - 14 - 2)
    esp.Label.Visible = true
    return true
end

autoBounty.StartESP = function()
    if runtimeState.ESPConnection then return false end
    if not autoBounty.CreateESP() then return false end

    runtimeState.ESPConnection = runService.RenderStepped:Connect(function()
        pcall(autoBounty.UpdateESP)
    end)
    infoMessage("esp started")
    return true
end

autoBounty.AntiAfk = function()
    if runtimeState.AntiAfk then return false end
    runtimeState.AntiAfk = localPlayer.Idled:Connect(function()
        pcall(function()
            local vu = obj.VirtualUser
            vu:CaptureController()
            vu:ClickButton2(Vector2.new())
        end)
    end)
    return true
end

autoBounty.ShouldStop = function()
    local stopBounty = userConfig.Server.StopAtBounty
    if type(stopBounty) == "number" and stopBounty > 0 and autoBounty.GetBounty() >= stopBounty then
        autoBounty.Notify("Auto Bounty", "Reached " .. tostring(autoBounty.GetBounty()))
        return true
    end
    return false
end

autoBounty.UpdateProgress = function()
    local stopBounty = userConfig.Server.StopAtBounty
    if type(stopBounty) ~= "number" or stopBounty <= 0 then return false end
    return ui.Progress(autoBounty.GetBounty() / stopBounty)
end

autoBounty.Heartbeat = function(...)
    if os.clock() - runtimeState.NextHeartbeat < 3 then return false end
    runtimeState.NextHeartbeat = os.clock()
    autoBounty.UpdateProgress()
    logMessage("Info", printLogStr(...))
    return true
end

autoBounty.Step = function()
    if runtimeState.Hopping or runtimeState.Transit then return end
    if autoBounty.ShouldStop() then
        autoBounty.Stop()
        return
    end

    if not autoBounty.GetAliveParts(character) then
        autoBounty.StopTween()
        runtimeState.Target = nil
        return
    end

    autoBounty.NoStun()
    autoBounty.BigHitbox()
    autoBounty.NoCooldown()
    autoBounty.EnablePvp()
    autoBounty.EnableBuso()
    autoBounty.ActiveKen()

    if autoBounty.HandlePanic() then
        autoBounty.Heartbeat("panic")
        return
    end

    local targetPlayer, targetRoot, targetHum = autoBounty.GetTarget()
    if not targetPlayer then
        autoBounty.Heartbeat("no target, players:", #players:GetPlayers(), "rejects:", autoBounty.FormatRejects())
        autoBounty.UpdateCamera(nil)
        autoBounty.HandleNoTarget()
        autoBounty.HopServer()
        return
    end

    local aimHits = runtimeState.AimHits
    local _, myRoot = autoBounty.GetAliveParts(character)
    local dist = myRoot and math.floor((targetRoot.Position - myRoot.Position).Magnitude) or 0
    autoBounty.Heartbeat(targetPlayer.Name, "lv" .. autoBounty.GetLevel(targetPlayer), dist .. " studs", math.floor(targetHum.Health) .. " hp", "aimhits", aimHits)

    runtimeState.NoTargetClock = 0
    autoBounty.UpdateCamera(targetPlayer.Character)
    if autoBounty.HandleTargetLoss(targetPlayer, targetRoot, targetHum) then return end
    autoBounty.Engage(targetPlayer, targetRoot, targetHum)
end

autoBounty.WatchEffects = function()
    if runtimeState.EffectConnection or not worldOrigin then return false end

    local function removeEffect(descendant)
        if not visualEffects[descendant.ClassName] then return end
        task.defer(function() pcall(function() descendant:Destroy() end) end)
    end

    for _, desc in ipairs(worldOrigin:GetDescendants()) do
        removeEffect(desc)
    end
    runtimeState.EffectConnection = worldOrigin.DescendantAdded:Connect(removeEffect)
    infoMessage("effect watcher on", worldOrigin:GetFullName())
    return true
end

autoBounty.FixLag = function()
    pcall(function()
        for _, desc in pairs(lighting:GetDescendants()) do
            if desc:IsA("Atmosphere") then desc:Destroy() end
        end
        local terrain = workspace:FindFirstChildOfClass("Terrain")
        if terrain then
            terrain.WaterWaveSize = 0
            terrain.WaterWaveSpeed = 0
            terrain.WaterReflectance = 0
            terrain.WaterTransparency = 1
        end
        lighting.GlobalShadows = false
        lighting.FogStart = 9e9
        lighting.FogEnd = 9e9
        for _, desc in ipairs(lighting:GetDescendants()) do
            if desc:IsA("PostEffect") then desc.Enabled = false end
        end
        if sethiddenproperty then
            sethiddenproperty(Settings, "GraphicsQualityLevel", 1)
        end
    end)

    local function optimizePart(arg)
        if arg:IsA("BasePart") then
            arg.CastShadow = false
            arg.Material = Enum.Material.Plastic
            arg.Reflectance = 0
        elseif arg:IsA("Decal") then
            arg.Texture = ""
            arg.Transparency = 1
        elseif arg:IsA("ParticleEmitter") then
            arg.Lifetime = NumberRange.new(0)
        elseif arg:IsA("Trail") then
            arg.Lifetime = 0
        elseif arg:IsA("ForceField") or arg:IsA("Sparkles") or arg:IsA("Smoke") or arg:IsA("Fire") or arg:IsA("Beam") then
            task.defer(function() pcall(function() arg:Destroy() end) end)
        end
    end

    for i, desc in ipairs(workspace:GetDescendants()) do
        pcall(optimizePart, desc)
        if i % 5000 == 0 then task.wait() end
    end
    autoBounty.WatchEffects()
end

autoBounty.LockCamera = function()
    if not userConfig.Settings.CameraLock then return false end
    local target = runtimeState.Target
    local _, root = autoBounty.GetAliveParts(target and target.Character)
    if not root then return false end
    currentCamera.CFrame = CFrame.new(currentCamera.CFrame.Position, root.Position)
    return true
end

autoBounty.StartCameraLock = function()
    if runtimeState.CameraConnection then return false end
    runtimeState.CameraConnection = runService.RenderStepped:Connect(function()
        pcall(autoBounty.LockCamera)
    end)
    infoMessage("camera lock started")
    return true
end

autoBounty.Stop = function()
    userConfig.Enabled = false
    runtimeState.Active = false
    runtimeState.Target = nil
    autoBounty.StopTween()
    autoBounty.UpdateCamera(nil)
    autoBounty.HideESP()
    logMessage("Success", "stopped, kills", runtimeState.Kills, "bounty", autoBounty.GetBounty())
    ui.Complete()
end

autoBounty.Start = function()
    if runtimeState.Active then return false end
    userConfig.Enabled = true
    runtimeState.Active = true
    runtimeState.StartBounty = autoBounty.GetBounty()
    runtimeState.NoTargetClock = 0
    runtimeState.NextHopClock = os.clock()
    ui.Reset()
    autoBounty.UpdateProgress()

    if typeof(userConfig.Status.AccentColor) == "Color3" then
        ui.Theme(userConfig.Status.AccentColor)
    end

    autoBounty.AntiAfk()
    autoBounty.WatchNotifications()
    autoBounty.StartESP()
    autoBounty.FixLag()
    autoBounty.StartCameraLock()

    if userConfig.Settings.Aimbot then
        infoMessage("aim hook", autoBounty.Aimbot())
    else
        infoMessage("aim hook off, config says", tostring(userConfig.Settings.Aimbot))
    end

    runtimeState.Job = task.spawn(function()
        autoBounty.SetTeam()
        logMessage("Success", "stage 4 - loop running")
        autoBounty.Notify("Auto Bounty", "Started as " .. tostring(userConfig.Team))

        while runtimeState.Active and userConfig.Enabled do
            local ok, err = pcall(autoBounty.Step)
            if not ok then
                logMessage("Error", "step failed:", err)
            end
            task.wait()
        end
        runtimeState.Active = false
        infoMessage("loop stopped")
    end)

    infoMessage("stage 3 - start done")
    return true
end

genvConfig.AutoBounty = autoBounty
autoBounty.Start()
