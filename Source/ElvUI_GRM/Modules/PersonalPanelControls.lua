-- Contextual options: one bounded native dialog, with only relevant controls.
if not GRM335 or not GRM335.Enabled then return end
local G=GRM335;local U,P,S=G.PersonalUI,G.Personal,G.Style
local function T(a,b) return G.Translate(a,b) end
local function text(parent,value)
 local f=parent:CreateFontString(nil,"OVERLAY");f:SetJustifyH("LEFT");f:SetSize(510,22);S:Font(f);f:SetText(value or "");return f
end
function U:OpenPanelOptions()
 if not self.panelOptions then
  local f=CreateFrame("Frame","GRM335PanelOptions",UIParent);self.panelOptions=f;f:Hide();f:SetPoint("CENTER");f:SetSize(560,400);f:SetFrameStrata("DIALOG");f:EnableMouse(true);S:Frame(f);table.insert(UISpecialFrames,"GRM335PanelOptions")
  f.title=text(f);f.title:SetPoint("TOPLEFT",16,-16);S:Font(f.title,14,"gold");f.checks={};f.actions={};f.menus={}
  for n=1,10 do local b=CreateFrame("CheckButton",nil,f,"UICheckButtonTemplate");b:SetSize(24,24);S:Control(b);b.label=text(f);b:SetScript("OnClick",function(a) a.set(a:GetChecked()==true or a:GetChecked()==1);U:RequestRefresh() end);f.checks[n]=b end
  for n=1,3 do local b=CreateFrame("Button",nil,f,"UIPanelButtonTemplate");b:SetText("");b.grmTextButton=true;S:Control(b);b:SetSize(528,26);b:SetScript("OnClick",function(a) if a.action then a.action() end end);f.actions[n]=b end
  for n=1,2 do local item={};item.label=text(f);item.menu=self.Dropdown(f,16,-48,528,function() return item.choices and item.choices() or {} end,function(value) if item.set then item.set(value) end;U:RequestRefresh() end);f.menus[n]=item end
  f.close=CreateFrame("Button",nil,f,"UIPanelButtonTemplate");f.close:SetSize(130,26);f.close:SetText(T("Close","Bezárás"));S:Control(f.close);f.close:SetPoint("BOTTOMRIGHT",-16,14);f.close:SetScript("OnClick",function() f:Hide() end)
 end
 local f=self.panelOptions;local checks,actions,menus={},{},{};local surface=self.surface;local page=self.page
 local function flag(en,hu,key) checks[#checks+1]={T(en,hu),function() return self.filters[key] end,function(value) self.filters[key]=value end} end
 local function action(en,hu,fn) actions[#actions+1]={T(en,hu),fn} end
 if surface=="stock" or page=="craftplan" or page=="upgrades" then
  for _,source in ipairs({"Bag","Keyring","Bank","Equipped","Mail","Incoming","AH","Currency","GuildBank"}) do local name=source
   checks[#checks+1]={name,function() return not self.filters.sources or self.filters.sources[name]~=false end,function(value) self.filters.sources=self.filters.sources or {};self.filters.sources[name]=value end}
  end
 elseif page=="mail" then flag("Show attachments under letters","Mellékletek a levelek alatt","mailAttachments")
 elseif surface=="achievements" or surface=="pets" or surface=="recipes" then flag("Only known entries","Csak ismert bejegyzések","knownOnly") end
 if page=="upgrades" then flag("Only positive GearLens comparisons","Csak pozitív GearLens-összevetések","positiveOnly") end
 if page=="guildbank" then
  menus[1]={T("Saved guild bank","Mentett guildbank"),function() local out={{value="",label=T("All saved banks","Minden mentett bank")}};for _,c in ipairs(P:Guilds(self.filters)) do out[#out+1]={value=c.key,label=c.name.." / "..c.realm.." / "..c.account} end;return out end,function(value) self.filters.guild=value;self.filters.bankTab=nil;self:OpenPanelOptions() end,self.filters.guild}
  menus[2]={T("Bank tab","Banklap"),function() local out={{value="",label=T("All tabs","Minden lap")}};for _,c in ipairs(P:Guilds(self.filters)) do if not self.filters.guild or self.filters.guild=="" or self.filters.guild==c.key then for tab,r in pairs(c.data.Tabs or {}) do out[#out+1]={value=tostring(tab),label=tab.." / "..(r.name or "?")} end end end;return out end,function(value) self.filters.bankTab=value end,self.filters.bankTab}
 elseif page=="auctions" then
  menus[1]={T("Auction type","Aukciótípus"),function() return {{value="",label=T("All types","Minden típus")},{value="Auctions",label=T("Sales","Eladások")},{value="Bids",label=T("Bids","Licitek")}} end,function(value) self.filters.auctionKind=value end,self.filters.auctionKind}
  menus[2]={T("Market","Piac"),function() return {{value="",label=T("All markets","Minden piac")},{value="0",label="Faction"},{value="1",label="Neutral"}} end,function(value) self.filters.market=value end,self.filters.market}
 end
 if surface=="quests" then action("Read current character's quest history","Aktuális karakter questelőzményének lekérése",function() local ok,why=G.PersonalNative:QueryHistory();if not ok then G.Error(why) end end) end
 if surface=="mail" or surface=="pets" then action("Deadline / learning filters...","Lejárati / tanulhatósági szűrők...",function() f:Hide();self:OpenDetailFilters() end) end
 f.title:SetText(self:PageLabel(page)..T(" · options"," · beállítások"));f.close:SetText(T("Close","Bezárás"));local y=-50
 for n,b in ipairs(f.checks) do local d=checks[n];if d then b:ClearAllPoints();b:SetPoint("TOPLEFT",16,y);b.label:ClearAllPoints();b.label:SetPoint("TOPLEFT",45,y-3);b.label:SetText(d[1]);b.set=d[3];b:SetChecked(d[2]());b:Show();b.label:Show();y=y-29 else b:Hide();b.label:Hide() end end
 for n,item in ipairs(f.menus) do local d=menus[n];if d then item.label:ClearAllPoints();item.label:SetPoint("TOPLEFT",16,y);item.label:SetText(d[1]);item.choices=d[2];item.set=d[3];self.PlaceDropdown(item.menu,16,y-23,528);local selected=d[4] or "";local name=selected;for _,choice in ipairs(d[2]()) do if choice.value==selected then name=choice.label end end;UIDropDownMenu_SetText(item.menu,name);item.menu:Show();item.label:Show();y=y-70 else item.menu:Hide();item.label:Hide() end end
 for n,b in ipairs(f.actions) do local d=actions[n];if d then b:ClearAllPoints();b:SetPoint("TOPLEFT",16,y);b:SetText(d[1]);b.action=d[2];b:Show();y=y-32 else b:Hide() end end
 f:SetHeight(math.max(130,70-y));f:Show()
end
