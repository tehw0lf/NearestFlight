dofile("test/harness.lua")
local NF = loadAddon()

fire("ADDON_LOADED", "SomethingElse")
eq("foreign addon ignored", NF.db, nil)
fire("ADDON_LOADED", "NearestFlight")
fire("PLAYER_LOGIN")

local panel = NearestFlightPanel
local function texts()
	local out = {}
	for _, child in ipairs(panel.children) do
		if child.shown and child.text then out[#out + 1] = child.text end
	end
	return table.concat(out, " | ")
end
local function has(text, part) return text:find(part, 1, true) ~= nil end

print("== version ==")
local tocVersion
for line in io.lines("NearestFlight.toc") do
	tocVersion = tocVersion or line:match("^## Version:%s*(%S+)")
end
eq("TOC and Lua version agree", NF.VERSION, tocVersion)

print("== data ==")
local list = NF:GetNearest()
eq("three entries by default", #list, 3)
eq("nearest is Darkshire", list[1].name, "Darkshire, Duskwood")
eq("then Lakeshire", list[2].name, "Lakeshire, Redridge")
eq("then Stormwind", list[3].name, "Stormwind, Elwynn")
-- second value more negative means further east
eq("Darkshire is north-east of the player", NF.L.directions[list[1].octant], "NE")
eq("Stormwind is north-west of the player", NF.L.directions[list[3].octant], "NW")
NF:GetNearest()
eq("node list cached", world.nodeCalls, 1)
eq("continent map found from zone", NF:GetContinentMapID(1431), 1415)
eq("no continent above the world map", NF:GetContinentMapID(947), nil)

print("== panel before a scan ==")
NearestFlightUpdater.scripts.OnShow()
check("panel shown", panel.shown)
check("lists Darkshire", has(texts(), "Darkshire, Duskwood"))
check("scan hint shown", has(texts(), NF.L.scanHint))
check("retired node hidden", not has(texts(), "zzOLD"))

print("== scanning a flight map ==")
fire("TAXIMAP_OPENED")
eq("current node known", NearestFlightCharDB.known[12], true)
eq("reachable node known", NearestFlightCharDB.known[5], true)
eq("unreachable node not recorded", NearestFlightCharDB.known[2], nil)
eq("continent marked", NearestFlightCharDB.scanned[0], true)
NF:RefreshPanel()
check("scan hint gone", not has(texts(), NF.L.scanHint))
list = NF:GetNearest()
eq("Stormwind now undiscovered", list[3].known, false)

world.taxiNodes = { { nodeID = 12, state = 0 }, { nodeID = 5, state = 2 } }
fire("TAXIMAP_OPENED")
eq("discovery is not revoked", NearestFlightCharDB.known[5], true)

print("== refresh throttling ==")
world.position = { -9429, -2231 }
local before = texts()
NearestFlightUpdater.scripts.OnUpdate(NearestFlightUpdater, 0.1)
eq("no redraw before the interval", texts(), before)
NearestFlightUpdater.scripts.OnUpdate(NearestFlightUpdater, 0.2)
check("redraw after the interval", texts() ~= before)
check("standing there: no direction", has(texts(), "| 0 yd |"), texts())

print("== commands ==")
local slash = SlashCmdList.NEARESTFLIGHT
slash("count 1")
eq("count stored", NF.db.count, 1)
check("surplus rows hidden", not has(texts(), "Darkshire"), texts())
for _, bad in ipairs({ "count 0", "count 11", "count 2.5", "count x", "count" }) do
	slash(bad)
	eq("rejected: " .. bad, NF.db.count, 1)
end
slash("count 3")
slash("known")
eq("knownOnly on", NF.db.knownOnly, true)
check("undiscovered hidden", not has(texts(), "Stormwind"), texts())
slash("known")
slash("UNIT M")
eq("unit stored, case-insensitive", NF.db.unit, "m")
slash("unit furlong")
eq("bad unit rejected", NF.db.unit, "m")
slash("unit yd")
chat = {}
slash("")
local out = table.concat(chat, "\n")
check("list printed", has(out, "Lakeshire, Redridge - 0 yd"), out)
check("undiscovered flagged", has(out, "(undiscovered)"), out)
chat = {}
slash("status")
check("status names the continent map", has(table.concat(chat, "\n"), "continent map 1415"))
chat = {}
slash("nonsense")
check("help printed", has(chat[1], "/nf count"))

print("== settings window ==")
local window = NearestFlightOptions
check("closed at start", not window.shown)
eq("window belongs to the panel", window.parent, panel)
eq("gear belongs to the panel", NearestFlightGear.parent, panel)
check("window blocks map clicks", window.mouse == true)
eq("panel leaves clicks alone", panel.mouse, nil)
click(NearestFlightGear)
check("gear opens it", window.shown)
eq("known box mirrors the setting", NearestFlightKnownOnly.checked, false)
eq("yd selected", NearestFlightUnit_yd.checked, true)
eq("m not selected", NearestFlightUnit_m.checked, false)

click(NearestFlightCountDown)
click(NearestFlightCountDown)
eq("count lowered", NF.db.count, 1)
eq("minus disabled at the minimum", NearestFlightCountDown.enabled, false)
check("panel redrawn", not has(texts(), "Darkshire"), texts())
for _ = 1, 20 do click(NearestFlightCountUp) end
eq("count stops at the maximum", NF.db.count, 10)
eq("plus disabled at the maximum", NearestFlightCountUp.enabled, false)
eq("minus enabled again", NearestFlightCountDown.enabled, true)

click(NearestFlightKnownOnly)
eq("box sets known only", NF.db.knownOnly, true)
check("panel hides undiscovered", not has(texts(), "Stormwind"), texts())
click(NearestFlightKnownOnly)
eq("box unsets known only", NF.db.knownOnly, false)

click(NearestFlightUnit_m)
eq("metres selected", NF.db.unit, "m")
eq("yd unchecked", NearestFlightUnit_yd.checked, false)
click(NearestFlightUnit_m)
eq("second click keeps it checked", NearestFlightUnit_m.checked, true)
check("panel shows metres", has(texts(), " m  ") or has(texts(), "0 m"), texts())

slash("unit yd")
slash("count 3")
slash("known")
eq("slash updates the radio", NearestFlightUnit_yd.checked, true)
eq("slash updates the box", NearestFlightKnownOnly.checked, true)
eq("slash updates the buttons", NearestFlightCountUp.enabled, true)
slash("known")

NearestFlightGear.scripts.OnEnter(NearestFlightGear)
eq("tooltip text", GameTooltip.text, NF.L.settings)
NearestFlightGear.scripts.OnLeave(NearestFlightGear)
check("tooltip hidden", not GameTooltip.shown)

click(NearestFlightGear)
check("gear closes it", not window.shown)
click(NearestFlightGear)
window.scripts.OnHide(window)
check("closing the map closes it", not window.shown)

print("== faction ==")
world.faction = "Horde"
list = NF:GetNearest()
eq("Horde sees Horde and neutral only", #list, 2)

print("== no position ==")
world.position = nil
NF:RefreshPanel()
check("panel hidden", not panel.shown)
chat = {}
slash("")
check("reason printed", has(chat[1], NF.L.noposition))
fire("TAXIMAP_OPENED")
check("scan survives a missing position", true)
world.position = { -10551, -1192 }
NearestFlightUpdater.scripts.OnUpdate(NearestFlightUpdater, 0.3)
check("panel returns", panel.shown)

print("== saved settings ==")
resetWorld()
NF = loadAddon("deDE")
NearestFlightDB = { count = 5, unit = 7 }
fire("ADDON_LOADED", "NearestFlight")
eq("user value kept", NF.db.count, 5)
eq("wrong type replaced", NF.db.unit, "yd")
eq("missing value filled", NF.db.knownOnly, false)
eq("German strings", NF.L.directions[3], "O")

print("== empty data is not cached ==")
world.nodes = {}
local result, reason = NF:GetNearest()
eq("no list", result, nil)
eq("reason", reason, "nonodes")
NF:GetNearest()
eq("asked again", world.nodeCalls, 2)

finish()
