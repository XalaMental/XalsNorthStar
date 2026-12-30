-- Xal's North Star: skins for Polestar's arrow, added through Polestar's
-- public Skin API. There is one for each of Polestar's six built-in looks: the
-- rest of Polestar keeps that look, and the arrow becomes an ornate north star
-- medallion with an arrowhead circling it.
--
-- Polestar draws and turns the arrowhead (the skin's "dart" art, whose head
-- sits out at the rim of its square) and colors it. This adds the medallion and
-- the arrowhead's shine through the skins' arrow hook.

local ADDON_NAME, ns = ...

local Theme = Polestar and Polestar.Theme
if not (Theme and Theme.RegisterSkin) then return end

local TEXTURES = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Textures\\"
local PICK = "ui.skinVariants." -- plus a skin's id: where Polestar keeps its star

-- Polestar's built-in looks (base), in its own order, and our skin on each.
-- medallion: the art under the map pins that a game look has of its own, which
-- Polestar leaves out of a skin built on it unless the skin gives it.
local LOOKS = {
	{ base = "polestar", id = "xalsnorthstar_polestar", name = "Polestar" },
	{ base = "halo", id = "xalsnorthstar_halo", name = "Halo" },
	{ base = "hearth", id = "xalsnorthstar_hearth", name = "Hearth" },
	{ base = "forever", id = "xalsnorthstar", name = "WoW Forever",
		medallion = "atlas:UI-QuestPoiCampaign-QuestNumber" },
	{ base = "blizzard", id = "xalsnorthstar_blizzard", name = "Blizzard",
		medallion = "atlas:UI-QuestPoi-QuestNumber" },
	{ base = "classic", id = "xalsnorthstar_classic", name = "Classic",
		medallion = "Interface\\Minimap\\UI-Minimap-Background" },
}
local FALLBACK = "forever" -- the look given to a player whose skin we don't match
local OURS = {} -- our skin ids Polestar accepted
local BY_BASE = {} -- built-in look -> our skin on it

-- Sizes are the arrow design's own units; the dial is scaled up by SCALE to
-- show them at that size, which also moves Polestar's text down clear of them.
local SCALE = 1.9
local function U(units) return units / SCALE end
local DART, MEDAL = U(160), U(84)
local ARROW = U(122) -- a family arrow's square (its pointer and its still center)
local HIDDEN_DART = 1 -- Polestar's arrowhead, squeezed to nothing behind a family arrow
local NAME_TOP = 62 -- with the yards inside the Ring, how far under its middle the name starts
local POLESTAR_DART = 54 -- Polestar's own dart size, given back when the skin is left

