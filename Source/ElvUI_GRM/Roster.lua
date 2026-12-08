if not GRM335 or not GRM335.Enabled then return end

local Util = GRM335.Util
local Store = GRM335.Store
local Roster = {}
GRM335.Roster = Roster
GRM335.Modules.Roster = true

Roster.lastScanAt = 0
Roster.lastScanStartedAt = 0
Roster.lastServerRequestAt = 0
Roster.scanPending = false
Roster.scanHandle = nil
Roster.passiveHandle = nil
Roster.passiveDueAt = 0
Roster.monitorHandle = nil
Roster.monitorEnabled = false
Roster.monitorInterval = 60
Roster.incompleteRetries = 0
Roster.selfRankIndex = 99
Roster.nameIndex = {}
Roster.rankNames = {}
Roster.noteSuggestions = {}
Roster.lastFingerprint = ""
Roster.lastSuggestionFingerprint = ""
Roster.groupMembershipDirty = true
Roster.groupMembership = { party = {}, raid = {}, mode = "solo", generation = 0 }
Roster.metrics = {
    scans = 0,
    unchangedScans = 0,
    incompleteScans = 0,
    serverRequests = 0,
    coalescedEvents = 0,
    deferredScans = 0,
    automaticOfficerLinks = 0,
    structuralEvents = 0,
    watchdogRequests = 0,
    lastDurationMs = 0,
    lastValidCount = 0,
    lastTotal = 0,
}

local classLookup = {}
if LOCALIZED_CLASS_NAMES_MALE then
    for classFile, localized in pairs(LOCALIZED_CLASS_NAMES_MALE) do classLookup[string.lower(localized)] = classFile end
end
if LOCALIZED_CLASS_NAMES_FEMALE then
    for classFile, localized in pairs(LOCALIZED_CLASS_NAMES_FEMALE) do classLookup[string.lower(localized)] = classFile end
end

local function lastOnlineSeconds(index, online)
    if online then return 0 end
    if not GetGuildRosterLastOnline then return nil end
    local years, months, days, hours = GetGuildRosterLastOnline(index)
    if years == nil then return nil end
    return (tonumber(years) or 0) * 365 * 86400
        + (tonumber(months) or 0) * 30 * 86400
        + (tonumber(days) or 0) * 86400
        + (tonumber(hours) or 0) * 3600
end

local function inferClassFile(className, classFile)
    if classFile and classFile ~= "" then return string.upper(classFile) end
    return classLookup[string.lower(tostring(className or ""))] or "UNKNOWN"
end

local function cleanNote(note)
    local text = tostring(note or "")
    text = string.gsub(text, "|c%x%x%x%x%x%x%x%x", "")
    text = string.gsub(text, "|r", "")
    text = string.gsub(text, "\194\160", " ")
    text = string.gsub(text, "’", "'")
    text = string.gsub(text, "[\r\n\t]", " ")
    text = string.gsub(text, "%s+", " ")
    return Util.Trim(text)
end

local function cleanCandidate(candidate)
    local value = Util.Trim(candidate)
    value = string.gsub(value, "^[%[%(%{<\"']+", "")
    value = string.gsub(value, "[%]%)}>,;:.\"']+$", "")
    value = Util.ShortName(value)
    return Util.Trim(value)
end

local function candidateFromPattern(text, pattern)
    local value = string.match(text, pattern)
    if not value then return nil end
    value = cleanCandidate(value)
    if value == "" then return nil end
    return value
end

local function makeSuggestion(candidate, knownNames, source, raw, formatName, confidence, explicit)
    candidate = cleanCandidate(candidate)
    if candidate == "" then return nil end
    local known = knownNames[Util.NormalizeName(candidate)]
    if known and known.dkpBank then return nil end -- A shared DKP bank is not a person identity.
    return {
        mainKey = known and known.key or nil,
        mainName = known and known.name or candidate,
        source = source,
        raw = raw,
        format = formatName,
        confidence = confidence,
        explicit = explicit == true,
        autoApply = known ~= nil and confidence >= 90,
        resolved = known ~= nil,
    }
end

