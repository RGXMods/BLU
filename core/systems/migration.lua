--=====================================================================================
-- BLU | Per-flavor settings adoption
-- One canonical database name (BLUDB) now serves Retail, Forever and Classic.
-- Each flavor catalog names the legacy SavedVariables global it may adopt from.
-- Legacy profiles are copied under a client-suffixed name, so they appear next
-- to whatever the player already uses without replacing or selecting them.
-- Profile adoption is one-way and runs once. Custom sounds are the exception:
-- they keep growing, so they are reconciled on every login.
--=====================================================================================

local addonName = ...
local BLU = _G["BLU"]
local Migration = {}
BLU.Modules = BLU.Modules or {}
BLU.Modules["migration"] = Migration

-- 2: legacy profiles are imported as "<name> - <Client>" instead of replacing
-- names in the canonical store. A 9.0.x run that adopted under the original
-- names is already complete and is not duplicated; a 9.0.x run that skipped
-- because the canonical store had data is retried under the new names.
local MIGRATION_VERSION = 2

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

-- The client suffix is part of the imported profile name, so the picker shows
-- where a preserved profile came from. The catalog owns the player-visible
-- name; the known globals keep older catalogs working unchanged.
local KNOWN_SUFFIXES = { BLUForeverDB = "Forever", BLUClassicDB = "Classic" }
local function legacySuffix(sourceName)
	local configured = BLU.Catalog and BLU.Catalog.legacyProfileSuffix
	if type(configured) == "string" and configured ~= "" then
		return configured
	end
	if KNOWN_SUFFIXES[sourceName] then
		return KNOWN_SUFFIXES[sourceName]
	end
	local derived = sourceName:gsub("^BLU", ""):gsub("DB$", "")
	if derived ~= "" and derived ~= sourceName then
		return derived
	end
	return "Legacy"
end

