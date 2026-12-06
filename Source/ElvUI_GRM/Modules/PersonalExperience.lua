-- Approved personal workspace: owned snapshots, explicit scope, bounded display work.
if not GRM335 or not GRM335.Enabled then return end
local G=GRM335
local P,U,M,C,S,I=G.Personal,G.PersonalUI,G.PersonalWorkspaceModels,G.PersonalCharacterUI,G.Style,G.PersonalIndex
local X={cache={},order={},generations={},global={},stats={builds=0,hits=0},reputationQuery=""}
G.PersonalExperience=X
local function T(a,b) return G.Translate(a,b) end
local function copy(t) local o={};for k,v in pairs(t or {}) do o[k]=v end;return o end
local function match(q,s) return q=="" or tostring(s):lower():find(q:lower(),1,true)~=nil end
local function pause(n) if n%64==0 and coroutine.running() then coroutine.yield() end end
local dependencies={
 spells={"Spells","Skills"},recipes={"Crafts","Skills"},pets={"Pets"},achievements={"Achievements"},
 charactersheet={"Inventory","Stats","Talents","Scores","Characters","Skills","Providers"},talentboard={"Talents"},
 storage={"Containers","Inventory","Mails","Auctions","Guilds","Membership","Index"},
 dashboard={"Characters","Currencies","Reputations","Calendar","Talents","Membership"},
 quests={"Quests"},availablequests={"Quests"},calendarboard={"Calendar"},
}
local function relevant(page,domain)
 if not domain or domain=="All" or page=="summary" or not dependencies[page] then return true end
 for _,name in ipairs(dependencies[page]) do if name==domain then return true end end
 return false
end
function X:Changed(key,domain)
 domain=domain or "All"
 local scope=key and self.generations[key] or self.global
 if not scope then scope={};self.generations[key]=scope end
 scope[domain]=(scope[domain] or 0)+1
 self.sequence=(self.sequence or 0)+1
