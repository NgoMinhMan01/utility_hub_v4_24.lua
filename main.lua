-- ============================================================
-- 1. SERVICES, CẤU HÌNH & HÀM HỖ TRỢ CỐT LÕI
-- ============================================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local MaterialService = game:GetService("MaterialService")
local TeleportService = game:GetService("TeleportService")
local GuiService = game:GetService("GuiService")

local VirtualInputMgr = nil
pcall(function()
	VirtualInputMgr = game:GetService("VirtualInputManager")
end)

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
	Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
	LocalPlayer = Players.LocalPlayer
end

local CONFIG = {
	GuiName = "UtilityMenuGui",
	ToggleKey = Enum.KeyCode.RightShift,
	RefreshInterval = 0.6,
	NotifyDuration = 2.5,
	NpcFolderNames = {
		"NPCs", "NPC", "Npcs", "Shops", "Shop", "Quests", "Quest",
		"Vendors", "Merchants", "Trainers",
	},
	NpcExcludeKeywords = {
		"shop", "quest", "vendor", "merchant", "npc", "dialog", "dialogue",
		"teleport", "spawn", "seller", "trader", "guide", "bank", "storage",
		"gacha", "spin", "craft", "upgrade", "smith", "blacksmith", "trainer",
	},
	PlayKeywords = {
		"play", "spawn", "enter", "join", "start", "deploy", "respawn", "continue",
		"vao game", "choi", "hoi sinh", "bat dau",
	},
}

local THEME = {
	Bg = Color3.fromRGB(15, 17, 23),
	Side = Color3.fromRGB(19, 22, 30),
	Card = Color3.fromRGB(26, 30, 40),
	CardHover = Color3.fromRGB(34, 39, 52),
	Stroke = Color3.fromRGB(44, 50, 66),
	Accent = Color3.fromRGB(96, 140, 255),
	Text = Color3.fromRGB(235, 238, 245),
	SubText = Color3.fromRGB(140, 148, 166),
	Off = Color3.fromRGB(52, 57, 72),
	Danger = Color3.fromRGB(225, 80, 80),
}

local function getCharacter()
	return LocalPlayer and LocalPlayer.Character or nil
end

local function getHumanoid()
	local c = getCharacter()
	return c and c:FindFirstChildOfClass("Humanoid") or nil
end

local function getHRP()
	local c = getCharacter()
	return c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChildWhichIsA("BasePart")) or nil
end

local function isAlive()
	local h = getHumanoid()
	return h ~= nil and h.Health > 0
end

local function modelRoot(model)
	if not model then return nil end
	if model:IsA("BasePart") then return model end
	if not model:IsA("Model") then return nil end
	return model:FindFirstChild("HumanoidRootPart")
		or model:FindFirstChild("Torso")
		or model:FindFirstChild("UpperTorso")
		or model:FindFirstChild("Head")
		or model.PrimaryPart
		or model:FindFirstChildWhichIsA("BasePart", true)
end

local function clamp(v, lo, hi)
	if v < lo then return lo end
	if v > hi then return hi end
	return v
end

local NotifyContainer
local notifyOrder = 0
local function notify(message, isError)
	if not NotifyContainer or not NotifyContainer.Parent then return end
	notifyOrder += 1
	local toast = Instance.new("Frame")
	toast.BackgroundColor3 = THEME.Card
	toast.Size = UDim2.fromOffset(0, 32)
	toast.AutomaticSize = Enum.AutomaticSize.X
	toast.LayoutOrder = notifyOrder
	toast.Parent = NotifyContainer

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.AutomaticSize = Enum.AutomaticSize.X
	lbl.Size = UDim2.fromScale(0, 1)
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 12
	lbl.TextColor3 = isError and THEME.Danger or THEME.Text
	lbl.Text = "  " .. tostring(message) .. "  "
	lbl.Parent = toast

	task.delay(CONFIG.NotifyDuration, function()
		if toast and toast.Parent then
			pcall(function() toast:Destroy() end)
		end
	end)
