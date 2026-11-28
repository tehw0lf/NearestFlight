dofile("test/harness.lua")
local NF = loadAddon()
local D = NF.Distance

print("== distance and bearing ==")
eq("3-4-5 triangle", D.Between(0, 0, 3, 4), 5)
-- first axis grows north, second grows west
eq("north", D.Bearing(0, 0, 100, 0), 0)
eq("west", D.Bearing(0, 0, 0, 100), 270)
eq("east", D.Bearing(0, 0, 0, -100), 90)
eq("south", D.Bearing(0, 0, -100, 0), 180)

print("== octants ==")
eq("0 is N", D.Octant(0), 1)
eq("22 is N", D.Octant(22), 1)
eq("23 is NE", D.Octant(23), 2)
eq("337 is NW", D.Octant(337), 8)
eq("338 wraps to N", D.Octant(338), 1)
eq("180 is S", D.Octant(180), 5)

print("== formatting ==")
eq("yards rounded", D.Format(411.6, "yd"), "412 yd")
eq("metres converted", D.Format(1000, "m"), "914 m")
eq("unknown unit falls back to yards", D.Format(10, "ft"), "10 yd")

print("== nearest ==")
local function node(id, x, y, faction, continent)
	return { id = id, name = "n" .. id, x = x, y = y, faction = faction or 2, continent = continent or 0 }
end
local player = { continent = 0, x = 0, y = 0 }
local nodes = {
	node(1, 300, 0), node(2, 100, 0), node(3, 200, 0),
	node(4, 1, 0, 1),        -- other faction
	node(5, 2, 0, 2, 1),     -- other continent
	node(6, 400, 0, 0),      -- neutral
}
local function opts(extra)
	local o = { faction = 2, count = 10, knownOnly = false, known = {}, scanned = nil }
	for k, v in pairs(extra or {}) do o[k] = v end
	return o
end
local function ids(list)
	local out = {}
	for i, e in ipairs(list) do out[i] = e.id end
	return table.concat(out, ",")
end

eq("sorted, other faction and continent dropped", ids(D.Nearest(player, nodes, opts())), "2,3,1,6")
eq("count limits", ids(D.Nearest(player, nodes, opts({ count = 2 }))), "2,3")
eq("known is nil before a scan", D.Nearest(player, nodes, opts())[1].known, nil)
local scanned = opts({ scanned = true, known = { [3] = true } })
eq("unrecorded is false after a scan", D.Nearest(player, nodes, scanned)[1].known, false)
eq("recorded is true", D.Nearest(player, nodes, scanned)[2].known, true)
scanned.knownOnly = true
eq("knownOnly filters", ids(D.Nearest(player, nodes, scanned)), "3")
eq("knownOnly keeps all before a scan", ids(D.Nearest(player, nodes, opts({ knownOnly = true }))), "2,3,1,6")
eq("no direction when arrived", D.Nearest(player, { node(7, 5, 0) }, opts())[1].octant, nil)
eq("direction otherwise", D.Nearest(player, { node(7, 0, 50) }, opts())[1].octant, 7)
eq("equal distance ordered by id", ids(D.Nearest(player, { node(9, 50, 0), node(8, -50, 0) }, opts())), "8,9")

finish()
