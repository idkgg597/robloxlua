--!strict
-- Custom inventory replacement UI
-- Place this LocalScript in StarterPlayerScripts or StarterGui.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local RunService = game:GetService("RunService")

local LOCAL_PLAYER = Players.LocalPlayer

-- Disable the default Roblox backpack UI so only the custom bar is visible.
local success, err = pcall(function()
    StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)

if not success then
    warn("Failed to disable default backpack:", err)
end

-- Container setup
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "CustomInventory"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.Parent = LOCAL_PLAYER:WaitForChild("PlayerGui")

local barFrame = Instance.new("Frame")
barFrame.Name = "Bar"
barFrame.Size = UDim2.new(0.5, 0, 0, 60)
barFrame.Position = UDim2.new(0.25, 0, 1, -70)
barFrame.AnchorPoint = Vector2.new(0, 0)
barFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
barFrame.BorderSizePixel = 0
barFrame.Parent = screenGui

local listLayout = Instance.new("UIListLayout")
listLayout.FillDirection = Enum.FillDirection.Horizontal
listLayout.Padding = UDim.new(0, 4)
listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
listLayout.VerticalAlignment = Enum.VerticalAlignment.Center
listLayout.Parent = barFrame

local slots: {TextButton} = {}
local SLOT_COUNT = 9

local function createSlot(index: number)
    local button = Instance.new("TextButton")
    button.Name = `Slot{index}`
    button.Size = UDim2.new(1 / SLOT_COUNT, -4, 1, -8)
    button.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
    button.BorderSizePixel = 0
    button.TextColor3 = Color3.fromRGB(255, 255, 255)
    button.TextScaled = true
    button.Font = Enum.Font.GothamBold
    button.Text = tostring(index)
    button.AutoButtonColor = true
    button.LayoutOrder = index
    button.Parent = barFrame
    return button
end

for i = 1, SLOT_COUNT do
    slots[i] = createSlot(i)
end

-- Map of slot index to tool instance currently tracked
local slotTools: {[number]: Tool?} = {}

-- Helper: returns an ordered list of Tools from backpack & equipped slot
local function collectTools(): {Tool}
    local tools: {Tool} = {}

    local function appendTool(tool: Tool)
        if tool:IsA("Tool") then
            table.insert(tools, tool)
        end
    end

    -- Prioritize equipped tool first (if any)
    local character = LOCAL_PLAYER.Character
    if character then
        for _, child in ipairs(character:GetChildren()) do
            if child:IsA("Tool") then
                appendTool(child)
            end
        end
    end

    for _, tool in ipairs(LOCAL_PLAYER.Backpack:GetChildren()) do
        appendTool(tool)
    end

    return tools
end

local function updateUI()
    local tools = collectTools()
    for i = 1, SLOT_COUNT do
        slotTools[i] = tools[i]
        local tool = tools[i]
        local label = tool and tool.Name or ""
        slots[i].Text = label ~= "" and `${i}: ${label}` or tostring(i)
        slots[i].BackgroundColor3 = tool and Color3.fromRGB(40, 40, 40) or Color3.fromRGB(20, 20, 20)
    end
end

local function equipSlot(index: number)
    local tool = slotTools[index]
    if not tool then
        return
    end

    local character = LOCAL_PLAYER.Character or LOCAL_PLAYER.CharacterAdded:Wait()
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid then
        return
    end

    -- Unequip everything to enforce one active tool
    humanoid:UnequipTools()

    -- Move tool to character before equipping if still in backpack
    if tool.Parent == LOCAL_PLAYER.Backpack then
        tool.Parent = character
    end

    humanoid:EquipTool(tool)
end

local function connectSlot(button: TextButton, index: number)
    button.MouseButton1Click:Connect(function()
        equipSlot(index)
    end)
end

for index, button in ipairs(slots) do
    connectSlot(button, index)
end

-- Keyboard shortcuts 1-9
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then
        return
    end

    if input.UserInputType == Enum.UserInputType.Keyboard then
        local keyValue = tonumber(input.KeyCode.Name:match("%d"))
        if keyValue and keyValue >= 1 and keyValue <= SLOT_COUNT then
            equipSlot(keyValue)
        end
    end
end)

-- React to inventory changes
local function watch(container: Instance)
    container.ChildAdded:Connect(function(child)
        if child:IsA("Tool") then
            RunService.Heartbeat:Wait()
            updateUI()
        end
    end)

    container.ChildRemoved:Connect(function(child)
        if child:IsA("Tool") then
            RunService.Heartbeat:Wait()
            updateUI()
        end
    end)
end

watch(LOCAL_PLAYER.Backpack)
LOCAL_PLAYER.CharacterAdded:Connect(function(character)
    local humanoid = character:WaitForChild("Humanoid")
    humanoid.Died:Connect(function()
        RunService.Heartbeat:Wait()
        updateUI()
    end)
    watch(character)
    updateUI()
end)

-- Initial population
if LOCAL_PLAYER.Character then
    watch(LOCAL_PLAYER.Character)
end
updateUI()

