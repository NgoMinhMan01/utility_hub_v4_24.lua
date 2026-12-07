local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local MaterialService = game:GetService("MaterialService")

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

local BOSS_DB = {
    marco = {
        key = "marco",
        display = "Marco",
        map = "Dressrosa (Đồi hoa / Sunflower Hill)",
        minDmgReq = 800,
        phases = "2 giai đoạn: người (2.000 HP) & Phoenix (6.000 HP)",
        rewards = "Max 450 Gems & 15.000 EXP • 1% (2% 2x) trái Phoenix (min 800 DMG)",
        keywords = { "marco", "phoenix" },
    },
    katakuri = {
        key = "katakuri",
        display = "Katakuri",
        map = "Whole Cake",
        minDmgReq = 0,
        phases = "2 giai đoạn: Dough (P1) & Dough V2 (P2)",
        rewards = "Gems & EXP • 1% (2% 2x) trái Dough / Dough V2",
        keywords = { "katakuri", "dough" },
    },
    cake_queen = {
        key = "cake_queen",
        display = "Cake Queen",
        map = "Whole Cake (Cake Lair)",
        minDmgReq = 0,
        phases = "Boss khu vực Whole Cake",
        rewards = "Gems & EXP • 1% (2% 2x) trái Soul",
        keywords = { "cake queen", "cakequeen", "queen" },
    },
    kaido = {
        key = "kaido",
        display = "Kaido",
        map = "Wano / Onigashima (The Live Floor)",
        minDmgReq = 800,
        phases = "2 giai đoạn: Hassaikai (2.000 HP) & Rồng (10.000 HP)",
        rewards = "Max 550 Gems & 24.000 EXP • 1% (2% 2x) trái Dragon (min 800 DMG)",
        keywords = { "kaido", "dragon", "hassaikai" },
    },
}

local NPC_ALIAS_DB = {
    { key = "rayleigh", display = "Rayleigh (Rebirth)", keywords = { "rayleigh", "rebirth" } },
    { key = "kuma", display = "Kuma (Chuyển vùng)", keywords = { "kuma", "paw", "travel", "portal" } },
    { key = "momo", display = "Momonosuke (Momo / Awaken V2)", keywords = { "momonosuke", "momo", "awaken", "awakening", "v2" } },
    { key = "brulee", display = "Brûlée (Dough V2)", keywords = { "brulee", "brûlée", "mirror" } },
    { key = "gatz", display = "Gatz (Ranked)", keywords = { "gatz", "ranked", "colosseum" } },
    { key = "soru", display = "NPC dạy Soru", keywords = { "soru", "geppo", "haki" } },
    { key = "fusion", display = "Fusion NPC (DarkxQuake)", keywords = { "fusion", "darkxquake", "dark x quake", "darkquake", "dark", "quake", "fuse", "combine", "mix" } },
}

local function matchNpcAlias(rawName)
    local lower = string.lower(tostring(rawName or ""))
    if lower == "" then return nil end
    for _, entry in ipairs(NPC_ALIAS_DB) do
        for _, kw in ipairs(entry.keywords) do
            if lower:find(kw, 1, true) then
                return entry
            end
        end
    end
    return nil
end

local function matchAllowedBoss(name)
    local lower = string.lower(tostring(name or ""))
    if lower == "" then return nil end
    for _, entry in pairs(BOSS_DB) do
        for _, kw in ipairs(entry.keywords) do
            if lower:find(kw, 1, true) then
                return entry
            end
        end
    end
    return nil
end

