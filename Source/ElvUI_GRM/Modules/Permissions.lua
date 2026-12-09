--[[
<summary>Simplified guild authorization and guild-structure policy.
Every native guild member is a reader. A character with native Guild Note or Officer Note edit rights is an addon editor/admin.
Raid Notes, Private Notes and Warnings are protected for readers by one inclusive rank threshold; editors always retain access.</summary>
]]
if not GRM335 or not GRM335.Enabled then return end
local U, S = GRM335.Util, GRM335.Store
local P = { native = {}, ranks = {}, editorRanks = {}, ready = false, generation = 0 }
GRM335.Permissions = P
GRM335.Modules.Permissions = true

-- Compatibility names retained so existing RC16 call sites do not need a parallel permission model.
P.Capabilities = {
    { "ReadPrivate", "Protected data reader" },
    { "ReadWarnings", "Protected data reader" },
    { "ManageMainAlt", "Editor" },
    { "EditTags", "Editor" },
    { "EditGuildNote", "Editor" },
    { "EditRaidNote", "Protected editor" },
    { "EditProfile", "Editor" },
    { "EditPrivate", "Protected editor" },
    { "ManageWarnings", "Protected editor" },
    { "ApproveRequests", "Editor" },
    { "ManagePermissions", "Editor" },
}
local known = {}
for _, cap in ipairs(P.Capabilities) do known[cap[1]] = true end
local publicScopes = { P = true, T = true, G = true, F = true }
local protectedScopes = { R = true, N = true, W = true }
P.ScopeLabels = { P = "Roster", T = "Tags", G = "Guild Notes", R = "Raid Notes", F = "Profiles", N = "Private Notes", W = "Warnings", Q = "Requests" }
P.ScopeWriter = { P = "ManageMainAlt", T = "EditTags", G = "EditGuildNote", R = "EditRaidNote", F = "EditProfile", N = "EditPrivate", W = "ManageWarnings", Q = "ApproveRequests" }

local function truthy(value) return value == true or value == 1 end

-- <summary>Ask the client directly whether the logged-in character can edit either native guild note field.
-- This is authoritative for the local UI and avoids depending on GuildControl rank scanning, which is
-- unreliable on some 3.3.5 private-server clients until the Blizzard guild-control UI has initialized.</summary>
local function localNativeEditor()
    local available = false
    if type(CanEditPublicNote) == "function" then
        available = true
        local ok, value = pcall(CanEditPublicNote)
        if ok and truthy(value) then return true end
    end
    if type(CanEditOfficerNote) == "function" then
        available = true
        local ok, value = pcall(CanEditOfficerNote)
        if ok and truthy(value) then return true end
    end
    if available then return false end
    return nil
end

-- <summary>Return the current guild identity without trusting SavedVariables.</summary>
local function identity()
    local name = GetGuildInfo and GetGuildInfo("player")
    return name and name ~= "" and U.GuildKey(name, GetRealmName()) or nil
end

-- <summary>Reject malformed/cross-realm sender names instead of shortening them into a member.</summary>
local function senderKey(name)
    if type(name) ~= "string" or #name < 1 or #name > 80 then return nil end
    local short, realm = name:match("^([^%-]+)%-(.+)$")
    if realm and U.NormalizeRealm(realm) ~= U.NormalizeRealm(GetRealmName()) then return nil end
    if name:find("[%s|:;\r\n]") then return nil end
    return U.NormalizeName(short or name)
end

-- <summary>Validate an indexed native guild row again at every authorization boundary.</summary>
function P.Member(name)
    if not P.ready or P.guildKey ~= identity() then return nil end
    local key = senderKey(name)
    local item = key and P.native[key]
    if not item then return nil end
    local ok, currentName, rankName, rankIndex, _, _, _, _, _, online = pcall(GetGuildRosterInfo, item.index)
    if not ok or U.NormalizeName(currentName) ~= key or type(rankIndex) ~= "number" then return nil,"ROSTER_STALE" end
    if rankIndex < 0 or rankIndex > 9 or rankIndex ~= math.floor(rankIndex) then return nil,"ROSTER_STALE" end
    return { name = U.ShortName(currentName), rank = rankIndex, rankName = tostring(rankName or ""),
        online = online == true or online == 1, index = item.index }