-- Two kinds of choice. A star: art is the medallion on the arrow, mini the same
-- sized for the minimap, and Polestar's own arrowhead circles it. An arrow
-- (arrow = true, the family arrows shared by Xal's addons): pointer is the piece
-- that turns and art, when there is one, the piece that stays still; each is a
-- 122-unit square whose middle is the turn point, and Polestar's arrowhead is
-- hidden behind them. The Ring (inside = true) also takes the yards into its
-- middle, with the name under it.
local STARS = {
	{ id = "openarc", name = "Open arc", arrow = true, pointer = "OpenArcPointer", art = "OpenArcCenter" },
	{ id = "needle", name = "Needle", arrow = true, pointer = "NeedlePointer" },
	{ id = "ring", name = "Ring", arrow = true, pointer = "GemRingPointer", art = "GemRingCenter", inside = true },
	{ id = "crystal", name = "Crystal Star", art = "MedalCrystal", mini = "MiniCrystal" },
	{ id = "peak", name = "Star Over the Peak", art = "MedalPeak", mini = "MiniPeak" },
	{ id = "compass", name = "Star Compass", art = "MedalCompass", mini = "MiniCompass" },
	{ id = "aurora", name = "Aurora Star", art = "MedalAurora", mini = "MiniAurora" },
	{ id = "lodestar", name = "Lodestar", art = "MedalLodestar", mini = "MiniLodestar" },
}
local BY_ID = {}
for _, star in ipairs(STARS) do
	for _, key in ipairs({ "art", "mini", "pointer" }) do
		if star[key] then star[key] = TEXTURES .. star[key] end
	end
	BY_ID[star.id] = star
end
local DEFAULT = BY_ID.openarc -- until the player picks another
local BUTTON = BY_ID.peak -- the minimap button's art
ns.STARS, ns.DEFAULT, ns.BUTTON = STARS, DEFAULT, BUTTON

function ns.SkinInUse()
	return OURS[Theme.SkinId()] == true
end

-- True when the player's skin is neither one of ours nor a look we have a
-- version of (Polestar's extra skins, or another addon's).
function ns.SkinUnmatched()
	local current = Theme.SkinId()
	return not (OURS[current] or BY_BASE[current])
end

-- Our skin for this player: the one in use, else the one on the look they are
-- on (a built-in look's id is its base), else the fallback.
function ns.TargetSkin()
	local current = Theme.SkinId()
	if OURS[current] then return current end
	return BY_BASE[current] or BY_BASE[FALLBACK]
end

-- The star in use, or the one that will be when our skin is picked.
function ns.CurrentStar()
	local pick
	local target = ns.TargetSkin()
	if ns.SkinInUse() and Theme.SkinVariant then
		pick = Theme.SkinVariant(target)
	elseif target and Polestar.Get then
		pick = Polestar.Get(PICK .. target)
	end
	return BY_ID[pick] or DEFAULT
end

-- True when Polestar's arrow style is set to something other than the skin's own,
-- which would keep the medallion from showing.
function ns.ArrowStyleHidesStar()
	local style = Polestar.Get and Polestar.Get("nav.arrowStyle")
	return style ~= nil and style ~= "skin" and style ~= "halo" and style ~= "hearth"
end

-- Picks a star from our own panel, on every one of our skins so it follows the
-- player between looks, then turns on the skin matching their look. This uses
-- Polestar's settings call (the Skin API has none for choosing), so it is checked
-- for first: the Variant row in Polestar's settings does the same job.
function ns.ChooseStar(id)
	local target = ns.TargetSkin()
	if not (Polestar.Set and BY_ID[id] and target) then return false end
	for skin in pairs(OURS) do
		Polestar.Set(PICK .. skin, id)
	end
	if Theme.SkinId() ~= target then Polestar.Set("ui.skin", target) end
	return true
end

local look -- our pieces on Polestar's dial, made once
local parts -- Polestar's arrow parts, from the hook

local function Build(dial)
	look = CreateFrame("Frame", nil, dial)
	look:SetAllPoints(dial)

	-- Under the arrowhead, which Polestar draws on the ARTWORK layer.
	look.medal = dial:CreateTexture(nil, "BORDER")
	look.medal:SetSize(MEDAL, MEDAL)
	look.medal:SetPoint("CENTER", dial, "CENTER")
	look.medal:Hide()
	look.shine = dial:CreateTexture(nil, "ARTWORK", nil, 2)
	look.shine:SetTexture(TEXTURES .. "DartShine")
	look.shine:Hide()
	-- the family arrows' turning piece, over their still center
	look.pointer = dial:CreateTexture(nil, "ARTWORK", nil, 3)
	look.pointer:SetSize(ARROW, ARROW)
	look.pointer:SetPoint("CENTER", dial, "CENTER")
	look.pointer:Hide()
end

-- Shows the pieces that belong to this choice, or none (star nil, or shown false).
local function ShowPieces(shown, star)
	shown = shown and star ~= nil
	look.medal:SetShown(shown and star.art ~= nil)
	look.shine:SetShown(shown and not star.arrow)
	look.pointer:SetShown(shown and star.arrow == true)
end

-- Polestar's arrowhead goes back to normal, for a star or when the skin is left.
local function GiveBackDart()
	parts.dart:SetAlpha(1)
	parts.dartEdge:SetAlpha(1)
end

-- "132 yd" on two lines ("132" over "yd"), so it fits inside the Ring.
local splitting = false
local function Split(text)
	if splitting then return end
	local value = text:GetText()
	if type(value) ~= "string" then return end
	local number, unit = value:match("^([%d%.,]+) (%S+)$")
	if not number then return end
	splitting = true
	text:SetText(number .. "\n" .. unit)
	splitting = false
end

-- Puts the yards in the middle of the Ring and the name under it, or (inside
-- false) lays them out under the dial again, as Polestar does. Polestar lays
-- its text out again on its own now and then, so this is checked every frame.
local function TextInside(inside)
	local dist, label, dial = parts.distance, parts.label, parts.dial
	if not (dist and label) then return end
	if inside then
		look.textMoved = true
		local point, relative = dist:GetPoint(1)
		if point ~= "CENTER" or relative ~= dial then
			dist:ClearAllPoints()
			dist:SetPoint("CENTER", dial, "CENTER")
		end
		local _, labelRelative, _, _, y = label:GetPoint(1)
		if labelRelative ~= dial or math.abs((y or 0) + NAME_TOP) > 0.5 then
			label:ClearAllPoints()
			label:SetPoint("TOP", dial, "CENTER", 0, -NAME_TOP)
		end
		Split(dist)
	elseif look.textMoved then
		look.textMoved = false
		dist:ClearAllPoints()
		dist:SetPoint("TOP", dial, "BOTTOM", 0, -12)
		label:ClearAllPoints()
		label:SetPoint("TOP", dist, "BOTTOM", 0, -5)
		local value = dist:GetText()
		if type(value) == "string" then dist:SetText((value:gsub("\n", " "))) end
	end
end

local function Leave()
	if not look then return end
	look.inside = false
	TextInside(false)
	ShowPieces(false)
	look:Hide()
	parts.dial:SetScale(1)
	parts.dart:SetSize(POLESTAR_DART, POLESTAR_DART)
	GiveBackDart()
end

-- Polestar turns its arrow from where the character faces. The family arrows
-- point the way the minimap's line runs, so the facing is added back unless the
-- minimap turns with the character.
local function MapTurn(turn)
	if GetCVar("rotateMinimap") == "1" then return turn end
	return turn + (GetPlayerFacing() or 0)
end

-- Runs while the arrow is on screen: follows Polestar's dart (shown only while
-- it points the way) and the star picked in Polestar's skin settings.
local function Follow()
	local skin = Theme.SkinId()
	if not OURS[skin] then return Leave() end
	local dial, dart = parts.dial, parts.dart
	if math.abs(dial:GetScale() - SCALE) > 0.001 then dial:SetScale(SCALE) end

	local pick = Theme.SkinVariant and Theme.SkinVariant(skin) or DEFAULT.id
	local star = BY_ID[pick] or DEFAULT
	if pick ~= look.pick then
		look.pick = pick
		GiveBackDart()
		if star.art then
			look.medal:SetTexture(star.art)
			local size = star.arrow and ARROW or MEDAL
			look.medal:SetSize(size, size)
		end
		if star.arrow then look.pointer:SetTexture(star.pointer) end
	end

	-- A star leaves Polestar's own arrowhead circling it; a family arrow takes its
	-- place, so Polestar's is squeezed to nothing and faded out (Polestar tints it
	-- again from time to time, so this is kept up every frame).
	local want = star.arrow and HIDDEN_DART or DART
	if math.abs(dart:GetWidth() - want) > 0.1 then dart:SetSize(want, want) end
	if star.arrow then
		if dart:GetAlpha() > 0 then dart:SetAlpha(0) end
		if parts.dartEdge:GetAlpha() > 0 then parts.dartEdge:SetAlpha(0) end
	end

	look.inside = star.inside == true
	TextInside(look.inside)

	local shown = dart:IsShown()
	ShowPieces(shown, star)
	if shown then
		local turn = dart.GetRotation and dart:GetRotation()
		if star.arrow then
			if turn then look.pointer:SetRotation(MapTurn(turn)) end
		else
			look.shine:ClearAllPoints()
			look.shine:SetAllPoints(dart)
			if turn then look.shine:SetRotation(turn) end
		end
	end
