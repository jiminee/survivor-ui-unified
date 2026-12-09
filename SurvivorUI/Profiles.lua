-- Survivor UI - Copyright (C) 2026 jiminee - GPL-3.0
-- Reborn development: jiminee.
-- Unified source: https://github.com/jiminee/survivor-ui-unified
-- Local, edition-specific configuration profiles.
--
-- Profiles reuse the portable settings package format internally. This keeps
-- the approved settings list, validation, and full-layout import behavior in
-- one place instead of maintaining a second settings catalog here.

if SurvivorUI_Standby then return end

local MAX_CUSTOM_PROFILES = 3
local MAX_PROFILE_NAME = 24

local function IsReborn()
	return type(AZS) == "table" and type(AZS.On) == "function"
end

local function EditionKey()
	return IsReborn() and "reborn" or "original"
end

local function Trim(value)
	return string.gsub(value or "", "^%s*(.-)%s*$", "%1")
end

local function NameKey(value)
	return string.lower(Trim(value))
end

local function ValidateName(name)
	if type(name) ~= "string" then
		return nil, "Enter a profile name."
	end

	name = Trim(name)
	if name == "" then
		return nil, "Enter a profile name."
	end
	if string.len(name) > MAX_PROFILE_NAME then
		return nil, "Profile names can contain up to 24 characters."
	end
	if string.find(name, "[%c]") then
		return nil, "Profile names cannot contain control characters."
	end

	return name
end

local function GetStore()
	SurvivorUIProfilesDB = type(SurvivorUIProfilesDB) == "table"
		and SurvivorUIProfilesDB or {}

	local edition = EditionKey()
	local store = SurvivorUIProfilesDB[edition]
	if type(store) ~= "table" then
		store = {
			profiles = {},
			active = "Default",
		}
		SurvivorUIProfilesDB[edition] = store
	end
	if type(store.profiles) ~= "table" then
		store.profiles = {}
	end

	-- Create Default once, on the first load of this edition's profile store.
	-- The snapshot includes the current approved settings and complete layout.
	local defaultProfile
	for index = 1, table.getn(store.profiles) do
		local profile = store.profiles[index]
		if type(profile) == "table" and profile.name == "Default" then
			defaultProfile = profile
			break
		end
	end

	if not defaultProfile then
		local package = SurvivorUI_ExportSettingsPackage()
		defaultProfile = {
			name = "Default",
			package = package,
		}
		table.insert(store.profiles, 1, defaultProfile)
	end

	local activeFound = false
	for index = 1, table.getn(store.profiles) do
		local profile = store.profiles[index]
		if type(profile) == "table" and profile.name == store.active then
			activeFound = true
			break
		end
	end
	if not activeFound then
		store.active = "Default"
	end

	return store
end

local function FindProfile(store, name)
	local wanted = NameKey(name)
	for index = 1, table.getn(store.profiles) do
		local profile = store.profiles[index]
		if type(profile) == "table" and type(profile.name) == "string"
			and NameKey(profile.name) == wanted then
			return profile, index
		end
	end
end

local function CustomCount(store)
	local count = 0
	for index = 1, table.getn(store.profiles) do
		local profile = store.profiles[index]
		if type(profile) == "table" and profile.name ~= "Default" then
			count = count + 1
		end
	end
	return count
end

local function CapturePackage()
	if type(SurvivorUI_ExportSettingsPackage) ~= "function" then
		return nil, "The settings export system is not available."
	end

	local ok, package = pcall(SurvivorUI_ExportSettingsPackage)
	if not ok then
		return nil, tostring(package)
	end
	if type(package) ~= "string" or package == "" then
		return nil, "The current settings could not be saved."
	end

	return package
end

local function ValidatePackage(package)
	if type(SurvivorUI_ValidateSettingsPackage) ~= "function" then
		return nil, "The settings import system is not available."
	end

	local ok, valid, message = pcall(
		SurvivorUI_ValidateSettingsPackage, package, true
	)
	if not ok then
		return nil, tostring(valid)
	end
	if not valid then
		return nil, tostring(message or "The profile contains invalid settings.")
	end

	return true
end

