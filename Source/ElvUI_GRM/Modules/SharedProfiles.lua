-- Consume this client's archived native observations; peer reports remain read-only.
if not GRM335 or not GRM335.Enabled then return end
local G,E=GRM335,ElvUI[1]
local P,S,U,M=G.Profile,G.Store,G.Util,G.SpecModel
G.Modules.SharedProfiles=true

local function read(key)
    if not S.IsLiveGuild()or not S.GetSettings().profileCaptureEnabled or(G.Permissions and not G.Permissions.ready)then return end
    local row=G.Roster.GetRecord(key)
    local guild=S.GetGuild()
    if not row or row.status~="member"or U.NormalizeRealm(row.realm)~=U.NormalizeRealm(guild.realm)then return end
    local I=E.InspectData
    if not I or not I.GetCharacter or not I.GetMetric then return end
    local r,state=I:GetCharacter(row.name)
    if not r or(state~="C"and state~="U")or not r.guid or r.class~=row.classFile
        or U.NormalizeName(r.name)~=U.NormalizeName(row.name)or not r.gearComplete
        or type(r.stamp)~="number"or r.stamp<=0 or r.stamp>U.Now()then return end
    local snapshot=I:Fingerprint(r)
    local gs=I:GetMetric(r.guid,"GearScore")
    if gs and(gs.snapshot~=snapshot or gs.version~=1 or gs.signature~="GearScoreLite-3x04"or gs.value<=0)then gs=nil end
    local gls=I:GetMetric(r.guid,"GearLensScore")
    if gls and(gls.snapshot~=snapshot or gls.value<=0)then gls=nil end
    if not gs and not gls then return end
    return r,gs,gls,snapshot
end

function P.ConsumeSharedRecord(key,expectedUnit)
    key=G.Roster.ResolveCharacterKey(key)or key
    local r,gs,gls,snapshot=read(key)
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
    local I=E.InspectData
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
    local gear=G.ObservationGate.ReadGear(nil,r)
    local average=(gear.itemLevelCount or 0)>0 and math.floor(gear.itemLevelTotal/gear.itemLevelCount)or 0
    if average>0 then patch[group==2 and"offAverageItemLevel"or"averageItemLevel"]=average end
    local result,reason=G.ObservationGate.Observe(key,nil,r.class,builds,gear,gs and gs.value or 0,average,patch,"InspectData cache",{cached={guid=r.guid,snapshot=snapshot}})
    return true,reason,result
end

function P.ConsumeSharedGUID(guid)
    local I=E.InspectData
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
