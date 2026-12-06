--[[
<summary>Local safety snapshots for native Guild/Officer Notes.
Snapshots are deliberately not synchronized: they can contain raw Officer Note/QDKP2 text and exist only as rollback material.</summary>
]]
if not GRM335 or not GRM335.Enabled then return end
local U,S,R,P=GRM335.Util,GRM335.Store,GRM335.Roster,GRM335.Permissions
local B={maxSnapshots=20,restoreQueue={},restoreHead=1,restoreTail=0,running=false}
GRM335.NoteBackup=B
GRM335.Modules.NoteBackup=true

local function truthy(v) return v==true or v==1 end
local function storage()
    local guild=S.GetGuild();if not guild then return nil end
    guild.noteBackupsV1=guild.noteBackupsV1 or {items={}}
    guild.noteBackupsV1.items=guild.noteBackupsV1.items or {}
    return guild.noteBackupsV1
end
local function can(api)
    if type(api)~="function" then return false end
    local ok,v=pcall(api);return ok and truthy(v)
end
local function officerVisible() return can(CanViewOfficerNote) or can(CanEditOfficerNote) end

local function captureRow(characterKey,hasOfficer)
    local record=characterKey and R.GetRecord(characterKey) or nil
    local index=record and tonumber(record.rosterIndex) or nil
    if not index then return nil end
    local name,rankName,rankIndex,_,_,_,publicNote,officerNote=GetGuildRosterInfo(index)
    if not name or U.NormalizeName(name)~=U.NormalizeName(record.name) then return nil end
    return {name=U.ShortName(name),key=U.NormalizeCharacterKey(name,GRM335.State.realm),rankName=tostring(rankName or ""),
        rankIndex=tonumber(rankIndex) or 99,public=tostring(publicNote or ""),officer=hasOfficer and tostring(officerNote or "") or nil}
end

