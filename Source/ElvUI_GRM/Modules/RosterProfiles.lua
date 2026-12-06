-- Read-only roster presentation. Reports never enter native capture, note-writing or relay data.
if not GRM335 or not GRM335.Enabled then return end
local G,P,E=GRM335,GRM335.Profile,ElvUI[1]
local R=setmetatable({cache={}},{__index=P});G.RosterProfiles=R
local function T(a,b) return G.Translate(a,b) end
function R.Invalidate(key)
 if type(key)=="string" then key=G.Roster.ResolveCharacterKey(key) or key;R.cache[key]=nil else R.cache={} end
 R.generation=(R.generation or 0)+1
end
local function newest(raw,...)
 local at=0;for index=1,select("#",...) do at=math.max(at,tonumber(raw[select(index,...)]) or 0) end;return at
end
local function metric(value,meta)
 if type(value)~="number" or value<=0 or type(meta)~="string" then return end
 local version,profile,stamp,snapshot,partial=meta:match("^(%d+);([%w_]+);(%d+);(%d+);([01])$")
 if not version then return end
 return {value=value,version=tonumber(version),profile=profile,stamp=tonumber(stamp),snapshot=snapshot,partial=partial=="1",
  staleModel=E.GearLens and tonumber(version)~=E.GearLens.characterFormulaVersion or false,reported=true}
