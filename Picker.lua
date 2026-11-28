-- Xal's North Star: the star picker, opened from the minimap button. The four
-- medallions side by side; clicking one puts it on the arrow right away. Under
-- them, any notes the player needs and the link for asking for more skins.

local _, ns = ...

local WIDTH = 420
local STEP, ICON = 96, 76
local NOTES_TOP = 156 -- where the notes and link start, under the star names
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
		choice.icon:SetAlpha((picked or not current) and 1 or 0.65)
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
	title:SetText("Choose your star")

	local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", -5, -5)

	local left = (WIDTH - STEP * #ns.STARS) / 2
	for i, star in ipairs(ns.STARS) do
		local button = CreateFrame("Button", nil, panel)
		button:SetSize(ICON, ICON)
		button:SetPoint("TOPLEFT", left + (i - 1) * STEP + (STEP - ICON) / 2, -44)

		local glow = button:CreateTexture(nil, "BACKGROUND")
		glow:SetTexture("Interface\\AddOns\\XalsNorthStar\\Textures\\Glow")
		glow:SetBlendMode("ADD")
		glow:SetVertexColor(GOLD[1], GOLD[2], GOLD[3])
		glow:SetSize(ICON * 1.5, ICON * 1.5)
		glow:SetPoint("CENTER")

		local icon = button:CreateTexture(nil, "ARTWORK")
		icon:SetTexture(star.art)
		icon:SetAllPoints()

		local label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		label:SetPoint("TOP", button, "BOTTOM", 0, -4)
		label:SetWidth(STEP - 4)
		label:SetText(star.name)

		button:SetScript("OnEnter", function() icon:SetAlpha(1) end)
		button:SetScript("OnLeave", Refresh)
		button:SetScript("OnClick", function()
			ns.ChooseStar(star.id)
			Refresh()
		end)
		choices[i] = { star = star, icon = icon, glow = glow, label = label }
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
