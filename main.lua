local TeleportService = game:GetService("TeleportService")
local GuiService = game:GetService("GuiService")

-- ============================================================
-- 1. TỰ ĐỘNG ĐĂNG NHẬP / VÀO LẠI GAME KHI CHẾT
-- ============================================================
local PLAY_KEYWORDS = {
	"play", "spawn", "enter", "join", "start", "deploy", "respawn", "continue",
	"vao game", "choi", "hoi sinh", "bat dau"
}

local AutoRejoinSys = {
	enabled = false,
	rejoinOnKick = false,
	deadSince = nil,
	rejoinCooldownUntil = 0,
	conns = {},
	_running = false,
}

local function isPlayButton(btn, ignoreGui)
	if not btn or not btn:IsA("GuiButton") or not btn.Visible then return false end
	if ignoreGui and btn:IsDescendantOf(ignoreGui) then return false end
	local txt = ""
	if btn:IsA("TextButton") then
		txt = string.lower(btn.Text or "")
	end
	local nameLow = string.lower(btn.Name or "")
	for _, kw in ipairs(PLAY_KEYWORDS) do
		if txt:find(kw, 1, true) or nameLow:find(kw, 1, true) then
			return true
		end
	end
	return false
end

local function fireGuiButton(btn)
	if not btn or not btn.Parent then return end
	pcall(function()
		if typeof(firesignal) == "function" then
			firesignal(btn.MouseButton1Click)
			firesignal(btn.Activated)
		end
	end)
	if VirtualInputMgr then
		local pos = btn.AbsolutePosition + (btn.AbsoluteSize * 0.5)
		pcall(function()
			VirtualInputMgr:SendMouseButtonEvent(pos.X, pos.Y, 0, true, game, 0)
			VirtualInputMgr:SendMouseButtonEvent(pos.X, pos.Y, 0, false, game, 0)
		end)
	end
end

local function tryClickPlayMenu(ignoreGui)
	local pg = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not pg then return false end
	local clicked = false
	for _, d in ipairs(pg:GetDescendants()) do
		if isPlayButton(d, ignoreGui) then
			fireGuiButton(d)
			clicked = true
		end
	end
	return clicked
end

local function restoreAfterRespawn(ignoreGui)
	task.wait(0.6)
	if not AutoRejoinSys.enabled then return end
	tryClickPlayMenu(ignoreGui)
	if FlySys and FlySys.enabled then
		pcall(function()
			FlySys:captureBaseAltitude()
			local h = getHumanoid()
			if h then h.PlatformStand = true; h.AutoRotate = false end
		end)
	end
	if BossFarmSys and BossFarmSys.enabled then
		pcall(function() BossFarmSys:start() end)
	elseif BountyFarmSys and BountyFarmSys.enabled then
		pcall(function() BountyFarmSys:start() end)
	end
end

function AutoRejoinSys:rejoinSameServer()
	local now = os.clock()
	if now < self.rejoinCooldownUntil then return end
	self.rejoinCooldownUntil = now + 8
	pcall(function()
		if game.JobId and game.JobId ~= "" then
			TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
		else
			TeleportService:Teleport(game.PlaceId, LocalPlayer)
		end
	end)
end

function AutoRejoinSys:start(ignoreGui)
	if self._running then return end
	self._running = true
	self.enabled = true
	self.deadSince = nil

	local function bindDied(hum)
		if not hum then return end
		table.insert(self.conns, hum.Died:Connect(function()
			if self.enabled then
				self.deadSince = os.clock()
				task.delay(0.5, function()
					if self.enabled then tryClickPlayMenu(ignoreGui) end
				end)
			end
		end))
	end

	table.insert(self.conns, LocalPlayer.CharacterAdded:Connect(function(char)
		self.deadSince = nil
		task.spawn(function() restoreAfterRespawn(ignoreGui) end)
		local hum = char:WaitForChild("Humanoid", 8)
		bindDied(hum)
	end))

	local curChar = getCharacter()
	if curChar then
		bindDied(curChar:FindFirstChildOfClass("Humanoid"))
	end

	table.insert(self.conns, GuiService.ErrorMessageChanged:Connect(function()
		if self.enabled and self.rejoinOnKick then
			self:rejoinSameServer()
		end
	end))
end

function AutoRejoinSys:stop()
	self.enabled = false
	self._running = false
	self.deadSince = nil
	for _, c in ipairs(self.conns) do
		pcall(function() c:Disconnect() end)
	end
	self.conns = {}
end