end
function R.GetPresentation(character)
 local key=G.Roster.ResolveCharacterKey(character) or character
 local record=key and G.Roster.GetRecord(key);if not record then return end
 if R.cache[key] then return R.cache[key] end
 local raw=P.GetProfile(key) or {};local out={key=key,record=record,raw=raw,specs={},scores={},metrics={},sources={},professions={}}
 for group=1,2 do
  local spec,source=(group==1 and P.GetEffectiveSpec or P.GetEffectiveOffSpec)(key)
  local score,scoreSource=(group==1 and P.GetRosterGearScore or P.GetOffGearScore)(key,nil,true)
  out.specs[group]=spec or "";out.scores[group]=tonumber(score) or 0;out.metrics[group]=P.GetStoredGearLensScore(key,group)
  out.sources[group]={spec=source or "",gs=scoreSource or ""}
 end
 out.professionText=P.GetProfessionText(key);out.activeTalentGroup=raw.activeTalentGroup
 local service=E.InspectData
 local stored=G.Store.IsLiveGuild() and record.status=="member" and service and service.GetReportedProfile and service:GetReportedProfile(key)
 if stored then
  local body=stored.data;out.report=stored
  local source=T("Reported by ","Adatközlő: ")..tostring(stored.source)
  out.reportSource=source
  for group=1,2 do
   local spec=body.s[group];local specAt=body.o[group]
   local localSpecAt=group==1 and newest(raw,"specDetectedAt","manualSpecSetAt") or newest(raw,"offSpecDetectedAt","manualOffSpecSetAt")
   local changedSpec=false
   if spec~="" and (out.specs[group]=="" or specAt>localSpecAt) then
    changedSpec=out.specs[group]~=spec;out.specs[group]=spec;out.sources[group].spec=source
    if changedSpec then out.scores[group]=0;out.metrics[group]=nil;out.sources[group].gs="" end
   end
   local compatible=out.specs[group]=="" or spec==out.specs[group]
   local score=body.g[group]
   local localScoreAt=group==1 and newest(raw,"gearScoreDetectedAt","manualGearScoreSetAt") or newest(raw,"offGearScoreDetectedAt","manualOffGearScoreSetAt")
   if changedSpec then localScoreAt=0 end
   if compatible and type(score)=="number" and score>0 and (out.scores[group]<=0 or body.o[group+2]>localScoreAt) then out.scores[group]=score;out.sources[group].gs=source end
   local reported=metric(body.l[group*2-1],body.l[group*2])
   if compatible and reported and (not out.metrics[group] or reported.stamp>out.metrics[group].stamp) then out.metrics[group]=reported;out.sources[group].gls=source end
  end
  for _,entry in ipairs(body.p) do local name=G.GuildProfiles.ProfessionName(entry[1]) or tostring(entry[1]);out.professions[#out.professions+1]={name=name,rank=entry[2],specialization=entry[3] and entry[3]>0 and (GetSpellInfo(entry[3]) or tostring(entry[3])) or nil} end
  local nativeProfessionAt=newest(raw,"profession1DetectedAt","profession2DetectedAt","manualProfession1SetAt","manualProfession2SetAt")
  if #out.professions>0 and (out.professionText=="" or body.t>nativeProfessionAt) then
   local text={};for _,entry in ipairs(out.professions) do text[#text+1]=entry.name.." "..entry.rank..(entry.specialization and (" / "..entry.specialization) or "") end
   out.professionText=table.concat(text," / ");out.professionSource=source
  end
  if body.t>(tonumber(raw.capturedAt) or 0) then out.activeTalentGroup=body.a end
 end
 R.cache[key]=out;return out
end
function R.GetEffectiveSpec(key) local v=R.GetPresentation(key);return v and v.specs[1] or "",v and v.sources[1].spec or "" end
function R.GetEffectiveOffSpec(key) local v=R.GetPresentation(key);return v and v.specs[2] or "",v and v.sources[2].spec or "" end
function R.GetRosterGearScore(key,expected)
 local v=R.GetPresentation(key);if not v or expected and expected~="" and v.specs[1]~=expected then return 0,"" end
 return v.scores[1],v.sources[1].gs
end
function R.GetOffGearScore(key,expected)
 local v=R.GetPresentation(key);if not v or expected and expected~="" and v.specs[2]~=expected then return 0,"" end
 return v.scores[2],v.sources[2].gs
end
function R.GetStoredGearLensScore(key,group) local v=R.GetPresentation(key);return v and v.metrics[group==2 and 2 or 1] end
function R.GetProfessionText(key) local v=R.GetPresentation(key);return v and v.professionText or "" end
function R.GetProfileText(key)
 local v=R.GetPresentation(key);if not v then return "" end
 local parts={}
 for group=1,2 do local values={}
  if v.specs[group]~="" then values[#values+1]=v.specs[group] end
  if v.scores[group]>0 then values[#values+1]=P.FormatGearScore(v.scores[group]).." GS" end
  if v.metrics[group] then values[#values+1]=P.FormatStoredGLS(v.metrics[group]) end
  if #values>0 then parts[#parts+1]="B"..group..": "..table.concat(values," ") end
 end
 return table.concat(parts," | ")
end
function R.GetDetails(key)
 local details=P.GetDetails(key);local v=R.GetPresentation(key);if not details or not v then return details end
 details.spec,details.offSpec=v.specs[1],v.specs[2];details.specSource,details.offSpecSource=v.sources[1].spec,v.sources[2].spec
 details.gearScore,details.offGearScore=v.scores[1],v.scores[2];details.gearScoreSource,details.offGearScoreSource=v.sources[1].gs,v.sources[2].gs
 details.gearLensScore,details.offGearLensScore=v.metrics[1],v.metrics[2];details.activeTalentGroup=v.activeTalentGroup
 details.report=v.report
 if v.professionSource then
  for index=1,2 do local entry=v.professions[index];details["profession"..index]=entry and entry.name or "";details["profession"..index.."Source"]=v.professionSource end
 end
 return details
end
function R.TooltipLines(key)
 local v=R.GetPresentation(key);local lines={};local report=v and v.report;if not report then return lines end
 lines[#lines+1]=v.reportSource.." · "..G.PersonalViews.Stamp(report.data.t)
 lines[#lines+1]=T("Received: ","Fogadva: ")..G.PersonalViews.Stamp(report.receivedAt)
 for group=1,2 do
  local m=v.metrics[group]
  if m and m.reported then lines[#lines+1]="B"..group.." GLS: "..m.value.." / "..m.profile.." / v"..m.version..(m.partial and " [partial]" or "").." / "..G.PersonalViews.Stamp(m.stamp).." / snapshot "..m.snapshot end
 end
 if v.professionSource then lines[#lines+1]=v.professionText.." · "..v.professionSource end
 return lines
end
for _,event in ipairs({"REPORTED_PROFILE","PROFILE_UPDATED"}) do G.On(event,function(key) R.Invalidate(key) end) end
for _,event in ipairs({"DATA_CHANGED","ROSTER_UPDATED","DATA_VIEWS_UPDATED","SYNC_APPLIED","LOCAL_OPERATION","GUILD_CONTEXT_CHANGED"}) do G.On(event,function() R.Invalidate() end) end
