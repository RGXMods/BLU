--=====================================================================================
-- BLU - interface/options/professions.lua
-- Profession skill-up and recipe-learned sound options: two Global rows plus
-- per-profession overrides that fall back to them when unset.
--=====================================================================================

local addonName = ...
local BLU = _G["BLU"]

local PROFESSION_EVENTS = {
	{ key = "profession_skillup", label = "Skill-Up Sound" },
	{ key = "recipe_learned", label = "New Recipe Sound" },
}

local SOUND_CHANNELS = { "Master", "SFX", "Music", "Ambience" }

local function LearnedProfessions()
	local names = {}
	if type(GetProfessions) ~= "function" or type(GetProfessionInfo) ~= "function" then
		return names
	end
	local seen = {}
	-- Profession slots fill left to right, so trailing nils simply end the
	-- list and the array constructor keeps a contiguous index range.
	for _, index in ipairs({ GetProfessions() }) do
		local name = GetProfessionInfo(index)
		if type(name) == "string" and name ~= "" and not seen[name] then
			seen[name] = true
			names[#names + 1] = name
		end
	end
	table.sort(names)
	return names
end

-- The per-profession table: [profession] = { channel, profession_skillup,
-- recipe_learned }. Only set fields are stored; everything else resolves to
-- the Global rows at playback time (BLU.GetProfessionSoundOverride).
local function ProfessionTable(profession)
	local db = BLU.db
	if not db then return nil end
	if type(db.professionOverrides) ~= "table" then db.professionOverrides = {} end
	local byEvent = db.professionOverrides[profession]
	if type(byEvent) ~= "table" then
		byEvent = {}
		db.professionOverrides[profession] = byEvent
	end
	return byEvent
end

local function PruneProfessionTable(profession)
	local db = BLU.db
	if not db or type(db.professionOverrides) ~= "table" then return end
	local byEvent = db.professionOverrides[profession]
	if type(byEvent) ~= "table" then return end
	for _, event in ipairs(PROFESSION_EVENTS) do
		local entry = byEvent[event.key]
		if type(entry) == "table" and next(entry) == nil then
			byEvent[event.key] = nil
		end
	end
	if next(byEvent) == nil then
		db.professionOverrides[profession] = nil
	end
end

-- Override-row storage for BLU.CreateSoundDropdown: reads return nil when
-- unset (inherit the Global row); setSound(nil) clears the stored override.
local function OverrideAccessors(profession, eventKey)
	return {
		getSound = function()
			local db = BLU.db
			local byEvent = db and type(db.professionOverrides) == "table" and db.professionOverrides[profession] or nil
			local entry = type(byEvent) == "table" and byEvent[eventKey] or nil
			return type(entry) == "table" and entry.sound or nil
		end,
		setSound = function(value)
			local byEvent = ProfessionTable(profession)
			if not byEvent then return end
			local entry = byEvent[eventKey]
			if type(entry) ~= "table" then
				entry = {}
				byEvent[eventKey] = entry
			end
			if value == nil then entry.sound = nil else entry.sound = value end
			PruneProfessionTable(profession)
		end,
		getVolume = function()
			local db = BLU.db
			local byEvent = db and type(db.professionOverrides) == "table" and db.professionOverrides[profession] or nil
			local entry = type(byEvent) == "table" and byEvent[eventKey] or nil
			local override = type(entry) == "table" and entry.volume or nil
			if override then return override end
			-- Unset inherits the Global row's volume.
			return (db and db.soundVolumes and db.soundVolumes[eventKey]) or "medium"
		end,
		setVolume = function(value)
			local byEvent = ProfessionTable(profession)
			if not byEvent then return end
			local entry = byEvent[eventKey]
			if type(entry) ~= "table" then
				entry = {}
				byEvent[eventKey] = entry
			end
			entry.volume = value
		end,
	}
end

local function CurrentChannelOverride(profession)
	local db = BLU.db
	local byEvent = db and type(db.professionOverrides) == "table" and db.professionOverrides[profession] or nil
	if type(byEvent) == "table" and type(byEvent.channel) == "string" and byEvent.channel ~= "" then
		return byEvent.channel
	end
	return nil
end

-- Channel selector for one profession, styled as the same 68px row card as
-- every other sound row: title on top, full-width dropdown below.
local function CreateChannelOverrideControl(parent, profession)
	local row = CreateFrame("Frame", nil, parent, "BackdropTemplate")
	row:SetHeight(68)
	BLU.Modules.design:ApplyBackdrop(row, "Solid", {0.08, 0.11, 0.15, 0.92}, {0.14, 0.20, 0.28, 1})

	local rowLabel = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	rowLabel:SetPoint("TOPLEFT", 10, -6)
	rowLabel:SetPoint("TOPRIGHT", row, "TOPRIGHT", -10, -6)
	rowLabel:SetJustifyH("LEFT")
	rowLabel:SetTextColor(BLU.TextColor("primary"))
	rowLabel:SetText("Profession Sound Channel")

	local control = CreateFrame("Button", nil, row, "BackdropTemplate")
	control:SetHeight(22)
	control:SetPoint("TOPLEFT", row, "TOPLEFT", 10, -28)
	control:SetPoint("TOPRIGHT", row, "TOPRIGHT", -10, -28)
	BLU.Modules.design:ApplyBackdrop(control, "Button", {0.10, 0.14, 0.19, 0.96}, {0.14, 0.20, 0.28, 1})
	control:RegisterForClicks("LeftButtonUp")

	local label = control:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	label:SetPoint("LEFT", 8, 0)
	label:SetPoint("RIGHT", -18, 0)
	label:SetJustifyH("LEFT")
	label:SetTextColor(BLU.Color("text", 0.84, 0.84, 0.84, 1))

	local arrow = control:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	arrow:SetPoint("RIGHT", -6, 0)
	arrow:SetText("v")
	arrow:SetTextColor(BLU.Color("text", 0.70, 0.78, 0.86, 1))

	local menu = CreateFrame("Frame", nil, row, "UIDropDownMenuTemplate")
	UIDropDownMenu_SetWidth(menu, 140)
	menu:SetAlpha(0)
	menu:SetScale(0.01)

	local function refresh()
		local current = CurrentChannelOverride(profession)
		label:SetText(current or "Use Global")
	end

	local function onInitialize()
		local entries = { { text = "Use Global", value = nil } }
		for _, channelName in ipairs(SOUND_CHANNELS) do
			entries[#entries + 1] = { text = channelName, value = channelName }
		end
		local current = CurrentChannelOverride(profession)
		for _, info in ipairs(entries) do
			local dInfo = UIDropDownMenu_CreateInfo()
			dInfo.text = info.text
			dInfo.value = info.value
			dInfo.func = function()
				local byEvent = ProfessionTable(profession)
				if byEvent then
					byEvent.channel = info.value
					if info.value == nil then
						PruneProfessionTable(profession)
					end
				end
				refresh()
				CloseDropDownMenus()
			end
			dInfo.checked = current == info.value
			UIDropDownMenu_AddButton(dInfo, 1)
		end
	end

	local RGX = _G.RGXFramework
	if RGX and type(RGX.SafeUIDropDownMenu_Initialize) == "function" then
		RGX:SafeUIDropDownMenu_Initialize(menu, onInitialize)
	else
		UIDropDownMenu_Initialize(menu, onInitialize)
	end

	control:SetScript("OnClick", function(self)
		if RGX and type(RGX.SafeToggleDropDownMenu) == "function" then
			RGX:SafeToggleDropDownMenu(1, nil, menu, self, 0, 0)
		else
			ToggleDropDownMenu(1, nil, menu, self, 0, 0)
		end
	end)
	control:SetScript("OnEnter", function(self)
		self:SetBackdropBorderColor(unpack(BLU.Modules.design.Colors.Primary))
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText("Profession Sound Channel", 1, 1, 1)
		GameTooltip:AddLine("Play this profession's sounds through a specific channel. 'Use Global' follows the Global profession settings.", 0.82, 0.82, 0.82, true)
		GameTooltip:Show()
	end)
	control:SetScript("OnLeave", function(self)
		self:SetBackdropBorderColor(BLU.Color("border", 0.14, 0.20, 0.28, 1))
		GameTooltip:Hide()
	end)

	refresh()
	return row
end

function BLU.CreateProfessionPanel(panel)
	BLU:PrintDebug("[Options/Profession] Creating profession sound panel")
	local content = CreateFrame("Frame", nil, panel)
	content:SetPoint("TOPLEFT", 10, -10)
	content:SetPoint("BOTTOMRIGHT", -10, 10)

	local contentBg = content:CreateTexture(nil, "BACKGROUND")
	contentBg:SetAllPoints()
	contentBg:SetColorTexture(BLU.Color("fill", 0.04, 0.06, 0.08, 0.35))

	if not BLU.db then
		local unavailable = content:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		unavailable:SetPoint("TOPLEFT", 0, -12)
		unavailable:SetText("|cffff6666Database not ready. Reopen this tab in a moment.|r")
		content:SetHeight(60)
		return
	end

	BLU.CreatePageHeader(content, {
		title = "Profession Sounds",
		icon = "Interface\\Icons\\Trade_Blacksmithing",
		module = "profession",
		description = "Skill-up and new recipe sounds",
	})

	local spacing = BLU.Modules.design.OptionsLayout
	local stride = spacing.soundRowHeight + spacing.gap

	if not BLU.CreateSoundDropdown then
		BLU:PrintError("[Options/Profession] BLU.CreateSoundDropdown unavailable")
		return
	end

	-- Same one-row sub-page bar as Reputation and Combat. Global holds the two
	-- shared rows; each learned profession gets its own channel and two
	-- override rows. Unset overrides inherit the Global selection, volume and
	-- channel (resolved by BLU.GetProfessionSoundOverride at playback).
	local professions = LearnedProfessions()
	local labels = { "Global" }
	for _, profession in ipairs(professions) do
		labels[#labels + 1] = profession
	end

	if not BLU.CreateSoundSubpages then
		BLU:PrintError("[Options/Profession] BLU.CreateSoundSubpages unavailable")
		return
	end
	local pager = BLU.CreateSoundSubpages(content, labels, math.max(4, #labels))
	if not pager or not pager.frames or not pager.frames[1] then
		BLU:PrintError("[Options/Profession] sub-page frames unavailable")
		return
	end

	local globalPage = pager.frames[1]
	BLU.CreateSoundDropdown(globalPage, "profession_skillup", "Profession Skill-Up Sound", 0, nil)
	BLU.CreateSoundDropdown(globalPage, "recipe_learned", "New Recipe Learned Sound", -stride, nil)

	for index, profession in ipairs(professions) do
		local page = pager.frames[index + 1]
		if page then
			local channelRow = CreateChannelOverrideControl(page, profession)
			channelRow:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
			channelRow:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, 0)

			for eventIndex, event in ipairs(PROFESSION_EVENTS) do
				local host = CreateFrame("Frame", nil, page)
				local top = -(eventIndex * stride)
				host:SetPoint("TOPLEFT", page, "TOPLEFT", 0, top)
				host:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, top)
				host:SetHeight(spacing.soundRowHeight)
				BLU.CreateSoundDropdown(host, event.key, event.label, 0, nil, nil, OverrideAccessors(profession, event.key))
			end
		end
	end
end
