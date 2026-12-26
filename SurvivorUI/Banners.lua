-- Survivor UI - Copyright (C) 2026 jiminee - GPL-3.0
-- Reborn development: jiminee.
-- Unified source: https://github.com/jiminee/survivor-ui-unified
-- SurvivorUI - Custom banners.
--
-- Game banner events (including guardian deaths) come from
-- AZS_RegisterBannerHandler(). Original-game Guardian arrivals are detected
-- separately from AZSLAIRS updates; Reborn arrivals use native "lair" events.
--
-- Saved settings:
--   customBanners       true to replace the game's banners
--   bannersHold         seconds to show a banner (2..15, default 6)
--   bannersLayout       "center" or "stack"
--   bannersTextSize     text-size step (-4..8; default 0)
--   bannersUseGlobalFont true to use Global font (default); false for local font
--   bannersFont         selected font path when using a local banner font
--   bannersBoss         false to hide boss banners
--   bannersGuardian     false to hide guardian arrival/death banners
--   bannersAchievement false to hide achievement/unlock banners
--   bannersLoot         false to hide loot/cache/rune banners
--   bannersParty        false to hide party banners
--   bannersReborn*      independent Reborn category switches (false hides)

if SurvivorUI_Standby then return end

-- Return the addon's saved settings table, creating it if needed.
local function DB()
	SurvivorUIDB = SurvivorUIDB or {}
	return SurvivorUIDB
end

local handlerRegistered = false
-- Cache error text is remembered briefly so only its matching native red
-- error line can be removed after the custom banner has taken responsibility.
local cacheErrorWindow = 2.0
local pendingCacheErrors = {}
local nativeErrorHookInstalled = false
local lairStates = {}
local lairStateReady = false
-- Remember each active Reborn Guardian by its lair number.
local rebornGuardianLairs = {}
-- Hold Reborn arrivals until AZS_LAIRS contains the new Guardian's name.
local pendingRebornArrivals = {}
-- Hold Reborn defeats until the defeated Guardian's lair becomes empty.
local pendingRebornDefeats = {}
local RebornGuardianName
local frames = {}
local frameSerial = 0
-- Hold native error messages briefly so cache callbacks have time to identify duplicates.
local nativeErrorQueue = {}
local nativeErrorQueueDelay = 0.25

-- Write useful handler-registration errors to the player's chat window.
local function BannerLog(message)
	if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
		DEFAULT_CHAT_FRAME:AddMessage("|cffff6666Survivor UI:|r " .. tostring(message))
	end
end

-- Remember only cache text that the custom renderer is actually going to show.
-- The short expiry prevents a later, unrelated error with identical wording
-- from being swallowed after the cache interaction has finished.
local function RememberCacheError(message)
	local now = GetTime()
	local entry = pendingCacheErrors[message]
	if not entry or (now - entry.time) > cacheErrorWindow then
		entry = { time = now, count = 0 }
		pendingCacheErrors[message] = entry
	end
	entry.time = now
	entry.count = entry.count + 1
end

-- Consume one matching cache event; all other error text passes through.
local function ConsumeCacheError(message)
	local entry = pendingCacheErrors[message]
	if not entry then return false end

	local now = GetTime()
	if (now - entry.time) > cacheErrorWindow or entry.count < 1 then
		pendingCacheErrors[message] = nil
		return false
	end

	entry.count = entry.count - 1
	if entry.count <= 0 then
		pendingCacheErrors[message] = nil
	end

	return true
end

-- UIErrorsFrame is the separate red-text path seen with cache purchase errors.
-- Wrap its AddMessage method rather than hiding the whole frame, so ordinary
-- combat warnings and unrelated game errors remain visible.
local originalUIErrorsAddMessage = nil

-- Create a lightweight frame that processes delayed native error messages.
local nativeErrorQueueFrame = CreateFrame("Frame")

