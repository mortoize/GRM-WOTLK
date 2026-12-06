if not GRM335 or not GRM335.Enabled then return end
local G,P,U,S=GRM335,GRM335.Personal,GRM335.PersonalUI,GRM335.Style
local function T(a,b) return G.Translate(a,b) end
local function label(parent,value,x,y,width)
 local f=parent:CreateFontString(nil,"OVERLAY");f:SetPoint("TOPLEFT",x,y);f:SetWidth(width or 300);f:SetJustifyH("LEFT");S:Font(f);f:SetText(value);return f
end
local function button(parent,value,x,y,width,fn)
 local b=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate");b:SetPoint("TOPLEFT",x,y);b:SetSize(width,25);b:SetText(value);S:Control(b);b:SetScript("OnClick",fn);return b
end
local function edit(parent,x,y,width)
 local e=CreateFrame("EditBox",nil,parent,"InputBoxTemplate");e:SetPoint("TOPLEFT",x,y);e:SetSize(width,25);e:SetAutoFocus(false);e:SetMaxLetters(12);S:Control(e);return e
end
local function window(name,width,height)
 local f=CreateFrame("Frame",name,UIParent);f:Hide();f:SetSize(width,height);f:SetPoint("CENTER");f:SetFrameStrata("DIALOG");f:EnableMouse(true);S:Frame(f);table.insert(UISpecialFrames,name);return f
