local function __m(value) local L=_G["ElvUI_GRM_DocumentationLocale"];return L and L:Source(value)or value end
if not GRM335 or not GRM335.Enabled then return end

local Util = GRM335.Util
local Store = GRM335.Store
local Roster = GRM335.Roster
local External = GRM335.External
local Profile = GRM335.RosterProfiles or GRM335.Profile
local Sync = GRM335.Sync
local UI = {}
GRM335.UI = UI
GRM335.Modules.UI = true

UI.selectedPersonId = nil
UI.selectedCharacterKey = nil
UI.selectedWarningId = nil
UI.rosterOffset = 0
UI.rosterSortKey = "name"
UI.rosterSortAscending = true
UI.rosterMembershipFilter = "all"
UI.rosterPresenceFilter = "any"
UI.rosterActivityFilter = "any"
UI.visibleRosterRows = 16
UI.auditOffset = 0
UI.peerOffset = 0
UI.currentTab = "ROSTER"
UI.frames = {}
UI.tabs = {}
UI.rosterRows = {}
UI.rosterHeaders = {}
UI.autocompleteRows = {}
UI.characterMenuRows = {}
UI.characterRows = {}
UI.warningRows = {}
UI.tagRows = {}
UI.auditRows = {}
UI.peerRows = {}
UI.refreshPending = false
UI.warningSeverity = 1
UI.characterOffset = 0
UI.warningOffset = 0
UI.tagOffset = 0
UI.detailTab = "CHARACTERS"
UI.showResolvedWarnings = true
UI.selectedTag = nil
UI.dirty = true
UI.dirtyTabs = { ROSTER = true, AUDIT = true, SYNC = true, EXPORT = true, OPTIONS = true }
UI.lightweightInitialized = false
UI.eventsRegistered = false
UI.refreshHandle = nil
UI.importTextDirty = false
UI.exportParts = {}
UI.exportPartIndex = 0
UI.exportDetails = nil
UI.exportImportedParts = {}
UI.exportGenerating = false
UI.suppressExportTextChanged = false
UI.metrics = {
    buildMs = 0,
    rosterRefreshes = 0,
    lastRosterRefreshMs = 0,
    scheduledRefreshes = 0,
    hiddenRefreshesSkipped = 0,
}

local EXPORT_PART_BYTES = 24000
local EXPORT_EDIT_MAX_LETTERS = 48000
local EXPORT_EDIT_MAX_HEIGHT = 4200
local namedFrameSerial = 0
local openLinkDialog
local openExternalDialog
local openCharacterMenu
local setButtonEnabled

local BACKDROP = {
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    tile = true,
    tileSize = 32,
    edgeSize = 32,
    insets = { left = 11, right = 12, top = 12, bottom = 11 },
}

local THIN_BACKDROP = {
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true,
    tileSize = 16,
    edgeSize = 12,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
}

local function setBackdrop(frame, alpha)
    GRM335.Style:Frame(frame)
end

local function createText(parent, text, size, anchor, relative, relativeAnchor, x, y, justify)
    local font = parent:CreateFontString(nil, "OVERLAY", size and "GameFontNormal" or "GameFontNormalSmall")
    GRM335.Style:Font(font, size)
    font:SetPoint(anchor or "TOPLEFT", relative or parent, relativeAnchor or anchor or "TOPLEFT", x or 0, y or 0)
    font:SetText(text or "")
    font:SetJustifyH(justify or "LEFT")
    return font
end

local showTooltip
local hideTooltip

local BUTTON_HELP = {
    ["Roster"] = "Browse person groups, linked characters, guild notes, tags, warnings and captured gear profiles.",
    ["Audit"] = "Review local and synchronized roster, relationship, note, tag and warning changes.",
    ["Sync"] = "Open or start officer-to-officer synchronization for the current context.",
    ["Export / Import"] = "Generate or merge safe, editable JSON parts without replacing unrelated data.",
    ["Options"] = "Configure synchronization, permissions, note recognition, automation and the minimap launcher.",
    ["Characters & guild notes"] = "Review every linked character, its Guild Note, Officer Note and detected main/alt relationship.",
    ["Private note & tags"] = "Edit the protected person-level note; public tags have their own edit permission.",
    ["Warnings"] = "Review and manage the selected person's structured warning history.",
    ["Gear & note automation"] = "Configure addon-wide GearScore capture and automatic Guild/Officer Note behavior.",
    ["Gear & notes"] = "Review and update the selected character's captured GearScore, spec, professions and generated note previews.",
    ["Actions..."] = "Open relationship, communication, guild-rank and note actions for the selected character.",
    ["Characters"] = "Return to the linked-character and guild-note view.",
    ["Refresh"] = "Request a fresh guild roster snapshot from the server.",
    ["Apply safe links"] = "Apply every high-confidence, non-conflicting main/alt relationship detected in guild notes.",
    ["Set main"] = "Make the selected character the main character of this person group.",
    ["Link to..."] = "Move the selected character into the person group containing another named character.",
    ["Unlink"] = "Remove the selected character from this person group and create a separate person record.",
    ["Whisper"] = "Open a whisper to the selected character.",
    ["Apply detected"] = "Apply the main/alt relationship detected for the selected character from its guild notes.",
    ["Apply safe"] = "Apply all currently safe note-derived main/alt relationships.",
    ["^"] = "Scroll the character list upward.",
    ["v"] = "Scroll the character list downward.",
    ["Save private note"] = "Save the Private Note and queue it only for its authorized readers. Ctrl+Enter does the same.",
    ["Remove selected"] = "Remove the selected person tag.",
    ["Remove"] = "Remove the selected person tag.",
    ["Clear all"] = "Remove every tag from the selected person.",
    ["Edit"] = "Edit the selected structured warning.",
    ["Resolve"] = "Resolve the selected warning with an outcome note, or reopen it when already resolved.",
    ["Delete"] = "Delete the selected warning and publish a tombstone so stale clients cannot restore it.",
    ["History"] = "Open Audit filtered to the selected warning or person.",
    ["Newest"] = "Return to the newest matching audit entries.",
    ["Export"] = "Open Export / Import and generate editable JSON parts.",
    ["Hello all"] = "Discover trusted online officers and exchange synchronization summaries.",
    ["Full sync all"] = "Queue a complete snapshot exchange with every trusted online officer.",
    ["Refresh roster"] = "Request a fresh guild roster snapshot from the server.",
    ["Ping"] = "Send a lightweight transport test to the named officer.",
    ["Clear conflicts"] = "Clear the local deterministic conflict history. Synchronized guild data is not removed.",
    ["Copy diagnostics"] = "Load runtime and synchronization diagnostics into the safe JSON buffer.",
    ["Generate"] = "Generate compact editable JSON parts. Only one bounded part is rendered at a time.",
    ["Previous"] = "Show the previous generated JSON part.",
    ["Next"] = "Show the next generated JSON part.",
    ["Select all"] = "Select the complete current JSON part for copying.",
    ["Clear part"] = "Clear only the currently displayed JSON buffer.",
    ["Validate"] = "Parse and validate the current JSON part without modifying guild data. Ctrl+Enter also validates.",
    ["Merge part"] = "Merge the current JSON part as normal revisioned operations after confirmation.",
    ["SavedVariables path"] = "Show the account-level SavedVariables file location in the status bar.",
    ["Apply safe note links"] = "Apply every safe main/alt relationship currently detected from guild and officer notes.",
    ["Clear conflict log"] = "Clear the local deterministic merge-conflict log.",
    ["Reset window position"] = "Move the GRM window back to the center of the screen.",
    ["Rescan roster"] = "Request a new guild roster scan immediately.",
    ["Link"] = "Apply the character-to-person relationship. Enter in the target field does the same.",
    ["Save"] = "Save the current dialog values. Ctrl+Enter in a multiline reason field does the same.",
    ["Cancel"] = "Close this dialog without applying changes.",
    ["Capture mouseover"] = "Capture the guild member currently under the mouse. GearScore and inspected talent spec are read when available.",
    ["Capture target"] = "Capture the currently targeted guild member. GearScore and inspected talent spec are read when available.",
    ["Capture self"] = "Refresh your own class, spec, GearScore and known professions.",
    ["Write Guild Note"] = "Save the displayed generated Guild Note for this character. This explicit action replaces its current Public Note.",
    ["Write Alt Note"] = "Queue the mapped main name as this alt's Officer Note. Existing QDKP2 fields are preserved byte-for-byte; unsafe DKP notes are never overwritten.",
    ["Write all alts"] = "Queue mapped main-name Officer Notes for every alt in the selected person group while protecting GuildDKP and QDKP2 data.",
    ["Clear search"] = "Clear the roster search text and return to the first visible result.",
    ["Select URL"] = "Focus and select the complete generated Armory URL so it can be copied with Ctrl+C.",
    ["Print URL"] = "Print the generated Armory URL to chat for copying or link handling by your chat addon.",
    ["Save Armory template"] = "Save the URL template. It must contain {REALM} and {CHARACTER}.",
    ["Reset Armory template"] = "Restore the default Warmane character Armory URL template.",
    ["Add external..."] = "Verify and add a real character that is not currently in this guild. Verification uses target, mouseover or an exact online /who result.",
    ["Use target"] = "Verify the targeted player character. Current guild members are rejected because they already exist in the roster.",
    ["Use mouseover"] = "Verify the player character under the mouse. Current guild members are rejected because they already exist in the roster.",
    ["Verify /who"] = "Run an exact /who lookup for the typed character name. The character must currently be online and visible to /who.",
    ["Add as new main"] = "Add the verified external character as a new one-character person group.",
    ["Add as selected alt"] = "Add the verified external character as an alt in the currently selected person group.",
    ["Add as selected main"] = "Add the verified external character to the selected person group and make it that group's main.",
    ["Remove external"] = "Remove this verified external character from the managed roster. Current guild members cannot be removed this way.",
    ["Apply all generated notes..."] = "Open the throttled bulk writer for every generated Guild Note and mapped-alt Officer Note. External characters are never written to the Blizzard guild roster.",
}

local function normalizeTooltip(text, tooltip)
    local title = tostring(text or "Action")
    local lines
    if type(tooltip) == "table" then
        title = tostring(tooltip.title or title)
        lines = tooltip.lines or tooltip
    elseif type(tooltip) == "string" then
        lines = { tooltip }
    elseif type(tooltip) == "function" then
        local dynamicTitle, dynamicLines = tooltip()
        title = tostring(dynamicTitle or title)
        if type(dynamicLines) == "table" then lines = dynamicLines
        elseif dynamicLines ~= nil then lines = { tostring(dynamicLines) } end
    end
    if not lines then
        local help = BUTTON_HELP[tostring(text or "")]
        lines = { help or ("Run the '" .. tostring(text or "action") .. "' action.") }
    end
    return title, lines
end

local function attachTooltip(control, text, tooltip)
    if not control then return end
    control.grmTooltipText = text
    control.grmTooltip = tooltip
    control:SetScript("OnEnter", function(self)
        local title, lines = normalizeTooltip(self.grmTooltipText, self.grmTooltip)
        showTooltip(self, title, lines)
    end)
    control:SetScript("OnLeave", function() hideTooltip() end)
end

local function createButton(parent, text, width, height, x, y, callback, tooltip)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width or 100, height or 22)
    button:SetPoint("TOPLEFT", parent, "TOPLEFT", x or 0, y or 0)
    button:SetText(text or "")
    button.grmTextButton = true
    GRM335.Style:Control(button)
    if callback then button:SetScript("OnClick", callback) end
    attachTooltip(button, text, tooltip)
    return button
end

local function publicNoteSaveTooltip()
    return __m("Write Guild Note"),{__m("Save the displayed generated Guild Note for this character. This explicit action replaces its current Public Note.")}
end

local function registerSpecialFrame(frameName)
    if not frameName or frameName == "" then return end
    UISpecialFrames = UISpecialFrames or {}
    for index = 1, #UISpecialFrames do
        if UISpecialFrames[index] == frameName then return end
    end
    table.insert(UISpecialFrames, frameName)
end

local function invokeParentCancel(control)
    local parent = control and control:GetParent() or nil
    while parent do
        if type(parent.grmCancel) == "function" then
            parent.grmCancel()
            return true
        end
        parent = parent:GetParent()
    end
    return false
end

local function createSortHeader(parent, label, key, width, x, tooltip, justify)
    -- Flat table-header cells, not detached Blizzard push-buttons. The clickable
    -- region and separators now line up exactly with the roster columns below.
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(width, 27)
    button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, 0)
    button.baseLabel = label
    button.sortKey = key

    button.background = button:CreateTexture(nil, "BACKGROUND")
    button.background:SetAllPoints(button)
    button.background:SetTexture(0.08, 0.11, 0.16, 0.96)

    button.selected = button:CreateTexture(nil, "BORDER")
    button.selected:SetAllPoints(button)
    button.selected:SetTexture(0.16, 0.31, 0.48, 0.72)
    button.selected:SetAlpha(0)

    button.highlight = button:CreateTexture(nil, "ARTWORK")
    button.highlight:SetAllPoints(button)
    button.highlight:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    button.highlight:SetBlendMode("ADD")
    button.highlight:SetAlpha(0)

    button.label = createText(button, label, nil, "LEFT", button, "LEFT", 5, 0)
    button.label:SetPoint("RIGHT", button, "RIGHT", -15, 0)
    button.label:SetJustifyH(justify or "LEFT")
    button.label:SetWordWrap(false)

    button.arrow = createText(button, "", nil, "RIGHT", button, "RIGHT", -4, 0, "RIGHT")
    button.arrow:SetWidth(10)
    button.arrow:SetTextColor(1, 0.82, 0.25)

    if x > 0 then
        local divider = button:CreateTexture(nil, "ARTWORK")
        divider:SetTexture(0.25, 0.32, 0.42, 0.65)
        divider:SetPoint("TOPLEFT", button, "TOPLEFT", 0, -3)
        divider:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 0, 3)
        divider:SetWidth(1)
    end

    button:SetScript("OnEnter", function(self)
        self.highlight:SetAlpha(0.24)
        showTooltip(self, label, { tooltip, "Click again to reverse the sort direction." })
    end)
    button:SetScript("OnLeave", function(self)
        self.highlight:SetAlpha(0)
        hideTooltip()
    end)
    button:SetScript("OnClick", function() UI.SetRosterSort(key) end)
    UI.rosterHeaders[key] = button
    return button
end

local function createEdit(parent, width, height, x, y, multiline)
    local edit
    if multiline then
        edit = CreateFrame("EditBox", nil, parent)
        setBackdrop(edit, 0.75)
        edit:SetTextInsets(7, 7, 6, 6)
        edit:SetMultiLine(true)
        edit:SetFontObject(ChatFontNormal)
    else
        edit = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
        edit:SetFontObject(ChatFontNormal)
    end
    edit:SetSize(width, height)
    edit:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    edit:SetAutoFocus(false)
    edit:SetMaxLetters(multiline and 0 or 255)
    edit:SetScript("OnEscapePressed", function(self)
        if type(self.grmCancel) == "function" then
            self.grmCancel(self)
        elseif not invokeParentCancel(self) then
            self:ClearFocus()
        end
    end)
    GRM335.Style:Control(edit)
    return edit
end

local function createFlatEdit(parent, width, height, x, y)
    local edit = CreateFrame("EditBox", nil, parent)
    edit:SetSize(width, height)
    edit:SetPoint("TOPLEFT", parent, "TOPLEFT", x or 0, y or 0)
    edit:SetAutoFocus(false)
    edit:SetMultiLine(false)
    edit:SetFontObject(ChatFontNormal)
    edit:SetTextInsets(7, 7, 3, 3)
    edit:SetMaxLetters(255)
    edit:SetBackdrop(THIN_BACKDROP)
    edit:SetBackdropColor(0.025, 0.035, 0.05, 0.96)
    edit:SetBackdropBorderColor(0.34, 0.48, 0.64, 1)
    if edit.SetFrameLevel and parent and parent.GetFrameLevel then
        edit:SetFrameLevel(parent:GetFrameLevel() + 3)
    end
    edit:SetScript("OnEscapePressed", function(self)
        if type(self.grmCancel) == "function" then
            self.grmCancel(self)
        elseif not invokeParentCancel(self) then
            self:ClearFocus()
        end
    end)
    GRM335.Style:Control(edit)
    return edit
end

local function bindEnter(edit, callback, multiline)
    if not edit or not callback then return end
    edit:SetScript("OnEnterPressed", function(self)
        if multiline and not (IsControlKeyDown and IsControlKeyDown()) then return end
        callback(self)
        self:ClearFocus()
    end)
end

local function setEditCancel(edit, callback)
    if edit then edit.grmCancel = callback end
end

local function nextFrameName(prefix)
    namedFrameSerial = namedFrameSerial + 1
    return "GRM335" .. tostring(prefix or "Frame") .. tostring(namedFrameSerial)
end

local function hideChoiceMenu()
    local menu = UI.frames.choiceMenu
    if menu and menu:IsShown() then menu:Hide() end
end

-- Popup surfaces are outside the main frame tree: style them explicitly and
-- keep their opaque background above every child of the owning workspace.
local function stylePopup(menu)
    GRM335.Style:Frame(menu)
    local color = ElvUI[1].media and ElvUI[1].media.backdropcolor or { 0.1, 0.1, 0.1 }
    menu:SetBackdropColor(color[1], color[2], color[3], 1)
end

