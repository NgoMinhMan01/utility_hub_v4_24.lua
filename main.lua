local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local Lighting          = game:GetService("Lighting")
local VirtualInputMgr   = pcall(function() return game:GetService("VirtualInputManager") end)
    and game:GetService("VirtualInputManager") or nil

local LocalPlayer = Players.LocalPlayer or Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui", 15)

local CFG = {
    GuiName             = "UtilityMenuGui",
    ToggleKey           = Enum.KeyCode.RightShift,
    BlockKey            = Enum.KeyCode.F,
    WalkSpeed           = 16,
    JumpPower           = 50,
    BossEngageDist      = 22,
    BossRetreatDist     = 45,
    BossElevationAngle  = 45,
    BossCastTime        = 2.6,
    BossCooldown        = 2.4,
    BountyDistance      = 6,
    BountyAngle         = 30,
    BountyHeightBoost   = 1.5,
    LvFarmHeight        = 10,
    LvEvadeRadius       = 300,
    LvEvadeCooldown     = 2.0,
    LvGroundRayUp       = 250,
    LvGroundRayDown     = 600,
    LvStandOffsetY      = 3.5,
    CastWaitAfterSlot   = 0.5,
    SkillSwitchDelay    = 0.15,
    ScreenClickInterval = 0.15,
    DefaultSkillCd      = 1.1,
    ScreenCastDelay     = 0.04,
    BlockRange          = 45,
    MinBossHp           = 800,
    MyAttackWindow      = 1.6,
    MyHitMaxDist        = 45,
    AimFov              = 180,
    AimSmooth           = 0.45,
    PlayerAimSens       = 0.35,
    AimMaxDistance      = 1500,
    AimCandRefresh      = 0.25,
    RefreshRate         = 0.25,
    NotifyTime          = 2.2,
    BossFolders         = { "Bosses", "Boss", "Raids", "WorldBosses", "Enemies", "Mobs", "NPCs", "Characters" },
    BossKeywords        = {
        "boss", "raid", "marco", "katakuri", "kaido", "big mom",
        "cake queen", "admiral", "king", "queen", "jack", "doflamingo",
        "mihawk", "shanks", "blackbeard", "whitebeard", "dragon", "luffy",
        "zoro", "sanji", "law", "kid", "akainu", "aokiji", "kizaru",
    },
    NpcKeywords         = {
        "shop", "quest", "style", "fighting", "fruit", "devil", "skill",
        "craft", "upgrade", "blacksmith", "weapon", "sword", "haki",
        "stats", "stat", "reset", "refund", "merchant", "vendor", "seller",
        "dealer", "trainer", "master", "sensei", "tele", "travel", "boat",
        "spawn", "home", "bank", "storage", "trade", "exchange", "npc",
    },
    SkillOrder          = {
        { slot = "1", key = Enum.KeyCode.One },
        { slot = "2", key = Enum.KeyCode.Two },
        { slot = "3", key = Enum.KeyCode.Three },
        { slot = "4", key = Enum.KeyCode.Four },
        { slot = "5", key = Enum.KeyCode.Five },
        { slot = "6", key = Enum.KeyCode.Six },
        { slot = "e", key = Enum.KeyCode.E },
        { slot = "g", key = Enum.KeyCode.G },
    },
}

local THM = {
    Bg      = Color3.fromRGB(15, 17, 23),
    Side    = Color3.fromRGB(19, 22, 30),
    Card    = Color3.fromRGB(26, 30, 40),
    Stroke  = Color3.fromRGB(44, 50, 66),
    Accent  = Color3.fromRGB(96, 140, 255),
    Text    = Color3.fromRGB(235, 238, 245),
    SubText = Color3.fromRGB(140, 148, 166),
    Danger  = Color3.fromRGB(225, 80, 80),
}

for _, gui in ipairs(PlayerGui:GetChildren()) do
    if gui.Name == CFG.GuiName then
        pcall(function() gui:Destroy() end)
    end
end

local function make(className, props)
    local obj = Instance.new(className)
    if obj:IsA("GuiObject") then obj.BorderSizePixel = 0 end
    local parent = props and props.Parent or nil
    if props then
        for k, v in pairs(props) do
            if k ~= "Parent" then pcall(function() obj[k] = v end) end
        end
    end
    if parent then obj.Parent = parent end
    return obj
end
local function addCorner(parent, r)
    return make("UICorner", { CornerRadius = UDim.new(0, r or 6), Parent = parent })
end
local function addStroke(parent, col, th, tr)
    return make("UIStroke", {
        Color = col or THM.Stroke, Thickness = th or 1,
        Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = parent,
    })
end
local function addPad(parent, t, r, b, l)
    return make("UIPadding", {
        PaddingTop = UDim.new(0, t), PaddingRight = UDim.new(0, r),
        PaddingBottom = UDim.new(0, b), PaddingLeft = UDim.new(0, l), Parent = parent,
    })
end
local function clampNum(val, lo, hi)
    if val < lo then return lo end
    if val > hi then return hi end
    return val
end
local function cleanName(str)
    return (tostring(str or ""):gsub("%s*%(%d+%)%s*$", ""))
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
local function charNow() return LocalPlayer.Character end
local function humNow()
    local c = charNow()
    return c and c:FindFirstChildOfClass("Humanoid") or nil
end
local function hrpNow()
    local c = charNow()
    return c and c:FindFirstChild("HumanoidRootPart") or nil
end
local function aliveNow()
    local h = humNow()
    return h ~= nil and h.Health > 0
end
local function modelRoot(model)
    if not model or not model:IsA("Model") then return nil end
    return model:FindFirstChild("HumanoidRootPart")
        or model.PrimaryPart
        or model:FindFirstChildWhichIsA("BasePart")
end
local function aimPoint(model, partChoice)
    if not model or not model:IsA("Model") then return nil end
    if partChoice == "Thân" then
        local torso = model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso") or modelRoot(model)
        return torso and torso:IsA("BasePart") and torso.Position or nil
    end
    local head = model:FindFirstChild("Head")
    if head and head:IsA("BasePart") then return head.Position end
    local root = modelRoot(model)
    return root and root.Position or nil
end

-- ===== GIAO DIỆN CHÍNH =====
local WIN = { W = 500, H = 350, Top = 42, Side = 132, Foot = 26 }
local screenGui = make("ScreenGui", {
    Name = CFG.GuiName, ResetOnSpawn = false, IgnoreGuiInset = true,
    DisplayOrder = 9999, Parent = PlayerGui,
})

local toastHolder = make("Frame", {
    BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
    Position = UDim2.new(0.5, 0, 0, 56), Size = UDim2.new(1, 0, 0, 0), Parent = screenGui,
})
make("UIListLayout", {
    Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center,
    SortOrder = Enum.SortOrder.LayoutOrder, Parent = toastHolder,
})

local toastIndex = 0
local function pushToast(msg, isErr)
    if not toastHolder or not toastHolder.Parent then return end
    toastIndex += 1
    local pill = make("Frame", {
        BackgroundColor3 = THM.Card, Size = UDim2.fromOffset(0, 30),
        AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = toastIndex, Parent = toastHolder,
    })
    addCorner(pill, 8)
    addStroke(pill, isErr and THM.Danger or THM.Accent, 1, 0.25)
    addPad(pill, 0, 12, 0, 12)
    make("TextLabel", {
        BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromScale(0, 1), Font = Enum.Font.GothamMedium, TextSize = 11,
        TextColor3 = THM.Text, Text = tostring(msg or ""), Parent = pill,
    })
    task.delay(CFG.NotifyTime, function()
        if pill and pill.Parent then pcall(function() pill:Destroy() end) end
    end)
end

local fovRing = make("Frame", {
    BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(CFG.AimFov * 2, CFG.AimFov * 2),
    Visible = false, Parent = screenGui,
})
addCorner(fovRing, 999)
addStroke(fovRing, THM.Accent, 1.5, 0.25)

local floatBtn = make("TextButton", {
    Size = UDim2.fromOffset(46, 46), Position = UDim2.new(1, -60, 0, 60),
    BackgroundColor3 = THM.Bg, AutoButtonColor = false, Text = "D",
    TextColor3 = THM.Accent, Font = Enum.Font.GothamBlack, TextSize = 20,
    Visible = true, Parent = screenGui,
})
addCorner(floatBtn, 23); addStroke(floatBtn, THM.Accent, 2)

local winFrame = make("Frame", {
    Name = "Main", AnchorPoint = Vector2.new(0.5, 0),
    Position = UDim2.new(0.5, 0, 0.5, -WIN.H / 2), Size = UDim2.fromOffset(WIN.W, WIN.H),
    BackgroundColor3 = THM.Bg, ClipsDescendants = true, Visible = true, Parent = screenGui,
})
addCorner(winFrame, 10); addStroke(winFrame, THM.Stroke)

local topBar = make("Frame", {
    BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, WIN.Top), Parent = winFrame,
})
make("TextLabel", {
    BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -120, 0, 16),
    Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = THM.Text,
    TextXAlignment = Enum.TextXAlignment.Left, Text = "UTILITY HUB v4.23", Parent = topBar,
})
make("TextLabel", {
    BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 22), Size = UDim2.new(1, -120, 0, 14),
    Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = THM.SubText,
    TextXAlignment = Enum.TextXAlignment.Left, Text = "Nút D hoặc RightShift: ẩn/hiện", Parent = topBar,
})

local closeWin = make("TextButton", {
    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
    Size = UDim2.fromOffset(26, 26), BackgroundColor3 = THM.Danger,
    Text = "×", TextColor3 = THM.Text, Font = Enum.Font.GothamBold, TextSize = 14, Parent = topBar,
})
addCorner(closeWin, 6)

local body = make("Frame", {
    BackgroundTransparency = 1, Position = UDim2.fromOffset(0, WIN.Top + 1),
    Size = UDim2.new(1, 0, 1, -(WIN.Top + 1)), Parent = winFrame,
})
local sidebar = make("Frame", {
    BackgroundColor3 = THM.Side, Size = UDim2.new(0, WIN.Side, 1, 0), Parent = body,
})
local tabList = make("Frame", {
    BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = sidebar,
})
addPad(tabList, 8, 8, 8, 8)
make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = tabList })

local contentArea = make("Frame", {
    BackgroundTransparency = 1, Position = UDim2.fromOffset(WIN.Side, 0),
    Size = UDim2.new(1, -WIN.Side, 1, -WIN.Foot), Parent = body,
})
local footer = make("Frame", {
    BackgroundColor3 = THM.Side, Position = UDim2.new(0, WIN.Side, 1, -WIN.Foot),
    Size = UDim2.new(1, -WIN.Side, 0, WIN.Foot), Parent = body,
})
local footerLbl = make("TextLabel", {
    BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -20, 1, 0),
    Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = THM.SubText,
    TextXAlignment = Enum.TextXAlignment.Left, Text = "Sẵn sàng", Parent = footer,
})

local tabItems = {}
local function pickTab(target)
    if not target then return end
    for _, item in ipairs(tabItems) do
        local active = (item == target)
        item.page.Visible = active
        item.btn.BackgroundColor3 = active and THM.Card or THM.Side
        item.lbl.TextColor3 = active and THM.Text or THM.SubText
    end
