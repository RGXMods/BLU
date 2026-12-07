--=====================================================================================
-- BLU | Per-flavor settings adoption
-- One canonical database name (BLUDB) now serves Retail, Forever and Classic.
-- Each flavor catalog names the legacy SavedVariables global it may adopt from.
-- Profile adoption is one-way, runs once, and never overwrites a profile the
-- canonical database already holds. Custom sounds are the exception: they keep
-- growing, so they are reconciled on every login (see ReconcileLegacySounds).
--=====================================================================================

local addonName = ...
local BLU = _G["BLU"]
local Migration = {}
BLU.Modules = BLU.Modules or {}
BLU.Modules["migration"] = Migration

local MIGRATION_VERSION = 1

-- Custom sounds are user data that keeps growing after a profile has been
-- adopted once. The legacy globals are therefore reconciled on every login:
-- a new file registered in the old table is copied, an already-seen identity
-- is never resurrected after the player removes it from the canonical profile.
local KNOWN_LEGACY_SOUND_GLOBALS = { "BLUForeverDB", "BLUClassicDB" }

-- Appearance keeps its original category key and all selection/volume/channel
-- values. Its new Collections toggle must not enable a formerly muted Loot
-- sound. Fold in the old off state once, then let Collections stand alone.
function Migration:UpgradeCollectionsProfile(profile)
	if not (BLU.Catalog and BLU.Catalog.target == "forever")
		or type(profile) ~= "table" or profile.bluCollectionsMigration == 1 then
		return
	end
	profile.modules = type(profile.modules) == "table" and profile.modules or {}
	if profile.modules.loot == false then profile.modules.collectibles = false end
	profile.bluCollectionsMigration = 1
end

-- Moving Encounters/Music to their own tabs splits enable ownership, never
-- trigger IDs or sound/volume storage. Both inherit the old Combat value once
-- per profile; subsequent changes to any toggle are independent and idempotent.
function Migration:UpgradeCombatPagesProfile(profile)
	if not (BLU.Catalog and BLU.Catalog.target == "forever")
		or type(profile) ~= "table" or profile.bluCombatPagesMigration == 1 then
		return
	end
	profile.modules = type(profile.modules) == "table" and profile.modules or {}
	local inherited = profile.modules.combat ~= false
	if profile.modules.encounter == nil then profile.modules.encounter = inherited end
	if profile.modules.music == nil then profile.modules.music = inherited end
	profile.bluCombatPagesMigration = 1
end

function Migration:UpgradeCombatPagesProfiles(raw)
	for _, profile in pairs(raw.profiles or {}) do
		self:UpgradeCombatPagesProfile(profile)
	end
end

function Migration:UpgradeCollectionsProfiles(raw)
	for _, profile in pairs(raw.profiles or {}) do
		self:UpgradeCollectionsProfile(profile)
	end
end

