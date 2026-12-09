local TeleportService = game:GetService("TeleportService")
local GuiService = game:GetService("GuiService")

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

local function isPlayButton(btn)
	if not btn or not btn:IsA("GuiButton") or not btn.Visible then return false end
	if btn:IsDescendantOf(screenGui) then return false end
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

local function tryClickPlayMenu()
	local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not pg then return false end
	local clicked = false
	for _, d in ipairs(pg:GetDescendants()) do
		if isPlayButton(d) then
			fireGuiButton(d)
			clicked = true
		end
	end
	return clicked
end

local function restoreAfterRespawn()
	task.wait(0.6)
	if not AutoRejoinSys.enabled then return end
	tryClickPlayMenu()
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

function AutoRejoinSys:start()
	if self._running then return end
	self._running = true
	self.enabled = true
	self.deadSince = nil

	table.insert(self.conns, LocalPlayer.CharacterAdded:Connect(function(char)
		self.deadSince = nil
		task.spawn(restoreAfterRespawn)
		local hum = char:WaitForChild("Humanoid", 8)
		if hum then
			hum.Died:Connect(function()
				if self.enabled then
					self.deadSince = os.clock()
					task.delay(0.5, function()
						if self.enabled then tryClickPlayMenu() end
					end)
				end
			end)
		end
	end))

	local curChar = getCharacter()
	if curChar then
		local curHum = curChar:FindFirstChildOfClass("Humanoid")
		if curHum then
			table.insert(self.conns, curHum.Died:Connect(function()
				if self.enabled then
					self.deadSince = os.clock()
					task.delay(0.5, function()
						if self.enabled then tryClickPlayMenu() end
					end)
				end
			end))
		end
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