local CONFIG = {
    GuiName = "UtilityMenuGui",
    ToggleKey = Enum.KeyCode.RightShift,
    BlockKey = Enum.KeyCode.F,
    WalkSpeed = { Min = 1, Max = 500, Default = 16 },
    Jump = { Min = 1, Max = 500, Default = 50 },
    BossTag = "BossEnemy",
    FallbackBossFolders = {
        "Bosses", "Boss", "Raids", "WorldBosses", "Enemies", "Enemy",
        "Monsters", "Monster", "Mobs", "Mob", "RaidBoss", "WorldBoss",
    },
    NpcExcludeKeywords = {
        "shop", "quest", "vendor", "merchant", "npc", "dialog", "dialogue",
        "teleport", "spawn", "seller", "trader", "guide", "bank", "storage",
        "gacha", "spin", "craft", "upgrade", "smith", "blacksmith", "trainer",
        "rayleigh", "rebirth", "kuma", "momonosuke", "momo", "awaken", "awakening",
        "brulee", "brûlée", "mirror", "gatz", "ranked", "colosseum",
        "soru", "fusion", "darkxquake", "dark x quake", "darkquake", "dark", "quake",
    },
    Combat = {
        Distance = 6,
        Angle = 30,
        StarAngle = 0,
        ElevationAngle = 30,
        HeightBoost = 1.5,
        BossEngageDist = 22,
        BossRetreatDist = 45,
        BossElevationAngle = 45,
        BossCastTime = 2.8,
        BossCooldown = 2.0,
        CastWaitAfterSlot = 0.25,
        SkillSwitchDelay = 0.12,
        ScreenClickInterval = 0.12,
        DefaultSkillCd = 0.65,
        ScreenCastDelay = 0.04,
        BlockRange = 45,
        MyAttackWindow = 1.6,
        MyHitMaxDist = 55,
        SkillOrder = {
            { slot = "1", key = Enum.KeyCode.One },
            { slot = "2", key = Enum.KeyCode.Two },
            { slot = "3", key = Enum.KeyCode.Three },
            { slot = "4", key = Enum.KeyCode.Four },
            { slot = "5", key = Enum.KeyCode.Five },
            { slot = "6", key = Enum.KeyCode.Six },
            { slot = "e", key = Enum.KeyCode.E },
            { slot = "g", key = Enum.KeyCode.G },
        },
    },
    ESP = {
        Color = Color3.fromRGB(0, 200, 255),
        BossColor = Color3.fromRGB(255, 65, 55),
        ShowName = true,
        ShowHealth = true,
        ShowDistance = true,
        SameTeamOnly = false,
    },
    Aim = {
        Fov = { Min = 30, Max = 500, Default = 150 },
        Smooth = 0.5,
        MaxDistance = 1500,
        CandidateRefresh = 0.25,
    },
    RefreshInterval = 0.25,
    NotifyDuration = 2.5,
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

local TWEEN_FAST = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local function tween(inst, props, info)
    pcall(function()
        TweenService:Create(inst, info or TWEEN_FAST, props):Play()
    end)
end

local function new(class, props)
    local ok, inst = pcall(Instance.new, class)
    if not ok or not inst then return nil end
    if inst:IsA("GuiObject") then inst.BorderSizePixel = 0 end
    local parent = props and props.Parent or nil
    if props then
        for k, v in pairs(props) do
            if k ~= "Parent" then
                pcall(function() inst[k] = v end)
            end
        end
    end
    if parent then
        pcall(function() inst.Parent = parent end)
    end
    return inst
end

local function corner(parent, radius)
    return new("UICorner", { CornerRadius = UDim.new(0, radius or 6), Parent = parent })
end

local function stroke(parent, color, thickness, transparency)
    return new("UIStroke", {
        Color = color or THEME.Stroke,
        Thickness = thickness or 1,
        Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Parent = parent,
    })
end

local function padding(parent, top, right, bottom, left)
    return new("UIPadding", {
        PaddingTop = UDim.new(0, top),
        PaddingRight = UDim.new(0, right),
        PaddingBottom = UDim.new(0, bottom),
        PaddingLeft = UDim.new(0, left),
        Parent = parent,
    })
end

for _, target in ipairs(getGuiTargets()) do
    for _, child in ipairs(target:GetChildren()) do
        if child.Name == CONFIG.GuiName then
            pcall(function() child:Destroy() end)
        end
    end
end

local function getCharacter() return LocalPlayer and LocalPlayer.Character or nil end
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
local function normalizeName(n)
    local entry = matchAllowedBoss(n)
    if entry then return entry.display end
    local npcAlias = matchNpcAlias(n)
    if npcAlias then return npcAlias.display end
    return (tostring(n or ""):gsub("%s*%(%d+%)%s*$", ""))
end
local function detectBossPhaseLabel(model, hum)
    local entry = matchAllowedBoss(model and model.Name)
    local maxHp = hum and (tonumber(hum.MaxHealth) or 0) or 0
    local hp = hum and (tonumber(hum.Health) or 0) or 0
    if not entry then return "" end
    if entry.key == "marco" then
        if maxHp >= 4500 or hp > 2000 then return "P2: Phoenix" end
        return "P1: Nguoi"
    elseif entry.key == "kaido" then
        if maxHp >= 7500 or hp > 2000 then return "P2: Rong" end
        return "P1: Hassaikai"
    elseif entry.key == "katakuri" then
        local ratio = maxHp > 0 and (hp / maxHp) or 1
        return ratio <= 0.5 and "P2: Dough V2" or "P1: Dough"
    elseif entry.key == "cake_queen" then
        return "Cake Lair"
    end
    return ""
end
local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end
local function formatHpText(hp, maxHp)
    local cur = math.max(0, math.floor((tonumber(hp) or 0) + 0.5))
    local mx = math.max(0, math.floor((tonumber(maxHp) or 0) + 0.5))
    return string.format("%d/%d HP", cur, mx)
end
local function fmtNum(n)
    local num = tonumber(n) or 0
    if num >= 1000000 then
        return string.format("%.2fM", num / 1000000)
    elseif num >= 1000 then
        return string.format("%.1fK", num / 1000)
    end
    return tostring(math.floor(num))
end

local NotifyContainer
local notifyOrder = 0
local function notify(message, isError)
    if not NotifyContainer or not NotifyContainer.Parent then return end
    notifyOrder += 1
    local toast = new("Frame", {
        BackgroundColor3 = THEME.Card,
        Size = UDim2.fromOffset(0, 32),
        AutomaticSize = Enum.AutomaticSize.X,
        LayoutOrder = notifyOrder,
    })
    corner(toast, 8)
    local edge = stroke(toast, isError and THEME.Danger or THEME.Accent, 1, 0.3)
    padding(toast, 0, 14, 0, 14)
    local lbl = new("TextLabel", {
        BackgroundTransparency = 1,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromScale(0, 1),
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        TextColor3 = THEME.Text,
        Text = message,
        Parent = toast,
    })
    toast.Parent = NotifyContainer
    task.delay(CONFIG.NotifyDuration, function()
        if not toast.Parent then return end
        local fade = TweenInfo.new(0.3)
        tween(toast, { BackgroundTransparency = 1 }, fade)
        tween(lbl, { TextTransparency = 1 }, fade)
        tween(edge, { Transparency = 1 }, fade)
        task.wait(0.3)
        pcall(function() toast:Destroy() end)
    end)
end

-- ============================================================
-- NOCLIP, FIX LAG, FULL BRIGHT, SPEED, JUMP
-- ============================================================
local NoclipManager = { _refCount = 0, _active = false, _saved = {}, _parts = {}, _conns = {}, _charConn = nil }
function NoclipManager:_track(part)
    if not part:IsA("BasePart") or self._saved[part] then return end
    self._saved[part] = { collide = part.CanCollide, massless = part.Massless }
    table.insert(self._parts, part)
    pcall(function() part.CanCollide = false; part.Massless = true end)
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
    table.insert(self._conns, RunService.PreSimulation:Connect(function()
        for _, p in ipairs(self._parts) do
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
            pcall(function() part.CanCollide = s.collide; part.Massless = s.massless end)
        end
    end
    self._saved = {}; self._parts = {}
end
function NoclipManager:acquire()
    self._refCount += 1
    if self._refCount == 1 then self:_start() end
end
function NoclipManager:release()
    self._refCount = math.max(0, self._refCount - 1)
    if self._refCount == 0 then self:_stop() end
end

local PROTECT_KEYWORDS = { "spawn", "baseplate" }
local function isProtectedFromFixLag(inst)
    if not inst or not inst.Parent then return true end
    if inst.Name == "UtilityESP" or inst.Name == "BossESP" or inst.Name == CONFIG.GuiName then return true end
    local myChar = LocalPlayer.Character
    if myChar and (inst == myChar or inst:IsDescendantOf(myChar)) then return true end
    local n = string.lower(inst.Name)
    for _, k in ipairs(PROTECT_KEYWORDS) do
        if n:find(k, 1, true) then return true end
    end
    if inst:FindFirstChildWhichIsA("ProximityPrompt", false) then return true end
    if inst:FindFirstChildWhichIsA("ClickDetector", false) then return true end
    return false
end

local SKY_BLUE = Color3.fromRGB(70, 130, 180)
local FIXLAG_BATCH = 1500
local FIXLAG_RESCAN = 5
local FIXLAG_HIDE = {
    Sky = true, Clouds = true, Atmosphere = true,
    SurfaceAppearance = true, MaterialVariant = true,
}
local OFF = { Enabled = false }
local FIXLAG_RULES = {
    ParticleEmitter = { Enabled = false, Lifetime = NumberRange.new(0), Transparency = NumberSequence.new(1) },
    Trail = OFF, Beam = OFF, Smoke = OFF, Fire = OFF, Sparkles = OFF,
    PointLight = OFF, SpotLight = OFF, SurfaceLight = OFF,
    BloomEffect = OFF, BlurEffect = OFF, SunRaysEffect = OFF,
    ColorCorrectionEffect = OFF, DepthOfFieldEffect = OFF,
    Highlight = OFF, BillboardGui = OFF, SurfaceGui = OFF,
    Explosion = { Visible = false },
    SelectionBox = { Visible = false }, SelectionSphere = { Visible = false },
    Decal = { Transparency = 1 }, Texture = { Transparency = 1 },
    SpecialMesh = { TextureId = "" },
    Shirt = { ShirtTemplate = "" }, Pants = { PantsTemplate = "" },
    ShirtGraphic = { Graphic = "" },
    Sound = { Volume = 0 },
    Humanoid = { DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None },
}
local FIXLAG_VFX_MATERIAL = {
    [Enum.Material.Neon] = true, [Enum.Material.ForceField] = true,
}
local FIXLAG_LIGHTING = {
    FogColor = SKY_BLUE, FogStart = 5000, FogEnd = 8000,
    GlobalShadows = false, ShadowSoftness = 0,
    EnvironmentDiffuseScale = 0, EnvironmentSpecularScale = 0,
    Brightness = 2, ClockTime = 14, GeographicLatitude = 0,
    ExposureCompensation = 0,
}
local FIXLAG_TERRAIN = {
    WaterColor = SKY_BLUE, WaterWaveSize = 0, WaterTransparency = 0,
    WaterReflectance = 0, Decoration = false,
}

local FixLag = { enabled = false, gen = 0, saved = {}, env = {}, hidden = {}, conns = {}, blankSky = nil }
local function getProp(inst, prop) return inst[prop] end
local function setProp(inst, prop, val) inst[prop] = val end
local function tryGet(inst, prop)
    local ok, val = pcall(getProp, inst, prop)
    if not ok and gethiddenproperty then ok, val = pcall(gethiddenproperty, inst, prop) end
    return ok, val
end
local function trySet(inst, prop, val)
    if not pcall(setProp, inst, prop, val) and sethiddenproperty then
        pcall(sethiddenproperty, inst, prop, val)
    end
end
local function remember(store, inst, prop, newVal)
    local ok, cur = tryGet(inst, prop)
    if not ok or cur == newVal then return end
    local e = store[inst]
    if not e then e = {}; store[inst] = e end
    if e[prop] == nil then e[prop] = cur end
    trySet(inst, prop, newVal)
end
local function restoreStore(store)
    for inst, props in pairs(store) do
        for prop, val in pairs(props) do trySet(inst, prop, val) end
    end
end
local function makeBlankSky()
    local sky = Instance.new("Sky")
    sky.Name = "FixLagSky"
    for _, face in ipairs({ "Bk", "Dn", "Ft", "Lf", "Rt", "Up" }) do
        sky["Skybox" .. face] = ""
    end
    sky.SunTextureId = ""; sky.MoonTextureId = ""
    sky.CelestialBodiesShown = false; sky.StarCount = 0
    return sky
end
function FixLag:_hide(inst)
    if self.hidden[inst] then return end
    local parent = inst.Parent
    if pcall(setProp, inst, "Parent", nil) then self.hidden[inst] = parent end
end
function FixLag:_simplifyPart(part)
    local e = self.saved[part]
    local mat = (e and e.Material) or part.Material
    if FIXLAG_VFX_MATERIAL[mat] and not part.CanCollide then
        remember(self.saved, part, "LocalTransparencyModifier", 1)
    end
    remember(self.saved, part, "Material", Enum.Material.SmoothPlastic)
    remember(self.saved, part, "MaterialVariant", "")
    remember(self.saved, part, "CastShadow", false)
    remember(self.saved, part, "Reflectance", 0)
    if part:IsA("MeshPart") then remember(self.saved, part, "TextureID", "") end
end
function FixLag:_process(inst)
    local cls = inst.ClassName
    local rule = FIXLAG_RULES[cls]
    local isPart = not rule and cls ~= "Terrain" and inst:IsA("BasePart")
    if not (rule or isPart or FIXLAG_HIDE[cls] or cls == "Accessory" or cls == "Hat" or cls == "AnimationController") then return end
    if inst == self.blankSky or isProtectedFromFixLag(inst) then return end
    if isPart then
        self:_simplifyPart(inst)
    elseif rule then
        for prop, val in pairs(rule) do remember(self.saved, inst, prop, val) end
        if cls == "ParticleEmitter" or cls == "Trail" then pcall(inst.Clear, inst) end
    elseif FIXLAG_HIDE[cls] then
        self:_hide(inst)
    elseif cls == "AnimationController" then
        local animator = inst:FindFirstChildOfClass("Animator")
        if animator then
            for _, a in ipairs(animator:GetPlayingAnimationTracks()) do
                pcall(function() a:Stop(0) end)
            end
        end
    else
        local h = inst:FindFirstChild("Handle")
        if h then remember(self.saved, h, "Transparency", 1) end
    end
end
function FixLag:_applyTo(container)
    for _, d in ipairs(container:GetDescendants()) do self:_process(d) end
end
function FixLag:_prune()
    for inst in pairs(self.saved) do
        if inst.Parent == nil then self.saved[inst] = nil end
    end
    for inst, parent in pairs(self.hidden) do
        if parent.Parent == nil then self.hidden[inst] = nil end
    end
end
function FixLag:_rescanLoop(gen)
    while self.enabled and self.gen == gen do
        for i, d in ipairs(workspace:GetDescendants()) do
            if not self.enabled or self.gen ~= gen then return end
            self:_process(d)
            if i % FIXLAG_BATCH == 0 then task.wait() end
        end
        self:_prune()
        task.wait(FIXLAG_RESCAN)
    end
end
function FixLag:start()
    if self.enabled then return end
    self.enabled = true
    self.gen += 1
    self.saved = {}; self.env = {}; self.hidden = {}
    self:_applyTo(Lighting)
    self:_applyTo(MaterialService)
    self.blankSky = makeBlankSky()
    self.blankSky.Parent = Lighting
    for k, v in pairs(FIXLAG_LIGHTING) do remember(self.env, Lighting, k, v) end
    for k, v in pairs(FIXLAG_TERRAIN) do remember(self.env, workspace.Terrain, k, v) end
    pcall(function() remember(self.env, Lighting, "Technology", Enum.Technology.Compatibility) end)
    table.insert(self.conns, workspace.DescendantAdded:Connect(function(d)
        if self.enabled then self:_process(d) end
    end))
    table.insert(self.conns, Lighting.DescendantAdded:Connect(function(d)
        if self.enabled then self:_process(d) end
    end))
    task.spawn(self._rescanLoop, self, self.gen)
end
function FixLag:stop()
    if not self.enabled then return end
    self.enabled = false
    for _, c in ipairs(self.conns) do c:Disconnect() end
    self.conns = {}
    restoreStore(self.saved); restoreStore(self.env)
    self.saved = {}; self.env = {}
    if self.blankSky then pcall(function() self.blankSky:Destroy() end); self.blankSky = nil end
    for inst, parent in pairs(self.hidden) do pcall(setProp, inst, "Parent", parent) end
    self.hidden = {}
end

local FullBright = { enabled = false, originals = nil, conn = nil }
local FB_VALUES = {
    Brightness = 2, Ambient = Color3.fromRGB(180, 180, 180),
    OutdoorAmbient = Color3.fromRGB(180, 180, 180),
    ExposureCompensation = 0.2, GlobalShadows = false,
    EnvironmentDiffuseScale = 0.6, EnvironmentSpecularScale = 0.6,
}
function FullBright:start()
    if self.enabled then return end
    self.enabled = true
    self.originals = {}
    for k in pairs(FB_VALUES) do self.originals[k] = Lighting[k] end
    for k, v in pairs(FB_VALUES) do pcall(function() Lighting[k] = v end) end
    self.conn = Lighting:GetPropertyChangedSignal("Brightness"):Connect(function()
        if self.enabled and Lighting.Brightness ~= FB_VALUES.Brightness then
            Lighting.Brightness = FB_VALUES.Brightness
        end
    end)
end
function FullBright:stop()
    if not self.enabled then return end
    self.enabled = false
    if self.conn then self.conn:Disconnect(); self.conn = nil end
    if self.originals then
        for k, v in pairs(self.originals) do pcall(function() Lighting[k] = v end) end
        self.originals = nil
    end
end

local SpeedWalk = { enabled = false, value = CONFIG.WalkSpeed.Default, original = nil, conns = {}, propConn = nil }
local function speedHook(hum)
    if SpeedWalk.propConn then SpeedWalk.propConn:Disconnect(); SpeedWalk.propConn = nil end
    if not hum then return end
    if SpeedWalk.original == nil then SpeedWalk.original = hum.WalkSpeed end
    hum.WalkSpeed = SpeedWalk.value
    SpeedWalk.propConn = hum:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
        if SpeedWalk.enabled and hum.WalkSpeed ~= SpeedWalk.value then
            hum.WalkSpeed = SpeedWalk.value
        end
    end)
end
function SpeedWalk:start()
    if self.enabled then return end
    self.enabled = true
    speedHook(getHumanoid())
    table.insert(self.conns, LocalPlayer.CharacterAdded:Connect(function(char)
        local hum = char:WaitForChild("Humanoid", 5)
        if self.enabled and hum then speedHook(hum) end
    end))
end
function SpeedWalk:stop()
    if not self.enabled then return end
    self.enabled = false
    if self.propConn then self.propConn:Disconnect(); self.propConn = nil end
    for _, c in ipairs(self.conns) do c:Disconnect() end
    self.conns = {}
    local hum = getHumanoid()
    if hum then hum.WalkSpeed = self.original or CONFIG.WalkSpeed.Default end
    self.original = nil
end
function SpeedWalk:set(v)
    self.value = clamp(tonumber(v) or self.value, CONFIG.WalkSpeed.Min, CONFIG.WalkSpeed.Max)
    if self.enabled then
        local hum = getHumanoid()
        if hum then hum.WalkSpeed = self.value end
    end
end

local HighJump = { enabled = false, value = CONFIG.Jump.Default, mode = "JumpPower", original = nil, conn = nil, propConns = {} }
local function detectJumpMode(h)
    if not h then return "JumpPower" end
    return h.UseJumpPower and "JumpPower" or "JumpHeight"
end
local function applyJump(h)
    h = h or getHumanoid(); if not h then return end
    if HighJump.mode == "JumpPower" then
        h.UseJumpPower = true; h.JumpPower = HighJump.value
    else
        h.UseJumpPower = false; h.JumpHeight = HighJump.value
    end
end
local function clearJumpHooks()
    for _, c in ipairs(HighJump.propConns) do c:Disconnect() end
    HighJump.propConns = {}
end
local function jumpHook(hum)
    clearJumpHooks()
    if not hum then return end
    HighJump.mode = detectJumpMode(hum)
    if HighJump.original == nil then
        HighJump.original = (HighJump.mode == "JumpPower") and hum.JumpPower or hum.JumpHeight
    end
    applyJump(hum)
    local function enforce()
        if HighJump.enabled then applyJump(hum) end
    end
    for _, prop in ipairs({ "JumpPower", "JumpHeight", "UseJumpPower" }) do
        table.insert(HighJump.propConns, hum:GetPropertyChangedSignal(prop):Connect(enforce))
    end
end
function HighJump:start()
    if self.enabled then return end
    self.enabled = true
    jumpHook(getHumanoid())
    self.conn = LocalPlayer.CharacterAdded:Connect(function(char)
        local hum = char:WaitForChild("Humanoid", 5)
        if self.enabled and hum then jumpHook(hum) end
    end)
end
function HighJump:stop()
    if not self.enabled then return end
    self.enabled = false
    clearJumpHooks()
    if self.conn then self.conn:Disconnect(); self.conn = nil end
    local hum = getHumanoid()
    if hum then
        local o = self.original or CONFIG.Jump.Default
        if self.mode == "JumpPower" then hum.UseJumpPower = true; hum.JumpPower = o
        else hum.UseJumpPower = false; hum.JumpHeight = o end
    end
    self.original = nil
end
function HighJump:set(v)
    self.value = clamp(tonumber(v) or self.value, CONFIG.Jump.Min, CONFIG.Jump.Max)
    if self.enabled then applyJump() end
end

-- ============================================================
-- BOSS QUERIES (CHỈ 4 BOSS: MARCO, KATAKURI, CAKE QUEEN, KAIDO)
-- ============================================================
local function isFunctionalNpc(model)
    if not model then return false end
    if matchNpcAlias(model.Name) then return true end
    local lower = string.lower(tostring(model.Name or ""))
    for _, kw in ipairs(CONFIG.NpcExcludeKeywords) do
        if lower:find(kw, 1, true) then
            return true
        end
    end
    local anc = model.Parent
    while anc and anc ~= workspace do
        local aLower = string.lower(anc.Name)
        if aLower == "npcs" or aLower == "npc" or aLower:find("shop", 1, true) or aLower:find("quest", 1, true) then
            return true
        end
        anc = anc.Parent
    end
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("ProximityPrompt") or d:IsA("ClickDetector") or d:IsA("Dialog") then
            return true
        end
    end
    return false
end

local function isBossModel(model)
    if not model or not model:IsA("Model") or not model.Parent then return false end
    if model == getCharacter() or Players:GetPlayerFromCharacter(model) then return false end
    if not matchAllowedBoss(model.Name) then return false end
    local hum = model:FindFirstChildOfClass("Humanoid")
    local root = modelRoot(model)
    if not hum or hum.Health <= 0 or not root then return false end
    return true
end

local bossCache = { list = {}, at = 0 }
local function getAllBosses(force)
    local now = os.clock()
    if not force and bossCache.list and (now - bossCache.at) < 0.75 then
        return bossCache.list
    end
    local list, seen = {}, {}
    local function pushModel(m)
        if m and m:IsA("Model") and not seen[m] and isBossModel(m) then
            seen[m] = true
            table.insert(list, m)
        end
    end
    for _, inst in ipairs(CollectionService:GetTagged(CONFIG.BossTag)) do
        if inst:IsA("Model") then pushModel(inst)
        elseif inst:IsA("BasePart") and inst.Parent and inst.Parent:IsA("Model") then pushModel(inst.Parent) end
    end
    for _, inst in ipairs(CollectionService:GetTagged("Boss")) do
        if inst:IsA("Model") then pushModel(inst)
        elseif inst:IsA("BasePart") and inst.Parent and inst.Parent:IsA("Model") then pushModel(inst.Parent) end
    end
    for _, folderName in ipairs(CONFIG.FallbackBossFolders) do
        local folder = workspace:FindFirstChild(folderName)
        if folder then
            for _, inst in ipairs(folder:GetDescendants()) do
                if inst:IsA("Model") then pushModel(inst) end
            end
        end
    end
    local desc = workspace:GetDescendants()
    for i = 1, #desc do
        local d = desc[i]
        if d:IsA("Model") and not seen[d] and isBossModel(d) then
            pushModel(d)
        end
    end
    bossCache.list = list
    bossCache.at = now
    return list
end

local function isValidBoss(model)
    if not model or not model.Parent or not model:IsDescendantOf(workspace) then return false end
    if model == getCharacter() or Players:GetPlayerFromCharacter(model) then return false end
    if not matchAllowedBoss(model.Name) then return false end
    local h = model:FindFirstChildOfClass("Humanoid")
    local r = modelRoot(model)
    if not h or not r then return false end
    if (tonumber(h.Health) or 0) <= 0 then return false end
    return true
end

-- ============================================================
-- NPC CHỨC NĂNG TELEPORT SYSTEM
-- ============================================================
local NpcTpSys = {
    pool = {},
    selectedNpc = nil,
    lastScan = 0,
    status = "Chua chon NPC chuc nang",
}
local npcListUiRef = nil

local function getNpcTargetPart(npc)
    if not npc or not npc.Parent or not npc:IsDescendantOf(workspace) then return nil end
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
    if not npc or not npc.Parent or not npc:IsDescendantOf(workspace) then return false end
    local myChar = getCharacter()
    if npc == myChar or (myChar and npc:IsDescendantOf(myChar)) then return false end
    if npc:IsA("Model") and Players:GetPlayerFromCharacter(npc) then return false end
    if npc:IsA("Model") and matchAllowedBoss(npc.Name) then return false end
    local root = getNpcTargetPart(npc)
    if not root then return false end

    if npc:IsA("Model") then
        if matchNpcAlias(npc.Name) or isFunctionalNpc(npc) then return true end
        local anc = npc.Parent
        while anc and anc ~= workspace do
            local aLow = string.lower(anc.Name)
            if aLow:find("npc", 1, true) or aLow:find("shop", 1, true) or aLow:find("quest", 1, true)
                or aLow:find("vendor", 1, true) or aLow:find("merchant", 1, true) or aLow:find("trainer", 1, true)
                or matchNpcAlias(anc.Name) then
                return true
            end
            anc = anc.Parent
        end
        return false
    end

    if npc:IsA("ProximityPrompt") or npc:IsA("ClickDetector") or npc:IsA("Dialog") then
        return true
    end

    if npc:IsA("BasePart") or npc:IsA("Folder") or npc:IsA("Configuration") then
        if matchNpcAlias(npc.Name) then return true end
        local lower = string.lower(tostring(npc.Name or ""))
        for _, kw in ipairs(CONFIG.NpcExcludeKeywords) do
            if lower:find(kw, 1, true) then return true end
        end
    end
    return false
end

local function refreshNpcList(force)
    if not npcListUiRef then return end
    if force then npcListUiRef.rebuild(NpcTpSys.pool, NpcTpSys.selectedNpc)
    else npcListUiRef.sync(NpcTpSys.pool, NpcTpSys.selectedNpc) end
end

function NpcTpSys:scanNpcs()
    local found, seenRoots = {}, {}
    local function tryAdd(inst)
        if not isValidFunctionalNpc(inst) then return end
        local root = getNpcTargetPart(inst)
        if not root or seenRoots[root] then return end
        seenRoots[root] = true
        table.insert(found, inst)
    end

    local npcFolders = { "NPCs", "NPC", "Npcs", "Shops", "Shop", "Quests", "Quest", "Vendors", "Merchants", "Trainers" }
    for _, fname in ipairs(npcFolders) do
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

    local desc = workspace:GetDescendants()
    for i = 1, #desc do
        local d = desc[i]
        if d:IsA("Model") then
            tryAdd(d)
        elseif d:IsA("ProximityPrompt") or d:IsA("ClickDetector") or d:IsA("Dialog") then
            local m = d:FindFirstAncestorOfClass("Model")
            if m and isValidFunctionalNpc(m) then
                tryAdd(m)
            else
                tryAdd(d)
            end
        elseif d:IsA("BasePart") or d:IsA("Folder") or d:IsA("Configuration") then
            tryAdd(d)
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
    if self.selectedNpc and not isValidFunctionalNpc(self.selectedNpc) then
        self.selectedNpc = nil
    end
    if not self.selectedNpc and #found > 0 then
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
    if not isValidFunctionalNpc(npc) then return end
    self.selectedNpc = npc
    self.status = "Da chon NPC: " .. getNpcDisplayName(npc)
    refreshNpcList(false)
end

function NpcTpSys:teleportToSelected()
    if not self.selectedNpc or not isValidFunctionalNpc(self.selectedNpc) then
        self:scanNpcs()
    end
    local npc = self.selectedNpc
    if not npc or not isValidFunctionalNpc(npc) then
        self:scanNpcs()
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
        if hum then hum.PlatformStand = false; hum.Sit = false end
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
-- BẢNG TÍNH DAME CỦA BẠN LÊN BOSS (KHÔNG AUTO ĐỠ CHIÊU)
-- ============================================================
local blockHolding = false
local function setBlockState(down)
    local wantDown = not not down
    if wantDown == blockHolding then return end
    blockHolding = wantDown
    if VirtualInputMgr then
        pcall(function() VirtualInputMgr:SendKeyEvent(blockHolding, CONFIG.BlockKey, false, game) end)
    end
end

local BossDmgSys = {
    records = {},
    lastHp = {},
    totalDmg = 0,
    myAttackUntil = 0,
    startedAt = os.clock(),
    conn = nil,
    inputConn = nil,
}
function BossDmgSys:markMyAttack(extraSec)
    local dur = tonumber(extraSec) or CONFIG.Combat.MyAttackWindow
    local candidate = os.clock() + math.max(0.4, dur)
    if candidate > self.myAttackUntil then
        self.myAttackUntil = candidate
    end
end
function BossDmgSys:isCausedByMe(bossRoot)
    if not isAlive() then return false end
    if os.clock() <= self.myAttackUntil then return true end
    local hrp = getHRP()
    if hrp and bossRoot and (bossRoot.Position - hrp.Position).Magnitude <= CONFIG.Combat.MyHitMaxDist then
        local c = getCharacter()
        if c and c:FindFirstChildOfClass("Tool") then return true end
    end
    return false
end
function BossDmgSys:reset()
    self.records = {}
    self.lastHp = {}
    self.totalDmg = 0
    self.myAttackUntil = 0
    self.startedAt = os.clock()
end
function BossDmgSys:start()
    if self.conn then pcall(function() self.conn:Disconnect() end); self.conn = nil end
    if self.inputConn then pcall(function() self.inputConn:Disconnect() end); self.inputConn = nil end
    self.inputConn = UserInputService.InputBegan:Connect(function(inp, gp)
        if gp then return end
        if inp.UserInputType == Enum.UserInputType.MouseButton1
            or inp.UserInputType == Enum.UserInputType.Touch
            or inp.KeyCode == Enum.KeyCode.One or inp.KeyCode == Enum.KeyCode.Two
            or inp.KeyCode == Enum.KeyCode.Three or inp.KeyCode == Enum.KeyCode.Four
            or inp.KeyCode == Enum.KeyCode.Five or inp.KeyCode == Enum.KeyCode.Six
            or inp.KeyCode == Enum.KeyCode.E or inp.KeyCode == Enum.KeyCode.G then
            self:markMyAttack(CONFIG.Combat.MyAttackWindow)
        end
    end)
    self.conn = RunService.Heartbeat:Connect(function()
        for _, m in ipairs(getAllBosses(false)) do
            local hum = m:FindFirstChildOfClass("Humanoid")
            local root = modelRoot(m)
            if hum and hum.MaxHealth > 0 and root then
                local curHp = math.max(0, hum.Health)
                local prevHp = self.lastHp[m]
                if prevHp ~= nil and curHp < prevHp then
                    local delta = prevHp - curHp
                    if delta > 0.1 and self:isCausedByMe(root) then
                        local entry = matchAllowedBoss(m.Name)
                        local key = entry and entry.key or normalizeName(m.Name)
                        local disp = entry and entry.display or normalizeName(m.Name)
                        local minReq = entry and entry.minDmgReq or 0
                        local rec = self.records[key]
                        if not rec then
                            rec = { name = disp, minReq = minReq, dmg = 0, maxHp = hum.MaxHealth, hp = curHp, firstAt = os.clock(), lastAt = os.clock() }
                            self.records[key] = rec
                        end
                        rec.dmg += delta
                        rec.maxHp = math.max(rec.maxHp, hum.MaxHealth)
                        rec.hp = curHp
                        rec.lastAt = os.clock()
                        self.totalDmg += delta
                    end
                elseif prevHp ~= nil and curHp > prevHp then
                    local entry = matchAllowedBoss(m.Name)
                    local key = entry and entry.key or normalizeName(m.Name)
                    if self.records[key] then self.records[key].hp = curHp end
                end
                self.lastHp[m] = curHp
            end
        end
    end)
end
function BossDmgSys:stop()
    if self.conn then pcall(function() self.conn:Disconnect() end); self.conn = nil end
    if self.inputConn then pcall(function() self.inputConn:Disconnect() end); self.inputConn = nil end
end
function BossDmgSys:formatBoard()
    local list = {}
    for _, rec in pairs(self.records) do table.insert(list, rec) end
    table.sort(list, function(a, b) return a.dmg > b.dmg end)
    if #list == 0 then return "Chua ghi nhan sat thuong cua ban len Boss." end
    local elapsed = math.max(0.5, os.clock() - self.startedAt)
    local lines = { string.format("Dame cua ban: %s | DPS ban: %s/s", fmtNum(self.totalDmg), fmtNum(self.totalDmg / elapsed)) }
    for i = 1, math.min(4, #list) do
        local r = list[i]
        local dur = math.max(0.5, r.lastAt - r.firstAt)
        local dps = r.dmg / dur
        local hpPct = r.maxHp > 0 and clamp(math.floor((r.hp / r.maxHp) * 100), 0, 100) or 0
        local reqTag = ""
        if r.minReq and r.minReq > 0 then
            reqTag = (r.dmg >= r.minReq) and " [OK >=800]" or string.format(" [Can %d]", math.ceil(r.minReq - r.dmg))
        end
        table.insert(lines, string.format("%d. %s: %s (%s/s)%s • %d%% HP", i, r.name, fmtNum(r.dmg), fmtNum(dps), reqTag, hpPct))
    end
    return table.concat(lines, "\n")
end

-- ============================================================
-- CHU TRÌNH CHIÊU BOSS & AIM KHÓA MỤC TIÊU BOSS
-- ============================================================
local slotMap = {}
local slotScanAt = 0
local lastUsedAt = {}
local activeScanIdx = 1
local lastScreenClick = 0
local skillCycleBusy = false
local skillCycleToken = 0
local currentSkillLabel = "-"

local function cancelSkillCycle()
    skillCycleToken += 1
    skillCycleBusy = false
    currentSkillLabel = "-"
end

local function getTargetAimPoint(targetModel)
    if not targetModel or not targetModel.Parent then return nil end
    local head = targetModel:FindFirstChild("Head")
    if head and head:IsA("BasePart") then return head.Position end
    local upper = targetModel:FindFirstChild("UpperTorso") or targetModel:FindFirstChild("Torso")
    if upper and upper:IsA("BasePart") then return upper.Position end
    local root = modelRoot(targetModel)
    return root and root.Position or nil
end

local function aimAtModel(targetModel, snapCam, camLerpAlpha)
    local pos = getTargetAimPoint(targetModel)
    if not pos then return end
    local cam = workspace.CurrentCamera
    local hrp = getHRP()
    if cam then
        pcall(function()
            cam.CameraType = Enum.CameraType.Custom
            local goalCam = CFrame.lookAt(cam.CFrame.Position, pos)
            cam.CFrame = snapCam and goalCam or cam.CFrame:Lerp(goalCam, camLerpAlpha or 0.92)
        end)
    end
    if hrp then
        pcall(function()
            local flatLookPt = Vector3.new(pos.X, hrp.Position.Y, pos.Z)
            if (flatLookPt - hrp.Position).Magnitude > 0.01 then
                hrp.CFrame = CFrame.lookAt(hrp.Position, flatLookPt)
            end
        end)
    end
end

local function findExactSkillButton(slotStr)
    local now = os.clock()
    if slotMap[slotStr] and slotMap[slotStr].Parent and (now - slotScanAt) < 0.8 then
        return slotMap[slotStr]
    end
    slotScanAt = now
    slotMap[slotStr] = nil
    for _, target in ipairs(getGuiTargets()) do
        for _, gui in ipairs(target:GetChildren()) do
            if gui.Name ~= CONFIG.GuiName then
                for _, obj in ipairs(gui:GetDescendants()) do
                    if (obj:IsA("GuiButton") or obj:IsA("Frame")) then
                        local nm = string.lower(obj.Name)
                        local tx = obj:IsA("TextButton") and string.lower(tostring(obj.Text or "")) or ""
                        local matched = (tx == slotStr or nm == slotStr
                            or nm == ("skill" .. slotStr) or nm == ("slot" .. slotStr)
                            or nm == ("move" .. slotStr) or nm == ("button" .. slotStr))
                        if not matched then
                            for _, child in ipairs(obj:GetDescendants()) do
                                if child:IsA("TextLabel") or child:IsA("TextButton") then
                                    local cTxt = string.lower(tostring(child.Text or ""))
                                    if cTxt == slotStr or cTxt:match("^%s*" .. slotStr .. "%s*$") then
                                        matched = true
                                        break
                                    end
                                end
                            end
                        end
                        if matched then
                            slotMap[slotStr] = obj
                            return obj
                        end
                    end
                end
            end
        end
    end
    return nil
end

local function isSkillReady(entry)
    local slotStr = entry.slot
    local now = os.clock()
    local prev = lastUsedAt[slotStr] or 0
    if (now - prev) < CONFIG.Combat.DefaultSkillCd then
        return false
    end
    local btn = findExactSkillButton(slotStr)
    if btn then
        if btn:IsA("GuiObject") and not btn.Visible then return false end
        if btn:IsA("GuiButton") and not btn.Active then return false end
        for _, child in ipairs(btn:GetDescendants()) do
            if child:IsA("TextLabel") then
                local raw = tostring(child.Text or ""):match("^%s*([0-9]+%.?[0-9]*)%s*s?%s*$")
                if raw and (tonumber(raw) or 0) > 0 then return false end
            end
        end
    end
    return true
end

local function sendKeyTap(keyCode)
    if not keyCode or not VirtualInputMgr then return end
    pcall(function()
        VirtualInputMgr:SendKeyEvent(true, keyCode, false, game)
    end)
    task.delay(0.03, function()
        if VirtualInputMgr then
            pcall(function()
                VirtualInputMgr:SendKeyEvent(false, keyCode, false, game)
            end)
        end
    end)
end

local function selectSkillSlot(btn, keyCode)
    BossDmgSys:markMyAttack(CONFIG.Combat.MyAttackWindow + CONFIG.Combat.CastWaitAfterSlot)
    sendKeyTap(keyCode)
    if btn and btn.Parent then
        if btn:IsA("GuiButton") then
            pcall(function()
                if firesignal then
                    if btn.MouseButton1Down then firesignal(btn.MouseButton1Down) end
                    if btn.MouseButton1Click then firesignal(btn.MouseButton1Click) end
                    if btn.Activated then firesignal(btn.Activated) end
                end
            end)
            pcall(function()
                if btn.Activate then btn:Activate() end
            end)
        else
            local innerBtn = btn:FindFirstChildWhichIsA("GuiButton", true)
            if innerBtn then
                pcall(function()
                    if firesignal then
                        if innerBtn.MouseButton1Click then firesignal(innerBtn.MouseButton1Click) end
                        if innerBtn.Activated then firesignal(innerBtn.Activated) end
                    end
                    if innerBtn.Activate then innerBtn:Activate() end
                end)
            end
        end
    end
end

local function clickCenterScreen(force)
    local now = os.clock()
    if not force and (now - lastScreenClick) < CONFIG.Combat.ScreenClickInterval then return end
    lastScreenClick = now
    BossDmgSys:markMyAttack(CONFIG.Combat.MyAttackWindow)
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(640, 360)
    local cx, cy = vp.X * 0.5, vp.Y * 0.5
    local c = getCharacter()
    local eq = c and c:FindFirstChildOfClass("Tool")
    if eq and eq.Activate then pcall(function() eq:Activate() end) end
    if VirtualInputMgr then
        pcall(function() VirtualInputMgr:SendMouseButtonEvent(cx, cy, 0, true, game, 0) end)
        task.delay(CONFIG.Combat.ScreenCastDelay, function()
            if VirtualInputMgr then
                pcall(function() VirtualInputMgr:SendMouseButtonEvent(cx, cy, 0, false, game, 0) end)
            end
        end)
    end
end

local function ensureToolEquipped()
    local c = getCharacter()
    local h = getHumanoid()
    if c and h and not c:FindFirstChildOfClass("Tool") then
        local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
        local tool = bp and bp:FindFirstChildOfClass("Tool")
        if tool then pcall(function() h:EquipTool(tool) end) end
    end
end

local function runNextSkillCycle(targetModel, isActiveFn)
    if skillCycleBusy then return end
    skillCycleBusy = true
    skillCycleToken += 1
    local myToken = skillCycleToken
    task.spawn(function()
        local ok, err = pcall(function()
            if myToken ~= skillCycleToken or (isActiveFn and not isActiveFn()) then return end
            setBlockState(false)
            aimAtModel(targetModel, true)
            ensureToolEquipped()

            local total = #CONFIG.Combat.SkillOrder
            local chosenEntry, chosenIdx = nil, nil
            for offset = 0, total - 1 do
                local idx = ((activeScanIdx - 1 + offset) % total) + 1
                local entry = CONFIG.Combat.SkillOrder[idx]
                if isSkillReady(entry) then
                    chosenEntry = entry
                    chosenIdx = idx
                    break
                end
            end

            if not chosenEntry then
                chosenIdx = activeScanIdx
                chosenEntry = CONFIG.Combat.SkillOrder[chosenIdx]
            end

            local slotUpper = string.upper(chosenEntry.slot)
            currentSkillLabel = "Chieu " .. slotUpper
            local btn = findExactSkillButton(chosenEntry.slot)
            selectSkillSlot(btn, chosenEntry.key)
            lastUsedAt[chosenEntry.slot] = os.clock()

            local waitSec = math.max(0.05, CONFIG.Combat.CastWaitAfterSlot)
            local deadline = os.clock() + waitSec
            while os.clock() < deadline do
                if myToken ~= skillCycleToken or (isActiveFn and not isActiveFn()) then return end
                aimAtModel(targetModel, false)
                task.wait(0.04)
            end

            if myToken ~= skillCycleToken or (isActiveFn and not isActiveFn()) then return end
            aimAtModel(targetModel, true)
            clickCenterScreen(true)
            activeScanIdx = (chosenIdx % total) + 1
        end)
        if not ok then notify("Loi chieu: " .. tostring(err), true) end
        if myToken == skillCycleToken then skillCycleBusy = false end
    end)
end

local function triggerBountySkillCycle(isActiveFlagFn, state)
    if not isActiveFlagFn() then return end
    if (os.clock() - state.lastCast) < CONFIG.Combat.SkillSwitchDelay then return end
    state.lastCast = os.clock()
    local order = CONFIG.Combat.SkillOrder
    local entry = order[state.skillIdx]
    state.skillIdx = (state.skillIdx % #order) + 1
    if VirtualInputMgr and entry and entry.key then
        pcall(function()
            VirtualInputMgr:SendKeyEvent(true, entry.key, false, game)
            VirtualInputMgr:SendKeyEvent(false, entry.key, false, game)
        end)
    end
    task.delay(CONFIG.Combat.CastWaitAfterSlot, function()
        if not isActiveFlagFn() or not VirtualInputMgr then return end
        local cam = workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(640, 360)
        pcall(function() VirtualInputMgr:SendMouseButtonEvent(vp.X * 0.5, vp.Y * 0.5, 0, true, game, 0) end)
        task.delay(CONFIG.Combat.ScreenCastDelay, function()
            if VirtualInputMgr then
                pcall(function() VirtualInputMgr:SendMouseButtonEvent(vp.X * 0.5, vp.Y * 0.5, 0, false, game, 0) end)
            end
        end)
    end)
end

-- ============================================================
-- BOUNTY FARM & AUTO BOSS (TÁCH RỜI TỰ ĐỘNG DÙNG CHIÊU + LUÔN AIM BOSS)
-- ============================================================
local function computeBehindGoal(targetRoot, dist, angleDeg, yOffset, starAngleDeg, elevAngleDeg)
    local d = clamp(tonumber(dist) or CONFIG.Combat.Distance, 1, 150)
    local deg = clamp(tonumber(angleDeg) or CONFIG.Combat.Angle, -180, 180)
    local starDeg = clamp(tonumber(starAngleDeg) or 0, -180, 180)
    local elevDeg = clamp(tonumber(elevAngleDeg) or CONFIG.Combat.ElevationAngle, -85, 85)

    local horizRad = math.rad(deg + starDeg)
    local elevRad = math.rad(elevDeg)

    local look = targetRoot.CFrame.LookVector
    local flatLook = Vector3.new(look.X, 0, look.Z)
    flatLook = flatLook.Magnitude < 0.05 and Vector3.new(0, 0, -1) or flatLook.Unit
    local backVec = -flatLook

    local cosA, sinA = math.cos(horizRad), math.sin(horizRad)
    local offsetDir = Vector3.new(backVec.X * cosA - backVec.Z * sinA, 0, backVec.X * sinA + backVec.Z * cosA).Unit

    local horizDist = d * math.cos(elevRad)
    local heightY = d * math.sin(elevRad) + (tonumber(yOffset) or CONFIG.Combat.HeightBoost)

    return targetRoot.Position + offsetDir * horizDist + Vector3.new(0, heightY, 0)
end

local function followRootOnly(sys, dt, targetRoot, labelName)
    local hrp = getHRP()
    if not hrp or not targetRoot then return end
    local starDeg = tonumber(sys.starAngle) or 0
    local elevDeg = tonumber(sys.elevAngle) or CONFIG.Combat.ElevationAngle
    local goal = computeBehindGoal(targetRoot, sys.distance, sys.angle, sys.heightBoost, starDeg, elevDeg)
    local alpha = clamp(1 - (0.12 ^ math.max(dt * 60, 0.1)), 0.25, 1)
    local nextPos = hrp.Position:Lerp(goal, alpha)
    pcall(function()
        hrp.CFrame = CFrame.lookAt(nextPos, targetRoot.Position)
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
    end)
    local cam = workspace.CurrentCamera
    if cam then
        pcall(function()
            cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(cam.CFrame.Position, targetRoot.Position), 0.35)
        end)
    end
    sys.status = string.format("Theo sau %s (%.0fm / cao %.0f° / ngang %.0f° / sao %.0f°)", labelName, sys.distance, elevDeg, sys.angle, starDeg)
end

local BountyFarmSys = {
    enabled = false,
    autoSkill = false,
    distance = CONFIG.Combat.Distance,
    angle = CONFIG.Combat.Angle,
    starAngle = CONFIG.Combat.StarAngle,
    elevAngle = CONFIG.Combat.ElevationAngle,
    heightBoost = CONFIG.Combat.HeightBoost,
    pool = {},
    selectedPlayer = nil,
    lastCast = 0,
    skillIdx = 1,
    moveConn = nil,
    clipConn = nil,
    skillConn = nil,
    status = "Tat - Chua chon nguoi choi",
}
local bountyListUiRef = nil
local function isValidBountyPlayer(plr)
    if not plr or plr == LocalPlayer or not plr.Parent then return false end
    local c = plr.Character
    if not c or not c.Parent then return false end
    local h = c:FindFirstChildOfClass("Humanoid")
    local r = modelRoot(c)
    return h ~= nil and h.Health > 0 and r ~= nil
end
local function refreshBountyList(force)
    if not bountyListUiRef then return end
    if force then bountyListUiRef.rebuild(BountyFarmSys.pool, BountyFarmSys.selectedPlayer)
    else bountyListUiRef.sync(BountyFarmSys.pool, BountyFarmSys.selectedPlayer) end
end
function BountyFarmSys:scanPlayers()
    local found = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Parent then table.insert(found, plr) end
    end
    local hrp = getHRP()
    table.sort(found, function(a, b)
        local ra = a.Character and modelRoot(a.Character)
        local rb = b.Character and modelRoot(b.Character)
        local da = (hrp and ra) and (ra.Position - hrp.Position).Magnitude or math.huge
        local db = (hrp and rb) and (rb.Position - hrp.Position).Magnitude or math.huge
        return da < db
    end)
    self.pool = found
    if self.selectedPlayer and not self.selectedPlayer.Parent then self.selectedPlayer = nil end
    if not self.selectedPlayer and #found > 0 then self.selectedPlayer = found[1] end
    refreshBountyList(true)
    return found
end
function BountyFarmSys:selectPlayer(plr)
    if not plr or plr == LocalPlayer or not plr.Parent then return end
    self.selectedPlayer = plr
    self.status = (self.enabled and "Dang farm: " or "Da chon: ") .. plr.Name
    refreshBountyList(false)
end
function BountyFarmSys:setAutoSkill(on)
    self.autoSkill = not not on
    if self.skillConn then
        pcall(function() self.skillConn:Disconnect() end)
        self.skillConn = nil
    end
    if self.autoSkill then
        self.skillConn = RunService.Heartbeat:Connect(function()
            if not self.autoSkill or not isAlive() then return end
            if self.enabled and not isValidBountyPlayer(self.selectedPlayer) then return end
            triggerBountySkillCycle(function() return self.autoSkill and isAlive() end, self)
        end)
    end
end
function BountyFarmSys:start()
    self:stop(true)
    self:scanPlayers()
    self.enabled = true
    self.status = self.selectedPlayer and ("Dang farm: " .. self.selectedPlayer.Name) or "Cho chon ten NV"
    local hum = getHumanoid()
    if hum then pcall(function() hum.PlatformStand = true; hum.AutoRotate = false end) end
    self.clipConn = RunService.Stepped:Connect(function()
        local c = getCharacter()
        if not c then return end
        for _, p in ipairs(c:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
    end)
    self.moveConn = RunService.Heartbeat:Connect(function(dt)
        if not self.enabled or not isAlive() then return end
        local plr = self.selectedPlayer
        if not isValidBountyPlayer(plr) then
            self.status = plr and ("Cho " .. plr.Name .. " hoi sinh") or "Chua chon ten NV"
            return
        end
        followRootOnly(self, dt, modelRoot(plr.Character), plr.Name)
    end)
end
function BountyFarmSys:stop(keepAutoSkill)
    self.enabled = false
    if not keepAutoSkill then self:setAutoSkill(false) end
    if self.moveConn then pcall(function() self.moveConn:Disconnect() end); self.moveConn = nil end
    if self.clipConn then pcall(function() self.clipConn:Disconnect() end); self.clipConn = nil end
    self.status = self.selectedPlayer and ("Tat - Da chon: " .. self.selectedPlayer.Name) or "Tat - Chua chon nguoi choi"
    local hum = getHumanoid()
    if hum then pcall(function() hum.PlatformStand = false; hum.AutoRotate = true end) end
end

local BossSkillSpamSys = {
    enabled = false,
    autoByBossFarm = false,
    lastCast = 0,
    conn = nil,
    status = "Tat (Dung chieu thu cong)",
}
local bossSpamToggleRef = nil
local BossFarmSys = {
    enabled = false,
    engage = CONFIG.Combat.BossEngageDist,
    retreat = CONFIG.Combat.BossRetreatDist,
    elevAngle = CONFIG.Combat.BossElevationAngle,
    phase = "APPROACH",
    phaseEnd = 0,
    lastCast = 0,
    pool = {},
    selectedBoss = nil,
    manualMode = false,
    moveConn = nil,
    aimConn = nil,
    clipConn = nil,
    status = "Tat - Chi ho tro 4 Boss",
}
local bossListUiRef = nil
local bossModeBtnRef = nil

local function refreshBossList(force)
    if not bossListUiRef then return end
    if force then bossListUiRef.rebuild(BossFarmSys.pool, BossFarmSys.selectedBoss)
    else bossListUiRef.sync(BossFarmSys.pool, BossFarmSys.selectedBoss) end
end
local function refreshBossModeUi()
    if bossModeBtnRef then
        bossModeBtnRef.Text = "Che do Boss: " .. (BossFarmSys.manualMode and "Chon tay" or "Gan nhat")
    end
end
local function setBossFarmAnchor(anchored)
    local hrp = getHRP()
    if hrp then
        pcall(function()
            hrp.Anchored = not not anchored
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
        end)
    end
end
local function computeElevatedFlyGoal(bPos, dirXZ, dist3D, angleDeg)
    local rad = math.rad(clamp(tonumber(angleDeg) or 45, 5, 85))
    local safeDist = math.max(4, tonumber(dist3D) or 20)
    local horiz = math.cos(rad) * safeDist
    local heightY = math.sin(rad) * safeDist
    return bPos + dirXZ * horiz + Vector3.new(0, heightY, 0)
end

function BossFarmSys:scanBosses(force)
    local found = {}
    for _, m in ipairs(getAllBosses(force)) do
        if isValidBoss(m) then table.insert(found, m) end
    end
    local hrp = getHRP()
    table.sort(found, function(a, b)
        local ra = modelRoot(a)
        local rb = modelRoot(b)
        local da = (hrp and ra) and (ra.Position - hrp.Position).Magnitude or math.huge
        local db = (hrp and rb) and (rb.Position - hrp.Position).Magnitude or math.huge
        return da < db
    end)
    self.pool = found
    if self.selectedBoss and not isValidBoss(self.selectedBoss) then self.selectedBoss = nil end
    if not self.selectedBoss and #found > 0 then self.selectedBoss = found[1] end
    refreshBossList(true)
    return found
end
function BossFarmSys:selectBoss(bossModel)
    if not isValidBoss(bossModel) then return end
    self.selectedBoss = bossModel
    self.manualMode = true
    refreshBossModeUi()
    self.status = (self.enabled and "Dang farm Boss: " or "Da chon Boss: ") .. normalizeName(bossModel.Name)
    refreshBossList(false)
end
function BossFarmSys:getActiveTarget()
    if self.manualMode and isValidBoss(self.selectedBoss) then
        return self.selectedBoss, modelRoot(self.selectedBoss)
    end
    local hrp = getHRP()
    if not hrp then return nil, nil end
    local bestM, bestR, bestD = nil, nil, math.huge
    for _, m in ipairs(getAllBosses(false)) do
        if isValidBoss(m) then
            local r = modelRoot(m)
            if r then
                local d = (r.Position - hrp.Position).Magnitude
                if d < bestD then bestD = d; bestM = m; bestR = r end
            end
        end
    end
    return bestM, bestR
end

function BossSkillSpamSys:start(fromBossFarm)
    if fromBossFarm then return end
    if self.conn then pcall(function() self.conn:Disconnect() end); self.conn = nil end
    setBlockState(false)
    self.enabled = true
    self.autoByBossFarm = false
    if bossSpamToggleRef and bossSpamToggleRef.set then bossSpamToggleRef.set(true) end
    self.status = "Dang tim Boss (4 Boss)..."
    self.conn = RunService.Heartbeat:Connect(function()
        if not self.enabled then
            self:stop(true)
            return
        end
        if not isAlive() then
            self.status = "Cho nhan vat"
            return
        end
        local boss, root = BossFarmSys:getActiveTarget()
        if not boss or not root then
            self.status = BossFarmSys.manualMode and "Cho Boss da chon..." or "Khong thay 1 trong 4 Boss"
            return
        end
        ensureToolEquipped()
        aimAtModel(boss, false, 0.95)
        local now = os.clock()
        if not skillCycleBusy and (now - self.lastCast) >= CONFIG.Combat.SkillSwitchDelay then
            self.lastCast = now
            runNextSkillCycle(boss, function()
                return self.enabled and isAlive() and isValidBoss(boss)
            end)
        end
        self.status = string.format("Spam %s • %s", normalizeName(boss.Name), currentSkillLabel)
    end)
end
function BossSkillSpamSys:stop(force)
    if not force and self.autoByBossFarm then return end
    self.enabled = false
    self.autoByBossFarm = false
    self.status = "Tat (Dung chieu thu cong)"
    cancelSkillCycle()
    setBlockState(false)
    if bossSpamToggleRef and bossSpamToggleRef.set then bossSpamToggleRef.set(false) end
    if self.conn then pcall(function() self.conn:Disconnect() end); self.conn = nil end
end

function BossFarmSys:start()
    self:stop()
    setBlockState(false)
    self:scanBosses(true)
    if #self.pool == 0 then
        notify("Chua thay Marco / Katakuri / Cake Queen / Kaido...", true)
    end
    self.enabled = true
    activeScanIdx = 1
    slotScanAt = 0
    cancelSkillCycle()
    self.phase = "APPROACH"
    self.phaseEnd = 0
    self.status = "Dang tim Boss (aim + thu cong chieu)..."

    local hum = getHumanoid()
    if hum then pcall(function() hum.PlatformStand = true; hum.AutoRotate = false end) end
    setBossFarmAnchor(false)

    self.clipConn = RunService.Stepped:Connect(function()
        local c = getCharacter()
        if not c then return end
        for _, p in ipairs(c:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
    end)

    self.aimConn = RunService.RenderStepped:Connect(function()
        if not self.enabled or not isAlive() then return end
        local boss, root = self:getActiveTarget()
        if boss and root then
            aimAtModel(boss, false, 0.92)
        end
    end)

    self.moveConn = RunService.Heartbeat:Connect(function(dt)
        if not self.enabled or not isAlive() then return end
        setBlockState(false)
        local hrp = getHRP()
        if not hrp then return end
        local h = getHumanoid()
        if h and not h.PlatformStand then
            pcall(function() h.PlatformStand = true; h.AutoRotate = false end)
        end

        local boss, root = self:getActiveTarget()
        if not boss or not root then
            setBossFarmAnchor(false)
            self.status = self.manualMode and "Cho Boss da chon..." or "Khong thay 4 Boss (dang quet)"
            return
        end

        setBossFarmAnchor(false)
        local bHum = boss:FindFirstChildOfClass("Humanoid")
        local bName = normalizeName(boss.Name)
        local phaseTag = detectBossPhaseLabel(boss, bHum)
        local aimPt = getTargetAimPoint(boss) or root.Position
        local bPos = root.Position
        local now = os.clock()
        local dirXZ = Vector3.new(hrp.Position.X - bPos.X, 0, hrp.Position.Z - bPos.Z)
        if dirXZ.Magnitude < 0.05 then dirXZ = Vector3.new(0, 0, -1) else dirXZ = dirXZ.Unit end

        local alpha = clamp(1 - (0.14 ^ math.max(dt * 60, 0.1)), 0.25, 1)

        if self.phase == "APPROACH" then
            local goal = computeElevatedFlyGoal(bPos, dirXZ, self.engage, self.elevAngle)
            local nextPos = hrp.Position:Lerp(goal, alpha)
            pcall(function()
                hrp.CFrame = CFrame.lookAt(nextPos, Vector3.new(aimPt.X, nextPos.Y, aimPt.Z))
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
            end)
            aimAtModel(boss, false, 0.92)
            self.status = string.format("Aim & bay %.0f° toi %s (%s) • Thu cong", self.elevAngle, bName, phaseTag)
            if (hrp.Position - goal).Magnitude <= 12 or (hrp.Position - bPos).Magnitude <= self.engage + 16 then
                self.phase = "CASTING"
                self.phaseEnd = now + CONFIG.Combat.BossCastTime
            end
        elseif self.phase == "CASTING" then
            local goal = computeElevatedFlyGoal(bPos, dirXZ, self.engage, self.elevAngle)
            local nextPos = hrp.Position:Lerp(goal, alpha)
            pcall(function()
                hrp.CFrame = CFrame.lookAt(nextPos, Vector3.new(aimPt.X, nextPos.Y, aimPt.Z))
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
            end)
            aimAtModel(boss, false, 0.92)
            self.status = string.format("Aim & bam %s [%s] • Thu cong", bName, phaseTag)
            if now >= self.phaseEnd then
                self.phase = "RETREAT"
                self.phaseEnd = now + CONFIG.Combat.BossCooldown
            end
        elseif self.phase == "RETREAT" then
            local retD = math.max(self.retreat, self.engage + 16)
            local goal = computeElevatedFlyGoal(bPos, dirXZ, retD, self.elevAngle)
            local nextPos = hrp.Position:Lerp(goal, alpha)
            pcall(function()
                hrp.CFrame = CFrame.lookAt(nextPos, Vector3.new(aimPt.X, nextPos.Y, aimPt.Z))
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
            end)
            aimAtModel(boss, false, 0.92)
            self.status = string.format("Aim & lui %.0f° %s (%.1fs) • Thu cong", self.elevAngle, bName, math.max(0, self.phaseEnd - now))
            if now >= self.phaseEnd then
                self.phase = "APPROACH"
                self.phaseEnd = 0
            end
        end
    end)
end
function BossFarmSys:stop()
    self.enabled = false
    cancelSkillCycle()
    setBlockState(false)
    self.phase = "APPROACH"
    self.phaseEnd = 0
    self.status = self.selectedBoss and ("Tat - Da chon: " .. normalizeName(self.selectedBoss.Name)) or "Tat - Chi ho tro 4 Boss"
    if self.moveConn then pcall(function() self.moveConn:Disconnect() end); self.moveConn = nil end
    if self.aimConn then pcall(function() self.aimConn:Disconnect() end); self.aimConn = nil end
    if self.clipConn then pcall(function() self.clipConn:Disconnect() end); self.clipConn = nil end
    setBossFarmAnchor(false)
    local hum = getHumanoid()
    if hum then pcall(function() hum.PlatformStand = false; hum.AutoRotate = true end) end
    if BossSkillSpamSys.autoByBossFarm then
        BossSkillSpamSys.autoByBossFarm = false
        BossSkillSpamSys:stop(true)
    end
end

-- ============================================================
-- BOSS ESP (!) (CHỈ 4 BOSS)
-- ============================================================
local BossESP = { enabled = false, entries = {}, conns = {}, lastScan = 0 }
local function clearBossEspEntry(model)
    local e = BossESP.entries[model]; if not e then return end
    if e.highlight then pcall(function() e.highlight:Destroy() end) end
    if e.billboard then pcall(function() e.billboard:Destroy() end) end
    if e.hpConn then pcall(function() e.hpConn:Disconnect() end) end
    BossESP.entries[model] = nil
end
local function refreshBossEspFor(model)
    clearBossEspEntry(model)
    if not BossESP.enabled or not isValidBoss(model) then return end
    local hum = model:FindFirstChildOfClass("Humanoid")
    local root = modelRoot(model)
    local anchor = model:FindFirstChild("Head") or root
    if not hum or not root or not anchor then return end

    local hl = Instance.new("Highlight")
    hl.Name = "BossESP"
    hl.FillColor = CONFIG.ESP.BossColor
    hl.OutlineColor = Color3.fromRGB(255, 235, 120)
    hl.FillTransparency = 0.65
    hl.OutlineTransparency = 0
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.Adornee = model
    hl.Parent = model

    local bb = Instance.new("BillboardGui")
    bb.Name = "BossESP"
    bb.Size = UDim2.fromOffset(156, 66)
    bb.StudsOffset = Vector3.new(0, 3.5, 0)
    bb.AlwaysOnTop = true
    bb.Adornee = anchor
    bb.Parent = anchor

    local bang = new("TextLabel", {
        Size = UDim2.fromOffset(26, 26), Position = UDim2.new(0.5, -13, 0, 0),
        BackgroundColor3 = Color3.fromRGB(25, 10, 12), Font = Enum.Font.GothamBlack,
        TextSize = 20, TextColor3 = CONFIG.ESP.BossColor, Text = "!", Parent = bb,
    })
    corner(bang, 13)

    new("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 27),
        Size = UDim2.new(1, 0, 0, 14), Font = Enum.Font.GothamBold, TextSize = 11,
        TextColor3 = Color3.fromRGB(255, 210, 130), TextStrokeTransparency = 0.25,
        TextTruncate = Enum.TextTruncate.AtEnd, Text = normalizeName(model.Name), Parent = bb,
    })
    local infoLbl = new("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 42),
        Size = UDim2.new(1, 0, 0, 18), Font = Enum.Font.GothamMedium, TextSize = 10,
        TextColor3 = Color3.fromRGB(240, 240, 240), TextStrokeTransparency = 0.25,
        Text = "0m • 100% HP", Parent = bb,
    })

    local function syncInfo(h)
        local myHrp = getHRP()
        local dist = myHrp and math.floor((root.Position - myHrp.Position).Magnitude) or 0
        local hpPct = (hum.MaxHealth > 0) and clamp(math.floor((h / hum.MaxHealth) * 100), 0, 100) or 100
        local phaseTag = detectBossPhaseLabel(model, hum)
        if phaseTag ~= "" then
            infoLbl.Text = string.format("%dm • %d%% HP • %s", dist, hpPct, phaseTag)
        else
            infoLbl.Text = string.format("%dm • %d%% HP", dist, hpPct)
        end
    end
    syncInfo(hum.Health)
    local hpConn = hum.HealthChanged:Connect(function(h)
        if h <= 0 and hum.MaxHealth > 0 then clearBossEspEntry(model) else syncInfo(h) end
    end)

    BossESP.entries[model] = { highlight = hl, billboard = bb, root = root, hum = hum, infoLbl = infoLbl, hpConn = hpConn }
end
function BossESP:syncAll()
    if not self.enabled then return end
    local foundSet = {}
    for _, m in ipairs(getAllBosses(false)) do
        if isValidBoss(m) then
            foundSet[m] = true
            if not self.entries[m] then refreshBossEspFor(m) end
        end
    end
    for m in pairs(self.entries) do
        if not foundSet[m] then clearBossEspEntry(m) end
    end
end
function BossESP:updateLoop()
    if not self.enabled then return end
    local now = os.clock()
    if now - self.lastScan >= 0.8 then self.lastScan = now; self:syncAll() end
    local myHrp = getHRP()
    for m, e in pairs(self.entries) do
        if not isValidBoss(m) then
            clearBossEspEntry(m)
        elseif e.root and e.root.Parent and e.infoLbl and e.hum then
            local dist = myHrp and math.floor((e.root.Position - myHrp.Position).Magnitude) or 0
            local hpPct = (e.hum.MaxHealth > 0) and clamp(math.floor((e.hum.Health / e.hum.MaxHealth) * 100), 0, 100) or 100
            local phaseTag = detectBossPhaseLabel(m, e.hum)
            if phaseTag ~= "" then
                e.infoLbl.Text = string.format("%dm • %d%% HP • %s", dist, hpPct, phaseTag)
            else
                e.infoLbl.Text = string.format("%dm • %d%% HP", dist, hpPct)
            end
        end
    end
end
function BossESP:start()
    if self.enabled then return end
    self.enabled = true
    self.lastScan = 0
    self:updateLoop()
    table.insert(self.conns, workspace.DescendantAdded:Connect(function(d)
        if not self.enabled then return end
        local model = d:IsA("Model") and d or (d.Parent and d.Parent:IsA("Model") and d.Parent or nil)
        if model and isBossModel(model) then
            task.defer(function()
                if self.enabled and isValidBoss(model) then refreshBossEspFor(model) end
            end)
        end
    end))
    table.insert(self.conns, workspace.DescendantRemoving:Connect(function(d)
        if self.entries[d] then clearBossEspEntry(d) end
    end))
end
function BossESP:stop()
    if not self.enabled then return end
    self.enabled = false
    for _, c in ipairs(self.conns) do pcall(function() c:Disconnect() end) end
    self.conns = {}
    for m in pairs(self.entries) do clearBossEspEntry(m) end
    self.entries = {}
end

-- ============================================================
-- PLAYER ESP & AIMBOT
-- ============================================================
local ESP = { enabled = false, entries = {}, playerConns = {} }
local function clearEspEntry(plr)
    local e = ESP.entries[plr]; if not e then return end
    if e.highlight then pcall(function() e.highlight:Destroy() end) end
    if e.billboard then pcall(function() e.billboard:Destroy() end) end
    for _, c in ipairs(e.conns) do c:Disconnect() end
    ESP.entries[plr] = nil
end
local function refreshEspFor(plr)
    if plr == LocalPlayer then return end
    clearEspEntry(plr)
    if not ESP.enabled then return end
    if CONFIG.ESP.SameTeamOnly and plr.Team ~= nil and plr.Team == LocalPlayer.Team then return end
    local char = plr.Character; if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return end
    local hl = Instance.new("Highlight")
    hl.Name = "UtilityESP"
    hl.FillColor = CONFIG.ESP.Color; hl.OutlineColor = CONFIG.ESP.Color
    hl.FillTransparency = 1; hl.OutlineTransparency = 0
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.Adornee = char; hl.Parent = char
    local head = char:FindFirstChild("Head") or char:FindFirstChildWhichIsA("BasePart")
    if not head then hl:Destroy(); return end
    local bb = Instance.new("BillboardGui")
    bb.Name = "UtilityESP"; bb.Size = UDim2.new(0, 156, 0, 54)
    bb.StudsOffset = Vector3.new(0, 3.0, 0); bb.AlwaysOnTop = true
    bb.Adornee = head; bb.Parent = head

    new("TextLabel", {
        BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 0),
        Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = CONFIG.ESP.Color,
        TextStrokeTransparency = 0.25, TextXAlignment = Enum.TextXAlignment.Center, Text = "v", Parent = bb,
    })

    new("TextLabel", {
        BackgroundTransparency = 1, Size = UDim2.new(1, -58, 0, 15), Position = UDim2.fromOffset(4, 14),
        Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = Color3.new(1, 1, 1),
        TextStrokeTransparency = 0.25, TextXAlignment = Enum.TextXAlignment.Left,
        Text = CONFIG.ESP.ShowName and plr.Name or "", Visible = CONFIG.ESP.ShowName, Parent = bb,
    })
    local distL = new("TextLabel", {
        BackgroundTransparency = 1, Size = UDim2.new(0, 50, 0, 15), Position = UDim2.new(1, -54, 0, 14),
        Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = Color3.fromRGB(220, 220, 220),
        TextStrokeTransparency = 0.25, TextXAlignment = Enum.TextXAlignment.Right, Text = "0",
        Visible = CONFIG.ESP.ShowDistance, Parent = bb,
    })
    local hpTextL = new("TextLabel", {
        BackgroundTransparency = 1, Size = UDim2.new(1, -8, 0, 12), Position = UDim2.fromOffset(4, 28),
        Font = Enum.Font.GothamMedium, TextSize = 10, TextColor3 = Color3.fromRGB(185, 255, 195),
        TextStrokeTransparency = 0.25, TextXAlignment = Enum.TextXAlignment.Left,
        Text = formatHpText(hum.Health, hum.MaxHealth), Visible = CONFIG.ESP.ShowHealth, Parent = bb,
    })
    local hpB = new("Frame", {
        BackgroundTransparency = 1, Size = UDim2.new(1, -8, 0, 5),
        Position = UDim2.new(0, 4, 0, 42), Visible = CONFIG.ESP.ShowHealth, Parent = bb,
    })
    local hpF = new("Frame", {
        BackgroundColor3 = Color3.fromRGB(80, 200, 90), Size = UDim2.new(1, 0, 1, 0), Parent = hpB,
    })
    corner(hpF, 2)
    local function syncHp(h)
        hpTextL.Text = formatHpText(h, hum.MaxHealth)
        local mx = hum.MaxHealth
        if mx > 0 then
            hpF.Size = UDim2.new(math.clamp(h / mx, 0, 1), 0, 1, 0)
            hpF.BackgroundColor3 = Color3.fromRGB(math.floor(255 * (1 - h / mx)), math.floor(255 * (h / mx)), 80)
        end
    end
    local conns = {}
    table.insert(conns, hum.HealthChanged:Connect(syncHp))
    syncHp(hum.Health)
    ESP.entries[plr] = { highlight = hl, billboard = bb, distLabel = distL, conns = conns }
end
local function espDistanceLoop()
    if not ESP.enabled then return end
    local myHrp = getHRP(); if not myHrp then return end
    for plr, e in pairs(ESP.entries) do
        if e.distLabel and plr.Character then
            local root = plr.Character:FindFirstChild("HumanoidRootPart")
            if root then
                e.distLabel.Text = string.format("%d", math.floor((root.Position - myHrp.Position).Magnitude))
            end
        end
    end
end
function ESP:_hookPlayer(plr)
    if plr == LocalPlayer then return end
    table.insert(self.playerConns, plr.CharacterAdded:Connect(function(char)
        char:WaitForChild("Humanoid", 5)
        if self.enabled then refreshEspFor(plr) end
    end))
    table.insert(self.playerConns, plr.CharacterRemoving:Connect(function() clearEspEntry(plr) end))
    refreshEspFor(plr)
end
function ESP:start()
    if self.enabled then return end
    self.enabled = true
    for _, plr in ipairs(Players:GetPlayers()) do self:_hookPlayer(plr) end
    table.insert(self.playerConns, Players.PlayerAdded:Connect(function(plr) self:_hookPlayer(plr) end))
    table.insert(self.playerConns, Players.PlayerRemoving:Connect(clearEspEntry))
    table.insert(self.playerConns, LocalPlayer.CharacterAdded:Connect(function()
        task.wait(0.2)
        if self.enabled then
            for _, plr in ipairs(Players:GetPlayers()) do refreshEspFor(plr) end
        end
    end))
end
function ESP:stop()
    if not self.enabled then return end
    self.enabled = false
    for _, c in ipairs(self.playerConns) do c:Disconnect() end
    self.playerConns = {}
    for plr in pairs(self.entries) do clearEspEntry(plr) end
    self.entries = {}
end

local AimBot = {
    enabled = false, trigger = "Giu chuot phai", targetMode = "Nguoi choi", aimPart = "Dau",
    fov = CONFIG.Aim.Fov.Default, smooth = CONFIG.Aim.Smooth, teamCheck = true, wallCheck = true, showFov = true,
    target = nil, fovCircle = nil, _cand = nil, _candAt = 0,
}
if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
    AimBot.trigger = "Luon bat"
end
local AIM_BIND = "UtilityAimBot"
local AIM_PARTS = {
    ["Dau"] = { "Head", "HumanoidRootPart" },
    ["Than"] = { "UpperTorso", "Torso", "HumanoidRootPart" },
}
local aimRayParams = RaycastParams.new()
aimRayParams.FilterType = Enum.RaycastFilterType.Exclude
aimRayParams.IgnoreWater = true

local function aimPartOf(model)
    for _, n in ipairs(AIM_PARTS[AimBot.aimPart] or AIM_PARTS["Dau"]) do
        local p = model:FindFirstChild(n)
        if p and p:IsA("BasePart") then return p end
    end
    return model.PrimaryPart
end
function AimBot:_candidates()
    local now = os.clock()
    if self._cand and now - self._candAt < CONFIG.Aim.CandidateRefresh then return self._cand end
    local list = {}
    if self.targetMode ~= "Boss" then
        for _, plr in ipairs(Players:GetPlayers()) do
            local sameTeam = plr.Team ~= nil and plr.Team == LocalPlayer.Team
            if plr ~= LocalPlayer and plr.Character and not (self.teamCheck and sameTeam) then
                table.insert(list, plr.Character)
            end
        end
    end
    if self.targetMode ~= "Nguoi choi" then
        for _, m in ipairs(getAllBosses(false)) do table.insert(list, m) end
    end
    self._cand, self._candAt = list, now
    return list
end
local function canSee(cam, part, model)
    if not AimBot.wallCheck then return true end
    local ignore = { model }
    local myChar = getCharacter()
    if myChar then table.insert(ignore, myChar) end
    aimRayParams.FilterDescendantsInstances = ignore
    local origin = cam.CFrame.Position
    return workspace:Raycast(origin, part.Position - origin, aimRayParams) == nil
end
local function scoreTarget(cam, center, model, limit)
    if not model or not model.Parent then return nil end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return nil end
    local part = aimPartOf(model)
    if not part then return nil end
    local camPos = cam.CFrame.Position
    if (part.Position - camPos).Magnitude > CONFIG.Aim.MaxDistance then return nil end
    local sp, onScreen = cam:WorldToViewportPoint(part.Position)
    if not onScreen then return nil end
    local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
    if d > limit or not canSee(cam, part, model) then return nil end
    return part, d
end
local function findAimTarget(cam, center)
    local bestModel, bestPart, bestDist = nil, nil, AimBot.fov
    for _, model in ipairs(AimBot:_candidates()) do
        local part, d = scoreTarget(cam, center, model, bestDist)
        if part then bestModel, bestPart, bestDist = model, part, d end
    end
    return bestModel, bestPart
end
local function aimStep(dt)
    local cam = workspace.CurrentCamera
    local holding = AimBot.trigger == "Luon bat"
        or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
    if not cam or not holding or not isAlive() then AimBot.target = nil; return end
    local center = cam.ViewportSize / 2
    local model, part = AimBot.target, nil
    if model then part = scoreTarget(cam, center, model, AimBot.fov * 1.25) end
    if not part then model, part = findAimTarget(cam, center) end
    AimBot.target = part and model or nil
    if not part then return end
    local camCF = cam.CFrame
    local alpha = 1 - AimBot.smooth ^ (dt * 60)
    cam.CFrame = camCF:Lerp(CFrame.lookAt(camCF.Position, part.Position), alpha)
end
function AimBot:refreshCircle()
    local c = self.fovCircle
    if not c then return end
    c.Size = UDim2.fromOffset(self.fov * 2, self.fov * 2)
    c.Visible = self.enabled and self.showFov
end
function AimBot:set(key, value)
    self[key] = value
    self.target = nil; self._cand = nil
    self:refreshCircle()
end
function AimBot:start()
    if self.enabled then return end
    self.enabled = true
    RunService:BindToRenderStep(AIM_BIND, Enum.RenderPriority.Camera.Value + 1, aimStep)
    self:refreshCircle()
end
function AimBot:stop()
    if not self.enabled then return end
    self.enabled = false
    pcall(function() RunService:UnbindFromRenderStep(AIM_BIND) end)
    self.target = nil; self._cand = nil
    self:refreshCircle()
end

-- ============================================================
-- UI COMPONENTS & BUILD UI
-- ============================================================
local GlobalConns = {}
local function track(conn) table.insert(GlobalConns, conn); return conn end
local layoutCounter = 0
local function nextOrder() layoutCounter += 1; return layoutCounter end
local function isPress(input)
    local t = input.UserInputType
    return t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch
end

local Drag = { input = nil, move = nil, finish = nil }
local function beginDrag(input, onMove, onEnd)
    Drag.input, Drag.move, Drag.finish = input, onMove, onEnd
end
local function isDragInput(input, dragInput, mouseType)
    return input == dragInput or (input.UserInputType == mouseType and dragInput.UserInputType == Enum.UserInputType.MouseButton1)
end
track(UserInputService.InputChanged:Connect(function(input)
    if Drag.input and isDragInput(input, Drag.input, Enum.UserInputType.MouseMovement) then
        Drag.move(input.Position)
    end
end))
track(UserInputService.InputEnded:Connect(function(input)
    if Drag.input and isDragInput(input, Drag.input, Enum.UserInputType.MouseButton1) then
        local finish = Drag.finish
        Drag.input, Drag.move, Drag.finish = nil, nil, nil
        if finish then finish() end
    end
end))

local function label(parent, props)
    props.BackgroundTransparency = 1
    props.Font = props.Font or Enum.Font.GothamMedium
    props.TextSize = props.TextSize or 12
    props.TextColor3 = props.TextColor3 or THEME.Text
    props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
    props.Parent = parent
    return new("TextLabel", props)
end
local function hoverable(btn, base, hover)
    btn.MouseEnter:Connect(function() tween(btn, { BackgroundColor3 = hover }) end)
    btn.MouseLeave:Connect(function() tween(btn, { BackgroundColor3 = base }) end)
end
local function rowCard(parent, height, class)
    local row = new(class or "TextButton", {
        BackgroundColor3 = THEME.Card, Size = UDim2.new(1, 0, 0, height),
        LayoutOrder = nextOrder(), Parent = parent,
    })
    if row:IsA("TextButton") then row.AutoButtonColor = false; row.Text = "" end
    corner(row, 6)
    return row
end
local function safeCall(fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then
        warn("[UtilityHub]", err)
        notify("Loi: " .. tostring(err), true)
    end
end

local UI = {}
function UI.section(page, title)
    label(page, {
        Text = title, Font = Enum.Font.GothamBold, TextSize = 11,
        TextColor3 = THEME.Accent, Size = UDim2.new(1, 0, 0, 20),
        TextYAlignment = Enum.TextYAlignment.Bottom, LayoutOrder = nextOrder(),
    })
end
function UI.toggle(page, text, default, callback)
    local row = rowCard(page, 34)
    hoverable(row, THEME.Card, THEME.CardHover)
    label(row, { Text = text, Size = UDim2.new(1, -64, 1, 0), Position = UDim2.fromOffset(12, 0) })
    local sw = new("Frame", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
        Size = UDim2.fromOffset(36, 18), BackgroundColor3 = THEME.Off, Parent = row,
    })
    corner(sw, 9)
    local knob = new("Frame", {
        AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(14, 14),
        BackgroundColor3 = Color3.new(1, 1, 1), Parent = sw,
    })
    corner(knob, 7)
    local state = not not default
    local function render(animate)
        local swColor = state and THEME.Accent or THEME.Off
        local knobPos = state and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)
        if animate then
            tween(sw, { BackgroundColor3 = swColor })
            tween(knob, { Position = knobPos })
        else
            sw.BackgroundColor3 = swColor; knob.Position = knobPos
        end
    end
    render(false)
    row.MouseButton1Click:Connect(function()
        state = not state
        render(true)
        safeCall(callback, state)
    end)
    return { set = function(v) state = not not v; render(true) end }
end
function UI.slider(page, text, min, max, default, callback, isFloat)
    local row = rowCard(page, 50, "Frame")
    label(row, { Text = text, Size = UDim2.new(1, -80, 0, 28), Position = UDim2.fromOffset(12, 2) })
    local box = new("TextBox", {
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 6),
        Size = UDim2.fromOffset(54, 20), BackgroundColor3 = THEME.Bg,
        Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = THEME.Text,
        ClearTextOnFocus = false, Text = "", Parent = row,
    })
    corner(box, 4)
    local bar = new("Frame", {
        Position = UDim2.new(0, 12, 0, 36), Size = UDim2.new(1, -24, 0, 5),
        BackgroundColor3 = THEME.Off, Parent = row,
    })
    corner(bar, 3)
    local fill = new("Frame", { BackgroundColor3 = THEME.Accent, Size = UDim2.fromScale(0, 1), Parent = bar })
    corner(fill, 3)
    local knob = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(12, 12),
        BackgroundColor3 = Color3.new(1, 1, 1), Parent = bar,
    })
    corner(knob, 6)
    local hit = new("Frame", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 28),
        Size = UDim2.new(1, 0, 1, -28), Parent = row,
    })
    local value
    local function setValue(v, fire)
        v = clamp(tonumber(v) or value or default, min, max)
        if not isFloat then v = math.floor(v + 0.5) end
        local changed = v ~= value
        value = v
        local a = (v - min) / (max - min)
        fill.Size = UDim2.fromScale(a, 1)
        knob.Position = UDim2.fromScale(a, 0.5)
        box.Text = isFloat and string.format("%.2f", v) or tostring(v)
        if fire and changed then safeCall(callback, v) end
    end
    setValue(default, false)
    local function fromX(x)
        setValue(min + (x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X * (max - min), true)
    end
    hit.InputBegan:Connect(function(input)
        if not isPress(input) then return end
        page.ScrollingEnabled = false
        beginDrag(input, function(pos) fromX(pos.X) end, function() page.ScrollingEnabled = true end)
        fromX(input.Position.X)
    end)
    box.FocusLost:Connect(function() setValue(box.Text, true) end)
end
function UI.dropdown(page, text, getItems, onChange, default)
    local holder = new("Frame", {
        BackgroundColor3 = THEME.Card, Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), Parent = page,
    })
    corner(holder, 6)
    new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Parent = holder })
    local head = new("TextButton", {
        AutoButtonColor = false, Text = "", BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 1, Parent = holder,
    })
    label(head, { Text = text, Size = UDim2.new(0.5, -12, 1, 0), Position = UDim2.fromOffset(12, 0) })
    local valueLbl = label(head, {
        Text = default or "Chon...", TextColor3 = THEME.Accent,
        TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd,
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -28, 0, 0), Size = UDim2.new(0.5, -28, 1, 0),
    })
    local arrow = label(head, {
        Text = "v", TextSize = 11, TextColor3 = THEME.SubText,
        TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -8, 0, 0), Size = UDim2.new(0, 16, 1, 0),
    })
    local body = new("Frame", {
        BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y, Visible = false, LayoutOrder = 2, Parent = holder,
    })
    padding(body, 0, 8, 8, 8)
    new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, Parent = body })
    local current, items = default, {}
    local function setOpen(open)
        body.Visible = open
        arrow.Text = open and "^" or "v"
    end
    local function rebuild()
        for _, b in pairs(items) do b:Destroy() end
        items = {}
        for i, name in ipairs(getItems()) do
            local b = new("TextButton", {
                AutoButtonColor = false, Text = "   " .. name, Size = UDim2.new(1, 0, 0, 24),
                BackgroundColor3 = name == current and THEME.Accent or THEME.Bg,
                Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = THEME.Text,
                TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = i, Parent = body,
            })
            corner(b, 4)
            b.MouseButton1Click:Connect(function()
                current = name; valueLbl.Text = name
                setOpen(false)
                safeCall(onChange, name)
            end)
            items[name] = b
        end
    end
    head.MouseButton1Click:Connect(function()
        local open = not body.Visible
        if open then rebuild() end
        setOpen(open)
    end)
