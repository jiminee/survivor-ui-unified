-- Survivor UI - Copyright (C) 2026 jiminee - GPL-3.0
-- Reborn development: jiminee.
-- Unified source: https://github.com/jiminee/survivor-ui-unified
-- Survivor UI: Reborn's native AZSInspect character pane.
--
-- Reborn keeps AZSInspect as the controller for its inspection data, model
-- borrowing, refreshes and native close lifecycle. Its visible children and
-- regions are displayed by a separate SurvivorUI-owned host so Reborn's
-- deliberate HIGH strata change cannot put the pane behind the Game Menu.

if SurvivorUI_Standby then return end

local function IsReborn()
	return type(AZS) == "table" and type(AZS.On) == "function"
end

-- SurvivorUIDB is populated by the SurvivorUI ADDON_LOADED event. Do not
-- inspect the feature toggle or create the pane host before that event.
local function InitializeRebornPane()
	if not IsReborn() then return end

	local panel = getglobal("AZSInspect")
	if not panel then return end

	local function FeatureOn()
		return not SurvivorUI_Feature or SurvivorUI_Feature("characterPane")
	end

	local FLAT = "Interface\\ChatFrame\\ChatFrameBackground"
	local FONT = SurvivorUI_FONT
	local FONT_BUMP = SurvivorUI_FONT_BUMP or 0
	local DEFAULT_SCALE = 1
	local DEFAULT_STRATA = panel:GetFrameStrata()

	local function Saved()
		SurvivorUIDB = SurvivorUIDB or {}
		return SurvivorUIDB
	end

	local function GetScale()
		local value = tonumber(Saved().rebornCharacterPaneScale)
		return value or DEFAULT_SCALE
	end

	local function SavePosition()
		local left, top = panel:GetLeft(), panel:GetTop()
		if not (left and top) then return end
		local ratio = panel:GetEffectiveScale() / UIParent:GetEffectiveScale()
		Saved().rebornCharacterPaneLeft = math.floor(left * ratio + 0.5)
		Saved().rebornCharacterPaneTop = math.floor(top * ratio + 0.5)
	end

	local function RestorePosition()
		local db = Saved()
		if db.rebornCharacterPaneLeft and db.rebornCharacterPaneTop then
			panel:ClearAllPoints()
			panel:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT",
				db.rebornCharacterPaneLeft, db.rebornCharacterPaneTop)
		end
	end

	local function DefaultPosition()
		local db = Saved()
		db.rebornCharacterPaneLeft, db.rebornCharacterPaneTop = nil, nil
		panel:ClearAllPoints()
		if panel.survivorUIRebornDefaultPoint then
			local point, relative, relativePoint, x, y = unpack(panel.survivorUIRebornDefaultPoint)
			panel:SetPoint(point, relative, relativePoint, x, y)
		end
	end

	if not panel.survivorUIRebornDefaultPoint then
		local point, relative, relativePoint, x, y = panel:GetPoint(1)
		panel.survivorUIRebornDefaultPoint = { point, relative, relativePoint, x, y }
	end

	panel:SetMovable(true)
	if panel.SetClampedToScreen then panel:SetClampedToScreen(true) end

	-- Keep the native controller as the mover target. The host follows its
	-- position, so Reborn's own header drag and SurvivorUI's mover stay aligned.
	if SurvivorUI_RegisterMover and not panel.survivorUIRebornMover then
		panel.survivorUIRebornMover = SurvivorUI_RegisterMover(
			panel, "Character pane", SavePosition, nil, DefaultPosition)
	end

	------------------------------------------------------------------------------
	-- SurvivorUI-owned presentation host.

	local host

	if FeatureOn() then
		-- ReloadUI can leave this named frame and its children alive.
		-- Reuse it rather than trying to create a second frame with the same name.
		host = getglobal("SurvivorUIRebornPaneHost")

		if not host then
			host = CreateFrame("Frame", "SurvivorUIRebornPaneHost", UIParent)
		end
		host:ClearAllPoints()
		host:SetWidth(panel:GetWidth())
		host:SetHeight(panel:GetHeight())
		host:SetPoint("CENTER", panel, "CENTER", 0, 0)
		host:SetScale(GetScale())
		host:SetFrameStrata("FULLSCREEN")
		-- FULLSCREEN matches Run History: above the Game Menu (DIALOG), but below
		-- SurvivorUI Options (FULLSCREEN_DIALOG).
		host:SetFrameLevel(1)
		host:SetBackdrop({
			bgFile = FLAT, edgeFile = FLAT, edgeSize = 1,
			tile = true, tileSize = 16,
			insets = { left = 1, right = 1, top = 1, bottom = 1 },
		})
		host:SetBackdropColor(0.045, 0.045, 0.055, 0.97)
		host:SetBackdropBorderColor(0.20, 0.20, 0.23, 1)
		host:Hide()
	end

	-- Capture native properties before the first SurvivorUI skin pass. These
	-- snapshots let the OFF path undo changes to fonts, backdrops, textures,
	-- dimensions and frame levels instead of merely moving the frames back.
	local function CopyTable(source)
		if type(source) ~= "table" then return source end
		local copy = {}
		for key, value in pairs(source) do
			if type(value) == "table" then
				copy[key] = CopyTable(value)
			else
				copy[key] = value
			end
		end
		return copy
	end

	local function CaptureObject(object)
		if not object or object.survivorUIRebornOriginal then return end
		local snapshot = { parent = object:GetParent() }
		if object.GetObjectType then
			local kind = object:GetObjectType()
			if kind == "FontString" then
				snapshot.font, snapshot.fontSize, snapshot.fontFlags = object:GetFont()
				if object.GetTextColor then
					snapshot.textColor = { object:GetTextColor() }
				end
				if object.GetShadowOffset then
					snapshot.shadow = { object:GetShadowOffset() }
				end
			elseif kind == "Texture" then
				if object.GetTexture then snapshot.texture = object:GetTexture() end
				if object.GetVertexColor then
					snapshot.vertexColor = { object:GetVertexColor() }
				end
				if object.GetTexCoord then
					snapshot.texCoord = { object:GetTexCoord() }
				end
			end
		end
		if object.GetWidth then snapshot.width = object:GetWidth() end
		if object.GetHeight then snapshot.height = object:GetHeight() end
		if object.GetFrameLevel then snapshot.frameLevel = object:GetFrameLevel() end
		if object.GetFrameStrata then snapshot.frameStrata = object:GetFrameStrata() end
		if object.GetScale then snapshot.scale = object:GetScale() end
		if object.GetAlpha then snapshot.alpha = object:GetAlpha() end
		if object.GetBackdrop then snapshot.backdrop = CopyTable(object:GetBackdrop()) end
		if object.GetBackdropColor then
			snapshot.backdropColor = { object:GetBackdropColor() }
		end
		if object.GetBackdropBorderColor then
			snapshot.backdropBorderColor = { object:GetBackdropBorderColor() }
		end
		object.survivorUIRebornOriginal = snapshot
	end

	local function CaptureTree(root)
		if not root then return end
		CaptureObject(root)
		local regions = { root:GetRegions() }
		for i = 1, table.getn(regions) do CaptureObject(regions[i]) end
		local children = { root:GetChildren() }
		for i = 1, table.getn(children) do CaptureTree(children[i]) end
	end

	local function RestoreObject(object)
		local snapshot = object and object.survivorUIRebornOriginal
		if not snapshot then return end
		if snapshot.parent and object.SetParent
			and object:GetParent() ~= snapshot.parent then
			object:SetParent(snapshot.parent)
		end
		if snapshot.font and object.SetFont then
			object:SetFont(snapshot.font, snapshot.fontSize, snapshot.fontFlags)
		end
		if snapshot.textColor and object.SetTextColor then
			object:SetTextColor(unpack(snapshot.textColor))
		end
		if snapshot.shadow and object.SetShadowOffset then
			object:SetShadowOffset(unpack(snapshot.shadow))
		end
		if snapshot.texture ~= nil and object.SetTexture then
			object:SetTexture(snapshot.texture)
		end
		if snapshot.vertexColor and object.SetVertexColor then
			object:SetVertexColor(unpack(snapshot.vertexColor))
		end
		if snapshot.texCoord and object.SetTexCoord then
			object:SetTexCoord(unpack(snapshot.texCoord))
		end
		if snapshot.width ~= nil and object.SetWidth then object:SetWidth(snapshot.width) end
		if snapshot.height ~= nil and object.SetHeight then object:SetHeight(snapshot.height) end
		if snapshot.frameLevel ~= nil and object.SetFrameLevel then
			object:SetFrameLevel(snapshot.frameLevel)
		end
		if snapshot.frameStrata ~= nil and object.SetFrameStrata then
			object:SetFrameStrata(snapshot.frameStrata)
		end
		if snapshot.scale ~= nil and object.SetScale then object:SetScale(snapshot.scale) end
		if snapshot.alpha ~= nil and object.SetAlpha then object:SetAlpha(snapshot.alpha) end
		if object.SetBackdrop then object:SetBackdrop(CopyTable(snapshot.backdrop)) end
		if snapshot.backdropColor and object.SetBackdropColor then
			object:SetBackdropColor(unpack(snapshot.backdropColor))
		end
		if snapshot.backdropBorderColor and object.SetBackdropBorderColor then
			object:SetBackdropBorderColor(unpack(snapshot.backdropBorderColor))
		end
	end

	local function RestoreTree(root)
		if not root then return end
		local regions = { root:GetRegions() }
		for i = 1, table.getn(regions) do RestoreObject(regions[i]) end
		local children = { root:GetChildren() }
		for i = 1, table.getn(children) do
			RestoreTree(children[i])
			RestoreObject(children[i])
		end
		RestoreObject(root)
	end

	-- Move only direct visual children and regions. Descendants (gear rows,
	-- scroll controls, armor slots and the borrowed model) travel with their
	-- existing parent frames and retain their native scripts and tooltips.
	local function MoveNativeContent()
		if not host then return end

		-- Snapshot each native object once, before its first reparent or skin pass.
		CaptureTree(panel)

		-- Regions are static today, but check their parent so this remains safe
		-- if a later Reborn refresh adds another direct visual region.
		local regions = { panel:GetRegions() }
		for i = 1, table.getn(regions) do
			local region = regions[i]
			if region and region.SetParent and region:GetParent() == panel then
				region:SetParent(host)
			end
		end

		local children = { panel:GetChildren() }
		for i = 1, table.getn(children) do
			local child = children[i]
			if child and child.SetParent and child:GetParent() == panel then
				local levelOffset = child:GetFrameLevel() - panel:GetFrameLevel()
				child:SetParent(host)
				child:SetFrameLevel(host:GetFrameLevel() + math.max(1, levelOffset))
			end
		end

		panel:SetBackdrop({ bgFile = FLAT })
		panel:SetBackdropColor(0, 0, 0, 0)
		if panel.SetBackdropBorderColor then
			panel:SetBackdropBorderColor(0, 0, 0, 0)
		end
		panel:SetAlpha(0)
		panel:EnableMouse(false)
	end

	-- When disabled, return every moved object to its original parent and restore
	-- the native properties captured before SurvivorUI first styled the pane.
	local function RestoreNativeContent()
		local oldHost = getglobal("SurvivorUIRebornPaneHost")
		if oldHost then
			oldHost:Hide()
			-- Its children were moved out of AZSInspect, so restore that subtree first.
			RestoreTree(oldHost)
		end
		RestoreTree(panel)
		if oldHost then
			oldHost:SetScale(1)
			oldHost:Hide()
		end
		-- Inspect.lua defines the native window at DIALOG; its own OnUpdate handler
		-- raises it to HIGH only while the game menu is open.
		panel:SetFrameStrata("DIALOG")
		panel:SetAlpha(1)
		panel:EnableMouse(true)
	end

	local function ApplyHostScale()
		if not host then return end
		host:SetScale(GetScale())
	end

	local function RaiseHost()
		if not host then return end
		host:SetFrameStrata("FULLSCREEN")
		-- Keep the host at the bottom of FULLSCREEN; Options uses FULLSCREEN_DIALOG.
	end

	------------------------------------------------------------------------------
	-- Flat charcoal panels and compact type, while retaining native controls.

	local function SkinBackdrop(frame)
		if not frame or not frame.GetBackdrop or not frame:GetBackdrop() then return end
		frame:SetBackdrop({
			bgFile = FLAT, edgeFile = FLAT, edgeSize = 1,
			tile = true, tileSize = 16,
			insets = { left = 1, right = 1, top = 1, bottom = 1 },
		})
		frame:SetBackdropColor(0.045, 0.045, 0.055, 0.97)
		if frame.SetBackdropBorderColor then
			frame:SetBackdropBorderColor(0.20, 0.20, 0.23, 1)
		end
		frame.survivorUIRebornBackdrop = true
	end

	local function TextStep()
		return tonumber(Saved().rebornPaneTextStep) or 0
	end

	local function SkinFont(region)
		if not FONT or not region or not region.GetObjectType
			or region:GetObjectType() ~= "FontString" then return end
		local _, size, flags = region:GetFont()
		if not size then return end
		if not region.survivorUIRebornBaseSize then
			region.survivorUIRebornBaseSize = size
			region.survivorUIRebornFlags = flags
		end
		local scaled = math.max(7,
			math.floor(region.survivorUIRebornBaseSize * 0.82 + TextStep() + 0.5))
		region:SetFont(FONT, scaled + FONT_BUMP, region.survivorUIRebornFlags)
		if region.SetShadowOffset then region:SetShadowOffset(0, 0) end
	end

	local function SkinTree(root)
		if not root then return end
		local regions = { root:GetRegions() }
		for i = 1, table.getn(regions) do SkinFont(regions[i]) end
		if not root.survivorUIRebornBackdrop then SkinBackdrop(root) end
		local children = { root:GetChildren() }
		for i = 1, table.getn(children) do SkinTree(children[i]) end
	end

	-- Gear rows are stored in a .rows array rather than as child frames,
	-- so SkinTree() cannot reach their FontStrings through normal traversal.
	local function SkinGearRows()
		local scroll = getglobal("AZSInspectGearScroll")
		local content = scroll and scroll:GetScrollChild()
		local rows = content and content.rows
		if type(rows) ~= "table" then return end
		for i = 1, table.getn(rows) do
			local row = rows[i]
			if row then
				SkinFont(row.name)
				SkinFont(row.value)
				SkinFont(row.text)
			end
		end
	end

	local function SkinStage(root)
		if not root then return end
		local children = { root:GetChildren() }
		for i = 1, table.getn(children) do
			local child = children[i]
			if child.GetBackdrop and child:GetBackdrop() then
				local width = child.GetWidth and child:GetWidth() or 0
				local height = child.GetHeight and child:GetHeight() or 0
				if width > 250 and height >= 200 and height <= 300 then
					child:SetBackdrop({ bgFile = FLAT,
						tile = true, tileSize = 16 })
					child:SetBackdropColor(0.025, 0.025, 0.03, 0.92)
					if child.SetBackdropBorderColor then
						child:SetBackdropBorderColor(0, 0, 0, 0)
					end
				end
			end
		end
	end

	------------------------------------------------------------------------------
	-- Style Reborn's gear-list scrollbar and preserve all native button states.

	local function SkinScrollControls()
		local scrollBar = getglobal("AZSInspectGearScrollScrollBar")
		if not scrollBar then return end

		-- Slightly slim the scrollbar without changing its height.
		-- Store original dimensions so repeated skin applications don't
		-- progressively shrink the controls.
		if not scrollBar.survivorUIBaseWidth then
			scrollBar.survivorUIBaseWidth = scrollBar:GetWidth()
		end

		local slimWidth = math.max(10, scrollBar.survivorUIBaseWidth - 4)
		scrollBar:SetWidth(slimWidth)

		-- Dark charcoal track.
		if scrollBar.SetBackdrop then
			scrollBar:SetBackdrop({
				bgFile = FLAT,
				edgeFile = FLAT,
				edgeSize = 1,
				tile = true,
				tileSize = 16,
				insets = { left = 1, right = 1, top = 1, bottom = 1 },
			})
			scrollBar:SetBackdropColor(0.018, 0.018, 0.022, 0.95)
			if scrollBar.SetBackdropBorderColor then
				scrollBar:SetBackdropBorderColor(0.12, 0.12, 0.14, 1)
			end
		end

		-- Darken the movable thumb.
		if scrollBar.GetThumbTexture then
			local thumb = scrollBar:GetThumbTexture()
			if thumb then
				thumb:SetTexture(FLAT)
	            thumb:SetWidth(math.max(6, slimWidth - 3))
				thumb:SetVertexColor(0.28, 0.28, 0.32, 1)
			end
		end

		local buttons = {
			{
				frame = getglobal("AZSInspectGearScrollScrollBarScrollUpButton"),
				normal = { 0.58, 0.58, 0.62 },
				pushed = { 0.68, 0.68, 0.73 },
				disabled = { 0.48, 0.48, 0.53 },
			},
			{
				frame = getglobal("AZSInspectGearScrollScrollBarScrollDownButton"),
				normal = { 0.58, 0.58, 0.62 },
				pushed = { 0.68, 0.68, 0.73 },
				disabled = { 0.48, 0.48, 0.53 },
			},
		}

		for i = 1, table.getn(buttons) do
			local entry = buttons[i]
			local button = entry.frame

			if button then
				-- Match the arrow buttons to the slimmer scrollbar.
				if not button.survivorUIBaseWidth then
					button.survivorUIBaseWidth = button:GetWidth()
				end
				button:SetWidth(math.max(10, button.survivorUIBaseWidth - 3))

				-- Recolor the existing artwork for every interaction state.
				local normal = button:GetNormalTexture()
				local pushed = button:GetPushedTexture()
				local disabled = button:GetDisabledTexture()

				if normal then
					normal:SetVertexColor(
						entry.normal[1], entry.normal[2], entry.normal[3], 1)
				end

				if pushed then
					pushed:SetVertexColor(
						entry.pushed[1], entry.pushed[2], entry.pushed[3], 1)
				end

				if disabled then
					disabled:SetVertexColor(
						entry.disabled[1], entry.disabled[2], entry.disabled[3], 1)
				end
			end
		end
	end

	local function ApplySkin()
		if not FeatureOn() or not host then return end

		MoveNativeContent()

		-- Explicitly skin both native information panels as well as the host.
		-- Some Reborn text regions may live outside the host's child hierarchy.
		local gear = getglobal("AZSInspectGear")
		local stats = getglobal("AZSInspectStats")

		if gear then SkinTree(gear) end
		if stats then SkinTree(stats) end

		SkinTree(host)
	    SkinGearRows()
		SkinStage(host)
		SkinScrollControls()
		RaiseHost()
	end

	function SurvivorUI_RebornPaneTextStep()
		return TextStep()
	end

	function SurvivorUI_SetRebornPaneTextStep(step)
	    if not FeatureOn() then return end
		step = math.max(-4, math.min(8, math.floor((tonumber(step) or 0) + 0.5)))
		Saved().rebornPaneTextStep = step ~= 0 and step or nil
		ApplySkin()
	end

	function SurvivorUI_RebornPaneScale()
	    if not FeatureOn() then return 1 end
		return GetScale()
	end

	function SurvivorUI_SetRebornPaneScale(value)
	    if not FeatureOn() then return end
		value = tonumber(value)
		if not value then return end
		value = math.max(0.5, math.min(2, math.floor(value * 100 + 0.5) / 100))
		Saved().rebornCharacterPaneScale = value ~= 1 and value or nil
		panel:SetScale(value)
		ApplyHostScale()
	end

	function SurvivorUI_RebornPaneResetPlace()
		DefaultPosition()
	end

	if FeatureOn() then
		-- Reborn creates spell and jewelry icons directly under AZSInspect during
		-- Refresh(). Move those newly-created frames after the native refresh ends.
		local originalRefresh = panel.Refresh
		if type(originalRefresh) == "function" then
			panel.Refresh = function(self)
				originalRefresh(self)
				if not FeatureOn() then
					RestoreNativeContent()
					return
				end
				MoveNativeContent()
				ApplySkin()
			end
		end

		local function WrapRefresh(methodName, targetName)
			local original = panel[methodName]
			if type(original) ~= "function" then return end
			panel[methodName] = function(self, armor, sets, powers)
				if methodName == "RefreshGear" then
					-- Reborn 0.8.12 passes armor, sets, and legendary powers.
					-- Preserve all three arguments when wrapping the native refresh.
					original(self, armor, sets, powers)
				else
					original(self)
				end
				if not FeatureOn() then
					RestoreNativeContent()
					return
				end
				local target = getglobal(targetName)
				if target then SkinTree(target) end
				ApplySkin()
			end
		end
		WrapRefresh("RefreshStats", "AZSInspectStats")
		WrapRefresh("RefreshGear", "AZSInspectGear")

		-- Keep the host in step with the native controller's visibility. HookScript
		-- preserves Reborn's original OnShow/OnHide handlers, including model return.
		panel:HookScript("OnShow", function()
			if not FeatureOn() then
				RestoreNativeContent()
				return
			end
			MoveNativeContent()
			host:Show()
			ApplySkin()
		end)
		panel:HookScript("OnHide", function()
			host:Hide()
		end)

		-- Restore the controller's saved location and size before the host is shown.
		local placeLoader = CreateFrame("Frame")
		placeLoader:RegisterEvent("PLAYER_ENTERING_WORLD")
		placeLoader:SetScript("OnEvent", function()
			RestorePosition()
			panel:SetScale(GetScale())
			ApplyHostScale()
			ApplySkin()
			if panel:IsShown() then host:Show() end
		end)

		MoveNativeContent()
		ApplySkin()
		if panel:IsShown() then host:Show() end
	else
		-- A named host can survive ReloadUI. Explicitly restore the native pane.
		RestoreNativeContent()
	end
