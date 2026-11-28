--[[ NearestFlight - Config.lua
     Default settings, SavedVariables handling and user-facing strings.

     Settings are account-wide. Which flight points have been discovered is a
     property of the character, so that lives in a per-character table.
]]

NearestFlight = NearestFlight or {}
local NF = NearestFlight

NF.ADDON_NAME = "NearestFlight"
NF.VERSION = "0.1.0"

NF.MIN_COUNT = 1
NF.MAX_COUNT = 10

NF.defaults = {
	-- Number of flight masters listed.
	count = 3,
	-- Hide flight points this character has not discovered yet.
	knownOnly = false,
	-- "yd" or "m".
	unit = "yd",
}

local STRINGS = {
	enUS = {
		title = "Nearest flight masters",
		none = "No flight master to show.",
		noposition = "No position available here.",
		nonodes = "No flight master data for this map.",
		scanHint = "Open a flight map once to mark undiscovered points.",
		unknown = "undiscovered",
		countSet = "Listing %d flight masters.",
		countUsage = "Usage: /nf count <%d-%d>",
		knownOn = "Showing discovered flight points only.",
		knownOff = "Showing all flight points.",
		unitSet = "Distance unit: %s.",
		unitUsage = "Usage: /nf unit <yd|m>",
		help = "/nf - list | /nf count <n> | /nf known | /nf unit <yd|m> | /nf status",
		settings = "Settings",
		optCount = "Flight masters:",
		optKnown = "Discovered only",
		optUnit = "Unit:",
		directions = { "N", "NE", "E", "SE", "S", "SW", "W", "NW" },
	},
	deDE = {
		title = "Nächste Flugmeister",
		none = "Kein Flugmeister anzuzeigen.",
		noposition = "Hier ist keine Position verfügbar.",
		nonodes = "Keine Flugmeisterdaten für diese Karte.",
		scanHint = "Einmal eine Flugkarte öffnen, um unbekannte Punkte zu markieren.",
		unknown = "unbekannt",
		countSet = "Es werden %d Flugmeister angezeigt.",
		countUsage = "Verwendung: /nf count <%d-%d>",
		knownOn = "Nur freigeschaltete Flugpunkte werden angezeigt.",
		knownOff = "Alle Flugpunkte werden angezeigt.",
		unitSet = "Entfernungseinheit: %s.",
		unitUsage = "Verwendung: /nf unit <yd|m>",
		help = "/nf - Liste | /nf count <n> | /nf known | /nf unit <yd|m> | /nf status",
		settings = "Einstellungen",
		optCount = "Flugmeister:",
		optKnown = "Nur freigeschaltete",
		optUnit = "Einheit:",
		directions = { "N", "NO", "O", "SO", "S", "SW", "W", "NW" },
	},
}

NF.L = STRINGS[GetLocale()] or STRINGS.enUS

-- Copy any missing default into the live DB, so options added in a later
-- version get filled in without wiping the user's settings. A value of the
-- wrong type (hand-edited or damaged file) is replaced too.
local function applyDefaults(db, defaults)
	for k, v in pairs(defaults) do
		if type(db[k]) ~= type(v) then
			db[k] = v
		end
	end
end

function NF:InitConfig()
	if type(NearestFlightDB) ~= "table" then
		NearestFlightDB = {}
	end
	applyDefaults(NearestFlightDB, self.defaults)
	self.db = NearestFlightDB

	if type(NearestFlightCharDB) ~= "table" then
		NearestFlightCharDB = {}
	end
	-- known[nodeID] = true once discovered; scanned[continent] = true once a
	-- flight map was opened there.
	applyDefaults(NearestFlightCharDB, { known = {}, scanned = {} })
	self.char = NearestFlightCharDB
end

-- Every change goes through these, whether it comes from a slash command or
-- from the settings window, so both always show the same state.
local function applySettings()
	NF:RefreshPanel()
	NF:SyncOptions()
end

-- Returns false and changes nothing for a count outside the allowed range.
function NF:SetCount(count)
	if type(count) ~= "number" or count % 1 ~= 0
		or count < self.MIN_COUNT or count > self.MAX_COUNT then
		return false
	end
	self.db.count = count
	applySettings()
	return true
end

function NF:SetKnownOnly(knownOnly)
	self.db.knownOnly = knownOnly
	applySettings()
end

function NF:SetUnit(unit)
	if unit ~= "yd" and unit ~= "m" then return false end
	self.db.unit = unit
	applySettings()
	return true
end
