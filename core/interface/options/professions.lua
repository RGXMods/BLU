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

-- The per-profession table: [profession] = { profession_skillup,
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
			if BLU.SyncDefaultCues then BLU:SyncDefaultCues() end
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
	-- shared rows; each learned profession gets two override rows. Unset
	-- overrides inherit the Global sound and volume.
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
		for eventIndex, event in ipairs(PROFESSION_EVENTS) do
			BLU.CreateSoundDropdown(page, event.key, event.label, -(eventIndex - 1) * stride,
				nil, nil, OverrideAccessors(profession, event.key))
		end
	end
end
