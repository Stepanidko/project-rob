local HttpService = game:GetService("HttpService")
local InsertService = game:GetService("InsertService")
local AssetService = game:GetService("AssetService")

local ids = {
	{ name = "FP-1", id = 107303582159754 },
	{ name = "Shahed-136", id = 110944741020703 },
	{ name = "F150-Raptor-2025", id = 125179009510819 },
}

local function countParts(root)
	local parts, meshes, scripts = 0, 0, 0
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
		end
		if d:IsA("MeshPart") then
			meshes += 1
		end
		if d:IsA("LuaSourceContainer") then
			scripts += 1
		end
	end
	return parts, meshes, scripts
end

local function bounds(root)
	local minV = Vector3.new(math.huge, math.huge, math.huge)
	local maxV = Vector3.new(-math.huge, -math.huge, -math.huge)
	local any = false
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			any = true
			local cf, size = d.CFrame, d.Size
			for _, sx in { -0.5, 0.5 } do
				for _, sy in { -0.5, 0.5 } do
					for _, sz in { -0.5, 0.5 } do
						local p = cf * Vector3.new(size.X * sx, size.Y * sy, size.Z * sz)
						minV = Vector3.new(math.min(minV.X, p.X), math.min(minV.Y, p.Y), math.min(minV.Z, p.Z))
						maxV = Vector3.new(math.max(maxV.X, p.X), math.max(maxV.Y, p.Y), math.max(maxV.Z, p.Z))
					end
				end
			end
		end
	end
	if not any then
		return nil
	end
	return minV, maxV, maxV - minV
end

local function tryLoad(id)
	local ok, result = pcall(function()
		return game:GetObjects("rbxassetid://" .. tostring(id))
	end)
	if ok and result and result[1] then
		return "GetObjects", result
	end
	local getErr = tostring(result)

	pcall(function()
		AssetService.AllowInsertFreeAssets = true
	end)
	local ok2, result2 = pcall(function()
		return AssetService:LoadAssetAsync(id)
	end)
	if ok2 and result2 then
		return "LoadAssetAsync", { result2 }
	end
	local loadErr = tostring(result2)

	local ok3, result3 = pcall(function()
		return InsertService:LoadAsset(id)
	end)
	if ok3 and result3 then
		return "InsertService", { result3 }
	end
	return nil, getErr .. " | " .. loadErr .. " | " .. tostring(result3)
end

print("LOAD_START")
print("writefile", typeof(writefile))
print("SerializationService", pcall(function()
	return game:GetService("SerializationService")
end))

for _, item in ids do
	local method, payload = tryLoad(item.id)
	if not method then
		print("FAIL", item.name, item.id, payload)
	else
		print("OK", item.name, item.id, method, #payload)
		for index, inst in payload do
			inst.Parent = workspace
			local parts, meshes, scripts = countParts(inst)
			local minV, maxV, size = bounds(inst)
			print(
				"MODEL",
				item.name,
				index,
				inst.ClassName,
				inst.Name,
				"parts",
				parts,
				"meshes",
				meshes,
				"scripts",
				scripts
			)
			if size then
				print(
					"BOUNDS",
					item.name,
					string.format("%.3f %.3f %.3f", size.X, size.Y, size.Z),
					string.format("minY %.3f", minV.Y)
				)
			end
			for _, d in inst:GetDescendants() do
				if d:IsA("LuaSourceContainer") then
					print("SCRIPT", item.name, d:GetFullName(), d.ClassName)
				end
			end
			local names = {}
			for _, child in inst:GetChildren() do
				table.insert(names, child.ClassName .. ":" .. child.Name)
			end
			print("CHILDREN", item.name, table.concat(names, " | "))
		end
	end
end

local serOk, serErr = pcall(function()
	local SerializationService = game:GetService("SerializationService")
	local folder = Instance.new("Folder")
	folder.Name = "ImportedAssets"
	for _, child in workspace:GetChildren() do
		if child.Name ~= "Map" and child.Name ~= "Camera" and child.Name ~= "Terrain" then
			child.Parent = folder
		end
	end
	local buf = SerializationService:SerializeInstancesAsync({ folder })
	print("SERIAL_LEN", buffer.len(buf))
end)
print("SERIAL", serOk, serErr)
print("LOAD_DONE")
