if not GRM335 or not GRM335.Enabled then return end
local P, E = GRM335.Profile, ElvUI[1]
function P.IsNativeCaptureVerified(record)
    local I=E.InspectData
    return record and record.captureVerified~=false and not record.transientForeign and
        (not I or I.captureEvidenceVersion~=1 or
            (type(I.IsCaptureVerified)=="function" and I:IsCaptureVerified(record)))
end

-- Local-only evidence: deliberately excluded from synchronized profile fields.
-- Bind the entire observed tuple so a later peer/manual merge cannot reuse it.
function P.MakeScoreEvidence(class,spec,gear,talents,score,stamp)
    local text=table.concat({class or "",spec or "",gear or "",talents or "",score or 0,stamp or 0},"\t")
    local hash=0
    for i=1,#text do hash=(hash*131+text:byte(i))%2147483647 end
    return "1:"..hash
end
function P.IsAutoScoreVerified(profile,group)
    local I=E.InspectData
    if not I or I.captureEvidenceVersion~=1 then return true end
    if not profile then return false end
    local off=group==2
    local score=off and "offGearScore" or "gearScore"
    local manual=off and "manualOffGearScore" or "manualGearScore"
    if (tonumber(profile[manual])or 0)>0 and
        (tonumber(profile[manual.."SetAt"])or 0)>=(tonumber(profile[score.."DetectedAt"])or 0) then return true end
    return (tonumber(profile[score])or 0)>0 and profile[score.."Evidence"]==P.MakeScoreEvidence(profile.classFile,
        profile[off and "offSpec" or "spec"],profile[off and "offGearFingerprint" or "gearFingerprint"],
        profile[off and "offTalentFingerprint" or "talentFingerprint"],profile[score],profile[score.."DetectedAt"])
end
-- Two scalar values and two compact metadata strings avoid expanding every
-- character's profile with a second set of loadout or inspect tables.
P.GearLensFieldPairs = {
    {"gearLensScore","offGearLensScore"}, {"gearLensMeta","offGearLensMeta"},
}
P.GearLensFields = {scoreDataVersion=true}
for _, fields in ipairs(P.GearLensFieldPairs) do
    P.GearLensFields[fields[1]],P.GearLensFields[fields[2]]=true,true
end
local function integer(value,maximum)
    return type(value)=="number" and value==value and value>=0 and value<=maximum and value==math.floor(value)
end

local function unpackMetric(value,metadata)
    if not integer(value,100000000) or type(metadata)~="string" or #metadata>96 then return end
    local version,profile,stamp,snapshot,partial=metadata:match("^(%d+);([%w_]+);(%d+);(%d+);([01])$")
    version,stamp=tonumber(version),tonumber(stamp)
    if not integer(version,1000000) or version==0 or not integer(stamp,1000000000000) or stamp==0
        or #profile>32 or #snapshot>16 then return end
    return {value=value,version=version,profile=profile,stamp=stamp,snapshot=snapshot,partial=partial=="1"}
end

function P.ValidateGearLensFields(profile)
    if profile.scoreDataVersion~=nil and profile.scoreDataVersion~=1 then return false end
    for group=1,2 do
        local value=profile[P.GearLensFieldPairs[1][group]]
        local metadata=profile[P.GearLensFieldPairs[2][group]]
        if value==nil then
            if metadata~=nil then return false end
        elseif not (value==0 and metadata=="") and not unpackMetric(value,metadata) then return false end
    end
    return true
end

-- Validate the shared snapshot against this exact native gear/talent observation.
local function observedMetric(unit,class,builds,gear)
    local I=E.InspectData
    if not I or not builds or not builds.complete or not gear.complete then return end
    local record,state=I:GetCharacter(unit)
    local sample=builds.samples[builds.active]
    if not P.IsNativeCaptureVerified(record) or state~="U" or record.guid~=UnitGUID(unit) or record.class~=class
        or record.activeGroup~=builds.active or not sample then return end
    for slot=1,18 do if slot~=4 then
        local native=GetInventoryItemLink(unit,slot)
        local stored=record.equipment[slot]
        if (native and native:match("item:([^|]+)") or "")~=(stored and stored:match("item:([^|]+)") or "") then return end
    end end
    for tab=1,3 do
        if record.points[tab]~=sample.points[tab] then return end
        for coordinate,rank in pairs(sample.ranks[tab]) do
            local tier,column=coordinate:match("^(%d+):(%d+)$")
            if I:TalentRank(record,tab,tonumber(tier),tonumber(column))~=rank then return end
        end
    end
    local calculated
    if E.GearLens and E.GearLens.CharacterScore then calculated=E.GearLens:CharacterScore(unit) end
    local metric=I:GetMetric(unit,"GearLensScore")
    if not metric or metric.snapshot~=I:Fingerprint(record) then return end
    if E.GearLens and (metric.version~=E.GearLens.characterFormulaVersion or not calculated
        or metric.signature~=calculated.signature or metric.value~=calculated.value or metric.profile~=calculated.profile) then return end
    return metric
end

