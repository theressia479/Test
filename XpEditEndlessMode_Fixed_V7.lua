-- XP Rank Visual Preview — fixed revision of supplied LocalScript
-- Cosmetic UI only; does not change server XP, unlock actual inventory slots, or call remotes.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local RANK_CONFIG = {
	SLOT6_UNLOCK_RANK = 7,
	SLOT7_UNLOCK_RANK = 18,
	MAX_XP = 999999999,
	DEFAULT_XP = 750000,
	-- Numbered ranks verified against the supplied screenshots.
	MILESTONES = {
		{ rank = 0, xp = 0, name = "Rankless", key = "Rankless", icon = "rbxassetid://17096203036" },
		{ rank = 1, xp = 2000, name = "Toilet Noob", key = "ToiletNoob", icon = "rbxassetid://17096145910" },
		{ rank = 2, xp = 5000, name = "Plunger Fan", key = "PlungerFan", icon = "rbxassetid://17096319455" },
		{ rank = 3, xp = 10000, name = "Plunger Enthusiast", key = "PlungerEnthusiest", icon = "rbxassetid://17096368673" },
		{ rank = 4, xp = 15000, name = "Plunger Professional", key = "PlungerProfessional", icon = "rbxassetid://17096369479" },
		{ rank = 5, xp = 20000, name = "Toilet Fighter", key = "ToiletFighter", icon = "" },
		{ rank = 6, xp = 30000, name = "Camera Pro", key = "CameraPro", icon = "rbxassetid://17096371505" },
		{ rank = 7, xp = 45000, name = "Camera Leader", key = "CameraLeader", icon = "rbxassetid://17096372850" },
		{ rank = 8, xp = 60000, name = "Toilet King", key = "ToiletKing", icon = "rbxassetid://17096375194" },
		{ rank = 9, xp = 80000, name = "Toilet Destroyer", key = "ToiletDestroyer", icon = "rbxassetid://17096376033" },
		{ rank = 10, xp = 100000, name = "Toilet God", key = "ToiletGod", icon = "rbxassetid://17096376946" },
		{ rank = 11, xp = 150000, name = "Toilet Berserker", key = "ToiletBerserker", icon = "rbxassetid://18375969365" },
		{ rank = 12, xp = 200000, name = "Toilet Investor", key = "ToiletInvestor", icon = "rbxassetid://18375968998" },
		{ rank = 13, xp = 250000, name = "Toilet Enigma", key = "ToiletEnigma", icon = "rbxassetid://18375968654" },
		{ rank = 14, xp = 300000, name = "Toilet Deleter", key = "ToiletDeleter", icon = "rbxassetid://18375968205" },
		{ rank = 15, xp = 400000, name = "Toilet Master", key = "ToiletMaster", icon = "rbxassetid://18375967859" },
		{ rank = 16, xp = 500000, name = "Toilet Wizard", key = "ToiletWizard", icon = "rbxassetid://83566721669756" },
		{ rank = 17, xp = 600000, name = "Toilet Superstar", key = "ToiletSuperstar", icon = "rbxassetid://76855551121046" },
		{ rank = 18, xp = 750000, name = "Toilet Guru", key = "ToiletGuru", icon = "rbxassetid://98012259161641" },
		{ rank = 19, xp = 900000, name = "Toilet Champion", key = "ToiletChampion", icon = "rbxassetid://111307731474457" },
		{ rank = 20, xp = 1000000, name = "Ultimate Toilet God", key = "UltimateToiletGod", icon = "rbxassetid://120904304771924" },
	},
}

local GUI_NAME = "XpEditEndlessModeUI"
local SLOT_GUI_NAME = "BottomTroopsExtraSlotsUI"
local PAD_NAME = "_ExtraSlotsShiftPad"
local currentXP = nil
local currentRank = 0
local WHITE = Color3.new(1, 1, 1)
local LOCKED_COLOR = Color3.fromRGB(135, 135, 135)