local function deepCopy(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, entry in pairs(value) do
		copy[deepCopy(key)] = deepCopy(entry)
	end
	return copy
end

-- The framework fills the protected Default profile with defaults on creation,
-- so an empty table is not proof of a fresh install. A profile counts as user
-- data once it has been saved or a second profile exists.
local function hasUserData(raw)
	local profiles = type(raw.profiles) == "table" and raw.profiles or {}
	for name, profile in pairs(profiles) do
		if name ~= "Default" then
			return true
		end
		if type(profile) == "table" and (profile.lastSaved ~= nil or profile.migratedFrom ~= nil) then
			return true
		end
	end
	return false
end

local function hasLegacyProfiles(legacy)
	return type(legacy) == "table"
		and type(legacy.profiles) == "table"
		and next(legacy.profiles) ~= nil
end

-- Catalogs may rename legacy keys whose meaning changed with the shared schema.
-- Values are copied through untouched because sound names already match.
local function applyKeyMap(profile, keyMap)
	if type(keyMap) ~= "table" then
		return profile
	end
	for oldKey, newKey in pairs(keyMap) do
		if type(oldKey) == "string" and type(newKey) == "string" and profile[oldKey] ~= nil then
			if profile[newKey] == nil then
				profile[newKey] = profile[oldKey]
			end
			profile[oldKey] = nil
		end
	end
	return profile
end

local function mergeMissing(target, source)
	if type(target) ~= "table" or type(source) ~= "table" then
		return
	end
	for key, value in pairs(source) do
		if target[key] == nil then
			target[key] = deepCopy(value)
		elseif type(target[key]) == "table" and type(value) == "table" then
			mergeMissing(target[key], value)
		end
	end
end

local function legacySoundPath(entry)
	local path = type(entry) == "table" and (entry.file or entry.path) or entry
	if type(path) ~= "string" or path == "" then
		return nil
	end
	return path:gsub("/", "\\"):lower()
end

local function ensureSoundList(profile)
	if type(profile.userCustomSounds) ~= "table" then
		profile.userCustomSounds = {}
	end
	return profile.userCustomSounds
end

-- Copy the legacy profile store into the canonical one. Returns the source
-- name and imported profile names, or nil when nothing was adopted.
function Migration:Adopt(sourceName, legacy, raw)
	local keyMap = BLU.Catalog and BLU.Catalog.legacyKeyMap
	local transform = BLU.Catalog and BLU.Catalog.legacyProfileTransform
	local imported = {}
	local staged = {}
	local freshCanonical = not hasUserData(raw)

	for name, profile in pairs(legacy.profiles) do
		-- EnsureDefault creates a protected Default profile before migration.
		-- On a fresh canonical store it is only generated defaults, not user
		-- data, so the legacy Default profile must replace it rather than be
		-- mistaken for a collision. All other existing profiles stay protected.
		local replaceFreshDefault = name == "Default" and freshCanonical
		if type(name) == "string" and type(profile) == "table"
			and (raw.profiles[name] == nil or replaceFreshDefault) then
			local copy = applyKeyMap(deepCopy(profile), keyMap)
			if type(transform) == "function" then
				-- Transform every profile before committing any of them. A bad
				-- legacy value cannot leave a half-migrated canonical store.
				local ok, result = pcall(transform, copy)
				if not ok or type(result) ~= "table" then
					error("Legacy profile transform failed for " .. tostring(name)
						.. ": " .. tostring(result), 0)
				end
				copy = result
			end
			copy.migratedFrom = sourceName
			copy.migrationVersion = MIGRATION_VERSION
			self:UpgradeCollectionsProfile(copy)
			self:UpgradeCombatPagesProfile(copy)
			staged[name] = copy
			imported[#imported + 1] = name
		end
	end

	if #imported == 0 then return nil end
	for name, copy in pairs(staged) do raw.profiles[name] = copy end

	local active = legacy.activeProfile
	if type(active) == "string" and raw.profiles[active] ~= nil then
		raw.activeProfile = active
	end

	raw.global = type(raw.global) == "table" and raw.global or {}
	raw.char = type(raw.char) == "table" and raw.char or {}
	mergeMissing(raw.global, legacy.global)
	mergeMissing(raw.char, legacy.char)

	table.sort(imported)
	return sourceName, imported
end

-- Copy custom sounds that appeared in a legacy table after the one-time profile
-- adoption. Runs on every login so a file added in the old addon still arrives,
-- while a marker stops a removed sound from coming back. Only profiles the
-- canonical database already owns are touched: creation stays one-shot.
function Migration:ReconcileLegacySounds(raw)
	local state = type(raw.migration) == "table" and raw.migration or nil
	local canonicalProfiles = raw.profiles
	local imported = 0
	local touched = false

	local function sourceState(name)
		if not state then
			state = { version = MIGRATION_VERSION, at = time and time() or nil }
			raw.migration = state
		end
		if type(state.sources) ~= "table" then
			state.sources = {}
		end
		local entry = state.sources[name]
		if type(entry) ~= "table" then
			entry = {}
			state.sources[name] = entry
		end
		if type(entry.sounds) ~= "table" then
			entry.sounds = {}
		end
		entry.at = time and time() or entry.at
		return entry
	end

	local function reconcileProfile(globalName, legacyProfile, canonicalName, markerPrefix)
		local canonical = canonicalProfiles[canonicalName]
		if type(canonical) ~= "table" or type(legacyProfile.userCustomSounds) ~= "table" then
			return
		end

		local entry = sourceState(globalName)
		local target = ensureSoundList(canonical)
		local present = {}
		for _, sound in ipairs(target) do
			local key = legacySoundPath(sound)
			if key then present[key] = true end
		end

		for _, sound in ipairs(legacyProfile.userCustomSounds) do
			local key = legacySoundPath(sound)
			if key then
				local marker = markerPrefix .. "|" .. key
				if not entry.sounds[marker] then
					entry.sounds[marker] = true
					touched = true
					if not present[key] then
						target[#target + 1] = deepCopy(sound)
						present[key] = true
						imported = imported + 1
					end
				end
			end
		end
	end

	local names = {}
	local seen = {}
	local function addName(name)
		if type(name) == "string" and not seen[name] then
			seen[name] = true
			names[#names + 1] = name
		end
	end
	for _, name in ipairs((BLU.Catalog and BLU.Catalog.legacySavedVariables) or {}) do
		addName(name)
	end
	for _, name in ipairs(KNOWN_LEGACY_SOUND_GLOBALS) do
		addName(name)
	end

	for _, globalName in ipairs(names) do
		local legacy = _G[globalName]
		if hasLegacyProfiles(legacy) then
			local activeCanonical = raw.activeProfile or "Default"
			for legacyName, legacyProfile in pairs(legacy.profiles) do
				if type(legacyName) == "string" and type(legacyProfile) == "table" then
					if type(canonicalProfiles[legacyName]) == "table" then
						reconcileProfile(globalName, legacyProfile, legacyName, globalName .. "|" .. legacyName)
					elseif legacyName == legacy.activeProfile
						and type(canonicalProfiles[activeCanonical]) == "table" then
						-- The legacy active profile was renamed or never imported
						-- because the canonical store already had user data. Its
						-- sounds still belong to the player's active profile.
						reconcileProfile(globalName, legacyProfile, activeCanonical,
							globalName .. "|active|" .. activeCanonical)
					end
				end
			end
		end
	end

	if imported > 0 then
		BLU:Print("Imported " .. tostring(imported) .. " custom sound(s) from your previous BLU settings.")
	end
	return imported, touched
end

function Migration:Init()
	local db = BLU.db
	local raw = db and db._raw
	if type(raw) ~= "table" then
		BLU:PrintDebug("[Migration] No canonical database yet; nothing to adopt")
		return
	end

	raw.profiles = type(raw.profiles) == "table" and raw.profiles or {}
	self:UpgradeCollectionsProfiles(raw)
	self:UpgradeCombatPagesProfiles(raw)
	local previous = type(raw.migration) == "table" and raw.migration or nil
	local adoptionComplete = previous and (previous.version or 0) >= MIGRATION_VERSION

	if adoptionComplete then
		BLU:PrintDebug("[Migration] Settings adoption already recorded")
	elseif hasUserData(raw) then
		raw.migration = {
			version = MIGRATION_VERSION,
			skipped = "canonical database already has user data",
			at = time and time() or nil,
		}
		BLU:PrintDebug("[Migration] Canonical settings already present; legacy adoption skipped")
	else
		local legacyNames = (BLU.Catalog and BLU.Catalog.legacySavedVariables) or {}
		local adoptedSource
		for _, globalName in ipairs(legacyNames) do
			local legacy = _G[globalName]
			if hasLegacyProfiles(legacy) then
				adoptedSource = select(1, self:Adopt(globalName, legacy, raw))
				if adoptedSource then
					break
				end
			end
		end

		if adoptedSource then
			raw.migration = {
				version = MIGRATION_VERSION,
				source = adoptedSource,
				at = time and time() or nil,
			}

			-- Newly adopted profiles predate the shared schema; fill missing keys and
			-- let every profile observer refresh against the imported values.
			local defaults = BLU.Modules.config and BLU.Modules.config.defaults
			if db.RegisterDefaults and defaults and defaults.profile then
				pcall(function() db:RegisterDefaults(defaults.profile) end)
			end

			BLU:Print("Imported settings from " .. tostring(adoptedSource) ..
				". The old SavedVariables file is untouched; it can be removed after a reload.")
		else
			-- Leave the store unmarked: a later login with the legacy SavedVariables
			-- global declared can adopt before this database has user data.
			BLU:PrintDebug("[Migration] No legacy settings to adopt")
		end
	end

	-- Custom sounds are reconciled even when profile adoption is already marked,
	-- so sounds registered in the old table after a first import are not lost.
	self:ReconcileLegacySounds(raw)
end

return Migration
