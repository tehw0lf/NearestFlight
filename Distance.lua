--[[ NearestFlight - Distance.lua
     Pure geometry and list building. No frames and no game API, so it runs
     unchanged in the test suite.

     World coordinates as returned by C_Map.GetWorldPosFromMapPos are in yards,
     with the first value growing towards the NORTH and the second towards the
     WEST.
]]

local NF = NearestFlight
local Distance = {}
NF.Distance = Distance

local YARDS_TO_METRES = 0.9144
-- Below this distance a compass direction is noise: you are standing there.
local ARRIVED_YARDS = 10

function Distance.Between(ax, ay, bx, by)
	local dx, dy = bx - ax, by - ay
	return math.sqrt(dx * dx + dy * dy)
end

-- Compass bearing from a to b in degrees: 0 north, 90 east.
function Distance.Bearing(ax, ay, bx, by)
	local north = bx - ax
	local east = ay - by
	return math.deg(math.atan2(east, north)) % 360
end

-- Index 1..8 into a list running clockwise from north.
function Distance.Octant(bearing)
	return math.floor((bearing + 22.5) / 45) % 8 + 1
end

function Distance.Format(yards, unit)
	local value = yards
	if unit == "m" then
		value = yards * YARDS_TO_METRES
	else
		unit = "yd"
	end
	return string.format("%d %s", math.floor(value + 0.5), unit)
end

--[[ The nearest usable flight masters.

     player  { continent, x, y }
     nodes   list of { id, name, continent, x, y, faction }
     opts    { faction, count, knownOnly, known, scanned }

     `faction` 0 is neutral. `known` in a result is true/false once a flight map
     has been scanned on the player's continent, and nil before that, because
     "not recorded" does not mean "not discovered" until then.
]]
function Distance.Nearest(player, nodes, opts)
	local list = {}
	for _, node in ipairs(nodes) do
		local usable = node.continent == player.continent
			and (node.faction == 0 or node.faction == opts.faction)

		local known = nil
		if opts.known[node.id] then
			known = true
		elseif opts.scanned then
			known = false
		end

		if usable and not (opts.knownOnly and known == false) then
			local yards = Distance.Between(player.x, player.y, node.x, node.y)
			local octant = nil
			if yards >= ARRIVED_YARDS then
				octant = Distance.Octant(Distance.Bearing(player.x, player.y, node.x, node.y))
			end
			list[#list + 1] = {
				id = node.id,
				name = node.name,
				yards = yards,
				octant = octant,
				known = known,
			}
		end
	end

	table.sort(list, function(a, b)
		if a.yards ~= b.yards then return a.yards < b.yards end
		return a.id < b.id
	end)

	for i = #list, opts.count + 1, -1 do
		list[i] = nil
	end
	return list
end