-- Track only properties actually touched. Weak keys avoid retaining destroyed UI.
local original = setmetatable({}, {__mode = "k"})
local function setVisual(obj, prop, value)
    if not obj or not obj.Parent then return end
    local history = original[obj]
    if not history then history = {}; original[obj] = history end
    if history[prop] == nil then history[prop] = obj[prop] end
    if obj[prop] ~= value then obj[prop] = value end
end
local function originalValue(obj, prop)
    local history = original[obj]
    if history and history[prop] ~= nil then return history[prop] end
    return obj[prop]
end
local function restoreAll()
    for obj, props in pairs(original) do
        if obj.Parent then
            for key, value in pairs(props) do
                pcall(function() obj[key] = value end)
            end
        end
    end
    table.clear(original)
end

local function formatComma(n)
    local reversed = tostring(math.floor(n)):reverse()
    return (reversed:gsub("(%d%d%d)", "%1,"):gsub(",$", ""):reverse())
end
local function resolveRank(xp)
    local list = RANK_CONFIG.MILESTONES
    for i = #list, 1, -1 do
        if xp >= list[i].xp then return list[i], list[i + 1] end
    end
    return list[1], list[2]
end
local function nextRankXP(xp)
    local _, nextMilestone = resolveRank(xp)
    return nextMilestone and nextMilestone.xp or nil
end
local function parseXP(text)
    local cleaned = text:gsub("%s", ""):gsub(",", "")
    if not cleaned:match("^%d+$") then return nil end
    local n = tonumber(cleaned)
    if not n or n ~= n or n == math.huge then return nil end
    return math.clamp(math.floor(n), 0, RANK_CONFIG.MAX_XP)
end

-- Regression checks: every rank threshold and the value immediately below it.
for i, m in ipairs(RANK_CONFIG.MILESTONES) do
    assert(resolveRank(m.xp).rank == m.rank, "Rank threshold mismatch")
    if i > 1 then
        assert(resolveRank(m.xp - 1).rank == RANK_CONFIG.MILESTONES[i - 1].rank, "Rank boundary mismatch")
    end
end
local checkCurrent, checkNext = resolveRank(45000)
assert(checkCurrent.rank == 7 and checkCurrent.key == "CameraLeader")
assert(checkNext.rank == 8 and checkNext.key == "ToiletKing" and checkNext.xp == 60000)
assert(resolveRank(10000).key == "PlungerEnthusiest")
assert(resolveRank(20000).key == "ToiletFighter")
assert(resolveRank(150000).key == "ToiletBerserker")
assert(resolveRank(400000).key == "ToiletMaster")
assert(resolveRank(60000).rank == 8)
assert(resolveRank(100000).rank == 10)
assert(resolveRank(400000).rank == 15)
assert(formatComma(1000000) == "1,000,000")

local function child(root, name)
    return root and root:FindFirstChild(name)
end
local function path(root, ...)
    for _, name in ipairs({...}) do
        root = child(root, name)
        if not root then return nil end
    end
    return root
end
local function isGui(obj) return obj and obj:IsA("GuiObject") end
local function isImage(obj) return obj and (obj:IsA("ImageLabel") or obj:IsA("ImageButton")) end
local function isText(obj) return obj and (obj:IsA("TextLabel") or obj:IsA("TextButton")) end
local function normalize(s)
    return (s:lower():gsub("[^%w]", ""))
end
local function rankCard(list, milestone)
    if not list or milestone.key == "" then return nil end
    local direct = list:FindFirstChild(milestone.key)
    if direct then return direct end
    local key, name = normalize(milestone.key), normalize(milestone.name)
    for _, card in ipairs(list:GetChildren()) do
        local candidate = normalize(card.Name)
        if candidate == key or candidate == name then return card end
    end
    -- Handle the spelling present in different revisions of the GUI.
    if milestone.rank == 3 then
        local alias = list:FindFirstChild("PlungerEnthusiast") or list:FindFirstChild("PlungerEnthusiest")
        if alias then return alias end
    end
    -- Some cards have internal names that differ from their displayed title.
    for _, card in ipairs(list:GetChildren()) do
        for _, d in ipairs(card:GetDescendants()) do
            if isText(d) and normalize(d.Text) == name then return card end
        end
    end
    return nil
