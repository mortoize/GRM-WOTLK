-- Engine/template side only. Initialize, SetWidth/Text/SelectedValue,
-- ToggleDropDownMenu and button click bodies come from original FrameXML.
strsub=string.sub;strlen=string.len;gsub=string.gsub;strfind=string.find
function securecall(name,...) return _G[name](...) end
function issecure() return false end
function GetCVar(name) return name=="useUIScale" and "0" or "1" end
function PlaySound() end
for level=1,2 do
 local list=CreateFrame("Frame","DropDownList"..level,UIParent);list.numButtons=0;list.maxWidth=0;list:Hide()
 for _,suffix in ipairs({"Backdrop","MenuBackdrop"}) do _G[list:GetName()..suffix]=CreateFrame("Frame",list:GetName()..suffix,list) end
 for i=1,8 do
  local b=CreateFrame("Button",list:GetName().."Button"..i,list);b:SetID(i)
  _G[b:GetName().."Check"]=CreateFrame("Frame",b:GetName().."Check",b)
  _G[b:GetName().."NormalText"]=b:CreateFontString()
  b:SetScript("OnClick",function(self) UIDropDownMenuButton_OnClick(self) end)
 end
end
-- Rendering each menu item is fixture-owned; activation and native anchoring
-- are real. Store exact info fields on pooled list buttons for native clicks.
function UIDropDownMenu_AddButton(info,level)
 local menu=UIDROPDOWNMENU_INIT_MENU;local list=_G["DropDownList"..(level or 1)]
 if not menu.entries or list.numButtons==0 then menu.entries={} end
 local entry={};for k,v in pairs(info) do entry[k]=v end;menu.entries[#menu.entries+1]=entry
 list.numButtons=list.numButtons+1
 UIDropDownMenu_CreateFrames(level or 1,list.numButtons)
 local name=list:GetName().."Button"..list.numButtons
 local b=_G[name] or CreateFrame("Button",name,list)
 for k,v in pairs(info) do b[k]=v end
 if not _G[name.."Check"] then _G[name.."Check"]=CreateFrame("Frame",name.."Check",b) end
 if not _G[name.."NormalText"] then _G[name.."NormalText"]=b:CreateFontString() end
 b:SetText(info.text);b:SetScript("OnClick",function(self) UIDropDownMenuButton_OnClick(self) end);b:Show()
end
