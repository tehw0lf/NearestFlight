--[[ NearestFlight - Core.lua
     Event wiring and slash commands.
]]

local NF = NearestFlight

local function say(text)
	DEFAULT_CHAT_FRAME:AddMessage("|cff66ccffNearestFlight|r: " .. text)
end

function NF:PrintList()
	local list, reason = self:GetNearest()
	if not list then
		say(self.L[reason])
		return
	end
	if #list == 0 then
		say(self.L.none)
		return
	end
	say(self.L.title)
	for _, entry in ipairs(list) do
		local line = "  " .. entry.name .. " - " .. self:DescribeEntry(entry)
		if entry.known == false then
			line = "|cff8c8c8c" .. line .. " (" .. self.L.unknown .. ")|r"
		end
		say(line)
	end
end

-- Diagnostic output, deliberately not localised.
function NF:PrintStatus()
	say(string.format("v%s, count %d, knownOnly %s, unit %s",
		self.VERSION, self.db.count, tostring(self.db.knownOnly), self.db.unit))
	local player = self:GetPlayerPosition()
	if not player then
		say("position: none")
		return
	end
	local continentMapID = self:GetContinentMapID(player.mapID)
	say(string.format("map %d, continent map %s, world %d: %.0f %.0f",
		player.mapID, tostring(continentMapID), player.continent, player.x, player.y))
	local nodes = continentMapID and self:GetNodes(continentMapID) or {}
	say(string.format("nodes %d, flight map scanned here: %s",
		#nodes, tostring(self.char.scanned[player.continent] == true)))
end

function NF:HandleCommand(input)
	local command, argument = (input or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")

	if command == "" then
		self:PrintList()
	elseif command == "count" then
		local n = tonumber(argument)
		if not self:SetCount(n) then
			say(string.format(self.L.countUsage, self.MIN_COUNT, self.MAX_COUNT))
			return
		end
		say(string.format(self.L.countSet, n))
	elseif command == "known" then
		self:SetKnownOnly(not self.db.knownOnly)
		say(self.db.knownOnly and self.L.knownOn or self.L.knownOff)
	elseif command == "unit" then
		if not self:SetUnit(argument) then
			say(self.L.unitUsage)
			return
		end
		say(string.format(self.L.unitSet, argument))
	elseif command == "status" then
		self:PrintStatus()
	else
		say(self.L.help)
	end
end

local frame = CreateFrame("Frame", "NearestFlightCoreFrame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("TAXIMAP_OPENED")

frame:SetScript("OnEvent", function(_, event, arg1)
	if event == "ADDON_LOADED" then
		if arg1 == NF.ADDON_NAME then
			NF:InitConfig()
			SLASH_NEARESTFLIGHT1 = "/nf"
			SLASH_NEARESTFLIGHT2 = "/nearestflight"
			SlashCmdList.NEARESTFLIGHT = function(input) NF:HandleCommand(input) end
		end
	elseif event == "PLAYER_LOGIN" then
		NF:InitWorldMap()
	elseif event == "TAXIMAP_OPENED" then
		NF:ScanTaxiMap()
	end
end)

NF.coreFrame = frame
