-- Serverhop Canggih (LocalScript) - GUI dengan Title RGB, Persistent, Player Count Highlight
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local CONFIG = {
    autoHop = false,
    minPlayers = 0,
    maxPlayers = 20,
    excludeFull = true,
    hopCooldown = 3,
    apiLimit = 100,
}

-- Fungsi untuk membuat GUI
local function createGUI()
    if LocalPlayer:FindFirstChild("PlayerGui") and LocalPlayer.PlayerGui:FindFirstChild("ServerhopGUI") then
        return LocalPlayer.PlayerGui.ServerhopGUI
    end

    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "ServerhopGUI"
    ScreenGui.ResetOnSpawn = false
    ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

    local Frame = Instance.new("Frame")
    Frame.Size = UDim2.new(0, 400, 0, 520)
    Frame.Position = UDim2.new(0, 50, 0, 50)
    Frame.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
    Frame.BackgroundTransparency = 0.05
    Frame.BorderSizePixel = 0
    Frame.Parent = ScreenGui

    -- Title RGB
    local Title = Instance.new("TextLabel")
    Title.Size = UDim2.new(1, -28, 0, 28)
    Title.Position = UDim2.new(0, 0, 0, 0)
    Title.BackgroundTransparency = 1
    Title.Text = "Serverhop By: Expert"
    Title.Font = Enum.Font.SourceSansBold
    Title.TextSize = 20
    Title.TextColor3 = Color3.fromRGB(255, 0, 0)
    Title.TextXAlignment = Enum.TextXAlignment.Left
    Title.Parent = Frame

    -- RGB Effect
    spawn(function()
        local r, g, b = 255, 0, 0
        while true do
            r = (r + 2) % 256
            g = (g + 3) % 256
            b = (b + 4) % 256
            Title.TextColor3 = Color3.fromRGB(r, g, b)
            wait(0.05)
        end
    end)

    local BtnClose = Instance.new("TextButton")
    BtnClose.Size = UDim2.new(0, 28, 0, 28)
    BtnClose.Position = UDim2.new(1, -32, 0, 0)
    BtnClose.BackgroundColor3 = Color3.fromRGB(220, 70, 70)
    BtnClose.Text = "X"
    BtnClose.Font = Enum.Font.SourceSansBold
    BtnClose.TextSize = 18
    BtnClose.TextColor3 = Color3.fromRGB(255, 255, 255)
    BtnClose.Parent = Frame

    local ScrollingFrame = Instance.new("ScrollingFrame")
    ScrollingFrame.Size = UDim2.new(1, -10, 1, -40)
    ScrollingFrame.Position = UDim2.new(0, 5, 0, 35)
    ScrollingFrame.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
    ScrollingFrame.BackgroundTransparency = 0
    ScrollingFrame.CanvasSize = UDim2.new(0,0,0,0)
    ScrollingFrame.ScrollBarThickness = 10
    ScrollingFrame.Parent = Frame

    local UIList = Instance.new("UIListLayout")
    UIList.SortOrder = Enum.SortOrder.LayoutOrder
    UIList.Padding = UDim.new(0,4)
    UIList.Parent = ScrollingFrame

    -- Dragging
    local dragging = false
    local dragInput, mousePos, framePos
    Frame.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            mousePos = input.Position
            framePos = Frame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    Frame.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement then dragInput = input end
    end)
    game:GetService("UserInputService").InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - mousePos
            Frame.Position = UDim2.new(framePos.X.Scale, framePos.X.Offset + delta.X, framePos.Y.Scale, framePos.Y.Offset + delta.Y)
        end
    end)

    -- Close/Open
    local panelVisible = true
    BtnClose.MouseButton1Click:Connect(function()
        panelVisible = not panelVisible
        ScrollingFrame.Visible = panelVisible
        BtnClose.Text = panelVisible and "X" or "+"
    end)

    return {
        Frame = Frame,
        ScrollingFrame = ScrollingFrame,
        UIList = UIList
    }
end

-- Buat GUI pertama kali
local guiObjects = createGUI()

-- Persistent setelah respawn
LocalPlayer.CharacterAdded:Connect(function()
    guiObjects = createGUI()
end)

-- =====================
-- Serverhop Logic (fetch + populate)
-- =====================
local function fetchServers(cursor)
    local placeId = tostring(game.PlaceId)
    local url = ("https://games.roblox.com/v1/games/%s/servers/Public?sortOrder=Asc&limit=%d"):format(placeId, CONFIG.apiLimit)
    if cursor and cursor ~= "" then url = url .. "&cursor=" .. HttpService:UrlEncode(cursor) end
    local success, response = pcall(function() return HttpService:GetAsync(url, true) end)
    if not success then return nil, response end
    local decoded
    local ok, err = pcall(function() decoded = HttpService:JSONDecode(response) end)
    if not ok then return nil, err end
    return decoded
end

-- Fungsi untuk menentukan warna button berdasarkan jumlah pemain
local function getPlayerColor(current, max)
    local ratio = current / max
    if ratio <= 0.25 then
        return Color3.fromRGB(0, 255, 0) -- hijau
    elseif ratio <= 0.75 then
        return Color3.fromRGB(255, 255, 0) -- kuning
    else
        return Color3.fromRGB(255, 0, 0) -- merah
    end
end

local function createServerEntry(server)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -8, 0, 60)
    btn.BackgroundColor3 = Color3.fromRGB(80, 80, 80)
    btn.TextColor3 = getPlayerColor(server.playing, server.maxPlayers)
    btn.Font = Enum.Font.SourceSans
    btn.TextSize = 14
    btn.TextWrapped = true
    btn.Text = string.format("ServerID: %s | Players: %d/%d", server.id, server.playing, server.maxPlayers)
    btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.TextYAlignment = Enum.TextYAlignment.Top
    btn.Parent = guiObjects.ScrollingFrame

    btn.MouseButton1Click:Connect(function()
        pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, server.id, LocalPlayer) end)
    end)
end

local function populateServers()
    -- Hanya hapus button lama, jangan hapus UIList
    for _, child in ipairs(guiObjects.ScrollingFrame:GetChildren()) do
        if child:IsA("TextButton") then
            child:Destroy()
        end
    end

    local cursor = nil
    repeat
        local data, err = fetchServers(cursor)
        if not data then warn("Fetch server error: ", err) return end
        for _, server in ipairs(data.data or {}) do
            if server.playing < server.maxPlayers then createServerEntry(server) end
        end
        cursor = data.nextPageCursor
    until not cursor
end

-- Refresh otomatis setiap 10 detik
spawn(function()
    while true do
        populateServers()
        wait(10)
    end
end)