end
function UI.playerSelectorList(page, onSelectPlayer)
    local box = new("ScrollingFrame", {
        BackgroundColor3 = THEME.Side, Size = UDim2.new(1, 0, 0, 96),
        ScrollBarThickness = 3, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), Parent = page,
    })
    corner(box, 6); stroke(box, THEME.Stroke); padding(box, 5, 6, 5, 6)
    new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = box })
    local emptyLbl = label(box, {
        Text = "Chua co nguoi choi khac trong server.", TextSize = 10,
        TextColor3 = THEME.SubText, Size = UDim2.new(1, 0, 0, 24),
    })
    local entries = {}
    local function getStats(plr, hrp)
        local c = plr and plr.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        local r = c and modelRoot(c)
        local dist = (hrp and r) and math.floor((r.Position - hrp.Position).Magnitude) or 0
        local hpPct = (h and h.MaxHealth > 0) and clamp(math.floor((h.Health / h.MaxHealth) * 100), 0, 100) or 0
        return dist, hpPct
    end
    local function rebuild(pool, selectedPlr)
        for _, item in ipairs(entries) do
            if item.btn and item.btn.Parent then pcall(function() item.btn:Destroy() end) end
        end
        entries = {}
        if not pool or #pool == 0 then emptyLbl.Visible = true; return end
        emptyLbl.Visible = false
        local hrp = getHRP()
        for i, plr in ipairs(pool) do
            local dist, hpPct = getStats(plr, hrp)
            local isSel = (plr == selectedPlr)
            local rowBtn = new("TextButton", {
                AutoButtonColor = false, Size = UDim2.new(1, 0, 0, 24),
                BackgroundColor3 = isSel and THEME.Accent or THEME.Card,
                Font = Enum.Font.GothamMedium, TextSize = 10, TextColor3 = THEME.Text,
                TextXAlignment = Enum.TextXAlignment.Left,
                Text = string.format("  %d. %s (%dm - %d%% HP)", i, plr.Name, dist, hpPct),
                LayoutOrder = i, Parent = box,
            })
            corner(rowBtn, 5)
            stroke(rowBtn, isSel and THEME.Text or THEME.Stroke, isSel and 1.2 or 1)
            rowBtn.MouseButton1Click:Connect(function()
                if onSelectPlayer then safeCall(onSelectPlayer, plr) end
            end)
            table.insert(entries, { btn = rowBtn, idx = i, plr = plr })
        end
    end
    local function sync(pool, selectedPlr)
        if not pool or #pool == 0 or #entries ~= #pool then rebuild(pool, selectedPlr); return end
        local hrp = getHRP()
        for _, item in ipairs(entries) do
            local plr = item.plr
            if not plr or not plr.Parent then rebuild(pool, selectedPlr); return end
            local isSel = (plr == selectedPlr)
            local dist, hpPct = getStats(plr, hrp)
            item.btn.BackgroundColor3 = isSel and THEME.Accent or THEME.Card
            item.btn.Text = string.format("  %d. %s (%dm - %d%% HP)", item.idx, plr.Name, dist, hpPct)
        end
    end
    return { rebuild = rebuild, sync = sync }
