--[[
<summary>Allowlisted, independently hashed replication views. Nothing serializes an entire
person, profile, journal or SavedVariables table onto the public channel.</summary>
]]
if not GRM335 or not GRM335.Enabled then return end
local U, S, P, J = GRM335.Util, GRM335.Store, GRM335.Permissions, GRM335.Json
local V = { applying = false }
GRM335.DataView = V
GRM335.Modules.DataView = true
V.Scopes = { "P", "T", "G", "R", "F", "N", "W", "Q" }
local profileFields = {
    class = true, classFile = true, spec = true, offSpec = true, gearScore = true, offGearScore = true,
    averageItemLevel = true, offAverageItemLevel = true, offSource = true, specIndex = true, offSpecIndex = true,
    talentGroupCount = true, professionModelVersion = true, professionManual = true,
    profession1 = true, profession2 = true, manualSpec = true, manualOffSpec = true,
    manualGearScore = true, manualOffGearScore = true, manualProfession1 = true, manualProfession2 = true,
    specManual = true, offSpecManual = true, gearScoreManual = true, offGearScoreManual = true,
    profession1Manual = true, profession2Manual = true, activeTalentGroup = true,
    specDetectedAt = true, offSpecDetectedAt = true, gearScoreDetectedAt = true, offGearScoreDetectedAt = true,
    profession1DetectedAt = true, profession2DetectedAt = true,
    manualSpecSetAt = true, manualOffSpecSetAt = true, manualGearScoreSetAt = true, manualOffGearScoreSetAt = true,
    manualProfession1SetAt = true, manualProfession2SetAt = true, manualUpdatedAt = true,
    capturedAt = true, offCapturedAt = true, source = true,
}
for field in pairs(GRM335.Profile.GearLensFields) do profileFields[field]=true end
local externalFields = {
    key=true,name=true,fullName=true,realm=true,level=true,class=true,classFile=true,race=true,sex=true,
    faction=true,zone=true,guildName=true,guildRankName=true,guid=true,verifiedAt=true,verifiedBy=true,
    verificationSource=true,onlineWhenVerified=true,
}
local warningFields = {
    id=true,severity=true,category=true,reason=true,status=true,lastAction=true,createdAt=true,createdBy=true,
    modifiedAt=true,modifiedBy=true,resolvedAt=true,resolvedBy=true,resolution=true,
}
local auditFields = {
    id=true,at=true,by=true,action=true,entity=true,detail=true,actorKnown=true,source=true,detectedBy=true,
    characterKey=true,noteKind=true,before=true,after=true,confirmed=true,originNode=true,grmScope=true,
}

-- <summary>Copy only supported scalar fields while enforcing bounded strings and finite numbers.</summary>
local function scalarMap(source, allowed, maximum)
    if type(source) ~= "table" then return nil end
    local result = {}
    for field in pairs(allowed) do
        local value = source[field]
        if type(value) == "string" then
            if #value > (maximum or 2000) then return nil end
            result[field] = value
        elseif type(value) == "number" then
            if value ~= value or math.abs(value) > 1000000000000 then return nil end
            result[field] = value
        elseif type(value) == "boolean" then result[field] = value end
    end
    return result
end

-- <summary>Build the public allowlisted profile without private caches or native Officer Notes.</summary>
function V.ProfileProjection(profile)
    local result=scalarMap(profile,profileFields,120)
    if not result or not GRM335.Profile.ValidateGearLensFields(result) then return {} end
    result.scoreDataVersion=1
    return result
end

-- <summary>Validate the bounded Lamport counter and node identifier in a version wrapper.</summary>
local function validRevision(value)
    return type(value) == "table" and type(value.c) == "number" and value.c >= 0
        and value.c <= 1000000000000 and value.c == math.floor(value.c)
        and type(value.n) == "string" and #value.n <= 100
end