end
local function getEndlessRoot()
    return path(PlayerGui, "Lobby", "EndlessRanks", "RanksHolder", "RanksFrame")
end

local function syncRankUI(xp, cur, nxt)
    local ranksFrame = getEndlessRoot()
    if not ranksFrame then return "Waiting for rank UI" end
    local nextFrame = child(ranksFrame, "NextRank")
    local ranksList = child(ranksFrame, "RanksList")
    local seen = {}
    local found, unlockedCount = 0, 0

    -- Each numbered card unlocks only when its own XP threshold is reached.
    for _, m in ipairs(RANK_CONFIG.MILESTONES) do
        local card = rankCard(ranksList, m)
        if card and not seen[card] then
            seen[card] = true
            local rFrame = child(card, "RankFrame") or card
            local lock = child(rFrame, "Locked") or rFrame:FindFirstChild("Locked", true)
            local icon = child(rFrame, "RankIcon") or rFrame:FindFirstChild("RankIcon", true)
            local unlocked = m.rank <= cur.rank
            if m.rank > 0 then
                found = found + 1
                if unlocked then unlockedCount = unlockedCount + 1 end
            end
            local wasLocked = isGui(lock) and originalValue(lock, "Visible")
            if isGui(lock) then setVisual(lock, "Visible", not unlocked) end
            if isImage(icon) then
                local oldColor = originalValue(icon, "ImageColor3")
                local lockedColor = wasLocked and oldColor or LOCKED_COLOR
                if lockedColor == WHITE then lockedColor = LOCKED_COLOR end
                setVisual(icon, "ImageColor3", unlocked and WHITE or lockedColor)
            end
            if rFrame:IsA("CanvasGroup") then
                local oldTransparency = originalValue(rFrame, "GroupTransparency")
                local lockedTransparency = wasLocked and oldTransparency or 0.35
                setVisual(rFrame, "GroupTransparency", unlocked and 0 or lockedTransparency)
            end
        end
    end

    if nextFrame then
        local preview = nxt or cur -- At MAX keep the final rank icon.
        local xpLabel = path(nextFrame, "XPInfo", "YourXP", "XPBackground", "Title")
        local nextLabel = path(nextFrame, "XPInfo", "NextRankXP", "XPBackground", "Title")
        local nameLabel = child(nextFrame, "RankName")
        local icon = child(nextFrame, "RankIcon")
        if isText(xpLabel) then setVisual(xpLabel, "Text", formatComma(xp)) end
        if isText(nextLabel) then setVisual(nextLabel, "Text", nxt and formatComma(nxt.xp) or "MAX") end
        if isText(nameLabel) then setVisual(nameLabel, "Text", "Next Rank") end
        local srcCard = rankCard(ranksList, preview)
        local srcFrame = child(srcCard, "RankFrame") or srcCard
        local srcIcon = child(srcFrame, "RankIcon") or (srcFrame and srcFrame:FindFirstChild("RankIcon", true))
        -- Prefer the actual card image to avoid relying on outdated asset IDs.
        local image = isImage(srcIcon) and srcIcon.Image or ""
        if image == "" then image = preview.icon end
        if isImage(icon) then
            setVisual(icon, "Image", image)
            setVisual(icon, "ImageColor3", WHITE)
        end
        if isGui(srcFrame) and isGui(nextFrame) then
            setVisual(nextFrame, "BackgroundColor3", srcFrame.BackgroundColor3)
        end
        local srcGrad = srcCard and srcCard:FindFirstChildWhichIsA("UIGradient", true)
        local dstGrad = child(nextFrame, "RankGradient")
        if srcGrad and dstGrad and dstGrad:IsA("UIGradient") then
            setVisual(dstGrad, "Color", srcGrad.Color)
            setVisual(dstGrad, "Enabled", srcGrad.Enabled)
        end
    end
    return string.format("Cards %d/%d", unlockedCount, found)
end

-- Decorative preview slots: same cloning and visual restoration as the supplied script.
local slotGui, slot6, slot7, slotTemplate, padding
local origSlotGuiProps = {}
local padBase, padCreated