-- Display queued messages in their original order after the cache callback
-- has had time to identify duplicates.
local function ProcessNativeErrorQueue()
	local now = GetTime()

	-- Process the oldest message first to preserve the game's message order.
	while table.getn(nativeErrorQueue) > 0 do
		local entry = nativeErrorQueue[1]

		-- Stop when the oldest message has not waited long enough yet.
		if now - entry.queuedAt < nativeErrorQueueDelay then
			break
		end

		-- If custom banners were disabled while waiting, restore native behavior.
		if DB().customBanners ~= true then
			originalUIErrorsAddMessage(
				entry.frame,
				entry.message,
				entry.r,
				entry.g,
				entry.b,
				entry.id,
				entry.holdTime
			)
		-- Otherwise suppress only an exact cache message claimed by our banner.
		elseif not (type(entry.message) == "string"
			and ConsumeCacheError(entry.message)) then

			-- Replay unrelated messages with their original arguments.
			originalUIErrorsAddMessage(
				entry.frame,
				entry.message,
				entry.r,
				entry.g,
				entry.b,
				entry.id,
				entry.holdTime
			)
		end

		-- Remove the message after it has been processed.
		table.remove(nativeErrorQueue, 1)
	end

	-- Stop updating when there are no messages left to process.
	if table.getn(nativeErrorQueue) == 0 then
		nativeErrorQueueFrame:SetScript("OnUpdate", nil)
	end
end

-- Install a narrow filter for the native red cache error notifications.
local function InstallNativeErrorFilter()
	if nativeErrorHookInstalled then return true end

	if not UIErrorsFrame or type(UIErrorsFrame.AddMessage) ~= "function" then
		return false
	end

	-- Preserve the original method so unrelated errors can still be displayed.
	originalUIErrorsAddMessage = UIErrorsFrame.AddMessage

	-- Queue native messages briefly instead of displaying them immediately.
	UIErrorsFrame.AddMessage = function(frame, message, r, g, b, id, holdTime)
		-- Leave native behavior unchanged when custom banners are disabled.
		if DB().customBanners ~= true then
			return originalUIErrorsAddMessage(
				frame, message, r, g, b, id, holdTime
			)
		end

		-- Save the complete message so it can be replayed if it is not a cache duplicate.
		table.insert(nativeErrorQueue, {
			frame = frame,
			message = message,
			r = r,
			g = g,
			b = b,
			id = id,
			holdTime = holdTime,
			queuedAt = GetTime()
		})

		-- Start processing while messages are waiting.
		nativeErrorQueueFrame:SetScript("OnUpdate", function()
			ProcessNativeErrorQueue()
		end)
	end

	nativeErrorHookInstalled = true
	return true
end

-- Check whether the custom banner replacement is switched on.
local function Enabled()
	return DB().customBanners == true
end

-- Keep Reborn categories and saved settings independent from original-game settings.
local rebornKinds = {
	elite = "bannersRebornElite",
	lair = "bannersRebornGuardian",
	guardian = "bannersRebornGuardian",
	boss = "bannersRebornBoss",
	bossdead = "bannersRebornBoss",
	adds = "bannersRebornBoss",
	eggs = "bannersRebornBoss",
	sweep = "bannersRebornBoss",
	rift = "bannersRebornRift",
	curse = "bannersRebornCurse",
	bomb = "bannersRebornGameplay",
	perch = "bannersRebornGameplay",
	objective = "bannersRebornGameplay",
	tether = "bannersRebornGameplay",
	wave = "bannersRebornGameplay",
	ring = "bannersRebornGameplay",
	orb = "bannersRebornGameplay",
	magnet = "bannersRebornRunes",
	rune = "bannersRebornRunes",
	zone = "bannersRebornRunUpdates",
	victory = "bannersRebornRunUpdates",
	endless = "bannersRebornRunUpdates",
	affix = "bannersRebornRunUpdates",
	dead = "bannersRebornRunUpdates",
	event = "bannersRebornRunEvents",
	widen = "bannersRebornRunEvents",
	down = "bannersRebornParty",
	revive = "bannersRebornParty",
}

-- Gameplay includes actionable mechanics and hazard instructions, not ordinary
-- run announcements. Known examples: bomb, perch, tether, wave, ring, Twilight
-- Vortex (boss) and Frostfall (objective). Twilight Vortex is from Dragon Soul;
-- Frostfall is from the Lich King in Icecrown Citadel.
local function IsRebornGameplayBanner(banner)
	if not SurvivorUI_IsReborn() or type(banner) ~= "table" then
		return false
	end
	return banner.kind == "bomb"
		or banner.kind == "perch"
		or banner.kind == "objective"
		or banner.kind == "tether"
		or banner.kind == "wave"
		or banner.kind == "ring"
		or banner.kind == "orb"
		or (banner.kind == "boss" and banner.name == "Twilight Vortex")
end

-- Unknown Reborn kinds belong to Other, which is enabled by default.
local function RebornSetting(banner)
	-- Reborn game-update notices are mandatory system messages, not a user category.
	if SurvivorUI_IsReborn() and type(banner) == "table" and banner.kind == "update" then
		return nil
	end
	if IsRebornGameplayBanner(banner) then
		return "bannersRebornGameplay"
	end
	local kind = type(banner) == "table" and banner.kind or banner
	return rebornKinds[kind] or "bannersRebornOther"