end

-- Reborn Stats Panel catalog.
-- Available before Options.lua builds its Stats Panel page.

local function Pct(value)
	return string.format("%+.0f%%", value * 100)
end

-- A row's name as shown. Its label stays its key (the order and the hidden
-- rows are saved by it): Armor shows as what it is, Dmg Reduction (asked on
-- Discord where it was), though the game's own pane calls it Armor.
local SHOWN_AS = { Armor = "Dmg Reduction" }

-- Forward declaration is important: the functions below refer to this
-- local table, which is populated immediately afterward.
local REBORN_STAT_SECTIONS

if IsReborn() then
	function SurvivorUI_StatName(label, english)
		if english then
			return SHOWN_AS[label] or label
		end
		return SurvivorUI_T(SHOWN_AS[label] or label)
	end

    -- For the options: every group and its numbers, in the first order.
	function SurvivorUI_StatList()
		return REBORN_STAT_SECTIONS
	end
end

-- label, value(s), what it means.
REBORN_STAT_SECTIONS = {
	{ title = "Offense", color = { 1.00, 0.45, 0.25 }, rows = {
		{ "Crit",     function(s) return string.format("%.1f%%", s.crit * 100) end, "The chance a spell strikes critically. Past 100%, the rest adds to your critical damage." },
		{ "Crit Dmg", function(s) return string.format("%.0f%%", s.cm * 100) end, "A critical strike deals this much of a spell's damage." },
		{ "Damage",   function(s) return Pct(s.dmg - 1) end, "Every spell of yours deals this much more damage. It grows with your level, gear, talents, jewelry and buffs." },
		{ "Haste",    function(s) return Pct(1 - s.cd) end, "Your spells come back this much sooner." },
		{ "Echo",     function(s) return string.format("%.0f%%", s.echo * 100) end, "The chance a spell strikes twice. Past 100%, every spell strikes twice and the rest is the chance of a third." },
	} },
	{ title = "Defense", color = { 0.30, 0.65, 1.00 }, rows = {
		{ "Health",    function(s) return string.format("%.0f", s.hp) end, "The most health you can have." },
		{ "Regen",     function(s) return string.format("%.1f", s.reg) end, "Health you regain every second." },
		{ "Lifesteal", function(s) return string.format("%.1f%%", s.lch * 100) end, "Heals you for this much of all the damage you deal." },
		{ "Armor",     function(s) return string.format("%.0f%%", s.arm * 100) end, "Damage you take is reduced by this much (60% at most). The game's own pane calls it Armor." },
		{ "Kill Heal", function(s) return string.format("%.0f", s.heal) end, "Every kill heals you for this much." },
		{ "Thorns",    function(s) return string.format("%.0f%%", s.thn * 100) end, "This much of the melee damage you take is dealt back to the attacker." },
		{ "Lives",     function(s) return string.format("%d", s.liv) end, "Times you rise again instead of dying." },
	} },
	{ title = "Reach", color = { 0.72, 0.45, 1.00 }, rows = {
		{ "Area",     function(s) return Pct(s.area - 1) end, "Your spells' areas and ranges are this much larger." },
		{ "Targets",  function(s) return string.format("+%d", s.cnt) end, "Every spell that picks its targets picks this many more." },
		{ "Pickup",   function(s) return string.format("%.0f yd", s.pick) end, "Experience and gold fly to you from this far." },
	} },
	{ title = "Utility", color = { 0.35, 0.90, 0.55 }, rows = {
		{ "Speed",      function(s) return Pct(s.spd - 1) end, "You run this much faster." },
		{ "Experience", function(s) return Pct(s.xp - 1) end, "You gain this much more experience." },
		{ "Gold",       function(s) return Pct(s.gold - 1) end, "You find this much more gold." },
		{ "Luck",       function(s) return Pct(s.luck) end, "Better odds of rarer upgrades when you level up." },
		{ "Buff Power", function(s) return Pct(s.bp) end, "Your damage, haste, shield and thorns buffs are this much stronger." },
	} },
	{ title = "Damage over time", color = { 0.25, 0.85, 0.85 }, rows = {
		{ "DoT Stacks", function(s) return string.format("%d", s.dots) end, "How many of each of your damage-over-time effects one enemy carries at once." },
		{ "DoT Haste",  function(s) return Pct(s.doth) end, "Your damage-over-time effects tick this much faster." },
	} },
	{ title = "Bonus damage", color = { 1.00, 0.82, 0.00 }, rows = {
		{ "Vs Elites",     function(s) return Pct(s.big) end,  "More damage to elites and bosses." },
		{ "Execute",       function(s) return Pct(s.exe) end,  "More damage to enemies below 30% health." },
		{ "Vs Controlled", function(s) return Pct(s.cc) end,   "More damage to rooted, stunned, slowed or fleeing enemies." },
		{ "Vs Afflicted",  function(s) return Pct(s.dotd) end, "More damage to enemies carrying one of your damage-over-time effects." },
		{ "Shielded",      function(s) return Pct(s.shd) end,  "More damage while you hold an absorb shield." },
		{ "Melee",         function(s) return Pct(s.auto) end, "Your melee swings deal this much more damage." },
		{ "Pet Damage",    function(s) return Pct(s.pet) end,  "Your pets deal this much more damage." },
	} },
}

