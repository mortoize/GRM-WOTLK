-- Explicit 3.3.5 widget methods; dropdown initialization invokes the builder NOW.
T.widgets={};local create=CreateFrame
local function font(r,kind)
 function r:GetObjectType() return kind or "FontString" end
 function r:SetTextColor(...) self.color={...} end
 function r:SetJustifyV() end
 function r:ClearAllPoints() self.point=nil end
 function r:SetHeight(n) self.height=n end
 function r:SetAlpha(n) self.alpha=n end
 function r:SetAllPoints() end
 function r:SetTexture(...) self.texture={...} end
 function r:SetBlendMode() end
 function r:SetTexCoord() end
 function r:SetSize(w,h) self.width=w;self.height=h end
 function r:GetWidth() return self.width or 100 end
 function r:GetStringWidth() return #(self.text or "")*6 end
 function r:GetStringHeight() return 14 end
 function r:FontTemplate(face,size) self.font={face or "ProfileFont",size or ElvUI[1].db.general.fontSize,"OUTLINE"} end
 return r
end
CreateFrame=function(kind,name,parent,template)
 local f=create(kind,name,parent,template);T.widgets[#T.widgets+1]=f;f.visible=true;f.kind=kind;f.children={};f.regions={}
 -- Native GetName is nil on anonymous widgets; never invent a fallback name.
 function f:GetName() return name end
 function f:GetScript(script) return self.scripts[script] end
 if parent and parent.children then parent.children[#parent.children+1]=f end
 function f:GetObjectType() return self.kind end
 function f:GetChildren() return unpack(self.children) end
 function f:GetRegions() return unpack(self.regions) end
 function f:GetBackdrop() return self.backdropDefinition or self.template and {} end
 function f:SetBackdrop(v) self.backdropDefinition=v end
 function f:SetAlpha(n) self.alpha=n end
 function f:GetText() return self.text end
 function f:SetText(s) local old=self.text;self.text=s;if kind=="EditBox" and old~=s then self:Fire("OnTextChanged") end end
 function f:FontTemplate(face,size) self.font={face or "ProfileFont",size or 12,"OUTLINE"} end
 function f:SetTextColor(...) self.color={...} end
 function f:GetFontString() return self.buttonFont end
 function f:SetSize(w,h) self.width=w;self.height=h end
 function f:GetWidth() return self.width or 1000 end
 function f:GetHeight() return self.height or 538 end
 function f:SetAllPoints(p) p=p or self.parent;self.width=p and p:GetWidth();self.height=p and p:GetHeight() end
 function f:IsVisible() return self.visible and (not self.parent or not self.parent.IsVisible or self.parent:IsVisible()) end
 for _,method in ipairs({"SetJustifyH","SetJustifyV","SetAutoFocus","SetMaxLetters","SetTextInsets","SetMultiLine","EnableMouse","EnableMouseWheel","SetFontObject","SetBackdropColor","SetBackdropBorderColor","SetToplevel","RegisterForDrag","RegisterForClicks","SetMovable","SetNormalTexture","SetHighlightTexture","SetPushedTexture","SetDisabledTexture","SetHitRectInsets","SetScrollChild","SetVerticalScroll","SetHorizontalScroll","EnableKeyboard","SetMaxBytes"}) do f[method]=function() end end
 function f:SetVerticalScroll(value) self.verticalScroll=math.max(0,tonumber(value) or 0) end
 function f:GetVerticalScroll() return self.verticalScroll or 0 end
 function f:SetScrollChild(child) self.scrollChild=child end
 function f:SetChecked(v) self.checked=v end
 function f:GetChecked() return self.checked end
 function f:GetBackdropBorderColor() return unpack(self.borderColor or {.15,.16,.17,1}) end
 function f:SetBackdropBorderColor(...) self.borderColor={...} end
 function f:SetBlinkSpeed(value) self.blinkSpeed=value end
 function f:EnableMouse(value) self.mouseEnabled=value end
 function f:EnableKeyboard(value) self.keyboardEnabled=value end
 function f:IsMouseEnabled() return self.mouseEnabled~=false end
 function f:IsKeyboardEnabled() return self.keyboardEnabled~=false end
 function f:SetParent(parent) self.parent=parent end
 function f:SetMultiLine(value) self.multiline=value end
 function f:ClearFocus() if self.focus then self.focus=false;if T.focused==self then T.focused=nil end;self:Fire("OnEditFocusLost") end end
 function f:HasFocus() return self.focus==true end
 function f:SetFocus()
  if self.focus or not self:IsVisible() or not self:IsMouseEnabled() or not self:IsKeyboardEnabled() then return end
  if T.focused and T.focused~=self then T.focused:ClearFocus() end
  T.focused=self;self.focus=true;self:Fire("OnEditFocusGained")
 end
 local hide=f.Hide
 function f:Hide()
  hide(self)
  local child=T.focused;local parent=child and child.parent;while parent do if parent==self then child:Fire("OnHide");break end;parent=parent.parent end
 end
 function f:Enable() self.enabled=true end
 function f:Disable() self.enabled=false end
 function f:SetMinMaxValues(lo,hi) self.minimum=lo;self.maximum=hi end
 function f:GetMinMaxValues() return self.minimum or 0,self.maximum or 1 end
 function f:SetValue(n) local old=self.value;self.value=n;if old~=n then self:Fire("OnValueChanged",n) end end
 function f:GetValue() return self.value or 0 end
 function f:SetValueStep() end
 function f:SetOrientation() end
 function f:SetThumbTexture() end
 function f:SetScale(n) self.scale=n end
 function f:GetScale() return self.scale or 1 end
 function f:GetCenter() return 500,500 end
 function f:SetAttribute(key,value) self.attributes=self.attributes or {};self.attributes[key]=value;self:Fire("OnAttributeChanged",key,value) end
 function f:GetAttribute(key) return self.attributes and self.attributes[key] end
 function f:LockHighlight() self.highlighted=true end
 function f:UnlockHighlight() self.highlighted=false end
 function f:CreateFontString()
  local r=font(create("Frame"):CreateFontString());self.regions[#self.regions+1]=r;return r
 end
 function f:CreateTexture() local r=font(create("Frame"):CreateFontString(),"Texture");self.regions[#self.regions+1]=r;return r end
 if kind=="Button" then f.buttonFont=f:CreateFontString() end
 if template=="UIDropDownMenuTemplate" and name then
  for _,suffix in ipairs({"Left","Middle","Right","Text"}) do _G[name..suffix]=f:CreateFontString() end
  local b=CreateFrame("Button",name.."Button",f);b:SetScript("OnClick",function(self) ToggleDropDownMenu(1,nil,self:GetParent(),nil,nil,nil,nil,self) end)
 end
 return f
end
UIParent=CreateFrame("Frame","UIParent");UIParent:SetSize(1280,800)
local currentDropdown
function UIDropDownMenu_SetWidth(f,w) f.width=w end
function UIDropDownMenu_SetText(f,s) f.text=s end
function UIDropDownMenu_SetSelectedValue(f,v) f.value=v end
function UIDropDownMenu_CreateInfo() return {} end
function UIDropDownMenu_AddButton(info) table.insert(currentDropdown.entries,info) end
function UIDropDownMenu_Initialize(f,fn) f.builder=fn;f.entries={};currentDropdown=f;fn();currentDropdown=nil end
local E=ElvUI[1];E.db.general={fontSize=12};E.media={textcolor={.8,.85,.9}}
local skins={}
for _,method in ipairs({"HandleButton","HandleEditBox","HandleCheckBox","HandleDropDownBox","HandleScrollBar"}) do skins[method]=function(_,f) f.nativeSkin=method end end
function skins:HandleEditBox(f) f.nativeSkin="HandleEditBox";f.backdrop=f.backdrop or CreateFrame("Frame",nil,f) end
function E:GetModule(name) assert(name=="Skins");return skins end
function E:UpdateFontTemplates() end
function SetItemRef(token) T.openedLink=token end
GRM335.UI={frames={contentTabs={}}}
function GRM335.Translate(en,hu) return ElvUI_GRMLanguage=="hu" and hu or en end
function GRM335.Error(message) error(message) end
SlashCmdList={}
