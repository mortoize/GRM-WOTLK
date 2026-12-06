if not GRM335 or not GRM335.Enabled then return end
local G,P=GRM335,GRM335.Personal
local function T(a,b) return G.Translate(a,b) end
local old=G.BuildPersonalOptions
function G.BuildPersonalOptions()
 local options=old();local a=options.args
 a.mailBody.get=function() return G.PersonalNative:BodyEnabled() end
 a.mailBody.set=function(_,v) G.PersonalNative:SetMailBody(v) end
 a.mailBody.disabled=nil
 for index,row in ipairs({{"tooltipCurrentAccount","Tooltip: current account only","Tooltip: csak az aktuális account"},{"tooltipCurrentFaction","Tooltip: current faction only","Tooltip: csak az aktuális faction"},{"tooltipGuildBanks","Tooltip: include saved guild banks","Tooltip: mentett guildbankok beszámítása"},{"tooltipSources","Tooltip: item / recipe sources","Tooltip: tárgy- / receptforrások"},{"nodeTooltips","Gathering node stock counters","Gyűjtési node készletszámlálói"}}) do
  local key=row[1];local on=key=="tooltipSources" or key=="nodeTooltips"
  a[key]={type="toggle",order=11+index,width="full",name=function() return T(row[2],row[3]) end,get=function() local value=P:DB().settings[key];if value==nil then return on end;return value end,set=function(_,v) P:DB().settings[key]=v end}
 end
 a.opacity={type="range",order=20,min=.4,max=1,step=.05,name=function() return T("Window opacity","Ablak átlátszatlansága") end,get=function() return P:DB().settings.opacity or 1 end,set=function(_,v) P:DB().settings.opacity=v;if G.UI.frames.main then G.UI.frames.main:SetAlpha(v) end end}
 a.reminders={type="group",order=30,name=function() return T("Local reminders","Helyi figyelmeztetések") end,args={
  enabled={type="toggle",order=1,width="full",name=function() return T("Enable GRM reminders","GRM-figyelmeztetések bekapcsolása") end,get=function() return G.PersonalWarnings:Settings().enabled end,set=function(_,v) G.PersonalWarnings:Settings().enabled=v;if v then P:Call("SetOption","DataStore_Mails","CheckMailExpiry",0) end;G.PersonalWarnings:Schedule() end},
  description={type="description",order=2,name=function() return T("Hours before the event, separated by commas. 0 means expiry / ready. Empty disables that type. At most eight thresholds; repeated login notices are suppressed. Combat notices wait until combat ends. Enabling this disables the old DataStore mail reminder to prevent duplicates.","Esemény előtti órák, vesszővel elválasztva. 0 = lejárat / elkészült. Üres = az adott típus kikapcsolva. Legfeljebb nyolc küszöb; új belépéskor nem ismétli a korábbi jelzést. Harcban a jelzés vár a harc végéig. Bekapcsolva letiltja a régi DataStore-levéljelzést a duplázás elkerülésére.") end},
 }}
 for index,kind in ipairs(G.PersonalWarnings.types) do local name=kind
  a.reminders.args["type"..index]={type="input",order=index+3,width="full",name=name.." (h)",get=function() local values={};for _,v in ipairs(G.PersonalWarnings:Settings().thresholds[name]) do values[#values+1]=tostring(v) end;return table.concat(values,", ") end,set=function(_,v) G.PersonalWarnings:SetThresholds(name,v) end}
 end
 return options
end
-- Keep already-created native controls in the selected language without rebuilding pools.
local translations={};local translate=G.Translate
function G.Translate(en,hu)
 if type(en)=="string" and type(hu)=="string" then local pair={en,hu};translations[en]=pair;translations[hu]=pair end
 return translate(en,hu)
end
local setLanguage=G.SetLanguage
function G.SetLanguage(value)
 if value~="en" and value~="hu" then return end
 setLanguage(value)
 if G.PersonalIntegrations then G.PersonalIntegrations:UpdateBindings() end
 local seen={}
 local function update(frame)
  if not frame or seen[frame] then return end;seen[frame]=true
  if frame.GetObjectType and frame:GetObjectType()=="EditBox" then return end
  local text=frame.GetText and frame:GetText();local pair=text and translations[text]
  if pair and frame.SetText then frame:SetText(value=="hu" and pair[2] or pair[1]) end
  if frame.GetRegions then for _,r in ipairs({frame:GetRegions()}) do update(r) end end
  if frame.GetChildren then for _,r in ipairs({frame:GetChildren()}) do update(r) end end
 end
 update(G.UI.frames.main)
 for _,name in ipairs({"rowActions","viewSettings","detailFilters","archiveFrame","purgeFrame","filterFrame","compareFrame","actionsFrame","confirmFrame","deleteFrame","groupPicker","containerChooser"}) do update(G.PersonalUI[name]) end
 G.PersonalUI:UpdateCharacterLabel();G.PersonalUI:RequestRefresh()
 if G.PersonalUI.pageMenu then UIDropDownMenu_SetText(G.PersonalUI.pageMenu,G.PersonalViews:PageName(G.PersonalUI.page)) end
 if G.PersonalUI.workspaceReady then G.PersonalUI:ConfigureActions()
 elseif G.PersonalUI.ready then G.PersonalUI:ConfigurePageMenu() end
end
