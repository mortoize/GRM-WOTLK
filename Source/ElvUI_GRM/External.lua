if not GRM335 or not GRM335.Enabled then return end

local Util = GRM335.Util
local Store = GRM335.Store
local Roster = GRM335.Roster

local External = {}
GRM335.External = External
GRM335.Modules.External = true

-- External characters are synchronized without changing the existing protocol:
-- verified character metadata is stored as versioned fields on a hidden system
-- person, while the ordinary revisioned character -> person link represents the
-- main/alt relationship. The system person has no character links and therefore
-- never appears in roster/person statistics or the editable person list.
local REGISTRY_PERSON_ID = "SYS:EXTERNAL-CHARACTERS"
local FIELD_PREFIX = "character:"
local WHO_TIMEOUT_SECONDS = 8

External.pendingWho = nil
External.initialized = false
External.materializing = false
External.verifiedCandidates = {}
External.metrics = {
    verifiedUnits = 0,
    verifiedWho = 0,
    whoMisses = 0,
    added = 0,
    removed = 0,
    materialized = 0,
}

local classLookup = {}
if LOCALIZED_CLASS_NAMES_MALE then
    for classFile, localized in pairs(LOCALIZED_CLASS_NAMES_MALE) do
        classLookup[string.lower(tostring(localized or ""))] = string.upper(tostring(classFile or "UNKNOWN"))
    end
end
if LOCALIZED_CLASS_NAMES_FEMALE then
    for classFile, localized in pairs(LOCALIZED_CLASS_NAMES_FEMALE) do
        classLookup[string.lower(tostring(localized or ""))] = string.upper(tostring(classFile or "UNKNOWN"))
    end
end

local function normalizeClassFile(className, classFile)
    local explicit = string.upper(Util.Trim(classFile))
    if explicit ~= "" then return explicit end
    return classLookup[string.lower(Util.Trim(className))] or "UNKNOWN"
end

local function registryField(characterKey)
    return FIELD_PREFIX .. tostring(characterKey or "")
end

local function characterKeyFromField(field)
    local text = tostring(field or "")
    if string.sub(text, 1, string.len(FIELD_PREFIX)) ~= FIELD_PREFIX then return nil end
    local key = string.sub(text, string.len(FIELD_PREFIX) + 1)
    return key ~= "" and key or nil
end

local function normalizeMetadata(value)
    if type(value) ~= "table" then return nil end
    local realm = Util.Trim(value.realm)
    if realm == "" then realm = tostring(GRM335.State.realm or GetRealmName() or "") end
    local name = Util.ShortName(Util.Trim(value.name or value.fullName))
    local key = Util.NormalizeCharacterKey(value.key or name, realm)
    if name == "" or key == "" then return nil end

    local verifiedAt = tonumber(value.verifiedAt or value.lastVerifiedAt) or 0
    local source = Util.Trim(value.verificationSource or value.source)
    if verifiedAt <= 0 or source == "" then return nil end

    local metadata = {
        key = key,
        name = name,
        fullName = Util.Trim(value.fullName) ~= "" and Util.Trim(value.fullName) or name,
        realm = realm,
        level = math.max(0, math.floor(tonumber(value.level) or 0)),
        class = Util.Trim(value.class),
        classFile = normalizeClassFile(value.class, value.classFile),
        race = Util.Trim(value.race),
        sex = tonumber(value.sex),
        faction = Util.Trim(value.faction),
        zone = Util.Trim(value.zone),
        guildName = Util.Trim(value.guildName or value.guild),
        guildRankName = Util.Trim(value.guildRankName or value.guildRank),
        guid = Util.Trim(value.guid),
        verifiedAt = verifiedAt,
        verifiedBy = Util.Trim(value.verifiedBy) ~= "" and Util.Trim(value.verifiedBy) or Util.PlayerName(),
        verificationSource = source,
        onlineWhenVerified = value.onlineWhenVerified == true,
    }
    return metadata
end

local function currentGuildName()
    return string.lower(Util.Trim(GRM335.State.guildName or (GetGuildInfo and GetGuildInfo("player")) or ""))
end

local function isCurrentGuildName(name)
    local expected = currentGuildName()
    return expected ~= "" and string.lower(Util.Trim(name)) == expected
end

local function getRegistryPerson()
    return Store.GetPerson(REGISTRY_PERSON_ID)
end

local function ensureRegistry()
    local person = getRegistryPerson()
    if person and not (person.deleted and (person.deleted.d or person.deleted.v == true)) then return person end
    Store.Commit("person.create", REGISTRY_PERSON_ID, nil, {
        displayName = "External character registry",
        main = "",
        note = "",
        status = "system",
    })
    return getRegistryPerson()
