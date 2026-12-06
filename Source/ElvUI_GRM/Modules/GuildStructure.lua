--[[
<summary>Guild structure policy and safe Main-rank -> Alt-rank reconciliation.
The shared mapping lives in the synchronized Permissions V6 policy. Rank enforcement is a local executor
setting so multiple officers do not race the same Blizzard promote/demote operation.</summary>
]]
if not GRM335 or not GRM335.Enabled then return end
local U,S,R,P = GRM335.Util,GRM335.Store,GRM335.Roster,GRM335.Permissions
local G = { queue={}, queueHead=1, queueTail=0, running=false, waiting=false, metrics={planned=0,steps=0,failed=0,skipped=0} }
GRM335.GuildStructure=G
GRM335.Modules.GuildStructure=true

local function truthy(value) return value==true or value==1 end
local function currentPolicy() return P and P.Policy and P.Policy() or nil end

-- <summary>Return the configured target Alt rank for one Main rank, or nil when that rank is not Main-eligible.</summary>
function G.GetAltRankForMainRank(mainRankIndex)
    local policy=currentPolicy()
    if not policy or type(policy.rankMappings)~="table" then return nil end
    local value=policy.rankMappings[tostring(tonumber(mainRankIndex) or -1)]
    if type(value)~="number" then return nil end
    return value
end

function G.IsMainRankEligible(rankIndex)
    return G.GetAltRankForMainRank(rankIndex)~=nil
end

-- <summary>External mains remain supported but are outside native guild-rank automation.</summary>
function G.IsMainEligible(character)
    local key=R.ResolveCharacterKey(character) or character
    local record=key and R.GetRecord(key) or nil
    if not record then return false,"Main character is not known" end
    if record.status=="external" then return true,nil end
    if record.status~="member" then return false,"Main character is not an active guild member" end
    local target=G.GetAltRankForMainRank(record.rankIndex)
    if target==nil then
        return false,"Rank '"..tostring(record.rankName or R.GetRankName(record.rankIndex)).."' is not configured as Main-eligible"
    end
    return true,nil,target
end

function G.ValidateTargetPerson(personId)
    if not personId then return false,"Target person is missing" end
    local mainKey=S.GetMainKey(personId)
    if not mainKey then return false,"Target person has no Main" end
    return G.IsMainEligible(mainKey)
end

function G.GetDesiredAltRank(character)
    local key=R.ResolveCharacterKey(character) or character
    local personId=key and S.GetPersonIdForCharacter(key) or nil
    if not personId then return nil,"Character is not linked" end
    local mainKey=S.GetMainKey(personId)
    if not mainKey or mainKey==key then return nil,"Character is the Main" end
    local main=R.GetRecord(mainKey)
    local alt=R.GetRecord(key)
    if not alt or alt.status~="member" then return nil,"Alt is not a current guild member" end
    if not main or main.status~="member" then return nil,"Main has no native guild rank" end
    local target=G.GetAltRankForMainRank(main.rankIndex)
    if target==nil then return nil,"Main rank is not configured" end
    return target,nil,main
end

-- <summary>Return whether this local executor may enforce the shared alt-rank policy.</summary>
function G.IsAutomationEnabled()
    local guild=S.GetGuild()
    return guild and not guild.localRankAutomationPaused and GRM335CharDB and GRM335CharDB.rankAutomationEnabled==true
end

-- <summary>Fail closed when the original client does not grant the required native rank permission.</summary>
local function nativePermission(api)
    if type(api)~="function" then return false end
    local ok,value=pcall(api);return ok and truthy(value)
end

-- <summary>Validate the common native rank execution boundary.</summary>
function G.CanExecuteRanks()
    if not S.GuildWritesEnabled() then return false, "Guild writes are disabled in ElvUI > GuildRosterManager > Note management" end
    if not S.IsLiveGuild() then return false,"Guild context changed" end
    if not P.IsEditor() then return false,"Editor permission required" end
    if type(GuildPromote)~="function" or type(GuildDemote)~="function" then return false,"Guild rank APIs unavailable" end
    if not nativePermission(CanGuildPromote) and not nativePermission(CanGuildDemote) then return false,"Native rank permission unavailable" end
    return true
end

