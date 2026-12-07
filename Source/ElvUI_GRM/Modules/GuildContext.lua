local function __m(value) local L=_G["ElvUI_GRM_DocumentationLocale"];return L and L:Source(value)or value end
-- <summary>Live-guild boundaries, isolated read-only snapshots and explicitly confirmed local purge.</summary>
if not GRM335 or not GRM335.Enabled then return end
local U,S,R=GRM335.Util,GRM335.Store,GRM335.Roster
local C={page=1,selectedKey=nil}
GRM335.GuildContext=C
GRM335.Modules.GuildContext=true

-- <summary>Cancel in-flight native actions, observations and transport before changing guild context.</summary>
function C.CancelPending()
    GRM335.State.contextGeneration=(GRM335.State.contextGeneration or 0)+1
    local P=GRM335.Profile
    for _,field in ipairs({"writeHandle","reconcileHandle","playerCaptureHandle","mouseoverCaptureHandle","targetCaptureHandle","noteScanHandle"}) do
        if P[field] then P[field]:Cancel();P[field]=nil end
    end
    for _,handle in pairs(P.autoPublicHandles) do handle:Cancel() end
    for _,job in pairs(P.queuedWrites) do if job.callback then job.callback(false,"Guild context changed; operation cancelled") end end
    P.autoPublicHandles={};P.writeQueue={};P.writeQueueHead=1;P.writeQueueTail=0;P.queuedWrites={}
    P.captureByKey={};P.pendingInspect=nil;P.noteWriteContext=nil
    GRM335.ObservationGate.Reset()
    if GRM335.Rules then GRM335.Rules.Cancel("Guild context changed") end
    if GRM335.Membership then GRM335.Membership.Reset() end
    if GRM335.Sync then GRM335.Sync.Reset() end
    local G=GRM335.GuildStructure
    if G then G.Cancel("Guild context changed");if G.reconcileHandle then G.reconcileHandle:Cancel();G.reconcileHandle=nil end end
    local B=GRM335.NoteBackup
    if B then B.running=false;B.restoreQueue={};B.restoreHead=1;B.restoreTail=0;B.lastAutoAt=nil;B.lastAutoId=nil end
    local Q=GRM335.Requests
    if Q then
        Q.verified={};Q.selfReports={};Q.cooldown={};Q.lastSelfReport=nil
        Q.lastSelfReportTarget=nil;Q.lastSelfReportDigest=nil
    end
    if GRM335.External then GRM335.External.pendingWho=nil end
    if _G.GRM335_Runtime and _G.GRM335_Runtime.ResetGuildContext then _G.GRM335_Runtime.ResetGuildContext() end
end

