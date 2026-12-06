if not GRM335 or not GRM335.Enabled then return end

local Util = GRM335.Util
local Json = GRM335.Json
local Store = {}
GRM335.Store = Store
GRM335.Modules.Store = true

-- Runtime-only derived indexes. They deliberately live outside SavedVariables:
-- rebuilding them is cheap compared with saving duplicated indexes on logout,
-- and it keeps the persistent schema stable across this performance release.
local runtimeCaches = {}
-- Guild shape normalization is a load/migration concern, not a hot-path concern.
-- The RC3 implementation walked every person record from every GetGuild() call;
-- callers such as GetDisplayName() made roster rendering quadratic on large guilds.
-- Weak keys keep this marker runtime-only and allow old guild tables to be collected.
local shapedGuilds = setmetatable({}, { __mode = "k" })
local batchDepth = 0
local deferredDataChanges = {}
local deferredAuditChanged = false
local dirtyAuditGuilds = {}
local dirtyJournalGuilds = {}
local finalizeAudit
local finalizeJournal

local DEFAULT_SETTINGS = {
    debug = false,
    syncEnabled = true,
    autoSync = true,
    includeFormer = false,
    includeOfficerNotesInSearch = true,
    autoLinkFromNotes = false,
    autoLinkFromOfficerNotes = false,
    guildWritesEnabled = false,
    profileCaptureEnabled = true,
    profileCaptureMouseover = false,
    profileCaptureTarget = false,
    profileAutoUpdatePublicNote = false,
    profileAutoUpdateAltOfficerNote = false,
    profileOverwriteUnmanagedNotes = false,
    armoryUrlTemplate = "https://armory.warmane.com/character/{CHARACTER}/{REALM}/summary",
    minimap = true,
    maxAuditEntries = 1200,
    maxJournalEntries = 1200,
    maxConflicts = 200,
    syncInterval = 300,
}

local function copyDefaults(target, defaults)
    for key, value in pairs(defaults) do
        if target[key] == nil then target[key] = Util.DeepCopy(value) end
    end
end

local function bootstrapRevision()
    return { c = 0, n = "bootstrap" }
end

local function makeVersioned(value, revision, at, by, deleted)
    return {
        v = Util.DeepCopy(value),
        r = Util.DeepCopy(revision or bootstrapRevision()),
        at = tonumber(at) or 0,
        by = tostring(by or "system"),
        d = deleted == true,
    }
end

local function valuesEqual(left, right)
    local leftType, rightType = type(left), type(right)
    if leftType ~= rightType then return false end
    if leftType ~= "table" then return left == right end
    local okLeft, leftJson = pcall(Json.Encode, left)
    local okRight, rightJson = pcall(Json.Encode, right)
    return okLeft and okRight and leftJson == rightJson
end

local function ensurePersonShape(person, personId)
    person = person or {}
    person.id = person.id or personId
    person.fields = person.fields or {}
    person.tags = person.tags or {}
    person.warnings = person.warnings or {}
    person.deleted = person.deleted or makeVersioned(false, bootstrapRevision(), 0, "system", false)
    person.createdAt = tonumber(person.createdAt) or Util.Now()
    person.createdBy = tostring(person.createdBy or "system")
    return person
end

local function ensureGuildShape(guild, guildKey, guildName, realm)
    guild = guild or {}
    guild.key = guildKey
    guild.name = tostring(guildName or guild.name or "")
    guild.realm = tostring(realm or guild.realm or GetRealmName() or "")
    guild.persons = guild.persons or {}
    guild.links = guild.links or {}
    guild.linkSuppressions = guild.linkSuppressions or {}
    guild.roster = guild.roster or {}
    guild.profiles = guild.profiles or {}
    guild.audit = guild.audit or {}
    guild.auditIds = guild.auditIds or {}
    guild.journal = guild.journal or {}
    guild.seenOps = guild.seenOps or {}
    guild.seenOrder = guild.seenOrder or {}
    guild.peers = guild.peers or {}
    guild.conflicts = guild.conflicts or {}
    guild.localAuditCounter = tonumber(guild.localAuditCounter) or 0
    guild.cacheRevision = tonumber(guild.cacheRevision) or 0
    guild.createdAt = tonumber(guild.createdAt) or Util.Now()
    for personId, person in pairs(guild.persons) do
        guild.persons[personId] = ensurePersonShape(person, personId)
    end
    return guild
end

local function getGuildIdentity()
    local guildName = GetGuildInfo and GetGuildInfo("player") or nil
    if not guildName or guildName == "" then return nil, nil, nil end
    local realm = GetRealmName and GetRealmName() or "UnknownRealm"
    return Util.GuildKey(guildName, realm), guildName, realm
end

local function buildNodeId(extraEntropy)
    local player = Util.PlayerName()
    local realm = GetRealmName and GetRealmName() or "realm"
    local seed = player .. ":" .. realm .. ":" .. tostring(Util.Now()) .. ":"
        .. tostring(GetTime and GetTime() or 0) .. ":" .. tostring(extraEntropy or "")
    return string.upper(Util.NormalizeName(player)) .. "-" .. Util.HashHex(seed)
end

function Store.Initialize()
    GRM335DB = GRM335DB or {}
    GRM335CharDB = GRM335CharDB or {}
    GRM335DB.schema = tonumber(GRM335DB.schema) or GRM335.SchemaVersion
    GRM335DB.nodeId = tostring(GRM335DB.nodeId or buildNodeId())
    GRM335DB.clock = tonumber(GRM335DB.clock) or 0
    GRM335DB.settings = GRM335DB.settings or {}
    GRM335DB.guilds = GRM335DB.guilds or {}
    -- This historical global cache has no guild provenance and cannot be safely migrated.
    GRM335DB.rc11Detected = nil
    copyDefaults(GRM335DB.settings, DEFAULT_SETTINGS)
    GRM335CharDB.window = GRM335CharDB.window or {}
    local legacyMinimap = GRM335CharDB.rc11Minimap
    GRM335CharDB.minimapAngle = tonumber(GRM335CharDB.minimapAngle) or tonumber(type(legacyMinimap)=="table" and legacyMinimap.angle) or 220
    GRM335.State.initialized = true
    Store.RefreshGuildContext()
end

function Store.RefreshGuildContext()
    if not GRM335DB then return nil end
    local guildKey, guildName, realm = getGuildIdentity()
    local previousKey = GRM335.State.guildKey
    GRM335.State.guildKey = guildKey
    GRM335.State.guildName = guildName
    GRM335.State.realm = realm
    GRM335.State.guildReady = guildKey ~= nil
    if not guildKey then
        if previousKey ~= guildKey then GRM335.Emit("GUILD_CONTEXT_CHANGED", previousKey, guildKey) end
        return nil
    end

    local guild = GRM335DB.guilds[guildKey]
    if not guild or not shapedGuilds[guild] then
        guild = ensureGuildShape(guild, guildKey, guildName, realm)
        GRM335DB.guilds[guildKey] = guild
        shapedGuilds[guild] = true
    else
        -- Identity fields can change after a guild rename or realm-normalization
        -- fix, but this update is O(1) and does not rewalk every person.
        guild.key = guildKey
        guild.name = tostring(guildName or guild.name or "")
        guild.realm = tostring(realm or guild.realm or "")
    end
    if previousKey ~= guildKey then GRM335.Emit("GUILD_CONTEXT_CHANGED", previousKey, guildKey) end
    return guild
end

-- <summary>Validate the active saved context against the native player guild at each write boundary.</summary>
function Store.IsLiveGuild()
    local key=getGuildIdentity()
    return key~=nil and key==GRM335.State.guildKey
end

-- <summary>Apply the local per-guild synchronization pause independently of global preferences.</summary>
function Store.IsSyncEnabled()
    local guild=Store.GetGuild()
    return Store.IsLiveGuild() and guild and not guild.localSyncPaused and Store.GetSettings().syncEnabled
end

function Store.GetGuild()
    if not GRM335DB then return nil end
    local guildKey = GRM335.State.guildKey
    if not guildKey then return Store.RefreshGuildContext() end
    local guild = GRM335DB.guilds[guildKey]
    if not guild then return Store.RefreshGuildContext() end
    if not shapedGuilds[guild] then
        guild = ensureGuildShape(guild, guildKey, GRM335.State.guildName, GRM335.State.realm)
        GRM335DB.guilds[guildKey] = guild
        shapedGuilds[guild] = true
    end
    return guild
end

function Store.GetSettings()
    if not GRM335DB then Store.Initialize() end
    return GRM335DB.settings
end

function Store.GuildWritesEnabled()
    return Store.GetSettings().guildWritesEnabled == true
end

function Store.RegenerateNodeId(reason)
    if not GRM335DB then return nil end
    local previous = tostring(GRM335DB.nodeId or "")
    local entropy = previous .. ":" .. tostring(GRM335DB.clock or 0) .. ":" .. tostring(reason or "collision")
    local replacement = buildNodeId(entropy)
    if replacement == previous then replacement = replacement .. "-" .. Util.HashHex(entropy .. ":retry") end
    GRM335DB.nodeId = replacement
    GRM335DB.nodeRegeneratedAt = Util.Now()
    Store.AddLocalAudit("sync.node", replacement, "Regenerated synchronization node ID after " .. tostring(reason or "collision"))
    GRM335.Emit("SYNC_STATUS")
    return replacement, previous
end

function Store.NextRevision()
    GRM335DB.clock = (tonumber(GRM335DB.clock) or 0) + 1
    return { c = GRM335DB.clock, n = GRM335DB.nodeId }
end

function Store.ObserveRevision(revision)
    if not GRM335DB or not revision then return end
    local counter = tonumber(revision.c) or 0
    if counter > (tonumber(GRM335DB.clock) or 0) then GRM335DB.clock = counter end
end

function Store.NewId(prefix)
    local revision = Store.NextRevision()
    return tostring(prefix or "ID") .. "-" .. Util.HashHex(tostring(revision.n) .. ":" .. tostring(revision.c)), revision
end

local function invalidate(guild)
    guild.cacheRevision = (tonumber(guild.cacheRevision) or 0) + 1
    guild.cachedDigest = nil
    guild.cachedSyncJson = nil
    runtimeCaches[guild.key] = nil
    if batchDepth > 0 then
        deferredDataChanges[guild.key] = guild.cacheRevision
    else
        GRM335.Emit("DATA_CHANGED", guild.cacheRevision)
    end
end

function Store.BeginBatch()
    batchDepth = batchDepth + 1
end

function Store.EndBatch()
    if batchDepth <= 0 then
        batchDepth = 0
        return
    end
    batchDepth = batchDepth - 1
    if batchDepth > 0 then return end
    local audits = dirtyAuditGuilds
    local journals = dirtyJournalGuilds
    dirtyAuditGuilds = {}
    dirtyJournalGuilds = {}
    if finalizeAudit then for _, guild in pairs(audits) do finalizeAudit(guild) end end
    if finalizeJournal then for _, guild in pairs(journals) do finalizeJournal(guild) end end

    local pending = deferredDataChanges
    deferredDataChanges = {}
    for _, revision in pairs(pending) do
        GRM335.Emit("DATA_CHANGED", revision)
    end
    if deferredAuditChanged then
        deferredAuditChanged = false
        GRM335.Emit("AUDIT_CHANGED")
    end
end