end

-- Read and clamp the configured banner display duration.
local function HoldTime()
	local value = tonumber(DB().bannersHold) or 6
	if value < 2 then value = 2 end
	if value > 15 then value = 15 end
	return value
end

-- Check whether the active game's own saved settings allow this category.
local function Allowed(banner)
	-- Reborn update notices must always display; do not add a category toggle.
	if SurvivorUI_IsReborn() and type(banner) == "table" and banner.kind == "update" then
		return true
	end
	-- Reborn has a separate category set; never reuse original-game settings.
	if SurvivorUI_IsReborn() then
		return DB()[RebornSetting(banner)] ~= false
	end

	-- Original banners retain their existing kind-based category mapping.
	local kind = type(banner) == "table" and banner.kind or banner
	local setting = nil
	if kind == "boss" or kind == "finalboss" or kind == "bossdown" then
		setting = "bannersBoss"
	elseif kind == "guardian" or kind == "guardianArrival" then
		setting = "bannersGuardian"
	elseif kind == "achievement" or kind == "unlocked" then
		setting = "bannersAchievement"
	elseif kind == "magnet" or kind == "cache" or kind == "rune" then
		setting = "bannersLoot"
	elseif kind == "downed" or kind == "frienddown" or kind == "revived" then
		setting = "bannersParty"
	else
		return true
	end
	return DB()[setting] ~= false
end

-- Choose a readable text color for the banner category.
local function BannerColor(kind, bossStyle, gameplayBanner)
	-- Gameplay instruction banners use the warm-rose category color.
	if gameplayBanner then
		return 1, 0.360784, 0.541176
	end
	-- The game marks any banner it considers large/red with banner.boss.
	-- Respect that flag even when the event kind is something like "cache".
	if bossStyle == true or kind == "boss" or kind == "finalboss" or kind == "bossdown"
		or kind == "bossdead" or kind == "adds" or kind == "eggs" then
		-- Keep boss banners red in both Original and Reborn.
		return 1, 0.25, 0.18
	elseif kind == "guardian" or kind == "guardianArrival" or kind == "lair" then
		-- Use a slightly brighter azure blue to keep Guardian banners visible in varied scenes.
		return 0.333333, 0.8, 1
	elseif kind == "downed" or kind == "frienddown" or kind == "revived"
		or kind == "down" or kind == "revive" then
		-- Use pink for party-related banners in both games.
		return 1, 0.458824, 0.717647
	elseif kind == "rift" then
		-- Match the established achievement green so Rift banners stand out in darker scenes.
		return 0.35, 1, 0.55
	elseif kind == "curse" then
		-- Use a brighter, saturated orange that remains distinct from pale-gold defaults.
		return 0.941176, 0.541176, 0.141176
	elseif kind == "achievement" or kind == "unlocked" or kind == "victory" then
		-- Preserve the existing green for achievements and victories.
		return 0.35, 1, 0.55
	end

	-- All remaining categories retain the existing pale-gold default.
	return 1, 0.9, 0.55
end

-- Resolve a saved font preference through the addon's language-aware helpers.
-- FontFor handles languages with a dedicated fallback; FontList also catches
-- an older saved choice that is no longer offered in the current language.
function SurvivorUI_BannerFontFor(preferred)
	local resolved = SurvivorUI_FontFor and SurvivorUI_FontFor(preferred) or preferred
	local list = SurvivorUI_FontList and SurvivorUI_FontList(true)

	if list then
		local defaultPath = SurvivorUI_DefaultFont and SurvivorUI_DefaultFont()
			or SurvivorUI_DEFAULT_FONT or SurvivorUI_FONT
		local allowed = false

		-- The first list entry is the addon's language-aware default face.
		if resolved and defaultPath
			and string.lower(resolved) == string.lower(defaultPath) then
			allowed = true
		end

		-- Every other listed path is known to write the active game language.
		local index
		for index = 1, table.getn(list) do
			local path = list[index].path
			if path and resolved and string.lower(path) == string.lower(resolved) then
				allowed = true
				break
			end
		end

		if not allowed then
			-- Prefer a language-approved face over a stale saved font path.
			for index = 1, table.getn(list) do
				if list[index].path then
					return list[index].path
				end
			end
			return (SurvivorUI_FontFor and SurvivorUI_FontFor(nil))
				or defaultPath or SurvivorUI_FONT or "Fonts\\FRIZQT__.TTF"
		end
	end

	-- Keep a fallback for older addon versions without the font-list helper.
	return resolved or (SurvivorUI_FontFor and SurvivorUI_FontFor(nil))
		or SurvivorUI_FONT or SurvivorUI_DEFAULT_FONT or "Fonts\\FRIZQT__.TTF"
