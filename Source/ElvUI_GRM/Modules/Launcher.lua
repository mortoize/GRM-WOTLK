local function __m(value) local L=_G["ElvUI_GRM_DocumentationLocale"];return L and L:Source(value)or value end
-- One native launcher shared by the main UI and historical slash commands.
if not GRM335 or not GRM335.Enabled then return end
local G,S=GRM335,GRM335.Style
local L={texture="Interface\\AddOns\\ElvUI_GRM\\Textures\\launcher.tga"};G.Launcher=L
local function T(en,hu) return G.Translate(en,hu) end
local function combat() return InCombatLockdown and InCombatLockdown() end
local function character()
 GRM335CharDB=GRM335CharDB or {};return GRM335CharDB
end
local function angle(value)
 value=tonumber(value);if value and value==value and value~=math.huge and value~=-math.huge then return value%360 end
end
function L:Angle()
 local c=character();local old=type(c.rc11Minimap)=="table" and c.rc11Minimap
 return angle(c.minimapAngle) or angle(old and old.angle) or 220
end
function L:IsEnabled()
 local value=character().rc11Minimap;local old=type(value)=="table" and value
 return G.Store.GetSettings().minimap~=false and not (old and old.hidden==true)
end
function L:SetEnabled(enabled)
 enabled=enabled==true;local c=character();G.Store.GetSettings().minimap=enabled
 if type(c.rc11Minimap)=="table" then c.rc11Minimap.hidden=not enabled end
 self:Ensure();self:Refresh()
end
function L:Command(message)
 local command=tostring(message or ""):lower():match("^%s*(.-)%s*$")
 if command=="hide" or command=="off" then self:SetEnabled(false)
 elseif command=="show" or command=="on" then self:SetEnabled(true)
 else self:SetEnabled(not self:IsEnabled()) end
end
function L:Docked()
 local b=self.button;if not b then return false end
 local dock=MortoizeCarboniteRevisited and MortoizeCarboniteRevisited.MinimapDock
 if dock and dock.enabled and dock.items and dock.items[b] then return true end
 local parent=b:GetParent();return parent and parent~=Minimap and parent~=UIParent or false
end
function L:Position()
 local b=self.button;if not b or not Minimap or combat() or self:Docked() then return end
 local radians=math.rad(self:Angle())
 b:ClearAllPoints();b:SetPoint("CENTER",Minimap,"CENTER",math.cos(radians)*80,math.sin(radians)*80)
 self.positioned=true
end
function L:StopDrag()
 local b=self.button;if not b then return end
 if self.dragGesture then self.suppressUntil=GetTime()+.15 end
 self.dragGesture=nil;self.dragging=nil
 if b:GetScript("OnUpdate")==self.dragUpdate then b:SetScript("OnUpdate",nil) end
end
function L:Drag()
 if combat() or self:Docked() then self:StopDrag();return end
 local mx,my=Minimap:GetCenter();local scale=Minimap:GetEffectiveScale()
 if not mx or not my or not scale or scale<=0 then return end
 local cx,cy=GetCursorPosition();local dx,dy=cx/scale-mx,cy/scale-my
 if dx==0 and dy==0 then return end
 local a
 if math.atan2 then a=math.deg(math.atan2(dy,dx))
 elseif dx==0 then a=dy>0 and 90 or -90
 else a=math.deg(math.atan(dy/dx));if dx<0 then a=a+180 end end
 local c=character();c.minimapAngle=a%360
 if type(c.rc11Minimap)=="table" then c.rc11Minimap.angle=c.minimapAngle end
 self:Position()
