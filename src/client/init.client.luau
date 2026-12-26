local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera
local Config = require(game.ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Remotes = require(game.ReplicatedStorage.Shared.Remotes)

local gui = Instance.new("ScreenGui")
gui.Name = "OstrovaHud"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local function panel(name, size, pos)
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = size
	f.Position = pos
	f.BackgroundColor3 = Color3.fromRGB(16, 18, 22)
	f.BackgroundTransparency = 0.12
	f.BorderSizePixel = 0
	f.Visible = false
	f.Parent = gui
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 10)
	c.Parent = f
	return f
end

local function text(parent, props)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = props.Font or Enum.Font.Gotham
	t.TextColor3 = props.Color or Color3.new(1, 1, 1)
	t.TextScaled = props.Scaled ~= false
	t.TextXAlignment = props.Align or Enum.TextXAlignment.Left
	t.Text = props.Text or ""
	t.Size = props.Size
	t.Position = props.Position or UDim2.new()
	t.Parent = parent
	return t
end

local function button(parent, label, size, pos, color)
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = color or Color3.fromRGB(52, 92, 140)
	b.Text = label
	b.Font = Enum.Font.GothamBold
	b.TextScaled = true
	b.TextColor3 = Color3.new(1, 1, 1)
	b.AutoButtonColor = true
	b.Parent = parent
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = b
	return b
end

-- Start menu
local menu = Instance.new("Frame")
menu.Name = "StartMenu"
menu.Size = UDim2.fromScale(1, 1)
menu.BackgroundColor3 = Color3.new(0, 0, 0)
menu.BorderSizePixel = 0
menu.Parent = gui

local viewport = Instance.new("ViewportFrame")
viewport.Name = "SidePreview"
viewport.Size = UDim2.new(0.46, 0, 0.78, 0)
viewport.Position = UDim2.new(0.03, 0, 0.12, 0)
viewport.BackgroundTransparency = 1
viewport.Parent = menu
local worldModel = Instance.new("WorldModel")
worldModel.Parent = viewport
local viewCam = Instance.new("Camera")
viewCam.Parent = viewport
viewport.CurrentCamera = viewCam
viewCam.CFrame = CFrame.lookAt(Vector3.new(2, 10, 42), Vector3.new(2, 3, 0))

local function menuPart(props)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.Material = props.Material or Enum.Material.SmoothPlastic
	part.Color = props.Color
	part.Size = props.Size
	part.CFrame = props.CFrame
	part.Name = props.Name
	part.Parent = worldModel
	return part
end

local function makeFigure(prefix, origin, uniform, helmet)
	local parts = {}
	local function add(name, size, offset, color)
		local part = menuPart({
			Name = prefix .. name,
			Size = size,
			Color = color,
			CFrame = origin * CFrame.new(offset),
		})
		table.insert(parts, part)
		return part
	end
	add("Torso", Vector3.new(2, 2, 1), Vector3.new(0, 3, 0), uniform)
	add("Head", Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 4.6, 0), Color3.fromRGB(214, 184, 150))
	add("Helmet", Vector3.new(1.35, 0.55, 1.35), Vector3.new(0, 5.15, 0), helmet)
	add("ArmL", Vector3.new(0.7, 2, 0.7), Vector3.new(-1.4, 3, 0), uniform)
	add("ArmR", Vector3.new(0.7, 2, 0.7), Vector3.new(1.4, 3, 0), uniform)
	add("LegL", Vector3.new(0.8, 2, 0.8), Vector3.new(-0.5, 1, 0), uniform)
	add("LegR", Vector3.new(0.8, 2, 0.8), Vector3.new(0.5, 1, 0), uniform)
	return parts
end

local attackerParts = makeFigure("Atk", CFrame.new(-3.2, 0, 1), Color3.fromRGB(92, 78, 52), Color3.fromRGB(64, 58, 40))
local defenderParts = makeFigure("Def", CFrame.new(-3.2, 0, 1), Color3.fromRGB(42, 58, 86), Color3.fromRGB(28, 36, 52))
local defenderGun = menuPart({
	Name = "DefGun",
	Size = Vector3.new(0.28, 0.28, 2.4),
	Color = Color3.fromRGB(28, 30, 32),
	Material = Enum.Material.Metal,
	CFrame = CFrame.new(-1.5, 3.15, -0.4),
})
table.insert(defenderParts, defenderGun)
for _, part in defenderParts do
	part.Transparency = 1
