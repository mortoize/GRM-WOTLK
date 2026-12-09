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
    local gear={complete=true,temporary=false,parts={},stats={},fingerprint="",pvpCount=0,itemCount=0,pvpKnown=true,pvp=false}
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
                    end
                    local baseOK,baseStats=pcall(GetItemStats,baseItemLink(link))
                    if not baseOK or type(baseStats)~="table" then
                        gear.pvpKnown=false;gear.complete=false
                    elseif (tonumber(baseStats.ITEM_MOD_RESILIENCE_RATING_SHORT) or 0)>0 then
                        gear.pvpCount=gear.pvpCount+1
                    end
                else gear.pvpKnown=false;gear.complete=false end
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
    for _,state in pairs(G.states) do if state.handle then state.handle:Cancel() end end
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

-- <summary>Coalesce real observations while keeping spec-to-GearScore association intact.</summary>
function G.Observe(key,unit,class,builds,gear,score,average,patch,source,options)
    if not S.IsLiveGuild() then return nil,"Guild context changed" end
    local now=GetTime()
    local profile=P.GetProfile(key)
    local cached=options and options.cached
    local observedGUID=cached and cached.guid or tostring(UnitGUID(unit)or "")
    local state=G.states[key]
    if not state then
        state={guildKey=GRM335.State.guildKey,unit=unit,guid=observedGUID,
            lastActive=profile and profile.activeTalentGroup, lastGear=profile and
                (profile.activeTalentGroup==2 and profile.offGearFingerprint or profile.gearFingerprint)}
        G.states[key]=state
    end
    state.unit,state.guid,state.cached=unit,observedGUID,cached
    state.manual=(options and options.manual==true) or state.manual
    state.lastSampleAt=now
    local active=builds and builds.active or 0
    local sample=builds and builds.samples and builds.samples[active]
    if not sample or not builds.complete or not sample.complete or sample.confidence~="high" then
        state.candidate=nil;state.reason="Waiting for reliable talents";P.CancelAutomaticWrite(key)
        schedule(key,state);return profile,state.reason
    end
    local slot=active==2 and "offGearFingerprint" or "gearFingerprint"
    local specSlot=active==2 and "offSpec" or "spec"
    local talentSlot=active==2 and "offTalentFingerprint" or "talentFingerprint"
    local previousSignature=state.lastSignature or (profile and profile[talentSlot])
    -- One-time representation upgrade: shared coordinates replace legacy native talent indices.
    -- A real active-slot/spec transition still requires its normal equipment transition.
    local signatureUpgrade=builds.shared and previousSignature and previousSignature:sub(1,8)~="shared1:"
        and state.lastActive==active and profile and M.Normalize(class,profile[specSlot])==sample.spec
    local switched=state.lastActive and (state.lastActive~=active or
        (previousSignature and previousSignature~=sample.signature and not signatureUpgrade))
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
        schedule(key,state,30);return profile,state.reason
    end
    local known=profile and profile[slot]==gear.fingerprint and profile[talentSlot]==sample.signature
        and M.Normalize(class,profile[specSlot])==sample.spec
    if not known and profile then
        local otherGear=active==2 and "gearFingerprint" or "offGearFingerprint"
        local otherTalent=active==2 and "talentFingerprint" or "offTalentFingerprint"
        local otherSpec=active==2 and "spec" or "offSpec"
        known=profile[otherGear]==gear.fingerprint and profile[otherTalent]==sample.signature
            and M.Normalize(class,profile[otherSpec])==sample.spec
    end
    local confirmed=state.confirmedSignature==sample.signature and state.confirmedGear==gear.fingerprint
    if not known and not confirmed then
        if (state.transition and gear.fingerprint==state.transition.fromGear) or not compatible(class,sample.spec,gear) then
            state.candidate=nil;state.reason="Waiting for gear matching the new talent build"
            P.CancelAutomaticWrite(key)
            schedule(key,state);return profile,state.reason
        end
    end
    state.lastGear=gear.fingerprint
    local signatures={}
    for group=1,builds.count do signatures[#signatures+1]=builds.samples[group].signature end
    local digest=gear.fingerprint.."|"..active.."|"..table.concat(signatures,"/").."|"..P.FormatGearScore(score)
        .."|"..tostring(patch.profession1 or "").."|"..tostring(patch.profession2 or "")
    if not state.candidate or state.candidate.digest~=digest then
        state.candidate={digest=digest,since=now,samples=1};state.reason="Waiting for stable talents and gear"
        if state.handle then state.handle:Cancel();state.handle=nil end
        P.CancelAutomaticWrite(key)
        schedule(key,state);return profile,state.reason
    end
    state.candidate.samples=state.candidate.samples+1
    if now-state.candidate.since<G.stableSeconds or InCombatLockdown() then
        state.reason=InCombatLockdown() and "Waiting for combat to end" or "Waiting for stable talents and gear"
        schedule(key,state,math.max(2,G.stableSeconds-(now-state.candidate.since)));return profile,state.reason
    end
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