end
function L:Actions()
 local actions={
  {"Roster","Taglista",function() G.UI.Show();G.UI.ShowTab("ROSTER") end},
  {"Own characters","Saját karakterek",function() G.UI.Show();G.UI.ShowTab("PERSONAL") end},
  {"Synchronization","Szinkron",function() G.UI.Show();G.UI.ShowTab("SYNC") end},
  {"Settings","Beállítások",function() G.OpenOptions() end},
  {"Help","Súgó",function() G.OpenHelp() end},
 }
 if G.Permissions and G.Permissions.Can("EditGuildNote") and GRM335_Runtime and GRM335_Runtime.ToggleBulkFrame then
  actions[#actions+1]={"Note tools...","Note műveletek...",function() if G.Permissions.Can("EditGuildNote") then GRM335_Runtime.ToggleBulkFrame() end end}
 end
 return actions
end
function L:OpenMenu()
 if self.menu and self.menu:IsShown() then self.menu:Hide();return end
 if not self.menu then
  local menu=CreateFrame("Frame","GRM335LauncherMenu",UIParent);self.menu=menu
  menu:Hide();menu:SetFrameStrata("DIALOG");menu:SetFrameLevel(180);menu:SetClampedToScreen(true);menu:EnableMouse(true);S:Frame(menu)
  menu.dismiss=CreateFrame("Button",nil,UIParent);menu.dismiss:SetAllPoints(UIParent);menu.dismiss:SetFrameStrata("DIALOG");menu.dismiss:SetFrameLevel(179)
  menu.dismiss:SetScript("OnClick",function() menu:Hide() end);menu.dismiss:Hide()
  menu:HookScript("OnShow",function() menu.dismiss:Show() end);menu:HookScript("OnHide",function() menu.dismiss:Hide() end)
  UISpecialFrames=UISpecialFrames or {};table.insert(UISpecialFrames,"GRM335LauncherMenu")
  menu.title=menu:CreateFontString(nil,"OVERLAY");menu.title:SetPoint("TOPLEFT",10,-8);menu.title:SetSize(186,22);menu.title:SetJustifyH("LEFT");S:Font(menu.title,12,"gold")
  menu.rows={}
  for n=1,6 do
   local row=CreateFrame("Button",nil,menu,"UIPanelButtonTemplate");menu.rows[n]=row
   row.grmTextButton=true;row:SetSize(186,25);row:SetPoint("TOPLEFT",10,-34-(n-1)*28);S:Control(row)
   row:SetScript("OnClick",function(b) local action=b.action;menu:Hide();if action then action() end end)
  end
 end
 local menu=self.menu;local actions=self:Actions();menu.title:SetText(__m("GuildRosterManager"))
 local fontSize=tonumber(ElvUI[1].db and ElvUI[1].db.general and ElvUI[1].db.general.fontSize) or 11
 local rowHeight,headerHeight=math.max(25,fontSize+9),math.max(22,fontSize+9);local width=206
 for n,row in ipairs(menu.rows) do local action=actions[n];if action then row.action=action[3];row:SetText(T(action[1],action[2]));row:Show()
  local font=row:GetFontString();if font and font.GetStringWidth then width=math.max(width,font:GetStringWidth()+40) end
 else row.action=nil;row:Hide() end end
 if menu.title.GetStringWidth then width=math.max(width,menu.title:GetStringWidth()+20) end
 menu.title:SetSize(width-20,headerHeight)
 for n,row in ipairs(menu.rows) do row:SetSize(width-20,rowHeight);row:ClearAllPoints();row:SetPoint("TOPLEFT",10,-headerHeight-12-(n-1)*(rowHeight+3)) end
 menu:SetSize(width,headerHeight+20+#actions*(rowHeight+3));menu:ClearAllPoints();menu:SetPoint("TOPRIGHT",self.button,"BOTTOMLEFT",-2,-2)
 menu:Show()
end
function L:Tooltip()
 GameTooltip:SetOwner(self.button,"ANCHOR_LEFT");GameTooltip:SetText(__m("|cff76b8e7Mortoize's|r |cffd7b56dGuildRosterManager|r · v")..(G.Version or ""),unpack(S.gold))
 GameTooltip:AddLine(T("Left click: open / close","Bal kattintás: megnyitás / elrejtés"),.85,.85,.85)
 GameTooltip:AddLine(T("Right click: quick menu","Jobb kattintás: gyorsmenü"),.85,.85,.85)
 GameTooltip:AddLine(self:Docked() and T("Position is managed by the button dock.","A helyzetet a gombgyűjtő kezeli.") or T("Drag: move around the minimap","Húzás: mozgatás a minimap körül"),unpack(S.blue))
 GameTooltip:Show()
end
function L:Refresh()
 local b=self.button;if not b then return end
 local docked=self:Docked()
 if docked then self:StopDrag() elseif self.wasDocked or not self.positioned then self:Position() end
 self.wasDocked=docked
 if self:IsEnabled() then b:Show() else b:Hide() end
end
function L:Ensure()
 if not Minimap then return end
 if self.button then if G.UI then G.UI.frames.minimap=self.button end;self:Refresh();return self.button end
 local b=_G.GRM335MinimapButton or CreateFrame("Button","GRM335MinimapButton",Minimap);self.button=b
 if b.GetRegions then for _,region in ipairs({b:GetRegions()}) do if region.GetObjectType and region:GetObjectType()=="Texture" then region:Hide() end end end
 if not self:Docked() then b:SetScript("OnUpdate",nil) end
 b:SetSize(32,32);b:SetFrameStrata("MEDIUM");b:SetFrameLevel(Minimap:GetFrameLevel()+8);b:EnableMouse(true)
 b.icon=b:CreateTexture(nil,"ARTWORK");b.icon:SetAllPoints();b.icon:SetTexture(self.texture)
 b:SetNormalTexture(self.texture);b:SetPushedTexture(self.texture);b:SetHighlightTexture(self.texture,"ADD")
 b:RegisterForClicks("LeftButtonUp","RightButtonUp");b:RegisterForDrag("LeftButton")
 b:SetScript("OnClick",function(_,key)
  if self.dragGesture or GetTime()<(self.suppressUntil or 0) then return end
  if key=="RightButton" then self:OpenMenu() elseif key=="LeftButton" then if self.menu then self.menu:Hide() end;G.UI.Toggle() end
 end)
 b:SetScript("OnEnter",function() self:Tooltip() end);b:SetScript("OnLeave",function() GameTooltip:Hide() end)
 self.dragUpdate=function() self:Drag() end
 b:SetScript("OnDragStart",function()
  self.dragGesture=true;if self.menu then self.menu:Hide() end
  if combat() or self:Docked() then return end
  self.dragging=true;b:SetScript("OnUpdate",self.dragUpdate)
 end)
 b:SetScript("OnDragStop",function() self:StopDrag() end)
 b:HookScript("OnHide",function() self:StopDrag();GameTooltip:Hide();if self.menu then self.menu:Hide() end end)
 if hooksecurefunc then hooksecurefunc(b,"SetParent",function() if self:Docked() then self.wasDocked=true;self:StopDrag();if self.menu then self.menu:Hide() end end end) end
 if G.UI then G.UI.frames.minimap=b end
 self:Refresh();return b
end
local events=CreateFrame("Frame");L.events=events
for _,event in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED"}) do events:RegisterEvent(event) end
events:SetScript("OnEvent",function() L:Ensure() end)