end

function P.IsGM(name)
    local member = P.Member(name or U.PlayerName())
    return member ~= nil and member.rank == 0
end

function P.RankSignature() return GRM335.Json.Encode(P.ranks) end

-- <summary>Read per-rank native note edit flags. Flags 10 and 12 are Edit Public Note/Edit Officer Note in 3.3.5.</summary>
local function scanEditorRanks()
    local editors = { ["0"] = P.ranks["0"] or "Guild Master" }
    if type(GuildControlSetRank) ~= "function" or type(GuildControlGetRankFlags) ~= "function" then return editors end
    for index = 0, 9 do
        local rankName = P.ranks[tostring(index)]
        if rankName then
            local selected = pcall(GuildControlSetRank, index + 1)
            if selected then
                local ok, _,_,_,_,_,_,_,_,_,editPublic,_,editOfficer = pcall(GuildControlGetRankFlags)
                if ok and (truthy(editPublic) or truthy(editOfficer)) then editors[tostring(index)] = rankName end
            end
        end
    end
    -- Leave the guild-control API on the logged-in character's own rank instead of the last scanned rank.
    local _, _, playerRank = GetGuildInfo("player")
    if type(playerRank) == "number" then pcall(GuildControlSetRank, playerRank + 1) end
    return editors
end

local function sameBindings(a,b)
    return GRM335.Json.Encode(a or {}) == GRM335.Json.Encode(b or {})
end

-- <summary>Return the simplified shared guild policy.</summary>
function P.Policy()
    local guild = S.GetGuild()
    return guild and guild.permissionsV6 or nil
end

function P.PolicyValid()
    local policy = P.Policy()
    return P.ready and type(policy) == "table" and policy.version == 6 and policy.guildKey == P.guildKey
        and policy.rankSignature == P.RankSignature() and type(policy.protectedThreshold) == "number"
        and P.ranks[tostring(policy.protectedThreshold)] ~= nil and type(policy.editorRanks) == "table"
end

-- <summary>Check whether the member's native guild rank is one of the note-editor ranks.</summary>
function P.IsEditor(name)
    local requested = name or U.PlayerName()
    local isLocal = U.NormalizeName(requested) == U.NormalizeName(U.PlayerName())

    -- For the logged-in character the native CanEdit*Note APIs are authoritative and must be
    -- evaluated BEFORE the addon roster cache. This keeps a real Officer editable during login,
    -- roster refreshes and brief cache invalidation windows.
    local direct = nil
    if isLocal then
        direct = localNativeEditor()
        if direct == true then return true end
    end

    local member = P.Member(requested)
    if not member then return false end
    if member.rank == 0 then return true end
    if isLocal and direct == false then return false end

    -- Remote peers cannot be queried with CanEdit*Note(), so use the observed native rank
    -- bindings distributed with the current guild policy.
    local ranks = P.editorRanks
    if not ranks[tostring(member.rank)] and P.PolicyValid() then ranks = P.Policy().editorRanks end
    return ranks[tostring(member.rank)] == member.rankName
end

-- <summary>Protected access is one inclusive threshold: selected rank and every higher rank.</summary>
function P.CanProtected(name)
    local requested = name or U.PlayerName()

    -- Editors/admins always receive protected data. The configured threshold exists only to
    -- extend protected visibility to read-only ranks (for example Raider and above).
    if P.IsEditor(requested) then return true end

    local member = P.Member(requested)
    if not member then return false end
    if not P.PolicyValid() then return false end
    return member.rank <= P.Policy().protectedThreshold
end

-- <summary>Compatibility evaluator: all ordinary mutations map to Editor; protected mutations require both.</summary>
function P.Can(capability, name)
    if capability == "ReadPublic" then return P.Member(name or U.PlayerName()) ~= nil end
    if not known[capability] then return false end
    if capability == "ManagePermissions" then return P.IsEditor(name) end
    if capability == "ReadPrivate" or capability == "ReadWarnings" then return P.CanProtected(name) end
    if capability == "EditRaidNote" or capability == "EditPrivate" or capability == "ManageWarnings" then
        return P.IsEditor(name)
    end
    return P.IsEditor(name)
