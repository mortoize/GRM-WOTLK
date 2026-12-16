-- Select only at the native constructor boundary; base retains its semantic kind.
local function MortoizeNativeWidget(gui,kind)
 if gui and gui.GetWidgetVersion and gui:GetWidgetVersion(kind..'-ElvUI')then return kind..'-ElvUI'end
 return kind
end
if not GRM335 or not GRM335.Enabled then return end
local A=GRM335.Style
local E=ElvUI[1]
local inputs=setmetatable({},{__mode='k'})
local function visible(edit) return edit.IsVisible and edit:IsVisible() or (not edit.IsVisible and edit:IsShown()) end
local function focused(edit,r) return edit.HasFocus and edit:HasFocus() or (not edit.HasFocus and r.focused) end
local function paint(border,color,r)
 r.painting=true;border:SetBackdropBorderColor(unpack(color));r.painting=nil
end
function A:InputFocus(edit,focus)
 local r=inputs[edit];if not r then return end
 if focus~=nil then r.focused=focus end
 local active=r.focused and focused(edit,r) and visible(edit) and not r.mouseDisabled and not r.keyboardDisabled
 if active and not r.active and r.border and r.border.SetBackdropBorderColor then
  local red,green,blue,alpha
  if r.border.GetBackdropBorderColor then red,green,blue,alpha=r.border:GetBackdropBorderColor() end
  r.rest=red and {red,green,blue,alpha or 1} or {unpack(E.media.bordercolor)}
  r.active=true;paint(r.border,{A.blue[1],A.blue[2],A.blue[3],1},r)
 elseif not active and r.active then
  r.active=nil;paint(r.border,r.rest,r);r.rest=nil
 end
end
function A:SyncInputGeometry(edit,rebase)
 local r=inputs[edit];if not r or r.syncing then return end
 r.syncing=true
 local border=r.border;local parent=edit:GetParent();local host=parent
 if r.viewport then host=r.viewport:GetParent() elseif parent==border then host=border:GetParent() end
 local minimum=(host and host:GetFrameLevel() or 0)+2
 if r.viewport then
  local level=rebase==true and minimum or math.max(minimum,r.viewport:GetFrameLevel())
  if r.viewport:GetFrameLevel()~=level then r.viewport:SetFrameLevel(level) end
  minimum=level+1
 elseif parent==border then minimum=minimum+1 end
 local level=rebase==true and minimum or math.max(minimum,edit:GetFrameLevel())
 if border and border~=edit then
  border:EnableMouse(false)
  local behind=r.viewport and r.viewport:GetFrameLevel()-1 or level-1
  if border~=r.viewport and border:GetFrameLevel()~=behind then border:SetFrameLevel(behind) end
 end
 if edit:GetFrameLevel()~=level then edit:SetFrameLevel(level) end
 r.syncing=nil
end
function A:StyleInput(edit,border,viewport)
 if not edit then return end
 if not border then
  local skins=E.GetModule and E:GetModule('Skins',true)
  if not edit.grmNativeSkin and skins and skins.HandleEditBox then skins:HandleEditBox(edit);edit.grmNativeSkin=true end;border=edit.backdrop or edit
 end
 local r=inputs[edit]
 if not r then r={};inputs[edit]=r;edit.grmInputStyled=true end
 if r.border~=border then self:InputFocus(edit,false);r.border=border end
 r.viewport=viewport
 if edit.SetBlinkSpeed then edit:SetBlinkSpeed(.5) end
 if edit.IsMouseEnabled then r.mouseDisabled=edit:IsMouseEnabled()==false end
 if edit.IsKeyboardEnabled then r.keyboardDisabled=edit:IsKeyboardEnabled()==false end
 if border and not r.borderHooks then r.borderHooks=setmetatable({},{__mode='k'}) end
 if border and not r.borderHooks[border] and hooksecurefunc then
  r.borderHooks[border]=true
  hooksecurefunc(border,'SetBackdropBorderColor',function(_,red,green,blue,alpha)
   if r.border==border and r.active and not r.painting then
    r.rest={red,green,blue,alpha or 1}
    paint(border,{A.blue[1],A.blue[2],A.blue[3],1},r)
   end
  end)
 end
 if not r.hooked then
  r.hooked=true
  edit:HookScript('OnEditFocusGained',function(s) A:SyncInputGeometry(s);A:InputFocus(s,true) end)
  edit:HookScript('OnEditFocusLost',function(s) A:InputFocus(s,false) end)
  edit:HookScript('OnHide',function(s) s:ClearFocus();A:InputFocus(s,false) end)
  edit:HookScript('OnShow',function(s) A:SyncInputGeometry(s);A:InputFocus(s,focused(s,r)) end)
  edit:HookScript('OnMouseDown',function(s,button)
   if button=='LeftButton' and visible(s) and not r.mouseDisabled and not r.keyboardDisabled then s:SetFocus() end
  end)
  if hooksecurefunc then
   for _,method in ipairs({'EnableMouse','EnableKeyboard'}) do
    local control=method
    hooksecurefunc(edit,method,function(s,enabled)
     if control=='EnableMouse' then r.mouseDisabled=not enabled else r.keyboardDisabled=not enabled end
     if not enabled then s:ClearFocus();A:InputFocus(s,false) end
    end)
   end
   hooksecurefunc(edit,'SetFrameLevel',function(s) A:SyncInputGeometry(s) end)
   hooksecurefunc(edit,'SetParent',function(s) A:SyncInputGeometry(s,true) end)
  end
 end
 self:SyncInputGeometry(edit);self:InputFocus(edit,focused(edit,r))
