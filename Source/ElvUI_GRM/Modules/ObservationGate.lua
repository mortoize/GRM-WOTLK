-- <summary>Publish only fresh, complete and stable talent/gear observations.</summary>
if not GRM335 or not GRM335.Enabled then return end
local U,S,P,M=GRM335.Util,GRM335.Store,GRM335.Profile,GRM335.SpecModel
local G={states={},stableSeconds=10,minimumWriteSeconds=60,pvpThreshold=0.5}
GRM335.ObservationGate=G
GRM335.Modules.ObservationGate=true

-- <summary>Strip enchants and socket gems while preserving intrinsic random-suffix item stats.</summary>
local function baseItemLink(link)
    local value=string.match(link,"item:([^|]+)") or ""
    local fields={};for part in (value..":"):gmatch("([^:]*):") do fields[#fields+1]=part end
    for index=2,6 do fields[index]="0" end
    return "item:"..table.concat(fields,":")
end

-- <summary>Read a complete equipment fingerprint; cosmetic slots are excluded.</summary>
function G.ReadGear(unit,record)
    local gear={complete=true,statsComplete=true,temporary=false,parts={},stats={},fingerprint="",pvpCount=0,itemCount=0,pvpKnown=true,pvp=false}
    if (not record and type(GetInventoryItemLink)~="function")or type(GetItemInfo)~="function" then gear.complete=false; return gear end
    local mainLocation
    for slot=1,18 do
        if slot~=4 then
            local link=record and record.equipment[slot]or(not record and GetInventoryItemLink(unit,slot))
            if link then
                local name,_,quality,level,_,_,_,_,location=GetItemInfo(link)
                if not name or not location then gear.complete=false end
                if level then gear.itemLevelTotal=(gear.itemLevelTotal or 0)+(quality==7 and 0 or level);gear.itemLevelCount=(gear.itemLevelCount or 0)+1 end
                if slot==16 then mainLocation=location end
                local id=tonumber(string.match(link,"item:(%d+)"))
                if id==10725 then gear.temporary=true end -- Gnomish Battle Chicken.
                local itemString=string.match(link,"item:([^|]+)") or tostring(link)
                gear.parts[#gear.parts+1]=slot..":"..itemString
                gear.itemCount=gear.itemCount+1
                if type(GetItemStats)=="function" then
                    local ok,stats=pcall(GetItemStats,link)
                    if ok and type(stats)=="table" then
                        for key,value in pairs(stats) do gear.stats[key]=(gear.stats[key] or 0)+(tonumber(value) or 0) end
                    else gear.statsComplete=false end
                    local baseOK,baseStats=pcall(GetItemStats,baseItemLink(link))
                    if not baseOK or type(baseStats)~="table" then
                        gear.pvpKnown=false;gear.complete=false;gear.statsComplete=false
                    elseif (tonumber(baseStats.ITEM_MOD_RESILIENCE_RATING_SHORT) or 0)>0 then
                        gear.pvpCount=gear.pvpCount+1
                    end
                else gear.pvpKnown=false;gear.complete=false;gear.statsComplete=false end
            elseif slot==17 and mainLocation=="INVTYPE_2HWEAPON" then gear.parts[#gear.parts+1]="17:empty"
            else gear.complete=false end
        end
    end
    gear.pvp=gear.pvpKnown and gear.itemCount>0 and gear.pvpCount/gear.itemCount>G.pvpThreshold
    gear.fingerprint=table.concat(gear.parts,";")
    return gear
end

-- <summary>Reject clear role/gear mismatches; this does not claim to identify a named equipment set.</summary>
local function compatible(class,spec,gear)
    local stats=gear.stats or {}
    local strength=stats.ITEM_MOD_STRENGTH_SHORT or 0
    local agility=stats.ITEM_MOD_AGILITY_SHORT or 0
    local intellect=stats.ITEM_MOD_INTELLECT_SHORT or 0
    local spell=stats.ITEM_MOD_SPELL_POWER_SHORT or 0
    local defense=(stats.ITEM_MOD_DEFENSE_SKILL_RATING_SHORT or 0)+(stats.ITEM_MOD_BLOCK_RATING_SHORT or 0)
    if next(stats)==nil then return false end
    local caster=spec=="Holy" or spec=="Disc" or spec=="SH" or spec=="Resto" or spec=="Ele"
        or spec=="Boomy" or class=="MAGE" or class=="WARLOCK"
    if caster then return spell>0 and intellect>strength+agility end
    if spec=="Prot" then return defense>0 and strength+agility>intellect end
    return strength+agility>intellect
end

-- <summary>Cancel all observations so a delayed callback cannot cross a guild or purge boundary.</summary>
function G.Reset()
    for _,state in pairs(G.states) do
        if state.candidate then state.candidate.nativeSelf=nil end
        if state.handle then state.handle:Cancel() end
    end
    G.states={}
end

-- <summary>Return a visible pending reason without exposing unstable values as a saved profile.</summary>
function G.Status(key)
    local state=G.states[key]
    return state and state.reason or ""
end

-- <summary>Ask the original unit for another actual sample before committing a candidate.</summary>
local function schedule(key,state,delay)
    if state.handle then return end
    state.handle=U.After(delay or G.stableSeconds,function()
        state.handle=nil
        if G.states[key]~=state or state.guildKey~=GRM335.State.guildKey then return end
        if state.cached then P.ConsumeSharedRecord(key);return end
        if not UnitExists(state.unit) or tostring(UnitGUID(state.unit) or "")~=state.guid then
            state.reason="Waiting for a fresh observation"; return
        end
        P.CaptureUnit(state.unit,{manual=state.manual==true,refresh=true})
    end)
end

-- A complete archived rejection cannot improve with time alone. Fresh producer
-- events and explicit reads still re-enter the gate; uncertain/native input retries.
local function retryRejected(key,state,delay,deterministic)
    if state.cached and deterministic then
        if state.handle then state.handle:Cancel();state.handle=nil end
    else schedule(key,state,delay) end
end

-- Compare the same observed talents across native index and shared coordinate
-- signatures. Keep both persisted formats; only proven representation changes
-- may bypass the equipment-transition guard.
local function talentIdentity(class,spec,ranks,points)
    if type(class)~="string" or type(spec)~="string" or type(ranks)~="table" then return end
    local fields={}
    for tab=1,3 do
        if type(ranks[tab])~="table" then return end
        local total=0
        for coordinate,rank in pairs(ranks[tab]) do
            if type(coordinate)~="string" then return end
            local tier,column=coordinate:match("^(%d+):(%d+)$")
            tier,column=tonumber(tier),tonumber(column)
            if not tier or tier<1 or tier>11 or not column or column<1 or column>4
                or type(rank)~="number" or rank<0 or rank>5 or rank~=math.floor(rank) then return end
            total=total+rank
            if rank>0 then fields[#fields+1]=tab..":"..tier..":"..column..":"..rank end
        end
        if points and points[tab]~=total then return end
    end
    table.sort(fields)
    return class.."|"..spec.."|"..table.concat(fields,";")
end
local function savedSharedIdentity(class,spec,signature)
    if type(signature)~="string" or #signature>16384 or signature:sub(1,8)~="shared1:" then return end
    local ranks={{},{},{}}
    for part in signature:sub(9):gmatch("[^;]+") do
        local tab,tier,column,rank=part:match("^(%d+):(%d+):(%d+):(%d+)$")
        tab,tier,column,rank=tonumber(tab),tonumber(tier),tonumber(column),tonumber(rank)
        if not tab or not ranks[tab] or not tier or not column or not rank or rank<1 then return end
        local coordinate=tier..":"..column
        if ranks[tab][coordinate]~=nil then return end
        ranks[tab][coordinate]=rank
    end
    return talentIdentity(class,spec,ranks)
end

local function knownSignature(profile,field,specField,class,current,identity,shared,representationChange,previous)
    if not profile then return false end
    local signature=profile[field]
    if signature==current then return true end
    if representationChange and signature==previous then return true end
    return not shared and identity and profile.classFile==class
        and savedSharedIdentity(class,M.Normalize(class,profile[specField]),signature)==identity
end

-- Keep the native owner of a pending self sample when a lower-information
-- active-only cache repeats exactly the same input. Its timer must still read
-- both actual native builds before commit; no inactive data enters InspectData.
local function samePendingSelf(state,cached,class,active,identity,gear,score,average,patch,now)
    local candidate=state and state.candidate
    local proof=candidate and candidate.nativeSelf
    local I=ElvUI[1].InspectData
    if not cached or not proof or state.cached or state.unit~="player" or not state.handle or state.handle.cancelled
        or (state.reason~="Waiting for stable talents and gear" and state.reason~="Waiting for combat to end")
        or state.guildKey~=GRM335.State.guildKey or proof.generation~=GRM335.State.contextGeneration
        or proof.owner~=I or not I or proof.reader~=I.GetCharacter
        or now~=now or now==math.huge or now==-math.huge
        or now<(state.lastSampleAt or now) or now<candidate.since
        or cached.guid~=state.guid or not UnitExists("player") or UnitGUID("player")~=state.guid
        or not identity or proof.class~=class or proof.active~=active or proof.identity~=identity
        or not gear.complete or not gear.statsComplete or not gear.pvpKnown or gear.temporary or gear.pvp
        or proof.gear~=gear.fingerprint or proof.score~=score or proof.average~=average
        or proof.snapshot~=cached.snapshot or proof.gls~=patch[proof.valueField] or proof.meta~=patch[proof.metaField]
        or proof.profession1~=(patch.profession1 or "") or proof.profession2~=(patch.profession2 or "") then return false end
    return I==ElvUI[1].InspectData and proof.reader==I.GetCharacter
        and state.guildKey==GRM335.State.guildKey and proof.generation==GRM335.State.contextGeneration
end
local function nativeGSSnapshot(I,state,class,active,score)
    local record,status=I:GetCharacter("player")
    if not record or status~="U" or record.guid~=state.guid or record.class~=class or record.activeGroup~=active
        or not record.gearComplete or not record.talentsComplete then return end
    local metric=I:GetMetric("player","GearScore")
    if metric and metric.version==1 and metric.signature=="GearScoreLite-3x04" and metric.value==score
        and metric.snapshot==I:Fingerprint(record) then return metric.snapshot end
end
local function rememberNativeSelf(key,state,unit,cached,class,active,identity,gear,score,average,patch)
    local candidate=state.candidate
    candidate.nativeSelf=nil
    local I=ElvUI[1].InspectData
    if cached or unit~="player" or not identity or not I or type(I.GetCharacter)~="function"
        or not gear.statsComplete or not gear.pvpKnown then return end
    local valueField=active==2 and "offGearLensScore" or "gearLensScore"
    local metaField=active==2 and "offGearLensMeta" or "gearLensMeta"
    local value,meta=patch[valueField],patch[metaField]
    local snapshot=type(meta)=="string" and meta:match("^%d+;[%w_]+;%d+;(%d+);[01]$")
    local reader=I.GetCharacter
    local generation=GRM335.State.contextGeneration
    if not snapshot and value==0 and meta=="" then
        -- GLS is optional. Only this degraded path needs a second read-only GS
        -- input check; it never calculates scores or schedules an inspect.
        local ok,result=pcall(nativeGSSnapshot,I,state,class,active,score)
        if ok then snapshot=result end
    end
    if G.states[key]~=state or state.guildKey~=GRM335.State.guildKey or generation~=GRM335.State.contextGeneration then return false end
    if type(value)~="number" or value<0 or not snapshot or ElvUI[1].InspectData~=I or I.GetCharacter~=reader then return end
    candidate.nativeSelf={owner=I,reader=reader,generation=GRM335.State.contextGeneration,
        class=class,active=active,identity=identity,gear=gear.fingerprint,score=score,average=average,snapshot=snapshot,
        valueField=valueField,metaField=metaField,gls=value,meta=meta,
        profession1=patch.profession1 or "",profession2=patch.profession2 or ""}
end

-- <summary>Coalesce real observations while keeping spec-to-GearScore association intact.</summary>
function G.Observe(key,unit,class,builds,gear,score,average,patch,source,options)
    if not S.IsLiveGuild() then return nil,"Guild context changed" end
    local now=GetTime()
    local profile=P.GetProfile(key)
    local cached=options and options.cached
    local observedGUID=cached and cached.guid or tostring(UnitGUID(unit)or "")
    local state=G.states[key]
    local active=builds and builds.active or 0
    local sample=builds and builds.samples and builds.samples[active]
    local reliable=sample and builds.complete and sample.complete and sample.confidence=="high"
    local identity=reliable and talentIdentity(class,sample.spec,sample.ranks,sample.points) or nil
    if reliable and type(sample.points)=="table" and samePendingSelf(state,cached,class,active,identity,gear,score,average,patch,now) then
        if G.states[key]==state then return profile,state.reason end
        return profile,"Waiting for a fresh observation"
    end
    if G.states[key]~=state then return profile,"Waiting for a fresh observation" end
    if not state then
        state={guildKey=GRM335.State.guildKey,unit=unit,guid=observedGUID,
            lastActive=profile and profile.activeTalentGroup, lastGear=profile and
                (profile.activeTalentGroup==2 and profile.offGearFingerprint or profile.gearFingerprint)}
        G.states[key]=state
    end
    state.unit,state.guid,state.cached=unit,observedGUID,cached
    state.manual=(options and options.manual==true) or state.manual
    state.lastSampleAt=now
    if not reliable then
        state.candidate=nil;state.reason="Waiting for reliable talents";P.CancelAutomaticWrite(key)
        schedule(key,state);return profile,state.reason
    end
    local slot=active==2 and "offGearFingerprint" or "gearFingerprint"
    local specSlot=active==2 and "offSpec" or "spec"
    local talentSlot=active==2 and "offTalentFingerprint" or "talentFingerprint"
    local previousSignature=state.lastSignature or (profile and profile[talentSlot])
    local previousIdentity,previousShared=state.lastTalentIdentity,state.lastSharedTalents
    if not previousIdentity and profile and profile.classFile==class then
        previousIdentity=savedSharedIdentity(class,M.Normalize(class,profile[specSlot]),previousSignature)
        if previousIdentity then previousShared=true end
    end
    local shared=builds.shared==true
    local representationChange=identity and previousIdentity==identity and previousShared~=nil
        and previousShared~=shared and state.lastActive==active
    if representationChange and state.confirmedSignature==previousSignature and state.confirmedGear==gear.fingerprint then
        state.confirmedSignature=sample.signature
    end
    state.lastTalentIdentity,state.lastSharedTalents=identity,shared
    -- One-time representation upgrade: shared coordinates replace legacy native talent indices.
    -- A real active-slot/spec transition still requires its normal equipment transition.
    local signatureUpgrade=builds.shared and previousSignature and previousSignature:sub(1,8)~="shared1:"
        and state.lastActive==active and profile and M.Normalize(class,profile[specSlot])==sample.spec
    local switched=state.lastActive and (state.lastActive~=active or
        (previousSignature and previousSignature~=sample.signature and not signatureUpgrade and not representationChange))
    if cached then state.transition=nil
    elseif switched then state.transition=state.transition or {fromGear=state.lastGear} end
    state.lastActive,state.lastSignature=active,sample.signature
    if not gear.complete or gear.temporary or((tonumber(score)or 0)<=0 and not cached)then
        state.candidate=nil;state.reason=gear.temporary and "Temporary trinket equipped" or "Waiting for complete gear data"
        P.CancelAutomaticWrite(key)
        state.lastGear=gear.fingerprint; schedule(key,state);return profile,state.reason
    end
    if gear.pvp then
        state.candidate=nil;state.stableDigest=nil;state.confirmedGear=nil;state.confirmedSignature=nil
        state.reason="PvP gear skipped ("..gear.pvpCount.."/"..gear.itemCount.."); keeping the last PvE profile"
        P.CancelAutomaticWrite(key);state.lastGear=gear.fingerprint
        retryRejected(key,state,30,gear.pvpKnown==true);return profile,state.reason
    end
    local known=profile and profile[slot]==gear.fingerprint and knownSignature(profile,talentSlot,specSlot,class,sample.signature,identity,shared,representationChange,previousSignature)
        and M.Normalize(class,profile[specSlot])==sample.spec
    if not known and profile then
        local otherGear=active==2 and "gearFingerprint" or "offGearFingerprint"
        local otherTalent=active==2 and "talentFingerprint" or "offTalentFingerprint"
        local otherSpec=active==2 and "spec" or "offSpec"
        known=profile[otherGear]==gear.fingerprint and knownSignature(profile,otherTalent,otherSpec,class,sample.signature,identity,shared,representationChange,previousSignature)
            and M.Normalize(class,profile[otherSpec])==sample.spec
    end
    local confirmed=state.confirmedSignature==sample.signature and state.confirmedGear==gear.fingerprint
    if not known and not confirmed then
        if (state.transition and gear.fingerprint==state.transition.fromGear) or not compatible(class,sample.spec,gear) then
            state.candidate=nil;state.reason="Waiting for gear matching the new talent build"
            P.CancelAutomaticWrite(key)
            retryRejected(key,state,nil,gear.statsComplete==true and next(gear.stats or {})~=nil)
            return profile,state.reason
        end
    end
    state.lastGear=gear.fingerprint
    local signatures={}
    for group=1,builds.count do signatures[#signatures+1]=builds.samples[group].signature end
    local digest=gear.fingerprint.."|"..active.."|"..table.concat(signatures,"/").."|"..P.FormatGearScore(score)
        .."|"..tostring(patch.profession1 or "").."|"..tostring(patch.profession2 or "")
    if not state.candidate or state.candidate.digest~=digest then
        state.candidate={digest=digest,since=now,samples=1};state.reason="Waiting for stable talents and gear"
        if rememberNativeSelf(key,state,unit,cached,class,active,identity,gear,score,average,patch)==false then
            if G.states[key]==state then state.candidate=nil;state.reason="Waiting for a fresh observation";P.CancelAutomaticWrite(key);schedule(key,state)end
            return profile,"Waiting for a fresh observation"
        end
        if state.handle then state.handle:Cancel();state.handle=nil end
        P.CancelAutomaticWrite(key)
        schedule(key,state);return profile,state.reason
    end
    if rememberNativeSelf(key,state,unit,cached,class,active,identity,gear,score,average,patch)==false then
        if G.states[key]==state then state.candidate=nil;state.reason="Waiting for a fresh observation";P.CancelAutomaticWrite(key);schedule(key,state)end
        return profile,"Waiting for a fresh observation"
    end
    state.candidate.samples=state.candidate.samples+1
    if now-state.candidate.since<G.stableSeconds or InCombatLockdown() then
        state.reason=InCombatLockdown() and "Waiting for combat to end" or "Waiting for stable talents and gear"
        schedule(key,state,math.max(2,G.stableSeconds-(now-state.candidate.since)));return profile,state.reason
    end
    state.candidate.nativeSelf=nil
    local scoreField=active==2 and "offGearScore" or "gearScore"
    patch[scoreField.."Evidence"]=P.MakeScoreEvidence(class,sample.spec,gear.fingerprint,sample.signature,
        patch[scoreField] or (profile and profile[scoreField]),
        patch[scoreField.."DetectedAt"] or (profile and profile[scoreField.."DetectedAt"]))
    local committed,changed=P.CommitObservation(key,patch,source,cached~=nil)
    if committed then
        committed[slot]=gear.fingerprint;committed[talentSlot]=sample.signature
        state.transition=nil;state.reason="";state.stableDigest=digest
        state.manual=nil
        if state.handle then state.handle:Cancel();state.handle=nil end
        if not state.validating and S.GetSettings().profileAutoUpdatePublicNote then P.ScheduleAutomaticNote(key) end
    end
    return committed,changed and "Stable profile captured" or "unchanged"
end

-- <summary>Revalidate the actual equipment and fresh unit identity immediately before an auto write.</summary>
function G.ValidateForWrite(key)
    local state=G.states[key]
    if not state or not state.stableDigest or state.reason~="" or state.guildKey~=GRM335.State.guildKey then return false end
    if state.cached then
        state.validating=true
        local ok,accepted=pcall(P.ConsumeSharedRecord,key)
        state.validating=nil
        if not ok then error(accepted)end
        return accepted==true and G.states[key]==state and state.reason==""
    end
    if not UnitExists(state.unit) or tostring(UnitGUID(state.unit) or "")~=state.guid then
        state.reason="Waiting for a fresh observation";return false
    end
    if state.unit=="player" then
        state.validating=true;local captured=P.CaptureUnit("player",{refresh=true});state.validating=nil
        return captured~=nil and G.states[key]==state and state.reason==""
    end
    local I=ElvUI[1].InspectData
    if I and I.captureEvidenceVersion==1 and not P.IsNativeCaptureVerified(I:GetCharacter(state.unit)) then
        state.reason="Waiting for a fresh observation";return false
    end
    local gear=G.ReadGear(state.unit)
    if not gear.complete or gear.temporary or gear.pvp or gear.fingerprint~=state.lastGear or GetTime()-(state.lastSampleAt or 0)>8 then
        state.reason="Waiting for a fresh inspect before writing"
        P.CaptureUnit(state.unit,{refresh=true});schedule(key,state);return false
    end
    return true
end

-- <summary>Explicitly acknowledge a genuinely shared or unusual equipped set after inspecting it.</summary>
function G.ConfirmPlayerGear()
    local key=GRM335.Roster.ResolveCharacterKey(UnitName("player"))
    local class=select(2,UnitClass("player"))
    local builds=M.ReadBuilds(class,false)
    local sample=builds.samples[builds.active]
    local gear=G.ReadGear("player")
    if not key or not sample or sample.confidence~="high" or not gear.complete or gear.temporary then
        return false,"Complete equipment and reliable talents are required"
    end
    if gear.pvp then return false,"PvP gear is skipped; equip PvE gear before confirming" end
    P.CaptureUnit("player",{manual=true,refresh=true})
    local state=G.states[key]
    if not state then return false,"No managed player observation" end
    state.confirmedSignature,state.confirmedGear=sample.signature,gear.fingerprint
    P.CaptureUnit("player",{manual=true,refresh=true})
    return true,"Equipment confirmed; the stability gate still applies"
end