end

local function directMetadata(character)
    local guild = Store.GetGuild()
    if not guild then return nil end
    local key = Util.NormalizeCharacterKey(character, guild.realm)
    local person = getRegistryPerson()
    local wrapper = person and person.fields and person.fields[registryField(key)] or nil
    if not wrapper or wrapper.d then return nil end
    return normalizeMetadata(wrapper.v)
end

function External.GetMetadata(character)
    local guild = Store.GetGuild()
    if not guild then return nil end
    local key = Roster.ResolveCharacterKey(character) or Util.NormalizeCharacterKey(character, guild.realm)
    return key and directMetadata(key) or nil
end

function External.GetAll()
    local result = {}
    local person = getRegistryPerson()
    for field, wrapper in pairs(person and person.fields or {}) do
        local key = characterKeyFromField(field)
        if key and wrapper and not wrapper.d then
            local metadata = normalizeMetadata(wrapper.v)
            if metadata then result[key] = metadata end
        end
    end
    return result
end

function External.IsExternal(character)
    local record = Roster.GetRecord(character)
    return record ~= nil and record.status == "external"
end

local function materializeRecord(guild, metadata)
    local key = metadata.key
    local existing = guild.roster[key]
    if existing and existing.status == "member" then
        existing.external = nil
        existing.externalGuild = nil
        existing.externalVerifiedAt = nil
        existing.externalVerifiedBy = nil
        existing.externalVerificationSource = nil
        return false
    end

    local record = existing or {}
    record.key = key
    record.name = metadata.name
    record.fullName = metadata.fullName ~= "" and metadata.fullName or metadata.name
    record.rankName = "External"
    record.rankIndex = 999
    record.level = metadata.level
    record.class = metadata.class
    record.classFile = metadata.classFile
    record.zone = metadata.zone
    record.online = false
    record.afkStatus = ""
    record.rosterIndex = nil
    record.lastOnlineSeconds = nil
    record.lastSeenAt = metadata.verifiedAt
    record.firstSeenAt = tonumber(record.firstSeenAt) or metadata.verifiedAt
    record.status = "external"
    record.external = true
    record.externalGuild = metadata.guildName
    record.externalGuildRank = metadata.guildRankName
    record.externalVerifiedAt = metadata.verifiedAt
    record.externalVerifiedBy = metadata.verifiedBy
    record.externalVerificationSource = metadata.verificationSource
    record.externalGuid = metadata.guid
    -- Retain historical Guild/Officer Notes if this character used to be in the
    -- guild. They are read-only while external and can still provide profile data.
    record.publicNote = tostring(record.publicNote or "")
    record.officerNote = tostring(record.officerNote or "")
    record.noteGearScorePublic = tonumber(record.noteGearScorePublic) or 0
    record.noteGearScoreOfficer = tonumber(record.noteGearScoreOfficer) or 0
    guild.roster[key] = record
    return true
end

function External.MaterializeAll(silent)
    if External.materializing then return 0 end
    local guild = Store.GetGuild()
    if not guild then return 0 end
    External.materializing = true

    local metadataByKey = External.GetAll()
    local changed = 0
    for key, metadata in pairs(metadataByKey) do
        if materializeRecord(guild, metadata) then changed = changed + 1 end
        if Roster and Roster.nameIndex then Roster.nameIndex[Util.NormalizeName(metadata.name)] = key end
    end

    -- Remove runtime projections whose synchronized registry entry was deleted.
    for key, record in pairs(guild.roster) do
        if record.status == "external" and not metadataByKey[key] then
            guild.roster[key] = nil
            if guild.profiles then guild.profiles[key] = nil end
            if Roster and Roster.nameIndex and Roster.nameIndex[Util.NormalizeName(record.name)] == key then
                Roster.nameIndex[Util.NormalizeName(record.name)] = nil
            end
            changed = changed + 1
        end
    end

    External.materializing = false
    External.metrics.materialized = (tonumber(External.metrics.materialized) or 0) + changed
    if changed > 0 and not silent then GRM335.Emit("EXTERNAL_UPDATED", changed) end
    return changed
end

