-- Geometry/input primitives only. All native anchor points are retained.
local W={};W.__index=W
function W:SetPoint(point,...)
 local values={...};for i,p in ipairs(self.points)do if p[1]==point then table.remove(self.points,i);break end end
 table.insert(self.points,{point,unpack(values)})
end
function W:ClearAllPoints()self.points={}end
function W:GetNumPoints()return #self.points end
function W:GetPoint(i)return unpack(self.points[i or 1])end
function W:SetAllPoints(target)self:ClearAllPoints();self:SetPoint('TOPLEFT',target or self.parent,'TOPLEFT',0,0);self:SetPoint('BOTTOMRIGHT',target or self.parent,'BOTTOMRIGHT',0,0)end
function W:SetSize(w,h)self.width=w;self.height=h end
function W:SetWidth(v)self.width=v end
function W:SetHeight(v)self.height=v end
function W:GetWidth()return self.width end
function W:GetHeight()return self.height end
function W:GetParent()return self.parent end
function W:GetName()return self.name end
function W:GetObjectType()return self.kind end
function W:SetFrameStrata(v)self.strata=v end
function W:GetFrameStrata()return self.strata or self.parent and self.parent:GetFrameStrata()or'MEDIUM'end
function W:SetFrameLevel(v)self.level=v end
function W:GetFrameLevel()return self.level or self.parent and self.parent:GetFrameLevel()+1 or 0 end
function W:EnableMouse(v)self.mouse=v end
function W:EnableMouseWheel(v)self.wheel=v end
function W:RegisterForClicks(...)self.clicks={...}end
function W:RegisterForDrag(...)self.drags={...}end
function W:RegisterEvent(event)self.events=self.events or{};self.events[event]=true end
function W:SetNormalTexture(v)self.normalTexture=v end
function W:SetPushedTexture(v)self.pushedTexture=v end
function W:SetHighlightTexture(v)self.highlightTexture=v end
function W:SetToplevel(v)self.toplevel=v end
function W:SetClampedToScreen(v)self.clamped=v end
function W:SetScript(k,v)self.scripts[k]=v end
function W:GetScript(k)return self.scripts[k]end
function W:HookScript(k,v)local old=self.scripts[k];self.scripts[k]=function(...)if old then old(...)end;v(...)end end
function W:Fire(k,...)if self.scripts[k]then return self.scripts[k](self,...)end end
function W:IsShown()return self.shown end
function W:Show()if not self.shown then self.shown=true;self:Fire('OnShow')end end
function W:Hide()if self.shown then self.shown=false;self:Fire('OnHide')end end
function W:Raise()self.raised=true end
function W:SetBackdrop(v)self.backdrop=v end
function W:GetBackdrop()return self.backdrop end
function W:SetBackdropColor(...)self.background={...}end
function W:SetBackdropBorderColor(...)self.border={...}end
function W:SetTemplate(v)self.template=v;self.backdrop={native=true};self:SetBackdropColor(unpack(ElvUI[1].media.backdropcolor));self:SetBackdropBorderColor(.2,.2,.2,1)end
function W:SetText(v)self.text=tostring(v or'');if self.fontString then self.fontString:SetText(v)end end
function W:GetText()return self.text end
function W:GetFontString()return self.fontString end
function W:FontTemplate(_,size)self.fontSize=size;self.fontPath='ProfileFont'end
function W:SetTextColor(...)self.color={...}end
function W:SetJustifyH(v)self.justify=v end
function W:SetWordWrap(v)self.wrap=v end
function W:GetStringWidth()local text=(self.text or''):gsub('|c%x%x%x%x%x%x%x%x',''):gsub('|r','');local _,chars=text:gsub('[^\128-\191]','');return chars*(self.fontSize or 11)*.54 end
function W:SetTexture(...)self.texture={...}end
function W:SetBlendMode(v)self.blend=v end
function W:SetAlpha(v)self.alpha=v end
function W:SetScrollChild(v)self.scrollChild=v end
function W:SetVerticalScroll(v)self.vertical=v end
function W:SetValueStep(v)self.step=v end
function W:SetMinMaxValues(a,b)self.minimum=a;self.maximum=b;self:SetValue(self.value or 0)end
function W:SetValue(v)v=math.max(self.minimum or 0,math.min(self.maximum or 0,v));local old=self.value;self.value=v;if old~=v then self:Fire('OnValueChanged',v)end end
function W:GetValue()return self.value or 0 end
function W:GetRegions()return unpack(self.regions)end
function W:GetChildren()return unpack(self.children)end
function W:CreateFontString(name)local f=CreateFrame('FontString',name,self);table.insert(self.regions,f);return f end
function W:CreateTexture(name)local f=CreateFrame('Texture',name,self);table.insert(self.regions,f);return f end
function CreateFrame(kind,name,parent,template)
 local f=setmetatable({kind=kind,name=name,parent=parent,points={},scripts={},children={},regions={},shown=true,width=0,height=0},W)
 if parent then table.insert(parent.children,f)end;if name then _G[name]=f end
 if template=='UIPanelButtonTemplate'then f.fontString=f:CreateFontString()end
 return f
end
ElvUI={{db={general={fontSize=11}},media={backdropcolor={.12,.13,.14},bordercolor={.2,.2,.2}}}}
ElvUI[1].GetModule=function()return nil end
UIParent=CreateFrame('Frame','UIParent');UIParent:SetSize(1920,1080)
UISpecialFrames={};HIGHLIGHT_FONT_COLOR={r=1,g=1,b=1};GRAY_FONT_COLOR={r=.6,g=.6,b=.6}
GRM335={Enabled=true,Util={},Store={},Roster={},Sync={},Modules={}}
function GRM335.Translate(en)return en end