end

function P.Require(capability)
    if P.Can(capability) then return true end
    return false, "Read-only: editor permission required"
end

function P.CanRead(scope, name)
    if publicScopes[scope] then return P.Can("ReadPublic", name) end
    if protectedScopes[scope] then return P.CanProtected(name) end
    if scope == "Q" then return P.IsEditor(name) end
    return false
end

function P.CanPublish(scope, name)
    if protectedScopes[scope] then return P.IsEditor(name) and P.CanProtected(name) end
    if scope == "Q" then return P.IsEditor(name) end
    return P.ScopeWriter[scope] ~= nil and P.IsEditor(name) and P.CanRead(scope, name)
end

function P.IsPublic(scope) return publicScopes[scope] == true end
function P.IsProtected(scope) return protectedScopes[scope] == true end

local function defaultThreshold()
    local fallback = 0
    for index, rankName in pairs(P.ranks) do
        local normalized = tostring(rankName):lower():gsub("%s+", " ")
        if normalized == "raider" then return tonumber(index) or 0 end
        if normalized == "officer alt" or normalized == "officer" then fallback = math.max(fallback, tonumber(index) or 0) end
    end
    return fallback
end

local function rankIndexByName(expected)
    expected = tostring(expected or ""):lower():gsub("%s+", " ")
    for index, rankName in pairs(P.ranks) do
        local normalized = tostring(rankName or ""):lower():gsub("%s+", " ")
        if normalized == expected then return tonumber(index) end
    end
    return nil
end

-- <summary>Derive a safe initial Main-rank -> Alt-rank mapping from the existing roster.
-- Existing linked groups win; otherwise familiar Alt / Officer Alt names are used without hard-coding them as a permanent model.</summary>
local function defaultRankMappings(protectedThreshold)
    local mappings, votes = {}, {}
    local guild = S.GetGuild()
    if guild then
        for personId, person in pairs(guild.persons or {}) do
            local deleted = person.deleted and (person.deleted.d or person.deleted.v == true)
            if not deleted then
                local mainKey = S.GetField(person, "main", nil)
                local mainRecord = mainKey and guild.roster and guild.roster[mainKey] or nil
                if mainRecord and mainRecord.status == "member" and type(mainRecord.rankIndex) == "number" then
                    local mainRank = tostring(mainRecord.rankIndex)
                    for _, characterKey in ipairs(S.GetCharactersForPerson(personId, false)) do
                        if characterKey ~= mainKey then
                            local altRecord = guild.roster[characterKey]
                            if altRecord and altRecord.status == "member" and type(altRecord.rankIndex) == "number" then
                                votes[mainRank] = votes[mainRank] or {}
                                local target = tostring(altRecord.rankIndex)
                                votes[mainRank][target] = (votes[mainRank][target] or 0) + 1
                            end
                        end
                    end
                end
            end
        end
    end
    for mainRank, targets in pairs(votes) do
        local bestTarget, bestCount
        for target, count in pairs(targets) do
            if not bestCount or count > bestCount or (count == bestCount and tonumber(target) < tonumber(bestTarget)) then
                bestTarget, bestCount = target, count
            end
        end
        if bestTarget then mappings[mainRank] = tonumber(bestTarget) end
    end

    local altRank = rankIndexByName("alt")
    local officerAltRank = rankIndexByName("officer alt") or altRank
    local threshold = tonumber(protectedThreshold) or 0
    for index, rankName in pairs(P.ranks) do
        local rank = tonumber(index)
        local normalized = tostring(rankName or ""):lower():gsub("%s+", " ")
        local looksAlt = normalized:find("alt", 1, true) ~= nil
        if rank and mappings[index] == nil and rank <= threshold and not looksAlt then
            if P.editorRanks[index] then mappings[index] = officerAltRank or altRank or rank
            else mappings[index] = altRank or rank end
        end
    end
    return mappings
