-- Xal's North Star: the minimap button (LibDataBroker and LibDBIcon). It wears
-- the Star Over the Peak; clicking it opens the star picker.

local ADDON_NAME, ns = ...

if not ns.DEFAULT then return end -- Polestar's skin system wasn't there

local NAME = ADDON_NAME
local SIZE = 34

local function Register()
	local art = ns.DEFAULT.mini
	local icons = LibStub("LibDBIcon-1.0")
	local ldb = LibStub("LibDataBroker-1.1"):NewDataObject(NAME, {
		type = "launcher",
		text = "Xal's North Star",
		icon = art,
		OnClick = function(button) ns.TogglePicker(button) end,
		OnTooltipShow = function(tooltip)
			tooltip:AddLine("Xal's North Star")
			tooltip:AddLine("|cff999999Click|r to choose your star", 1, 1, 1)
		end,
	})
	XalsNorthStarDB = XalsNorthStarDB or {}
	XalsNorthStarDB.minimap = XalsNorthStarDB.minimap or { hide = false }
	icons:Register(NAME, ldb, XalsNorthStarDB.minimap)
	-- The medallion is the whole button: no border or backing of its own.
	if icons.SetButtonSize then
		icons:SetButtonSize(NAME, SIZE)
		icons:RemoveButtonBorder(NAME)
		icons:RemoveButtonBackground(NAME)
		icons:SetButtonIcon(NAME, art, SIZE, "CENTER", 0, 0)
	end
end

local login = CreateFrame("Frame")
login:RegisterEvent("PLAYER_LOGIN")
login:SetScript("OnEvent", Register)
