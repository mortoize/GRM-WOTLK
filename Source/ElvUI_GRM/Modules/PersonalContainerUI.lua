if not GRM335 or not GRM335.Enabled then return end
local G,P,U,S=GRM335,GRM335.Personal,GRM335.PersonalUI,GRM335.Style
local V=G.PersonalViews
local B={buttons={},offset=0};G.PersonalContainers=B
local function T(a,b) return G.Translate(a,b) end
function B:Create()
 local f=CreateFrame("Frame",nil,U.frame);f:SetPoint("TOPLEFT",196,-108);f:SetPoint("BOTTOMRIGHT",-14,40);self.frame=f
 self.title=f:CreateFontString(nil,"OVERLAY");self.title:SetPoint("TOPLEFT",0,0);self.title:SetWidth(740);self.title:SetJustifyH("LEFT");S:Font(self.title)
 self.menu=U.Dropdown(f,0,-34,420,function()
  local out={{value="",label=T("All containers","Minden tároló")}}
  for _,c in ipairs(P:Characters(U.character,U.group,U.filters)) do local raw=P:Source("Containers",c)
   for name,r in pairs(raw and raw.Containers or {}) do out[#out+1]={value=c.key.."/"..name,label=c.name.." / "..name.." / "..tostring(r.freeslots or "?").." / "..tostring(r.size or "?")} end
  end;return out
 end,function(value) U.filters.containerKey=value;B.offset=0;U:BuildView() end)
 UIDropDownMenu_SetText(self.menu,T("All containers","Minden tároló"))
 for index=1,96 do
  local b=CreateFrame("Button",nil,f);b:SetSize(42,42);S:Frame(b)
  b.icon=b:CreateTexture(nil,"ARTWORK");b.icon:SetPoint("TOPLEFT",2,-2);b.icon:SetPoint("BOTTOMRIGHT",-2,2);b.icon:SetTexCoord(.08,.92,.08,.92)
  b.count=b:CreateFontString(nil,"OVERLAY");b.count:SetPoint("BOTTOMRIGHT",-2,2);S:Font(b.count)
  b.location=b:CreateFontString(nil,"OVERLAY");b.location:SetPoint("TOPLEFT",2,-2);S:Font(b.location,8)
  b:SetScript("OnEnter",function(self)
   local r=self.data;if not r then return end;GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
   if r.link then pcall(GameTooltip.SetHyperlink,GameTooltip,r.link) else GameTooltip:AddLine(r.id and ("item:"..r.id) or r.known and T("Empty slot","Üres slot") or T("Unknown slot","Ismeretlen slot"),1,1,1,true) end
   GameTooltip:AddLine(r.characterName.." / "..r.source.." · "..V.Stamp(r.at),.7,.8,.9,true);GameTooltip:Show()
  end)
  b:SetScript("OnLeave",function() GameTooltip:Hide() end)
  b:RegisterForClicks("LeftButtonUp","RightButtonUp")
  b:SetScript("OnClick",function(self,which)
   local r=self.data;if not r then return end
   U.selected={character=r.character,link=r.link,itemID=r.id,cells={r.container..":"..r.slot,r.link or "?"}}
   if which=="RightButton" then U:OpenRowActions()
   elseif r.link and IsShiftKeyDown() then local chat=ChatEdit_GetLastActiveWindow and ChatEdit_GetLastActiveWindow();if chat and chat:IsShown() then chat:Insert(r.link) end
   elseif r.link and IsControlKeyDown() and DressUpItemLink then DressUpItemLink(r.link) end
  end)
  self.buttons[index]=b
 end
 f:EnableMouseWheel(true);f:SetScript("OnMouseWheel",function(_,d) B.offset=math.max(0,math.min(math.max(0,#(B.slots or {})-(B.visible or 1)),B.offset-d*(B.columns or 12)));U:Paint() end)
end
function B:BuildSlots(key,group,filters,query)
 filters=filters or {};query=tostring(query or ""):lower()
 local slots,capacities,metadata={},{},{}
 local scoped=P:Characters(key,group,filters)
 for _,c in ipairs(scoped) do local raw=P:Source("Containers",c);local names={}
 for name in pairs(raw and raw.Containers or {}) do if not filters.containerKey or filters.containerKey=="" or filters.containerKey==c.key.."/"..name then names[#names+1]=name end end;table.sort(names)
 for _,name in ipairs(names) do local bag=raw.Containers[name];local at=tonumber(bag.lastUpdate or raw.lastUpdate);if at and at<=0 then at=nil end
  local highest=0;for slot in pairs(bag.ids or {}) do if type(slot)=="number" then highest=math.max(highest,slot) end end
  local bagID=tonumber(name:match("Bag(%-?%d+)"));local source=bagID==-2 and "Keyring" or bagID and bagID>=0 and bagID<=4 and "Bag" or "Bank"
  if (not filters.source or filters.source=="" or filters.source==source) and (not filters.sources or filters.sources[source]~=false) then
   capacities[#capacities+1]=c.name.." / "..source
   for slot=1,math.max(tonumber(bag.size) or 0,highest) do local id=bag.ids and bag.ids[slot];local m=id and (metadata[id] or G.PersonalIndex:Metadata(id))
    if id and not metadata[id] then
     if not m.known then local title,link,quality,_,_,_,_,_,_,icon=GetItemInfo(id);if title then m={name=title,link=link,quality=quality,icon=icon,known=true} end end
     metadata[id]=m
    end
    local record={id=id,character=c.key,realm=c.realm,account=c.account,faction=c.faction,class=c.class,source=source}
    local location=source
    local matches=id and G.PersonalIndex:Matches(record,filters) and (query=="" or (m.name.." "..c.name.." "..source.." "..location.." "..id):lower():find(query,1,true))
    local empty=not id and at~=nil and query=="" and not filters.quality and not filters.kind and not filters.subtype and not filters.slot and not filters.minIlvl and not filters.minLevel and not filters.maxLevel
    if matches or empty then slots[#slots+1]={character=c.key,characterName=c.name,realm=c.realm,account=c.account,source=source,container=name,slot=slot,id=id,link=bag.links and bag.links[slot] or m and m.link,count=bag.counts and bag.counts[slot] or id and 1,at=at,known=at~=nil,icon=m and m.icon,quality=m and m.quality} end
    if slot%64==0 and coroutine.running() then coroutine.yield() end
   end
  end
 end
 end
 return slots,capacities,#scoped
end
local oldGet=V.Get
function V:Get(page,key,query,group,filters)
 local result=oldGet(self,page,key,query,group,filters)
 if page=="bags" and filters and filters.containerGrid then result.containerSlots,result.capacities,result.characterCount=B:BuildSlots(key,group,filters,query) end
 return result
end
function B:Paint()
 if U.page~="bags" or not U.filters.containerGrid then if self.frame then self.frame:Hide() end;return false end
 if not self.frame then self:Create() end
 self.frame:Show();for _,list in ipairs({U.rows,U.headers,U.sortButtons}) do for _,f in ipairs(list) do f:Hide() end end;U.previous:Hide();U.next:Hide()
 local slots=U.view.containerSlots or {};self.slots=slots;self.title:SetText((U.view.characterCount or 0)..T(" characters · "," karakter · ")..table.concat(U.view.capacities or {}," / "));self.title:SetHeight(30)
 local width=math.max(300,U.frame:GetWidth()-210);local height=math.max(180,U.frame:GetHeight()-148);local columns=math.max(4,math.floor(width/48));local visible=math.min(96,columns*math.max(1,math.floor((height-86)/48)))
 self.visible=visible;self.columns=columns;self.offset=math.min(self.offset,math.max(0,#slots-visible))
 for index,b in ipairs(self.buttons) do local r=index<=visible and slots[self.offset+index];b.data=r
  if r then b:ClearAllPoints();b:SetPoint("TOPLEFT",((index-1)%columns)*48,-76-math.floor((index-1)/columns)*48);b.icon:SetTexture(r.icon or (r.id and "Interface\\Icons\\INV_Misc_QuestionMark" or nil));b.count:SetText(r.count and r.count>1 and r.count or "");b.location:SetText("")
   local quality=ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[r.quality];if b.SetBackdropBorderColor then b:SetBackdropBorderColor(quality and quality.r or .2,quality and quality.g or .2,quality and quality.b or .2) end;b:Show()
  else b:Hide() end
 end
 U.title:SetText(T("Containers: saved slots","Tárolók: mentett slotok"));U.status:SetText(#slots..T(" slots · wheel: scroll · right-click: row actions · missing capacity stays unknown."," slot · görgő: lapozás · jobb klikk: sorműveletek · az ismeretlen kapacitás ismeretlen marad."));return true
end
local oldPaint=U.Paint
function U:Paint()
 oldPaint(self);if self.view then B:Paint() end
end
