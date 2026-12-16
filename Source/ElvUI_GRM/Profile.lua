if not GRM335 or not GRM335.Enabled then return end

local Util = GRM335.Util
local Store = GRM335.Store
local Roster = GRM335.Roster
local Profile = {}
GRM335.Profile = Profile
Profile.sharedObservationApiVersion = 1
GRM335.Modules.Profile = true

local automaticSelfContext,readNativeScoreInput,nativeLensObservation
local playerEventSerial=0
-- Construction-only handshake; no public prepared-input switch survives load.
function Profile.InstallNativeScoreInput(reader,observation)
    readNativeScoreInput=reader
    nativeLensObservation=observation
    Profile.InstallNativeScoreInput=nil
end
local function finite(value)
    return type(value)=="number" and value==value and value>-math.huge and value<math.huge
end
local function pack(...)return {n=select('#',...),...}end
local function captureInScope(marker,options)
    local previous=automaticSelfContext
    automaticSelfContext=marker and {marker=marker,options=options} or nil
    local result=pack(pcall(Profile.CaptureUnit,"player",options))
    automaticSelfContext=previous
    if not result[1] then error(result[2],0) end
    return unpack(result,2,result.n)
end
local function markerCurrent(marker,record)
    local I=ElvUI[1].InspectData
    if not marker or marker.serial~=playerEventSerial or I~=marker.owner
        or I.selfNativeBuildVersion~=1 or I.GetCharacter~=marker.reader
        or GRM335.State.guildKey~=marker.guild or GRM335.State.contextGeneration~=marker.generation
        or UnitGUID("player")~=marker.guid or select(2,UnitClass("player"))~=marker.class then return false end
    local now,stamp=GetTime(),Util.Now()
    if not finite(now) or not finite(stamp) or now<marker.started or now-marker.started>30 or stamp<marker.stamp then return false end
    local ok,current,state=pcall(I.GetCharacter,I,"player")
    if not ok or current~=record or state~="U" or type(record)~="table" or record.guid~=marker.guid
        or record.class~=marker.class or record.gearComplete~=true or record.talentsComplete~=true
        or not finite(record.revision) or record.revision~=math.floor(record.revision) or record.revision<=marker.revision
        or not finite(record.stamp) or record.stamp>stamp or record.stamp<marker.stamp or stamp-record.stamp>30 then return false end
    return marker.serial==playerEventSerial and I==ElvUI[1].InspectData
        and I.GetCharacter==marker.reader and I.selfNativeBuildVersion==1
        and UnitGUID("player")==marker.guid and select(2,UnitClass("player"))==marker.class
        and GRM335.State.guildKey==marker.guild
        and GRM335.State.contextGeneration==marker.generation
end

-- Observations remain local until the protocol-2 allowlisted profile publisher
-- accepts them. Raw profile tables and native Officer Notes are never serialized.
Profile.pendingInspect = nil
Profile.lastInspectRequestAt = 0
Profile.captureByKey = {}
Profile.writeQueue = {}
Profile.writeQueueHead = 1
Profile.writeQueueTail = 0
Profile.queuedWrites = {}
Profile.writeHandle = nil
Profile.rosterRefreshPending = false
Profile.reconcileHandle = nil
Profile.autoPublicHandles = {}
Profile.playerCaptureHandle = nil
Profile.mouseoverCaptureHandle = nil
Profile.targetCaptureHandle = nil
Profile.initialized = false
Profile.tooltipHooked = false
Profile.noteHooksInstalled = false
Profile.noteWriteContext = nil
Profile.noteScanHandle = nil
Profile.metrics = {
    captureAttempts = 0,
    captureSuccess = 0,
    captureSkipped = 0,
    inspectRequests = 0,
    profileChanges = 0,
    publicNoteWrites = 0,
    officerNoteWrites = 0,
    skippedUnmanagedNotes = 0,
    staleRosterIndexes = 0,
    writeErrors = 0,
}

local PUBLIC_NOTE_LIMIT = 31
local CAPTURE_THROTTLE_SECONDS = 8
local INSPECT_THROTTLE_SECONDS = 2
local PROFILE_STALE_SECONDS = 7 * 86400
local WRITE_INTERVAL_SECONDS = 0.9
local scheduleAutoPublicNote

local CLASS_ABBREVIATIONS = {
    DEATHKNIGHT = "DK",
    DRUID = "Dru",
    HUNTER = "Hunt",
    MAGE = "Mage",
    PALADIN = "Pal",
    PRIEST = "Pri",
    ROGUE = "Rog",
    SHAMAN = "Sham",
    WARLOCK = "Lock",
    WARRIOR = "Warr",
}

local SPEC_ABBREVIATIONS = GRM335.SpecModel.Trees
local SPEC_DISPLAY_NAMES = SPEC_ABBREVIATIONS

-- <summary>Resolve class-scoped aliases while preserving legacy values for migration.</summary>
local function normalizeSpecToken(classFile, value)
    return GRM335.SpecModel.Normalize(classFile, value)
end

local PROFESSION_ALIASES = {
    alchemy = "Alchemy", alch = "Alchemy", alc = "Alchemy",
    blacksmithing = "Blacksmithing", blacksmith = "Blacksmithing", bs = "Blacksmithing",
    enchanting = "Enchanting", enchant = "Enchanting", ench = "Enchanting",
    engineering = "Engineering", engineer = "Engineering", eng = "Engineering", engi = "Engineering",
    herbalism = "Herbalism", herbalist = "Herbalism", herb = "Herbalism",
    inscription = "Inscription", scribe = "Inscription", insc = "Inscription",
    jewelcrafting = "Jewelcrafting", jewelcraft = "Jewelcrafting", jc = "Jewelcrafting",
    leatherworking = "Leatherworking", leatherworker = "Leatherworking", lw = "Leatherworking",
    mining = "Mining", miner = "Mining", mine = "Mining",
    skinning = "Skinning", skinner = "Skinning", skin = "Skinning",
    tailoring = "Tailoring", tailor = "Tailoring", tail = "Tailoring",
}

local PROFESSION_ABBREVIATIONS = {
    Alchemy = "Alch",
    Blacksmithing = "BS",
    Enchanting = "Ench",
    Engineering = "Eng",
    Herbalism = "Herb",
    Inscription = "Insc",
    Jewelcrafting = "JC",
    Leatherworking = "LW",
    Mining = "Mine",
    Skinning = "Skin",
    Tailoring = "Tail",
}

local PROFESSION_CHOICES = {
    "Alchemy",
    "Blacksmithing",
    "Enchanting",
    "Engineering",
    "Herbalism",
    "Inscription",
    "Jewelcrafting",
    "Leatherworking",
    "Mining",
    "Skinning",
    "Tailoring",
}

local DEFAULT_ARMORY_URL_TEMPLATE = "https://armory.warmane.com/character/{CHARACTER}/{REALM}/summary"

local function emitStatus(message, isError)
    GRM335.Emit("PROFILE_STATUS", tostring(message or ""), isError == true)
end

local normalizeProfessionName

local function ensureProfileShape(profile)
    profile = profile or {}
    profile.gearScore = tonumber(profile.gearScore) or 0
    profile.manualGearScore = tonumber(profile.manualGearScore) or 0
    profile.manualGearScoreSetAt = tonumber(profile.manualGearScoreSetAt) or 0
    profile.manualUpdatedAt = tonumber(profile.manualUpdatedAt) or 0
    profile.averageItemLevel = tonumber(profile.averageItemLevel) or 0
    profile.offGearScore = tonumber(profile.offGearScore) or 0
    profile.manualOffGearScore = tonumber(profile.manualOffGearScore) or 0
    profile.manualOffGearScoreSetAt = tonumber(profile.manualOffGearScoreSetAt) or 0
    profile.offAverageItemLevel = tonumber(profile.offAverageItemLevel) or 0
    profile.offCapturedAt = tonumber(profile.offCapturedAt) or 0
    profile.offSource = tostring(profile.offSource or "")
    profile.class = tostring(profile.class or "")
    profile.classFile = tostring(profile.classFile or "")
    profile.specIndex = tonumber(profile.specIndex) or 0
    profile.spec = normalizeSpecToken(profile.classFile, profile.spec)
    profile.manualSpec = normalizeSpecToken(profile.classFile, profile.manualSpec)
    profile.specManual = profile.specManual == true and profile.manualSpec ~= ""
    profile.offSpecIndex = tonumber(profile.offSpecIndex) or 0
    profile.offSpec = normalizeSpecToken(profile.classFile, profile.offSpec)
    profile.manualOffSpec = normalizeSpecToken(profile.classFile, profile.manualOffSpec)
    profile.offSpecManual = profile.offSpecManual == true and profile.manualOffSpec ~= ""
    profile.activeTalentGroup = Util.Clamp(math.floor(tonumber(profile.activeTalentGroup) or 1), 1, 2)
    profile.talentGroupCount = Util.Clamp(math.floor(tonumber(profile.talentGroupCount) or 1), 1, 2)

    -- Keep observed profession values separate from manual dropdown overrides.
    -- RC9 stored both meanings in profession1/profession2, which made selecting
    -- Auto destroy or accidentally retain the previous manual value. Version 2
    -- of this local profile shape migrates legacy manual values once, without a
    -- SavedVariables schema bump because the fields are optional local metadata.
    profile.profession1 = normalizeProfessionName(profile.profession1)
    profile.profession2 = normalizeProfessionName(profile.profession2)
    profile.manualProfession1 = normalizeProfessionName(profile.manualProfession1)
    profile.manualProfession2 = normalizeProfessionName(profile.manualProfession2)
    local professionModelVersion = tonumber(profile.professionModelVersion) or 1
    if professionModelVersion < 2 then
        local legacyCombinedManual = profile.professionManual == true
        local legacyManual1 = (profile.profession1Manual == true
            or (profile.profession1Manual == nil and legacyCombinedManual)) and profile.profession1 ~= ""
        local legacyManual2 = (profile.profession2Manual == true
            or (profile.profession2Manual == nil and legacyCombinedManual)) and profile.profession2 ~= ""
        if legacyManual1 and profile.manualProfession1 == "" then
            profile.manualProfession1 = profile.profession1
            profile.profession1 = ""
        end
        if legacyManual2 and profile.manualProfession2 == "" then
            profile.manualProfession2 = profile.profession2
            profile.profession2 = ""
        end
        professionModelVersion = 2
    end
    profile.professionModelVersion = professionModelVersion
    profile.profession1Manual = profile.manualProfession1 ~= ""
    profile.profession2Manual = profile.manualProfession2 ~= ""
    profile.professionManual = profile.profession1Manual or profile.profession2Manual
    profile.source = tostring(profile.source or "")
    profile.capturedAt = tonumber(profile.capturedAt) or 0
    -- Manual values are editable fallbacks, not permanent overrides.  Each
    -- component carries its own observation/edit timestamp so a later live
    -- detection replaces an older manual value, while a fresh manual correction
    -- remains visible until the character is detected again.
    profile.specDetectedAt = tonumber(profile.specDetectedAt)
        or (profile.spec ~= "" and profile.capturedAt or 0)
    profile.offSpecDetectedAt = tonumber(profile.offSpecDetectedAt)
        or (profile.offSpec ~= "" and (profile.offCapturedAt > 0 and profile.offCapturedAt or profile.capturedAt) or 0)
    profile.gearScoreDetectedAt = tonumber(profile.gearScoreDetectedAt)
        or (profile.gearScore > 0 and profile.capturedAt or 0)
    profile.offGearScoreDetectedAt = tonumber(profile.offGearScoreDetectedAt)
        or (profile.offGearScore > 0 and (profile.offCapturedAt > 0 and profile.offCapturedAt or profile.capturedAt) or 0)
    profile.profession1DetectedAt = tonumber(profile.profession1DetectedAt)
        or (profile.profession1 ~= "" and profile.capturedAt or 0)
    profile.profession2DetectedAt = tonumber(profile.profession2DetectedAt)
        or (profile.profession2 ~= "" and profile.capturedAt or 0)
    profile.manualSpecSetAt = tonumber(profile.manualSpecSetAt)
        or (profile.manualSpec ~= "" and profile.manualUpdatedAt or 0)
    profile.manualOffSpecSetAt = tonumber(profile.manualOffSpecSetAt)
        or (profile.manualOffSpec ~= "" and profile.manualUpdatedAt or 0)
    profile.manualProfession1SetAt = tonumber(profile.manualProfession1SetAt)
        or (profile.manualProfession1 ~= "" and profile.manualUpdatedAt or 0)
    profile.manualProfession2SetAt = tonumber(profile.manualProfession2SetAt)
        or (profile.manualProfession2 ~= "" and profile.manualUpdatedAt or 0)
    profile.lastUnit = tostring(profile.lastUnit or "")
    profile.managedPublicNote = tostring(profile.managedPublicNote or "")
    profile.managedOfficerNote = tostring(profile.managedOfficerNote or "")
    profile.lastPublicNoteWriteAt = tonumber(profile.lastPublicNoteWriteAt) or 0
    profile.lastOfficerNoteWriteAt = tonumber(profile.lastOfficerNoteWriteAt) or 0
    return profile
end