end

-- ============================================================
-- 2. NOCLIP MANAGER (DÙNG CHUNG CHO TELE NPC & FARM/FLY)
-- ============================================================
local NoclipManager = {
	_refCount = 0,
	_active = false,
	_saved = {},
	_parts = {},
	_conns = {},
	_charConn = nil,
}

function NoclipManager:_track(part)
	if not part:IsA("BasePart") or self._saved[part] then return end
	self._saved[part] = { collide = part.CanCollide, massless = part.Massless }
	table.insert(self._parts, part)
	pcall(function()
		part.CanCollide = false
		part.Massless = true
	end)
end

function NoclipManager:_bindChar(char)
	if self._charConn then self._charConn:Disconnect(); self._charConn = nil end
	self._parts = {}
	if not char then return end
	for _, d in ipairs(char:GetDescendants()) do self:_track(d) end
	self._charConn = char.DescendantAdded:Connect(function(d) self:_track(d) end)
end

function NoclipManager:_start()
	if self._active then return end
	self._active = true
	self:_bindChar(getCharacter())
	table.insert(self._conns, RunService.Stepped:Connect(function()
		local parts = self._parts
		for i = 1, #parts do
			local p = parts[i]
			if p.Parent and p.CanCollide then p.CanCollide = false end
		end
	end))
	table.insert(self._conns, LocalPlayer.CharacterAdded:Connect(function(char)
		self._saved = {}
		self:_bindChar(char)
	end))
end

function NoclipManager:_stop()
	if not self._active then return end
	self._active = false
	for _, c in ipairs(self._conns) do c:Disconnect() end
	self._conns = {}
	if self._charConn then self._charConn:Disconnect(); self._charConn = nil end
	for part, s in pairs(self._saved) do
		if part and part.Parent then
			pcall(function()
				part.CanCollide = s.collide
				part.Massless = s.massless
			end)
		end
	end
	self._saved = {}
	self._parts = {}
end

function NoclipManager:acquire()
	self._refCount += 1
	if self._refCount == 1 then self:_start() end
end

function NoclipManager:release()
	self._refCount = math.max(0, self._refCount - 1)
	if self._refCount == 0 then self:_stop() end
end

-- [ĐẶT CÁC MODULE KHÁC CỦA BẠN TẠI ĐÂY: FixLag, ESP, AimBot, BountyFarmSys, BossFarmSys, FlySys...]

-- ============================================================
-- 3. NPC CHỨC NĂNG TELEPORT SYSTEM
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
			or aLow:find("trainer", 1, true) then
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
	if npc:IsA("Model") then return modelRoot(npc) end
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
	if npc:IsA("ProximityPrompt") or npc:IsA("ClickDetector") or npc:IsA("Dialog") then
		local parent = npc.Parent
		local pName = parent and tostring(parent.Name) or ""
		local actText = (npc:IsA("ProximityPrompt") and npc.ActionText ~= "" and npc.ActionText)
			or (npc:IsA("ProximityPrompt") and npc.ObjectText ~= "" and npc.ObjectText)
			or ""
		if pName ~= "" and pName ~= "Part" and pName ~= "HumanoidRootPart" and pName ~= "Attachment" then
			return actText ~= "" and (pName .. " [" .. actText .. "]") or pName
		end
		if actText ~= "" then return actText end
	end
	local n = tostring(npc.Name or "")
	return n ~= "" and n or "NPC"
end