end
function UI.bossSelectorList(page, onSelectBoss)
    local box = new("ScrollingFrame", {
        BackgroundColor3 = THEME.Side, Size = UDim2.new(1, 0, 0, 96),
        ScrollBarThickness = 3, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), Parent = page,
    })
    corner(box, 6); stroke(box, THEME.Stroke); padding(box, 5, 6, 5, 6)
    new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = box })
    local emptyLbl = label(box, {
        Text = "Chua thay Boss (Marco / Katakuri / Cake Queen / Kaido).", TextSize = 10,
        TextColor3 = THEME.SubText, Size = UDim2.new(1, 0, 0, 24),
    })
    local entries = {}
    local function getStats(boss, hrp)
        local h = boss and boss:FindFirstChildOfClass("Humanoid")
        local r = modelRoot(boss)
        local dist = (hrp and r) and math.floor((r.Position - hrp.Position).Magnitude) or 0
        local hpPct = (h and h.MaxHealth > 0) and clamp(math.floor((h.Health / h.MaxHealth) * 100), 0, 100) or 0
        local phaseTag = detectBossPhaseLabel(boss, h)
        return dist, hpPct, phaseTag
    end
    local function rebuild(pool, selectedBoss)
        for _, item in ipairs(entries) do
            if item.btn and item.btn.Parent then pcall(function() item.btn:Destroy() end) end
        end
        entries = {}
        if not pool or #pool == 0 then emptyLbl.Visible = true; return end
        emptyLbl.Visible = false
        local hrp = getHRP()
        for i, boss in ipairs(pool) do
            local dist, hpPct, phaseTag = getStats(boss, hrp)
            local isSel = (boss == selectedBoss)
            local rowBtn = new("TextButton", {
                AutoButtonColor = false, Size = UDim2.new(1, 0, 0, 24),
                BackgroundColor3 = isSel and CONFIG.ESP.BossColor or THEME.Card,
                Font = Enum.Font.GothamMedium, TextSize = 10, TextColor3 = THEME.Text,
                TextXAlignment = Enum.TextXAlignment.Left,
                Text = string.format("  %d. %s [%s] (%dm - %d%% HP)", i, normalizeName(boss.Name), phaseTag, dist, hpPct),
                LayoutOrder = i, Parent = box,
            })
            corner(rowBtn, 5)
            stroke(rowBtn, isSel and THEME.Text or THEME.Stroke, isSel and 1.2 or 1)
            rowBtn.MouseButton1Click:Connect(function()
                if onSelectBoss then safeCall(onSelectBoss, boss) end
            end)
            table.insert(entries, { btn = rowBtn, idx = i, boss = boss })
        end
    end
    local function sync(pool, selectedBoss)
        if not pool or #pool == 0 or #entries ~= #pool then rebuild(pool, selectedBoss); return end
        local hrp = getHRP()
        for _, item in ipairs(entries) do
            local boss = item.boss
            if not isValidBoss(boss) then rebuild(pool, selectedBoss); return end
            local isSel = (boss == selectedBoss)
            local dist, hpPct, phaseTag = getStats(boss, hrp)
            item.btn.BackgroundColor3 = isSel and CONFIG.ESP.BossColor or THEME.Card
            item.btn.Text = string.format("  %d. %s [%s] (%dm - %d%% HP)", item.idx, normalizeName(boss.Name), phaseTag, dist, hpPct)
        end
    end
    return { rebuild = rebuild, sync = sync }
