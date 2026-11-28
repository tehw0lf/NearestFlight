--[[ NearestFlight - WorldMap.lua
     A small panel in the lower left corner of the world map.

     The updater is a child of WorldMapFrame, so its OnUpdate only runs while
     the map is open: a closed map costs nothing. The panel is a separate frame
     because it gets hidden when there is nothing to show, and a hidden frame
     would stop receiving OnUpdate and never come back.

     The panel does not take mouse input, so map clicks pass through it. Only
     the gear button and the settings window (Options.lua) do.
]]

local NF = NearestFlight

local REFRESH_INTERVAL = 0.25
local PADDING = 8
local ROW_HEIGHT = 14
local COLUMN_GAP = 16
local MIN_WIDTH = 160
-- Space kept free to the right of the title for the gear button.
local GEAR_SPACE = 22
-- Distance from the bottom edge of the map. Leaves room for the cursor and
-- player coordinates shown in that corner.
local BOTTOM_OFFSET = 40

local panel, title, hint, updater
local rows = {}

local function newText(template)
	return panel:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
end

local function getRow(index)
	local row = rows[index]
	if not row then
		row = { name = newText(), info = newText() }
		local offset = -(PADDING + index * ROW_HEIGHT)
		row.name:SetPoint("TOPLEFT", panel, "TOPLEFT", PADDING, offset)
		row.info:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -PADDING, offset)
		rows[index] = row
	end
	return row
end

-- "412 yd  SW", without a direction when standing at the flight master.
function NF:DescribeEntry(entry)
	local text = self.Distance.Format(entry.yards, self.db.unit)
	if entry.octant then
		text = text .. "  " .. self.L.directions[entry.octant]
	end
	return text
end

function NF:RefreshPanel()
	if not panel then return end

	local list, player = self:GetNearest()
	if not list then
		panel:Hide()
		return
	end

	title:SetText(#list > 0 and self.L.title or self.L.none)
	local width = math.max(MIN_WIDTH, title:GetStringWidth() + GEAR_SPACE)

	for i, entry in ipairs(list) do
		local row = getRow(i)
		row.name:SetText(entry.name)
		row.info:SetText(self:DescribeEntry(entry))
		local shade = entry.known == false and 0.55 or 1
		row.name:SetTextColor(shade, shade, shade)
		row.info:SetTextColor(shade, shade, shade)
		row.name:Show()
		row.info:Show()
		width = math.max(width,
			row.name:GetStringWidth() + COLUMN_GAP + row.info:GetStringWidth())
	end
	for i = #list + 1, #rows do
		rows[i].name:Hide()
		rows[i].info:Hide()
	end

	local lines = 1 + #list
	if self.char.scanned[player.continent] then
		hint:Hide()
	else
		hint:SetText(self.L.scanHint)
		hint:ClearAllPoints()
		hint:SetPoint("TOPLEFT", panel, "TOPLEFT", PADDING, -(PADDING + lines * ROW_HEIGHT))
		hint:Show()
		width = math.max(width, hint:GetStringWidth())
		lines = lines + 1
	end

	panel:SetWidth(width + 2 * PADDING)
	panel:SetHeight(lines * ROW_HEIGHT + 2 * PADDING)
	panel:Show()
end

function NF:InitWorldMap()
	if panel or not WorldMapFrame then return end

	-- ScrollContainer is the visible map area; fall back to the whole frame.
	local anchor = WorldMapFrame.ScrollContainer or WorldMapFrame

	panel = CreateFrame("Frame", "NearestFlightPanel", WorldMapFrame)
	panel:SetPoint("BOTTOMLEFT", anchor, "BOTTOMLEFT", 10, BOTTOM_OFFSET)
	-- Above the map canvas and its pins.
	panel:SetFrameLevel(WorldMapFrame:GetFrameLevel() + 2500)

	local background = panel:CreateTexture(nil, "BACKGROUND")
	background:SetAllPoints(panel)
	background:SetColorTexture(0, 0, 0, 0.7)

	title = newText("GameFontNormalSmall")
	title:SetPoint("TOPLEFT", panel, "TOPLEFT", PADDING, -PADDING)
	hint = newText("GameFontDisableSmall")

	updater = CreateFrame("Frame", "NearestFlightUpdater", WorldMapFrame)
	local elapsedSince = 0
	updater:SetScript("OnShow", function()
		elapsedSince = 0
		NF:RefreshPanel()
	end)
	updater:SetScript("OnUpdate", function(_, elapsed)
		elapsedSince = elapsedSince + elapsed
		if elapsedSince < REFRESH_INTERVAL then return end
		elapsedSince = 0
		NF:RefreshPanel()
	end)

	self:InitOptions(panel)
	self:RefreshPanel()
end