local function suffixedProfileName(name, suffix)
	local tail = " - " .. suffix
	if name:sub(-#tail) == tail then
		return name
	end
	return name .. tail
end

-- A preserved profile never overwrites an existing one. The numeric suffix is
-- reserved for a genuine clash (for example a second copy of the old store).
local function uniqueProfileName(profiles, desired)
	local candidate = desired
	local index = 2
	while profiles[candidate] ~= nil do
		candidate = desired .. " " .. index
		index = index + 1
	end
	return candidate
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

-- A 9.1 import records which canonical name each legacy profile became. Sound
-- reconciliation follows that map so a preserved profile keeps receiving its
-- own later sounds instead of leaking them into the player's active profile.
local function preservedProfileName(raw, globalName, legacyName)
	local sources = type(raw.migration) == "table" and raw.migration.sources
	local entry = type(sources) == "table" and sources[globalName]
	local map = type(entry) == "table" and entry.profiles
	if type(map) == "table" and type(map[legacyName]) == "string" then
		return map[legacyName]
	end
	return legacyName
end

-- Copy every legacy profile into the canonical store under a client-suffixed
-- name. Nothing is replaced and the active profile is never changed: a player
-- who customised BLU before the old SavedVariables became readable keeps that
-- setup and simply finds the preserved copies next to it. The legacy table is
-- only read. Returns the source name, imported names and their source map.
function Migration:Adopt(sourceName, legacy, raw)
	local keyMap = BLU.Catalog and BLU.Catalog.legacyKeyMap
	local transform = BLU.Catalog and BLU.Catalog.legacyProfileTransform
	local suffix = legacySuffix(sourceName)
	local imported, profileMap, staged = {}, {}, {}

	raw.profiles = type(raw.profiles) == "table" and raw.profiles or {}

	for name, profile in pairs(legacy.profiles) do
		if type(name) == "string" and type(profile) == "table" then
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
			copy.migratedName = name
			copy.migrationVersion = MIGRATION_VERSION
			self:UpgradeCollectionsProfile(copy)
			self:UpgradeCombatPagesProfile(copy)
			staged[#staged + 1] = {
				source = name,
				desired = suffixedProfileName(name, suffix),
				copy = copy,
			}
		end
	end

	if #staged == 0 then return nil end
	table.sort(staged, function(left, right) return left.source < right.source end)
	for _, row in ipairs(staged) do
		local target = uniqueProfileName(raw.profiles, row.desired)
		raw.profiles[target] = row.copy
		profileMap[row.source] = target
		imported[#imported + 1] = target
	end

	-- Global and character settings are filled only where the canonical store
	-- has no value, so this never overwrites a newer setting.
	raw.global = type(raw.global) == "table" and raw.global or {}
	raw.char = type(raw.char) == "table" and raw.char or {}
	mergeMissing(raw.global, legacy.global)
	mergeMissing(raw.char, legacy.char)

	return sourceName, imported, profileMap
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
			for legacyName, legacyProfile in pairs(legacy.profiles) do
				if type(legacyName) == "string" and type(legacyProfile) == "table" then
					local canonicalName = preservedProfileName(raw, globalName, legacyName)
					if type(canonicalProfiles[canonicalName]) == "table" then
						reconcileProfile(globalName, legacyProfile, canonicalName,
							globalName .. "|" .. legacyName)
					end
				end
			end
		end
	end

	if imported > 0 then
		BLU:PrintDebug("[Migration] Imported " .. tostring(imported)
			.. " custom sound(s) from your previous BLU settings.")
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
	local previousVersion = previous and (tonumber(previous.version) or 0) or 0
	-- 9.0.x adopted profiles under their original names when the canonical
	-- store was empty. Those profiles are already present, so a migration that
	-- recorded a source is complete; one that recorded a skip is retried under
	-- the new names.
	local adoptionComplete = previousVersion >= MIGRATION_VERSION
		or (previousVersion == 1 and type(previous.source) == "string")

	if adoptionComplete then
		if previousVersion == 1 then
			previous.version = MIGRATION_VERSION
			previous.profileImport = "already adopted under original names"
		end
		BLU:PrintDebug("[Migration] Settings adoption already recorded")
	else
		local legacyNames = (BLU.Catalog and BLU.Catalog.legacySavedVariables) or {}
		local sources, imported, labels = {}, 0, {}
		for _, globalName in ipairs(legacyNames) do
			local legacy = _G[globalName]
			if hasLegacyProfiles(legacy) then
				local sourceName, names, profileMap = self:Adopt(globalName, legacy, raw)
				if sourceName then
					sources[sourceName] = {
						at = time and time() or nil,
						imported = names,
						profiles = profileMap,
					}
					imported = imported + #names
					for _, label in ipairs(names) do labels[#labels + 1] = label end
				end
			end
		end

		if imported > 0 then
			local state = previous or {}
			state.version = MIGRATION_VERSION
			state.at = time and time() or nil
			state.skipped = nil
			state.source = nil
			state.sources = type(state.sources) == "table" and state.sources or {}
			for sourceName, entry in pairs(sources) do
				local existing = type(state.sources[sourceName]) == "table" and state.sources[sourceName] or {}
				existing.imported = entry.imported
				existing.profiles = entry.profiles
				existing.importedAt = entry.at
				state.sources[sourceName] = existing
			end
			raw.migration = state

			-- Preserved profiles predate the shared schema; fill missing keys and
			-- let every profile observer refresh against the imported values.
			local defaults = BLU.Modules.config and BLU.Modules.config.defaults
			if db.RegisterDefaults and defaults and defaults.profile then
				pcall(function() db:RegisterDefaults(defaults.profile) end)
			end

			local summary = table.concat(labels, ", ")
			if #labels > 6 then
				summary = table.concat(labels, ", ", 1, 4) .. ", and " .. tostring(#labels - 4) .. " more"
			end
			-- Preservation is deliberately silent for the player: the imported
			-- profiles are visible in the picker, and a chat announcement at
			-- login reads as an error. Debug mode keeps the migration trace.
			BLU:PrintDebug("[Migration] Imported " .. tostring(imported)
				.. " profile(s) from your previous BLU settings: " .. summary
				.. ". The active profile was not changed; the legacy table is untouched.")
		else
			-- Leave the store unmarked: a later login with the legacy SavedVariables
			-- global declared can import the preserved profiles then.
			BLU:PrintDebug("[Migration] No legacy settings to adopt")
		end
	end

	-- Custom sounds are reconciled even when profile adoption is already marked,
	-- so sounds registered in the old table after a first import are not lost.
	self:ReconcileLegacySounds(raw)
end

return Migration