local function issueVerification(metadata)
    local valid = normalizeMetadata(metadata)
    if not valid then return nil end
    local token = Util.HashHex(tostring(GRM335DB and GRM335DB.nodeId or "node") .. ":"
        .. tostring(valid.key) .. ":" .. tostring(Util.Now()) .. ":" .. tostring(math.random(1, 2147483646)))
    local expiresAt = (GetTime and GetTime() or 0) + 180
    External.verifiedCandidates[token] = {
        key = valid.key,
        metadata = Util.DeepCopy(valid),
        expiresAt = expiresAt,
    }
    valid._verificationToken = token
    return valid
end

local function consumeVerification(metadata)
    if type(metadata) ~= "table" then return nil, "verify the character by target, mouseover or exact /who first" end
    local token = tostring(metadata._verificationToken or "")
    local candidate = token ~= "" and External.verifiedCandidates[token] or nil
    if not candidate then return nil, "the character verification is missing or has already been used" end
    External.verifiedCandidates[token] = nil
    local now = GetTime and GetTime() or 0
    if now > (tonumber(candidate.expiresAt) or 0) then return nil, "the character verification expired; verify it again" end
    local supplied = normalizeMetadata(metadata)
    local stored = normalizeMetadata(candidate.metadata)
    if not supplied or not stored or supplied.key ~= candidate.key or stored.key ~= candidate.key then
        return nil, "the character verification no longer matches the selected character"
    end
    -- Use the module-owned snapshot, not caller-modified metadata. This prevents
    -- an arbitrary typed name from being made valid by copying a token onto it.
    return stored
end

local function validateExternalCandidate(metadata)
    metadata = normalizeMetadata(metadata)
    if not metadata then return nil, "the character has not been verified by target/mouseover or an exact /who result" end
    local record = Roster.GetRecord(metadata.key)
    if record and record.status == "member" then return nil, metadata.name .. " is already in the current guild roster" end
    if isCurrentGuildName(metadata.guildName) then return nil, metadata.name .. " is already in the current guild" end
    return metadata
end

function External.VerifyUnit(unit)
    unit = tostring(unit or "target")
    if not UnitExists or not UnitExists(unit) then return nil, "no character is available on " .. unit end
    if not UnitIsPlayer or not UnitIsPlayer(unit) then return nil, "the selected unit is not a player character" end

    local name, unitRealm = UnitName(unit)
    name = Util.ShortName(name)
    if not name or name == "" then return nil, "the selected character name is unavailable" end
    local realm = Util.Trim(unitRealm)
    if realm == "" then realm = tostring(GRM335.State.realm or GetRealmName() or "") end

    local guildName, guildRankName = "", ""
    if GetGuildInfo then
        local ok, first, second = pcall(GetGuildInfo, unit)
        if ok then guildName, guildRankName = tostring(first or ""), tostring(second or "") end
    end
    local existing = Roster.GetRecord(Util.CharacterKey(name, realm))
    if (existing and existing.status == "member") or isCurrentGuildName(guildName) then
        return nil, name .. " is already in the current guild roster"
    end

    local className, classFile = "", ""
    if UnitClass then className, classFile = UnitClass(unit) end
    local raceName = UnitRace and UnitRace(unit) or ""
    local metadata = normalizeMetadata({
        key = Util.CharacterKey(name, realm),
        name = name,
        fullName = name,
        realm = realm,
        level = UnitLevel and UnitLevel(unit) or 0,
        class = className,
        classFile = classFile,
        race = raceName,
        faction = UnitFactionGroup and UnitFactionGroup(unit) or "",
        guildName = guildName,
        guildRankName = guildRankName,
        guid = UnitGUID and UnitGUID(unit) or "",
        verifiedAt = Util.Now(),
        verifiedBy = Util.PlayerName(),
        verificationSource = unit == "target" and "target" or (unit == "mouseover" and "mouseover" or "unit:" .. unit),
        onlineWhenVerified = true,
    })
    local valid, err = validateExternalCandidate(metadata)
    if not valid then return nil, err end
    External.metrics.verifiedUnits = (tonumber(External.metrics.verifiedUnits) or 0) + 1
    return issueVerification(valid)
end

local function finishWho(success, metadata, message)
    local pending = External.pendingWho
    if not pending then return end
    External.pendingWho = nil
    if SetWhoToUI then pcall(SetWhoToUI, 0) end
    if type(pending.callback) == "function" then
        local ok, err = pcall(pending.callback, success == true, metadata, message)
        if not ok then GRM335.Error("external /who callback failed: " .. tostring(err)) end
    end
end

function External.CancelWhoVerification(reason)
    if not External.pendingWho then return false end
    finishWho(false, nil, reason or "verification cancelled")
    return true
end