local function getGuildProfiles(create)
    local guild = Store.GetGuild()
    if not guild then return nil, nil end
    if create and type(guild.profiles) ~= "table" then guild.profiles = {} end
    return guild.profiles, guild
end

local function getProfileByKey(characterKey, create)
    local profiles, guild = getGuildProfiles(create)
    if not profiles then return nil, guild end
    local key = Util.NormalizeCharacterKey(characterKey, guild.realm)
    if key == "" then return nil, guild end
    local profile = profiles[key]
    if create then
        profile = ensureProfileShape(profile)
        profiles[key] = profile
    elseif profile then
        profile = ensureProfileShape(profile)
    end
    return profile, guild, key
end

local function valuesDiffer(left, right)
    if type(left) == "number" or type(right) == "number" then
        return tonumber(left) ~= tonumber(right)
    end
    return tostring(left or "") ~= tostring(right or "")
end

local function updateProfile(characterKey, patch, source, preserveObservation)
    local profile, guild, key = getProfileByKey(characterKey, true)
    if not profile then return nil, false, "not in a guild" end
    local changed = false
    for field, value in pairs(patch or {}) do
        if value ~= nil and valuesDiffer(profile[field], value) then
            profile[field] = value
            changed = true
        end
    end
    if changed then
        if not preserveObservation then
            profile.source = tostring(source or profile.source or "")
            profile.capturedAt = Util.Now()
        end
        Profile.metrics.profileChanges = Profile.metrics.profileChanges + 1
        GRM335.Emit("PROFILE_UPDATED", key, profile)
    end
    return profile, changed, nil
end

normalizeProfessionName = function(value)
    local text = Util.Trim(value)
    if text == "" then return "" end
    local normalized = string.lower(text)
    normalized = string.gsub(normalized, "[^%a]", "")
    return PROFESSION_ALIASES[normalized] or text
end