end
function UI.npcSelectorList(page, onSelectNpc)
    local box = new("ScrollingFrame", {
        BackgroundColor3 = THEME.Side, Size = UDim2.new(1, 0, 0, 96),
        ScrollBarThickness = 3, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), Parent = page,
    })
    corner(box, 6); stroke(box, THEME.Stroke); padding(box, 5, 6, 5, 6)
    new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = box })
    local emptyLbl = label(box, {
        Text = "Chua tim thay NPC chuc nang.", TextSize = 10,
        TextColor3 = THEME.SubText, Size = UDim2.new(1, 0, 0, 24),
    })
    local entries = {}
    local function getDist(npc, hrp)
        local r = getNpcTargetPart(npc)
        return (hrp and r) and math.floor((r.Position - hrp.Position).Magnitude) or 0
    end
    local function rebuild(pool, selectedNpc)
        for _, item in ipairs(entries) do
            if item.btn and item.btn.Parent then pcall(function() item.btn:Destroy() end) end
        end
        entries = {}
        if not pool or #pool == 0 then emptyLbl.Visible = true; return end
        emptyLbl.Visible = false
        local hrp = getHRP()
        for i, npc in ipairs(pool) do
            local dist = getDist(npc, hrp)
            local isSel = (npc == selectedNpc)
            local rowBtn = new("TextButton", {
                AutoButtonColor = false, Size = UDim2.new(1, 0, 0, 24),
                BackgroundColor3 = isSel and THEME.Accent or THEME.Card,
                Font = Enum.Font.GothamMedium, TextSize = 10, TextColor3 = THEME.Text,
                TextXAlignment = Enum.TextXAlignment.Left,
                Text = string.format("  %d. %s (%dm)", i, getNpcDisplayName(npc), dist),
                LayoutOrder = i, Parent = box,
            })
            corner(rowBtn, 5)
            stroke(rowBtn, isSel and THEME.Text or THEME.Stroke, isSel and 1.2 or 1)
            rowBtn.MouseButton1Click:Connect(function()
                if onSelectNpc then safeCall(onSelectNpc, npc) end
            end)
            table.insert(entries, { btn = rowBtn, idx = i, npc = npc })
        end
    end
    local function sync(pool, selectedNpc)
        if not pool or #pool == 0 or #entries ~= #pool then rebuild(pool, selectedNpc); return end
        local hrp = getHRP()
        for _, item in ipairs(entries) do
            local npc = item.npc
            if not isValidFunctionalNpc(npc) then rebuild(pool, selectedNpc); return end
            local isSel = (npc == selectedNpc)
            local dist = getDist(npc, hrp)
            item.btn.BackgroundColor3 = isSel and THEME.Accent or THEME.Card
            item.btn.Text = string.format("  %d. %s (%dm)", item.idx, getNpcDisplayName(npc), dist)
        end
    end
    return { rebuild = rebuild, sync = sync }