local function restorePadding()
    if padding and padding.Parent then
        if padCreated then padding:Destroy()
        elseif padBase then padding.PaddingRight = padBase end
    end
    padding, padBase, padCreated = nil, nil, nil
end
local function removeSlots()
    restorePadding()
    if slotGui and slotGui.Parent then slotGui:Destroy() end
    table.clear(origSlotGuiProps)
    slotGui, slot6, slot7, slotTemplate = nil, nil, nil, nil
end
local function recordSlotOrig(obj)
	origSlotGuiProps[obj] = {
		bgTrans = obj.BackgroundTransparency,
		bgCol = obj.BackgroundColor3,
		imgTrans = (obj:IsA("ImageLabel") or obj:IsA("ImageButton")) and obj.ImageTransparency or nil,
		imgCol = (obj:IsA("ImageLabel") or obj:IsA("ImageButton")) and obj.ImageColor3 or nil,
		vis = obj.Visible,
	}
end

local function sanitizeClonedSlot(clone)
	for _, d in ipairs(clone:GetDescendants()) do
		if d:IsA("LocalScript") or d:IsA("Script") or d:IsA("ModuleScript") then
			d:Destroy()
		elseif d:IsA("GuiObject") then
			recordSlotOrig(d)
			if d:IsA("TextLabel") or d:IsA("TextButton") then
				d.Visible = false
			elseif d:IsA("ImageLabel") or d:IsA("ImageButton") then
				local n = d.Name:lower()
				if n:find("icon", 1, true) or n:find("troop", 1, true) or n:find("lock", 1, true) then
					d.Visible = false
				end
			end
			if d:IsA("GuiButton") then d.Active = false end
		end
	end
	recordSlotOrig(clone)
end

local function cloneEmptySlot(parent, name, template)
	if template then
		local ok, cloned = pcall(function() return template:Clone() end)
		if ok and cloned and cloned:IsA("GuiObject") then
			cloned.Name = name
			sanitizeClonedSlot(cloned)
			cloned.Parent = parent
			cloned.Active = false
			cloned.Selectable = false
			return cloned
		end
	end
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundColor3 = Color3.fromRGB(92, 96, 106)
	f.BorderSizePixel = 0
	f.Parent = parent
	Instance.new("UICorner", f).CornerRadius = UDim.new(1, 0)
	sanitizeClonedSlot(f)
	return f
end

local function restoreSlotExact(slot)
	if not slot then return end
	for _, d in ipairs(slot:GetDescendants()) do
		if d:IsA("GuiObject") then
			local p = origSlotGuiProps[d]
			if p then
				d.BackgroundColor3 = p.bgCol
				d.BackgroundTransparency = p.bgTrans
				if (d:IsA("ImageLabel") or d:IsA("ImageButton")) and p.imgTrans ~= nil then
					d.ImageColor3 = p.imgCol or Color3.new(1, 1, 1)
					d.ImageTransparency = p.imgTrans
				end
				if d:IsA("TextLabel") or d:IsA("TextButton") then
					d.Visible = false
				elseif d:IsA("ImageLabel") or d:IsA("ImageButton") then
					local n = d.Name:lower()
					d.Visible = not (n:find("icon", 1, true) or n:find("troop", 1, true) or n:find("lock", 1, true))
				else
					d.Visible = p.vis
				end
			end
		end
	end
	local rootP = origSlotGuiProps[slot]
	if rootP then
		slot.BackgroundColor3 = rootP.bgCol
		slot.BackgroundTransparency = rootP.bgTrans
		if (slot:IsA("ImageLabel") or slot:IsA("ImageButton")) and rootP.imgTrans ~= nil then
			slot.ImageColor3 = rootP.imgCol or Color3.new(1, 1, 1)
			slot.ImageTransparency = rootP.imgTrans
		end
	end
end

local function applySlotUnlock(slot, unlocked)
	if not slot then return end
	if not unlocked then
		slot.Visible = false
		return
	end
	restoreSlotExact(slot)
	slot.Visible = true
end

