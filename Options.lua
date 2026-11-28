--[[ NearestFlight - Options.lua
     A gear button on the panel and the small settings window it opens, so that
     nobody has to know the slash commands.

     Both are children of the panel: they are only reachable while the world map
     is open, and they disappear with it.
]]

local NF = NearestFlight

local WIDTH = 200
local HEIGHT = 128
local PADDING = 10

local window
local countValue, countDown, countUp, knownCheck
local unitRadios = {}

local function newLabel(text, x, y, template)
	local label = window:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
	label:SetPoint("TOPLEFT", window, "TOPLEFT", x, y)
	label:SetText(text)
	return label
end

local function newStepButton(name, text, x, y, step)
	local button = CreateFrame("Button", name, window, "UIPanelButtonTemplate")
	button:SetSize(22, 20)
	button:SetPoint("TOPLEFT", window, "TOPLEFT", x, y)
	button:SetText(text)
	button:SetScript("OnClick", function()
		NF:SetCount(NF.db.count + step)
	end)
	return button
end

local function newUnitRadio(unit, x, y)
	local radio = CreateFrame("CheckButton", "NearestFlightUnit_" .. unit, window, "UIRadioButtonTemplate")
	radio:SetPoint("TOPLEFT", window, "TOPLEFT", x, y)
	radio:SetScript("OnClick", function()
		-- Setting it again also restores the check mark when the selected
		-- button is clicked a second time.
		NF:SetUnit(unit)
	end)
	newLabel(unit, x + 20, y - 2)
	unitRadios[unit] = radio
end

-- Make the controls show the current settings, however they were changed.
function NF:SyncOptions()
	if not window then return end
	countValue:SetText(tostring(self.db.count))
	countDown:SetEnabled(self.db.count > self.MIN_COUNT)
	countUp:SetEnabled(self.db.count < self.MAX_COUNT)
	knownCheck:SetChecked(self.db.knownOnly)
	for unit, radio in pairs(unitRadios) do
		radio:SetChecked(self.db.unit == unit)
	end
end

function NF:ToggleOptions()
	if not window then return end
	if window:IsShown() then
		window:Hide()
	else
		self:SyncOptions()
		window:Show()
	end
end

local function createWindow(panel)
	window = CreateFrame("Frame", "NearestFlightOptions", panel)
	window:SetSize(WIDTH, HEIGHT)
	window:SetPoint("BOTTOMLEFT", panel, "TOPLEFT", 0, 4)
	-- Clicks on the window must not reach the map underneath.
	window:EnableMouse(true)
	-- Closing the map hides the parent only; hide for real so that the window
	-- is not still open the next time.
	window:SetScript("OnHide", function(self) self:Hide() end)

	local background = window:CreateTexture(nil, "BACKGROUND")
	background:SetAllPoints(window)
	background:SetColorTexture(0, 0, 0, 0.85)

	newLabel(NF.L.settings, PADDING, -PADDING, "GameFontNormalSmall")

	newLabel(NF.L.optCount, PADDING, -34)
	countDown = newStepButton("NearestFlightCountDown", "-", 112, -30, -1)
	countValue = newLabel("", 140, -34)
	countUp = newStepButton("NearestFlightCountUp", "+", 164, -30, 1)

	knownCheck = CreateFrame("CheckButton", "NearestFlightKnownOnly", window, "UICheckButtonTemplate")
	knownCheck:SetSize(24, 24)
	knownCheck:SetPoint("TOPLEFT", window, "TOPLEFT", PADDING - 4, -56)
	knownCheck:SetScript("OnClick", function(self)
		NF:SetKnownOnly(self:GetChecked() and true or false)
	end)
	newLabel(NF.L.optKnown, PADDING + 24, -62)

	newLabel(NF.L.optUnit, PADDING, -94)
	newUnitRadio("yd", 100, -92)
	newUnitRadio("m", 150, -92)

	window:Hide()
end

function NF:InitOptions(panel)
	createWindow(panel)

	local gear = CreateFrame("Button", "NearestFlightGear", panel)
	gear:SetSize(14, 14)
	gear:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -6, -6)
	gear:SetNormalTexture("Interface\\Buttons\\UI-OptionsButton")
	gear:SetHighlightTexture("Interface\\Buttons\\UI-OptionsButton", "ADD")
	gear:SetScript("OnClick", function() NF:ToggleOptions() end)
	gear:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(NF.L.settings)
		GameTooltip:Show()
	end)
	gear:SetScript("OnLeave", function() GameTooltip:Hide() end)
end