end
function UI.button(page, text, callback, color)
    local base = color or THEME.Card
    local b = rowCard(page, 32)
    b.BackgroundColor3 = base
    b.Text = text; b.Font = Enum.Font.GothamBold; b.TextSize = 12; b.TextColor3 = THEME.Text
    hoverable(b, base, base:Lerp(Color3.new(1, 1, 1), 0.08))
    b.MouseButton1Click:Connect(function() safeCall(callback) end)
    return b
end
function UI.status(page)
    local row = rowCard(page, 26, "Frame")
    row.BackgroundColor3 = THEME.Bg
    stroke(row, THEME.Stroke)
    return label(row, {
        Text = "Trang thai: Tat", TextSize = 11, Font = Enum.Font.Gotham,
        TextColor3 = THEME.SubText, TextTruncate = Enum.TextTruncate.AtEnd,
        Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -20, 1, 0),
    })
end
function UI.damageBoard(page)
    local board = rowCard(page, 84, "Frame")
    board.BackgroundColor3 = THEME.Bg
    stroke(board, THEME.Stroke)
    padding(board, 6, 8, 6, 8)
    return label(board, {
        Text = "Chua ghi nhan sat thuong cua ban len Boss.",
        TextSize = 10, Font = Enum.Font.GothamMedium, TextColor3 = THEME.Text,
        TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true,
        Size = UDim2.fromScale(1, 1),
    })
