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
local POLESTAR_DART = 54 -- Polestar's own dart size, given back when the skin is left

-- art: the medallion on the arrow; mini: the same, sized for the minimap.
local STARS = {
	{ id = "crystal", name = "Crystal Star", art = "MedalCrystal", mini = "MiniCrystal" },
	{ id = "peak", name = "Star Over the Peak", art = "MedalPeak", mini = "MiniPeak" },
	{ id = "compass", name = "Star Compass", art = "MedalCompass", mini = "MiniCompass" },
	{ id = "aurora", name = "Aurora Star", art = "MedalAurora", mini = "MiniAurora" },
	{ id = "lodestar", name = "Lodestar", art = "MedalLodestar", mini = "MiniLodestar" },
}
local BY_ID = {}
for _, star in ipairs(STARS) do
	star.art, star.mini = TEXTURES .. star.art, TEXTURES .. star.mini
	BY_ID[star.id] = star
end
local DEFAULT = BY_ID.peak -- until the player picks another; also the minimap button's art
ns.STARS, ns.DEFAULT = STARS, DEFAULT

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
	look.pieces = { look.medal, look.shine }
end

local function ShowPieces(shown)
	for _, piece in ipairs(look.pieces) do
		piece:SetShown(shown)
	end
end

local function Leave()
	if not look then return end
	ShowPieces(false)
	look:Hide()
	parts.dial:SetScale(1)
	parts.dart:SetSize(POLESTAR_DART, POLESTAR_DART)
end

-- Runs while the arrow is on screen: follows Polestar's dart (shown only while
-- it points the way) and the star picked in Polestar's skin settings.
local function Follow()
	local skin = Theme.SkinId()
	if not OURS[skin] then return Leave() end
	local dial, dart = parts.dial, parts.dart
	if math.abs(dial:GetScale() - SCALE) > 0.001 then dial:SetScale(SCALE) end
	if math.abs(dart:GetWidth() - DART) > 0.1 then dart:SetSize(DART, DART) end

	local pick = Theme.SkinVariant and Theme.SkinVariant(skin) or DEFAULT.id
	if pick ~= look.pick then
		look.pick = pick
		look.medal:SetTexture((BY_ID[pick] or DEFAULT).art)
	end

	local shown = dart:IsShown()
	ShowPieces(shown)
	if shown then
		look.shine:ClearAllPoints()
		look.shine:SetAllPoints(dart)
		if dart.GetRotation then look.shine:SetRotation(dart:GetRotation()) end
	end
end

-- Polestar calls this each time it paints the arrow in this skin.
local function OnArrow(_, _, arrowParts)
	if not (arrowParts and arrowParts.dial and arrowParts.dart) then return end
	parts = arrowParts
	if not look then Build(parts.dial) end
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