------------------------------------------------------------------------------
-- Reborn standalone Stats Panel.
-- This is deliberately independent of AZSInspect and the Character Pane toggle.
local function InitializeRebornStatsPanel()
	if not IsReborn() then return end
	if getglobal("SurvivorUIStatsPanel") then
		-- ADDON_LOADED runs once, but keep initialization safe if invoked again.
		return
	end

	local FLAT = "Interface\\ChatFrame\\ChatFrameBackground"
	local FONT_BUMP = SurvivorUI_FONT_BUMP or 0
	local ART_HEIGHT, STATS_WIDTH = 430, 204
	local ROW_MAX, ROW_MIN = 14, 9
	local HEADER_HEIGHT = 16
	local panel = nil -- The Reborn Stats Panel is standalone; no Character Pane parent.

	local function Line(parent, r, g, b, a)
		local line = parent:CreateTexture(nil, "ARTWORK")
		line:SetTexture(FLAT)
		line:SetVertexColor(r, g, b, a or 1)
		return line
	end

local SECTIONS = REBORN_STAT_SECTIONS

-- What the gear worn adds to a number, as the game's own pane tells it
-- (AZS_STATS's keys with a g: gdmg, gcrit...), and what the rest gives
-- (level, talents, cards, buffs, race): each as text, the rest nil where it
-- cannot be told apart (the pickup's yards against the gear's share). Of the
-- stats given, the run's now unless told: the last runs keep theirs.
local GEAR = {
	-- label = { gear key, total's key, how the total reads as a bonus, format }
	Health = { "ghp", "hp", nil, "+%.0f" }, Regen = { "greg", "reg", nil, "+%.1f" },
	Targets = { "gcnt", "cnt", nil, "+%d" }, Armor = { "garm", "arm" }, Crit = { "gcrit", "crit" },
	Echo = { "gecho", "echo" }, ["Crit Dmg"] = { "gcm" }, Pickup = { "gpick" },
	Damage = { "gdmg", "dmg", "less1" }, Area = { "garea", "area", "less1" },
	Speed = { "gspd", "spd", "less1" }, Gold = { "ggold", "gold", "less1" }, Haste = { "gcd", "cd", "from1" },
}

local function Share(value)
	local share = value * 100
	return string.format(math.abs(share - math.floor(share + 0.5)) > 0.05 and "%+.1f%%" or "%+.0f%%", share)
end

function SurvivorUI_StatGear(label, stats)
	stats = stats or AZS_STATS
	local gear = GEAR[label]
	local value = gear and stats and tonumber(stats[gear[1]])
	if not value or value == 0 then
		return nil
	end
	local total = gear[2] and tonumber(stats[gear[2]])
	if total and gear[3] == "less1" then
		total = total - 1
	elseif total and gear[3] == "from1" then
		total = 1 - total
	end
	local rest = total and total - value
	if gear[4] then
		return string.format(gear[4], value), rest and rest > 0.001 and string.format(gear[4], rest) or nil
	end
	return Share(value), rest and rest > 0.0001 and Share(rest) or nil
end

-- How Damage, Crit and Crit Dmg meet (read in the game's 0.120): a hit is a
-- spell's damage times your Damage (and its own bonuses, a talent's "deals 10%
-- more"), and a critical one times your Crit Dmg as well. Each number's own
-- sources add up; the numbers multiply. Their rows' tooltips add it, with the
-- stats of now: a spell of 100's hit, its critical hit, and the hit on
-- average with your Crit.
local TOGETHER = { Damage = true, Crit = true, ["Crit Dmg"] = true }

function SurvivorUI_StatTogether(label, stats)
	stats = stats or AZS_STATS
	if not (TOGETHER[label] and stats) then
		return
	end
	local damage = tonumber(stats.dmg) or 1
	local critical = tonumber(stats.cm) or 1
	local chance = math.max(0, math.min(1, tonumber(stats.crit) or 0))
	local hit = 100 * damage
	-- Short and plain, with your own numbers worked out step by step.
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine(SurvivorUI_T("How Damage and Crit Dmg work together"), 0.60, 0.80, 1.00)
	GameTooltip:AddLine(SurvivorUI_T("Damage makes every hit bigger."), 0.85, 0.85, 0.85, 1)
	GameTooltip:AddLine(SurvivorUI_T("Crit Dmg makes critical hits bigger."), 0.85, 0.85, 0.85, 1)
	GameTooltip:AddLine(SurvivorUI_T("A critical hit gets both, one after the other."), 0.85, 0.85, 0.85, 1)
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine(SurvivorUI_T("If a spell hits for 100:"), 1, 1, 1)
	GameTooltip:AddDoubleLine(SurvivorUI_T("Normal hit"), string.format("100 x %.2f = %.0f", damage, hit),
		0.85, 0.85, 0.85, 0.35, 0.90, 0.55)
	GameTooltip:AddDoubleLine(SurvivorUI_T("Critical hit"), string.format("%.0f x %.2f = %.0f", hit, critical, hit * critical),
		0.85, 0.85, 0.85, 0.35, 0.90, 0.55)
	GameTooltip:AddDoubleLine(SurvivorUI_TF("Average, with {1} Crit", string.format("%.0f%%", chance * 100)),
		string.format("%.0f", hit * (1 + chance * (critical - 1))), 0.85, 0.85, 0.85, 0.35, 0.90, 0.55)
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine(SurvivorUI_T("Bonuses of the same kind add up: +25% and +25% Damage make +50%. So raising both Damage and Crit Dmg pays more than raising just one."),
		0.62, 0.62, 0.65, 1)
end

-- A missing number reads as 0, so a row the game has not learned yet shows a
-- plain zero instead of breaking the panel.
local function Stats()
	if not AZS_STATS then
		return nil
	end
	return setmetatable({}, { __index = function(_, key) return AZS_STATS[key] or 0 end })
end

-- A row's number as it reads, at 0 or below ("+0%", "-5%", "0.0%"): away
-- with Hide the numbers at 0 or below (the options, Stats panel), in both
-- places, until it grows past 0.
local function ReadsAtMostZero(entry, s)
	local _, _, minus, digits = string.find(entry[2](s), "(%-?)(%d+%.?%d*)")
	return minus == "-" or (tonumber(digits) or 0) == 0
end

------------------------------------------------------------------------------
-- The numbers, in two places that stand on their own: the character pane's
-- right side (on unless switched off: the options, Character pane), and the
-- Stats panel, a panel of its own on the screen all the time (a module, on
-- for a new install from v3.0.12: the options, Stats panel), moved, sized and resized like the
-- other panels. Both can be on at once. Which numbers show, and their order,
-- are the same in both.

local function DB()
	SurvivorUIDB = SurvivorUIDB or {}
	return SurvivorUIDB
end

-- Up to v3.0.4 the numbers had one place, statsMode: "attached" (in the pane),
-- "detached" (a window of their own, with the pane) or "always" (a panel).
-- The first two keep the pane's numbers; "always" becomes the Stats panel on
-- and the pane's numbers off, as the screen was.
local function Migrate()
	local db = DB()
	if db.statsMode then
		if db.statsMode == "always" then
			db.statsPanel = true
			db.statsInPane = false
		end
		db.statsMode = nil
		db.statsWindowSize = nil
	end
end

local function StatsInPane()
	return DB().statsInPane ~= false
end

local function PanelOn()
	return DB().statsPanel == true
end

-- The Stats panel's look (the options' Stats panel tab), the same for every
-- class: its title's strip (statsHeader false: none, the rows from its top),
-- its groups' titles (statsGroupTitles false: none, the groups still in
-- their order) and each number's color, below.
local function HeaderOn()
	return DB().statsHeader ~= false
end

local function GroupTitlesOn()
	return DB().statsGroupTitles ~= false
end

------------------------------------------------------------------------------
-- The order: each group, and each number within its group, where the player
-- put it; a number can be switched off for good (the options, Stats panel).
-- Kept per class, as names, in SurvivorUIDB.statsByClass; anything the addon
-- adds later goes at the end of its group.

-- This class's choices: { order, hidden }. The ones kept before v2.9 (for
-- every class at once) become the class of whoever logs in first.
local function ClassStats()
	local db = DB()
	local _, class = UnitClass("player")
	class = class or "UNKNOWN"
	db.statsByClass = db.statsByClass or {}
	local mine = db.statsByClass[class]
	if not mine then
		mine = { order = db.statOrder, hidden = db.statHidden }
		db.statOrder, db.statHidden = nil, nil
		db.statsByClass[class] = mine
	end
	return mine
