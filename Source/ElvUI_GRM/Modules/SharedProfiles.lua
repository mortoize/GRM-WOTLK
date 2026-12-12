-- Consume this client's archived native observations; peer reports remain read-only.
if not GRM335 or not GRM335.Enabled then return end
local G,E=GRM335,ElvUI[1]
local P,S,U,M=G.Profile,G.Store,G.Util,G.SpecModel
G.Modules.SharedProfiles=true

local requestInput,nativeConsume
local function pack(...)return {n=select('#',...),...}end
local function eligible()
    return S.IsLiveGuild() and S.GetSettings().profileCaptureEnabled and not(G.Permissions and not G.Permissions.ready)
end
local function validRecord(r,state,row)
    local guild=S.GetGuild()
    return type(r)=="table" and P.IsNativeCaptureVerified(r) and (state=="C" or state=="U") and row and row.status=="member" and guild
        and U.NormalizeRealm(row.realm)==U.NormalizeRealm(guild.realm)
        and type(r.guid)=="string" and r.guid~="" and r.class==row.classFile
        and type(r.name)=="string" and U.NormalizeName(r.name)==U.NormalizeName(row.name) and r.gearComplete==true
        and type(r.stamp)=="number" and r.stamp==r.stamp and r.stamp>0 and r.stamp<=U.Now()
end
local function validGUIDRecord(r,state,guid)
    if type(r)~="table" or r.guid~=guid or type(r.name)~="string" then return false end
    local key=G.Roster.ResolveCharacterKey(r.name)
    return key and validRecord(r,state,G.Roster.GetRecord(key))
end
local function newContext(I)
    return {owner=I,guild=G.State.guildKey,generation=G.State.contextGeneration,
        revision=I.revision,professions=I.professionRevision,
        reader=I.observationBundleVersion==1 and type(I.GetObservation)=="function" and type(I.GetScores)=="function" and I.GetObservation or nil}
end
local function current(context)
    local I=context.owner
    return I==E.InspectData and context.guild==G.State.guildKey and context.generation==G.State.contextGeneration
        and context.revision==I.revision and context.professions==I.professionRevision
        and (not context.reader or(I.observationBundleVersion==1 and I.GetObservation==context.reader))
end
local function validMetric(metric,snapshot,stamp,legacy)
    if type(metric)~="table" or metric.snapshot~=snapshot or type(metric.value)~="number" or metric.value<=0
        or metric.value>100000000 or metric.value~=math.floor(metric.value) or type(metric.version)~="number"
        or metric.version<1 or metric.version>1000000 or metric.version~=math.floor(metric.version)
        or type(metric.profile)~="string" or #metric.profile>32 or not metric.profile:match("^[%w_]+$")
        or type(metric.stamp)~="number" or metric.stamp~=stamp or metric.stamp<=0 or metric.stamp>U.Now()
        or type(metric.signature)~="string" or metric.signature=="" or #metric.signature>160
        or metric.signature:find("[\t\r\n]") or(metric.partial~=nil and type(metric.partial)~="boolean") then return end
    if legacy and (metric.version~=1 or metric.signature~="GearScoreLite-3x04") then return end
    return metric
end

local function read(key)
    if not eligible() then return end
    local row=G.Roster.GetRecord(key)
    local guild=S.GetGuild()
    if not row or row.status~="member"or U.NormalizeRealm(row.realm)~=U.NormalizeRealm(guild.realm)then return end
    local I=E.InspectData
    if not I or type(I.GetCharacter)~="function" or type(I.GetMetric)~="function" or type(I.Fingerprint)~="function" then return end
    local context=requestInput
    local r,state,scores
    if context and not context.used and context.key==key and context.consumer==P.ConsumeSharedRecord and current(context) then
        context.used=true;r,state,scores=context.record,context.state,context.scores
    else
        context=newContext(I)
        if context.reader then r,state,scores=context.reader(I,row.name,validRecord,row)
        else r,state=I:GetCharacter(row.name) end
    end
    context.state=state
    if not current(context) or not validRecord(r,state,row) then return end
    local snapshot=I:Fingerprint(r)
    if type(snapshot)~="string" or snapshot=="" then return end
    local gs,gls
    if context.reader or type(I.GetScores)=="function"then
        if not context.reader then scores=I:GetScores(r.guid) end
        if type(scores)~="table"or scores.snapshot~=snapshot or scores.stamp~=r.stamp or scores.activeGroup~=r.activeGroup then return end
        gs,gls=scores.gearScore,scores.gearLensScore
    else
        gs=I:GetMetric(r.guid,"GearScore");gls=I:GetMetric(r.guid,"GearLensScore")
    end
    gs,gls=validMetric(gs,snapshot,r.stamp,true),validMetric(gls,snapshot,r.stamp,false)
    if not current(context) then return end
    if not gs and not gls then return end
    return r,gs,gls,snapshot,context
end

