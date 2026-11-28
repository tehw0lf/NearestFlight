--[[ NearestFlight - Data.lua
     Everything that talks to the map and taxi API.

     Flight masters and their positions come from the client itself
     (C_TaxiMap.GetTaxiNodesForMap on the continent map), so there is no data
     table to maintain. Which of them are discovered is only reported while a
     flight map is open, so that is recorded per character at that moment.
]]

local NF = NearestFlight

-- Fallbacks are the documented enum values.
local MAPTYPE_CONTINENT = (Enum and Enum.UIMapType and Enum.UIMapType.Continent) or 2
local NODE_CURRENT = (Enum and Enum.FlightPathState and Enum.FlightPathState.Current) or 0
local NODE_REACHABLE = (Enum and Enum.FlightPathState and Enum.FlightPathState.Reachable) or 1
local FACTION_IDS = {
	Horde = (Enum and Enum.FlightPathFaction and Enum.FlightPathFaction.Horde) or 1,
	Alliance = (Enum and Enum.FlightPathFaction and Enum.FlightPathFaction.Alliance) or 2,
}

-- Static per continent map for a session.
local nodeCache = {}

local function toWorld(mapID, position)
	local continent, world = C_Map.GetWorldPosFromMapPos(mapID, position)
	if not continent or not world then return nil end
	local x, y = world:GetXY()
	return continent, x, y
end

-- The player's world position and current map, or nil (instances, loading).
function NF:GetPlayerPosition()
	local mapID = C_Map.GetBestMapForUnit("player")
	if not mapID then return nil end
	local position = C_Map.GetPlayerMapPosition(mapID, "player")
	if not position then return nil end
	local continent, x, y = toWorld(mapID, position)
	if not continent then return nil end
	return { continent = continent, x = x, y = y, mapID = mapID }
end

-- Walk up the map hierarchy to the continent that contains mapID.
function NF:GetContinentMapID(mapID)
	while mapID and mapID > 0 do
		local info = C_Map.GetMapInfo(mapID)
		if not info then return nil end
		if info.mapType == MAPTYPE_CONTINENT then return mapID end
		mapID = info.parentMapID
	end
	return nil
end

function NF:GetNodes(continentMapID)
	local cached = nodeCache[continentMapID]
	if cached then return cached end

	local nodes = {}
	for _, raw in ipairs(C_TaxiMap.GetTaxiNodesForMap(continentMapID) or {}) do
		-- "zzOLD..." entries are retired nodes still present in the game data.
		if raw.name and not raw.name:find("^zzOLD") and raw.position then
			local continent, x, y = toWorld(continentMapID, raw.position)
			if continent then
				nodes[#nodes + 1] = {
					id = raw.nodeID,
					name = raw.name,
					faction = raw.faction or 0,
					continent = continent,
					x = x,
					y = y,
				}
			end
		end
	end

	-- An empty answer may only mean the data is not there yet; ask again later.
	if #nodes > 0 then
		nodeCache[continentMapID] = nodes
	end
	return nodes
end

--[[ The list to display, or nil plus a reason ("noposition" / "nonodes").
     The second return value of a successful call is the player position.
]]
function NF:GetNearest()
	local player = self:GetPlayerPosition()
	if not player then return nil, "noposition" end

	local continentMapID = self:GetContinentMapID(player.mapID)
	if not continentMapID then return nil, "nonodes" end
	local nodes = self:GetNodes(continentMapID)
	if #nodes == 0 then return nil, "nonodes" end

	local list = self.Distance.Nearest(player, nodes, {
		faction = FACTION_IDS[UnitFactionGroup("player")],
		count = self.db.count,
		knownOnly = self.db.knownOnly,
		known = self.char.known,
		scanned = self.char.scanned[player.continent],
	})
	return list, player
end

-- Record discovered flight points. Only valid while a flight map is open.
function NF:ScanTaxiMap()
	local mapID = GetTaxiMapID and GetTaxiMapID()
	if not mapID then return end

	local found = false
	for _, node in ipairs(C_TaxiMap.GetAllTaxiNodes(mapID) or {}) do
		-- Discovery is never revoked: a node reported unreachable from here
		-- stays recorded if it was reachable before.
		if node.state == NODE_CURRENT or node.state == NODE_REACHABLE then
			self.char.known[node.nodeID] = true
			found = true
		end
	end

	local player = self:GetPlayerPosition()
	if found and player then
		self.char.scanned[player.continent] = true
	end
end