end

local map = Workspace:WaitForChild("Map")
local function clonePreview(name, cf)
	local source = map:FindFirstChild(name)
	if not source then
		return nil
	end
	local clone = source:Clone()
	for _, item in clone:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
		elseif item:IsA("BillboardGui") or item:IsA("ProximityPrompt") then
			item:Destroy()
		end
	end
	if clone:IsA("BasePart") then
		clone.Anchored = true
	end
	clone.Parent = worldModel
	if clone:IsA("Model") then
		clone:PivotTo(cf)
	elseif clone:IsA("BasePart") then
		clone.CFrame = cf
	end
	return clone
end

local preview = {
	clonePreview("Display_sokol", CFrame.new(2.5, 5.5, -4)),
	clonePreview("Display_korshun", CFrame.new(6.5, 6.2, -6)),
	clonePreview("Display_grif", CFrame.new(4, 4.2, 2)),
	clonePreview("LaunchPickup", CFrame.new(1.5, 1.6, 6) * CFrame.Angles(0, math.rad(90), 0)),
}
local defenderPreview = {
	clonePreview("PickupMG1", CFrame.new(3, 2.2, 3) * CFrame.Angles(0, math.rad(110), 0)),
}
local muzzle = menuPart({
	Name = "Muzzle",
	Size = Vector3.new(0.4, 0.4, 1.4),
	Color = Color3.fromRGB(255, 210, 90),
	Material = Enum.Material.Neon,
	CFrame = CFrame.new(4.5, 3.4, 1),
})
muzzle.Transparency = 1

local highlights = {}
local function setAura(instances, color, enabled)
	for _, inst in instances do
		if inst then
			local hi = highlights[inst]
			if not hi then
				hi = Instance.new("Highlight")
				hi.FillTransparency = 0.65
				hi.OutlineTransparency = 0.1
				hi.Parent = inst
				highlights[inst] = hi
			end
			hi.FillColor = color
			hi.OutlineColor = color
			hi.Enabled = enabled
		end
	end
end

local function showSide(side)
	local attackers = side == "attackers"
	for _, part in attackerParts do
		part.Transparency = attackers and 0 or 1
	end
	for _, part in defenderParts do
		part.Transparency = attackers and 1 or 0
	end
	local function setShown(inst, shown)
		if not inst then
			return
		end
		for _, d in inst:GetDescendants() do
			if d:IsA("BasePart") and d.Name ~= "UavCradle" then
				d.Transparency = shown and (d:GetAttribute("MenuTransparency") or 0) or 1
			end
		end
		if inst:IsA("BasePart") then
			inst.Transparency = shown and 0 or 1
		end
	end
	for _, inst in preview do
		setShown(inst, attackers)
	end
	for _, inst in defenderPreview do
		setShown(inst, not attackers and side ~= nil)
	end
	muzzle.Transparency = 1
	setAura(attackerParts, Color3.fromRGB(220, 40, 40), false)
	setAura(defenderParts, Color3.fromRGB(40, 90, 220), false)
	setAura(preview, Color3.fromRGB(220, 40, 40), false)
	setAura(defenderPreview, Color3.fromRGB(40, 90, 220), false)
	if side == "attackers" then
		setAura(attackerParts, Color3.fromRGB(220, 40, 40), true)
		setAura(preview, Color3.fromRGB(220, 40, 40), true)
	elseif side == "defenders" then
		setAura(defenderParts, Color3.fromRGB(40, 90, 220), true)
		setAura(defenderPreview, Color3.fromRGB(40, 90, 220), true)
	end
end
for _, group in { preview, defenderPreview } do
	for _, inst in group do
		if inst then
			for _, d in inst:GetDescendants() do
				if d:IsA("BasePart") then
					d:SetAttribute("MenuTransparency", d.Transparency)
				end
			end
		end
	end
end
showSide("attackers")

local function countTeam(teamName)
	local n = 0
	for _, other in Players:GetPlayers() do
		if other.Team and other.Team.Name == teamName then
			n += 1
		end
	end
	return n
end