end
local function createTab(icon, title)
    local btn = make("TextButton", {
        AutoButtonColor = false, Text = "", BackgroundColor3 = THM.Side,
        Size = UDim2.new(1, 0, 0, 32), LayoutOrder = #tabItems + 1, Parent = tabList,
    })
    addCorner(btn, 6)
    local lbl = make("TextLabel", {
        BackgroundTransparency = 1, Text = icon .. " " .. title,
        Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = THM.SubText,
        TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(10, 0),
        Size = UDim2.new(1, -14, 1, 0), Parent = btn,
    })
    local page = make("ScrollingFrame", {
        BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false,
        ScrollBarThickness = 3, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = contentArea,
    })
    addPad(page, 6, 12, 10, 10)
    make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = page })
    local item = { btn = btn, lbl = lbl, page = page }
    table.insert(tabItems, item)
    btn.MouseButton1Click:Connect(function() pickTab(item) end)
    return page
end

local rowOrder = 0
local function nextRow() rowOrder += 1; return rowOrder end

local Ctrl = {}
function Ctrl.section(page, text)
    make("TextLabel", {
        BackgroundTransparency = 1, Text = text, Font = Enum.Font.GothamBold, TextSize = 11,
        TextColor3 = THM.Accent, Size = UDim2.new(1, 0, 0, 20),
        TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = nextRow(), Parent = page,
    })
end
function Ctrl.toggle(page, text, initState, callback)
    local state = not not initState
    local btn = make("TextButton", {
        AutoButtonColor = false, Size = UDim2.new(1, 0, 0, 32),
        BackgroundColor3 = state and THM.Accent or THM.Card,
        Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = THM.Text,
        Text = text .. (state and ": BẬT" or ": TẮT"), LayoutOrder = nextRow(), Parent = page,
    })
    addCorner(btn, 6); addStroke(btn, THM.Stroke)
    local function sync(v)
        state = not not v
        btn.Text = text .. (state and ": BẬT" or ": TẮT")
        btn.BackgroundColor3 = state and THM.Accent or THM.Card
    end
    btn.MouseButton1Click:Connect(function()
        sync(not state)
        local ok, err = pcall(callback, state)
        if not ok then pushToast("Lỗi: " .. tostring(err), true) end
    end)
    return { set = sync }
end
function Ctrl.slider(page, label, minVal, maxVal, initVal, callback)
    local cur = initVal
    local row = make("Frame", {
        BackgroundColor3 = THM.Card, Size = UDim2.new(1, 0, 0, 36),
        LayoutOrder = nextRow(), Parent = page,
    })
    addCorner(row, 6)
    make("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 0),
        Size = UDim2.new(1, -90, 1, 0), Font = Enum.Font.GothamMedium, TextSize = 11,
        TextColor3 = THM.Text, TextXAlignment = Enum.TextXAlignment.Left, Text = label, Parent = row,
    })
    local box = make("TextBox", {
        Position = UDim2.new(1, -72, 0.5, -10), Size = UDim2.fromOffset(62, 20),
        BackgroundColor3 = THM.Bg, Font = Enum.Font.GothamBold, TextSize = 11,
        TextColor3 = THM.Accent, Text = tostring(cur), ClearTextOnFocus = false, Parent = row,
    })
    addCorner(box, 4)
    box.FocusLost:Connect(function()
        cur = clampNum(tonumber(box.Text) or cur, minVal, maxVal)
        box.Text = tostring(cur)
        pcall(callback, cur)
    end)
end
function Ctrl.cycle(page, label, options, initVal, callback)
    local idx = 1
    for i, opt in ipairs(options) do
        if opt == initVal then idx = i; break end
    end
    local btn = make("TextButton", {
        AutoButtonColor = false, Size = UDim2.new(1, 0, 0, 30),
        BackgroundColor3 = THM.Card, Font = Enum.Font.GothamMedium, TextSize = 11,
        TextColor3 = THM.Text, Text = label .. ": " .. tostring(options[idx]),
        LayoutOrder = nextRow(), Parent = page,
    })
    addCorner(btn, 6); addStroke(btn, THM.Stroke)
    local function setVal(v)
        for i, opt in ipairs(options) do
            if opt == v then idx = i; break end
        end
        btn.Text = label .. ": " .. tostring(options[idx])
    end
    btn.MouseButton1Click:Connect(function()
        idx = (idx % #options) + 1
        local val = options[idx]
        btn.Text = label .. ": " .. tostring(val)
        local ok, err = pcall(callback, val)
        if not ok then pushToast("Lỗi: " .. tostring(err), true) end
    end)
    return { set = setVal }
end
function Ctrl.button(page, label, callback, bg)
    local btn = make("TextButton", {
        AutoButtonColor = false, Size = UDim2.new(1, 0, 0, 30),
        BackgroundColor3 = bg or THM.Card, Font = Enum.Font.GothamBold, TextSize = 11,
        TextColor3 = THM.Text, Text = label, LayoutOrder = nextRow(), Parent = page,
    })
    addCorner(btn, 6); addStroke(btn, THM.Stroke)
    btn.MouseButton1Click:Connect(function()
        local ok, err = pcall(callback)
        if not ok then pushToast("Lỗi: " .. tostring(err), true) end
    end)
    return btn
end
function Ctrl.dualButton(page, leftLabel, onLeft, rightLabel, onRight)
    local row = make("Frame", {
        BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30),
        LayoutOrder = nextRow(), Parent = page,
    })
    local leftBtn = make("TextButton", {
        AutoButtonColor = false, Size = UDim2.new(1, -78, 1, 0),
        BackgroundColor3 = THM.Card, Font = Enum.Font.GothamBold, TextSize = 11,
        TextColor3 = THM.Text, Text = leftLabel, Parent = row,
    })
    addCorner(leftBtn, 6); addStroke(leftBtn, THM.Stroke)
    local rightBtn = make("TextButton", {
        AutoButtonColor = false, Position = UDim2.new(1, -72, 0, 0),
        Size = UDim2.fromOffset(72, 30), BackgroundColor3 = THM.Card,
        Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = THM.Accent,
        Text = rightLabel, Parent = row,
    })
    addCorner(rightBtn, 6); addStroke(rightBtn, THM.Stroke)

    leftBtn.MouseButton1Click:Connect(function()
        local ok, err = pcall(onLeft)
        if not ok then pushToast("Lỗi: " .. tostring(err), true) end
    end)
    rightBtn.MouseButton1Click:Connect(function()
        local ok, err = pcall(onRight)
        if not ok then pushToast("Lỗi: " .. tostring(err), true) end
    end)
    return leftBtn, rightBtn
end
function Ctrl.npcSelectorList(page, onSelectNpc)
    local box = make("ScrollingFrame", {
        BackgroundColor3 = THM.Side, Size = UDim2.new(1, 0, 0, 96),
        ScrollBarThickness = 3, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        LayoutOrder = nextRow(), Parent = page,
    })
    addCorner(box, 6)
    addStroke(box, THM.Stroke)
    addPad(box, 5, 6, 5, 6)
    make("UIListLayout", {
        Padding = UDim.new(0, 4),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = box,
    })

    local emptyLbl = make("TextLabel", {
        BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 24),
        Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = THM.SubText,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = "Chưa có NPC trong danh sách. Bấm 'Quét lại'.",
        Parent = box,
    })

    local rowEntries = {}
    local function rebuild(pool, selectedModel)
        for _, entry in ipairs(rowEntries) do
            if entry.btn and entry.btn.Parent then
                pcall(function() entry.btn:Destroy() end)
            end
        end
        rowEntries = {}

        if not pool or #pool == 0 then
            emptyLbl.Visible = true
            return
        end
        emptyLbl.Visible = false

        local hrp = hrpNow()
        for i, npcModel in ipairs(pool) do
            local root = modelRoot(npcModel)
            local dist = (hrp and root) and math.floor((root.Position - hrp.Position).Magnitude) or 0
            local isSel = (npcModel == selectedModel)

            local rowBtn = make("TextButton", {
                AutoButtonColor = false,
                Size = UDim2.new(1, 0, 0, 24),
                BackgroundColor3 = isSel and THM.Accent or THM.Card,
                Font = Enum.Font.GothamMedium,
                TextSize = 10,
                TextColor3 = THM.Text,
                TextXAlignment = Enum.TextXAlignment.Left,
                Text = string.format("  %d. %s (%dm)", i, cleanName(npcModel.Name), dist),
                LayoutOrder = i,
                Parent = box,
            })
            addCorner(rowBtn, 5)
            addStroke(rowBtn, isSel and THM.Text or THM.Stroke, isSel and 1.2 or 1)

            rowBtn.MouseButton1Click:Connect(function()
                if onSelectNpc then
                    pcall(onSelectNpc, npcModel)
                end
            end)

            table.insert(rowEntries, {
                btn = rowBtn,
                idx = i,
                model = npcModel,
            })
        end
    end

    local function syncHighlight(pool, selectedModel)
        if not pool or #pool == 0 or #rowEntries ~= #pool then
            rebuild(pool, selectedModel)
            return
        end
        local hrp = hrpNow()
        for _, entry in ipairs(rowEntries) do
            local m = entry.model
            local isSel = (m == selectedModel)
            local root = (m and m.Parent) and modelRoot(m) or nil
            local dist = (hrp and root) and math.floor((root.Position - hrp.Position).Magnitude) or 0
            entry.btn.BackgroundColor3 = isSel and THM.Accent or THM.Card
            entry.btn.Text = string.format("  %d. %s (%dm)", entry.idx, cleanName(m.Name), dist)
            local st = entry.btn:FindFirstChildOfClass("UIStroke")
            if st then
                st.Color = isSel and THM.Text or THM.Stroke
                st.Thickness = isSel and 1.2 or 1
            end
        end
    end

    return {
        rebuild = rebuild,
        sync = syncHighlight,
    }
end
function Ctrl.status(page, initText)
    local lbl = make("TextLabel", {
        BackgroundColor3 = THM.Side, Size = UDim2.new(1, 0, 0, 24),
        Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = THM.SubText,
        TextXAlignment = Enum.TextXAlignment.Left, Text = "  " .. (initText or "Trạng thái: Tắt"),
        LayoutOrder = nextRow(), Parent = page,
    })
    addCorner(lbl, 6)
    return lbl
end
function Ctrl.damageBoard(page)
    local board = make("Frame", {
        BackgroundColor3 = THM.Card, Size = UDim2.new(1, 0, 0, 86),
        LayoutOrder = nextRow(), Parent = page,
    })
    addCorner(board, 6)
    addStroke(board, THM.Stroke)
    addPad(board, 6, 8, 6, 8)
    local lbl = make("TextLabel", {
        BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1),
        Font = Enum.Font.GothamMedium, TextSize = 10, TextColor3 = THM.Text,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true, Text = "Chưa ghi nhận sát thương của bạn lên Boss.", Parent = board,
    })
    return lbl
end

-- ===== DI CHUYỂN & HÌNH ẢNH & PHÒNG THỦ =====
local MoveMod = { speed = CFG.WalkSpeed, jump = CFG.JumpPower, speedConn = nil, jumpConn = nil, noclipConn = nil }
function MoveMod.setSpeed(on)
    if MoveMod.speedConn then MoveMod.speedConn:Disconnect(); MoveMod.speedConn = nil end
    if on then
        MoveMod.speedConn = RunService.Heartbeat:Connect(function()
            local h = humNow()
            if h and h.WalkSpeed ~= MoveMod.speed then pcall(function() h.WalkSpeed = MoveMod.speed end) end
        end)
    else
        local h = humNow()
        if h then pcall(function() h.WalkSpeed = CFG.WalkSpeed end) end
    end
end
function MoveMod.setJump(on)
    if MoveMod.jumpConn then MoveMod.jumpConn:Disconnect(); MoveMod.jumpConn = nil end
    if on then
        MoveMod.jumpConn = RunService.Heartbeat:Connect(function()
            local h = humNow()
            if h then pcall(function() h.UseJumpPower = true; h.JumpPower = MoveMod.jump end) end
        end)
    else
        local h = humNow()
        if h then pcall(function() h.UseJumpPower = true; h.JumpPower = CFG.JumpPower end) end
    end