end

-- Polestar calls this each time it paints the arrow in this skin.
local function OnArrow(_, _, arrowParts)
	if not (arrowParts and arrowParts.dial and arrowParts.dart) then return end
	parts = arrowParts
	if not look then
		Build(parts.dial)
		-- each time Polestar writes the distance, it goes on two lines while the Ring is picked
		if parts.distance then
			hooksecurefunc(parts.distance, "SetText", function(text)
				if look.inside then Split(text) end
			end)
		end
	end
	look.pick = nil
	look:Show()
	look:SetScript("OnUpdate", Follow)
	Follow()
end

local variants = {}
for i, star in ipairs(STARS) do
	variants[i] = { id = star.id, name = star.name }
end

for _, entry in ipairs(LOOKS) do
	local ok, why = Theme.RegisterSkin(entry.id, {
		api = 2,
		name = "North Star: " .. entry.name,
		addon = ADDON_NAME,
		author = "Xal",
		desc = "The " .. entry.name .. " look with a north star medallion arrow. Pick your star.",
		base = entry.base, -- everything but the arrow looks like this built-in skin
		arrow = "halo", -- the style that draws a skin's own dart
		media = { dart = TEXTURES .. "Dart", dartEdge = TEXTURES .. "DartEdge", medallion = entry.medallion },
		variants = variants,
		defaultVariant = DEFAULT.id,
		hooks = { arrow = OnArrow },
		onLeave = Leave,
	})
	if ok then
		OURS[entry.id], BY_BASE[entry.base] = true, entry.id
	else
		print("|cff33ff99Xal's North Star:|r Polestar couldn't add the " .. entry.name .. " skin: " .. tostring(why))
	end
end
