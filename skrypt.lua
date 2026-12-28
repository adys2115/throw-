local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local running = true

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

local function isBlockedByAncestor(inst: Instance): boolean
	local current = inst.Parent
	while current and current ~= PlayerGui do
		local n = current.Name:lower()
		for _, bad in ipairs(BLOCKED_NAMES) do
			if n:find(bad, 1, true) then
				return true
			end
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
	if gui.AbsoluteSize.X < 10 or gui.AbsoluteSize.Y < 10 then
		return false
	end
	local pos = gui.AbsolutePosition
	if pos.X <= 0 or pos.Y <= 0 then
		return false
	end
	return not isBlockedByAncestor(gui)
end

local function clickCenter(gui: GuiObject)
	local pos = gui.AbsolutePosition + (gui.AbsoluteSize * 0.5)
	VirtualInputManager:SendMouseButtonEvent(pos.X, pos.Y, 0, true, game, 0)
	task.wait(0.03)
	VirtualInputManager:SendMouseButtonEvent(pos.X, pos.Y, 0, false, game, 0)
end

-- Cache zamiast ciągłego GetDescendants()
local plus20Labels: { TextLabel } = {}
local boostButtons: { GuiButton } = {}

local function indexGui(inst: Instance)
	if inst:IsDescendantOf(ScreenGui) then
		return
	end
	if isBlockedByAncestor(inst) then
		return
	end

	if inst:IsA("TextLabel") and inst.Text == "+20" then
		table.insert(plus20Labels, inst)
	elseif inst:IsA("TextButton") or inst:IsA("ImageButton") then
		local text = inst:IsA("TextButton") and inst.Text or ""
		local combined = (text .. " " .. inst.Name):lower()
		local isShop = false
		for _, bad in ipairs(BLOCKED_NAMES) do
			if combined:find(bad, 1, true) then
				isShop = true
				break
			end
		end
		if not isShop and (combined:find("x2", 1, true) or combined:find("boost", 1, true)) then
			table.insert(boostButtons, inst)
		end
	end
end

for _, desc in ipairs(PlayerGui:GetDescendants()) do
	indexGui(desc)
end

PlayerGui.DescendantAdded:Connect(function(desc)
	task.defer(indexGui, desc)
end)

-- Wątek +20 (bez skanowania całego drzewa co klatkę)
task.spawn(function()
	while true do
		if running then
			for i = #plus20Labels, 1, -1 do
				local label = plus20Labels[i]
				if not label.Parent then
					table.remove(plus20Labels, i)
				elseif label.Text == "+20" and isGuiClickable(label) then
					clickCenter(label)
					task.wait(0.5)
					break
				end
			end
		end
		task.wait(0.1)
	end
end)

-- Wątek boostów (bez getconnections, z filtrem sklepu i kontrolą widoczności)
local lastBoostClick = 0
task.spawn(function()
	while true do
		if running and (os.clock() - lastBoostClick) >= 1.5 then
			for i = #boostButtons, 1, -1 do
				local btn = boostButtons[i]
				if not btn.Parent then
					table.remove(boostButtons, i)
				elseif isGuiClickable(btn) then
					-- Dodatkowy bezpiecznik: przycisk x2 na screenie jest w prawym dolnym rogu
					local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1920, 1080)
					local center = btn.AbsolutePosition + (btn.AbsoluteSize * 0.5)
					if center.X > vp.X * 0.65 and center.Y > vp.Y * 0.55 then
						clickCenter(btn)
						lastBoostClick = os.clock()
						break
					end
				end
			end
		end
		task.wait(0.5)
	end
end)