end

-- Resolve the selected Global or local font only when a banner is displayed.
-- This leaves the saved preference untouched when a language needs a fallback.
local function BannerFontPath()
	local db = DB()
	local preferred

	if db.bannersUseGlobalFont ~= false then
		preferred = SurvivorUI_GlobalFont and SurvivorUI_GlobalFont()
	else
		-- A local banner font takes priority; otherwise follow the Global face.
		preferred = db.bannersFont or (SurvivorUI_GlobalFont and SurvivorUI_GlobalFont())
	end

	return SurvivorUI_BannerFontFor(preferred)
end

-- Banner phrases use the addon's shared language dictionaries in Locale_zh.lua
-- and Locale_ru.lua, rather than keeping a second set of translations here.
-- Read SurvivorUI_WORDS directly so banners can translate as soon as the client
-- language is known, even before zone-based helpers are ready.
function SurvivorUI_BannerText(template, ...)
	local language = SurvivorUI_Language and SurvivorUI_Language()
	local words = language and SurvivorUI_WORDS and SurvivorUI_WORDS[language]
	local translated = words and words[template]
	local text = translated or template or ""
	local values = arg

	-- Keep numbered placeholders compatible with the shared locale dictionaries.
	return (string.gsub(text, "{(%d)}", function(index)
		local value = values[tonumber(index)]
		return value ~= nil and tostring(value) or ""
	end))
end

-- Read the saved text-size step, keeping the same range as other text controls.
local function BannerTextSizeStep()
	local value = tonumber(DB().bannersTextSize) or 0
	value = math.floor(value + 0.5)	-- Keep saved values on whole-point steps.
	if value < -4 then value = -4 end
	if value > 8 then value = 8 end
	return value
end

-- Apply the selected size while preserving the game's banner font and outline.
local function ApplyBannerTextSize(frame)
	if not frame or not frame.label or not frame.baseFont then
		return
	end
	-- Re-resolve the path each time, so the current Global font is respected.
	frame.baseFont = BannerFontPath()
	local size = math.max(6, frame.baseFontSize + BannerTextSizeStep())
	frame.label:SetFont(frame.baseFont, size, frame.baseFontFlags)
end

-- Create one reusable on-screen banner frame.
local function MakeBanner(index)
	local frameName = "SurvivorUIBannerFrame" .. tostring(index)
	local frame = CreateFrame("Frame", frameName, UIParent)
	frame:SetWidth(620)
	frame:SetHeight(48)
	frame:SetFrameStrata("HIGH")
	frame:Hide()

	-- Reborn update notices get a compact, translucent panel behind the text.
	-- Use a solid-color texture so the panel does not depend on an external asset.
	-- Its dimensions are fitted to the rendered text in ShowBanner().
	local background = frame:CreateTexture(nil, "ARTWORK")
	background:SetTexture(1, 1, 1, 1)
	background:SetVertexColor(0.015, 0.02, 0.035, 0.55)
	background:Hide()
	frame.updateBackground = background

	local label = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	label:SetPoint("CENTER", frame, "CENTER", 0, 0)
	label:SetWidth(600)
	label:SetHeight(42)
	label:SetJustifyH("CENTER")
	label:SetJustifyV("MIDDLE")	-- Keep the banner text centered vertically and horizontally.
	frame.label = label
	-- Save the template's original font settings as the slider's baseline.
	frame.baseFont, frame.baseFontSize, frame.baseFontFlags = label:GetFont()
	if not frame.baseFont then
		frame.baseFont = SurvivorUI_FONT or "Fonts\\FRIZQT__.TTF"
		frame.baseFontSize = 16
		frame.baseFontFlags = "OUTLINE"
	end
	frame.baseFontSize = tonumber(frame.baseFontSize) or 16
	ApplyBannerTextSize(frame)
	frame.remaining = 0
	frame.born = 0

	-- Keep the frame at its normal HIGH strata; do not force it above game screens.
	frame:SetScript("OnUpdate", function()
		local elapsed = arg1 or 0
		if frame.remaining > 0 then
			frame.remaining = frame.remaining - elapsed
			if frame.remaining <= 0 then
				frame.remaining = 0
				frame:Hide()
			end
		end
	end)

	frames[index] = frame
	return frame