local function visibleInTree(obj)
    while obj do
        if isGui(obj) and not obj.Visible then return false end
        if obj:IsA("ScreenGui") and not obj.Enabled then return false end
        obj = obj.Parent
    end
    return true
end
local function syncSlots(rank)
    local bb = path(PlayerGui, "MainFrames", "BottomBar")
    local troops = child(bb, "Troops")
    local t4, t5 = child(troops, "Troop4"), child(troops, "Troop5")
    local ref = isGui(t5) and t5 or nil
    local count = rank >= RANK_CONFIG.SLOT7_UNLOCK_RANK and 2 or (rank >= RANK_CONFIG.SLOT6_UNLOCK_RANK and 1 or 0)
    if count == 0 or not isGui(bb) or not ref then removeSlots(); return end
    if not visibleInTree(troops) or ref.AbsoluteSize.X <= 0 or ref.AbsoluteSize.Y <= 0 then
        if slotGui then slotGui.Enabled = false end
        restorePadding()
        return
    end

    if not slotGui or not slotGui.Parent or slotTemplate ~= ref or not slot6 or not slot7 or not slot6.Parent or not slot7.Parent then
        removeSlots()
        slotGui = Instance.new("ScreenGui")
        slotGui.Name = SLOT_GUI_NAME
        slotGui.ResetOnSpawn = false
        -- Match the uploaded script: slots are direct children of a ScreenGui.
        slotGui.IgnoreGuiInset = false
        local sourceGui = ref:FindFirstAncestorWhichIsA("ScreenGui")
        if sourceGui then slotGui.DisplayOrder = sourceGui.DisplayOrder + 1 end
        slot6 = cloneEmptySlot(slotGui, "Slot6", ref)
        slot7 = cloneEmptySlot(slotGui, "Slot7", ref)
        slotGui.Parent = PlayerGui
        slotTemplate = ref
    end
    slotGui.Enabled = true
    local size = ref.AbsoluteSize
    local step = 39
    if isGui(t4) and isGui(t5) then
        local dx = math.floor(t5.AbsolutePosition.X - t4.AbsolutePosition.X)
        if dx >= 24 then step = dx end
    end
    if not padding or padding.Parent ~= bb then
        restorePadding()
        padding = bb:FindFirstChildWhichIsA("UIPadding")
        padCreated = not padding
        if padCreated then
            padding = Instance.new("UIPadding")
            padding.Name = PAD_NAME
            padding.Parent = bb
        end
        padBase = padding.PaddingRight
    end
    local right = UDim.new(padBase.Scale, padBase.Offset + math.round(count * step))
    if padding.PaddingRight ~= right then padding.PaddingRight = right end

    -- Use the original template size and offset formula, including its AnchorPoint.
    local p = ref.AbsolutePosition
    slot6.Size = UDim2.fromOffset(math.floor(size.X), math.floor(size.Y))
    slot7.Size = slot6.Size
    slot6.Position = UDim2.fromOffset(math.floor(p.X + step), math.floor(p.Y))
    slot7.Position = UDim2.fromOffset(math.floor(p.X + step * 2), math.floor(p.Y))
    applySlotUnlock(slot6, count >= 1)
    applySlotUnlock(slot7, count >= 2)
end

local function applyXP(xp)
    local cur, nxt = resolveRank(xp)
    currentRank = cur.rank
    local cards = syncRankUI(xp, cur, nxt)
    syncSlots(cur.rank)
    return string.format("R%d %s | Next: %s\nS6:%s S7:%s | %s",
        cur.rank, cur.name, nxt and formatComma(nxt.xp) or "MAX",
        cur.rank >= RANK_CONFIG.SLOT6_UNLOCK_RANK and "ON" or "OFF",
        cur.rank >= RANK_CONFIG.SLOT7_UNLOCK_RANK and "ON" or "OFF", cards)
end

local function resetVisual()
    currentXP = nil
    currentRank = 0
    removeSlots()
    restoreAll()
end

-- GUI: Xp Edit Endless Mode
local parent = PlayerGui
if parent:FindFirstChild(GUI_NAME) then parent[GUI_NAME]:Destroy() end