function External.BeginWhoVerification(name, callback)
    local guild = Store.GetGuild()
    if not guild then return false, "guild context is unavailable" end
    local shortName = Util.ShortName(Util.Trim(name))
    if shortName == "" or string.find(shortName, "%s") then return false, "enter one exact character name" end
    if External.pendingWho then return false, "another /who verification is already in progress" end

    local key = Util.CharacterKey(shortName, guild.realm)
    local member = guild.roster[key]
    if member and member.status == "member" then return false, shortName .. " is already in the current guild roster" end
    if not SendWho or not GetNumWhoResults or not GetWhoInfo then return false, "the 3.3.5 /who API is unavailable" end

    local token = tostring(Util.Now()) .. ":" .. tostring(math.random(100000, 999999))
    External.pendingWho = {
        token = token,
        name = shortName,
        normalizedName = Util.NormalizeName(shortName),
        callback = callback,
        startedAt = GetTime and GetTime() or 0,
    }
    if SetWhoToUI then pcall(SetWhoToUI, 1) end
    local ok, err = pcall(SendWho, 'n-"' .. shortName .. '"')
    if not ok then
        finishWho(false, nil, "unable to start /who verification: " .. tostring(err))
        return false, tostring(err)
    end

    Util.After(WHO_TIMEOUT_SECONDS, function()
        if External.pendingWho and External.pendingWho.token == token then
            External.metrics.whoMisses = (tonumber(External.metrics.whoMisses) or 0) + 1
            finishWho(false, nil, shortName .. " was not returned by /who. The character must be online, or target/mouseover it later.")
        end
    end)
    return true
end

function External.OnWhoListUpdate()
    local pending = External.pendingWho
    if not pending then return end
    local count = tonumber(GetNumWhoResults and GetNumWhoResults()) or 0
    local found = nil
    for index = 1, count do
        local name, guildName, level, raceName, className, zone, classFile, sex = GetWhoInfo(index)
        if name and Util.NormalizeName(name) == pending.normalizedName then
            found = normalizeMetadata({
                key = Util.CharacterKey(name, GRM335.State.realm),
                name = Util.ShortName(name),
                fullName = name,
                realm = GRM335.State.realm,
                level = level,
                race = raceName,
                class = className,
                classFile = classFile,
                sex = sex,
                zone = zone,
                guildName = guildName,
                verifiedAt = Util.Now(),
                verifiedBy = Util.PlayerName(),
                verificationSource = "who",
                onlineWhenVerified = true,
            })
            break
        end
    end

    if not found then
        External.metrics.whoMisses = (tonumber(External.metrics.whoMisses) or 0) + 1
        finishWho(false, nil, pending.name .. " was not found in the exact /who results. It may be offline or unavailable to your faction.")
        return
    end
    local valid, err = validateExternalCandidate(found)
    if not valid then finishWho(false, nil, err); return end
    External.metrics.verifiedWho = (tonumber(External.metrics.verifiedWho) or 0) + 1
    finishWho(true, issueVerification(valid), "verified online by /who")
end

local function ensureStandalonePerson(guild, metadata)
    local existing = Store.GetPersonIdForCharacter(metadata.key)
    if existing then return existing end
    local personId = "P:" .. metadata.key
    Store.Commit("person.create", personId, nil, {
        displayName = metadata.name,
        main = metadata.key,
        note = "",
        status = "active",
    })
    Store.Commit("link.set", metadata.key, "person", personId)
    return personId
end

function External.AddVerified(metadata, targetPersonId, makeMain)
    if GRM335.Permissions and not GRM335.Permissions.Can("ManageMainAlt") then return nil, "Read-only: ManageMainAlt permission required" end
    local guild = Store.GetGuild()
    if not guild then return nil, "guild context is unavailable" end
    local verified, verificationError = consumeVerification(metadata)
    if not verified then return nil, verificationError end
    local valid, err = validateExternalCandidate(verified)
    if not valid then return nil, err end
    metadata = valid

    if targetPersonId and not Store.GetPerson(targetPersonId) then return nil, "the selected target person no longer exists" end

    Store.BeginBatch()
    ensureRegistry()
    Store.Commit("person.field", REGISTRY_PERSON_ID, registryField(metadata.key), metadata)
    materializeRecord(guild, metadata)

    local personId
    if targetPersonId then
        local currentPerson = Store.GetPersonIdForCharacter(metadata.key)
        if currentPerson ~= targetPersonId then
            local operation, linkError = Store.LinkCharacter(metadata.key, targetPersonId)
            if not operation and linkError ~= "already linked" then
                Store.EndBatch()
                return nil, linkError
            end
        end
        personId = targetPersonId
    else
        personId = ensureStandalonePerson(guild, metadata)
    end

    if makeMain then
        local operation, mainError = Store.SetMain(personId, metadata.key)
        if not operation and mainError ~= "older revision" then
            Store.EndBatch()
            return nil, mainError
        end
    end
    Store.AddLocalAudit("external.add", metadata.key,
        metadata.name .. " verified via " .. metadata.verificationSource
            .. (metadata.guildName ~= "" and ("; current guild: " .. metadata.guildName) or "; currently unguilded"))
    Store.EndBatch()

    External.MaterializeAll(true)
    if Roster and Roster.nameIndex then Roster.nameIndex[Util.NormalizeName(metadata.name)] = metadata.key end
    External.metrics.added = (tonumber(External.metrics.added) or 0) + 1
    GRM335.Emit("EXTERNAL_UPDATED", 1, metadata.key)
    GRM335.Emit("ROSTER_UPDATED", 0, true, true)
    return metadata.key, personId