end

-- Reuse an existing banner frame or create it on demand.
local function GetFrame(index)
	if not frames[index] then
		return MakeBanner(index)
	end
	return frames[index]
end

-- Position a banner according to the selected layout.
local function LayoutFrame(frame, index)
	frame:ClearAllPoints()
	local layout = DB().bannersLayout or "center"
	if layout == "stack" then
		frame:SetPoint("CENTER", UIParent, "CENTER", 0, 270 - ((index - 1) * 26))
	else
		frame:SetPoint("CENTER", UIParent, "CENTER", 0, 270)
	end
end

-- Choose a free frame, or recycle the oldest stacked banner.
local function ChooseFrame()
	local layout = DB().bannersLayout or "center"
	if layout ~= "stack" then
		return GetFrame(1), 1
	end

	local i
	for i = 1, 4 do
		local frame = GetFrame(i)
		if not frame:IsShown() then
			return frame, i
		end
	end

	local oldestIndex = 1
	local oldestBorn = frames[1].born or 0
	for i = 2, 4 do
		if (frames[i].born or 0) < oldestBorn then
			oldestBorn = frames[i].born or 0
			oldestIndex = i
		end
	end
	return GetFrame(oldestIndex), oldestIndex
end

-- Filter and display a banner received from a real game event.
local function ShowBanner(banner)
	if type(banner) ~= "table" then return end

	-- Update Guardian tracking even when custom banners are disabled.
	local trackedGuardianName = RebornGuardianName and RebornGuardianName(banner)

	-- Restore the saved Guardian name to Reborn defeat events when it is
	-- already available; otherwise the delayed lookup below will supply it.
	if SurvivorUI_IsReborn() and banner.kind == "guardian" and trackedGuardianName then
		banner.name = trackedGuardianName
	end

	-- Reborn can send the arrival event before its lair table is updated.
	-- Hold unnamed arrivals so the polling cycle can resolve them later.
	if SurvivorUI_IsReborn() and banner.kind == "lair" and not trackedGuardianName then
		table.insert(pendingRebornArrivals, { born = GetTime() })
		return
	end

	-- Reborn can also send a defeat event before the lair changes to empty.
	-- Keep the event pending rather than displaying an incorrect fallback name.
	if SurvivorUI_IsReborn() and banner.kind == "guardian"
		and (not banner.name or banner.name == "") and not trackedGuardianName then
		table.insert(pendingRebornDefeats, { born = GetTime() })
		return
	end

	if not Enabled() then return end
	if not Allowed(banner) then return end

	local message = banner.text
	if not message or message == "" then
		message = banner.name or tostring(banner.kind or "Banner")
	end

	-- Use one concise sentence for Guardian arrivals and defeats in both games.
	-- Original arrivals use guardianArrival; Reborn arrivals use the native lair kind.
	if banner.kind == "guardianArrival" or banner.kind == "lair"
		or banner.kind == "guardian" then
		-- Start with the name supplied directly by the banner.
		-- Prefer the name resolved from Reborn's lair tracking table.
		local guardianName = trackedGuardianName or banner.name

		-- Use a readable fallback if neither source supplied a name.
		if not guardianName or guardianName == "" or guardianName == false then
			guardianName = "Guardian"
		end

		-- Ensure the localization formatter receives a string.
		guardianName = tostring(guardianName)

		-- Use the same concise wording for both games.
		if banner.kind == "guardian" then
			message = SurvivorUI_BannerText("{1} defeated!", guardianName)
		else
			message = SurvivorUI_BannerText("{1} has appeared!", guardianName)
		end
	end

	if not message or message == "" then
		return
	end

	-- The cache callback and red UI error use the same localized string.
	-- Remember it only when this custom banner will really be displayed.
	if banner.kind == "cache" then
		RememberCacheError(message)
	end

	local frame, index = ChooseFrame()
	-- Refresh the font and size before reusing a frame for this new message.
	ApplyBannerTextSize(frame)
	local isUpdateNotice = SurvivorUI_IsReborn() and banner.kind == "update"
	if frame.updateBackground then
		if isUpdateNotice then
			frame.updateBackground:Show()
		else
			frame.updateBackground:Hide()
		end
	end
	local r, g, b = BannerColor(banner.kind, banner.boss,
		IsRebornGameplayBanner(banner))
	if isUpdateNotice then
		-- Use a stronger amber so update notices are distinct from pale-gold Other banners.
		r, g, b = 1, 0.72, 0.28
	end
	frame.label:SetText(message)
	frame.label:SetTextColor(r, g, b)

	-- Keep the update panel close to this message's actual rendered bounds.
	-- A few pixels of padding separate the panel from the glyphs without
	-- making adjacent banners appear to share the same background.
	if isUpdateNotice and frame.updateBackground then
		local textWidth = frame.label:GetStringWidth() or 0
		local textHeight = frame.label:GetStringHeight() or 0
		local maxWidth = frame.label:GetWidth() or 600
		if textWidth <= 0 then textWidth = maxWidth end
		if textHeight <= 0 then textHeight = 16 end
		textWidth = math.min(textWidth, maxWidth)

		frame.updateBackground:ClearAllPoints()
		frame.updateBackground:SetPoint("CENTER", frame.label, "CENTER", 0, 0)
		frame.updateBackground:SetWidth(textWidth + 8)
		frame.updateBackground:SetHeight(textHeight + 4)
	end

	LayoutFrame(frame, index)
	frame.remaining = HoldTime()
	frame.born = GetTime()
	frame:Show()
