local Ctx = _G.JH_Ctx or {}
_G.JH_Ctx = Ctx

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local LP = Players.LocalPlayer
local V_z = Vector3.zero
local C_n = CFrame.new
local s_l = string.lower
local t_w, t_s = task.wait, task.spawn

local Set = Ctx.Set
if Set then
	if Set.AutoPickup == nil then Set.AutoPickup = true end
	if Set.PickupHpThreshold == nil then Set.PickupHpThreshold = 0.7 end
	if Set.PickupDuration == nil then Set.PickupDuration = 0.2 end
end

local DropKeywords = {
	"health", "heal", "med", "hp", "regen",
	"ammo", "bullet", "mag", "drop", "pickup", "orb"
}

local AmmoKeywords = {
	"ammo", "bullet", "bullets", "mag", "magazine", "clip", "reserve"
}

local WeaponKeywords = {
	"weapon", "gun", "rifle", "pistol", "shotgun", "smg", "sniper", "tool", "equipped"
}

local function HasKeyword(text, list)
	if type(text) ~= "string" or text == "" then return false end
	local low = s_l(text)
	for i = 1, #list do
		if string.find(low, list[i], 1, true) then
			return true
		end
	end
	return false
end

local function DetectEquippedWeapon()
	local char = LP.Character
	if char then
		local tool = char:FindFirstChildOfClass("Tool")
		if tool then return tool.Name end
		for _, attrName in ipairs(char:GetAttributes()) do
			if HasKeyword(attrName, WeaponKeywords) then
				local val = char:GetAttribute(attrName)
				if type(val) == "string" and val ~= "" then
					return val
				end
			end
		end
	end

	local cam = Workspace.CurrentCamera
	if cam then
		for _, child in ipairs(cam:GetChildren()) do
			if child:IsA("Model") and HasKeyword(child.Name, WeaponKeywords) then
				return child.Name
			end
		end
	end

	return nil
end

local function DetectAmmoZero()
	local roots = {}
	if LP.Character then table.insert(roots, LP.Character) end
	local tool = LP.Character and LP.Character:FindFirstChildOfClass("Tool")
	if tool then table.insert(roots, tool) end
	local cam = Workspace.CurrentCamera
	if cam then table.insert(roots, cam) end

	for _, root in ipairs(roots) do
		for _, attrName in ipairs(root:GetAttributes()) do
			if HasKeyword(attrName, AmmoKeywords) then
				local v = root:GetAttribute(attrName)
				if type(v) == "number" and v <= 0 then
					return true
				end
			end
		end
		for _, desc in ipairs(root:GetDescendants()) do
			if desc:IsA("IntValue") or desc:IsA("NumberValue") then
				if HasKeyword(desc.Name, AmmoKeywords) and tonumber(desc.Value) and desc.Value <= 0 then
					return true
				end
			end
		end
	end

	return false
end

local function ShouldPickupNow(hum)
	if not hum or hum.Health <= 0 then return false end
	local ratio = hum.MaxHealth > 0 and (hum.Health / hum.MaxHealth) or 1
	local threshold = (Set and Set.PickupHpThreshold) or 0.7
	if ratio <= threshold then
		return true
	end
	if DetectAmmoZero() then
		return true
	end
	return false
end

local function LooksLikeDrop(inst)
	if not inst or not inst.Parent then return false end
	if HasKeyword(inst.Name, DropKeywords) then
		return true
	end
	if inst:IsA("BasePart") then
		for _, attrName in ipairs({"DropType", "PickupType", "ItemType", "Type"}) do
			local val = inst:GetAttribute(attrName)
			if type(val) == "string" and HasKeyword(val, DropKeywords) then
				return true
			end
		end
	end
	return false
end

local function GetDropPosition(inst)
	if inst:IsA("BasePart") then
		return inst.Position
	elseif inst:IsA("Model") then
		local pri = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
		if pri then return pri.Position end
	end
	return nil
end

local function FindNearestDrop(maxDist)
	local char = LP.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return nil end

	local bestPos, bestDist = nil, maxDist or 140
	for _, desc in ipairs(Workspace:GetDescendants()) do
		if LooksLikeDrop(desc) then
			local pos = GetDropPosition(desc)
			if pos then
				local dist = (pos - hrp.Position).Magnitude
				if dist <= bestDist then
					bestDist = dist
					bestPos = pos
				end
			end
		end
	end
	return bestPos
end

Ctx.FindNearestDrop = FindNearestDrop
Ctx.DetectEquippedWeapon = DetectEquippedWeapon
Ctx.DetectAmmoZero = DetectAmmoZero

t_s(function()
	while true do
		if not Set or Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then break end
		if Set.AutoPickup then
			pcall(function()
				local char = LP.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if hrp and hum and ShouldPickupNow(hum) then
					local dropPos = FindNearestDrop(140)
					if dropPos then
						Ctx.IsPickingUpDrop = true
						local dur = tonumber(Set.PickupDuration) or 0.2
						local deadline = os.clock() + dur
						while os.clock() < deadline do
							if not Set or Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token or not Set.AutoPickup then break end
							hrp.AssemblyLinearVelocity = V_z
							hrp.AssemblyAngularVelocity = V_z
							hrp.CFrame = C_n(dropPos + Vector3.new(0, 1.5, 0))
							t_w(0.025)
						end
						Ctx.IsPickingUpDrop = false
					else
						Ctx.IsPickingUpDrop = false
					end
				else
					Ctx.IsPickingUpDrop = false
				end
			end)
		else
			Ctx.IsPickingUpDrop = false
		end
		t_w(0.1)
	end
end)