-- <summary>Create a byte-preserving snapshot of current native notes. The raw Officer Note never enters synchronization.</summary>
function B.Create(label,requireOfficer,automatic,characterKeys)
    if not P.IsEditor() then return nil,"Only an Editor can create native note backups" end
    if type(GetGuildRosterInfo)~="function" or type(GetNumGuildMembers)~="function" then return nil,"Guild roster API unavailable" end
    local hasOfficer=officerVisible()
    if requireOfficer and not hasOfficer then return nil,"Officer Notes are not visible; safe full backup cannot be created" end
    local rows={}
    if type(characterKeys)=="table" and #characterKeys>0 then
        for _,key in ipairs(characterKeys) do local row=captureRow(key,hasOfficer);if row then rows[#rows+1]=row end end
        if #rows==0 then return nil,"Selected native note row is unavailable" end
    else
        local count=tonumber(GetNumGuildMembers(true)) or 0
        for index=1,count do
            local name,rankName,rankIndex,_,_,_,publicNote,officerNote=GetGuildRosterInfo(index)
            if name then
                rows[#rows+1]={name=U.ShortName(name),key=U.NormalizeCharacterKey(name,GRM335.State.realm),rankName=tostring(rankName or ""),
                    rankIndex=tonumber(rankIndex) or 99,public=tostring(publicNote or ""),officer=hasOfficer and tostring(officerNote or "") or nil}
            end
        end
    end
    table.sort(rows,function(a,b) return U.NormalizeName(a.name)<U.NormalizeName(b.name) end)
    local at=U.Now();local id=U.GenerateId("NB",tostring(at)..":"..tostring(U.PlayerName())..":"..tostring(#rows))
    local snapshot={id=id,at=at,by=U.PlayerName(),label=tostring(label or "Manual snapshot"),automatic=automatic==true,
        guildKey=GRM335.State.guildKey,officerAvailable=hasOfficer,rows=rows}
    snapshot.digest=U.HashHex(GRM335.Json.Encode(rows))
    local data=storage();if not data then return nil,"Not in a guild" end
    table.insert(data.items,1,snapshot)
    while #data.items>B.maxSnapshots do table.remove(data.items) end
    B.lastAutoAt=automatic and at or B.lastAutoAt
    B.lastAutoId=automatic and id or B.lastAutoId
    S.AddLocalAudit("note.backup",id,"Saved native note snapshot: "..snapshot.label.." ("..#rows.." members)")
    GRM335.Emit("NOTE_BACKUPS_CHANGED",id)
    return snapshot,nil
end

function B.EnsureAutoSnapshot(label,requireOfficer,characterKey)
    local now=U.Now()
    if B.lastAutoAt and now-B.lastAutoAt<=30 then
        local existing=B.Get(B.lastAutoId)
        if existing and (not requireOfficer or existing.officerAvailable) then
            if characterKey then
                local normalized=R.ResolveCharacterKey(characterKey) or characterKey;local found=false
                for _,row in ipairs(existing.rows or {}) do if row.key==normalized then found=true;break end end
                if not found then
                    local row=captureRow(normalized,existing.officerAvailable)
                    if not row then return nil,"Selected native note row is unavailable" end
                    existing.rows[#existing.rows+1]=row;table.sort(existing.rows,function(a,b) return U.NormalizeName(a.name)<U.NormalizeName(b.name) end)
                    existing.digest=U.HashHex(GRM335.Json.Encode(existing.rows))
                end
            end
            return existing,nil
        end
    end
    local keys=characterKey and {R.ResolveCharacterKey(characterKey) or characterKey} or nil
    return B.Create(label or "Pre-write automatic snapshot",requireOfficer,true,keys)
end

function B.List()
    if not P.IsEditor() then return {} end
    local data=storage();local result={}
    for _,item in ipairs(data and data.items or {}) do result[#result+1]=item end
    return result
end
function B.Get(id)
    for _,item in ipairs(B.List()) do if item.id==id then return item end end
    return nil
end

local function currentByName()
    local result={};local count=tonumber(GetNumGuildMembers and GetNumGuildMembers(true) or 0) or 0
    for index=1,count do
        local name,_,_,_,_,_,publicNote,officerNote=GetGuildRosterInfo(index)
        if name then result[U.NormalizeName(name)]={index=index,name=U.ShortName(name),public=tostring(publicNote or ""),officer=tostring(officerNote or "")} end
    end
    return result
end

function B.BuildDiff(id)
    local snapshot=B.Get(id);if not snapshot then return nil,"Snapshot not found" end
    if snapshot.guildKey~=GRM335.State.guildKey then return nil,"Snapshot belongs to another guild" end
    local native=currentByName();local diff={}
    for _,row in ipairs(snapshot.rows or {}) do
        local current=native[U.NormalizeName(row.name)]
        if current then
            local publicChanged=current.public~=tostring(row.public or "")
            local officerChanged=snapshot.officerAvailable and current.officer~=tostring(row.officer or "") or false
            if publicChanged or officerChanged then diff[#diff+1]={name=row.name,key=row.key,publicChanged=publicChanged,officerChanged=officerChanged,
                currentPublic=current.public,backupPublic=tostring(row.public or ""),currentOfficer=current.officer,backupOfficer=tostring(row.officer or "")} end
        end
    end
    table.sort(diff,function(a,b) return U.NormalizeName(a.name)<U.NormalizeName(b.name) end)
    return diff,nil
end

local function resetRestore()
    B.restoreQueue={};B.restoreHead=1;B.restoreTail=0;B.running=false;B.restoreCallback=nil
end
local processRestore
local function scheduleRestore(delay)
    local guildKey=GRM335.State.guildKey
    local generation=GRM335.State.contextGeneration
    U.After(delay or 0.45,function()
        if guildKey==GRM335.State.guildKey and generation==GRM335.State.contextGeneration and S.IsLiveGuild() then processRestore() end
    end)
end

processRestore=function()
    if not B.running then return end
    if not S.GuildWritesEnabled() then
        local callback = B.restoreCallback
        resetRestore()
        if callback then callback(false, "Guild writes are disabled in ElvUI > GuildRosterManager > Note management") end
        return
    end
    local job=B.restoreQueue[B.restoreHead]
    if not job then
        local cb=B.restoreCallback;local written,failed=B.restoreWritten or 0,B.restoreFailed or 0
        resetRestore();R.RequestScan(0.05);GRM335.Emit("NOTE_BACKUPS_CHANGED")
        if cb then cb(failed==0,"Restore complete: "..written.." written, "..failed.." skipped/failed") end
        return
    end
    B.restoreQueue[B.restoreHead]=nil;B.restoreHead=B.restoreHead+1
    local record=R.GetRecord(job.key or job.name)
    local ok=false
    if record and record.status=="member" and tonumber(record.rosterIndex) then
        local index=record.rosterIndex
        local currentName,_,_,_,_,_,publicNow,officerNow=GetGuildRosterInfo(index)
        local current=job.kind=="public" and tostring(publicNow or "") or tostring(officerNow or "")
        if U.NormalizeName(currentName)==U.NormalizeName(record.name) and current==job.expected then
            local permission=job.kind=="public" and can(CanEditPublicNote) or can(CanEditOfficerNote)
            local writer=job.kind=="public" and GuildRosterSetPublicNote or GuildRosterSetOfficerNote
            local dkpSafe=job.kind~="officer" or GRM335.OfficerNote.CanWrite(current,job.value)
            if permission and dkpSafe and type(writer)=="function" then
                local profile=GRM335.Profile
                if profile and profile.BeginNativeNoteWrite then profile.BeginNativeNoteWrite(job.kind,record.key or job.key,current,job.value,"GRM335 note rollback") end
                ok=pcall(writer,index,job.value)
                if profile and profile.EndNativeNoteWrite then profile.EndNativeNoteWrite() end
                if ok and profile and profile.RecordNativeNoteWrite then profile.RecordNativeNoteWrite(job.kind,index,job.value,"GRM335 note rollback",current,job.key) end
            end
        end
    end
    if ok then B.restoreWritten=(B.restoreWritten or 0)+1 else B.restoreFailed=(B.restoreFailed or 0)+1 end
    scheduleRestore(0.45)
end

-- <summary>Restore selected native note fields with current-value preconditions and a pre-restore rollback snapshot.</summary>
function B.Restore(id,restorePublic,restoreOfficer,callback)
    if not S.GuildWritesEnabled() then return false, "Guild writes are disabled in ElvUI > GuildRosterManager > Note management" end
    if B.running then return false,"A note restore is already running" end
    if not P.IsEditor() then return false,"Only an Editor can restore native notes" end
    restorePublic=restorePublic==true;restoreOfficer=restoreOfficer==true
    if not restorePublic and not restoreOfficer then return false,"Choose Guild Note and/or Officer Note" end
    local snapshot=B.Get(id);if not snapshot then return false,"Snapshot not found" end
    if snapshot.guildKey~=GRM335.State.guildKey then return false,"Snapshot belongs to another guild" end
    if restorePublic and not can(CanEditPublicNote) then return false,"No native Guild Note edit permission" end
    if restoreOfficer and (not snapshot.officerAvailable or not can(CanEditOfficerNote)) then return false,"No safe Officer Note restore permission/data" end
    local guard,err=B.Create("Pre-restore rollback for "..tostring(snapshot.label),restoreOfficer,true);if not guard then return false,err end
    local native=currentByName();local jobs={}
    for _,row in ipairs(snapshot.rows or {}) do
        local current=native[U.NormalizeName(row.name)]
        if current then
            if restorePublic and current.public~=tostring(row.public or "") then jobs[#jobs+1]={kind="public",key=row.key,name=row.name,expected=current.public,value=tostring(row.public or "")} end
            if restoreOfficer and current.officer~=tostring(row.officer or "") then jobs[#jobs+1]={kind="officer",key=row.key,name=row.name,expected=current.officer,value=tostring(row.officer or "")} end
        end
    end
    if #jobs==0 then return true,"Nothing to restore" end
    B.restoreQueue=jobs;B.restoreHead=1;B.restoreTail=#jobs;B.running=true;B.restoreWritten=0;B.restoreFailed=0;B.restoreCallback=callback
    S.AddLocalAudit("note.restore",snapshot.id,"Restoring "..#jobs.." native note field(s) from "..snapshot.label)
    scheduleRestore(0.05)
    return true,"Restore queued: "..#jobs.." field(s)"
end

function B.GetStatus() return {running=B.running,queued=math.max(0,#B.restoreQueue-B.restoreHead+1),written=B.restoreWritten or 0,failed=B.restoreFailed or 0} end