end

-- Keep the game's original HUD preference so disabling custom banners does
-- not accidentally turn on a HUD the player had already hidden.
-- Synchronize the game's built-in banner HUD with the custom-banner setting.
function SurvivorUI_BannersRefresh()
	-- Refresh the font and size on every frame that has already been created.
	local index
	local visibleFrames = {}
	for index = 1, 4 do
		local frame = frames[index]
		if frame then
			ApplyBannerTextSize(frame)
			if frame:IsShown() then
				table.insert(visibleFrames, frame)
			end
		end
	end

	-- Reflow banners immediately when the player changes Center/Stack layout.
	-- Center is a single-banner layout, so keep the newest visible message and
	-- hide older stacked messages rather than placing several on top of each other.
	if (DB().bannersLayout or "center") == "center" then
		local newestFrame = nil
		local newestBorn = -1
		for index = 1, table.getn(visibleFrames) do
			local frame = visibleFrames[index]
			local born = frame.born or 0
			if born >= newestBorn then
				newestBorn = born
				newestFrame = frame
			end
		end

		for index = 1, table.getn(visibleFrames) do
			local frame = visibleFrames[index]
			if frame == newestFrame then
				LayoutFrame(frame, 1)
			else
				frame:Hide()
				frame.remaining = 0
			end
		end
	else
		-- Keep surviving stack entries compact, in their original age order.
		-- This avoids empty gaps when an earlier banner has already expired.
		table.sort(visibleFrames, function(a, b)
			return (a.born or 0) < (b.born or 0)
		end)
		for index = 1, table.getn(visibleFrames) do
			LayoutFrame(visibleFrames[index], index)
		end
	end

	-- Font changes are independent of the game's HUD visibility API.
	if not AZS_SetHudShown or not AZS_IsHudShown then
		return
	end

	if Enabled() then
		if not DB().hidGameBanners then
			DB().gameBannersWereShown = AZS_IsHudShown("banners")
			-- Keep the Modules page's "The game's" tick in step with the
			-- native preference after custom banners are switched back off.
			if SurvivorUI_IsReborn and SurvivorUI_IsReborn() then
				-- Reborn's native Show Banners preference is stored by the game
				-- as its banners setting, accessed through AZS_IsHudShown.
				DB().noGameBannersReborn = not DB().gameBannersWereShown
			else
				DB().noGameBanners = not DB().gameBannersWereShown
			end
			DB().hidGameBanners = true
		end
		AZS_SetHudShown("banners", false)
	else
		if DB().hidGameBanners then
			local wasShown = DB().gameBannersWereShown
			if wasShown == nil then wasShown = true end
			AZS_SetHudShown("banners", wasShown)
			DB().hidGameBanners = nil
			DB().gameBannersWereShown = nil
		end
	end
end

-- Read current lair data from the documented API or global table.
local function ReadLairs()
	if AZS_GetLairs then
		return AZS_GetLairs()
	end
	return AZS_LAIRS
end

-- Count lairs using the legacy-compatible table API.
local function LairCount(lairs)
	if type(lairs) ~= "table" then return 0 end
	if table.getn then return table.getn(lairs) end
	return 0
end