end
function A:EnhanceEdit(edit)
 edit:SetFontObject('ChatFontNormal');edit:SetTextInsets(6,6,0,0);edit:SetAltArrowKeyMode(false)
 edit:EnableMouse(true);edit:EnableKeyboard(true)
 self:StyleInput(edit);self:Font(edit)
end

-- Dedicated native-widget pools keep focus hooks inside GRM's EC controls.
local widgets={{'GRM335Input','EditBox'},{'GRM335MultiInput','MultiLineEditBox'},{'GRM335Range','Slider'}}
function A:RegisterInputWidgets()
 local gui=LibStub and LibStub('AceGUI-3.0',true)
 if not gui or not gui.RegisterWidgetType or not gui.GetWidgetVersion then return false end
 for _,spec in ipairs(widgets) do
  local own,base=spec[1],spec[2]
  if (gui:GetWidgetVersion(own) or 0)<1 then
   gui:RegisterWidgetType(own,function()
    local w=gui:Create(MortoizeNativeWidget(gui,base));w.type=own
    local edit=w.editbox or w.editBox
    local acquire,release,setParent=w.OnAcquire,w.OnRelease,w.SetParent
    local function style()
     local border=base=='MultiLineEditBox' and w.scrollBG or base=='Slider' and edit or nil
     if border and not border.template and border.SetTemplate then border:SetTemplate('Default') end
     A:StyleInput(edit,border,base=='MultiLineEditBox' and w.scrollFrame or nil);A:Font(edit)
    end
    w.OnAcquire=function(self) acquire(self);edit:EnableKeyboard(true);style() end
    w.OnRelease=function(self) edit:ClearFocus();A:InputFocus(edit,false);if release then release(self) end end
    w.SetParent=function(self,parent) setParent(self,parent);A:SyncInputGeometry(edit,true) end
    w.frame:HookScript('OnShow',function() A:SyncInputGeometry(edit);A:InputFocus(edit,edit:HasFocus()) end)
    w.frame:HookScript('OnHide',function() edit:ClearFocus();A:InputFocus(edit,false) end)
    return w
   end,1)
  end
 end
 return true
end
function A:StyleInputOptions(node)
 if not self:RegisterInputWidgets() then return node end
 if node.type=='input' and not node.dialogControl and not node.control then node.dialogControl=node.multiline and widgets[2][1] or widgets[1][1]
 elseif node.type=='range' and not node.dialogControl and not node.control then node.dialogControl=widgets[3][1] end
 for _,child in pairs(node.args or {}) do self:StyleInputOptions(child) end
 return node
end

function A:ViewportInput(edit,viewport)
 if not edit or not viewport then return end
 self:Frame(viewport);edit.grmInputBorder=viewport.backdrop or viewport;edit.grmInputViewport=viewport;edit.grmNativeSkin=true
 self:Font(edit);self:StyleInput(edit,edit.grmInputBorder,viewport)
end
