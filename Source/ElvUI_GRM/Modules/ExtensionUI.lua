local function __m(value) local L=_G["ElvUI_GRM_DocumentationLocale"];return L and L:Source(value)or value end
-- <summary>Native, lazy-created Help, Guild Setup, Requests and protected Raid Note pages.</summary>
if not GRM335 or not GRM335.Enabled then return end
local U,S,P,Q,H = GRM335.Util,GRM335.Store,GRM335.Permissions,GRM335.Requests,GRM335.Help
local G,B = GRM335.GuildStructure,GRM335.NoteBackup
local UI=GRM335.UI
local E={requestPage=1}
GRM335.ExtensionUI=E
GRM335.Modules.ExtensionUI=true
local backdrop={bgFile="Interface\\Tooltips\\UI-Tooltip-Background",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",tile=true,tileSize=16,edgeSize=12,insets={left=3,right=3,top=3,bottom=3}}
-- <summary>Create a consistently styled left-aligned text label on a native frame.</summary>
local function label(parent,text,x,y,width,size)
    local value=parent:CreateFontString(nil,"OVERLAY","GameFontNormal")
    value:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
    if width then value:SetWidth(width) end
    value:SetJustifyH("LEFT"); value:SetJustifyV("TOP")
    value:SetTextColor(0.82,0.85,0.9)
    GRM335.Style:Font(value,size)
    value:SetText(text or "")
    return value
end
-- <summary>Create a native action button with an explicit click handler.</summary>
local function button(parent,text,x,y,width,callback)
    local value=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate")
    value:SetSize(width or 120,24); value:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y); value:SetText(text)
    GRM335.Style:Control(value);value:SetScript("OnClick",callback)
    return value
end
-- <summary>Set a native control state from the current effective permission.</summary>
local function enable(widget,allowed)
    if not widget then return end
    if type(widget.Enable)=="function" and type(widget.Disable)=="function" then
        if allowed then widget:Enable() else widget:Disable() end
        return
    end
    if type(widget.SetEnabled)=="function" then
        widget:SetEnabled(allowed==true)
        return
    end
    if not allowed and type(widget.ClearFocus)=="function" then widget:ClearFocus() end
    if type(widget.EnableMouse)=="function" then widget:EnableMouse(allowed==true) end
    if type(widget.EnableKeyboard)=="function" then widget:EnableKeyboard(allowed==true) end
    if type(widget.SetAlpha)=="function" then widget:SetAlpha(allowed and 1 or 0.55) end
end
local function edit(parent,x,y,width,height,multi)
    local value=CreateFrame("EditBox",nil,parent)
    value:SetSize(width,height); value:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
    value:SetFontObject(ChatFontNormal); value:SetAutoFocus(false); value:SetMultiLine(multi==true)
    value:SetMaxLetters(multi and 2000 or 240); value:SetTextInsets(8,8,5,5)
    GRM335.Style:Control(value); value:SetBackdropColor(0.02,0.025,0.04,0.8)
    value:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    return value
end
-- <summary>Create a content panel anchored to its parent container.</summary>
local function panel(parent)
    local value=CreateFrame("Frame",nil,parent)
    value:SetAllPoints(parent)
    return value
end
-- <summary>Display an operation outcome and schedule a current-permission UI refresh.</summary>
local function message(ok,text)
    if text then if ok then GRM335.Print(text) else GRM335.Error(text) end end
    UI.ScheduleRefresh()