end
function X:Token(page,key)
 if page=="summary" or not dependencies[page] then return tostring(self.sequence or 0) end
 local out={tostring(self.global.All or 0)};local localScope=key and self.generations[key] or {}
 out[#out+1]=tostring(localScope.All or 0)
 for _,name in ipairs(dependencies[page]) do
  out[#out+1]=tostring(self.global[name] or 0)
  if key then out[#out+1]=tostring(localScope[name] or 0) else
   for _,c in ipairs(P:Refresh()) do out[#out+1]=tostring((self.generations[c.key] or {})[name] or 0) end
  end
 end
 if page=="storage" then out[#out+1]=tostring((self.generations.guilds or {}).All or 0);out[#out+1]=tostring(P.revision);out[#out+1]=tostring(I.revision) end
 if page=="charactersheet" then out[#out+1]=tostring(G.PersonalProviders.revision);out[#out+1]=tostring(G.PersonalProviders.ready);out[#out+1]=tostring(G.PersonalProviders.itemRevision);out[#out+1]=tostring(G.PersonalProviders.lastError) end
 if page=="dashboard" or page=="storage" then out[#out+1]=tostring(math.floor(time()/60)) end
 return table.concat(out,":")
end
local function signature(t,depth)
 if type(t)~="table" then return tostring(t) end
 if (depth or 0)>3 then return "" end
 local keys={};for k in pairs(t) do keys[#keys+1]=k end;table.sort(keys,function(a,b)return tostring(a)<tostring(b)end)
 local out={};for _,k in ipairs(keys) do out[#out+1]=tostring(k).."="..signature(t[k],(depth or 0)+1) end
 return table.concat(out,";")
end
function U:PersonalChanged(key,metadataOnly,domain)
 if key and key~="guilds" and self.character and self.character~=key and self.page~="summary" and self.page~="storage" then return end
 if domain=="Index" and self.page=="recipes" then
  -- Reagent quantities are display details; the known-recipe model is unchanged.
  if self.view and self.frame and self.frame:IsShown() then self:Paint() end
  return
 end
 if relevant(self.page,domain) then self:RequestRefresh() end
end
G.On("PERSONAL_UPDATED",function(_,key,_,domain) X:Changed(key,domain) end)
G.On("PERSONAL_INDEX_READY",function() X:Changed(nil,"Index") end)
G.On("PERSONAL_PROVIDERS_READY",function() X:Changed(nil,"Providers") end)

function X:General(c)
 local v={page="dashboard",title=T("Character sheet","Karakterlap"),characterScreen="general",character=c,rows={},columns={},currencies={},reputations={},lockouts={},events={}}
 v.note=c and (c.name.." / "..c.realm.." / "..c.account) or T("Choose a saved character on the left.","Válassz saját karaktert a bal oldalon.")
 if not c then return v end
 local raw=P:Source("Characters",c) or {};v.guild,v.guildConfirmed=P:GuildName(c);v.money=M:Money(raw.money);v.played=M:Duration(raw.played);v.zone=raw.zone;v.characterAt=raw.lastUpdate
 local currency=P:Source("Currencies",c);v.currencyAt=currency and currency.lastUpdate
 for index=1,#(currency and currency.Currencies or {}) do
  local header,name,count,id=P:Call("GetCurrencyInfo",c.key,index)
  if not header and name then v.currencies[#v.currencies+1]={name=name,count=count,id=id,link=id and ("item:"..id)} end;pause(index)
 end
 local rep=M:ReputationBook(c,"",{})
 for _,r in ipairs(rep.rows) do if not r.header then v.reputations[#v.reputations+1]=r end end
 v.reputationAt=rep.stamp
 for _,event in ipairs(G.PersonalCalendar:Events(c.key)) do
  if event.kind=="Lockout" then v.lockouts[#v.lockouts+1]=event
  elseif event.kind=="Calendar" then v.events[#v.events+1]=event end
 end
 local skills,primary=M:Skills(c);v.skills=skills;v.primary=primary
 return v
end
function X:Storage(key,q,source)
 local c=key and P:Get(key);source=source or "All"
 local v={page="storage",title=T("Storage","Tárolók"),characterScreen="storage",character=c,allowAll=true,rows={},columns={},containerSlots={},banks={}}
 v.note=c and (c.name.." / "..c.realm) or T("All own characters and their saved guild banks","Összes saját karakter és a hozzájuk tartozó guildbankok")
 if source=="All" or source=="Bag" or source=="Bank" then
  local f={};if source=="Bank" then f.source="Bank" elseif source=="Bag" then f.sources={Bank=false} end
  local slots=G.PersonalContainers:BuildSlots(key,nil,f,q)
  for _,slot in ipairs(slots) do
   if slot.source=="Keyring" then slot.source="Bag" end
   v.containerSlots[#v.containerSlots+1]=slot
  end
 end
 if source=="All" or source=="GuildBank" then
  local bank=M:StorageBank(c,q,nil,{})
  v.banks=bank.banks
  for _,slot in ipairs(bank.containerSlots) do v.containerSlots[#v.containerSlots+1]=slot end
 end
 if source=="All" or source=="Mail" or source=="AH" then
  for index,r in ipairs(I.rows or {}) do
   local kind=r.source=="Incoming" and "Mail" or r.source
   if (kind=="Mail" or kind=="AH") and (source=="All" or source==kind) and (not key or r.character==key) then
    local owner=P:Get(r.character);local meta=I:Metadata(r.id)
    if owner and match(q,meta.name.." "..r.id) then
     v.containerSlots[#v.containerSlots+1]={id=r.id,link=r.link,count=r.count,source=kind,character=r.character,characterName=owner.name,container=kind,slot=index,icon=meta.icon,quality=meta.quality,at=r.stamp,known=true,expires=r.expires,incoming=r.incoming}
    end
   end;pause(index)
  end
  if not I.ready then v.stale=I.hasSnapshot;v.indexState=I.state;if not I.hasSnapshot then v.note=T("Reading saved mail and auction observations...","Mentett levelek és aukciók olvasása...") end end
 end
 local owners,names={},{}
 for _,record in ipairs(v.containerSlots) do
  local owner=record.character or record.guild
  if owner and not owners[owner] then owners[owner]=true;names[record.characterName]=(names[record.characterName] or 0)+1 end
 end
 for _,record in ipairs(v.containerSlots) do
  local c=record.character and P:Get(record.character);local realm,account=record.realm or c and c.realm,record.account or c and c.account
  if record.guild then for _,bank in ipairs(v.banks) do if bank.key==record.guild then realm,account=bank.realm,bank.account;break end end end
  record.ownerLabel=record.characterName
  if (names[record.characterName] or 0)>1 then record.ownerLabel=record.characterName.." / "..tostring(realm or "?").." / "..tostring(account or "?") end
 end
 v.totals={}
 for _,r in ipairs(v.containerSlots) do if r.id and not r.incoming and not (r.expires and r.expires<=time()) then
  local totals=v.totals[r.id] or {};v.totals[r.id]=totals
  local owner=(r.ownerLabel or r.characterName).." / "..r.source;totals[owner]=(totals[owner] or 0)+(r.count or 1)
 end end
 if #v.containerSlots==0 then
  v.emptyReason=source=="GuildBank" and q=="" and #v.banks>0 and T("Open the guild bank tabs to record their contents; no observed item snapshot is available.","A tartalom rögzítéséhez nyisd meg a guildbank lapjait; nincs megfigyelt itemmentés.") or source=="GuildBank" and q=="" and T("No confirmed current guild-bank snapshot. Log in on the character to confirm guild membership; old observations remain in the local archive.","Nincs megerősített aktuális guildbankmentés. A tagság rögzítéséhez lépj be a karakterrel; a régi megfigyelések a helyi archívumban megmaradnak.") or source=="Bank" and q=="" and T("No bank snapshot in this scope. Log in on the character and open the bank.","Ebben a hatókörben nincs bankmentés. Lépj be a karakterrel, és nyisd meg a bankot.") or T("No matching saved items in this scope.","Ebben a hatókörben nincs megfelelő mentett item.")
 end
 return v
end
local previousGet=M.Get
function M:Get(page,key,q,group,f)
 f=f or {};q=tostring(q or "")
 if page=="summary" then key=nil;group=nil;f={} end
 local token=X:Token(page,key)
 local cacheKey=table.concat({page,tostring(key),q,tostring(group),signature(f),token,tostring(ElvUI_GRMLanguage)},"\031")
 local old=X.cache[cacheKey]
 if old then X.stats.hits=X.stats.hits+1;return old end
 local result
 if page=="dashboard" then result=X:General(key and P:Get(key))
 elseif page=="guildhistory" then result=M:StorageBank(nil,q,nil,{archived=true});result.page=page;result.title=T("Archived guild banks","Korábbi guildbankok");result.note=T("Historical observations; not proof of current membership.","Történeti megfigyelések; nem igazolnak aktuális guildtagságot.")
 elseif page=="storage" then result=X:Storage(key,q,f.storageSource)
 elseif page=="recipes" and not key then result={page=page,title=G.PersonalPanels:Title(page),characterScreen="recipes",rows={},columns={},note=T("Choose a saved character on the left.","Válassz saját karaktert a bal oldalon.")}
 else result=previousGet(self,page,key,q,group,f) end
 if page=="summary" then
  result.columns={T("Character / class","Karakter / class"),T("Level","Szint"),"Spec","ilvl","GS / GLS",T("Free bags","Szabad táska"),T("Money","Pénz")}
  result.widths={180,50,110,55,115,100,90};result.numericColumns={[2]=true,[4]=true,[5]=true,[6]=true,[7]=true}
  for _,row in ipairs(result.rows) do
   local c=P:Get(row.character);local old=row.cells;local sort=row.sortValues or old
   row.cells={c.name.."\n"..M:Class(c).." / "..c.realm,tostring(c.level or "?"),old[2],old[6],"GS "..tostring(old[7]):gsub(" / ","\nGLS "),old[8],old[3]}
   row.sortValues={c.name,c.level or "?",sort[2],sort[6],sort[7],sort[8],sort[3]}
  end
 end
 X.stats.builds=X.stats.builds+1
 if #(result.containerSlots or result.rows or {})<=8000 and token==X:Token(page,key) and not result.error and not result.indexState then
  X.cache[cacheKey]=result;X.order[#X.order+1]=cacheKey
  X.cachedRows=(X.cachedRows or 0)+#(result.containerSlots or result.rows or {})
  while #X.order>16 or #X.order>1 and X.cachedRows>8000 do local gone=table.remove(X.order,1);local item=X.cache[gone];X.cachedRows=X.cachedRows-#(item.containerSlots or item.rows or {});X.cache[gone]=nil end
 end
 return result
end

function U:OpenPersonalDataMenu()
 if not self.personalDataMenu then
  local f=CreateFrame("Frame","GRM335PersonalDataMenu",UIParent);self.personalDataMenu=f;f:SetSize(300,260);f:SetPoint("CENTER");f:SetFrameStrata("DIALOG");S:Frame(f);f:EnableMouse(true)
  local title=f:CreateFontString(nil,"OVERLAY");title:SetPoint("TOPLEFT",12,-12);S:Font(title,13,"gold");title:SetText(T("Data / settings","Adatok / beállítások"))
  local actions={
   {T("Data freshness / maintenance","Adatfrissesség / karbantartás"),function() U:ShowPage("health") end},
   {T("Local archive / import / export","Helyi archívum / import / export"),function() U:OpenLocalArchive() end},
   {T("Archived guild banks","Korábbi guildbankok"),function() U:ShowPage("guildhistory") end},
   {T("Settings","Beállítások"),function() G.OpenOptions("personal") end},
   {T("Help","Súgó"),function() G.OpenHelp("personal") end},
   {T("Close","Bezárás"),function() end},
  }
  for n,a in ipairs(actions) do local record=a;local b=CreateFrame("Button",nil,f,"UIPanelButtonTemplate");b:SetPoint("TOPLEFT",12,-38-(n-1)*34);b:SetSize(276,28);b:SetText(record[1]);b.grmTextButton=true;S:Control(b);b:SetScript("OnClick",function() f:Hide();record[2]() end) end
  UISpecialFrames[#UISpecialFrames+1]="GRM335PersonalDataMenu"
 end
 self.personalDataMenu:Show()
end
local configure=U.ConfigureActions
function U:ConfigureActions()
 if self.page=="charactersheet" and self.filters.instanceSize~=5 and self.filters.instanceSize~=10 and self.filters.instanceSize~=25 then self.filters.instanceSize=5 end
 configure(self)
 if not self.workspaceReady then return end
 local choices={}
 if self.page=="storage" then
  for _,r in ipairs({{"All","All locations","Összes hely"},{"Bag","Bags","Táskák"},{"Bank","Bank","Bank"},{"GuildBank","Guild bank","Guildbank"},{"Mail","Mail","Levelek"},{"AH","Auctions","Aukciók"}}) do
   local choice=r;choices[#choices+1]={T(r[2],r[3]),function() self.filters.storageSource=choice[1];self:ConfigureActions();self:BuildView() end,choice[1]==(self.filters.storageSource or "All")}
  end
 elseif self.page=="dashboard" then choices={{T("Calendar","Naptár"),function() self:ShowPage("calendarboard") end}}
 elseif self.page=="pets" then
  for _,r in ipairs({{"MOUNT","Mounts","Mountok"},{"CRITTER","Companions","Companionök"}}) do local choice=r;choices[#choices+1]={T(r[2],r[3]),function() self.filters.collectionKind=choice[1];self:ConfigureActions();self:BuildView() end,choice[1]==(self.filters.collectionKind or "MOUNT")} end
 else return end
 for i,b in ipairs(self.actionButtons) do local a=choices[i];b.active=a~=nil;if a then b:SetText(a[1]);b.action=a[2];b.preferredWidth=100;b:Show();S:Select(b,a[3]==true) else b:Hide() end end
 self:Layout()
end
local layout=U.Layout
function U:Layout()
 layout(self)
 if not self.workspaceReady then return end
 self.accountMenu:Hide();self.realmMenu:Hide();self.groupMenu:Hide();self.dashboardButton:Hide()
 if #G.PersonalPanels:Choices(self)<2 then self.modeMenu:Hide() end
 if self.page=="guildhistory" then self.scope:SetText(T("Archived guild-bank observations","Történeti guildbank-megfigyelések")) end
 local searchable=self.page~="dashboard" and self.page~="charactersheet" and self.page~="talentboard"
 if searchable then self.search:Show() else self.search:Hide() end
 self.searchButton:Hide()
end
-- Bound pooled controls to model data; never retain the previous character's detail.
local selectCharacter=U.SelectCharacter
function U:SelectCharacter(key)
 if key~=self.character then self.filters.profession=self.professionSelections and self.professionSelections[key] end
 if key~=self.character then C.repOffset=0;C.currencyOffset=0;C.reputationQuery="";C.selectedAchievement=nil;C.selectedRecipe=nil;C.recipeOffset=0;C.selectedStorage=nil;G.PersonalBoards.group=nil end
 return selectCharacter(self,key)
end
local begin=C.Begin
function C:Begin(v)
 begin(self,v)
 if self.repSearch and v.characterScreen~="general" then self.repSearch:Hide() end
 if self.recipeWheel then self.recipeWheel:Hide() end
 if self.recipeDetailScroll then self.recipeDetailScroll:Hide() end
end
function C:General(v)
 local width=self.width;local two=width>=580;local gap=12;local half=two and (width-gap)/2 or width
 self:Section(v.character.name.." · "..tostring(v.character.level or "?").." · "..M:Class(v.character),0,40,width,92)
 self:Text(v.character.realm.." · "..(v.guild and (v.guild..(v.guildConfirmed and "" or T(" (unconfirmed)"," (nem megerősített)"))) or (v.guildConfirmed and T("No guild","Nincs guild") or T("Membership unobserved","Nincs tagságmegfigyelés"))).."\n"..T("Money: ","Pénz: ")..v.money.." · Played: "..v.played,12,76,width-24,46)
 local y=144;local x=two and half+gap or 0
 self:Section("Currency",0,y,half,282)
 local offset=math.min(self.currencyOffset or 0,math.max(0,#v.currencies-6));self.currencyOffset=offset
 for n=offset+1,math.min(#v.currencies,offset+6) do local r=v.currencies[n];local text=r.name.."    |cff76b8e7"..tostring(r.count or "?").."|r";self:Button(text,12,y+34+(n-offset-1)*31,half-24,29,nil,r) end
 if #v.currencies==0 then self:Text(T("No saved currency observations.","Nincs mentett Currency-megfigyelés."),12,y+42,half-24,64,"muted") end
 self:Control("<",12,y+237,30,function() C.currencyOffset=math.max(0,offset-6);U:Paint() end,offset>0)
 self:Control(">",48,y+237,30,function() C.currencyOffset=math.min(math.max(0,#v.currencies-6),offset+6);U:Paint() end,offset+6<#v.currencies)
 self:Text(G.PersonalViews.Stamp(v.currencyAt),90,y+242,half-102,20,"muted",10)
 local repY=two and y or y+294
 self:Section(T("Reputations","Reputációk"),x,repY,half,282)
 if not self.repSearch then
  local box=CreateFrame("EditBox",nil,self.content,"InputBoxTemplate");self.repSearch=box;box:SetAutoFocus(false);box:SetMaxLetters(80);box:SetTextInsets(6,6,0,0);S:Control(box)
  local hint=box:CreateFontString(nil,"OVERLAY");self.repSearchHint=hint;hint:SetPoint("LEFT",6,0);S:Font(hint,10,"muted");hint:SetText(T("Search factions...","Faction keresése..."))
  box:SetScript("OnTextChanged",function(b) if b:GetText()=="" then C.repSearchHint:Show() else C.repSearchHint:Hide() end;C.reputationQuery=b:GetText() or "";C.repOffset=0;if not C.settingRep then U:Paint() end end)
  box:SetScript("OnEscapePressed",function(b)b:ClearFocus()end)
 end
 self.repSearch:ClearAllPoints();self.repSearch:SetPoint("TOPLEFT",self.child,"TOPLEFT",x+12,-repY-34);self.repSearch:SetSize(half-24,25)
 self.settingRep=true;if self.repSearch:GetText()~=(self.reputationQuery or "") then self.repSearch:SetText(self.reputationQuery or "") end;self.settingRep=false;self.repSearch:Show()
 local reps={};for _,r in ipairs(v.reputations) do if match((self.reputationQuery or ""):lower(),r.name) then reps[#reps+1]=r end end
 local start=math.min(self.repOffset or 0,math.max(0,#reps-4));self.repOffset=start
 for n=start+1,math.min(#reps,start+4) do local r=reps[n];local yy=repY+68+(n-start-1)*40
  local b=self:Button(r.name.."\n"..tostring(r.rank or "?").."    "..tostring(r.current or "?").." / "..tostring(r.total or "?"),x+12,yy,half-24,37,nil,r)
  if not b.progress then b.progress=b:CreateTexture(nil,"BACKGROUND") end;b.progress:ClearAllPoints();b.progress:SetPoint("BOTTOMLEFT",0,0);b.progress:SetSize(math.max(1,(half-24)*r.percent),3);local color=FACTION_BAR_COLORS and FACTION_BAR_COLORS[r.standing];if color then b.progress:SetTexture(color.r,color.g,color.b) else b.progress:SetTexture(unpack(S.blue)) end;b.progress:Show()
 end
 if #reps==0 then self:Text(T("No matching saved reputation.","Nincs megfelelő mentett reputáció."),x+12,repY+80,half-24,66,"muted") end
 self:Control("<",x+12,repY+237,30,function() C.repOffset=math.max(0,start-4);U:Paint() end,start>0)
 self:Control(">",x+48,repY+237,30,function() C.repOffset=math.min(math.max(0,#reps-4),start+4);U:Paint() end,start+4<#reps)
 self:Text(G.PersonalViews.Stamp(v.reputationAt),x+90,repY+242,half-102,20,"muted",10)
 y=two and 438 or repY+294
 self:Section(T("Raid lockouts","Raidmentések"),0,y,half,200)
 for n=1,math.min(4,#v.lockouts) do local r=v.lockouts[n];self:Text(r.title.."\n"..G.PersonalViews.Stamp(r.epoch),12,y+34+(n-1)*37,half-24,36,nil,10) end
 if #v.lockouts==0 then self:Text(T("No observed lockout in the saved data.","Nincs megfigyelt raidmentés a mentett adatokban."),12,y+42,half-24,70,"muted") end
 local otherY=two and y or y+212
 self:Section(T("Character information","Karakteradatok"),x,otherY,half,200)
 local lines={T("Zone: ","Zóna: ")..tostring(v.zone or "?"),T("Professions: ","Szakmák: ")..table.concat(v.primary or {},", ")}
 for n=1,math.min(2,#v.events) do local event=v.events[n];lines[#lines+1]=event.title.." · "..tostring(event.day or G.PersonalViews.Stamp(event.epoch)) end
 lines[#lines+1]=T("Observed: ","Megfigyelve: ")..G.PersonalViews.Stamp(v.characterAt)
 self:Text(table.concat(lines,"\n\n"),x+12,otherY+34,half-24,154,nil,11)
 self:Finish(otherY+212,v,1)
end
local paint=C.Paint
function C:Paint(v)
 if v.characterScreen~="general" then return paint(self,v) end
 self:Begin(v)
 if not v.character then self:Section(T("Character","Karakter"),0,40,self.width,130);self:Text(v.note,12,80,self.width-24,64,"muted");self:Finish(180,v);return end
 self:General(v)
end
