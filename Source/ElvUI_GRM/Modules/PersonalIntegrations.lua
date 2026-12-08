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
 local f=X:TooltipScope();local spell,kind=R:TeachingSpell(id);local any=false
 if spell then
  local records={};for _,c in ipairs(P:Characters(nil,nil,f)) do local state=R:CollectionState(c,spell,kind);records[#records+1]=c.name..": "..state end
  tip:AddLine(marker..kind.." · "..(GetSpellInfo(spell) or (__m("spell:")..spell)),.46,.72,.91,true)
  for index=1,math.min(#records,8) do tip:AddLine(records[index],.7,.8,.9,true) end;any=true
 end
 for _,spell in ipairs(G.PersonalRecipeItems[id] or {}) do
  local ref=G.PersonalReference.skills[spell]
  if ref then
   tip:AddLine(marker..ref[1].." · "..T("Reference skill: ","Referencia skill: ")..ref[2],.46,.72,.91,true)
   local n=0;for _,c in ipairs(P:Characters(nil,nil,f)) do n=n+1;if n<=8 then tip:AddLine(c.name..": "..R:Knowledge(c,spell,ref[1],ref[2]),.7,.8,.9,true) end end;any=true
  end
 end
 if P:DB().settings.tooltipSources~=false then
  local rows=R:Sources(id)
  for index=1,math.min(3,#rows) do tip:AddLine(marker..rows[index].provider..": "..rows[index].source,.46,.72,.91,true);any=true end
  if #rows>3 then tip:AddLine("+"..(#rows-3)..T(" sources in Item sources"," forrás a Tárgyforrások nézetben"),.7,.8,.9,true) end
 end
 if any then tip:Show() end
end
function X:RebuildReferences(force)
 self.nodes={}
 for name,id in pairs(G.PersonalReference.nodes) do self.nodes[name]=id;local m=I.info[id];if m and m.known then self.nodes[m.name]=id end end
 local dirty,all=self.dirty,force~=false or self.full;self.dirty={};self.full=nil
 local live={};local steps=0
 local function yield() steps=steps+1;if coroutine.running() and steps%128==0 then coroutine.yield() end end
 for _,c in ipairs(P:Refresh()) do
  live[c.key]=true
  if all or dirty[c.key] or not self.questCache[c.key] then
   for id in pairs(self.questCache[c.key] or {}) do if self.quests[id] then self.quests[id][c.key]=nil;if not next(self.quests[id]) then self.quests[id]=nil end end;yield() end
   local raw=P:Source("Quests",c);local cache={};self.questCache[c.key]=cache
   for id,done in pairs(raw and raw.History or {}) do if done then cache[id]="Completed" end;yield() end
   for index=1,#(raw and raw.Quests or {}) do local _,link=P:Call("GetQuestLogInfo",c.key,index);local id=link and tonumber(link:match("quest:(%d+)"));if id then cache[id]="Active" end;yield() end
   for id,state in pairs(cache) do self.quests[id]=self.quests[id] or {};self.quests[id][c.key]=state;yield() end
  end
 end
 for key,cache in pairs(self.questCache) do if not live[key] then for id in pairs(cache) do if self.quests[id] then self.quests[id][key]=nil;if not next(self.quests[id]) then self.quests[id]=nil end end;yield() end;self.questCache[key]=nil end end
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
function X:Schedule(key,all) if key then self.dirty[key]=true end;if all then self.full=true end;self.pending=GetTime()+.5;frame:Show() end
for _,event in ipairs({"ADDON_LOADED","PLAYER_LOGIN","QUEST_LOG_UPDATE","QUEST_QUERY_COMPLETE"}) do frame:RegisterEvent(event) end
frame:SetScript("OnEvent",function(_,event)
 if event=="ADDON_LOADED" or event=="PLAYER_LOGIN" then X:Install();X:Schedule(nil,true) else X:Schedule(P:SelfKey()) end
end)
frame:SetScript("OnUpdate",function()
 if not X.job and X.pending and GetTime()>=X.pending then X.pending=nil;X.job=coroutine.create(function() X:RebuildReferences(false) end) end
 if X.job then
  local started=debugprofilestop and debugprofilestop() or 0
  for n=1,2 do local ok,err=coroutine.resume(X.job)
   if not ok then X.lastError=tostring(err);X.job=nil;break end
   if coroutine.status(X.job)=="dead" then X.job=nil;break end
   if debugprofilestop and debugprofilestop()-started>=2 then break end
  end
 end
 if not X.job and not X.pending then frame:Hide() end
end)
G.On("PERSONAL_INDEX_READY",function() X:Schedule() end)
local unrelatedXDomains={Stats=true,Achievements=true}
G.On("PERSONAL_UPDATED",function(_,key,metadataOnly,domain)
 if metadataOnly then return end
 -- Full/guild scope and unknown domains retain the original refresh path.
 if key and key~="guilds" and unrelatedXDomains[domain] then return end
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