local function drawChoiceMenu(menu)
    local rowHeight = math.max(24, (ElvUI[1].db.general.fontSize or 11) + 10)
    local screenHeight = UIParent:GetHeight() - 24
    local visible = math.min(#menu.rows, #menu.choices, math.max(1, math.floor((screenHeight - 8) / rowHeight)))
    menu.visibleRows = visible
    menu.offset = math.max(0, math.min(menu.offset or 0, #menu.choices - visible))
    menu:SetHeight(math.max(30, visible * rowHeight + 8))
    local scrolling = #menu.choices > visible
    for index, row in ipairs(menu.rows) do
        local item = index <= visible and menu.choices[index + menu.offset] or nil
        row.item = item
        if item then
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", menu, "TOPLEFT", 4, -4 - ((index - 1) * rowHeight))
            row:SetPoint("TOPRIGHT", menu, "TOPRIGHT", scrolling and -24 or -4, -4 - ((index - 1) * rowHeight))
            row:SetHeight(rowHeight)
            GRM335.Style:Font(row.label)
            row.label:SetText(tostring((item.hu and GRM335.Translate(item.label, item.hu)) or item.label or item.value or ""))
            row:Show()
        else row:Hide() end
    end
    menu.scrollBar:SetMinMaxValues(0, math.max(0, #menu.choices - visible))
    menu.scrollBar:SetValue(menu.offset)
    if scrolling then menu.scrollBar:Show() else menu.scrollBar:Hide() end
    stylePopup(menu)
end

local function ensureChoiceMenu()
    if UI.frames.choiceMenu then return UI.frames.choiceMenu end

    local menu = CreateFrame("Frame", nextFrameName("ChoiceMenu"), UIParent)
    registerSpecialFrame(menu:GetName())
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:SetFrameLevel(90)
    menu:SetToplevel(true)
    menu:SetClampedToScreen(true)
    menu:EnableMouse(true)
    stylePopup(menu)
    menu.rows = {}

    local dismiss = CreateFrame("Button", nextFrameName("ChoiceDismiss"), UIParent)
    dismiss:SetAllPoints(UIParent)
    dismiss:SetFrameStrata("FULLSCREEN_DIALOG")
    dismiss:SetFrameLevel(80)
    dismiss:EnableMouse(true)
    dismiss:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    dismiss:SetScript("OnClick", function() menu:Hide() end)
    dismiss:Hide()
    menu.dismissFrame = dismiss
    menu:EnableMouseWheel(true)
    menu:SetScript("OnMouseWheel", function(self, delta)
        self.offset = (self.offset or 0) - delta * 3
        drawChoiceMenu(self)
    end)
    local bar = CreateFrame("Slider", nextFrameName("ChoiceScroll"), menu, "UIPanelScrollBarTemplate")
    menu.scrollBar = bar
    bar:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -6, -18)
    bar:SetPoint("BOTTOMRIGHT", menu, "BOTTOMRIGHT", -6, 18)
    bar:SetValueStep(1)
    bar:SetScript("OnValueChanged", function(_, value)
        local offset = math.floor(value + 0.5)
        if offset ~= menu.offset then menu.offset = offset; drawChoiceMenu(menu) end
    end)
    GRM335.Style:Control(bar)

    for index = 1, 14 do
        local row = CreateFrame("Button", nil, menu)
        row:SetHeight(22)
        row:SetPoint("TOPLEFT", menu, "TOPLEFT", 4, -4 - ((index - 1) * 22))
        row:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -4, -4 - ((index - 1) * 22))
        row.highlight = row:CreateTexture(nil, "BACKGROUND")
        row.highlight:SetAllPoints(row)
        row.highlight:SetTexture(unpack(GRM335.Style.blue))
        row.highlight:SetBlendMode("BLEND")
        row.highlight:SetAlpha(0)
        row.label = createText(row, "", nil, "LEFT", row, "LEFT", 7, 0)
        row.label:SetPoint("RIGHT", row, "RIGHT", -7, 0)
        row.label:SetWordWrap(false)
        row:SetScript("OnEnter", function(self)
            self.highlight:SetAlpha(0.28)
            showTooltip(self, self.label:GetText(), {})
        end)
        row:SetScript("OnLeave", function(self) self.highlight:SetAlpha(0); hideTooltip() end)
        row:SetScript("OnClick", function(self)
            local owner = menu.owner
            local callback = menu.onSelect
            local item = self.item
            menu:Hide()
            if owner and item then
                owner:SetGRMValue(item.value, item.buttonLabel or item.label)
                if type(callback) == "function" then callback(item.value, item) end
            end
        end)
        row:Hide()
        menu.rows[index] = row
    end

    menu:SetScript("OnShow", function(self)
        if self.dismissFrame then self.dismissFrame:Show() end
        if self.Raise then self:Raise() end
    end)
    menu:SetScript("OnHide", function(self)
        if self.dismissFrame then self.dismissFrame:Hide() end
        self.owner = nil
        self.onSelect = nil
        self.choices = nil
        hideTooltip()
        for index = 1, #self.rows do self.rows[index]:Hide() end
    end)
    menu:Hide()
    UI.frames.choiceMenu = menu
    return menu
end

local function createChoiceDropdown(parent, width, height, x, y, choicesProvider, onSelect, tooltip)
    local button = createButton(parent, __m("Unknown"), width or 140, height or 22, x or 0, y or 0, nil, tooltip)
    button.grmValue = ""
    button.grmLabel = "Unknown"
    button.SetGRMValue = function(self, value, label)
        self.grmValue = tostring(value or "")
        self.grmLabel = tostring(label or (self.grmValue ~= "" and self.grmValue or "Unknown"))
        self:SetText(self.grmLabel .. __m("  v"))
    end
    button.GetGRMValue = function(self) return tostring(self.grmValue or "") end
    button:SetScript("OnClick", function(self)
        local menu = ensureChoiceMenu()
        if menu:IsShown() and menu.owner == self then menu:Hide(); return end
        if menu:IsShown() then menu:Hide() end
        local choices = type(choicesProvider) == "function" and choicesProvider() or choicesProvider or {}
        menu.choices = choices
        menu.offset = 0
        local width = math.max(tonumber(self:GetWidth()) or 140, 180)
        for _, item in ipairs(choices) do
            local label = menu.rows[1].label
            label:SetText(tostring((item.hu and GRM335.Translate(item.label, item.hu)) or item.label or item.value or ""))
            width = math.max(width, label:GetStringWidth() + 46)
        end
        menu:SetWidth(math.min(width, UIParent:GetWidth() - 24))
        menu:ClearAllPoints()
        menu:SetPoint("TOPLEFT", self, "BOTTOMLEFT", 0, -2)
        menu.owner = self
        menu.onSelect = onSelect
        drawChoiceMenu(menu)
        menu:Show()
    end)
    button:SetGRMValue("", "Unknown")
    return button
end

-- <summary>Expose the existing 3.3.5-native choice widget to rank and rule extensions.</summary>
UI.CreateChoiceDropdown = createChoiceDropdown

local function createVirtualScrollBar(parent, topOffset, bottomOffset, onOffsetChanged, tooltip)
    local slider = CreateFrame("Slider", nextFrameName("VirtualScroll"), parent, "UIPanelScrollBarTemplate")

    -- UIPanelScrollBarTemplate installs a 3.3.5a FrameXML OnValueChanged handler
    -- which assumes that the slider's parent is a real ScrollFrame and calls
    -- parent:SetVerticalScroll(value). These sliders drive virtualized lists,
    -- so their parent is deliberately a plain panel. Replace the inherited
    -- handler before SetMinMaxValues()/SetValue() can fire it.
    slider.grmOffset = 0
    slider.grmUpdating = true
    slider:SetScript("OnValueChanged", function(self, value)
        if self.grmUpdating then return end
        local offset = math.floor((tonumber(value) or 0) + 0.5)
        if offset == self.grmOffset then return end
        self.grmOffset = offset
        onOffsetChanged(offset)
    end)

    slider:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -4, tonumber(topOffset) or -38)
    slider:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -4, tonumber(bottomOffset) or 28)
    slider:SetMinMaxValues(0, 0)
    slider:SetValueStep(1)
    slider:SetValue(0)
    slider.grmUpdating = false

    attachTooltip(slider, "Scroll", tooltip or "Scroll through the available rows.")
    return slider
end

local function updateVirtualScrollBar(slider, offset, maximum)
    if not slider then return end
    offset = math.max(0, math.floor(tonumber(offset) or 0))
    maximum = math.max(0, math.floor(tonumber(maximum) or 0))
    slider.grmUpdating = true
    slider:SetMinMaxValues(0, maximum)
    slider:SetValue(math.min(offset, maximum))
    slider.grmOffset = math.min(offset, maximum)
    slider.grmUpdating = false
    if maximum > 0 then
        if slider.Enable then slider:Enable() end
        slider:SetAlpha(1)
    else
        if slider.Disable then slider:Disable() end
        slider:SetAlpha(0.38)
    end
end

local function createScrollableEdit(parent, x, y, width, height, maxLetters)
    local scroll = CreateFrame("ScrollFrame", nextFrameName("EditScroll"), parent, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    scroll:SetSize(width, height)
    setBackdrop(scroll, 0.72)

    local edit = CreateFrame("EditBox", nil, scroll)
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    edit:SetFontObject(ChatFontNormal)
    edit:SetWidth(width - 29)
    edit:SetHeight(height)
    edit:SetTextInsets(6, 6, 6, 6)
    edit:SetMaxLetters(tonumber(maxLetters) or 2000)
    edit:SetScript("OnTextChanged", function(self)
        local text = self:GetText() or ""
        local explicitLines = 1
        for _ in string.gmatch(text, "\n") do explicitLines = explicitLines + 1 end
        local wrapped = math.ceil(string.len(text) / math.max(32, math.floor((width - 38) / 7)))
        self:SetHeight(math.max(height, math.max(explicitLines, wrapped) * 14 + 20))
    end)
    edit:SetScript("OnEscapePressed", function(self)
        if type(self.grmCancel) == "function" then self.grmCancel(self)
        elseif not invokeParentCancel(self) then self:ClearFocus() end
    end)
    scroll:SetScrollChild(edit)
    GRM335.Style:ViewportInput(edit,scroll)
    return scroll, edit
end

local function createScrollableText(parent, x, y, width, height)
    local scroll = CreateFrame("ScrollFrame", nextFrameName("TextScroll"), parent, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    scroll:SetSize(width, height)
    setBackdrop(scroll, 0.4)

    local child = CreateFrame("Frame", nil, scroll)
    child:SetWidth(width - 29)
    child:SetHeight(height)
    local text = createText(child, "", nil, "TOPLEFT", child, "TOPLEFT", 8, -8)
    text:SetWidth(width - 45)
    text:SetJustifyH("LEFT")
    text:SetJustifyV("TOP")
    scroll:SetScrollChild(child)

    scroll.SetGRMText = function(self, value)
        text:SetText(tostring(value or ""))
        local measured = text.GetStringHeight and text:GetStringHeight() or 0
        local lineCount = 1
        for _ in string.gmatch(tostring(value or ""), "\n") do lineCount = lineCount + 1 end
        child:SetHeight(math.max(height, measured + 20, lineCount * 14 + 20))
        self:SetVerticalScroll(0)
    end
    scroll.text = text
    scroll.child = child
    return scroll
end

local function createAnchoredScrollableEdit(parent, topLeftX, topLeftY, bottomRightX, bottomRightY, maxLetters)
    local scroll = CreateFrame("ScrollFrame", nextFrameName("AnchoredEditScroll"), parent, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", parent, "TOPLEFT", topLeftX or 0, topLeftY or 0)
    scroll:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", bottomRightX or 0, bottomRightY or 0)
    setBackdrop(scroll, 0.72)

    local edit = CreateFrame("EditBox", nil, scroll)
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    edit:SetFontObject(ChatFontNormal)
    edit:SetTextInsets(6, 6, 6, 6)
    edit:SetMaxLetters(tonumber(maxLetters) or 2000)
    edit:SetScript("OnEscapePressed", function(self)
        if type(self.grmCancel) == "function" then self.grmCancel(self)
        elseif not invokeParentCancel(self) then self:ClearFocus() end
    end)

    local function resize(self)
        local width = math.max(80, (scroll:GetWidth() or 120) - 29)
        local height = math.max(45, scroll:GetHeight() or 80)
        self:SetWidth(width)
        local text = self:GetText() or ""
        local explicitLines = 1
        for _ in string.gmatch(text, "\n") do explicitLines = explicitLines + 1 end
        local wrapped = math.ceil(string.len(text) / math.max(24, math.floor((width - 12) / 7)))
        self:SetHeight(math.max(height, math.max(explicitLines, wrapped) * 14 + 20))
    end
    edit:SetScript("OnTextChanged", resize)
    scroll:SetScript("OnSizeChanged", function() resize(edit) end)
    scroll:SetScrollChild(edit)
    scroll.edit = edit
    scroll.ResizeGRM = function() resize(edit) end
    resize(edit)
    GRM335.Style:ViewportInput(edit,scroll)
    return scroll, edit
end

local function createAnchoredScrollableText(parent, topLeftX, topLeftY, bottomRightX, bottomRightY)
    local scroll = CreateFrame("ScrollFrame", nextFrameName("AnchoredTextScroll"), parent, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", parent, "TOPLEFT", topLeftX or 0, topLeftY or 0)
    scroll:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", bottomRightX or 0, bottomRightY or 0)
    setBackdrop(scroll, 0.4)

    local child = CreateFrame("Frame", nil, scroll)
    local text = createText(child, "", nil, "TOPLEFT", child, "TOPLEFT", 8, -8)
    text:SetJustifyH("LEFT")
    text:SetJustifyV("TOP")
    scroll:SetScrollChild(child)

    local currentValue = ""
    local function resize()
        local width = math.max(80, (scroll:GetWidth() or 120) - 29)
        local height = math.max(45, scroll:GetHeight() or 80)
        child:SetWidth(width)
        text:SetWidth(math.max(50, width - 16))
        text:SetText(currentValue)
        local measured = text.GetStringHeight and text:GetStringHeight() or 0
        local lineCount = 1
        for _ in string.gmatch(currentValue, "\n") do lineCount = lineCount + 1 end
        child:SetHeight(math.max(height, measured + 20, lineCount * 14 + 20))
    end
    scroll:SetScript("OnSizeChanged", resize)
    scroll.SetGRMText = function(self, value, preservePosition)
        currentValue = tostring(value or "")
        resize()
        if not preservePosition then self:SetVerticalScroll(0) end
    end
    scroll.text = text
    scroll.child = child
    scroll.ResizeGRM = resize
    resize()
    return scroll
end

local function getCollapsedPersons()
    GRM335CharDB = GRM335CharDB or {}
    GRM335CharDB.collapsedPersons = GRM335CharDB.collapsedPersons or {}
    return GRM335CharDB.collapsedPersons
end

function UI.IsPersonCollapsed(personId)
    return personId ~= nil and getCollapsedPersons()[personId] == true
end

function UI.SetPersonCollapsed(personId, collapsed)
    if not personId then return end

    -- Anchor the main row to its actual on-screen slot. RC9 attempted to derive
    -- the position from group counts before rendering; that could still jump when
    -- the virtual list was clamped or a sorted/filtered group changed size.
    local mainKey = Store.GetMainKey(personId)
    local screenRow = nil
    for index = 1, #(UI.rosterRows or {}) do
        local data = UI.rosterRows[index] and UI.rosterRows[index].data
        if data and data.personId == personId and data.isMain then
            screenRow = index
            mainKey = data.characterKey or mainKey
            break
        end
    end
    UI.pendingRosterAnchor = {
        characterKey = mainKey,
        screenRow = Util.Clamp(screenRow or 1, 1, math.max(1, UI.visibleRosterRows or 1)),
        fallbackOffset = math.max(0, tonumber(UI.rosterOffset) or 0),
    }

    local state = getCollapsedPersons()
    if collapsed then state[personId] = true else state[personId] = nil end
    if collapsed and UI.selectedPersonId == personId and mainKey then
        UI.selectedCharacterKey = mainKey
    end
    UI.RefreshRoster()
end

function UI.TogglePersonCollapsed(personId)
    UI.SetPersonCollapsed(personId, not UI.IsPersonCollapsed(personId))
end

local function createCheck(parent, text, x, y, getter, setter, tooltip)
    local check = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    GRM335.Style:Control(check)
    check:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    check:SetSize(24, 24)
    local label = createText(parent, text, nil, "LEFT", check, "RIGHT", 2, 1)
    check.label = label
    check:SetScript("OnClick", function(self)
        setter(self:GetChecked() == 1 or self:GetChecked() == true)
        UI.RefreshAll()
    end)
    check.Refresh = function(self) self:SetChecked(getter() and 1 or nil) end
    attachTooltip(check, text, tooltip or ("Toggle '" .. tostring(text) .. "'."))
    return check
end

showTooltip = function(owner, title, lines)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:AddLine(title or "", 0.49, 0.78, 1)
    for index = 1, #(lines or {}) do
        local line = lines[index]
        if type(line) == "table" then GameTooltip:AddLine(line[1] or "", line[2] or 1, line[3] or 1, line[4] or 1, true)
        else GameTooltip:AddLine(tostring(line), 0.85, 0.85, 0.85, true) end
    end
    GameTooltip:Show()
end

hideTooltip = function() GameTooltip:Hide() end

local function requireEditPermission(capability)
    capability = capability or "ManageMainAlt"
    if GRM335.Permissions.Can(capability) then return true end
    GRM335.Error("Read-only: permission required: " .. capability)
    return false
end

local function setStatus(message, isError)
    if not UI.frames.status then return end
    UI.frames.status:SetText(tostring(message or ""))
    if isError then UI.frames.status:SetTextColor(1, 0.38, 0.3)
    else UI.frames.status:SetTextColor(0.7, 0.75, 0.82) end
end

local function getGuild()
    return Store.GetGuild()
end

local function saveWindowPosition(frame)
    if not GRM335CharDB then return end
    local point, _, relativePoint, x, y = frame:GetPoint(1)
    GRM335CharDB.window = { point = point, relativePoint = relativePoint, x = x, y = y }
end

local function restoreWindowPosition(frame)
    local saved = GRM335CharDB and GRM335CharDB.window
    frame:ClearAllPoints()
    if saved and saved.point and saved.x and saved.y then
        frame:SetPoint(saved.point, UIParent, saved.relativePoint or saved.point, saved.x, saved.y)
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
end

local function characterDisplay(characterKey)
    local record = Roster.GetRecord(characterKey)
    return record and record.name or Util.ShortName(characterKey)
end

local function warningColor(severity)
    severity = tonumber(severity) or 0
    if severity >= 3 then return 1, 0.25, 0.2 end
    if severity == 2 then return 1, 0.65, 0.15 end
    if severity == 1 then return 1, 0.9, 0.35 end
    return 0.65, 0.65, 0.65
end

local function refreshTabButtons()
    for name, button in pairs(UI.tabs) do
        GRM335.Style:Select(button, name == UI.currentTab)
        if name == UI.currentTab then
            button:LockHighlight()
        else
            button:UnlockHighlight()
        end
    end
end

local ROSTER_SORT_DEFAULT_ASCENDING = {
    name = true,
    rank = true,
    gs = false,
    tags = true,
    warnings = false,
    activity = true,
}

local ROSTER_SORT_LABELS = {
    name = "Character",
    rank = "Rank",
    gs = "GS",
    tags = "Tags",
    warnings = "Warn",
    activity = "Activity",
}

local ROSTER_MEMBERSHIP_FILTERS = {
    { value = "all", label = "All records", buttonLabel = "All records", hu = "Minden rekord" },
    { value = "guild", label = "Guild only", buttonLabel = "Guild only", hu = "Csak guildtagok" },
    { value = "external", label = "External only", buttonLabel = "External only", hu = "Csak külsősök" },
}

local ROSTER_PRESENCE_FILTERS = {
    { value = "any", label = "Any presence", buttonLabel = "Any presence", hu = "Bármely jelenlét" },
    { value = "online", label = "Online", buttonLabel = "Online", hu = "Online" },
    { value = "offline", label = "Offline", buttonLabel = "Offline", hu = "Offline" },
    { value = "party", label = "Party only", buttonLabel = "Party only", hu = "Csak party" },
    { value = "raid", label = "Raid only", buttonLabel = "Raid only", hu = "Csak raid" },
}

local ROSTER_ACTIVITY_FILTERS = {
    { value = "any", label = "Any activity", buttonLabel = "Any activity", hu = "Bármely aktivitás" },
    { value = "active", label = "Active", buttonLabel = "Active", hu = "Aktív" },
    { value = "inactive", label = "Inactive", buttonLabel = "Inactive", hu = "Inaktív" },
    { value = "unknown", label = "Unknown", buttonLabel = "Unknown", hu = "Ismeretlen" },
}

local function filterLabel(choices, value)
    for index = 1, #choices do
        if choices[index].value == value then return GRM335.Translate(choices[index].buttonLabel or choices[index].label, choices[index].hu) end
    end
    return value
end

local function saveRosterFilters()
    GRM335CharDB = GRM335CharDB or {}
    GRM335CharDB.rosterFilters = {
        membership = UI.rosterMembershipFilter,
        presence = UI.rosterPresenceFilter,
        activity = UI.rosterActivityFilter,
    }
end

local function restoreRosterFilters()
    local saved = GRM335CharDB and GRM335CharDB.rosterFilters or nil
    local membership = saved and tostring(saved.membership or "") or ""
    local presence = saved and tostring(saved.presence or "") or ""
    local activity = saved and tostring(saved.activity or "") or ""
    if membership ~= "guild" and membership ~= "external" then membership = "all" end
    if presence ~= "online" and presence ~= "offline" and presence ~= "party" and presence ~= "raid" then
        presence = "any"
    end
    if activity ~= "active" and activity ~= "inactive" and activity ~= "unknown" then activity = "any" end
    UI.rosterMembershipFilter = membership
    UI.rosterPresenceFilter = presence
    UI.rosterActivityFilter = activity
end

function UI.SetRosterFilter(kind, value)
    value = tostring(value or "")
    if kind == "membership" then
        if value ~= "guild" and value ~= "external" then value = "all" end
        UI.rosterMembershipFilter = value
    elseif kind == "presence" then
        if value ~= "online" and value ~= "offline" and value ~= "party" and value ~= "raid" then value = "any" end
        UI.rosterPresenceFilter = value
    elseif kind == "activity" then
        if value ~= "active" and value ~= "inactive" and value ~= "unknown" then value = "any" end
        UI.rosterActivityFilter = value
    else
        return
    end
    saveRosterFilters()
    UI.rosterOffset = 0
    UI.selectedPersonId = nil
    UI.selectedCharacterKey = nil
    UI.RefreshRoster()
end

local function getRosterFilterContext()
    local membership = Roster.GetGroupMembership and Roster.GetGroupMembership() or { party = {}, raid = {} }
    return {
        membership = UI.rosterMembershipFilter,
        presence = UI.rosterPresenceFilter,
        activity = UI.rosterActivityFilter,
        partyKeys = membership.party or {},
        raidKeys = membership.raid or {},
    }
end

local function updateRosterSortHeaders()
    for key, button in pairs(UI.rosterHeaders or {}) do
        local label = button.baseLabel or ROSTER_SORT_LABELS[key] or key
        if button.label then button.label:SetText(label) end
        if key == UI.rosterSortKey then
            if button.arrow then button.arrow:SetText(UI.rosterSortAscending and "^" or __m("v")) end
            if button.selected then button.selected:SetAlpha(0.72) end
            if button.label then button.label:SetTextColor(1, 0.9, 0.52) end
        else
            if button.arrow then button.arrow:SetText("") end
            if button.selected then button.selected:SetAlpha(0) end
            if button.label then button.label:SetTextColor(0.88, 0.88, 0.88) end
        end
    end
end

function UI.SetRosterSort(key)
    if ROSTER_SORT_DEFAULT_ASCENDING[key] == nil then return end
    if UI.rosterSortKey == key then
        UI.rosterSortAscending = not UI.rosterSortAscending
    else
        UI.rosterSortKey = key
        UI.rosterSortAscending = ROSTER_SORT_DEFAULT_ASCENDING[key]
    end
    GRM335CharDB = GRM335CharDB or {}
    GRM335CharDB.rosterSort = {
        key = UI.rosterSortKey,
        ascending = UI.rosterSortAscending == true,
    }
    UI.rosterOffset = 0
    updateRosterSortHeaders()
    setStatus(__m("Roster sorted by ") .. tostring(ROSTER_SORT_LABELS[key] or key)
        .. (UI.rosterSortAscending and __m(" ascending") or __m(" descending")))
    UI.RefreshRoster()
end

local function restoreRosterSort()
    local saved = GRM335CharDB and GRM335CharDB.rosterSort
    local key = saved and tostring(saved.key or "") or ""
    if ROSTER_SORT_DEFAULT_ASCENDING[key] == nil then key = "name" end
    UI.rosterSortKey = key
    if saved and type(saved.ascending) == "boolean" then
        UI.rosterSortAscending = saved.ascending
    else
        UI.rosterSortAscending = ROSTER_SORT_DEFAULT_ASCENDING[key]
    end
end

local function getVisibleRosterRowCount()
    local panel = UI.frames.rosterListPanel
    local height = panel and tonumber(panel:GetHeight()) or 0
    if height <= 0 then return math.min(16, #UI.rosterRows) end
    -- Header + footer consume roughly 79 pixels; rows use a compact 26-pixel
    -- pitch. Clamp to the number of pre-created rows for deterministic memory use.
    return Util.Clamp(math.floor((height - 79) / 26), 12, #UI.rosterRows)
end

local function flattenRosterGroups(groups)
    local result = {}
    local totalCharacters = 0
    -- Party/Raid views are swap-planning views: when any linked character is in
    -- the current group, every known character of that person must remain visible.
    -- Ignore (but do not erase) the locally saved collapse state in those modes.
    local forceExpanded = UI.rosterPresenceFilter == "party" or UI.rosterPresenceFilter == "raid"
    for groupIndex = 1, #groups do
        local group = groups[groupIndex]
        local characters = group.characterRows or {}
        totalCharacters = totalCharacters + #characters
        local collapsed = not forceExpanded and #characters > 1 and UI.IsPersonCollapsed(group.id)
        for characterIndex = 1, #characters do
            if characterIndex == 1 or not collapsed then
                local character = characters[characterIndex]
                result[#result + 1] = {
                    personId = group.id,
                    group = group,
                    characterKey = character.key,
                    record = character.record,
                    isMain = character.isMain == true,
                    collapsed = collapsed,
                    forceExpanded = forceExpanded,
                    groupSize = #characters,
                    gearScore = tonumber(character.gearScore) or 0,
                    gearScoreText = tostring(character.gearScoreText or ""),
                    gearScoreSource = tostring(character.gearScoreSource or ""),
                    rankIndex = tonumber(character.rankIndex) or 99,
                    rankName = tostring(character.rankName or ""),
                    groupIndex = groupIndex,
                    characterIndex = characterIndex,
                }
            end
        end
    end
    return result, totalCharacters
end

function UI.ShowTab(name)
    if name == "REPORTS" then name = "ROSTER" end
    if name == "HELP" then GRM335.OpenHelp(); return end
    if name == "OPTIONS" or name == "PERMISSIONS" then
        GRM335.OpenOptions(name == "PERMISSIONS" and "setup" or nil)
        return
    end
    if not UI.frames.main then UI.Initialize() end
    if name == "PERSONAL" and not GRM335.PersonalUI.ready then GRM335.PersonalUI:Create(UI.frames.content) end
    hideChoiceMenu()
    if UI.frames.characterMenu and UI.frames.characterMenu:IsShown() then
        UI.frames.characterMenu:Hide()
    end
    UI.currentTab = name
    for tabName, frame in pairs(UI.frames.contentTabs or {}) do
        if tabName == name then frame:Show() else frame:Hide() end
    end
    refreshTabButtons()
    UI.RefreshCurrent()
end

local function createMainFrame()
    local frame = CreateFrame("Frame", "GRM335MainFrame", UIParent)
    registerSpecialFrame("GRM335MainFrame")
    local availableWidth = UIParent and UIParent:GetWidth() or 1280
    local availableHeight = UIParent and UIParent:GetHeight() or 800
    frame:SetSize(math.min(1540, math.max(1040, availableWidth - 40)), math.min(920, math.max(680, availableHeight - 40)))
    frame:SetFrameStrata("HIGH")
    frame:SetToplevel(true)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
    frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); saveWindowPosition(self) end)
    if frame.SetTemplate then
        frame:SetTemplate("Transparent")
    else
        frame:SetBackdrop(BACKDROP)
        frame:SetBackdropColor(0.025, 0.03, 0.045, 0.98)
    end
    restoreWindowPosition(frame)

    local title = createText(frame, GRM335.DisplayName, 17, "TOPLEFT", frame, "TOPLEFT", 22, -18)
    GRM335.Style:Font(title,17,"blue")
    local subtitle = createText(frame, "", 11, "TOPLEFT", frame, "TOPLEFT", 22, -39)
    subtitle:SetTextColor(0.7, 0.72, 0.76)

    local runtime = createText(frame, __m("WotLK 3.3.5a build 12340 only"), nil, "TOPRIGHT", frame, "TOPRIGHT", -46, -22, "RIGHT")
    runtime:SetTextColor(0.45, 0.8, 0.45)

    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    GRM335.Style:Close(close)
    close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -5, -5)
    close:SetScript("OnClick", function() frame:Hide() end)
    attachTooltip(close, "Close", "Close the Guild Roster Manager window.")

    local tabNames = {
        { "ROSTER", GRM335.Translate("Roster", "Taglista") },
        { "PERSONAL", GRM335.Translate("Own characters", "Saját karakterek") },
        { "AUDIT", GRM335.Translate("Audit", "Napló") },
        { "SYNC", GRM335.Translate("Sync", "Szinkron") },
        { "EXPORT", GRM335.Translate("Export / Import", "Export / Import") },
        { "OPTIONS", GRM335.Translate("Options", "Beállítások") },
        { "REQUESTS", GRM335.Translate("Requests", "Kérelmek") },
        { "RULES", GRM335.Translate("Rules", "Szabályok") },
        { "HELP", GRM335.Translate("Help", "Súgó") },
    }
    local x = 18
    for index = 1, #tabNames do
        local name, label = tabNames[index][1], tabNames[index][2]
        local width = name == "EXPORT" and 110 or name == "PERSONAL" and 116 or name == "REPORTS" and 106 or 84
        local button = createButton(frame, label, width, 25, x, -70, function() UI.ShowTab(name) end)
        UI.tabs[name] = button
        x = x + width + 4
    end

    local content = CreateFrame("Frame", nil, frame)
    content:SetPoint("TOPLEFT", frame, "TOPLEFT", 17, -100)
    content:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -17, 42)
    setBackdrop(content, 0.45)
    UI.frames.content = content
    UI.frames.contentTabs = {}

    local status = createText(frame, __m("Initializing..."), nil, "BOTTOMLEFT", frame, "BOTTOMLEFT", 22, 18)
    status:SetTextColor(0.7, 0.75, 0.82)
    status:SetWidth(850)
    UI.frames.status = status

    local versionText = createText(frame, __m("v") .. GRM335.Version, nil, "BOTTOMRIGHT", frame, "BOTTOMRIGHT", -22, 18, "RIGHT")
    versionText:SetTextColor(0.5, 0.55, 0.62)

    frame:SetScript("OnShow", function()
        local now = Util.Now()
        if (tonumber(Roster.lastScanAt) or 0) == 0 or now - (tonumber(Roster.lastScanAt) or 0) > 5 then
            Roster.RequestScan(0.2)
        end
        UI.dirty = true
        UI.RefreshCurrent()
    end)
    frame:SetScript("OnHide", function()
        if UI.refreshHandle then UI.refreshHandle:Cancel(); UI.refreshHandle = nil end
        UI.refreshPending = false
        if UI.frames.characterMenu then UI.frames.characterMenu:Hide() end
        hideChoiceMenu()
        if UI.frames.linkDialog and UI.frames.linkDialog:IsShown() then UI.frames.linkDialog:Hide() end
        if UI.frames.externalDialog and UI.frames.externalDialog:IsShown() then UI.frames.externalDialog:Hide() end
    end)
    frame:Hide()
    UI.frames.main = frame
end

local function nameWithLevel(name, record)
    local level = record and tonumber(record.level)
    if level and level > 0 then return name .. " (" .. level .. ")" end
    return name
end

local function createRosterRow(parent, index)
    local row = CreateFrame("Button", nil, parent)
    row:SetHeight(25)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", 8, -39 - ((index - 1) * 26))
    row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -25, -39 - ((index - 1) * 26))
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    row.groupBackground = row:CreateTexture(nil, "BACKGROUND")
    row.groupBackground:SetAllPoints(row)
    row.groupBackground:SetTexture(0.12, 0.2, 0.28, 0.5)
    row.groupBackground:SetAlpha(0)

    row.highlight = row:CreateTexture(nil, "BACKGROUND")
    row.highlight:SetAllPoints(row)
    row.highlight:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    row.highlight:SetBlendMode("ADD")
    row.highlight:SetAlpha(0)

    row.separator = row:CreateTexture(nil, "ARTWORK")
    row.separator:SetTexture(0.25, 0.32, 0.42, 0.55)
    row.separator:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
    row.separator:SetPoint("TOPRIGHT", row, "TOPRIGHT", 0, 0)
    row.separator:SetHeight(1)
    row.separator:SetAlpha(0)

    -- Do not place Unicode status glyphs before the character name. The original
    -- WotLK fonts render several circle symbols as a coloured question mark.
    -- Online/offline state is shown explicitly in the Activity column instead.
    row.collapse = CreateFrame("Button", nil, row)
    row.collapse:SetSize(16, 18)
    row.collapse:SetPoint("LEFT", row, "LEFT", 2, 0)
    row.collapse.text = createText(row.collapse, "", 12, "CENTER", row.collapse, "CENTER", 0, 0, "CENTER")
    row.collapse:SetScript("OnClick", function(self)
        local data = self:GetParent().data
        if data and data.isMain and (tonumber(data.groupSize) or 0) > 1 then
            UI.TogglePersonCollapsed(data.personId)
        end
    end)
    row.collapse:SetScript("OnEnter", function(self)
        local data = self:GetParent().data
        if data and data.isMain and (tonumber(data.groupSize) or 0) > 1 then
            showTooltip(self, data.collapsed and "Expand person group" or "Collapse person group", {
                data.collapsed and "Show every linked alt underneath this main." or "Hide linked alts and keep only the main row visible.",
                tostring(data.groupSize - 1) .. " linked alt(s).",
            })
        end
    end)
    row.collapse:SetScript("OnLeave", hideTooltip)

    row.role = createText(row, "", nil, "LEFT", row, "LEFT", 20, 0)
    row.role:SetWidth(13)
    row.role:SetJustifyH("CENTER")
    row.name = createText(row, "", nil, "LEFT", row, "LEFT", 36, 0)
    row.name:SetWidth(125)
    row.name:SetWordWrap(false)
    row.rank = createText(row, "", nil, "LEFT", row, "LEFT", 167, 0)
    row.rank:SetWidth(64)
    row.rank:SetWordWrap(false)
    row.rank:SetTextColor(0.72, 0.75, 0.8)
    row.gearScore = createText(row, "", nil, "CENTER", row, "LEFT", 251, 0, "CENTER")
    row.gearScore:SetWidth(42)
    row.gearScore:SetTextColor(0.48, 0.82, 1)
    row.tags = createText(row, "", nil, "LEFT", row, "LEFT", 280, 0)
    row.tags:SetWidth(62)
    row.tags:SetWordWrap(false)
    row.warnings = createText(row, "", nil, "CENTER", row, "LEFT", 365, 0, "CENTER")
    row.warnings:SetWidth(43)
    row.lastOnline = createText(row, "", nil, "RIGHT", row, "LEFT", 447, 0, "RIGHT")
    row.lastOnline:SetWidth(58)
    row.lastOnline:SetWordWrap(false)

    row:SetScript("OnEnter", function(self)
        self.highlight:SetAlpha(0.25)
        local data = self.data
        if not data then return end
        local group = data.group or {}
        local record = data.record
        local lines = {
            data.isMain and "Relationship: Main" or ("Relationship: Alt of " .. characterDisplay(group.mainKey)),
            "Person group: " .. tostring(group.displayName or "-"),
        }
        if group.activityState == "inactive" then
            lines[#lines + 1] = "Person activity: Inactive - every linked guild character has been offline for at least " .. tostring(group.inactivityMonths or 3) .. " month(s)"
        elseif group.activityState == "active" then
            lines[#lines + 1] = "Person activity: Active"
        elseif group.activityState == "unknown" then
            lines[#lines + 1] = "Person activity: Unknown - incomplete last-online data"
        end
        if record and record.status == "external" then
            lines[#lines + 1] = "Membership: External - not in this guild"
            lines[#lines + 1] = "Current guild: " .. tostring(record.externalGuild ~= "" and record.externalGuild or "none / unknown")
            lines[#lines + 1] = "Verified: " .. Util.FormatDate(record.externalVerifiedAt, true)
                .. " via " .. tostring(record.externalVerificationSource or "unknown")
        else
            lines[#lines + 1] = "Guild rank: " .. tostring(record and record.rankName ~= "" and record.rankName or "Unknown")
        end
        lines[#lines + 1] = "Activity: " .. Roster.GetLastOnlineText(record)
        if data.isMain and (tonumber(data.groupSize) or 0) > 1 then
            lines[#lines + 1] = (data.collapsed and "Group collapsed: " or "Group expanded: ")
                .. tostring(data.groupSize - 1) .. " linked alt(s)"
        end
        if data.gearScore > 0 then
            lines[#lines + 1] = "GearScore: " .. tostring(data.gearScore)
                .. " (" .. tostring(data.gearScoreText) .. ", source: " .. tostring(data.gearScoreSource ~= "" and data.gearScoreSource or "unknown") .. ")"
        else
            lines[#lines + 1] = "GearScore: no manual fallback, Guild Note, Officer Note or local GearScore cache value"
        end
        if Profile and Profile.GetDetails then
            local profileDetails = Profile.GetDetails(data.characterKey)
            if profileDetails then
                for group,score in pairs({[1]=profileDetails.gearLensScore,[2]=profileDetails.offGearLensScore}) do
                    lines[#lines+1]="Build "..group.." GLS: "..score.value..(score.partial and " ?" or "")
                        .." ("..score.profile..", v"..score.version..", "..Util.FormatDate(score.stamp,true)..")"
                end
                if profileDetails.observationStatus~="" then lines[#lines+1]="Observation: "..profileDetails.observationStatus end
                local mainSpec = Util.Trim(profileDetails.spec)
                local offSpec = Util.Trim(profileDetails.offSpec)
                if mainSpec ~= "" then lines[#lines + 1] = "Build 1 specialization: " .. mainSpec end
                if offSpec ~= "" or (tonumber(profileDetails.offGearScore) or 0) > 0 then
                    local text = offSpec ~= "" and offSpec or "Unknown"
                    if (tonumber(profileDetails.offGearScore) or 0) > 0 then
                        text = text .. ", " .. Profile.FormatGearScore(profileDetails.offGearScore) .. " GS"
                    end
                    lines[#lines + 1] = "Build 2 specialization: " .. text
                end
            end
        end
        if GRM335.RosterProfiles then for _,line in ipairs(GRM335.RosterProfiles.TooltipLines(data.characterKey)) do lines[#lines+1]=line end end
        if record then
            lines[#lines + 1] = "Guild Note: " .. (record.publicNote ~= "" and record.publicNote or "-")
            lines[#lines + 1] = "Officer Note: " .. (record.officerNote ~= "" and record.officerNote or "-")
        end
        if #(group.tags or {}) > 0 then lines[#lines + 1] = "Person tags: " .. table.concat(group.tags, ", ") end
        if (tonumber(group.totalWarnings) or 0) > 0 then
            lines[#lines + 1] = "Person warnings: " .. tostring(group.activeWarnings or 0)
                .. " active / " .. tostring(group.totalWarnings or 0) .. " total"
        end
        if group.privateNote and group.privateNote ~= "" then lines[#lines + 1] = "Private synced note: " .. group.privateNote end
        lines[#lines + 1] = "Left-click: select. Right-click: character actions."
        showTooltip(self, record and record.name or characterDisplay(data.characterKey), lines)
    end)
    row:SetScript("OnLeave", function(self)
        if not self.data or UI.selectedCharacterKey ~= self.data.characterKey then self.highlight:SetAlpha(0) end
        hideTooltip()
    end)
    row:SetScript("OnClick", function(self, button)
        local data = self.data
        if not data then return end
        hideChoiceMenu()
        if button ~= "RightButton" and UI.frames.characterMenu and UI.frames.characterMenu:IsShown() then
            UI.frames.characterMenu:Hide()
        end
        local personChanged = UI.selectedPersonId ~= data.personId
        UI.selectedPersonId = data.personId
        UI.selectedCharacterKey = data.characterKey
        if personChanged then
            UI.selectedWarningId = nil
            UI.selectedTag = nil
            UI.characterOffset = 0
            UI.warningOffset = 0
            UI.tagOffset = 0
        end
        UI.RefreshRoster()
        if button == "RightButton" and openCharacterMenu then openCharacterMenu(self, data.characterKey) end
    end)
    return row
end

local function createCharacterRow(parent, index)
    local row = CreateFrame("Button", nil, parent)
    row:SetHeight(54)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", 5, -5 - ((index - 1) * 56))
    row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -25, -5 - ((index - 1) * 56))
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row.highlight = row:CreateTexture(nil, "BACKGROUND")
    row.highlight:SetAllPoints(row)
    row.highlight:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    row.highlight:SetBlendMode("ADD")
    row.highlight:SetAlpha(0)

    row.main = createText(row, "", 13, "TOPLEFT", row, "TOPLEFT", 5, -6)
    row.name = createText(row, "", nil, "TOPLEFT", row, "TOPLEFT", 25, -5)
    row.name:SetWidth(100)
    row.name:SetWordWrap(false)
    row.class = createText(row, "", nil, "TOPLEFT", row, "TOPLEFT", 128, -5)
    row.class:SetWidth(84)
    row.class:SetWordWrap(false)
    row.rank = createText(row, "", nil, "TOPLEFT", row, "TOPLEFT", 215, -5)
    row.rank:SetWidth(90)
    row.rank:SetWordWrap(false)
    row.profile = createText(row, "", nil, "TOPLEFT", row, "TOPLEFT", 308, -5)
    row.profile:SetPoint("TOPRIGHT",row,"TOPRIGHT",-110,-5)
    row.profile:SetTextColor(0.48, 0.82, 1)
    row.profile:SetWordWrap(false)
    row.activity = createText(row, "", nil, "TOPRIGHT", row, "TOPRIGHT", -7, -5, "RIGHT")
    row.activity:SetWidth(95)
    row.activity:SetWordWrap(false)

    row.publicLabel = createText(row, __m("Guild:"), nil, "TOPLEFT", row, "TOPLEFT", 25, -23)
    row.publicLabel:SetTextColor(0.55, 0.7, 0.85)
    row.publicNote = createText(row, "", nil, "TOPLEFT", row, "TOPLEFT", 64, -23)
    row.publicNote:SetPoint("TOPRIGHT", row, "TOPRIGHT", -7, -23)
    row.publicNote:SetWordWrap(false)

    row.officerLabel = createText(row, __m("Officer:"), nil, "TOPLEFT", row, "TOPLEFT", 25, -39)
    row.officerLabel:SetTextColor(0.88, 0.68, 0.35)
    row.officerNote = createText(row, "", nil, "TOPLEFT", row, "TOPLEFT", 72, -39)
    row.officerNote:SetPoint("TOPRIGHT", row, "TOPRIGHT", -151, -39)
    row.officerNote:SetWordWrap(false)
    row.suggestion = createText(row, "", nil, "TOPRIGHT", row, "TOPRIGHT", -7, -39, "RIGHT")
    row.suggestion:SetWidth(140)
    row.suggestion:SetWordWrap(false)

    row:SetScript("OnClick", function(self, button)
        if not self.data then return end
        hideChoiceMenu()
        if button ~= "RightButton" and UI.frames.characterMenu and UI.frames.characterMenu:IsShown() then
            UI.frames.characterMenu:Hide()
        end
        UI.selectedCharacterKey = self.data.key
        UI.RefreshRoster()
        if button == "RightButton" and openCharacterMenu then openCharacterMenu(self, self.data.key) end
    end)
    row:SetScript("OnEnter", function(self)
        self.highlight:SetAlpha(0.25)
        if not self.data then return end
        local record = self.data.record
        local lines = { self.data.isMain and "Relationship: Main" or "Relationship: Alt" }
        if record then
            lines[#lines + 1] = "Class / level: " .. tostring(record.class or "Unknown") .. " " .. tostring(record.level or "?")
            if record.status == "external" then
                lines[#lines + 1] = "Membership: External - not in this guild"
                lines[#lines + 1] = "Current guild: " .. tostring(record.externalGuild ~= "" and record.externalGuild or "none / unknown")
                lines[#lines + 1] = "Verified: " .. Util.FormatDate(record.externalVerifiedAt, true)
                    .. " via " .. tostring(record.externalVerificationSource or "unknown")
            else
                lines[#lines + 1] = "Guild rank: " .. tostring(record.rankName or "Unknown")
            end
            lines[#lines + 1] = "Activity: " .. Roster.GetLastOnlineText(record)
            lines[#lines + 1] = "Public guild note: " .. (record.publicNote ~= "" and record.publicNote or "-")
            if Roster.CanViewOfficerNotes() then
                lines[#lines + 1] = "Officer guild note: " .. (record.officerNote ~= "" and record.officerNote or "-")
            end
            local score, state = GRM335.GetGearLensScore(record.guid or record.name)
            if score then
                lines[#lines + 1] = "GearLensScore: " .. (state == "C" and "~" or "") .. score.value
                    .. " (" .. score.profile .. ")"
            end
        else
            lines[#lines + 1] = "No saved guild-roster details"
        end
        if Profile and Profile.GetDetails then
            local profile = Profile.GetDetails(self.data.key)
            if profile then
                for group,score in pairs({[1]=profile.gearLensScore,[2]=profile.offGearLensScore}) do
                    lines[#lines+1]="Build "..group.." GLS: "..score.value..(score.partial and " ?" or "")
                        .." ("..score.profile..", v"..score.version..", "..Util.FormatDate(score.stamp,true)..")"
                end
                if tonumber(profile.gearScore) and profile.gearScore > 0 then
                    lines[#lines + 1] = "GearScore / avg ilvl: " .. tostring(profile.gearScore)
                        .. " / " .. tostring(profile.averageItemLevel > 0 and profile.averageItemLevel or "-")
                    if profile.gearScoreSource and profile.gearScoreSource ~= "" then
                        lines[#lines + 1] = "GearScore source: " .. tostring(profile.gearScoreSource)
                    end
                end
                if profile.spec and profile.spec ~= "" then lines[#lines + 1] = "Specialization: " .. profile.spec end
                local professions = {}
                if profile.profession1 and profile.profession1 ~= "" then professions[#professions + 1] = profile.profession1 end
                if profile.profession2 and profile.profession2 ~= "" then professions[#professions + 1] = profile.profession2 end
                if #professions > 0 then lines[#lines + 1] = "Professions: " .. table.concat(professions, " / ") end
                if profile.capturedAt and profile.capturedAt > 0 then
                    lines[#lines + 1] = "Observed: " .. Util.FormatDuration(profile.age or 0) .. " ago via " .. tostring(profile.source or "unknown")
                end
            end
        end
        if self.data.suggestion then
            local suggestion = self.data.suggestion
            lines[#lines + 1] = "Detected main: " .. tostring(suggestion.mainName or "?")
            lines[#lines + 1] = "Source / format: " .. tostring(suggestion.source or "?") .. " / " .. tostring(suggestion.format or "?")
            lines[#lines + 1] = "Confidence: " .. tostring(suggestion.confidence or 0) .. "%"
            if Roster.IsSuggestionSuppressed and Roster.IsSuggestionSuppressed(self.data.key) then
                lines[#lines + 1] = "Manual override: this exact detected relationship is ignored until the note evidence changes or Apply detected is used."
            end
            if not suggestion.resolved then lines[#lines + 1] = "The referenced main is not in the current guild roster." end
        end
        lines[#lines + 1] = "Left-click: select. Right-click: character actions."
        showTooltip(self, characterDisplay(self.data.key), lines)
    end)
    row:SetScript("OnLeave", function(self)
        if not self.data or UI.selectedCharacterKey ~= self.data.key then self.highlight:SetAlpha(0) end
        hideTooltip()
    end)
    return row
end

local function createTagRow(parent, index)
    local row = CreateFrame("Button", nil, parent)
    row:SetHeight(25)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", 5, -5 - ((index - 1) * 27))
    row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -25, -5 - ((index - 1) * 27))
    row.background = row:CreateTexture(nil, "BACKGROUND")
    row.background:SetAllPoints(row)
    row.background:SetTexture(0.10, 0.13, 0.18, 0.86)
    row.highlight = row:CreateTexture(nil, "ARTWORK")
    row.highlight:SetAllPoints(row)
    row.highlight:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    row.highlight:SetBlendMode("ADD")
    row.highlight:SetAlpha(0)
    row.mark = createText(row, "", nil, "LEFT", row, "LEFT", 7, 0)
    row.mark:SetWidth(15)
    row.label = createText(row, "", nil, "LEFT", row, "LEFT", 24, 0)
    row.label:SetPoint("RIGHT", row, "RIGHT", -7, 0)
    row.label:SetWordWrap(false)
    row:SetScript("OnClick", function(self)
        UI.selectedTag = self.tag
        UI.RefreshRoster()
    end)
    row:SetScript("OnEnter", function(self)
        self.highlight:SetAlpha(0.22)
        if self.tag then showTooltip(self, "Person tag", { self.tag, "Click to select this tag for removal." }) end
    end)
    row:SetScript("OnLeave", function(self)
        self.highlight:SetAlpha(self.tag and UI.selectedTag == self.tag and 0.35 or 0)
        hideTooltip()
    end)
    return row
end

local function createWarningRow(parent, index)
    local row = CreateFrame("Button", nil, parent)
    row:SetHeight(47)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", 5, -34 - ((index - 1) * 49))
    row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -25, -34 - ((index - 1) * 49))
    row.highlight = row:CreateTexture(nil, "BACKGROUND")
    row.highlight:SetAllPoints(row)
    row.highlight:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    row.highlight:SetBlendMode("ADD")
    row.highlight:SetAlpha(0)
    row.severity = createText(row, "", 13, "TOPLEFT", row, "TOPLEFT", 5, -6)
    row.severity:SetWidth(28)
    row.category = createText(row, "", nil, "TOPLEFT", row, "TOPLEFT", 36, -5)
    row.category:SetPoint("TOPRIGHT", row, "TOPRIGHT", -118, -5)
    row.category:SetWordWrap(false)
    row.status = createText(row, "", nil, "TOPRIGHT", row, "TOPRIGHT", -5, -5, "RIGHT")
    row.status:SetWidth(112)
    row.status:SetWordWrap(false)
    row.reason = createText(row, "", nil, "TOPLEFT", row, "TOPLEFT", 36, -24)
    row.reason:SetPoint("TOPRIGHT", row, "TOPRIGHT", -7, -24)
    row.reason:SetWordWrap(false)
    row:SetScript("OnClick", function(self)
        if self.data then UI.selectedWarningId = self.data.id; UI.RefreshRoster() end
    end)
    row:SetScript("OnEnter", function(self)
        self.highlight:SetAlpha(0.25)
        if self.data then
            local lines = {
                "Category: " .. tostring(self.data.category or "General"),
                "Status: " .. tostring(self.data.status or "active"),
                "Created: " .. Util.FormatDate(self.data.createdAt, true) .. " by " .. tostring(self.data.createdBy or ""),
                tostring(self.data.reason or ""),
            }
            if self.data.status == "resolved" then
                lines[#lines + 1] = "Resolved: " .. Util.FormatDate(self.data.resolvedAt, true) .. " by " .. tostring(self.data.resolvedBy or "")
                if self.data.resolution and self.data.resolution ~= "" then lines[#lines + 1] = "Resolution: " .. self.data.resolution end
            end
            showTooltip(self, "Warning " .. tostring(self.data.id), lines)
        end
    end)
    row:SetScript("OnLeave", function(self)
        if not self.data or UI.selectedWarningId ~= self.data.id then self.highlight:SetAlpha(0) end
        hideTooltip()
    end)
    return row
end

function UI.ShowDetailTab(name)
    hideChoiceMenu()
    if UI.frames.characterMenu and UI.frames.characterMenu:IsShown() then
        UI.frames.characterMenu:Hide()
    end
    UI.detailTab = name
    for panelName, panel in pairs(UI.frames.detailPanels or {}) do
        if panelName == name then panel:Show() else panel:Hide() end
    end
    for buttonName, button in pairs(UI.frames.detailTabButtons or {}) do
        GRM335.Style:Select(button, buttonName == name)
        if buttonName == name then button:LockHighlight() else button:UnlockHighlight() end
    end
    UI.RefreshRoster()
end

openLinkDialog = function(characterKey)
    if not requireEditPermission() then return end

    -- Always resolve the source explicitly. Character-menu callbacks pass the
    -- character they were opened for so hiding/reusing a virtualized row cannot
    -- make the dialog act on a later UI selection.
    local sourceKey = Roster.ResolveCharacterKey(characterKey or UI.selectedCharacterKey)
        or characterKey or UI.selectedCharacterKey
    local sourceRecord = sourceKey and Roster.GetRecord(sourceKey) or nil
    if not sourceRecord or (sourceRecord.status ~= "member" and sourceRecord.status ~= "external") then
        GRM335.Error("select a current guild or verified external character first")
        return
    end

    local dialog = UI.frames.linkDialog
    if not dialog or type(dialog.RefreshMatches) ~= "function" then
        GRM335.Error("the character-link dialog did not initialize; reload the UI")
        return
    end

    if UI.frames.characterMenu and UI.frames.characterMenu:IsShown() then
        UI.frames.characterMenu:Hide()
    end

    UI.selectedCharacterKey = sourceKey
    UI.selectedPersonId = Store.GetPersonIdForCharacter(sourceKey) or UI.selectedPersonId
    dialog.characterKey = sourceKey
    dialog.characterText:SetText(__m("Link |cffffffff") .. characterDisplay(sourceKey)
        .. __m("|r to the person containing this main/character:"))
    dialog.matches = {}
    dialog.selectedMatchIndex = 0
    dialog.suppressInput = true
    dialog.input:SetText("")
    dialog.input:SetCursorPosition(0)
    dialog.suppressInput = false
    dialog.RefreshMatches()
    dialog:Show()
    if dialog.Raise then dialog:Raise() end
    dialog.input:SetFocus()
end

local function openWarningDialog(warning)
    if not requireEditPermission("ManageWarnings") then return end
    if not UI.selectedPersonId then return end
    local dialog = UI.frames.warningDialog
    dialog.personId = UI.selectedPersonId
    dialog.warningId = warning and warning.id or nil
    UI.warningSeverity = warning and tonumber(warning.severity) or 1
    dialog.title:SetText(warning and __m("Edit warning") or __m("Add warning"))
    dialog.category:SetText(warning and tostring(warning.category or "") or "")
    dialog.reason:SetText(warning and tostring(warning.reason or "") or "")
    dialog.severity:SetText(__m("Severity ") .. tostring(UI.warningSeverity))
    dialog:Show()
    dialog.reason:SetFocus()
end

local function selectedWarning()
    if not UI.selectedPersonId or not UI.selectedWarningId then return nil end
    local warnings = Store.GetWarnings(UI.selectedPersonId, true)
    for index = 1, #warnings do if warnings[index].id == UI.selectedWarningId then return warnings[index] end end
    return nil
end

local function resolveSelectedWarning()
    if not requireEditPermission("ManageWarnings") then return end
    local warning = selectedWarning()
    if not warning then GRM335.Error("select a warning first"); return end
    if warning.status == "resolved" then
        Store.ReopenWarning(UI.selectedPersonId, warning.id)
        UI.RefreshAll()
        return
    end
    local dialog = UI.frames.resolveDialog
    dialog.personId = UI.selectedPersonId
    dialog.warningId = warning.id
    dialog.reason:SetText("")
    dialog:Show()
    dialog.reason:SetFocus()
end

local function deleteSelectedWarning()
    if not requireEditPermission("ManageWarnings") then return end
    local warning = selectedWarning()
    if not warning then GRM335.Error("select a warning first"); return end
    StaticPopup_Show("GRM335_DELETE_WARNING", tostring(warning.reason or warning.id))
end

local function createRosterTab(content)
    local tab = CreateFrame("Frame", nil, content)
    tab:SetAllPoints(content)
    UI.frames.contentTabs.ROSTER = tab

    createText(tab, GRM335.Translate("Search","Keresés"), nil, "TOPLEFT", tab, "TOPLEFT", 12, -14)
    local search = createEdit(tab, 330, 25, 63, -8, false)
    search:SetScript("OnTextChanged", function()
        if UI.searchTimer then UI.searchTimer:Cancel() end
        UI.searchTimer = Util.After(0.22, function()
            UI.searchTimer = nil
            if UI.frames.main and UI.frames.main:IsShown() and UI.currentTab == "ROSTER" then
                UI.rosterOffset = 0
                UI.RefreshRoster()
            end
        end)
    end)
    setEditCancel(search, function(self)
        if self:GetText() ~= "" then
            self:SetText("")
            UI.rosterOffset = 0
            UI.RefreshRoster()
        else
            self:ClearFocus()
        end
    end)
    UI.frames.search = search
    bindEnter(search, function()
        if UI.searchTimer then UI.searchTimer:Cancel(); UI.searchTimer = nil end
        UI.rosterOffset = 0
        UI.RefreshRoster()
    end, false)
    UI.frames.searchClear = createButton(tab, GRM335.Translate("Clear","Törlés"), 68, 23, 400, -9, function()
        if UI.searchTimer then UI.searchTimer:Cancel(); UI.searchTimer = nil end
        search:SetText("")
        search:ClearFocus()
        UI.rosterOffset = 0
        UI.RefreshRoster()
    end, BUTTON_HELP["Clear search"])

    local former = createCheck(tab, GRM335.Translate("Include former members","Korábbi tagok is"), 482, -9,
        function() return Store.GetSettings().includeFormer end,
        function(value) Store.GetSettings().includeFormer = value end)
    UI.frames.includeFormer = former

    createButton(tab, GRM335.Translate("Refresh","Frissítés"), 76, 23, 650, -9, function() Roster.RequestScan(0.05) end)
    createButton(tab, GRM335.Translate("Apply safe links","Biztos kapcsolatok alkalmazása"), 112, 23, 731, -9, function()
        if not requireEditPermission() then return end
        local count = Roster.ApplyNoteSuggestions(true)
        setStatus(__m("Applied ") .. tostring(count) .. __m(" high-confidence main/alt link(s)"))
    end)
    createButton(tab, GRM335.Translate("Sync","Szinkron"), 76, 23, 848, -9, function()
        local count, err = Sync.SyncAll(false)
        setStatus(err or (__m("Hello sent to ") .. tostring(count) .. __m(" guild peer(s)")))
    end)

    UI.frames.rosterMembershipFilter = createChoiceDropdown(tab, 132, 22, 12, -37,
        ROSTER_MEMBERSHIP_FILTERS,
        function(value) UI.SetRosterFilter("membership", value) end, {
            title = "Roster membership filter",
            lines = {
                "All records includes current guild members and verified external characters.",
                "Guild only keeps person groups that contain at least one current member.",
                "External only keeps groups that contain a verified character outside this guild.",
            }
        })
    UI.frames.rosterMembershipFilter:SetGRMValue(UI.rosterMembershipFilter,
        filterLabel(ROSTER_MEMBERSHIP_FILTERS, UI.rosterMembershipFilter))

    UI.frames.rosterPresenceFilter = createChoiceDropdown(tab, 124, 22, 152, -37,
        ROSTER_PRESENCE_FILTERS,
        function(value) UI.SetRosterFilter("presence", value) end, {
            title = "Roster presence filter",
            lines = {
                "Online and Offline are evaluated for the whole linked person group.",
                "Party only and Raid only force the complete main/alt group open when any linked character is in your current group, so every swap option remains visible.",
            }
        })
    UI.frames.rosterPresenceFilter:SetGRMValue(UI.rosterPresenceFilter,
        filterLabel(ROSTER_PRESENCE_FILTERS, UI.rosterPresenceFilter))

    UI.frames.rosterActivityFilter = createChoiceDropdown(tab, 120, 22, 284, -37,
        ROSTER_ACTIVITY_FILTERS,
        function(value) UI.SetRosterFilter("activity", value) end, {
            title = "Person inactivity filter",
            lines = {
                "Inactive means every current guild character linked to that person has been offline for at least the configured Guild Setup threshold.",
                "If any linked guild character was seen more recently, the person is Active. Missing last-online data is kept as Unknown rather than guessed inactive.",
            }
        })
    UI.frames.rosterActivityFilter:SetGRMValue(UI.rosterActivityFilter,
        filterLabel(ROSTER_ACTIVITY_FILTERS, UI.rosterActivityFilter))

    UI.frames.rosterFilterReset = createButton(tab, GRM335.Translate("Reset filters","Szűrők alaphelyzetbe"), 92, 22, 412, -37, function()
        UI.rosterMembershipFilter = "all"
        UI.rosterPresenceFilter = "any"
        UI.rosterActivityFilter = "any"
        saveRosterFilters()
        UI.frames.rosterMembershipFilter:SetGRMValue("all", GRM335.Translate("All records","Minden rekord"))
        UI.frames.rosterPresenceFilter:SetGRMValue("any", GRM335.Translate("Any presence","Bármely jelenlét"))
        UI.frames.rosterActivityFilter:SetGRMValue("any", GRM335.Translate("Any activity","Bármely aktivitás"))
        UI.rosterOffset = 0
        UI.RefreshRoster()
    end, "Reset membership, presence and inactivity filters without changing the text search.")

    UI.frames.rosterFilterSummary = createText(tab, "", nil, "TOPLEFT", tab, "TOPLEFT", 518, -43)
    UI.frames.rosterFilterSummary:SetPoint("TOPRIGHT", tab, "TOPRIGHT", -12, -43)
    UI.frames.rosterFilterSummary:SetTextColor(0.62, 0.68, 0.76)

    local listPanel = CreateFrame("Frame", nil, tab)
    listPanel:SetPoint("TOPLEFT", tab, "TOPLEFT", 8, -76)
    listPanel:SetPoint("BOTTOMLEFT", tab, "BOTTOMLEFT", 8, 8)
    -- Keep enough width for the sortable roster columns while reserving a usable
    -- detail pane even on a 1040 UI-width client.
    listPanel:SetWidth(495)
    setBackdrop(listPanel, 0.55)
    listPanel:EnableMouseWheel(true)
    listPanel:SetScript("OnMouseWheel", function(_, delta)
        UI.rosterOffset = math.max(0, UI.rosterOffset - delta * 3)
        UI.RefreshRoster()
    end)
    UI.frames.rosterListPanel = listPanel

    local header = CreateFrame("Frame", nil, listPanel)
    header:SetPoint("TOPLEFT", listPanel, "TOPLEFT", 8, -6)
    header:SetPoint("TOPRIGHT", listPanel, "TOPRIGHT", -25, -6)
    header:SetHeight(28)
    UI.frames.rosterHeader = header

    createSortHeader(header, GRM335.Translate("Character", "Karakter"), "name", 162, 0,
        "Sort person groups by main/display name. Main and alt rows always remain together.", "LEFT")
    createSortHeader(header, GRM335.Translate("Rank", "Rang"), "rank", 70, 162,
        "Sort groups by the main character's guild rank. Linked alts remain underneath their main.", "LEFT")
    createSortHeader(header, "GS", "gs", 43, 232,
        "Sort person groups by the current Build 1 GearScore. Linked characters remain together.", "CENTER")
    createSortHeader(header, GRM335.Translate("Tags", "Címkék"), "tags", 69, 275,
        "Sort groups by person-level synchronized tags.", "LEFT")
    createSortHeader(header, GRM335.Translate("Warn", "Figy."), "warnings", 52, 344,
        "Sort groups by active warning count, severity and total warning count.", "CENTER")
    createSortHeader(header, GRM335.Translate("Activity", "Aktivitás"), "activity", 66, 396,
        "Sort groups by the main character's online/last-seen value.", "RIGHT")

    local separator = header:CreateTexture(nil, "ARTWORK")
    separator:SetTexture(0.32, 0.42, 0.55, 0.95)
    separator:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 0)
    separator:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 0)
    separator:SetHeight(1)

    for index = 1, 18 do UI.rosterRows[index] = createRosterRow(listPanel, index) end
    UI.frames.rosterScrollBar = createVirtualScrollBar(listPanel, -38, 31, function(offset)
        UI.rosterOffset = offset
        UI.RefreshRoster()
    end, "Scroll through visible main/alt rows. Collapsed groups count as one row.")
    updateRosterSortHeaders()
    UI.frames.rosterCount = createText(listPanel, "", nil, "BOTTOMLEFT", listPanel, "BOTTOMLEFT", 10, 10)
    UI.frames.rosterCount:SetWidth(310)
    UI.frames.rosterPage = createText(listPanel, "", nil, "BOTTOMRIGHT", listPanel, "BOTTOMRIGHT", -27, 10, "RIGHT")

    local details = CreateFrame("Frame", nil, tab)
    details:SetPoint("TOPLEFT", listPanel, "TOPRIGHT", 8, 0)
    details:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -8, 8)
    setBackdrop(details, 0.55)
    UI.frames.details = details

    UI.frames.personTitle = createText(details, __m("Select a person"), 16, "TOPLEFT", details, "TOPLEFT", 12, -12)
    UI.frames.personTitle:SetPoint("TOPRIGHT", details, "TOPRIGHT", -12, -12)
    UI.frames.personMeta = createText(details, "", nil, "TOPLEFT", details, "TOPLEFT", 12, -38)
    UI.frames.personMeta:SetPoint("TOPRIGHT", details, "TOPRIGHT", -12, -38)
    UI.frames.personMeta:SetTextColor(0.65, 0.68, 0.72)

    UI.frames.detailTabButtons = {}
    UI.frames.detailPanels = {}
    local detailTabs = {
        { "CHARACTERS", GRM335.Translate("Characters & notes","Karakterek és note-ok"), 12, 118 },
        { "PROFILE", GRM335.Translate("Private note & tags","Privát note és címkék"), 134, 118 },
        { "WARNINGS", GRM335.Translate("Warnings","Figyelmeztetések"), 256, 82 },
        { "AUTOMATION", GRM335.Translate("Gear & notes","Gear és note-ok"), 342, 94 },
    }
    for index = 1, #detailTabs do
        local definition = detailTabs[index]
        local detailName = definition[1]
        local button = createButton(details, definition[2], definition[4], 23, definition[3], -61,
            function() UI.ShowDetailTab(detailName) end)
        UI.frames.detailTabButtons[detailName] = button
    end

    -- Character page: virtualized list with a real scrollbar and a fixed action bar.
    local charactersPanel = CreateFrame("Frame", nil, details)
    charactersPanel:SetPoint("TOPLEFT", details, "TOPLEFT", 8, -91)
    charactersPanel:SetPoint("BOTTOMRIGHT", details, "BOTTOMRIGHT", -8, 8)
    UI.frames.detailPanels.CHARACTERS = charactersPanel

    local characterList = CreateFrame("Frame", nil, charactersPanel)
    characterList:SetPoint("TOPLEFT", charactersPanel, "TOPLEFT", 0, 0)
    characterList:SetPoint("BOTTOMRIGHT", charactersPanel, "BOTTOMRIGHT", 0, 92)
    setBackdrop(characterList, 0.34)
    characterList:EnableMouseWheel(true)
    characterList:SetScript("OnMouseWheel", function(_, delta)
        UI.characterOffset = math.max(0, UI.characterOffset - delta * 2)
        UI.RefreshRoster()
    end)
    UI.frames.characterListPanel = characterList
    for index = 1, 8 do UI.characterRows[index] = createCharacterRow(characterList, index) end
    UI.frames.characterScrollBar = createVirtualScrollBar(characterList, -4, 4, function(offset)
        UI.characterOffset = offset
        UI.RefreshRoster()
    end, "Scroll through every character linked to the selected person.")

    UI.frames.setMainButton = createButton(charactersPanel, GRM335.Translate("Set main","Legyen main"), 72, 21, 4, -397, function()
        if not requireEditPermission() or not UI.selectedPersonId or not UI.selectedCharacterKey then return end
        local operation, err = Store.SetMain(UI.selectedPersonId, UI.selectedCharacterKey)
        setStatus(operation and __m("Main character updated") or tostring(err))
    end)
    UI.frames.linkButton = createButton(charactersPanel, GRM335.Translate("Link to...","Kapcsolás..."), 70, 21, 80, -397, function() openLinkDialog() end)
    UI.frames.unlinkButton = createButton(charactersPanel, GRM335.Translate("Unlink","Leválasztás"), 62, 21, 154, -397, function()
        if not requireEditPermission() or not UI.selectedCharacterKey then return end
        local operation, err = Store.UnlinkCharacter(UI.selectedCharacterKey)
        setStatus(operation and __m("Character unlinked") or tostring(err))
    end)
    UI.frames.whisperButton = createButton(charactersPanel, GRM335.Translate("Whisper","Whisper"), 66, 21, 220, -397, function()
        if UI.selectedCharacterKey then ChatFrame_SendTell(characterDisplay(UI.selectedCharacterKey)) end
    end)
    UI.frames.applyDetectedButton = createButton(charactersPanel, __m("Apply detected"), 100, 21, 290, -397, function()
        if not requireEditPermission() or not UI.selectedCharacterKey then return end
        local operation, err = Roster.ApplyNoteSuggestion(UI.selectedCharacterKey, false)
        setStatus(operation and __m("Detected main/alt relationship applied") or tostring(err))
    end)
    UI.frames.applyAllButton = createButton(charactersPanel, __m("Apply safe"), 84, 21, 394, -397, function()
        if not requireEditPermission() then return end
        local count = Roster.ApplyNoteSuggestions(true)
        setStatus(__m("Applied ") .. tostring(count) .. __m(" high-confidence relationship(s)"))
    end)
    UI.frames.characterActionsButton = createButton(charactersPanel, GRM335.Translate("Actions...","Műveletek..."), 82, 21, 482, -397, function(self)
        local visibleMenu = UI.frames.characterMenu
        if visibleMenu and visibleMenu:IsShown() then
            visibleMenu:Hide()
            return
        end
        if UI.selectedCharacterKey and openCharacterMenu then openCharacterMenu(self, UI.selectedCharacterKey) end
    end, "Open the selected character's relationship, communication, rank and note actions. Click again or click outside the menu to close it.")
    UI.frames.addExternalButton = createButton(charactersPanel, __m("Add external..."), 108, 21, 568, -397, function()
        if openExternalDialog then openExternalDialog() end
    end, BUTTON_HELP["Add external..."])
    UI.frames.professionLinkButton = createButton(charactersPanel, GRM335.Translate("Profession link...","Szakmalink..."), 132, 21, 0, 0, function()
        local record = UI.selectedCharacterKey and Roster.GetRecord(UI.selectedCharacterKey)
        if record and record.status == "member" and record.online == true then
            GRM335.GuildProfiles:OpenLinkWindow(record.name)
        end
    end, GRM335.Translate("Request the online selected character's native profession link. The reply is temporary and is not saved.","A kijelölt online karakter natív szakmalinkjének kérése. A válasz ideiglenes, nincs mentés."))
    for _, button in pairs({ UI.frames.setMainButton, UI.frames.linkButton, UI.frames.unlinkButton,
        UI.frames.whisperButton, UI.frames.applyDetectedButton, UI.frames.applyAllButton,
        UI.frames.characterActionsButton, UI.frames.addExternalButton, UI.frames.professionLinkButton }) do
        button:ClearAllPoints()
    end
    -- Two compact action rows prevent overlap when the client UI width is close
    -- to the supported minimum. Less-frequent actions are also available from
    -- the right-click/Actions menu.
    UI.frames.setMainButton:SetPoint("BOTTOMLEFT", charactersPanel, "BOTTOMLEFT", 4, 58)
    UI.frames.linkButton:SetPoint("BOTTOMLEFT", charactersPanel, "BOTTOMLEFT", 80, 58)
    UI.frames.unlinkButton:SetPoint("BOTTOMLEFT", charactersPanel, "BOTTOMLEFT", 154, 58)
    UI.frames.applyDetectedButton:SetPoint("BOTTOMLEFT", charactersPanel, "BOTTOMLEFT", 220, 58)
    UI.frames.applyAllButton:SetPoint("BOTTOMLEFT", charactersPanel, "BOTTOMLEFT", 324, 58)
    UI.frames.whisperButton:SetPoint("BOTTOMLEFT", charactersPanel, "BOTTOMLEFT", 4, 31)
    UI.frames.characterActionsButton:SetPoint("BOTTOMLEFT", charactersPanel, "BOTTOMLEFT", 74, 31)
    UI.frames.addExternalButton:SetPoint("BOTTOMLEFT", charactersPanel, "BOTTOMLEFT", 160, 31)
    UI.frames.professionLinkButton:SetPoint("BOTTOMLEFT", charactersPanel, "BOTTOMLEFT", 274, 31)

    UI.frames.characterSuggestionSummary = createText(charactersPanel, "", nil, "BOTTOMLEFT", charactersPanel, "BOTTOMLEFT", 6, 9)
    UI.frames.characterSuggestionSummary:SetPoint("BOTTOMRIGHT", charactersPanel, "BOTTOMRIGHT", -6, 9)
    UI.frames.characterSuggestionSummary:SetTextColor(0.72, 0.75, 0.8)

    -- Private person note and tags use two non-overlapping panes. Both long-text and
    -- long-list areas have visible scrollbars.
    local profilePanel = CreateFrame("Frame", nil, details)
    profilePanel:SetPoint("TOPLEFT", details, "TOPLEFT", 8, -91)
    profilePanel:SetPoint("BOTTOMRIGHT", details, "BOTTOMRIGHT", -8, 8)
    UI.frames.detailPanels.PROFILE = profilePanel

    local profileHelp = createText(profilePanel,
        __m("Private Notes follow the configured read/write rules. Tags are guild-public. Guild and native Officer Notes remain on the Characters page."),
        nil, "TOPLEFT", profilePanel, "TOPLEFT", 8, -7)
    profileHelp:SetPoint("TOPRIGHT", profilePanel, "TOPRIGHT", -8, -7)
    profileHelp:SetTextColor(0.65, 0.7, 0.77)

    local privatePanel = CreateFrame("Frame", nil, profilePanel)
    privatePanel:SetPoint("TOPLEFT", profilePanel, "TOPLEFT", 0, -35)
    privatePanel:SetPoint("BOTTOMLEFT", profilePanel, "BOTTOMLEFT", 0, 0)
    privatePanel:SetWidth(278)
    setBackdrop(privatePanel, 0.34)
    createText(privatePanel, __m("Private synchronized person note"), 13, "TOPLEFT", privatePanel, "TOPLEFT", 10, -10)
    local noteScroll, note = createAnchoredScrollableEdit(privatePanel, 9, -34, -9, 40, 1500)
    UI.frames.personNoteScroll = noteScroll
    UI.frames.personNote = note
    local function savePrivateNote()
        if not requireEditPermission("EditPrivate") or not UI.selectedPersonId then return end
        local operation, err = Store.SetPersonField(UI.selectedPersonId, "note", note:GetText() or "")
        setStatus(operation and __m("Private Note saved and queued for authorized readers") or tostring(err))
    end
    UI.frames.savePrivateNote = createButton(privatePanel, __m("Save private note"), 132, 22, 9, -360, savePrivateNote)
    UI.frames.savePrivateNote:ClearAllPoints()
    UI.frames.savePrivateNote:SetPoint("BOTTOMRIGHT", privatePanel, "BOTTOMRIGHT", -9, 9)
    bindEnter(note, savePrivateNote, true)
    setEditCancel(note, function(self)
        local detailsValue = UI.selectedPersonId and Roster.GetPersonDetails(UI.selectedPersonId) or nil
        self:SetText(detailsValue and detailsValue.note or "")
        self:ClearFocus()
        setStatus(__m("Private note edit cancelled"))
    end)

    local tagsPanel = CreateFrame("Frame", nil, profilePanel)
    tagsPanel:SetPoint("TOPLEFT", privatePanel, "TOPRIGHT", 8, 0)
    tagsPanel:SetPoint("BOTTOMRIGHT", profilePanel, "BOTTOMRIGHT", 0, 0)
    setBackdrop(tagsPanel, 0.34)
    createText(tagsPanel, __m("Tags"), 13, "TOPLEFT", tagsPanel, "TOPLEFT", 10, -10)
    UI.frames.tagSummary = createText(tagsPanel, "", nil, "TOPLEFT", tagsPanel, "TOPLEFT", 55, -13)
    UI.frames.tagSummary:SetPoint("TOPRIGHT", tagsPanel, "TOPRIGHT", -10, -13)
    UI.frames.tagSummary:SetTextColor(0.65, 0.7, 0.77)

    local tagControls = CreateFrame("Frame", nil, tagsPanel)
    tagControls:SetPoint("BOTTOMLEFT", tagsPanel, "BOTTOMLEFT", 8, 8)
    tagControls:SetPoint("BOTTOMRIGHT", tagsPanel, "BOTTOMRIGHT", -8, 8)
    tagControls:SetHeight(108)
    setBackdrop(tagControls, 0.24)
    UI.frames.tagControlsPanel = tagControls

    local tagList = CreateFrame("Frame", nil, tagsPanel)
    tagList:SetPoint("TOPLEFT", tagsPanel, "TOPLEFT", 8, -39)
    tagList:SetPoint("BOTTOMRIGHT", tagControls, "TOPRIGHT", 0, 6)
    setBackdrop(tagList, 0.25)
    tagList:EnableMouseWheel(true)
    tagList:SetScript("OnMouseWheel", function(_, delta)
        UI.tagOffset = math.max(0, UI.tagOffset - delta * 2)
        UI.RefreshRoster()
    end)
    UI.frames.tagListPanel = tagList
    for index = 1, 12 do UI.tagRows[index] = createTagRow(tagList, index) end
    UI.frames.tagScrollBar = createVirtualScrollBar(tagList, -4, 4, function(offset)
        UI.tagOffset = offset
        UI.RefreshRoster()
    end, "Scroll through all synchronized tags for the selected person.")

    createText(tagControls, __m("New tag"), nil, "TOPLEFT", tagControls, "TOPLEFT", 8, -9)
    local tagHint = createText(tagControls, __m("Enter adds; ESC cancels"), nil, "TOPRIGHT", tagControls, "TOPRIGHT", -8, -9, "RIGHT")
    tagHint:SetTextColor(0.58, 0.64, 0.72)
    local tagInput = createFlatEdit(tagControls, 170, 24, 8, -27)
    tagInput:ClearAllPoints()
    tagInput:SetPoint("TOPLEFT", tagControls, "TOPLEFT", 8, -27)
    tagInput:SetPoint("TOPRIGHT", tagControls, "TOPRIGHT", -8, -27)
    tagInput:SetTextColor(0.96, 0.96, 0.96)
    tagInput:SetMaxLetters(48)
    attachTooltip(tagInput, "New tag", {
        "Type a person-level tag such as Raider, Social, Trial or Tank.",
        "Press Enter to add it; ESC clears the unfinished value."
    })
    UI.frames.tagInput = tagInput
    local function addTag()
        if not requireEditPermission("EditTags") or not UI.selectedPersonId then return end
        local operation, err = Store.AddTag(UI.selectedPersonId, tagInput:GetText())
        if operation then
            tagInput:SetText("")
            UI.selectedTag = nil
            UI.tagOffset = 0
            setStatus(__m("Tag added"))
        else
            setStatus(tostring(err))
        end
    end
    UI.frames.tagAddButton = createButton(tagControls, __m("Add"), 44, 22, 0, 0, addTag,
        "Add the entered tag to the selected person. Enter in the New tag field does the same.")
    UI.frames.tagAddButton:ClearAllPoints()
    UI.frames.tagAddButton:SetPoint("BOTTOMLEFT", tagControls, "BOTTOMLEFT", 7, 8)
    bindEnter(tagInput, addTag, false)
    setEditCancel(tagInput, function(self) self:SetText(""); self:ClearFocus(); setStatus(__m("New tag cancelled")) end)

    UI.frames.tagRemoveButton = createButton(tagControls, __m("Remove"), 86, 22, 0, 0, function()
        if not requireEditPermission("EditTags") or not UI.selectedPersonId or not UI.selectedTag then return end
        local operation, err = Store.RemoveTag(UI.selectedPersonId, UI.selectedTag)
        if operation then UI.selectedTag = nil; setStatus(__m("Tag removed")) else setStatus(tostring(err)) end
    end, "Remove the currently selected tag from this person.")
    UI.frames.tagRemoveButton:ClearAllPoints()
    UI.frames.tagRemoveButton:SetPoint("LEFT", UI.frames.tagAddButton, "RIGHT", 4, 0)
    UI.frames.tagClearButton = createButton(tagControls, __m("Clear all"), 62, 22, 0, 0, function()
        if not requireEditPermission("EditTags") or not UI.selectedPersonId then return end
        Store.SetTags(UI.selectedPersonId, "")
        UI.selectedTag = nil
        UI.tagOffset = 0
        setStatus(__m("All tags removed"))
    end)
    UI.frames.tagClearButton:ClearAllPoints()
    UI.frames.tagClearButton:SetPoint("LEFT", UI.frames.tagRemoveButton, "RIGHT", 4, 0)

    -- Warning list and warning details are isolated panes with independent scrollbars.
    local warningsPanel = CreateFrame("Frame", nil, details)
    warningsPanel:SetPoint("TOPLEFT", details, "TOPLEFT", 8, -91)
    warningsPanel:SetPoint("BOTTOMRIGHT", details, "BOTTOMRIGHT", -8, 8)
    UI.frames.detailPanels.WARNINGS = warningsPanel

    local warningList = CreateFrame("Frame", nil, warningsPanel)
    warningList:SetPoint("TOPLEFT", warningsPanel, "TOPLEFT", 0, 0)
    warningList:SetPoint("BOTTOMLEFT", warningsPanel, "BOTTOMLEFT", 0, 67)
    warningList:SetWidth(236)
    setBackdrop(warningList, 0.38)
    createText(warningList, __m("Severity / category / incident"), nil, "TOPLEFT", warningList, "TOPLEFT", 8, -10)
    for index = 1, 8 do UI.warningRows[index] = createWarningRow(warningList, index) end
    warningList:EnableMouseWheel(true)
    warningList:SetScript("OnMouseWheel", function(_, delta)
        UI.warningOffset = math.max(0, UI.warningOffset - delta * 2)
        UI.RefreshRoster()
    end)
    UI.frames.warningListPanel = warningList
    UI.frames.warningScrollBar = createVirtualScrollBar(warningList, -31, 4, function(offset)
        UI.warningOffset = offset
        UI.RefreshRoster()
    end, "Scroll through structured warnings for the selected person.")

    local warningDetail = CreateFrame("Frame", nil, warningsPanel)
    warningDetail:SetPoint("TOPLEFT", warningList, "TOPRIGHT", 8, 0)
    warningDetail:SetPoint("BOTTOMRIGHT", warningsPanel, "BOTTOMRIGHT", 0, 67)
    setBackdrop(warningDetail, 0.38)
    UI.frames.warningDetailTitle = createText(warningDetail, __m("Select a warning"), 14, "TOPLEFT", warningDetail, "TOPLEFT", 10, -12)
    UI.frames.warningDetailTitle:SetPoint("TOPRIGHT", warningDetail, "TOPRIGHT", -10, -12)
    UI.frames.warningDetailMeta = createText(warningDetail, "", nil, "TOPLEFT", warningDetail, "TOPLEFT", 10, -39)
    UI.frames.warningDetailMeta:SetPoint("TOPRIGHT", warningDetail, "TOPRIGHT", -10, -39)
    UI.frames.warningDetailMeta:SetTextColor(0.62, 0.68, 0.75)
    UI.frames.warningDetailScroll = createAnchoredScrollableText(warningDetail, 8, -91, -8, 8)

    UI.frames.warningSummary = createText(warningsPanel, "", nil, "BOTTOMLEFT", warningsPanel, "BOTTOMLEFT", 4, 43)
    UI.frames.warningSummary:SetWidth(170)
    local showResolved = createCheck(warningsPanel, "Show resolved", 0, 0,
        function() return UI.showResolvedWarnings end,
        function(value) UI.showResolvedWarnings = value; UI.warningOffset = 0; UI.selectedWarningId = nil end)
    showResolved:ClearAllPoints()
    showResolved:SetPoint("BOTTOMLEFT", warningsPanel, "BOTTOMLEFT", 176, 36)
    showResolved.label:ClearAllPoints()
    showResolved.label:SetPoint("LEFT", showResolved, "RIGHT", 2, 1)
    UI.frames.showResolvedWarnings = showResolved

    UI.frames.warningAddButton = createButton(warningsPanel, __m("Add"), 52, 21, 0, 0,
        function() openWarningDialog(nil) end, "Create a new structured warning for the selected person.")
    UI.frames.warningEditButton = createButton(warningsPanel, __m("Edit"), 52, 21, 0, 0, function()
        local warning = selectedWarning()
        if warning then openWarningDialog(warning) else GRM335.Error("select a warning first") end
    end)
    UI.frames.warningResolveButton = createButton(warningsPanel, __m("Resolve"), 66, 21, 0, 0, resolveSelectedWarning)
    UI.frames.warningDeleteButton = createButton(warningsPanel, __m("Delete"), 58, 21, 0, 0, deleteSelectedWarning)
    UI.frames.warningHistoryButton = createButton(warningsPanel, __m("History"), 62, 21, 0, 0, function()
        if UI.frames.auditSearch then UI.frames.auditSearch:SetText(UI.selectedWarningId or UI.selectedPersonId or "") end
        UI.auditOffset = 0
        UI.ShowTab("AUDIT")
    end)
    local warningButtons = { UI.frames.warningHistoryButton, UI.frames.warningDeleteButton,
        UI.frames.warningResolveButton, UI.frames.warningEditButton, UI.frames.warningAddButton }
    local previous = nil
    for index = 1, #warningButtons do
        local button = warningButtons[index]
        button:ClearAllPoints()
        if not previous then
            button:SetPoint("BOTTOMRIGHT", warningsPanel, "BOTTOMRIGHT", -4, 8)
        else
            button:SetPoint("RIGHT", previous, "LEFT", -4, 0)
        end
        previous = button
    end

    -- Character-specific profile and note projection. Addon-wide automation switches
    -- intentionally live on Options, not on this character page.
    local automationPanel = CreateFrame("Frame", nil, details)
    automationPanel:SetPoint("TOPLEFT", details, "TOPLEFT", 8, -91)
    automationPanel:SetPoint("BOTTOMRIGHT", details, "BOTTOMRIGHT", -8, 8)
    UI.frames.detailPanels.AUTOMATION = automationPanel

    local observedPanel = CreateFrame("Frame", nil, automationPanel)
    observedPanel:SetPoint("TOPLEFT", automationPanel, "TOPLEFT", 0, 0)
    observedPanel:SetPoint("BOTTOMLEFT", automationPanel, "BOTTOMLEFT", 0, 0)
    observedPanel:SetWidth(292)
    setBackdrop(observedPanel, 0.38)

    local notePanel = CreateFrame("Frame", nil, automationPanel)
    notePanel:SetPoint("TOPLEFT", observedPanel, "TOPRIGHT", 8, 0)
    notePanel:SetPoint("BOTTOMRIGHT", automationPanel, "BOTTOMRIGHT", 0, 0)
    setBackdrop(notePanel, 0.38)

    createText(observedPanel, __m("Selected character profile"), 14, "TOPLEFT", observedPanel, "TOPLEFT", 10, -11)
    UI.frames.profileIntegration = createText(observedPanel, "", nil, "TOPLEFT", observedPanel, "TOPLEFT", 10, -36)
    UI.frames.profileIntegration:SetPoint("TOPRIGHT", observedPanel, "TOPRIGHT", -10, -36)
    UI.frames.profileIntegration:SetTextColor(0.62, 0.7, 0.78)
    UI.frames.profileSelected = createText(observedPanel, __m("Select a character"), 13, "TOPLEFT", observedPanel, "TOPLEFT", 10, -78)
    UI.frames.profileSelected:SetPoint("TOPRIGHT", observedPanel, "TOPRIGHT", -10, -78)
    UI.frames.profileMeta = createText(observedPanel, "", nil, "TOPLEFT", observedPanel, "TOPLEFT", 10, -101)
    UI.frames.profileMeta:SetPoint("TOPRIGHT", observedPanel, "TOPRIGHT", -10, -101)
    UI.frames.profileMeta:SetHeight(43)
    UI.frames.profileMeta:SetJustifyV("TOP")
    UI.frames.profileMeta:SetTextColor(0.7, 0.74, 0.8)

    createText(observedPanel, __m("Build 1 spec"), nil, "TOPLEFT", observedPanel, "TOPLEFT", 10, -151)
    createText(observedPanel, __m("Build 1 GS"), nil, "TOPLEFT", observedPanel, "TOPLEFT", 146, -151)

    local specDropdown = createChoiceDropdown(observedPanel, 128, 22, 10, -169,
        function() return Profile.GetSpecChoices(UI.selectedCharacterKey) end,
        function(value)
            if not UI.selectedCharacterKey then setStatus(__m("Select a character first")); return end
            local profile, err = Profile.SetSpecOverride(UI.selectedCharacterKey, value)
            if profile then
                setStatus(err == "unchanged" and __m("Build 1 specialization unchanged")
                    or (profile.specManual and (__m("Build 1 manual fallback set to ") .. tostring(profile.manualSpec))
                        or __m("Build 1 manual fallback cleared")))
                UI.RefreshRoster()
            else
                setStatus(tostring(err))
            end
        end, {
            title = "Build 1 specialization",
            lines = {
                "Talent group slot 1. This is a neutral build slot; it is not assumed to be the character main spec.",
                "A manual choice is a fallback/correction. The next successful automatic detection replaces it."
            }
        })
    UI.frames.profileSpecDropdown = specDropdown

    local gearScoreInput = createFlatEdit(observedPanel, 54, 22, 146, -169)
    gearScoreInput:SetMaxLetters(12)
    attachTooltip(gearScoreInput, "Build 1 GearScore fallback", {
        "Accepts 6200, 6.2k or 6,2k.",
        "Press Enter to save; leave blank and save to remove the override."
    })
    UI.frames.profileGearScoreInput = gearScoreInput

    local function saveGearScoreOverride()
        if not UI.selectedCharacterKey then setStatus(__m("Select a character first")); return end
        local profile, err = Profile.SetGearScoreOverride(UI.selectedCharacterKey, gearScoreInput:GetText() or "")
        if profile then
            setStatus(err == "unchanged" and __m("Build 1 GearScore fallback unchanged")
                or ((tonumber(profile.manualGearScore) or 0) > 0 and __m("Build 1 GearScore fallback saved") or __m("Build 1 GearScore fallback cleared")))
            UI.RefreshRoster()
        else
            setStatus(tostring(err))
        end
    end
    UI.frames.profileSaveGearScore = createButton(observedPanel, __m("Save GS"), 54, 22, 204, -169,
        saveGearScoreOverride,
        "Save a Build 1 GearScore fallback. A later successful automatic detection replaces it; blank clears it.")
    UI.frames.profileClearGearScore = createButton(observedPanel, "X", 26, 22, 260, -169, function()
        gearScoreInput:SetText("")
        saveGearScoreOverride()
    end, "Clear the Build 1 manual GearScore fallback.")
    bindEnter(gearScoreInput, saveGearScoreOverride, false)
    setEditCancel(gearScoreInput, function(self)
        local detailsValue = UI.selectedCharacterKey and Profile.GetDetails(UI.selectedCharacterKey) or nil
        self:SetText(detailsValue and tonumber(detailsValue.manualGearScore) and detailsValue.manualGearScore > 0
            and tostring(detailsValue.manualGearScore) or "")
        self:ClearFocus()
        setStatus(__m("Build 1 GearScore edit cancelled"))
    end)

    createText(observedPanel, __m("Build 2 spec"), nil, "TOPLEFT", observedPanel, "TOPLEFT", 10, -205)
    createText(observedPanel, __m("Build 2 GS"), nil, "TOPLEFT", observedPanel, "TOPLEFT", 146, -205)
    local offSpecDropdown = createChoiceDropdown(observedPanel, 128, 22, 10, -223,
        function() return Profile.GetSpecChoices(UI.selectedCharacterKey) end,
        function(value)
            if not UI.selectedCharacterKey then setStatus(__m("Select a character first")); return end
            local profile, err = Profile.SetOffSpecOverride(UI.selectedCharacterKey, value)
            if profile then
                setStatus(err == "unchanged" and __m("Build 2 specialization unchanged")
                    or (profile.offSpecManual and (__m("Build 2 manual fallback set to ") .. tostring(profile.manualOffSpec))
                        or __m("Build 2 manual fallback cleared")))
                UI.RefreshRoster()
            else
                setStatus(tostring(err))
            end
        end, {
            title = "Build 2 specialization",
            lines = {
                "Talent group slot 2. This is a neutral build slot; it is not assumed to be an off spec.",
                "The currently equipped GearScore is captured into whichever talent group is active. A later detection replaces a manual fallback."
            }
        })
    UI.frames.profileOffSpecDropdown = offSpecDropdown

    local offGearScoreInput = createFlatEdit(observedPanel, 46, 22, 146, -223)
    offGearScoreInput:SetMaxLetters(12)
    attachTooltip(offGearScoreInput, "Build 2 GearScore fallback", {
        "Stores a manual fallback for Build 2.",
        "Automatic capture replaces it whenever Build 2 is observed while its corresponding gear is equipped."
    })
    UI.frames.profileOffGearScoreInput = offGearScoreInput

    local function saveOffGearScoreOverride()
        if not UI.selectedCharacterKey then setStatus(__m("Select a character first")); return end
        local profile, err = Profile.SetOffGearScoreOverride(UI.selectedCharacterKey, offGearScoreInput:GetText() or "")
        if profile then
            setStatus(err == "unchanged" and __m("Build 2 GearScore fallback unchanged")
                or ((tonumber(profile.manualOffGearScore) or 0) > 0 and __m("Build 2 GearScore fallback saved") or __m("Build 2 GearScore fallback cleared")))
            UI.RefreshRoster()
        else
            setStatus(tostring(err))
        end
    end
    UI.frames.profileSaveOffGearScore = createButton(observedPanel, __m("Save B2"), 60, 22, 196, -223,
        saveOffGearScoreOverride,
        "Save a Build 2 GearScore fallback. A later successful automatic detection replaces it; blank clears it.")
    UI.frames.profileClearOffGearScore = createButton(observedPanel, "X", 26, 22, 260, -223, function()
        offGearScoreInput:SetText("")
        saveOffGearScoreOverride()
    end, "Clear the Build 2 manual GearScore fallback.")
    bindEnter(offGearScoreInput, saveOffGearScoreOverride, false)
    setEditCancel(offGearScoreInput, function(self)
        local detailsValue = UI.selectedCharacterKey and Profile.GetDetails(UI.selectedCharacterKey) or nil
        self:SetText(detailsValue and tonumber(detailsValue.manualOffGearScore) and detailsValue.manualOffGearScore > 0
            and tostring(detailsValue.manualOffGearScore) or "")
        self:ClearFocus()
        setStatus(__m("Build 2 GearScore edit cancelled"))
    end)

    createText(observedPanel, __m("Profession 1"), nil, "TOPLEFT", observedPanel, "TOPLEFT", 10, -259)
    createText(observedPanel, __m("Profession 2"), nil, "TOPLEFT", observedPanel, "TOPLEFT", 148, -259)
    local profession1Dropdown
    local profession2Dropdown
    local function professionChoices() return Profile.GetProfessionChoices() end
    local function saveProfessionChoices()
        if not UI.selectedCharacterKey then setStatus(__m("Select a character first")); return end
        local profile, err = Profile.SetProfessionFields(UI.selectedCharacterKey,
            profession1Dropdown:GetGRMValue(), profession2Dropdown:GetGRMValue())
        if profile then
            setStatus(err == "unchanged" and __m("Professions unchanged")
                or ((profile.profession1Manual or profile.profession2Manual) and __m("Profession fallbacks saved")
                    or __m("Manual profession fallbacks cleared")))
            UI.RefreshRoster()
        else
            setStatus(tostring(err))
        end
    end
    profession1Dropdown = createChoiceDropdown(observedPanel, 128, 22, 10, -277,
        professionChoices, function() saveProfessionChoices() end,
        "Choose a Profession 1 fallback. Automatic data from the character, DataStore or notes replaces an older manual value.")
    profession2Dropdown = createChoiceDropdown(observedPanel, 128, 22, 148, -277,
        professionChoices, function() saveProfessionChoices() end,
        "Choose a Profession 2 fallback. Automatic data from the character, DataStore or notes replaces an older manual value.")
    UI.frames.profileProfession1Dropdown = profession1Dropdown
    UI.frames.profileProfession2Dropdown = profession2Dropdown

    local function captureProfileUnit(unit)
        if not Profile then setStatus(__m("Profile integration is unavailable")); return end
        local key, err, profile = Profile.CaptureUnit(unit, { manual = true })
        if not key then setStatus(__m("Capture failed: ") .. tostring(err)); return end
        UI.selectedCharacterKey = key
        UI.selectedPersonId = Store.GetPersonIdForCharacter(key) or UI.selectedPersonId
        setStatus(characterDisplay(key).." | "..tostring(err or "Observation requested"))
        UI.RefreshRoster()
    end

    createButton(observedPanel, __m("Capture self"), 74, 22, 10, -317,
        function() captureProfileUnit("player") end)
    createButton(observedPanel, __m("Target"), 70, 22, 88, -317,
        function() captureProfileUnit("target") end, "Capture the currently targeted guild member.")
    createButton(observedPanel, __m("Mouseover"), 82, 22, 162, -317,
        function() captureProfileUnit("mouseover") end, "Capture the guild member currently under the mouse.")

    local profileHelp = createText(observedPanel,
        __m("Build 1/2 are talent-group slots, not main/off roles. Manual values are fallbacks; every later successful detection replaces the affected value."),
        nil, "TOPLEFT", observedPanel, "TOPLEFT", 10, -354)
    profileHelp:SetPoint("TOPRIGHT", observedPanel, "TOPRIGHT", -10, -354)
    profileHelp:SetTextColor(0.66, 0.7, 0.76)
    UI.frames.profileOpenOptions = createButton(observedPanel, __m("Open automation options"), 170, 23, 0, 0,
        function() UI.ShowTab("OPTIONS") end,
        "Open the addon-wide Gear & note automation settings.")
    UI.frames.profileOpenOptions:ClearAllPoints()
    UI.frames.profileOpenOptions:SetPoint("BOTTOMLEFT", observedPanel, "BOTTOMLEFT", 10, 10)

    createText(notePanel, __m("Guild note projection"), 14, "TOPLEFT", notePanel, "TOPLEFT", 10, -11)
    createText(notePanel, __m("Current / generated Guild Note"), nil, "TOPLEFT", notePanel, "TOPLEFT", 10, -45)
    UI.frames.profilePublicCurrent = createText(notePanel, "", nil, "TOPLEFT", notePanel, "TOPLEFT", 10, -66)
    UI.frames.profilePublicCurrent:SetPoint("TOPRIGHT", notePanel, "TOPRIGHT", -10, -66)
    UI.frames.profilePublicCurrent:SetTextColor(0.72, 0.76, 0.8)
    UI.frames.profilePublicPreview = createText(notePanel, "", nil, "TOPLEFT", notePanel, "TOPLEFT", 10, -92)
    UI.frames.profilePublicPreview:SetPoint("TOPRIGHT", notePanel, "TOPRIGHT", -10, -92)
    UI.frames.profilePublicPreview:SetTextColor(0.48, 0.82, 1)

    createText(notePanel, __m("Current / generated Officer Note"), nil, "TOPLEFT", notePanel, "TOPLEFT", 10, -137)
    UI.frames.profileOfficerCurrent = createText(notePanel, "", nil, "TOPLEFT", notePanel, "TOPLEFT", 10, -158)
    UI.frames.profileOfficerCurrent:SetPoint("TOPRIGHT", notePanel, "TOPRIGHT", -10, -158)
    UI.frames.profileOfficerCurrent:SetTextColor(0.72, 0.76, 0.8)
    UI.frames.profileOfficerPreview = createText(notePanel, "", nil, "TOPLEFT", notePanel, "TOPLEFT", 10, -184)
    UI.frames.profileOfficerPreview:SetPoint("TOPRIGHT", notePanel, "TOPRIGHT", -10, -184)
    UI.frames.profileOfficerPreview:SetTextColor(0.92, 0.75, 0.42)

    createText(notePanel, __m("Armory link"), nil, "TOPLEFT", notePanel, "TOPLEFT", 10, -219)
    local armoryUrl = createFlatEdit(notePanel, 220, 22, 10, -237)
    armoryUrl:ClearAllPoints()
    armoryUrl:SetPoint("TOPLEFT", notePanel, "TOPLEFT", 10, -237)
    armoryUrl:SetPoint("TOPRIGHT", notePanel, "TOPRIGHT", -10, -237)
    armoryUrl:SetMaxLetters(512)
    attachTooltip(armoryUrl, "Armory URL", {
        "Generated from the Options URL template using the selected character and current realm.",
        "Press Enter or use Select URL, then Ctrl+C to copy."
    })
    UI.frames.profileArmoryUrl = armoryUrl
    bindEnter(armoryUrl, function(self) self:SetFocus(); self:HighlightText() end, false)
    setEditCancel(armoryUrl, function(self)
        local detailsValue = UI.selectedCharacterKey and Profile.GetDetails(UI.selectedCharacterKey) or nil
        self:SetText(detailsValue and detailsValue.armoryUrl or "")
        self:ClearFocus()
    end)
    UI.frames.profileArmorySelect = createButton(notePanel, __m("Select URL"), 92, 22, 10, -266, function()
        armoryUrl:SetFocus()
        armoryUrl:HighlightText()
    end)
    UI.frames.profileArmoryPrint = createButton(notePanel, __m("Print URL"), 86, 22, 108, -266, function()
        local value = Util.Trim(armoryUrl:GetText())
        if value == "" then setStatus(__m("No Armory URL is available for the selected character"))
        else GRM335.Print(value) end
    end)

    local function queueSelectedPublicNote()
        if not UI.selectedCharacterKey then setStatus(__m("Select a character first")); return end
        local ok, err = Profile.QueueExplicitPublicNote(UI.selectedCharacterKey)
        setStatus(ok and (__m("Guild Note queued for ") .. characterDisplay(UI.selectedCharacterKey)) or tostring(err))
    end
    local function queueSelectedAltNote()
        if not UI.selectedCharacterKey then setStatus(__m("Select an alt first")); return end
        local ok, err = Profile.QueueExplicitOfficerAltNote(UI.selectedCharacterKey)
        setStatus(ok and (__m("Officer Note queued for ") .. characterDisplay(UI.selectedCharacterKey)) or tostring(err))
    end
    local function queuePersonAltNotes()
        if not UI.selectedPersonId then setStatus(__m("Select a person first")); return end
        local count, err = Profile.QueuePersonAltNotes(UI.selectedPersonId, true, true)
        setStatus(err or (tostring(count) .. __m(" mapped Alt Officer Note update(s) queued")))
    end

    UI.frames.profileWritePublic = createButton(notePanel, __m("Write Guild Note"), 124, 24, 10, -304,
        queueSelectedPublicNote,publicNoteSaveTooltip)
    UI.frames.profileWriteAlt = createButton(notePanel, __m("Write Alt Note"), 104, 24, 138, -304,
        queueSelectedAltNote)
    UI.frames.profileWriteAllAlts = createButton(notePanel, __m("Write all alts"), 124, 24, 10, -336,
        queuePersonAltNotes)
    UI.frames.profileOpenCharacters = createButton(notePanel, __m("Characters"), 104, 24, 138, -336,
        function() UI.ShowDetailTab("CHARACTERS") end,
        "Return to Characters & notes to review the selected mapping and note values.")

    UI.frames.profileWriteHelp = createText(notePanel,
        __m("Explicit Officer Note writes replace the complete native note with the bare main name after creating a rollback snapshot. Background automation remains conservative."),
        nil, "TOPLEFT", notePanel, "TOPLEFT", 10, -376)
    UI.frames.profileWriteHelp:SetPoint("TOPRIGHT", notePanel, "TOPRIGHT", -10, -376)
    UI.frames.profileWriteHelp:SetTextColor(0.72, 0.68, 0.54)

    UI.ShowDetailTab(UI.detailTab or "CHARACTERS")
end

local function auditActionLabel(entry)
    if entry and entry.action=='note.write.unconfirmed'then return GRM335.Translate('Note unconfirmed','Note nincs visszaigazolva')end
    if entry and entry.noteKind == "public" then return "Guild Note" end
    if entry and entry.noteKind == "officer" then return "Officer Note" end
    return tostring(entry and entry.action or "")
end

local function auditActorLabel(entry)
    if entry and entry.noteKind and entry.actorKnown ~= true then return "Unknown" end
    return tostring(entry and entry.by or "")
end

local function createAuditRow(parent, index)
    local row = CreateFrame("Button", nil, parent)
    row:SetHeight(23)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", 8, -58 - ((index - 1) * 24))
    row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -25, -58 - ((index - 1) * 24))
    row.highlight = row:CreateTexture(nil, "BACKGROUND")
    row.highlight:SetAllPoints(row)
    row.highlight:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    row.highlight:SetBlendMode("ADD")
    row.highlight:SetAlpha(0)
    row.date = createText(row, "", nil, "LEFT", row, "LEFT", 3, 0); row.date:SetWidth(112)
    row.actor = createText(row, "", nil, "LEFT", row, "LEFT", 118, 0); row.actor:SetWidth(110)
    row.action = createText(row, "", nil, "LEFT", row, "LEFT", 231, 0); row.action:SetWidth(130)
    row.entity = createText(row, "", nil, "LEFT", row, "LEFT", 364, 0); row.entity:SetWidth(145)
    row.detail = createText(row, "", nil, "LEFT", row, "LEFT", 512, 0); row.detail:SetWidth(466); row.detail:SetWordWrap(false)
    row:SetScript("OnEnter", function(self)
        self.highlight:SetAlpha(0.25)
        if self.data then
            local entry = self.data
            local lines = {
                "Date: " .. Util.FormatDate(entry.at, true),
                "Actor: " .. auditActorLabel(entry),
                "Entity: " .. tostring(entry.entity or ""),
            }
            if entry.noteKind then
                lines[#lines + 1] = "Before: " .. (tostring(entry.before or "") ~= "" and tostring(entry.before) or "<empty>")
                lines[#lines + 1] = "After: " .. (tostring(entry.after or "") ~= "" and tostring(entry.after) or "<empty>")
                if entry.actorKnown ~= true then
                    lines[#lines + 1] = "The original 3.3.5a API does not expose who edited this note."
                end
                if tostring(entry.source or "") ~= "" then lines[#lines + 1] = "Source: " .. tostring(entry.source) end
                if tostring(entry.detectedBy or "") ~= "" then lines[#lines + 1] = "Observed by: " .. tostring(entry.detectedBy) end
            else
                lines[#lines + 1] = tostring(entry.detail or "")
            end
            lines[#lines + 1] = entry.remote and ("Received from: " .. tostring(entry.sender or "")) or "Local event"
            showTooltip(self, auditActionLabel(entry), lines)
        end
    end)
    row:SetScript("OnLeave", function(self) self.highlight:SetAlpha(0); hideTooltip() end)
    return row
end

local function createAuditTab(content)
    local tab = CreateFrame("Frame", nil, content)
    tab:SetAllPoints(content)
    UI.frames.contentTabs.AUDIT = tab
    createText(tab, __m("Search audit"), nil, "TOPLEFT", tab, "TOPLEFT", 12, -15)
    local search = createEdit(tab, 400, 25, 88, -9, false)
    search:SetScript("OnTextChanged", function()
        if UI.auditSearchTimer then UI.auditSearchTimer:Cancel() end
        UI.auditSearchTimer = Util.After(0.15, function() UI.auditOffset = 0; UI.RefreshAudit() end)
    end)
    UI.frames.auditSearch = search
    setEditCancel(search, function(self)
        if self:GetText() ~= "" then self:SetText(""); UI.auditOffset = 0; UI.RefreshAudit()
        else self:ClearFocus() end
    end)
    bindEnter(search, function()
        if UI.auditSearchTimer then UI.auditSearchTimer:Cancel(); UI.auditSearchTimer = nil end
        UI.auditOffset = 0
        UI.RefreshAudit()
    end, false)
    createButton(tab, __m("Newest"), 80, 23, 500, -9, function() UI.auditOffset = 0; UI.RefreshAudit() end)
    createButton(tab, __m("Export"), 80, 23, 585, -9, function() UI.ShowTab("EXPORT"); UI.GenerateExport() end)
    local actorHelp = createText(tab,
        __m("Note editor is exact for changes made on a GRM335 client; otherwise it is shown as Unknown."),
        nil, "TOPRIGHT", tab, "TOPRIGHT", -12, -12, "RIGHT")
    actorHelp:SetWidth(335)
    actorHelp:SetTextColor(0.68, 0.7, 0.74)

    local panel = CreateFrame("Frame", nil, tab)
    panel:SetPoint("TOPLEFT", tab, "TOPLEFT", 8, -47)
    panel:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -8, 8)
    setBackdrop(panel, 0.55)
    panel:EnableMouseWheel(true)
    panel:SetScript("OnMouseWheel", function(_, delta)
        UI.auditOffset = math.max(0, UI.auditOffset - delta * 4)
        UI.RefreshAudit()
    end)
    createText(panel, __m("Date"), nil, "TOPLEFT", panel, "TOPLEFT", 11, -13)
    createText(panel, __m("Actor"), nil, "TOPLEFT", panel, "TOPLEFT", 126, -13)
    createText(panel, __m("Action"), nil, "TOPLEFT", panel, "TOPLEFT", 239, -13)
    createText(panel, __m("Entity"), nil, "TOPLEFT", panel, "TOPLEFT", 372, -13)
    createText(panel, __m("Detail"), nil, "TOPLEFT", panel, "TOPLEFT", 520, -13)
    local separator = panel:CreateTexture(nil, "ARTWORK")
    separator:SetTexture(0.25, 0.32, 0.42, 0.8)
    separator:SetPoint("TOPLEFT", panel, "TOPLEFT", 8, -38)
    separator:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -8, -38)
    separator:SetHeight(1)
    for index = 1, 20 do UI.auditRows[index] = createAuditRow(panel, index) end
    UI.frames.auditPanel = panel
    UI.frames.auditScrollBar = createVirtualScrollBar(panel, -42, 29, function(offset)
        UI.auditOffset = offset
        UI.RefreshAudit()
    end, "Scroll through matching audit events.")
    UI.frames.auditCount = createText(panel, "", nil, "BOTTOMLEFT", panel, "BOTTOMLEFT", 10, 10)
    UI.frames.auditPage = createText(panel, "", nil, "BOTTOMRIGHT", panel, "BOTTOMRIGHT", -27, 10, "RIGHT")
end

local function createPeerRow(parent, index)
    local row = CreateFrame("Frame", nil, parent)
    row:SetHeight(27)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", 4, -4 - ((index - 1) * 28))
    row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -25, -4 - ((index - 1) * 28))
    row.name = createText(row, "", nil, "LEFT", row, "LEFT", 3, 0); row.name:SetWidth(115)
    row.version = createText(row, "", nil, "LEFT", row, "LEFT", 121, 0); row.version:SetWidth(70)
    row.seen = createText(row, "", nil, "LEFT", row, "LEFT", 194, 0); row.seen:SetWidth(110)
    row.result = createText(row, "", nil, "LEFT", row, "LEFT", 307, 0)
    row.result:SetPoint("RIGHT", row, "RIGHT", -5, 0)
    row.result:SetWordWrap(false)
    return row
end

local function createSyncTab(content)
    local tab = CreateFrame("Frame", nil, content)
    tab:SetAllPoints(content)
    UI.frames.contentTabs.SYNC = tab

    local left = CreateFrame("Frame", nil, tab)
    left:SetPoint("TOPLEFT", tab, "TOPLEFT", 8, -8)
    setBackdrop(left, 0.55)
    local right = CreateFrame("Frame", nil, tab)
    right:SetPoint("TOPRIGHT", tab, "TOPRIGHT", -8, -8)
    setBackdrop(right, 0.55)
    UI.frames.syncLeftPanel, UI.frames.syncRightPanel = left, right

    createText(left, __m("Guild synchronization"), 15, "TOPLEFT", left, "TOPLEFT", 12, -12)
    UI.frames.syncSummary = createText(left, "", nil, "TOPLEFT", left, "TOPLEFT", 12, -38)
    UI.frames.syncSummary:SetTextColor(0.68, 0.72, 0.78)

    createButton(left, __m("Hello all"), 92, 23, 12, -68, function()
        local count, err = Sync.SyncAll(false)
        setStatus(err or (__m("Hello sent to ") .. tostring(count) .. __m(" guild peer(s)")))
    end)
    createButton(left, __m("Full sync all"), 102, 23, 110, -68, function()
        local count, err = Sync.SyncAll(true)
        setStatus(err or (__m("Full synchronization queued for ") .. tostring(count) .. __m(" guild peer(s)")))
    end)
    createButton(left, __m("Refresh roster"), 105, 23, 218, -68, function() Roster.RequestScan(0.05) end)

    -- Keep Target peer controls in one anchored row.  InputBoxTemplate extends
    -- decorative textures outside the EditBox frame on the 3.3.5 client and
    local targetRow = CreateFrame("Frame", nil, left)
    targetRow:SetPoint("TOPLEFT", left, "TOPLEFT", 12, -98)
    targetRow:SetPoint("TOPRIGHT", left, "TOPRIGHT", -12, -98)
    targetRow:SetHeight(30)
    UI.frames.syncTargetRow = targetRow
    local targetLabel = createText(targetRow, __m("Target peer"), nil, "LEFT", targetRow, "LEFT", 0, 0)
    targetLabel:SetWidth(82)
    local syncButton = createButton(targetRow, __m("Sync"), 70, 22, 0, 0, function() end,
        "Queue a complete synchronization with the named guild peer. Enter in the field does the same.")
    local pingButton = createButton(targetRow, __m("Ping"), 70, 22, 0, 0, function() end)
    syncButton:ClearAllPoints();syncButton:SetPoint("RIGHT",pingButton,"LEFT",-6,0)
    pingButton:ClearAllPoints();pingButton:SetPoint("RIGHT",targetRow,"RIGHT",0,0)
    local target = createFlatEdit(targetRow, 180, 24, 0, 0)
    target:ClearAllPoints();target:SetPoint("LEFT",targetLabel,"RIGHT",8,0);target:SetPoint("RIGHT",syncButton,"LEFT",-8,0)
    UI.frames.syncTarget = target
    local function syncTarget()
        local name = Util.Trim(target:GetText())
        local ok, err = Sync.SyncTarget(name, true)
        setStatus(ok and (__m("Synchronization queued for ") .. name) or tostring(err))
    end
    syncButton:SetScript("OnClick",syncTarget)
    pingButton:SetScript("OnClick",function()
        local name = Util.Trim(target:GetText()); local ok, err = Sync.Ping(name)
        setStatus(ok and (__m("Ping sent to ") .. name) or tostring(err))
    end)
    bindEnter(target, syncTarget, false)
    setEditCancel(target, function(self) self:SetText(""); self:ClearFocus(); setStatus(__m("Target peer entry cancelled")) end)

    createText(left, __m("Known peers"), nil, "TOPLEFT", left, "TOPLEFT", 12, -144)
    createText(left, __m("Name"), nil, "TOPLEFT", left, "TOPLEFT", 19, -168)
    createText(left, __m("Version"), nil, "TOPLEFT", left, "TOPLEFT", 137, -168)
    createText(left, __m("Last seen"), nil, "TOPLEFT", left, "TOPLEFT", 210, -168)
    createText(left, __m("Result"), nil, "TOPLEFT", left, "TOPLEFT", 323, -168)
    local peerList = CreateFrame("Frame", nil, left)
    peerList:SetPoint("TOPLEFT", left, "TOPLEFT", 10, -184)
    peerList:SetPoint("BOTTOMRIGHT", left, "BOTTOMRIGHT", -8, 8)
    setBackdrop(peerList, 0.25)
    peerList:EnableMouseWheel(true)
    peerList:SetScript("OnMouseWheel", function(_, delta) UI.peerOffset = math.max(0, UI.peerOffset - delta * 2); UI.RefreshSync() end)
    UI.frames.peerListPanel = peerList
    for index = 1, 12 do UI.peerRows[index] = createPeerRow(peerList, index) end
    UI.frames.peerScrollBar = createVirtualScrollBar(peerList, -4, 4, function(offset) UI.peerOffset = offset; UI.RefreshSync() end,
        "Scroll through all addon peers discovered in this guild.")

    createText(right, __m("Transport"), 15, "TOPLEFT", right, "TOPLEFT", 12, -12)
    UI.frames.transportText = createText(right, "", nil, "TOPLEFT", right, "TOPLEFT", 12, -42)
    UI.frames.transportText:SetJustifyH("LEFT"); UI.frames.transportText:SetJustifyV("TOP")

    createText(right, __m("Conflict log"), 15, "TOPLEFT", right, "TOPLEFT", 12, -270)
    UI.frames.conflictText = createText(right, "", nil, "TOPLEFT", right, "TOPLEFT", 12, -300)
    UI.frames.conflictText:SetJustifyV("TOP")
    local clear = createButton(right, __m("Clear conflicts"), 110, 22, 12, -487, function() Store.ClearConflicts(); UI.RefreshSync() end)
    local copy = createButton(right, __m("Copy diagnostics"), 120, 22, 128, -487, function()
        UI.ShowTab("EXPORT")
        local status = Sync.GetStatus(true)
        local text = GRM335.Json.Encode({ runtime = GRM335.Runtime, sync = status, stats = Store.GetStatistics() })
        UI.LoadExportParts({ text }, { parts = 1, people = 0, bytes = string.len(text), kind = "diagnostics" })
        setStatus(__m("Diagnostics loaded as one safe JSON part"))
    end)
    UI.frames.syncClearConflicts, UI.frames.syncCopyDiagnostics = clear, copy

    local function layout()
        local width = math.max(850, tab:GetWidth() or 1000)
        local height = math.max(500, tab:GetHeight() or 620)
        local gap = 8
        local leftWidth = math.floor(width * 0.57)
        leftWidth = math.max(500, math.min(660, leftWidth))
        local rightWidth = math.max(300, width - leftWidth - 24)
        local panelHeight = height - 16
        left:SetSize(leftWidth, panelHeight)
        right:SetSize(rightWidth, panelHeight)
        right:ClearAllPoints(); right:SetPoint("TOPLEFT", left, "TOPRIGHT", gap, 0)
        UI.frames.syncSummary:SetWidth(math.max(300, leftWidth - 24))
        UI.frames.transportText:SetWidth(math.max(250, rightWidth - 24))
        UI.frames.conflictText:SetWidth(math.max(250, rightWidth - 24))
        clear:ClearAllPoints(); clear:SetPoint("BOTTOMLEFT", right, "BOTTOMLEFT", 12, 12)
        copy:ClearAllPoints(); copy:SetPoint("BOTTOMLEFT", right, "BOTTOMLEFT", 128, 12)
    end
    tab:SetScript("OnSizeChanged", layout)
    layout()
end

local scrollingEditSerial = 0

local function resizeScrollingEdit(edit, text, width, minimumHeight)
    local length = string.len(text or "")
    local lines = 1
    for _ in string.gmatch(text or "", "\n") do lines = lines + 1 end
    local charactersPerLine = math.max(40, math.floor((width - 28) / 7))
    local wrappedLines = math.ceil(length / charactersPerLine)
    local desired = math.max(minimumHeight, math.max(lines, wrappedLines) * 14 + 20)
    desired = math.min(desired, EXPORT_EDIT_MAX_HEIGHT)
    if math.abs((edit:GetHeight() or 0) - desired) > 1 then edit:SetHeight(desired) end
end

local function createScrollingEdit(parent, x, y, width, height)
    -- The original 3.3.5a UIPanelScrollFrameTemplate concatenates
    -- self:GetName() while its OnLoad script resolves the generated scrollbar.
    -- Anonymous ScrollFrames therefore fail inside FrameXML/UIPanelTemplates.lua.
    scrollingEditSerial = scrollingEditSerial + 1
    local scrollName = "GRM335ScrollingEdit" .. tostring(scrollingEditSerial)
    local scroll = CreateFrame("ScrollFrame", scrollName, parent, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    scroll:SetSize(width, height)
    local edit = CreateFrame("EditBox", nil, scroll)
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    edit:SetFontObject(ChatFontNormal)
    edit:SetWidth(width - 28)
    edit:SetHeight(height)
    edit:SetTextInsets(4, 4, 4, 4)
    -- A huge multiline EditBox can lock the 3.3.5a renderer before Lua gets
    -- another frame. Export documents are therefore split well below this cap.
    edit:SetMaxLetters(EXPORT_EDIT_MAX_LETTERS)
    edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    edit:SetScript("OnTextChanged", function(self)
        local text = self:GetText() or ""
        resizeScrollingEdit(self, text, width, height)
        if not UI.suppressExportTextChanged then
            UI.importTextDirty = true
            if string.len(text) >= EXPORT_EDIT_MAX_LETTERS then
                setStatus(__m("The current JSON part reached the safe EditBox limit; validation will fail if the paste was truncated"))
            end
        end
    end)
    scroll:SetScrollChild(edit)
    setBackdrop(scroll, 0.7)
    GRM335.Style:ViewportInput(edit,scroll)
    return scroll, edit
end

local function saveCurrentExportPart()
    local index = tonumber(UI.exportPartIndex) or 0
    if index > 0 and UI.exportParts[index] and UI.frames.exportEdit and UI.importTextDirty then
        UI.exportParts[index] = UI.frames.exportEdit:GetText() or ""
        UI.importTextDirty = false
    end
end

function UI.SetExportText(text)
    local edit = UI.frames.exportEdit
    if not edit then return end
    UI.suppressExportTextChanged = true
    edit:SetText(text or "")
    resizeScrollingEdit(edit, text or "", 980, 430)
    edit:SetCursorPosition(0)
    UI.suppressExportTextChanged = false
    UI.importTextDirty = false
end

function UI.UpdateExportNavigation()
    local count = #UI.exportParts
    local index = tonumber(UI.exportPartIndex) or 0
    if UI.frames.exportPageLabel then
        local imported = index > 0 and UI.exportImportedParts[index]
        local suffix = imported and "  |cff65d66e(imported)|r" or ""
        UI.frames.exportPageLabel:SetText(count > 0 and (__m("Part ") .. tostring(index) .. " / " .. tostring(count) .. suffix) or __m("No JSON generated"))
    end
    if UI.frames.exportPrevious then
        if index > 1 then UI.frames.exportPrevious:Enable() else UI.frames.exportPrevious:Disable() end
    end
    if UI.frames.exportNext then
        if index > 0 and index < count then UI.frames.exportNext:Enable() else UI.frames.exportNext:Disable() end
    end
end

function UI.ShowExportPart(index, preserveCurrent)
    if preserveCurrent ~= false then saveCurrentExportPart() end
    local count = #UI.exportParts
    if count == 0 then
        UI.exportPartIndex = 0
        UI.SetExportText("")
        UI.UpdateExportNavigation()
        return
    end
    index = Util.Clamp(math.floor(tonumber(index) or 1), 1, count)
    UI.exportPartIndex = index
    UI.SetExportText(UI.exportParts[index] or "")
    UI.UpdateExportNavigation()
end

function UI.LoadExportParts(parts, details)
    saveCurrentExportPart()
    UI.exportParts = type(parts) == "table" and parts or {}
    UI.exportDetails = details
    UI.exportImportedParts = {}
    UI.exportPartIndex = #UI.exportParts > 0 and 1 or 0
    UI.ShowExportPart(UI.exportPartIndex, false)
end

function UI.GenerateExport()
    if UI.exportGenerating then return end
    UI.exportGenerating = true
    if UI.frames.exportGenerate then UI.frames.exportGenerate:Disable() end
    setStatus(__m("Generating compact, safe-sized editable JSON parts..."))

    -- Defer one frame so the status text is painted before the bounded export
    -- build begins. Unlike RC1/RC2, this path never serializes audit/journal data.
    Util.After(0.01, function()
        local callOk, parts, details = pcall(Store.ExportJsonParts, EXPORT_PART_BYTES)
        UI.exportGenerating = false
        if UI.frames.exportGenerate then UI.frames.exportGenerate:Enable() end

        if not callOk then
            setStatus(__m("Export failed: ") .. tostring(parts))
            return
        end
        if not parts then
            setStatus(__m("Export failed: ") .. tostring(details))
            return
        end

        UI.LoadExportParts(parts, details)
        setStatus(
            __m("Generated ") .. tostring(details.parts or #parts) .. __m(" safe JSON part(s), ")
            .. tostring(details.people or 0) .. __m(" people, ") .. tostring(details.bytes or 0) .. __m(" bytes total; ")
            .. __m("copy or import each part separately")
        )
    end)
end

local function createExportTab(content)
    local tab = CreateFrame("Frame", nil, content)
    tab:SetAllPoints(content)
    UI.frames.contentTabs.EXPORT = tab
    createText(tab, __m("Safe editable JSON exchange"), 15, "TOPLEFT", tab, "TOPLEFT", 12, -12)
    local info = createText(tab,
        __m("Generate creates compact, independently importable JSON parts. Audit, journal and duplicate roster snapshots stay in SavedVariables and officer sync, so the 3.3.5a client never has to render a multi-hundred-kilobyte EditBox."),
        nil, "TOPLEFT", tab, "TOPLEFT", 12, -38)
    info:SetWidth(980)
    info:SetTextColor(0.68, 0.72, 0.78)

    local scroll, edit = createScrollingEdit(tab, 12, -76, 980, 430)
    UI.frames.exportScroll = scroll
    UI.frames.exportEdit = edit

    UI.frames.exportGenerate = createButton(tab, __m("Generate"), 90, 23, 12, -520, UI.GenerateExport)
    UI.frames.exportPrevious = createButton(tab, __m("Previous"), 70, 23, 108, -520, function()
        UI.ShowExportPart((UI.exportPartIndex or 1) - 1)
    end)
    UI.frames.exportPageLabel = createText(tab, __m("No JSON generated"), nil, "TOPLEFT", tab, "TOPLEFT", 188, -526)
    UI.frames.exportPageLabel:SetWidth(150)
    UI.frames.exportNext = createButton(tab, __m("Next"), 60, 23, 340, -520, function()
        UI.ShowExportPart((UI.exportPartIndex or 0) + 1)
    end)
    createButton(tab, __m("Select all"), 82, 23, 406, -520, function() edit:SetFocus(); edit:HighlightText() end)
    createButton(tab, __m("Clear part"), 82, 23, 494, -520, function()
        UI.SetExportText("")
        if UI.exportPartIndex and UI.exportPartIndex > 0 then UI.exportParts[UI.exportPartIndex] = "" end
    end)
    local function validateExportPart()
        local decoded, err = GRM335.Json.Decode(edit:GetText() or "")
        if not decoded or decoded.format ~= "GRM335-EXPORT" then
            setStatus(__m("Validation failed: ") .. tostring(err or "wrong export envelope"))
            return
        end
        local version = tonumber(decoded.version)
        if version == 2 and type(decoded.view) == "table" then
            setStatus(__m("Valid editable JSON part ") .. tostring(decoded.part or 1) .. " / " .. tostring(decoded.parts or 1))
        elseif version == 1 and type(decoded.data) == "table" then
            setStatus(__m("Valid legacy RC1/RC2 full export"))
        else
            setStatus(__m("Validation failed: unsupported export version or missing payload"))
        end
    end
    createButton(tab, __m("Validate"), 82, 23, 582, -520, validateExportPart)
    bindEnter(edit, validateExportPart, true)
    createButton(tab, __m("Merge part"), 96, 23, 670, -520, function()
        if not requireEditPermission() then return end
        StaticPopup_Show("GRM335_IMPORT_CONFIRM")
    end)
    createButton(tab, __m("SavedVariables path"), 190, 23, 772, -520, function()
        setStatus(__m("WTF\\Account\\<account>\\SavedVariables\\ElvUI_GRM.lua"))
    end)

    UI.frames.exportStats = createText(tab, "", nil, "TOPLEFT", tab, "TOPLEFT", 12, -558)
    UI.frames.exportStats:SetWidth(980)
    UI.UpdateExportNavigation()
end

function UI.ResetWindowPosition()
    GRM335CharDB.window = {}
    if UI.frames.main then restoreWindowPosition(UI.frames.main) end
end

local function ensureCharacterMenu()
    if UI.frames.characterMenu then return UI.frames.characterMenu end
    local menu = CreateFrame("Frame", "GRM335CharacterMenu", UIParent)
    registerSpecialFrame("GRM335CharacterMenu")
    menu:SetSize(292, 380)
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:SetFrameLevel(60)
    menu:SetToplevel(true)

    -- A transparent dismiss layer makes the custom popup behave like a native
    -- menu: clicking the Actions button again or anywhere outside closes it.
    -- The layer sits below the menu, so menu rows remain clickable.
    local dismiss = CreateFrame("Button", "GRM335CharacterMenuDismiss", UIParent)
    dismiss:SetAllPoints(UIParent)
    dismiss:SetFrameStrata("FULLSCREEN_DIALOG")
    dismiss:SetFrameLevel(50)
    dismiss:EnableMouse(true)
    dismiss:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local function dismissCharacterMenu()
        if menu:IsShown() then menu:Hide() end
    end
    -- Close on button release, not mouse-down. Hiding the catcher on mouse-down
    -- lets the same physical click fall through to the underlying Actions button
    -- on release and immediately reopen the menu on the original client.
    dismiss:SetScript("OnClick", dismissCharacterMenu)
    dismiss:Hide()
    menu.dismissFrame = dismiss
    menu:SetClampedToScreen(true)
    menu:EnableMouse(true)
    stylePopup(menu)
    menu:SetScript("OnShow", function(self)
        if self.dismissFrame then
            self.dismissFrame:Show()
            if self.dismissFrame.SetFrameLevel then self.dismissFrame:SetFrameLevel(50) end
        end
        if self.SetFrameLevel then self:SetFrameLevel(60) end
        if self.Raise then self:Raise() end
    end)
    menu:SetScript("OnHide", function(self)
        if self.dismissFrame then self.dismissFrame:Hide() end
        self.anchor = nil
        self.characterKey = nil
        hideTooltip()
    end)
    menu.title = createText(menu, __m("Character actions"), 14, "TOPLEFT", menu, "TOPLEFT", 14, -14)
    menu.subtitle = createText(menu, "", nil, "TOPLEFT", menu, "TOPLEFT", 14, -36)
    menu.title:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -14, -14)
    menu.title:SetWordWrap(false)
    menu.subtitle:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -14, -36)
    menu.subtitle:SetWordWrap(false)
    menu.subtitle:SetTextColor(0.65, 0.7, 0.78)
    menu.scroll = CreateFrame("ScrollFrame", nil, menu)
    menu.content = CreateFrame("Frame", nil, menu.scroll)
    menu.scroll:SetScrollChild(menu.content)
    menu.scroll:EnableMouseWheel(true)
    menu.scroll:SetScript("OnMouseWheel", function(_, delta)
        menu.scrollBar:SetValue(menu.scrollBar:GetValue() - delta * menu.rowHeight * 3)
    end)
    menu.scrollBar = CreateFrame("Slider", "GRM335CharacterMenuScrollBar", menu, "UIPanelScrollBarTemplate")
    menu.scrollBar:SetValueStep(1)
    menu.scrollBar:SetScript("OnValueChanged", function(_, value) menu.scroll:SetVerticalScroll(value) end)
    GRM335.Style:Control(menu.scrollBar)
    menu.rows = {}
    for index = 1, 14 do
        local row = CreateFrame("Button", nil, menu.content)
        row:SetHeight(22)
        row:SetPoint("TOPLEFT", menu, "TOPLEFT", 10, -58 - ((index - 1) * 22))
        row:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -10, -58 - ((index - 1) * 22))
        row.highlight = row:CreateTexture(nil, "BACKGROUND")
        row.highlight:SetAllPoints(row)
        row.highlight:SetTexture(unpack(GRM335.Style.blue))
        row.highlight:SetBlendMode("BLEND")
        row.highlight:SetAlpha(0)
        row.label = createText(row, "", nil, "LEFT", row, "LEFT", 7, 0)
        row.label:SetPoint("RIGHT", row, "RIGHT", -7, 0)
        row.label:SetWordWrap(false)
        row:SetScript("OnEnter", function(self)
            if self.enabled then self.highlight:SetAlpha(0.24) end
            local lines = {}
            if self.help and self.help ~= "" then lines[#lines + 1] = self.help end
            if not self.enabled and self.disabledReason and self.disabledReason ~= "" then
                lines[#lines + 1] = { self.disabledReason, 1, 0.45, 0.32 }
            end
            showTooltip(self, self.label:GetText() or "Character action", lines)
        end)
        row:SetScript("OnLeave", function(self) self.highlight:SetAlpha(0); hideTooltip() end)
        row:SetScript("OnClick", function(self)
            if not self.enabled or type(self.callback) ~= "function" then return end
            -- Preserve the callback before hiding. The menu is deliberately
            -- dismissed first so any modal opened by the action owns focus.
            local callback = self.callback
            menu:Hide()
            callback()
        end)
        menu.rows[index] = row
    end
    menu:Hide()
    UI.frames.characterMenu = menu
    return menu
end

local function layoutCharacterMenu(menu)
    local fontSize = ElvUI[1].db.general.fontSize or 11
    local rowHeight, headerHeight = math.max(24, fontSize + 12), math.max(58, fontSize * 2 + 28)
    local width = 320
    GRM335.Style:Font(menu.title, 14, "gold")
    GRM335.Style:Font(menu.subtitle, nil, "muted")
    for _, row in ipairs(menu.rows) do
        GRM335.Style:Font(row.label)
        row.label:SetTextColor(row.enabled and 0.92 or 0.48, row.enabled and 0.92 or 0.5, row.enabled and 0.92 or 0.54)
        width = math.max(width, row.label:GetStringWidth() + 48)
    end
    width = math.min(width, UIParent:GetWidth() - 24)
    local bodyHeight = #menu.rows * rowHeight
    local height = math.min(headerHeight + bodyHeight + 12, UIParent:GetHeight() - 24)
    local viewportHeight = math.max(1, height - headerHeight - 12)
    local scrolling = bodyHeight > viewportHeight
    menu.rowHeight = rowHeight
    menu:SetSize(width, height)
    menu.title:ClearAllPoints(); menu.title:SetPoint("TOPLEFT", menu, "TOPLEFT", 14, -10); menu.title:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -14, -10)
    menu.subtitle:ClearAllPoints(); menu.subtitle:SetPoint("TOPLEFT", menu, "TOPLEFT", 14, -fontSize-23); menu.subtitle:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -14, -fontSize-23)
    menu.scroll:ClearAllPoints()
    menu.scroll:SetPoint("TOPLEFT", menu, "TOPLEFT", 10, -headerHeight)
    menu.scroll:SetPoint("BOTTOMRIGHT", menu, "BOTTOMRIGHT", scrolling and -28 or -10, 12)
    menu.content:SetSize(width - (scrolling and 38 or 20), bodyHeight)
    menu.scrollBar:ClearAllPoints()
    menu.scrollBar:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -7, -headerHeight-16)
    menu.scrollBar:SetPoint("BOTTOMRIGHT", menu, "BOTTOMRIGHT", -7, 28)
    menu.scrollBar:SetMinMaxValues(0, math.max(0, bodyHeight - viewportHeight))
    menu.scrollBar:SetValue(0)
    if scrolling then menu.scrollBar:Show() else menu.scrollBar:Hide() end
    for index, row in ipairs(menu.rows) do
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", menu.content, "TOPLEFT", 0, -(index-1)*rowHeight)
        row:SetPoint("TOPRIGHT", menu.content, "TOPRIGHT", 0, -(index-1)*rowHeight)
        row:SetHeight(rowHeight)
    end
    stylePopup(menu)
end

local function configureCharacterMenuRow(row, label, enabled, callback, help, disabledReason)
    row.label:SetText(label or "")
    row.enabled = enabled == true
    row.callback = callback
    row.help = help
    row.disabledReason = disabledReason
    row.label:SetTextColor(row.enabled and 0.92 or 0.48, row.enabled and 0.92 or 0.5, row.enabled and 0.92 or 0.54)
    row.highlight:SetAlpha(0)
    row:Show()
end

openCharacterMenu = function(anchor, characterKey)
    local key = Roster.ResolveCharacterKey(characterKey) or characterKey
    local record = key and Roster.GetRecord(key) or nil
    if not record then GRM335.Error("character not found in the guild roster"); return end

    local menu = ensureCharacterMenu()
    if menu:IsShown() and menu.anchor == anchor and menu.characterKey == key then
        menu:Hide()
        return
    end
    if menu:IsShown() then menu:Hide() end

    local personId = Store.GetPersonIdForCharacter(key)
    UI.selectedPersonId = personId or UI.selectedPersonId
    UI.selectedCharacterKey = key

    menu.anchor = anchor
    menu.characterKey = key
    menu.title:SetText(record.name)
    local membershipText
    if record.status == "external" then
        membershipText = "External"
        if record.externalGuild and record.externalGuild ~= "" then membershipText = membershipText .. " - " .. record.externalGuild
        else membershipText = membershipText .. " - not in guild" end
    else
        membershipText = record.rankName ~= "" and record.rankName or "Unknown rank"
    end
    menu.subtitle:SetText(membershipText
        .. "  |  " .. (key == Store.GetMainKey(personId) and __m("Main") or __m("Alt")))

    local canEdit = Roster.CanEdit()
    local characters = personId and Store.GetCharactersForPerson(personId, true) or {}
    local mainKey = personId and Store.GetMainKey(personId) or nil
    local profile = Profile and Profile.GetDetails and Profile.GetDetails(key) or nil
    local integration = Profile and Profile.GetIntegrationStatus and Profile.GetIntegrationStatus() or {}
    local canChooseRank = false
    if canEdit and GRM335.GuildStructure then
        for _, rank in ipairs(Roster.GetRankChoices()) do
            if GRM335.GuildStructure.CanTargetRank(key, rank.index) then canChooseRank = true; break end
        end
    end

    local rows = menu.rows
    configureCharacterMenuRow(rows[1], __m("Open Characters & notes"), true, function()
        UI.ShowTab("ROSTER"); UI.ShowDetailTab("CHARACTERS")
    end, "Open this person's character list and Blizzard guild notes.")
    configureCharacterMenuRow(rows[2], __m("Open Gear & notes"), true, function()
        UI.ShowTab("ROSTER"); UI.ShowDetailTab("AUTOMATION")
    end, "Open this character's observed profile and generated note previews.")
    configureCharacterMenuRow(rows[3], __m("Whisper ") .. record.name, true, function()
        ChatFrame_SendTell(record.name)
    end, "Open a whisper to this character.")
    configureCharacterMenuRow(rows[4], __m("Set as person main"), canEdit and key ~= mainKey, function()
        local operation, err = Store.SetMain(personId, key)
        setStatus(operation and __m("Main character updated") or tostring(err))
    end, "Make this character the main of the current person group.", key == mainKey and "This character is already the main." or nil)
    configureCharacterMenuRow(rows[5], __m("Link to another person..."), canEdit, function()
        openLinkDialog(key)
    end, "Move this character into the person group containing another current-guild or verified external character.")
    configureCharacterMenuRow(rows[6], __m("Unlink into own person"), canEdit and #characters > 1 and key ~= mainKey, function()
        local operation, err = Store.UnlinkCharacter(key)
        setStatus(operation and __m("Character unlinked") or tostring(err))
    end, "Detach this alt into a new one-character person record.",
        key == mainKey and "Set another main before unlinking the current main." or (#characters <= 1 and "This is already a one-character person." or nil))
    configureCharacterMenuRow(rows[7], __m("Rank: ") .. (record.rankName ~= "" and record.rankName or __m("Unknown")), false, nil,
        "Current Blizzard guild rank. Rank changes below move one step at a time.")
    configureCharacterMenuRow(rows[8], __m("Choose target rank..."), canChooseRank, function()
        UI.OpenRankSelector(key)
    end, "Select a target rank. Each step waits for its actual server acknowledgement.", "Native rank permission unavailable.")
    configureCharacterMenuRow(rows[9], __m("Resume automatic Alt mapping"), canEdit and GRM335.GuildStructure.HasManualOverride(key), function()
        local ok,err=GRM335.GuildStructure.ClearManualOverride(key);setStatus(ok and __m("Local rank exception cleared") or err)
    end, "Remove this character's local manual rank exception.", "No local rank exception is active.")
    local isGuildMember = record.status == "member"
    configureCharacterMenuRow(rows[10], __m("Write generated Guild Note"),
        isGuildMember and profile ~= nil and profile.publicPreview ~= "" and integration.canEditPublicNote == true, function()
        local ok, err = Profile.QueueExplicitPublicNote(key)
        setStatus(ok and (__m("Guild Note queued for ") .. record.name) or tostring(err))
    end, __m("Save the displayed generated Guild Note for this character. This explicit action replaces its current Public Note."),
        not isGuildMember and "External characters have no row in this guild's Blizzard roster."
            or (profile and profile.publicPreview == "" and tostring(profile.publicError or "No profile component is available.")
                or (profile and "You cannot edit Guild Notes with the current guild permissions." or "No captured/profile note data is available.")))
    local altPreview = profile and profile.officerPreview and profile.officerPreview ~= ""
    configureCharacterMenuRow(rows[11], __m("Write canonical Alt Officer Note"),
        isGuildMember and altPreview and integration.canEditOfficerNote == true, function()
        local ok, err = Profile.QueueExplicitOfficerAltNote(key)
        setStatus(ok and (__m("Officer Note queued for ") .. record.name) or tostring(err))
    end, "Write the mapped main name while preserving DKP ownership. GuildDKP balances/banks are never replaced; QDKP2 payloads are retained.",
        not isGuildMember and "External characters have no Officer Note in this guild."
            or (key == mainKey and "The selected character is the main, not an alt." or "No Officer Note preview or edit permission is available."))
    configureCharacterMenuRow(rows[12], __m("Add verified external..."), canEdit and External ~= nil, function()
        openExternalDialog()
    end, BUTTON_HELP["Add external..."],
        External == nil and "The external-character module is unavailable." or nil)
    configureCharacterMenuRow(rows[13], __m("Remove external character..."), canEdit and record.status == "external", function()
        StaticPopup_Show("GRM335_REMOVE_EXTERNAL", record.name, nil, key)
    end, BUTTON_HELP["Remove external"],
        record.status ~= "external" and "Only verified external characters can be removed with this action." or nil)
    configureCharacterMenuRow(rows[14], GRM335.Translate("Request profession link...","Szakmalink kérése..."), record.status=="member" and record.online==true, function()
        GRM335.GuildProfiles:OpenLinkWindow(record.name)
    end, GRM335.Translate("Request this online guild character's native profession link.","Az online guildkarakter natív szakmalinkjének kérése."))

    layoutCharacterMenu(menu)
    menu:ClearAllPoints()
    if anchor then menu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -3)
    else menu:SetPoint("CENTER", UIParent, "CENTER", 0, 0) end
    menu:Show()
end

local function createLinkDialog()
    local dialog = CreateFrame("Frame", "GRM335LinkDialog", UIParent)
    registerSpecialFrame("GRM335LinkDialog")
    local function cancelDialog()
        if dialog.input then dialog.input:ClearFocus() end
        dialog.matches = {}
        dialog.selectedMatchIndex = 0
        dialog.characterKey = nil
        dialog:Hide()
    end
    dialog.grmCancel = cancelDialog
    dialog:SetSize(500, 326)
    dialog:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
    dialog:SetFrameStrata("DIALOG")
    dialog:SetToplevel(true)
    dialog:SetBackdrop(BACKDROP)
    dialog:SetBackdropColor(0.03, 0.04, 0.06, 1)
    dialog:EnableMouse(true)
    dialog:SetScript("OnHide", function(self)
        if self.input then self.input:ClearFocus() end
        hideTooltip()
    end)
    dialog.characterText = createText(dialog, "", nil, "TOPLEFT", dialog, "TOPLEFT", 18, -20)
    dialog.characterText:SetWidth(460)
    createText(dialog, __m("Target main or any managed character of the target person"), nil, "TOPLEFT", dialog, "TOPLEFT", 18, -66)
    dialog.input = createEdit(dialog, 330, 25, 18, -82, false)
    dialog.input:SetMaxLetters(48)
    dialog.match = createText(dialog, __m("Start typing a guild or verified external character name"), nil, "TOPLEFT", dialog, "TOPLEFT", 18, -115)
    dialog.match:SetWidth(460)
    dialog.match:SetTextColor(0.66, 0.72, 0.8)

    local list = CreateFrame("Frame", nil, dialog)
    list:SetPoint("TOPLEFT", dialog, "TOPLEFT", 18, -139)
    list:SetPoint("TOPRIGHT", dialog, "TOPRIGHT", -18, -139)
    list:SetHeight(112)
    setBackdrop(list, 0.5)
    dialog.matchRows = {}
    for index = 1, 5 do
        local row = CreateFrame("Button", nil, list)
        row:SetHeight(21)
        row:SetPoint("TOPLEFT", list, "TOPLEFT", 4, -4 - ((index - 1) * 21))
        row:SetPoint("TOPRIGHT", list, "TOPRIGHT", -4, -4 - ((index - 1) * 21))
        row.highlight = row:CreateTexture(nil, "BACKGROUND")
        row.highlight:SetAllPoints(row)
        row.highlight:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
        row.highlight:SetBlendMode("ADD")
        row.highlight:SetAlpha(0)
        row.name = createText(row, "", nil, "LEFT", row, "LEFT", 7, 0)
        row.name:SetWidth(150)
        row.meta = createText(row, "", nil, "LEFT", row, "LEFT", 162, 0)
        row.meta:SetPoint("RIGHT", row, "RIGHT", -7, 0)
        row.meta:SetTextColor(0.64, 0.7, 0.78)
        row:SetScript("OnEnter", function(self)
            dialog.selectedMatchIndex = self.matchIndex or 0
            dialog.RefreshMatches()
            if self.match then
                showTooltip(self, self.match.name, {
                    "Person/main: " .. Store.GetDisplayName(self.match.personId),
                    "Guild rank: " .. tostring(self.match.rankName or "Unknown"),
                    "Click to fill the target field, then press Enter or click Link.",
                })
            end
        end)
        row:SetScript("OnLeave", hideTooltip)
        row:SetScript("OnClick", function(self)
            if not self.match then return end
            dialog.selectedMatchIndex = self.matchIndex
            dialog.suppressInput = true
            dialog.input:SetText(self.match.name)
            dialog.input:SetCursorPosition(string.len(self.match.name))
            dialog.suppressInput = false
            dialog.RefreshMatches()
            dialog.input:SetFocus()
        end)
        dialog.matchRows[index] = row
    end

    dialog.RefreshMatches = function()
        local query = Util.Trim(dialog.input:GetText() or "")
        if not dialog.suppressInput then
            dialog.matches = Roster.FindCharacterMatches(query, 5, dialog.characterKey) or {}
            if #dialog.matches == 0 then dialog.selectedMatchIndex = 0
            elseif dialog.selectedMatchIndex < 1 or dialog.selectedMatchIndex > #dialog.matches then dialog.selectedMatchIndex = 1 end
        end
        for index = 1, #dialog.matchRows do
            local row = dialog.matchRows[index]
            local match = dialog.matches and dialog.matches[index] or nil
            row.match = match
            row.matchIndex = index
            if match then
                row:Show()
                row.name:SetText(match.name)
                local statusText = match.status == "external"
                    and ("External" .. (match.externalGuild and match.externalGuild ~= "" and (" - " .. match.externalGuild) or " - not in guild"))
                    or tostring(match.rankName or "Unknown rank")
                row.meta:SetText(Store.GetDisplayName(match.personId) .. "  |  " .. statusText)
                row.highlight:SetAlpha(index == dialog.selectedMatchIndex and 0.34 or 0)
            else
                row:Hide()
            end
        end
        local exact = query ~= "" and Roster.ResolveCharacterKey(query) or nil
        if exact and exact ~= dialog.characterKey then
            local personId = Store.GetPersonIdForCharacter(exact)
            dialog.match:SetText(__m("Exact match -> |cff79c5ff") .. Store.GetDisplayName(personId) .. __m("|r"))
        elseif dialog.matches and #dialog.matches > 0 then
            local selected = dialog.matches[dialog.selectedMatchIndex] or dialog.matches[1]
            dialog.match:SetText(__m("Suggested -> |cff79c5ff") .. selected.name .. __m("|r in ") .. Store.GetDisplayName(selected.personId))
        elseif query == "" then
            dialog.match:SetText(__m("Start typing a guild or verified external character name"))
        else
            dialog.match:SetText(__m("No managed character matches '") .. query .. "'")
        end
    end

    dialog.Submit = function(targetKey)
        local sourceKey = Roster.ResolveCharacterKey(dialog.characterKey) or dialog.characterKey
        local sourceRecord = sourceKey and Roster.GetRecord(sourceKey) or nil
        if not sourceRecord or (sourceRecord.status ~= "member" and sourceRecord.status ~= "external") then
            GRM335.Error("the source character is no longer in the managed roster")
            return
        end

        local target = targetKey and Roster.ResolveCharacterKey(targetKey) or nil
        if not target then
            target = Roster.ResolveCharacterKey(dialog.input:GetText())
            if not target and dialog.matches then
                local selected = dialog.matches[dialog.selectedMatchIndex] or dialog.matches[1]
                target = selected and selected.key or nil
            end
        end
        local targetRecord = target and Roster.GetRecord(target) or nil
        if not targetRecord or (targetRecord.status ~= "member" and targetRecord.status ~= "external") then
            GRM335.Error("select a matching current guild or verified external character first")
            return
        end
        if target == sourceKey then
            GRM335.Error("a character cannot be linked to itself")
            return
        end

        local sourcePerson = Store.GetPersonIdForCharacter(sourceKey)
        local targetPerson = Store.GetPersonIdForCharacter(target)
        if sourcePerson and targetPerson and sourcePerson == targetPerson then
            GRM335.Error("these characters are already in the same person group")
            return
        end

        local operation, err = Store.LinkCharacter(sourceKey, target)
        if operation then
            UI.selectedCharacterKey = sourceKey
            UI.selectedPersonId = Store.GetPersonIdForCharacter(sourceKey) or targetPerson
            cancelDialog()
            setStatus(characterDisplay(sourceKey) .. __m(" linked to ") .. characterDisplay(target) .. __m(" and synchronized"))
            UI.RefreshAll()
        else
            GRM335.Error(err)
        end
    end

    dialog.input:SetScript("OnTextChanged", function()
        if not dialog.suppressInput then dialog.selectedMatchIndex = 1 end
        dialog.RefreshMatches()
    end)
    dialog.input:SetScript("OnTabPressed", function(self)
        local selected = dialog.matches and (dialog.matches[dialog.selectedMatchIndex] or dialog.matches[1]) or nil
        if selected then
            dialog.suppressInput = true
            self:SetText(selected.name)
            self:SetCursorPosition(string.len(selected.name))
            dialog.suppressInput = false
            dialog.RefreshMatches()
        end
    end)
    -- The original 3.3.5a EditBox script set does not expose
    -- OnArrowPressed. Autocomplete remains fully usable through live typing,
    -- mouse selection, Tab completion, Enter submit and Escape cancel.
    setEditCancel(dialog.input, cancelDialog)
    bindEnter(dialog.input, function() dialog.Submit() end, false)
    dialog.linkButton = createButton(dialog, __m("Link"), 90, 23, 286, -286, function() dialog.Submit() end)
    dialog.cancelButton = createButton(dialog, __m("Cancel"), 90, 23, 384, -286, cancelDialog)
    dialog:Hide()
    UI.frames.linkDialog = dialog
end


local function createExternalDialog()
    if UI.frames.externalDialog then return UI.frames.externalDialog end

    local dialog = CreateFrame("Frame", "GRM335ExternalDialog", UIParent)
    registerSpecialFrame("GRM335ExternalDialog")
    dialog:SetSize(590, 430)
    dialog:SetPoint("CENTER", UIParent, "CENTER", 0, 35)
    dialog:SetFrameStrata("DIALOG")
    dialog:SetToplevel(true)
    dialog:SetClampedToScreen(true)
    dialog:SetBackdrop(BACKDROP)
    dialog:SetBackdropColor(0.03, 0.04, 0.06, 1)
    dialog:EnableMouse(true)
    dialog.verified = nil
    dialog.verifiedUnit = nil
    dialog.busy = false
    dialog.suppressInput = false

    dialog.title = createText(dialog, __m("Add verified external character"), 16, "TOPLEFT", dialog, "TOPLEFT", 18, -18)
    local intro = createText(dialog,
        __m("Only a real character verified from target, mouseover, or an exact online /who result can be added. ")
        .. __m("External characters are synchronized between officers, but no Blizzard Guild/Officer Note can be written for them."),
        nil, "TOPLEFT", dialog, "TOPLEFT", 18, -46)
    intro:SetPoint("TOPRIGHT", dialog, "TOPRIGHT", -18, -46)
    intro:SetTextColor(0.72, 0.76, 0.82)

    createText(dialog, __m("Exact character name"), nil, "TOPLEFT", dialog, "TOPLEFT", 18, -94)
    dialog.nameInput = createFlatEdit(dialog, 250, 24, 18, -111)
    dialog.nameInput:SetMaxLetters(48)
    attachTooltip(dialog.nameInput, "External character name", {
        "Enter one exact character name, then click Verify /who.",
        "A typed name alone is never accepted as proof that the character exists."
    })

    dialog.targetButton = createButton(dialog, __m("Use target"), 92, 24, 278, -111, function()
        local metadata, err = External and External.VerifyUnit and External.VerifyUnit("target")
        if metadata then
            dialog.SetVerified(metadata, __m("Verified from your current target."), "target")
        else
            dialog.ClearVerification(tostring(err), true)
        end
    end, BUTTON_HELP["Use target"])
    dialog.mouseoverButton = createButton(dialog, __m("Use mouseover"), 112, 24, 374, -111, function()
        local metadata, err = External and External.VerifyUnit and External.VerifyUnit("mouseover")
        if metadata then
            dialog.SetVerified(metadata, __m("Verified from the current mouseover player."), "mouseover")
        else
            dialog.ClearVerification(tostring(err), true)
        end
    end, BUTTON_HELP["Use mouseover"])
    dialog.whoButton = createButton(dialog, __m("Verify /who"), 84, 24, 490, -111, nil, BUTTON_HELP["Verify /who"])

    local verifiedPanel = CreateFrame("Frame", nil, dialog)
    verifiedPanel:SetPoint("TOPLEFT", dialog, "TOPLEFT", 18, -150)
    verifiedPanel:SetPoint("TOPRIGHT", dialog, "TOPRIGHT", -18, -150)
    verifiedPanel:SetHeight(132)
    setBackdrop(verifiedPanel, 0.42)
    dialog.verifiedPanel = verifiedPanel
    dialog.verifiedTitle = createText(verifiedPanel, __m("No character verified"), 14, "TOPLEFT", verifiedPanel, "TOPLEFT", 12, -12)
    dialog.verifiedDetails = createText(verifiedPanel,
        __m("Use target/mouseover, or enter an exact online character name and run /who verification."),
        nil, "TOPLEFT", verifiedPanel, "TOPLEFT", 12, -39)
    dialog.verifiedDetails:SetPoint("TOPRIGHT", verifiedPanel, "TOPRIGHT", -12, -39)
    dialog.verifiedDetails:SetTextColor(0.66, 0.72, 0.8)

    dialog.selectedGroup = createText(dialog, "", nil, "TOPLEFT", dialog, "TOPLEFT", 18, -298)
    dialog.selectedGroup:SetPoint("TOPRIGHT", dialog, "TOPRIGHT", -18, -298)
    dialog.selectedGroup:SetTextColor(0.72, 0.8, 0.9)

    dialog.addNewButton = createButton(dialog, __m("Add as new main"), 158, 25, 18, -326, nil, BUTTON_HELP["Add as new main"])
    dialog.addAltButton = createButton(dialog, __m("Add as selected alt"), 176, 25, 183, -326, nil, BUTTON_HELP["Add as selected alt"])
    dialog.addMainButton = createButton(dialog, __m("Add as selected main"), 190, 25, 366, -326, nil, BUTTON_HELP["Add as selected main"])
    dialog.cancelButton = createButton(dialog, __m("Cancel"), 92, 24, 482, -386, nil, BUTTON_HELP["Cancel"])
    dialog.status = createText(dialog, "", nil, "BOTTOMLEFT", dialog, "BOTTOMLEFT", 18, 21)
    dialog.status:SetPoint("BOTTOMRIGHT", dialog.cancelButton, "BOTTOMLEFT", -12, 0)
    dialog.status:SetTextColor(0.75, 0.78, 0.84)

    function dialog.RefreshActions()
        local verified = dialog.verified ~= nil and dialog.busy ~= true
        local selectedPerson = UI.selectedPersonId and Store.GetPerson(UI.selectedPersonId) or nil
        local selectedName = selectedPerson and Store.GetDisplayName(UI.selectedPersonId) or nil
        if selectedName and selectedName ~= "" then
            dialog.selectedGroup:SetText(__m("Selected person group: |cffffffff") .. selectedName
                .. __m("|r  -  choose Alt or Main to attach the verified character here."))
        else
            dialog.selectedGroup:SetText(__m("No person group selected. Only 'Add as new main' is available."))
        end
        setButtonEnabled(dialog.targetButton, not dialog.busy)
        setButtonEnabled(dialog.mouseoverButton, not dialog.busy)
        setButtonEnabled(dialog.whoButton, not dialog.busy)
        setButtonEnabled(dialog.addNewButton, verified)
        setButtonEnabled(dialog.addAltButton, verified and selectedPerson ~= nil)
        setButtonEnabled(dialog.addMainButton, verified and selectedPerson ~= nil)
    end

    function dialog.ClearVerification(message, isError)
        dialog.verified = nil
        dialog.verifiedUnit = nil
        dialog.verifiedTitle:SetText(__m("No character verified"))
        dialog.verifiedTitle:SetTextColor(0.82, 0.82, 0.82)
        dialog.verifiedDetails:SetText(__m("Use target/mouseover, or enter an exact online character name and run /who verification."))
        dialog.status:SetText(tostring(message or ""))
        dialog.status:SetTextColor(isError and 1 or 0.75, isError and 0.42 or 0.78, isError and 0.34 or 0.84)
        dialog.RefreshActions()
    end

    function dialog.SetVerified(metadata, message, unit)
        dialog.verified = Util.DeepCopy(metadata)
        dialog.verifiedUnit = unit
        dialog.suppressInput = true
        dialog.nameInput:SetText(tostring(metadata.name or ""))
        dialog.nameInput:SetCursorPosition(string.len(tostring(metadata.name or "")))
        dialog.suppressInput = false

        local guildText = metadata.guildName and metadata.guildName ~= "" and metadata.guildName or "not in a guild"
        local classText = metadata.class and metadata.class ~= "" and metadata.class or "Unknown class"
        local levelText = tonumber(metadata.level) and tonumber(metadata.level) > 0 and tostring(metadata.level) or "?"
        dialog.verifiedTitle:SetText(tostring(metadata.name or "?") .. __m(" - verified external character"))
        dialog.verifiedTitle:SetTextColor(0.45, 0.88, 0.58)
        dialog.verifiedDetails:SetText(
            __m("Realm: ") .. tostring(metadata.realm or GRM335.State.realm or "-")
            .. __m("   |   Level/class: ") .. levelText .. " " .. classText
            .. __m("\nCurrent guild: ") .. guildText
            .. (metadata.guildRankName and metadata.guildRankName ~= "" and (" (" .. metadata.guildRankName .. ")") or "")
            .. __m("\nVerified via ") .. tostring(metadata.verificationSource or "unknown")
            .. __m(" by ") .. tostring(metadata.verifiedBy or Util.PlayerName())
            .. __m(" at ") .. Util.FormatDate(metadata.verifiedAt, true)
        )
        dialog.status:SetText(tostring(message or "Character verified. Choose how to add it."))
        dialog.status:SetTextColor(0.55, 0.9, 0.62)
        dialog.RefreshActions()
    end

    local function verifyWho()
        if dialog.busy then return end
        local name = Util.Trim(dialog.nameInput:GetText())
        dialog.ClearVerification("", false)
        dialog.busy = true
        dialog.status:SetText(__m("Waiting for an exact /who result for ") .. tostring(name) .. "...")
        dialog.status:SetTextColor(0.82, 0.78, 0.45)
        dialog.RefreshActions()
        local started, err = External.BeginWhoVerification(name, function(success, metadata, message)
            dialog.busy = false
            if success and metadata then dialog.SetVerified(metadata, message or __m("Verified online by /who."), nil)
            else dialog.ClearVerification(message or __m("The exact /who verification failed."), true) end
        end)
        if not started then
            dialog.busy = false
            dialog.ClearVerification(tostring(err), true)
        end
    end
    dialog.whoButton:SetScript("OnClick", verifyWho)
    bindEnter(dialog.nameInput, verifyWho, false)

    dialog.nameInput:SetScript("OnTextChanged", function(self)
        if dialog.suppressInput then return end
        local verifiedName = dialog.verified and Util.NormalizeName(dialog.verified.name) or ""
        if verifiedName ~= "" and Util.NormalizeName(self:GetText()) ~= verifiedName then
            dialog.ClearVerification(__m("The typed name changed; verify the character again."), false)
        end
    end)

    local function addVerified(mode)
        if not requireEditPermission() then return end
        local metadata = dialog.verified
        if not metadata then GRM335.Error("verify a real external character first"); return end
        local targetPersonId = nil
        local makeMain = mode == "new" or mode == "main"
        if mode == "alt" or mode == "main" then
            targetPersonId = UI.selectedPersonId
            if not targetPersonId or not Store.GetPerson(targetPersonId) then
                GRM335.Error("select a person group first")
                return
            end
        end

        local key, personOrError = External.AddVerified(metadata, targetPersonId, makeMain)
        if not key then GRM335.Error(personOrError); return end

        UI.selectedCharacterKey = key
        UI.selectedPersonId = Store.GetPersonIdForCharacter(key) or personOrError
        local unit = dialog.verifiedUnit
        dialog:Hide()
        if unit and Profile and Profile.CaptureUnit and UnitExists and UnitExists(unit) then
            Util.After(0, function() Profile.CaptureUnit(unit, { manual = true }) end)
        end
        setStatus(tostring(metadata.name) .. __m(" added as a verified external ")
            .. (mode == "alt" and __m("alt") or __m("main")) .. __m(" and queued for officer synchronization"))
        UI.RefreshAll()
    end

    dialog.addNewButton:SetScript("OnClick", function() addVerified("new") end)
    dialog.addAltButton:SetScript("OnClick", function() addVerified("alt") end)
    dialog.addMainButton:SetScript("OnClick", function() addVerified("main") end)

    local function cancelDialog()
        if External and External.CancelWhoVerification then External.CancelWhoVerification("verification cancelled") end
        dialog.busy = false
        dialog.nameInput:ClearFocus()
        dialog:Hide()
    end
    dialog.grmCancel = cancelDialog
    dialog.cancelButton:SetScript("OnClick", cancelDialog)
    setEditCancel(dialog.nameInput, cancelDialog)

    dialog:SetScript("OnShow", function()
        dialog.busy = false
        dialog.suppressInput = true
        dialog.nameInput:SetText("")
        dialog.suppressInput = false
        dialog.ClearVerification("", false)
        dialog.RefreshActions()
        dialog.nameInput:SetFocus()
    end)
    dialog:SetScript("OnHide", function()
        dialog.nameInput:ClearFocus()
        if External and External.pendingWho then External.CancelWhoVerification("verification cancelled") end
        dialog.busy = false
        hideTooltip()
    end)
    dialog:Hide()
    UI.frames.externalDialog = dialog
    return dialog
end

openExternalDialog = function()
    if not requireEditPermission() then return end
    if not External then GRM335.Error("external-character module is unavailable"); return end
    local dialog = UI.frames.externalDialog or createExternalDialog()
    if UI.frames.characterMenu and UI.frames.characterMenu:IsShown() then UI.frames.characterMenu:Hide() end
    dialog:Show()
    if dialog.Raise then dialog:Raise() end
end

function UI.OpenExternalDialog()
    openExternalDialog()
end

local function createWarningDialog()
    local dialog = CreateFrame("Frame", "GRM335WarningDialog", UIParent)
    registerSpecialFrame("GRM335WarningDialog")
    local function cancelDialog()
        if dialog.category then dialog.category:ClearFocus() end
        if dialog.reason then dialog.reason:ClearFocus() end
        dialog:Hide()
    end
    dialog.grmCancel = cancelDialog
    dialog:SetSize(520, 330)
    dialog:SetPoint("CENTER", UIParent, "CENTER", 0, 30)
    dialog:SetFrameStrata("DIALOG")
    dialog:SetBackdrop(BACKDROP)
    dialog:SetBackdropColor(0.03, 0.04, 0.06, 1)
    dialog:EnableMouse(true)
    dialog.title = createText(dialog, __m("Add warning"), 15, "TOPLEFT", dialog, "TOPLEFT", 18, -18)
    createText(dialog, __m("Severity"), nil, "TOPLEFT", dialog, "TOPLEFT", 18, -58)
    dialog.severity = createButton(dialog, __m("Severity 1"), 120, 23, 90, -51, function(self)
        UI.warningSeverity = UI.warningSeverity % 3 + 1
        self:SetText(__m("Severity ") .. tostring(UI.warningSeverity))
    end, "Cycle warning severity: S1 informational, S2 significant, S3 serious.")
    createText(dialog, __m("Category"), nil, "TOPLEFT", dialog, "TOPLEFT", 230, -58)
    dialog.category = createEdit(dialog, 185, 23, 300, -51, false)
    createText(dialog, __m("Reason / incident details"), nil, "TOPLEFT", dialog, "TOPLEFT", 18, -96)
    dialog.reason = createEdit(dialog, 466, 145, 18, -112, true)
    dialog.reason:SetMaxLetters(2500)
    local function saveWarning()
        local operation, err
        if dialog.warningId then
            operation, err = Store.UpdateWarning(dialog.personId, dialog.warningId, {
                severity = UI.warningSeverity,
                category = dialog.category:GetText(),
                reason = dialog.reason:GetText(),
            })
        else
            operation, err = Store.AddWarning(dialog.personId, UI.warningSeverity, dialog.category:GetText(), dialog.reason:GetText())
        end
        if operation then
            dialog:Hide()
            setStatus(__m("Warning saved and synchronized"))
            UI.RefreshAll()
        else
            GRM335.Error(err)
        end
    end
    createButton(dialog, __m("Save"), 90, 23, 296, -284, saveWarning)
    bindEnter(dialog.category, function() dialog.reason:SetFocus() end, false)
    bindEnter(dialog.reason, saveWarning, true)
    createButton(dialog, __m("Cancel"), 90, 23, 394, -284, cancelDialog)
    dialog:Hide()
    UI.frames.warningDialog = dialog
end

local function createResolveDialog()
    local dialog = CreateFrame("Frame", "GRM335ResolveDialog", UIParent)
    registerSpecialFrame("GRM335ResolveDialog")
    local function cancelDialog()
        if dialog.reason then dialog.reason:ClearFocus() end
        dialog:Hide()
    end
    dialog.grmCancel = cancelDialog
    dialog:SetSize(480, 245)
    dialog:SetPoint("CENTER", UIParent, "CENTER", 0, 30)
    dialog:SetFrameStrata("DIALOG")
    dialog:SetBackdrop(BACKDROP)
    dialog:SetBackdropColor(0.03, 0.04, 0.06, 1)
    dialog:EnableMouse(true)
    createText(dialog, __m("Resolve warning"), 15, "TOPLEFT", dialog, "TOPLEFT", 18, -18)
    createText(dialog, __m("Resolution note"), nil, "TOPLEFT", dialog, "TOPLEFT", 18, -54)
    dialog.reason = createEdit(dialog, 426, 105, 18, -72, true)
    local function submitResolution()
        local operation, err = Store.ResolveWarning(dialog.personId, dialog.warningId, dialog.reason:GetText())
        if operation then
            dialog:Hide()
            setStatus(__m("Warning resolved"))
            UI.RefreshAll()
        else
            GRM335.Error(err)
        end
    end
    createButton(dialog, __m("Resolve"), 90, 23, 256, -201, submitResolution)
    bindEnter(dialog.reason, submitResolution, true)
    createButton(dialog, __m("Cancel"), 90, 23, 354, -201, cancelDialog)
    dialog:Hide()
    UI.frames.resolveDialog = dialog
end

local function isVisibleTab(name)
    return UI.frames.main and UI.frames.main:IsShown() and UI.currentTab == name
end

setButtonEnabled = function(button, enabled)
    if not button then return end
    if enabled then button:Enable() else button:Disable() end
end

local function visibleVirtualRows(panel, pitch, reserved, maximum)
    local height = panel and tonumber(panel:GetHeight()) or 0
    local count = height > 0 and math.floor((height - (tonumber(reserved) or 0)) / pitch) or maximum
    return Util.Clamp(count, 1, math.max(1, maximum))
end

local function setCharacterActionState(details, selectedCharacter, suggestion)
    local hasPerson = details ~= nil
    local hasCharacter = hasPerson and selectedCharacter ~= nil
    local canEdit = Roster.CanEdit()
    setButtonEnabled(UI.frames.setMainButton, canEdit and hasCharacter and selectedCharacter ~= details.mainKey)
    setButtonEnabled(UI.frames.linkButton, canEdit and hasCharacter)
    setButtonEnabled(UI.frames.unlinkButton, canEdit and hasCharacter and #details.characters > 1 and selectedCharacter ~= details.mainKey)
    setButtonEnabled(UI.frames.whisperButton, hasCharacter)
    setButtonEnabled(UI.frames.characterActionsButton, hasCharacter)
    setButtonEnabled(UI.frames.addExternalButton, canEdit and External ~= nil)
    local selectedRecord = hasCharacter and Roster.GetRecord(selectedCharacter) or nil
    setButtonEnabled(UI.frames.professionLinkButton, selectedRecord and selectedRecord.status == "member" and selectedRecord.online == true)
    setButtonEnabled(UI.frames.applyDetectedButton,
        canEdit and hasCharacter and suggestion ~= nil and suggestion.resolved == true
        and Store.GetPersonIdForCharacter(selectedCharacter) ~= Store.GetPersonIdForCharacter(suggestion.mainKey))
    local summary = Roster.GetSuggestionSummary()
    setButtonEnabled(UI.frames.applyAllButton, canEdit and summary.autoApplicable > 0)
    if UI.frames.applyAllButton then UI.frames.applyAllButton:SetText(__m("Apply safe (") .. tostring(summary.autoApplicable) .. ")") end
end

local function clearRosterDetails()
    if UI.frames.personTitle then UI.frames.personTitle:SetText(__m("Select a person")) end
    if UI.frames.personMeta then UI.frames.personMeta:SetText("") end
    for index = 1, #UI.characterRows do UI.characterRows[index].data = nil; UI.characterRows[index]:Hide() end
    for index = 1, #UI.tagRows do UI.tagRows[index].tag = nil; UI.tagRows[index]:Hide() end
    for index = 1, #UI.warningRows do UI.warningRows[index].data = nil; UI.warningRows[index]:Hide() end
    updateVirtualScrollBar(UI.frames.characterScrollBar, 0, 0)
    updateVirtualScrollBar(UI.frames.tagScrollBar, 0, 0)
    updateVirtualScrollBar(UI.frames.warningScrollBar, 0, 0)
    if UI.frames.personNote and not UI.frames.personNote:HasFocus() then UI.frames.personNote:SetText("") end
    if UI.frames.tagSummary then UI.frames.tagSummary:SetText("") end
    if UI.frames.characterSuggestionSummary then UI.frames.characterSuggestionSummary:SetText("") end
    if UI.frames.warningSummary then UI.frames.warningSummary:SetText("") end
    if UI.frames.warningDetailTitle then UI.frames.warningDetailTitle:SetText(__m("Select a warning")) end
    if UI.frames.warningDetailMeta then UI.frames.warningDetailMeta:SetText("") end
    if UI.frames.warningDetailScroll then UI.frames.warningDetailScroll:SetGRMText("") end
    if UI.frames.profileIntegration then UI.frames.profileIntegration:SetText("") end
    if UI.frames.profileSelected then UI.frames.profileSelected:SetText(__m("Select a character")) end
    if UI.frames.profileMeta then UI.frames.profileMeta:SetText("") end
    if UI.frames.profilePublicCurrent then UI.frames.profilePublicCurrent:SetText("") end
    if UI.frames.profilePublicPreview then UI.frames.profilePublicPreview:SetText("") end
    if UI.frames.profileOfficerCurrent then UI.frames.profileOfficerCurrent:SetText("") end
    if UI.frames.profileOfficerPreview then UI.frames.profileOfficerPreview:SetText("") end
    if UI.frames.profileGearScoreInput and not UI.frames.profileGearScoreInput:HasFocus() then
        UI.frames.profileGearScoreInput:SetText("")
    end
    if UI.frames.profileOffGearScoreInput and not UI.frames.profileOffGearScoreInput:HasFocus() then
        UI.frames.profileOffGearScoreInput:SetText("")
    end
    if UI.frames.profileSpecDropdown then UI.frames.profileSpecDropdown:SetGRMValue("", "Unknown") end
    if UI.frames.profileOffSpecDropdown then UI.frames.profileOffSpecDropdown:SetGRMValue("", "Unknown") end
    if UI.frames.profileProfession1Dropdown then UI.frames.profileProfession1Dropdown:SetGRMValue("", "Unknown") end
    if UI.frames.profileProfession2Dropdown then UI.frames.profileProfession2Dropdown:SetGRMValue("", "Unknown") end
    if UI.frames.profileArmoryUrl and not UI.frames.profileArmoryUrl:HasFocus() then UI.frames.profileArmoryUrl:SetText("") end
    setCharacterActionState(nil, nil, nil)
    setButtonEnabled(UI.frames.tagAddButton, false)
    setButtonEnabled(UI.frames.tagRemoveButton, false)
    setButtonEnabled(UI.frames.tagClearButton, false)
    setButtonEnabled(UI.frames.warningAddButton, false)
    setButtonEnabled(UI.frames.warningEditButton, false)
    setButtonEnabled(UI.frames.warningResolveButton, false)
    setButtonEnabled(UI.frames.warningDeleteButton, false)
    setButtonEnabled(UI.frames.warningHistoryButton, false)
    setButtonEnabled(UI.frames.profileSaveGearScore, false)
    setButtonEnabled(UI.frames.profileClearGearScore, false)
    setButtonEnabled(UI.frames.profileSaveOffGearScore, false)
    setButtonEnabled(UI.frames.profileClearOffGearScore, false)
    setButtonEnabled(UI.frames.profileSpecDropdown, false)
    setButtonEnabled(UI.frames.profileOffSpecDropdown, false)
    setButtonEnabled(UI.frames.profileProfession1Dropdown, false)
    setButtonEnabled(UI.frames.profileProfession2Dropdown, false)
    setButtonEnabled(UI.frames.profileArmorySelect, false)
    setButtonEnabled(UI.frames.profileArmoryPrint, false)
    setButtonEnabled(UI.frames.profileWritePublic, false)
    setButtonEnabled(UI.frames.profileWriteAlt, false)
    setButtonEnabled(UI.frames.profileWriteAllAlts, false)
    setButtonEnabled(UI.frames.addExternalButton, Roster.CanEdit() and External ~= nil)
end

function UI.RefreshRoster()
    if not isVisibleTab("ROSTER") or not UI.frames.search then
        UI.dirtyTabs.ROSTER = true
        UI.metrics.hiddenRefreshesSkipped = (tonumber(UI.metrics.hiddenRefreshesSkipped) or 0) + 1
        return
    end
    local refreshStartedAt = GetTime and GetTime() or 0
    UI.metrics.rosterRefreshes = (tonumber(UI.metrics.rosterRefreshes) or 0) + 1
    UI.dirtyTabs.ROSTER = false
    if UI.frames.includeFormer then UI.frames.includeFormer:Refresh() end
    if UI.frames.searchClear then
        if Util.Trim(UI.frames.search:GetText()) ~= "" then UI.frames.searchClear:Enable() else UI.frames.searchClear:Disable() end
    end

    local includeFormer = Store.GetSettings().includeFormer
    local query = UI.frames.search:GetText() or ""
    local filterContext = getRosterFilterContext()
    filterContext.deferProfileScores = true
    local groups = Store.GetPersonRows(query, includeFormer, UI.rosterSortKey, UI.rosterSortAscending, filterContext)
    if UI.frames.rosterMembershipFilter then
        UI.frames.rosterMembershipFilter:SetGRMValue(UI.rosterMembershipFilter,
            filterLabel(ROSTER_MEMBERSHIP_FILTERS, UI.rosterMembershipFilter))
    end
    if UI.frames.rosterPresenceFilter then
        UI.frames.rosterPresenceFilter:SetGRMValue(UI.rosterPresenceFilter,
            filterLabel(ROSTER_PRESENCE_FILTERS, UI.rosterPresenceFilter))
    end
    if UI.frames.rosterActivityFilter then
        UI.frames.rosterActivityFilter:SetGRMValue(UI.rosterActivityFilter,
            filterLabel(ROSTER_ACTIVITY_FILTERS, UI.rosterActivityFilter))
    end
    if UI.frames.rosterFilterSummary then
        local groupState = Roster.GetGroupMembership and Roster.GetGroupMembership() or { mode = "solo" }
        UI.frames.rosterFilterSummary:SetText(__m("Scope: ")
            .. filterLabel(ROSTER_MEMBERSHIP_FILTERS, UI.rosterMembershipFilter) .. " / "
            .. filterLabel(ROSTER_PRESENCE_FILTERS, UI.rosterPresenceFilter) .. " / "
            .. filterLabel(ROSTER_ACTIVITY_FILTERS, UI.rosterActivityFilter)
            .. __m("   |   Current group: ") .. tostring(groupState.mode or "solo"))
    end
    local displayRows, totalCharacters = flattenRosterGroups(groups)
    UI.visibleRosterRows = getVisibleRosterRowCount()
    local maximumOffset = math.max(0, #displayRows - UI.visibleRosterRows)

    local anchor = UI.pendingRosterAnchor
    UI.pendingRosterAnchor = nil
    if anchor and anchor.characterKey then
        local anchorIndex = nil
        for index = 1, #displayRows do
            if displayRows[index].characterKey == anchor.characterKey then
                anchorIndex = index
                break
            end
        end
        if anchorIndex then
            UI.rosterOffset = anchorIndex - (tonumber(anchor.screenRow) or 1)
        else
            UI.rosterOffset = tonumber(anchor.fallbackOffset) or UI.rosterOffset
        end
    end
    UI.rosterOffset = Util.Clamp(UI.rosterOffset, 0, maximumOffset)
    updateVirtualScrollBar(UI.frames.rosterScrollBar, UI.rosterOffset, maximumOffset)
    updateRosterSortHeaders()

    local selectedGroup
    for index = 1, #groups do
        if groups[index].id == UI.selectedPersonId then selectedGroup = groups[index]; break end
    end
    if not selectedGroup then
        selectedGroup = groups[1]
        UI.selectedPersonId = groups[1] and groups[1].id or nil
        UI.selectedCharacterKey = groups[1] and groups[1].mainKey or nil
        UI.selectedWarningId = nil
        UI.selectedTag = nil
        UI.characterOffset = 0
        UI.warningOffset = 0
        UI.tagOffset = 0
    end

    for index = 1, #UI.rosterRows do
        local row = UI.rosterRows[index]
        local data = index <= UI.visibleRosterRows and displayRows[UI.rosterOffset + index] or nil
        row.data = data
        if data then
            row:Show()
            local record = data.record
            -- The default roster needs expensive dual-build presentation only
            -- for visible characters. Score sorting/search still builds all
            -- required scores in Store before selecting the viewport.
            if Util.Trim(query) == "" and UI.rosterSortKey ~= "gs" then
                local profileApi = GRM335.RosterProfiles or GRM335.Profile
                local score, source = profileApi.GetRosterGearScore(data.characterKey, nil, true)
                data.gearScore = tonumber(score) or 0
                data.gearScoreText = data.gearScore > 0 and profileApi.FormatGearScore(data.gearScore) or ""
                data.gearScoreSource = source or ""
                if data.isMain then data.group.mainGearScore = data.gearScore; data.group.mainGearScoreText = data.gearScoreText end
            end
            row.role:SetText(data.isMain and "M" or "A")
            if data.isMain then
                row.role:SetTextColor(1, 0.82, 0.25)
                row.groupBackground:SetAlpha(0.34)
                row.separator:SetAlpha(data.groupIndex > 1 and 0.65 or 0)
                row.name:ClearAllPoints()
                row.name:SetPoint("LEFT", row, "LEFT", 36, 0)
                row.name:SetWidth(125)
                if (tonumber(data.groupSize) or 0) > 1 and not data.forceExpanded then
                    row.collapse:Show()
                    row.collapse.text:SetText(data.collapsed and "+" or "-")
                else
                    -- Party/Raid filters deliberately force the complete person
                    -- group open so a raid leader can see every swap option.
                    row.collapse:Hide()
                end
            else
                row.role:SetTextColor(0.48, 0.7, 0.88)
                row.groupBackground:SetAlpha(0.10)
                row.separator:SetAlpha(0)
                row.collapse:Hide()
                row.name:ClearAllPoints()
                row.name:SetPoint("LEFT", row, "LEFT", 46, 0)
                row.name:SetWidth(115)
            end

            local displayName = record and record.name or characterDisplay(data.characterKey)
            row.name:SetText(nameWithLevel(displayName, record))
            local red, green, blue = Util.ClassColor(record and record.classFile)
            if record and record.status == "external" then
                row.name:SetTextColor(0.62, 0.8, 0.95)
                row.rank:SetText(__m("External"))
            else
                row.name:SetTextColor(red, green, blue)
                row.rank:SetText(record and record.rankName ~= "" and record.rankName
                    or (record and record.status == "former" and __m("Former") or __m("Unknown")))
            end
            row.gearScore:SetText(data.gearScoreText ~= "" and data.gearScoreText or "-")
            if data.gearScore > 0 then row.gearScore:SetTextColor(0.48, 0.82, 1)
            else row.gearScore:SetTextColor(0.46, 0.5, 0.54) end

            local group = data.group
            if data.isMain then
                row.tags:SetText(group.tagsText ~= "" and group.tagsText or "-")
                if group.activeWarnings > 0 then
                    row.warnings:SetText(tostring(group.activeWarnings) .. "/" .. tostring(group.totalWarnings))
                    row.warnings:SetTextColor(warningColor(group.maxSeverity))
                elseif group.totalWarnings > 0 then
                    row.warnings:SetText("0/" .. tostring(group.totalWarnings))
                    row.warnings:SetTextColor(0.48, 0.7, 0.52)
                else
                    row.warnings:SetText("-")
                    row.warnings:SetTextColor(0.5, 0.55, 0.58)
                end
            else
                row.tags:SetText("")
                row.warnings:SetText("")
            end
            if data.isMain and group then
                if group.activityState == "inactive" then row.lastOnline:SetText(__m("Inactive"))
                elseif group.activityState == "unknown" then row.lastOnline:SetText(__m("Unknown"))
                else row.lastOnline:SetText(Roster.GetLastOnlineCompactText(group.activityRoster)) end
            else
                row.lastOnline:SetText(Roster.GetLastOnlineCompactText(record))
            end
            if group and group.inactive then row.lastOnline:SetTextColor(1, 0.45, 0.28)
            elseif data.isMain and group and group.activityState == "active" and group.activityRoster and group.activityRoster.online then row.lastOnline:SetTextColor(0.35, 0.95, 0.45)
            elseif record and record.online then row.lastOnline:SetTextColor(0.35, 0.95, 0.45)
            else row.lastOnline:SetTextColor(0.62, 0.65, 0.7) end
            row.highlight:SetAlpha(UI.selectedCharacterKey == data.characterKey and 0.42 or 0)
        else
            row.collapse:Hide()
            row:Hide()
        end
    end

    if UI.frames.rosterCount then
        local collapsedCount = math.max(0, totalCharacters - #displayRows)
        UI.frames.rosterCount:SetText(tostring(#groups) .. __m(" people / ") .. tostring(totalCharacters) .. __m(" characters")
            .. (collapsedCount > 0 and (" | " .. tostring(collapsedCount) .. __m(" hidden in collapsed groups")) or "")
            .. ((UI.rosterMembershipFilter ~= "all" or UI.rosterPresenceFilter ~= "any" or UI.rosterActivityFilter ~= "any") and __m(" | filtered") or ""))
    end
    if UI.frames.rosterPage then
        local first = #displayRows == 0 and 0 or UI.rosterOffset + 1
        local last = math.min(#displayRows, UI.rosterOffset + UI.visibleRosterRows)
        UI.frames.rosterPage:SetText(tostring(first) .. "-" .. tostring(last) .. __m(" of ") .. tostring(#displayRows))
    end

    local details = selectedGroup and Roster.GetPersonDetails(selectedGroup.id, selectedGroup) or nil
    if not details then
        clearRosterDetails()
        local finished = GetTime and GetTime() or refreshStartedAt
        UI.metrics.lastRosterRefreshMs = math.max(0, (finished - refreshStartedAt) * 1000)
        return
    end

    local activeWarnings, highestSeverity = Store.GetActiveWarningSummary(details.id)
    local externalCount = 0
    for index = 1, #details.characters do
        if details.characters[index].record and details.characters[index].record.status == "external" then
            externalCount = externalCount + 1
        end
    end
    UI.frames.personTitle:SetText(details.displayName)
    UI.frames.personMeta:SetText(
        __m("Main: ") .. characterDisplay(details.mainKey)
        .. "   |   " .. tostring(#details.characters) .. __m(" character(s)")
        .. (externalCount > 0 and (" / " .. tostring(externalCount) .. __m(" external")) or "")
        .. "   |   " .. tostring(#details.tags) .. __m(" tag(s)")
        .. "   |   " .. tostring(activeWarnings) .. __m(" active warning(s)")
        .. (highestSeverity > 0 and (__m(" (highest S") .. tostring(highestSeverity) .. ")") or "")
    )

    local characterExists = false
    local selectedSuggestion = nil
    for index = 1, #details.characters do
        local character = details.characters[index]
        if character.key == UI.selectedCharacterKey then
            characterExists = true
            selectedSuggestion = character.suggestion
            break
        end
    end
    if not characterExists then
        UI.selectedCharacterKey = details.mainKey or (details.characters[1] and details.characters[1].key)
        for index = 1, #details.characters do
            if details.characters[index].key == UI.selectedCharacterKey then selectedSuggestion = details.characters[index].suggestion; break end
        end
    end
    setCharacterActionState(details, UI.selectedCharacterKey, selectedSuggestion)

    if UI.detailTab == "CHARACTERS" then
        local visibleCount = visibleVirtualRows(UI.frames.characterListPanel, 56, 10, #UI.characterRows)
        local maxOffset = math.max(0, #details.characters - visibleCount)
        UI.characterOffset = Util.Clamp(UI.characterOffset, 0, maxOffset)
        updateVirtualScrollBar(UI.frames.characterScrollBar, UI.characterOffset, maxOffset)
        local canViewOfficerNotes = Roster.CanViewOfficerNotes()
        for index = 1, #UI.characterRows do
            local row = UI.characterRows[index]
            local data = index <= visibleCount and details.characters[UI.characterOffset + index] or nil
            row.data = data
            if data then
                row:Show()
                row.main:SetText(data.isMain and "M" or "")
                row.main:SetTextColor(1, 0.83, 0.25)
                local record = data.record
                local displayName = record and record.name or characterDisplay(data.key)
                row.name:SetText(nameWithLevel(displayName, record) .. (record and record.status == "external" and __m(" [EXT]") or ""))
                local red, green, blue = Util.ClassColor(record and record.classFile)
                if record and record.status == "external" then row.name:SetTextColor(0.62, 0.8, 0.95)
                else row.name:SetTextColor(red, green, blue) end
                row.profile:SetText(Profile and Profile.GetProfileText and Profile.GetProfileText(data.key) or "")
                if record then
                    row.class:SetText((record.class ~= "" and record.class or __m("Unknown")) .. __m("  L") .. tostring(record.level or "?"))
                    row.rank:SetText(record.status == "external" and __m("External") or (record.rankName ~= "" and record.rankName or __m("Unknown rank")))
                    row.activity:SetText(Roster.GetLastOnlineText(record))
                    row.publicNote:SetText(record.publicNote ~= "" and record.publicNote or "-")
                    if record.officerNote ~= "" then
                        row.officerNote:SetText(record.officerNote)
                        row.officerNote:SetTextColor(0.92, 0.82, 0.62)
                    elseif canViewOfficerNotes then
                        row.officerNote:SetText("-")
                        row.officerNote:SetTextColor(0.72, 0.72, 0.72)
                    else
                        row.officerNote:SetText(__m("<not available with this guild rank>"))
                        row.officerNote:SetTextColor(0.55, 0.55, 0.55)
                    end
                else
                    row.class:SetText(__m("No roster data"))
                    row.rank:SetText("")
                    row.activity:SetText(__m("Former / unknown"))
                    row.publicNote:SetText("-")
                    row.officerNote:SetText("-")
                end
                local suggestion = data.suggestion
                if suggestion then
                    if suggestion.resolved then
                        row.suggestion:SetText("-> " .. tostring(suggestion.mainName) .. "  " .. tostring(suggestion.confidence) .. "%")
                        row.suggestion:SetTextColor(suggestion.conflict and 1 or 0.45, suggestion.conflict and 0.45 or 0.9, 0.25)
                    else
                        row.suggestion:SetText(__m("Unresolved: ") .. tostring(suggestion.mainName))
                        row.suggestion:SetTextColor(1, 0.55, 0.2)
                    end
                else
                    row.suggestion:SetText("")
                end
                row.highlight:SetAlpha(UI.selectedCharacterKey == data.key and 0.42 or 0)
            else
                row:Hide()
            end
        end

        local summary = Roster.GetSuggestionSummary()
        local first = #details.characters == 0 and 0 or UI.characterOffset + 1
        local last = math.min(#details.characters, UI.characterOffset + visibleCount)
        local summaryText = "Characters " .. tostring(first) .. "-" .. tostring(last) .. " of " .. tostring(#details.characters)
            .. "   |   note links: " .. tostring(summary.resolved) .. " resolvable / " .. tostring(summary.unresolved) .. " unresolved"
        if selectedSuggestion then
            summaryText = summaryText .. "   |   selected -> " .. tostring(selectedSuggestion.mainName)
                .. " (" .. tostring(selectedSuggestion.source) .. ", " .. tostring(selectedSuggestion.confidence) .. "%)"
            if selectedSuggestion.conflict then summaryText = summaryText .. " |cffff5050conflict|r" end
        end
        UI.frames.characterSuggestionSummary:SetText(summaryText)

    elseif UI.detailTab == "PROFILE" then
        if UI.frames.personNoteScroll and UI.frames.personNoteScroll.ResizeGRM then UI.frames.personNoteScroll:ResizeGRM() end
        if not UI.frames.personNote:HasFocus() then UI.frames.personNote:SetText(details.note or "") end

        local selectedTagExists = false
        for index = 1, #details.tags do if details.tags[index] == UI.selectedTag then selectedTagExists = true; break end end
        if not selectedTagExists then UI.selectedTag = nil end
        local visibleCount = visibleVirtualRows(UI.frames.tagListPanel, 27, 10, #UI.tagRows)
        local maxOffset = math.max(0, #details.tags - visibleCount)
        UI.tagOffset = Util.Clamp(UI.tagOffset, 0, maxOffset)
        updateVirtualScrollBar(UI.frames.tagScrollBar, UI.tagOffset, maxOffset)
        for index = 1, #UI.tagRows do
            local row = UI.tagRows[index]
            local tag = index <= visibleCount and details.tags[UI.tagOffset + index] or nil
            row.tag = tag
            if tag then
                row:Show()
                row.mark:SetText(UI.selectedTag == tag and ">" or "")
                row.label:SetText(tag)
                row.highlight:SetAlpha(UI.selectedTag == tag and 0.35 or 0)
            else
                row.mark:SetText("")
                row.label:SetText("")
                row.highlight:SetAlpha(0)
                row:Hide()
            end
        end
        local first = #details.tags == 0 and 0 or UI.tagOffset + 1
        local last = math.min(#details.tags, UI.tagOffset + visibleCount)
        local tagText = tostring(#details.tags) .. " synchronized tag(s)"
        if #details.tags > 0 then tagText = tagText .. " | showing " .. tostring(first) .. "-" .. tostring(last) end
        if UI.selectedTag then tagText = tagText .. " | selected: " .. UI.selectedTag end
        UI.frames.tagSummary:SetText(tagText)
        local canEdit = GRM335.Permissions.Can("EditTags")
        setButtonEnabled(UI.frames.tagAddButton, canEdit and UI.selectedPersonId ~= nil)
        setButtonEnabled(UI.frames.tagRemoveButton, canEdit and UI.selectedPersonId ~= nil and UI.selectedTag ~= nil)
        setButtonEnabled(UI.frames.tagClearButton, canEdit and UI.selectedPersonId ~= nil and #details.tags > 0)

    elseif UI.detailTab == "WARNINGS" then
        if UI.frames.showResolvedWarnings then UI.frames.showResolvedWarnings:Refresh() end
        local warnings = {}
        for index = 1, #details.warnings do
            local warning = details.warnings[index]
            if UI.showResolvedWarnings or warning.status ~= "resolved" then warnings[#warnings + 1] = warning end
        end
        local selectedFound = false
        for index = 1, #warnings do if warnings[index].id == UI.selectedWarningId then selectedFound = true; break end end
        if not selectedFound then UI.selectedWarningId = warnings[1] and warnings[1].id or nil end

        local visibleCount = visibleVirtualRows(UI.frames.warningListPanel, 49, 39, #UI.warningRows)
        local maxOffset = math.max(0, #warnings - visibleCount)
        UI.warningOffset = Util.Clamp(UI.warningOffset, 0, maxOffset)
        updateVirtualScrollBar(UI.frames.warningScrollBar, UI.warningOffset, maxOffset)
        local selected = nil
        for index = 1, #UI.warningRows do
            local row = UI.warningRows[index]
            local warning = index <= visibleCount and warnings[UI.warningOffset + index] or nil
            row.data = warning
            if warning then
                row:Show()
                row.severity:SetText("S" .. tostring(warning.severity or 1))
                row.severity:SetTextColor(warningColor(warning.severity))
                row.category:SetText(tostring(warning.category or "General"))
                if warning.status == "resolved" then
                    row.status:SetText(__m("RESOLVED | ") .. Util.FormatDate(warning.resolvedAt, false))
                    row.status:SetTextColor(0.48, 0.72, 0.52)
                    row.reason:SetTextColor(0.58, 0.62, 0.6)
                else
                    row.status:SetText(__m("ACTIVE | ") .. Util.FormatDate(warning.createdAt, false))
                    row.status:SetTextColor(warningColor(warning.severity))
                    row.reason:SetTextColor(0.92, 0.92, 0.92)
                end
                row.reason:SetText(tostring(warning.reason or ""))
                if UI.selectedWarningId == warning.id then row.highlight:SetAlpha(0.42); selected = warning
                else row.highlight:SetAlpha(0) end
            else
                row:Hide()
            end
        end
        if not selected and UI.selectedWarningId then
            for index = 1, #warnings do if warnings[index].id == UI.selectedWarningId then selected = warnings[index]; break end end
        end
        local totalWarnings = #details.warnings
        local first = #warnings == 0 and 0 or UI.warningOffset + 1
        local last = math.min(#warnings, UI.warningOffset + visibleCount)
        UI.frames.warningSummary:SetText(tostring(activeWarnings) .. __m(" active / ") .. tostring(totalWarnings)
            .. __m(" total | ") .. tostring(first) .. "-" .. tostring(last) .. __m(" of ") .. tostring(#warnings))

        if selected then
            UI.frames.warningDetailTitle:SetText("S" .. tostring(selected.severity or 1) .. " | " .. tostring(selected.category or "General"))
            UI.frames.warningDetailTitle:SetTextColor(warningColor(selected.severity))
            UI.frames.warningDetailMeta:SetText(
                __m("ID: ") .. tostring(selected.id) .. "\n"
                .. __m("Created ") .. Util.FormatDate(selected.createdAt, true) .. __m(" by ") .. tostring(selected.createdBy or "-") .. "\n"
                .. __m("Last changed ") .. Util.FormatDate(selected.modifiedAt, true) .. __m(" by ") .. tostring(selected.modifiedBy or "-")
            )
            local body = "Reason / incident\n" .. tostring(selected.reason or "")
            if selected.status == "resolved" then
                body = body .. "\n\nResolution\n" .. tostring(selected.resolution or "")
                    .. "\n\nResolved " .. Util.FormatDate(selected.resolvedAt, true)
                    .. " by " .. tostring(selected.resolvedBy or "-")
                UI.frames.warningResolveButton:SetText(__m("Reopen"))
            else
                body = body .. "\n\nStatus\nActive warning. Use Resolve to record an outcome without deleting history."
                UI.frames.warningResolveButton:SetText(__m("Resolve"))
            end
            UI.frames.warningDetailScroll:SetGRMText(body, true)
        else
            UI.frames.warningDetailTitle:SetText(__m("No warning selected"))
            UI.frames.warningDetailTitle:SetTextColor(0.82, 0.82, 0.82)
            UI.frames.warningDetailMeta:SetText("")
            UI.frames.warningDetailScroll:SetGRMText("No warnings match the current filter.")
            UI.frames.warningResolveButton:SetText(__m("Resolve"))
        end
        local canEdit = GRM335.Permissions.Can("ManageWarnings")
        setButtonEnabled(UI.frames.warningAddButton, canEdit and UI.selectedPersonId ~= nil)
        setButtonEnabled(UI.frames.warningEditButton, canEdit and selected ~= nil)
        setButtonEnabled(UI.frames.warningResolveButton, canEdit and selected ~= nil)
        setButtonEnabled(UI.frames.warningDeleteButton, canEdit and selected ~= nil)
        setButtonEnabled(UI.frames.warningHistoryButton, selected ~= nil)

    elseif UI.detailTab == "AUTOMATION" then
        local integration = Profile and Profile.GetIntegrationStatus and Profile.GetIntegrationStatus() or {}
        local profile = UI.selectedCharacterKey and Profile and Profile.GetDetails
            and Profile.GetDetails(UI.selectedCharacterKey) or nil
        local selectedRecord = UI.selectedCharacterKey and Roster.GetRecord(UI.selectedCharacterKey) or nil

        UI.frames.profileIntegration:SetText(
            __m("GearLens: ") .. (integration.gearLens and __m("|cff62d96bdetected|r") or __m("|cffff6655not detected|r"))
            .. __m(" / InspectData: ") .. (integration.inspectData and __m("|cff62d96bdetected|r") or __m("|cffff6655not detected|r"))
            .. __m("   |   DataStore_Crafts: ") .. (integration.dataStoreCrafts and __m("|cff62d96bdetected|r") or __m("|cffaaaaaanot detected|r"))
            .. __m("\nNote rights: Guild ") .. (integration.canEditPublicNote and __m("|cff62d96byes|r") or __m("|cffff6655no|r"))
            .. __m(" / Officer ") .. (integration.canEditOfficerNote and __m("|cff62d96byes|r") or __m("|cffff6655no|r"))
        )

        if profile and selectedRecord then
            local compact = Profile.GetProfileText(UI.selectedCharacterKey)
            local professions = Profile.GetProfessionText(UI.selectedCharacterKey)
            UI.frames.profileSelected:SetText(selectedRecord.name
                .. (selectedRecord.status == "external" and __m("   |cff78aee8[EXTERNAL - NOT IN GUILD]|r") or "")
                .. (compact ~= "" and ("   |   " .. compact) or __m("   |   no profile components captured")))
            local observed
            if profile.capturedAt and profile.capturedAt > 0 then
                observed = Util.FormatDuration(profile.age or 0) .. " ago via " .. tostring(profile.source ~= "" and profile.source or "unknown")
                if profile.stale then observed = observed .. " |cffffaa33(stale)|r" end
            else observed = "No unit observation yet" end
            if profile.observationStatus~="" then observed=profile.observationStatus end
            local activeBuild = tonumber(profile.activeTalentGroup) == 2 and "Build 2" or "Build 1"
            UI.frames.profileMeta:SetText(
                __m("Build 1 ilvl: ") .. tostring(profile.averageItemLevel and profile.averageItemLevel > 0 and profile.averageItemLevel or "-")
                .. __m("   |   Build 2 ilvl: ") .. tostring(profile.offAverageItemLevel and profile.offAverageItemLevel > 0 and profile.offAverageItemLevel or "-")
                .. __m("   |   Professions: ") .. (professions ~= "" and professions or __m("unknown"))
                .. __m("\nBuild 1 GS: ") .. tostring(profile.gearScoreSource and profile.gearScoreSource ~= ""
                    and profile.gearScoreSource or "unknown")
                .. __m("   |   Build 2 GS: ") .. tostring(profile.offGearScoreSource and profile.offGearScoreSource ~= ""
                    and profile.offGearScoreSource or "unknown") .. __m("   |   Active: ") .. activeBuild
                .. "   |   " .. observed)
            if not UI.frames.profileGearScoreInput:HasFocus() then
                UI.frames.profileGearScoreInput:SetText((tonumber(profile.manualGearScore) or 0) > 0 and tostring(profile.manualGearScore) or "")
            end
            if UI.frames.profileOffGearScoreInput and not UI.frames.profileOffGearScoreInput:HasFocus() then
                UI.frames.profileOffGearScoreInput:SetText((tonumber(profile.manualOffGearScore) or 0) > 0
                    and tostring(profile.manualOffGearScore) or "")
            end
            if UI.frames.profileSpecDropdown then
                local source = tostring(profile.specSource or "")
                local manualWins = string.find(source, "Manual", 1, true) ~= nil
                UI.frames.profileSpecDropdown:SetGRMValue(manualWins and (profile.manualSpec or "") or "",
                    profile.spec ~= "" and profile.spec or "Unknown")
            end
            if UI.frames.profileOffSpecDropdown then
                local source = tostring(profile.offSpecSource or "")
                local manualWins = string.find(source, "Manual", 1, true) ~= nil
                UI.frames.profileOffSpecDropdown:SetGRMValue(manualWins and (profile.manualOffSpec or "") or "",
                    profile.offSpec ~= "" and profile.offSpec or "Unknown")
            end
            if UI.frames.profileProfession1Dropdown then
                local source1 = tostring(profile.profession1Source or "")
                local source2 = tostring(profile.profession2Source or "")
                local manual1Wins = string.find(source1, "Manual", 1, true) ~= nil
                local manual2Wins = string.find(source2, "Manual", 1, true) ~= nil
                UI.frames.profileProfession1Dropdown:SetGRMValue(manual1Wins and (profile.manualProfession1 or "") or "",
                    profile.profession1 ~= "" and Profile.GetProfessionAbbreviation(profile.profession1) or "Unknown")
                UI.frames.profileProfession2Dropdown:SetGRMValue(manual2Wins and (profile.manualProfession2 or "") or "",
                    profile.profession2 ~= "" and Profile.GetProfessionAbbreviation(profile.profession2) or "Unknown")
            end
            if UI.frames.profileArmoryUrl and not UI.frames.profileArmoryUrl:HasFocus() then
                UI.frames.profileArmoryUrl:SetText(profile.armoryUrl or "")
            end
            if selectedRecord.status == "external" then
                UI.frames.profilePublicCurrent:SetText(__m("Current: <not in this guild - no Blizzard Guild Note>"))
                UI.frames.profileOfficerCurrent:SetText(__m("Current: <not in this guild - no Blizzard Officer Note>"))
            else
                UI.frames.profilePublicCurrent:SetText(__m("Current: ") .. (profile.currentPublicNote ~= "" and profile.currentPublicNote or __m("<empty>")))
                UI.frames.profileOfficerCurrent:SetText(__m("Current: ") .. (profile.currentOfficerNote ~= "" and profile.currentOfficerNote or __m("<empty>")))
            end
            UI.frames.profilePublicPreview:SetText(__m("Generated: ") .. (profile.publicPreview ~= "" and profile.publicPreview
                or (__m("<unavailable: ") .. tostring(profile.publicError or "no profile component is known") .. ">")))
            if profile.dkp and profile.dkp.provider=="GuildDKP" and profile.dkp.kind=="balance" then
                UI.frames.profileOfficerCurrent:SetText(__m("GuildDKP: N:")..tostring(profile.dkp.net)..__m(" B:")..tostring(profile.dkp.gross)
                    ..(profile.dkp.bank and __m(" G (bank)") or "").." | "..tostring(profile.dkp.owner))
            end
            UI.frames.profileOfficerPreview:SetText(__m("Generated: ") .. (profile.officerPreview ~= "" and profile.officerPreview
                or (__m("<unavailable: ") .. tostring(profile.officerError or "not an alt") .. ">")))
        else
            UI.frames.profileSelected:SetText(__m("Select a guild character"))
            UI.frames.profileMeta:SetText("")
            if not UI.frames.profileGearScoreInput:HasFocus() then UI.frames.profileGearScoreInput:SetText("") end
            if UI.frames.profileOffGearScoreInput and not UI.frames.profileOffGearScoreInput:HasFocus() then
                UI.frames.profileOffGearScoreInput:SetText("")
            end
            if UI.frames.profileSpecDropdown then UI.frames.profileSpecDropdown:SetGRMValue("", "Unknown") end
            if UI.frames.profileOffSpecDropdown then UI.frames.profileOffSpecDropdown:SetGRMValue("", "Unknown") end
            if UI.frames.profileProfession1Dropdown then UI.frames.profileProfession1Dropdown:SetGRMValue("", "Unknown") end
            if UI.frames.profileProfession2Dropdown then UI.frames.profileProfession2Dropdown:SetGRMValue("", "Unknown") end
            if UI.frames.profileArmoryUrl and not UI.frames.profileArmoryUrl:HasFocus() then UI.frames.profileArmoryUrl:SetText("") end
            UI.frames.profilePublicCurrent:SetText("")
            UI.frames.profilePublicPreview:SetText("")
            UI.frames.profileOfficerCurrent:SetText("")
            UI.frames.profileOfficerPreview:SetText("")
        end

        local hasCharacter = profile ~= nil and selectedRecord ~= nil
        local isCurrentGuildMember = hasCharacter and selectedRecord.status == "member"
        local hasAltPreview = isCurrentGuildMember and profile.officerPreview and profile.officerPreview ~= ""
        local hasPublicPreview = isCurrentGuildMember and profile.publicPreview and profile.publicPreview ~= ""
        local hasWritableMemberAlt = false
        if details then
            for characterIndex = 1, #details.characters do
                local character = details.characters[characterIndex]
                if character.key ~= details.mainKey and character.record and character.record.status == "member" then
                    hasWritableMemberAlt = true
                    break
                end
            end
        end
        setButtonEnabled(UI.frames.profileSaveGearScore, hasCharacter)
        setButtonEnabled(UI.frames.profileClearGearScore, hasCharacter and (tonumber(profile and profile.manualGearScore) or 0) > 0)
        setButtonEnabled(UI.frames.profileSaveOffGearScore, hasCharacter)
        setButtonEnabled(UI.frames.profileClearOffGearScore,
            hasCharacter and (tonumber(profile and profile.manualOffGearScore) or 0) > 0)
        local specChoices = hasCharacter and Profile.GetSpecChoices(UI.selectedCharacterKey) or {}
        setButtonEnabled(UI.frames.profileSpecDropdown, hasCharacter and #specChoices > 1)
        setButtonEnabled(UI.frames.profileOffSpecDropdown, hasCharacter and #specChoices > 1)
        setButtonEnabled(UI.frames.profileProfession1Dropdown, hasCharacter)
        setButtonEnabled(UI.frames.profileProfession2Dropdown, hasCharacter)
        setButtonEnabled(UI.frames.profileArmorySelect, hasCharacter and profile.armoryUrl and profile.armoryUrl ~= "")
        setButtonEnabled(UI.frames.profileArmoryPrint, hasCharacter and profile.armoryUrl and profile.armoryUrl ~= "")
        setButtonEnabled(UI.frames.profileWritePublic, hasPublicPreview and integration.canEditPublicNote)
        setButtonEnabled(UI.frames.profileWriteAlt, hasAltPreview and integration.canEditOfficerNote)
        setButtonEnabled(UI.frames.profileWriteAllAlts,
            hasWritableMemberAlt and integration.canEditOfficerNote)
    end

    local refreshFinishedAt = GetTime and GetTime() or refreshStartedAt
    UI.metrics.lastRosterRefreshMs = math.max(0, (refreshFinishedAt - refreshStartedAt) * 1000)
end


function UI.RefreshAudit()
    if not isVisibleTab("AUDIT") or not UI.frames.auditSearch then
        UI.dirtyTabs.AUDIT = true
        return
    end
    UI.dirtyTabs.AUDIT = false
    local query = string.lower(Util.Trim(UI.frames.auditSearch:GetText()))
    local source = Store.GetAudit()
    local filtered = {}
    for index = #source, 1, -1 do
        local entry = source[index]
        local haystack = string.lower(tostring(entry.by or "") .. " " .. tostring(entry.action or "") .. " "
            .. tostring(entry.entity or "") .. " " .. tostring(entry.detail or "") .. " "
            .. tostring(entry.source or "") .. " " .. tostring(entry.detectedBy or "") .. " "
            .. tostring(entry.before or "") .. " " .. tostring(entry.after or "") .. " "
            .. tostring(entry.noteKind or ""))
        if query == "" or string.find(haystack, query, 1, true) then filtered[#filtered + 1] = entry end
    end
    local visibleCount = visibleVirtualRows(UI.frames.auditPanel, 24, 72, #UI.auditRows)
    local maxOffset = math.max(0, #filtered - visibleCount)
    UI.auditOffset = Util.Clamp(UI.auditOffset, 0, maxOffset)
    updateVirtualScrollBar(UI.frames.auditScrollBar, UI.auditOffset, maxOffset)
    for index = 1, #UI.auditRows do
        local row = UI.auditRows[index]
        local entry = index <= visibleCount and filtered[UI.auditOffset + index] or nil
        row.data = entry
        if entry then
            row:Show()
            row.date:SetText(Util.FormatDate(entry.at, true))
            row.actor:SetText(auditActorLabel(entry))
            row.action:SetText(auditActionLabel(entry))
            row.entity:SetText(characterDisplay(entry.entity or ""))
            if entry.noteKind then
                local before = tostring(entry.before or "") ~= "" and tostring(entry.before) or "<empty>"
                local after = tostring(entry.after or "") ~= "" and tostring(entry.after) or "<empty>"
                row.detail:SetText(before .. " -> " .. after)
            else
                row.detail:SetText(tostring(entry.detail or ""))
            end
            if entry.noteKind and entry.actorKnown ~= true then row.actor:SetTextColor(1, 0.72, 0.3)
            elseif entry.remote then row.actor:SetTextColor(0.48, 0.78, 1)
            elseif entry.localOnly then row.actor:SetTextColor(0.65, 0.65, 0.65)
            else row.actor:SetTextColor(0.75, 0.9, 0.75) end
        else row:Hide() end
    end
    local first = #filtered == 0 and 0 or UI.auditOffset + 1
    local last = math.min(#filtered, UI.auditOffset + visibleCount)
    UI.frames.auditCount:SetText(tostring(#filtered) .. __m(" matching / ") .. tostring(#source) .. __m(" total audit events"))
    if UI.frames.auditPage then UI.frames.auditPage:SetText(tostring(first) .. "-" .. tostring(last) .. __m(" of ") .. tostring(#filtered)) end
end


function UI.RefreshSync()
    if not isVisibleTab("SYNC") or not UI.frames.syncSummary then
        UI.dirtyTabs.SYNC = true
        return
    end
    UI.dirtyTabs.SYNC = false
    local status = Sync.GetStatus(true)
    local settings = Store.GetSettings()
    local role = GRM335.Permissions and GRM335.Permissions.IsEditor() and "Editor/Admin" or "Reader"
    local threshold = GRM335.Permissions and GRM335.Permissions.Policy() and GRM335.Permissions.Policy().protectedThreshold
    local thresholdName = threshold~=nil and Roster.GetRankName(threshold) or "not established"
    UI.frames.syncSummary:SetText(
        __m("Node ") .. tostring(status.nodeId) .. __m("  |  digest ") .. tostring(status.digest or "-")
        .. __m("  |  local ") .. role .. __m("  |  protected readers ") .. thresholdName .. "+"
        .. "  |  " .. (settings.syncEnabled and __m("enabled") or __m("disabled")))
    local peers = Sync.GetPeers()
    local visibleCount = visibleVirtualRows(UI.frames.peerListPanel, 28, 8, #UI.peerRows)
    local maximumOffset = math.max(0, #peers - visibleCount)
    UI.peerOffset = Util.Clamp(UI.peerOffset, 0, maximumOffset)
    updateVirtualScrollBar(UI.frames.peerScrollBar, UI.peerOffset, maximumOffset)
    for index = 1, #UI.peerRows do
        local row = UI.peerRows[index]
        local peer = index <= visibleCount and peers[UI.peerOffset + index] or nil
        if peer then
            row:Show()
            row.name:SetText(peer.name or "")
            row.version:SetText(peer.version or "-")
            row.seen:SetText(peer.lastSeenAt and Util.FormatDuration(Util.Now() - peer.lastSeenAt) .. __m(" ago") or "-")
            row.result:SetText(peer.lastResult or "")
        else row:Hide() end
    end
    local stats = status.stats
    UI.frames.transportText:SetText(
        __m("Queue: ") .. tostring(status.queue) .. __m(" packets\n")
        .. __m("Incoming sessions: ") .. tostring(status.incoming) .. "\n"
        .. __m("Outgoing sessions: ") .. tostring(status.outgoing) .. "\n"
        .. __m("Packets sent / received: ") .. tostring(stats.sent) .. " / " .. tostring(stats.received) .. "\n"
        .. __m("Documents sent / received: ") .. tostring(stats.documentsSent) .. " / " .. tostring(stats.documentsReceived) .. "\n"
        .. __m("Bytes sent / received: ") .. tostring(stats.bytesSent) .. " / " .. tostring(stats.bytesReceived) .. "\n"
        .. __m("Rejected senders: ") .. tostring(stats.rejected) .. "\n"
        .. __m("Checksum / decode errors: ") .. tostring(stats.checksumErrors) .. " / " .. tostring(stats.decodeErrors) .. "\n"
        .. __m("Last sender: ") .. tostring(stats.lastSender ~= "" and stats.lastSender or "-") .. "\n"
        .. __m("Last error: ") .. tostring(stats.lastError ~= "" and stats.lastError or "-"))
    local conflicts = Store.GetConflicts()
    local lines = { tostring(#conflicts) .. " recorded deterministic tie(s)." }
    for index = math.max(1, #conflicts - 4), #conflicts do
        local conflict = conflicts[index]
        if conflict then lines[#lines + 1] = Util.FormatDate(conflict.at, true) .. " | " .. tostring(conflict.entity) .. "." .. tostring(conflict.key) .. " | from " .. tostring(conflict.sender) end
    end
    UI.frames.conflictText:SetText(table.concat(lines, "\n"))
end

function UI.RefreshExport()
    if not isVisibleTab("EXPORT") or not UI.frames.exportStats then
        UI.dirtyTabs.EXPORT = true
        return
    end
    UI.dirtyTabs.EXPORT = false
    local stats = Store.GetStatistics()
    local currentBytes = UI.frames.exportEdit and string.len(UI.frames.exportEdit:GetText() or "") or 0
    local partCount = #UI.exportParts
    local partIndex = tonumber(UI.exportPartIndex) or 0
    UI.frames.exportStats:SetText(
        __m("Current database: ") .. tostring(stats.persons) .. __m(" people, ") .. tostring(stats.characters) .. __m(" characters, ")
        .. tostring(stats.activeWarnings) .. __m(" active / ") .. tostring(stats.warnings) .. __m(" total warnings, ")
        .. tostring(stats.audit) .. __m(" audit events, ") .. tostring(stats.conflicts) .. __m(" conflicts.\n")
        .. __m("JSON buffer: ") .. (partCount > 0 and (__m("part ") .. tostring(partIndex) .. "/" .. tostring(partCount)) or __m("empty"))
        .. ", " .. tostring(currentBytes) .. __m(" bytes currently rendered (safe limit ") .. tostring(EXPORT_EDIT_MAX_LETTERS) .. ")."
    )
end

function UI.RefreshStatus()
    if not UI.frames.status then return end
    local guild = Store.GetGuild()
    if guild then
        local stats = Store.GetStatistics()
        setStatus(guild.name .. " | " .. tostring(stats.persons) .. __m(" people | ")
            .. tostring(stats.activeWarnings) .. __m(" active warnings | ")
            .. (Roster.CanEdit() and GRM335.Translate("editing allowed","szerkeszthető") or GRM335.Translate("read-only rank","olvasói rang")))
    else
        setStatus(__m("Not currently in a guild"))
    end
end

function UI.RefreshCurrent()
    if not UI.frames.main or not UI.frames.main:IsShown() then
        UI.dirty = true
        return
    end
    UI.dirty = false
    if UI.currentTab == "ROSTER" then UI.RefreshRoster()
    elseif UI.currentTab == "AUDIT" then UI.RefreshAudit()
    elseif UI.currentTab == "SYNC" then UI.RefreshSync()
    elseif UI.currentTab == "EXPORT" then UI.RefreshExport()
    elseif UI.currentTab == "PERSONAL" then GRM335.PersonalUI:RequestRefresh()
    end
    if GRM335.ExtensionUI then GRM335.ExtensionUI.Refresh() end
    if GRM335.RulesUI then GRM335.RulesUI.Refresh() end
    UI.RefreshStatus()
end

function UI.RefreshAll()
    UI.dirty = true
    for name in pairs(UI.dirtyTabs) do UI.dirtyTabs[name] = true end
    UI.RefreshCurrent()
end

function UI.ScheduleRefresh(tabName)
    UI.metrics.scheduledRefreshes = (tonumber(UI.metrics.scheduledRefreshes) or 0) + 1
    if tabName and UI.dirtyTabs[tabName] ~= nil then UI.dirtyTabs[tabName] = true end
    UI.dirty = true
    if not UI.frames.main or not UI.frames.main:IsShown() then
        UI.metrics.hiddenRefreshesSkipped = (tonumber(UI.metrics.hiddenRefreshesSkipped) or 0) + 1
        return
    end
    if tabName and tabName ~= UI.currentTab then return end
    if UI.refreshPending then return end
    UI.refreshPending = true
    UI.refreshHandle = Util.After(0.12, function()
        UI.refreshPending = false
        UI.refreshHandle = nil
        UI.RefreshCurrent()
    end)
end

function UI.RefreshMinimap()
    GRM335.Launcher:Ensure()
end

function UI.TryAttachGuildButton()
    if UI.frames.guildButton or not GuildFrame then return end
    local button = CreateFrame("Button", "GRM335GuildFrameButton", GuildFrame, "UIPanelButtonTemplate")
    button:SetSize(60, 20)
    button:SetText("GRM")
    button:SetPoint("TOPRIGHT", GuildFrame, "TOPRIGHT", -42, -28)
    button:SetScript("OnClick", UI.Toggle)
    button:SetScript("OnEnter", function(self) showTooltip(self, GRM335.DisplayName, { "Open the synchronized guild roster." }) end)
    button:SetScript("OnLeave", hideTooltip)
    UI.frames.guildButton = button
end

function UI.OnGroupRosterChanged()
    if Roster.InvalidateGroupMembership then Roster.InvalidateGroupMembership() end
    UI.dirtyTabs.ROSTER = true
    if UI.frames.main and UI.frames.main:IsShown() and UI.currentTab == "ROSTER" then
        UI.ScheduleRefresh("ROSTER")
    end
end

function UI.InitializeLightweight()
    if UI.lightweightInitialized then return end
    GRM335.Launcher:Ensure()
    UI.lightweightInitialized = true
end

function UI.Show()
    if not UI.frames.main then UI.Initialize() end
    if GRM335.GuildContext then GRM335.GuildContext.Attach() end
    local wasShown = UI.frames.main:IsShown()
    UI.frames.main:Show()
    if UI.frames.main.Raise then UI.frames.main:Raise() end
    -- OnShow already refreshes a newly opened frame. Calling RefreshCurrent here
    -- as well doubled the complete roster render on the first /grm invocation.
    if wasShown then UI.RefreshCurrent() end
end

function UI.Hide()
    if UI.frames.main then UI.frames.main:Hide() end
end

function UI.Toggle()
    if not UI.frames.main then UI.Initialize() end
    if UI.frames.main:IsShown() then UI.frames.main:Hide() else UI.Show() end
end

StaticPopupDialogs.GRM335_DELETE_WARNING = {
    text = "Delete this warning?\n\n%s\n\nA synchronized tombstone will prevent stale clients from restoring it.",
    button1 = YES,
    button2 = NO,
    OnAccept = function()
        if UI.selectedPersonId and UI.selectedWarningId then
            local operation, err = Store.DeleteWarning(UI.selectedPersonId, UI.selectedWarningId)
            if operation then UI.selectedWarningId = nil; setStatus(__m("Warning deleted with synchronized tombstone")); UI.RefreshAll()
            else GRM335.Error(err) end
        end
    end,
    timeout = 0,
    whileDead = 1,
    hideOnEscape = 1,
    preferredIndex = 3,
}


StaticPopupDialogs.GRM335_REMOVE_EXTERNAL = {
    text = "Remove external character %s from the managed roster?\n\nThis removes only the synchronized external record and its relationship link. It does not affect any Blizzard guild.",
    button1 = YES,
    button2 = NO,
    OnAccept = function(self, data)
        data = data or self.data
        local key = data
        if not key then return end
        local record = Roster.GetRecord(key)
        local name = record and record.name or characterDisplay(key)
        local ok, err = External.Remove(key)
        if ok then
            UI.selectedPersonId = nil
            UI.selectedCharacterKey = nil
            setStatus(tostring(name) .. __m(" removed from the managed external roster"))
            UI.RefreshAll()
        else
            GRM335.Error(err)
        end
    end,
    timeout = 0,
    whileDead = 1,
    hideOnEscape = 1,
    preferredIndex = 3,
}

StaticPopupDialogs.GRM335_IMPORT_CONFIRM = {
    text = "Merge this GRM335 JSON part into the current guild database?\n\nThe part is applied as normal revisioned operations; unrelated data is preserved.",
    button1 = "Merge part",
    button2 = CANCEL,
    OnAccept = function()
        saveCurrentExportPart()
        local text = UI.frames.exportEdit and UI.frames.exportEdit:GetText() or ""
        local decoded = GRM335.Json.Decode(text)
        local label = "External JSON"
        if decoded and tonumber(decoded.version) == 2 then
            label = "External JSON part " .. tostring(decoded.part or 1) .. "/" .. tostring(decoded.parts or 1)
        end
        local ok, err, count = Store.ImportJson(text, label)
        if ok then
            local index = tonumber(UI.exportPartIndex) or 0
            if index > 0 then UI.exportImportedParts[index] = true end
            UI.UpdateExportNavigation()
            setStatus(label .. __m(" merge complete: ") .. tostring(count or 0) .. __m(" change(s) accepted"))
            UI.RefreshAll()
        else GRM335.Error("import failed: " .. tostring(err)) end
    end,
    timeout = 0,
    whileDead = 1,
    hideOnEscape = 1,
    preferredIndex = 3,
}

local function registerUiEvents()
    if UI.eventsRegistered then return end
    UI.eventsRegistered = true

    GRM335.On("DATA_CHANGED", function()
        UI.dirtyTabs.ROSTER = true
        UI.dirtyTabs.EXPORT = true
        UI.dirtyTabs.OPTIONS = true
        UI.dirtyTabs.SYNC = true
        UI.ScheduleRefresh("ROSTER")
    end)
    GRM335.On("AUDIT_CHANGED", function()
        UI.dirtyTabs.AUDIT = true
        UI.dirtyTabs.EXPORT = true
        UI.dirtyTabs.OPTIONS = true
        UI.ScheduleRefresh("AUDIT")
    end)
    GRM335.On("CONFLICT_CHANGED", function()
        UI.dirtyTabs.SYNC = true
        UI.dirtyTabs.EXPORT = true
        UI.dirtyTabs.OPTIONS = true
        UI.ScheduleRefresh("SYNC")
    end)
    GRM335.On("ROSTER_UPDATED", function()
        UI.dirtyTabs.ROSTER = true
        UI.dirtyTabs.OPTIONS = true
        UI.dirtyTabs.SYNC = true
        UI.ScheduleRefresh("ROSTER")
    end)
    GRM335.On("SYNC_STATUS", function()
        UI.dirtyTabs.SYNC = true
        UI.ScheduleRefresh("SYNC")
    end)
    GRM335.On("PROFILE_UPDATED", function()
        UI.dirtyTabs.ROSTER = true
        UI.ScheduleRefresh("ROSTER")
    end)
    GRM335.On("PROFILE_STATUS", function(message, isError)
        setStatus(message, isError)
    end)
end

function UI.Initialize()
    if UI.frames.main then return end
    local buildStartedAt = GetTime and GetTime() or 0
    UI.InitializeLightweight()
    restoreRosterSort()
    restoreRosterFilters()
    createMainFrame()
    createRosterTab(UI.frames.content)
    createAuditTab(UI.frames.content)
    createSyncTab(UI.frames.content)
    createExportTab(UI.frames.content)
    if UI.CreateExtensions then UI.CreateExtensions(UI.frames.content) end
    createLinkDialog()
    createExternalDialog()
    createWarningDialog()
    createResolveDialog()
    registerUiEvents()
    local runtimePatch = _G.GRM335_Runtime
    if runtimePatch and type(runtimePatch.BindMainUI) == "function" then
        runtimePatch.BindMainUI()
    end
    GRM335.Style:Tree(UI.frames.main)
    for _, key in ipairs({"linkDialog", "externalDialog", "warningDialog", "resolveDialog"}) do GRM335.Style:Tree(UI.frames[key]) end
    UI.ShowTab("ROSTER")
    local buildFinishedAt = GetTime and GetTime() or buildStartedAt
    UI.metrics.buildMs = math.max(0, (buildFinishedAt - buildStartedAt) * 1000)
end