end
function UI.note(page, text)
    label(page, {
        Text = text, TextSize = 11, Font = Enum.Font.Gotham, TextColor3 = THEME.SubText,
        TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.new(1, 0, 0, 0), LayoutOrder = nextOrder(),
    })
end

local WIN = { W = 490, H = 340, Top = 42, Side = 132, Foot = 26 }

local screenGui = new("ScreenGui", {
    Name = CONFIG.GuiName, ResetOnSpawn = false, IgnoreGuiInset = true,
    DisplayOrder = 999999, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})

local function attachGui(gui)
    if not gui then return false end
    for _, target in ipairs(getGuiTargets()) do
        local ok = pcall(function()
            gui.Enabled = true
            gui.Parent = target
        end)
        if ok and gui.Parent == target then
            return true
        end
    end
    return false
end

attachGui(screenGui)

NotifyContainer = new("Frame", {
    BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
    Position = UDim2.new(0.5, 0, 0, 56), Size = UDim2.new(1, 0, 0, 0), Parent = screenGui,
})
new("UIListLayout", {
    Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center,
    SortOrder = Enum.SortOrder.LayoutOrder, Parent = NotifyContainer,
})

AimBot.fovCircle = new("Frame", {
    BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5), Visible = false, Parent = screenGui,
})
new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = AimBot.fovCircle })
stroke(AimBot.fovCircle, THEME.Accent, 1.5, 0.25)
AimBot:refreshCircle()

local toggleBtn = new("TextButton", {
    Size = UDim2.fromOffset(46, 46), Position = UDim2.new(1, -60, 0, 60),
    BackgroundColor3 = THEME.Bg, AutoButtonColor = false, Text = "D",
    TextColor3 = THEME.Accent, Font = Enum.Font.GothamBlack, TextSize = 20,
    Visible = true, ZIndex = 20, Parent = screenGui,
})
corner(toggleBtn, 23)
stroke(toggleBtn, THEME.Accent, 2)

local main = new("Frame", {
    Name = "Main", AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(WIN.W, WIN.H),
    BackgroundColor3 = THEME.Bg, ClipsDescendants = true, Visible = true, ZIndex = 10,
    Parent = screenGui,
})
corner(main, 10)
stroke(main, THEME.Stroke)
local mainScale = new("UIScale", { Parent = main })

local topBar = new("Frame", {
    BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, WIN.Top), Parent = main,
})
local logo = new("Frame", {
    Position = UDim2.fromOffset(12, 9), Size = UDim2.fromOffset(24, 24),
    BackgroundColor3 = THEME.Accent, Parent = topBar,
})
corner(logo, 6)
label(logo, {
    Text = "D", Font = Enum.Font.GothamBlack, TextSize = 14,
    TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1),
})
label(topBar, {
    Text = "UTILITY HUB", Font = Enum.Font.GothamBold, TextSize = 13,
    Position = UDim2.fromOffset(44, 6), Size = UDim2.new(1, -130, 0, 16),
})
label(topBar, {
    Text = CONFIG.ToggleKey.Name .. ": an/hien  |  keo thanh nay de di chuyen",
    Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = THEME.SubText,
    TextTruncate = Enum.TextTruncate.AtEnd,
    Position = UDim2.fromOffset(44, 22), Size = UDim2.new(1, -130, 0, 14),
})
local function topButton(text, xOffset, hoverColor)
    local b = new("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, xOffset, 0.5, 0),
        Size = UDim2.fromOffset(26, 26), BackgroundColor3 = THEME.Card,
        AutoButtonColor = false, Text = text, TextColor3 = THEME.Text,
        Font = Enum.Font.GothamBold, TextSize = 14, Parent = topBar,
    })
    corner(b, 6)
    hoverable(b, THEME.Card, hoverColor)
    return b
end
local closeBtn = topButton("x", -10, THEME.Danger)
local minimizeBtn = topButton("-", -42, THEME.CardHover)
new("Frame", {
    BackgroundColor3 = THEME.Stroke, Position = UDim2.fromOffset(0, WIN.Top),
    Size = UDim2.new(1, 0, 0, 1), Parent = main,
})

local body = new("Frame", {
    BackgroundTransparency = 1, Position = UDim2.fromOffset(0, WIN.Top + 1),
    Size = UDim2.new(1, 0, 1, -(WIN.Top + 1)), Parent = main,
})
local sidebar = new("Frame", {
    BackgroundColor3 = THEME.Side, Size = UDim2.new(0, WIN.Side, 1, 0), Parent = body,
})
corner(sidebar, 10)
new("Frame", { BackgroundColor3 = THEME.Side, Size = UDim2.new(1, 0, 0, 10), Parent = sidebar })
new("Frame", {
    BackgroundColor3 = THEME.Side, Position = UDim2.new(1, -10, 0, 0),
    Size = UDim2.new(0, 10, 1, 0), Parent = sidebar,
})
local tabList = new("Frame", {
    BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = sidebar,
})
padding(tabList, 8, 8, 8, 8)
new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = tabList })

local contentArea = new("Frame", {
    BackgroundTransparency = 1, Position = UDim2.fromOffset(WIN.Side, 0),
    Size = UDim2.new(1, -WIN.Side, 1, -WIN.Foot), Parent = body,
})
local footer = new("Frame", {
    BackgroundTransparency = 1, Position = UDim2.new(0, WIN.Side, 1, -WIN.Foot),
    Size = UDim2.new(1, -WIN.Side, 0, WIN.Foot), Parent = body,
})
new("Frame", { BackgroundColor3 = THEME.Stroke, Size = UDim2.new(1, 0, 0, 1), Parent = footer })
local footerText = label(footer, {
    Text = "San sang", Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = THEME.SubText,
    TextTruncate = Enum.TextTruncate.AtEnd,
    Position = UDim2.fromOffset(10, 1), Size = UDim2.new(1, -20, 1, -1),
})

local Tabs = { list = {}, current = nil }
local function selectTab(tab)
    if not tab or Tabs.current == tab then return end
    Tabs.current = tab
    for _, t in ipairs(Tabs.list) do
        local on = t == tab
        t.page.Visible = on
        tween(t.button, { BackgroundColor3 = on and THEME.Card or THEME.Side })
        tween(t.text, { TextColor3 = on and THEME.Text or THEME.SubText })
        tween(t.bar, { BackgroundTransparency = on and 0 or 1 })
    end
