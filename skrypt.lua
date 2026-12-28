local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local GuiService = game:GetService("GuiService")

local running = true
local DEBUG = true

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "AutoClickerToggle"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = PlayerGui

local Button = Instance.new("TextButton")
Button.Size = UDim2.new(0, 160, 0, 50)
Button.Position = UDim2.new(0, 50, 0, 50)
Button.BackgroundColor3 = Color3.fromRGB(0, 170, 0)
Button.Text = "Status: DZIAŁA (F2)"
Button.TextColor3 = Color3.fromRGB(255, 255, 255)
Button.TextSize = 15
Button.Font = Enum.Font.SourceSansBold
Button.Parent = ScreenGui

local function toggleState()
	running = not running
	if running then
		Button.BackgroundColor3 = Color3.fromRGB(0, 170, 0)
		Button.Text = "Status: DZIAŁA (F2)"
	else
		Button.BackgroundColor3 = Color3.fromRGB(170, 0, 0)
		Button.Text = "Status: ZATRZYMANY (F2)"
	end
end

Button.MouseButton1Click:Connect(toggleState)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if not gameProcessed and input.KeyCode == Enum.KeyCode.F2 then
		toggleState()
	end
end)

local BLOCKED_NAMES = { "shop", "store", "market", "robux", "gamepass", "passes", "merch", "cart" }

local function containsBlockedName(name: string): boolean
	local lower = name:lower()
	for _, bad in ipairs(BLOCKED_NAMES) do
		if lower:find(bad, 1, true) then
			return true
		end
	end
	return false
end

local function isBlockedByAncestor(inst: Instance): boolean
	local current = inst.Parent
	while current and current ~= PlayerGui do
		if containsBlockedName(current.Name) then
			return true
		end
		if current:IsA("GuiObject") and not current.Visible then
			return true
		end
		if current:IsA("ScreenGui") and not current.Enabled then
			return true
		end
		current = current.Parent
	end
	return false
end

local function isGuiClickable(gui: GuiObject): boolean
	if not gui.Visible then
		return false
	end
	if gui.AbsoluteSize.X < 6 or gui.AbsoluteSize.Y < 6 then
		return false
	end
	local pos = gui.AbsolutePosition
	if pos.X < 0 or pos.Y < 0 then
		return false
	end
	return not isBlockedByAncestor(gui)
end

local function findClickableButton(inst: GuiObject): GuiObject?
	if inst:IsA("GuiButton") then
		return inst
	end
	local current = inst.Parent
	while current and current ~= PlayerGui do
		if current:IsA("GuiButton") then
			return current
		end
		current = current.Parent
	end
	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("GuiButton") then
			return d
		end
	end
	return nil
end

local function clickAt(x: number, y: number)
	local inset = GuiService:GetGuiInset()
	local vx = x + inset.X
	local vy = y + inset.Y
	VirtualInputManager:SendMouseMoveEvent(vx, vy, game)
	task.wait(0.02)
	VirtualInputManager:SendMouseButtonEvent(vx, vy, 0, true, game, 0)
	task.wait(0.04)
	VirtualInputManager:SendMouseButtonEvent(vx, vy, 0, false, game, 0)
end

local function clickGui(gui: GuiObject)
	local target = findClickableButton(gui) or gui
	local pos = target.AbsolutePosition + (target.AbsoluteSize * 0.5)
	if DEBUG then
		print("[AC] Klik:", target:GetFullName(), "pos:", math.floor(pos.X), math.floor(pos.Y))
	end
	clickAt(pos.X, pos.Y)
end

local plus20Labels: { GuiObject } = {}
local boostTargets: { GuiObject } = {}

local function indexGui(inst: Instance)
	if inst:IsDescendantOf(ScreenGui) or not inst:IsA("GuiObject") then
		return
	end
	if containsBlockedName(inst.Name) or isBlockedByAncestor(inst) then
		return
	end

	if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
		local t = inst.Text:gsub("%s+", "")
		if t == "+20" then
			table.insert(plus20Labels, inst)
		end
	end

	if inst:IsA("GuiButton") or inst:IsA("TextLabel") or inst:IsA("ImageLabel") then
		local text = (inst:IsA("TextLabel") or inst:IsA("TextButton")) and inst.Text or ""
		local combined = (text .. " " .. inst.Name):lower()
		if not containsBlockedName(combined) then
			if combined:find("x2", 1, true) or combined:find("mult", 1, true) or combined:find("boost", 1, true) then
				table.insert(boostTargets, inst)
			end
		end
	end
end

for _, desc in ipairs(PlayerGui:GetDescendants()) do
	indexGui(desc)
end

PlayerGui.DescendantAdded:Connect(function(desc)
	task.defer(indexGui, desc)
end)

if DEBUG then
	print("[AC] Zaindeksowano +20:", #plus20Labels, "boosty:", #boostTargets)
end

-- Wątek +20
task.spawn(function()
	while true do
		if running then
			for i = #plus20Labels, 1, -1 do
				local label = plus20Labels[i]
				if not label.Parent then
					table.remove(plus20Labels, i)
				elseif isGuiClickable(label) then
					clickGui(label)
					task.wait(0.5)
					break
				end
			end
		end
		task.wait(0.1)
	end
end)

-- Wątek boostów (bez filtra ćwiartki ekranu)
local lastBoostClick = 0
task.spawn(function()
	while true do
		if running and (os.clock() - lastBoostClick) >= 1.2 then
			for i = #boostTargets, 1, -1 do
				local item = boostTargets[i]
				if not item.Parent then
					table.remove(boostTargets, i)
				elseif isGuiClickable(item) then
					clickGui(item)
					lastBoostClick = os.clock()
					break
				end
			end
		end
		task.wait(0.4)
	end
end)
