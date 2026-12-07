local function __m(value) local L=_G["ElvUI_GRM_DocumentationLocale"];return L and L:Source(value)or value end
-- <summary>Native target-rank dropdown, editable local rules, explicit previews and verified membership dates.</summary>
if not GRM335 or not GRM335.Enabled then return end
local U,S,R,P,G,M,F,UI=GRM335.Util,GRM335.Store,GRM335.Roster,GRM335.Permissions,GRM335.GuildStructure,GRM335.Membership,GRM335.Rules,GRM335.UI
local V={offset=0,fields={}}
GRM335.RulesUI=V
GRM335.Modules.RulesUI=true
local backdrop={bgFile="Interface\\Tooltips\\UI-Tooltip-Background",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",tile=true,tileSize=16,edgeSize=12,insets={left=3,right=3,top=3,bottom=3}}

-- <summary>Create an aligned text label using only original 3.3.5 frame methods.</summary>
local function label(parent,text,x,y,width)
    local field=parent:CreateFontString(nil,"OVERLAY","GameFontNormal");field:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
    field:SetWidth(width or 300);field:SetJustifyH("LEFT");field:SetJustifyV("TOP");GRM335.Style:Font(field);field:SetText(text or "");return field
end

-- <summary>Create a native form button with an explicit user action.</summary>
local function button(parent,text,x,y,width,fn)
    local field=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate");field:SetSize(width,24)
    field:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y);field:SetText(text);GRM335.Style:Control(field);field:SetScript("OnClick",fn);return field
end

-- <summary>Create a bounded form input; no note text is broadcast by this UI.</summary>
local function edit(parent,x,y,width,max)
    local field=CreateFrame("EditBox",nil,parent);field:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y);field:SetSize(width,24)
    field:SetFontObject(ChatFontNormal);field:SetAutoFocus(false);field:SetMaxLetters(max or 120);field:SetTextInsets(6,6,3,3)
    GRM335.Style:Control(field);field:SetBackdropColor(0.02,0.025,0.04,0.8)
    field:SetScript("OnEscapePressed",function(self) self:ClearFocus() end);return field
end

-- <summary>Create a labeled checkbox.</summary>
local function check(parent,text,x,y)
    local field=CreateFrame("CheckButton",nil,parent,"UICheckButtonTemplate");field:SetSize(24,24);field:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
    GRM335.Style:Control(field);label(parent,text,x+27,y-5,280);return field
end

-- <summary>Display an operation result and refresh the current page.</summary>
local function result(ok,text)
    if text then if ok then GRM335.Print(text) else GRM335.Error(text) end end
    V.preview=nil;UI.ScheduleRefresh()
end