end

local function Ordered()
	local saved = ClassStats().order or {}
	local sectionOrder = saved.sections or {}
	local byTitle = {}
	for index = 1, table.getn(SECTIONS) do
		byTitle[SECTIONS[index].title] = SECTIONS[index]
	end
	local list, used = {}, {}
	for index = 1, table.getn(sectionOrder) do
		local section = byTitle[sectionOrder[index]]
		if section and not used[section.title] then
			table.insert(list, section)
			used[section.title] = true
		end
	end
	for index = 1, table.getn(SECTIONS) do
		if not used[SECTIONS[index].title] then
			table.insert(list, SECTIONS[index])
		end
	end

	local ordered = {}
	for index = 1, table.getn(list) do
		local section = list[index]
		local rowOrder = (saved.rows or {})[section.title] or {}
		local byLabel = {}
		for each = 1, table.getn(section.rows) do
			byLabel[section.rows[each][1]] = section.rows[each]
		end
		local rowsInOrder, taken = {}, {}
		for each = 1, table.getn(rowOrder) do
			local entry = byLabel[rowOrder[each]]
			if entry and not taken[entry[1]] then
				table.insert(rowsInOrder, entry)
				taken[entry[1]] = true
			end
		end
		for each = 1, table.getn(section.rows) do
			if not taken[section.rows[each][1]] then
				table.insert(rowsInOrder, section.rows[each])
			end
		end
		table.insert(ordered, { title = section.title, color = section.color, rows = rowsInOrder })
	end
	return ordered
end

-- What a class hides unless the player chose otherwise: the damage over time
-- and bonus damage numbers. Each class takes its own copy the first time.
local DEFAULT_HIDDEN = {
	["DoT Stacks"] = true, ["DoT Haste"] = true,
	["Vs Elites"] = true, ["Execute"] = true, ["Vs Controlled"] = true, ["Vs Afflicted"] = true,
	["Shielded"] = true, ["Melee"] = true, ["Pet Damage"] = true,
}

