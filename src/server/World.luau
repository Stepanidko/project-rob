local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local Config = require(game.ReplicatedStorage.Shared.Config)

local World = {}

local function need(parent, name)
	local inst = parent:FindFirstChild(name)
	if not inst then
		error("[Ostrova] missing map object: " .. name)
	end
	return inst
end

function World.bind()
	local map = Workspace:WaitForChild("Map", 10)
	if not map then
		error("[Ostrova] Workspace.Map is missing. Rebuild the place with Rojo.")
	end

	local targets = {}
	for _, info in Config.Targets do
		local target = need(map, info.id)
		target:SetAttribute("Health", info.health)
		target:SetAttribute("MaxHealth", info.health)
		target:SetAttribute("DisplayName", info.name)
		target:SetAttribute("BaseColor", target.Color)
		CollectionService:AddTag(target, "StrikeTarget")
		targets[info.id] = target
	end

	local spawn = need(map, "IslandSpawn")
	if spawn:IsA("SpawnLocation") then
		spawn.Neutral = false
		spawn.AllowTeamChangeOnTouch = false
	end

	local launchTruck = need(map, "LaunchPickup")
	local manpads = {
		need(map, "ManpadsCrate1"),
		need(map, "ManpadsCrate2"),
		need(map, "ManpadsCrate3"),
	}

	return {
		map = map,
		assembly = need(map, "AssemblyTable"),
		laptop = need(map, "Laptop"),
		catapult = need(map, "Catapult"),
		launchTruck = launchTruck,
		launchRail = need(launchTruck, "LaunchRail"),
		launchCradle = need(launchTruck, "UavCradle"),
		launchPreview = map:FindFirstChild("LaunchPreview"),
		attackerSpawn = need(map, "AttackerSpawn"),
		defenderSpawn = need(map, "DefenderSpawn"),
		lobby = need(map, "Lobby"),
		spawn = spawn,
		targets = targets,
		defenderTrucks = {
			need(map, "PickupMG1"),
			need(map, "PickupMG2"),
		},
		manpads = manpads,
	}
end

return World
