-- Xal's North Star: the picker, opened from the minimap button. The three arrows
-- in a row and the five stars under them, each as a picture; clicking one puts it
-- on the arrow right away. Under them, any notes the player needs and the link
-- for asking for more skins.

local _, ns = ...

local WIDTH = 520
local STEP, ICON = 96, 76
local ARROWS_TOP, STARS_TOP = 58, 186 -- where each row of pictures starts
local NOTES_TOP = 296 -- where the notes and link start, under the star names
local GAP, BOTTOM = 8, 18
local GOLD = { 1, 0.82, 0 }
local DISCORD_URL = "https://discord.gg/9SwrQDJeCe"

local STYLE_NOTE = "|cffff4040To see it, set Polestar's arrow style to The skin's arrow.|r"
local SKIN_NOTE = "We don't match your current skin yet, so picking a star switches you to the "
	.. "WoW Forever look. Want yours added? Ask on my Discord."

local panel
local choices = {}

StaticPopupDialogs["XALSNORTHSTAR_DISCORD"] = {
	text = "Copy this link (Ctrl+C):",
	button1 = "Close",
	hasEditBox = true,
	editBoxWidth = 260,
	OnShow = function(self, data)
		local box = self.editBox or self.EditBox
		box:SetText(data)
		box:HighlightText()
		box:SetFocus()
	end,
	EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}

local function Refresh()
	local current = ns.SkinInUse() and ns.CurrentStar()
	for _, choice in ipairs(choices) do
		local picked = choice.star == current
		choice.glow:SetShown(picked)
		for _, picture in ipairs(choice.pictures) do
			picture:SetAlpha((picked or not current) and 1 or 0.65)
		end
		if picked then
			choice.label:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
		else
			choice.label:SetTextColor(0.9, 0.9, 0.9)
		end
	end

	local notes = {}
	if ns.SkinUnmatched() then notes[#notes + 1] = SKIN_NOTE end
	if ns.ArrowStyleHidesStar() then notes[#notes + 1] = STYLE_NOTE end
	panel.note:SetText(table.concat(notes, "\n\n"))
	panel.note:SetShown(#notes > 0)

	local linkTop = NOTES_TOP
	if #notes > 0 then linkTop = linkTop + panel.note:GetStringHeight() + GAP end
	panel.link:ClearAllPoints()
	panel.link:SetPoint("TOP", 0, -linkTop)
	panel:SetHeight(linkTop + panel.link:GetHeight() + BOTTOM)
end

local function Build()
	panel = CreateFrame("Frame", "XalsNorthStarPicker", UIParent, "BackdropTemplate")
	panel:SetWidth(WIDTH) -- Refresh sets the height to fit the notes
	panel:SetFrameStrata("DIALOG")
	panel:SetClampedToScreen(true)
	panel:EnableMouse(true)
	panel:SetBackdrop({
		bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
		edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
		tile = true, tileSize = 32, edgeSize = 32,
		insets = { left = 11, right = 11, top = 11, bottom = 11 },
	})
	panel:Hide()
	tinsert(UISpecialFrames, "XalsNorthStarPicker") -- Escape closes it

	local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	title:SetPoint("TOP", 0, -17)
	title:SetText("Choose your arrow")

	local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", -5, -5)

	-- the arrows, then the stars: a heading and a row of pictures for each
	local function Heading(text, top)
		local heading = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		heading:SetPoint("TOPLEFT", 22, -top + 16)
		heading:SetText(text)
	end
	Heading("Arrows", ARROWS_TOP)
	Heading("Stars", STARS_TOP)

	local rows = { arrows = {}, stars = {} }
	for _, star in ipairs(ns.STARS) do
		local row = star.arrow and rows.arrows or rows.stars
		row[#row + 1] = star
	end
	for _, spec in ipairs({ { rows.arrows, ARROWS_TOP }, { rows.stars, STARS_TOP } }) do
		local list, top = spec[1], spec[2]
		local left = (WIDTH - STEP * #list) / 2
		for i, star in ipairs(list) do
			local button = CreateFrame("Button", nil, panel)
			button:SetSize(ICON, ICON)
			button:SetPoint("TOPLEFT", left + (i - 1) * STEP + (STEP - ICON) / 2, -top)

			local glow = button:CreateTexture(nil, "BACKGROUND")
			glow:SetTexture("Interface\\AddOns\\XalsNorthStar\\Textures\\Glow")
			glow:SetBlendMode("ADD")
			glow:SetVertexColor(GOLD[1], GOLD[2], GOLD[3])
			glow:SetSize(ICON * 1.5, ICON * 1.5)
			glow:SetPoint("CENTER")

			-- a star is one picture; an arrow is its still center with its turning
			-- piece over it (the arrows' pictures have empty margins, so they are
			-- drawn a little larger to fill the same space)
			local pictures = {}
			local function Picture(file, sublevel)
				local picture = button:CreateTexture(nil, "ARTWORK", nil, sublevel)
				picture:SetTexture(file)
				if star.arrow then
					picture:SetSize(ICON * 1.25, ICON * 1.25)
					picture:SetPoint("CENTER")
				else
					picture:SetAllPoints()
				end
				pictures[#pictures + 1] = picture
			end
			if star.art then Picture(star.art, 0) end
			if star.arrow then Picture(star.pointer, 1) end

			local label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			label:SetPoint("TOP", button, "BOTTOM", 0, -4)
			label:SetWidth(STEP - 4)
			label:SetText(star.name)

			button:SetScript("OnEnter", function()
				for _, picture in ipairs(pictures) do picture:SetAlpha(1) end
			end)
			button:SetScript("OnLeave", Refresh)
			button:SetScript("OnClick", function()
				ns.ChooseStar(star.id)
				Refresh()
			end)
			choices[#choices + 1] = { star = star, pictures = pictures, glow = glow, label = label }
		end
	end

	panel.note = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	panel.note:SetPoint("TOP", 0, -NOTES_TOP)
	panel.note:SetWidth(WIDTH - 40)

	local link = CreateFrame("Button", nil, panel)
	local text = link:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	text:SetPoint("CENTER")
	text:SetText("Want another skin? Request it on my Discord.")
	link:SetSize(text:GetStringWidth() + 8, 16)
	link:SetScript("OnEnter", function() text:SetTextColor(1, 1, 1) end)
	link:SetScript("OnLeave", function() text:SetTextColor(GOLD[1], GOLD[2], GOLD[3]) end)
	link:SetScript("OnClick", function()
		StaticPopup_Show("XALSNORTHSTAR_DISCORD", nil, nil, DISCORD_URL)
	end)
	panel.link = link
end

function ns.TogglePicker(anchor)
	if not panel then Build() end
	if panel:IsShown() then
		panel:Hide()
		return
	end
	panel:ClearAllPoints()
	if anchor then
		panel:SetPoint("TOPRIGHT", anchor, "BOTTOMLEFT", 8, 4)
	else
		panel:SetPoint("CENTER")
	end
	panel:Show()
	Refresh() -- after showing, so the notes' height can be measured
end