local function HiddenSet()
	local mine = ClassStats()
	if not mine.hidden then
		mine.hidden = {}
		for label in pairs(DEFAULT_HIDDEN) do
			mine.hidden[label] = true
		end
	end
	return mine.hidden
end

local function Hidden(label)
	return HiddenSet()[label]
end

-- Arranging: in move mode, or with the move key (Alt) held.
local function Arranging()
	return (SurvivorUI_EditMode and SurvivorUI_EditMode()) or SurvivorUI_MoveKeyDown()
end

local function SaveOrder(ordered)
	local saved = { sections = {}, rows = {} }
	for index = 1, table.getn(ordered) do
		local section = ordered[index]
		table.insert(saved.sections, section.title)
		saved.rows[section.title] = {}
		for each = 1, table.getn(section.rows) do
			table.insert(saved.rows[section.title], section.rows[each][1])
		end
	end
	ClassStats().order = saved
end

-- For the options: this class back to the first order, with the numbers
-- shown by default (DEFAULT_HIDDEN off).
function SurvivorUI_ResetStatOrder()
	local mine = ClassStats()
	mine.order, mine.hidden = nil, nil
end

-- A number as the Stats panel reads it ("+200%", "22.0%", "232%"), by its
-- label, with its group's color; "-" without a run (Biggest Crits' strip).
function SurvivorUI_StatText(label)
	local s = Stats()
	for index = 1, table.getn(SECTIONS) do
		local section = SECTIONS[index]
		for each = 1, table.getn(section.rows) do
			if section.rows[each][1] == label then
				return s and section.rows[each][2](s) or "-", section.color
			end
		end
	end
	return "-"
end

function SurvivorUI_StatShown(label)
	return not Hidden(label)
end

function SurvivorUI_SetStatShown(label, shown)
	HiddenSet()[label] = (not shown) or nil
end

-- Each number's color on the Stats panel, for every class: statColors[label]
-- "class" (the hero's class's), a key of SurvivorUI_MAPBUTTON_COLORS
-- (MinimapButton.lua), or nil: its group's, as at first. Its label and value
-- wear it, its row washed in it. The character pane's numbers keep theirs.
local GROUP_OF = {}
for index = 1, table.getn(SECTIONS) do
	for each = 1, table.getn(SECTIONS[index].rows) do
		GROUP_OF[SECTIONS[index].rows[each][1]] = SECTIONS[index]
	end
end

-- The choice: "group", "class" or a palette's key.
function SurvivorUI_StatColorKey(label)
	local colors = SurvivorUIDB and SurvivorUIDB.statColors
	return colors and colors[label] or "group"
end

-- r, g, b; group, its group's color, else found by its label.
function SurvivorUI_StatColor(label, group)
	group = group or (GROUP_OF[label] and GROUP_OF[label].color) or { 1, 0.82, 0 }
	local chosen = SurvivorUI_StatColorKey(label)
	if chosen == "class" then
		local _, class = UnitClass("player")
		if class and SurvivorUI_ClassColor then
			return SurvivorUI_ClassColor(class)
		end
	elseif chosen ~= "group" then
		local list = SurvivorUI_MAPBUTTON_COLORS or {}
		for index = 1, table.getn(list) do
			local entry = list[index]
			if entry[1] == chosen and entry[3] then
				return entry[3][1], entry[3][2], entry[3][3]
			end
		end
	end
	return group[1], group[2], group[3]
end

-- One number's color (key "group" or nil: its group's), or every number's
-- (label nil).
function SurvivorUI_SetStatColor(label, key)
	SurvivorUIDB = SurvivorUIDB or {}
	if key == "group" then
		key = nil
	end
	if not label then
		local all
		if key then
			all = {}
			for each in pairs(GROUP_OF) do
				all[each] = key
			end
		end
		SurvivorUIDB.statColors = all
		return
	end
	local colors = SurvivorUIDB.statColors or {}
	colors[label] = key
	SurvivorUIDB.statColors = next(colors) and colors or nil
end

-- What a view shows of the numbers, s read as Stats() reads it (or nil):
-- each group in its order, the rows of it that show (a group shows once
-- one of its rows does), and the counts the rows' height is worked out by
-- (as many again with the ones at 0 or below, for a panel sized: its rows
-- as tall as its size makes them for all of these). While arranging, the
-- hidden rows show too, faint, to bring them back, and the ones at 0.
local function Visible(s, arranging)
	local ordered = Ordered()
	local shown = {}
	local counts = { rows = 0, headers = 0, fullRows = 0, fullHeaders = 0 }
	local hideZero = s and SurvivorUIDB and SurvivorUIDB.statsHideZero ~= false
	for index = 1, table.getn(ordered) do
		local visible, full = {}, 0
		local section = ordered[index]
		for each = 1, table.getn(section.rows) do
			local entry = section.rows[each]
			if not Hidden(entry[1]) then
				full = full + 1
			end
			local relevant = not (hideZero and ReadsAtMostZero(entry, s))
			if (relevant or arranging) and not Hidden(entry[1]) then
				table.insert(visible, entry)
			end
		end
		shown[index] = visible
		if table.getn(visible) > 0 then
			counts.rows = counts.rows + table.getn(visible)
			counts.headers = counts.headers + 1
		end
		if full > 0 then
			counts.fullRows, counts.fullHeaders = counts.fullRows + full, counts.fullHeaders + 1
		end
	end
	return ordered, shown, counts
end

local function SizedRows(room, count)
	local rowHeight = 26
	if count > 0 and room > 0 then
		rowHeight = math.max(ROW_MIN, math.min(26, math.floor(room / count)))
	end
	return rowHeight, math.max(8, math.min(15, rowHeight - 3))
end

local PANEL_WIDTH = 220
local PANEL_ROW = 16
local PANEL_HEADER = 14
-- The rows' top in the panel: under its title's strip, or near its edge
-- without it; and the strip it is taken by then, outside it.
local TOPS = { title = 28, bare = 6, grip = 18 }

local views = {}
local UpdateAll                 -- every view shown drawn again; set below