function P.AddGearLensObservation(patch,profile,unit,class,builds,gear)
    patch.scoreDataVersion=1
    local group=builds.active==2 and 2 or 1
    local valueField,metaField=P.GearLensFieldPairs[1][group],P.GearLensFieldPairs[2][group]
    local metric=observedMetric(unit,class,builds,gear)
    if metric then
        patch[valueField]=metric.value
        patch[metaField]=table.concat({metric.version,metric.profile,metric.stamp,metric.snapshot,metric.partial and 1 or 0},";")
    else
        local previous=profile and unpackMetric(profile[valueField],profile[metaField])
        if not previous then patch[valueField]=0;patch[metaField]="";return end
        local oldGear=profile[group==1 and "gearFingerprint" or "offGearFingerprint"]
        local oldTalent=profile[group==1 and "talentFingerprint" or "offTalentFingerprint"]
        local sample=builds.samples[group]
        local record=E.InspectData and E.InspectData:GetCharacter(unit)
        local changedInput=record and E.InspectData:Fingerprint(record)~=previous.snapshot
        local changedModel=E.GearLens and E.GearLens.characterFormulaVersion~=previous.version
        if oldGear~=gear.fingerprint or not sample or oldTalent~=sample.signature or changedInput or changedModel then
            patch[valueField]=0;patch[metaField]=""
        end
    end
end

function P.GetStoredGearLensScore(character,group)
    local profile=P.GetProfile(character)
    group=group==2 and 2 or 1
    if not profile then return end
    local metric=unpackMetric(profile[P.GearLensFieldPairs[1][group]],profile[P.GearLensFieldPairs[2][group]])
    if metric then
        local lens=E.GearLens
        if lens and lens.CharacterMetricCompatibility then
            local current,reason=lens:CharacterMetricCompatibility(metric);metric.staleModel=not current;metric.compatibility=reason
        else metric.staleModel=lens and metric.version~=lens.characterFormulaVersion or false end
    end
    return metric and metric.value>0 and metric or nil
end

function P.CopyGearLensBuild(patch,profile,destination,origin)
    local value=profile[P.GearLensFieldPairs[1][origin]]
    local metadata=profile[P.GearLensFieldPairs[2][origin]]
    local known=unpackMetric(value,metadata)
    patch[P.GearLensFieldPairs[1][destination]]=known and value or 0
    patch[P.GearLensFieldPairs[2][destination]]=known and metadata or ""
end

-- Legacy updates invalidate GLS only when the build or its observed GS changes.
-- A missing metric is unknown, while the explicit zero/empty pair clears it.
function P.MergeScoreFields(profile,incoming,selfReport)
    local modern=incoming and incoming.scoreDataVersion==1
    for group=1,2 do
        local supplied=modern and incoming[P.GearLensFieldPairs[1][group]]~=nil
        local changed=not incoming or
            tostring(profile[group==1 and "spec" or "offSpec"] or "")~=tostring(incoming[group==1 and "spec" or "offSpec"] or "") or
            tonumber(profile[group==1 and "gearScore" or "offGearScore"] or 0)~=tonumber(incoming[group==1 and "gearScore" or "offGearScore"] or 0)
        if incoming and not modern and (tonumber(incoming.activeTalentGroup) or 1)==group
            and (selfReport or (tonumber(incoming.capturedAt) or 0)>(tonumber(profile.capturedAt) or 0)) then changed=true end
        for _,fields in ipairs(P.GearLensFieldPairs) do
            if supplied then profile[fields[group]]=incoming[fields[group]]
            elseif changed then profile[fields[group]]=nil end
        end
    end
    profile.scoreDataVersion=1
end

function P.FormatStoredGLS(metric)
    if not metric then return "" end
    return P.FormatGearScore(metric.value).." GLS"..(metric.partial and " ?" or "")..
        (metric.staleModel and (" [model v"..metric.version.."]") or "")
end

-- Consume the shared GS; never call external GearScore globals or rescore gear here.
local function readNativeGearScore(name,unit)
    local I,lens=E.InspectData,E.GearLens
    if not I or not lens then return 0,0,"unavailable" end
    local record=I:GetCharacter(unit)
    if not P.IsNativeCaptureVerified(record) or record.guid~=UnitGUID(unit) or not record.gearComplete then return 0,0,"pending" end
    for slot=1,18 do if slot~=4 then
        local native=GetInventoryItemLink(unit,slot)
        local stored=record.equipment[slot]
        if (native and native:match("item:([^|]+)") or "")~=(stored and stored:match("item:([^|]+)") or "") then
            return 0,0,"pending"
        end
    end end
    local metric=I:GetMetric(unit,"GearScore")
    if not metric and lens.LegacyCharacterScore then
        lens:LegacyCharacterScore(unit)
        metric=I:GetMetric(unit,"GearScore")
    end
    if not metric or metric.version~=1 or metric.signature~="GearScoreLite-3x04"
        or metric.snapshot~=I:Fingerprint(record) then return 0,0,"pending" end
    local levels,count=0,0
    for slot,link in pairs(record.equipment) do if slot~=4 and slot~=19 then
        local _,_,quality,level=GetItemInfo(link)
        if not level then return 0,0,"pending" end
        levels=levels+(quality==7 and 0 or level);count=count+1
    end end
    return metric.value,count>0 and math.floor(levels/count) or 0,"GearLens GS",record
end

-- Preserve the public three-value contract and overrides. The automatic route
-- retains this same preflight input without another metric/fingerprint pass.
function P.ReadNativeGearScore(name,unit)
    local score,level,source=readNativeGearScore(name,unit)
    return score,level,source
end
local nativeReader=P.ReadNativeGearScore
if P.InstallNativeScoreInput then
    P.InstallNativeScoreInput(function(name,unit)
        if P.ReadNativeGearScore==nativeReader then
            local score,level,source,record=readNativeGearScore(name,unit)
            if P.ReadNativeGearScore==nativeReader then return score,level,source,record end
        end
        local score,level,source=P.ReadNativeGearScore(name,unit)
        return score,level,source
    end,P.AddGearLensObservation)
end