end
function MoveMod.setNoclip(on)
    if MoveMod.noclipConn then MoveMod.noclipConn:Disconnect(); MoveMod.noclipConn = nil end
    if on then
        MoveMod.noclipConn = RunService.Stepped:Connect(function()
            local c = charNow(); if not c then return end
            for _, p in ipairs(c:GetDescendants()) do
                if p:IsA("BasePart") then p.CanCollide = false end
            end
        end)
    end
end

local VisMod = { fbConn = nil, lagSaved = {} }
function VisMod.setFullBright(on)
    if VisMod.fbConn then VisMod.fbConn:Disconnect(); VisMod.fbConn = nil end
    if on then
        VisMod.fbConn = RunService.Heartbeat:Connect(function()
            pcall(function() Lighting.Brightness = 2; Lighting.GlobalShadows = false end)
        end)
    else
        pcall(function() Lighting.GlobalShadows = true end)
    end
end
function VisMod.setFixLag(on)
    if on then
        VisMod.lagSaved = {}
        pcall(function()
            Lighting.GlobalShadows = false
            for _, d in ipairs(workspace:GetDescendants()) do
                if d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") then
                    VisMod.lagSaved[d] = d.Enabled; d.Enabled = false
                elseif d:IsA("BasePart") then
                    d.CastShadow = false
                end
            end
        end)
    else
        for inst, en in pairs(VisMod.lagSaved) do pcall(function() inst.Enabled = en end) end
        VisMod.lagSaved = {}
    end
end

local BlockSys = { enabled = false, holding = false, conn = nil, status = "Tắt" }
local function setBlockState(down)
    BlockSys.holding = down
    if VirtualInputMgr then
        pcall(function() VirtualInputMgr:SendKeyEvent(down, CFG.BlockKey, false, game) end)
    end
end
function BlockSys:start()
    self:stop(); self.enabled = true; self.status = "Đang chạy"
    self.conn = RunService.Heartbeat:Connect(function()
        local hrp = hrpNow(); if not hrp or not aliveNow() then setBlockState(false); return end
        local myChar = charNow()
        local near = false
        for _, m in ipairs(workspace:GetChildren()) do
            if m:IsA("Model") and m ~= myChar then
                local h = m:FindFirstChildOfClass("Humanoid")
                local r = modelRoot(m)
                if h and h.Health > 0 and r and (r.Position - hrp.Position).Magnitude <= CFG.BlockRange then
                    near = true; break
                end
            end
        end
        setBlockState(near)
        self.status = near and "Đang đỡ" or "Chờ mục tiêu"
    end)
end
function BlockSys:stop()
    self.enabled = false; setBlockState(false); self.status = "Tắt"
    if self.conn then pcall(function() self.conn:Disconnect() end); self.conn = nil end
end

local function findGroundSpot(pos)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    if charNow() then params.FilterDescendantsInstances = { charNow() } end
    local res = workspace:Raycast(Vector3.new(pos.X, pos.Y + CFG.LvGroundRayUp, pos.Z),
        Vector3.new(0, -(CFG.LvGroundRayUp + CFG.LvGroundRayDown), 0), params)
    if res and res.Instance and res.Material ~= Enum.Material.Water then
        if res.Instance == workspace.Terrain or (res.Instance:IsA("BasePart") and res.Instance.CanCollide) then
            return res.Position + Vector3.new(0, CFG.LvStandOffsetY, 0)
        end
    end
    return nil
end

-- ===== NHẬN DIỆN BOSS, NPC CHỨC NĂNG & MỤC TIÊU =====
local function checkBoss(model, loose)
    if not model or not model:IsA("Model") or not model.Parent then return false end
    local myChar = charNow()
    if model == myChar or Players:GetPlayerFromCharacter(model) then return false end
    local hum = model:FindFirstChildOfClass("Humanoid")
    local root = modelRoot(model)
    if not hum or hum.Health <= 0 or not root then return false end

    if CollectionService:HasTag(model, "BossEnemy") then return true end
    local low = string.lower(model.Name)
    for _, kw in ipairs(CFG.BossKeywords) do
        if low:find(kw, 1, true) then return true end
    end
    for _, fn in ipairs(CFG.BossFolders) do
        local f = workspace:FindFirstChild(fn)
        if f and model:IsDescendantOf(f) and hum.MaxHealth >= CFG.MinBossHp then return true end
    end
    if hum.MaxHealth >= 1800 then return true end
    if loose and hum.MaxHealth >= 300 then return true end
    return false
end

local function listBosses(loose)
    local out, seen = {}, {}
    local function addModel(m)
        if not seen[m] and checkBoss(m, loose) then
            seen[m] = true; table.insert(out, m)
        end
    end
    for _, inst in ipairs(CollectionService:GetTagged("BossEnemy")) do
        if inst:IsA("Model") then addModel(inst)
        elseif inst:IsA("BasePart") and inst.Parent and inst.Parent:IsA("Model") then addModel(inst.Parent) end
    end
    for _, fn in ipairs(CFG.BossFolders) do
        local f = workspace:FindFirstChild(fn)
        if f then
            for _, d in ipairs(f:GetDescendants()) do
                if d:IsA("Model") then addModel(d) end
            end
        end
    end
    for _, d in ipairs(workspace:GetChildren()) do
        if d:IsA("Model") then addModel(d) end
    end
    return out
end

local function isModelAlive(model)
    if not model or not model:IsA("Model") or not model.Parent then return false end
    local h = model:FindFirstChildOfClass("Humanoid")
    return h ~= nil and h.Health > 0 and modelRoot(model) ~= nil
end

local function isValidNpcModel(model)
    if not model or not model:IsA("Model") or not model.Parent then return false end
    local myChar = charNow()
    if model == myChar or Players:GetPlayerFromCharacter(model) then return false end
    if checkBoss(model, false) then return false end

    local root = modelRoot(model)
    if not root or not root:IsA("BasePart") then return false end

    local hum = model:FindFirstChildOfClass("Humanoid")
    if hum and hum.MaxHealth >= 1800 then return false end

    local hasInteract = false
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("ProximityPrompt") or d:IsA("ClickDetector") or d:IsA("Dialog") then
            hasInteract = true
            break
        end
    end

    local low = string.lower(model.Name)
    local kwMatch = false
    for _, kw in ipairs(CFG.NpcKeywords) do
        if low:find(kw, 1, true) then
            kwMatch = true
            break
        end
    end

    local inNpcFolder = false
    for _, fn in ipairs({ "NPCs", "Npcs", "Shops", "Vendors", "Merchants", "Quests" }) do
        local f = workspace:FindFirstChild(fn)
        if f and model:IsDescendantOf(f) then
            inNpcFolder = true
            break
        end
    end

    return hasInteract or kwMatch or inNpcFolder
end

local NpcTeleSys = {
    pool = {},
    selected = nil,
    idx = 0,
    status = "Chưa quét NPC",
}
local npcListUiRef = nil

local function refreshNpcUi(forceRebuild)
    if not npcListUiRef then return end
    if forceRebuild then
        npcListUiRef.rebuild(NpcTeleSys.pool, NpcTeleSys.selected)
    else
        npcListUiRef.sync(NpcTeleSys.pool, NpcTeleSys.selected)
    end
end

function NpcTeleSys:selectModel(npcModel, notify)
    if not npcModel or not npcModel.Parent or not modelRoot(npcModel) then
        if notify then pushToast("NPC không còn hợp lệ", true) end
        return false
    end
    self.selected = npcModel
    self.idx = 0
    for i, m in ipairs(self.pool) do
        if m == npcModel then
            self.idx = i
            break
        end
    end
    self.status = "Đã chọn NPC: " .. cleanName(npcModel.Name)
    refreshNpcUi(false)
    if notify then
        pushToast("Đã chọn NPC: " .. cleanName(npcModel.Name))
    end
    return true
end