local function MakeView(alone)
	local view = { alone = alone }
	local stats = CreateFrame("Frame", alone and "SurvivorUIStatsPanel" or "SurvivorUICharacterStats", alone and UIParent or panel)
	view.frame = stats
	stats:SetWidth(alone and PANEL_WIDTH or STATS_WIDTH)
	stats:SetHeight(ART_HEIGHT)

	local headline, headlineCaption, grip, title
	if alone then
		local fill = stats:CreateTexture(nil, "BORDER")
		fill:SetTexture(FLAT)
		fill:SetVertexColor(0.04, 0.04, 0.07, 0.55)
		fill:SetAllPoints(stats)
		view.fill = fill
		title = stats:CreateFontString(nil, "OVERLAY")
		title:SetFont(SurvivorUI_FONT, 11 + FONT_BUMP, "OUTLINE")
		title:SetPoint("TOPLEFT", stats, "TOPLEFT", 8, -9)
		title:SetTextColor(1, 0.82, 0)
		title:SetText(SurvivorUI_T("Stats"))
		-- The top strip, where the panel is taken to be moved (the rows under
		-- it stay free for arranging); without the title, outside it (below).
		grip = CreateFrame("Frame", nil, stats)
		grip:SetPoint("TOPLEFT", stats, "TOPLEFT", 0, 0)
		grip:SetPoint("TOPRIGHT", stats, "TOPRIGHT", 0, 0)
		grip:SetHeight(24)
		stats:SetFrameStrata("MEDIUM")
		stats:SetMovable(true)
		if stats.SetClampedToScreen then
			stats:SetClampedToScreen(true)
		end
	else
		-- The headline: the damage bonus, with the hero's health under it.
		headline = stats:CreateFontString(nil, "OVERLAY")
		headline:SetFont(SurvivorUI_FONT, 20 + FONT_BUMP, "OUTLINE")
		headline:SetPoint("TOP", stats, "TOP", 0, -14)
		headline:SetTextColor(0.72, 0.45, 1)
		headlineCaption = stats:CreateFontString(nil, "OVERLAY")
		headlineCaption:SetFont(SurvivorUI_FONT, 10 + FONT_BUMP)
		headlineCaption:SetPoint("TOP", headline, "BOTTOM", 0, -3)
	end

	local scroll = CreateFrame("ScrollFrame", alone and "SurvivorUIStatsPanelScroll" or "SurvivorUICharacterScroll", stats)
	if alone then
		scroll:SetPoint("TOPLEFT", stats, "TOPLEFT", 4, -28)
		scroll:SetPoint("BOTTOMRIGHT", stats, "BOTTOMRIGHT", -4, 6)
	else
		scroll:SetPoint("TOPLEFT", stats, "TOPLEFT", 12, -54)
		scroll:SetPoint("BOTTOMRIGHT", stats, "BOTTOMRIGHT", -12, 8)
	end
	local content = CreateFrame("Frame", nil, scroll)
	content:SetWidth(STATS_WIDTH - 24)
	content:SetHeight(10)
	scroll:SetScrollChild(content)

	local scrollOffset, scrollRange = 0, 0
	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function()
		scrollOffset = math.max(0, math.min(scrollRange, scrollOffset - arg1 * ROW_MAX * 2))
		this:SetVerticalScroll(scrollOffset)
	end)

	-- The panel's look, set again as it changes: its title's strip, or none
	-- (the rows from its top, the panel shorter by it). Without it the strip
	-- the panel is taken by (Mover.lua's handle, in move mode, with the move
	-- key held or its tab open) stands outside it: over it, or under it where
	-- the screen's top leaves no room. The rows keep the whole panel, free to
	-- be dragged into another order. Returns the rows' top, and whether the
	-- groups' titles show.
	local headerShown, gripSide
	local function Frame()
		local header = DB().statsHeader ~= false
		if header ~= headerShown then
			headerShown = header
			scroll:ClearAllPoints()
			scroll:SetPoint("TOPLEFT", stats, "TOPLEFT", 4, -(header and TOPS.title or TOPS.bare))
			scroll:SetPoint("BOTTOMRIGHT", stats, "BOTTOMRIGHT", -4, 6)
			if header then
				title:Show()
			else
				title:Hide()
			end
		end
		local side = "in"
		if not header then
			local top = stats:GetTop()
			local ratio = stats:GetEffectiveScale() / UIParent:GetEffectiveScale()
			side = (top and GetScreenHeight() - top * ratio < TOPS.grip * ratio) and "under" or "over"
		end
		if side ~= gripSide then
			gripSide = side
			grip:ClearAllPoints()
			if side == "in" then
				grip:SetPoint("TOPLEFT", stats, "TOPLEFT", 0, 0)
				grip:SetPoint("TOPRIGHT", stats, "TOPRIGHT", 0, 0)
				grip:SetHeight(24)
			elseif side == "under" then
				grip:SetPoint("TOPLEFT", stats, "BOTTOMLEFT", 0, 0)
				grip:SetPoint("TOPRIGHT", stats, "BOTTOMRIGHT", 0, 0)
				grip:SetHeight(TOPS.grip)
			else
				grip:SetPoint("BOTTOMLEFT", stats, "TOPLEFT", 0, 0)
				grip:SetPoint("BOTTOMRIGHT", stats, "TOPRIGHT", 0, 0)
				grip:SetHeight(TOPS.grip)
			end
		end
		return header and TOPS.title or TOPS.bare, DB().statsGroupTitles ~= false
	end

	-- The panel's size, dragged by its corner: { w, h }, or nil for the first.
	local sizing = false
	local function SavedSize()
		return alone and DB().statsPanelSize or nil
	end

	-- Sized by its corner: the rows as tall as its size (the one given, or the
	-- frame's while dragged) makes them with every row it can show, the ones
	-- at 0 too, under its title and its groups' titles. The size is kept as
	-- tall as the panel would stand with them: hiding the ones at 0, the title
	-- or the groups' titles (heads: whether they show) takes their room off
	-- the panel, and the rows keep their size. spared: the room it takes off
	-- now, for the size it is let go at.
	local spared = 0
	local function SizedLook(counts, heads)
		spared = (headerShown == false and TOPS.title - TOPS.bare or 0) + (heads and 0 or counts.fullHeaders * PANEL_HEADER)
		local height = sizing and stats:GetHeight() + spared or SavedSize()[2]
		return SizedRows(height - TOPS.title - 6 - counts.fullHeaders * PANEL_HEADER, counts.fullRows)
	end

	-- The rows and headers.
	local headers, rows = {}, {}
	local layout = {}               -- what is drawn: { kind, section, label, top, height }
	local dragging                  -- { kind, section, label }
	local UpdateStats

	local function RowEnter()
		if dragging then
			return
		end
		GameTooltip:SetOwner(this, "ANCHOR_RIGHT")
		GameTooltip:SetText(this.title, 1, 1, 1)
		GameTooltip:AddLine(SurvivorUI_T(this.text), 1, 0.82, 0, 1)
		-- Stormguard's line under Armor, in the game's own words (its 0.137;
		-- Earthen Bulwark's before).
		local guard = AZS_Stormguard or AZS_Bulwark
		if this.key == "Armor" and guard and AZS_STATS then
			local line = guard(AZS_STATS)
			if line ~= "" then
				GameTooltip:AddLine(string.sub(line, 2), 1, 1, 1, 1)
			end
		end
		-- Its parts: what the gear worn gives, and the rest.
		local gear, rest = SurvivorUI_StatGear(this.key)
		if gear then
			GameTooltip:AddDoubleLine(SurvivorUI_T("Worn gear"), gear, 0.12, 1, 0, 0.12, 1, 0)
			if rest then
				GameTooltip:AddDoubleLine(SurvivorUI_T("Everything else"), rest, 0.62, 0.62, 0.65, 0.85, 0.85, 0.85)
			end
		end
		SurvivorUI_StatTogether(this.key)
		if Arranging() then
			GameTooltip:AddLine(SurvivorUI_T("Drag to move it within its group. Which numbers show: /sui opt, Stats panel."), 0.6, 0.6, 0.65, 1)
		end
		GameTooltip:Show()
	end

	-- Where the cursor stands, in the content's units, from its top.
	local function CursorDepth()
		local _, y = GetCursorPosition()
		return content:GetTop() - y / content:GetEffectiveScale()
	end

	-- The gold line where a dragged piece would land.
	local mark = content:CreateTexture(nil, "OVERLAY")
	mark:SetTexture(FLAT)
	mark:SetVertexColor(1, 0.82, 0, 1)
	mark:SetHeight(2)
	mark:Hide()

	-- Where the dragged piece would go: the index among its kind (rows of its
	-- group, or groups) it would come before, and the depth to draw the mark.
	local function Target()
		local depth = CursorDepth()
		local candidates = {}
		for index = 1, table.getn(layout) do
			local item = layout[index]
			if dragging.kind == "row" and item.kind == "row" and item.section == dragging.section then
				table.insert(candidates, { top = item.top, height = item.height, key = item.label })
			elseif dragging.kind == "section" and item.kind == "header" then
				table.insert(candidates, { top = item.top, height = item.block, key = item.section })
			end
		end
		for index = 1, table.getn(candidates) do
			local c = candidates[index]
			if depth < c.top + c.height / 2 then
				return index, c.top
			end
		end
		local last = candidates[table.getn(candidates)]
		return table.getn(candidates) + 1, last and (last.top + last.height) or 0
	end

	local function Drop()
		local before = Target()
		local ordered = Ordered()
		if dragging.kind == "section" then
			local moving, rest = nil, {}
			for index = 1, table.getn(ordered) do
				if ordered[index].title == dragging.section then
					moving = ordered[index]
				end
			end
			-- The shown groups' order, the dragged one taken out and put back.
			local shownTitles = {}
			for index = 1, table.getn(layout) do
				if layout[index].kind == "header" then
					table.insert(shownTitles, layout[index].section)
				end
			end
			local target = shownTitles[before]
			for index = 1, table.getn(ordered) do
				if ordered[index].title ~= dragging.section then
					if target and ordered[index].title == target then
						table.insert(rest, moving)
					end
					table.insert(rest, ordered[index])
				end
			end
			if not target then
				table.insert(rest, moving)
			end
			ordered = rest
		else
			for index = 1, table.getn(ordered) do
				local section = ordered[index]
				if section.title == dragging.section then
					local shownLabels = {}
					for each = 1, table.getn(layout) do
						local item = layout[each]
						if item.kind == "row" and item.section == section.title then
							table.insert(shownLabels, item.label)
						end
					end
					local target = shownLabels[before]
					local moving, rest = nil, {}
					for each = 1, table.getn(section.rows) do
						if section.rows[each][1] == dragging.label then
							moving = section.rows[each]
						end
					end
					for each = 1, table.getn(section.rows) do
						local entry = section.rows[each]
						if entry[1] ~= dragging.label then
							if target and entry[1] == target then
								table.insert(rest, moving)
							end
							table.insert(rest, entry)
						end
					end
					if not target then
						table.insert(rest, moving)
					end
					section.rows = rest
				end
			end
		end
		SaveOrder(ordered)
	end

	local function StartDrag(kind, frame)
		if not Arranging() then
			return
		end
		dragging = { kind = kind, section = frame.section, label = frame.key }
		frame:SetAlpha(0.4)
		GameTooltip:Hide()
	end

	-- Dropped, the order is the same in both views: both drawn again.
	local function StopDrag(frame)
		if not dragging then
			return
		end
		Drop()
		dragging = nil
		mark:Hide()
		frame:SetAlpha(1)
		UpdateAll()
	end

	local function Header(index)
		local header = headers[index]
		if not header then
			header = CreateFrame("Frame", nil, content)
			header:SetWidth(STATS_WIDTH - 24)
			header:SetHeight(HEADER_HEIGHT)
			header.text = header:CreateFontString(nil, "OVERLAY")
			header.text:SetFont(SurvivorUI_FONT, 10 + FONT_BUMP, "OUTLINE")
			header.text:SetPoint("CENTER", header, "CENTER", 0, -2)
			header.left = Line(header, 1, 1, 1)
			header.left:SetHeight(1)
			header.left:SetPoint("LEFT", header, "LEFT", 0, -2)
			header.left:SetPoint("RIGHT", header.text, "LEFT", -6, 0)
			header.right = Line(header, 1, 1, 1)
			header.right:SetHeight(1)
			header.right:SetPoint("RIGHT", header, "RIGHT", 0, -2)
			header.right:SetPoint("LEFT", header.text, "RIGHT", 6, 0)
			header:EnableMouse(true)
			header:RegisterForDrag("LeftButton")
			header:SetScript("OnDragStart", function() StartDrag("section", this) end)
			header:SetScript("OnDragStop", function() StopDrag(this) end)
			header:SetScript("OnEnter", function()
				if Arranging() and not dragging then
					GameTooltip:SetOwner(this, "ANCHOR_RIGHT")
					GameTooltip:SetText(SurvivorUI_T(this.section), 1, 1, 1)
					GameTooltip:AddLine(SurvivorUI_T("Drag to move the whole group."), 0.6, 0.6, 0.65, 1)
					GameTooltip:Show()
				end
			end)
			header:SetScript("OnLeave", function() GameTooltip:Hide() end)
			headers[index] = header
		end
		return header
	end

	local function Row(index)
		local row = rows[index]
		if not row then
			row = CreateFrame("Button", nil, content)
			row:SetWidth(STATS_WIDTH - 24)
			row:SetHeight(ROW_MAX)
			row:EnableMouse(true)
			row:RegisterForDrag("LeftButton")
			row:SetScript("OnEnter", RowEnter)
			row:SetScript("OnLeave", function() GameTooltip:Hide() end)
			row:SetScript("OnDragStart", function() StartDrag("row", this) end)
			row:SetScript("OnDragStop", function() StopDrag(this) end)
			row.wash = row:CreateTexture(nil, "BACKGROUND")
			row.wash:SetTexture(FLAT)
			row.wash:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -1)
			row.wash:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 1)
			row.rule = row:CreateTexture(nil, "BORDER")
			row.rule:SetTexture(FLAT)
			row.rule:SetHeight(1)
			row.rule:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
			row.rule:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0)
			row.grip = row:CreateFontString(nil, "OVERLAY")
			row.grip:SetFont(SurvivorUI_FONT, 9 + FONT_BUMP)
			row.grip:SetPoint("LEFT", row, "LEFT", 0, 0)
			row.grip:SetTextColor(1, 0.82, 0)
			row.grip:SetText("::")
			row.label = row:CreateFontString(nil, "OVERLAY")
			row.label:SetFont(SurvivorUI_FONT, 11 + FONT_BUMP)
			row.label:SetPoint("LEFT", row, "LEFT", 2, 0)
			row.label:SetTextColor(0.82, 0.82, 0.82)
			row.value = row:CreateFontString(nil, "OVERLAY")
			row.value:SetFont(SurvivorUI_FONT, 11 + FONT_BUMP)
			row.value:SetPoint("RIGHT", row, "RIGHT", -2, 0)
			rows[index] = row
		end
		return row
	end

	UpdateStats = function()
		local s = Stats()
		local arranging = Arranging()

		if headline then
			if s then
				headline:SetText(Pct(s.dmg - 1))
				headlineCaption:SetText("|cffa0a0a0"..SurvivorUI_T("Damage").."  \194\183  "..SurvivorUI_T("Health")..":|r |cff4da6ff"..string.format("%.0f", s.hp).."|r")
			else
				headline:SetText("-")
				headlineCaption:SetText(SurvivorUI_T("|cffa0a0a0Start a run to see its numbers|r"))
			end
		end

		-- What shows (Visible). The panel: its title's strip or none (Frame),
		-- and its groups' titles, or none but while arranging (faint then, to
		-- drag a group by).
		local ordered, shown, counts = Visible(s, arranging)
		local top, titles = 0, true
		if alone then
			top, titles = Frame()
		end

		-- Rows as tall as the room allows, and the type to match; in the panel,
		-- slim rows and the panel as tall as they make it, unless sized by the
		-- player: then the rows fill the room it was given, the type with them.
		local headerHeight = alone and PANEL_HEADER or HEADER_HEIGHT
		local frameWidth = alone and stats:GetWidth() or STATS_WIDTH
		local width = frameWidth - (alone and 8 or 24)
		content:SetWidth(width)
		local rowHeight, fontSize
		local sized = alone and (SavedSize() or sizing)
		if alone and not sized then
			rowHeight, fontSize = PANEL_ROW, 10
		elseif alone then
			-- Sized: the rows as tall as the size makes them (SizedLook).
			rowHeight, fontSize = SizedLook(counts, titles or arranging)
		else
			local room = scroll:GetHeight() - counts.headers * headerHeight
			local most = sized and 26 or ROW_MAX
			rowHeight = most
			if counts.rows > 0 and room > 0 then
				rowHeight = math.max(ROW_MIN, math.min(most, math.floor(room / counts.rows)))
			end
			fontSize = math.max(8, math.min(sized and 15 or 11, rowHeight - 3))
		end
		-- In the pane, the text size set in the options' Character pane tab, on top.
		if not alone then
			fontSize = math.max(6, fontSize + (SurvivorUIDB and tonumber(SurvivorUIDB.paneStatsStep) or 0))
		end
		-- Chinese characters stand as tall as the type: no taller than the row.
		if SurvivorUI_Translated() then
			fontSize = math.min(fontSize, rowHeight - 2)
		end

		local y = 0
		local headerCount, rowCount = 0, 0
		layout = {}
		for index = 1, table.getn(ordered) do
			local section = ordered[index]
			local visible = shown[index]

			if table.getn(visible) > 0 then
				local color = section.color
				local headerItem
				if titles or arranging then
					headerCount = headerCount + 1
					local header = Header(headerCount)
					header:SetWidth(width)
					header:SetHeight(headerHeight)
					header:ClearAllPoints()
					header:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
					header.text:SetText(SurvivorUI_T(section.title))
					header.text:SetTextColor(color[1], color[2], color[3])
					header.left:SetVertexColor(color[1], color[2], color[3], 0.6)
					header.right:SetVertexColor(color[1], color[2], color[3], 0.6)
					header.section = section.title
					if not (dragging and dragging.section == section.title and dragging.kind == "section") then
						header:SetAlpha(titles and 1 or 0.5)
					end
					header:Show()
					headerItem = { kind = "header", section = section.title, top = y, height = headerHeight }
					table.insert(layout, headerItem)
					y = y + headerHeight
				end

				for each = 1, table.getn(visible) do
					local entry = visible[each]
					rowCount = rowCount + 1
					local row = Row(rowCount)
					row:SetWidth(width)
					row:SetHeight(rowHeight)
					local face = fontSize..(alone and "o" or "")
					if row.face ~= face then
						row.face = face
						row.label:SetFont(SurvivorUI_FONT, fontSize + FONT_BUMP, alone and "OUTLINE" or "")
						row.value:SetFont(SurvivorUI_FONT, fontSize + FONT_BUMP, alone and "OUTLINE" or "")
					end
					-- The panel: the row washed in its number's color (its group's
					-- unless chosen), label too; the pane's in its group's.
					local r, g, b = color[1], color[2], color[3]
					if alone then
						r, g, b = SurvivorUI_StatColor(entry[1], color)
						row.wash:SetVertexColor(r, g, b, 0.07)
						row.rule:SetVertexColor(r, g, b, 0.28)
						row.wash:Show()
						row.rule:Show()
						row.label:SetTextColor(r, g, b)
					else
						row.wash:Hide()
						row.rule:Hide()
						row.label:SetTextColor(0.82, 0.82, 0.82)
					end
					local value = s and entry[2](s) or "-"
					row:ClearAllPoints()
					row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
					row.label:SetText(SurvivorUI_StatName(entry[1]))
					row.value:SetText(value)
					row.value:SetTextColor(r, g, b)
					row.title = SurvivorUI_StatName(entry[1]).." "..value
					row.text = entry[3]
					row.section, row.key = section.title, entry[1]
					-- Arranging: a grip, the label moved off it, hidden rows faint.
					row.label:ClearAllPoints()
					if arranging then
						row.grip:Show()
						row.label:SetPoint("LEFT", row, "LEFT", 12, 0)
					else
						row.grip:Hide()
						row.label:SetPoint("LEFT", row, "LEFT", 2, 0)
					end
					if not (dragging and dragging.label == entry[1]) then
						row:SetAlpha(Hidden(entry[1]) and 0.3 or 1)
					end
					row:Show()
					table.insert(layout, { kind = "row", section = section.title, label = entry[1], top = y, height = rowHeight })
					y = y + rowHeight
				end
				if headerItem then
					headerItem.block = y - headerItem.top
				end
			end
		end

		for index = headerCount + 1, table.getn(headers) do
			headers[index]:Hide()
		end
		for index = rowCount + 1, table.getn(rows) do
			rows[index]:Hide()
		end

		content:SetHeight(math.max(10, y))
		-- The panel as tall as its rows. Sized, they fill its size; should more
		-- show than its size holds at their smallest, it grows to hold them all
		-- (past its bottom they would only scroll, with nothing to say so).
		if alone and not sizing then
			stats:SetHeight(top + math.max(10, y) + 6)
		end
		scrollRange = math.max(0, y - scroll:GetHeight())
		if scrollOffset > scrollRange then
			scrollOffset = scrollRange
			scroll:SetVerticalScroll(scrollOffset)
		end
	end
	view.Update = UpdateStats

	-- The numbers keep themselves current while shown; the mark follows a
	-- drag at once.
	local statsElapsed, wasArranging = 0, nil
	stats:SetScript("OnUpdate", function()
		if dragging then
			local _, top = Target()
			mark:ClearAllPoints()
			mark:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -top + 1)
			mark:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, -top + 1)
			mark:Show()
		end
		statsElapsed = statsElapsed + arg1
		local arranging = Arranging() and true or false
		if statsElapsed < 0.3 and arranging == wasArranging then
			return
		end
		statsElapsed = 0
		wasArranging = arranging
		if not dragging then
			UpdateStats()
		end
	end)

	if alone then
		-- The panel's place: where it was left, or first right of the character
		-- window; moved by its top strip (Mover.lua), Stats on its card.
		local function SavePlace()
			DB().statsLeft = math.floor(stats:GetLeft() + 0.5)
			DB().statsTop = math.floor(stats:GetTop() + 0.5)
		end

		local function Place()
			stats:ClearAllPoints()
			if DB().statsLeft and DB().statsTop then
				stats:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", DB().statsLeft, DB().statsTop)
			else
				-- First at the top of the screen, right of This Run.
				stats:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 256, -13)
			end
		end

		-- Its size: the one dragged to, or its first width with the height its
		-- rows make.
		local function Size()
			local size = SavedSize()
			stats:SetWidth(size and size[1] or PANEL_WIDTH)
			if size then
				stats:SetHeight(size[2])
			end
			scrollOffset = 0
			scroll:SetVerticalScroll(0)
		end

		-- Its scale (the options, Stats panel: Size), place and size, shown
		-- while the module is on.
		function view.Apply()
			stats:SetScale(SurvivorUI_PartScale and SurvivorUI_PartScale("stats") or 1)
			Place()
			Size()
			if PanelOn() then
				stats:Show()
				UpdateStats()
			else
				stats:Hide()
			end
		end

		-- The panel takes the size it is dragged to by its bottom right corner:
		-- a grip shows there under the mouse. The rows and their type follow
		-- the room. Right click the grip for the first size again.
		stats:SetResizable(true)
		if stats.SetMinResize then
			stats:SetMinResize(150, 120)
			stats:SetMaxResize(520, 900)
		end
		local corner = CreateFrame("Button", nil, stats)
		corner:SetWidth(16)
		corner:SetHeight(16)
		corner:SetPoint("BOTTOMRIGHT", stats, "BOTTOMRIGHT", -1, 1)
		corner:SetFrameLevel(stats:GetFrameLevel() + 20)
		corner.noHoverOutline = true
		corner:RegisterForClicks("RightButtonUp")
		-- Three gold strokes, a corner's grip, faint until the mouse is on it.
		corner.lines = {}
		for index = 1, 3 do
			local line = corner:CreateTexture(nil, "OVERLAY")
			line:SetTexture(FLAT)
			line:SetVertexColor(1, 0.82, 0, 1)
			line:SetHeight(2)
			line:SetWidth(4 * index + 2)
			line:SetPoint("BOTTOMRIGHT", corner, "BOTTOMRIGHT", 0, (index - 1) * 4)
			table.insert(corner.lines, line)
		end
		corner:SetAlpha(0)
		corner:SetScript("OnEnter", function()
			this:SetAlpha(1)
			GameTooltip:SetOwner(this, "ANCHOR_RIGHT")
			GameTooltip:SetText(SurvivorUI_T("Drag to resize"), 1, 1, 1)
			GameTooltip:AddLine(SurvivorUI_T("Right click: the first size again."), 0.7, 0.7, 0.7)
			GameTooltip:Show()
		end)
		corner:SetScript("OnLeave", function()
			if not sizing then
				this:SetAlpha(0)
			end
			GameTooltip:Hide()
		end)
		corner:SetScript("OnMouseDown", function()
			if arg1 == "LeftButton" then
				sizing = true
				GameTooltip:Hide()
				stats:StartSizing("BOTTOMRIGHT")
			end
		end)
		corner:SetScript("OnMouseUp", function()
			if not sizing then
				return
			end
			stats:StopMovingOrSizing()
			sizing = false
			DB().statsPanelSize = { math.floor(stats:GetWidth() + 0.5), math.floor(stats:GetHeight() + spared + 0.5) }
			-- Its place kept as it now stands.
			SavePlace()
			this:SetAlpha(MouseIsOver(this) and 1 or 0)
			UpdateStats()
		end)
		corner:SetScript("OnClick", function()
			DB().statsPanelSize = nil
			Size()
			UpdateStats()
		end)
		stats:SetScript("OnSizeChanged", function()
			if sizing then
				UpdateStats()
			end
		end)

		if SurvivorUI_RegisterMover then
			view.handle = SurvivorUI_RegisterMover(grip, "Stats", SavePlace, stats, function()
				DB().statsLeft, DB().statsTop = nil, nil
				Place()
			end)
		end
	else
		-- In the pane: its right side, the pane as wide as both; or off, the
		-- hero and the slots alone.
		function view.Apply()
			if StatsInPane() then
				stats:ClearAllPoints()
				stats:SetPoint("TOPLEFT", panel, "TOPLEFT", ART_WIDTH + 1, 0)
				stats:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", 0, 0)
				stats:SetFrameLevel(panel:GetFrameLevel() + 1)
				panel:SetWidth(ART_WIDTH + STATS_WIDTH)
				divider:Show()
				stats:Show()
				scrollOffset = 0
				scroll:SetVerticalScroll(0)
				UpdateStats()
			else
				panel:SetWidth(ART_WIDTH)
				divider:Hide()
				stats:Hide()
			end
		end
	end

	table.insert(views, view)
	return view