-- Track Guardian names by lair and resolve native Reborn events safely.
RebornGuardianName = function(banner)
	if type(banner) ~= "table" or not SurvivorUI_IsReborn()
		or (banner.kind ~= "lair" and banner.kind ~= "guardian") then
		return nil
	end

	local lairs = ReadLairs()
	if type(lairs) ~= "table" then return nil end

	-- Collect every lair that could match this event before choosing a name.
	local matches = {}
	local i
	for i = 1, LairCount(lairs) do
		local lair = lairs[i]
		if type(lair) == "table" then
			local key = lair.index or i

			-- On arrival, record occupied lairs and identify newly recorded Guardians.
			if banner.kind == "lair" and lair.state ~= "empty"
				and lair.name and lair.name ~= "" then
				local previousName = rebornGuardianLairs[key]

				if not previousName or previousName ~= lair.name then
					table.insert(matches, { name = lair.name })
				end

				rebornGuardianLairs[key] = lair.name

			-- On defeat, find lairs that were tracked but are now empty.
			elseif banner.kind == "guardian" then
				local isEmpty = lair.state == "empty" or lair.active == false
				if isEmpty and rebornGuardianLairs[key] then
					table.insert(matches, {
						key = key,
						name = rebornGuardianLairs[key]
					})
				elseif not isEmpty and lair.name and lair.name ~= "" then
					-- Keep other occupied lairs synchronized during defeat events.
					rebornGuardianLairs[key] = lair.name
				end
			end
		end
	end

	-- An arrival name is reliable only when exactly one new lair was found.
	if banner.kind == "lair" then
		if table.getn(matches) == 1 then return matches[1].name end
		return nil
	end

	-- A defeat name is reliable only when exactly one tracked lair became empty.
	if table.getn(matches) == 1 then
		rebornGuardianLairs[matches[1].key] = nil
		return matches[1].name
	end

	-- Leave multiple emptied entries tracked; assigning one would be ambiguous.
	return nil
end

-- Record current lair states without announcing existing Guardians.
local function SeedLairStates()
	local lairs = ReadLairs()
	if type(lairs) ~= "table" then
		return false
	end

	-- Start with a clean Guardian table for this run.
	lairStates = {}
	rebornGuardianLairs = {}
	pendingRebornArrivals = {}
	pendingRebornDefeats = {}

	local count = LairCount(lairs)
	local i
	for i = 1, count do
		local lair = lairs[i]
		if type(lair) == "table" then
			local key = lair.index or i
			lairStates[key] = lair.state

			-- Preserve any Guardians already occupying lairs when tracking starts.
			if SurvivorUI_IsReborn() and lair.state ~= "empty" and lair.name and lair.name ~= "" then
				rebornGuardianLairs[key] = lair.name
			end
		end
	end
	lairStateReady = true
	return true
end

-- Display an arrival banner for a newly occupied lair.
local function GuardianArrived(lair)
	local name = lair.name
	if not name or name == "" then
		name = "Guardian"
	end

	-- Keep the actual Guardian name; ShowBanner applies the shared wording.
	ShowBanner({
		kind = "guardianArrival",
		name = name,
		text = SurvivorUI_BannerText("{1} has appeared!", name)
	})
end

-- Compare current lair states with the previous snapshot.
local function CheckLairs()
	-- Reborn sends a native "lair" banner for guardian arrivals. Do not infer
	-- a second arrival from polling the same lair state table.
	if SurvivorUI_IsReborn() then return end

	local phase = AZS_GetPhase and AZS_GetPhase() or (AZS_RUN and AZS_RUN.ph)
	if phase ~= "playing" then
		if lairStateReady then
			lairStates = {}
			lairStateReady = false
		end
		return
	end

	local lairs = ReadLairs()
	if type(lairs) ~= "table" then
		return
	end

	-- The first snapshot is a baseline, not a spawn event.
	if not lairStateReady then
		SeedLairStates()
		return
	end

	local count = LairCount(lairs)
	local i
	for i = 1, count do
		local lair = lairs[i]
		if type(lair) == "table" then
			local key = lair.index or i
			local previous = lairStates[key]
			local current = lair.state

			-- This transition indicates a fresh Guardian spawn in the lair.
			if previous == "empty" and current == "asleep" then
				GuardianArrived(lair)
			end

			lairStates[key] = current
		end
	end
end