local function sideButton(title, subtitle, x)
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(220, 220)
	b.Position = UDim2.new(0.56, x, 0.38, 0)
	b.BackgroundColor3 = Color3.fromRGB(14, 14, 16)
	b.Text = ""
	b.AutoButtonColor = false
	b.Parent = menu
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(70, 70, 74)
	stroke.Thickness = 1
	stroke.Parent = b
	local count = text(b, {
		Text = "0",
		Size = UDim2.new(1, 0, 0.55, 0),
		Position = UDim2.fromOffset(0, 18),
		Align = Enum.TextXAlignment.Center,
		Font = Enum.Font.GothamBold,
	})
	text(b, {
		Text = title,
		Size = UDim2.new(1, -16, 0, 28),
		Position = UDim2.new(0, 8, 0.62, 0),
		Align = Enum.TextXAlignment.Center,
		Font = Enum.Font.GothamBold,
	})
	text(b, {
		Text = subtitle,
		Size = UDim2.new(1, -16, 0, 22),
		Position = UDim2.new(0, 8, 0.76, 0),
		Align = Enum.TextXAlignment.Center,
		Color = Color3.fromRGB(170, 170, 174),
	})
	return b, count
end

local atkBtn, atkCount = sideButton("НАПАДАЮЩИЕ", "range  monsters", 0)
local defBtn, defCount = sideButton("ЗАЩИТНИКИ", "defend  heroes", 250)

local function refreshCounts()
	atkCount.Text = tostring(countTeam(Config.Teams.Attackers))
	defCount.Text = tostring(countTeam(Config.Teams.Defenders))
end
refreshCounts()
Players.PlayerAdded:Connect(refreshCounts)
Players.PlayerRemoving:Connect(function()
	task.defer(refreshCounts)
end)

atkBtn.MouseEnter:Connect(function()
	showSide("attackers")
end)
defBtn.MouseEnter:Connect(function()
	showSide("defenders")
end)
atkBtn.MouseLeave:Connect(function()
	showSide("attackers")
end)
defBtn.MouseLeave:Connect(function()
	showSide("attackers")
end)

local function closeMenu()
	menu.Visible = false
	status.Visible = true
end
atkBtn.MouseButton1Click:Connect(function()
	Remotes.get("ChooseTeam"):FireServer(Config.Teams.Attackers)
	closeMenu()
end)
defBtn.MouseButton1Click:Connect(function()
	Remotes.get("ChooseTeam"):FireServer(Config.Teams.Defenders)
	closeMenu()
end)

task.spawn(function()
	while menu.Parent do
		if menu.Visible and muzzle.Transparency < 1 then
			muzzle.Transparency = 1
		elseif menu.Visible and defenderParts[1].Transparency < 1 then
			muzzle.Transparency = 0.1
			task.wait(0.05)
			muzzle.Transparency = 1
		end
		task.wait(0.12)
	end
end)

-- Status
local status = panel("Status", UDim2.fromOffset(360, 92), UDim2.fromOffset(18, 18))
status.Visible = false
local statusText = text(status, {
	Text = "Ожидание...",
	Size = UDim2.new(1, -20, 1, -16),
	Position = UDim2.fromOffset(10, 8),
})

local toast = text(gui, {
	Text = "",
	Size = UDim2.fromOffset(520, 36),
	Position = UDim2.new(0.5, -260, 0.86, 0),
	Align = Enum.TextXAlignment.Center,
	Font = Enum.Font.GothamBold,
})

local function showToast(msg)
	toast.Text = msg
	task.delay(3.2, function()
		if toast.Text == msg then
			toast.Text = ""
		end
	end)
end

-- Assemble
local assemble = panel("Assemble", UDim2.fromOffset(560, 420), UDim2.new(0.5, -280, 0.5, -210))
text(assemble, {
	Text = "Сборка БПЛА",
	Size = UDim2.new(1, -24, 0, 36),
	Position = UDim2.fromOffset(12, 10),
	Font = Enum.Font.GothamBold,
})
local chosenDrone = Config.Drones[1]
local chosenMod = chosenDrone.mods[1]
local assembleInfo = text(assemble, {
	Text = "",
	Size = UDim2.new(1, -24, 0, 70),
	Position = UDim2.fromOffset(12, 250),
})

local function refreshAssemble()
	assembleInfo.Text = chosenDrone.name .. " — " .. chosenDrone.role .. "\nМодификация: " .. chosenMod.name .. ". " .. chosenMod.blurb
end