-- <summary>Return choices with native indices; source filters optionally include all ranks.</summary>
local function ranks(all)
    local choices={};if all then choices[1]={value="",label="All ranks"} end
    for _,rank in ipairs(R.GetRankChoices()) do choices[#choices+1]={value=rank.index,label=rank.name} end
    return choices
end

-- <summary>Create a rules dropdown with a local selection callback.</summary>
local function choice(parent,key,x,y,width,values)
    local field=UI.CreateChoiceDropdown(parent,width,24,x,y,values,function(value,item)
        V.fields[key].value=value
    end)
    V.fields[key]=field;return field
end

-- <summary>Refresh the immutable native rank target preview and indicate an automatic-mapping exception.</summary>
local function refreshRankSelector()
    local frame=V.rankFrame;if not frame or not frame:IsShown() then return end
    local record=R.GetRecord(frame.character)
    if not S.IsLiveGuild() or not P.IsEditor() or frame.guildKey~=GRM335.State.guildKey or frame.generation~=GRM335.State.contextGeneration or not record then frame:Hide();return end
    frame.subtitle:SetText(record.name..__m(" | Current: ")..tostring(record.rankName or "Unknown"))
    local desired=tonumber(frame.dropdown:GetGRMValue());local mapped=G.GetDesiredAltRank(frame.character)
    frame.notice:SetText(mapped and desired and mapped~=desired
        and (__m("Automatic Alt mapping: ")..R.GetRankName(mapped)..__m(". Applying another rank creates a local exception until the main/mapping changes."))
        or __m("One native rank step at a time. The next step waits for the actual server rank."))
    frame.progress:SetText(G.GetStatus().status)
    local allowed=not G.running and desired and G.CanTargetRank(frame.character,desired)
    if allowed then frame.apply:Enable() else frame.apply:Disable() end
end

-- <summary>Open a target-rank dropdown and one explicit Apply action in place of repeated up/down clicks.</summary>
function UI.OpenRankSelector(character)
    if not S.IsLiveGuild() or not P.IsEditor() then return false,"Current guild Editor required" end
    local record=R.GetRecord(character);if not record or record.status~="member" then return false,"Current guild character required" end
    if not V.rankFrame then
        local frame=CreateFrame("Frame","GRM335RankSelector",UIParent);V.rankFrame=frame
        frame:SetSize(430,276);frame:SetPoint("CENTER",UIParent,"CENTER",0,0);frame:SetFrameStrata("DIALOG");frame:SetFrameLevel(70)
        GRM335.Style:Frame(frame);frame:SetBackdropColor(0.025,0.035,0.055,0.98);frame:Hide();table.insert(UISpecialFrames,frame:GetName())
        label(frame,__m("Choose guild rank"),16,-16,390);frame.subtitle=label(frame,"",16,-42,390)
        frame.dropdown=UI.CreateChoiceDropdown(frame,390,26,16,-72,function()
            local values={}
            for _,rank in ipairs(R.GetRankChoices()) do if G.CanTargetRank(frame.character,rank.index) then values[#values+1]={value=rank.index,label=rank.name} end end
            return values
        end,function() refreshRankSelector() end)
        frame.notice=label(frame,"",16,-112,390);frame.notice:SetHeight(64)
        frame.progress=label(frame,"",16,-178,390);frame.progress:SetHeight(42)
        frame.apply=button(frame,__m("Apply rank"),16,-235,120,function()
            local ok,err=G.QueueRank(frame.character,tonumber(frame.dropdown:GetGRMValue()),function(success,message) result(success,message);refreshRankSelector() end)
            result(ok,err);refreshRankSelector()
        end)
        button(frame,__m("Stop"),144,-235,90,function() G.Cancel("Stopped by the user");refreshRankSelector() end)
        button(frame,__m("Close"),310,-235,100,function() frame:Hide() end)
    end
    local frame=V.rankFrame;frame.character=record.key;frame.guildKey=GRM335.State.guildKey;frame.generation=GRM335.State.contextGeneration
    frame.dropdown:SetGRMValue(record.rankIndex,record.rankName);frame:Show();refreshRankSelector();return true
end

-- <summary>Populate all editable rule conditions without changing the stored definition.</summary>
local function loadRule(rule)
    rule=rule or {name="New rule",action="promote",characters="all",noteScope="none",levelMin=1,levelMax=80}
    V.ruleId=rule.id;V.editorGuild=GRM335.State.guildKey;V.editorGeneration=GRM335.State.contextGeneration
    V.fields.name:SetText(rule.name);V.fields.enabled:SetChecked(rule.enabled)
    for _,key in ipairs({"action","characters","noteScope"}) do
        V.fields[key].value=rule[key];V.fields[key]:SetGRMValue(rule[key],({promote="Promote",demote="Demote",kick="Remove",all="All characters",main="Mains only",alt="Alts only",none="No note filter",public="Guild Note",officer="Officer Note",raid="Raid Note",private="Private Note"})[rule[key]])
    end
    for _,key in ipairs({"sourceRank","targetRank"}) do
        V.fields[key].value=rule[key];V.fields[key]:SetGRMValue(rule[key],rule[key]~=nil and R.GetRankName(rule[key]) or (key=="sourceRank" and "All ranks" or "Choose target"))
    end
    for _,key in ipairs({"minDaysAtRank","minDaysInGuild","minOfflineDays","levelMin","levelMax"}) do V.fields[key]:SetText(tostring(rule[key] or 0)) end
    V.fields.personActivity:SetChecked(rule.personActivity~=false);V.fields.noteEmpty:SetChecked(rule.noteEmpty)
    V.fields.noteMatch:SetText(rule.noteMatch or "")
    local names={};for key in pairs(rule.exceptions or {}) do local record=R.GetRecord(key);names[#names+1]=record and record.name or key end
    table.sort(names);V.fields.exceptions:SetText(table.concat(names,", "));V.preview=nil
end

-- <summary>Read and validate the edited form before saving a local rule.</summary>
local function saveRule()
    if V.editorGuild~=GRM335.State.guildKey or V.editorGeneration~=GRM335.State.contextGeneration then result(false,"Guild context changed; reload the rule editor");return end
    local draft={id=V.ruleId,name=V.fields.name:GetText(),enabled=V.fields.enabled:GetChecked(),exceptions={}}
    for _,key in ipairs({"action","characters","noteScope"}) do draft[key]=V.fields[key].value end
    for _,key in ipairs({"sourceRank","targetRank"}) do draft[key]=tonumber(V.fields[key].value) end
    for _,key in ipairs({"minDaysAtRank","minDaysInGuild","minOfflineDays","levelMin","levelMax"}) do
        local value=V.fields[key]:GetText();if value~="" and not tonumber(value) then result(false,"Numeric conditions must contain numbers");return end
        draft[key]=tonumber(value)
    end
    draft.personActivity=V.fields.personActivity:GetChecked();draft.noteEmpty=V.fields.noteEmpty:GetChecked();draft.noteMatch=V.fields.noteMatch:GetText()
    for name in V.fields.exceptions:GetText():gmatch("[^,;]+") do
        local key=R.ResolveCharacterKey(U.Trim(name));if not key then result(false,"Unknown exception character: "..U.Trim(name));return end
        draft.exceptions[key]=true
    end
    local ok,id=F.Save(draft);if ok then V.ruleId=id end;result(ok,ok and "Local rule saved" or id)
end

-- <summary>Render the reviewed actions and reasons without editing or sending any guild operation.</summary>
local function previewText(plan)
    local lines={"Local rule preview", ""}
    if not plan then return "Press Preview to evaluate saved, enabled rules." end
    for _,item in ipairs(plan.items) do
        local names={};for _,rule in ipairs(item.rules) do names[#names+1]=rule.name end
        lines[#lines+1]=item.name..": "..item.action..(item.targetRank and " -> "..R.GetRankName(item.targetRank) or "")
        lines[#lines+1]="  "..table.concat(names,"; ")
    end
    for _,item in ipairs(plan.conflicts) do
        local names={};for _,rule in ipairs(item.rules) do names[#names+1]=rule.name end
        lines[#lines+1]="CONFLICT (excluded): "..item.name.." - "..table.concat(names,"; ")
    end
    for _,item in ipairs(plan.skipped) do lines[#lines+1]="SKIP: "..item.name.." - "..item.reason end
    lines[#lines+1]="";lines[#lines+1]=#plan.items.." actions; "..#plan.conflicts.." conflicts; "..#plan.skipped.." skipped conditions"
    return table.concat(lines,"\n")
end

-- <summary>Create the scrollable rule manager and date editor once the main addon window opens.</summary>
function V.Create(content)
    local tab=CreateFrame("Frame",nil,content);tab:SetAllPoints(content);UI.frames.contentTabs.RULES=tab;V.tab=tab
    label(tab,__m("Rules / reviewed guild operations"),14,-14,900);V.status=label(tab,"",14,-37,980)
    local scroll=CreateFrame("ScrollFrame","GRM335RulesScroll",tab,"UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT",tab,"TOPLEFT",8,-60);scroll:SetPoint("BOTTOMRIGHT",tab,"BOTTOMRIGHT",-30,8)
    local body=CreateFrame("Frame",nil,scroll);body:SetSize(970,710);scroll:SetScrollChild(body)
    label(body,__m("Saved local rules"),8,-4,220);V.rows={}
    for index=1,12 do
        local row=button(body,"",8,-30-(index-1)*28,212,function(self) if self.rule then loadRule(self.rule);V.Refresh() end end)
        V.rows[index]=row
    end
    button(body,__m("Previous"),8,-373,100,function() V.offset=math.max(0,V.offset-12);V.Refresh() end)
    button(body,__m("Next"),120,-373,100,function() V.offset=V.offset+12;V.Refresh() end)
    V.new=button(body,__m("New rule"),8,-410,100,function() loadRule();V.Refresh() end)
    V.delete=button(body,__m("Delete"),120,-410,100,function() if V.ruleId then local ok,err=F.Delete(V.ruleId);if ok then loadRule() end;result(ok,err) end end)
    V.templates=button(body,__m("Add disabled examples"),8,-444,212,function() local ok,err=F.AddTemplates();result(ok,err) end)
    label(body,__m("Rules and verified dates are local to this guild/client. Use one officer executor. Nothing runs automatically."),8,-490,212):SetHeight(100)
    label(body,__m("Rule name"),240,-4,345);V.fields.name=edit(body,240,-24,345,80)
    choice(body,"action",240,-60,155,{{value="promote",label="Promote"},{value="demote",label="Demote"},{value="kick",label="Remove"}})
    V.fields.enabled=check(body,"Enabled",407,-61)
    label(body,__m("Source rank"),240,-99,160);label(body,__m("Target rank"),415,-99,160)
    choice(body,"sourceRank",240,-120,165,function() return ranks(true) end);choice(body,"targetRank",415,-120,170,function() return ranks(false) end)
    for index,item in ipairs({{"minDaysAtRank","Minimum days at rank"},{"minDaysInGuild","Minimum days in guild"},{"minOfflineDays","Minimum offline days"}}) do
        local y=-161-(index-1)*32;label(body,item[2],240,y-5,260);V.fields[item[1]]=edit(body,515,y,70,4)
    end
    V.fields.personActivity=check(body,"Require every linked character inactive",240,-260)
    label(body,__m("Level range"),240,-299,120);V.fields.levelMin=edit(body,355,-294,52,2);V.fields.levelMax=edit(body,415,-294,52,2)
    choice(body,"characters",240,-332,345,{{value="all",label="All characters"},{value="main",label="Mains only"},{value="alt",label="Alts only"}})
    choice(body,"noteScope",240,-368,345,{{value="none",label="No note filter"},{value="public",label="Guild Note"},{value="officer",label="Officer Note"},{value="raid",label="Raid Note"},{value="private",label="Private Note"}})
    label(body,__m("Note contains (literal text, case insensitive)"),240,-402,345);V.fields.noteMatch=edit(body,240,-424,345,120)
    V.fields.noteEmpty=check(body,"Require an empty note instead",240,-454)
    label(body,__m("Exceptions: character names, comma separated"),240,-494,345);V.fields.exceptions=edit(body,240,-516,345,240)
    V.save=button(body,__m("Save rule"),240,-552,345,saveRule)
    label(body,__m("Verified dates for current membership (YYYY-MM-DD)"),240,-596,345)
    V.dateName=edit(body,240,-620,345,12);label(body,__m("Character name"),600,-625,340)
    V.joinDate=edit(body,240,-652,165,10);V.rankDate=edit(body,415,-652,170,10)
    V.saveDates=button(body,__m("Save dates"),600,-652,165,function() local ok,err=M.SetDates(V.dateName:GetText(),V.joinDate:GetText(),V.rankDate:GetText());result(ok,err) end)
    label(body,__m("Join date / current rank date. Blank means unknown."),240,-687,640)
    label(body,__m("Action preview"),610,-4,340)
    local preview=CreateFrame("ScrollFrame","GRM335RulePreviewScroll",body,"UIPanelScrollFrameTemplate")
    preview:SetPoint("TOPLEFT",body,"TOPLEFT",610,-30);preview:SetSize(320,435)
    local child=CreateFrame("Frame",nil,preview);child:SetSize(310,435);preview:SetScrollChild(child)
    V.previewLabel=label(child,"",4,-4,302)
    V.previewScroll=preview;V.previewChild=child
    V.previewButton=button(body,__m("Preview"),610,-490,100,function() local plan,err=F.BuildPlan();V.preview=plan;if not plan then result(false,err) else V.Refresh() end end)
    V.execute=button(body,__m("Execute..."),718,-490,100,function()
        if not V.preview then result(false,"Build and review a preview first");return end
        local hasKick=false;for _,item in ipairs(V.preview.items) do if item.action=="kick" then hasKick=true end end
        if hasKick then
            local names={};for _,item in ipairs(V.preview.items) do if item.action=="kick" then names[#names+1]=item.name end end
            StaticPopup_Show("GRM335_EXECUTE_RULE_REMOVALS",table.concat(names,", "),nil,{plan=V.preview})
        else local ok,err=F.Execute(V.preview,false);result(ok,err) end
    end)
    V.stop=button(body,__m("Stop"),826,-490,104,function() F.Cancel("Stopped by the user");V.Refresh() end)
    loadRule();tab:Hide()
    GRM335.On("RULES_CHANGED",function() UI.ScheduleRefresh("RULES") end)
    GRM335.On("MEMBERSHIP_CHANGED",function() V.preview=nil;UI.ScheduleRefresh("RULES") end)
    GRM335.On("GUILD_STRUCTURE_CHANGED",refreshRankSelector)
end

-- <summary>Clear protected filters, plans and member dates immediately on permission or guild changes.</summary>
function V.Clear()
    V.preview=nil;V.ruleId=nil;V.editorGuild=nil;V.editorGeneration=nil;V.dateCharacter=nil
    if V.rankFrame then V.rankFrame:Hide() end
    for _,field in pairs(V.fields) do if field.ClearFocus then field:ClearFocus() end;if field.SetText then field:SetText("") end end
    for _,field in ipairs({V.dateName,V.joinDate,V.rankDate}) do if field then field:ClearFocus();field:SetText("") end end
    if V.previewLabel then V.previewLabel:SetText("") end
    for _,row in ipairs(V.rows or {}) do row.rule=nil;row:SetText("") end
    if UI.frames.choiceMenu then UI.frames.choiceMenu:Hide() end
end

-- <summary>Refresh local rule state while keeping edits stable and enforcing current native permissions.</summary>
function V.Refresh()
    refreshRankSelector()
    if UI.currentTab~="RULES" or not V.tab then return end
    local allowed=S.IsLiveGuild() and P.IsEditor()
    local editable=allowed and not F.running
    local rules=allowed and F.List() or {};V.offset=math.min(V.offset,math.max(0,math.floor((#rules-1)/12)*12))
    for index,row in ipairs(V.rows) do
        row.rule=rules[V.offset+index]
        if row.rule then row:SetText((row.rule.enabled and __m("[on] ") or __m("[off] "))..row.rule.name);row:Show() else row:Hide() end
    end
    for _,field in ipairs({V.new,V.delete,V.templates,V.save,V.saveDates,V.previewButton,V.execute}) do if editable then field:Enable() else field:Disable() end end
    for _,field in pairs(V.fields) do
        if field.Enable and field.Disable then if editable then field:Enable() else field:Disable() end end
        if field.EnableMouse then field:EnableMouse(editable) end;if field.EnableKeyboard then field:EnableKeyboard(editable) end
    end
    for _,field in ipairs({V.dateName,V.joinDate,V.rankDate}) do field:EnableMouse(editable);field:EnableKeyboard(editable) end
    if not allowed then V.Clear();V.status:SetText(__m("Current guild Editor permission required; rule filters and previews are private."));return end
    if V.editorGuild~=GRM335.State.guildKey or V.editorGeneration~=GRM335.State.contextGeneration then loadRule() end
    V.status:SetText(F.GetStatus().status)
    V.previewLabel:SetText(previewText(V.preview));V.previewChild:SetHeight(math.max(435,V.previewLabel:GetStringHeight()+12))
    if not V.dateName:HasFocus() and V.dateName:GetText()=="" and UI.selectedCharacterKey then
        local record=R.GetRecord(UI.selectedCharacterKey);if record and record.status=="member" then V.dateName:SetText(record.name) end
    end
    local key=R.ResolveCharacterKey(V.dateName:GetText())
    if key and key~=V.dateCharacter and not V.joinDate:HasFocus() and not V.rankDate:HasFocus() then
        V.dateCharacter=key;local dates=M.Get(key)
        V.joinDate:SetText(dates.joinedAt and date("%Y-%m-%d",dates.joinedAt) or "")
        V.rankDate:SetText(dates.rankSince and date("%Y-%m-%d",dates.rankSince) or "")
    end
end

StaticPopupDialogs.GRM335_EXECUTE_RULE_REMOVALS={
    text="Remove these guild characters from the reviewed rule preview?\n\n%s\n\nGuild removal cannot be undone by a note backup. Other reviewed rank actions will also run.",
    button1="Execute reviewed list",button2=CANCEL,timeout=0,whileDead=1,hideOnEscape=1,preferredIndex=3,
    OnAccept=function(self,data) data=data or self.data;if data then local ok,err=F.Execute(data.plan,true);result(ok,err) end end,
}
