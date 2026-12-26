local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Teams = game:GetService("Teams")
local Workspace = game:GetService("Workspace")

local Config = require(game.ReplicatedStorage.Shared.Config)
local Remotes = require(game.ReplicatedStorage.Shared.Remotes)
local Models = require(script.Models)
local Vehicles = require(script.Vehicles)
local World = require(script.World)

Remotes.init()

local bound, worldOrErr = pcall(World.bind)
if not bound then
	warn("[Ostrova] world bind failed: ", worldOrErr)
	error(worldOrErr)
end
local world = worldOrErr
Vehicles.bind(world.map)
print("[Ostrova] static map ready")

local function ensureTeam(name, color)
	local team = Teams:FindFirstChild(name)
	if not team then
		team = Instance.new("Team")
		team.Name = name
		team.AutoAssignable = false
		team.Parent = Teams
	end
	team.TeamColor = color
	return team
end

local attackersTeam = ensureTeam(Config.Teams.Attackers, BrickColor.new("Bright red"))
local defendersTeam = ensureTeam(Config.Teams.Defenders, BrickColor.new("Bright blue"))

local stateFolder = Instance.new("Folder")
stateFolder.Name = "MatchState"
stateFolder.Parent = game.ReplicatedStorage

local function setState(name, className, value)
	local v = stateFolder:FindFirstChild(name)
	if not v then
		v = Instance.new(className)
		v.Name = name
		v.Parent = stateFolder
	end
	v.Value = value
	return v
end