-- <summary>Project a typed version wrapper including its deletion marker and revision metadata.</summary>
local function wrap(source, mode)
    if type(source) ~= "table" or not validRevision(source.r) then return nil end
    local value = source.v
    if mode == "external" then value = scalarMap(value, externalFields, 120)
    elseif mode == "warning" then value = scalarMap(value, warningFields, 2000)
    elseif mode == "profile" then
        value=scalarMap(value,profileFields,120)
        if value and not GRM335.Profile.ValidateGearLensFields(value) then return nil end
    elseif mode == "request" then
        value = GRM335.Requests and GRM335.Requests.Project(value) or nil
    elseif mode == "boolean" then
        if type(value) ~= "boolean" then return nil end
    elseif not source.d then
        if type(value) ~= "string" or #value > 2000 then return nil end
    end
    if not source.d and value == nil then return nil end
    return { v = source.d and nil or value, r = { c = source.r.c, n = source.r.n },
        at = tonumber(source.at) or 0, by = tostring(source.by or ""), d = source.d == true }
end

-- <summary>Recognize the explicitly public person fields and verified-character metadata keys.</summary>
local function publicField(field)
    return field == "main" or field == "displayName" or field == "status" or field:sub(1,10) == "character:"
end

-- <summary>Project one record. It is also used for strict receive-side shape validation.</summary>
function V.ProjectRecord(scope, key, source)
    if type(key) ~= "string" or #key > 180 or type(source) ~= "table" then return nil end
    local prefix, id = key:sub(1,2), key:sub(3)
    if prefix == "a:" then
        if source.grmScope ~= scope or source.noteKind == "officer" then return nil end
        return scalarMap(source, auditFields, 5000)
    end
    if scope == "W" and prefix == "w:" then
        if type(source.personId) ~= "string" or type(source.warningId) ~= "string"
            or key ~= "w:" .. source.personId .. "|" .. source.warningId then return nil end
        local warning = wrap(source.warning, "warning")
        return warning and { personId = source.personId, warningId = source.warningId, warning = warning } or nil
    end
    if scope == "P" and prefix == "l:" then return wrap(source, "string") end
    if scope == "P" and prefix == "s:" then return wrap(source, "string") end
    if scope == "G" and prefix == "g:" then
        local value = wrap(source, "string")
        return value and (value.d or #value.v <= 31) and value or nil
    end
    if scope == "F" and prefix == "f:" then return wrap(source, "profile") end
    if scope == "Q" and prefix == "q:" then return wrap(source, "request") end
    if prefix ~= "p:" or source.id ~= id then return nil end
    local result = { id = id, fields = {}, tags = {}, warnings = {} }
    if scope == "P" then
        if source.deleted then result.deleted = wrap(source.deleted, "boolean") end
        for field, wrapper in pairs(source.fields or {}) do
            if type(field) == "string" and publicField(field) then
                result.fields[field] = wrap(wrapper, field:sub(1,10) == "character:" and "external" or "string")
            end
        end
    elseif scope == "R" then result.fields.raidNote = wrap((source.fields or {}).raidNote, "string")
    elseif scope == "N" then result.fields.note = wrap((source.fields or {}).note, "string")
    elseif scope == "T" then
        for tag, wrapper in pairs(source.tags or {}) do
            if type(tag) ~= "string" or #tag > 100 then return nil end
            result.tags[tag] = wrap(wrapper, "string")
        end
    elseif scope == "W" then
        for warning, wrapper in pairs(source.warnings or {}) do
            if type(warning) ~= "string" or #warning > 100 then return nil end
            result.warnings[warning] = wrap(wrapper, "warning")
        end
    else return nil end
    return result
end

-- <summary>Initialize additive view storage inside the existing guild database.</summary>
local function state()
    local guild = S.GetGuild()
    if not guild then return nil end
    guild.profilesV2 = guild.profilesV2 or {}
    guild.guildNotesV2 = guild.guildNotesV2 or {}
    return guild
end

-- <summary>Wrap a local published value with a fresh revision and explicit author metadata.</summary>
local function versioned(value)
    return { v = U.DeepCopy(value), r = S.NextRevision(), at = U.Now(), by = U.PlayerName(), d = false }
end

-- <summary>Publish only changed allowlisted data; native officer notes never enter this path.</summary>
function V.TouchProfile(key, profile)
    if V.applying or not P.Can("EditProfile") then return false end
    local guild = state()
    if not guild then return false end
    local value = V.ProfileProjection(profile)
    local previous = guild.profilesV2[key]
    if previous and J.Encode(previous.v) == J.Encode(value) then return false end
    guild.profilesV2[key] = versioned(value)
    GRM335.Emit("VIEW_CHANGED", "F")
    return true
end

-- <summary>Publish changed allowed native public notes and profile observations without writing notes.</summary>
function V.TouchNative()
    if not P.ready then return end
    local guild = state()
    if not guild then return end
    local changed = false
    if P.Can("EditGuildNote") then
        for key, record in pairs(guild.roster) do
            if record.status == "member" then
                local old = guild.guildNotesV2[key]
                local value = tostring(record.publicNote or "")
                if not old or old.v ~= value then guild.guildNotesV2[key] = versioned(value); changed = true end
            end
        end
    end
    if changed then GRM335.Emit("VIEW_CHANGED", "G") end
    if P.Can("EditProfile") then
        for key, profile in pairs(guild.profiles or {}) do V.TouchProfile(key, profile) end
    end
end

-- <summary>Return only records the local character and the target are entitled to read.</summary>
function V.Build(scope, target)
    if not P.CanRead(scope) or (target and not P.CanRead(scope, target)) then return {} end
    local guild = state()
    if not guild then return {} end
    local records = {}
    if scope == "W" then
        for personId, person in pairs(guild.persons or {}) do
            for warningId, warning in pairs(person.warnings or {}) do
                local key = "w:" .. personId .. "|" .. warningId
                records[key] = V.ProjectRecord(scope, key, {personId=personId,warningId=warningId,warning=warning})
            end
        end
    elseif scope == "P" or scope == "T" or scope == "R" or scope == "N" then
        for id, person in pairs(guild.persons or {}) do
            local key = "p:" .. id
            local record = V.ProjectRecord(scope, key, person)
            if record and (record.deleted or next(record.fields) or next(record.tags) or next(record.warnings)) then records[key] = record end
        end
        if scope == "P" then
            for key, link in pairs(guild.links) do records["l:" .. key] = wrap(link, "string") end
            for key, suppression in pairs(guild.linkSuppressions or {}) do records["s:" .. key] = wrap(suppression, "string") end
        end
    elseif scope == "F" then
        local modern=not target or (GRM335.Sync and GRM335.Sync.SupportsProfileScores(target))
        for key, value in pairs(guild.profilesV2) do
            local record=wrap(value,"profile")
            if record and record.v and not modern then
                for field in pairs(GRM335.Profile.GearLensFields) do record.v[field]=nil end
            end
            records["f:"..key]=record
        end
    elseif scope == "G" then
        for key, value in pairs(guild.guildNotesV2) do records["g:" .. key] = wrap(value, "string") end
    elseif scope == "Q" then
        for key, value in pairs(guild.requestsV2 or {}) do records["q:" .. key] = wrap(value, "request") end
    end
    for _, entry in ipairs(guild.audit or {}) do
        if entry.grmScope == scope and not entry.localOnly and entry.noteKind ~= "officer" then
            records["a:" .. entry.id] = V.ProjectRecord(scope, "a:" .. entry.id, entry)
        end
    end
    return records
end

-- <summary>Hash each record of a recipient-filtered scope for delta reconciliation.</summary>
function V.Manifest(scope, target)
    local result = {}
    for key, record in pairs(V.Build(scope, target)) do result[key] = U.HashHex(J.Encode(record)) end
    return result
end

-- <summary>Compute an independent digest of the allowed record manifest for one scope.</summary>
function V.Digest(scope, target) return U.HashHex(J.Encode(V.Manifest(scope, target))) end

local function newer(incoming, current)
    if not current then return true end
    return U.CompareRevision(incoming.r, current.r) > 0
end

-- <summary>Validate every record before changing any state. Cross-scope fields cause rejection, not silent acceptance.</summary>
function V.Merge(scope, records, sender)
    if not P.CanRead(scope) or not P.CanPublish(scope, sender) then return false, "Scope permission denied" end
    if type(records) ~= "table" or U.TableCount(records) > 100 then return false, "Invalid record page" end
    local guild = state()
    if not guild then return false, "No guild" end
    for key, record in pairs(records) do
        local projected = V.ProjectRecord(scope, key, record)
        if not projected or J.Encode(projected) ~= J.Encode(record) then return false, "Record contains an invalid or forbidden field" end
        if key:sub(1,2) == "q:" and (not GRM335.Requests or not GRM335.Requests.Validate(record.v)) then
            return false, "Invalid request record"
        end
    end
    local snapshot = { schema = GRM335.SchemaVersion, protocol = GRM335.ProtocolVersion, guildKey = guild.key,
        persons = {}, links = {}, linkSuppressions = {}, audit = {}, journal = {} }
    local extra = 0
    V.applying = true
    local ok, result, errorText = pcall(function()
        for key, record in pairs(records) do
            local prefix, id = key:sub(1,2), key:sub(3)
            if prefix == "p:" then snapshot.persons[id] = record
            elseif prefix == "w:" then
                local person = snapshot.persons[record.personId] or {id=record.personId,fields={},tags={},warnings={}}
                person.warnings[record.warningId] = record.warning
                snapshot.persons[record.personId] = person
            elseif prefix == "l:" then snapshot.links[id] = record
            elseif prefix == "s:" then snapshot.linkSuppressions[id] = record
            elseif prefix == "a:" then snapshot.audit[#snapshot.audit + 1] = record
            elseif prefix == "f:" and newer(record, guild.profilesV2[id]) then
                guild.profilesV2[id] = U.DeepCopy(record)
                guild.profiles[id] = guild.profiles[id] or {}
                GRM335.Profile.MergeScoreFields(guild.profiles[id],record.v)
                for field in pairs(profileFields) do
                    if not GRM335.Profile.GearLensFields[field] then guild.profiles[id][field]=record.v and record.v[field] or nil end
                end
                S.ObserveRevision(record.r)
                if not record.d and P.CanPublish("F") then
                    local merged=V.ProfileProjection(guild.profiles[id])
                    if J.Encode(merged)~=J.Encode(record.v) then
                        guild.profilesV2[id]=versioned(merged)
                        GRM335.Emit("VIEW_CHANGED","F")
                    end
                end
                extra = extra + 1
            elseif prefix == "g:" and newer(record, guild.guildNotesV2[id]) then
                guild.guildNotesV2[id] = U.DeepCopy(record)
                if guild.roster[id] and not record.d then guild.roster[id].publicNote = record.v end
                S.ObserveRevision(record.r)
                extra = extra + 1
            elseif prefix == "q:" then
                if GRM335.Requests.MergeRecord(id, record, sender) then extra = extra + 1 end
            end
        end
        local success, err = S.MergeSyncState(snapshot, sender)
        if extra > 0 and S.Invalidate then S.Invalidate() end
        return success, err
    end)
    V.applying = false
    if not ok then return false, tostring(result) end
    if GRM335.External and GRM335.External.MaterializeAll then GRM335.External.MaterializeAll(true) end
    if GRM335.UI then GRM335.UI.ScheduleRefresh() end
    return result, errorText
end

-- <summary>Connect view publication to native roster and profile changes.</summary>
function V.Initialize()
    if V.initialized then return end
    V.initialized = true
    GRM335.On("PROFILE_UPDATED", function(key, profile) V.TouchProfile(key, profile) end)
    GRM335.On("ROSTER_UPDATED", V.TouchNative)
    GRM335.On("POLICY_ACCEPTED", V.TouchNative)
    GRM335.On("POLICY_CHANGED", V.TouchNative)
    V.TouchNative()
end
