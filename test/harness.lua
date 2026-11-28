--[[ Minimal stub of the WoW: Forever API, covering only what the addon uses.

     World positions of Lakeshire, Darkshire and Stormwind were measured in the
     game client. The remaining nodes are made up to exercise the filters.
]]

_G.chat = {}
_G.DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) chat[#chat + 1] = m end }
_G.SlashCmdList = {}

local locale = "enUS"
function _G.GetLocale() return locale end

local function newRegion()
	local r = { shown = true, scripts = {}, children = {} }
	function r:SetScript(k, fn) self.scripts[k] = fn end
	function r:RegisterEvent() end
	function r:SetPoint(...) self.point = { ... } end
	function r:ClearAllPoints() end
	function r:SetAllPoints() end
	function r:SetWidth(v) self.width = v end
	function r:SetHeight(v) self.height = v end
	function r:SetFrameLevel(v) self.level = v end
	function r:GetFrameLevel() return self.level or 1 end
	function r:Show() self.shown = true end
	function r:Hide() self.shown = false end
	function r:IsShown() return self.shown end
	function r:SetColorTexture() end
	function r:SetText(t) self.text = t end
	function r:SetTextColor(red, g, b) self.color = { red, g, b } end
	function r:GetStringWidth() return #(self.text or "") * 6 end
	function r:CreateTexture() return newRegion() end
	function r:SetSize(w, h) self.width, self.height = w, h end
	function r:EnableMouse(v) self.mouse = v end
	function r:SetEnabled(v) self.enabled = v end
	function r:SetChecked(v) self.checked = v and true or false end
	function r:GetChecked() return self.checked end
	function r:SetNormalTexture(t) self.normalTexture = t end
	function r:SetHighlightTexture() end
	function r:SetOwner() end
	function r:CreateFontString()
		local f = newRegion()
		self.children[#self.children + 1] = f
		return f
	end
	return r
end

function _G.CreateFrame(_, name, parent)
	local f = newRegion()
	f.parent = parent
	if name then _G[name] = f end
	return f
end

_G.WorldMapFrame = CreateFrame("Frame", "WorldMapFrame")
_G.GameTooltip = CreateFrame("GameTooltip", "GameTooltip")

-- A click as the client performs it: a check button flips before OnClick, and
-- a disabled button does nothing.
function click(button)
	if button.enabled == false then return end
	if button.checked ~= nil then button.checked = not button.checked end
	button.scripts.OnClick(button)
end

local function vector(x, y)
	return { GetXY = function() return x, y end, x = x, y = y }
end

-- Map tree: Azeroth(947) > continent(1415) > Duskwood(1431).
-- Every position the stub hands out is already in world coordinates, so the
-- conversion only has to attach the continent.
local state = {}

function resetWorld()
	state.mapID = 1431
	state.position = { -10551, -1192 }
	state.continent = 0
	state.faction = "Alliance"
	state.taxiMapID = 1463
	state.nodeCalls = 0
	state.nodes = {
		{ nodeID = 2, name = "Stormwind, Elwynn", faction = 2, position = vector(-8833, 479) },
		{ nodeID = 5, name = "Lakeshire, Redridge", faction = 2, position = vector(-9429, -2231) },
		{ nodeID = 12, name = "Darkshire, Duskwood", faction = 2, position = vector(-10515, -1262) },
		{ nodeID = 900, name = "Horde Post", faction = 1, position = vector(-10550, -1190) },
		{ nodeID = 901, name = "Neutral Dock", faction = 0, position = vector(-14000, 500) },
		{ nodeID = 3207, name = "zzOLDRiverglades, Farholde Keep", faction = 2, position = vector(-10551, -1192) },
	}
	state.taxiNodes = {
		{ nodeID = 12, state = 0 },
		{ nodeID = 5, state = 1 },
		{ nodeID = 2, state = 2 },
	}
end
resetWorld()
_G.world = state

local maps = {
	[947] = { mapType = 1, parentMapID = 0 },
	[1415] = { mapType = 2, parentMapID = 947 },
	[1431] = { mapType = 3, parentMapID = 1415 },
}

_G.C_Map = {
	GetBestMapForUnit = function() return state.mapID end,
	GetPlayerMapPosition = function()
		if not state.position then return nil end
		return vector(state.position[1], state.position[2])
	end,
	GetWorldPosFromMapPos = function(_, position)
		return state.continent, position
	end,
	GetMapInfo = function(id) return maps[id] end,
}

_G.C_TaxiMap = {
	GetTaxiNodesForMap = function()
		state.nodeCalls = state.nodeCalls + 1
		return state.nodes
	end,
	GetAllTaxiNodes = function() return state.taxiNodes end,
}

function _G.GetTaxiMapID() return state.taxiMapID end
function _G.UnitFactionGroup() return state.faction end

-- Load the addon in TOC order, so a missing or misordered entry fails here.
function loadAddon(withLocale)
	locale = withLocale or "enUS"
	_G.NearestFlight, _G.NearestFlightDB, _G.NearestFlightCharDB = nil, nil, nil
	for line in io.lines("NearestFlight.toc") do
		if line:match("%.lua$") and not line:match("^#") then
			dofile(line)
		end
	end
	return NearestFlight
end

function fire(event, arg1)
	local frame = NearestFlight.coreFrame
	frame.scripts.OnEvent(frame, event, arg1)
end

local pass, fail = 0, 0
function check(name, cond, extra)
	if cond then
		pass = pass + 1
		print("  ok   " .. name)
	else
		fail = fail + 1
		print("  FAIL " .. name .. (extra and ("  -> " .. tostring(extra)) or ""))
	end
end
function eq(name, got, want)
	check(name, got == want, string.format("got %s, want %s", tostring(got), tostring(want)))
end
function finish()
	print(string.format("%d passed, %d failed", pass, fail))
	os.exit(fail == 0 and 0 or 1)
end