end
-- <summary>Create an offline documentation viewer that adjusts its scroll content to the text.</summary>
local extensionScrollSerial=0
local function scrollText(parent,x,y,right,bottom)
    extensionScrollSerial=extensionScrollSerial+1
    local scroll=CreateFrame("ScrollFrame","GRM335ExtensionScrollFrame"..tostring(extensionScrollSerial),parent,"UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
    scroll:SetPoint("BOTTOMRIGHT",parent,"BOTTOMRIGHT",right,bottom)
    local child=CreateFrame("Frame",nil,scroll)
    child:SetSize(640,1); scroll:SetScrollChild(child)
    local text=label(child,"",4,-4,620,12)
    local function layout()
        local width=math.max(220,scroll:GetWidth()-8)
        child:SetWidth(width); text:SetWidth(width-8)
        child:SetHeight(math.max(scroll:GetHeight(),text:GetStringHeight()+16))
    end
    scroll:SetScript("OnSizeChanged",layout)
    scroll.SetText=function(_,value) text:SetText(value or ""); layout(); scroll:SetVerticalScroll(0) end
    scroll.GetText=function() return text:GetText() end
    return scroll
end

local function snapshotLabel(item)
    return U.FormatDate(item.at,true).." | "..tostring(item.label or "Snapshot").." | "..tostring(#(item.rows or {})).." members"
end

local function refreshBackupWindow()
    local frame=E.backupFrame;if not frame or not frame:IsShown() then return end
    local items=B and B.List and B.List() or {}
    if E.backupSelected and not B.Get(E.backupSelected) then E.backupSelected=nil end
    if not E.backupSelected and items[1] then E.backupSelected=items[1].id end
    for index,row in ipairs(E.backupRows or {}) do
        local item=items[index]
        row.snapshotId=item and item.id or nil
        if item then row:SetText((item.id==E.backupSelected and "> " or "  ")..snapshotLabel(item));row:Show() else row:Hide() end
    end
    local selected=E.backupSelected and B.Get(E.backupSelected) or nil
    if not selected then E.backupPreview:SetText(__m("No note snapshot selected."));return end
    local diff,err=B.BuildDiff(selected.id)
    if not diff then E.backupPreview:SetText(tostring(err));return end
    local lines={"Snapshot: "..snapshotLabel(selected),"Digest: "..tostring(selected.digest or "-"),
        "Officer Notes captured: "..(selected.officerAvailable and "yes" or "no"),"","Changes vs current roster: "..tostring(#diff)}
    for index=1,math.min(40,#diff) do
        local item=diff[index];local changed={}
        if item.publicChanged then changed[#changed+1]="Guild" end
        if item.officerChanged then changed[#changed+1]="Officer" end
        lines[#lines+1]=item.name.." | "..table.concat(changed," + ")
    end
    if #diff>40 then lines[#lines+1]="... "..tostring(#diff-40).." more changed character(s)" end
    E.backupPreview:SetText(table.concat(lines,"\n"))
end

local function ensureBackupWindow()
    if E.backupFrame then return E.backupFrame end
    local frame=CreateFrame("Frame","GRM335NoteBackupsFrame",UIParent)
    frame:SetSize(900,540);frame:SetPoint("CENTER",UIParent,"CENTER",0,30);frame:SetFrameStrata("DIALOG");frame:SetClampedToScreen(true);frame:EnableMouse(true)
    GRM335.Style:Frame(frame);frame:SetBackdropColor(0.025,0.035,0.055,0.98);frame:Hide();table.insert(UISpecialFrames,frame:GetName())
    label(frame,__m("Native Guild / Officer Note backups"),18,-16,700,16)
    label(frame,__m("Snapshots are local rollback material and are never synchronized to guild peers."),18,-43,820,11)
    E.backupRows={}
    for index=1,10 do
        local row=button(frame,"",18,-75-(index-1)*32,385,function(self) E.backupSelected=self.snapshotId;refreshBackupWindow() end)
        row:SetHeight(28);E.backupRows[index]=row
    end
    E.backupPreview=scrollText(frame,420,-75,-32,86)
    button(frame,__m("Create snapshot"),18,-420,130,function()
        local snap,err=B.Create("Manual snapshot",true,false);message(snap~=nil,snap and "Native note snapshot saved" or err);if snap then E.backupSelected=snap.id end;refreshBackupWindow()
    end)
    local function restore(public,officer)
        if not E.backupSelected then message(false,"Select a snapshot");return end
        StaticPopup_Show("GRM335_RESTORE_NOTES",public and officer and "Guild + Officer Notes" or (public and "Guild Notes" or "Officer Notes"),nil,
            {id=E.backupSelected,public=public,officer=officer})
    end
    button(frame,__m("Restore Guild"),420,-465,120,function() restore(true,false) end)
    button(frame,__m("Restore Officer"),548,-465,125,function() restore(false,true) end)
    button(frame,__m("Restore both"),681,-465,115,function() restore(true,true) end)
    button(frame,__m("Close"),805,-465,70,function() frame:Hide() end)
    frame:SetScript("OnShow",refreshBackupWindow)
    E.backupFrame=frame
    UI.frames.noteBackups=frame
    return frame
end

-- <summary>Open the local native-note rollback history for an authorized editor.</summary>
function E.OpenBackups()
    if not P.IsEditor() then return false, "Only a guild note editor can open native note backups" end
    ensureBackupWindow():Show()
    return true
end

-- <summary>Build the compact shared Guild Setup page: protected readers, Main->Alt mapping and rollback safety.</summary>


-- <summary>Resolve the current selection through the permission-filtered inbox.</summary>
local function selectedRequest()
    for _,value in ipairs(Q.List()) do if value.id==E.requestId then return value end end
    return nil
end
-- <summary>Invoke a selected request action and display its bounded outcome.</summary>
local function requestAction(method,...)
    if not E.requestId then message(false,"Select a request"); return end
    local ok,err=method(E.requestId,...)
    message(ok,err)
end

-- <summary>Build the protected request inbox, verification and explicit decision controls.</summary>
local function createRequests(content)
    local tab=panel(content); UI.frames.contentTabs.REQUESTS=tab; E.requestTab=tab
    label(tab,__m("Whisper requests / officer approval"),14,-14,850,16)
    E.requestStatus=label(tab,"",14,-42,960)
    E.requestRows={}
    for index=1,10 do
        local row=button(tab,"",14,-76-(index-1)*38,380,function(self)
            E.requestId=self.requestId; E.RefreshRequests()
        end)
        row:SetHeight(34)
        E.requestRows[index]=row
    end
    button(tab,__m("Previous"),14,-464,100,function() E.requestPage=math.max(1,E.requestPage-1); E.RefreshRequests() end)
    button(tab,__m("Next"),123,-464,100,function() E.requestPage=E.requestPage+1; E.RefreshRequests() end)
    E.requestPageText=label(tab,"",237,-470,155,11)
    E.requestDetail=scrollText(tab,414,-76,-34,197)
    E.requestReason=edit(tab,414,-383,530,30,false)
    label(tab,__m("Internal rejection reason (not automatically whispered back)"),414,-367,550,10)
    E.approve=button(tab,__m("Approve..."),414,-426,110,function()
        if not E.requestId then return end
        local value=selectedRequest()
        if value then StaticPopup_Show("GRM335_APPROVE_REQUEST",value.sender,"?"..value.kind.." "..value.argument,value.id) end
    end)
    E.reject=button(tab,__m("Reject"),532,-426,90,function() requestAction(Q.Reject,E.requestReason:GetText()) end)
    E.baseline=button(tab,__m("Review current baseline"),630,-426,196,function() requestAction(Q.RefreshBaseline) end)
    E.takeover=button(tab,__m("Take ownership"),834,-426,138,function() requestAction(Q.TakeOwnership) end)
    E.verifyTarget=button(tab,__m("Verify target"),414,-464,125,function() requestAction(Q.Verify,"target",message) end)
    E.verifyMouse=button(tab,__m("Verify mouseover"),547,-464,145,function() requestAction(Q.Verify,"mouseover",message) end)
    E.verifyWho=button(tab,__m("Verify /who"),700,-464,118,function() requestAction(Q.Verify,"who",message) end)
    button(tab,__m("Whisper help"),826,-464,146,function() GRM335.OpenHelp("whisper") end)
    label(tab,__m("Verification never applies a request. Review and explicitly approve afterwards."),414,-510,560,11)
end

-- <summary>Refresh the paginated inbox and current request ownership controls.</summary>
function E.RefreshRequests()
    if not E.requestStatus then return end
    local allowed=P.Can("ApproveRequests")
    local all=Q.List()
    local pages=math.max(1,math.ceil(#all/10)); E.requestPage=math.min(E.requestPage,pages)
    local pending=0
    for _,value in ipairs(all) do if value.status=="pending" then pending=pending+1 end end
    E.requestStatus:SetText(allowed and (pending..__m(" pending | ")..#all..__m(" retained | only the assigned owner decides")) or __m("Read-only: this character cannot view the officer request inbox."))
    E.requestPageText:SetText(E.requestPage.." / "..pages)
    for index,row in ipairs(E.requestRows) do
        local value=all[(E.requestPage-1)*10+index]
        if value then
            row.requestId=value.id
            row:SetText(value.sender.." - ?"..value.kind.." "..value.argument.."\n"..value.status.." / "..value.owner)
            row:Show()
        else row.requestId=nil; row:Hide() end
    end
    local value=selectedRequest()
    local canAct=allowed and value and value.status=="pending"
    local owner=canAct and U.NormalizeName(value.owner)==U.NormalizeName(U.PlayerName())
    for _,control in ipairs({E.approve,E.reject,E.baseline,E.verifyTarget,E.verifyMouse,E.verifyWho}) do enable(control,owner==true) end
    enable(E.takeover,canAct==true)
    if not value then E.requestDetail:SetText(allowed and __m("Select a request.") or __m("No request data is available to this character.")); return end
    local key=GRM335.Roster.ResolveCharacterKey(value.sender)
    local record=key and GRM335.Roster.GetRecord(key)
    local lines={"Sender: "..value.sender,"Command: ?"..value.kind.." "..value.argument,"Owner: "..value.owner,
        "Status: "..value.status,"Result: "..tostring(value.result or ""),"", "Current addon/native values:"}
    if record then
        local pid=S.GetPersonIdForCharacter(key)
        lines[#lines+1]="Main: "..U.ShortName(S.GetMainKey(pid) or "")
        lines[#lines+1]="Profile: "..tostring(GRM335.Profile.BuildPublicNote(key) or "")
        lines[#lines+1]="Guild Note: "..tostring(record.publicNote or "")
        if GRM335.Roster.CanViewOfficerNotes() then lines[#lines+1]="Officer Note: "..tostring(record.officerNote or "") end
        if value.kind=="main" and GRM335.Roster.CanViewOfficerNotes() then
            local desired,err=GRM335.Profile.BuildOfficerRelationText(record.officerNote or "",value.argument=="none" and "" or value.argument)
            lines[#lines+1]="Planned Officer Note: "..tostring(desired or err)
        end
    else lines[#lines+1]="Unknown External sender: verification is required before creation." end
    lines[#lines+1]="\nNative writes need a successful permission check and unchanged source note."
    E.requestDetail:SetText(table.concat(lines,"\n"))
end

-- <summary>Add a public person-level Raid Note detail page without reusing native Officer Notes.</summary>
local function createRaidNote()
    local details=UI.frames.details
    if not details then return end
    local tab=CreateFrame("Frame",nil,details)
    tab:SetPoint("TOPLEFT",details,"TOPLEFT",8,-91); tab:SetPoint("BOTTOMRIGHT",details,"BOTTOMRIGHT",-8,8)
    UI.frames.detailPanels.RAIDNOTE=tab
    UI.frames.detailTabButtons.RAIDNOTE=button(details,__m("Raid Note"),440,-61,86,function() UI.ShowDetailTab("RAIDNOTE") end)
    label(tab,__m("Protected Raid Note"),10,-12,570,13)
    label(tab,__m("Addon-owned person-level note. Not the native Officer Note."),10,-39,570,11)
    E.raidText=edit(tab,10,-68,540,260,true)
    E.raidText:ClearAllPoints()
    E.raidText:SetPoint("TOPLEFT",tab,"TOPLEFT",10,-68)
    E.raidText:SetPoint("BOTTOMRIGHT",tab,"BOTTOMRIGHT",-10,66)
    E.raidSave=button(tab,__m("Save Raid Note"),10,-342,145,function()
        if not UI.selectedPersonId then return end
        local operation,err=S.SetPersonField(UI.selectedPersonId,"raidNote",E.raidText:GetText())
        message(operation~=nil,operation and "Raid Note saved" or err)
        E.raidText:ClearFocus()
    end)
    E.raidSave:ClearAllPoints(); E.raidSave:SetPoint("BOTTOMLEFT",tab,"BOTTOMLEFT",10,24)
    tab:SetScript("OnShow",E.RefreshRaidNote)
    tab:Hide()
end

-- <summary>Render the selected protected Raid Note and its current edit capability.</summary>
function E.RefreshRaidNote()
    if not E.raidText then return end
    if E.raidPerson~=UI.selectedPersonId or not E.raidText:HasFocus() then
        E.raidPerson=UI.selectedPersonId
        E.raidText:SetText(S.GetField(S.GetPerson(UI.selectedPersonId),"raidNote","") or "")
    end
    local allowed=P.Can("EditRaidNote") and UI.selectedPersonId~=nil
    enable(E.raidSave,allowed)
    E.raidText:EnableMouse(allowed); E.raidText:EnableKeyboard(allowed)
end

-- <summary>Discard view buffers which may have contained protected content before the rank change.</summary>
function UI.ClearSensitiveState()
    if GRM335.RulesUI then GRM335.RulesUI.Clear() end
    UI.selectedWarningId=nil
    for _,name in ipairs({"personNote","exportEdit"}) do
        local frame=UI.frames[name]
        if frame then frame:ClearFocus(); frame:SetText("") end
    end
    UI.exportParts={}; UI.exportPartIndex=0; UI.exportDetails=nil; UI.exportImportedParts={}
    for _,row in pairs(UI.characterRows or {}) do row.data=nil end
    for _,rows in ipairs({UI.warningRows or {},UI.auditRows or {},UI.rosterRows or {}}) do
        for _,row in pairs(rows) do if type(row)=="table" then row.data=nil; row.group=nil end end
    end
    for _,name in ipairs({"warningDialog","resolveDialog","characterMenu","externalDialog","noteBackups"}) do if UI.frames[name] then UI.frames[name]:Hide() end end
    for _,field in ipairs({"warningDetailTitle","warningDetailMeta","warningSummary","profileOfficerCurrent","profileOfficerPreview"}) do
        if UI.frames[field] then UI.frames[field]:SetText("") end
    end
    if UI.frames.warningDetailScroll then UI.frames.warningDetailScroll:SetGRMText("") end
    if E.raidText and not P.CanProtected() then E.raidText:ClearFocus(); E.raidText:SetText("") end
    for _,name in ipairs({"warningDialog","resolveDialog"}) do
        local dialog=UI.frames[name]
        if dialog then if dialog.reason then dialog.reason:SetText("") end; if dialog.category then dialog.category:SetText("") end end
    end
    if GameTooltip then GameTooltip:Hide() end
    if not P.Can("ApproveRequests") then
        E.requestId=nil
        if E.requestDetail then E.requestDetail:SetText("") end
        if E.requestReason then E.requestReason:SetText("") end
    end
    UI.ScheduleRefresh()
end

-- <summary>Apply action-specific capabilities to retained and new editing controls.</summary>
function E.ApplyControlRights()
    local frames=UI.frames
    local rights={savePrivateNote="EditPrivate",profileWritePublic="EditGuildNote",profileWriteAlt="ManageMainAlt",
        profileWriteAllAlts="ManageMainAlt",setMainButton="ManageMainAlt",linkButton="ManageMainAlt",unlinkButton="ManageMainAlt",
        addExternalButton="ManageMainAlt",warningAddButton="ManageWarnings",warningEditButton="ManageWarnings",
        warningResolveButton="ManageWarnings",warningDeleteButton="ManageWarnings",importButton="ManageMainAlt",
        tagAddButton="EditTags",tagRemoveButton="EditTags",tagClearButton="EditTags",
        profileSaveGearScore="EditProfile",profileClearGearScore="EditProfile",profileSaveOffGearScore="EditProfile",
        profileClearOffGearScore="EditProfile",profileSpecDropdown="EditProfile",profileOffSpecDropdown="EditProfile",
        profileProfession1Dropdown="EditProfile",profileProfession2Dropdown="EditProfile"}
    for field,cap in pairs(rights) do if frames[field] then enable(frames[field],P.Can(cap)) end end
    if frames.savePrivateNote then enable(frames.savePrivateNote,P.Can("EditPrivate") and UI.selectedPersonId~=nil) end
    for _,field in ipairs({"profileGearScoreInput","profileOffGearScoreInput"}) do
        if frames[field] then frames[field]:EnableMouse(P.Can("EditProfile")); frames[field]:EnableKeyboard(P.Can("EditProfile")) end
    end
    if frames.personNote then
        local can=P.Can("EditPrivate"); frames.personNote:EnableMouse(can); frames.personNote:EnableKeyboard(can)
        if not P.Can("ReadPrivate") then frames.personNote:SetText("") end
    end
    if frames.detailTabButtons and frames.detailTabButtons.WARNINGS then
        enable(frames.detailTabButtons.WARNINGS,P.Can("ReadWarnings"))
    end
    if frames.detailTabButtons and frames.detailTabButtons.RAIDNOTE then
        enable(frames.detailTabButtons.RAIDNOTE,P.CanProtected())
    end
    E.RefreshRaidNote()
end

-- <summary>Refresh the new panels under the currently effective guild policy.</summary>
function E.Refresh()
    if UI.currentTab=="HELP" then return
    elseif UI.currentTab=="REQUESTS" then E.RefreshRequests() end
    E.ApplyControlRights()
end

-- <summary>Attach the new lazy-created pages to the existing addon window.</summary>
function UI.CreateExtensions(content)
    createRequests(content); createRaidNote()
    if GRM335.RulesUI then GRM335.RulesUI.Create(content) end
    GRM335.On("REQUESTS_CHANGED",function() UI.ScheduleRefresh("REQUESTS") end)
    GRM335.On("PERMISSIONS_CHANGED",function() UI.ScheduleRefresh() end)
    GRM335.On("NOTE_BACKUPS_CHANGED",function() if E.backupFrame and E.backupFrame:IsShown() then refreshBackupWindow() end end)
end

StaticPopupDialogs.GRM335_RESTORE_NOTES={
    text="Restore %s from the selected GRM snapshot?\n\nCurrent values are captured again first. Any note that changes after this confirmation is skipped rather than overwritten.",
    button1="Restore",button2=CANCEL,timeout=0,whileDead=1,hideOnEscape=1,preferredIndex=3,
    OnAccept=function(self,data)
        data=data or self.data;if not data then return end
        local ok,err=B.Restore(data.id,data.public,data.officer,function(success,result) message(success,result);refreshBackupWindow() end)
        message(ok,err)
    end,
}

StaticPopupDialogs.GRM335_APPROVE_REQUEST={
    text="Approve the request from %s?\n\n%s\n\nThis can update addon relationships/profiles and queue a native guild note write.",
    button1="Approve",button2=CANCEL,timeout=0,whileDead=1,hideOnEscape=1,preferredIndex=3,
    OnAccept=function(self,data)
        local id=data or self.data
        if id then local ok,err=Q.Approve(id); message(ok,err) end
    end,
}