for i, drone in Config.Drones do
	local b = button(assemble, drone.name, UDim2.fromOffset(160, 44), UDim2.fromOffset(20 + (i - 1) * 176, 60), Color3.fromRGB(64, 84, 62))
	b.MouseButton1Click:Connect(function()
		chosenDrone = drone
		chosenMod = drone.mods[1]
		refreshAssemble()
	end)
end

local modButtons = {}
for i = 1, 2 do
	local b = button(assemble, "Мод " .. i, UDim2.fromOffset(240, 44), UDim2.fromOffset(24 + (i - 1) * 260, 130), Color3.fromRGB(70, 70, 90))
	modButtons[i] = b
	b.MouseButton1Click:Connect(function()
		chosenMod = chosenDrone.mods[i] or chosenDrone.mods[1]
		refreshAssemble()
	end)
end

local function refreshModLabels()
	for i, b in modButtons do
		local mod = chosenDrone.mods[i]
		b.Text = mod and mod.name or "-"
		b.Visible = mod ~= nil
	end
end

local oldRefresh = refreshAssemble
refreshAssemble = function()
	refreshModLabels()
	oldRefresh()
end
refreshAssemble()

button(assemble, "Собрать", UDim2.fromOffset(180, 46), UDim2.fromOffset(24, 350), Color3.fromRGB(52, 120, 72)).MouseButton1Click:Connect(function()
	Remotes.get("Assemble"):FireServer(chosenDrone.id, chosenMod.id)
	assemble.Visible = false
end)
button(assemble, "Закрыть", UDim2.fromOffset(140, 46), UDim2.fromOffset(220, 350), Color3.fromRGB(70, 70, 74)).MouseButton1Click:Connect(function()
	assemble.Visible = false
end)

-- Laptop
local laptop = panel("Laptop", UDim2.fromOffset(620, 460), UDim2.new(0.5, -310, 0.5, -230))
text(laptop, {
	Text = "Полётное задание: клик по карте второго острова",
	Size = UDim2.new(1, -24, 0, 34),
	Position = UDim2.fromOffset(12, 8),
	Font = Enum.Font.GothamBold,
})
local mapBtn = Instance.new("TextButton")
mapBtn.Name = "Map"
mapBtn.Size = UDim2.fromOffset(580, 320)
mapBtn.Position = UDim2.fromOffset(20, 50)
mapBtn.BackgroundColor3 = Color3.fromRGB(46, 86, 58)
mapBtn.Text = ""
mapBtn.AutoButtonColor = false
mapBtn.Parent = laptop
local mapCorner = Instance.new("UICorner")
mapCorner.CornerRadius = UDim.new(0, 8)
mapCorner.Parent = mapBtn

local route = {}
local markers = {}

local function worldFromMap(x, y)
	local relX = math.clamp(x / mapBtn.AbsoluteSize.X, 0, 1)
	local relY = math.clamp(y / mapBtn.AbsoluteSize.Y, 0, 1)
	local span = Config.IslandSpan or 960
	local wx = Config.Island2.X - span / 2 + relX * span
	local wz = Config.Island2.Z - span / 2 + relY * span
	return Vector3.new(wx, 48, wz)
end

local function redrawRoute()
	for _, m in markers do
		m:Destroy()
	end
	table.clear(markers)
	for i, point in route do
		local span = Config.IslandSpan or 960
		local relX = (point.X - (Config.Island2.X - span / 2)) / span
		local relY = (point.Z - (Config.Island2.Z - span / 2)) / span
		local dot = Instance.new("Frame")
		dot.Size = UDim2.fromOffset(14, 14)
		dot.Position = UDim2.new(relX, -7, relY, -7)
		dot.BackgroundColor3 = Color3.fromRGB(230, 190, 70)
		dot.Parent = mapBtn
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = dot
		table.insert(markers, dot)
		local n = text(dot, {
			Text = tostring(i),
			Size = UDim2.fromScale(1, 1),
			Align = Enum.TextXAlignment.Center,
			Color = Color3.new(0, 0, 0),
		})
		n.TextScaled = true
	end
end

mapBtn.MouseButton1Click:Connect(function()
	if #route >= 8 then
		showToast("Максимум 8 точек")
		return
	end
	local mouse = Players.LocalPlayer:GetMouse()
	local x = mouse.X - mapBtn.AbsolutePosition.X
	local y = mouse.Y - mapBtn.AbsolutePosition.Y
	table.insert(route, worldFromMap(x, y))
	redrawRoute()
end)

