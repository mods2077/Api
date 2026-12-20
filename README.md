<img width="1600" height="720" alt="Screenshot_20261220_170008_Roblox" src="https://github.com/user-attachments/assets/5d2f9c63-f6cf-4992-be96-a7196a599734" />
Fluent rewrite
Work 100%
Fix some bug, add some features















local Config = {
    LibraryURL = "https://raw.githubusercontent.com/mods2077/Api/refs/heads/main/FluentV5.lua",
    LibraryFile = "FluentV5.lua",
    Source = "url",
    ConfigName = "profile1",
    Theme = "Cyberpunk",
    Accent = Color3.fromRGB(255, 60, 120),
    Rainbow = false,
}

local function fail(step, detail)
    error(("[Main] %s: %s"):format(step, tostring(detail)), 0)
end

local function getLibrarySource()
    if Config.Source == "url" then
        local ok, body = pcall(game.HttpGet, game, Config.LibraryURL)

        if ok and type(body) == "string" and #body > 1000 then
            return body, "url"
        end

        warn("[Main] URL lỗi, chuyển sang đọc file: " .. tostring(body))
    end

    if type(isfile) ~= "function" or type(readfile) ~= "function" then
        fail("Executor", "Không hỗ trợ isfile/readfile")
    end

    if not isfile(Config.LibraryFile) then
        fail("Tìm file", "Không thấy " .. Config.LibraryFile)
    end

    return readfile(Config.LibraryFile), "file"
end

local Source, From = getLibrarySource()

local Chunk, CompileError = loadstring(
    Source,
    "=Fluent(" .. From .. ")"
)

if not Chunk then
    fail("Biên dịch thư viện", CompileError)
end

local Success, Fluent = pcall(Chunk)

if not Success then
    fail("Chạy thư viện", Fluent)
end

local Window = Fluent:CreateWindow({
    Title = "My Hub",
    SubTitle = "v1.0",
    TabWidth = 160,
    Size = UDim2.fromOffset(580, 460),
    Acrylic = true,
    Theme = Config.Theme,
    MinimizeKey = Enum.KeyCode.LeftControl,
})

local Tab = Window:AddTab({
    Title = "Main",
    Icon = "home",
})

Tab:AddToggle("esp_enabled", {
    Title = "ESP",
    Default = false,

    Callback = function(Value)
        print("ESP:", Value)
    end,
})

Tab:AddSlider("fov_size", {
    Title = "FOV Size",
    Default = 90,
    Min = 10,
    Max = 180,
    Rounding = 0,

    Callback = function(Value)
        print("FOV:", Value)
    end,
})

Tab:AddDropdown("ThemeSelect", {
    Title = "Theme",
    Values = {
        "LiquidGlass", "Dark", "Darker", "Light", "Slate",
        "Mocha", "Sky", "Aqua", "Midnight", "Emerald",
        "Lime", "Yellow", "Solar", "Orange", "Red",
        "Crimson", "Pink", "Rose", "Amethyst", "Violet",
        "Cyberpunk", "Nord", "Dracula", "Forest", "Ocean",
        "Sunset",
    },
    Multi = false,
    Default = Config.Theme,

    Callback = function(Value)
        Fluent:SetTheme(Value)
    end,
})

Tab:AddButton({
    Title = "Lưu cấu hình",
    Description = "Lưu ESP / FOV / Theme vào " .. Config.ConfigName,

    Callback = function()
        Fluent:SaveConfig(Config.ConfigName)
    end,
})

local ConfigPath = "FluentConfigs/" .. Config.ConfigName .. ".json"

if type(isfile) == "function" and isfile(ConfigPath) then
    Fluent:LoadConfig(Config.ConfigName)
end

if Config.Rainbow then
    Fluent:ToggleRainbowAccent(true, 10)
else
    Fluent:SetAccentColor(Config.Accent)
end

Window:SelectTab(1)