setState("Phase", "StringValue", "Бой")
setState("TimeLeft", "IntValue", Config.RoundSeconds)
setState("AttackerScore", "IntValue", 0)
setState("TargetsLeft", "IntValue", #Config.Targets)

local playersState = {}
local drones = {}
local staged = {}
local lastMg = {}
local lastManpads = {}

local function notify(player, text)
	Remotes.get("Notify"):FireClient(player, text)
end

local function broadcastState()
	local payload = {
		phase = stateFolder.Phase.Value,
		timeLeft = stateFolder.TimeLeft.Value,
		targetsLeft = stateFolder.TargetsLeft.Value,
	}
	Remotes.get("State"):FireAllClients(payload)
end

local function playerData(player)
	local data = playersState[player]
	if not data then
		data = {
			team = nil,
			droneId = nil,
			modId = nil,
			control = nil,
			route = {},
			launch = nil,
			assembled = false,
			flying = false,
		}
		playersState[player] = data
	end
	return data
end

local function teleport(player, part)
	local character = player.Character
	if not character then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root then
		root.CFrame = part.CFrame + Vector3.new(0, 4, 0)
	end
end

local function livingTargets()
	local n = 0
	for _, target in world.targets do
		if target.Parent and (target:GetAttribute("Health") or 0) > 0 then
			n += 1
		end
	end
	return n
end

local function refreshTargets()
	stateFolder.TargetsLeft.Value = livingTargets()
	broadcastState()
end

local function resetTargets()
	for _, info in Config.Targets do
		local target = world.targets[info.id]
		if target then
			target:SetAttribute("Health", info.health)
			target.Transparency = 0
			target.CanCollide = true
			target.Color = target:GetAttribute("BaseColor") or target.Color
		end
	end
	refreshTargets()
end

for _, target in world.targets do
	target:SetAttribute("BaseColor", target.Color)
end

local function damageTarget(target, amount)
	if not target or not target.Parent then
		return
	end
	local health = (target:GetAttribute("Health") or 0) - amount
	target:SetAttribute("Health", math.max(0, health))
	if health <= 0 then
		target.Transparency = 0.55
		target.CanCollide = false
		target.Color = Color3.fromRGB(40, 40, 40)
		stateFolder.AttackerScore.Value += 1
		local boom = Instance.new("Explosion")
		boom.BlastPressure = 0
		boom.BlastRadius = 10
		boom.Position = target.Position
		boom.Parent = Workspace
	end
	refreshTargets()
end

local function makeDroneModel(droneCfg, owner)
	local model = Models.makeUav(droneCfg.id, Workspace, CFrame.new(), true)
	model.Name = "Drone_" .. owner.UserId
	model:SetAttribute("Owner", owner.UserId)
	model:SetAttribute("Health", droneCfg.health)
	model:SetAttribute("MaxHealth", droneCfg.health)
	CollectionService:AddTag(model, "ActiveDrone")
	return model
end

local function poseDrone(model, cf)
	model:PivotTo(cf)
end

local function destroyDrone(player, reason)
	local pack = drones[player]
	if pack then
		if pack.model then
			pack.model:Destroy()
		end
		drones[player] = nil
	end
	local data = playerData(player)
	data.flying = false
	data.assembled = false
	Remotes.get("EndFlight"):FireClient(player, reason or "Аппарат потерян")
	notify(player, reason or "Аппарат потерян. Можно собрать новый.")
end

local function explodeAt(position)
	local boom = Instance.new("Explosion")
	boom.BlastPressure = 0
	boom.BlastRadius = 12
	boom.Position = position
	boom.Parent = Workspace
end

local function clearStaged(player)
	local model = staged[player]
	if model then
		model:Destroy()
		staged[player] = nil
	end
end

local function cradleCf()
	return world.launchCradle.CFrame * CFrame.new(0, 0.8, 0) * CFrame.Angles(math.rad(-14), 0, 0)
end

local function placeStaged(player)
	local data = playerData(player)
	local model = staged[player]
	if not model or not data.assembled then
		return
	end
	if data.launch == "vehicle" and Config.canLaunchFromVehicle(data.droneId) then
		if data.droneId == "korshun" then
			local goal = cradleCf()
			model:PivotTo(goal * CFrame.new(0, 8, 0))
			task.spawn(function()
				for step = 1, 16 do
					if staged[player] ~= model or not model.Parent then
						return
					end
					model:PivotTo(goal * CFrame.new(0, 8 * (1 - step / 16), 0))
					task.wait(0.06)
				end
			end)
			notify(player, "Коршун опускают на направляющую пикапа.")
		else
			model:PivotTo(cradleCf())
			notify(player, "Сокол поставлен на направляющую пикапа.")
		end
	elseif data.launch == "catapult" or not Config.canLaunchFromVehicle(data.droneId) then
		local rail = world.map:FindFirstChild("CatapultRail")
		if rail then
			model:PivotTo(rail.CFrame * CFrame.new(0, 2.6, 24))
		else
			model:PivotTo(world.catapult.CFrame * CFrame.new(0, 8, 0))
		end
		notify(player, "БПЛА стоит на пусковой установке.")
	end
end

local function stageDrone(player)
	clearStaged(player)
	local data = playerData(player)
	local cfg = Config.getDrone(data.droneId)
	if not cfg then
		return
	end
	local model = Models.makeUav(cfg.id, Workspace, world.assembly.CFrame * CFrame.new(0, 3.2, 0), true)
	model.Name = "Staged_" .. player.UserId
	staged[player] = model
	if data.launch then
		placeStaged(player)
	end
end

local function spawnDrone(player)
	local data = playerData(player)
	local cfg = Config.getDrone(data.droneId)
	if not cfg then
		return
	end
	if drones[player] then
		destroyDrone(player, "Предыдущий аппарат снят")
	end
	clearStaged(player)

	local model = makeDroneModel(cfg, player)
	local startCf
	if data.launch == "vehicle" and world.launchCradle then
		if world.launchPreview then
			world.launchPreview.Parent = nil
		end
		startCf = world.launchCradle.CFrame * CFrame.new(0, 0.8, 0) * CFrame.Angles(math.rad(-16), 0, 0)
		Models.poseUavOnRail(model, world.launchCradle)
		notify(player, "БПЛА на направляющей пикапа. Пуск.")
	else
		local rail = world.map:FindFirstChild("CatapultRail")
		startCf = if rail then rail.CFrame * CFrame.new(0, 2.6, 24) else world.catapult.CFrame * CFrame.new(0, 8, 0)
		poseDrone(model, startCf)
	end

	drones[player] = {
		model = model,
		cfg = cfg,
		control = data.control,
		route = data.route,
		waypoint = 1,
		speed = cfg.speed * 0.2,
		input = { pitch = 0, yaw = 0, roll = 0, throttle = 0.7 },
		launched = false,
		launchT = 0,
		launchDir = startCf.LookVector,
	}

	data.flying = true
	Remotes.get("BeginFlight"):FireClient(player, {
		control = data.control,
		droneName = cfg.name,
	})
end

local function finishIfNeeded()
	if livingTargets() <= 0 then
		stateFolder.Phase.Value = "Нападающие выполнили задачу"
		broadcastState()
		task.delay(Config.IntermissionSeconds, function()
			stateFolder.Phase.Value = "Бой"
			stateFolder.TimeLeft.Value = Config.RoundSeconds
			stateFolder.AttackerScore.Value = 0
			resetTargets()
			for player in drones do
				destroyDrone(player, "Раунд обновлён")
			end
		end)
	end
end

local function stepDrone(player, pack, dt)
	local model = pack.model
	if not model or not model.PrimaryPart then
		return
	end
	local body = model.PrimaryPart
	local cf = body.CFrame

	if not pack.launched then
		pack.launchT += dt
		pack.speed = math.min(pack.cfg.speed, pack.speed + 58 * dt)
		local dir = pack.launchDir or cf.LookVector
		if playerData(player).launch ~= "vehicle" then
			dir = (world.catapult.CFrame.LookVector + Vector3.new(0, 0.14, 0)).Unit
		end
		poseDrone(model, CFrame.lookAt(cf.Position + dir * pack.speed * dt, cf.Position + dir * (pack.speed * dt + 8)))
		if pack.launchT > 1.8 then
			pack.launched = true
			if world.launchPreview then
				world.launchPreview.Parent = world.map
			end
		end
		return
	end

	local pos = cf.Position
	local look = cf.LookVector

	if pack.control == "auto" then
		local route = pack.route
		local wp = route[pack.waypoint]
		if not wp then
			-- dive nearest living target
			local nearest, nearestDist
			for _, target in world.targets do
				if (target:GetAttribute("Health") or 0) > 0 then
					local d = (target.Position - pos).Magnitude
					if not nearestDist or d < nearestDist then
						nearest = target
						nearestDist = d
					end
				end
			end
			if nearest then
				wp = nearest.Position
			else
				wp = pos + look * 40
			end
		end
		local desired = (wp - pos)
		if desired.Magnitude < 18 then
			pack.waypoint += 1
		end
		if desired.Magnitude > 0.1 then
			desired = desired.Unit
			look = look:Lerp(desired, math.clamp(pack.cfg.turn * dt, 0, 1)).Unit
		end
		pack.speed = pack.cfg.speed
	else
		local input = pack.input
		pack.speed = math.clamp(pack.speed + ((input.throttle or 0.6) - 0.5) * 40 * dt, pack.cfg.speed * 0.35, pack.cfg.speed)
		local yaw = -(input.yaw or 0) * pack.cfg.turn * dt
		local pitch = (input.pitch or 0) * pack.cfg.turn * 0.7 * dt
		local roll = -(input.roll or 0) * pack.cfg.turn * dt
		cf = cf * CFrame.Angles(pitch, yaw, roll)
		look = cf.LookVector
		pos = cf.Position
	end

	local newPos = pos + look * pack.speed * dt
	if newPos.Y < 2 then
		explodeAt(newPos)
		destroyDrone(player, "Аппарат столкнулся с водой")
		return
	end

	local rayParams = RaycastParams.new()
	rayParams.FilterDescendantsInstances = { model, player.Character }
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	local hit = Workspace:Raycast(pos, look * math.max(8, pack.speed * dt + 4), rayParams)
	if hit then
		local inst = hit.Instance
		explodeAt(hit.Position)
		if CollectionService:HasTag(inst, "StrikeTarget") then
			damageTarget(inst, pack.cfg.damage)
			destroyDrone(player, "Цель поражена")
			finishIfNeeded()
			return
		end
		if inst:IsDescendantOf(world.map) then
			destroyDrone(player, "Аппарат разбился")
			return
		end
	end

	poseDrone(model, CFrame.lookAt(newPos, newPos + look))
end

local function damageDrone(model, amount)
	local health = (model:GetAttribute("Health") or 0) - amount
	model:SetAttribute("Health", health)
	if health <= 0 then
		local ownerId = model:GetAttribute("Owner")
		for player, pack in drones do
			if player.UserId == ownerId then
				explodeAt(model.PrimaryPart.Position)
				destroyDrone(player, "Аппарат сбит защитой")
				return
			end
		end
	end
end

-- prompts
world.assembly.ProximityPrompt.Triggered:Connect(function(player)
	if player.Team ~= attackersTeam then
		notify(player, "Сборка доступна нападающим.")
		return
	end
	Remotes.get("OpenAssemble"):FireClient(player)
end)

world.laptop.ProximityPrompt.Triggered:Connect(function(player)
	if player.Team ~= attackersTeam then
		notify(player, "Ноутбук доступен нападающим.")
		return
	end
	local data = playerData(player)
	if not data.assembled then
		notify(player, "Сначала соберите БПЛА.")
		return
	end
	Remotes.get("OpenLaptop"):FireClient(player, data.route)
end)

local function tryLaunch(player)
	if player.Team ~= attackersTeam then
		notify(player, "Запуск доступен нападающим.")
		return
	end
	local data = playerData(player)
	if not data.assembled then
		notify(player, "Сначала соберите БПЛА.")
		return
	end
	if #data.route < 1 then
		notify(player, "Сначала задайте маршрут на ноутбуке.")
		return
	end
	if not data.launch then
		notify(player, "Выберите способ запуска.")
		return
	end
	if data.launch == "vehicle" and not Config.canLaunchFromVehicle(data.droneId) then
		notify(player, "Тяжёлый БПЛА запускается только с пусковой установки.")
		data.launch = "catapult"
		return
	end
	if data.flying then
		notify(player, "Аппарат уже в воздухе.")
		return
	end
	spawnDrone(player)
end

world.catapult.ProximityPrompt.Triggered:Connect(function(player)
	local data = playerData(player)
	if data.launch and data.launch ~= "catapult" then
		notify(player, "Вы выбрали запуск с пикапа.")
		return
	end
	data.launch = data.launch or "catapult"
	tryLaunch(player)
end)

world.launchTruck.PrimaryPart.ProximityPrompt.Triggered:Connect(function(player)
	local data = playerData(player)
	if data.assembled and not Config.canLaunchFromVehicle(data.droneId) then
		notify(player, "Гриф запускается только с пусковой установки.")
		return
	end
	if data.launch and data.launch ~= "vehicle" then
		notify(player, "Вы выбрали запуск с пусковой установки.")
		return
	end
	data.launch = data.launch or "vehicle"
	tryLaunch(player)
end)

for _, crate in world.manpads do
	crate.ProximityPrompt.Triggered:Connect(function(player)
		if player.Team ~= defendersTeam then
			notify(player, "ПЗРК доступен защитникам.")
			return
		end
		if player.Backpack:FindFirstChild("ПЗРК") or (player.Character and player.Character:FindFirstChild("ПЗРК")) then
			notify(player, "ПЗРК уже у вас.")
			return
		end
		local tool = Instance.new("Tool")
		tool.Name = "ПЗРК"
		tool.RequiresHandle = true
		tool.CanBeDropped = false
		local handle = Instance.new("Part")
		handle.Name = "Handle"
		handle.Size = Vector3.new(0.4, 0.4, 3.2)
		handle.Color = Color3.fromRGB(50, 58, 42)
		handle.Parent = tool
		tool.Parent = player.Backpack
		notify(player, "ПЗРК получен. Наведитесь на БПЛА и нажмите ЛКМ.")
	end)
end

Remotes.get("ChooseTeam").OnServerEvent:Connect(function(player, teamName)
	if teamName ~= Config.Teams.Attackers and teamName ~= Config.Teams.Defenders then
		return
	end
	local data = playerData(player)
	data.team = teamName
	if teamName == Config.Teams.Attackers then
		player.Neutral = false
		player.Team = attackersTeam
		teleport(player, world.attackerSpawn)
		notify(player, "Вы нападающий. Соберите БПЛА у стенда.")
	else
		player.Neutral = false
		player.Team = defendersTeam
		teleport(player, world.defenderSpawn)
		notify(player, "Вы защитник. Сядьте в пикап или возьмите ПЗРК.")
	end
end)

Remotes.get("Assemble").OnServerEvent:Connect(function(player, droneId, modId)
	if player.Team ~= attackersTeam then
		return
	end
	local drone = Config.getDrone(droneId)
	if not drone then
		return
	end
	local mod = Config.getMod(drone, modId)
	local data = playerData(player)
	data.droneId = drone.id
	data.modId = mod.id
	data.control = mod.control
	data.assembled = true
	if data.launch == "vehicle" and not Config.canLaunchFromVehicle(drone.id) then
		data.launch = nil
	end
	stageDrone(player)
	notify(player, drone.name .. " собран: " .. mod.name .. ". Откройте ноутбук.")
end)

Remotes.get("SaveRoute").OnServerEvent:Connect(function(player, route)
	if player.Team ~= attackersTeam then
		return
	end
	if typeof(route) ~= "table" then
		return
	end
	local clean = {}
	for _, point in route do
		if typeof(point) == "Vector3" and #clean < 8 then
			table.insert(clean, point)
		end
	end
	playerData(player).route = clean
	notify(player, "Маршрут сохранён: " .. #clean .. " точ.")
	Remotes.get("OpenLaunch"):FireClient(player, playerData(player).droneId)
end)

Remotes.get("ChooseLaunch").OnServerEvent:Connect(function(player, launchId)
	if launchId ~= "catapult" and launchId ~= "vehicle" then
		return
	end
	local data = playerData(player)
	if launchId == "vehicle" and not Config.canLaunchFromVehicle(data.droneId) then
		notify(player, "Тяжёлый БПЛА запускается только с пусковой установки.")
		return
	end
	data.launch = launchId
	placeStaged(player)
	if launchId == "catapult" then
		notify(player, "Идите к пусковой установке и запустите аппарат.")
	else
		notify(player, "Подойдите к пусковому пикапу. Сокол и Коршун стартуют с его направляющей.")
	end
end)

Remotes.get("Launch").OnServerEvent:Connect(function(player)
	tryLaunch(player)
end)

Remotes.get("FlightInput").OnServerEvent:Connect(function(player, input)
	local pack = drones[player]
	if not pack or pack.control ~= "manual" then
		return
	end
	if typeof(input) ~= "table" then
		return
	end
	pack.input = {
		pitch = math.clamp(tonumber(input.pitch) or 0, -1, 1),
		yaw = math.clamp(tonumber(input.yaw) or 0, -1, 1),
		roll = math.clamp(tonumber(input.roll) or 0, -1, 1),
		throttle = math.clamp(tonumber(input.throttle) or 0.6, 0, 1),
	}
end)

Remotes.get("MgFire").OnServerEvent:Connect(function(player, origin, direction)
	if player.Team ~= defendersTeam then
		return
	end
	if typeof(origin) ~= "Vector3" or typeof(direction) ~= "Vector3" then
		return
	end
	local now = os.clock()
	if lastMg[player] and now - lastMg[player] < Config.MgInterval then
		return
	end
	lastMg[player] = now

	local character = player.Character
	if not character then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	if not seat or seat.Name ~= "GunSeat" then
		return
	end

	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character, seat.Parent }
	params.FilterType = Enum.RaycastFilterType.Exclude
	local result = Workspace:Raycast(origin, direction.Unit * 900, params)
	if result then
		local model = result.Instance:FindFirstAncestorOfClass("Model")
		if model and CollectionService:HasTag(model, "ActiveDrone") then
			damageDrone(model, Config.MgDamage)
		end
	end
end)

Remotes.get("ManpadsFire").OnServerEvent:Connect(function(player, droneModel)
	if player.Team ~= defendersTeam then
		return
	end
	local now = os.clock()
	if lastManpads[player] and now - lastManpads[player] < 2.4 then
		return
	end
	lastManpads[player] = now
	if typeof(droneModel) ~= "Instance" or not droneModel:IsA("Model") then
		return
	end
	if not CollectionService:HasTag(droneModel, "ActiveDrone") then
		return
	end
	local character = player.Character
	if not character or not (character:FindFirstChild("ПЗРК") or player.Backpack:FindFirstChild("ПЗРК")) then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local body = droneModel.PrimaryPart
	if not root or not body then
		return
	end
	if (body.Position - root.Position).Magnitude > 700 then
		return
	end

	local missile = Instance.new("Part")
	missile.Name = "Interceptor"
	missile.Size = Vector3.new(0.4, 0.4, 2.2)
	missile.Color = Color3.fromRGB(220, 220, 210)
	missile.Anchored = true
	missile.CanCollide = false
	missile.CFrame = CFrame.lookAt(root.Position + Vector3.new(0, 2, 0), body.Position)
	missile.Parent = Workspace

	task.spawn(function()
		local t0 = os.clock()
		while missile.Parent and droneModel.Parent and body.Parent and os.clock() - t0 < 6 do
			local pos = missile.Position
			local target = body.Position
			local step = (target - pos)
			if step.Magnitude < 8 then
				damageDrone(droneModel, Config.ManpadsDamage)
				explodeAt(target)
				missile:Destroy()
				return
			end
			missile.CFrame = CFrame.lookAt(pos + step.Unit * 140 * 0.03, target)
			task.wait(0.03)
		end
		if missile.Parent then
			missile:Destroy()
		end
	end)
end)

Players.PlayerAdded:Connect(function(player)
	playerData(player)
	player.CharacterAdded:Connect(function()
		task.wait(0.2)
		local data = playerData(player)
		if data.team == Config.Teams.Attackers then
			player.Neutral = false
			player.Team = attackersTeam
			teleport(player, world.attackerSpawn)
		elseif data.team == Config.Teams.Defenders then
			player.Neutral = false
			player.Team = defendersTeam
			teleport(player, world.defenderSpawn)
		else
			teleport(player, world.lobby)
		end
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	if drones[player] then
		destroyDrone(player, "Игрок вышел")
	end
	clearStaged(player)
	playersState[player] = nil
	lastMg[player] = nil
	lastManpads[player] = nil
end)

for _, player in Players:GetPlayers() do
	playerData(player)
end

RunService.Heartbeat:Connect(function(dt)
	for player, pack in drones do
		stepDrone(player, pack, dt)
	end
end)

task.spawn(function()
	while true do
		task.wait(1)
		if stateFolder.Phase.Value == "Бой" then
			stateFolder.TimeLeft.Value = math.max(0, stateFolder.TimeLeft.Value - 1)
			if stateFolder.TimeLeft.Value <= 0 then
				stateFolder.Phase.Value = "Защитники удержали остров"
				broadcastState()
				task.wait(Config.IntermissionSeconds)
				stateFolder.Phase.Value = "Бой"
				stateFolder.TimeLeft.Value = Config.RoundSeconds
				stateFolder.AttackerScore.Value = 0
				resetTargets()
			else
				broadcastState()
			end
		end
	end
end)

refreshTargets()
print("[Ostrova] server ready")