button(laptop, "Сохранить маршрут", UDim2.fromOffset(220, 42), UDim2.fromOffset(20, 390), Color3.fromRGB(52, 120, 72)).MouseButton1Click:Connect(function()
	if #route < 1 then
		showToast("Поставьте хотя бы одну точку")
		return
	end
	Remotes.get("SaveRoute"):FireServer(route)
	laptop.Visible = false
end)
button(laptop, "Сброс", UDim2.fromOffset(120, 42), UDim2.fromOffset(256, 390), Color3.fromRGB(110, 80, 50)).MouseButton1Click:Connect(function()
	table.clear(route)
	redrawRoute()
end)
button(laptop, "Закрыть", UDim2.fromOffset(120, 42), UDim2.fromOffset(392, 390), Color3.fromRGB(70, 70, 74)).MouseButton1Click:Connect(function()
	laptop.Visible = false
end)

-- Launch choice
local launch = panel("Launch", UDim2.fromOffset(480, 240), UDim2.new(0.5, -240, 0.5, -120))
local launchTitle = text(launch, {
	Text = "Как запускать БПЛА?",
	Size = UDim2.new(1, -24, 0, 36),
	Position = UDim2.fromOffset(12, 12),
	Font = Enum.Font.GothamBold,
})
local launchHint = text(launch, {
	Text = "",
	Size = UDim2.new(1, -24, 0, 40),
	Position = UDim2.fromOffset(12, 50),
})
local catapultBtn = button(launch, "Пусковая установка", UDim2.fromOffset(200, 70), UDim2.fromOffset(28, 110), Color3.fromRGB(86, 96, 58))
local pickupBtn = button(launch, "Пусковой пикап", UDim2.fromOffset(200, 70), UDim2.fromOffset(250, 110), Color3.fromRGB(70, 86, 110))
catapultBtn.MouseButton1Click:Connect(function()
	Remotes.get("ChooseLaunch"):FireServer("catapult")
	launch.Visible = false
end)
pickupBtn.MouseButton1Click:Connect(function()
	Remotes.get("ChooseLaunch"):FireServer("vehicle")
	launch.Visible = false
end)

-- Flight HUD
local flightHud = panel("Flight", UDim2.fromOffset(420, 70), UDim2.new(0.5, -210, 0, 18))
local flightText = text(flightHud, {
	Text = "",
	Size = UDim2.new(1, -16, 1, -12),
	Position = UDim2.fromOffset(8, 6),
	Align = Enum.TextXAlignment.Center,
})

local flying = false
local controlMode = "manual"
local throttle = 0.7
local droneModel = nil

local function currentDrone()
	for _, model in CollectionService:GetTagged("ActiveDrone") do
		if model:GetAttribute("Owner") == player.UserId then
			return model
		end
	end
	return nil
end

Remotes.get("Notify").OnClientEvent:Connect(showToast)
Remotes.get("OpenAssemble").OnClientEvent:Connect(function()
	assemble.Visible = true
end)
Remotes.get("OpenLaptop").OnClientEvent:Connect(function(saved)
	route = {}
	if typeof(saved) == "table" then
		for _, p in saved do
			table.insert(route, p)
		end
	end
	redrawRoute()
	laptop.Visible = true
end)
Remotes.get("OpenLaunch").OnClientEvent:Connect(function(droneId)
	local canPickup = Config.canLaunchFromVehicle(droneId)
	pickupBtn.Visible = canPickup
	if canPickup then
		launchTitle.Text = "Как запускать БПЛА?"
		launchHint.Text = "Сокол и Коршун можно пустить с пикапа или с установки."
		catapultBtn.Position = UDim2.fromOffset(28, 110)
	else
		launchTitle.Text = "Запуск тяжёлого БПЛА"
		launchHint.Text = "Гриф стартует только с пусковой установки."
		catapultBtn.Position = UDim2.fromOffset(140, 110)
	end
	launch.Visible = true
end)
Remotes.get("BeginFlight").OnClientEvent:Connect(function(info)
	flying = true
	controlMode = info.control
	flightHud.Visible = true
	if controlMode == "manual" then
		flightText.Text = info.droneName .. " | WASD тангаж/рыскание, Q/E крен, R/F газ"
	else
		flightText.Text = info.droneName .. " | автомаршрут, наблюдайте полёт"
	end
	camera.CameraType = Enum.CameraType.Scriptable
end)
Remotes.get("EndFlight").OnClientEvent:Connect(function(reason)
	flying = false
	flightHud.Visible = false
	camera.CameraType = Enum.CameraType.Custom
	if reason then
		showToast(reason)
	end
end)
Remotes.get("State").OnClientEvent:Connect(function(payload)
	local m = math.floor(payload.timeLeft / 60)
	local s = payload.timeLeft % 60
	statusText.Text = string.format("%s\nВремя: %d:%02d\nЦелей на острове: %d", payload.phase, m, s, payload.targetsLeft)
end)

