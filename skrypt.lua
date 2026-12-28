local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local GuiService = game:GetService("GuiService")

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

local function isBlocked(inst: Instance): boolean
	local cur = inst
	while cur and cur ~= game do
		local n = cur.Name:lower()
		for _, bad in ipairs(BLOCKED_NAMES) do
			if n:find(bad, 1, true) then
				return true
			end
		end
		if cur:IsA("GuiObject") and not cur.Visible then
			return true
		end
		if cur:IsA("ScreenGui") and not cur.Enabled then
			return true
		end
		cur = cur.Parent
	end
	return false
end

local function clickScreen(x: number, y: number)
	local inset = GuiService:GetGuiInset()
	local vx = x + inset.X
	local vy = y + inset.Y
	VirtualInputManager:SendMouseMoveEvent(vx, vy, game)
	task.wait(0.02)
	VirtualInputManager:SendMouseButtonEvent(vx, vy, 0, true, game, 0)
	task.wait(0.03)
	VirtualInputManager:SendMouseButtonEvent(vx, vy, 0, false, game, 0)
end

local function matchesX2(inst: Instance): boolean
	if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
		local t = inst.Text:lower():gsub("%s+", "")
		if t == "x2" or t == "2x" or t:find("x2", 1, true) or t:find("2x", 1, true) then
			return true
		end
	end
	local n = inst.Name:lower()
	return n:find("x2", 1, true) ~= nil or n:find("2x", 1, true) ~= nil or n:find("mult", 1, true) ~= nil
end

local function findGuiButtonAncestor(gui: GuiObject): GuiObject
	local cur: Instance? = gui
	while cur and cur ~= PlayerGui do
		if cur:IsA("GuiButton") then
			return cur
		end
		cur = cur.Parent
	end
	return gui
end

-- Skanowanie losowych GUI w PlayerGui (w tym świeżo spawnowanych)
local lastX2Click = 0
task.spawn(function()
	while true do
		if running and (os.clock() - lastX2Click) >= 0.4 then
			for _, obj in ipairs(PlayerGui:GetDescendants()) do
				if not running then break end
				if obj:IsA("GuiObject") and not obj:IsDescendantOf(ScreenGui) and not isBlocked(obj) then
					if matchesX2(obj) then
						local target = findGuiButtonAncestor(obj)
						if target.AbsoluteSize.X >= 10 and target.AbsoluteSize.Y >= 10 then
							local c = target.AbsolutePosition + (target.AbsoluteSize * 0.5)
							if c.X > 0 and c.Y > 0 then
								clickScreen(c.X, c.Y)
								lastX2Click = os.clock()
								break
							end
						end
					end
				end
			end
		end
		task.wait(0.15)
	end
end)

-- Skanowanie BillboardGui / SurfaceGui w workspace (gdy x2 spawnują się w świecie)
task.spawn(function()
	while true do
		if running and (os.clock() - lastX2Click) >= 0.6 then
			local cam = workspace.CurrentCamera
			if cam then
				for _, gui in ipairs(workspace:GetDescendants()) do
					if gui:IsA("BillboardGui") or gui:IsA("SurfaceGui") then
						if gui.Enabled and not isBlocked(gui) then
							for _, d in ipairs(gui:GetDescendants()) do
								if matchesX2(d) then
									local adornee = gui.Adornee
									local pos: Vector3?
									if adornee and adornee:IsA("BasePart") then
										pos = adornee.Position
									elseif gui.Parent and gui.Parent:IsA("BasePart") then
										pos = gui.Parent.Position
									end
									if pos then
										local sp, onScreen = cam:WorldToViewportPoint(pos)
										if onScreen and sp.Z > 0 then
											clickScreen(sp.X, sp.Y)
											lastX2Click = os.clock()
											break
										end
									end
								end
							end
						end
					end
				end
			end
		end
		task.wait(0.35)
	end
end)

-- Szybki wątek +20
task.spawn(function()
	while true do
		if running then
			for _, obj in ipairs(PlayerGui:GetDescendants()) do
				if not running then break end
				if (obj:IsA("TextLabel") or obj:IsA("TextBox")) and not isBlocked(obj) then
					if obj.Text:gsub("%s+", "") == "+20" then
						local c = obj.AbsolutePosition + (obj.AbsoluteSize * 0.5)
						if c.X > 0 and c.Y > 0 then
							clickScreen(c.X, c.Y)
							task.wait(0.5)
							break
						end
					end
				end
			end
		end
		task.wait(0.12)
	end
end)
