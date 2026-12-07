local function __m(value) local L=_G["ElvUI_GRM_DocumentationLocale"];return L and L:Source(value)or value end
if not GRM335 or not GRM335.Enabled then return end

local Util = GRM335.Util
local Store = GRM335.Store
local Roster = GRM335.Roster
local Profile = GRM335.Profile
local Tooltip = {}
GRM335.Tooltip = Tooltip
GRM335.Modules.Tooltip = true

Tooltip.initialized = false

local function shorten(value, maximum)
    local text = Util.Trim(value)
    local limit = math.max(12, tonumber(maximum) or 180)
    if string.len(text) <= limit then return text end
    return string.sub(text, 1, limit - 3) .. "..."
end

local function displayName(characterKey)
    local record = characterKey and Roster.GetRecord(characterKey) or nil
    return record and record.name or Util.ShortName(characterKey or "")
end

local function characterStatusText(record)
    if not record then return "" end
    if record.status == "external" then
        local guildName = Util.Trim(record.externalGuild)
        return guildName ~= "" and ("External character - " .. guildName) or "External character - not in this guild"
    end
    if record.status == "former" then return "Former guild member" end
    return ""
end

local function appendManagedUnit(tooltip)
    if tooltip.GRM335Appending then return end
    local _, unit = tooltip:GetUnit()
    if not unit or not UnitExists or not UnitExists(unit) or (UnitIsPlayer and not UnitIsPlayer(unit)) then return end

    local name = UnitName and UnitName(unit) or nil
    if not name or name == "" then return end
    local characterKey = Roster.ResolveCharacterKey(name)
    local personId = characterKey and Store.GetPersonIdForCharacter(characterKey) or nil
    if not characterKey or not personId then return end

    local token = tostring(characterKey) .. ":" .. tostring(personId)
    if tooltip.GRM335UnitToken == token then return end
    tooltip.GRM335UnitToken = token
    tooltip.GRM335Appending = true

    local person = Store.GetPerson(personId)
    local mainKey = Store.GetMainKey(personId)
    local characters = Store.GetCharactersForPerson(personId, true)
    local alts = {}
    for index = 1, #characters do
        local key = characters[index]
        if key ~= mainKey and key ~= characterKey then
            local record = Roster.GetRecord(key)
            local label = displayName(key)
            if record and record.status == "external" then label = label .. " [EXT]" end
            if record and record.status == "former" then label = label .. " [FORMER]" end
            alts[#alts + 1] = label
        end
    end
    table.sort(alts, function(left, right) return string.lower(left) < string.lower(right) end)

    tooltip:AddLine(" ")
    tooltip:AddLine(__m("Guild Roster Manager"), 0.35, 0.78, 1.0)
    if characterKey == mainKey then
        tooltip:AddDoubleLine(__m("Roster relation"), __m("Main"), 0.72, 0.76, 0.82, 0.45, 0.92, 0.55)
    else
        tooltip:AddDoubleLine(__m("Main"), displayName(mainKey), 0.72, 0.76, 0.82, 1.0, 0.82, 0.35)
    end
    if #alts > 0 then
        local label = characterKey == mainKey and "Alts: " or "Other alts: "
        tooltip:AddLine(label .. shorten(table.concat(alts, ", "), 220), 0.78, 0.82, 0.9, true)
    elseif characterKey == mainKey and #characters > 1 then
        local linked = {}
        for index = 1, #characters do
            if characters[index] ~= mainKey then linked[#linked + 1] = displayName(characters[index]) end
        end
        if #linked > 0 then tooltip:AddLine(__m("Alts: ") .. shorten(table.concat(linked, ", "), 220), 0.78, 0.82, 0.9, true) end
    end

    local record = Roster.GetRecord(characterKey)
    local status = characterStatusText(record)
    if status ~= "" then tooltip:AddLine(status, 0.48, 0.72, 0.95) end

    if Profile and Profile.GetDetails then
        local reader=GRM335.RosterProfiles or Profile
        local details = reader.GetDetails(characterKey)
        if details then
            local mainParts = {}
            if Util.Trim(details.spec) ~= "" then mainParts[#mainParts + 1] = tostring(details.spec) end
            if (tonumber(details.gearScore) or 0) > 0 then
                mainParts[#mainParts + 1] = Profile.FormatGearScore(details.gearScore) .. " GS"
            end
            if details.gearLensScore then
                mainParts[#mainParts+1]=Profile.FormatStoredGLS(details.gearLensScore)
            end
            if #mainParts > 0 then
                tooltip:AddDoubleLine(__m("Build 1"), table.concat(mainParts, " / "), 0.72, 0.76, 0.82, 0.92, 0.92, 0.92)
            end

            local offParts = {}
            if Util.Trim(details.offSpec) ~= "" then offParts[#offParts + 1] = tostring(details.offSpec) end
            if (tonumber(details.offGearScore) or 0) > 0 then
                offParts[#offParts + 1] = Profile.FormatGearScore(details.offGearScore) .. " GS"
            end
            if details.offGearLensScore then
                offParts[#offParts+1]=Profile.FormatStoredGLS(details.offGearLensScore)
            end
            if #offParts > 0 then
                tooltip:AddDoubleLine(__m("Build 2"), table.concat(offParts, " / "), 0.72, 0.76, 0.82, 0.78, 0.88, 1.0)
            end
        end
    end

    if GRM335.RosterProfiles then for _,line in ipairs(GRM335.RosterProfiles.TooltipLines(characterKey)) do tooltip:AddLine(line,0.7,0.8,0.9,true) end end
    local active, maximum = Store.GetActiveWarningSummary(personId)
    local totalWarnings = #Store.GetWarnings(personId, true)
    if totalWarnings > 0 then
        local warningText = tostring(active) .. " active / " .. tostring(totalWarnings) .. " total"
        if (tonumber(maximum) or 0) > 0 then warningText = warningText .. " (max S" .. tostring(maximum) .. ")" end
        local r, g, b = active > 0 and 1.0 or 0.7, active > 0 and 0.42 or 0.8, active > 0 and 0.25 or 0.7
        tooltip:AddDoubleLine(__m("Warnings"), warningText, 0.72, 0.76, 0.82, r, g, b)
    end

    local privateNote = Util.Trim(Store.GetField(person, "note", ""))
    if privateNote ~= "" then
        tooltip:AddLine(__m("Private note: ") .. shorten(privateNote, 240), 0.96, 0.78, 0.42, true)
    end

    tooltip.GRM335Appending = nil
    tooltip:Show()
end


local function safeAppendManagedUnit(tooltip)
    local ok, err = pcall(appendManagedUnit, tooltip)
    tooltip.GRM335Appending = nil
    if not ok then
        tooltip.GRM335UnitToken = nil
        if GRM335.Debug then GRM335.Debug("unit tooltip enrichment failed: " .. tostring(err)) end
    end
end

function Tooltip.Initialize()
    if Tooltip.initialized then return end
    Tooltip.initialized = true
    if not GameTooltip or type(GameTooltip.HookScript) ~= "function" then return end

    pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipSetUnit", safeAppendManagedUnit)
    pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipCleared", function(self)
        self.GRM335UnitToken = nil
        self.GRM335Appending = nil
    end)
    pcall(GameTooltip.HookScript, GameTooltip, "OnHide", function(self)
        self.GRM335UnitToken = nil
        self.GRM335Appending = nil
    end)
end