end
local function choices(field,kind)
 local values={{value="",label=T("All / any","Összes / bármely")}};local unique={}
 if kind=="characters" then
  values={{value="",label=T("Automatic selection","Automatikus választás")}}
  for _,c in ipairs(P:Characters(nil,U.group,U.filters)) do values[#values+1]={value=c.key,label=c.name.." / "..c.realm.." / "..c.account} end;return values
 end
 for _,c in ipairs(P:Refresh()) do if c[field] then unique[c[field]]=true end end
 if field=="profession" then
  for _,owners in pairs(G.PersonalIndex.recipes) do for _,r in ipairs(owners) do unique[r.profession]=true end end
 elseif field=="kind" or field=="subtype" or field=="slot" then for _,m in pairs(G.PersonalIndex.info) do if m[field] and m[field]~="" then unique[m[field]]=true end end end
 for value in pairs(unique) do values[#values+1]={value=value,label=value} end
 table.sort(values,function(a,b) if a.value=="" then return b.value~="" elseif b.value=="" then return false end;return a.label<b.label end)
 return values
end
local fields={
 {"account","Account","Account"},{"realm","Realm","Realm"},{"faction","Faction","Faction"},
 {"quality","Item quality","Tárgyminőség"},{"source","Item location","Tárgy helye"},
 {"kind","Item type","Tárgytípus"},{"subtype","Item subtype","Tárgy altípusa"},{"slot","Equipment slot","Felszerelési hely"},
 {"profession","Profession","Szakma"},{"repTarget","Reputation target","Reputációcél"},
 {"class","Class","Class"},{"category","Achievement category","Achievement-kategória"},
}
local function values(key)
 if key=="equipmentSlot" then local out={{value="",label=T("All slots","Minden slot")}};for slot=1,19 do out[#out+1]={value=slot,label=tostring(slot).." / "..tostring(_G[({"HEADSLOT","NECKSLOT","SHOULDERSLOT","SHIRTSLOT","CHESTSLOT","WAISTSLOT","LEGSSLOT","FEETSLOT","WRISTSLOT","HANDSSLOT","FINGER0SLOT","FINGER1SLOT","TRINKET0SLOT","TRINKET1SLOT","BACKSLOT","MAINHANDSLOT","SECONDARYHANDSLOT","RANGEDSLOT","TABARDSLOT"})[slot]] or "Slot")} end;return out end
 if key=="quality" then return {{value="",label=T("All qualities","Minden minőség")},{value="-1",label=T("Unknown","Ismeretlen")},{value="0",label="Poor"},{value="1",label="Common"},{value="2",label="Uncommon"},{value="3",label="Rare"},{value="4",label="Epic"},{value="5",label="Legendary"},{value="7",label="Heirloom"}} end
 if key=="source" then local out={{value="",label=T("All sources","Minden hely")}};for _,v in ipairs({"Bag","Keyring","Bank","Equipped","Mail","Incoming","AH","Currency","GuildBank"}) do out[#out+1]={value=v,label=v} end;return out end
 if key=="repTarget" then return {{value="9000",label="Honored"},{value="21000",label="Revered"},{value="42000",label="Exalted"}} end
 if key=="category" then local out={{value="",label=T("All categories","Minden kategória")}};for _,id in ipairs(GetCategoryList and GetCategoryList() or {}) do out[#out+1]={value=id,label=GetCategoryInfo and GetCategoryInfo(id) or tostring(id)} end;return out end
 return choices(key)
end
function U:OpenFilters()
 if self.workspaceReady and not self.workspaceSlotField then fields[#fields+1]={"equipmentSlot","Equipped slot","Felszerelési slot"};self.workspaceSlotField=true end
 if not self.filterFrame then
  local f=window("GRM335PersonalFilters",680,670);self.filterFrame=f;self.filterMenus={};self.filterInputs={};self.filterLabels={};self.filterInputLabels={};self.filterActionButtons={}
  label(f,T("Local data filters","Helyi adatok szűrése"),16,-16,640)
  for index,field in ipairs(fields) do
   local key=field[1];local x=index%2==1 and 16 or 352;local y=-48-math.floor((index-1)/2)*80
   self.filterLabels[key]=label(f,T(field[2],field[3]),x,y,305)
   self.filterMenus[key]=self.Dropdown(f,x,y-23,300,function() return values(key) end,function(value) U.filterDraft[key]=value end)
  end
  for index,field in ipairs({{"minIlvl","Min ilvl"},{"minLevel","Min required level"},{"maxLevel","Max required level"},{"casts","Casts"}}) do
   local x=16+(index-1)*166;self.filterInputLabels[field[1]]=label(f,field[2],x,-533,150);self.filterInputs[field[1]]=edit(f,x,-556,145)
  end
  self.filterActionButtons[1]=button(f,T("Apply","Alkalmazás"),16,-620,150,function()
   for key,e in pairs(U.filterInputs) do local s=e:GetText();U.filterDraft[key]=s~="" and tonumber(s) or nil end
   U.filters=U.filterDraft;f:Hide();U:BuildView()
  end)
  self.filterActionButtons[2]=button(f,T("Clear filters","Szűrők törlése"),180,-620,170,function()
   if U.workspaceReady then for key in pairs(U.visibleFilterFields or {}) do U.filters[key]=nil end else U.filters={} end;f:Hide();U:BuildView()
  end)
  self.filterActionButtons[3]=button(f,T("Close","Bezárás"),510,-620,150,function() f:Hide() end)
 end
 self.filterDraft=G.Util.DeepCopy(self.filters)
 for _,field in ipairs(fields) do local key=field[1];local text=T("All / any","Összes / bármely");for _,v in ipairs(values(key)) do if tostring(v.value)==tostring(self.filterDraft[key] or "") then text=v.label end end;UIDropDownMenu_SetText(self.filterMenus[key],text) end
 for key,e in pairs(self.filterInputs) do e:SetText(tostring(self.filterDraft[key] or "")) end
 if self.workspaceReady then
  local visible={faction=true,class=true};local surface=self.surface;local page=self.page
  if surface=="stock" or page=="loot" or page=="upgrades" then for _,key in ipairs({"quality","kind","subtype","slot","minIlvl","minLevel","maxLevel"}) do visible[key]=true end end
  if surface=="gear" or page=="upgrades" then visible.equipmentSlot=true end
  if surface=="recipes" or page=="skillguide" then visible.profession=true end
  if page=="recipes" then for _,key in ipairs({"quality","kind","subtype","slot"}) do visible[key]=true end end
  if page=="repguide" then visible.repTarget=true end
  if surface=="achievements" then visible.category=true end
  if page=="craftplan" then visible.casts=true end
  self.visibleFilterFields=visible;local position=0
  for _,field in ipairs(fields) do local key=field[1];local menu=self.filterMenus[key];local title=self.filterLabels[key]
   if visible[key] then local x=16+(position%2)*336;local y=-48-math.floor(position/2)*72;title:ClearAllPoints();title:SetPoint("TOPLEFT",x,y);title:Show();self.PlaceDropdown(menu,x,y-23,300);menu:Show();position=position+1 else title:Hide();menu:Hide() end
  end
  local y=-48-math.ceil(position/2)*72;local numeric=0
  for _,key in ipairs({"minIlvl","minLevel","maxLevel","casts"}) do local e=self.filterInputs[key];local title=self.filterInputLabels[key]
   if visible[key] then local x=16+numeric*166;title:ClearAllPoints();title:SetPoint("TOPLEFT",x,y);title:Show();e:ClearAllPoints();e:SetPoint("TOPLEFT",x,y-23);e:Show();numeric=numeric+1 else e:Hide();title:Hide() end
  end
  if numeric>0 then y=y-65 end
  for index,b in ipairs(self.filterActionButtons) do b:ClearAllPoints();b:SetPoint("TOPLEFT",({16,180,510})[index],y-6) end
  self.filterFrame:SetHeight(60-y)
 end
 self.filterFrame:Show()
end
function U:OpenCompare()
 if not self.compareFrame then
  local f=window("GRM335PersonalCompare",680,330);self.compareFrame=f;self.compareMenus={}
  label(f,T("Choose up to four local characters. Empty selection uses the first matching characters.","Legfeljebb négy saját karakter. Üres választásnál az első megfelelő karaktereket használja."),16,-16,640)
  for i=1,4 do local slot=i;local x=i%2==1 and 16 or 352;local y=-66-math.floor((i-1)/2)*80
   label(f,T("Character ","Karakter ")..i,x,y,300)
   self.compareMenus[i]=self.Dropdown(f,x,y-23,300,function() return choices(nil,"characters") end,function(value) U.compareDraft[slot]=value end)
  end
  button(f,T("Apply","Alkalmazás"),16,-278,150,function()
   U.filters.compare={};for _,key in pairs(U.compareDraft) do if key~="" then U.filters.compare[key]=true end end
   U.character=nil;U.charExplicit=true;U.filters.characterOffset=0;U.selected=nil;if U.workspaceReady then U.view=nil;U.lastViewError=nil end;U:UpdateCharacterLabel();f:Hide();U:BuildView();if U.workspaceReady then U:Paint() end
  end)
  button(f,T("Automatic","Automatikus"),184,-278,160,function() if U.workspaceReady then U:SelectCharacter(nil) else U.filters.compare=nil;U:BuildView() end;f:Hide() end)
  button(f,T("Close","Bezárás"),510,-278,150,function() f:Hide() end)
 end
 self.compareDraft={};local keys={};for k in pairs(self.filters.compare or {}) do keys[#keys+1]=k end;table.sort(keys)
 if self.workspaceReady and self.character then keys={self.character} end
 for i,menu in ipairs(self.compareMenus) do self.compareDraft[i]=keys[i] or "";local c=keys[i] and P:Get(keys[i]);UIDropDownMenu_SetText(menu,c and (c.name.." / "..c.realm) or T("Automatic","Automatikus")) end
 self.compareFrame:Show()
end
function U:OpenActions()
 if not self.actionsFrame then
  local f=window("GRM335PersonalActions",620,400);self.actionsFrame=f
  self.actionsText=label(f,"",16,-16,585);self.actionsText:SetHeight(75)
  self.localBankToggle=button(f,T("Toggle selected guild bank in tooltip totals","Kijelölt guildbank be-/kizárása a tooltipösszegből"),16,-104,585,function()
   local key=U.selected and U.selected.guild;if key then P:ExcludeGuild(key,not (P:DB().excludedGuilds or {})[key]);f:Hide();U:RequestRefresh() end
  end)
  self.localFactionAction=button(f,T("Clear local Faction AH and bids","Helyi Faction AH és bidek ürítése"),16,-146,585,function() U:ConfirmAction("Faction") end)
  self.localNeutralAction=button(f,T("Clear local Neutral AH and bids","Helyi Neutral AH és bidek ürítése"),16,-188,585,function() U:ConfirmAction("Neutral") end)
  self.localBothAction=button(f,T("Clear both local AH markets and bids","Mindkét helyi AH-piac és bid ürítése"),16,-230,585,function() U:ConfirmAction("Both") end)
  self.localBankRemove=button(f,T("Remove selected guild bank from GRM","Kijelölt guildbank eltávolítása a GRM-ből"),16,-272,585,function() U:ConfirmAction("Guild") end)
  self.localActionClose=button(f,T("Close","Bezárás"),450,-346,150,function() f:Hide() end)
 end
 self.actionsText:SetText(T("Local snapshots only. No auction cancellation, bank withdrawal, mail send or guild change. Destructive local actions require the next confirmation.","Csak helyi mentések. Nincs aukciólemondás, bankkivét, levélküldés vagy guildmódosítás. A helyi törlés a következő megerősítéssel történik."))
 self.actionsFrame:Show()
 if self.workspaceReady then
  local bank=self.page=="guildbank";local y=-104
  for _,entry in ipairs({{self.localBankToggle,bank},{self.localFactionAction,not bank},{self.localNeutralAction,not bank},{self.localBothAction,not bank},{self.localBankRemove,bank}}) do if entry[2] then entry[1]:ClearAllPoints();entry[1]:SetPoint("TOPLEFT",16,y);entry[1]:Show();y=y-42 else entry[1]:Hide() end end
  self.localActionClose:ClearAllPoints();self.localActionClose:SetPoint("TOPLEFT",450,y-8);self.actionsFrame:SetHeight(50-y)
 end
end
function U:ConfirmAction(kind)
 local key=kind=="Guild" and self.selected and self.selected.guild or self.character
 if not key then G.Error(T("Select the character or bank row first.","Előbb válassz karaktert vagy banki sort."));return end
 if not self.confirmFrame then
  local f=window("GRM335PersonalConfirm",580,215);self.confirmFrame=f
  self.confirmText=label(f,"",16,-16,548);self.confirmText:SetHeight(110)
  button(f,T("Confirm local action","Helyi művelet megerősítése"),16,-163,320,function()
   local action=U.confirmAction;local ok,err
   if action.kind=="Guild" then ok,err=P:DeleteGuild(action.key,false) else ok,err=P:ClearAuctions(action.key,action.kind) end
   if not ok then G.Error(err);return end
   f:Hide();U.actionsFrame:Hide();U:RequestRefresh()
  end)
  button(f,T("Cancel","Mégse"),410,-163,150,function() f:Hide() end)
 end
 self.confirmAction={key=key,kind=kind};self.confirmText:SetText(key.."\n"..(kind=="Guild" and T("Hide this local bank snapshot until its next native bank visit? DataStore data is retained.","Elrejtés a következő natív banklátogatásig? A DataStore-adata megmarad.") or T("Clear the selected local AH/bid cache? Live auctions remain active.","A kijelölt helyi AH-/bidcache ürítése? Az élő aukciók aktívak maradnak.")).."\n"..kind);self.confirmFrame:Show()
end
