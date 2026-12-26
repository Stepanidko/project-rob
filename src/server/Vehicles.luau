local RunService = game:GetService("RunService")

local Vehicles = {}

local function attach(part, name, pos)
	local a = Instance.new("Attachment")
	a.Name = name
	a.Position = pos
	a.Parent = part
	return a
end

local function setup(model)
	if model:GetAttribute("DriveReady") then
		return
	end
	local chassis = model.PrimaryPart or model:FindFirstChild("Body")
	local seat = model:FindFirstChild("DriveSeat", true)
	if not chassis or not seat then
		return
	end

	local wheels = {}
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") and string.sub(child.Name, 1, 5) == "Wheel" then
			table.insert(wheels, child)
		end
	end
	if #wheels < 4 then
		return
	end

	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false
		end
	end

	table.sort(wheels, function(a, b)
		return a.Name < b.Name
	end)

	for index, wheel in wheels do
		wheel.CustomPhysicalProperties = PhysicalProperties.new(0.9, 1.4, 0.2, 1, 1)
		local chassisAttach = attach(chassis, "Susp" .. index, chassis.CFrame:PointToObjectSpace(wheel.Position + Vector3.new(0, 1.5, 0)))
		local wheelAttach = attach(wheel, "Hub", Vector3.zero)

		local spring = Instance.new("SpringConstraint")
		spring.Name = "Spring" .. index
		spring.Attachment0 = chassisAttach
		spring.Attachment1 = wheelAttach
		spring.FreeLength = 1.7
		spring.Stiffness = 9000
		spring.Damping = 450
		spring.LimitsEnabled = true
		spring.MinLength = 0.8
		spring.MaxLength = 2.6
		spring.Parent = chassis

		local motor = Instance.new("CylindricalConstraint")
		motor.Name = "Drive" .. index
		motor.Attachment0 = chassisAttach
		motor.Attachment1 = wheelAttach
		motor.ActuatorType = Enum.ActuatorType.Motor
		motor.MotorMaxTorque = 12000
		motor.AngularVelocity = 0
		motor.Parent = chassis
		wheel:SetAttribute("DriveIndex", index)
	end

	model:SetAttribute("DriveReady", true)

	RunService.Heartbeat:Connect(function()
		if not model.Parent or not seat.Parent then
			return
		end
		local throttle = seat.ThrottleFloat
		local steer = seat.SteerFloat
		for _, wheel in wheels do
			local index = wheel:GetAttribute("DriveIndex")
			local motor = chassis:FindFirstChild("Drive" .. tostring(index))
			if motor and motor:IsA("CylindricalConstraint") then
				motor.AngularVelocity = throttle * 28
			end
		end
		local yaw = steer * 0.045
		if math.abs(throttle) > 0.05 or math.abs(steer) > 0.05 then
			chassis.AssemblyAngularVelocity = Vector3.new(
				chassis.AssemblyAngularVelocity.X,
				chassis.AssemblyAngularVelocity.Y + yaw * math.clamp(chassis.AssemblyLinearVelocity.Magnitude / 18, 0.2, 1.4),
				chassis.AssemblyAngularVelocity.Z
			)
		end
		if throttle < -0.05 then
			chassis.AssemblyLinearVelocity = chassis.AssemblyLinearVelocity * 0.96
		end
	end)
end

function Vehicles.bind(map)
	for _, name in { "LaunchPickup", "PickupMG1", "PickupMG2" } do
		local model = map:FindFirstChild(name)
		if model then
			setup(model)
		end
	end
end

return Vehicles
