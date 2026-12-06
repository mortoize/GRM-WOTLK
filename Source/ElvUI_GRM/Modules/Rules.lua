-- <summary>Local, reviewable guild rules with explicit execution, conflict detection and native revalidation.</summary>
if not GRM335 or not GRM335.Enabled then return end
local U,S,R,P,G,M=GRM335.Util,GRM335.Store,GRM335.Roster,GRM335.Permissions,GRM335.GuildStructure,GRM335.Membership
local F={running=false}
GRM335.Rules=F
GRM335.Modules.Rules=true

-- <summary>Access guild-local rules; definitions and note filters are never synchronized to Readers.</summary>
local function storage()
    local guild=S.GetGuild();if not guild then return nil end
    guild.rulesV1=guild.rulesV1 or {version=1,revision=0,items={}}
    return guild.rulesV1
end

-- <summary>Return a stable copy of local rule definitions only to current Editors.</summary>
function F.List()
    if not P.IsEditor() then return {} end
    local stored=storage();local result={}
    for _,rule in pairs(stored and stored.items or {}) do result[#result+1]=U.DeepCopy(rule) end
    table.sort(result,function(a,b) if a.name~=b.name then return a.name<b.name end;return a.id<b.id end)
    return result
end

-- <summary>Save a validated rule with all conditions combined using AND.</summary>
function F.Save(rule)
    if not S.IsLiveGuild() or not P.IsEditor() then return false,"Editor permission required" end
    if F.running then return false,"Stop rule execution before changing definitions" end
    if type(rule)~="table" or U.Trim(rule.name)=="" then return false,"Rule name required" end
    local draft=U.DeepCopy(rule);draft.name=U.Trim(draft.name):sub(1,80)
    if draft.action~="promote" and draft.action~="demote" and draft.action~="kick" then return false,"Invalid rule action" end
    local ranks={};for _,rank in ipairs(R.GetRankChoices()) do ranks[rank.index]=true end
    if draft.sourceRank~=nil and not ranks[draft.sourceRank] then return false,"Invalid source rank" end
    if draft.action~="kick" and (not ranks[draft.targetRank] or draft.targetRank==0) then return false,"Choose a non-Guild-Master target rank" end
    for _,field in ipairs({"minDaysAtRank","minDaysInGuild","minOfflineDays"}) do
        local value=tonumber(draft[field]) or 0
        if value<0 or value>3650 or value%1~=0 then return false,"Day conditions must be whole numbers from 0 to 3650" end
        draft[field]=value
    end
    draft.levelMin=tonumber(draft.levelMin) or 1;draft.levelMax=tonumber(draft.levelMax) or 80
    if draft.levelMin<1 or draft.levelMax>80 or draft.levelMin>draft.levelMax or draft.levelMin%1~=0 or draft.levelMax%1~=0 then return false,"Invalid level range (1-80)" end
    if draft.characters~="main" and draft.characters~="alt" then draft.characters="all" end
    if draft.noteScope~="public" and draft.noteScope~="officer" and draft.noteScope~="raid" and draft.noteScope~="private" then draft.noteScope="none" end
    draft.noteMatch=U.Trim(draft.noteMatch):sub(1,120);draft.enabled=draft.enabled==true;draft.noteEmpty=draft.noteEmpty==true
    draft.personActivity=draft.personActivity~=false;draft.exceptions=type(draft.exceptions)=="table" and draft.exceptions or {}
    if draft.action=="kick" and draft.sourceRank==nil and draft.minDaysAtRank==0 and draft.minDaysInGuild==0 and draft.minOfflineDays==0
        and draft.levelMin==1 and draft.levelMax==80 and draft.noteScope=="none" and draft.characters=="all" then
        return false,"Kick rules need at least one limiting condition"
    end
    local stored=storage();draft.id=draft.id or U.GenerateId("RULE",draft.name);draft.rankSignature=P.RankSignature()
    stored.items[draft.id]=draft;stored.revision=stored.revision+1
    S.AddLocalAudit("rule.save",draft.id,"Saved local rule: "..draft.name);GRM335.Emit("RULES_CHANGED")
    return true,draft.id
end

-- <summary>Remove a local rule without leaving an in-flight execution bound to a stale definition.</summary>
function F.Delete(id)
    if not S.IsLiveGuild() or not P.IsEditor() or F.running then return false,"Current Editor permission and idle execution required" end
    local stored=storage();if not stored.items[id] then return false,"Rule not found" end
    stored.items[id]=nil;stored.revision=stored.revision+1;GRM335.Emit("RULES_CHANGED");return true
end

-- <summary>Create disabled examples using this guild's real rank indices rather than invented ranks.</summary>
function F.AddTemplates()
    local ranks=R.GetRankChoices();if #ranks<3 then return false,"At least three guild ranks required" end
    local lowest=ranks[#ranks].index;local member=ranks[#ranks-1].index
    for _,rule in ipairs({
        {name="Example: recruit to member",action="promote",sourceRank=lowest,targetRank=member,minDaysAtRank=14,characters="main"},
        {name="Example: inactive member demotion",action="demote",sourceRank=member,targetRank=lowest,minOfflineDays=30},
        {name="Example: inactive person removal",action="kick",sourceRank=lowest,minOfflineDays=90},
    }) do local ok,err=F.Save(rule);if not ok then return false,err end end
    return true,"Three disabled examples added; review actual rank choices before enabling"
end

-- <summary>Compute person inactivity conservatively: every current linked guild character must have known offline data.</summary>
local function inactiveSeconds(record,personActivity)
    if not personActivity then if record.online then return 0 end;return tonumber(record.lastOnlineSeconds) end
    local pid=S.GetPersonIdForCharacter(record.key);local keys=pid and S.GetCharactersForPerson(pid,false) or {record.key}
    local least,count=math.huge,0
    for _,key in ipairs(keys) do
        local row=R.GetRecord(key)
        if row and row.status=="member" then
            count=count+1;if row.online then return 0 end
            local seconds=tonumber(row.lastOnlineSeconds);if not seconds then return nil end
            least=math.min(least,seconds)
        end
    end
    return count>0 and least or nil
end

-- <summary>Read only locally permitted note fields for a rule's text condition.</summary>
local function noteValue(rule,record)
    if rule.noteScope=="public" then return record.publicNote or "" end
    if rule.noteScope=="officer" then
        local api=CanViewOfficerNote or CanEditOfficerNote
        if type(api)~="function" then return nil end
        local ok,allowed=pcall(api);if not ok or not (allowed==true or allowed==1) then return nil end
        return record.officerNote or ""
    end
    if rule.noteScope=="raid" or rule.noteScope=="private" then
        if not P.CanProtected() then return nil end
        return S.GetField(S.GetPerson(S.GetPersonIdForCharacter(record.key)),rule.noteScope=="raid" and "raidNote" or "note","") or ""
    end
    return ""
end

-- <summary>Evaluate one definition against a member without performing any action.</summary>
function F.Match(rule,record,ignoreSourceRank)
    if not rule.enabled then return false,"Disabled" end
    if rule.rankSignature~=P.RankSignature() then return false,"Rank structure changed; re-save this rule" end
    if not record or record.status~="member" then return false,"Not a current guild member" end
    if U.NormalizeName(record.name)==U.NormalizeName(U.PlayerName()) or record.rankIndex==0 then return false,"Self/Guild Master excluded" end
    if rule.exceptions[record.key] or rule.exceptions[U.NormalizeName(record.name)] then return false,"Explicit exception" end
    if not ignoreSourceRank and rule.sourceRank~=nil and record.rankIndex~=rule.sourceRank then return false,"Source rank differs" end
    if record.level<rule.levelMin or record.level>rule.levelMax then return false,"Level range differs" end
    local pid=S.GetPersonIdForCharacter(record.key);local main=pid and S.GetMainKey(pid)
    if rule.characters=="main" and main~=record.key or rule.characters=="alt" and (not main or main==record.key) then return false,"Main/alt filter differs" end
    local dates=M.Get(record.key);local now=U.Now()
    for _,condition in ipairs({{"minDaysAtRank","rankSince","Time at rank"},{"minDaysInGuild","joinedAt","Time in guild"}}) do
        local days=rule[condition[1]] or 0
        if days>0 then
            local at=dates[condition[2]]
            if not at then return false,condition[3].." is unknown" end
            if now-at<days*86400 then return false,condition[3].." condition not met" end
        end
    end
    if rule.minOfflineDays>0 then
        local seconds=inactiveSeconds(record,rule.personActivity)
        if not seconds then return false,"Inactivity is unknown" end
        if seconds<rule.minOfflineDays*86400 then return false,"Inactivity condition not met" end
    end
    if rule.noteScope~="none" then
        local value=noteValue(rule,record);if value==nil then return false,"Note is not visible" end
        if rule.noteEmpty then if U.Trim(value)~="" then return false,"Note is not empty" end
        elseif rule.noteMatch~="" and not value:lower():find(rule.noteMatch:lower(),1,true) then return false,"Note text differs" end
    end
    if rule.action=="promote" and record.rankIndex<=rule.targetRank or rule.action=="demote" and record.rankIndex>=rule.targetRank then return false,"Target direction already satisfied" end
    return true,rule.name
end

-- <summary>Validate removal authority using fresh native identity and guild rank.</summary>
local function canKick(record)
    if not S.GuildWritesEnabled() or not S.IsLiveGuild() or not P.IsEditor() or type(GuildUninvite)~="function" or type(CanGuildRemove)~="function" then return false end
    local ok,allowed=pcall(CanGuildRemove);if not ok or not (allowed==true or allowed==1) then return false end
    local _,_,own=GetGuildInfo("player");own=tonumber(own)
    return record and record.status=="member" and own~=nil and record.rankIndex>own and U.NormalizeName(record.name)~=U.NormalizeName(U.PlayerName())
end

-- <summary>Build a reviewable deterministic plan, merging identical actions and excluding contradictory rule matches.</summary>
function F.BuildPlan()
    if not S.IsLiveGuild() or not P.IsEditor() then return nil,"Current guild Editor permission required" end
    local stored=storage();local plan={items={},conflicts={},skipped={},guildKey=GRM335.State.guildKey,generation=GRM335.State.contextGeneration,
        revision=stored.revision,rankSignature=P.RankSignature(),createdAt=U.Now()}
    local rules=F.List()
    for _,record in pairs(S.GetGuild().roster or {}) do
        if record.status=="member" then
            local actions={}
            local matches={};local signature
            for _,rule in ipairs(rules) do
                local match,reason=F.Match(rule,record)
                if match then
                    local action=rule.action..":"..tostring(rule.targetRank or "")
                    matches[#matches+1]={id=rule.id,name=rule.name};actions[action]=true;signature=action
                elseif rule.enabled and (reason:find("unknown",1,true) or reason:find("structure",1,true) or reason:find("visible",1,true)) then
                    plan.skipped[#plan.skipped+1]={name=record.name,reason=rule.name..": "..reason}
                end
            end
            local count=0;for _ in pairs(actions) do count=count+1 end
            if count>1 then plan.conflicts[#plan.conflicts+1]={key=record.key,name=record.name,rules=matches}
            elseif count==1 then
                local action,target=signature:match("^(%a+):(.*)$");target=tonumber(target)
                local allowed=action=="kick" and canKick(record) or action~="kick" and G.CanTargetRank(record.key,target)
                if allowed then plan.items[#plan.items+1]={key=record.key,name=record.name,action=action,targetRank=target,
                    beforeRank=record.rankIndex,rules=matches}
                else plan.skipped[#plan.skipped+1]={name=record.name,reason="Native permission/rank authority unavailable"} end
            end
        end
    end
    table.sort(plan.items,function(a,b) return U.NormalizeName(a.name)<U.NormalizeName(b.name) end)
    table.sort(plan.conflicts,function(a,b) return U.NormalizeName(a.name)<U.NormalizeName(b.name) end)
    plan.digest=U.HashHex(GRM335.Json.Encode(plan.items))
    return plan
end

-- <summary>Cancel only this rule executor and its owned rank job.</summary>
function F.Cancel(reason)
    local rankOwned=F.waitingRank
    F.running=false;F.waitingRank=nil;F.waitingKick=nil;F.plan=nil
    if F.handle then F.handle:Cancel();F.handle=nil end
    if rankOwned then G.Cancel(reason or "Rule execution cancelled") end
    F.lastStatus=reason or "Rule execution cancelled";GRM335.Emit("RULES_CHANGED")
end

local process
-- <summary>Schedule an explicit action without continuing across a guild change.</summary>
local function schedule(delay)
    if F.handle then return end
    F.handle=U.After(delay or 0.25,function() F.handle=nil;process() end)
end

-- <summary>Revalidate the reviewed plan, permissions, native identity and all relevant rule conditions before acting.</summary>
process=function()
    if not F.running then return end
    local plan=F.plan;local stored=storage()
    if not S.IsLiveGuild() or not P.IsEditor() or not plan or plan.guildKey~=GRM335.State.guildKey or plan.generation~=GRM335.State.contextGeneration
        or plan.revision~=stored.revision or plan.rankSignature~=P.RankSignature() then F.Cancel("Rule context or definition changed; review again");return end
    if InCombatLockdown and InCombatLockdown() then F.lastStatus="Rule execution waiting for combat to end";schedule(1);return end
    if F.waitingRank then return end
    if F.waitingKick then
        local found=false
        for index=1,GetNumGuildMembers(true) do if U.NormalizeName(GetGuildRosterInfo(index))==U.NormalizeName(F.waitingKick.name) then found=true;break end end
        if not found then F.written=F.written+1;F.waitingKick=nil;F.index=F.index+1;R.RequestScan(0.05)
        elseif GetTime()-F.waitingKick.sentAt>=8 then F.Cancel("Removal was not acknowledged; execution stopped");return
        else R.RequestScan(0.05);schedule(0.75);return end
    end
    local item=plan.items[F.index]
    if not item then F.running=false;F.lastStatus="Rules complete: "..F.written.." completed, "..F.skipped.." skipped";GRM335.Emit("RULES_CHANGED");return end
    local record=R.GetRecord(item.key)
    local name,native
    if record and record.rosterIndex then local rankName;name,rankName,native=GetGuildRosterInfo(record.rosterIndex) end
    if not name or U.NormalizeName(name)~=U.NormalizeName(item.name) or native~=item.beforeRank then
        F.skipped=F.skipped+1;F.index=F.index+1;schedule();return
    end
    local valid=false
    for _,match in ipairs(item.rules) do local rule=stored.items[match.id];if rule and F.Match(rule,record) then valid=true;break end end
    if not valid then F.skipped=F.skipped+1;F.index=F.index+1;schedule();return end
    F.lastStatus=item.name..": "..item.action;GRM335.Emit("RULES_CHANGED")
    if item.action=="kick" then
        if not F.allowKick or not canKick(record) then F.Cancel("Removal not authorized by this reviewed execution");return end
        local ok,err=pcall(GuildUninvite,record.name);if not ok then F.Cancel("Removal failed: "..tostring(err));return end
        F.waitingKick={name=record.name,sentAt=GetTime()};S.AddLocalAudit("rule.kick",record.name,"Removal requested after rule preview confirmation");schedule(0.75)
    else
        F.waitingRank=true
        local initialDates=M.Get(item.key)
        local ok,err=G.QueueRank(item.key,item.targetRank,function(success,result)
            if not F.running then return end
            F.waitingRank=nil
            if not success then F.Cancel(result);return end
            F.written=F.written+1;F.index=F.index+1;schedule()
        end,function()
            -- Re-check non-rank conditions against the pre-action source rank/dates during intermediate rank steps.
            local current=R.GetRecord(item.key);if not current then return false,"Member left the guild" end
            local projected=U.DeepCopy(current);projected.rankIndex=item.beforeRank
            for _,match in ipairs(item.rules) do
                local rule=stored.items[match.id]
                if rule then
                    local check=U.DeepCopy(rule);check.minDaysAtRank=0
                    if (rule.minDaysAtRank==0 or initialDates.rankSince and U.Now()-initialDates.rankSince>=rule.minDaysAtRank*86400)
                        and F.Match(check,projected) then return true end
                end
            end
            return false,"Rule conditions changed during rank execution"
        end)
        if not ok then F.waitingRank=nil;F.Cancel(err) end
    end
end

-- <summary>Execute only an unchanged preview after the user explicitly starts it; kick needs its separate confirmation.</summary>
function F.Execute(plan,allowKick)
    if not S.GuildWritesEnabled() then return false, "Guild writes are disabled in ElvUI > GuildRosterManager > Note management" end
    if F.running or G.running then return false,"Another guild operation is running" end
    local current,err=F.BuildPlan();if not current then return false,err end
    if not plan or U.HashHex(GRM335.Json.Encode(plan.items))~=plan.digest or plan.digest~=current.digest or plan.revision~=current.revision or plan.guildKey~=current.guildKey
        or plan.generation~=current.generation or plan.rankSignature~=current.rankSignature then return false,"Preview changed; rebuild and review it" end
    for _,item in ipairs(plan.items) do if item.action=="kick" and not allowKick then return false,"Confirm the displayed removal list before executing" end end
    F.plan=U.DeepCopy(plan);F.index=1;F.running=true;F.written=0;F.skipped=0;F.allowKick=allowKick==true
    F.lastStatus="Executing reviewed rules";schedule(0.05);GRM335.Emit("RULES_CHANGED");return true
end

-- <summary>Return local rule execution status for the manager UI.</summary>
function F.GetStatus() return {running=F.running,status=F.lastStatus or "Preview only; rules never run automatically"} end