local sg = Instance.new("ScreenGui")
sg.Name = GUI_NAME
sg.ResetOnSpawn = false
sg.Parent = parent

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(276, 178)
frame.Position = UDim2.new(0.5, -138, 0.5, -89)
frame.BackgroundColor3 = Color3.fromRGB(20, 23, 30)
frame.BorderSizePixel = 0
frame.Parent = sg
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

local bar = Instance.new("Frame")
bar.Size = UDim2.new(1, 0, 0, 26)
bar.BackgroundColor3 = Color3.fromRGB(32, 37, 48)
bar.BorderSizePixel = 0
bar.Active = true
bar.Parent = frame
Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 8)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -28, 1, 0)
title.Position = UDim2.fromOffset(8, 0)
title.BackgroundTransparency = 1
title.Text = "XP / Rank Visual Preview"
title.TextColor3 = Color3.new(1, 1, 1)
title.TextSize = 12
title.Font = Enum.Font.GothamBold
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = bar

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.fromOffset(20, 20)
closeBtn.Position = UDim2.new(1, -23, 0.5, -10)
closeBtn.BackgroundColor3 = Color3.fromRGB(160, 55, 55)
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.new(1, 1, 1)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.Parent = bar
closeBtn.Activated:Connect(function()
	sg:Destroy()
end)

local dragConnections = {}
do
    local start, origin, pointer
    bar.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            start, origin, pointer = i.Position, frame.Position, i
        end
    end)
    table.insert(dragConnections, UserInputService.InputChanged:Connect(function(i)
        if start and (i == pointer or (pointer.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseMovement)) then
            local d = i.Position - start
            frame.Position = origin + UDim2.fromOffset(d.X, d.Y)
        end
    end))
    table.insert(dragConnections, UserInputService.InputEnded:Connect(function(i)
        if i == pointer then start, origin, pointer = nil, nil, nil end
    end))
end

local yourXpLabel = Instance.new("TextLabel")
yourXpLabel.Size = UDim2.new(1, -16, 0, 22)
yourXpLabel.Position = UDim2.fromOffset(8, 32)
yourXpLabel.BackgroundTransparency = 1
yourXpLabel.Text = "Your xp: 0"
yourXpLabel.TextColor3 = Color3.fromRGB(140, 240, 175)
yourXpLabel.TextSize = 13
yourXpLabel.Font = Enum.Font.GothamBold
yourXpLabel.TextXAlignment = Enum.TextXAlignment.Left
yourXpLabel.Parent = frame

local xpInput = Instance.new("TextBox")
xpInput.Size = UDim2.new(1, -108, 0, 30)
xpInput.Position = UDim2.fromOffset(8, 58)
xpInput.BackgroundColor3 = Color3.fromRGB(30, 34, 44)
xpInput.TextColor3 = Color3.new(1, 1, 1)
xpInput.PlaceholderText = "Enter XP"
xpInput.Text = tostring(RANK_CONFIG.DEFAULT_XP)
xpInput.ClearTextOnFocus = false
xpInput.TextSize = 13
xpInput.Font = Enum.Font.GothamBold
xpInput.Parent = frame
Instance.new("UICorner", xpInput).CornerRadius = UDim.new(0, 6)

local nextRankBtn = Instance.new("TextButton")
nextRankBtn.Name = "NextRankButton"
nextRankBtn.Size = UDim2.fromOffset(84, 30)
nextRankBtn.Position = UDim2.new(1, -92, 0, 58)
nextRankBtn.BackgroundColor3 = Color3.fromRGB(54, 105, 190)
nextRankBtn.Text = "Next Rank"
nextRankBtn.TextColor3 = Color3.new(1, 1, 1)
nextRankBtn.TextSize = 12
nextRankBtn.Font = Enum.Font.GothamBold
nextRankBtn.Parent = frame
Instance.new("UICorner", nextRankBtn).CornerRadius = UDim.new(0, 6)

