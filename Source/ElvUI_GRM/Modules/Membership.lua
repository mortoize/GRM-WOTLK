-- <summary>Local observed/manual membership dates; firstSeenAt never becomes a claimed join date.</summary>
if not GRM335 or not GRM335.Enabled then return end
local U,S,R,P=GRM335.Util,GRM335.Store,GRM335.Roster,GRM335.Permissions
local M={previous={},guildKey=nil,rankSignature=nil}
GRM335.Membership=M
GRM335.Modules.Membership=true

-- <summary>Return guild-local date storage without adding it to synchronization or public snapshots.</summary>
local function data()
    local guild=S.GetGuild();if not guild then return nil end
    guild.membershipV1=guild.membershipV1 or {};return guild.membershipV1
end

-- <summary>Discard only volatile observation baselines at a guild boundary.</summary>
function M.Reset() M.previous={};M.guildKey=nil;M.rankSignature=nil end

-- <summary>Return a copy of locally known dates and confidence for one current guild member.</summary>
function M.Get(character)
    local key=R.ResolveCharacterKey(character) or character
    local stored=data();return U.DeepCopy(stored and stored[key] or {})
end

-- <summary>Parse an exact calendar date using the client's local clock, rejecting normalized invalid dates.</summary>
function M.ParseDate(text)
    text=U.Trim(text);if text=="" then return nil end
    local y,m,d=text:match("^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
    y,m,d=tonumber(y),tonumber(m),tonumber(d)
    if not y or y<2004 or m<1 or m>12 or d<1 or d>31 then return nil,"Use a valid YYYY-MM-DD date" end
    local at=time({year=y,month=m,day=d,hour=0,min=0,sec=0})
    if not at or date("%Y-%m-%d",at)~=text or at>U.Now() then return nil,"Date is invalid or in the future" end
    return at
end

-- <summary>Save explicitly verified dates for the current membership and rank.</summary>
function M.SetDates(character,joined,ranked)
    if not S.IsLiveGuild() or not P.IsEditor() then return false,"Editor permission required" end
    local record=R.GetRecord(character);if not record or record.status~="member" then return false,"Current guild member required" end
    local joinedAt,err=M.ParseDate(joined);if err then return false,err end
    local rankSince;rankSince,err=M.ParseDate(ranked);if err then return false,err end
    if joinedAt and rankSince and rankSince<joinedAt then return false,"Current rank date cannot precede the current join date" end
    local stored=data();stored[record.key]={joinedAt=joinedAt,joinSource=joinedAt and "manual" or nil,
        rankSince=rankSince,rankSource=rankSince and "manual" or nil,rankIndex=record.rankIndex,rankName=record.rankName,status="member"}
    S.AddLocalAudit("membership.dates",record.name,"Updated locally verified membership dates")
    GRM335.Emit("MEMBERSHIP_CHANGED",record.key);return true,"Membership dates saved locally"
end

-- <summary>Observe current-session transitions while treating startup/downtime changes as unknown dates.</summary>
function M.OnRosterUpdated()
    if not S.IsLiveGuild() or not GRM335.State.guildReady then return end
    local guild=S.GetGuild();local stored=data();local key=GRM335.State.guildKey
    local first=M.guildKey~=key;local signature=P.RankSignature();local structureChanged=not first and M.rankSignature~=signature
    local nextRows={};local changed=false;local now=U.Now()
    for character,record in pairs(guild.roster or {}) do
        if record.status=="member" or record.status=="former" then
            local entry=stored[character] or {};local old=M.previous[character]
            if record.status=="member" then
                if first then
                    if entry.status=="former" then entry.joinedAt=nil;entry.joinSource=nil;entry.rankSince=nil;entry.rankSource=nil;changed=true end
                    if entry.rankIndex and entry.rankIndex~=record.rankIndex then entry.rankSince=nil;entry.rankSource=nil;changed=true end
                elseif not old or old.status~="member" then
                    entry.joinedAt=now;entry.joinSource="observed";entry.rankSince=now;entry.rankSource="observed";changed=true
                elseif old.rankIndex~=record.rankIndex then
                    if structureChanged then
                        if old.rankName~=record.rankName then entry.rankSince=nil;entry.rankSource=nil end
                    else entry.rankSince=now;entry.rankSource="observed" end
                    changed=true
                end
            end
            entry.rankIndex=record.rankIndex;entry.rankName=record.rankName;entry.status=record.status;stored[character]=entry
            nextRows[character]={rankIndex=record.rankIndex,rankName=record.rankName,status=record.status}
        end
    end
    M.previous=nextRows;M.guildKey=key;M.rankSignature=signature
    if changed then GRM335.Emit("MEMBERSHIP_CHANGED") end
end

-- <summary>Install membership observers before any user initiates rank or rule execution.</summary>
function M.Initialize()
    if M.initialized then return end
    M.initialized=true;GRM335.On("ROSTER_UPDATED",M.OnRosterUpdated);GRM335.On("GUILD_CONTEXT_CHANGED",M.Reset)
end