end

local panelView = MakeView(true)

UpdateAll = function()
    if panelView.frame:IsVisible() then panelView.Update() end
end

SurvivorUI_Grounds = SurvivorUI_Grounds or {}
function SurvivorUI_Grounds.stats()
	local db = SurvivorUIDB
	if db and db.noBackgrounds and not (db.noBackgroundsOff and db.noBackgroundsOff.stats) then
		panelView.fill:Hide()
	else
		panelView.fill:Show()
	end
end

-- The Stats panel as it draws itself now, for the options' preview (its
-- tab): { width, top (the rows' top: under the title's strip, or without
-- it), row and font (the rows' height and type), head (a group's title's
-- height, 0 without them), header, ground (its shade, unless No backgrounds
-- takes it), groups = { { title, color, rows = { { label, name, value, r,
-- g, b } } } } }. The run's numbers, or sample's (AZS_STATS's keys) while
-- there is no run.
function SurvivorUI_StatsPanelLook(sample)
	local s = Stats()
	if not s and sample then
		s = setmetatable({}, { __index = function(_, key) return sample[key] or 0 end })
	end
	local ordered, shown, counts = Visible(s, false)
	local header, titles = HeaderOn(), GroupTitlesOn()
	local db = DB()
	local look = { header = header, top = header and TOPS.title or TOPS.bare, head = titles and PANEL_HEADER or 0,
		row = PANEL_ROW, font = 10, width = PANEL_WIDTH, groups = {},
		ground = not (db.noBackgrounds and not (db.noBackgroundsOff and db.noBackgroundsOff.stats)) }
	local size = db.statsPanelSize
	if size then
		look.width = size[1] or PANEL_WIDTH
		look.row, look.font = SizedRows((size[2] or 0) - TOPS.title - 6 - counts.fullHeaders * PANEL_HEADER, counts.fullRows)
	end
	if SurvivorUI_Translated() then
		look.font = math.min(look.font, look.row - 2)
	end
	for index = 1, table.getn(ordered) do
		local visible = shown[index]
		if table.getn(visible) > 0 then
			local section = ordered[index]
			local group = { title = section.title, color = section.color, rows = {} }
			for each = 1, table.getn(visible) do
				local entry = visible[each]
				local r, g, b = SurvivorUI_StatColor(entry[1], section.color)
				table.insert(group.rows, { label = entry[1], name = SurvivorUI_StatName(entry[1], true),
					value = s and entry[2](s) or "-", r = r, g = g, b = b })
			end
			table.insert(look.groups, group)
		end
	end
	return look
end

function SurvivorUI_StatsPanel()
	return PanelOn()
end

-- Switched, or set to `on`.
function SurvivorUI_ToggleStatsPanel(on)
	if on == nil then
		on = not PanelOn()
	end
	DB().statsPanel = on and true or false
	panelView.Apply()
end

function SurvivorUI_StatsScale()
	panelView.Apply()
end

	-- The panel is independent of AZSInspect: initialize its saved state and
	-- show it whenever its own Stats Panel option is enabled.
	Migrate()
	panelView.Apply()

	local loader = CreateFrame("Frame")
	loader:RegisterEvent("PLAYER_ENTERING_WORLD")
	loader:SetScript("OnEvent", function()
		Migrate()
		panelView.Apply()
	end)

-- The Stats panel comes back by itself: the game puts frames away as a match
-- closes and another starts, and nothing else would show it again.
local keeper = CreateFrame("Frame")
local keepElapsed = 0
keeper:SetScript("OnUpdate", function()
	keepElapsed = keepElapsed + arg1
	if keepElapsed < 0.5 then
		return
	end
	keepElapsed = 0
	if SurvivorUIDB and PanelOn() and not panelView.frame:IsShown() then
		panelView.Apply()
	end
end)
end

-- The feature setting is now reliable: SurvivorUI has loaded its saved
-- variables before this event is delivered.
local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("ADDON_LOADED")
initFrame:SetScript("OnEvent", function()
	if arg1 ~= "SurvivorUI" then return end
	initFrame:UnregisterEvent("ADDON_LOADED")
	InitializeRebornPane()
	InitializeRebornStatsPanel()
end)