end

function P.DefaultPolicy()
    local threshold = defaultThreshold()
    return { version = 6, guildKey = P.guildKey, revision = 1, issuer = U.PlayerName(),
        rankSignature = P.RankSignature(), protectedThreshold = threshold,
        editorRanks = U.DeepCopy(P.editorRanks), allowExternalRequests = true, inactivityMonths = 3,
        rankMappings = defaultRankMappings(threshold) }
end

-- <summary>Translate a stored V6 mapping across guild-rank renames/reorders by matching unique rank names.
-- If a source or target rank can no longer be identified unambiguously, that mapping is dropped instead
-- of accidentally granting Main eligibility or moving alts to the wrong rank.</summary>
local function migrateV6ByRankName(previous, draft)
    if type(previous) ~= "table" or previous.version ~= 6 or type(previous.rankSignature) ~= "string" then return false end
    local oldRanks = GRM335.Json.Decode(previous.rankSignature)
    if type(oldRanks) ~= "table" then return false end

    local function normalized(value)
        return tostring(value or ""):lower():gsub("%s+", " ")
    end
    local currentByName, ambiguous = {}, {}
    for index, rankName in pairs(P.ranks) do
        local name = normalized(rankName)
        if currentByName[name] ~= nil then ambiguous[name] = true else currentByName[name] = tonumber(index) end
    end
    for name in pairs(ambiguous) do currentByName[name] = nil end

    local function currentIndex(oldIndex)
        local oldName = oldRanks[tostring(oldIndex)]
        return oldName and currentByName[normalized(oldName)] or nil
    end

    local translated = {}
    for source, target in pairs(previous.rankMappings or {}) do
        local newSource, newTarget = currentIndex(source), currentIndex(target)
        if newSource ~= nil and newTarget ~= nil then translated[tostring(newSource)] = newTarget end
    end

    local threshold = currentIndex(previous.protectedThreshold)
    if threshold ~= nil then draft.protectedThreshold = threshold end
    if type(previous.allowExternalRequests) == "boolean" then draft.allowExternalRequests = previous.allowExternalRequests end
    if type(previous.inactivityMonths) == "number" and previous.inactivityMonths >= 1 and previous.inactivityMonths <= 24 then
        draft.inactivityMonths = math.floor(previous.inactivityMonths)
    end
    draft.rankMappings = translated
    return true
end

local function validRankMappings(value)
    if type(value) ~= "table" then return false, "Main/Alt rank mapping is missing" end
    for source, target in pairs(value) do
        if type(source) ~= "string" or not P.ranks[source] then return false, "Unknown Main rank mapping" end
        if type(target) ~= "number" or target ~= math.floor(target) or not P.ranks[tostring(target)] then
            return false, "Invalid Alt target rank for " .. tostring(P.ranks[source] or source)
        end
    end
    return true
end

local function validPolicy(value)
    local allowed = {version=true,guildKey=true,revision=true,issuer=true,rankSignature=true,
        protectedThreshold=true,editorRanks=true,allowExternalRequests=true,inactivityMonths=true,rankMappings=true}
    if type(value) ~= "table" then return false, "Invalid policy" end
    for key in pairs(value) do if not allowed[key] then return false, "Unknown policy field: "..tostring(key) end end
    if value.version ~= 6 or value.guildKey ~= P.guildKey or value.rankSignature ~= P.RankSignature()
        or type(value.revision) ~= "number" or value.revision < 1 or value.revision ~= math.floor(value.revision)
        or type(value.issuer) ~= "string" or #value.issuer > 80
        or type(value.protectedThreshold) ~= "number" or not P.ranks[tostring(value.protectedThreshold)]
        or type(value.editorRanks) ~= "table" or type(value.allowExternalRequests) ~= "boolean"
        or type(value.inactivityMonths) ~= "number" or value.inactivityMonths ~= math.floor(value.inactivityMonths)
        or value.inactivityMonths < 1 or value.inactivityMonths > 24 then
        return false, "Invalid policy or changed rank list"
    end
    for index, rankName in pairs(value.editorRanks) do
        if P.ranks[index] ~= rankName then return false, "Editor rank binding changed" end
    end
    if value.editorRanks["0"] ~= P.ranks["0"] then return false, "Guild Master must remain an editor" end
    return validRankMappings(value.rankMappings)