UserInputService.InputBegan:Connect(function(input, gp)
	if gp then
		return
	end
	if input.KeyCode == Enum.KeyCode.R then
		throttle = math.clamp(throttle + 0.1, 0.2, 1)
	elseif input.KeyCode == Enum.KeyCode.F then
		throttle = math.clamp(throttle - 0.1, 0.2, 1)
	elseif input.KeyCode == Enum.KeyCode.M then
		menu.Visible = not menu.Visible
		status.Visible = not menu.Visible
	end
end)

-- Defender MG / MANPADS
local mouseDown = false
UserInputService.InputBegan:Connect(function(input, gp)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		mouseDown = true
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		mouseDown = false
	end
end)

local function nearestDroneInFront()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return nil
	end
	local best, bestScore
	for _, model in CollectionService:GetTagged("ActiveDrone") do
		local body = model.PrimaryPart
		if body then
			local offset = body.Position - root.Position
			local dist = offset.Magnitude
			if dist < 700 then
				local look = camera.CFrame.LookVector
				local align = look:Dot(offset.Unit)
				if align > 0.82 then
					local score = dist / align
					if not bestScore or score < bestScore then
						best = model
						bestScore = score
					end
				end
			end
		end
	end
	return best
end

local manpadsLock = 0
RunService.RenderStepped:Connect(function(dt)
	if flying then
		droneModel = currentDrone()
		if droneModel and droneModel.PrimaryPart then
			local cf = droneModel.PrimaryPart.CFrame
			camera.CFrame = cf * CFrame.new(0, 3.2, 12)
		end
		if controlMode == "manual" then
			local pitch, yaw, roll = 0, 0, 0
			if UserInputService:IsKeyDown(Enum.KeyCode.W) then
				pitch -= 1
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.S) then
				pitch += 1
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.A) then
				yaw -= 1
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.D) then
				yaw += 1
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.Q) then
				roll -= 1
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.E) then
				roll += 1
			end
			Remotes.get("FlightInput"):FireServer({
				pitch = pitch,
				yaw = yaw,
				roll = roll,
				throttle = throttle,
			})
		end
	end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	if mouseDown and seat and seat.Name == "GunSeat" then
		local origin = seat.Position + Vector3.new(0, 2, 0)
		local dir = camera.CFrame.LookVector
		Remotes.get("MgFire"):FireServer(origin, dir)
	end

	local tool = character and character:FindFirstChild("ПЗРК")
	if tool and mouseDown then
		manpadsLock += dt
		local target = nearestDroneInFront()
		if target and manpadsLock >= Config.ManpadsLock then
			Remotes.get("ManpadsFire"):FireServer(target)
			manpadsLock = 0
			mouseDown = false
		end
	else
		manpadsLock = 0
	end
end)

-- initial state from folder if present
task.defer(function()
	local folder = game.ReplicatedStorage:WaitForChild("MatchState", 10)
	if folder then
		local phase = folder:WaitForChild("Phase").Value
		local timeLeft = folder:WaitForChild("TimeLeft").Value
		local targetsLeft = folder:WaitForChild("TargetsLeft").Value
		statusText.Text = string.format("%s\nВремя: %d:%02d\nЦелей на острове: %d", phase, math.floor(timeLeft / 60), timeLeft % 60, targetsLeft)
	end
end)

task.spawn(function()
	local mapFolder = Workspace:WaitForChild("Map")
	while true do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and not menu.Visible then
			for _, guiLabel in mapFolder:GetDescendants() do
				if guiLabel:IsA("BillboardGui") and guiLabel.Name == "Label" then
					local adornee = guiLabel.Parent
					if adornee and adornee:IsA("BasePart") then
						guiLabel.Enabled = (adornee.Position - root.Position).Magnitude <= 42
					end
				end
			end
		end
		task.wait(0.2)
	end
end)

print("[Ostrova] client ready")
