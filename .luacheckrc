-- .luacheckrc
-- Xal's North Star
std = "lua51"

globals = {
    "XalsNorthStarDB",
    "StaticPopupDialogs",
}

read_globals = {
    "StaticPopup_Show",
    "Polestar",
    "CreateFrame",
    "UIParent",
    "UISpecialFrames",
    "tinsert",
    "LibStub",
    "print",
}

exclude_files = { "libs/**" }
max_line_length = false
unused_args = false