-- <summary>Validate identity and read the actual server rank, never an assumed successful rank step.</summary>
local function nativeRank(record)
    local index=record and tonumber(record.rosterIndex)
    if not index or type(GetGuildRosterInfo)~="function" then return nil end
    local name,_,rank=GetGuildRosterInfo(index)
    if U.NormalizeName(name)~=U.NormalizeName(record.name) then return nil end
    return tonumber(rank)
end

-- <summary>Exclude self, guild leadership transfer and ranks at or above the executor's authority.</summary>
function G.CanTargetRank(character,desired)
    local allowed,err=G.CanExecuteRanks();if not allowed then return false,err end
    local record=R.GetRecord(character)
    desired=tonumber(desired)
    local maximum=-1;for _,rank in ipairs(R.GetRankChoices()) do maximum=math.max(maximum,rank.index) end
    if not desired or desired%1~=0 or desired<1 or desired>maximum then return false,"Invalid target rank; Guild Master transfer is excluded" end
    if not record or record.status~="member" then return false,"Current guild character required" end
    if U.NormalizeName(record.name)==U.NormalizeName(U.PlayerName()) then return false,"Cannot change your own rank" end
    local before=nativeRank(record)
    local _,_,ownRank=GetGuildInfo("player");ownRank=tonumber(ownRank)
    if not before or not ownRank or before==0 or (ownRank>0 and (before<=ownRank or desired<=ownRank)) then
        return false,"Target is outside your native rank authority"
    end
    if before~=desired and not nativePermission(before>desired and CanGuildPromote or CanGuildDemote) then
        return false,"Native permission for this rank direction is unavailable"
    end
    return true,nil,before
end

-- <summary>Bind a manual exception to the current main, mapping and complete rank structure.</summary>
local function mappingIdentity(character)
    local target,_,main=G.GetDesiredAltRank(character)
    if target==nil or not main then return nil end
    return P.RankSignature().."|"..tostring(main.key).."|"..tostring(main.rankIndex).."|"..tostring(target)
end

-- <summary>Expire local manual rank exceptions when the relevant guild mapping changes.</summary>
function G.HasManualOverride(character)
    local guild=S.GetGuild();local key=R.ResolveCharacterKey(character) or character
    local saved=guild and guild.manualRankOverridesV1 and guild.manualRankOverridesV1[key]
    if not saved then return false end
    if saved.mapping~=mappingIdentity(key) then guild.manualRankOverridesV1[key]=nil;return false end
    return true
end

-- <summary>Remove a deliberate local rank exception and resume normal alt-rank policy.</summary>
function G.ClearManualOverride(character)
    if not S.IsLiveGuild() or not P.IsEditor() then return false,"Editor permission required" end
    local guild=S.GetGuild();local key=R.ResolveCharacterKey(character) or character
    if guild.manualRankOverridesV1 then guild.manualRankOverridesV1[key]=nil end
    G.ScheduleReconcile(0.2,"manual-exception-cleared");GRM335.Emit("GUILD_STRUCTURE_CHANGED")
    return true
end

-- <summary>Build a deterministic automatic plan, honoring explicit local exceptions.</summary>
function G.BuildPlan()
    local result={};local guild=S.GetGuild();if not guild then return result end
    for key,record in pairs(guild.roster or {}) do
        local target,_,main=G.GetDesiredAltRank(key)
        if target~=nil and record.status=="member" and record.rankIndex~=target and not G.HasManualOverride(key)
            and G.CanTargetRank(key,target) then
            result[#result+1]={characterKey=key,name=record.name,current=record.rankIndex,desired=target,
                mainKey=main.key,mainName=main.name,mainRank=main.rankIndex}
        end
    end
    table.sort(result,function(a,b) return U.NormalizeName(a.name)<U.NormalizeName(b.name) end)
    return result
end

-- <summary>Clear volatile queue state without retaining a callback across guild boundaries.</summary>
local function clearQueue()
    if G.handle then G.handle:Cancel();G.handle=nil end
    G.queue={};G.queueHead=1;G.queueTail=0;G.running=false;G.waiting=false;G.current=nil
end

-- <summary>Cancel execution and notify the owner of each explicitly requested operation.</summary>
function G.Cancel(reason)
    local jobs=G.queue;clearQueue()
    if reason then G.lastStatus=tostring(reason) end
    for _,job in pairs(jobs) do if job.callback then job.callback(false,reason or "Rank execution cancelled") end end
    GRM335.Emit("GUILD_STRUCTURE_CHANGED")
end