local function addUniqueProfession(result, seen, value)
    local normalized = normalizeProfessionName(value)
    if normalized == "" then return end
    local key = string.lower(normalized)
    if not seen[key] and PROFESSION_ABBREVIATIONS[normalized] then
        seen[key] = true
        result[#result + 1] = normalized
    end
end

function Profile.ParseProfessionsFromNote(note, classFile)
    local result, seen = {}, {}
    local text = string.lower(tostring(note or ""))
    local body=string.match(text,"%(([^()]*)%)%s*$")
    if body then text=body end
    text = string.gsub(text, "[^%a]+", " ")
    for token in string.gmatch(text, "%S+") do
        local profession = PROFESSION_ALIASES[token]
        if not body and classFile=="SHAMAN" and token=="ench" then profession=nil end
        if profession then addUniqueProfession(result, seen, profession) end
        if #result >= 2 then break end
    end
    return result[1] or "", result[2] or ""
end

local function getNativeProfessions()
    if not GetProfessions or not GetProfessionInfo then return "", "" end
    local ok, profession1Index, profession2Index = pcall(function()
        local first, second = GetProfessions()
        return first, second
    end)
    if not ok then return "", "" end

    local function read(index)
        if not index then return "" end
        local success, name = pcall(function() return GetProfessionInfo(index) end)
        return success and normalizeProfessionName(name) or ""
    end
    return read(profession1Index), read(profession2Index)
end

local function getDataStoreProfessions(name)
    if type(DataStore) ~= "table" or type(DataStore.GetCharacter) ~= "function" then return "", "" end
    if type(DataStore.GetProfession1) ~= "function" or type(DataStore.GetProfession2) ~= "function" then return "", "" end

    local okCharacter, character = pcall(function() return DataStore:GetCharacter(Util.ShortName(name)) end)
    if not okCharacter or not character then return "", "" end

    local profession1, profession2 = "", ""
    local ok1, _, _, _, name1 = pcall(function() return DataStore:GetProfession1(character) end)
    if ok1 then profession1 = normalizeProfessionName(name1) end
    local ok2, _, _, _, name2 = pcall(function() return DataStore:GetProfession2(character) end)
    if ok2 then profession2 = normalizeProfessionName(name2) end
    return profession1, profession2
end

local function resolveProfessions(characterKey, unit, record)
    local unitName = unit and UnitName and UnitName(unit) or nil
    if unit == "player" or (unitName and Util.NormalizeName(unitName) == Util.NormalizeName(UnitName("player"))) then
        local first, second = getNativeProfessions()
        if first ~= "" or second ~= "" then return first, second, "native" end
    end

    local displayName = record and record.name or unitName or Util.ShortName(characterKey)
    local first, second = getDataStoreProfessions(displayName)
    if first ~= "" or second ~= "" then return first, second, "DataStore_Crafts" end

    first, second = Profile.ParseProfessionsFromNote(record and record.publicNote or "",record and record.classFile)
    if first ~= "" or second ~= "" then return first, second, "guild-note" end
    return "", "", ""
end

-- <summary>Read complete class-specific talent signatures for both neutral build slots.</summary>
local function readTalentBuilds(inspect, classFile, selfRecord)
    return GRM335.SpecModel.ReadBuilds(classFile, inspect, selfRecord)
end

local function mergePatch(target, source)
    for key, value in pairs(source or {}) do target[key] = value end
    return target
end

local function detectedBuildPatch(profile, classFile, builds, score, averageItemLevel, source)
    local patch = {}
    local observedAt = Util.Now()
    builds = builds or { count = 1, active = 1, groups = {} }
    patch.activeTalentGroup = Util.Clamp(math.floor(tonumber(builds.active) or 1), 1, 2)
    patch.talentGroupCount = Util.Clamp(math.floor(tonumber(builds.count) or 1), 1, 2)
    local mainIndex = tonumber(builds.groups and builds.groups[1]) or 0
    local offIndex = tonumber(builds.groups and builds.groups[2]) or 0
    local mainSample = builds.samples and builds.samples[1]
    local mainSpec = mainSample and mainSample.confidence == "high" and mainSample.spec or ""
    local offSample = builds.samples and builds.samples[2]
    local offSpec = offSample and offSample.confidence == "high" and offSample.spec or ""

    if mainSpec ~= "" then
        patch.specIndex = mainIndex
        patch.spec = mainSpec
        if tostring(profile and profile.spec or "") ~= mainSpec
            or (tonumber(profile and profile.specDetectedAt) or 0) < (tonumber(profile and profile.manualSpecSetAt) or 0) then
            patch.specDetectedAt = observedAt
        end
    end
    -- Talent group 1 and 2 are neutral build slots. They can legitimately use
    -- the same dominant tree, so do not collapse identical specializations.
    if offSpec ~= "" then
        patch.offSpecIndex = offIndex
        patch.offSpec = offSpec
        if tostring(profile and profile.offSpec or "") ~= offSpec
            or (tonumber(profile and profile.offSpecDetectedAt) or 0) < (tonumber(profile and profile.manualOffSpecSetAt) or 0) then
            patch.offSpecDetectedAt = observedAt
        end
    end

    -- Reuse a complete tuple only when its observed talent signature identifies
    -- the same build. Slot order is not identity. Otherwise retain the previous
    -- inactive tuple until that build is actually equipped and observed.
    for group=1,builds.count do
        if group~=builds.active then
            local sample=builds.samples and builds.samples[group]
            local prefix=group==2 and "off" or ""
            local specField=prefix=="" and "spec" or "offSpec"
            local fingerprintField=prefix=="" and "talentFingerprint" or "offTalentFingerprint"
            if sample and sample.confidence=="high" and profile then
                local other=group==2 and "" or "off"
                local otherSpec=other=="" and "spec" or "offSpec"
                local otherTalent=other=="" and "talentFingerprint" or "offTalentFingerprint"
                if profile[fingerprintField]~=sample.signature and profile[otherTalent]==sample.signature
                    and GRM335.SpecModel.Normalize(classFile,profile[otherSpec])==sample.spec then
                    for _,fields in ipairs({{"gearScore","offGearScore"},{"averageItemLevel","offAverageItemLevel"},
                        {"gearFingerprint","offGearFingerprint"},{"talentFingerprint","offTalentFingerprint"},
                        {"gearScoreDetectedAt","offGearScoreDetectedAt"},{"gearScoreEvidence","offGearScoreEvidence"}}) do
                        patch[fields[group]]=profile[fields[group==1 and 2 or 1]]
                    end
                    Profile.CopyGearLensBuild(patch,profile,group,group==1 and 2 or 1)
                elseif tostring(profile[specField] or "")~="" and GRM335.SpecModel.Normalize(classFile,profile[specField])~=sample.spec then
                    patch[specField]=nil;patch[specField.."Index"]=nil;patch[specField.."DetectedAt"]=nil
                end
            end
        end
    end

    local numericScore = tonumber(score) or 0
    local numericItemLevel = tonumber(averageItemLevel) or 0
    if tonumber(builds.active) == 2 then
        if numericScore > 0 then
            patch.offGearScore = numericScore
            if (tonumber(profile and profile.offGearScore) or 0) ~= numericScore
                or (tonumber(profile and profile.offGearScoreDetectedAt) or 0)
                    < (tonumber(profile and profile.manualOffGearScoreSetAt) or 0) then
                patch.offGearScoreDetectedAt = observedAt
            end
        end
        if numericItemLevel > 0 then patch.offAverageItemLevel = numericItemLevel end
        patch.offSource = tostring(source or "inspect")
        patch.offCapturedAt = Util.Now()
    else
        if numericScore > 0 then
            patch.gearScore = numericScore
            if (tonumber(profile and profile.gearScore) or 0) ~= numericScore
                or (tonumber(profile and profile.gearScoreDetectedAt) or 0)
                    < (tonumber(profile and profile.manualGearScoreSetAt) or 0) then
                patch.gearScoreDetectedAt = observedAt
            end
        end
        if numericItemLevel > 0 then patch.averageItemLevel = numericItemLevel end
    end
    return patch
end

local function newestValue(detected, detectedAt, manual, manualAt, detectedSource, manualSource)
    detected = Util.Trim(detected)
    manual = Util.Trim(manual)
    detectedAt = tonumber(detectedAt) or 0
    manualAt = tonumber(manualAt) or 0
    if detected ~= "" and (manual == "" or detectedAt >= manualAt) then
        return detected, detectedSource or "Detected"
    end
    if manual ~= "" then return manual, manualSource or "Manual entry" end
    if detected ~= "" then return detected, detectedSource or "Detected" end
    return "", ""
end

local function newestNumber(detected, detectedAt, manual, manualAt, detectedSource, manualSource)
    detected = tonumber(detected) or 0
    manual = tonumber(manual) or 0
    detectedAt = tonumber(detectedAt) or 0
    manualAt = tonumber(manualAt) or 0
    if detected > 0 and (manual <= 0 or detectedAt >= manualAt) then
        return detected, detectedSource or "Detected"
    end
    if manual > 0 then return manual, manualSource or "Manual entry" end
    if detected > 0 then return detected, detectedSource or "Detected" end
    return 0, ""
end

local function effectiveSpec(profile)
    if not profile then return "", "" end
    return newestValue(profile.spec, profile.specDetectedAt,
        profile.specManual and profile.manualSpec or "", profile.manualSpecSetAt,
        "Detected talent group 1", "Manual talent group 1")
end

local function effectiveOffSpec(profile)
    if not profile then return "", "" end
    return newestValue(profile.offSpec, profile.offSpecDetectedAt,
        profile.offSpecManual and profile.manualOffSpec or "", profile.manualOffSpecSetAt,
        "Detected talent group 2", "Manual talent group 2")
end

function Profile.GetEffectiveSpec(character)
    local key = Roster.ResolveCharacterKey(character) or character
    local profile = key and Profile.GetProfile(key) or nil
    local spec, source = effectiveSpec(profile)
    if spec == "" and Profile.GetNoteBuild then
        local build, noteSource = Profile.GetNoteBuild(key and Roster.GetRecord(key), 1)
        if build and build.spec then return build.spec, noteSource end
    end
    return spec, source
end

function Profile.GetEffectiveOffSpec(character)
    local key = Roster.ResolveCharacterKey(character) or character
    local profile = key and Profile.GetProfile(key) or nil
    local spec, source = effectiveOffSpec(profile)
    if spec == "" and Profile.GetNoteBuild then
        local build, noteSource = Profile.GetNoteBuild(key and Roster.GetRecord(key), 2)
        if build and build.spec then return build.spec, noteSource end
    end
    return spec, source
end

-- Public neutral aliases: talent group numbers are not main/off-spec semantics.
Profile.GetEffectiveBuild1Spec = Profile.GetEffectiveSpec
Profile.GetEffectiveBuild2Spec = Profile.GetEffectiveOffSpec

-- <summary>Return canonical specialization choices without creating a character record.</summary>
function Profile.GetSpecChoicesForClass(classFile)
    classFile=string.upper(tostring(classFile or ""))
    local choices={{value="",label="Unknown"}}
    local values=GRM335.SpecModel.Choices(classFile)
    local labels=SPEC_DISPLAY_NAMES[classFile] or values
    for index=1,#values do choices[#choices+1]={value=values[index],label=labels[index] or values[index],buttonLabel=values[index]} end
    return choices,classFile
end

function Profile.GetSpecChoices(character)
    local key=Roster.ResolveCharacterKey(character) or character
    local record=key and Roster.GetRecord(key) or nil
    local profile=key and Profile.GetProfile(key) or nil
    local classFile=profile and profile.classFile~="" and profile.classFile or record and record.classFile or ""
    return Profile.GetSpecChoicesForClass(classFile)
end

local function isAllowedSpec(classFile, value)
    local normalized = normalizeSpecToken(classFile, value)
    if normalized == "" then return false, "" end
    local allowed = GRM335.SpecModel.Choices(string.upper(tostring(classFile or "")))
    for index = 1, #allowed do
        if string.lower(allowed[index]) == string.lower(normalized) then
            return true, allowed[index]
        end
    end
    return false, ""
end

function Profile.ParseSpecsFromNote(note, classFile)
    local text = Util.Trim(note)
    if text == "" then return "", "" end
    text = string.gsub(text, "%s*%([^()]*%)%s*$", "")
    text = string.gsub(text, "(%d),(%d)", "%1.%2")

    -- Canonical generated notes keep the specialization pair before the first comma.
    -- Accept legacy single-spec notes as well, but reject arbitrary free text.
    local firstComponent = Util.Trim(string.match(text, "^([^,]+)") or text)
    if string.find(string.lower(firstComponent), "k", 1, true)
        or string.find(string.lower(firstComponent), "gs", 1, true)
        or string.match(firstComponent, "%d") then
        return "", ""
    end

    local first, second = string.match(firstComponent, "^%s*([^/]+)%s*/%s*([^/]+)%s*$")
    if not first then first = firstComponent end
    local valid1, spec1 = isAllowedSpec(classFile, first)
    local valid2, spec2 = false, ""
    if second then valid2, spec2 = isAllowedSpec(classFile, second) end
    if not valid1 then spec1 = "" end
    if not valid2 then spec2 = "" end
    return spec1, spec2
end

function Profile.SetSpecOverride(character, value)
    if GRM335.Permissions and not GRM335.Permissions.Can("EditProfile") then return nil, "Read-only: EditProfile permission required" end
    local key = Roster.ResolveCharacterKey(character) or character
    local record = key and Roster.GetRecord(key) or nil
    if not key or not record then return nil, "select a current or saved guild character" end

    local currentProfile = Profile.GetProfile(key)
    local requested = normalizeSpecToken(record.classFile or (currentProfile and currentProfile.classFile), value)
    local valid = requested == ""
    if not valid then
        local choices = Profile.GetSpecChoices(key)
        for index = 1, #choices do
            if string.lower(tostring(choices[index].value or "")) == string.lower(requested) then
                requested = tostring(choices[index].value or "")
                valid = true
                break
            end
        end
    end
    if not valid then return nil, "the selected specialization is not valid for this character class" end

    local profile, changed, err = updateProfile(key, {
        manualSpec = requested,
        specManual = requested ~= "",
        manualSpecSetAt = requested ~= "" and Util.Now() or 0,
        manualUpdatedAt = Util.Now(),
    }, "manual-spec", true)
    if not profile then return nil, err end
    if changed and Store.GetSettings().profileAutoUpdatePublicNote and scheduleAutoPublicNote then
        scheduleAutoPublicNote(key, 0.18)
    end
    if changed then return profile, nil end
    return profile, "unchanged"
end

function Profile.SetOffSpecOverride(character, value)
    if GRM335.Permissions and not GRM335.Permissions.Can("EditProfile") then return nil, "Read-only: EditProfile permission required" end
    local key = Roster.ResolveCharacterKey(character) or character
    local record = key and Roster.GetRecord(key) or nil
    if not key or not record then return nil, "select a current or saved guild character" end

    local currentProfile = Profile.GetProfile(key)
    local requested = normalizeSpecToken(record.classFile or (currentProfile and currentProfile.classFile), value)
    local valid = requested == ""
    if not valid then
        local choices = Profile.GetSpecChoices(key)
        for index = 1, #choices do
            if string.lower(tostring(choices[index].value or "")) == string.lower(requested) then
                requested = tostring(choices[index].value or "")
                valid = true
                break
            end
        end
    end
    if not valid then return nil, "the selected Build 2 specialization is not valid for this character class" end

    local profile, changed, err = updateProfile(key, {
        manualOffSpec = requested,
        offSpecManual = requested ~= "",
        manualOffSpecSetAt = requested ~= "" and Util.Now() or 0,
        manualUpdatedAt = Util.Now(),
    }, "manual-offspec", true)
    if not profile then return nil, err end
    if changed then return profile, nil end
    return profile, "unchanged"
end

-- Public neutral aliases retained alongside the legacy spec setter names.
Profile.SetBuild1Spec = Profile.SetSpecOverride
Profile.SetBuild2Spec = Profile.SetOffSpecOverride

-- Shared with the incoming request parser; never creates or changes a profile.
function Profile.NormalizeProfessionInput(value)
    local normalized=normalizeProfessionName(value)
    return PROFESSION_ABBREVIATIONS[normalized] and normalized or nil
end

function Profile.GetProfessionAbbreviation(value)
    local normalized = normalizeProfessionName(value)
    return PROFESSION_ABBREVIATIONS[normalized] or normalized
end

function Profile.GetProfessionChoices()
    local choices = { { value = "", label = "Unknown" } }
    for index = 1, #PROFESSION_CHOICES do
        local value = PROFESSION_CHOICES[index]
        choices[#choices + 1] = {
            value = value,
            label = value .. " (" .. tostring(PROFESSION_ABBREVIATIONS[value] or value) .. ")",
            buttonLabel = PROFESSION_ABBREVIATIONS[value] or value,
        }
    end
    return choices
end

local function formatGearScore(score)
    local numeric = tonumber(score) or 0
    if numeric <= 0 then return "" end
    -- Do not round a valid upper-bound GS into the unsupported 10.0k value.
    if numeric >= 9950 and numeric <= 9999 then return tostring(math.floor(numeric + 0.5)) end
    local tenths = math.floor((numeric + 50) / 100)
    return string.format("%.1fk", tenths / 10)
end

local function normalizeParsedGearScore(value, multiplier)
    local numeric = tonumber(value)
    if not numeric then return 0 end
    numeric = numeric * (tonumber(multiplier) or 1)
    numeric = math.floor(numeric + 0.5)
    -- Original WotLK GearScore values normally live well below this ceiling.
    -- Keeping a broad but finite range rejects profession skill values, dates and
    -- accidentally matched gold amounts without hard-coding a specific server cap.
    if numeric < 1000 or numeric > 9999 then return 0 end
    return numeric
end

function Profile.ParseGearScoreFromNote(note)
    if GRM335.OfficerNote.Parse(note).provider then return 0 end
    local first = Profile.ParseGearScoresFromNote and Profile.ParseGearScoresFromNote(note)
    if tonumber(first) and tonumber(first) > 0 then return tonumber(first) end

    local text = tostring(note or "")
    if text == "" then return 0 end
    -- Hungarian users frequently type a decimal comma ("6,2k"). Normalize only
    -- commas between digits so ordinary note punctuation remains untouched.
    text = string.gsub(text, "(%d),(%d)", "%1.%2")

    local value = string.match(text, "(%d+%.?%d*)%s*[kK]%s*[Gg][Ss]")
        or string.match(text, "[Gg][Ss]%s*[:=%-]?%s*(%d+%.?%d*)%s*[kK]")
        or string.match(text, "[Gg]ear[Ss]core%s*[:=%-]?%s*(%d+%.?%d*)%s*[kK]")
    local score = normalizeParsedGearScore(value, 1000)
    if score > 0 then return score end

    -- A standalone k-value is the common compact guild-note convention. It is
    -- intentionally accepted even without an explicit GS token (for example
    -- "Retri, 6.2k GS (Eng, JC)").
    value = string.match(text, "(%d+%.?%d*)%s*[kK]")
    score = normalizeParsedGearScore(value, 1000)
    if score > 0 then return score end

    value = string.match(text, "(%d+)%s*[Gg][Ss]")
        or string.match(text, "[Gg][Ss]%s*[:=%-]?%s*(%d+)")
        or string.match(text, "[Gg]ear[Ss]core%s*[:=%-]?%s*(%d+)")
    return normalizeParsedGearScore(value, 1)
end

function Profile.ParseGearScoresFromNote(note)
    local text = tostring(note or "")
    if text == "" then return 0, 0 end
    text = string.gsub(text, "(%d),(%d)", "%1.%2")

    local first, second = string.match(text,
        "(%d+%.?%d*)%s*[kK]%s*/%s*(%d+%.?%d*)%s*[kK]")
    local firstScore = normalizeParsedGearScore(first, 1000)
    local secondScore = normalizeParsedGearScore(second, 1000)
    if firstScore > 0 or secondScore > 0 then return firstScore, secondScore end

    first = string.match(text, "(%d+%.?%d*)%s*[kK]")
    firstScore = normalizeParsedGearScore(first, 1000)
    if firstScore > 0 then return firstScore, 0 end

    first = string.match(text, "(%d+)%s*[Gg][Ss]")
        or string.match(text, "[Gg][Ss]%s*[:=%-]?%s*(%d+)")
        or string.match(text, "[Gg]ear[Ss]core%s*[:=%-]?%s*(%d+)")
    return normalizeParsedGearScore(first, 1), 0
end

function Profile.ParseGearScoreInput(value)
    local text = string.lower(Util.Trim(value))
    if text == "" or text == "0" or text == "clear" then return 0, nil end
    text = string.gsub(text, "(%d),(%d)", "%1.%2")
    text = string.gsub(text, "%s+", "")
    text = string.gsub(text, "gearscore", "")
    text = string.gsub(text, "gs", "")

    local multiplier = 1
    if string.sub(text, -1) == "k" then
        multiplier = 1000
        text = string.sub(text, 1, -2)
    end
    local score = normalizeParsedGearScore(text, multiplier)
    if score <= 0 then
        return nil, "enter a GearScore from 1000 to 9999 (for example 6200 or 6.2k), or leave blank to clear the override"
    end
    return score, nil
end

function Profile.SetGearScoreOverride(character, value)
    if GRM335.Permissions and not GRM335.Permissions.Can("EditProfile") then return nil, "Read-only: EditProfile permission required" end
    local key = Roster.ResolveCharacterKey(character) or character
    local record = key and Roster.GetRecord(key) or nil
    if not key or not record then return nil, "select a current or saved guild character" end

    local score, parseError = Profile.ParseGearScoreInput(value)
    if score == nil then return nil, parseError end
    local profile, changed, err = updateProfile(key, {
        manualGearScore = score,
        manualGearScoreSetAt = score > 0 and Util.Now() or 0,
        manualUpdatedAt = Util.Now(),
    }, "manual-gearscore", true)
    if not profile then return nil, err end
    if changed and Store.GetSettings().profileAutoUpdatePublicNote and scheduleAutoPublicNote then
        scheduleAutoPublicNote(key, 0.18)
    end
    if changed then return profile, nil end
    return profile, "unchanged"
end

function Profile.SetOffGearScoreOverride(character, value)
    if GRM335.Permissions and not GRM335.Permissions.Can("EditProfile") then return nil, "Read-only: EditProfile permission required" end
    local key = Roster.ResolveCharacterKey(character) or character
    local record = key and Roster.GetRecord(key) or nil
    if not key or not record then return nil, "select a current or saved guild character" end

    local score, parseError = Profile.ParseGearScoreInput(value)
    if score == nil then return nil, parseError end
    local profile, changed, err = updateProfile(key, {
        manualOffGearScore = score,
        manualOffGearScoreSetAt = score > 0 and Util.Now() or 0,
        manualUpdatedAt = Util.Now(),
    }, "manual-off-gearscore", true)
    if not profile then return nil, err end
    if changed then return profile, nil end
    return profile, "unchanged"
end

function Profile.GetOffGearScore(character, expectedSpec, display)
    local key = Roster.ResolveCharacterKey(character) or character
    local profile = key and Profile.GetProfile and Profile.GetProfile(key) or nil
    local capturedScore = profile and tonumber(profile.offGearScore) or 0
    local manualScore = profile and tonumber(profile.manualOffGearScore) or 0
    local score, source = newestNumber(capturedScore,
        profile and profile.offGearScoreDetectedAt or 0,
        manualScore, profile and profile.manualOffGearScoreSetAt or 0,
        profile and Util.Trim(profile.offSource) ~= "" and profile.offSource or "Detected talent group 2 gear",
        "Manual talent group 2 gear")
    if score > 0 then return score, source end

    local record = key and Roster.GetRecord(key) or nil
    if display and Profile.GetNoteBuild then
        local spec = expectedSpec or (profile and effectiveOffSpec(profile))
        local build, source = Profile.GetNoteBuild(record, 2, spec)
        return build and build.score or 0, build and source or ""
    end
    if record then
        local spec=expectedSpec or (profile and effectiveOffSpec(profile)) or ""
        if spec~="" and GRM335.NoteSemantics then
            local matching=GRM335.NoteSemantics.ScoreForSpec(record.publicNote,record.classFile,spec)
            return matching,matching>0 and "Guild Note" or ""
        end
        local _, noteSecond = Profile.ParseGearScoresFromNote(record.publicNote)
        if noteSecond > 0 then return noteSecond, "Guild Note" end
    end
    return 0, ""
end

function Profile.GetRosterGearScore(character, expectedSpec, display)
    local key = Roster.ResolveCharacterKey(character) or character
    local profile = key and Profile.GetProfile and Profile.GetProfile(key) or nil
    local capturedScore = profile and tonumber(profile.gearScore) or 0
    local manualScore = profile and tonumber(profile.manualGearScore) or 0
    local score, source = newestNumber(capturedScore,
        profile and profile.gearScoreDetectedAt or 0,
        manualScore, profile and profile.manualGearScoreSetAt or 0,
        profile and Util.Trim(profile.source) ~= "" and profile.source or "Detected talent group 1 gear",
        "Manual talent group 1 gear")
    if score > 0 then return score, source end

    local record = key and Roster.GetRecord(key) or nil
    if display and Profile.GetNoteBuild then
        local spec = expectedSpec or (profile and effectiveSpec(profile))
        local build, source = Profile.GetNoteBuild(record, 1, spec)
        return build and build.score or 0, build and source or ""
    end
    if record then
        local spec=expectedSpec or (profile and effectiveSpec(profile)) or ""
        if spec~="" and GRM335.NoteSemantics then
            local matching=GRM335.NoteSemantics.ScoreForSpec(record.publicNote,record.classFile,spec)
            if matching>0 then return matching,"Guild Note" end
            matching=GRM335.NoteSemantics.ScoreForSpec(record.officerNote,record.classFile,spec)
            return matching,matching>0 and "Officer Note" or ""
        end
        local publicScore = tonumber(record.noteGearScorePublic) or Profile.ParseGearScoreFromNote(record.publicNote)
        if publicScore > 0 then return publicScore, "Guild Note" end
        local officerScore = tonumber(record.noteGearScoreOfficer) or Profile.ParseGearScoreFromNote(record.officerNote)
        if officerScore > 0 then return officerScore, "Officer Note" end
    end

    return 0, ""
end

-- Public neutral aliases retained alongside the legacy GearScore function names.
Profile.SetBuild1GearScore = Profile.SetGearScoreOverride
Profile.SetBuild2GearScore = Profile.SetOffGearScoreOverride
Profile.GetBuild1GearScore = Profile.GetRosterGearScore
Profile.GetBuild2GearScore = Profile.GetOffGearScore

function Profile.FormatGearScore(score)
    return formatGearScore(score)
end

local function urlEncodeSegment(value)
    return (string.gsub(tostring(value or ""), "([^%w%-_%.~])", function(character)
        return string.format("%%%02X", string.byte(character))
    end))
end

function Profile.GetArmoryTemplate()
    local settings = Store.GetSettings()
    local template = Util.Trim(settings and settings.armoryUrlTemplate or "")
    if template == "" then template = DEFAULT_ARMORY_URL_TEMPLATE end
    return template
end

function Profile.ValidateArmoryTemplate(value)
    local template = Util.Trim(value)
    if template == "" then template = DEFAULT_ARMORY_URL_TEMPLATE end
    if string.len(template) > 512 then return nil, "Armory URL template is limited to 512 characters" end
    local lower = string.lower(template)
    if string.sub(lower, 1, 7) ~= "http://" and string.sub(lower, 1, 8) ~= "https://" then
        return nil, "Armory URL template must start with http:// or https://"
    end
    if not string.find(lower, "{character}", 1, true) then
        return nil, "Armory URL template must contain {CHARACTER}"
    end
    if not string.find(lower, "{realm}", 1, true) then
        return nil, "Armory URL template must contain {REALM}"
    end
    return template, nil
end

function Profile.SetArmoryTemplate(value)
    local template, err = Profile.ValidateArmoryTemplate(value)
    if not template then return nil, err end
    local settings = Store.GetSettings()
    local changed = tostring(settings.armoryUrlTemplate or "") ~= template
    settings.armoryUrlTemplate = template
    if changed then GRM335.Emit("PROFILE_UPDATED", nil, nil) end
    if changed then return template, nil end
    return template, "unchanged"
end

function Profile.ResetArmoryTemplate()
    return Profile.SetArmoryTemplate(DEFAULT_ARMORY_URL_TEMPLATE)
end

function Profile.BuildArmoryUrl(character)
    local key = Roster.ResolveCharacterKey(character) or character
    local record = key and Roster.GetRecord(key) or nil
    local guild = Store.GetGuild()
    if not record then return "", "select a guild character" end
    local template, err = Profile.ValidateArmoryTemplate(Profile.GetArmoryTemplate())
    if not template then return "", err end
    local characterValue = urlEncodeSegment(record.name or Util.ShortName(key))
    local realmValue = urlEncodeSegment(guild and guild.realm or GetRealmName and GetRealmName() or "")
    local url = string.gsub(template, "{([%a]+)}", function(token)
        local normalized = string.lower(token)
        if normalized == "character" then return characterValue end
        if normalized == "realm" then return realmValue end
        return "{" .. token .. "}"
    end)
    return url, nil
end

local function classAbbreviation(classFile, className)
    return CLASS_ABBREVIATIONS[string.upper(tostring(classFile or ""))] or Util.ShortName(className or "")
end

local function truncateBytes(value, maximum)
    local text = tostring(value or "")
    local limit = math.max(0, tonumber(maximum) or 0)
    if string.len(text) <= limit then return text end

    -- Walk complete UTF-8 sequences because the original client has no utf8
    -- library. Generated profile tokens are ASCII, but character names can
    -- contain multibyte letters and must never be cut into an invalid sequence.
    local index, lastComplete = 1, 0
    while index <= string.len(text) and index <= limit do
        local lead = string.byte(text, index)
        local width = 1
        if lead >= 240 then width = 4
        elseif lead >= 224 then width = 3
        elseif lead >= 192 then width = 2 end
        if index + width - 1 > limit or index + width - 1 > string.len(text) then break end

        local valid = true
        for continuation = index + 1, index + width - 1 do
            local byte = string.byte(text, continuation)
            if not byte or byte < 128 or byte >= 192 then valid = false; break end
        end
        if not valid then width = 1 end
        lastComplete = index + width - 1
        index = index + width
    end
    return string.sub(text, 1, lastComplete)
end

function Profile.GetProfile(character)
    local key = Roster.ResolveCharacterKey(character) or character
    local profile = key and getProfileByKey(key, false) or nil
    return profile
end

function Profile.GetProfileText(character)
    local key = Roster.ResolveCharacterKey(character) or character
    local profile = key and Profile.GetProfile(key) or nil
    local record = key and Roster.GetRecord(key) or nil
    if not profile and not record then return "" end
    local build1 = {}
    local spec1 = effectiveSpec(profile)
    if spec1 ~= "" then build1[#build1 + 1] = spec1 end
    local score1 = formatGearScore(Profile.GetRosterGearScore(key))
    if score1 ~= "" then build1[#build1 + 1] = score1.." GS" end
    local gls1=Profile.GetStoredGearLensScore(key,1)
    if gls1 then build1[#build1+1]=Profile.FormatStoredGLS(gls1) end

    local build2 = {}
    local spec2 = effectiveOffSpec(profile)
    if spec2 ~= "" then build2[#build2 + 1] = spec2 end
    local score2 = formatGearScore(Profile.GetOffGearScore(key))
    if score2 ~= "" then build2[#build2 + 1] = score2.." GS" end
    local gls2=Profile.GetStoredGearLensScore(key,2)
    if gls2 then build2[#build2+1]=Profile.FormatStoredGLS(gls2) end

    local result = ""
    if #build1 > 0 then result = "B1: " .. table.concat(build1, " ") end
    if #build2 > 0 then
        result = (result ~= "" and (result .. " | ") or "") .. "B2: " .. table.concat(build2, " ")
    end
    return result
end

local function getEffectiveProfessions(profile, record)
    profile = profile or ensureProfileShape({})
    local auto1 = normalizeProfessionName(profile.profession1)
    local auto2 = normalizeProfessionName(profile.profession2)
    local note1, note2 = Profile.ParseProfessionsFromNote(record and record.publicNote or "",record and record.classFile)

    if auto1 == "" then auto1 = note1 end
    if auto2 == "" then
        if note1 ~= "" and note1 ~= auto1 then auto2 = note1
        elseif note2 ~= "" and note2 ~= auto1 then auto2 = note2 end
    end

    local manual1 = profile.profession1Manual and normalizeProfessionName(profile.manualProfession1) or ""
    local manual2 = profile.profession2Manual and normalizeProfessionName(profile.manualProfession2) or ""
    local effective1, source1 = newestValue(auto1, profile.profession1DetectedAt,
        manual1, profile.manualProfession1SetAt, "Detected profession 1", "Manual profession 1")
    local effective2, source2 = newestValue(auto2, profile.profession2DetectedAt,
        manual2, profile.manualProfession2SetAt, "Detected profession 2", "Manual profession 2")

    -- A captured/note fallback must not duplicate a manual choice in the other
    -- slot. Prefer another known automatic value when one exists.
    if effective1 ~= "" and effective2 == effective1 then
        if manual2 == "" then
            effective2 = ""
            local candidates = { auto2, note1, note2 }
            for index = 1, #candidates do
                local candidate = normalizeProfessionName(candidates[index])
                if candidate ~= "" and candidate ~= effective1 then effective2 = candidate; break end
            end
        elseif manual1 == "" then
            effective1 = ""
            local candidates = { auto1, note1, note2 }
            for index = 1, #candidates do
                local candidate = normalizeProfessionName(candidates[index])
                if candidate ~= "" and candidate ~= effective2 then effective1 = candidate; break end
            end
        end
    end

    return effective1, effective2, auto1, auto2, source1, source2
end

function Profile.GetProfessionText(character)
    local key = Roster.ResolveCharacterKey(character) or character
    local profile = key and Profile.GetProfile(key) or nil
    local record = key and Roster.GetRecord(key) or nil
    local profession1, profession2 = getEffectiveProfessions(profile, record)
    local values = {}
    if profession1 ~= "" then values[#values + 1] = profession1 end
    if profession2 ~= "" and profession2 ~= profession1 then values[#values + 1] = profession2 end
    return table.concat(values, " / ")
end

function Profile.SetProfessionFields(character, firstValue, secondValue)
    if GRM335.Permissions and not GRM335.Permissions.Can("EditProfile") then return nil, "Read-only: EditProfile permission required" end
    local key = Roster.ResolveCharacterKey(character) or character
    local record = key and Roster.GetRecord(key) or nil
    if not key or not record then return nil, "select a current or saved guild character" end

    local function parseSingle(value, label)
        local text = Util.Trim(value)
        if text == "" then return "", nil end
        local first = Profile.ParseProfessionsFromNote(text)
        if first == "" then
            return nil, label .. " was not recognized; use a profession name or abbreviation such as Engineering, JC, BS or Mining"
        end
        return first, nil
    end

    local profession1, firstError = parseSingle(firstValue, "Profession 1")
    if profession1 == nil then return nil, firstError end
    local profession2, secondError = parseSingle(secondValue, "Profession 2")
    if profession2 == nil then return nil, secondError end
    if profession1 ~= "" and profession2 == profession1 then profession2 = "" end

    local profession1Manual = profession1 ~= ""
    local profession2Manual = profession2 ~= ""
    local profile, changed, err = updateProfile(key, {
        manualProfession1 = profession1,
        manualProfession2 = profession2,
        profession1Manual = profession1Manual,
        profession2Manual = profession2Manual,
        professionManual = profession1Manual or profession2Manual,
        manualProfession1SetAt = profession1Manual and Util.Now() or 0,
        manualProfession2SetAt = profession2Manual and Util.Now() or 0,
        manualUpdatedAt = Util.Now(),
    }, "manual-profession", true)
    if not profile then return nil, err end
    if changed and Store.GetSettings().profileAutoUpdatePublicNote and scheduleAutoPublicNote then
        scheduleAutoPublicNote(key, 0.18)
    end
    if changed then return profile, nil end
    return profile, "unchanged"
end

function Profile.SetProfessionHints(character, text)
    if GRM335.Permissions and not GRM335.Permissions.Can("EditProfile") then return nil, "Read-only: EditProfile permission required" end
    local profession1, profession2 = Profile.ParseProfessionsFromNote(text)
    if profession1 == "" and profession2 == "" and Util.Trim(text) ~= "" then
        return nil, "no supported primary profession name or abbreviation was recognized"
    end
    return Profile.SetProfessionFields(character, profession1, profession2)
end

function Profile.BuildPublicNote(character, requireVerified)
    local key = Roster.ResolveCharacterKey(character) or character
    local storedProfile = key and Profile.GetProfile(key) or nil
    local record = key and Roster.GetRecord(key) or nil
    if not record then return "", "character is not available in the saved roster" end

    -- A Guild Note is a projection of whatever profile data is currently known.
    -- Spec, GearScore and professions are independent optional components: one
    -- missing value must never block the other known values from being written.
    local profile = storedProfile or ensureProfileShape({})
    local classFile = profile.classFile ~= "" and profile.classFile or record.classFile
    local spec1 = normalizeSpecToken(classFile, effectiveSpec(profile))
    local spec2 = normalizeSpecToken(classFile, effectiveOffSpec(profile))
    if spec1 == "" and spec2 == "" then
        local noteSpec1, noteSpec2 = Profile.ParseSpecsFromNote(record.publicNote, classFile)
        spec1, spec2 = noteSpec1, noteSpec2
    elseif spec1=="" or spec2=="" then
        local a,b=Profile.ParseSpecsFromNote(record.publicNote,classFile)
        local known=spec1~="" and spec1 or spec2
        local other=a==known and b or (b==known and a or "")
        if spec1=="" then spec1=other else spec2=other end
    end

    local score1 = formatGearScore(Profile.GetRosterGearScore(key,spec1))
    local score2 = formatGearScore(Profile.GetOffGearScore(key,spec2))
    if requireVerified and Profile.IsAutoScoreVerified then
        if score1~="" and not Profile.IsAutoScoreVerified(profile,1) then spec1,score1="","" end
        if score2~="" and not Profile.IsAutoScoreVerified(profile,2) then spec2,score2="","" end
    end

    local profileProfession1, profileProfession2 = getEffectiveProfessions(profile, record)
    local professionTokens = {}
    local profession1 = PROFESSION_ABBREVIATIONS[normalizeProfessionName(profileProfession1)]
    local profession2 = PROFESSION_ABBREVIATIONS[normalizeProfessionName(profileProfession2)]
    if profession1 then professionTokens[#professionTokens + 1] = profession1 end
    if profession2 and profession2 ~= profession1 then professionTokens[#professionTokens + 1] = profession2 end

    local function pair(first, second)
        if first ~= "" and second ~= "" then return first .. "/" .. second end
        return first ~= "" and first or second
    end

    local specText = pair(spec1, spec2)
    local scoreText = pair(score1, score2)
    local head = {}
    if specText ~= "" then head[#head + 1] = specText end
    if scoreText ~= "" then head[#head + 1] = scoreText end
    local headText = table.concat(head, ", ")

    local professionText = #professionTokens > 0
        and ("(" .. table.concat(professionTokens, ", ") .. ")") or ""

    -- Preferred projection: Spec1/Spec2, GS1/GS2, (Prof1, Prof2).
    -- The original client allows only 31 bytes. The exact example with two
    -- specs, two scores and two professions can be 32 bytes, so compact only
    -- punctuation before dropping data: remove the space inside the profession
    -- list first, then the comma before professions. If it still does not fit,
    -- preserve the build information and omit professions from the projection.
    local note = headText
    if professionText ~= "" then
        note = headText ~= "" and (headText .. ", " .. professionText) or professionText
        if string.len(note) > PUBLIC_NOTE_LIMIT and headText ~= "" then
            -- The fully spaced dual-build example is exactly one byte too long.
            -- Keep the readable profession separator and omit only the comma
            -- before the parenthesized profession component.
            note = headText .. " " .. professionText
        end
        if string.len(note) > PUBLIC_NOTE_LIMIT then
            local compactProfessions = "(" .. table.concat(professionTokens, ",") .. ")"
            note = headText ~= "" and (headText .. ", " .. compactProfessions) or compactProfessions
            if string.len(note)>PUBLIC_NOTE_LIMIT and headText~="" then note=headText.." "..compactProfessions end
        end
        if string.len(note) > PUBLIC_NOTE_LIMIT and #professionTokens > 1 then
            local oneProfession = "(" .. tostring(professionTokens[1]) .. ")"
            note = headText ~= "" and (headText .. " " .. oneProfession) or oneProfession
        end
        if string.len(note) > PUBLIC_NOTE_LIMIT and headText ~= "" then note = headText end
    end

    if note == "" then
        return "", "no specialization, GearScore or profession is currently known"
    end
    if string.len(note) > PUBLIC_NOTE_LIMIT then
        return "", "canonical Guild Note is " .. tostring(string.len(note))
            .. " bytes and does not fit the 31-byte WotLK limit; choose standard dropdown values"
    end
    return note, nil
end

-- <summary>Read QDKP2 relationship and payload fields through the shared DKP codec.</summary>
local function splitQDKPOfficerNote(note)
    local parsed=GRM335.OfficerNote.Parse(note)
    if parsed.provider=="QDKP2" then return parsed.prefix,parsed.payload end
    return nil,nil
end

local function relationNameFromPrefix(prefix)
    local text = Util.Trim(prefix)
    if text == "" then return nil end
    local legacy = string.match(text, "^[Aa][Ll][Tt]%s*:%s*(%S+)%s*$")
    if legacy then return legacy end
    if string.match(text, "^%S+$") then return text end
    return nil
end

function Profile.HasQDKP2Payload(note)
    return GRM335.OfficerNote.Parse(note).provider=="QDKP2"
end

function Profile.BuildOfficerAltNote(character, replaceEntire)
    local key = Roster.ResolveCharacterKey(character) or character
    local personId = key and Store.GetPersonIdForCharacter(key) or nil
    if not personId then return "", "character is not linked to a person" end
    local mainKey = Store.GetMainKey(personId)
    if not mainKey or mainKey == key then return "", "selected character is the main" end
    local mainRecord = Roster.GetRecord(mainKey)
    local record = Roster.GetRecord(key)
    local mainName = mainRecord and mainRecord.name or Util.ShortName(mainKey)
    if not mainName or mainName == "" then return "", "main character name is unavailable" end

    local desired,err=GRM335.OfficerNote.BuildRelation(record and record.officerNote or "",mainName,true)
    return desired or "",err

end

function Profile.GetDetails(character)
    local key = Roster.ResolveCharacterKey(character) or character
    local storedProfile = key and Profile.GetProfile(key) or nil
    local record = key and Roster.GetRecord(key) or nil
    if not record then return nil end
    local profile = storedProfile or ensureProfileShape({})

    local publicPreview, publicError = Profile.BuildPublicNote(key)
    local officerPreview, officerError = Profile.BuildOfficerAltNote(key, true)
    local age = profile.capturedAt > 0 and math.max(0, Util.Now() - profile.capturedAt) or nil
    local build1Spec, build1SpecSource = Profile.GetEffectiveSpec(key)
    local build2Spec, build2SpecSource = Profile.GetEffectiveOffSpec(key)
    local profession1, profession2, autoProfession1, autoProfession2, profession1Source, profession2Source = getEffectiveProfessions(profile, record)
    local rosterGearScore, rosterGearScoreSource = Profile.GetRosterGearScore(key, nil, true)
    local offGearScore, offGearScoreSource = Profile.GetOffGearScore(key, nil, true)
    local armoryUrl, armoryError = Profile.BuildArmoryUrl(key)
    return {
        key = key,
        name = record.name,
        class = profile.class ~= "" and profile.class or record.class,
        classFile = profile.classFile ~= "" and profile.classFile or record.classFile,
        spec = build1Spec,
        specSource = build1SpecSource,
        capturedSpec = profile.spec,
        manualSpec = profile.manualSpec,
        specManual = profile.specManual,
        offSpec = build2Spec,
        offSpecSource = build2SpecSource,
        capturedOffSpec = profile.offSpec,
        manualOffSpec = profile.manualOffSpec,
        offSpecManual = profile.offSpecManual,
        activeTalentGroup = profile.activeTalentGroup,
        observationStatus = GRM335.ObservationGate and GRM335.ObservationGate.Status(key) or "",
        talentGroupCount = profile.talentGroupCount,
        gearScore = rosterGearScore,
        gearScoreSource = rosterGearScoreSource,
        capturedGearScore = profile.gearScore,
        manualGearScore = profile.manualGearScore,
        manualGearScoreSetAt = profile.manualGearScoreSetAt,
        offGearScore = offGearScore,
        offGearScoreSource = offGearScoreSource,
        capturedOffGearScore = profile.offGearScore,
        gearLensScore=Profile.GetStoredGearLensScore(key,1),
        offGearLensScore=Profile.GetStoredGearLensScore(key,2),
        manualOffGearScore = profile.manualOffGearScore,
        manualOffGearScoreSetAt = profile.manualOffGearScoreSetAt,
        manualUpdatedAt = profile.manualUpdatedAt,
        averageItemLevel = profile.averageItemLevel,
        offAverageItemLevel = profile.offAverageItemLevel,
        profession1 = profession1,
        profession2 = profession2,
        profession1Source = profession1Source,
        profession2Source = profession2Source,
        capturedProfession1 = profile.profession1,
        capturedProfession2 = profile.profession2,
        autoProfession1 = autoProfession1,
        autoProfession2 = autoProfession2,
        manualProfession1 = profile.manualProfession1,
        manualProfession2 = profile.manualProfession2,
        profession1Manual = profile.profession1Manual,
        profession2Manual = profile.profession2Manual,
        professionManual = profile.professionManual,
        source = profile.source,
        capturedAt = profile.capturedAt,
        age = age,
        stale = age ~= nil and age > PROFILE_STALE_SECONDS,
        dkp = GRM335.OfficerNote.GetDetails(key),
        currentPublicNote = tostring(record.publicNote or ""),
        currentOfficerNote = tostring(record.officerNote or ""),
        publicPreview = publicPreview,
        publicError = publicError,
        officerPreview = officerPreview,
        officerError = officerError,
        armoryUrl = armoryUrl,
        armoryError = armoryError,
    }
end

function Profile.IsManagedPublicNote(note, classFile)
    local text = Util.Trim(note)
    if text == "" then return false end
    if classFile and GRM335.NoteSemantics then return GRM335.NoteSemantics.IsProfileText(text,classFile) end

    local validSpecs = {}
    for class in pairs(SPEC_ABBREVIATIONS) do
        local values=GRM335.SpecModel.Choices(class)
        for index = 1, #values do validSpecs[string.lower(values[index])] = true end
    end
    local validProfessions = {}
    for _, abbreviation in pairs(PROFESSION_ABBREVIATIONS) do
        validProfessions[string.lower(abbreviation)] = true
    end

    local professionBody = string.match(text, "%(([^()]*)%)%s*$")
    if professionBody then
        local count = 0
        for token in string.gmatch(professionBody, "[^,]+") do
            local normalized = string.lower(Util.Trim(token))
            if not validProfessions[normalized] then return false end
            count = count + 1
        end
        if count < 1 or count > 2 then return false end
        text = Util.Trim(string.gsub(text, "[, ]*%([^()]*%)%s*$", ""))
    end

    if text == "" then return professionBody ~= nil end

    local components = {}
    for token in string.gmatch(text, "[^,]+") do
        local value = Util.Trim(token)
        if value ~= "" then components[#components + 1] = value end
    end
    if #components < 1 or #components > 2 then return false end

    local seenSpec, seenScore = false, false
    for index = 1, #components do
        local component = components[index]
        local lowerComponent = string.lower(component)
        local spec1, spec2 = string.match(lowerComponent, "^%s*([^/]+)%s*/%s*([^/]+)%s*$")
        if not spec1 then spec1 = lowerComponent end
        local isSpec = validSpecs[Util.Trim(spec1)] == true
            and (not spec2 or validSpecs[Util.Trim(spec2)] == true)
        local gs1, gs2 = Profile.ParseGearScoresFromNote(component)
        local isScore = tonumber(gs1) and tonumber(gs1) > 0
            and (not string.find(component, "/", 1, true) or (tonumber(gs2) or 0) > 0)

        if isSpec and not seenSpec then
            seenSpec = true
        elseif isScore and not seenScore then
            seenScore = true
        else
            return false
        end
    end
    return seenSpec or seenScore or professionBody ~= nil
end

function Profile.IsManagedOfficerNote(note)
    local text = Util.Trim(note)
    if text == "" then return false end
    local prefix, payload = splitQDKPOfficerNote(text)
    local relationName = payload and relationNameFromPrefix(prefix)
        or string.match(text, "^[Aa][Ll][Tt]%s*:%s*(%S+)$")
        or (string.match(text, "^%S+$") and text or nil)
    if not relationName then return false end
    local key = Roster.ResolveCharacterKey(relationName)
    return key ~= nil and Roster.GetRecord(key) ~= nil
end

local function hasPermission(kind)
    if not Store.GuildWritesEnabled() then return false, "Guild writes are disabled in ElvUI > GuildRosterManager > Note management" end
    local permission = kind == "public" and "EditGuildNote" or "ManageMainAlt"
    if not GRM335.Permissions or not GRM335.Permissions.Can(permission) then return false, "Note edit permission denied" end
    local function check(api)
        if type(api) ~= "function" then return false end
        local ok, allowed = pcall(api)
        if not ok then return false end
        return allowed == true or allowed == 1
    end
    if kind == "public" and not check(CanEditPublicNote) then return false, "the client reports no public-note permission" end
    if kind == "officer" and not check(CanEditOfficerNote) then return false, "the client reports no officer-note permission" end
    return true, nil
end

Profile.CanWriteNote = hasPermission

local function safeToOverwrite(kind, record, profile, desired, force, replaceEntire)
    local current = kind == "public" and tostring(record.publicNote or "") or tostring(record.officerNote or "")
    if current == desired or (kind == "public" and GRM335.NoteSemantics.Equal(current, desired, record.classFile or profile.classFile)) then return true, "unchanged" end

    if kind == "officer" then
        local safe,err=GRM335.OfficerNote.CanWrite(current,desired)
        if not safe then return false,err end
        if replaceEntire == true then return true,nil end
    end

    if force then return true, nil end
    if current == "" then return true, nil end
    if Store.GetSettings().profileOverwriteUnmanagedNotes then return true, nil end

    local previous = kind == "public" and tostring(profile.managedPublicNote or "") or tostring(profile.managedOfficerNote or "")
    if previous ~= "" and current == previous then return true, nil end
    if kind == "public" and Profile.IsManagedPublicNote(current,record.classFile) then return true, nil end
    if kind == "officer" then
        if Profile.IsManagedOfficerNote(current) then return true, nil end
        -- Existing officer notes that already resolve this character to the same
        -- main are safe to canonicalize to the bare main-name form. QDKP2 payloads
        -- are preserved separately by BuildOfficerAltNote and the hard guard above.
        -- Do not take ownership of unrelated free-form officer text.
        local suggestion = Roster.GetNoteSuggestion(record.key)
        local personId = Store.GetPersonIdForCharacter(record.key)
        local mainKey = personId and Store.GetMainKey(personId) or nil
        if suggestion and suggestion.source == "officer" and suggestion.resolved
            and suggestion.mainKey == mainKey and (tonumber(suggestion.confidence) or 0) >= 90 then
            return true, nil
        end
    end
    return false, "current " .. kind .. " note is not managed by GRM335"
end

local function findRecordByRosterIndex(index)
    local guild = Store.GetGuild()
    index = tonumber(index)
    if not guild or not index then return nil, nil end
    -- Roster indexes can change between scans. Attribute a native API call to
    -- the current native name, never a cached numeric index.
    local name=GetGuildRosterInfo(index)
    local key=name and Roster.ResolveCharacterKey(name)
    local record=key and guild.roster[key]
    for cachedKey,cached in pairs(guild.roster or {})do
        if cached.rosterIndex==index and cachedKey~=key then return nil,nil end
    end
    if record and record.status=='member'then return key,record end
    return nil, nil
end

function Profile.BeginNativeNoteWrite(kind, characterKey, before, after, source)
    Profile.noteWriteContext = {
        kind = kind == "officer" and "officer" or "public",
        characterKey = Roster.ResolveCharacterKey(characterKey) or characterKey,
        before = tostring(before or ""),
        after = tostring(after or ""),
        source = tostring(source or "GRM335 note writer"),
    }
end

function Profile.EndNativeNoteWrite()
    Profile.noteWriteContext = nil
end

local function nativePending()
    local guild=Store.GetGuild();if not guild then return end
    guild.pendingNativeNotes=guild.pendingNativeNotes or {};return guild.pendingNativeNotes,guild
end
local function failedNativeWrite(p,reason)
    return Store.AddAudit('note.write.unconfirmed',p.name,(p.kind=='public'and 'Guild Note'or 'Officer Note')..': '..reason,
        {actorKnown=true,by=p.actor,localOnly=true,confirmed=false,broadcast=false,source=p.source})
end
function Profile.ReconcileNativeNote(kind,key,value)
    local pending=nativePending();local token=kind..'/'..key;local p=pending and pending[token]
    if not p then return false end
    value=tostring(value or '')
    if kind=='officer'and not Roster.CanViewOfficerNotes()then return false end
    if p.status=='CONFIRMED'then
        if value~=p.after then pending[token]=nil end
        return false
    end
    if value==p.after then
        local entry=Store.RecordNoteChange(kind,key,p.name,p.before,p.after,{actorKnown=true,actor=p.actor,
            source=p.source,detectedBy=Util.PlayerName(),confirmed=true,broadcast=true})
        p.status='CONFIRMED';p.confirmedAt=Util.Now();p.auditID=entry and entry.id or p.id
        local record=Roster.GetRecord(key)
        if record then if kind=='public'then record.publicNote=value else record.officerNote=value end end
        if p.managed then
            local profile=Profile.GetProfile(key)
            if profile then if kind=='public'then profile.managedPublicNote=value else profile.managedOfficerNote=value end end
        end
        return true
    end
    if value~=p.before then
        failedNativeWrite(p,'another value was observed; the submitted write is not confirmed')
        pending[token]=nil;return false
    end
    if Util.Now()-(p.at or 0)>=15 then
        failedNativeWrite(p,'no native confirmation within 15 seconds')
        pending[token]=nil
    end
    return false
end
function Profile.RecordNativeNoteWrite(kind, rosterIndex, note, source, explicitBefore, explicitCharacterKey)
    kind = kind == "officer" and "officer" or "public"
    local context = Profile.noteWriteContext
    local explicit=explicitCharacterKey or(context and context.kind==kind and context.characterKey)
    local key = explicit and Roster.ResolveCharacterKey(explicit)or nil
    local record
    if key then record = Roster.GetRecord(key) end
    if explicit and not record then return nil end
    if not record then key, record = findRecordByRosterIndex(rosterIndex) end
    if not record or not key then return nil end

    local before = explicitBefore
    if before == nil and context and context.kind == kind and context.characterKey == key then before = context.before end
    if before == nil then before = kind == "public" and record.publicNote or record.officerNote end
    before = tostring(before or "")
    local after = tostring(note or "")
    if before == after then return nil end

    local pending,guild=nativePending();local token=kind..'/'..key;local p=pending[token]
    local cached=tostring(kind=='public'and record.publicNote or record.officerNote or '')
    if p and p.before==before and p.after==after and(p.status~='CONFIRMED'or cached==after)then
        -- Native post-hook plus the explicit GRM fallback describe one request.
    else
        if p and p.status~='CONFIRMED'then failedNativeWrite(p,'superseded before native confirmation')end
        guild.nativeNoteWriteSerial=(guild.nativeNoteWriteSerial or 0)+1
        p={id='NW:'..tostring(GRM335DB.nodeId)..':'..guild.nativeNoteWriteSerial,kind=kind,key=key,name=record.name,
            before=before,after=after,actor=Util.PlayerName(),at=Util.Now(),status='PENDING',
            source=source or(context and context.source)or 'Local Guild Note API',managed=context and context.source=='GRM335 note writer' or false}
        pending[token]=p
    end
    local nativeName,_,_,_,_,_,public,officer=GetGuildRosterInfo(rosterIndex)
    if Roster.ResolveCharacterKey(nativeName)~=key then
        public,officer=nil,nil
        for i=1,GetNumGuildMembers(true)do
            local name,_,_,_,_,_,pn,on=GetGuildRosterInfo(i)
            if Roster.ResolveCharacterKey(name)==key then public,officer=pn,on;break end
        end
    end
    local value=kind=='public'and public or officer
    if value~=nil then Profile.ReconcileNativeNote(kind,key,value)end
    if Profile.noteScanHandle then Profile.noteScanHandle:Cancel() end
    Profile.noteScanHandle = Util.After(0.8, function()
        Profile.noteScanHandle = nil
        Roster.RequestScan(0.05)
    end)
    return p
end

local function installNoteWriteHooks()
    if Profile.noteHooksInstalled or type(hooksecurefunc) ~= "function" then return false end
    local publicOk = pcall(hooksecurefunc, "GuildRosterSetPublicNote", function(index, note)
        Profile.RecordNativeNoteWrite("public", index, note, nil, nil, nil)
    end)
    local officerOk = pcall(hooksecurefunc, "GuildRosterSetOfficerNote", function(index, note)
        Profile.RecordNativeNoteWrite("officer", index, note, nil, nil, nil)
    end)
    Profile.noteHooksInstalled = publicOk or officerOk
    return Profile.noteHooksInstalled
end

local function queueId(kind, characterKey)
    return tostring(GRM335.State.guildKey) .. ":" .. tostring(kind) .. ":" .. tostring(characterKey)
end

local processWriteQueue

local function scheduleWriteQueue(delay)
    if Profile.writeHandle then return end
    Profile.writeHandle = Util.After(delay or 0.05, function()
        Profile.writeHandle = nil
        processWriteQueue()
    end)
end

local function enqueueWrite(kind, characterKey, note, force, options)
    local allowed, permissionError=hasPermission(kind)
    if not allowed then return false,permissionError end
    options=options or {}
    local profile, guild, key = getProfileByKey(characterKey, true)
    if not profile then return false, "not in a guild" end
    local id = queueId(kind, key)
    local existing = Profile.queuedWrites[id]
    if existing then
        if existing.callback or options.callback then return false, "An approved request already owns this note write; wait for confirmation" end
        existing.note = note
        existing.force = existing.force or force == true
        existing.replaceEntire = existing.replaceEntire or options.replaceEntire == true
        existing.automatic = options.automatic == true and existing.automatic == true
        return true, "updated queued write"
    end
    Profile.writeQueueTail = Profile.writeQueueTail + 1
    local job = { id = id, kind = kind, characterKey = key, note = note, force = force == true, replaceEntire = options.replaceEntire == true, retries = 0, expected=options.expected, callback=options.callback, guildKey=GRM335.State.guildKey, generation=GRM335.State.contextGeneration, automatic=options.automatic == true }
    Profile.writeQueue[Profile.writeQueueTail] = job
    Profile.queuedWrites[id] = job
    scheduleWriteQueue(0.05)
    GRM335.Emit("PROFILE_STATUS", "Queued " .. kind .. " note for " .. (Roster.GetRecord(key) and Roster.GetRecord(key).name or Util.ShortName(key)), false)
    return true, nil
end

local function validateRosterIndex(record)
    local index = tonumber(record and record.rosterIndex)
    if not index or index < 1 or type(GetGuildRosterInfo) ~= "function" then return nil, "guild roster index is unavailable" end
    local ok, currentName = pcall(GetGuildRosterInfo, index)
    if not ok or Util.NormalizeName(currentName) ~= Util.NormalizeName(record.name) then
        return nil, "guild roster index changed"
    end
    return index, nil
end

local function performWrite(job)
    if job.cancelled then return true,"unchanged",false end
    if job.generation~=GRM335.State.contextGeneration or not Store.IsLiveGuild() or job.guildKey ~= GRM335.State.guildKey then return false,"Guild changed; note write cancelled",false end
    local allowed, permissionError = hasPermission(job.kind)
    if not allowed then return false, permissionError, false end
    if InCombatLockdown and InCombatLockdown() then return false, "note write deferred during combat", true, true end
    if job.automatic then
        if Store.GetGuild().localAutoPublicPaused then return true,"unchanged",false end
        local gate = GRM335.ObservationGate
        if not gate or not gate.ValidateForWrite(job.characterKey) then return true,"unchanged",false end
        local latest, buildError = Profile.BuildPublicNote(job.characterKey,true)
        if latest == "" then return false, buildError, false end
        job.note = latest
    end

    local profile = Profile.GetProfile(job.characterKey)
    local record = Roster.GetRecord(job.characterKey)
    if not profile or not record or record.status ~= "member" then return false, "character is not in the current guild roster", false end

    local freshIndex, indexError = validateRosterIndex(record)
    if not freshIndex then return false,indexError,true end
    local _,_,_,_,_,_,freshPublic,freshOfficer=GetGuildRosterInfo(freshIndex)
    local freshNote=tostring(job.kind == "public" and freshPublic or freshOfficer or "")
    if job.expected ~= nil and freshNote ~= job.expected and freshNote ~= job.note then
        return false,"Native note changed after approval; re-review required",false
    end
    if job.kind == "public" then record.publicNote=freshNote else record.officerNote=freshNote end
    local safe, reason = safeToOverwrite(job.kind, record, profile, job.note, job.force, job.replaceEntire)
    if not safe then
        Profile.metrics.skippedUnmanagedNotes = Profile.metrics.skippedUnmanagedNotes + 1
        return false, reason, false
    end
    if reason == "unchanged" then return true, "unchanged", false end
    if job.automatic and Util.Now() - (tonumber(profile.lastPublicNoteWriteAt) or 0) < 60 then
        return false, "automatic write cooldown", true, true
    end

    local rosterIndex, indexError = validateRosterIndex(record)
    if not rosterIndex then
        Profile.metrics.staleRosterIndexes = Profile.metrics.staleRosterIndexes + 1
        return false, indexError, true
    end

    local oldNote = job.kind == "public" and tostring(record.publicNote or "") or tostring(record.officerNote or "")
    local writer = job.kind == "public" and GuildRosterSetPublicNote or GuildRosterSetOfficerNote
    if type(writer) ~= "function" then return false, "guild note API is unavailable", false end
    if GRM335.NoteBackup and GRM335.NoteBackup.EnsureAutoSnapshot then
        local snapshot, backupError = GRM335.NoteBackup.EnsureAutoSnapshot("Before GRM native note write", job.kind == "officer", job.characterKey)
        if not snapshot then return false, "Cannot create pre-write note backup: " .. tostring(backupError), false end
    end
    Profile.BeginNativeNoteWrite(job.kind, job.characterKey, oldNote, job.note, "GRM335 note writer")
    local ok, writeError = pcall(writer, rosterIndex, job.note)
    Profile.EndNativeNoteWrite()
    if not ok then return false, tostring(writeError), true end
    -- Fallback for clients where hooksecurefunc cannot hook this native API. The
    -- helper deduplicates against the hook-generated exact event when it did fire.
    Profile.RecordNativeNoteWrite(job.kind, rosterIndex, job.note, "GRM335 note writer", oldNote, job.characterKey)

    if job.kind == "public" then
        profile.lastPublicNoteWriteAt = Util.Now()
        Profile.metrics.publicNoteWrites = Profile.metrics.publicNoteWrites + 1
    else
        profile.lastOfficerNoteWriteAt = Util.Now()
        Profile.metrics.officerNoteWrites = Profile.metrics.officerNoteWrites + 1
    end
    GRM335.Emit("PROFILE_UPDATED", job.characterKey, profile)
    return true, nil, false
end

processWriteQueue = function()
    local job = Profile.writeQueue[Profile.writeQueueHead]
    if not job then
        Profile.writeQueue = {}
        Profile.writeQueueHead = 1
        Profile.writeQueueTail = 0
        Profile.queuedWrites = {}
        if Profile.rosterRefreshPending then return end
        Profile.rosterRefreshPending = true
        Util.After(1.1, function()
            Profile.rosterRefreshPending = false
            Roster.RequestScan(0.05)
        end)
        return
    end

    Profile.writeQueue[Profile.writeQueueHead] = nil
    Profile.writeQueueHead = Profile.writeQueueHead + 1
    Profile.queuedWrites[job.id] = nil

    local ok, message, retry, deferred = performWrite(job)
    local requeued = false
    if not ok and retry and (deferred or job.retries < 2) then
        if not deferred then job.retries = job.retries + 1 end
        requeued = true
        Profile.writeQueueTail = Profile.writeQueueTail + 1
        Profile.writeQueue[Profile.writeQueueTail] = job
        Profile.queuedWrites[job.id] = job
        if message == "guild roster index changed" then Roster.RequestScan(0.05) end
    elseif not ok then
        Profile.metrics.writeErrors = Profile.metrics.writeErrors + 1
        emitStatus(message, true)
    elseif message ~= "unchanged" then
        emitStatus((job.kind == "public" and "Guild Note" or "Officer Note") .. " sent; awaiting native confirmation", false)
    end

    if job.callback and not requeued then
        local callback=job.callback
        job.callback=nil
        if not ok then callback(false,message)
        else
            local attempts=0
            local function confirm()
                attempts=attempts+1
                if job.generation~=GRM335.State.contextGeneration or not Store.IsLiveGuild() or job.guildKey~=GRM335.State.guildKey or not hasPermission(job.kind) then
                    callback(false,"Permission/guild changed before note confirmation"); return
                end
                local recordNow=Roster.GetRecord(job.characterKey)
                local indexNow=validateRosterIndex(recordNow)
                if indexNow then
                    local _,_,_,_,_,_,publicNow,officerNow=GetGuildRosterInfo(indexNow)
                    local actual=job.kind=="public" and publicNow or officerNow
                    if tostring(actual or "")==job.note or (job.kind=="public" and GRM335.NoteSemantics.Equal(actual,job.note,recordNow.classFile)) then
                        callback(true,"Applied or equivalent native note readback confirmed"); return
                    end
                end
                if attempts>=5 then callback(false,"Native note readback timeout; verify the Blizzard guild note"); return end
                Roster.RequestScan(0.05)
                Util.After(1.2,confirm)
            end
            Util.After(1.2,confirm)
        end
    end

    if Profile.writeQueue[Profile.writeQueueHead] then
        scheduleWriteQueue(deferred and 2 or (retry and 1.6 or WRITE_INTERVAL_SECONDS))
    else
        scheduleWriteQueue(0.05)
    end
end

function Profile.QueuePublicNote(character, force)
    local key = Roster.ResolveCharacterKey(character) or character
    local note, err = Profile.BuildPublicNote(key)
    if note == "" then return false, err end
    return enqueueWrite("public", key, note, force)
end

-- Explicit user save replaces this one Public Note, with a native concurrency check.
function Profile.QueueExplicitPublicNote(character)
    local key=Roster.ResolveCharacterKey(character)or character
    local record=Roster.GetRecord(key)
    if not record or record.status~="member"then return false,"Only current guild characters have native notes"end
    local note,err=Profile.BuildPublicNote(key)
    if note==""then return false,err end
    return enqueueWrite("public",key,note,true,{expected=tostring(record.publicNote or "")})
end

function Profile.QueueOfficerAltNote(character, force, replaceEntire)
    local key = Roster.ResolveCharacterKey(character) or character
    local note, err = Profile.BuildOfficerAltNote(key, replaceEntire == true)
    if note == "" then return false, err end
    return enqueueWrite("officer", key, note, force, { replaceEntire = replaceEntire == true })
end

-- <summary>Queue a user-confirmed per-character Officer Note replacement. Unlike
-- automatic reconciliation, this intentionally replaces the complete native note.</summary>
function Profile.QueueExplicitOfficerAltNote(character)
    return Profile.QueueOfficerAltNote(character, true, true)
end

function Profile.QueuePersonAltNotes(personId, force, replaceEntire)
    if not personId then return 0, "no person selected" end
    local mainKey = Store.GetMainKey(personId)
    local characters = Store.GetCharactersForPerson(personId, false)
    local count = 0
    for index = 1, #characters do
        local key = characters[index]
        local record = Roster.GetRecord(key)
        if key ~= mainKey and record and record.status == "member" then
            local ok = Profile.QueueOfficerAltNote(key, force, replaceEntire)
            if ok then count = count + 1 end
        end
    end
    return count, nil
end

function Profile.QueueAllMappedAltNotes(force, replaceEntire)
    local guild = Store.GetGuild()
    if not guild then return 0, "not in a guild" end
    local count = 0
    for personId, person in pairs(guild.persons or {}) do
        local deleted = person.deleted and (person.deleted.d or person.deleted.v == true)
        if not deleted then
            local queued = Profile.QueuePersonAltNotes(personId, force, replaceEntire)
            count = count + (tonumber(queued) or 0)
        end
    end
    return count, nil
end

local function observedUnitMatches(record, unit)
    local _,realm=UnitName(unit)
    if realm and realm~="" and Util.NormalizeRealm(realm)~=Util.NormalizeRealm(GetRealmName()) then return false end
    if record.status=="member" then
        local ownGuild=GetGuildInfo("player")
        return ownGuild and GetGuildInfo(unit)==ownGuild or false
    end
    return true
end

local function requestInspect(unit, characterKey, manual, refresh)
    if unit == "player" or not UnitExists(unit) or not UnitGUID then return false end
    if InCombatLockdown and InCombatLockdown() then return false end
    if InspectFrame and InspectFrame.IsShown and InspectFrame:IsShown() then return false end
    local now = GetTime and GetTime() or 0
    if Profile.pendingInspect and now - (tonumber(Profile.pendingInspect.requestedAt) or 0) <= 8 then return false end
    if now - Profile.lastInspectRequestAt < INSPECT_THROTTLE_SECONDS then return false end
    if not CanInspect or not CanInspect(unit) then return false end

    Profile.pendingInspect = {
        guid = UnitGUID(unit),
        characterKey = characterKey,
        unit = unit,
        requestedAt = now,
        guildKey = GRM335.State.guildKey,
        manual = manual==true,
    }
    Profile.lastInspectRequestAt = now
    local inspect = ElvUI[1].InspectData
    if not inspect or not inspect:Request(unit, manual or refresh) then
        Profile.pendingInspect = nil
        return false
    end
    Profile.metrics.inspectRequests = Profile.metrics.inspectRequests + 1
    return true
end

local function gearScoreForUnit(name, unit)
    return Profile.ReadNativeGearScore(name,unit)
end

-- <summary>Discard a superseded automatic job without cancelling an approved manual request.</summary>
function Profile.CancelAutomaticWrite(key)
    local id=queueId("public",key)
    local job=Profile.queuedWrites[id]
    if job and job.automatic then job.cancelled=true;Profile.queuedWrites[id]=nil end
    if Profile.autoPublicHandles[key] then Profile.autoPublicHandles[key]:Cancel();Profile.autoPublicHandles[key]=nil end
end

-- <summary>Schedule only a genuine semantic change in the current live guild.</summary>
scheduleAutoPublicNote = function(characterKey, delay)
    if not Store.GuildWritesEnabled() then return end
    local key=Roster.ResolveCharacterKey(characterKey) or characterKey
    local record=key and Roster.GetRecord(key)
    if not record or not Store.IsLiveGuild() then return end
    if Store.GetGuild().localAutoPublicPaused then return end
    local note=Profile.BuildPublicNote(key,true)
    if note=="" or GRM335.NoteSemantics.Equal(record.publicNote,note,record.classFile) then
        Profile.CancelAutomaticWrite(key);return
    end
    if Profile.autoPublicHandles[key] then return end
    local guildKey=GRM335.State.guildKey
    Profile.autoPublicHandles[key]=Util.After(delay or 0.2,function()
        Profile.autoPublicHandles[key]=nil
        if guildKey~=GRM335.State.guildKey or not Store.IsLiveGuild() then return end
        if not Store.GetSettings().profileAutoUpdatePublicNote then return end
        local state=GRM335.ObservationGate.states[key]
        if not state or not state.stableDigest or state.reason~="" then return end
        local latest=Profile.BuildPublicNote(key,true)
        if latest~="" then enqueueWrite("public",key,latest,false,{automatic=true}) end
    end)
end
Profile.ScheduleAutomaticNote=scheduleAutoPublicNote

-- <summary>Commit observations only after the talent/equipment gate accepts a fresh sample.</summary>
function Profile.CommitObservation(key, patch, source, preserveObservation)
    return updateProfile(key,patch,source,preserveObservation)
end

function Profile.CaptureUnit(unit, options)
    options = options or {}
    local settings = Store.GetSettings()
    if settings.profileCaptureEnabled == false and not options.manual then return nil, "profile capture is disabled" end
    if type(UnitExists) ~= "function" or not UnitExists(unit) or not UnitIsPlayer(unit) then return nil, "unit is not an available player" end
    local name = UnitName(unit)
    if not name or name == "" then return nil, "unit name is unavailable" end
    local key = Roster.ResolveCharacterKey(name)
    local record = key and Roster.GetRecord(key) or nil
    if not key or not record or (record.status ~= "member" and record.status ~= "external") then
        return nil, "unit is not in the managed roster"
    end
    if not observedUnitMatches(record,unit) then return nil,"unit is outside the managed guild or realm" end

    if unit~="player" and Profile.ConsumeSharedUnit then
        local consumed,reason,sharedProfile=Profile.ConsumeSharedUnit(unit,key,options)
        if consumed then return key,reason,sharedProfile end
        if Profile.ConsumeSharedRecord then
            local accepted,storedReason,storedProfile=Profile.ConsumeSharedRecord(key,unit)
            if accepted then return key,storedReason,storedProfile end
        end
        if options.sharedOnly then return key,reason,Profile.GetProfile(key) end
    end

    Profile.metrics.captureAttempts = Profile.metrics.captureAttempts + 1
    local now = GetTime and GetTime() or 0
    local lastCapture = tonumber(Profile.captureByKey[key]) or 0
    if not options.manual and not options.refresh and now - lastCapture < CAPTURE_THROTTLE_SECONDS then
        Profile.metrics.captureSkipped = Profile.metrics.captureSkipped + 1
        return key, "capture throttled"
    end
    Profile.captureByKey[key] = now

    local className, classFile = UnitClass(unit)
    className = tostring(className or record.class or "")
    classFile = string.upper(tostring(classFile or record.classFile or ""))
    local scope=automaticSelfContext
    local marker=unit=="player" and not options.manual and not options.refresh and scope
        and scope.options==options and scope.marker or nil
    local gearScore,averageItemLevel,source,selfRecord
    if marker and readNativeScoreInput then
        gearScore,averageItemLevel,source,selfRecord=readNativeScoreInput(name,unit)
    else gearScore,averageItemLevel,source=gearScoreForUnit(name,unit) end
    local profession1, profession2, professionSource = resolveProfessions(key, unit, record)
    local currentProfile = Profile.GetProfile(key)

    local patch = {
        class = className,
        classFile = classFile,
        lastUnit = tostring(unit),
    }
    local observedAt = Util.Now()
    if profession1 ~= "" then
        patch.profession1 = profession1
        if tostring(currentProfile and currentProfile.profession1 or "") ~= profession1
            or (tonumber(currentProfile and currentProfile.profession1DetectedAt) or 0)
                < (tonumber(currentProfile and currentProfile.manualProfession1SetAt) or 0) then
            patch.profession1DetectedAt = observedAt
        end
    end
    if profession2 ~= "" then
        patch.profession2 = profession2
        if tostring(currentProfile and currentProfile.profession2 or "") ~= profession2
            or (tonumber(currentProfile and currentProfile.profession2DetectedAt) or 0)
                < (tonumber(currentProfile and currentProfile.manualProfession2SetAt) or 0) then
            patch.profession2DetectedAt = observedAt
        end
    end

    local inspectRequested = false
    if unit == "player" then
        local prepared=gearScore and gearScore>0 and selfRecord and Profile.AddGearLensObservation==nativeLensObservation
            and markerCurrent(marker,selfRecord) and selfRecord or nil
        local builds,reused=readTalentBuilds(false,classFile,prepared)
        mergePatch(patch, detectedBuildPatch(currentProfile,classFile,builds,gearScore,averageItemLevel,source))
        local gear=GRM335.ObservationGate.ReadGear(unit,reused and selfRecord or nil)
        Profile.AddGearLensObservation(patch,currentProfile,unit,classFile,builds,gear)
        local glsField=builds.active==2 and "offGearLensScore" or "gearLensScore"
        if reused and (not markerCurrent(marker,selfRecord) or Profile.AddGearLensObservation~=nativeLensObservation
            or type(patch[glsField])~="number" or patch[glsField]<=0) then
            local fallback=Util.DeepCopy(options);fallback.refresh=true
            return captureInScope(nil,fallback)
        end
        local profile,reason=GRM335.ObservationGate.Observe(key,unit,classFile,builds,
            gear,gearScore,averageItemLevel,patch,source,options)
        Profile.metrics.captureSuccess=Profile.metrics.captureSuccess+1
        return key,reason,profile
    else
        inspectRequested = requestInspect(unit, key, options.manual, options.refresh)

    end

    local captureSource = "unit"
    if source == "GearLens GS" then
        captureSource = source
    elseif professionSource ~= "" then
        captureSource = professionSource
    end
    return key, inspectRequested and "Waiting for inspect" or "Inspect unavailable", currentProfile
end

local function observeInspectedUnit(unit,characterKey,builds,manual)
    local record = Roster.GetRecord(characterKey)
    if not record or not observedUnitMatches(record,unit) then return end
    local profile = Profile.GetProfile(characterKey)
    local classFile = profile and profile.classFile ~= "" and profile.classFile or record.classFile
    local score, averageItemLevel, gearSource = gearScoreForUnit(record.name, unit)
    local profession1, profession2 = resolveProfessions(characterKey, unit, record)
    builds=builds or readTalentBuilds(true,classFile)
    local patch = detectedBuildPatch(profile, classFile, builds,score,averageItemLevel,gearSource == "GearLens GS" and gearSource or "inspect")
    -- Bind persisted score evidence to the same observed class as its digest.
    patch.classFile = classFile
    local observedAt = Util.Now()
    for index,value in ipairs({profession1,profession2}) do
        local field="profession"..index
        if value~="" then
            patch[field]=value
            if tostring(profile and profile[field] or "")~=value or
                (tonumber(profile and profile[field.."DetectedAt"]) or 0)<(tonumber(profile and profile["manualProfession"..index.."SetAt"]) or 0) then
                patch[field.."DetectedAt"]=observedAt
            end
        end
    end
    local gear=GRM335.ObservationGate.ReadGear(unit)
    Profile.AddGearLensObservation(patch,profile,unit,classFile,builds,gear)
    return GRM335.ObservationGate.Observe(characterKey,unit,classFile,builds,gear,score,averageItemLevel,patch,gearSource,{manual=manual==true})
end

-- <summary>Reuse a fresh GUID-bound provider observation without enqueueing an inspect.</summary>
function Profile.ConsumeSharedUnit(unit,key,options)
    if Profile.consumingShared then return false,"Shared observation in progress" end
    local I=ElvUI[1].InspectData
    local record,state
    if I then record,state=I:GetCharacter(unit) end
    local _,class=UnitClass(unit)
    if not record or state~="U" or record.guid~=UnitGUID(unit) or not record.gearComplete or
        record.class~=class or
        not record.stamp or Util.Now()-record.stamp<0 or Util.Now()-record.stamp>30 then return false,"Waiting for fresh shared data" end
    local profile=Profile.GetProfile(key)
    local builds=GRM335.SpecModel.ReadSharedBuilds(record,profile)
    if not builds then return false,"Waiting for reliable shared talents" end
    Profile.consumingShared=true
    local ok,result,reason=pcall(observeInspectedUnit,unit,key,builds,options and options.manual)
    Profile.consumingShared=nil
    if not ok then error(result) end
    return true,reason,result
end

function Profile.OnSharedObservation(guid)
    if not guid or Profile.consumingShared or Store.GetSettings().profileCaptureEnabled==false or not Store.IsLiveGuild() then return end
    local I=ElvUI[1].InspectData
    local _,unit=I:Resolve(guid)
    if not unit then
        for _,candidate in ipairs({"target","mouseover","focus"}) do
            if UnitExists(candidate) and UnitGUID(candidate)==guid then unit=candidate;break end
        end
    end
    if unit and unit~="player" and UnitGUID(unit)==guid then return Profile.CaptureUnit(unit,{refresh=true,sharedOnly=true}) end
    if Profile.ConsumeSharedGUID then return Profile.ConsumeSharedGUID(guid)end
end

function Profile.OnInspectTalentReady(guid)
    local pending = Profile.pendingInspect
    local unit, characterKey

    if pending then
        local now = GetTime and GetTime() or 0
        local pendingGuid = tostring(pending.guid or "")
        local eventGuid = tostring(guid or "")
        local fresh = pending.guildKey == GRM335.State.guildKey and Store.IsLiveGuild() and now - (tonumber(pending.requestedAt) or 0) <= 8
        local unitMatches = UnitExists(pending.unit)
            and UnitGUID
            and tostring(UnitGUID(pending.unit) or "") == pendingGuid
        local eventMatches = eventGuid == "" or pendingGuid == "" or eventGuid == pendingGuid
        if fresh and unitMatches and eventMatches then
            unit = pending.unit
            characterKey = pending.characterKey
        end
    end

    -- Consume only this guild's GUID-bound inspect request; unsolicited/stale results are ignored.
    if pending and (not guid or tostring(guid) == tostring(pending.guid or "")) then
        Profile.pendingInspect = nil
    end
    if not unit or not characterKey or not UnitExists(unit) then return end

    local consumed=Profile.ConsumeSharedUnit(unit,characterKey,{manual=pending and pending.manual==true})
    if not consumed then return observeInspectedUnit(unit,characterKey,nil,pending and pending.manual==true) end
end

function Profile.GetIntegrationStatus()
    return {
        gearLens = ElvUI[1].GearLens ~= nil,
        inspectData = ElvUI[1].InspectData ~= nil,
        dataStoreCrafts = type(DataStore) == "table"
            and type(DataStore.GetCharacter) == "function"
            and type(DataStore.GetProfession1) == "function"
            and type(DataStore.GetProfession2) == "function",
        guildDKP = type(GuildDKP)=="table",
        qdkp2 = type(QDKP2_MakeNote) == "function" or type(QDKP2_ParseNote) == "function",
        canEditPublicNote = select(1, hasPermission("public")),
        canEditOfficerNote = select(1, hasPermission("officer")),
    }
end

function Profile.GetMetrics()
    local result = Util.DeepCopy(Profile.metrics)
    result.writeQueue = math.max(0, Profile.writeQueueTail - Profile.writeQueueHead + 1)
    result.pendingInspect = Profile.pendingInspect ~= nil
    return result
end

local function scheduleMappedNoteReconcile(personId)
    if Profile.reconcileHandle then Profile.reconcileHandle:Cancel() end
    Profile.reconcileHandle = Util.After(0.65, function()
        Profile.reconcileHandle = nil
        if Store.GuildWritesEnabled() and Store.IsLiveGuild() and not Store.GetGuild().localAutoOfficerPaused and Store.GetSettings().profileAutoUpdateAltOfficerNote then
            Profile.QueuePersonAltNotes(personId, false)
        end
    end)
end

function Profile.OnMouseoverChanged()
    if not Store.GetSettings().profileCaptureMouseover then return end
    if Profile.mouseoverCaptureHandle then Profile.mouseoverCaptureHandle:Cancel() end
    Profile.mouseoverCaptureHandle = Util.After(0.08, function()
        Profile.mouseoverCaptureHandle = nil
        if UnitExists("mouseover") then Profile.CaptureUnit("mouseover", { manual = false }) end
    end)
end


function Profile.RefreshProfessionHints()
    local profiles, guild = getGuildProfiles(false)
    if not profiles or not guild then return 0 end
    local changedCount = 0
    for key, profile in pairs(profiles) do
        profile = ensureProfileShape(profile)
        profiles[key] = profile
        local record = guild.roster[key]
        if record and (profile.profession1 == "" or profile.profession2 == "") then
            local first, second = Profile.ParseProfessionsFromNote(record.publicNote,record.classFile)
            local patch = {}
            if profile.profession1 == "" and first ~= "" then patch.profession1 = first end
            if profile.profession2 == "" and second ~= "" then patch.profession2 = second end
            if next(patch) then
                local _, changed = updateProfile(key, patch, "guild-note")
                if changed then changedCount = changedCount + 1 end
            end
        end
    end
    return changedCount
end

function Profile.Initialize()
    if Profile.initialized then return end
    Profile.initialized = true
    installNoteWriteHooks()

    -- Normalize/migrate the small local profile cache once at login so roster
    -- search and UI reads never encounter mixed RC9/RC11 profession semantics.
    local profiles = getGuildProfiles(false)
    if profiles then
        for key, profile in pairs(profiles) do
            profiles[key] = ensureProfileShape(profile)
        end
    end

    GRM335.On("LOCAL_OPERATION", function(operation)
        if not operation or not Store.GuildWritesEnabled() or not Store.IsLiveGuild() or Store.GetGuild().localAutoOfficerPaused or not Store.GetSettings().profileAutoUpdateAltOfficerNote then return end
        if operation.kind == "link.set" and operation.value then
            scheduleMappedNoteReconcile(tostring(operation.value))
        elseif operation.kind == "person.field" and operation.key == "main" then
            scheduleMappedNoteReconcile(tostring(operation.entity))
        end
    end)

    Util.After(2.2, function()
        if Store.GetSettings().profileCaptureEnabled and UnitExists("player") then
            Profile.CaptureUnit("player", { manual = false })
        end
        if Profile.ScheduleSharedCacheReconcile then Profile.ScheduleSharedCacheReconcile()end
    end)
end

function Profile.OnTargetChanged()
    if not Store.GetSettings().profileCaptureTarget then return end
    if Profile.targetCaptureHandle then Profile.targetCaptureHandle:Cancel() end
    Profile.targetCaptureHandle = Util.After(0.08, function()
        Profile.targetCaptureHandle = nil
        if UnitExists("target") then Profile.CaptureUnit("target", { manual = false }) end
    end)
end

function Profile.OnPlayerProfileChanged(event)
    playerEventSerial=playerEventSerial+1
    local serial=playerEventSerial
    local relevant=event == "PLAYER_TALENT_UPDATE" or event == "ACTIVE_TALENT_GROUP_CHANGED" or event == "PLAYER_EQUIPMENT_CHANGED"
    if relevant then
        local key=Roster.ResolveCharacterKey(UnitName("player"))
        if key then Profile.CancelAutomaticWrite(key) end
    end
    if Profile.playerCaptureHandle then Profile.playerCaptureHandle:Cancel() end
    local marker
    local I=ElvUI[1].InspectData
    if relevant and I and I.selfNativeBuildVersion==1 and type(I.GetCharacter)=="function" then
        local reader=I.GetCharacter
        local ok,record,state=pcall(reader,I,"player")
        local now,stamp=GetTime(),Util.Now()
        local guid,class=UnitGUID("player"),select(2,UnitClass("player"))
        if ok and state=="U" and type(record)=="table" and record.guid==guid and record.class==class
            and finite(record.revision) and record.revision>0 and record.revision==math.floor(record.revision)
            and finite(now) and finite(stamp) and I==ElvUI[1].InspectData and I.GetCharacter==reader then
            marker={owner=I,reader=reader,revision=record.revision,guid=guid,class=class,started=now,stamp=stamp,
                guild=GRM335.State.guildKey,generation=GRM335.State.contextGeneration,serial=serial}
        end
    end
    if serial~=playerEventSerial then return end
    Profile.playerCaptureHandle = Util.After(0.45, function()
        Profile.playerCaptureHandle = nil
        if serial==playerEventSerial and UnitExists("player") then captureInScope(marker,{manual=false}) end
    end)
end


-- <summary>Prepare a main-name change or unlink without truncating QDKP2 payload.</summary>
-- <summary>Build a main-name update through the shared DKP-preserving codec.</summary>
function Profile.BuildOfficerRelationText(current, mainName)
    local desired,err=GRM335.OfficerNote.BuildRelation(current,mainName,Profile.IsManagedOfficerNote(current))
    return desired,err
end

-- <summary>Queue an explicitly approved note with an optimistic concurrency precondition.</summary>
function Profile.QueueExplicitNote(character, kind, note, expected, callback)
    if kind~="public" and kind~="officer" then return false,"Invalid note kind" end
    if type(note)~="string" or #note>31 then return false,"Invalid native note length" end
    local record=Roster.GetRecord(character)
    if not record or record.status~="member" then return false,"Only current guild characters have native notes" end
    return enqueueWrite(kind,record.key or character,note,kind=="public",{expected=expected,callback=callback})
end
