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

local function isShopPath(inst: Instance): boolean
	local cur: Instance? = inst
	while cur and cur ~= PlayerGui do
		local n = cur.Name:lower()
		if n:find("shop") or n:find("store") or n:find("market") or n:find("robux") or n:find("pass") then
			return true
		end
		cur = cur.Parent
	end
	return false
end

local function isVisibleGui(gui: GuiObject): boolean
	local cur: Instance? = gui
	while cur and cur ~= PlayerGui do
		if cur:IsA("GuiObject") and not cur.Visible then
			return false
		end
		if cur:IsA("ScreenGui") and not cur.Enabled then
			return false
		end
		cur = cur.Parent
	end
	return true
end

local function clickAt(x: number, y: number)
	VirtualInputManager:SendMouseButtonEvent(x, y, 0, true, game, 0)
	task.wait(0.03)
	VirtualInputManager:SendMouseButtonEvent(x, y, 0, false, game, 0)
end

-- 1. Szybki klik w +20
task.spawn(function()
	while true do
		if running then
			for _, obj in ipairs(PlayerGui:GetDescendants()) do
				if not running then break end
				if (obj:IsA("TextLabel") or obj:IsA("TextBox")) and not isShopPath(obj) and isVisibleGui(obj) then
					if obj.Text:gsub("%s+", "") == "+20" then
						local c = obj.AbsolutePosition + (obj.AbsoluteSize * 0.5)
						if c.X > 0 and c.Y > 0 then
							clickAt(c.X, c.Y)
							task.wait(0.5)
							break
						end
					end
				end
			end
		end
		task.wait(0.15)
	end
end)

-- 2. Klik w przycisk x2 po detekcji widocznego przycisku w prawym dolnym rogu (bez filtra nazwy/tekstu)
task.spawn(function()
	while true do
		if running then
			local cam = workspace.CurrentCamera
			local vp = cam and cam.ViewportSize or Vector2.new(1920, 1080)
			for _, obj in ipairs(PlayerGui:GetDescendants()) do
				if not running then break end
				if obj:IsA("GuiButton") and not obj:IsDescendantOf(ScreenGui) and not isShopPath(obj) and isVisibleGui(obj) then
					local size = obj.AbsoluteSize
					local pos = obj.AbsolutePosition + (size * 0.5)
					-- Kwadratowy/okrągły przycisk zbliżony do rozmiaru x2 na screenie
					local ratio = size.Y > 0 and (size.X / size.Y) or 0
					if size.X >= 60 and size.Y >= 60 and ratio > 0.75 and ratio < 1.35 then
						if pos.X > vp.X * 0.70 and pos.Y > vp.Y * 0.55 then
							clickAt(pos.X, pos.Y)
							task.wait(1.2)
							break
						end
					end
				end
			end
		end
		task.wait(0.4)
	end
end)