end

-- <summary>Any native note editor/admin can configure protected readers and the shared Main-rank -> Alt-rank mapping.</summary>
function P.Save(draft)
    if not P.IsEditor() then return false, "Only a guild note editor can change guild setup" end
    local policy = U.DeepCopy(draft or {})
    local old = P.Policy()
    policy.version, policy.guildKey = 6, P.guildKey
    policy.revision = (old and tonumber(old.revision) or 0) + 1
    policy.issuer, policy.rankSignature = U.PlayerName(), P.RankSignature()
    policy.editorRanks = U.DeepCopy(P.editorRanks)
    if type(policy.allowExternalRequests) ~= "boolean" then policy.allowExternalRequests = true end
    if type(policy.inactivityMonths) ~= "number" then policy.inactivityMonths = 3 end
    policy.inactivityMonths = math.floor(policy.inactivityMonths)
    if type(policy.rankMappings) ~= "table" then policy.rankMappings = defaultRankMappings(policy.protectedThreshold) end
    local ok, err = validPolicy(policy)
    if not ok then return false, err end
    S.GetGuild().permissionsV6 = policy
    P.generation = P.generation + 1
    P.lastRights = nil
    P.Enforce()
    GRM335.Emit("POLICY_CHANGED", policy)
    return true
end

-- <summary>Policy updates are accepted from any currently authorized native note editor.</summary>
function P.Accept(policy, sender)
    local ok, err = validPolicy(policy)
    if not ok then return false, err end
    if not P.IsEditor(sender) then return false, "Protected access policy must come from a guild note editor" end
    if U.NormalizeName(policy.issuer) ~= U.NormalizeName(sender) then return false, "Policy issuer must be the actual sender" end
    local previous = P.Policy()
    if previous then
        local oldRevision = tonumber(previous.revision) or 0
        if policy.revision < oldRevision then return false, "Stale policy" end
        if policy.revision == oldRevision then
            local incomingIssuer = U.NormalizeName(policy.issuer)
            local currentIssuer = U.NormalizeName(previous.issuer or "")
            if incomingIssuer == currentIssuer then return true end
            if incomingIssuer < currentIssuer then return false, "Concurrent policy lost deterministic tie-break" end
        end
    end
    S.GetGuild().permissionsV6 = U.DeepCopy(policy)
    P.generation = P.generation + 1
    P.lastRights = nil
    P.Enforce()
    GRM335.Emit("POLICY_ACCEPTED", policy)
    return true
end

function P.OperationCapability(op)
    if type(op) ~= "table" then return nil end
    if op.kind == "warning.set" then return "ManageWarnings", "W" end
    if op.kind == "tag.set" then return "EditTags", "T" end
    if op.kind == "link.set" or op.kind == "link.suppress" or op.kind == "person.delete" or op.kind == "person.create" then return "ManageMainAlt", "P" end
    if op.kind == "person.field" then
        if op.key == "note" then return "EditPrivate", "N" end
        if op.key == "raidNote" then return "EditRaidNote", "R" end
        if op.key == "main" or op.key == "displayName" or op.key == "status"
            or (type(op.key) == "string" and op.key:sub(1, 10) == "character:") then return "ManageMainAlt", "P" end
    end
    return nil
end

function P.CanOperation(op, sender)
    local cap = P.OperationCapability(op)
    if not cap or not P.Can(cap, sender) then return false end
    if op.kind == "person.create" and type(op.value) == "table" then
        for key, value in pairs(op.value) do
            if key == "note" then
                if value ~= "" and not P.Can("EditPrivate", sender) then return false end
            elseif key ~= "main" and key ~= "displayName" and key ~= "status" then return false end
        end
    end
    return true
end

