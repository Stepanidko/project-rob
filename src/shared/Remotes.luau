local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NAMES = {
	"ChooseTeam",
	"Assemble",
	"SaveRoute",
	"ChooseLaunch",
	"Launch",
	"FlightInput",
	"MgFire",
	"ManpadsFire",
	"Notify",
	"State",
	"OpenAssemble",
	"OpenLaptop",
	"OpenLaunch",
	"BeginFlight",
	"EndFlight",
}

local Remotes = {}

function Remotes.getFolder()
	local folder = ReplicatedStorage:FindFirstChild("Remotes")
	if folder then
		return folder
	end
	if RunService:IsServer() then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = ReplicatedStorage
		return folder
	end
	return ReplicatedStorage:WaitForChild("Remotes")
end

function Remotes.get(name)
	local folder = Remotes.getFolder()
	local remote = folder:FindFirstChild(name)
	if remote then
		return remote
	end
	if RunService:IsServer() then
		remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
		return remote
	end
	return folder:WaitForChild(name)
end

function Remotes.init()
	for _, name in NAMES do
		Remotes.get(name)
	end
end

return Remotes