end
local function newTab(prefix, name)
    local button = new("TextButton", {
        AutoButtonColor = false, Text = "", BackgroundColor3 = THEME.Side,
        Size = UDim2.new(1, 0, 0, 32), LayoutOrder = #Tabs.list + 1, Parent = tabList,
    })
    corner(button, 6)
    local bar = new("Frame", {
        BackgroundColor3 = THEME.Accent, BackgroundTransparency = 1,
        Position = UDim2.new(0, 0, 0.5, -8), Size = UDim2.fromOffset(3, 16), Parent = button,
    })
    corner(bar, 2)
    local text = label(button, {
        Text = "[" .. prefix .. "] " .. name, TextColor3 = THEME.SubText,
        Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -10, 1, 0),
    })
    local page = new("ScrollingFrame", {
        BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false,
        ScrollBarThickness = 3, ScrollBarImageColor3 = THEME.Stroke,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y, Parent = contentArea,
    })
    padding(page, 4, 12, 10, 10)
    new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = page })
    local tab = { button = button, bar = bar, text = text, page = page }
    table.insert(Tabs.list, tab)
    button.MouseButton1Click:Connect(function() selectTab(tab) end)
    return page
end

local pageBounty = newTab("B", "Bounty")
UI.section(pageBounty, "Chon Nhan Vat De Farm")
bountyListUiRef = UI.playerSelectorList(pageBounty, function(plr) BountyFarmSys:selectPlayer(plr) end)
UI.button(pageBounty, "Lam moi danh sach nguoi choi", function() BountyFarmSys:scanPlayers() end)
UI.toggle(pageBounty, "Farm Bounty", false, function(on)
    if on then
        if BossFarmSys.enabled then BossFarmSys:stop() end
        BountyFarmSys:start()
    else
        BountyFarmSys:stop(true)
    end
end)
UI.toggle(pageBounty, "Tu dong dung chieu (Bounty)", false, function(on)
    BountyFarmSys:setAutoSkill(on)
end)
UI.slider(pageBounty, "Khoang cach sau lung (m)", 1, 80, BountyFarmSys.distance, function(v) BountyFarmSys.distance = v end)
UI.slider(pageBounty, "Goc do cao tu tren xuong (deg)", -85, 85, BountyFarmSys.elevAngle, function(v) BountyFarmSys.elevAngle = v end)
UI.slider(pageBounty, "Goc do so voi nguoi choi (deg)", -180, 180, BountyFarmSys.angle, function(v) BountyFarmSys.angle = v end)
UI.slider(pageBounty, "Goc do so voi nguoi choi (do sao, deg)", -180, 180, BountyFarmSys.starAngle, function(v) BountyFarmSys.starAngle = v end)
local bountyStatus = UI.status(pageBounty)

local pageBoss = newTab("K", "Boss")
UI.note(pageBoss, "Chi ho tro 4 Boss: Marco, Katakuri, Cake Queen, Kaido. Bat Farm Boss se tu aim vao Boss va giu che do dung chieu thu cong.")
UI.section(pageBoss, "ESP Boss (!)")
UI.toggle(pageBoss, "ESP Boss (!)", false, function(on)
    if on then BossESP:start() else BossESP:stop() end
end)
UI.section(pageBoss, "Auto Boss & Spam Chieu")
bossListUiRef = UI.bossSelectorList(pageBoss, function(bossModel) BossFarmSys:selectBoss(bossModel) end)
UI.button(pageBoss, "Lam moi danh sach Boss", function()
    BossFarmSys:scanBosses(true)
    if BossESP.enabled then BossESP:syncAll() end
end)
bossModeBtnRef = UI.button(pageBoss, "Che do Boss: Gan nhat", function()
    BossFarmSys.manualMode = not BossFarmSys.manualMode
    if BossFarmSys.manualMode and not isValidBoss(BossFarmSys.selectedBoss) then
        BossFarmSys:scanBosses(false)
    end
    refreshBossModeUi()
    refreshBossList(false)
end)
UI.toggle(pageBoss, "Farm Boss", false, function(on)
    if on then
        if BountyFarmSys.enabled then BountyFarmSys:stop(true) end
        BossFarmSys:start()
    else
        BossFarmSys:stop()
    end
end)
bossSpamToggleRef = UI.toggle(pageBoss, "Auto Spam Chieu Boss", false, function(on)
    if on then BossSkillSpamSys:start(false) else BossSkillSpamSys:stop(true) end
end)
UI.slider(pageBoss, "Khoang cach danh Boss (m)", 3, 100, BossFarmSys.engage, function(v) BossFarmSys.engage = v end)
UI.slider(pageBoss, "Khoang cach lui hoi chieu (m)", 15, 200, BossFarmSys.retreat, function(v) BossFarmSys.retreat = v end)
UI.slider(pageBoss, "Goc bay so voi Boss (do)", 10, 80, BossFarmSys.elevAngle, function(v) BossFarmSys.elevAngle = v end)
local bossStatus = UI.status(pageBoss)
local bossSpamStatus = UI.status(pageBoss)
UI.section(pageBoss, "Bang Tinh Dame Len Boss")
local dmgBoardLbl = UI.damageBoard(pageBoss)
UI.button(pageBoss, "Reset bang dame", function()
    BossDmgSys:reset()
    dmgBoardLbl.Text = BossDmgSys:formatBoard()
    notify("Da reset bang dame")
end)

local pageNpc = newTab("N", "NPC")
UI.section(pageNpc, "NPC Chuc Nang")
npcListUiRef = UI.npcSelectorList(pageNpc, function(npc) NpcTpSys:selectNpc(npc) end)
UI.button(pageNpc, "Lam moi danh sach NPC", function()
    NpcTpSys:scanNpcs()
    notify("Da quet lai danh sach NPC (" .. tostring(#NpcTpSys.pool) .. ")")
end)
UI.button(pageNpc, "Tele den NPC da chon", function() NpcTpSys:teleportToSelected() end, THEME.Accent)
local npcStatus = UI.status(pageNpc)

local pageMove = newTab("M", "Di chuyen")
UI.section(pageMove, "Toc do")
UI.toggle(pageMove, "Speed Walk", false, function(on)
    if on then SpeedWalk:start() else SpeedWalk:stop() end
end)
UI.slider(pageMove, "WalkSpeed", CONFIG.WalkSpeed.Min, CONFIG.WalkSpeed.Max, CONFIG.WalkSpeed.Default, function(v) SpeedWalk:set(v) end)
UI.section(pageMove, "Nhay")
UI.toggle(pageMove, "High Jump", false, function(on)
    if on then HighJump:start() else HighJump:stop() end
end)
UI.slider(pageMove, "Jump", CONFIG.Jump.Min, CONFIG.Jump.Max, CONFIG.Jump.Default, function(v) HighJump:set(v) end)
UI.section(pageMove, "Khac")
UI.toggle(pageMove, "Noclip", false, function(on)
    if on then NoclipManager:acquire() else NoclipManager:release() end
end)

local pageAim = newTab("A", "AimBot")
UI.section(pageAim, "AimBot")
UI.toggle(pageAim, "Bat AimBot", false, function(on)
    if on then AimBot:start() else AimBot:stop() end
end)
UI.dropdown(pageAim, "Kich hoat", function() return { "Giu chuot phai", "Luon bat" } end, function(v) AimBot:set("trigger", v) end, AimBot.trigger)
UI.dropdown(pageAim, "Muc tieu", function() return { "Nguoi choi", "Boss", "Tat ca" } end, function(v) AimBot:set("targetMode", v) end, AimBot.targetMode)
UI.dropdown(pageAim, "Ngam vao", function() return { "Dau", "Than" } end, function(v) AimBot:set("aimPart", v) end, AimBot.aimPart)
local aimStatus = UI.status(pageAim)
UI.section(pageAim, "Tinh chinh")
UI.slider(pageAim, "Ban kinh FOV", CONFIG.Aim.Fov.Min, CONFIG.Aim.Fov.Max, AimBot.fov, function(v) AimBot:set("fov", v) end)
UI.slider(pageAim, "Do muot (0 = khoa ngay)", 0, 0.95, AimBot.smooth, function(v) AimBot:set("smooth", v) end, true)
UI.toggle(pageAim, "Bo qua dong doi", AimBot.teamCheck, function(on) AimBot:set("teamCheck", on) end)
UI.toggle(pageAim, "Kiem tra tuong", AimBot.wallCheck, function(on) AimBot:set("wallCheck", on) end)
UI.toggle(pageAim, "Hien vong FOV", AimBot.showFov, function(on) AimBot:set("showFov", on) end)

local pageVis = newTab("V", "Hinh anh")
UI.section(pageVis, "Hieu nang")
UI.toggle(pageVis, "Fix Lag (sieu manh)", false, function(on)
    if on then
        FixLag:start()
        notify("Fix Lag: BAT")
    else
        FixLag:stop()
        notify("Fix Lag: TAT")
    end
end)
UI.toggle(pageVis, "Full Bright", false, function(on)
    if on then FullBright:start() else FullBright:stop() end
end)
UI.section(pageVis, "ESP")
UI.toggle(pageVis, "ESP Nguoi choi", false, function(on)
    if on then ESP:start() else ESP:stop() end
end)
UI.toggle(pageVis, "ESP - chi khac doi", CONFIG.ESP.SameTeamOnly, function(on)
    CONFIG.ESP.SameTeamOnly = on
    if ESP.enabled then ESP:stop(); ESP:start() end
end)

local setMenuVisible
local pageSet = newTab("S", "Cai dat")
UI.section(pageSet, "Menu")
UI.note(pageSet, "Phim " .. CONFIG.ToggleKey.Name .. " hoac nut D de an/hien menu. Giu va keo nut D de doi vi tri.")
UI.button(pageSet, "An menu", function() setMenuVisible(false) end)
UI.button(pageSet, "Go script", function() screenGui:Destroy() end, THEME.Danger)

local baseScale, userMoved = 1, false
local minimized = false
local function fitScale()
    local cam = workspace.CurrentCamera
    local vp = (screenGui.AbsoluteSize.X > 0 and screenGui.AbsoluteSize.Y > 0)
        and screenGui.AbsoluteSize
        or (cam and cam.ViewportSize or Vector2.new(1280, 720))
    if vp.X <= 0 or vp.Y <= 0 then return end
    baseScale = math.clamp(math.min(vp.X / (WIN.W + 40), vp.Y / (WIN.H + 60)), 0.55, 1)
    mainScale.Scale = baseScale
    if not userMoved then
        main.AnchorPoint = Vector2.new(0.5, 0.5)
        main.Position = UDim2.fromScale(0.5, 0.5)
    end
end
screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitScale)
fitScale()

setMenuVisible = function(visible)
    if not screenGui.Parent then attachGui(screenGui) end
    screenGui.Enabled = true
    main.Visible = visible
    toggleBtn.Visible = true
    if visible then
        if minimized then
            minimized = false
            body.Visible = true
            minimizeBtn.Text = "-"
            main.Size = UDim2.fromOffset(WIN.W, WIN.H)
        end
        fitScale()
        mainScale.Scale = baseScale * 0.94
        tween(mainScale, { Scale = baseScale })
    end
end

topBar.InputBegan:Connect(function(input)
    if not isPress(input) then return end
    local startPos, startInput = main.Position, input.Position
    beginDrag(input, function(pos)
        local d = pos - startInput
        userMoved = true
        main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end)
end)

minimizeBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    body.Visible = not minimized
    minimizeBtn.Text = minimized and "+" or "-"
    tween(main, { Size = UDim2.fromOffset(WIN.W, minimized and WIN.Top or WIN.H) })
end)
closeBtn.MouseButton1Click:Connect(function() setMenuVisible(false) end)

do
    local moved = false
    toggleBtn.InputBegan:Connect(function(input)
        if not isPress(input) then return end
        local startInput, startAbs = input.Position, toggleBtn.AbsolutePosition
        moved = false
        beginDrag(input, function(pos)
            local d = pos - startInput
            if not moved and d.Magnitude < 6 then return end
            moved = true
            local size, screen = toggleBtn.AbsoluteSize, screenGui.AbsoluteSize
            toggleBtn.Position = UDim2.fromOffset(
                clamp(startAbs.X + d.X, 0, math.max(0, screen.X - size.X)),
                clamp(startAbs.Y + d.Y, 0, math.max(0, screen.Y - size.Y)))
        end)
    end)
    toggleBtn.MouseButton1Click:Connect(function()
        if moved then moved = false; return end
        setMenuVisible(not main.Visible)
    end)
end
track(UserInputService.InputBegan:Connect(function(input, gp)
    if not gp and input.KeyCode == CONFIG.ToggleKey then
        setMenuVisible(not main.Visible)
    end
end))

local function aimText()
    if not AimBot.enabled then return "Tat" end
    return AimBot.target and ("Khoa " .. AimBot.target.Name) or "Dang cho muc tieu"
end

task.spawn(function()
    while screenGui and screenGui.Parent do
        pcall(function()
            if not screenGui.Parent then attachGui(screenGui) end
            refreshBountyList(false)
            if main.Visible and Tabs.current and Tabs.current.page == pageBoss then
                BossFarmSys:scanBosses(false)
            else
                refreshBossList(false)
            end
            if main.Visible and Tabs.current and Tabs.current.page == pageNpc then
                if (os.clock() - NpcTpSys.lastScan) >= 1.5 then
                    NpcTpSys:scanNpcs()
                else
                    refreshNpcList(false)
                end
            else
                refreshNpcList(false)
            end
            espDistanceLoop()
            BossESP:updateLoop()
            if main.Visible then
                bountyStatus.Text = "Trang thai: " .. BountyFarmSys.status .. (BountyFarmSys.autoSkill and " | Auto chieu: BAT" or "")
                bossStatus.Text = "Trang thai: " .. BossFarmSys.status
                bossSpamStatus.Text = "Spam Chieu Boss: " .. BossSkillSpamSys.status
                dmgBoardLbl.Text = BossDmgSys:formatBoard()
                npcStatus.Text = "Trang thai: " .. NpcTpSys.status
                aimStatus.Text = "Trang thai: " .. aimText()
                local active = {}
                if BountyFarmSys.enabled then table.insert(active, "Bounty: " .. BountyFarmSys.status) end
                if BountyFarmSys.autoSkill then table.insert(active, "AutoChieu: BAT") end
                if BossFarmSys.enabled then table.insert(active, "Boss: " .. BossFarmSys.status) end
                if BossSkillSpamSys.enabled and not BossFarmSys.enabled then table.insert(active, "SpamBoss: " .. BossSkillSpamSys.status) end
                if AimBot.enabled then table.insert(active, "Aim: " .. aimText()) end
                footerText.Text = #active > 0 and table.concat(active, "  |  ") or "San sang"
            end
        end)
        task.wait(CONFIG.RefreshInterval)
    end
end)

screenGui.Destroying:Connect(function()
    for _, c in ipairs(GlobalConns) do c:Disconnect() end
    pcall(function() BountyFarmSys:stop(false) end)
    pcall(function() BossFarmSys:stop() end)
    pcall(function() BossSkillSpamSys:stop(true) end)
    pcall(function() BossDmgSys:stop() end)
    pcall(function() BossESP:stop() end)
    pcall(function() AimBot:stop() end)
    pcall(function() SpeedWalk:stop() end)
    pcall(function() HighJump:stop() end)
    pcall(function() ESP:stop() end)
    pcall(function() FixLag:stop() end)
    pcall(function() FullBright:stop() end)
    pcall(function() NoclipManager._refCount = 0; NoclipManager:_stop() end)
end)

if Tabs.list[1] then selectTab(Tabs.list[1]) end
setMenuVisible(true)
BossDmgSys:start()
task.defer(function()
    pcall(function() BountyFarmSys:scanPlayers() end)
    pcall(function() BossFarmSys:scanBosses(true) end)
    pcall(function() NpcTpSys:scanNpcs() end)
end)
notify("Utility Hub san sang")