function NpcTeleSys:scan(notify)
    local found, seen = {}, {}
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("Model") and not seen[d] and isValidNpcModel(d) then
            seen[d] = true
            table.insert(found, d)
        end
    end
    local hrp = hrpNow()
    if hrp then
        table.sort(found, function(a, b)
            local ra, rb = modelRoot(a), modelRoot(b)
            local da = ra and (ra.Position - hrp.Position).Magnitude or math.huge
            local db = rb and (rb.Position - hrp.Position).Magnitude or math.huge
            return da < db
        end)
    end
    self.pool = found
    if #found == 0 then
        self.selected = nil
        self.idx = 0
        self.status = "Không tìm thấy NPC chức năng"
        refreshNpcUi(true)
        if notify then pushToast("Không thấy NPC chức năng nào quanh đây", true) end
        return found
    end
    if not self.selected or not self.selected.Parent or not modelRoot(self.selected) then
        self.selected = found[1]
    end
    self.idx = 1
    for i, m in ipairs(self.pool) do
        if m == self.selected then
            self.idx = i
            break
        end
    end
    self.status = string.format("Tìm thấy %d NPC • Chọn: %s", #found, cleanName(self.selected.Name))
    refreshNpcUi(true)
    if notify then
        pushToast("Tìm thấy " .. tostring(#found) .. " NPC")
    end
    return found
end

function NpcTeleSys:teleportToSelected()
    if not aliveNow() then
        pushToast("Nhân vật chưa sẵn sàng để dịch chuyển", true)
        return false
    end
    if not self.selected or not self.selected.Parent or not modelRoot(self.selected) then
        self:scan(false)
    end
    local npcModel = self.selected
    local npcRoot = npcModel and modelRoot(npcModel)
    local hrp = hrpNow()
    if not npcModel or not npcRoot or not hrp then
        self.status = "Không tìm thấy vị trí NPC"
        pushToast("Không tìm thấy NPC để tele", true)
        return false
    end

    local forward = npcRoot.CFrame.LookVector
    local flatFwd = Vector3.new(forward.X, 0, forward.Z)
    if flatFwd.Magnitude < 0.05 then
        flatFwd = Vector3.new(0, 0, 1)
    else
        flatFwd = flatFwd.Unit
    end
    local dest = npcRoot.Position + flatFwd * 4 + Vector3.new(0, 2, 0)
    pcall(function()
        hrp.CFrame = CFrame.lookAt(dest, Vector3.new(npcRoot.Position.X, dest.Y, npcRoot.Position.Z))
        hrp.AssemblyLinearVelocity = Vector3.zero
    end)
    self.status = "Đã tele tới " .. cleanName(npcModel.Name)
    refreshNpcUi(false)
    pushToast("Đã tele tới NPC: " .. cleanName(npcModel.Name))
    return true
end

local selectedBossModel = nil
local selectedBossIdx = 0
local manualBossMode = false
local bossPickBtnRef, bossModeBtnRef = nil, nil

local function refreshBossSelectionUi()
    if bossModeBtnRef then
        bossModeBtnRef.Text = "Chế độ boss: " .. (manualBossMode and "Chọn tay" or "Gần nhất")
    end
    if bossPickBtnRef then
        if selectedBossModel and isModelAlive(selectedBossModel) then
            bossPickBtnRef.Text = "Boss: " .. cleanName(selectedBossModel.Name)
        else
            bossPickBtnRef.Text = "Boss: Chưa chọn (bấm để chọn)"
        end
    end
end

local function cycleSelectedBoss(notify)
    local pool = listBosses(true)
    if #pool == 0 then
        selectedBossModel = nil
        selectedBossIdx = 0
        refreshBossSelectionUi()
        if notify then pushToast("Không tìm thấy boss nào quanh đây", true) end
        return
    end
    selectedBossIdx = (selectedBossIdx % #pool) + 1
    selectedBossModel = pool[selectedBossIdx]
    manualBossMode = true
    refreshBossSelectionUi()
    if notify then
        pushToast("Đã chọn boss: " .. cleanName(selectedBossModel.Name))
    end
end

local function nearestBoss(loose)
    if manualBossMode and isModelAlive(selectedBossModel) then
        return selectedBossModel, modelRoot(selectedBossModel)
    end
    local hrp = hrpNow(); if not hrp then return nil, nil end
    local bestM, bestR, bestD = nil, nil, math.huge
    for _, m in ipairs(listBosses(loose)) do
        local r = modelRoot(m)
        if r then
            local d = (r.Position - hrp.Position).Magnitude
            if d < bestD then bestD = d; bestM = m; bestR = r end
        end
    end
    return bestM, bestR
end

local function nearestLvTarget()
    local hrp = hrpNow(); if not hrp then return nil, nil end
    local myChar = charNow()
    local bestM, bestR, bestD = nil, nil, math.huge
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("Model") and d ~= myChar and not Players:GetPlayerFromCharacter(d) then
            local h = d:FindFirstChildOfClass("Humanoid")
            local r = modelRoot(d)
            if h and h.Health > 0 and r then
                local dist = (r.Position - hrp.Position).Magnitude
                if dist < bestD then
                    bestD = dist; bestM = d; bestR = r
                end
            end
        end
    end
    return bestM, bestR
end

-- ===== BẢNG TÍNH DAME CỦA CHÍNH BẠN LÊN BOSS =====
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
    local dur = tonumber(extraSec) or CFG.MyAttackWindow
    local candidate = os.clock() + math.max(0.4, dur)
    if candidate > self.myAttackUntil then
        self.myAttackUntil = candidate
    end
end

function BossDmgSys:isCausedByMe(bossRoot)
    if not aliveNow() then return false end
    local now = os.clock()
    if now <= self.myAttackUntil then
        return true
    end
    local hrp = hrpNow()
    if hrp and bossRoot and (bossRoot.Position - hrp.Position).Magnitude <= CFG.MyHitMaxDist then
        local c = charNow()
        local eq = c and c:FindFirstChildOfClass("Tool")
        if eq then
            return true
        end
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
            or inp.KeyCode == Enum.KeyCode.One
            or inp.KeyCode == Enum.KeyCode.Two
            or inp.KeyCode == Enum.KeyCode.Three
            or inp.KeyCode == Enum.KeyCode.Four
            or inp.KeyCode == Enum.KeyCode.Five
            or inp.KeyCode == Enum.KeyCode.Six
            or inp.KeyCode == Enum.KeyCode.E
            or inp.KeyCode == Enum.KeyCode.G then
            self:markMyAttack(CFG.MyAttackWindow)
        end
    end)

    self.conn = RunService.Heartbeat:Connect(function()
        for _, m in ipairs(listBosses(true)) do
            local hum = m:FindFirstChildOfClass("Humanoid")
            local root = modelRoot(m)
            if hum and hum.MaxHealth > 0 and root then
                local curHp = math.max(0, hum.Health)
                local prevHp = self.lastHp[m]
                if prevHp ~= nil and curHp < prevHp then
                    local delta = prevHp - curHp
                    if delta > 0.1 and self:isCausedByMe(root) then
                        local key = cleanName(m.Name)
                        local rec = self.records[key]
                        if not rec then
                            rec = {
                                name = key,
                                dmg = 0,
                                maxHp = hum.MaxHealth,
                                hp = curHp,
                                firstAt = os.clock(),
                                lastAt = os.clock(),
                            }
                            self.records[key] = rec
                        end
                        rec.dmg += delta
                        rec.maxHp = math.max(rec.maxHp, hum.MaxHealth)
                        rec.hp = curHp
                        rec.lastAt = os.clock()
                        self.totalDmg += delta
                    end
                elseif prevHp ~= nil and curHp > prevHp then
                    local key = cleanName(m.Name)
                    if self.records[key] then
                        self.records[key].hp = curHp
                    end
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
    for _, rec in pairs(self.records) do
        table.insert(list, rec)
    end
    table.sort(list, function(a, b) return a.dmg > b.dmg end)
    if #list == 0 then
        return "Chưa ghi nhận sát thương của bạn lên Boss."
    end
    local elapsed = math.max(0.5, os.clock() - self.startedAt)
    local lines = {
        string.format("Dame của bạn: %s | DPS bạn: %s/s", fmtNum(self.totalDmg), fmtNum(self.totalDmg / elapsed))
    }
    for i = 1, math.min(4, #list) do
        local r = list[i]
        local dur = math.max(0.5, r.lastAt - r.firstAt)
        local dps = r.dmg / dur
        local hpPct = r.maxHp > 0 and clampNum(math.floor((r.hp / r.maxHp) * 100), 0, 100) or 0
        table.insert(lines, string.format("%d. %s: %s (%s/s) • Boss còn %d%%", i, r.name, fmtNum(r.dmg), fmtNum(dps), hpPct))
    end
    return table.concat(lines, "\n")
end

-- ===== CHU TRÌNH: CHỌN CHIÊU -> ĐỢI 0.5S -> CLICK GIỮA MÀN HÌNH -> ĐỔI CHIÊU TIẾP =====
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

local function findExactSkillButton(slotStr)
    local now = os.clock()
    if slotMap[slotStr] and slotMap[slotStr].Parent and (now - slotScanAt) < 0.8 then
        return slotMap[slotStr]
    end
    slotScanAt = now
    slotMap[slotStr] = nil
    if not PlayerGui then return nil end

    for _, gui in ipairs(PlayerGui:GetChildren()) do
        if gui.Name ~= CFG.GuiName then
            for _, obj in ipairs(gui:GetDescendants()) do
                if obj:IsA("GuiButton") and obj.Visible then
                    local nm = string.lower(obj.Name)
                    local tx = obj:IsA("TextButton") and string.lower(obj.Text) or ""
                    local matched = (tx == slotStr or nm == slotStr
                        or nm == ("skill" .. slotStr) or nm == ("slot" .. slotStr)
                        or nm == ("move" .. slotStr) or nm == ("button" .. slotStr))
                    if not matched then
                        for _, child in ipairs(obj:GetDescendants()) do
                            if child:IsA("TextLabel") then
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
    return nil
end

local function isSkillReady(entry)
    local slotStr = entry.slot
    local now = os.clock()
    local btn = findExactSkillButton(slotStr)

    if btn then
        if not btn.Visible or not btn.Active then
            return false
        end
        if btn:IsA("ImageButton") and btn.ImageTransparency >= 0.78 then
            return false
        end
        if btn:IsA("TextButton") and btn.TextTransparency >= 0.78 then
            return false
        end
        for _, child in ipairs(btn:GetDescendants()) do
            if child:IsA("TextLabel") then
                local raw = tostring(child.Text or ""):match("^%s*([0-9]+%.?[0-9]*)%s*s?%s*$")
                if raw then
                    local cdNum = tonumber(raw)
                    if cdNum and cdNum > 0 then
                        return false
                    end
                end
            elseif child:IsA("GuiObject") and child.Visible then
                local cName = string.lower(child.Name)
                if (cName:find("cooldown") or cName:find("cd") or cName:find("lock") or cName:find("timer")) then
                    if child:IsA("Frame") and child.Size.Y.Scale > 0.18 then
                        return false
                    end
                end
            end
        end
    end

    local prev = lastUsedAt[slotStr] or 0
    if (now - prev) < CFG.DefaultSkillCd then
        return false
    end
    return true
end

local function selectSkillSlot(btn, keyCode)
    BossDmgSys:markMyAttack(CFG.MyAttackWindow + CFG.CastWaitAfterSlot)
    if VirtualInputMgr and keyCode then
        pcall(function()
            VirtualInputMgr:SendKeyEvent(true, keyCode, false, game)
            VirtualInputMgr:SendKeyEvent(false, keyCode, false, game)
        end)
    end
    if btn and btn.Parent and btn:IsA("GuiButton") then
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
    end
end

local function clickCenterScreen(force)
    local now = os.clock()
    if not force and (now - lastScreenClick) < CFG.ScreenClickInterval then
        return
    end
    lastScreenClick = now
    BossDmgSys:markMyAttack(CFG.MyAttackWindow)

    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(640, 360)
    local cx, cy = vp.X * 0.5, vp.Y * 0.5

    local c = charNow()
    local eq = c and c:FindFirstChildOfClass("Tool")
    if eq and eq.Activate then
        pcall(function() eq:Activate() end)
    end

    if VirtualInputMgr then
        pcall(function()
            VirtualInputMgr:SendMouseButtonEvent(cx, cy, 0, true, game, 0)
        end)
        task.delay(CFG.ScreenCastDelay, function()
            if VirtualInputMgr then
                pcall(function()
                    VirtualInputMgr:SendMouseButtonEvent(cx, cy, 0, false, game, 0)
                end)
            end
        end)
    end
end

local function aimAtModel(targetModel)
    local pos = aimPoint(targetModel, "Đầu")
    local cam = workspace.CurrentCamera
    local hrp = hrpNow()
    if pos then
        if cam then pcall(function() cam.CFrame = CFrame.lookAt(cam.CFrame.Position, pos) end) end
        if hrp then
            pcall(function() hrp.CFrame = CFrame.lookAt(hrp.Position, Vector3.new(pos.X, hrp.Position.Y, pos.Z)) end)
        end
    end
end

local function ensureToolEquipped()
    local c = charNow()
    local h = humNow()
    if c and h then
        local eq = c:FindFirstChildOfClass("Tool")
        if not eq then
            local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
            local tool = bp and bp:FindFirstChildOfClass("Tool")
            if tool then
                pcall(function() h:EquipTool(tool) end)
            end
        end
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
            aimAtModel(targetModel)
            ensureToolEquipped()

            local total = #CFG.SkillOrder
            local chosenEntry = nil
            local chosenIdx = nil

            for offset = 0, total - 1 do
                local idx = ((activeScanIdx - 1 + offset) % total) + 1
                local entry = CFG.SkillOrder[idx]
                if isSkillReady(entry) then
                    chosenEntry = entry
                    chosenIdx = idx
                    break
                end
            end

            if chosenEntry then
                local slotUpper = string.upper(chosenEntry.slot)
                currentSkillLabel = "Chọn " .. slotUpper .. " (đợi " .. tostring(CFG.CastWaitAfterSlot) .. "s)"
                local btn = findExactSkillButton(chosenEntry.slot)
                selectSkillSlot(btn, chosenEntry.key)
                lastUsedAt[chosenEntry.slot] = os.clock()

                local waitRemain = math.max(0, CFG.CastWaitAfterSlot)
                local deadline = os.clock() + waitRemain
                while os.clock() < deadline do
                    if myToken ~= skillCycleToken or (isActiveFn and not isActiveFn()) then
                        return
                    end
                    task.wait(0.05)
                end

                if myToken ~= skillCycleToken or (isActiveFn and not isActiveFn()) then return end

                aimAtModel(targetModel)
                clickCenterScreen(true)
                currentSkillLabel = "Click giữa màn (" .. slotUpper .. ")"
                activeScanIdx = (chosenIdx % total) + 1
            else
                currentSkillLabel = "Đợi hồi chiêu"
                clickCenterScreen(false)
                activeScanIdx = (activeScanIdx % total) + 1
            end
        end)
        if not ok then
            pushToast("Lỗi chiêu: " .. tostring(err), true)
        end
        if myToken == skillCycleToken then
            skillCycleBusy = false
        end
    end)
end

-- ===== AUTO SPAM CHIÊU LÊN BOSS (TÁCH RIÊNG) =====
local BossSkillSpamSys = {
    enabled = false, autoByBossFarm = false, loose = true,
    lastCast = 0, conn = nil, status = "Tắt",
}
local bossSpamToggleRef = nil

function BossSkillSpamSys:start(fromBossFarm)
    if self.conn then pcall(function() self.conn:Disconnect() end); self.conn = nil end
    self.enabled = true
    if fromBossFarm then self.autoByBossFarm = true end
    if bossSpamToggleRef and bossSpamToggleRef.set then bossSpamToggleRef.set(true) end
    self.status = "Đang tìm boss..."

    self.conn = RunService.Heartbeat:Connect(function()
        if not self.enabled then
            self:stop(true)
            return
        end
        if not aliveNow() then
            self.status = "Chờ nhân vật"
            return
        end
        local boss, root = nearestBoss(self.loose)
        if not boss or not root then
            self.status = manualBossMode and "Chờ boss đã chọn..." or "Không thấy boss"
            return
        end
        local now = os.clock()
        if not skillCycleBusy and (now - self.lastCast) >= CFG.SkillSwitchDelay then
            self.lastCast = now
            runNextSkillCycle(boss, function()
                return BossSkillSpamSys.enabled and aliveNow() and isModelAlive(boss)
            end)
        end
        self.status = string.format("Spam %s • %s", cleanName(boss.Name), currentSkillLabel)
    end)
end

function BossSkillSpamSys:stop(force)
    if not force and self.autoByBossFarm then return end
    self.enabled = false
    self.autoByBossFarm = false
    self.status = "Tắt"
    cancelSkillCycle()
    if bossSpamToggleRef and bossSpamToggleRef.set then bossSpamToggleRef.set(false) end
    if self.conn then pcall(function() self.conn:Disconnect() end); self.conn = nil end
end

-- ===== AIMBOT (ÁP DỤNG TỪ V2) + AIM BOSS & AIM NGƯỜI RIÊNG BIỆT =====
local AIM_BIND = "UtilityAimBotV2"
local aimRayParams = RaycastParams.new()
aimRayParams.FilterType = Enum.RaycastFilterType.Exclude
aimRayParams.IgnoreWater = true

local AimBot = {
    enabled = false,
    trigger = (UserInputService.TouchEnabled and not UserInputService.MouseEnabled) and "Luôn bật" or "Giữ chuột phải",
    targetMode = "Người chơi",
    aimPart = "Đầu",
    fov = CFG.AimFov,
    smooth = CFG.AimSmooth,
    teamCheck = true,
    wallCheck = true,
    showFov = false,
    target = nil,
    _cand = nil,
    _candAt = 0,
    status = "Tắt",
}
local aimBotToggleRef = nil

local function syncFovCircle()
    fovRing.Size = UDim2.fromOffset(AimBot.fov * 2, AimBot.fov * 2)
    fovRing.Visible = AimBot.showFov and (AimBot.enabled or false)
end

local function aimCanSee(cam, pos, model)
    if not AimBot.wallCheck then return true end
    local ignore = { model }
    local myChar = charNow()
    if myChar then table.insert(ignore, myChar) end
    aimRayParams.FilterDescendantsInstances = ignore
    local origin = cam.CFrame.Position
    return workspace:Raycast(origin, pos - origin, aimRayParams) == nil
end

function AimBot:_candidates()
    local now = os.clock()
    if self._cand and (now - self._candAt) < CFG.AimCandRefresh then
        return self._cand
    end
    local list = {}
    if self.targetMode ~= "Quái" then
        for _, plr in ipairs(Players:GetPlayers()) do
            local sameTeam = plr.Team ~= nil and plr.Team == LocalPlayer.Team
            if plr ~= LocalPlayer and plr.Character and not (self.teamCheck and sameTeam) then
                table.insert(list, plr.Character)
            end
        end
    end
    if self.targetMode ~= "Người chơi" then
        for _, m in ipairs(listBosses(true)) do
            table.insert(list, m)
        end
    end
    self._cand, self._candAt = list, now
    return list
end

function AimBot:_scoreTarget(cam, center, model, limit)
    if not model or not model.Parent then return nil end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return nil end
    local pos = aimPoint(model, self.aimPart)
    if not pos then return nil end
    local camPos = cam.CFrame.Position
    if (pos - camPos).Magnitude > CFG.AimMaxDistance then return nil end
    local sp, onScreen = cam:WorldToViewportPoint(pos)
    if not onScreen then return nil end
    local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
    if d > limit or not aimCanSee(cam, pos, model) then return nil end
    return pos, d
end

function AimBot:_findBest(cam, center)
    local bestModel, bestPos, bestDist = nil, nil, self.fov
    for _, model in ipairs(self:_candidates()) do
        local pos, d = self:_scoreTarget(cam, center, model, bestDist)
        if pos then
            bestModel, bestPos, bestDist = model, pos, d
        end
    end
    return bestModel, bestPos
end

local function aimBotStep(dt)
    local cam = workspace.CurrentCamera
    local holding = AimBot.trigger == "Luôn bật"
        or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
    if not cam or not aliveNow() then
        AimBot.target = nil
        AimBot.status = "Chờ nhân vật"
        return
    end
    if not holding then
        AimBot.target = nil
        AimBot.status = "Chờ giữ chuột phải"
        return
    end
    local center = cam.ViewportSize * 0.5
    local model, pos = AimBot.target, nil
    if model then
        pos = AimBot:_scoreTarget(cam, center, model, AimBot.fov * 1.25)
    end
    if not pos then
        model, pos = AimBot:_findBest(cam, center)
    end
    AimBot.target = pos and model or nil
    if not pos then
        AimBot.status = "Không có mục tiêu trong FOV"
        return
    end
    local camCF = cam.CFrame
    local sm = clampNum(AimBot.smooth, 0, 0.95)
    local alpha = 1 - (sm ^ math.max(dt * 60, 0.1))
    pcall(function()
        cam.CFrame = camCF:Lerp(CFrame.lookAt(camCF.Position, pos), alpha)
    end)
    AimBot.status = "Khóa: " .. cleanName(model.Name)
end

function AimBot:set(key, value)
    self[key] = value
    self.target = nil
    self._cand = nil
    syncFovCircle()
end

function AimBot:start()
    if self.enabled then return end
    self.enabled = true
    self.target = nil
    self._cand = nil
    self.status = "Đang chạy"
    pcall(function()
        RunService:UnbindFromRenderStep(AIM_BIND)
        RunService:BindToRenderStep(AIM_BIND, Enum.RenderPriority.Camera.Value + 1, aimBotStep)
    end)
    if aimBotToggleRef and aimBotToggleRef.set then aimBotToggleRef.set(true) end
    syncFovCircle()
end

function AimBot:stop()
    if not self.enabled then return end
    self.enabled = false
    self.target = nil
    self._cand = nil
    self.status = "Tắt"
    pcall(function() RunService:UnbindFromRenderStep(AIM_BIND) end)
    if aimBotToggleRef and aimBotToggleRef.set then aimBotToggleRef.set(false) end
    syncFovCircle()
end

local AimBossSys = {
    enabled = false, autoByBossFarm = false, loose = true,
    fov = CFG.AimFov, smooth = CFG.AimSmooth, target = nil,
    conn = nil, status = "Tắt",
}
local AimPlayerSys = {
    enabled = false, fov = CFG.AimFov, smooth = CFG.AimSmooth, sensitivity = CFG.PlayerAimSens,
    target = nil, conn = nil, status = "Tắt",
}
local aimBossToggleRef, aimPlayerToggleRef = nil, nil

local function findAimBoss(cam)
    if manualBossMode and isModelAlive(selectedBossModel) then
        return selectedBossModel, aimPoint(selectedBossModel, AimBot.aimPart)
    end
    local bestM, bestPos, bestScore = nil, nil, math.huge
    local center = cam.ViewportSize * 0.5
    local hrp = hrpNow()
    for _, m in ipairs(listBosses(AimBossSys.loose)) do
        local pos = aimPoint(m, AimBot.aimPart)
        if pos then
            local sp, onScreen = cam:WorldToViewportPoint(pos)
            local scrDist = onScreen and (Vector2.new(sp.X, sp.Y) - center).Magnitude or math.huge
            local wDist = hrp and (pos - hrp.Position).Magnitude or math.huge
            if onScreen and scrDist <= AimBossSys.fov then
                if scrDist < bestScore then bestScore = scrDist; bestM = m; bestPos = pos end
            elseif not bestM and wDist < bestScore then
                bestScore = wDist; bestM = m; bestPos = pos
            end
        end
    end
    return bestM, bestPos
end

function AimBossSys:start(fromBossFarm)
    if self.conn then pcall(function() self.conn:Disconnect() end); self.conn = nil end
    self.enabled = true
    if fromBossFarm then self.autoByBossFarm = true end
    if aimBossToggleRef and aimBossToggleRef.set then aimBossToggleRef.set(true) end
    self.status = "Đang tìm boss"
    self.conn = RunService.RenderStepped:Connect(function(dt)
        if not self.enabled or not aliveNow() then self.target = nil; self.status = "Chờ nhân vật"; return end
        local cam = workspace.CurrentCamera; if not cam then return end
        local m, pos = findAimBoss(cam)
        self.target = m
        if m and pos then
            local goal = CFrame.lookAt(cam.CFrame.Position, pos)
            local alpha = clampNum(1 - (self.smooth ^ math.max(dt * 60, 0.1)), 0.2, 1)
            pcall(function() cam.CFrame = cam.CFrame:Lerp(goal, alpha) end)
            local hrp = hrpNow()
            if hrp then
                pcall(function() hrp.CFrame = CFrame.lookAt(hrp.Position, Vector3.new(pos.X, hrp.Position.Y, pos.Z)) end)
            end
            self.status = "Khóa: " .. cleanName(m.Name)
        else
            self.status = "Không thấy boss"
        end
    end)
end

function AimBossSys:stop(force)
    if not force and self.autoByBossFarm then return end
    self.enabled = false; self.autoByBossFarm = false; self.target = nil; self.status = "Tắt"
    if aimBossToggleRef and aimBossToggleRef.set then aimBossToggleRef.set(false) end
    if self.conn then pcall(function() self.conn:Disconnect() end); self.conn = nil end
end

local function findAimPlayer(cam)
    local bestPlr, bestPos, bestScore = nil, nil, math.huge
    local center = cam.ViewportSize * 0.5
    local hrp = hrpNow()
    for _, plr in ipairs(Players:GetPlayers()) do
        local sameTeam = plr.Team ~= nil and plr.Team == LocalPlayer.Team
        if plr ~= LocalPlayer and plr.Character and not (AimBot.teamCheck and sameTeam) then
            local hum = plr.Character:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                local pos = aimPoint(plr.Character, AimBot.aimPart)
                if pos and aimCanSee(cam, pos, plr.Character) then
                    local sp, onScreen = cam:WorldToViewportPoint(pos)
                    local scrDist = onScreen and (Vector2.new(sp.X, sp.Y) - center).Magnitude or math.huge
                    local wDist = hrp and (pos - hrp.Position).Magnitude or math.huge
                    if onScreen and scrDist <= AimPlayerSys.fov then
                        if scrDist < bestScore then bestScore = scrDist; bestPlr = plr; bestPos = pos end
                    elseif not bestPlr and wDist < bestScore then
                        bestScore = wDist; bestPlr = plr; bestPos = pos
                    end
                end
            end
        end
    end
    return bestPlr, bestPos
end

function AimPlayerSys:start()
    if self.enabled then self:stop() end
    AimBossSys:stop(true)
    self.enabled = true
    if aimPlayerToggleRef and aimPlayerToggleRef.set then aimPlayerToggleRef.set(true) end
    self.status = "Đang tìm người"
    self.conn = RunService.RenderStepped:Connect(function(dt)
        if not self.enabled or not aliveNow() then self.target = nil; self.status = "Chờ nhân vật"; return end
        local cam = workspace.CurrentCamera; if not cam then return end
        local plr, pos = findAimPlayer(cam)
        self.target = plr
        if plr and pos then
            local goal = CFrame.lookAt(cam.CFrame.Position, pos)
            local sens = clampNum(self.sensitivity or CFG.PlayerAimSens, 0.05, 1)
            local alpha = clampNum(1 - ((1 - sens) ^ math.max(dt * 60, 0.1)), 0.05, 1)
            pcall(function() cam.CFrame = cam.CFrame:Lerp(goal, alpha) end)
            local hrp = hrpNow()
            if hrp then
                local bodyGoal = CFrame.lookAt(hrp.Position, Vector3.new(pos.X, hrp.Position.Y, pos.Z))
                pcall(function() hrp.CFrame = hrp.CFrame:Lerp(bodyGoal, alpha) end)
            end
            self.status = string.format("Khóa: %s (Nhạy %.2f)", plr.Name, sens)
        else
            self.status = "Không thấy người"
        end
    end)
end

function AimPlayerSys:stop()
    self.enabled = false; self.target = nil; self.status = "Tắt"
    if aimPlayerToggleRef and aimPlayerToggleRef.set then aimPlayerToggleRef.set(false) end
    if self.conn then pcall(function() self.conn:Disconnect() end); self.conn = nil end
end

-- ===== FARM BOUNTY (BAY SAU LƯNG NGƯỜI CHƠI THEO KHOẢNG CÁCH & GÓC ĐỘ) =====
local BountyFarmSys = {
    enabled = false,
    distance = CFG.BountyDistance,
    angle = CFG.BountyAngle,
    heightBoost = CFG.BountyHeightBoost,
    selectedPlayer = nil,
    lastCast = 0,
    moveConn = nil,
    clipConn = nil,
    status = "Tắt",
}
local bountyToggleRef = nil

local function isValidBountyPlayer(plr)
    if not plr or plr == LocalPlayer or not plr.Parent then return false end
    if AimBot.teamCheck and plr.Team ~= nil and plr.Team == LocalPlayer.Team then return false end
    local c = plr.Character
    if not c or not c.Parent then return false end
    local h = c:FindFirstChildOfClass("Humanoid")
    local r = modelRoot(c)
    return h ~= nil and h.Health > 0 and r ~= nil
end

local function pickBountyTarget()
    if isValidBountyPlayer(BountyFarmSys.selectedPlayer) then
        local c = BountyFarmSys.selectedPlayer.Character
        return BountyFarmSys.selectedPlayer, c, modelRoot(c)
    end
    local hrp = hrpNow()
    local bestPlr, bestChar, bestRoot, bestDist = nil, nil, nil, math.huge
    for _, plr in ipairs(Players:GetPlayers()) do
        if isValidBountyPlayer(plr) then
            local c = plr.Character
            local r = modelRoot(c)
            local d = hrp and (r.Position - hrp.Position).Magnitude or 0
            if d < bestDist then
                bestDist = d
                bestPlr = plr
                bestChar = c
                bestRoot = r
            end
        end
    end
    return bestPlr, bestChar, bestRoot
end

local function computeBehindPlayerGoal(targetRoot, dist, angleDeg, yOffset)
    local d = clampNum(tonumber(dist) or CFG.BountyDistance, 1, 150)
    local deg = clampNum(tonumber(angleDeg) or CFG.BountyAngle, -180, 180)
    local rad = math.rad(deg)

    local look = targetRoot.CFrame.LookVector
    local flatLook = Vector3.new(look.X, 0, look.Z)
    if flatLook.Magnitude < 0.05 then
        flatLook = Vector3.new(0, 0, -1)
    else
        flatLook = flatLook.Unit
    end
    local backVec = -flatLook

    local cosA = math.cos(rad)
    local sinA = math.sin(rad)
    local rotX = backVec.X * cosA - backVec.Z * sinA
    local rotZ = backVec.X * sinA + backVec.Z * cosA
    local offsetDir = Vector3.new(rotX, 0, rotZ).Unit

    local yLift = (tonumber(yOffset) or CFG.BountyHeightBoost) + math.max(0, math.sin(math.abs(rad)) * 1.5)
    return targetRoot.Position + offsetDir * d + Vector3.new(0, yLift, 0)
end

function BountyFarmSys:cyclePlayer(notify)
    local candidates = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if isValidBountyPlayer(plr) then
            table.insert(candidates, plr)
        end
    end
    if #candidates == 0 then
        self.selectedPlayer = nil
        if notify then pushToast("Không có người chơi mục tiêu hợp lệ", true) end
        return nil
    end
    local nextIdx = 1
    for i, p in ipairs(candidates) do
        if p == self.selectedPlayer then
            nextIdx = (i % #candidates) + 1
            break
        end
    end
    self.selectedPlayer = candidates[nextIdx]
    if notify then
        pushToast("Mục tiêu Bounty: " .. self.selectedPlayer.Name)
    end
    return self.selectedPlayer
end

function BountyFarmSys:start()
    self:stop()
    self.enabled = true
    activeScanIdx = 1
    slotScanAt = 0
    cancelSkillCycle()
    if bountyToggleRef and bountyToggleRef.set then bountyToggleRef.set(true) end
    self.status = "Đang tìm mục tiêu..."

    local hum = humNow()
    if hum then
        pcall(function() hum.PlatformStand = true; hum.AutoRotate = false end)
    end

    self.clipConn = RunService.Stepped:Connect(function()
        local c = charNow(); if not c then return end
        for _, p in ipairs(c:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
    end)

    self.moveConn = RunService.Heartbeat:Connect(function(dt)
        if not self.enabled then
            self:stop()
            return
        end
        if not aliveNow() then
            self.status = "Chờ nhân vật"
            return
        end
        local hrp = hrpNow(); if not hrp then return end

        local plr, charModel, targetRoot = pickBountyTarget()
        if not plr or not charModel or not targetRoot then
            self.status = "Không thấy người chơi mục tiêu"
            return
        end

        local goal = computeBehindPlayerGoal(targetRoot, self.distance, self.angle, self.heightBoost)
        local smoothAlpha = clampNum(1 - (0.12 ^ math.max(dt * 60, 0.1)), 0.25, 1)
        local nextPos = hrp.Position:Lerp(goal, smoothAlpha)

        pcall(function()
            hrp.CFrame = CFrame.lookAt(nextPos, targetRoot.Position)
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
        end)

        local cam = workspace.CurrentCamera
        local aimPos = aimPoint(charModel, AimBot.aimPart) or targetRoot.Position
        if cam and aimPos then
            pcall(function()
                cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(cam.CFrame.Position, aimPos), clampNum(1 - (CFG.AimSmooth ^ math.max(dt * 60, 0.1)), 0.2, 1))
            end)
        end

        local now = os.clock()
        if not skillCycleBusy and (now - self.lastCast) >= CFG.SkillSwitchDelay then
            self.lastCast = now
            runNextSkillCycle(charModel, function()
                return BountyFarmSys.enabled and aliveNow() and isValidBountyPlayer(plr)
            end)
        end

        self.status = string.format("Sau lưng %s (%.0fm / %.0f°) • %s",
            plr.Name, self.distance, self.angle, currentSkillLabel)
    end)
end

function BountyFarmSys:stop()
    self.enabled = false
    cancelSkillCycle()
    setBlockState(false)
    self.status = "Tắt"
    if bountyToggleRef and bountyToggleRef.set then bountyToggleRef.set(false) end
    if self.moveConn then pcall(function() self.moveConn:Disconnect() end); self.moveConn = nil end
    if self.clipConn then pcall(function() self.clipConn:Disconnect() end); self.clipConn = nil end
    local hum = humNow()
    if hum then
        pcall(function() hum.PlatformStand = false; hum.AutoRotate = true end)
    end
end

-- ===== FARM LV =====
local LvFarmSys = {
    enabled = false, evadeRadius = CFG.LvEvadeRadius,
    evadeUntil = 0, lastSpam = 0, moveConn = nil, clipConn = nil, status = "Tắt",
}
function LvFarmSys:start()
    self:stop(); self.enabled = true; activeScanIdx = 1; slotScanAt = 0; cancelSkillCycle(); self.status = "Rà chiêu & click"
    self.clipConn = RunService.Stepped:Connect(function()
        local c = charNow(); if not c then return end
        for _, p in ipairs(c:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
    end)
    self.moveConn = RunService.Heartbeat:Connect(function()
        if not self.enabled or not aliveNow() then return end
        local hrp = hrpNow(); if not hrp then return end
        local myChar = charNow()
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr.Character and plr.Character ~= myChar then
                local pr = modelRoot(plr.Character)
                if pr and (pr.Position - hrp.Position).Magnitude <= self.evadeRadius then
                    local spot = nil
                    for _ = 1, 12 do
                        local ang = math.random() * math.pi * 2
                        local dist = math.random(400, 1200)
                        spot = findGroundSpot(hrp.Position + Vector3.new(math.cos(ang) * dist, 0, math.sin(ang) * dist))
                        if spot then break end
                    end
                    if spot then
                        pcall(function() hrp.CFrame = CFrame.new(spot); hrp.AssemblyLinearVelocity = Vector3.zero end)
                        self.evadeUntil = os.clock() + CFG.LvEvadeCooldown
                        self.status = "Né player -> đã tele đất"
                        return
                    end
                end
            end
        end
        if os.clock() < self.evadeUntil then return end

        local m, r = nearestLvTarget()
        if m and r and (r.Position - hrp.Position).Magnitude <= 120 then
            local stand = r.Position + Vector3.new(0, CFG.LvFarmHeight, 0)
            pcall(function() hrp.CFrame = CFrame.lookAt(stand, r.Position); hrp.AssemblyLinearVelocity = Vector3.zero end)
        end

        if not skillCycleBusy and (os.clock() - self.lastSpam) >= CFG.SkillSwitchDelay then
            self.lastSpam = os.clock()
            runNextSkillCycle(m, function()
                return LvFarmSys.enabled and aliveNow() and os.clock() >= LvFarmSys.evadeUntil
            end)
        end
        self.status = "LV (" .. currentSkillLabel .. ")"
    end)
end
function LvFarmSys:stop()
    self.enabled = false; cancelSkillCycle(); self.status = "Tắt"
    if self.moveConn then pcall(function() self.moveConn:Disconnect() end); self.moveConn = nil end
    if self.clipConn then pcall(function() self.clipConn:Disconnect() end); self.clipConn = nil end
end

-- ===== FARM BOSS (BAY GÓC 45 ĐỘ SO VỚI BOSS & GIỮ AN TOÀN KHI KHÔNG CÓ BOSS) =====
local BossFarmSys = {
    enabled = false, loose = true,
    engage = CFG.BossEngageDist, retreat = CFG.BossRetreatDist,
    elevAngle = CFG.BossElevationAngle,
    phase = "APPROACH", phaseEnd = 0, lastCast = 0,
    moveConn = nil, clipConn = nil, status = "Tắt",
}

local function setBossFarmAnchor(anchored)
    local hrp = hrpNow()
    if hrp then
        pcall(function()
            hrp.Anchored = not not anchored
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
        end)
    end
end

local function computeElevatedFlyGoal(bPos, dirXZ, dist3D, angleDeg)
    local rad = math.rad(clampNum(tonumber(angleDeg) or 45, 5, 85))
    local safeDist = math.max(4, tonumber(dist3D) or 20)
    local horiz = math.cos(rad) * safeDist
    local heightY = math.sin(rad) * safeDist
    return bPos + dirXZ * horiz + Vector3.new(0, heightY, 0)
end

function BossFarmSys:start()
    self:stop(); self.enabled = true; activeScanIdx = 1; slotScanAt = 0; cancelSkillCycle()
    self.phase = "APPROACH"; self.phaseEnd = 0; self.status = "Đang tìm boss..."
    AimPlayerSys:stop()
    AimBossSys:start(true)
    BossSkillSpamSys:start(true)

    local hum = humNow()
    if hum then
        pcall(function() hum.PlatformStand = true; hum.AutoRotate = false end)
    end
    setBossFarmAnchor(true)

    self.clipConn = RunService.Stepped:Connect(function()
        local c = charNow(); if not c then return end
        for _, p in ipairs(c:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
    end)
    self.moveConn = RunService.Heartbeat:Connect(function()
        if not self.enabled or not aliveNow() then return end
        local hrp = hrpNow(); if not hrp then return end
        local h = humNow()
        if h and not h.PlatformStand then
            pcall(function() h.PlatformStand = true; h.AutoRotate = false end)
        end

        local boss, root = nearestBoss(self.loose)
        if not boss or not root then
            setBossFarmAnchor(true)
            self.status = manualBossMode and "Giữ vị trí - chờ boss đã chọn..." or "Giữ vị trí - không thấy boss"
            return
        end

        setBossFarmAnchor(false)
        local bPos = root.Position
        local now = os.clock()
        local dirXZ = Vector3.new(hrp.Position.X - bPos.X, 0, hrp.Position.Z - bPos.Z)
        if dirXZ.Magnitude < 0.05 then dirXZ = Vector3.new(0, 0, -1) else dirXZ = dirXZ.Unit end

        if self.phase == "APPROACH" then
            local goal = computeElevatedFlyGoal(bPos, dirXZ, self.engage, self.elevAngle)
            pcall(function()
                hrp.CFrame = CFrame.lookAt(goal, bPos)
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
            end)
            self.status = string.format("Bay %.0f° tới %s", self.elevAngle, cleanName(boss.Name))
            if (hrp.Position - goal).Magnitude <= 10 or (hrp.Position - bPos).Magnitude <= self.engage + 12 then
                self.phase = "CASTING"; self.phaseEnd = now + CFG.BossCastTime
            end
        elseif self.phase == "CASTING" then
            local goal = computeElevatedFlyGoal(bPos, dirXZ, self.engage, self.elevAngle)
            pcall(function()
                hrp.CFrame = CFrame.lookAt(goal, bPos)
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
            end)
            if BossSkillSpamSys.enabled and not skillCycleBusy and (now - self.lastCast) >= CFG.SkillSwitchDelay then
                self.lastCast = now
                runNextSkillCycle(boss, function()
                    return BossFarmSys.enabled and BossSkillSpamSys.enabled and aliveNow() and BossFarmSys.phase == "CASTING"
                end)
            end
            self.status = string.format("Bay %.0f° đánh %s • %s", self.elevAngle, cleanName(boss.Name), currentSkillLabel)
            if now >= self.phaseEnd and not skillCycleBusy then
                self.phase = "RETREAT"; self.phaseEnd = now + CFG.BossCooldown
            end
        elseif self.phase == "RETREAT" then
            local retD = math.max(self.retreat, self.engage + 16)
            local goal = computeElevatedFlyGoal(bPos, dirXZ, retD, self.elevAngle)
            pcall(function()
                hrp.CFrame = CFrame.lookAt(goal, bPos)
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
            end)
            if BlockSys.enabled then setBlockState(true) end
            self.status = string.format("Bay %.0f° lùi (%.1fs)", self.elevAngle, math.max(0, self.phaseEnd - now))
            if now >= self.phaseEnd then
                self.phase = "APPROACH"; self.phaseEnd = 0
            end
        end
    end)
end
function BossFarmSys:stop()
    self.enabled = false; cancelSkillCycle(); self.phase = "APPROACH"; self.phaseEnd = 0; self.status = "Tắt"; setBlockState(false)
    if self.moveConn then pcall(function() self.moveConn:Disconnect() end); self.moveConn = nil end
    if self.clipConn then pcall(function() self.clipConn:Disconnect() end); self.clipConn = nil end
    setBossFarmAnchor(false)
    local hum = humNow()
    if hum then
        pcall(function() hum.PlatformStand = false; hum.AutoRotate = true end)
    end
    if BossSkillSpamSys.autoByBossFarm then
        BossSkillSpamSys:stop(true)
    end
    if AimBossSys.autoByBossFarm then
        AimBossSys:stop(true)
    end
end

-- ===== ESP BOSS (!) & ESP NGƯỜI CHƠI (▼) =====
local BossEspSys = { enabled = false, loose = true, map = {}, conn = nil, lastScan = 0 }
local function removeBossEsp(m)
    local item = BossEspSys.map[m]; if not item then return end
    if item.hl then pcall(function() item.hl:Destroy() end) end
    if item.bb then pcall(function() item.bb:Destroy() end) end
    BossEspSys.map[m] = nil
end
local function clearBossEsp()
    for m in pairs(BossEspSys.map) do removeBossEsp(m) end
    BossEspSys.map = {}
end
local function buildBossEsp(m)
    local anchor = m:FindFirstChild("Head") or modelRoot(m); if not anchor then return nil end
    local hl = Instance.new("Highlight")
    hl.FillColor = Color3.fromRGB(255, 65, 55); hl.OutlineColor = Color3.fromRGB(255, 235, 120)
    hl.FillTransparency = 0.65; hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.Adornee = m; hl.Parent = m

    local bb = Instance.new("BillboardGui")
    bb.Size = UDim2.fromOffset(130, 58); bb.StudsOffset = Vector3.new(0, 3.5, 0)
    bb.AlwaysOnTop = true; bb.Adornee = anchor; bb.Parent = anchor

    local bang = make("TextLabel", {
        Size = UDim2.fromOffset(28, 28), Position = UDim2.new(0.5, -14, 0, 0),
        BackgroundColor3 = Color3.fromRGB(25, 10, 12), Font = Enum.Font.GothamBlack,
        TextSize = 22, TextColor3 = Color3.fromRGB(255, 65, 55), Text = "!", Parent = bb,
    })
    addCorner(bang, 14)
    make("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 29),
        Size = UDim2.new(1, 0, 0, 14), Font = Enum.Font.GothamBold, TextSize = 11,
        TextColor3 = Color3.fromRGB(255, 210, 130), Text = cleanName(m.Name), Parent = bb,
    })
    local infoLbl = make("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 43),
        Size = UDim2.new(1, 0, 0, 13), Font = Enum.Font.GothamMedium, TextSize = 10,
        TextColor3 = Color3.fromRGB(240, 240, 240), Text = "0m", Parent = bb,
    })
    return { hl = hl, bb = bb, infoLbl = infoLbl }
end
local function tickBossEsp()
    if not BossEspSys.enabled then return end
    local now = os.clock()
    if now - BossEspSys.lastScan >= 0.8 then
        BossEspSys.lastScan = now
        local active = {}
        for _, m in ipairs(listBosses(BossEspSys.loose)) do
            active[m] = true
            if not BossEspSys.map[m] then BossEspSys.map[m] = buildBossEsp(m) end
        end
        for m in pairs(BossEspSys.map) do
            if not active[m] or not m.Parent then removeBossEsp(m) end
        end
    end
    local hrp = hrpNow()
    for m, item in pairs(BossEspSys.map) do
        local hum = m:FindFirstChildOfClass("Humanoid")
        local r = modelRoot(m)
        if not m.Parent or not hum or hum.Health <= 0 or not r then
            removeBossEsp(m)
        elseif item.infoLbl then
            local dist = hrp and math.floor((r.Position - hrp.Position).Magnitude) or 0
            local hp = hum.MaxHealth > 0 and math.floor((hum.Health / hum.MaxHealth) * 100) or 100
            item.infoLbl.Text = string.format("%dm • %d%% HP", dist, hp)
        end
    end
end
function BossEspSys:start()
    self:stop(); self.enabled = true; self.lastScan = 0; tickBossEsp()
    self.conn = RunService.Heartbeat:Connect(tickBossEsp)
end
function BossEspSys:stop()
    self.enabled = false
    if self.conn then pcall(function() self.conn:Disconnect() end); self.conn = nil end
    clearBossEsp()
end

local PlrEspSys = { enabled = false, map = {}, conn = nil, lastScan = 0 }
local function clearPlrEsp()
    for _, bb in pairs(PlrEspSys.map) do pcall(function() bb:Destroy() end) end
    PlrEspSys.map = {}
end
local function refreshPlrEsp()
    if not PlrEspSys.enabled then return end
    local active = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            active[plr] = true
            if not PlrEspSys.map[plr] then
                local head = plr.Character:FindFirstChild("Head") or modelRoot(plr.Character)
                if head then
                    local bb = Instance.new("BillboardGui")
                    bb.Size = UDim2.fromOffset(100, 36); bb.StudsOffset = Vector3.new(0, 2.5, 0)
                    bb.AlwaysOnTop = true; bb.Adornee = head; bb.Parent = head
                    make("TextLabel", {
                        BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18),
                        Font = Enum.Font.GothamBlack, TextSize = 18,
                        TextColor3 = Color3.fromRGB(245, 55, 65), Text = "▼", Parent = bb,
                    })
                    make("TextLabel", {
                        BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 18),
                        Size = UDim2.new(1, 0, 0, 14), Font = Enum.Font.GothamBold, TextSize = 10,
                        TextColor3 = THM.Text, Text = plr.Name, Parent = bb,
                    })
                    PlrEspSys.map[plr] = bb
                end
            end
        end
    end
    for plr, bb in pairs(PlrEspSys.map) do
        if not active[plr] then pcall(function() bb:Destroy() end); PlrEspSys.map[plr] = nil end
    end
end
function PlrEspSys:start()
    self:stop(); self.enabled = true; refreshPlrEsp()
    self.conn = RunService.Heartbeat:Connect(function()
        if os.clock() - PlrEspSys.lastScan >= 0.8 then
            PlrEspSys.lastScan = os.clock(); refreshPlrEsp()
        end
    end)
end
function PlrEspSys:stop()
    self.enabled = false
    if self.conn then pcall(function() self.conn:Disconnect() end); self.conn = nil end
    clearPlrEsp()
end

-- ===== CÁC TAB GIAO DIỆN =====
local pageAuto = createTab("🤖", "Tự động")
Ctrl.section(pageAuto, "Tele NPC Chức Năng")
npcListUiRef = Ctrl.npcSelectorList(pageAuto, function(npcModel)
    NpcTeleSys:selectModel(npcModel, true)
end)
Ctrl.dualButton(
    pageAuto,
    "Tele tới NPC đã chọn",
    function() NpcTeleSys:teleportToSelected() end,
    "Quét lại",
    function() NpcTeleSys:scan(true) end
)
local npcLbl = Ctrl.status(pageAuto, "NPC: Chưa quét NPC")

Ctrl.section(pageAuto, "Farm Bounty (Bay sau lưng người chơi)")
bountyToggleRef = Ctrl.toggle(pageAuto, "Farm Bounty", false, function(on)
    if on then BountyFarmSys:start() else BountyFarmSys:stop() end
end)
Ctrl.button(pageAuto, "Đổi mục tiêu Bounty", function()
    BountyFarmSys:cyclePlayer(true)
end)
Ctrl.slider(pageAuto, "Khoảng cách sau lưng (m)", 1, 80, BountyFarmSys.distance, function(v)
    BountyFarmSys.distance = v
end)
Ctrl.slider(pageAuto, "Góc độ so với người chơi (°)", -180, 180, BountyFarmSys.angle, function(v)
    BountyFarmSys.angle = v
end)
local bountyLbl = Ctrl.status(pageAuto, "Trạng thái Bounty: Tắt")

Ctrl.section(pageAuto, "Farm Boss Tự Động & Auto Spam Chiêu Boss")
Ctrl.toggle(pageAuto, "Farm Boss", false, function(on) if on then BossFarmSys:start() else BossFarmSys:stop() end end)
bossSpamToggleRef = Ctrl.toggle(pageAuto, "Auto Spam Chiêu Boss", false, function(on)
    if on then BossSkillSpamSys:start(false) else BossSkillSpamSys:stop(true) end
end)
bossModeBtnRef = Ctrl.button(pageAuto, "Chế độ boss: Gần nhất", function()
    manualBossMode = not manualBossMode
    if manualBossMode and not isModelAlive(selectedBossModel) then
        cycleSelectedBoss(false)
    end
    refreshBossSelectionUi()
end)
bossPickBtnRef = Ctrl.dualButton(
    pageAuto,
    "Boss: Chưa chọn (bấm để chọn)",
    function() cycleSelectedBoss(true) end,
    "Quét lại",
    function()
        local found = listBosses(true)
        if #found == 0 then
            selectedBossModel = nil
            selectedBossIdx = 0
            refreshBossSelectionUi()
            pushToast("Không thấy boss nào", true)
        else
            selectedBossIdx = 1
            selectedBossModel = found[1]
            manualBossMode = true
            refreshBossSelectionUi()
            pushToast("Tìm thấy " .. tostring(#found) .. " boss -> " .. cleanName(found[1].Name))
        end
    end
)
Ctrl.slider(pageAuto, "Khoảng cách đánh boss", 3, 100, BossFarmSys.engage, function(v) BossFarmSys.engage = v end)
Ctrl.slider(pageAuto, "Khoảng cách lùi hồi chiêu", 15, 200, BossFarmSys.retreat, function(v) BossFarmSys.retreat = v end)
Ctrl.slider(pageAuto, "Góc bay so với Boss (độ)", 10, 80, BossFarmSys.elevAngle, function(v) BossFarmSys.elevAngle = v end)
local bossLbl = Ctrl.status(pageAuto, "Trạng thái Boss: Tắt")
local bossSpamLbl = Ctrl.status(pageAuto, "Spam Chiêu Boss: Tắt")

Ctrl.section(pageAuto, "Bảng Tính Dame Của Bạn Lên Boss")
local dmgBoardLbl = Ctrl.damageBoard(pageAuto)
Ctrl.button(pageAuto, "Reset bảng dame", function()
    BossDmgSys:reset()
    dmgBoardLbl.Text = BossDmgSys:formatBoard()
    pushToast("Đã reset bảng tính dame của bạn")
end)

Ctrl.section(pageAuto, "Farm LV (Chọn -> 0.5s -> Click -> Đổi chiêu)")
Ctrl.toggle(pageAuto, "Farm LV", false, function(on) if on then LvFarmSys:start() else LvFarmSys:stop() end end)
Ctrl.slider(pageAuto, "Đợi sau chọn chiêu (s)", 0.05, 5, CFG.CastWaitAfterSlot, function(v) CFG.CastWaitAfterSlot = v end)
Ctrl.slider(pageAuto, "Tốc độ đổi chiêu (s)", 0.05, 10, CFG.SkillSwitchDelay, function(v) CFG.SkillSwitchDelay = v end)
Ctrl.slider(pageAuto, "Tốc độ click màn hình (s)", 0.02, 5, CFG.ScreenClickInterval, function(v) CFG.ScreenClickInterval = v end)
Ctrl.slider(pageAuto, "Thời gian chờ mặc định (s)", 0.2, 15, CFG.DefaultSkillCd, function(v) CFG.DefaultSkillCd = v end)
Ctrl.slider(pageAuto, "Khoảng cách né (studs)", 50, 1000, LvFarmSys.evadeRadius, function(v) LvFarmSys.evadeRadius = v end)
Ctrl.toggle(pageAuto, "Tự động đỡ chiêu", false, function(on) if on then BlockSys:start() else BlockSys:stop() end end)
local lvLbl = Ctrl.status(pageAuto, "Trạng thái LV: Tắt")

local pageAim = createTab("🎯", "Aim")
Ctrl.section(pageAim, "AimBot (Khóa tâm màn hình - v2)")
aimBotToggleRef = Ctrl.toggle(pageAim, "Bật AimBot", false, function(on)
    if on then AimBot:start() else AimBot:stop() end
end)
Ctrl.cycle(pageAim, "Kích hoạt", { "Giữ chuột phải", "Luôn bật" }, AimBot.trigger, function(v)
    AimBot:set("trigger", v)
end)
Ctrl.cycle(pageAim, "Mục tiêu", { "Người chơi", "Quái", "Tất cả" }, AimBot.targetMode, function(v)
    AimBot:set("targetMode", v)
end)
Ctrl.cycle(pageAim, "Ngắm vào", { "Đầu", "Thân" }, AimBot.aimPart, function(v)
    AimBot:set("aimPart", v)
end)
Ctrl.slider(pageAim, "Độ mượt (0=ngay, 0.95=mượt)", 0, 0.95, AimBot.smooth, function(v)
    AimBot:set("smooth", v)
    AimBossSys.smooth = v
end)
Ctrl.toggle(pageAim, "Bỏ qua đồng đội", AimBot.teamCheck, function(on) AimBot:set("teamCheck", on) end)
Ctrl.toggle(pageAim, "Kiểm tra tường", AimBot.wallCheck, function(on) AimBot:set("wallCheck", on) end)
local aimBotLbl = Ctrl.status(pageAim, "AimBot: Tắt")

Ctrl.section(pageAim, "Aim Boss (Tự chạy cùng Farm Boss)")
aimBossToggleRef = Ctrl.toggle(pageAim, "Aim Boss", false, function(on)
    if on then AimPlayerSys:stop(); AimBossSys:start(false) else AimBossSys:stop(true) end
end)
local aimBossLbl = Ctrl.status(pageAim, "Aim Boss: Tắt")

Ctrl.section(pageAim, "Aim Người (Riêng biệt)")
aimPlayerToggleRef = Ctrl.toggle(pageAim, "Aim Người", false, function(on)
    if on then AimPlayerSys:start() else AimPlayerSys:stop() end
end)
Ctrl.slider(pageAim, "Độ nhạy Aim Người (0.05-1)", 0.05, 1, AimPlayerSys.sensitivity, function(v)
    AimPlayerSys.sensitivity = v
end)
Ctrl.toggle(pageAim, "Hiện vòng FOV", AimBot.showFov, function(on)
    AimBot:set("showFov", on)
end)
Ctrl.slider(pageAim, "Bán kính FOV", 30, 500, CFG.AimFov, function(v)
    AimBot:set("fov", v)
    AimBossSys.fov = v
    AimPlayerSys.fov = v
end)
local aimPlrLbl = Ctrl.status(pageAim, "Aim Người: Tắt")

local pageVis = createTab("👁", "Hình ảnh")
Ctrl.section(pageVis, "ESP & Hiển thị")
Ctrl.toggle(pageVis, "ESP Boss (!)", false, function(on) if on then BossEspSys:start() else BossEspSys:stop() end end)
Ctrl.toggle(pageVis, "ESP Người chơi (▼)", false, function(on) if on then PlrEspSys:start() else PlrEspSys:stop() end end)
Ctrl.toggle(pageVis, "Full Bright", false, VisMod.setFullBright)
Ctrl.toggle(pageVis, "Fix Lag", false, VisMod.setFixLag)

local pageMove = createTab("🏃", "Di chuyển")
Ctrl.section(pageMove, "Tốc độ & Nhảy & Noclip")
Ctrl.toggle(pageMove, "Speed Walk", false, MoveMod.setSpeed)
Ctrl.slider(pageMove, "WalkSpeed", 1, 500, MoveMod.speed, function(v) MoveMod.speed = v end)
Ctrl.toggle(pageMove, "High Jump", false, MoveMod.setJump)
Ctrl.slider(pageMove, "Jump", 1, 500, MoveMod.jump, function(v) MoveMod.jump = v end)
Ctrl.toggle(pageMove, "Noclip", false, MoveMod.setNoclip)

local pageSys = createTab("⚙", "Hệ thống")
Ctrl.button(pageSys, "Ẩn menu", function() winFrame.Visible = false end)
Ctrl.button(pageSys, "Gỡ script", function()
    BountyFarmSys:stop()
    LvFarmSys:stop(); BossFarmSys:stop(); BossSkillSpamSys:stop(true)
    BlockSys:stop(); BossDmgSys:stop()
    AimBot:stop(); AimBossSys:stop(true); AimPlayerSys:stop()
    BossEspSys:stop(); PlrEspSys:stop()
    MoveMod.setSpeed(false); MoveMod.setJump(false); MoveMod.setNoclip(false)
    VisMod.setFullBright(false); VisMod.setFixLag(false)
    pcall(function() screenGui:Destroy() end)
end, THM.Danger)

floatBtn.MouseButton1Click:Connect(function() winFrame.Visible = not winFrame.Visible end)
closeWin.MouseButton1Click:Connect(function() winFrame.Visible = false end)
UserInputService.InputBegan:Connect(function(inp, gp)
    if not gp and inp.KeyCode == CFG.ToggleKey then winFrame.Visible = not winFrame.Visible end
end)

BossDmgSys:start()
NpcTeleSys:scan(false)

if tabItems[1] then pickTab(tabItems[1]) end
winFrame.Visible = true
pushToast("Utility Hub v4.23 sẵn sàng!")

task.spawn(function()
    while screenGui and screenGui.Parent do
        pcall(function()
            refreshNpcUi(false)
            refreshBossSelectionUi()
            dmgBoardLbl.Text = BossDmgSys:formatBoard()
            npcLbl.Text = "  NPC: " .. NpcTeleSys.status
            bountyLbl.Text = "  Trạng thái Bounty: " .. BountyFarmSys.status
            lvLbl.Text = "  Trạng thái LV: " .. LvFarmSys.status
            bossLbl.Text = "  Trạng thái Boss: " .. BossFarmSys.status
            bossSpamLbl.Text = "  Spam Chiêu Boss: " .. BossSkillSpamSys.status
            aimBotLbl.Text = "  AimBot: " .. AimBot.status
            aimBossLbl.Text = "  Aim Boss: " .. AimBossSys.status
            aimPlrLbl.Text = "  Aim Người: " .. AimPlayerSys.status
            footerLbl.Text = BountyFarmSys.enabled and ("Bounty: " .. BountyFarmSys.status)
                or (BossFarmSys.enabled and ("Boss: " .. BossFarmSys.status)
                or (BossSkillSpamSys.enabled and ("Spam Boss: " .. BossSkillSpamSys.status)
                or (LvFarmSys.enabled and ("LV: " .. LvFarmSys.status)
                or (AimBot.enabled and ("AimBot: " .. AimBot.status)
                or (AimPlayerSys.enabled and ("Aim Người: " .. AimPlayerSys.status)
                or (AimBossSys.enabled and ("Aim Boss: " .. AimBossSys.status) or "Sẵn sàng")))))
        end)
        task.wait(CFG.RefreshRate)
    end
end)