-- Retry pending Reborn arrivals after the lair table has time to update.
local function ProcessPendingRebornArrivals()
	if not SurvivorUI_IsReborn() or table.getn(pendingRebornArrivals) == 0 then
		return
	end

	-- Process the oldest pending arrival first.
	local pending = pendingRebornArrivals[1]

	-- Discard an unresolved event rather than display an incorrect name.
	if GetTime() - pending.born > 8 then
		table.remove(pendingRebornArrivals, 1)
		return
	end

	-- Retry the existing name lookup against the latest lair table.
	local name = RebornGuardianName and RebornGuardianName({ kind = "lair" })

	if name then
		-- Remove the resolved event before displaying its named banner.
		table.remove(pendingRebornArrivals, 1)

		-- Use the shared arrival wording and normal banner settings.
		ShowBanner({
			kind = "guardianArrival",
			name = name
		})
	end
end

-- Retry pending Reborn defeats until the defeated Guardian's lair is empty.
local function ProcessPendingRebornDefeats()
	if not SurvivorUI_IsReborn() or table.getn(pendingRebornDefeats) == 0 then
		return
	end

	-- Process the oldest pending defeat first to preserve event order.
	local pending = pendingRebornDefeats[1]

	-- Discard an unresolved event rather than display an incorrect Guardian name.
	if GetTime() - pending.born > 8 then
		table.remove(pendingRebornDefeats, 1)
		return
	end

	-- Retry the tracked-name lookup against the latest lair table.
	local name = RebornGuardianName and RebornGuardianName({ kind = "guardian" })

	if name then
		-- Remove the resolved event before showing its named defeat banner.
		table.remove(pendingRebornDefeats, 1)

		-- The supplied name prevents ShowBanner from queuing this resolved event again.
		ShowBanner({
			kind = "guardian",
			name = name
		})
	end
end

-- Register our callback for the game's normal banner events.
local function RegisterBannerHandler()
	if handlerRegistered then return end
	if type(AZS_RegisterBannerHandler) ~= "function" then
		return
	end

	local ok, err = pcall(AZS_RegisterBannerHandler, ShowBanner)
	if ok then
		handlerRegistered = true
	else
		BannerLog("ERROR registering game banner handler: " .. tostring(err))
	end
end

-- Listen for world entry and the add-on message events used for lair updates.
-- The native error filter is installed here, once the standard UI error frame
-- exists; it remains narrowly scoped to exact, recent cache-banner text.
local bannerEvents = CreateFrame("Frame")
bannerEvents:RegisterEvent("PLAYER_ENTERING_WORLD")
bannerEvents:RegisterEvent("CHAT_MSG_ADDON")
-- This legacy client exposes event arguments through global arg variables.
bannerEvents:SetScript("OnEvent", function()
	local eventName = event

	if eventName == "PLAYER_ENTERING_WORLD" then
		RegisterBannerHandler()
		InstallNativeErrorFilter()
		SurvivorUI_BannersRefresh()

		local phase = AZS_GetPhase and AZS_GetPhase() or (AZS_RUN and AZS_RUN.ph)
		if phase == "playing" then
			SeedLairStates()
		else
			lairStates = {}
			rebornGuardianLairs = {}
			pendingRebornArrivals = {}
			pendingRebornDefeats = {}
			lairStateReady = false
		end
		return
	end

	if eventName == "CHAT_MSG_ADDON" then
		local prefix = arg1
		if prefix == "AZSLAIRS" then
			CheckLairs()
		elseif prefix == "AZSRUN" then
			local phase = AZS_GetPhase and AZS_GetPhase() or (AZS_RUN and AZS_RUN.ph)
			if phase ~= "playing" then
				-- Keep pending Reborn defeats through the choosing phase so the delayed
				-- lair update can still identify the defeated Guardian.
				local preservePendingDefeat = SurvivorUI_IsReborn() and phase == "choosing"
					and table.getn(pendingRebornDefeats) > 0
				if not preservePendingDefeat then
					lairStates = {}
					rebornGuardianLairs = {}
					pendingRebornArrivals = {}
					pendingRebornDefeats = {}
					lairStateReady = false
				end
			elseif not lairStateReady then
				-- The first run-state update gives us a clean baseline before
				-- subsequent lair updates announce new spawns.
				SeedLairStates()
			end
		end
	end
end)

-- Poll periodically because Reborn may update lair data without the legacy addon event.
local lairPoll = CreateFrame("Frame")
local lairPollElapsed = 0

lairPoll:SetScript("OnUpdate", function(self, elapsed)
	lairPollElapsed = lairPollElapsed + (elapsed or 0)

	-- Check twice per second rather than on every frame.
	if lairPollElapsed >= 0.5 then
		lairPollElapsed = 0
		CheckLairs()
		ProcessPendingRebornArrivals()
		ProcessPendingRebornDefeats()
	end
end)