local process,checkAcknowledgement
-- <summary>Schedule one guild-bound execution or acknowledgement poll.</summary>
local function scheduleProcess(delay)
    if G.handle then return end
    local generation,key=GRM335.State.contextGeneration,GRM335.State.guildKey
    G.handle=U.After(delay or 0.15,function()
        G.handle=nil
        if generation~=GRM335.State.contextGeneration or key~=GRM335.State.guildKey then G.Cancel("Guild context changed");return end
        if G.waiting then checkAcknowledgement() else process() end
    end)
end

-- <summary>Complete one job before allowing its callback to start another explicit action.</summary>
local function finishJob(job,success,reason)
    if success and job.manualMapping and job.manualMapping==mappingIdentity(job.characterKey) then
        local guild=S.GetGuild();guild.manualRankOverridesV1=guild.manualRankOverridesV1 or {}
        guild.manualRankOverridesV1[job.characterKey]={desired=job.desired,mapping=job.manualMapping,at=U.Now()}
    end
    G.queue[G.queueHead]=nil;G.queueHead=G.queueHead+1;G.waiting=false;G.current=nil
    G.lastStatus=reason
    if not success then G.metrics.failed=G.metrics.failed+1 end
    if G.queueHead>G.queueTail then clearQueue() else scheduleProcess() end
    S.AddLocalAudit("guild.rank",job.characterKey,reason)
    GRM335.Emit("GUILD_STRUCTURE_CHANGED")
    R.RequestScan(0.05)
    if job.callback then job.callback(success,reason) end
end

-- <summary>Advance only after exactly the requested native rank step is visible.</summary>
checkAcknowledgement=function()
    local job=G.current;if not G.running or not job then return end
    local allowed,err=G.CanTargetRank(job.characterKey,job.desired)
    if not allowed then G.Cancel(err);return end
    if job.rankSignature~=P.RankSignature() then G.Cancel("Guild rank structure changed");return end
    local actual=nativeRank(R.GetRecord(job.characterKey))
    if actual==job.expectedRank then
        G.waiting=false;G.current=nil;scheduleProcess(0.2)
    elseif actual~=job.beforeRank then G.Cancel("Rank changed unexpectedly; review the new server rank")
    elseif GetTime()-job.sentAt>=8 then G.Cancel("Rank step was not acknowledged; no further step was sent")
    else R.RequestScan(0.05);scheduleProcess(0.75) end
end

-- <summary>Execute one bounded native rank operation after fresh identity, permission and policy checks.</summary>
process=function()
    if not G.running or G.waiting then return end
    local job=G.queue[G.queueHead];if not job then clearQueue();return end
    if not S.IsLiveGuild() or job.guildKey~=GRM335.State.guildKey or job.generation~=GRM335.State.contextGeneration then G.Cancel("Guild context changed");return end
    if InCombatLockdown and InCombatLockdown() then G.lastStatus="Rank change waiting for combat to end";scheduleProcess(1);return end
    if job.mode=="automatic" then
        if not G.IsAutomationEnabled() or G.HasManualOverride(job.characterKey) then G.Cancel("Automatic rank enforcement paused");return end
        local desired=G.GetDesiredAltRank(job.characterKey)
        if desired~=job.desired then G.Cancel("Alt-rank policy changed; rebuild the plan");return end
    end
    if job.validate then local valid,why=job.validate();if not valid then G.Cancel(why or "Rank rule no longer matches");return end end
    local allowed,err,before=G.CanTargetRank(job.characterKey,job.desired)
    if not allowed then G.Cancel(err);return end
    if job.rankSignature~=P.RankSignature() then G.Cancel("Guild rank structure changed");return end
    if before==job.desired then finishJob(job,true,"Reached target rank "..R.GetRankName(job.desired));return end
    if job.steps>=#R.GetRankChoices() then G.Cancel("Rank step limit reached");return end
    local record=R.GetRecord(job.characterKey);local promote=before>job.desired
    job.beforeRank=before;job.expectedRank=before+(promote and -1 or 1);job.sentAt=GetTime()
    local ok,writeError=pcall(promote and GuildPromote or GuildDemote,record.name)
    if not ok then G.Cancel("Rank change failed: "..tostring(writeError));return end
    job.steps=job.steps+1;G.metrics.steps=G.metrics.steps+1;G.waiting=true;G.current=job
    G.lastStatus=record.name..": step "..job.steps..", waiting for "..R.GetRankName(job.expectedRank).." (target "..R.GetRankName(job.desired)..")"
    GRM335.Emit("GUILD_STRUCTURE_CHANGED");R.RequestScan(0.05);scheduleProcess(0.75)
