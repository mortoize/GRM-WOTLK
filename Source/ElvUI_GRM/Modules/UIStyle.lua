if not GRM335 or not GRM335.Enabled then return end
local G,E=GRM335,ElvUI[1]
local S={gold={215/255,181/255,109/255},blue={118/255,184/255,231/255}}
G.Style=S
local fonts=setmetatable({},{__mode="k"})
local function rgb(color)
 return color and (color.r or color[1]) or 1,color and (color.g or color[2]) or 1,color and (color.b or color[3]) or 1
end
function S:TextColor(role)
 if role=="success" then return rgb(GREEN_FONT_COLOR or {r=.2,g=1,b=.2}) end
 if role=="warning" then return rgb(NORMAL_FONT_COLOR or {r=1,g=.82,b=0}) end
 if role=="muted" then return rgb(GRAY_FONT_COLOR or {r=.65,g=.65,b=.65}) end
 return rgb(role and self[role] or E.media and E.media.textcolor or HIGHLIGHT_FONT_COLOR)
end
function S:Font(font,size,role)
 if not font then return end
 local configured=E.db and E.db.general and E.db.general.fontSize or 11
 if font.FontTemplate then font:FontTemplate(nil,math.max(8,configured+(size or 11)-11)) end
 fonts[font]={size=size,role=role}
 if font.SetTextColor then font:SetTextColor(self:TextColor(role)) end
end
function S:Frame(frame)
 if frame and frame.SetTemplate and not frame.grmPanelStyled then frame:SetTemplate("Default");frame.grmPanelStyled=true end
 if frame and frame.HookScript and not frame.grmStyleHook then
  frame.grmStyleHook=true;frame:HookScript("OnShow",function(self) S:Tree(self) end)
 end
end
function S:Raised(frame)
 self:Frame(frame)
 local r,g,b=rgb(E.media and E.media.backdropcolor or E.db and E.db.general and E.db.general.backdropcolor)
 if frame.SetBackdropColor then frame:SetBackdropColor(math.min(1,r*1.22),math.min(1,g*1.22),math.min(1,b*1.22),1) end
end
function S:Control(frame)
 if not frame then return end
 local kind=frame.GetObjectType and frame:GetObjectType()
 local skins=E.GetModule and E:GetModule("Skins",true)
 if skins and not frame.grmNativeSkin then
  if kind=="CheckButton" and skins.HandleCheckBox then skins:HandleCheckBox(frame);frame.grmNativeSkin=true
  elseif kind=="EditBox" and skins.HandleEditBox then
   if frame.StripTextures then frame:StripTextures() end
   skins:HandleEditBox(frame);frame.grmNativeSkin=true
  elseif kind=="Button" and (frame.grmTextButton or frame.GetText and frame:GetText()~=nil or frame.GetFontString and frame:GetFontString()) and skins.HandleButton then
   if frame.StripTextures then frame:StripTextures() end
   skins:HandleButton(frame,true);frame.grmNativeSkin=true
  elseif kind=="Slider" and skins.HandleScrollBar and frame.GetName and tostring(frame:GetName()):find("Scroll") then skins:HandleScrollBar(frame);frame.grmNativeSkin=true end
 end
 if kind=="EditBox" then
  self:Font(frame)
  if self.StyleInput then self:StyleInput(frame,frame.grmInputBorder or frame.backdrop,frame.grmInputViewport) end
 end
 if frame.GetFontString then self:Font(frame:GetFontString());local L=_G["ElvUI_GRM_DocumentationLocale"];if kind=="Button" and L then L:FitButton(frame)end end
end
-- Selection is persistent, unlike the native mouse-over highlight cleared by skins.
function S:Select(frame,selected,quiet)
 if not frame then return end
 frame.grmSelected=selected==true;frame.grmQuiet=quiet==true
 if not frame.grmSelection then
  local fill=frame:CreateTexture(nil,"BACKGROUND");fill:SetPoint("TOPLEFT",1,-1);fill:SetPoint("BOTTOMRIGHT",-1,1);fill:SetTexture(unpack(self.blue));fill:SetAlpha(.16);frame.grmSelection=fill
  local line=frame:CreateTexture(nil,"OVERLAY");line:SetPoint("BOTTOMLEFT",1,1);line:SetPoint("BOTTOMRIGHT",-1,1);line:SetHeight(1);line:SetTexture(unpack(self.blue));frame.grmSelectionLine=line
  frame:HookScript("OnLeave",function(b) if b.grmSelected and b.SetBackdropBorderColor then b:SetBackdropBorderColor(unpack(S.blue)) end end)
 end
 if selected then frame.grmSelection:Show() else frame.grmSelection:Hide() end
 if selected and not quiet then frame.grmSelectionLine:Show() else frame.grmSelectionLine:Hide() end
 if frame.SetBackdropColor then
  local r,g,b=rgb(E.media and E.media.backdropcolor or E.db and E.db.general and E.db.general.backdropcolor)
  frame:SetBackdropColor(r,g,b,quiet and not selected and 0 or 1)
 end
 if frame.SetBackdropBorderColor then
  local r,g,b=rgb(E.media and E.media.bordercolor)
  if selected then r,g,b=unpack(self.blue) end
  frame:SetBackdropBorderColor(r,g,b,quiet and not selected and 0 or 1)
 end
 local font=frame.GetFontString and frame:GetFontString();if font then self:Font(font,nil,selected and "blue" or nil) end
end
function S:Rule(parent)
 local line=parent:CreateTexture(nil,"BORDER");line:SetTexture(rgb(E.media and E.media.bordercolor));line:SetAlpha(.65);return line
end
function S:Close(frame)
 local skins=E.GetModule and E:GetModule("Skins",true)
 if skins and skins.HandleCloseButton then skins:HandleCloseButton(frame);frame.grmNativeSkin=true end
end
function S:Tree(frame)
 if not frame then return end
 frame.grmTreeStyled=true
 if frame.GetBackdrop and frame:GetBackdrop() and frame.SetTemplate and not frame.grmNativeSkin then self:Frame(frame) end
 self:Control(frame)
 if frame.GetRegions then for _,region in ipairs({frame:GetRegions()}) do
  if region.GetObjectType and region:GetObjectType()=="FontString" and not fonts[region] then self:Font(region) end
 end end
 if frame.GetChildren then for _,child in ipairs({frame:GetChildren()}) do
  -- ElvUI creates these edge-only frames itself. Applying Default to each
  -- decoration would create another pair of borders recursively in non-pixel mode.
  if child~=frame.iborder and child~=frame.oborder then self:Tree(child) end
 end end
end
function S:RefreshFonts() for font,config in pairs(fonts) do self:Font(font,config.size,config.role) end end
if E.UpdateFontTemplates and hooksecurefunc then hooksecurefunc(E,"UpdateFontTemplates",function() S:RefreshFonts() end) end