-- <summary>Enumerate known guilds without changing the active native guild.</summary>
function C.List()
    local result={}
    for key,guild in pairs(GRM335DB and GRM335DB.guilds or {}) do
        result[#result+1]={key=key,name=guild.name,realm=guild.realm,live=key==GRM335.State.guildKey}
    end
    table.sort(result,function(a,b)
        if a.live~=b.live then return a.live end
        return tostring(a.realm)..":"..tostring(a.name)<tostring(b.realm)..":"..tostring(b.name)
    end)
    return result
end

-- <summary>Expose only public roster/profile fields in other-guild snapshots.</summary>
function C.Rows(key,query)
    local guild=GRM335DB and GRM335DB.guilds[key]
    if not guild then return {} end
    local rows={}
    query=string.lower(U.Trim(query))
    for characterKey,record in pairs(guild.roster or {}) do
        local link=guild.links and guild.links[characterKey]
        local person=link and not link.d and guild.persons and guild.persons[link.v]
        local main=person and person.fields and person.fields.main
        local mainRecord=main and guild.roster[main.v]
        local profile=guild.profiles and guild.profiles[characterKey] or {}
        local function effective(field)
            local manual="manual"..field:sub(1,1):upper()..field:sub(2)
            local value=profile[manual]
            if value~=nil and value~="" and value~=0
                and (tonumber(profile[manual.."SetAt"]) or 0)>=(tonumber(profile[field.."DetectedAt"]) or 0) then return value end
            return profile[field]
        end
        local tokens={}
        for _,fields in ipairs({{"spec","gearScore"},{"offSpec","offGearScore"}}) do
            local spec=GRM335.SpecModel.Normalize(record.classFile,effective(fields[1]))
            local gs=GRM335.Profile.FormatGearScore(effective(fields[2]))
            if spec~="" or gs~="" then tokens[#tokens+1]=U.Trim(spec.." "..gs) end
        end
        local row={name=record.name or U.ShortName(characterKey),main=mainRecord and mainRecord.name or "",
            rank=tostring(record.rankName or ""),profile=table.concat(tokens," / "),status=tostring(record.status or "saved"),
            publicNote=tostring(record.publicNote or "")}
        if query=="" or string.find(string.lower(row.name.." "..row.main.." "..row.profile.." "..row.rank),query,1,true) then rows[#rows+1]=row end
    end
    table.sort(rows,function(a,b)
        local am,bm=string.lower(a.main~="" and a.main or a.name),string.lower(b.main~="" and b.main or b.name)
        if am~=bm then return am<bm end
        return string.lower(a.name)<string.lower(b.name)
    end)
    return rows
end

-- <summary>Delete only the selected local guild dataset; preserve setup and rollback material by default.</summary>
function C.Purge(key,options)
    local old=GRM335DB and GRM335DB.guilds[key]
    if not old then return false,"Saved guild not found" end
    options=options or {}
    if key==GRM335.State.guildKey then C.CancelPending() end
    local inspect=ElvUI[1].InspectData
    if inspect.ClearReportedGuild then inspect:ClearReportedGuild(old.realm,old.name) end
    local replacement={key=key,name=old.name,realm=old.realm,createdAt=U.Now(),localSyncPaused=true,
        localAutoPublicPaused=true,localAutoOfficerPaused=true,localRankAutomationPaused=true}
    if options.deleteSetup~=true then
        for field,value in pairs(old) do
            if tostring(field):match("^permissionsV%d+$") then replacement[field]=U.DeepCopy(value) end
        end
    end
    if options.deleteBackups~=true then replacement.noteBackupsV1=old.noteBackupsV1 end
    GRM335DB.guilds[key]=replacement
    -- Legacy global detections have no trustworthy guild identity and are never migrated.
    GRM335DB.rc11Detected=nil
    if key==GRM335.State.guildKey then
        S.RefreshGuildContext()
        R.RequestScan(0.1,"local-purge")
        GRM335.UI.selectedPersonId=nil;GRM335.UI.selectedCharacterKey=nil
        GRM335.UI.RefreshAll()
    end
    GRM335.Emit("GUILD_LOCAL_PURGED",key)
    return true,"Local data purged. Sync and native automation are paused; re-enable them explicitly when ready."
end

-- <summary>Resume only the current guild after an explicit user Sync action.</summary>
function C.ResumeCurrentSync()
    if not S.IsLiveGuild() then return false end
    local guild=S.GetGuild()
    if guild then
        guild.localSyncPaused=nil
        if GRM335.GuildProfiles then GRM335.GuildProfiles.discoveredScope=nil;GRM335.GuildProfiles.lastDiscovery=nil;GRM335.GuildProfiles:SchedulePublish(1) end
        return true
    end
    return false
end

-- <summary>Create a legacy-safe button using only 3.3.5 FrameXML methods.</summary>
local function button(parent,text,width,x,y,action)
    local b=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate")
    b:SetWidth(width);b:SetHeight(24);b:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
    b:SetText(text);GRM335.Style:Control(b);b:SetScript("OnClick",action);return b
end

-- <summary>Create a fixed-width label with a predictable row height.</summary>
local function label(parent,text,width,x,y)
    local f=parent:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    f:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y);f:SetWidth(width);f:SetHeight(22)
    f:SetJustifyH("LEFT");GRM335.Style:Font(f);f:SetText(text);return f
end

-- <summary>Refresh the selected public snapshot without switching Store.GetGuild or native permissions.</summary>
function C.Refresh()
    if not C.frame then return end
    local guild=GRM335DB and GRM335DB.guilds[C.selectedKey]
    if not guild then C.selectedKey=GRM335.State.guildKey;guild=S.GetGuild() end
    C.title:SetText(guild and (tostring(guild.name).." - "..tostring(guild.realm)) or __m("No saved guild"))
    C.mode:SetText(C.selectedKey==GRM335.State.guildKey and __m("Current guild snapshot | Live actions remain in the main roster")
        or __m("Saved guild snapshot | Read-only | Public fields only"))
    local rows=C.Rows(C.selectedKey,C.search:GetText())
    local pages=math.max(1,math.ceil(#rows/15));C.page=math.max(1,math.min(C.page,pages))
    for index,columns in ipairs(C.rows) do
        local row=rows[(C.page-1)*15+index]
        columns[1]:SetText(row and row.name or "")
        columns[2]:SetText(row and row.main or "")
        columns[3]:SetText(row and row.rank or "")
        columns[4]:SetText(row and (row.profile~="" and row.profile or row.publicNote) or "")
        columns[5]:SetText(row and row.status or "")
    end
    C.footer:SetText(#rows..__m(" characters | Page ")..C.page.." / "..pages..(guild and guild.localSyncPaused and __m(" | Sync paused") or ""))
end

-- <summary>Select a known guild snapshot without changing the live realm/guild context.</summary>
function C.Select(key)
    if not (GRM335DB and GRM335DB.guilds[key]) then return false end
    C.selectedKey=key;C.page=1;C.Refresh();return true
end

-- <summary>Open the guild selector, public snapshot and selected-guild purge controls.</summary>
function C.Open()
    if not C.frame then
        local f=CreateFrame("Frame","GRM335GuildSnapshotsFrame",UIParent)
        f:SetWidth(850);f:SetHeight(580);f:SetPoint("CENTER");f:SetFrameStrata("DIALOG");f:EnableMouse(true)
        f:SetMovable(true);f:RegisterForDrag("LeftButton");f:SetClampedToScreen(true)
        f:SetScript("OnDragStart",function(self) self:StartMoving() end)
        f:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
        GRM335.Style:Frame(f)
        table.insert(UISpecialFrames,f:GetName());C.frame=f
        C.title=label(f,"",690,22,-22);C.mode=label(f,"",800,22,-50)
        local function cycle(direction)
            local guilds=C.List();local current=1
            for index,guild in ipairs(guilds) do if guild.key==C.selectedKey then current=index end end
            if #guilds>0 then C.Select(guilds[(current-1+direction)%#guilds+1].key) end
        end
        button(f,__m("Previous guild"),120,22,-80,function() cycle(-1) end)
        button(f,__m("Next guild"),120,150,-80,function() cycle(1) end)
        button(f,__m("Live roster"),120,280,-80,function() f:Hide();GRM335.UI.Show();GRM335.UI.ShowTab("ROSTER") end)
        button(f,__m("Close"),90,734,-22,function() f:Hide() end)
        label(f,__m("Search"),55,425,-84)
        local search=CreateFrame("EditBox",nil,f);search:SetWidth(330);search:SetHeight(24);search:SetPoint("TOPLEFT",f,"TOPLEFT",485,-80)
        search:SetFontObject(GameFontHighlightSmall);search:SetAutoFocus(false);search:SetMaxLetters(80)
        search:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"});search:SetBackdropColor(0.1,0.1,0.1,1)
        search:SetTextInsets(5,5,0,0);search:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
        GRM335.Style:Control(search)
        search:SetScript("OnTextChanged",function() C.page=1;C.Refresh() end);C.search=search
        local headings={"Character","Main","Rank","Specs / GS / Guild Note","Membership"}
        local widths={145,140,130,285,105};local xs={22,170,312,445,733}
        for index,text in ipairs(headings) do label(f,text,widths[index],xs[index],-120) end
        C.rows={}
        for row=1,15 do C.rows[row]={};for col=1,5 do C.rows[row][col]=label(f,"",widths[col],xs[col],-145-(row-1)*23) end end
        C.footer=label(f,"",780,22,-495)
        button(f,__m("Previous page"),120,22,-526,function() C.page=math.max(1,C.page-1);C.Refresh() end)
        button(f,__m("Next page"),120,150,-526,function() C.page=C.page+1;C.Refresh() end)
        button(f,__m("Confirm my gear"),160,280,-526,function()
            local ok,message=GRM335.ObservationGate.ConfirmPlayerGear();if ok then GRM335.Print(message) else GRM335.Error(message) end
        end)
        button(f,__m("Purge selected guild"),180,645,-526,function()
            local guild=GRM335DB.guilds[C.selectedKey]
            if guild then StaticPopup_Show("GRM335_PURGE_GUILD",guild.name.." - "..guild.realm,nil,{key=C.selectedKey}) end
        end)
        f:Hide()
    end
    C.selectedKey=GRM335.State.guildKey or (C.List()[1] and C.List()[1].key)
    C.page=1;C.Refresh();C.frame:Show()
end

StaticPopupDialogs.GRM335_PURGE_GUILD={
    text="Purge LOCAL roster, profiles, links, requests, history and sync state for %s?\n\nGuild Setup and note backups will be preserved. Native notes/ranks and other players' data will remain unchanged. Sync and native automation will pause.",
    button1="Purge local data",button2=CANCEL,timeout=0,whileDead=1,hideOnEscape=1,
    OnAccept=function(self,data)
        data=data or self.data
        if data then local ok,message=C.Purge(data.key);if ok then GRM335.Print(message);C.Refresh() else GRM335.Error(message) end end
    end,
}

-- <summary>Attach selector controls after the main frame exists and show the active guild identity.</summary>
function C.Attach()
    local frame=GRM335.UI.frames.main
    if not frame or C.launcher then return end
    C.launcher=button(frame,__m("Guilds / Purge"),140,0,0,C.Open)
    C.launcher:ClearAllPoints();C.launcher:SetPoint("TOPRIGHT",frame,"TOPRIGHT",-22,-42)
    C.liveLabel=label(frame,"",690,22,-45)
    C.liveLabel:SetText(__m("Current guild: ")..tostring(GRM335.State.guildName or "none").." | "..tostring(GRM335.State.realm or GetRealmName()))
end

GRM335.On("GUILD_CONTEXT_CHANGED",function()
    C.CancelPending();C.selectedKey=GRM335.State.guildKey
    if C.frame then C.frame:Hide() end
    if C.liveLabel then C.liveLabel:SetText(__m("Current guild: ")..tostring(GRM335.State.guildName or "none").." | "..tostring(GRM335.State.realm or GetRealmName())) end
end)