function P.ConsumeSharedRecord(key,expectedUnit)
    key=G.Roster.ResolveCharacterKey(key)or key
    local r,gs,gls,snapshot,context=read(key)
    if not r then return false,"Waiting for a saved native observation"end
    if expectedUnit and UnitGUID(expectedUnit)~=r.guid then return false,"Saved observation belongs to another unit"end
    local profile=P.GetProfile(key)
    local group=r.activeGroup
    if group~=1 and group~=2 then return false,"Waiting for a saved active build"end
    local spec=group==2 and"offSpec"or"spec"
    local score=group==2 and"offGearScore"or"gearScore"
    local seen=math.max(tonumber(profile and profile[spec.."DetectedAt"])or 0,tonumber(profile and profile[score.."DetectedAt"])or 0)
    if r.stamp<seen then
        local state=G.ObservationGate.states[key]
        if state and state.cached then state.reason="Keeping a newer profile observation";state.stableDigest=nil end
        return true,"Keeping a newer profile observation",profile
    end
    local builds=M.ReadSharedBuilds(r,profile)
    local sample=builds and builds.samples[group]
    if not sample or sample.confidence~="high"then return true,"Waiting for reliable saved talents",profile end
    local patch={classFile=r.class,activeTalentGroup=group,talentGroupCount=builds.count,
        capturedAt=math.max(tonumber(profile and profile.capturedAt)or 0,r.stamp),scoreDataVersion=1}
    if profile and(tonumber(profile.capturedAt)or 0)>r.stamp then patch.activeTalentGroup=profile.activeTalentGroup end
    patch[spec],patch[spec.."Index"],patch[spec.."DetectedAt"]=sample.spec,sample.index,r.stamp
    patch[score],patch[score.."DetectedAt"]=gs and gs.value or 0,r.stamp
    if group==2 then patch.offSource="InspectData cache";patch.offCapturedAt=r.stamp
    else patch.source="InspectData cache"end
    local value,meta=P.GearLensFieldPairs[1][group],P.GearLensFieldPairs[2][group]
    patch[value]=gls and gls.value or 0
    patch[meta]=gls and table.concat({gls.version,gls.profile,gls.stamp,gls.snapshot,gls.partial and 1 or 0},";")or""
    local I=context.owner
    if I.GetProfessions then
        local skills,source,at=I:GetProfessions(r.guid)
        local names={}
        for id in pairs(skills or{})do
            local name=G.GuildProfiles and G.GuildProfiles.ProfessionName(id)
            local first=P.ParseProfessionsFromNote("("..tostring(name or"")..")",r.class)
            if first~=""and #names<2 then names[#names+1]=first end
        end
        table.sort(names)
        for index,name in ipairs(names)do
            local field="profession"..index
            if tonumber(at)and at<=U.Now()and at>=(tonumber(profile and profile[field.."DetectedAt"])or 0)then
                patch[field]=name;patch[field.."DetectedAt"]=at
            end
        end
    end
    if not current(context) then return false,"Waiting for a saved native observation" end
    local gear=G.ObservationGate.ReadGear(nil,r)
    local average=(gear.itemLevelCount or 0)>0 and math.floor(gear.itemLevelTotal/gear.itemLevelCount)or 0
    if average>0 then patch[group==2 and"offAverageItemLevel"or"averageItemLevel"]=average end
    if not current(context) or not validRecord(r,context.state or r.state,G.Roster.GetRecord(key)) then
        return false,"Waiting for a saved native observation"
    end
    local result,reason=G.ObservationGate.Observe(key,nil,r.class,builds,gear,gs and gs.value or 0,average,patch,"InspectData cache",{cached={guid=r.guid,snapshot=snapshot}})
    return true,reason,result
end
nativeConsume=P.ConsumeSharedRecord

function P.ConsumeSharedGUID(guid)
    local I=E.InspectData
    if I and I.observationBundleVersion==1 and type(I.GetObservation)=="function" and type(I.GetScores)=="function" and P.ConsumeSharedRecord==nativeConsume and eligible() then
        local context=newContext(I)
        local r,state,scores=context.reader(I,guid,validGUIDRecord,guid)
        if not current(context) or not validGUIDRecord(r,state,guid) then return end
        local key=G.Roster.ResolveCharacterKey(r.name)
        if P.ConsumeSharedRecord~=nativeConsume then return P.ConsumeSharedRecord(key) end
        context.key,context.record,context.state,context.scores,context.consumer=key,r,state,scores,nativeConsume
        local previous=requestInput;requestInput=context
        local result=pack(pcall(P.ConsumeSharedRecord,key))
        requestInput=previous
        if not result[1] then error(result[2],0) end
        return unpack(result,2,result.n)
    end
    local r=I and I:GetCharacter(guid)
    local key=r and G.Roster.ResolveCharacterKey(r.name)
    if key then return P.ConsumeSharedRecord(key)end
end

function P.ScheduleSharedCacheReconcile(rosterChanged)
    if P.sharedCacheJob then if rosterChanged then P.sharedCacheJob.rerun=true end;return end
    local guild=S.GetGuild()
    if not guild or not S.IsLiveGuild()or not S.GetSettings().profileCaptureEnabled or(G.Permissions and not G.Permissions.ready)then return end
    local job={guildKey=G.State.guildKey,generation=G.State.contextGeneration,keys={},index=1}
    for key,row in pairs(guild.roster or{})do if row.status=="member"then job.keys[#job.keys+1]=key end end
    P.sharedCacheJob=job
    local function step()
        if P.sharedCacheJob~=job then return end
        if job.guildKey~=G.State.guildKey or job.generation~=G.State.contextGeneration then P.sharedCacheJob=nil;return end
        for _=1,8 do
            local key=job.keys[job.index]
            if not key then
                P.sharedCacheJob=nil;P.sharedCacheReconciledGuild=not job.errors and job.guildKey or nil
                if job.rerun then P.ScheduleSharedCacheReconcile()end
                return
            end
            job.index=job.index+1
            local ok,message=pcall(P.ConsumeSharedRecord,key)
            if not ok then
                job.errors=true
                if geterrorhandler then geterrorhandler()(message)elseif G.Error then G.Error(message)end
            end
        end
        job.handle=U.After(.05,step)
    end
    job.handle=U.After(.1,step)
end

G.On("ROSTER_UPDATED",function(_,changed)if changed or P.sharedCacheReconciledGuild~=G.State.guildKey then
    P.ScheduleSharedCacheReconcile(changed)
end end)