local function isValidFunctionalNpc(npc)
	if not npc or not npc.Parent then return false end
	local okDesc, inWs = pcall(function() return npc:IsDescendantOf(workspace) end)
	if not okDesc or not inWs then return false end

	local myChar = getCharacter()
	if npc == myChar or (myChar and npc:IsDescendantOf(myChar)) then return false end
	if npc:IsA("Model") and Players:GetPlayerFromCharacter(npc) then return false end

	local root = getNpcTargetPart(npc)
	if not root then return false end

	return hasKeywordMatch(npc.Name)
		or npc:IsA("ProximityPrompt")
		or npc:IsA("ClickDetector")
		or npc:IsA("Dialog")
		or hasNpcParentFolder(npc)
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

	for _, fname in ipairs(CONFIG.NpcFolderNames) do
		local folder = workspace:FindFirstChild(fname)
		if folder then
			for _, child in ipairs(folder:GetChildren()) do tryAdd(child) end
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
				if m and isValidFunctionalNpc(m) then tryAdd(m) else tryAdd(d) end
			elseif d:IsA("Model") and hasKeywordMatch(d.Name) then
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
		if item == self.selectedNpc then stillValid = true; break end
	end
	if not stillValid then self.selectedNpc = found[1] end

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

-- ============================================================
-- 4. AUTO RESPAWN / REJOIN KHI CHẾT
-- ============================================================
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
	local txt = btn:IsA("TextButton") and string.lower(btn.Text or "") or ""
	local nameLow = string.lower(btn.Name or "")
	for _, kw in ipairs(CONFIG.PlayKeywords) do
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
	-- Khôi phục trạng thái hệ thống khác nếu có khai báo ở phần trên
	if FlySys and FlySys.enabled then
		pcall(function()
			if FlySys.captureBaseAltitude then FlySys:captureBaseAltitude() end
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
-- 5. TẠO SCREENGUI AN TOÀN & NỐI CÁC ĐIỂM CẬP NHẬT
-- ============================================================
local function getGuiTargets()
	local targets = {}
	if type(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and typeof(hui) == "Instance" then table.insert(targets, hui) end
	end
	local okCg, cg = pcall(function() return game:GetService("CoreGui") end)
	if okCg and typeof(cg) == "Instance" then table.insert(targets, cg) end
	local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if pg then table.insert(targets, pg) end
	return targets
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = CONFIG.GuiName
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder = 999999

local function attachGui(gui)
	if not gui then return false end
	for _, target in ipairs(getGuiTargets()) do
		local ok = pcall(function()
			gui.Enabled = true
			gui.Parent = target
		end)
		if ok and gui.Parent == target then return true end
	end
	return false
end

attachGui(screenGui)

NotifyContainer = Instance.new("Frame")
NotifyContainer.BackgroundTransparency = 1
NotifyContainer.AnchorPoint = Vector2.new(0.5, 0)
NotifyContainer.Position = UDim2.new(0.5, 0, 0, 56)
NotifyContainer.Size = UDim2.new(1, 0, 0, 0)
NotifyContainer.Parent = screenGui

-- [GẮN CÁC TAB & NÚT UI CỦA BẠN TẠI ĐÂY, GÁN npcListUiRef VÀ NÚT BẬT/TẮT AutoRejoinSys]

screenGui.Destroying:Connect(function()
	pcall(function() AutoRejoinSys:stop() end)
	pcall(function() NoclipManager._refCount = 0; NoclipManager:_stop() end)
end)

task.spawn(function()
	while screenGui and screenGui.Parent do
		pcall(function()
			if not screenGui.Parent then attachGui(screenGui) end
			if AutoRejoinSys.enabled and not isAlive() then
				tryClickPlayMenu(screenGui)
				if AutoRejoinSys.rejoinOnKick then
					AutoRejoinSys.deadSince = AutoRejoinSys.deadSince or os.clock()
					if (os.clock() - AutoRejoinSys.deadSince) >= 12 then
						AutoRejoinSys:rejoinSameServer()
					end
				end
			end
		end)
		task.wait(CONFIG.RefreshInterval)
	end
end)

task.defer(function()
	pcall(function() NpcTpSys:scanNpcs(false) end)
end)
notify("Khung script san sang")