end

-- <summary>Enqueue an immutable target and its native guild/rank context.</summary>
local function enqueue(character,desired,mode,callback,validate)
    G.queueTail=G.queueTail+1
    G.queue[G.queueTail]={characterKey=R.ResolveCharacterKey(character) or character,desired=desired,mode=mode,steps=0,
        guildKey=GRM335.State.guildKey,generation=GRM335.State.contextGeneration,rankSignature=P.RankSignature(),callback=callback,validate=validate}
    G.metrics.planned=G.metrics.planned+1;G.running=true;scheduleProcess(0.05)
    return G.queue[G.queueTail]
end

-- <summary>Execute an explicit dropdown/rule request independently of the automatic-alt toggle.</summary>
function G.QueueRank(character,desired,callback,validate)
    if G.running then return false,"A rank operation is already running; wait or cancel it" end
    local allowed,err=G.CanTargetRank(character,desired);if not allowed then return false,err end
    local key=R.ResolveCharacterKey(character) or character;desired=tonumber(desired)
    local configured=G.GetDesiredAltRank(key);local identity=mappingIdentity(key)
    local job=enqueue(key,desired,"explicit",callback,validate)
    if configured and configured~=desired and identity then job.manualMapping=identity end
    return true,"Rank target queued: "..R.GetRankName(desired)
end

-- <summary>Start automatic alt reconciliation without interrupting explicit rank actions.</summary>
function G.Reconcile(reason)
    if G.running then return 0,"Rank execution is busy" end
    if not G.IsAutomationEnabled() then return 0,"Automatic rank enforcement is disabled" end
    local allowed,err=G.CanExecuteRanks();if not allowed then return 0,err end
    local plan=G.BuildPlan()
    for _,item in ipairs(plan) do enqueue(item.characterKey,item.desired,"automatic") end
    G.lastStatus=#plan==0 and "All linked alt ranks match the mapping or a local exception" or "Reconciling "..#plan.." alt rank(s)"
    GRM335.Emit("GUILD_STRUCTURE_CHANGED");return #plan
end

-- <summary>Coalesce automatic policy changes while preserving explicit operations.</summary>
function G.ScheduleReconcile(delay,reason)
    if not G.IsAutomationEnabled() or not P.IsEditor() then return end
    if G.reconcileHandle then G.reconcileHandle:Cancel() end
    G.reconcileHandle=U.After(delay or 0.8,function() G.reconcileHandle=nil;if not G.running then G.Reconcile(reason) end end)
end

-- <summary>Use roster events only as opportunities to verify a native acknowledgement.</summary>
function G.OnRosterUpdated()
    if G.waiting then checkAcknowledgement()
    elseif not G.running and G.IsAutomationEnabled() then G.ScheduleReconcile(1.2,"roster-updated") end
end

-- <summary>Enable the local automatic executor without changing explicit dropdown requests.</summary>
function G.SetAutomationEnabled(value)
    GRM335CharDB=GRM335CharDB or {};GRM335CharDB.rankAutomationEnabled=value==true
    if value and S.GetGuild() then S.GetGuild().localRankAutomationPaused=nil end
    if value then G.ScheduleReconcile(0.2,"automation-enabled")
    elseif G.running and G.queue[G.queueHead] and G.queue[G.queueHead].mode=="automatic" then G.Cancel("Automatic rank enforcement disabled") end
    GRM335.Emit("GUILD_STRUCTURE_CHANGED");return true
end

-- <summary>Return rank execution progress and the current policy plan.</summary>
function G.GetStatus()
    return {enabled=G.IsAutomationEnabled(),pending=#G.BuildPlan(),running=G.running,waiting=G.waiting,status=G.lastStatus or "Idle",metrics=U.DeepCopy(G.metrics)}
end

-- <summary>Install local rank execution listeners once.</summary>
function G.Initialize()
    if G.initialized then return end
    G.initialized=true;GRM335CharDB=GRM335CharDB or {}
    if GRM335CharDB.rankAutomationEnabled==nil then GRM335CharDB.rankAutomationEnabled=false end
    GRM335.On("ROSTER_UPDATED",G.OnRosterUpdated)
end