-- ============================================================
-- 2. SỬA LỖI QUÉT & TELE NPC CHỨC NĂNG
-- ============================================================
local NpcTpSys = {
	pool = {},
	selectedNpc = nil,
	lastScan = 0,
	status = "Chua chon NPC chuc nang",
}
local npcListUiRef = nil

local function hasNpcParentFolder(inst)
	local anc = inst and inst.Parent
	while anc and anc ~= workspace do
		local aLow = string.lower(anc.Name)
		if aLow == "npc" or aLow == "npcs"
			or aLow:find("shop", 1, true)
			or aLow:find("quest", 1, true)
			or aLow:find("vendor", 1, true)
			or aLow:find("merchant", 1, true)
			or aLow:find("trainer", 1, true)
			or matchNpcAlias(anc.Name) then
			return true
		end
		anc = anc.Parent
	end
	return false
end

local function hasKeywordMatch(name)
	local lower = string.lower(tostring(name or ""))
	if lower == "" then return false end
	for _, kw in ipairs(CONFIG.NpcExcludeKeywords) do
		if lower:find(kw, 1, true) then
			return true
		end
	end
	return false
end

local function getNpcTargetPart(npc)
	if not npc or not npc.Parent then return nil end
	local okDesc, inWs = pcall(function() return npc:IsDescendantOf(workspace) end)
	if not okDesc or not inWs then return nil end
	if npc:IsA("BasePart") then return npc end
	if npc:IsA("Model") then
		return modelRoot(npc)
	end
	if npc:IsA("ProximityPrompt") or npc:IsA("ClickDetector") or npc:IsA("Dialog") then
		local cur = npc.Parent
		while cur and cur ~= workspace do
			if cur:IsA("BasePart") then return cur end
			if cur:IsA("Model") then
				local r = modelRoot(cur)
				if r then return r end
			end
			if cur:IsA("Attachment") and cur.Parent and cur.Parent:IsA("BasePart") then
				return cur.Parent
			end
			cur = cur.Parent
		end
	end
	if npc:IsA("Folder") or npc:IsA("Configuration") then
		local mdl = npc:FindFirstChildWhichIsA("Model", true)
		if mdl then
			local r = modelRoot(mdl)
			if r then return r end
		end
		local part = npc:FindFirstChildWhichIsA("BasePart", true)
		if part then return part end
	end
	return nil
end

local function getNpcDisplayName(npc)
	if not npc then return "NPC" end
	local directAlias = matchNpcAlias(npc.Name)
	if directAlias then
		if npc:IsA("ProximityPrompt") and npc.ActionText ~= "" then
			return directAlias.display .. " [" .. npc.ActionText .. "]"
		end
		return directAlias.display
	end
	if npc:IsA("ProximityPrompt") or npc:IsA("ClickDetector") or npc:IsA("Dialog") then
		local parent = npc.Parent
		local pName = parent and normalizeName(parent.Name) or ""
		local actText = (npc:IsA("ProximityPrompt") and npc.ActionText ~= "" and npc.ActionText)
			or (npc:IsA("ProximityPrompt") and npc.ObjectText ~= "" and npc.ObjectText)
			or ""
		local actAlias = matchNpcAlias(actText)
		if actAlias then return actAlias.display end
		if pName ~= "" and pName ~= "Part" and pName ~= "HumanoidRootPart" and pName ~= "Attachment" then
			return actText ~= "" and (pName .. " [" .. actText .. "]") or pName
		end
		if actText ~= "" then return actText end
	end
	local n = normalizeName(npc.Name)
	return n ~= "" and n or "NPC"
end

local function isValidFunctionalNpc(npc)
	if not npc or not npc.Parent then return false end
	local okDesc, inWs = pcall(function() return npc:IsDescendantOf(workspace) end)
	if not okDesc or not inWs then return false end

	local myChar = getCharacter()
	if npc == myChar or (myChar and npc:IsDescendantOf(myChar)) then return false end
	if npc:IsA("Model") and Players:GetPlayerFromCharacter(npc) then return false end
	if npc:IsA("Model") and matchAllowedBoss(npc.Name) then return false end

	local root = getNpcTargetPart(npc)
	if not root then return false end

	if matchNpcAlias(npc.Name) or hasKeywordMatch(npc.Name) then
		return true
	end
	if npc:IsA("ProximityPrompt") or npc:IsA("ClickDetector") or npc:IsA("Dialog") then
		return true
	end
	if hasNpcParentFolder(npc) then
		return true
	end
	return false
end