local function extractKnownCandidates(note, knownNames)
    local raw = cleanNote(note)
    local result = {}
    local seen = {}
    if raw == "" then return result end

    -- Convert common note separators to spaces, then compare every token against
    -- the complete current-roster name index. This deliberately happens after
    -- the full roster has been read, so the result is independent of server order.
    local tokenText = string.lower(raw)
    tokenText = string.gsub(tokenText, "[%s,;|/%[%]%(%){}<>=:_%-]+", " ")
    for token in string.gmatch(tokenText, "%S+") do
        token = string.gsub(token, "'s$", "")
        token = cleanCandidate(token)
        local normalized = Util.NormalizeName(token)
        local known = knownNames[normalized]
        if known and not seen[known.key] then
            result[#result + 1] = known
            seen[known.key] = true
        end
    end
    return result
end

local function hasRelationshipKeyword(note)
    local text = " " .. string.lower(cleanNote(note)) .. " "
    text = string.gsub(text, "[%p%s]+", " ")
    return string.find(text, " alt ", 1, true) ~= nil
        or string.find(text, " main ", 1, true) ~= nil
        or string.find(text, " altja ", 1, true) ~= nil
        or string.find(text, " twink ", 1, true) ~= nil
end

-- Immutable matching rules shared by every row and scan.
local token = "([^%s,;|/%[%]%(%){}<>:=]+)"
local patterns = {
    { "alt%s+of%s*[:=%-%>]*%s*" .. token, "alt of MAIN", 100 },
    { "[%[%(%{<]?alt[%]%)%}>?]?%s*[:=%-%>]+%s*" .. token, "alt: MAIN", 100 },
    { "^%s*alt%s+" .. token, "alt MAIN", 95 },
    { "[%[%(%{<]?a[%]%)%}>?]?%s*[:=%-%>]+%s*" .. token, "a: MAIN", 90 },
    { "[%[%(%{<]?m[%]%)%}>?]?%s*[:=%-%>]+%s*" .. token, "m: MAIN", 90 },
    { "main%s*[:=%-%>]+%s*" .. token, "main: MAIN", 95 },
    { "^%s*main%s+" .. token, "main MAIN", 90 },
    { token .. "%s*'s%s+alt", "MAIN's alt", 95 },
    { token .. "%s+altja", "MAIN altja", 95 },
    { token .. "%s*[:=%-%>]+%s*alt", "MAIN - alt", 95 },
    { token .. "%s+alt[%s,;|/%]%)}%-]", "MAIN alt ...", 90 },
    { token .. "%s+alt%s*$", "MAIN alt", 90 },
    { token .. "%s*[%(%[]%s*main%s*[%]%)%}]", "MAIN (main)", 90 },
}

local function parseExplicitSuggestion(note, knownNames, source)
    local raw = cleanNote(note)
    if raw == "" then return nil end
    local text = string.lower(raw)

    -- A very common officer-note convention is to store only the main's exact
    -- character name. Treat an exact current-roster match as authoritative in an
    -- officer note; in a public note show it as a manual suggestion only.
    local exactCandidate = cleanCandidate(raw)
    local exactKnown = knownNames[Util.NormalizeName(exactCandidate)]
    if exactKnown then
        return makeSuggestion(exactCandidate, knownNames, source, raw,
            source == "officer" and "exact main name in officer note" or "exact main name in public note",
            source == "officer" and 98 or 80, source == "officer")
    end

    local unresolvedSuggestion = nil
    for index = 1, #patterns do
        local candidate = candidateFromPattern(text, patterns[index][1])
        if candidate then
            local suggestion = makeSuggestion(candidate, knownNames, source, raw, patterns[index][2], patterns[index][3], true)
            -- A loose pattern such as "NAME alt ..." can also match role text
            -- that follows the real main name (for example "Mortoize / rogue alt").
            -- Prefer an explicit match only when it resolves against the complete
            -- guild name index. Keep the first unresolved parse for diagnostics,
            -- then allow the unique-known-name fallback below to recover the main.
            if suggestion and suggestion.resolved then return suggestion end
            unresolvedSuggestion = unresolvedSuggestion or suggestion
        end
    end

    -- Guilds frequently append role, rank or free text to a main name. When an
    -- Officer Note contains exactly one current guild character, treat that name
    -- as the authoritative main reference even without an explicit "Alt:" token.
    -- The automatic application path still rejects self-links, conflicts, cycles
    -- and moving an established multi-character main, so this remains bounded.
    -- Public Guild Notes stay conservative unless they contain a relationship
    -- keyword and the officer has enabled public-note auto-linking.
    local candidates = extractKnownCandidates(raw, knownNames)
    if #candidates == 1 then
        local relationship = hasRelationshipKeyword(raw)
        local confidence = relationship and 94 or (source == "officer" and 92 or 0)
        if confidence > 0 then
            return makeSuggestion(candidates[1].name, knownNames, source, raw,
                relationship and "unique guild name + relationship marker"
                    or "unique guild name in officer note",
                confidence, source == "officer" or relationship)
        end
    end
    return unresolvedSuggestion
end

local function parseAltSuggestion(record, knownNames)
    -- Officer notes are authoritative for guild administration. Public notes are
    -- used as a fallback. A unique bare name is accepted only from officer notes
    -- and never auto-applied without an explicit relationship marker.
    local officer = parseExplicitSuggestion(record.officerNote, knownNames, "officer")
    local public = parseExplicitSuggestion(record.publicNote, knownNames, "public")

    local recordName = Util.NormalizeName(record.name)
    local function pointsToSelf(value)
        return value and (value.mainKey == record.key or Util.NormalizeName(value.mainName) == recordName)
    end
    -- Notes occasionally contain the alt's own name as a label. That is not a
    -- relationship and must not mask a valid relation from the other note field.
    if pointsToSelf(officer) then officer = nil end
    if pointsToSelf(public) then public = nil end

    -- A syntactically recognizable but unknown token in the officer note must not
    -- hide a fully resolved public-note relationship. Resolved officer data still
    -- wins, followed by resolved public data, then unresolved diagnostics.
    local suggestion
    if officer and officer.resolved then suggestion = officer
    elseif public and public.resolved then suggestion = public
    else suggestion = officer or public end
    if not suggestion then return nil end
    if officer and public and officer.mainKey and public.mainKey and officer.mainKey ~= public.mainKey then
        suggestion.conflict = {
            mainKey = public.mainKey,
            mainName = public.mainName,
            source = public.source,
            raw = public.raw,
        }
        suggestion.autoApply = false
    end
    return suggestion
end

-- Only the last complete native snapshot is retained, outside SavedVariables.
-- Consumers may mutate returned suggestions, so cached results stay private.
local suggestionCacheGuild, suggestionCacheNames
local suggestionCache = {}
local function sameSuggestionNames(previous, current)
    if not previous then return false end
    for name, value in pairs(current) do
        local old = previous[name]
        if not old or old.key ~= value.key or old.name ~= value.name
            or old.dkpBank ~= value.dkpBank or old.external ~= value.external then return false end
    end
    for name in pairs(previous) do if not current[name] then return false end end
    return true
end

local function suggestionEvidence(suggestion)
    if not suggestion or not suggestion.mainKey then return nil end
    local rawHash = Util.HashHex(tostring(suggestion.raw or ""))
    return table.concat({ tostring(suggestion.source or ""), tostring(suggestion.mainKey or ""), rawHash }, "|")
end

local function auditChange(characterKey, characterName, field, before, after)
    if before == after then return false end
    if field == "public note" or field == "officer note" then
        local noteKind = field == "officer note" and "officer" or "public"
        -- Guild event history does not expose note editors in the original client.
        -- Suppress a best-effort unknown-actor observation when an exact GRM335
        -- write event for the same transition has already arrived through sync.
        if not Store.FindRecentNoteAudit(noteKind, characterKey, before, after, 120) then
            Store.RecordNoteChange(noteKind, characterKey, characterName, before, after, {
                actorKnown = false,
                actor = "Unknown",
                localOnly = true,
                source = "Observed guild roster diff",
                detectedBy = Util.PlayerName(),
                confirmed = true,
                broadcast = false,
            })
        end
    else
        Store.AddLocalAudit("roster." .. field, characterName,
            tostring(characterName) .. ": " .. tostring(field) .. " changed from '" .. tostring(before or "") .. "' to '" .. tostring(after or "") .. "'")
    end
    return true
end

local function requestServerRoster()
    if not GuildRoster then return false end
    local now = GetTime and GetTime() or 0
    if now - (Roster.lastServerRequestAt or 0) < 0.75 then return false end
    Roster.lastServerRequestAt = now
    Roster.metrics.serverRequests = Roster.metrics.serverRequests + 1
    GuildRoster()
    return true
end

local function scheduleScan(delay, requestServer, reason)
    if Roster.scanPending then return false end
    if requestServer then requestServerRoster() end
    Roster.scanPending = true
    Roster.scanHandle = Util.After(delay or 0.5, function()
        Roster.scanPending = false
        Roster.scanHandle = nil
        Roster.Scan(reason)
    end)
    return true
end

function Roster.RequestScan(delay, reason)
    if Roster.passiveHandle then
        Roster.passiveHandle:Cancel()
        Roster.passiveHandle = nil
        Roster.passiveDueAt = 0
    end
    return scheduleScan(delay or 0.6, true, reason or "requested")
end

local function hasPlayerGuild()
    if type(GetGuildInfo) ~= "function" then return false end
    local guildName = GetGuildInfo("player")
    return guildName ~= nil and tostring(guildName) ~= ""
end

local function scheduleMembershipWatchdog(delay)
    if not Roster.monitorEnabled or Roster.monitorHandle then return end
    Roster.monitorHandle = Util.After(delay or Roster.monitorInterval, function()
        Roster.monitorHandle = nil
        if not Roster.monitorEnabled then return end
        Roster.metrics.watchdogRequests = (tonumber(Roster.metrics.watchdogRequests) or 0) + 1
        if hasPlayerGuild() then
            -- The event path is primary. This low-frequency refresh catches a rare
            -- same-count leave/join replacement or a private-server event that was
            -- not delivered; unchanged fingerprints do not rebuild the UI.
            Roster.RequestScan(0.35, "membership-watchdog")
        else
            Roster.Scan("membership-watchdog-no-guild")
        end
        scheduleMembershipWatchdog(Roster.monitorInterval)
    end)
end

function Roster.StartMonitoring()
    Roster.monitorEnabled = true
    Roster.RequestScan(0.05, "startup")
    scheduleMembershipWatchdog(Roster.monitorInterval)
end

function Roster.StopMonitoring()
    Roster.monitorEnabled = false
    if Roster.monitorHandle then Roster.monitorHandle:Cancel(); Roster.monitorHandle = nil end
end

-- Keep the earliest propagation check and the final check after the latest
-- notification, with at most one waiting timer. Continuous events cannot starve
-- the first check. Immediate scans and native roster throttling stay unchanged.
local settledHandle, settledDueAt, settledReason = nil, 0, nil
local settledReasons = {}
local function requestSettled(reason)
    return Roster.RequestScan(0.08, (reason or "guild-context") .. "-settled")
end
local function scheduleSettled(delay, reason)
    settledHandle = Util.After(delay, function()
        local monitor = _G.MortoizeStabilityMonitor
        local token = monitor and monitor.running and type(monitor.Begin) == "function"
            and type(monitor.Finish) == "function" and monitor:Begin("GRM.context-settled")
        settledHandle = nil
        local reasons = settledReasons
        settledReasons = {}
        local now = GetTime and GetTime() or 0
        -- Arm the final check before calling out: errors/reentrant guild events
        -- must not erase a later notification's propagation check.
        if settledDueAt > now then scheduleSettled(settledDueAt - now, settledReason) end
        if #reasons == 0 then reasons[1] = reason end
        for _, pendingReason in ipairs(reasons) do
            if not Roster.monitorEnabled then break end
            -- Once RequestScan succeeds, subsequent simultaneous requests would
            -- only hit scanPending. Retain the old next-request fallback on error.
            if Util.SafeCall(requestSettled, pendingReason) then break end
        end
        if token then monitor:Finish(token) end
    end)
end

function Roster.NotifyGuildContextChanged(reason)
    Store.RefreshGuildContext()
    Roster.RequestScan(0.08, reason or "guild-context")
    local now = GetTime and GetTime() or 0
    settledDueAt = now + 1.6
    settledReason = reason or "guild-context"
    settledReasons[#settledReasons + 1] = settledReason
    if not settledHandle then scheduleSettled(1.6, settledReason) end
end

local function scheduleDeferredPassive(delay)
    local now = GetTime and GetTime() or 0
    local dueAt = now + math.max(0.05, tonumber(delay) or 0.05)
    if Roster.passiveHandle and Roster.passiveDueAt > 0 and Roster.passiveDueAt <= dueAt then return false end
    if Roster.passiveHandle then Roster.passiveHandle:Cancel() end
    Roster.passiveDueAt = dueAt
    Roster.passiveHandle = Util.After(math.max(0.05, dueAt - now), function()
        Roster.passiveHandle = nil
        Roster.passiveDueAt = 0
        if not Roster.scanPending then
            Roster.metrics.deferredScans = (tonumber(Roster.metrics.deferredScans) or 0) + 1
            scheduleScan(0.05, false, "event-coalesced")
        end
    end)
    return true
end

function Roster.OnRosterUpdate()
    -- GUILD_ROSTER_UPDATE is a notification, not a request to call GuildRoster
    -- again. Calling GuildRoster from its own completion event caused a feedback
    -- loop on Warmane when another addon also refreshed the guild roster.
    --
    -- Several 3.3.5 addon suites poll the guild roster continuously. A complete
    -- GRM scan includes note parsing and relationship reconciliation, so doing it
    -- every 1-2 seconds produced visible frame pacing spikes even when our window
    -- was closed. Keep the UI responsive while open, but heavily coalesce passive
    -- background notifications while hidden. Explicit /grm scan and UI-open scans
    -- are unaffected.
    if Roster.scanPending then return false end
    local total = type(GetNumGuildMembers) == "function" and tonumber((GetNumGuildMembers(true))) or 0
    local previousTotal = tonumber(Roster.metrics.lastTotal) or 0
    if total ~= previousTotal then
        Roster.metrics.structuralEvents = (tonumber(Roster.metrics.structuralEvents) or 0) + 1
        if Roster.passiveHandle then
            Roster.passiveHandle:Cancel()
            Roster.passiveHandle = nil
            Roster.passiveDueAt = 0
        end
        return scheduleScan(0.08, false, "membership-count-changed")
    end

    local now = GetTime and GetTime() or 0
    local sinceLastStart = now - (tonumber(Roster.lastScanStartedAt) or 0)
    local uiVisible = GRM335.UI and GRM335.UI.frames and GRM335.UI.frames.main
        and GRM335.UI.frames.main:IsShown()
    local minimumInterval = uiVisible and 2.0 or 15.0
    if Roster.lastScanStartedAt > 0 and sinceLastStart < minimumInterval then
        Roster.metrics.coalescedEvents = (tonumber(Roster.metrics.coalescedEvents) or 0) + 1
        scheduleDeferredPassive(minimumInterval - sinceLastStart)
        return false
    end
    if Roster.passiveHandle then
        Roster.passiveHandle:Cancel()
        Roster.passiveHandle = nil
        Roster.passiveDueAt = 0
    end
    return scheduleScan(uiVisible and 0.2 or 0.6, false, "event")
end

local function buildFingerprint(records)
    local keys = {}
    for key in pairs(records) do keys[#keys + 1] = key end
    table.sort(keys)
    local material = {}
    for index = 1, #keys do
        local record = records[keys[index]]
        material[#material + 1] = table.concat({
            record.key,
            record.rankName,
            tostring(record.rankIndex),
            tostring(record.level),
            record.classFile,
            record.zone,
            record.publicNote,
            record.officerNote,
            record.online and "1" or "0",
            record.afkStatus,
            tostring(record.lastOnlineSeconds or ""),
        }, "\031")
    end
    return Util.HashHex(table.concat(material, "\030"))
end

local function buildSuggestionFingerprint(suggestions)
    local keys = {}
    for key in pairs(suggestions) do keys[#keys + 1] = key end
    table.sort(keys)
    local material = {}
    for index = 1, #keys do
        local suggestion = suggestions[keys[index]]
        material[#material + 1] = table.concat({
            keys[index],
            tostring(suggestion.mainKey or suggestion.mainName or ""),
            tostring(suggestion.source or ""),
            tostring(suggestion.format or ""),
            tostring(suggestion.confidence or 0),
        }, "\031")
    end
    return Util.HashHex(table.concat(material, "\030"))
end

local function recordsDiffer(old, current)
    if not old then return true end
    return old.name ~= current.name
        or old.rankName ~= current.rankName
        or tonumber(old.rankIndex) ~= tonumber(current.rankIndex)
        or tonumber(old.level) ~= tonumber(current.level)
        or old.class ~= current.class
        or old.classFile ~= current.classFile
        or old.zone ~= current.zone
        or old.publicNote ~= current.publicNote
        or old.officerNote ~= current.officerNote
        or old.online ~= current.online
        or old.afkStatus ~= current.afkStatus
        or tonumber(old.lastOnlineSeconds) ~= tonumber(current.lastOnlineSeconds)
        or old.status ~= "member"
end

local function hasPendingAutoSuggestion(sourceFilter)
    for characterKey, suggestion in pairs(Roster.noteSuggestions or {}) do
        if suggestion.source == sourceFilter
            and suggestion.autoApply
            and not suggestion.conflict
            and suggestion.mainKey
            and not Store.IsLinkSuppressed(characterKey, suggestionEvidence(suggestion)) then
            local sourcePerson = Store.GetPersonIdForCharacter(characterKey)
            local targetPerson = Store.GetPersonIdForCharacter(suggestion.mainKey)
            if targetPerson and sourcePerson ~= targetPerson then
                -- Mirror the established-main safety rule here. Besides avoiding
                -- unnecessary work on every passive scan, this prevents a known
                -- intentionally refused mapping from remaining perpetually pending.
                local sourceMain = sourcePerson and Store.GetMainKey(sourcePerson) or nil
                local sourceCharacters = sourcePerson and Store.GetCharactersForPerson(sourcePerson, true) or {}
                if sourceMain ~= characterKey or #sourceCharacters <= 1 then return true end
            end
        end
    end
    return false
end

function Roster.Scan(reason)
    local started = GetTime and GetTime() or 0
    Roster.lastScanStartedAt = started
    Roster.metrics.scans = Roster.metrics.scans + 1

    local guild = Store.RefreshGuildContext()
    if guild and GRM335.External and GRM335.External.MaterializeAll then
        GRM335.External.MaterializeAll(true)
    end
    if not guild then
        suggestionCacheGuild, suggestionCacheNames, suggestionCache = nil, nil, {}
        Roster.nameIndex = {}
        Roster.rankNames = {}
        GRM335.State.guildReady = false
        if GRM335.Permissions and GRM335.Permissions.Clear then GRM335.Permissions.Clear() end
        GRM335.Emit("ROSTER_UPDATED", 0, true)
        return false, "not in a guild"
    end
    if not GetNumGuildMembers or not GetGuildRosterInfo then return false, "guild API unavailable" end

    local total = tonumber((GetNumGuildMembers(true))) or 0
    Roster.metrics.lastTotal = total
    if total <= 0 then
        Roster.incompleteRetries = Roster.incompleteRetries + 1
        Roster.metrics.incompleteScans = Roster.metrics.incompleteScans + 1
        GRM335.State.guildReady = false
        if Roster.incompleteRetries <= 5 then scheduleScan(math.min(3, 0.6 + Roster.incompleteRetries * 0.45), true, "empty-retry") end
        return false, "guild roster data is not ready"
    end

    local now = Util.Now()
    local scanned = {}
    local orderedKeys = {}
    local rankNames = {}
    local selfName = Util.NormalizeName(UnitName("player"))
    local selfRankIndex = 99
    local validCount = 0

    for index = 1, total do
        local name, rankName, rankIndex, level, className, zone, publicNote, officerNote, online, status, classFile = GetGuildRosterInfo(index)
        if name and name ~= "" then
            validCount = validCount + 1
            local shortName = Util.ShortName(name)
            local key = Util.CharacterKey(shortName, guild.realm)
            local isOnline = online == true or online == 1
            local publicNoteText = tostring(publicNote or "")
            local officerNoteText = tostring(officerNote or "")
            local profileApi = GRM335.Profile
            local publicNoteGearScore = profileApi and profileApi.ParseGearScoreFromNote
                and profileApi.ParseGearScoreFromNote(publicNoteText) or 0
            local officerNoteGearScore = profileApi and profileApi.ParseGearScoreFromNote
                and profileApi.ParseGearScoreFromNote(officerNoteText) or 0
            local record = {
                key = key,
                name = shortName,
                fullName = name,
                rankName = tostring(rankName or ""),
                rankIndex = tonumber(rankIndex) or 99,
                level = tonumber(level) or 0,
                class = tostring(className or ""),
                classFile = inferClassFile(className, classFile),
                zone = tostring(zone or ""),
                publicNote = publicNoteText,
                officerNote = officerNoteText,
                noteGearScorePublic = tonumber(publicNoteGearScore) or 0,
                noteGearScoreOfficer = tonumber(officerNoteGearScore) or 0,
                online = isOnline,
                afkStatus = tostring(status or ""),
                rosterIndex = index,
                lastOnlineSeconds = lastOnlineSeconds(index, isOnline),
                lastSeenAt = now,
                status = "member",
            }
            scanned[key] = record
            orderedKeys[#orderedKeys + 1] = key
            rankNames[record.rankIndex] = record.rankName
            if Util.NormalizeName(shortName) == selfName then selfRankIndex = record.rankIndex end
        end
    end

    Roster.metrics.lastValidCount = validCount
    if validCount ~= total then
        Roster.incompleteRetries = Roster.incompleteRetries + 1
        Roster.metrics.incompleteScans = Roster.metrics.incompleteScans + 1
        GRM335.State.guildReady = false
        GRM335.Emit("ROSTER_SCAN_STATUS", "incomplete", validCount, total)
        if Roster.incompleteRetries <= 6 then scheduleScan(math.min(3.5, 0.75 + Roster.incompleteRetries * 0.5), true, "incomplete-retry") end
        return false, "guild roster response is incomplete", validCount
    end
    Roster.incompleteRetries = 0

    if GuildControlGetNumRanks and GuildControlGetRankName then
        local ok, rankCount = pcall(GuildControlGetNumRanks)
        if ok then
            for rankNumber = 1, tonumber(rankCount) or 0 do
                local nameOk, configuredName = pcall(GuildControlGetRankName, rankNumber)
                if nameOk and configuredName and configuredName ~= "" then rankNames[rankNumber - 1] = configuredName end
            end
        end
    end

    -- Build the complete character index first. Parsing notes in the first roster
    -- loop made recognition depend on whether the referenced main happened to be
    -- listed before the alt in the server response.
    local knownNames = {}
    local newNameIndex = {}
    for key, record in pairs(scanned) do
        local normalized = Util.NormalizeName(record.name)
        knownNames[normalized] = { key = key, name = record.name, dkpBank = GRM335.OfficerNote.Parse(record.officerNote).bank == true }
        newNameIndex[normalized] = key
    end
    for key, record in pairs(guild.roster) do
        if not scanned[key] and (record.status == "former" or record.status == "external") then
            local normalized = Util.NormalizeName(record.name)
            newNameIndex[normalized] = key
            if record.status == "external" then
                knownNames[normalized] = { key = key, name = record.name, external = true }
            end
        end
    end

    local suggestions = {}
    local reuseSuggestions = suggestionCacheGuild == guild and sameSuggestionNames(suggestionCacheNames, knownNames)
    local nextSuggestionCache = {}
    for key, record in pairs(scanned) do
        local cached = reuseSuggestions and suggestionCache[key]
        local suggestion
        if cached and cached.publicNote == record.publicNote and cached.officerNote == record.officerNote then
            suggestion = Util.DeepCopy(cached.suggestion)
            nextSuggestionCache[key] = cached
        else
            suggestion = parseAltSuggestion(record, knownNames)
            nextSuggestionCache[key] = {publicNote=record.publicNote,officerNote=record.officerNote,
                suggestion=Util.DeepCopy(suggestion)}
        end
        if suggestion then suggestions[key] = suggestion end
    end

    local fingerprint = buildFingerprint(scanned)
    local suggestionFingerprint = buildSuggestionFingerprint(suggestions)
    local firstRuntimeScan = Roster.lastScanAt == 0
    local initializedRoster = next(guild.roster) ~= nil
    local changed = firstRuntimeScan or fingerprint ~= Roster.lastFingerprint
    local suggestionsChanged = suggestionFingerprint ~= Roster.lastSuggestionFingerprint

    Store.BeginBatch()
    for index = 1, #orderedKeys do
        local key = orderedKeys[index]
        local record = scanned[key]
        local old = guild.roster[key]
        local observer=GRM335.Profile and GRM335.Profile.ReconcileNativeNote
        local publicHandled=observer and observer('public',key,record.publicNote)
        local officerHandled=observer and observer('officer',key,record.officerNote)
        if old then
            record.firstSeenAt = tonumber(old.firstSeenAt) or now
            if initializedRoster and recordsDiffer(old, record) then
                if old.status == "former" then Store.AddLocalAudit("roster.rejoin", record.name, record.name .. " returned to the guild roster") end
                auditChange(key, record.name, "rank", old.rankName, record.rankName)
                auditChange(key, record.name, "level", old.level, record.level)
                if not publicHandled then auditChange(key, record.name, "public note", old.publicNote, record.publicNote)end
                if not officerHandled then auditChange(key, record.name, "officer note", old.officerNote, record.officerNote)end
            end
        else
            record.firstSeenAt = now
            if initializedRoster then Store.AddLocalAudit("roster.join", record.name, record.name .. " appeared in the guild roster") end
        end
        guild.roster[key] = record
        Store.EnsureBootstrapCharacter(key, record.name)
    end

    for key, record in pairs(guild.roster) do
        if record.status == "member" and not scanned[key] then
            record.status = "former"
            record.leftAt = now
            record.online = false
            record.rosterIndex = nil
            newNameIndex[Util.NormalizeName(record.name)] = key
            changed = true
            if initializedRoster then Store.AddLocalAudit("roster.leave", record.name, record.name .. " disappeared from the guild roster") end
        end
    end
    Store.EndBatch()

    Roster.nameIndex = newNameIndex
    Roster.rankNames = rankNames
    Roster.selfRankIndex = selfRankIndex
    Roster.noteSuggestions = suggestions
    Roster.lastFingerprint = fingerprint
    Roster.lastSuggestionFingerprint = suggestionFingerprint
    Roster.lastScanAt = now
    Roster.InvalidateGroupMembership()
    GRM335.State.guildReady = true

    local finished = GetTime and GetTime() or started
    Roster.metrics.lastDurationMs = math.max(0, (finished - started) * 1000)
    if not changed and not suggestionsChanged then Roster.metrics.unchangedScans = Roster.metrics.unchangedScans + 1 end

    if GRM335.Permissions then GRM335.Permissions.Refresh(scanned, rankNames) end

    -- Officer Notes are the guild's administrative relationship source. Exact
    -- current-roster names, QDKP2 first-word mains and legacy explicit alt forms are applied
    -- when the relevant automatic publishing option is enabled. The
    -- safety checks in ApplyNoteSuggestion refuse conflicts, cycles and moving a
    -- main that already owns other linked characters.
    local automaticOfficerLinks = 0
    if Roster.CanEdit() and Store.GetSettings().autoLinkFromOfficerNotes and hasPendingAutoSuggestion("officer") then
        automaticOfficerLinks = Roster.ApplyNoteSuggestions(true, "officer", true, true)
        Roster.metrics.automaticOfficerLinks = (tonumber(Roster.metrics.automaticOfficerLinks) or 0) + automaticOfficerLinks
    end
    local automaticPublicLinks = 0
    if Roster.CanEdit() and Store.GetSettings().autoLinkFromNotes and hasPendingAutoSuggestion("public") then
        automaticPublicLinks = Roster.ApplyNoteSuggestions(true, "public", true, true)
    end
    if automaticOfficerLinks + automaticPublicLinks > 0 and GRM335.Sync then
        GRM335.Sync.MarkDirty("P")
    end

    if changed or suggestionsChanged or firstRuntimeScan or automaticOfficerLinks + automaticPublicLinks > 0 then
        GRM335.Emit("ROSTER_UPDATED", total, changed, suggestionsChanged)
    else
        GRM335.Emit("ROSTER_SCAN_STATUS", "unchanged", total, total)
    end
    if automaticOfficerLinks > 0 then
        GRM335.Print("automatically linked " .. tostring(automaticOfficerLinks) .. " alt(s) from authoritative Officer Notes")
    end
    suggestionCacheGuild, suggestionCacheNames, suggestionCache = guild, knownNames, nextSuggestionCache
    return true, nil, total
end

function Roster.GetNoteSuggestion(character)
    local key = Roster.ResolveCharacterKey(character) or character
    return key and Roster.noteSuggestions[key] or nil
end

function Roster.GetSuggestionEvidence(character)
    local key = Roster.ResolveCharacterKey(character) or character
    local suggestion = key and Roster.noteSuggestions[key] or nil
    return suggestionEvidence(suggestion), suggestion
end

function Roster.IsSuggestionSuppressed(character)
    local key = Roster.ResolveCharacterKey(character) or character
    local suggestion = key and Roster.noteSuggestions[key] or nil
    local evidence = suggestionEvidence(suggestion)
    return evidence ~= nil and Store.IsLinkSuppressed(key, evidence) or false
end

function Roster.GetSuggestionSummary()
    local result = { total = 0, resolved = 0, unresolved = 0, autoApplicable = 0 }
    for characterKey, suggestion in pairs(Roster.noteSuggestions) do
        result.total = result.total + 1
        if suggestion.resolved then result.resolved = result.resolved + 1 else result.unresolved = result.unresolved + 1 end
        if suggestion.autoApply and not Store.IsLinkSuppressed(characterKey, suggestionEvidence(suggestion)) then result.autoApplicable = result.autoApplicable + 1 end
    end
    return result
end

local function resolveSuggestionRoot(characterKey, automaticOnly)
    local suggestion = characterKey and Roster.noteSuggestions[characterKey]
    if not suggestion or not suggestion.mainKey then return nil, suggestion, "suggested main is not a current or verified external character" end
    local targetKey = suggestion.mainKey
    local seen = { [characterKey] = true }
    local cycleDetected = false

    -- Follow safe main/alt chains before applying the link. Without this, an alt
    -- pointing to another alt could land in a temporary bootstrap person when
    -- pairs() happened to process it before the intermediate alt.
    while targetKey do
        if seen[targetKey] then
            cycleDetected = true
            break
        end
        seen[targetKey] = true

        local parent = Roster.noteSuggestions[targetKey]
        if not parent or not parent.mainKey or parent.conflict then break end
        if automaticOnly and not parent.autoApply then break end
        targetKey = parent.mainKey
    end
    if cycleDetected then return nil, suggestion, "cyclic guild-note relationship" end
    return targetKey, suggestion, nil
end

function Roster.ApplyNoteSuggestion(character, automaticOnly, linkContext)
    local characterKey = Roster.ResolveCharacterKey(character) or character
    local suggestion = characterKey and Roster.noteSuggestions[characterKey]
    if not suggestion then return nil, "no guild-note suggestion for this character" end
    if automaticOnly and not suggestion.autoApply then return nil, "suggestion requires manual confirmation" end
    if automaticOnly and suggestion.conflict then return nil, "conflicting Guild Note and Officer Note relationships" end
    local evidence = suggestionEvidence(suggestion)
    if automaticOnly and evidence and Store.IsLinkSuppressed(characterKey, evidence) then
        return nil, "detected relationship was manually rejected"
    end
    if not automaticOnly and evidence and Store.IsLinkSuppressed(characterKey, evidence) then
        Store.SetLinkSuppression(characterKey, nil)
    end
    local targetKey, _, rootError = resolveSuggestionRoot(characterKey, automaticOnly)
    if not targetKey then return nil, rootError end
    local targetPerson = Store.GetPersonIdForCharacter(targetKey)
    if not targetPerson then return nil, "suggested main has no person record" end
    local observedOfficerLink = automaticOnly and suggestion.source == "officer"
        and Roster.CanViewOfficerNotes() and suggestion.autoApply and suggestion.resolved
    if not observedOfficerLink and GRM335.GuildStructure and GRM335.GuildStructure.ValidateTargetPerson then
        local allowed, reason = GRM335.GuildStructure.ValidateTargetPerson(targetPerson)
        if not allowed then return nil, reason end
    end
    local sourcePerson = Store.GetPersonIdForCharacter(characterKey)
    if sourcePerson == targetPerson then return nil, "already linked" end

    if automaticOnly and sourcePerson then
        local sourceCharacters = Store.GetLinkContextCharacters(linkContext, sourcePerson)
        local sourceMain = Store.GetMainKey(sourcePerson)
        -- Never dismantle an established multi-character group merely because
        -- somebody later typed another guild member's name into its main's note.
        -- Fresh bootstrap records and ordinary alt records remain safe to move.
        if sourceMain == characterKey and #sourceCharacters > 1 then
            return nil, "automatic linking will not move a main that already owns linked alts"
        end
    end
    linkContext = linkContext or {}
    linkContext.noteSuggestion = true
    linkContext.observedOfficerLink = observedOfficerLink
    return Store.LinkCharacter(characterKey, targetPerson, linkContext)
end

function Roster.ApplyNoteSuggestions(automaticOnly, sourceFilter, silent, suppressLiveSync)
    local changed = 0
    local linkContext = Store.CreateLinkContext(suppressLiveSync)
    if linkContext then linkContext.noteSuggestion = true end
    Store.BeginBatch()
    for characterKey, suggestion in pairs(Roster.noteSuggestions) do
        local sourceMatches = not sourceFilter or suggestion.source == sourceFilter
        if sourceMatches and suggestion.mainKey and (not automaticOnly or suggestion.autoApply) then
            local operation = Roster.ApplyNoteSuggestion(characterKey, automaticOnly, linkContext)
            if operation then changed = changed + 1 end
        end
    end
    Store.EndBatch()
    if changed > 0 and not silent then GRM335.Print("linked " .. tostring(changed) .. " alt(s) from guild notes") end
    return changed
end

function Roster.ResolveCharacterKey(name)
    local value = tostring(name or "")
    if string.find(value, ":", 1, true) then
        local guild = Store.GetGuild()
        local canonical = Util.NormalizeCharacterKey(value, guild and guild.realm)
        if guild and guild.roster[canonical] then return canonical end
    end
    local normalized = Util.NormalizeName(value)
    if normalized == "" then return nil end
    local indexed = Roster.nameIndex[normalized]
    if indexed then return indexed end
    local guild = Store.GetGuild()
    if guild then
        for key, record in pairs(guild.roster) do
            if Util.NormalizeName(record.name) == normalized then return key end
        end
    end
    return nil
end

function Roster.FindCharacterMatches(query, limit, excludeCharacter)
    local text = Util.NormalizeName(query)
    local maximum = math.max(1, math.floor(tonumber(limit) or 8))
    local excludeKey = excludeCharacter and (Roster.ResolveCharacterKey(excludeCharacter) or excludeCharacter) or nil
    local prefixMatches = {}
    local containsMatches = {}
    local guild = Store.GetGuild()
    if not guild or text == "" then return prefixMatches end

    for key, record in pairs(guild.roster) do
        if key ~= excludeKey and (record.status == "member" or record.status == "external") then
            local normalizedName = Util.NormalizeName(record.name)
            local item = {
                key = key,
                name = record.name,
                rankName = record.rankName,
                status = record.status,
                externalGuild = record.externalGuild,
                personId = Store.GetPersonIdForCharacter(key),
            }
            if string.sub(normalizedName, 1, string.len(text)) == text then
                prefixMatches[#prefixMatches + 1] = item
            elseif string.find(normalizedName, text, 1, true) then
                containsMatches[#containsMatches + 1] = item
            end
        end
    end

    local function compare(left, right)
        local leftName = string.lower(tostring(left.name or ""))
        local rightName = string.lower(tostring(right.name or ""))
        if leftName ~= rightName then return leftName < rightName end
        return tostring(left.key or "") < tostring(right.key or "")
    end
    table.sort(prefixMatches, compare)
    table.sort(containsMatches, compare)

    local result = {}
    for index = 1, #prefixMatches do
        result[#result + 1] = prefixMatches[index]
        if #result >= maximum then return result end
    end
    for index = 1, #containsMatches do
        result[#result + 1] = containsMatches[index]
        if #result >= maximum then break end
    end
    return result
end

function Roster.GetRecord(character)
    local guild = Store.GetGuild()
    if not guild then return nil end
    local key = Roster.ResolveCharacterKey(character) or character
    return guild.roster[key]
end

function Roster.CanViewOfficerNotes()
    if not CanViewOfficerNote then return false end
    local ok, allowed = pcall(CanViewOfficerNote)
    if not ok then return false end
    return allowed == true or allowed == 1
end

function Roster.GetRankName(rankIndex)
    return Roster.rankNames[tonumber(rankIndex)] or ("Rank " .. tostring(rankIndex or "?"))
end

function Roster.GetRankChoices()
    local result = {}
    for rankIndex, rankName in pairs(Roster.rankNames) do result[#result + 1] = { index = rankIndex, name = rankName } end
    table.sort(result, function(left, right) return left.index < right.index end)
    return result
end

function Roster.CanEdit()
    return GRM335.Permissions and GRM335.Permissions.Can("ManageMainAlt") or false
end
function Roster.IsTrustedSender(sender)
    local allowed=GRM335.Permissions and GRM335.Permissions.Can("ReadPublic",sender)
    return allowed == true, allowed and nil or "Not a current native guild member", Roster.GetRecord(sender)
end
function Roster.GetOnlineTrustedPeers()
    local result={}
    if not GRM335.Permissions then return result end
    for key in pairs(GRM335.Permissions.native) do
        local member=GRM335.Permissions.Member(key)
        if member and member.online and Util.NormalizeName(member.name)~=Util.NormalizeName(Util.PlayerName()) then
            result[#result+1]=member.name
        end
    end
    table.sort(result)
    return result
end


function Roster.InvalidateGroupMembership()
    Roster.groupMembershipDirty = true
end

local function addGroupUnit(target, unit)
    if not UnitExists or not UnitExists(unit) then return end
    if UnitIsPlayer and not UnitIsPlayer(unit) then return end
    local name = UnitName and UnitName(unit) or nil
    if not name or name == "" then return end
    local key = Roster.ResolveCharacterKey(name)
        or Util.NormalizeCharacterKey(name, GRM335.State.realm)
    if key and key ~= "" then target[key] = true end
end

function Roster.GetGroupMembership()
    if not Roster.groupMembershipDirty and Roster.groupMembership then
        return Roster.groupMembership
    end

    local party, raid = {}, {}
    local raidCount = GetNumRaidMembers and math.max(0, tonumber(GetNumRaidMembers()) or 0) or 0
    local partyCount = GetNumPartyMembers and math.max(0, tonumber(GetNumPartyMembers()) or 0) or 0
    local mode = "solo"

    if raidCount > 0 then
        mode = "raid"
        addGroupUnit(raid, "player")
        for index = 1, math.min(40, raidCount) do addGroupUnit(raid, "raid" .. tostring(index)) end
    elseif partyCount > 0 then
        mode = "party"
        addGroupUnit(party, "player")
        for index = 1, math.min(4, partyCount) do addGroupUnit(party, "party" .. tostring(index)) end
    end

    local generation = tonumber(Roster.groupMembership and Roster.groupMembership.generation) or 0
    Roster.groupMembership = {
        party = party,
        raid = raid,
        mode = mode,
        generation = generation + 1,
    }
    Roster.groupMembershipDirty = false
    return Roster.groupMembership
end

function Roster.IsCharacterInParty(character)
    local key = Roster.ResolveCharacterKey(character) or character
    return key ~= nil and Roster.GetGroupMembership().party[key] == true
end

function Roster.IsCharacterInRaid(character)
    local key = Roster.ResolveCharacterKey(character) or character
    return key ~= nil and Roster.GetGroupMembership().raid[key] == true
end

function Roster.GetAllCurrentCharacters()
    local guild = Store.GetGuild()
    local result = {}
    if guild then
        for key, record in pairs(guild.roster) do
            if record.status == "member" then result[#result + 1] = { key = key, record = record } end
        end
    end
    table.sort(result, function(left, right) return string.lower(left.record.name) < string.lower(right.record.name) end)
    return result
end

function Roster.GetLastOnlineText(record)
    if not record then return "-" end
    if record.status == "external" then
        return record.externalGuild and record.externalGuild ~= ""
            and ("External - " .. record.externalGuild) or "External - not in guild"
    end
    if record.online then return "Online" end
    if record.status == "former" then return record.leftAt and ("Left " .. Util.FormatDate(record.leftAt, false)) or "Former" end
    if record.lastOnlineSeconds == nil then return "Unknown" end
    return Util.FormatDuration(record.lastOnlineSeconds) .. " ago"
end

function Roster.GetLastOnlineCompactText(record)
    if not record then return "-" end
    if record.status == "external" then return "External" end
    if record.online then return "Online" end
    if record.status == "former" then return "Former" end
    local seconds = tonumber(record.lastOnlineSeconds)
    if seconds == nil then return "-" end
    if seconds < 3600 then return tostring(math.max(1, math.floor(seconds / 60))) .. "m" end
    if seconds < 86400 then return tostring(math.floor(seconds / 3600)) .. "h" end
    if seconds < 30 * 86400 then return tostring(math.floor(seconds / 86400)) .. "d" end
    if seconds < 365 * 86400 then return tostring(math.floor(seconds / (30 * 86400))) .. "mo" end
    return tostring(math.floor(seconds / (365 * 86400))) .. "y"
end

function Roster.GetPersonDetails(personId, visibleGroup)
    local guild = Store.GetGuild()
    local person = guild and guild.persons[personId]
    if not person then return nil end
    local characters = visibleGroup and visibleGroup.characters or Store.GetCharactersForPerson(personId, true)
    local details = {
        id = personId,
        displayName = Store.GetDisplayName(personId),
        mainKey = visibleGroup and visibleGroup.mainKey or Store.GetMainKey(personId),
        note = Store.GetField(person, "note", ""),
        status = Store.GetField(person, "status", "active"),
        tags = Store.GetTags(personId),
        warnings = Store.GetWarnings(personId, true),
        characters = {},
    }
    for index = 1, #characters do
        details.characters[#details.characters + 1] = {
            key = characters[index],
            record = guild.roster[characters[index]],
            isMain = characters[index] == details.mainKey,
            suggestion = Roster.noteSuggestions[characters[index]],
        }
    end
    table.sort(details.characters, function(left, right)
        if left.isMain ~= right.isMain then return left.isMain end
        local function statusOrder(record)
            if record and record.status == "member" then return 1 end
            if record and record.status == "external" then return 2 end
            return 3
        end
        local leftOrder, rightOrder = statusOrder(left.record), statusOrder(right.record)
        if leftOrder ~= rightOrder then return leftOrder < rightOrder end
        local leftName = string.lower(left.record and left.record.name or left.key)
        local rightName = string.lower(right.record and right.record.name or right.key)
        return leftName < rightName
    end)
    return details
end

function Roster.GetMetrics()
    local result = Util.DeepCopy(Roster.metrics)
    result.pending = Roster.scanPending
    result.lastScanAt = Roster.lastScanAt
    result.suggestions = Roster.GetSuggestionSummary()
    return result
end