-- <summary>Purge protected local state immediately after loss of threshold access.</summary>
function P.Enforce()
    local guild = S.GetGuild()
    if not guild then return end
    local protected = P.CanProtected()
    local nativeOfficer = false
    if type(CanViewOfficerNote) == "function" then local ok,value = pcall(CanViewOfficerNote); nativeOfficer = ok and truthy(value) end
    local verifiedPolicy = P.Policy() ~= nil
    local changed = false
    for _, person in pairs(guild.persons or {}) do
        if verifiedPolicy and not protected then
            if person.fields and person.fields.note then person.fields.note = nil; changed = true end
            if person.fields and person.fields.raidNote then person.fields.raidNote = nil; changed = true end
            if next(person.warnings or {}) then person.warnings = {}; changed = true end
        end
    end
    if not nativeOfficer then
        for _, record in pairs(guild.roster or {}) do record.officerNote = ""; record.noteGearScoreOfficer = 0 end
        for _, profile in pairs(guild.profiles or {}) do profile.managedOfficerNote = nil; profile.lastOfficerNoteWriteAt = nil end
        if GRM335.Roster then
            for key,suggestion in pairs(GRM335.Roster.noteSuggestions or {}) do if suggestion.source=="officer" then GRM335.Roster.noteSuggestions[key]=nil end end
        end
    end
    if verifiedPolicy and (not protected or not nativeOfficer) then
        local audit = {}
        for _, entry in ipairs(guild.audit or {}) do
            local scope, action = entry.grmScope, tostring(entry.action or "")
            local keep = scope and P.CanRead(scope) or protected
            if action:lower():find("officer",1,true) or entry.noteKind=="officer" then keep = nativeOfficer end
            if keep then audit[#audit+1] = entry end
        end
        guild.audit, guild.auditIds = audit, {}
        for _,entry in ipairs(audit) do guild.auditIds[entry.id]=true end
        local journal = {}
        for _,op in ipairs(guild.journal or {}) do local _,scope=P.OperationCapability(op); if scope and P.CanRead(scope) then journal[#journal+1]=op end end
        guild.journal, guild.conflicts = journal, {}
        guild.cachedSyncJson, guild.cachedDigest = nil, nil
        changed = true
    end
    if verifiedPolicy and not P.IsEditor() then guild.requestsV2 = nil end
    if guild.syncV2 and guild.syncV2.history then for scope in pairs(guild.syncV2.history) do if not P.CanRead(scope) then guild.syncV2.history[scope]=nil end end end
    if changed and S.Invalidate then S.Invalidate() end
    if GRM335.UI and GRM335.UI.ClearSensitiveState then GRM335.UI.ClearSensitiveState() end
    GRM335.Emit("PERMISSIONS_CHANGED", P.generation)
end

-- <summary>Refresh permission membership from the canonical roster snapshot that Roster.Scan already built.
-- This deliberately performs no second GetGuildRosterInfo() walk. On large guilds the previous implementation
-- implementation doubled every roster scan and, worse, ran synchronously for every GUILD_ROSTER_UPDATE.</summary>
function P.Refresh(records, rankNames)
    local key = identity()
    local members, ranks = {}, {}
    local complete = key ~= nil and type(records) == "table"

    if complete then
        for characterKey, record in pairs(records) do
            if type(record) == "table" and record.status == "member" and record.name
                and type(record.rankIndex) == "number" and type(record.rosterIndex) == "number" then
                members[U.NormalizeName(record.name)] = {
                    index = record.rosterIndex,
                    characterKey = characterKey,
                    rank = record.rankIndex,
                    rankName = tostring(record.rankName or ""),
                }
                ranks[tostring(record.rankIndex)] = tostring(record.rankName or "")
            end
        end
        for index, rankName in pairs(rankNames or {}) do
            if type(index) == "number" and rankName then ranks[tostring(index)] = tostring(rankName) end
        end
        complete = next(members) ~= nil
    end

    local oldKey, oldReady, oldSignature = P.guildKey, P.ready, P.RankSignature()
    P.guildKey, P.native, P.ranks, P.ready = key, members, ranks, complete

    if oldKey ~= key then
        local previousGuild = oldKey and GRM335DB and GRM335DB.guilds[oldKey]
        if previousGuild then
            for _,person in pairs(previousGuild.persons or {}) do
                if person.fields then person.fields.note=nil; person.fields.raidNote=nil end
                person.warnings={}
            end
            previousGuild.requestsV2, previousGuild.conflicts, previousGuild.journal = nil, {}, {}
            previousGuild.cachedSyncJson, previousGuild.cachedDigest = nil, nil
        end
        S.RefreshGuildContext(); P.generation=P.generation+1
        if GRM335.Sync and GRM335.Sync.Reset then GRM335.Sync.Reset() end
    end

    if complete then
        local policy = P.Policy()
        if policy and policy.rankSignature == P.RankSignature() and type(policy.editorRanks) == "table" then
            P.editorRanks = U.DeepCopy(policy.editorRanks)
        else
            -- A protected policy may originate from any editor, so every client needs a native view of
            -- which ranks are allowed to edit notes before it can authenticate that sender. This is a
            -- bounded 10-rank flag scan, not a second guild-roster walk, and runs only when the rank
            -- signature changes or no usable binding is available.
            local signature = P.RankSignature()
            if P.scannedRankSignature ~= signature or next(P.editorRanks or {}) == nil then
                P.editorRanks = scanEditorRanks()
                P.scannedRankSignature = signature
            end
        end

        -- The local client can prove its own editor right directly even if a private-server rank flag
        -- scan is incomplete. Bind that already-known rank for the policy this editor may publish.
        if localNativeEditor() == true then
            local selfMember = P.Member(U.PlayerName())
            if selfMember then P.editorRanks[tostring(selfMember.rank)] = selfMember.rankName end
        end
    else
        P.editorRanks = {}
        P.scannedRankSignature = nil
    end

    -- V6 extends the editor-owned protected policy with a shared Main-rank -> Alt-rank mapping.
    if complete and P.IsEditor() and not P.PolicyValid() then
        local draft = P.DefaultPolicy()
        local guild = S.GetGuild()
        local previousV6 = guild and guild.permissionsV6
        local migratedV6 = migrateV6ByRankName(previousV6, draft)
        if not migratedV6 then
            local previousV5 = guild and guild.permissionsV5
            if type(previousV5) == "table" then
                local upgraded = U.DeepCopy(previousV5)
                upgraded.version = 6
                upgraded.inactivityMonths = tonumber(previousV5.inactivityMonths) or 3
                migratedV6 = migrateV6ByRankName(upgraded, draft)
            end
        end
        if not migratedV6 then
            local legacy = guild and (guild.permissionsV4 or guild.permissionsV3)
            if type(legacy) == "table" and legacy.rankSignature == P.RankSignature()
                and type(legacy.protectedThreshold) == "number" and P.ranks[tostring(legacy.protectedThreshold)] then
                draft.protectedThreshold = legacy.protectedThreshold
                if type(legacy.allowExternalRequests) == "boolean" then draft.allowExternalRequests = legacy.allowExternalRequests end
                draft.rankMappings = defaultRankMappings(draft.protectedThreshold)
            end
        end
        P.Save(draft)
    end
    local fingerprint = GRM335.Json.Encode(P.editorRanks)..P.RankSignature()..tostring(key)
        ..tostring(P.CanProtected())..tostring(P.IsEditor())
    if fingerprint ~= P.lastRights or oldReady ~= complete or oldSignature ~= P.RankSignature() then
        P.lastRights=fingerprint; P.generation=P.generation+1
        if complete or oldReady then P.Enforce() end
    end
    return complete
end

-- <summary>Invalidate permissions immediately when the character no longer has a guild.</summary>
function P.Clear()
    return P.Refresh(nil, nil)
end

function P.Initialize()
    if P.initialized then return end
    P.initialized=true
    -- Roster.Scan owns roster refresh/coalescing and calls P.Refresh exactly once after a complete scan.
    -- Do not subscribe another full permission scan to raw guild roster notifications.
end