local function refreshNpcList(force)
	if not npcListUiRef then return end
	if force then
		npcListUiRef.rebuild(NpcTpSys.pool, NpcTpSys.selectedNpc)
	else
		npcListUiRef.sync(NpcTpSys.pool, NpcTpSys.selectedNpc)
	end
end

function NpcTpSys:scanNpcs(deepScan)
	local found, seenRoots = {}, {}
	local function tryAdd(inst)
		if not isValidFunctionalNpc(inst) then return end
		local root = getNpcTargetPart(inst)
		if not root or seenRoots[root] then return end
		seenRoots[root] = true
		table.insert(found, inst)
	end

	for _, fname in ipairs(NPC_FOLDER_NAMES) do
		local folder = workspace:FindFirstChild(fname)
		if folder then
			for _, child in ipairs(folder:GetChildren()) do
				tryAdd(child)
			end
			for _, d in ipairs(folder:GetDescendants()) do
				if d:IsA("Model") or d:IsA("ProximityPrompt") or d:IsA("ClickDetector") or d:IsA("Dialog") then
					tryAdd(d)
				end
			end
		end
	end

	if deepScan or #found == 0 then
		local desc = workspace:GetDescendants()
		for i = 1, #desc do
			local d = desc[i]
			if d:IsA("ProximityPrompt") or d:IsA("ClickDetector") or d:IsA("Dialog") then
				local m = d:FindFirstAncestorOfClass("Model")
				if m and isValidFunctionalNpc(m) then
					tryAdd(m)
				else
					tryAdd(d)
				end
			elseif d:IsA("Model") and (matchNpcAlias(d.Name) or hasKeywordMatch(d.Name)) then
				tryAdd(d)
			end
		end
	end

	local hrp = getHRP()
	table.sort(found, function(a, b)
		local ra = getNpcTargetPart(a)
		local rb = getNpcTargetPart(b)
		local da = (hrp and ra) and (ra.Position - hrp.Position).Magnitude or math.huge
		local db = (hrp and rb) and (rb.Position - hrp.Position).Magnitude or math.huge
		return da < db
	end)

	self.pool = found
	self.lastScan = os.clock()

	local stillValid = false
	for _, item in ipairs(found) do
		if item == self.selectedNpc then
			stillValid = true
			break
		end
	end
	if not stillValid then
		self.selectedNpc = found[1]
	end

	if #found > 0 then
		self.status = string.format("Tim thay %d NPC • Chon: %s", #found, getNpcDisplayName(self.selectedNpc))
	else
		self.status = "Khong tim thay NPC chuc nang"
	end
	refreshNpcList(true)
	return found
end

function NpcTpSys:selectNpc(npc)
	if not npc then return end
	self.selectedNpc = npc
	self.status = "Da chon NPC: " .. getNpcDisplayName(npc)
	refreshNpcList(false)
end

function NpcTpSys:teleportToSelected()
	local npc = self.selectedNpc
	if not npc or not isValidFunctionalNpc(npc) then
		self:scanNpcs(false)
		npc = self.selectedNpc
	end
	if not npc or not isValidFunctionalNpc(npc) then
		self:scanNpcs(true)
		npc = self.selectedNpc
	end
	if not npc or not isValidFunctionalNpc(npc) then
		self.status = "Khong tim thay NPC chuc nang"
		notify("Khong tim thay NPC chuc nang", true)
		return false
	end

	local targetPart = getNpcTargetPart(npc)
	local hrp = getHRP()
	local hum = getHumanoid()
	if not targetPart or not hrp then
		self.status = "Khong xac dinh duoc vi tri NPC"
		notify("Khong xac dinh duoc vi tri NPC", true)
		return false
	end

	NoclipManager:acquire()
	task.delay(1.2, function()
		pcall(function() NoclipManager:release() end)
	end)

	local look = targetPart.CFrame.LookVector
	local flatLook = Vector3.new(look.X, 0, look.Z)
	local fwd = flatLook.Magnitude < 0.05 and Vector3.new(0, 0, -1) or flatLook.Unit
	local dest = targetPart.Position + fwd * 4 + Vector3.new(0, 2, 0)
	pcall(function()
		if hum then
			hum.PlatformStand = false
			hum.Sit = false
		end
		hrp.Anchored = false
		hrp.CFrame = CFrame.lookAt(dest, Vector3.new(targetPart.Position.X, dest.Y, targetPart.Position.Z))
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
	end)

	local name = getNpcDisplayName(npc)
	self.status = "Da tele toi: " .. name
	notify("Da tele toi NPC: " .. name)
	return true
end