end

function External.Remove(character)
    if GRM335.Permissions and not GRM335.Permissions.Can("ManageMainAlt") then return nil, "Read-only: ManageMainAlt permission required" end
    local guild = Store.GetGuild()
    if not guild then return nil, "guild context is unavailable" end
    local key = Roster.ResolveCharacterKey(character) or Util.NormalizeCharacterKey(character, guild.realm)
    local metadata = directMetadata(key)
    if not metadata then return nil, "character is not a verified external record" end
    local record = guild.roster[key]
    if record and record.status == "member" then return nil, "current guild members cannot be removed as external records" end

    local personId = Store.GetPersonIdForCharacter(key)
    local remaining = {}
    if personId then
        local linked = Store.GetCharactersForPerson(personId, true)
        for index = 1, #linked do if linked[index] ~= key then remaining[#remaining + 1] = linked[index] end end
    end

    Store.BeginBatch()
    if personId and Store.GetMainKey(personId) == key and #remaining > 0 then
        local preferred = remaining[1]
        for index = 1, #remaining do
            local candidate = guild.roster[remaining[index]]
            if candidate and candidate.status == "member" then preferred = remaining[index]; break end
        end
        Store.SetMain(personId, preferred)
    end
    if personId then Store.Commit("link.set", key, "person", nil, { deleted = true }) end
    ensureRegistry()
    Store.Commit("person.field", REGISTRY_PERSON_ID, registryField(key), nil, { deleted = true })
    if personId and #remaining == 0 then Store.Commit("person.delete", personId, nil, true, { deleted = true }) end
    Store.AddLocalAudit("external.remove", key, metadata.name .. " removed from the managed external roster")
    Store.EndBatch()

    guild.roster[key] = nil
    if guild.profiles then guild.profiles[key] = nil end
    if Roster and Roster.nameIndex and Roster.nameIndex[Util.NormalizeName(metadata.name)] == key then
        Roster.nameIndex[Util.NormalizeName(metadata.name)] = nil
    end
    External.metrics.removed = (tonumber(External.metrics.removed) or 0) + 1
    GRM335.Emit("EXTERNAL_UPDATED", 1, key)
    GRM335.Emit("ROSTER_UPDATED", 0, true, true)
    return true
end

function External.GetMetrics()
    local now = GetTime and GetTime() or 0
    for token, candidate in pairs(External.verifiedCandidates) do
        if now > (tonumber(candidate.expiresAt) or 0) then External.verifiedCandidates[token] = nil end
    end
    local result = Util.DeepCopy(External.metrics)
    result.pendingWho = External.pendingWho and External.pendingWho.name or nil
    result.records = Util.TableCount(External.GetAll())
    result.pendingVerifications = Util.TableCount(External.verifiedCandidates)
    return result
end

function External.Initialize()
    if External.initialized then External.MaterializeAll(true); return end
    External.initialized = true
    local eventFrame = CreateFrame("Frame", "GRM335ExternalCharacterEvents")
    eventFrame:RegisterEvent("WHO_LIST_UPDATE")
    eventFrame:SetScript("OnEvent", function(_, event)
        if event == "WHO_LIST_UPDATE" then External.OnWhoListUpdate() end
    end)
    External.eventFrame = eventFrame

    GRM335.On("DATA_CHANGED", function()
        Util.After(0, function() External.MaterializeAll(false) end)
    end)
    GRM335.On("ROSTER_UPDATED", function()
        External.MaterializeAll(true)
    end)
    External.MaterializeAll(true)
end
