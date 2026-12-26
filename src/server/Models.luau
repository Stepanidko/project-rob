local Models = {}

local function p(props)
	local part = Instance.new("Part")
	part.Name = props.Name or "Part"
	part.Anchored = props.Anchored == true
	part.CanCollide = props.CanCollide ~= false
	part.Massless = props.Massless == true
	part.Material = props.Material or Enum.Material.SmoothPlastic
	part.Color = props.Color or Color3.fromRGB(120, 120, 120)
	part.Size = props.Size or Vector3.new(2, 2, 2)
	part.CFrame = props.CFrame or CFrame.new()
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if props.Shape then
		part.Shape = props.Shape
	end
	if props.Transparency then
		part.Transparency = props.Transparency
	end
	part.Parent = props.Parent
	return part
end

local function weld(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = a
	return w
end

local function finish(model, primary, anchored)
	model.PrimaryPart = primary
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = anchored
			if d ~= primary then
				weld(primary, d)
			end
		end
	end
	return model
end

function Models.makeUav(droneId, parent, cf, anchored)
	local model = Instance.new("Model")
	model.Name = "UAV_" .. droneId
	model.Parent = parent

	local palette = {
		sokol = {
			body = Color3.fromRGB(214, 196, 150),
			wing = Color3.fromRGB(232, 220, 176),
			accent = Color3.fromRGB(196, 92, 48),
			dark = Color3.fromRGB(36, 38, 34),
		},
		korshun = {
			body = Color3.fromRGB(92, 104, 112),
			wing = Color3.fromRGB(64, 74, 82),
			accent = Color3.fromRGB(186, 78, 46),
			dark = Color3.fromRGB(28, 30, 32),
		},
		grif = {
			body = Color3.fromRGB(58, 68, 52),
			wing = Color3.fromRGB(42, 50, 40),
			accent = Color3.fromRGB(78, 118, 148),
			dark = Color3.fromRGB(24, 26, 24),
		},
	}
	local spec = palette[droneId] or palette.sokol
	local body

	local function add(name, size, offset, color, material, shape, rot)
		local partCf = cf * CFrame.new(offset)
		if rot then
			partCf *= rot
		end
		local part = p({
			Name = name,
			Parent = model,
			Shape = shape,
			Size = size,
			CFrame = partCf,
			Color = color,
			Material = material or Enum.Material.SmoothPlastic,
			Anchored = true,
			CanCollide = false,
		})
		if name == "Body" then
			body = part
		end
		return part
	end

	local yaw = CFrame.Angles(0, math.rad(90), 0)
	if droneId == "korshun" then
		local length, radius, span = 19.2, 1.08, 28.1
		add("Body", Vector3.new(14.2, radius * 2, radius * 2), Vector3.new(0, 0, -0.8), Color3.fromRGB(168, 172, 166), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder, yaw)
		add("Nose", Vector3.new(1.8, 1.8, 1.8), Vector3.new(0, -0.04, -length / 2 + 0.4), Color3.fromRGB(160, 164, 158), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		add("Camera", Vector3.new(1.15, 1.15, 1.15), Vector3.new(0, -radius - 0.5, -length * 0.28), Color3.fromRGB(20, 22, 24), Enum.Material.Glass, Enum.PartType.Ball)
		add("Wing", Vector3.new(span, 0.2, 3.2), Vector3.new(0, radius + 0.18, -0.3), Color3.fromRGB(150, 154, 148))
		add("Blister", Vector3.new(1.1, 0.42, 3.6), Vector3.new(0, radius + 0.12, 0.6), Color3.fromRGB(90, 94, 88), Enum.Material.Metal)
		add("BoomL", Vector3.new(0.36, 0.36, 10.8), Vector3.new(-2.7, 0.2, 4.0), Color3.fromRGB(140, 144, 138), Enum.Material.Metal)
		add("BoomR", Vector3.new(0.36, 0.36, 10.8), Vector3.new(2.7, 0.2, 4.0), Color3.fromRGB(140, 144, 138), Enum.Material.Metal)
		add("FinL", Vector3.new(0.12, 2.6, 1.7), Vector3.new(-2.7, 1.55, 8.8), Color3.fromRGB(150, 154, 148), Enum.Material.Metal)
		add("FinR", Vector3.new(0.12, 2.6, 1.7), Vector3.new(2.7, 1.55, 8.8), Color3.fromRGB(150, 154, 148), Enum.Material.Metal)
		add("TailWing", Vector3.new(5.8, 0.12, 1.5), Vector3.new(0, 2.6, 8.8), Color3.fromRGB(150, 154, 148))
		add("Nacelle", Vector3.new(1.4, 1.4, 2.1), Vector3.new(0, 0.04, length * 0.2), spec.dark, Enum.Material.Metal, Enum.PartType.Cylinder, yaw)
		add("Prop", Vector3.new(4.2, 0.08, 0.16), Vector3.new(0, 0.04, length * 0.2 + 1.3), Color3.fromRGB(22, 22, 22), Enum.Material.Metal)
		add("PropB", Vector3.new(0.16, 0.08, 4.2), Vector3.new(0, 0.04, length * 0.2 + 1.3), Color3.fromRGB(22, 22, 22), Enum.Material.Metal)
		add("GearL", Vector3.new(0.12, 1.5, 0.12), Vector3.new(-1.15, -radius - 0.65, 0.3), spec.dark, Enum.Material.Metal)
		add("GearR", Vector3.new(0.12, 1.5, 0.12), Vector3.new(1.15, -radius - 0.65, 0.3), spec.dark, Enum.Material.Metal)
		add("GearNose", Vector3.new(0.12, 1.55, 0.12), Vector3.new(0, -radius - 0.68, -4.1), spec.dark, Enum.Material.Metal)
		add("WheelL", Vector3.new(0.38, 0.82, 0.82), Vector3.new(-1.15, -radius - 1.5, 0.3), Color3.fromRGB(20, 20, 20), Enum.Material.Rubber, Enum.PartType.Cylinder)
		add("WheelR", Vector3.new(0.38, 0.82, 0.82), Vector3.new(1.15, -radius - 1.5, 0.3), Color3.fromRGB(20, 20, 20), Enum.Material.Rubber, Enum.PartType.Cylinder)
		add("WheelN", Vector3.new(0.32, 0.7, 0.7), Vector3.new(0, -radius - 1.56, -4.1), Color3.fromRGB(20, 20, 20), Enum.Material.Rubber, Enum.PartType.Cylinder)
	elseif droneId == "grif" then
		local length, radius, span = 21.3, 1.08, 39.4
		add("Body", Vector3.new(15.6, radius * 2, radius * 2), Vector3.new(0, 0, -1.3), Color3.fromRGB(92, 98, 86), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder, yaw)
		add("Nose", Vector3.new(1.9, 1.7, 2.4), Vector3.new(0, -0.05, -length / 2 + 0.5), Color3.fromRGB(86, 92, 80), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		add("Camera", Vector3.new(1.15, 1.15, 1.15), Vector3.new(0, -radius - 0.52, -length * 0.26), Color3.fromRGB(18, 20, 22), Enum.Material.Glass, Enum.PartType.Ball)
		add("Wing", Vector3.new(span, 0.22, 3.2), Vector3.new(0, radius + 0.2, -0.4), Color3.fromRGB(78, 84, 74))
		add("BoomL", Vector3.new(0.36, 0.36, 11.2), Vector3.new(-2.35, 0.24, 4.4), Color3.fromRGB(84, 90, 78), Enum.Material.Metal)
		add("BoomR", Vector3.new(0.36, 0.36, 11.2), Vector3.new(2.35, 0.24, 4.4), Color3.fromRGB(84, 90, 78), Enum.Material.Metal)
		add("VtailL", Vector3.new(0.14, 5.2, 2.0), Vector3.new(-2.35, 2.35, 9.6), Color3.fromRGB(88, 94, 82), Enum.Material.Metal, nil, CFrame.Angles(0, 0, math.rad(-52)))
		add("VtailR", Vector3.new(0.14, 5.2, 2.0), Vector3.new(2.35, 2.35, 9.6), Color3.fromRGB(88, 94, 82), Enum.Material.Metal, nil, CFrame.Angles(0, 0, math.rad(52)))
		add("VtailJoin", Vector3.new(0.7, 0.22, 1.6), Vector3.new(0, 3.85, 9.6), Color3.fromRGB(88, 94, 82), Enum.Material.Metal)
		add("Nacelle", Vector3.new(1.3, 1.3, 2.2), Vector3.new(0, 0.06, length * 0.18), spec.dark, Enum.Material.Metal, Enum.PartType.Cylinder, yaw)
		add("Prop", Vector3.new(4.0, 0.08, 0.16), Vector3.new(0, 0.06, length * 0.18 + 1.3), Color3.fromRGB(20, 20, 20), Enum.Material.Metal)
		add("PropB", Vector3.new(0.16, 0.08, 4.0), Vector3.new(0, 0.06, length * 0.18 + 1.3), Color3.fromRGB(20, 20, 20), Enum.Material.Metal)
		add("PylonL", Vector3.new(0.2, 0.6, 0.95), Vector3.new(-6.4, -0.38, -0.3), spec.dark, Enum.Material.Metal)
		add("PylonR", Vector3.new(0.2, 0.6, 0.95), Vector3.new(6.4, -0.38, -0.3), spec.dark, Enum.Material.Metal)
		add("GearL", Vector3.new(0.14, 1.45, 0.14), Vector3.new(-1.15, -radius - 0.58, 0.15), spec.dark, Enum.Material.Metal)
		add("GearR", Vector3.new(0.14, 1.45, 0.14), Vector3.new(1.15, -radius - 0.58, 0.15), spec.dark, Enum.Material.Metal)
		add("GearNose", Vector3.new(0.14, 1.52, 0.14), Vector3.new(0, -radius - 0.62, -4.4), spec.dark, Enum.Material.Metal)
		add("WheelL", Vector3.new(0.4, 0.84, 0.84), Vector3.new(-1.15, -radius - 1.38, 0.15), Color3.fromRGB(18, 18, 18), Enum.Material.Rubber, Enum.PartType.Cylinder)
		add("WheelR", Vector3.new(0.4, 0.84, 0.84), Vector3.new(1.15, -radius - 1.38, 0.15), Color3.fromRGB(18, 18, 18), Enum.Material.Rubber, Enum.PartType.Cylinder)
		add("WheelN", Vector3.new(0.34, 0.72, 0.72), Vector3.new(0, -radius - 1.44, -4.4), Color3.fromRGB(18, 18, 18), Enum.Material.Rubber, Enum.PartType.Cylinder)
	else
		local length, radius, span = 6.2, 0.38, 10.6
		add("Body", Vector3.new(length, radius * 2, radius * 2), Vector3.zero, Color3.fromRGB(236, 236, 230), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder, yaw)
		add("Nose", Vector3.new(0.55, 0.55, 0.7), Vector3.new(0, 0, -length / 2 - 0.15), Color3.fromRGB(228, 228, 222), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		add("Spinner", Vector3.new(0.22, 0.22, 0.22), Vector3.new(0, 0, -length / 2 - 0.48), spec.dark, Enum.Material.Metal, Enum.PartType.Ball)
		add("Prop", Vector3.new(2.15, 0.05, 0.1), Vector3.new(0, 0, -length / 2 - 0.55), Color3.fromRGB(28, 28, 28), Enum.Material.Metal)
		add("PropB", Vector3.new(0.1, 0.05, 2.15), Vector3.new(0, 0, -length / 2 - 0.55), Color3.fromRGB(28, 28, 28), Enum.Material.Metal)
		add("Wing", Vector3.new(span, 0.08, 1.15), Vector3.new(0, radius + 0.08, 0.05), Color3.fromRGB(232, 232, 226))
		add("TailWing", Vector3.new(3.4, 0.07, 0.72), Vector3.new(0, 0.08, length / 2 - 0.28), Color3.fromRGB(226, 226, 220))
		add("Fin", Vector3.new(0.07, 1.35, 0.85), Vector3.new(0, 0.78, length / 2 - 0.22), Color3.fromRGB(220, 220, 214))
		add("Camera", Vector3.new(0.38, 0.38, 0.38), Vector3.new(0, -radius - 0.16, -length * 0.22), Color3.fromRGB(24, 26, 28), Enum.Material.Glass, Enum.PartType.Ball)
		add("Antenna", Vector3.new(0.05, 0.55, 0.05), Vector3.new(0, radius + 0.32, 0.6), spec.dark, Enum.Material.Metal)
		add("SkidL", Vector3.new(0.1, 0.08, 2.6), Vector3.new(-0.42, -radius - 0.42, 0.1), spec.dark, Enum.Material.Metal)
		add("SkidR", Vector3.new(0.1, 0.08, 2.6), Vector3.new(0.42, -radius - 0.42, 0.1), spec.dark, Enum.Material.Metal)
	end

	finish(model, body, anchored ~= false)
	return model
end

function Models.makeLaunchTruck(parent, cf)
	local model = Instance.new("Model")
	model.Name = "LaunchPickup"
	model.Parent = parent

	local paint = Color3.fromRGB(46, 54, 40)
	local dark = Color3.fromRGB(22, 24, 22)
	local steel = Color3.fromRGB(128, 132, 104)
	local glass = Color3.fromRGB(146, 184, 202)

	local chassis = p({
		Name = "Body",
		Parent = model,
		Size = Vector3.new(7.3, 1.25, 19.4),
		CFrame = cf,
		Color = paint,
		Material = Enum.Material.Metal,
		Anchored = true,
	})

	local function add(name, size, offset, color, material, transparency)
		return p({
			Name = name,
			Parent = model,
			Size = size,
			CFrame = cf * CFrame.new(offset),
			Color = color,
			Material = material or Enum.Material.Metal,
			Transparency = transparency,
			Anchored = true,
			CanCollide = transparency == nil,
		})
	end

	add("Hood", Vector3.new(6.7, 0.85, 5.4), Vector3.new(0, 1.15, -5.5), paint)
	add("HoodNose", Vector3.new(6.3, 0.55, 1.2), Vector3.new(0, 0.85, -8.3), paint)
	add("Grille", Vector3.new(5.2, 1.05, 0.18), Vector3.new(0, 0.95, -9.15), dark)
	add("Cabin", Vector3.new(6.8, 2.95, 6.4), Vector3.new(0, 2.48, -1.3), paint)
	add("Roof", Vector3.new(7.0, 0.22, 6.6), Vector3.new(0, 4.05, -1.3), dark)
	add("Windshield", Vector3.new(6.2, 1.55, 0.12), Vector3.new(0, 2.7, -4.4), glass, Enum.Material.Glass, 0.35)
	add("WindowL", Vector3.new(0.1, 1.15, 2.2), Vector3.new(-3.42, 2.65, -1.1), glass, Enum.Material.Glass, 0.35)
	add("WindowR", Vector3.new(0.1, 1.15, 2.2), Vector3.new(3.42, 2.65, -1.1), glass, Enum.Material.Glass, 0.35)
	add("Bumper", Vector3.new(7.22, 0.55, 0.7), Vector3.new(0, -0.05, -9.45), dark)
	add("Bed", Vector3.new(6.6, 0.24, 5.6), Vector3.new(0, 0.95, 5.5), dark, Enum.Material.DiamondPlate)
	add("BedWallL", Vector3.new(0.22, 1.15, 5.6), Vector3.new(-3.35, 1.55, 5.5), paint)
	add("BedWallR", Vector3.new(0.22, 1.15, 5.6), Vector3.new(3.35, 1.55, 5.5), paint)
	add("Tailgate", Vector3.new(6.5, 1.05, 0.2), Vector3.new(0, 1.5, 8.25), paint)
	add("FenderFL", Vector3.new(0.7, 0.7, 2.6), Vector3.new(-3.35, 0.85, -6.05), paint)
	add("FenderFR", Vector3.new(0.7, 0.7, 2.6), Vector3.new(3.35, 0.85, -6.05), paint)
	add("FenderRL", Vector3.new(0.7, 0.7, 2.6), Vector3.new(-3.35, 0.85, 6.05), paint)
	add("FenderRR", Vector3.new(0.7, 0.7, 2.6), Vector3.new(3.35, 0.85, 6.05), paint)

	local rail = p({
		Name = "LaunchRail",
		Parent = model,
		Size = Vector3.new(1.15, 0.22, 21.0),
		CFrame = cf * CFrame.new(0, 2.35, 3.6) * CFrame.Angles(math.rad(-14), 0, 0),
		Color = steel,
		Material = Enum.Material.Metal,
		Anchored = true,
	})
	add("RailLeft", Vector3.new(0.16, 0.38, 21.0), Vector3.zero, Color3.fromRGB(164, 168, 128))
	model.RailLeft.CFrame = rail.CFrame * CFrame.new(-0.58, 0.22, 0)
	add("RailRight", Vector3.new(0.16, 0.38, 21.0), Vector3.zero, Color3.fromRGB(164, 168, 128))
	model.RailRight.CFrame = rail.CFrame * CFrame.new(0.58, 0.22, 0)
	add("RailBrace", Vector3.new(0.28, 1.7, 0.28), Vector3.new(0, 1.7, 7.6), dark)
	add("Winch", Vector3.new(1.2, 0.85, 1.2), Vector3.new(0, 1.55, 1.5), Color3.fromRGB(50, 52, 46))
	add("HeadlightL", Vector3.new(0.7, 0.38, 0.16), Vector3.new(-2.4, 1.0, -9.2), Color3.fromRGB(240, 234, 196), Enum.Material.Glass)
	add("HeadlightR", Vector3.new(0.7, 0.38, 0.16), Vector3.new(2.4, 1.0, -9.2), Color3.fromRGB(240, 234, 196), Enum.Material.Glass)
	add("MirrorL", Vector3.new(0.7, 0.4, 0.16), Vector3.new(-3.9, 2.7, -3.3), dark)
	add("MirrorR", Vector3.new(0.7, 0.4, 0.16), Vector3.new(3.9, 2.7, -3.3), dark)
	add("StepL", Vector3.new(0.42, 0.16, 2.2), Vector3.new(-3.48, 0.05, -1.2), dark)
	add("StepR", Vector3.new(0.42, 0.16, 2.2), Vector3.new(3.48, 0.05, -1.2), dark)
	add("Exhaust", Vector3.new(0.22, 0.22, 2.8), Vector3.new(2.6, -0.4, 2.2), Color3.fromRGB(70, 70, 66))

	local seat = Instance.new("VehicleSeat")
	seat.Name = "DriveSeat"
	seat.Size = Vector3.new(2.0, 0.8, 2.0)
	seat.CFrame = cf * CFrame.new(-1.4, 1.85, -1.3)
	seat.Anchored = true
	seat.Parent = model

	local wheelIndex = 0
	for _, offset in {
		Vector3.new(-3.15, -1.05, -6.05),
		Vector3.new(3.15, -1.05, -6.05),
		Vector3.new(-3.15, -1.05, 6.05),
		Vector3.new(3.15, -1.05, 6.05),
	} do
		wheelIndex += 1
		p({
			Name = "Wheel" .. wheelIndex,
			Parent = model,
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(1.15, 2.92, 2.92),
			CFrame = cf * CFrame.new(offset),
			Color = Color3.fromRGB(16, 16, 16),
			Material = Enum.Material.Rubber,
			Anchored = true,
		})
	end

	local cradle = p({
		Name = "UavCradle",
		Parent = model,
		Size = Vector3.new(1.3, 0.2, 1.3),
		CFrame = rail.CFrame * CFrame.new(0, 0.55, 1.4),
		Transparency = 1,
		CanCollide = false,
		Anchored = true,
	})

	finish(model, chassis, true)
	model:SetAttribute("LaunchVehicle", true)
	return model, rail, cradle
end

function Models.poseUavOnRail(uav, cradle)
	uav:PivotTo(cradle.CFrame * CFrame.new(0, 0.8, 0) * CFrame.Angles(math.rad(-16), 0, 0))
end

return Models
