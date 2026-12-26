local Config = {}

Config.RoundSeconds = 8 * 60
Config.IntermissionSeconds = 12
Config.PrepHint = "Соберите БПЛА, задайте маршрут и запустите аппарат."

Config.Island1 = Vector3.new(-1200, 10, 0)
Config.Island2 = Vector3.new(1200, 10, 0)
Config.IslandSpan = 960

Config.Teams = {
	Attackers = "Нападающие",
	Defenders = "Защитники",
}

Config.Drones = {
	{
		id = "sokol",
		name = "Сокол",
		role = "Лёгкий разведчик-ударник",
		vehicleLaunch = true,
		speed = 92,
		turn = 2.4,
		health = 70,
		damage = 90,
		mods = {
			{ id = "fpv", name = "Ручное FPV", control = "manual", blurb = "Вы сами ведёте аппарат до цели." },
			{ id = "watch", name = "Камера наблюдения", control = "auto", blurb = "Маршрут летит сам, вы смотрите последствия." },
		},
	},
	{
		id = "korshun",
		name = "Коршун",
		role = "Средний ударный",
		vehicleLaunch = true,
		speed = 74,
		turn = 1.8,
		health = 110,
		damage = 140,
		mods = {
			{ id = "fpv", name = "Ручное FPV", control = "manual", blurb = "Полный контроль в полёте." },
			{ id = "route", name = "Автомаршрут", control = "auto", blurb = "Летит по точкам с ноутбука." },
		},
	},
	{
		id = "grif",
		name = "Гриф",
		role = "Тяжёлый носитель",
		vehicleLaunch = false,
		speed = 58,
		turn = 1.3,
		health = 160,
		damage = 190,
		mods = {
			{ id = "fpv", name = "Ручное FPV", control = "manual", blurb = "Медленнее, но живучее." },
			{ id = "route", name = "Автомаршрут", control = "auto", blurb = "Запуск и наблюдение за ударом." },
		},
	},
}

Config.Launch = {
	catapult = { id = "catapult", name = "Пусковая установка", blurb = "Старт с рельса у аэродрома. Для тяжёлого БПЛА это единственный способ." },
	vehicle = { id = "vehicle", name = "Пусковой пикап", blurb = "Старт с направляющей в кузове мощного пикапа. Только лёгкий и средний БПЛА." },
}

function Config.canLaunchFromVehicle(droneId)
	local drone = Config.getDrone(droneId)
	return drone ~= nil and drone.vehicleLaunch == true
end

Config.Targets = {
	{ id = "warehouse_a", name = "Склад А", health = 180 },
	{ id = "warehouse_b", name = "Склад Б", health = 180 },
	{ id = "fuel", name = "Топливный узел", health = 120 },
	{ id = "radar", name = "Радар", health = 90 },
	{ id = "power", name = "Подстанция", health = 140 },
	{ id = "bridge", name = "Мост", health = 220 },
}

Config.MgDamage = 9
Config.MgInterval = 0.09
Config.ManpadsDamage = 120
Config.ManpadsLock = 1.15

function Config.getDrone(id)
	for _, drone in Config.Drones do
		if drone.id == id then
			return drone
		end
	end
	return nil
end

function Config.getMod(drone, modId)
	for _, mod in drone.mods do
		if mod.id == modId then
			return mod
		end
	end
	return drone.mods[1]
end

return Config
