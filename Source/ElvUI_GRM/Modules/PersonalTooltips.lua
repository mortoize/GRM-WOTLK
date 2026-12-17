local function __m(value) local L=_G["ElvUI_GRM_DocumentationLocale"];return L and L:Source(value)or value end
if not GRM335 or not GRM335.Enabled then return end
local G,P,I=GRM335,GRM335.Personal,GRM335.PersonalIndex
local function T(a,b) return G.Translate(a,b) end
local marker="|cffd7b56dGRM|r · "
local function owners(records)
 local names,seen={},{}
 for _,r in ipairs(records or {}) do local c=P:Get(r.character);if c and not seen[c.key] then seen[c.key]=true;names[#names+1]=c.name..(c.realm~=GetRealmName() and (" / "..c.realm) or "") end end
 table.sort(names);local total=#names;while #names>8 do table.remove(names) end
 return table.concat(names,", ")..(total>8 and (" +"..(total-8)) or "")
end
function I:Tooltip(tooltip)
 if P:DB().settings.itemTooltips==false or not tooltip.GetItem then return end
 local _,link=tooltip:GetItem();local id=type(link)=="string" and tonumber(link:match("item:(%d+)"));if not id then return end
 -- Native refresh paths can call SetItem repeatedly. Never append twice.
 local name=tooltip:GetName()
 for n=1,tooltip:NumLines() do local font=name and _G[name.."TextLeft"..n];if font and font:GetText() and font:GetText():find(marker,1,true) then return end end
 if not self.ready and not self.hasSnapshot then
  tooltip:AddLine(marker..(self.state=="error" and T("Local stock unavailable; open Data freshness.","Helyi készlet nem érhető el; részletek az Adatfrissességnél.") or T("Local stock index updating...","Helyi készletindex frissül...")),.7,.8,1);return
 end
 if self.state~="ready" then tooltip:AddLine(marker..T("Previous successful local snapshot","Korábbi sikeres helyi mentés"),.7,.8,1) end
 local settings=P:DB().settings;local verbose=settings.itemTooltipDetail~="compact";local f=G.PersonalIntegrations and G.PersonalIntegrations:TooltipScope() or {realm=not settings.tooltipAllRealms and GetRealmName() or nil}
 local count=self:Counts(id,f)
 if count and (count.total>0 or count.incoming>0 or count.expired>0) then
  tooltip:AddLine(marker..T("Known saved stock: ","Ismert mentett készlet: ")..count.total,.84,.71,.43)
  local parts={};for _,source in ipairs({"Bag","Keyring","Bank","Equipped","Mail","AH","Currency","GuildBank","Incoming"}) do local n=count.bySource[source];if n and n>0 then parts[#parts+1]=source.." "..n end end
  tooltip:AddLine(table.concat(parts," · "),.75,.8,.85,true)
  if count.expired>0 then tooltip:AddLine(T("Expired saved mail/AH snapshot: ","Lejárt mentett levél-/AH-adat: ")..count.expired,.8,.6,.4,true) end
  if verbose then
  local chars={};for key,n in pairs(count.byCharacter) do local c=P:Get(key);chars[#chars+1]=(c and (c.name.." / "..c.realm) or key)..": "..n end;table.sort(chars)
  for n=1,math.min(#chars,8) do tooltip:AddLine(chars[n],.7,.8,.9,true) end
  if #chars>8 then tooltip:AddLine("+"..(#chars-8),.7,.8,.9) end
  end
 end
 for _,spell in ipairs(G.PersonalRecipeItems and G.PersonalRecipeItems[id] or {}) do
  local known=self:RecipeOwners(spell,f)
  tooltip:AddLine(marker..T("Recipe known by: ","A receptet ismeri: ")..(#known>0 and (verbose and owners(known) or (#known..T(" observed characters"," megfigyelt karakter"))) or T("No observed owner","Nincs megfigyelt tulajdonos")),.84,.71,.43,true)
 end
 local meta=self:Metadata(id)
 if settings.tooltipItemInfo then tooltip:AddLine(__m("GRM itemID ")..id..__m(" · ilvl ")..tostring(meta.level or "?"),.6,.7,.8) end
end
for _,tooltip in ipairs({GameTooltip,ItemRefTooltip}) do if tooltip and tooltip.HookScript then tooltip:HookScript("OnTooltipSetItem",function(self) I:Tooltip(self) end) end end