local function getRuntimeCache(guild)
    if not guild then return nil end
    local revision = tostring(guild.cacheRevision or 0) .. ":" .. tostring(GRM335.Permissions and GRM335.Permissions.generation or 0)
    local cache = runtimeCaches[guild.key]
    if cache and cache.revision == revision then return cache end

    cache = {
        revision = revision,
        charactersByPerson = {},
        tagsByPerson = {},
        warningsByPerson = {},
        warningSummaryByPerson = {},
        statistics = { persons = 0, characters = 0, warnings = 0, activeWarnings = 0 },
    }

    for characterKey, link in pairs(guild.links or {}) do
        if link and not link.d and link.v then
            local personId = tostring(link.v)
            local characters = cache.charactersByPerson[personId]
            if not characters then
                characters = {}
                cache.charactersByPerson[personId] = characters
            end
            characters[#characters + 1] = characterKey
            cache.statistics.characters = cache.statistics.characters + 1
        end
    end

    for personId, characters in pairs(cache.charactersByPerson) do
        table.sort(characters, function(left, right)
            local leftRecord, rightRecord = guild.roster[left], guild.roster[right]
            local leftName = string.lower(leftRecord and leftRecord.name or left)
            local rightName = string.lower(rightRecord and rightRecord.name or right)
            if leftName == rightName then return tostring(left) < tostring(right) end
            return leftName < rightName
        end)

        local person = guild.persons[personId]
        local deleted = person and person.deleted and (person.deleted.d or person.deleted.v == true)
        if person and not deleted and #characters > 0 then
            cache.statistics.persons = cache.statistics.persons + 1

            local tags = {}
            for _, wrapper in pairs(person.tags or {}) do
                if wrapper and not wrapper.d and wrapper.v then tags[#tags + 1] = tostring(wrapper.v) end
            end
            table.sort(tags, function(left, right) return string.lower(left) < string.lower(right) end)
            cache.tagsByPerson[personId] = tags

            local warnings = {}
            local activeCount, maximumSeverity = 0, 0
            for warningId, wrapper in pairs((not GRM335.Permissions or GRM335.Permissions.Can("ReadWarnings")) and person.warnings or {}) do
                if wrapper and not wrapper.d and wrapper.v then
                    local warning = {}
                    for key, value in pairs(wrapper.v) do warning[key] = value end
                    warning.id = warning.id or warningId
                    warnings[#warnings + 1] = warning
                    cache.statistics.warnings = cache.statistics.warnings + 1
                    if warning.status ~= "resolved" then
                        activeCount = activeCount + 1
                        cache.statistics.activeWarnings = cache.statistics.activeWarnings + 1
                        maximumSeverity = math.max(maximumSeverity, tonumber(warning.severity) or 0)
                    end
                end
            end
            table.sort(warnings, function(left, right)
                local leftActive = left.status ~= "resolved"
                local rightActive = right.status ~= "resolved"
                if leftActive ~= rightActive then return leftActive end
                local leftSeverity, rightSeverity = tonumber(left.severity) or 0, tonumber(right.severity) or 0
                if leftSeverity ~= rightSeverity then return leftSeverity > rightSeverity end
                local leftAt = tonumber(left.modifiedAt or left.createdAt) or 0
                local rightAt = tonumber(right.modifiedAt or right.createdAt) or 0
                if leftAt ~= rightAt then return leftAt > rightAt end
                return tostring(left.id) < tostring(right.id)
            end)
            cache.warningsByPerson[personId] = warnings
            cache.warningSummaryByPerson[personId] = { active = activeCount, maximum = maximumSeverity, total = #warnings }
        end
    end

    runtimeCaches[guild.key] = cache
    return cache
end

local function recordConflict(guild, entity, key, localValue, incomingValue, localRevision, incomingRevision, sender)
    local conflicts = guild.conflicts
    conflicts[#conflicts + 1] = {
        at = Util.Now(),
        entity = tostring(entity or ""),
        key = tostring(key or ""),
        localValue = Util.DeepCopy(localValue),
        incomingValue = Util.DeepCopy(incomingValue),
        localRevision = Util.DeepCopy(localRevision),
        incomingRevision = Util.DeepCopy(incomingRevision),
        sender = tostring(sender or ""),
    }
    local maximum = Store.GetSettings().maxConflicts or 200
    while #conflicts > maximum do table.remove(conflicts, 1) end
    GRM335.Emit("CONFLICT_CHANGED")
end

local function applyVersioned(guild, container, key, incoming, entity, sender)
    if type(incoming) ~= "table" or type(incoming.r) ~= "table" then return false end
    Store.ObserveRevision(incoming.r)
    local current = container[key]
    local comparison = Util.CompareRevision(current and current.r, incoming.r)
    if current and comparison == 0 then
        if current.d ~= incoming.d or not valuesEqual(current.v, incoming.v) then
            recordConflict(guild, entity, key, current.v, incoming.v, current.r, incoming.r, sender)
        end
        return false
    end
    if current and tonumber(current.r and current.r.c) == tonumber(incoming.r.c)
        and tostring(current.r and current.r.n or "") ~= tostring(incoming.r.n or "")
        and (current.d ~= incoming.d or not valuesEqual(current.v, incoming.v)) then
        recordConflict(guild, entity, key, current.v, incoming.v, current.r, incoming.r, sender)
    end
    if not current or comparison < 0 then
        container[key] = Util.DeepCopy(incoming)
        return true
    end
    return false
end

finalizeAudit = function(guild)
    if not guild or not guild.audit then return end
    table.sort(guild.audit, function(left, right)
        local leftAt, rightAt = tonumber(left.at) or 0, tonumber(right.at) or 0
        if leftAt == rightAt then
            local ln,ls=tostring(left.id):match('^[AL]:(.-):(%d+)$')
            local rn,rs=tostring(right.id):match('^[AL]:(.-):(%d+)$')
            if ln or rn then
                if not ln then return false end
                if not rn then return true end
                if ln~=rn then return ln<rn end
                if tonumber(ls)~=tonumber(rs)then return tonumber(ls)<tonumber(rs)end
            end
            return tostring(left.id) < tostring(right.id)
        end
        return leftAt < rightAt
    end)
    local maximum = tonumber(Store.GetSettings().maxAuditEntries) or 1200
    local excess = #guild.audit - maximum
    if excess > 0 then
        for index = 1, excess do
            local removed = guild.audit[index]
            if removed then guild.auditIds[removed.id] = nil end
        end
        local oldLength = #guild.audit
        for index = 1, maximum do guild.audit[index] = guild.audit[index + excess] end
        for index = maximum + 1, oldLength do guild.audit[index] = nil end
    end
end

local function sameNoteTransition(left, right)
    if type(left) ~= "table" or type(right) ~= "table" then return false end
    if not left.noteKind or not right.noteKind then return false end
    return tostring(left.noteKind) == tostring(right.noteKind)
        and Util.NormalizeCharacterKey(left.characterKey or left.entity, GRM335.State.realm)
            == Util.NormalizeCharacterKey(right.characterKey or right.entity, GRM335.State.realm)
        and tostring(left.before or "") == tostring(right.before or "")
        and tostring(left.after or "") == tostring(right.after or "")
end

local function removeSupersededObservedNoteAudits(guild, incoming)
    if not incoming or incoming.actorKnown ~= true or not incoming.noteKind then return end
    local incomingAt = tonumber(incoming.at) or Util.Now()
    for index = #guild.audit, 1, -1 do
        local existing = guild.audit[index]
        if existing and existing.localOnly and existing.actorKnown ~= true
            and sameNoteTransition(existing, incoming)
            and math.abs((tonumber(existing.at) or incomingAt) - incomingAt) <= 120 then
            guild.auditIds[existing.id] = nil
            table.remove(guild.audit, index)
        end
        if existing and existing.noteKind==incoming.noteKind and existing.characterKey==incoming.characterKey then break end
    end
end

local function hasRecentExactNoteAudit(guild, incoming)
    if not incoming or incoming.actorKnown == true or not incoming.noteKind then return false end
    local incomingAt = tonumber(incoming.at) or Util.Now()
    for index = #guild.audit, math.max(1, #guild.audit - 100), -1 do
        local existing = guild.audit[index]
        if existing and existing.actorKnown == true and sameNoteTransition(existing, incoming)
            and math.abs((tonumber(existing.at) or incomingAt) - incomingAt) <= 120 then
            return true
        end
        if existing and existing.noteKind==incoming.noteKind and existing.characterKey==incoming.characterKey then return false end
    end
    return false
end

local function addAuditRaw(guild, entry)
    if not entry or not entry.id or guild.auditIds[entry.id] then return false end
    if hasRecentExactNoteAudit(guild, entry) then return false end
    removeSupersededObservedNoteAudits(guild, entry)
    guild.auditIds[entry.id] = true
    guild.audit[#guild.audit + 1] = Util.DeepCopy(entry)
    -- Non-local audit entries participate in snapshot relay. Clear only the
    -- serialized snapshot cache; the material-state digest intentionally
    -- remains independent from bounded history.
    if not entry.localOnly then guild.cachedSyncJson = nil end
    if batchDepth > 0 then
        dirtyAuditGuilds[guild.key] = guild
        deferredAuditChanged = true
    else
        finalizeAudit(guild)
        GRM335.Emit("AUDIT_CHANGED")
    end
    return true
end

local function describeOperation(operation)
    local kind = operation.kind
    if kind == "person.create" then return "Created person record" end
    if kind == "person.field" then
        if operation.key == "main" then return "Changed main character to " .. tostring(operation.value or "-") end
        if operation.key == "note" then return "Updated private officer note" end
        if operation.key == "displayName" then return "Changed display name to " .. tostring(operation.value or "-") end
        if operation.key == "status" then return "Changed status to " .. tostring(operation.value or "-") end
        return "Updated person field " .. tostring(operation.key)
    end
    if kind == "link.set" then
        if operation.deleted or operation.value == nil then return "Unlinked character " .. tostring(operation.entity) end
        return "Linked character " .. tostring(operation.entity) .. " to " .. tostring(operation.value)
    end
    if kind == "tag.set" then
        return operation.deleted and ("Removed tag " .. tostring(operation.key)) or ("Set tag " .. tostring(operation.key))
    end
    if kind == "warning.set" then
        local warningId = tostring(operation.key or "warning")
        if operation.deleted then return "Deleted warning " .. warningId end
        local value = operation.value or {}
        local action = tostring(value.lastAction or "updated")
        if action == "created" then return "Created warning " .. warningId .. ": " .. tostring(value.reason or "") end
        if action == "resolved" or value.status == "resolved" then return "Resolved warning " .. warningId .. ": " .. tostring(value.reason or "") end
        if action == "reopened" then return "Reopened warning " .. warningId .. ": " .. tostring(value.reason or "") end
        return "Updated warning " .. warningId .. ": " .. tostring(value.reason or "")
    end
    if kind == "person.delete" then return "Deleted person record" end
    return tostring(kind or "change")
end

finalizeJournal = function(guild)
    if not guild then return end
    local maximum = tonumber(Store.GetSettings().maxJournalEntries) or 1200
    local journalExcess = #guild.journal - maximum
    if journalExcess > 0 then
        local oldLength = #guild.journal
        for index = 1, maximum do guild.journal[index] = guild.journal[index + journalExcess] end
        for index = maximum + 1, oldLength do guild.journal[index] = nil end
    end

    local seenMaximum = math.max(maximum * 4, 2000)
    local seenExcess = #guild.seenOrder - seenMaximum
    if seenExcess > 0 then
        for index = 1, seenExcess do
            local removedId = guild.seenOrder[index]
            if removedId then guild.seenOps[removedId] = nil end
        end
        local oldLength = #guild.seenOrder
        for index = 1, seenMaximum do guild.seenOrder[index] = guild.seenOrder[index + seenExcess] end
        for index = seenMaximum + 1, oldLength do guild.seenOrder[index] = nil end
    end
end

local function appendJournal(guild, operation)
    if guild.seenOps[operation.id] then return false end
    guild.seenOps[operation.id] = true
    guild.seenOrder = guild.seenOrder or {}
    guild.seenOrder[#guild.seenOrder + 1] = operation.id
    guild.journal[#guild.journal + 1] = Util.DeepCopy(operation)
    if batchDepth > 0 then dirtyJournalGuilds[guild.key] = guild else finalizeJournal(guild) end
    return true
end

function Store.ApplyOperation(operation, remote, sender)
    if GRM335.Permissions and not GRM335.Permissions.CanOperation(operation, remote and sender or nil) then return false, "Operation is not permitted" end
    local guild = Store.GetGuild()
    if not guild or type(operation) ~= "table" or not operation.id or not operation.kind or not operation.rev then
        return false, "invalid operation"
    end
    Store.ObserveRevision(operation.rev)
    if guild.seenOps[operation.id] then return false, "duplicate" end

    local changed = false
    local incoming = makeVersioned(operation.value, operation.rev, operation.at, operation.by, operation.deleted)
    if operation.kind == "person.create" then
        local person = guild.persons[operation.entity]
        if not person then
            person = ensurePersonShape(nil, operation.entity)
            person.createdAt = tonumber(operation.at) or Util.Now()
            person.createdBy = tostring(operation.by or sender or "unknown")
            guild.persons[operation.entity] = person
            changed = true
        end
        changed = applyVersioned(guild, person, "deleted", makeVersioned(false, operation.rev, operation.at, operation.by, false), operation.entity, sender) or changed
        if type(operation.value) == "table" then
            for field, value in pairs(operation.value) do
                changed = applyVersioned(guild, person.fields, field, makeVersioned(value, operation.rev, operation.at, operation.by, false), operation.entity, sender) or changed
            end
        end
    elseif operation.kind == "person.field" then
        local person = ensurePersonShape(guild.persons[operation.entity], operation.entity)
        guild.persons[operation.entity] = person
        changed = applyVersioned(guild, person.fields, operation.key, incoming, operation.entity, sender)
    elseif operation.kind == "person.delete" then
        local person = ensurePersonShape(guild.persons[operation.entity], operation.entity)
        guild.persons[operation.entity] = person
        changed = applyVersioned(guild, person, "deleted", makeVersioned(true, operation.rev, operation.at, operation.by, true), operation.entity, sender)
    elseif operation.kind == "link.set" then
        changed = applyVersioned(guild, guild.links, operation.entity, incoming, operation.entity, sender)
    elseif operation.kind == "link.suppress" then
        changed = applyVersioned(guild, guild.linkSuppressions, operation.entity, incoming, operation.entity, sender)
    elseif operation.kind == "tag.set" then
        local person = ensurePersonShape(guild.persons[operation.entity], operation.entity)
        guild.persons[operation.entity] = person
        changed = applyVersioned(guild, person.tags, operation.key, incoming, operation.entity, sender)
    elseif operation.kind == "warning.set" then
        local person = ensurePersonShape(guild.persons[operation.entity], operation.entity)
        guild.persons[operation.entity] = person
        changed = applyVersioned(guild, person.warnings, operation.key, incoming, operation.entity, sender)
    else
        appendJournal(guild, operation)
        return false, "unsupported operation"
    end

    appendJournal(guild, operation)
    addAuditRaw(guild, {
        id = operation.id,
        at = tonumber(operation.at) or Util.Now(),
        by = tostring(operation.by or sender or "unknown"),
        action = tostring(operation.kind),
        entity = tostring(operation.entity or ""),
        detail = describeOperation(operation),
        grmScope = GRM335.Permissions and select(2, GRM335.Permissions.OperationCapability(operation)) or nil,
        remote = remote == true,
        sender = tostring(sender or ""),
    })
    if changed then
        invalidate(guild)
        if remote then GRM335.Emit("REMOTE_OPERATION", operation, sender) end
    end
    if changed then return true, nil end
    return false, "older revision"
end

function Store.Commit(kind, entity, key, value, options)
    if GRM335.Permissions and not GRM335.Permissions.CanOperation({kind=kind,key=key,value=value}) then return nil, "Operation is not permitted" end
    local guild = Store.GetGuild()
    if not guild then return nil, "not in a guild" end
    options = options or {}
    local revision = Store.NextRevision()
    local operation = {
        id = GRM335DB.nodeId .. ":" .. tostring(revision.c),
        kind = kind,
        entity = entity,
        key = key,
        value = Util.DeepCopy(value),
        deleted = options.deleted == true,
        rev = revision,
        at = Util.Now(),
        by = Util.PlayerName(),
    }
    local changed, err = Store.ApplyOperation(operation, false, nil)
    if changed and not options.silent then GRM335.Emit("LOCAL_OPERATION", operation) end
    return operation, err
end

local function nextAuditId(guild, localOnly)
    guild.localAuditCounter = guild.localAuditCounter + 1
    return (localOnly and "L:" or "A:") .. tostring(GRM335DB.nodeId) .. ":" .. tostring(guild.localAuditCounter)
end

function Store.AddAudit(action, entity, detail, options)
    local guild = Store.GetGuild()
    if not guild then return nil end
    options = options or {}
    local localOnly = options.localOnly ~= false
    local entry = {
        id = tostring(options.id or nextAuditId(guild, localOnly)),
        at = tonumber(options.at) or Util.Now(),
        by = tostring(options.by or Util.PlayerName()),
        action = tostring(action or "local"),
        entity = tostring(entity or ""),
        detail = tostring(detail or ""),
        localOnly = localOnly,
        actorKnown = options.actorKnown == true,
        source = tostring(options.source or ""),
        detectedBy = tostring(options.detectedBy or ""),
        characterKey = tostring(options.characterKey or ""),
        noteKind = options.noteKind and tostring(options.noteKind) or nil,
        grmScope = options.grmScope or (options.noteKind == "public" and "G" or nil),
        before = options.before ~= nil and tostring(options.before) or nil,
        after = options.after ~= nil and tostring(options.after) or nil,
        confirmed = options.confirmed ~= false,
        originNode = tostring(options.originNode or (GRM335DB and GRM335DB.nodeId) or ""),
    }
    if addAuditRaw(guild, entry) then
        if not localOnly and options.broadcast ~= false then GRM335.Emit("SHARED_AUDIT", Util.DeepCopy(entry)) end
        return entry
    end
    return nil
end

function Store.AddLocalAudit(action, entity, detail)
    return Store.AddAudit(action, entity, detail, {
        localOnly = true,
        by = Util.PlayerName(),
        actorKnown = true,
        source = "GRM335 local action",
        detectedBy = Util.PlayerName(),
    })
end

function Store.RecordNoteChange(noteKind, characterKey, displayName, before, after, options)
    options = options or {}
    noteKind = noteKind == "officer" and "officer" or "public"
    before = tostring(before or "")
    after = tostring(after or "")
    if before == after then return nil end

    local actorKnown = options.actorKnown == true
    local actor = actorKnown and tostring(options.actor or Util.PlayerName()) or "Unknown"
    local label = noteKind == "public" and "Guild Note" or "Officer Note"
    local entity = tostring(displayName or Util.ShortName(characterKey) or characterKey or "")
    local detail = label .. " changed from '" .. before .. "' to '" .. after .. "'"
    local localOnly = options.localOnly
    if localOnly == nil then localOnly = not actorKnown end

    return Store.AddAudit("note." .. noteKind, entity, detail, {
        id = options.id,
        localOnly = localOnly,
        by = actor,
        actorKnown = actorKnown,
        source = options.source or (actorKnown and "GRM335 note writer" or "Observed guild roster change"),
        detectedBy = options.detectedBy or Util.PlayerName(),
        characterKey = Util.NormalizeCharacterKey(characterKey, GRM335.State.realm),
        noteKind = noteKind,
        before = before,
        after = after,
        confirmed = options.confirmed ~= false,
        broadcast = options.broadcast ~= false,
    })
end

function Store.FindRecentNoteAudit(noteKind, characterKey, before, after, maximumAge)
    local guild = Store.GetGuild()
    if not guild then return nil end
    local probe = {
        noteKind = noteKind == "officer" and "officer" or "public",
        characterKey = Util.NormalizeCharacterKey(characterKey, guild.realm),
        before = tostring(before or ""),
        after = tostring(after or ""),
    }
    local now = Util.Now()
    maximumAge = tonumber(maximumAge) or 120
    for index = #guild.audit, math.max(1, #guild.audit - 150), -1 do
        local entry = guild.audit[index]
        if entry and entry.actorKnown == true and sameNoteTransition(entry, probe)
            and math.abs((tonumber(entry.at) or now) - now) <= maximumAge then
            return entry
        end
        if entry and entry.noteKind==probe.noteKind and entry.characterKey==probe.characterKey then return nil end
    end
    return nil
end

function Store.EnsureBootstrapCharacter(characterKey, displayName)
    local guild = Store.GetGuild()
    characterKey = Util.NormalizeCharacterKey(characterKey, guild and guild.realm)
    if not guild or characterKey == "" then return nil, false end
    local link = guild.links[characterKey]
    if link and not link.d and link.v then return link.v, false end
    local personId = "P:" .. characterKey
    local person = ensurePersonShape(guild.persons[personId], personId)
    guild.persons[personId] = person
    if not person.fields.displayName then person.fields.displayName = makeVersioned(displayName or Util.ShortName(characterKey), bootstrapRevision(), 0, "system", false) end
    if not person.fields.main then person.fields.main = makeVersioned(characterKey, bootstrapRevision(), 0, "system", false) end
    if not person.fields.note and (not GRM335.Permissions or GRM335.Permissions.Can("ReadPrivate")) then
        person.fields.note = makeVersioned("", bootstrapRevision(), 0, "system", false)
    end
    if not person.fields.status then person.fields.status = makeVersioned("active", bootstrapRevision(), 0, "system", false) end
    guild.links[characterKey] = makeVersioned(personId, bootstrapRevision(), 0, "system", false)
    invalidate(guild)
    return personId, true
end

function Store.GetPerson(personId)
    local guild = Store.GetGuild()
    local person = guild and guild.persons[personId] or nil
    local permissions = GRM335.Permissions
    if not person or not permissions or (permissions.Can("ReadPrivate") and permissions.Can("ReadWarnings")) then return person end
    local result = Util.DeepCopy(person)
    if not permissions.Can("ReadPrivate") then result.fields.note = nil end
    if not permissions.Can("ReadWarnings") then result.warnings = {} end
    return result
end

function Store.GetPersonIdForCharacter(character)
    local guild = Store.GetGuild()
    if not guild then return nil end
    local key = Util.NormalizeCharacterKey(character, GRM335.State.realm)
    local link = guild.links[key]
    if link and not link.d then return link.v end
    return nil
end

function Store.GetCharactersForPerson(personId, includeFormer)
    local guild = Store.GetGuild()
    local result = {}
    if not guild then return result end
    local cache = getRuntimeCache(guild)
    local characters = cache and cache.charactersByPerson[personId] or nil
    if not characters then return result end
    for index = 1, #characters do
        local characterKey = characters[index]
        local roster = guild.roster[characterKey]
        if includeFormer or not roster or roster.status ~= "former" then result[#result + 1] = characterKey end
    end
    return result
end

function Store.GetField(person, field, defaultValue)
    if field == "note" and GRM335.Permissions and not GRM335.Permissions.Can("ReadPrivate") then return defaultValue end
    local wrapper = person and person.fields and person.fields[field]
    if not wrapper or wrapper.d then return defaultValue end
    return wrapper.v
end

function Store.GetMainKey(personId)
    local person = Store.GetPerson(personId)
    return Store.GetField(person, "main", nil)
end

-- A small read-only identity view for consumers making a fresh decision.
-- It deliberately omits notes, suggestions and copied person/detail tables.
function Store.GetCharacterIdentity(character)
    local guild=Store.GetGuild()
    local id=guild and Store.GetPersonIdForCharacter(character)
    local person=id and guild.persons[id]
    if not person or person.deleted and not person.deleted.d and person.deleted.v then return nil end
    local main=Store.GetField(person,"main",nil)
    if main and Store.GetPersonIdForCharacter(main)~=id then main=nil end
    return {personId=id,mainKey=main,guildKey=guild.key,revision=guild.cacheRevision or 0}
end

function Store.GetDisplayName(personId)
    local guild = Store.GetGuild()
    local person = guild and guild.persons[personId]
    local display = Store.GetField(person, "displayName", "")
    if display ~= "" then return display end
    local mainKey = Store.GetField(person, "main", nil)
    local roster = mainKey and guild.roster[mainKey]
    return roster and roster.name or Util.ShortName(mainKey or personId)
end

function Store.SetPersonField(personId, field, value)
    if (field=="note" or field=="raidNote") and (type(value)~="string" or #value>2000) then
        return nil,"Notes must be text of at most 2000 bytes"
    end
    if not Store.GetPerson(personId) then return nil, "person not found" end
    return Store.Commit("person.field", personId, field, value)
end

function Store.SetMain(personId, character)
    if GRM335.Permissions and not GRM335.Permissions.Can("ManageMainAlt") then return nil, "Read-only: ManageMainAlt permission required" end
    local key = Util.NormalizeCharacterKey(character, GRM335.State.realm)
    if Store.GetPersonIdForCharacter(key) ~= personId then return nil, "character is not linked to this person" end
    local guild = Store.GetGuild()
    local roster = guild and guild.roster[key]
    local structure = GRM335.GuildStructure
    if structure and structure.IsMainEligible then
        local allowed, reason = structure.IsMainEligible(key)
        if not allowed then return nil, reason end
    end
    Store.SetPersonField(personId, "displayName", roster and roster.name or Util.ShortName(key))
    return Store.SetPersonField(personId, "main", key)
end

-- <summary>Return the currently synchronized manual rejection marker for one character.</summary>
function Store.GetLinkSuppression(character)
    local guild = Store.GetGuild()
    if not guild then return nil end
    local key = Util.NormalizeCharacterKey(character, GRM335.State.realm)
    local wrapper = guild.linkSuppressions and guild.linkSuppressions[key] or nil
    if wrapper and not wrapper.d then return wrapper.v end
    return nil
end

-- <summary>Persist a manual rejection of the currently detected note relationship. The marker is
-- public synchronization metadata because every editor must honor the same explicit correction.</summary>
function Store.SetLinkSuppression(character, evidence)
    if GRM335.Permissions and not GRM335.Permissions.Can("ManageMainAlt") then
        return nil, "Read-only: ManageMainAlt permission required"
    end
    local guild = Store.GetGuild()
    if not guild then return nil, "not in a guild" end
    local key = Util.NormalizeCharacterKey(character, GRM335.State.realm)
    if key == "" then return nil, "invalid character" end
    local value = tostring(evidence or "")
    if value == "" then
        local current = guild.linkSuppressions and guild.linkSuppressions[key] or nil
        if not current or current.d then return true end
        return Store.Commit("link.suppress", key, "evidence", nil, { deleted = true })
    end
    if #value > 240 then return nil, "relationship evidence is too long" end
    local current = Store.GetLinkSuppression(key)
    if current == value then return true end
    return Store.Commit("link.suppress", key, "evidence", value)
end

function Store.IsLinkSuppressed(character, evidence)
    local current = Store.GetLinkSuppression(character)
    return current ~= nil and current == tostring(evidence or "")
end

local function protectManualRelationshipChoice(characterKey, targetPerson, linkContext)
    if linkContext and linkContext.noteSuggestion == true then return end
    local rosterApi = GRM335.Roster
    if not rosterApi or not rosterApi.GetSuggestionEvidence then return end
    local evidence, suggestion = rosterApi.GetSuggestionEvidence(characterKey)
    if not evidence or not suggestion or not suggestion.mainKey then return end
    local suggestedPerson = Store.GetPersonIdForCharacter(suggestion.mainKey)
    if suggestedPerson and targetPerson and suggestedPerson == targetPerson then
        Store.SetLinkSuppression(characterKey, nil)
    else
        Store.SetLinkSuppression(characterKey, evidence)
    end
end

-- A roster scan can discover hundreds of Officer Note relationships at once.
-- Linking them through the ordinary one-at-a-time path used to invalidate and
-- rebuild the complete person/character runtime index after every alt, making
-- first login quadratic on large guilds. A short-lived link context materializes
-- membership once and is updated incrementally while the normal revisioned
-- operations are still committed and synchronized.
function Store.CreateLinkContext(silentOperations)
    local guild = Store.GetGuild()
    if not guild then return nil end
    local context = {
        guildKey = guild.key,
        members = {},
        silentOperations = silentOperations == true,
    }
    for characterKey, wrapper in pairs(guild.links or {}) do
        if wrapper and not wrapper.d and wrapper.v then
            local personId = wrapper.v
            local values = context.members[personId]
            if not values then values = {}; context.members[personId] = values end
            values[#values + 1] = characterKey
        end
    end
    for _, values in pairs(context.members) do table.sort(values) end
    return context
end

function Store.GetLinkContextCharacters(context, personId)
    local guild = Store.GetGuild()
    if context and guild and context.guildKey == guild.key and type(context.members) == "table" then
        return context.members[personId] or {}
    end
    return Store.GetCharactersForPerson(personId, true)
end

local function updateLinkContext(context, characterKey, sourcePerson, targetPerson)
    local guild = Store.GetGuild()
    if not context or not guild or context.guildKey ~= guild.key or type(context.members) ~= "table" then return end
    if sourcePerson then
        local source = context.members[sourcePerson] or {}
        for index = #source, 1, -1 do
            if source[index] == characterKey then table.remove(source, index); break end
        end
        context.members[sourcePerson] = source
    end
    local target = context.members[targetPerson]
    if not target then target = {}; context.members[targetPerson] = target end
    if not Util.ArrayContains(target, characterKey) then
        target[#target + 1] = characterKey
        table.sort(target)
    end
end

-- <summary>Preflight metadata migration before retiring a source person; a public editor must not silently lose unseen notes.</summary>
function Store.CanMergePersonMetadata(sourceId, targetId)
    local permissions=GRM335.Permissions
    local guild=Store.GetGuild()
    local source,target=guild and guild.persons[sourceId],guild and guild.persons[targetId]
    if not source or not target then return false,"Source or target person is missing" end
    if permissions and (not permissions.Can("ReadPrivate") or not permissions.Can("ReadWarnings")) then
        return false,"Merging person records requires both protected read permissions; ask an authorized officer"
    end
    for _,definition in ipairs({{"note","EditPrivate"},{"raidNote","EditRaidNote"}}) do
        local field,cap=definition[1],definition[2]
        local a,b=Store.GetField(source,field,""),Store.GetField(target,field,"")
        if a~="" and a~=b then
            if permissions and not permissions.Can(cap) then return false,"Metadata merge requires "..cap end
            if #a+#b+100>2000 then return false,"Combined note is too long; consolidate it before merging persons" end
        end
    end
    if permissions then
        for _,tag in pairs(source.tags or {}) do
            if not tag.d and not permissions.Can("EditTags") then return false,"Metadata merge requires EditTags" end
        end
        for _,warning in pairs(source.warnings or {}) do
            if not warning.d and not permissions.Can("ManageWarnings") then return false,"Metadata merge requires ManageWarnings" end
        end
    end
    return true
end

local function copyPersonMetadata(sourceId, targetId)
    local guild = Store.GetGuild()
    local source, target = guild.persons[sourceId], guild.persons[targetId]
    if not source or not target then return end
    for _,field in ipairs({"note","raidNote"}) do
        local targetNote=Store.GetField(target,field,"")
        local sourceNote=Store.GetField(source,field,"")
        if sourceNote~="" and sourceNote~=targetNote then
            local mergedNote=sourceNote
            if targetNote~="" then mergedNote=targetNote.."\n\n[Merged from "..Store.GetDisplayName(sourceId).."]\n"..sourceNote end
            Store.SetPersonField(targetId,field,mergedNote)
        end
    end
    for tagKey, tag in pairs(source.tags or {}) do
        if tag and not tag.d and not (target.tags[tagKey] and not target.tags[tagKey].d) then
            Store.Commit("tag.set", targetId, tagKey, tag.v)
        end
    end
    for warningId, warning in pairs(source.warnings or {}) do
        if warning and not warning.d then
            local current = target.warnings[warningId]
            if not current or current.d or Util.CompareRevision(current.r, warning.r) < 0 then
                Store.Commit("warning.set", targetId, warningId, warning.v)
            end
        end
    end
end

function Store.LinkCharacter(character, targetCharacterOrPerson, linkContext)
    if GRM335.Permissions and not GRM335.Permissions.Can("ManageMainAlt") then return nil, "Read-only: ManageMainAlt permission required" end
    local guild = Store.GetGuild()
    if not guild then return nil, "not in a guild" end
    local characterKey = Util.NormalizeCharacterKey(character, GRM335.State.realm)
    local targetPerson = guild.persons[targetCharacterOrPerson] and targetCharacterOrPerson or Store.GetPersonIdForCharacter(targetCharacterOrPerson)
    if not targetPerson then return nil, "target person/main not found" end
    local structure = GRM335.GuildStructure
    -- A verified existing Officer Note records a relationship. Rank
    -- eligibility still governs manual assignments and rank enforcement.
    if structure and structure.ValidateTargetPerson and not (linkContext and linkContext.observedOfficerLink) then
        local allowed, reason = structure.ValidateTargetPerson(targetPerson)
        if not allowed then return nil, reason end
    end
    local sourcePerson = Store.GetPersonIdForCharacter(characterKey)
    if sourcePerson == targetPerson then return nil, "already linked" end
    local sourceCharacters = sourcePerson and Store.GetLinkContextCharacters(linkContext, sourcePerson) or {}
    local sourceMain = sourcePerson and Store.GetMainKey(sourcePerson) or nil
    local replacementMain = nil
    if sourceMain == characterKey and #sourceCharacters > 1 then
        local structure = GRM335.GuildStructure
        for _, candidate in ipairs(sourceCharacters) do
            if candidate ~= characterKey then
                local eligible = true
                if structure and structure.IsMainEligible then eligible = select(1, structure.IsMainEligible(candidate)) end
                if eligible then replacementMain = candidate; break end
            end
        end
        if not replacementMain then return nil, "Cannot move the current Main: no remaining linked character has a Main-eligible rank" end
    end
    -- Metadata belongs to the person, not to an arbitrary character. Copy it
    -- automatically only when the source is a one-character bootstrap record.
    if sourcePerson and #sourceCharacters == 1 then
        local allowed,reason=Store.CanMergePersonMetadata(sourcePerson,targetPerson)
        if not allowed then return nil,reason end
        copyPersonMetadata(sourcePerson,targetPerson)
    end
    local commitOptions = linkContext and linkContext.silentOperations and { silent = true } or nil
    local operation, err = Store.Commit("link.set", characterKey, "person", targetPerson, commitOptions)
    if not operation then return nil, err end
    protectManualRelationshipChoice(characterKey, targetPerson, linkContext)
    updateLinkContext(linkContext, characterKey, sourcePerson, targetPerson)
    local targetMain = Store.GetMainKey(targetPerson)
    if not targetMain then Store.SetMain(targetPerson, characterKey) end
    if sourcePerson then
        local remaining = Store.GetLinkContextCharacters(linkContext, sourcePerson)
        if #remaining == 0 then
            Store.Commit("person.delete", sourcePerson, nil, true, {
                deleted = true,
                silent = linkContext and linkContext.silentOperations == true,
            })
        elseif sourceMain == characterKey then
            Store.SetMain(sourcePerson, replacementMain or remaining[1])
        end
    end
    return operation
end

function Store.UnlinkCharacter(character)
    if GRM335.Permissions and not GRM335.Permissions.Can("ManageMainAlt") then return nil, "Read-only: ManageMainAlt permission required" end
    local guild = Store.GetGuild()
    if not guild then return nil, "not in a guild" end
    local characterKey = Util.NormalizeCharacterKey(character, GRM335.State.realm)
    local sourcePerson = Store.GetPersonIdForCharacter(characterKey)
    if not sourcePerson then return nil, "character not linked" end
    if Store.GetMainKey(sourcePerson) == characterKey and #Store.GetCharactersForPerson(sourcePerson, true) > 1 then
        return nil, "set another main before unlinking the current main"
    end
    local rosterApi = GRM335.Roster
    local rejectedEvidence = rosterApi and rosterApi.GetSuggestionEvidence and rosterApi.GetSuggestionEvidence(characterKey) or nil
    local targetId = "P:" .. characterKey
    if targetId == sourcePerson then return nil, "character already has its own person record" end
    local roster = guild.roster[characterKey]
    local target = ensurePersonShape(guild.persons[targetId], targetId)
    guild.persons[targetId] = target
    Store.Commit("person.create", targetId, nil, {
        displayName = roster and roster.name or Util.ShortName(characterKey),
        main = characterKey,
        note = "",
        status = "active",
    })
    local operation, err = Store.Commit("link.set", characterKey, "person", targetId)
    if operation and rejectedEvidence then Store.SetLinkSuppression(characterKey, rejectedEvidence) end
    if operation and sourcePerson ~= targetId and #Store.GetCharactersForPerson(sourcePerson, true) == 0 then
        Store.Commit("person.delete", sourcePerson, nil, true, { deleted = true })
    end
    return operation, err
end

function Store.MergePersons(sourceId, targetId)
    if GRM335.Permissions and not GRM335.Permissions.Can("ManageMainAlt") then return nil, "Read-only: ManageMainAlt permission required" end
    if sourceId == targetId then return nil, "same person" end
    local guild = Store.GetGuild()
    if not guild or not guild.persons[sourceId] or not guild.persons[targetId] then return nil, "person not found" end
    local allowed,reason=Store.CanMergePersonMetadata(sourceId,targetId)
    if not allowed then return nil,reason end
    copyPersonMetadata(sourceId, targetId)
    local characters = Store.GetCharactersForPerson(sourceId, true)
    for index = 1, #characters do Store.Commit("link.set", characters[index], "person", targetId) end
    Store.Commit("person.field", sourceId, "status", "merged:" .. targetId)
    return Store.Commit("person.delete", sourceId, nil, true, { deleted = true })
end

function Store.SetTags(personId, text)
    if GRM335.Permissions and not GRM335.Permissions.Can("EditTags") then return nil, "Read-only: EditTags permission required" end
    local person = Store.GetPerson(personId)
    if not person then return false, "person not found" end
    local desired = {}
    local parts = Util.Split(text or "", ",")
    for index = 1, #parts do
        local label = Util.Trim(parts[index])
        if label ~= "" then desired[string.lower(label)] = label end
    end

    Store.BeginBatch()
    for tagKey, wrapper in pairs(person.tags) do
        if wrapper and not wrapper.d and not desired[tagKey] then
            Store.Commit("tag.set", personId, tagKey, nil, { deleted = true })
        end
    end
    for tagKey, label in pairs(desired) do
        local current = person.tags[tagKey]
        if not current or current.d or current.v ~= label then Store.Commit("tag.set", personId, tagKey, label) end
    end
    Store.EndBatch()
    return true
end

function Store.GetTags(personId)
    local guild = Store.GetGuild()
    local result = {}
    if not guild then return result end
    local cache = getRuntimeCache(guild)
    local tags = cache and cache.tagsByPerson[personId] or nil
    if not tags then return result end
    for index = 1, #tags do result[index] = tags[index] end
    return result
end

function Store.AddTag(personId, label)
    if GRM335.Permissions and not GRM335.Permissions.Can("EditTags") then return nil, "Read-only: EditTags permission required" end
    local person = Store.GetPerson(personId)
    label = Util.Trim(label)
    if not person then return nil, "person not found" end
    if label == "" then return nil, "tag is required" end
    local tagKey = string.lower(label)
    local current = person.tags and person.tags[tagKey]
    if current and not current.d and current.v == label then return nil, "tag already exists" end
    return Store.Commit("tag.set", personId, tagKey, label)
end

function Store.RemoveTag(personId, label)
    if GRM335.Permissions and not GRM335.Permissions.Can("EditTags") then return nil, "Read-only: EditTags permission required" end
    local person = Store.GetPerson(personId)
    label = Util.Trim(label)
    if not person then return nil, "person not found" end
    local tagKey = string.lower(label)
    local current = person.tags and person.tags[tagKey]
    if not current or current.d then return nil, "tag not found" end
    return Store.Commit("tag.set", personId, tagKey, nil, { deleted = true })
end

function Store.AddWarning(personId, severity, category, reason)
    if GRM335.Permissions and not GRM335.Permissions.Can("ManageWarnings") then return nil, "Read-only: ManageWarnings permission required" end
    if not Store.GetPerson(personId) then return nil, "person not found" end
    local warningId = Store.NewId("W")
    local warning = {
        id = warningId,
        severity = Util.Clamp(math.floor(tonumber(severity) or 1), 1, 3),
        category = Util.Trim(category) ~= "" and Util.Trim(category) or "General",
        reason = Util.Trim(reason),
        status = "active",
        lastAction = "created",
        createdAt = Util.Now(),
        createdBy = Util.PlayerName(),
        modifiedAt = Util.Now(),
        modifiedBy = Util.PlayerName(),
        resolvedAt = 0,
        resolvedBy = "",
        resolution = "",
    }
    if warning.reason == "" then return nil, "reason is required" end
    return Store.Commit("warning.set", personId, warningId, warning)
end

function Store.UpdateWarning(personId, warningId, values)
    if GRM335.Permissions and not GRM335.Permissions.Can("ManageWarnings") then return nil, "Read-only: ManageWarnings permission required" end
    local person = Store.GetPerson(personId)
    local wrapper = person and person.warnings and person.warnings[warningId]
    if not wrapper or wrapper.d then return nil, "warning not found" end
    local warning = Util.DeepCopy(wrapper.v)
    for key, value in pairs(values or {}) do warning[key] = value end
    warning.lastAction = tostring((values and values.lastAction) or "edited")
    warning.severity = Util.Clamp(math.floor(tonumber(warning.severity) or 1), 1, 3)
    warning.category = Util.Trim(warning.category) ~= "" and Util.Trim(warning.category) or "General"
    warning.reason = Util.Trim(warning.reason)
    if warning.reason == "" then return nil, "reason is required" end
    warning.modifiedAt = Util.Now()
    warning.modifiedBy = Util.PlayerName()
    return Store.Commit("warning.set", personId, warningId, warning)
end

function Store.ResolveWarning(personId, warningId, resolution)
    if GRM335.Permissions and not GRM335.Permissions.Can("ManageWarnings") then return nil, "Read-only: ManageWarnings permission required" end
    local person = Store.GetPerson(personId)
    local wrapper = person and person.warnings and person.warnings[warningId]
    if not wrapper or wrapper.d then return nil, "warning not found" end
    local warning = Util.DeepCopy(wrapper.v)
    warning.status = "resolved"
    warning.lastAction = "resolved"
    warning.resolvedAt = Util.Now()
    warning.resolvedBy = Util.PlayerName()
    warning.resolution = Util.Trim(resolution)
    warning.modifiedAt = Util.Now()
    warning.modifiedBy = Util.PlayerName()
    return Store.Commit("warning.set", personId, warningId, warning)
end

function Store.ReopenWarning(personId, warningId)
    if GRM335.Permissions and not GRM335.Permissions.Can("ManageWarnings") then return nil, "Read-only: ManageWarnings permission required" end
    return Store.UpdateWarning(personId, warningId, {
        status = "active",
        lastAction = "reopened",
        resolvedAt = 0,
        resolvedBy = "",
        resolution = "",
    })
end

function Store.DeleteWarning(personId, warningId)
    if GRM335.Permissions and not GRM335.Permissions.Can("ManageWarnings") then return nil, "Read-only: ManageWarnings permission required" end
    local person = Store.GetPerson(personId)
    if not person or not person.warnings[warningId] then return nil, "warning not found" end
    return Store.Commit("warning.set", personId, warningId, nil, { deleted = true })
end

function Store.GetWarnings(personId, includeResolved)
    if GRM335.Permissions and not GRM335.Permissions.Can("ReadWarnings") then return {} end
    local guild = Store.GetGuild()
    local result = {}
    if not guild then return result end
    local cache = getRuntimeCache(guild)
    local warnings = cache and cache.warningsByPerson[personId] or nil
    if not warnings then return result end
    local person = guild.persons[personId]
    for index = 1, #warnings do
        local source = warnings[index]
        if includeResolved or source.status ~= "resolved" then
            local warning = Util.DeepCopy(source)
            local wrapper = person and person.warnings and person.warnings[source.id]
            warning._revision = wrapper and Util.DeepCopy(wrapper.r) or nil
            result[#result + 1] = warning
        end
    end
    return result
end

function Store.GetActiveWarningSummary(personId)
    if GRM335.Permissions and not GRM335.Permissions.Can("ReadWarnings") then return 0, 0 end
    local guild = Store.GetGuild()
    if not guild then return 0, 0 end
    local cache = getRuntimeCache(guild)
    local summary = cache and cache.warningSummaryByPerson[personId]
    if not summary then return 0, 0 end
    return summary.active or 0, summary.maximum or 0
end

local function mergePerson(guild, personId, incoming, sender)
    local changed = false
    local person = ensurePersonShape(guild.persons[personId], personId)
    guild.persons[personId] = person
    if incoming.deleted then changed = applyVersioned(guild, person, "deleted", incoming.deleted, personId, sender) or changed end
    for field, wrapper in pairs(incoming.fields or {}) do changed = applyVersioned(guild, person.fields, field, wrapper, personId, sender) or changed end
    for key, wrapper in pairs(incoming.tags or {}) do changed = applyVersioned(guild, person.tags, key, wrapper, personId, sender) or changed end
    for key, wrapper in pairs(incoming.warnings or {}) do changed = applyVersioned(guild, person.warnings, key, wrapper, personId, sender) or changed end
    return changed
end

function Store.BuildSyncState(includeFullHistory)
    local guild = Store.GetGuild()
    if not guild then return nil end
    local result = {schema=GRM335.SchemaVersion,protocol=GRM335.ProtocolVersion,guildKey=guild.key,
        persons={},links={},linkSuppressions={},audit=Store.GetAudit(),journal={}}
    if not GRM335.DataView then return result end
    for _, scope in ipairs({"P","T","R","N","W"}) do
        for key, record in pairs(GRM335.DataView.Build(scope)) do
            if key:sub(1,2) == "p:" then
                local person = result.persons[record.id] or {id=record.id,fields={},tags={},warnings={}}
                result.persons[record.id] = person
                if record.deleted then person.deleted = record.deleted end
                for _, field in ipairs({"fields","tags","warnings"}) do
                    for name, value in pairs(record[field] or {}) do person[field][name] = value end
                end
            elseif key:sub(1,2) == "w:" then
                local person = result.persons[record.personId] or {id=record.personId,fields={},tags={},warnings={}}
                person.warnings[record.warningId] = record.warning
                result.persons[record.personId] = person
            elseif key:sub(1,2) == "l:" then result.links[key:sub(3)] = record
            elseif key:sub(1,2) == "s:" then result.linkSuppressions[key:sub(3)] = record end
        end
    end
    return result
end

function Store.BuildSyncJson() return Json.Encode(Store.BuildSyncState(false)) end
function Store.GetDigest()
    if not GRM335.DataView then return "00000000" end
    local result={}
    for _,scope in ipairs({"P","T","G","R","F"}) do result[scope]=GRM335.DataView.Digest(scope) end
    return Util.HashHex(Json.Encode(result))
end

function Store.MergeSyncState(snapshot, sender)
    if not (GRM335.DataView and GRM335.DataView.applying) then return false, "Unscoped snapshot merges are disabled in protocol 2", 0 end
    local guild = Store.GetGuild()
    if not guild or type(snapshot) ~= "table" then return false, "invalid snapshot", 0 end
    if tonumber(snapshot.schema) ~= GRM335.SchemaVersion then return false, "schema mismatch", 0 end
    if tostring(snapshot.guildKey or "") ~= tostring(guild.key) then return false, "guild mismatch", 0 end
    if tonumber(snapshot.protocol) ~= GRM335.ProtocolVersion then return false, "protocol mismatch", 0 end
    if tonumber(snapshot.clock) and tonumber(snapshot.clock) > GRM335DB.clock then GRM335DB.clock = tonumber(snapshot.clock) end
    local changed, count = false, 0
    Store.BeginBatch()
    for personId, person in pairs(snapshot.persons or {}) do
        if mergePerson(guild, personId, person, sender) then changed = true; count = count + 1 end
    end
    for characterKey, link in pairs(snapshot.links or {}) do
        local canonicalKey = Util.NormalizeCharacterKey(characterKey, guild.realm)
        if canonicalKey ~= "" and applyVersioned(guild, guild.links, canonicalKey, link, canonicalKey, sender) then
            changed = true
            count = count + 1
        end
    end
    for characterKey, suppression in pairs(snapshot.linkSuppressions or {}) do
        local canonicalKey = Util.NormalizeCharacterKey(characterKey, guild.realm)
        if canonicalKey ~= "" and applyVersioned(guild, guild.linkSuppressions, canonicalKey, suppression, canonicalKey, sender) then
            changed = true
            count = count + 1
        end
    end
    for index = 1, #(snapshot.audit or {}) do
        local incomingAudit = Util.DeepCopy(snapshot.audit[index])
        if incomingAudit then
            if tostring(incomingAudit.originNode or "") ~= tostring(GRM335DB.nodeId or "") then
                incomingAudit.remote = true
                if tostring(incomingAudit.sender or "") == "" then incomingAudit.sender = tostring(sender or "") end
            end
            if addAuditRaw(guild, incomingAudit) then count = count + 1 end
        end
    end
    for index = 1, #(snapshot.journal or {}) do
        local operation = snapshot.journal[index]
        if operation and operation.id and not guild.seenOps[operation.id] then appendJournal(guild, operation) end
    end
    if changed then invalidate(guild) end
    Store.EndBatch()
    return true, nil, count
end

local DEFAULT_EXPORT_PART_BYTES = 24000
local MIN_EXPORT_PART_BYTES = 4096
local MAX_EXPORT_PART_BYTES = 48000

local function getExportDisplayName(guild, personId, person)
    local display = Store.GetField(person, "displayName", "")
    if display ~= "" then return display end
    local mainKey = Store.GetField(person, "main", nil)
    local roster = mainKey and guild.roster[mainKey]
    return roster and roster.name or Util.ShortName(mainKey or personId)
end

local function getExportTags(person)
    local result = {}
    for _, wrapper in pairs(person.tags or {}) do
        if wrapper and not wrapper.d and wrapper.v then result[#result + 1] = wrapper.v end
    end
    table.sort(result, function(left, right) return string.lower(left) < string.lower(right) end)
    return result
end

local function getExportWarnings(person)
    if GRM335.Permissions and not GRM335.Permissions.Can("ReadWarnings") then return {} end
    local result = {}
    for warningId, wrapper in pairs(person.warnings or {}) do
        if wrapper and not wrapper.d and wrapper.v then
            local warning = Util.DeepCopy(wrapper.v)
            warning.id = warning.id or warningId
            warning._revision = nil
            result[#result + 1] = warning
        end
    end
    table.sort(result, function(left, right)
        local leftSeverity = tonumber(left.severity) or 0
        local rightSeverity = tonumber(right.severity) or 0
        if leftSeverity ~= rightSeverity then return leftSeverity > rightSeverity end
        local leftAt = tonumber(left.modifiedAt or left.createdAt) or 0
        local rightAt = tonumber(right.modifiedAt or right.createdAt) or 0
        if leftAt ~= rightAt then return leftAt > rightAt end
        return tostring(left.id) < tostring(right.id)
    end)
    return result
end

local function buildEditablePerson(guild, personId, person, characterKeys, mainKey, displayName)
    local characters = {}
    for characterIndex = 1, #characterKeys do
        local characterKey = characterKeys[characterIndex]
        local record = guild.roster[characterKey]
        characters[#characters + 1] = record and record.name or Util.ShortName(characterKey)
    end

    local mainRecord = guild.roster[mainKey]
    return {
        id = personId,
        displayName = displayName or getExportDisplayName(guild, personId, person),
        main = mainRecord and mainRecord.name or Util.ShortName(mainKey),
        status = Store.GetField(person, "status", "active"),
        privateNote = (not GRM335.Permissions or GRM335.Permissions.Can("ReadPrivate")) and Store.GetField(person, "note", "") or nil,
        raidNote = Store.GetField(person, "raidNote", ""),
        tags = getExportTags(person),
        warnings = (not GRM335.Permissions or GRM335.Permissions.Can("ReadWarnings")) and getExportWarnings(person) or nil,
        characters = characters,
    }
end

function Store.BuildReadableProjection()
    local guild = Store.GetGuild()
    local result = {
        editable = true,
        mode = "patch",
        guildKey = guild and guild.key or "",
        generatedAt = Util.Now(),
        people = {},
    }
    if not guild then return result end

    -- Build the person -> character index once. Calling GetPersonRows here would
    -- repeatedly rescan every guild link and warning collection for each person,
    -- which is unnecessary work on the single-threaded 3.3.5a UI thread.
    local charactersByPerson = {}
    for characterKey, link in pairs(guild.links) do
        if link and not link.d and link.v then
            local personId = tostring(link.v)
            local characters = charactersByPerson[personId]
            if not characters then
                characters = {}
                charactersByPerson[personId] = characters
            end
            characters[#characters + 1] = characterKey
        end
    end

    local personIds = {}
    local displayNames = {}
    for personId, person in pairs(guild.persons) do
        local deleted = person.deleted and (person.deleted.d or person.deleted.v == true)
        local characters = charactersByPerson[personId]
        if not deleted and characters and #characters > 0 then
            personIds[#personIds + 1] = personId
            displayNames[personId] = getExportDisplayName(guild, personId, person)
        end
    end

    table.sort(personIds, function(left, right)
        local leftName = string.lower(displayNames[left] or tostring(left))
        local rightName = string.lower(displayNames[right] or tostring(right))
        if leftName == rightName then return tostring(left) < tostring(right) end
        return leftName < rightName
    end)

    for index = 1, #personIds do
        local personId = personIds[index]
        local person = guild.persons[personId]
        local characters = charactersByPerson[personId]
        table.sort(characters, function(left, right)
            local leftRecord, rightRecord = guild.roster[left], guild.roster[right]
            local leftName = string.lower(leftRecord and leftRecord.name or left)
            local rightName = string.lower(rightRecord and rightRecord.name or right)
            return leftName < rightName
        end)
        local mainKey = Store.GetField(person, "main", characters[1])
        if not Util.ArrayContains(characters, mainKey) then mainKey = characters[1] end
        result.people[#result.people + 1] = buildEditablePerson(guild, personId, person, characters, mainKey, displayNames[personId])
    end
    return result
end

local function buildExportEnvelope(guild, people, exportId, generatedAt, partIndex, partCount)
    return {
        format = "GRM335-EXPORT",
        version = 2,
        addonVersion = GRM335.Version,
        exportedAt = generatedAt,
        exportedBy = Util.PlayerName(),
        exportId = exportId,
        part = partIndex,
        parts = partCount,
        view = {
            editable = true,
            mode = "patch",
            guildKey = guild.key,
            generatedAt = generatedAt,
            people = people,
        },
    }
end

function Store.ExportJsonParts(maxBytes)
    local guild = Store.GetGuild()
    if not guild then return nil, "not in a guild" end

    maxBytes = math.floor(tonumber(maxBytes) or DEFAULT_EXPORT_PART_BYTES)
    maxBytes = Util.Clamp(maxBytes, MIN_EXPORT_PART_BYTES, MAX_EXPORT_PART_BYTES)

    -- Keep a conservative envelope reserve so every JSON document remains well
    -- below the EditBox safety ceiling even with long guild/player names.
    local payloadBudget = math.max(1024, maxBytes - 1536)
    local projection = Store.BuildReadableProjection()
    local groups = {}
    local current = {}
    local currentBytes = 2

    for index = 1, #projection.people do
        local person = projection.people[index]
        local ok, encoded = pcall(Json.Encode, person)
        if not ok then return nil, "cannot encode " .. tostring(person.displayName or person.id) .. ": " .. tostring(encoded) end
        local encodedBytes = string.len(encoded)
        if encodedBytes > payloadBudget then
            return nil, "one person record exceeds the safe export-part limit: " .. tostring(person.displayName or person.id)
        end

        local separatorBytes = #current > 0 and 1 or 0
        if #current > 0 and currentBytes + separatorBytes + encodedBytes > payloadBudget then
            groups[#groups + 1] = current
            current = {}
            currentBytes = 2
            separatorBytes = 0
        end
        current[#current + 1] = person
        currentBytes = currentBytes + separatorBytes + encodedBytes
    end

    if #current > 0 or #groups == 0 then groups[#groups + 1] = current end

    local generatedAt = Util.Now()
    local exportId = Util.GenerateId("EX", tostring(guild.key) .. ":" .. tostring(generatedAt))
    local result = {}
    local totalBytes = 0
    local largestPart = 0

    for index = 1, #groups do
        local envelope = buildExportEnvelope(guild, groups[index], exportId, generatedAt, index, #groups)
        local ok, text = pcall(Json.Encode, envelope)
        if not ok then return nil, "cannot encode export part " .. tostring(index) .. ": " .. tostring(text) end
        local bytes = string.len(text)
        if bytes > maxBytes then
            return nil, "export part " .. tostring(index) .. " exceeded the safe size limit"
        end
        result[#result + 1] = text
        totalBytes = totalBytes + bytes
        if bytes > largestPart then largestPart = bytes end
    end

    return result, {
        parts = #result,
        people = #projection.people,
        bytes = totalBytes,
        largestPart = largestPart,
        maxPartBytes = maxBytes,
        exportId = exportId,
    }
end

function Store.ExportJson()
    local parts, details = Store.ExportJsonParts(MAX_EXPORT_PART_BYTES)
    if not parts then return nil, details end
    if #parts ~= 1 then
        return nil, "export requires " .. tostring(#parts) .. " safe JSON parts; use the Export / Import tab"
    end
    return parts[1]
end

local function normalizeEditableWarning(value, warningId, current)
    local warning = Util.DeepCopy(current or {})
    value = type(value) == "table" and value or {}
    warning.id = warningId
    warning.severity = Util.Clamp(math.floor(tonumber(value.severity or warning.severity) or 1), 1, 3)
    warning.category = Util.Trim(value.category or warning.category)
    if warning.category == "" then warning.category = "General" end
    warning.reason = Util.Trim(value.reason or warning.reason)
    warning.status = tostring(value.status or warning.status or "active") == "resolved" and "resolved" or "active"
    warning.lastAction = tostring(value.lastAction or warning.lastAction or "external-edit")
    warning.createdAt = tonumber(value.createdAt or warning.createdAt) or Util.Now()
    warning.createdBy = tostring(value.createdBy or warning.createdBy or Util.PlayerName())
    warning.modifiedAt = Util.Now()
    warning.modifiedBy = Util.PlayerName()
    if warning.status == "resolved" then
        warning.resolvedAt = tonumber(value.resolvedAt or warning.resolvedAt) or Util.Now()
        warning.resolvedBy = tostring(value.resolvedBy or warning.resolvedBy or Util.PlayerName())
        warning.resolution = Util.Trim(value.resolution or warning.resolution)
    else
        warning.resolvedAt = 0
        warning.resolvedBy = ""
        warning.resolution = ""
    end
    return warning
end

function Store.ApplyEditableProjection(view)
    if type(view) ~= "table" or type(view.people) ~= "table" then return false,"Invalid editable people list",0 end
    for _,row in ipairs(view.people) do
        if type(row) ~= "table" then return false,"Invalid editable person entry",0 end
        for _,field in ipairs({"privateNote","raidNote"}) do
            if row[field] ~= nil and (type(row[field]) ~= "string" or #row[field] > 2000) then
                return false,"Invalid or oversized "..field,0
            end
        end
        if row.warnings ~= nil and type(row.warnings) ~= "table" then return false,"Invalid warnings list",0 end
        if row.tags ~= nil and type(row.tags) ~= "table" then return false,"Invalid tags list",0 end
    end
    if GRM335.Permissions then
        if not GRM335.Permissions.Can("ManageMainAlt") then return false, "Import requires ManageMainAlt", 0 end
        for _, row in ipairs(type(view) == "table" and view.people or {}) do
            if row.privateNote ~= nil and not GRM335.Permissions.Can("EditPrivate") then return false, "Import contains a Private Note without edit permission", 0 end
            if row.warnings ~= nil and not GRM335.Permissions.Can("ManageWarnings") then return false, "Import contains warnings without edit permission", 0 end
            if row.tags ~= nil and not GRM335.Permissions.Can("EditTags") then return false, "Import contains tags without edit permission", 0 end
            if row.raidNote ~= nil and not GRM335.Permissions.Can("EditRaidNote") then return false, "Import contains Raid Notes without edit permission", 0 end
        end
    end
    local guild = Store.GetGuild()
    if not guild or type(view) ~= "table" then return false, "invalid editable view", 0 end
    if tostring(view.guildKey or guild.key) ~= tostring(guild.key) then return false, "editable view guild mismatch", 0 end
    if view.editable ~= true or type(view.people) ~= "table" then return true, nil, 0 end

    local changed = 0
    Store.BeginBatch()
    for index = 1, #view.people do
        local source = view.people[index]
        local personId = source and tostring(source.id or "") or ""
        local person = personId ~= "" and guild.persons[personId] or nil
        if person and not (person.deleted and person.deleted.d) then
            if source.displayName ~= nil and tostring(source.displayName) ~= tostring(Store.GetField(person, "displayName", "")) then
                if Store.SetPersonField(personId, "displayName", tostring(source.displayName)) then changed = changed + 1 end
            end
            if source.status ~= nil and tostring(source.status) ~= tostring(Store.GetField(person, "status", "active")) then
                if Store.SetPersonField(personId, "status", tostring(source.status)) then changed = changed + 1 end
            end
            if source.raidNote ~= nil and tostring(source.raidNote) ~= tostring(Store.GetField(person, "raidNote", "")) then
                if Store.SetPersonField(personId, "raidNote", tostring(source.raidNote)) then changed = changed + 1 end
            end
            if source.privateNote ~= nil and tostring(source.privateNote) ~= tostring(Store.GetField(person, "note", "")) then
                if Store.SetPersonField(personId, "note", tostring(source.privateNote)) then changed = changed + 1 end
            end
            if type(source.tags) == "table" then
                local before = table.concat(Store.GetTags(personId), "\n")
                local desired = {}
                for tagIndex = 1, #source.tags do
                    local label = Util.Trim(source.tags[tagIndex])
                    if label ~= "" then desired[#desired + 1] = label end
                end
                table.sort(desired, function(left, right) return string.lower(left) < string.lower(right) end)
                if before ~= table.concat(desired, "\n") then
                    Store.SetTags(personId, table.concat(desired, ", "))
                    changed = changed + 1
                end
            end

            if type(source.characters) == "table" then
                for characterIndex = 1, #source.characters do
                    local character = source.characters[characterIndex]
                    local characterValue = type(character) == "table" and (character.key or character.name) or character
                    local characterKey = Util.NormalizeCharacterKey(characterValue, guild.realm)
                    if characterKey ~= "" and guild.links[characterKey] and Store.GetPersonIdForCharacter(characterKey) ~= personId then
                        local operation = Store.LinkCharacter(characterKey, personId)
                        if operation then changed = changed + 1 end
                    end
                end
                local mainKey = Util.NormalizeCharacterKey(source.main, guild.realm)
                if mainKey ~= "" and Store.GetPersonIdForCharacter(mainKey) == personId and Store.GetMainKey(personId) ~= mainKey then
                    if Store.SetMain(personId, mainKey) then changed = changed + 1 end
                end
            end

            if type(source.warnings) == "table" then
                for warningIndex = 1, #source.warnings do
                    local incoming = source.warnings[warningIndex]
                    if type(incoming) == "table" then
                        local warningId = Util.Trim(incoming.id)
                        local currentWrapper = warningId ~= "" and person.warnings[warningId] or nil
                        if incoming.deleted == true then
                            if currentWrapper and not currentWrapper.d and Store.DeleteWarning(personId, warningId) then changed = changed + 1 end
                        else
                            if warningId == "" then warningId = Store.NewId("W") end
                            local current = currentWrapper and not currentWrapper.d and currentWrapper.v or nil
                            local normalized = normalizeEditableWarning(incoming, warningId, current)
                            if normalized.reason ~= "" then
                                local comparableCurrent = current and Util.DeepCopy(current) or nil
                                if comparableCurrent then
                                    comparableCurrent.modifiedAt = normalized.modifiedAt
                                    comparableCurrent.modifiedBy = normalized.modifiedBy
                                end
                                if not comparableCurrent or not valuesEqual(comparableCurrent, normalized) then
                                    if Store.Commit("warning.set", personId, warningId, normalized) then changed = changed + 1 end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    Store.EndBatch()
    return true, nil, changed
end

function Store.ImportJson(text, senderLabel)
    local decoded, err = Json.Decode(text)
    if not decoded then return false, err end
    if type(decoded) ~= "table" then return false, "Expected an export object" end
    if decoded.format ~= "GRM335-EXPORT" then return false, "unsupported export envelope" end

    local version = tonumber(decoded.version)
    if version == 1 then
        return false, "Legacy raw snapshot import is disabled; use an editable version-2 export or the original SavedVariables backup"

    end

    if version == 2 then
        if type(decoded.view) ~= "table" then return false, "version 2 export is missing its editable view" end
        local part = math.floor(tonumber(decoded.part) or 1)
        local parts = math.floor(tonumber(decoded.parts) or 1)
        if part < 1 or parts < 1 or part > parts then return false, "invalid export part metadata" end
        return Store.ApplyEditableProjection(decoded.view)
    end

    return false, "unsupported export version"
end

function Store.GetAudit()
    local guild = Store.GetGuild()
    local result = {}
    for _, entry in ipairs(guild and guild.audit or {}) do
        local allowed = true
        if GRM335.Permissions then
            if entry.noteKind == "officer" then
                allowed = GRM335.Roster.CanViewOfficerNotes()
            elseif entry.grmScope then allowed = GRM335.Permissions.CanRead(entry.grmScope)
            else allowed = GRM335.Permissions.Can("ReadPrivate") and GRM335.Permissions.Can("ReadWarnings") end
        end
        if allowed then result[#result + 1] = entry end
    end
    return result
end

function Store.GetConflicts()
    if GRM335.Permissions and (not GRM335.Permissions.Can("ReadPrivate") or not GRM335.Permissions.Can("ReadWarnings")) then return {} end
    local guild = Store.GetGuild()
    return guild and guild.conflicts or {}
end

function Store.ClearConflicts()
    if GRM335.Permissions and not GRM335.Permissions.Can("ManagePermissions") then return nil, "Read-only: ManagePermissions permission required" end
    local guild = Store.GetGuild()
    if guild then Util.Wipe(guild.conflicts); GRM335.Emit("DATA_CHANGED") end
end

function Store.GetStatistics()
    local guild = Store.GetGuild()
    local result = { persons = 0, characters = 0, warnings = 0, activeWarnings = 0, audit = 0, journal = 0, conflicts = 0 }
    if not guild then return result end
    local cache = getRuntimeCache(guild)
    if cache and cache.statistics then
        result.persons = cache.statistics.persons or 0
        result.characters = cache.statistics.characters or 0
        result.warnings = cache.statistics.warnings or 0
        result.activeWarnings = cache.statistics.activeWarnings or 0
    end
    result.audit = #Store.GetAudit()
    result.journal = 0
    for _, operation in ipairs(guild.journal or {}) do
        local _, scope = GRM335.Permissions.OperationCapability(operation)
        if scope and GRM335.Permissions.CanRead(scope) then result.journal = result.journal + 1 end
    end
    result.conflicts = #Store.GetConflicts()
    return result
end

function Store.GetPersonRows(query, includeFormer, sortKey, sortAscending, filters)
    local guild = Store.GetGuild()
    local rows = {}
    if not guild then return rows end

    local cache = getRuntimeCache(guild)
    local tokens = Util.TokenizeQuery(query or "")
    local canReadOfficer = GRM335.Roster.CanViewOfficerNotes()
    local includeOfficerNotes = canReadOfficer and Store.GetSettings().includeOfficerNotesInSearch
    local profileApi = GRM335.RosterProfiles or GRM335.Profile
    local validSortKeys = { name = true, rank = true, gs = true, tags = true, warnings = true, activity = true }
    sortKey = validSortKeys[tostring(sortKey or "")] and tostring(sortKey) or "name"
    sortAscending = sortAscending ~= false

    filters = type(filters) == "table" and filters or {}
    local membershipFilter = tostring(filters.membership or "all")
    local presenceFilter = tostring(filters.presence or "any")
    local activityFilter = tostring(filters.activity or "any")
    if membershipFilter ~= "guild" and membershipFilter ~= "external" then membershipFilter = "all" end
    if presenceFilter ~= "online" and presenceFilter ~= "offline"
        and presenceFilter ~= "party" and presenceFilter ~= "raid" then
        presenceFilter = "any"
    end
    if activityFilter ~= "active" and activityFilter ~= "inactive" and activityFilter ~= "unknown" then activityFilter = "any" end
    local policy = GRM335.Permissions and GRM335.Permissions.Policy and GRM335.Permissions.Policy() or nil
    local inactivityMonths = math.max(1, math.min(24, math.floor(tonumber(policy and policy.inactivityMonths) or 3)))
    local inactivitySeconds = inactivityMonths * 30 * 86400
    local partyKeys = type(filters.partyKeys) == "table" and filters.partyKeys or {}
    local raidKeys = type(filters.raidKeys) == "table" and filters.raidKeys or {}
    local deferProfileScores = filters.deferProfileScores == true and #tokens == 0 and sortKey ~= "gs"

    -- One bounded display model per guild. Native write/finance authorization
    -- never consumes this cache. Permission visibility is checked above even
    -- when only the viewport is being repainted.
    local function membershipKey(keys)
        local names = {}
        for key, present in pairs(keys) do if present then names[#names + 1] = tostring(key) end end
        table.sort(names)
        return table.concat(names, "\030")
    end
    local modelKey = table.concat({tostring(query or ""), tostring(includeFormer), sortKey, tostring(sortAscending),
        membershipFilter, presenceFilter, activityFilter, tostring(inactivityMonths), tostring(canReadOfficer),
        tostring(includeOfficerNotes), tostring(deferProfileScores), tostring(profileApi and profileApi.generation or 0),
        tostring(GRM335.State.contextGeneration), tostring(Store.IsLiveGuild()), membershipKey(partyKeys), membershipKey(raidKeys)}, "\031")
    if cache.personRows and cache.personRows.key == modelKey then return cache.personRows.rows end

    local function contains(value, expected)
        return string.find(string.lower(tostring(value or "")), expected, 1, true) ~= nil
    end

    local function formatScore(score)
        if profileApi and profileApi.FormatGearScore then return profileApi.FormatGearScore(score) end
        local numeric = tonumber(score) or 0
        if numeric <= 0 then return "" end
        return string.format("%.1fk", math.floor((numeric + 50) / 100) / 10)
    end

    local function getRosterScore(characterKey, roster)
        if deferProfileScores then return 0, "" end
        if profileApi and profileApi.GetRosterGearScore then
            local score, source = profileApi.GetRosterGearScore(characterKey, nil, true)
            return tonumber(score) or 0, tostring(source or "")
        end
        local publicScore = roster and tonumber(roster.noteGearScorePublic) or 0
        if publicScore > 0 then return publicScore, "Guild Note" end
        local officerScore = roster and tonumber(roster.noteGearScoreOfficer) or 0
        if officerScore > 0 then return officerScore, "Officer Note" end
        local profile = guild.profiles and guild.profiles[characterKey]
        local score = profile and tonumber(profile.gearScore) or 0
        return score, score > 0 and tostring(profile.source or "local profile") or ""
    end

    local function activityValue(record)
        if not record then return math.huge, true end
        if record.online then return 0, false end
        local seconds = tonumber(record.lastOnlineSeconds)
        if seconds ~= nil then return math.max(0, seconds), false end
        return math.huge, true
    end

    local function buildCharacterRows(characters, mainKey)
        local result = {}
        for index = 1, #characters do
            local characterKey = characters[index]
            local roster = guild.roster[characterKey]
            local score, source = getRosterScore(characterKey, roster)
            local activity, activityUnknown = activityValue(roster)
            result[#result + 1] = {
                key = characterKey,
                record = roster,
                isMain = characterKey == mainKey,
                gearScore = score,
                gearScoreText = formatScore(score),
                gearScoreSource = source,
                rankIndex = roster and tonumber(roster.rankIndex) or 99,
                rankName = roster and tostring(roster.rankName or "") or "",
                activityValue = activity,
                activityUnknown = activityUnknown,
            }
        end
        return result
    end

    local function parseScoreQuery(expected)
        if profileApi and profileApi.ParseGearScoreFromNote then
            local score = tonumber(profileApi.ParseGearScoreFromNote(expected)) or 0
            if score > 0 then return score end
        end
        local digits = string.gsub(expected or "", "[^%d]", "")
        return tonumber(digits) or 0
    end

    local function matches(personId, person, characters, characterRows, mainKey, mainRoster, tags, warnings, summary, anyOnline, personStatus)
        if #tokens == 0 then return true end

        local privateNote = tostring(Store.GetField(person, "note", ""))
        local plain = {
            string.lower(Store.GetDisplayName(personId)),
            string.lower(privateNote),
        }
        for index = 1, #tags do plain[#plain + 1] = string.lower(tags[index]) end
        for index = 1, #characterRows do
            local character = characterRows[index]
            local roster = character.record
            local profile = guild.profiles and guild.profiles[character.key]
            plain[#plain + 1] = string.lower(roster and roster.name or character.key)
            plain[#plain + 1] = string.lower(roster and roster.publicNote or "")
            plain[#plain + 1] = string.lower(roster and roster.rankName or "")
            plain[#plain + 1] = string.lower(roster and (roster.classFile or roster.class) or "")
            plain[#plain + 1] = string.lower(roster and roster.status or "")
            if character.gearScore > 0 then
                plain[#plain + 1] = tostring(character.gearScore)
                plain[#plain + 1] = string.lower(character.gearScoreText)
            end
            if profile or GRM335.RosterProfiles then
                local build1Spec = profileApi and profileApi.GetEffectiveSpec
                    and select(1, profileApi.GetEffectiveSpec(character.key)) or tostring(profile.spec or "")
                local build2Spec = profileApi and profileApi.GetEffectiveOffSpec
                    and select(1, profileApi.GetEffectiveOffSpec(character.key)) or tostring(profile.offSpec or "")
                plain[#plain + 1] = string.lower(tostring(build1Spec or ""))
                plain[#plain + 1] = string.lower(tostring(build2Spec or ""))
                local offScore = profileApi and profileApi.GetOffGearScore and tonumber((profileApi.GetOffGearScore(character.key, nil, true))) or 0
                if offScore > 0 then
                    plain[#plain + 1] = tostring(offScore)
                    plain[#plain + 1] = string.lower(formatScore(offScore))
                end
                local professionText = profileApi and profileApi.GetProfessionText
                    and profileApi.GetProfessionText(character.key) or ""
                plain[#plain + 1] = string.lower(tostring(professionText or ""))
                if profileApi.GetProfileText then plain[#plain+1]=string.lower(profileApi.GetProfileText(character.key)) end
            end
            if includeOfficerNotes then plain[#plain + 1] = string.lower(roster and roster.officerNote or "") end
        end
        for index = 1, #warnings do
            plain[#plain + 1] = string.lower(tostring(warnings[index].reason or ""))
            plain[#plain + 1] = string.lower(tostring(warnings[index].category or ""))
        end
        local haystack = table.concat(plain, "\n")

        for index = 1, #tokens do
            local raw = string.lower(tokens[index])
            local prefixName, expected = raw:match("^([^:]+):(.*)$")
            local tokenMatch = false

            if prefixName == "main" then
                tokenMatch = contains(mainRoster and mainRoster.name or mainKey or "", expected)
            elseif prefixName == "alt" then
                for characterIndex = 1, #characterRows do
                    local character = characterRows[characterIndex]
                    if not character.isMain and contains(character.record and character.record.name or character.key, expected) then
                        tokenMatch = true
                        break
                    end
                end
            elseif prefixName == "rank" then
                for characterIndex = 1, #characterRows do
                    if contains(characterRows[characterIndex].rankName, expected) then tokenMatch = true; break end
                end
            elseif prefixName == "class" then
                for characterIndex = 1, #characterRows do
                    local roster = characterRows[characterIndex].record
                    if contains(roster and (roster.classFile or roster.class) or "", expected) then tokenMatch = true; break end
                end
            elseif prefixName == "gs" or prefixName == "gearscore" then
                local threshold = parseScoreQuery(expected)
                for characterIndex = 1, #characterRows do
                    local character = characterRows[characterIndex]
                    local offScore = profileApi and profileApi.GetOffGearScore
                        and tonumber((profileApi.GetOffGearScore(character.key, nil, true))) or 0
                    if (threshold > 0 and (character.gearScore >= threshold or offScore >= threshold))
                        or contains(character.gearScore, expected)
                        or contains(character.gearScoreText, expected)
                        or contains(offScore, expected)
                        or contains(formatScore(offScore), expected) then
                        tokenMatch = true
                        break
                    end
                end
            elseif prefixName == "gs1" or prefixName == "build1gs" then
                local threshold = parseScoreQuery(expected)
                for characterIndex = 1, #characterRows do
                    local score = tonumber(characterRows[characterIndex].gearScore) or 0
                    if (threshold > 0 and score >= threshold)
                        or contains(score, expected)
                        or contains(characterRows[characterIndex].gearScoreText, expected) then
                        tokenMatch = true
                        break
                    end
                end
            elseif prefixName == "gs2" or prefixName == "build2gs"
                or prefixName == "offgs" or prefixName == "offgearscore" then
                local threshold = parseScoreQuery(expected)
                for characterIndex = 1, #characterRows do
                    local offScore = profileApi and profileApi.GetOffGearScore
                        and tonumber((profileApi.GetOffGearScore(characterRows[characterIndex].key, nil, true))) or 0
                    if (threshold > 0 and offScore >= threshold)
                        or contains(offScore, expected)
                        or contains(formatScore(offScore), expected) then
                        tokenMatch = true
                        break
                    end
                end
            elseif prefixName=="gls" or prefixName=="gls1" or prefixName=="gls2" then
                local threshold=parseScoreQuery(expected)
                for _,character in ipairs(characters) do
                    for group=1,2 do if prefixName=="gls" or prefixName=="gls"..group then
                        local m=profileApi.GetStoredGearLensScore and profileApi.GetStoredGearLensScore(character,group)
                        if m and ((threshold>0 and m.value>=threshold) or contains(m.value,expected)) then tokenMatch=true end
                    end end
                    if tokenMatch then break end
                end
            elseif prefixName == "spec" then
                for characterIndex = 1, #characters do
                    local characterKey = characters[characterIndex]
                    local build1Spec = profileApi and profileApi.GetEffectiveSpec
                        and select(1, profileApi.GetEffectiveSpec(characterKey)) or ""
                    local build2Spec = profileApi and profileApi.GetEffectiveOffSpec
                        and select(1, profileApi.GetEffectiveOffSpec(characterKey)) or ""
                    if contains(build1Spec, expected) or contains(build2Spec, expected) then tokenMatch = true; break end
                end
            elseif prefixName == "build1" or prefixName == "spec1" or prefixName == "mainspec" then
                for characterIndex = 1, #characters do
                    local build1Spec = profileApi and profileApi.GetEffectiveSpec
                        and select(1, profileApi.GetEffectiveSpec(characters[characterIndex])) or ""
                    if contains(build1Spec, expected) then tokenMatch = true; break end
                end
            elseif prefixName == "build2" or prefixName == "spec2" or prefixName == "offspec" then
                for characterIndex = 1, #characters do
                    local build2Spec = profileApi and profileApi.GetEffectiveOffSpec
                        and select(1, profileApi.GetEffectiveOffSpec(characters[characterIndex])) or ""
                    if contains(build2Spec, expected) then tokenMatch = true; break end
                end
            elseif prefixName == "prof" or prefixName == "profession" then
                for characterIndex = 1, #characters do
                    local professionText = profileApi and profileApi.GetProfessionText
                        and profileApi.GetProfessionText(characters[characterIndex]) or ""
                    if contains(professionText, expected) then tokenMatch = true; break end
                end
            elseif prefixName == "tag" then
                for tagIndex = 1, #tags do
                    if contains(tags[tagIndex], expected) then tokenMatch = true; break end
                end
            elseif prefixName == "private" or prefixName == "personal" or prefixName == "pnote" then
                tokenMatch = contains(privateNote, expected)
            elseif prefixName == "public" then
                for characterIndex = 1, #characterRows do
                    local roster = characterRows[characterIndex].record
                    if contains(roster and roster.publicNote or "", expected) then tokenMatch = true; break end
                end
            elseif prefixName == "officer" or prefixName == "onote" then
                for characterIndex = 1, #characterRows do
                    local roster = characterRows[characterIndex].record
                    if contains(canReadOfficer and roster and roster.officerNote or "", expected) then tokenMatch = true; break end
                end
            elseif prefixName == "note" then
                tokenMatch = contains(privateNote, expected)
                if not tokenMatch then
                    for characterIndex = 1, #characterRows do
                        local roster = characterRows[characterIndex].record
                        if contains(roster and roster.publicNote or "", expected)
                            or contains(canReadOfficer and roster and roster.officerNote or "", expected) then
                            tokenMatch = true
                            break
                        end
                    end
                end
            elseif prefixName == "warn" then
                if expected == "active" then
                    tokenMatch = (summary.active or 0) > 0
                elseif expected == "resolved" then
                    for warningIndex = 1, #warnings do
                        if warnings[warningIndex].status == "resolved" then tokenMatch = true; break end
                    end
                else
                    local severity = tonumber(expected)
                    for warningIndex = 1, #warnings do
                        local warning = warnings[warningIndex]
                        if severity and tonumber(warning.severity) == severity then tokenMatch = true; break end
                        if contains(tostring(warning.reason or "") .. " " .. tostring(warning.category or ""), expected) then tokenMatch = true; break end
                    end
                end
            elseif prefixName == "online" then
                local wantsOnline = expected == "true" or expected == "yes" or expected == "1" or expected == "online"
                local wantsOffline = expected == "false" or expected == "no" or expected == "0" or expected == "offline"
                tokenMatch = (wantsOnline and anyOnline == true) or (wantsOffline and anyOnline ~= true)
            elseif prefixName == "status" then
                tokenMatch = contains(personStatus or "active", expected)
                if not tokenMatch then
                    for characterIndex = 1, #characterRows do
                        local roster = characterRows[characterIndex].record
                        if contains(roster and roster.status or "unknown", expected) then tokenMatch = true; break end
                    end
                end
            else
                tokenMatch = string.find(haystack, raw, 1, true) ~= nil
            end
            if not tokenMatch then return false end
        end
        return true
    end

    local function personActivity(characterRows, anyOnline)
        local memberCount, knownCount, hasUnknown = 0, 0, false
        local mostRecent = math.huge
        if anyOnline then return "active", 0, false end
        for index = 1, #characterRows do
            local roster = characterRows[index].record
            if roster and roster.status == "member" then
                memberCount = memberCount + 1
                local seconds = tonumber(roster.lastOnlineSeconds)
                if seconds ~= nil then
                    knownCount = knownCount + 1
                    if seconds < mostRecent then mostRecent = math.max(0, seconds) end
                else
                    hasUnknown = true
                end
            end
        end
        if memberCount == 0 then return "unknown", math.huge, true end
        if knownCount > 0 and mostRecent < inactivitySeconds then return "active", mostRecent, false end
        if hasUnknown then return "unknown", mostRecent, true end
        if knownCount == memberCount and mostRecent >= inactivitySeconds then return "inactive", mostRecent, false end
        return "unknown", mostRecent, true
    end

    local function compareText(left, right, ascending, emptyLast)
        left, right = string.lower(tostring(left or "")), string.lower(tostring(right or ""))
        if emptyLast and (left == "") ~= (right == "") then return left ~= "" end
        if left == right then return nil end
        if ascending then return left < right end
        return left > right
    end

    local function compareNumber(left, right, ascending, unknownPredicate)
        left, right = tonumber(left) or 0, tonumber(right) or 0
        local leftUnknown = unknownPredicate and unknownPredicate(left) or false
        local rightUnknown = unknownPredicate and unknownPredicate(right) or false
        if leftUnknown ~= rightUnknown then return not leftUnknown end
        if left == right then return nil end
        if ascending then return left < right end
        return left > right
    end

    local function compareCharacter(left, right)
        if left.isMain ~= right.isMain then return left.isMain end
        local result
        if sortKey == "rank" then
            result = compareNumber(left.rankIndex, right.rankIndex, sortAscending, function(value) return value >= 99 end)
        elseif sortKey == "gs" then
            result = compareNumber(left.gearScore, right.gearScore, sortAscending, function(value) return value <= 0 end)
        elseif sortKey == "activity" then
            if left.activityUnknown ~= right.activityUnknown then return not left.activityUnknown end
            result = compareNumber(left.activityValue, right.activityValue, sortAscending)
        end
        if result ~= nil then return result end
        local leftName = left.record and left.record.name or left.key
        local rightName = right.record and right.record.name or right.key
        result = compareText(leftName, rightName, sortKey == "name" and sortAscending or true)
        if result ~= nil then return result end
        return tostring(left.key) < tostring(right.key)
    end

    -- Overlay readable note suggestions on the view only. The canonical
    -- links, sync revisions and permissions stay in the guild store.
    local groups = cache.charactersByPerson
    if GRM335.GetVisibleNoteMain and Store.IsLiveGuild() then
        local overrides, hidden = {}, {}
        for personId, characters in pairs(groups) do
            if #characters == 1 then
                local key = characters[1]
                local target = GRM335.GetVisibleNoteMain(guild, key)
                local link = target and guild.links[target]
                local targetId = link and not link.d and link.v
                if targetId and targetId ~= personId and groups[targetId] then
                    local combined = overrides[targetId]
                    if not combined then
                        combined = {}
                        for i, character in ipairs(groups[targetId]) do combined[i] = character end
                        overrides[targetId] = combined
                    end
                    combined[#combined+1] = key
                    hidden[personId] = true
                end
            end
        end
        if next(hidden) then
            local visible = {}
            for personId, characters in pairs(groups) do
                if not hidden[personId] then visible[personId] = overrides[personId] or characters end
            end
            groups = visible
        end
    end

    for personId, characters in pairs(groups) do
        local person = guild.persons[personId]
        local deleted = person and person.deleted and (person.deleted.d or person.deleted.v == true)
        if person and not deleted and #characters > 0 then
            local mainKey = Store.GetField(person, "main", characters[1])
            if not Util.ArrayContains(characters, mainKey) then mainKey = characters[1] end
            local mainRoster = guild.roster[mainKey]
            local characterRows = buildCharacterRows(characters, mainKey)
            local hasCurrent = false
            local hasGuildMember = false
            local hasExternal = false
            local anyOnline = false
            local inParty = false
            local inRaid = false
            local activityRoster = mainRoster

            for characterIndex = 1, #characterRows do
                local character = characterRows[characterIndex]
                local roster = character.record
                if roster and roster.status ~= "former" then hasCurrent = true end
                if roster and roster.status == "member" then hasGuildMember = true end
                if roster and roster.status == "external" then hasExternal = true end
                if partyKeys[character.key] then inParty = true end
                if raidKeys[character.key] then inRaid = true end
                if roster and (roster.online or partyKeys[character.key] or raidKeys[character.key]) then
                    anyOnline = true
                    activityRoster = roster
                elseif not anyOnline and roster and (not activityRoster
                    or activityRoster.status == "former"
                    or (tonumber(roster.lastOnlineSeconds) or math.huge) < (tonumber(activityRoster.lastOnlineSeconds) or math.huge)) then
                    activityRoster = roster
                end
            end

            local membershipMatches = membershipFilter == "all"
                or (membershipFilter == "guild" and hasGuildMember)
                or (membershipFilter == "external" and hasExternal)
            local presenceMatches = presenceFilter == "any"
                or (presenceFilter == "online" and anyOnline)
                or (presenceFilter == "offline" and not anyOnline)
                or (presenceFilter == "party" and inParty)
                or (presenceFilter == "raid" and inRaid)
            local activityState, personActivitySeconds, personActivityUnknown = personActivity(characterRows, anyOnline)
            local activityMatches = activityFilter == "any" or activityFilter == activityState

            if (includeFormer or hasCurrent) and membershipMatches and presenceMatches and activityMatches then
                local tags = cache.tagsByPerson[personId] or {}
                local warnings = cache.warningsByPerson[personId] or {}
                local summary = cache.warningSummaryByPerson[personId] or { active = 0, maximum = 0, total = 0 }
                local personStatus = Store.GetField(person, "status", "active")
                local effectiveStatus = activityState == "inactive" and "inactive" or personStatus
                if matches(personId, person, characters, characterRows, mainKey, mainRoster, tags, warnings, summary, anyOnline, effectiveStatus) then
                    local tagsCopy = {}
                    for tagIndex = 1, #tags do tagsCopy[tagIndex] = tags[tagIndex] end
                    local charactersCopy = {}
                    for characterIndex = 1, #characters do charactersCopy[characterIndex] = characters[characterIndex] end
                    table.sort(characterRows, compareCharacter)
                    local mainCharacter
                    for characterIndex = 1, #characterRows do
                        if characterRows[characterIndex].isMain then mainCharacter = characterRows[characterIndex]; break end
                    end
                    mainCharacter = mainCharacter or characterRows[1]
                    rows[#rows + 1] = {
                        id = personId,
                        displayName = Store.GetDisplayName(personId),
                        mainKey = mainKey,
                        mainRoster = mainRoster,
                        mainCharacter = mainCharacter,
                        mainGearScore = mainCharacter and mainCharacter.gearScore or 0,
                        mainGearScoreText = mainCharacter and mainCharacter.gearScoreText or "",
                        mainGearScoreSource = mainCharacter and mainCharacter.gearScoreSource or "",
                        mainRankIndex = mainCharacter and mainCharacter.rankIndex or 99,
                        mainRankName = mainCharacter and mainCharacter.rankName or "",
                        characters = charactersCopy,
                        characterRows = characterRows,
                        characterCount = #characters,
                        tags = tagsCopy,
                        tagsText = table.concat(tags, ", "),
                        activeWarnings = summary.active or 0,
                        totalWarnings = summary.total or 0,
                        maxSeverity = summary.maximum or 0,
                        online = anyOnline,
                        inParty = inParty,
                        inRaid = inRaid,
                        hasGuildMember = hasGuildMember,
                        hasExternal = hasExternal,
                        activityRoster = activityRoster,
                        activityState = activityState,
                        inactive = activityState == "inactive",
                        activityUnknown = personActivityUnknown,
                        personActivitySeconds = personActivitySeconds,
                        inactivityMonths = inactivityMonths,
                        hasCurrent = hasCurrent,
                        privateNote = Store.GetField(person, "note", ""),
                    }
                end
            end
        end
    end

    table.sort(rows, function(left, right)
        local result
        if sortKey == "rank" then
            result = compareNumber(left.mainRankIndex, right.mainRankIndex, sortAscending, function(value) return value >= 99 end)
        elseif sortKey == "gs" then
            result = compareNumber(left.mainGearScore, right.mainGearScore, sortAscending, function(value) return value <= 0 end)
        elseif sortKey == "tags" then
            result = compareText(left.tagsText, right.tagsText, sortAscending, true)
        elseif sortKey == "warnings" then
            result = compareNumber(left.activeWarnings, right.activeWarnings, sortAscending)
            if result == nil then result = compareNumber(left.maxSeverity, right.maxSeverity, sortAscending) end
            if result == nil then result = compareNumber(left.totalWarnings, right.totalWarnings, sortAscending) end
        elseif sortKey == "activity" then
            local leftUnknown = left.activityUnknown == true
            local rightUnknown = right.activityUnknown == true
            if leftUnknown ~= rightUnknown then return not leftUnknown end
            result = compareNumber(left.personActivitySeconds, right.personActivitySeconds, sortAscending)
        else
            result = compareText(left.displayName, right.displayName, sortAscending)
        end
        if result ~= nil then return result end
        result = compareText(left.displayName, right.displayName, true)
        if result ~= nil then return result end
        return tostring(left.id) < tostring(right.id)
    end)
    cache.personRows = {key = modelKey, rows = rows}
    return rows
end

-- <summary>Invalidate derived views after scoped replication or a permission change.</summary>
function Store.Invalidate()
    local guild=Store.GetGuild()
    if guild then invalidate(guild) end
end