local function ApplyPackage(package)
	local valid, message = ValidatePackage(package)
	if not valid then
		return nil, message
	end

	local ok, applied, detail = pcall(
		SurvivorUI_ImportSettingsPackage, package, true
	)
	if not ok then
		return nil, tostring(applied)
	end
	if not applied then
		return nil, tostring(detail or "The profile could not be loaded.")
	end

	return true
end

-- Return a safe, UI-friendly list without exposing mutable SavedVariables.
function SurvivorUI_GetProfiles()
	local store = GetStore()
	local result = {}

	for index = 1, table.getn(store.profiles) do
		local profile = store.profiles[index]
		if type(profile) == "table" and type(profile.name) == "string" then
			table.insert(result, {
				name = profile.name,
				active = profile.name == store.active,
				isDefault = profile.name == "Default",
			})
		end
	end

	return result
end

function SurvivorUI_GetActiveProfile()
	return GetStore().active
end

function SurvivorUI_CreateProfile(name)
	local store = GetStore()
	local validName, message = ValidateName(name)
	if not validName then return nil, message end

	if NameKey(validName) == "default" or FindProfile(store, validName) then
		return nil, "A profile with that name already exists."
	end
	if CustomCount(store) >= MAX_CUSTOM_PROFILES then
		return nil, "You already have the maximum of three custom profiles."
	end

	local package, captureError = CapturePackage()
	if not package then return nil, captureError end

	table.insert(store.profiles, {
		name = validName,
		package = package,
	})
	return true
end

function SurvivorUI_LoadProfile(name)
	local store = GetStore()
	local profile = FindProfile(store, name)
	if not profile then return nil, "That profile could not be found." end

	local applied, message = ApplyPackage(profile.package)
	if not applied then return nil, message end

	store.active = profile.name
	return true
end

function SurvivorUI_UpdateProfile(name)
	local store = GetStore()
	local profile = FindProfile(store, name)
	if not profile then return nil, "That profile could not be found." end

	local package, captureError = CapturePackage()
	if not package then return nil, captureError end

	profile.package = package
	return true
end

function SurvivorUI_DuplicateProfile(sourceName, newName)
	local store = GetStore()
	local source = FindProfile(store, sourceName)
	if not source then return nil, "That profile could not be found." end

	local validName, message = ValidateName(newName)
	if not validName then return nil, message end
	if NameKey(validName) == "default" or FindProfile(store, validName) then
		return nil, "A profile with that name already exists."
	end
	if CustomCount(store) >= MAX_CUSTOM_PROFILES then
		return nil, "You already have the maximum of three custom profiles."
	end

	local valid, validationError = ValidatePackage(source.package)
	if not valid then return nil, validationError end

	table.insert(store.profiles, {
		name = validName,
		package = source.package,
	})
	return true
end

function SurvivorUI_RenameProfile(oldName, newName)
	local store = GetStore()
	local profile = FindProfile(store, oldName)
	if not profile then return nil, "That profile could not be found." end
	if profile.name == "Default" then
		return nil, "The Default profile cannot be renamed."
	end

	local validName, message = ValidateName(newName)
	if not validName then return nil, message end
	if NameKey(validName) == "default" or FindProfile(store, validName) then
		return nil, "A profile with that name already exists."
	end

	local wasActive = store.active == profile.name
	profile.name = validName
	if wasActive then store.active = validName end
	return true
end

function SurvivorUI_DeleteProfile(name)
	local store = GetStore()
	local profile, index = FindProfile(store, name)
	if not profile then return nil, "That profile could not be found." end
	if profile.name == "Default" then
		return nil, "The Default profile cannot be deleted."
	end

	-- If the active profile is deleted, restore Default before removing it.
	-- This keeps the currently applied settings consistent with the active name.
	if store.active == profile.name then
		local defaultProfile = FindProfile(store, "Default")
		if not defaultProfile then
			return nil, "The Default profile could not be found."
		end

		local applied, message = ApplyPackage(defaultProfile.package)
		if not applied then return nil, message end
		store.active = "Default"
	end

	table.remove(store.profiles, index)
	return true
end

-- Initialize this edition's profile store after ImportExport.lua has loaded.
GetStore()
