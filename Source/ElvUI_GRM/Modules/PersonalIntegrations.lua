local function __m(value) local L=_G["ElvUI_GRM_DocumentationLocale"];return L and L:Source(value)or value end
if not GRM335 or not GRM335.Enabled then return end
local G,P,I,R=GRM335,GRM335.Personal,GRM335.PersonalIndex,GRM335.PersonalProviders
local X={quests={},nodes={},questCache={},dirty={}};G.PersonalIntegrations=X
local function T(a,b) return G.Translate(a,b) end
local marker="|cff76b8e7GRM|r · "
function X:TooltipScope()
 local s=P:DB().settings
 return {tooltip=true,realm=not s.tooltipAllRealms and GetRealmName() or nil,account=s.tooltipCurrentAccount and "Default" or nil,faction=s.tooltipCurrentFaction and UnitFactionGroup("player") or nil}
end
local function has(tip,text)
 local name=tip.GetName and tip:GetName();if not name then return false end
 for index=1,tip:NumLines() do local f=_G[name.."TextLeft"..index];if f and f:GetText() and f:GetText():find(text,1,true) then return true end end;return false
end
local oldTooltip=I.Tooltip
function I:Tooltip(tip)
 oldTooltip(self,tip)
 if P:DB().settings.itemTooltips==false or not self.ready or has(tip,marker) then return end
 local _,link=tip:GetItem();local id=link and tonumber(link:match("item:(%d+)"));if not id then return end
 local verbose=P:DB().settings.itemTooltipDetail~="compact"
 local f=X:TooltipScope();local spell,kind=R:TeachingSpell(id);local any=false
 if spell then
  local records={};for _,c in ipairs(P:Characters(nil,nil,f)) do local state=R:CollectionState(c,spell,kind);records[#records+1]=c.name..": "..state end
  tip:AddLine(marker..kind.." · "..(GetSpellInfo(spell) or (__m("spell:")..spell)),.46,.72,.91,true)
  if verbose then for index=1,math.min(#records,8) do tip:AddLine(records[index],.7,.8,.9,true) end
  else tip:AddLine(#records..T(" observed characters; details in GRM"," megfigyelt karakter; részletek a GRM-ben"),.7,.8,.9,true)end;any=true
 end
 for _,spell in ipairs(G.PersonalRecipeItems[id] or {}) do
  local ref=G.PersonalReference.skills[spell]
  if ref then
   tip:AddLine(marker..ref[1].." · "..T("Reference skill: ","Referencia skill: ")..ref[2],.46,.72,.91,true)
   local n=0;for _,c in ipairs(P:Characters(nil,nil,f)) do n=n+1;if verbose and n<=8 then tip:AddLine(c.name..": "..R:Knowledge(c,spell,ref[1],ref[2]),.7,.8,.9,true) end end
   if not verbose then tip:AddLine(n..T(" observed characters; details in GRM"," megfigyelt karakter; részletek a GRM-ben"),.7,.8,.9,true)end;any=true
  end
 end
 if P:DB().settings.tooltipSources~=false then
  local rows=R:Sources(id)
  for index=1,math.min(3,#rows) do tip:AddLine(marker..rows[index].provider..": "..rows[index].source,.46,.72,.91,true);any=true end
  if #rows>3 then tip:AddLine("+"..(#rows-3)..T(" sources in Item sources"," forrás a Itemforrások nézetben"),.7,.8,.9,true) end
 end
 if any then tip:Show() end
end
function X:RebuildReferences(force)
 local dirty,all=self.dirty,force~=false or self.full;self.dirty={};self.full=nil
 self.activeDirty=dirty;self.activeFull=all
 local live={};local steps=0
 local function yield() steps=steps+1;if coroutine.running() and steps%128==0 then coroutine.yield() end end
 local nodes={}
 for name,id in pairs(G.PersonalReference.nodes) do nodes[name]=id;local m=I.info[id];if m and m.known then nodes[m.name]=id end;yield() end
 local characters=P:Refresh();local changed=false;local updates={}
 for _,c in ipairs(characters) do
  live[c.key]=true
  if all or dirty[c.key] or not self.questCache[c.key] then
   local raw=P:Source("Quests",c);local cache={}
   for id,done in pairs(raw and raw.History or {}) do if done then cache[id]="Completed" end;yield() end
   for index=1,#(raw and raw.Quests or {}) do local _,link=P:Call("GetQuestLogInfo",c.key,index);local id=link and tonumber(link:match("quest:(%d+)"));if id then cache[id]="Active" end;yield() end
   local old=self.questCache[c.key];local equal=old~=nil
   for id,state in pairs(cache) do if not old or old[id]~=state then equal=false end;yield() end
   if equal then for id in pairs(old) do if cache[id]==nil then equal=false end;yield() end end
   if not equal then updates[c.key]=cache;changed=true end
  end;yield()
 end
 for key in pairs(self.questCache) do if not live[key] then changed=true end;yield() end
 local quests,questCache=self.quests,self.questCache
 if changed then
  quests={};questCache={}
  for id,characters in pairs(self.quests) do quests[id]=characters;yield() end
  for key,cache in pairs(self.questCache) do questCache[key]=cache;yield() end
  -- Clone only touched reverse rows; published tables stay intact across yields/errors.
  local touched={}
  local function set(id,key,state)
   local row=quests[id]
   if not touched[id] then
    local copy={};for character,value in pairs(row or {}) do copy[character]=value;yield() end
    row=copy;touched[id]=true
   end
   row=row or {};row[key]=state;quests[id]=next(row) and row or nil
  end
  for key,cache in pairs(updates) do
   for id in pairs(questCache[key] or {}) do set(id,key,nil);yield() end
   questCache[key]=cache
   for id,state in pairs(cache) do set(id,key,state);yield() end
  end
  for key,cache in pairs(questCache) do if not live[key] then
   for id in pairs(cache) do set(id,key,nil);yield() end;questCache[key]=nil
  end end
 end
 self.nodes=nodes;self.quests=quests;self.questCache=questCache
 self.activeDirty=nil;self.activeFull=nil
end
function X:NodeTooltip(tip)
 if P:DB().settings.nodeTooltips==false or P:DB().settings.itemTooltips==false or not I.ready or has(tip,marker) then return end
 local name=tip:GetName();local first=name and _G[name.."TextLeft1"];local id=first and self.nodes[first:GetText()];if not id then return end
 local n=I:Counts(id,self:TooltipScope());if n then tip:AddLine(marker..T("Saved herb / ore stock: ","Mentett herb / ore készlet: ")..n.total,.46,.72,.91,true);tip:Show() end
end
function X:QuestTooltip(tip,link)
 if P:DB().settings.itemTooltips==false or has(tip,marker) then return end
 local id=type(link)=="string" and tonumber(link:match("quest:(%d+)"));if not id then return end
 local list={};for key,state in pairs(self.quests[id] or {}) do local c=P:Get(key);if c and P:Matches(c,self:TooltipScope()) then list[#list+1]=c.name..": "..state end end;table.sort(list)
 if #list>0 then tip:AddLine(marker..T("Quest on own characters","Quest a saját karaktereken"),.46,.72,.91,true);for n=1,math.min(#list,8) do tip:AddLine(list[n],.7,.8,.9,true) end;tip:Show() end
end
function X:Install()
 self:UpdateBindings()
 local lw=_G.LinkWrangler
 if lw and lw.RegisterCallback and not self.lw then
  local ok=pcall(lw.RegisterCallback,"ElvUI_GRM",function(tip) if tip and tip.GetItem then I:Tooltip(tip) end end,"refresh");self.lw=ok
 end
 local broker=LibStub and LibStub("LibDataBroker-1.1",true)
 if broker and not self.broker then self.broker=broker:NewDataObject("ElvUI_GRM",{type="launcher",text="GRM",icon="Interface\\Icons\\INV_Misc_Note_05",OnClick=function(_,which)
  if which=="RightButton" then G.OpenOptions("personal") else G.UI.Show();G.UI.ShowTab("PERSONAL") end
 end,OnTooltipShow=function(tip) tip:AddLine("GRM");tip:AddLine(T("Left: own characters · right: options","Bal: saját karakterek · jobb: beállítások")) end}) end
end
local frame=CreateFrame("Frame");frame:Hide();X.frame=frame
function X:Schedule(key,all)
 if key then self.dirty[key]=true end;if all then self.full=true end
 local clock=GetTime();self.pendingSince=self.pendingSince or clock
 self.pending=math.min(clock+.5,self.pendingSince+1);frame:Show()
end
for _,event in ipairs({"ADDON_LOADED","PLAYER_LOGIN","QUEST_LOG_UPDATE","QUEST_QUERY_COMPLETE"}) do frame:RegisterEvent(event) end
frame:SetScript("OnEvent",function(_,event)
 if event=="ADDON_LOADED" or event=="PLAYER_LOGIN" then X:Install();X:Schedule(nil,true) else X:Schedule(P:SelfKey()) end
end)
frame:SetScript("OnUpdate",function()
 if not X.job and X.pending and GetTime()>=X.pending then
  X.pending=nil;X.pendingSince=nil;X.job=coroutine.create(function() X:RebuildReferences(false) end)
 end
 if X.job then
  local started=debugprofilestop and debugprofilestop() or 0
  for n=1,2 do local ok,err=coroutine.resume(X.job)
   if not ok then
    X.lastError=tostring(err)
    for key in pairs(X.activeDirty or {}) do X.dirty[key]=true end
    X.full=X.full or X.activeFull;X.activeDirty=nil;X.activeFull=nil
    X.job=nil;break
   end
   if coroutine.status(X.job)=="dead" then X.job=nil;break end
   if debugprofilestop and debugprofilestop()-started>=2 then break end
  end
 end
 if not X.job and not X.pending then frame:Hide() end
end)
G.On("PERSONAL_INDEX_READY",function() X:Schedule() end)
local unrelatedXDomains={Stats=true,Achievements=true}
local cachedXDomains={Containers=true,Inventory=true}
G.On("PERSONAL_UPDATED",function(_,key,metadataOnly,domain)
 if metadataOnly then return end
 -- Full/guild scope and unknown domains retain the original refresh path.
 if key and key~="guilds" and (unrelatedXDomains[domain] or (cachedXDomains[domain] and X.questCache[key])) then return end
 X:Schedule(key~="guilds" and key or nil,not key)
end)
if GameTooltip and GameTooltip.HookScript then GameTooltip:HookScript("OnShow",function(self) X:NodeTooltip(self) end) end
if hooksecurefunc and ItemRefTooltip and ItemRefTooltip.SetHyperlink then hooksecurefunc(ItemRefTooltip,"SetHyperlink",function(self,link) X:QuestTooltip(self,link) end) end
G.OpenPersonal=function() G.UI.Show();G.UI.ShowTab("PERSONAL") end
G.SearchPersonal=function(query) G.OpenPersonal();G.PersonalUI:Jump("search",nil,tostring(query or "")) end
function X:UpdateBindings()
 _G.BINDING_HEADER_ELVUIGRM="Mortoize's GRM"
 _G.BINDING_NAME_GRM335_PERSONAL="GRM: "..T("Own characters","Saját karakterek")
 _G.BINDING_NAME_GRM335_TOGGLE="GRM: "..T("Toggle window","Ablak megnyitása / bezárása")
end
X:UpdateBindings()