local applyBtn = Instance.new("TextButton")
applyBtn.Size = UDim2.new(0.72, -10, 0, 32)
applyBtn.Position = UDim2.fromOffset(8, 96)
applyBtn.BackgroundColor3 = Color3.fromRGB(46, 158, 92)
applyBtn.Text = "Apply"
applyBtn.TextColor3 = Color3.new(1, 1, 1)
applyBtn.TextSize = 13
applyBtn.Font = Enum.Font.GothamBold
applyBtn.Parent = frame
Instance.new("UICorner", applyBtn).CornerRadius = UDim.new(0, 6)

local resetBtn = Instance.new("TextButton")
resetBtn.Size = UDim2.new(0.28, -10, 0, 32)
resetBtn.Position = UDim2.new(0.72, 2, 0, 96)
resetBtn.BackgroundColor3 = Color3.fromRGB(68, 74, 88)
resetBtn.Text = "Reset"
resetBtn.TextColor3 = Color3.new(1, 1, 1)
resetBtn.TextSize = 12
resetBtn.Font = Enum.Font.GothamBold
resetBtn.Parent = frame
Instance.new("UICorner", resetBtn).CornerRadius = UDim.new(0, 6)

local statusLbl = Instance.new("TextLabel")
statusLbl.Size = UDim2.new(1, -16, 0, 36)
statusLbl.Position = UDim2.fromOffset(8, 134)
statusLbl.BackgroundTransparency = 1
statusLbl.Text = "BG: Rank"
statusLbl.TextColor3 = Color3.fromRGB(165, 178, 202)
statusLbl.TextSize = 11
statusLbl.TextWrapped = true
statusLbl.TextXAlignment = Enum.TextXAlignment.Left
statusLbl.TextYAlignment = Enum.TextYAlignment.Top
statusLbl.Parent = frame

-- One update loop, no per-property callbacks capturing stale XP values.
-- Re-read the UI tree at each refresh to handle delayed or recreated GUI elements.
local closed = false
local inputError = nil
local function refresh()
    if closed or currentXP == nil then return end
    local ok, result = pcall(applyXP, currentXP)
    local message = ok and result or ("UI sync error: " .. tostring(result))
    message = inputError or message
    if statusLbl.Text ~= message then statusLbl.Text = message end
end
local function setXPVisual(newXP)
    inputError = nil
    currentXP = math.clamp(math.floor(newXP), 0, RANK_CONFIG.MAX_XP)
    xpInput.Text = tostring(currentXP)
    yourXpLabel.Text = "Preview XP: " .. formatComma(currentXP)
    refresh()
end
local function applyInput()
    local n = parseXP(xpInput.Text)
    if not n then
        inputError = "Enter a valid non-negative whole number."
        statusLbl.Text = inputError
        return
    end
    setXPVisual(n)
end
nextRankBtn.Activated:Connect(function()
    -- Fill only; Apply is still required to update the preview.
    local baseXP = currentXP
    if baseXP == nil then baseXP = parseXP(xpInput.Text) end
    if baseXP == nil then
        inputError = "Enter valid XP first."
    else
        local required = nextRankXP(baseXP)
        if required == nil then
            inputError = "MAX rank reached; no next rank."
        else
            xpInput.Text = tostring(required)
            inputError = "Next XP: " .. formatComma(required) .. " | Press Apply"
        end
    end
    statusLbl.Text = inputError
end)
applyBtn.Activated:Connect(applyInput)
xpInput.FocusLost:Connect(function(enterPressed)
    if enterPressed then applyInput() end
end)
resetBtn.Activated:Connect(function()
    inputError = nil
    resetVisual()
    yourXpLabel.Text = "Preview XP: —"
    statusLbl.Text = "Restored original UI"
end)
local elapsed = 0
local heartbeat = RunService.Heartbeat:Connect(function(dt)
    if currentXP == nil or closed then return end
    elapsed = elapsed + dt
    if elapsed >= 0.20 then
        elapsed = 0
        refresh()
    end
end)
sg.Destroying:Connect(function()
    closed = true
    heartbeat:Disconnect()
    for _, connection in ipairs(dragConnections) do connection:Disconnect() end
    resetVisual()
end)
setXPVisual(RANK_CONFIG.DEFAULT_XP)
