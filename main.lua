local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local MaterialService = game:GetService("MaterialService")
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

local function getGuiTargets()
	local targets = {}
	if type(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and typeof(hui) == "Instance" then
			table.insert(targets, hui)
		end
	end
	local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5)
	if pg then
		table.insert(targets, pg)
	end
	local okCg, cg = pcall(function()
		return game:GetService("CoreGui")
	end)
	if okCg and typeof(cg) == "Instance" then
		table.insert(targets, cg)
	end
	return targets
end

local CONFIG = {
	GuiName = "UtilityMenuGui",
	ToggleKey = Enum.KeyCode.RightShift,
	BlockKey = Enum.KeyCode.F,
	WalkSpeed = { Min = 1, Max = 500, Default = 16 },
	Jump = { Min = 1, Max = 500, Default = 50 },
	Fly = {
		SpeedMin = 8,
		SpeedMax = 500,
		SpeedDefault = 55,
		HeightMin = -30,
		HeightMax = 500,
		HeightDefault = 14,
		VerticalStep = 36,
		TurnSpeed = 18,
		PitchMaxDeg = 28,
	},
	AutoLoginRespawn = {
		AutoLoginOnStart = true,
		RestoreAfterRespawn = true,
		PlayKeywords = {
			"chơi", "choi", "play", "start", "enter", "vào game", "vao game",
			"join", "spawn", "deploy", "continue", "tiếp tục", "tiep tuc",
		},
		UseRatio = true,
		RatioX = 0.5112,
		RatioY = 0.6186,
		X = 1419,
		Y = 792,
		StartupDelay = 1.0,
		RespawnClickDelay = 0.65,
		RestoreDelay = 0.95,
		HoldTime = 0.06,
		RepeatCount = 2,
		RepeatInterval = 0.25,
	},
	RefreshInterval = 0.25,
	NotifyDuration = 2.5,
}

local function fireGuiConnections(btn)
	if not btn or type(getconnections) ~= "function" then return false end
	local fired = false
	for _, sigName in ipairs({ "MouseButton1Click", "MouseButton1Down", "Activated" }) do
		local ok, conns = pcall(getconnections, btn[sigName])
		if ok and type(conns) == "table" then
			for _, c in ipairs(conns) do
				if type(c.Fire) == "function" then
					pcall(c.Fire, c)
					fired = true
				elseif type(c.Function) == "function" then
					task.spawn(c.Function)
					fired = true
				end
			end
		end
	end
	return fired
end

local function fireMouseClickAt(px, py, holdTime, btn)
	local hold = math.max(0.02, tonumber(holdTime) or CONFIG.AutoLoginRespawn.HoldTime)
	local x = math.floor(tonumber(px) or CONFIG.AutoLoginRespawn.X)
	local y = math.floor(tonumber(py) or CONFIG.AutoLoginRespawn.Y)
	local sent = false

	if VirtualInputMgr then
		local okDown = pcall(function()
			VirtualInputMgr:SendMouseMoveEvent(x, y, game)
			VirtualInputMgr:SendMouseButtonEvent(x, y, 0, true, game, 0)
		end)
		if okDown then
			task.wait(hold)
			pcall(function()
				VirtualInputMgr:SendMouseButtonEvent(x, y, 0, false, game, 0)
			end)
			sent = true
		end
	end

	if type(mousemoveabs) == "function" then
		pcall(mousemoveabs, x, y)
	end
	if type(mouse1press) == "function" and type(mouse1release) == "function" then
		local ok = pcall(function()
			mouse1press()
			task.wait(hold)
			mouse1release()
		end)
		if ok then sent = true end
	elseif type(mouse1click) == "function" then
		local ok = pcall(mouse1click)
		if ok then sent = true end
	end

	if btn then
		if fireGuiConnections(btn) then
			sent = true
		end
		if typeof(btn.Activate) == "function" then
			pcall(function() btn:Activate() end)
			sent = true
		end
	end

	return sent
end
