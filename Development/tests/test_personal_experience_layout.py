"""Approved layout geometry with original native dropdown and installed ElvUI dropdown skin."""
from pathlib import Path
import argparse, contextlib, io, json, runpy, tempfile, zipfile
HERE=Path(__file__).resolve().parent
p=argparse.ArgumentParser();p.add_argument('--archive',type=Path);args=p.parse_args()
with contextlib.redirect_stdout(io.StringIO()):cold=runpy.run_path(str(HERE/'test_cold_start.py'))
old=(HERE/'test_personal_layout.py').read_text(encoding='utf-8-sig')
scope={'__file__':str(HERE/'test_personal_layout.py')}
with contextlib.redirect_stdout(io.StringIO()):exec(compile(old.split("v,errors,_=cold['boot']",1)[0],str(HERE/'test_personal_layout.py'),'exec'),scope)
tmp=None
if args.archive:
 tmp=tempfile.TemporaryDirectory(prefix='grm-layout-')
 with zipfile.ZipFile(args.archive)as z:z.extractall(tmp.name)
 cold['boot'].__globals__['SRC']=Path(tmp.name)/'ElvUI_GRM'
def prepare(v):
 scope['prepare'](v)
 v.execute("""
 local create=CreateFrame
 CreateFrame=function(...)
  local f=create(...);local all=f.SetAllPoints
  function f:SetAllPoints(target)
   target=target or self:GetParent();all(self,target)
   self:ClearAllPoints();self:SetPoint("TOPLEFT",target,"TOPLEFT",0,0);self:SetPoint("BOTTOMRIGHT",target,"BOTTOMRIGHT",0,0)
  end
  return f
 end
 """)
v,errors,_=cold['boot'](prepare=prepare);assert not errors,errors
geometry=old[old.index('local function anchors'):old.index('for _,size in ipairs')]
checks=v.execute('''
local checks=0;local function check(x,msg)checks=checks+1;assert(x,msg)end
local G=GRM335;local P,U,C=G.Personal,G.PersonalUI,G.PersonalCharacterUI
G.UI.frames.contentTabs={};P:Login();local content=CreateFrame("Frame",nil,UIParent);content:SetSize(1500,800);U:Create(content);U.frame:Show();U:SelectCharacter(P:SelfKey())
local function finish()for n=1,1000 do T.clock=T.clock+.2;if G.PersonalIndex.pendingAt or G.PersonalIndex.job then G.PersonalIndex.frame:Fire("OnUpdate",.016)end;U.frame:Fire("OnUpdate",.016);if not U.job and not U.pendingAt and not G.PersonalIndex.job and not G.PersonalIndex.pendingAt then break end end;check(not U.lastViewError,U.lastViewError or "read")end
finish()
'''+geometry+'''
for _,size in ipairs({{1006,538},{1206,598},{1500,800}})do
 content:SetSize(size[1],size[2]);U.frame:SetSize(size[1],size[2])
 for _,page in ipairs({"summary","dashboard","charactersheet","talentboard","spells","storage","recipes","quests","pets","achievements"})do
  U:ShowPage(page);finish();U:Layout();U:Paint()
  local body=rect(U.body);check(body.x>=190 and body.x+body.w<=size[1],"content stays beside the character list")
  check(body.y+body.h<=size[2]-44,"content stops above footer")
  for _,button in ipairs(U.chapterButtons)do local r=rect(button);check(r.x>=0 and r.x+r.w<=size[1]+1,"six main tabs fit")end
  for _,button in ipairs(U.subButtons)do if button:IsShown()then local r=rect(button);check(r.x>=body.x and r.x+r.w<=size[1],"subtabs fit")end end
  for _,button in ipairs(U.actionButtons)do if button.active then local r=rect(button);check(r.y+r.h<=body.y,"inline selectors do not overlap the body")end end
  if U.view.characterScreen then
   for _,section in ipairs(C.sections)do if section:IsShown()then local r=rect(section);check(r.x>=body.x-1 and r.x+r.w<=body.x+body.w+1,"named sections remain inside scroll viewport width");check(section:GetFrameLevel()<C.content:GetFrameLevel(),"section backgrounds cannot cover content text")end end
  end
  if page=="recipes"then
   local list=rect(C.recipeWheel);local detail=rect(C.recipeDetailScroll)
   check(list.x+list.w<detail.x,"recipe list and detail have independent non-overlapping viewports")
   check(list.y+list.h<=body.y+body.h and detail.y+detail.h<=body.y+body.h+1,"recipe panes fit inside visible body")
  end
  for _,button in ipairs(U.characterButtons)do if button:IsShown()then local row=rect(button);local footer=rect(U.resetButton);check(row.y+row.h<=footer.y,"sidebar characters stop above data actions")end end
 end
end
return checks
''')
print(json.dumps({'passed':True,'checks':checks,'sizes':[[1006,538],[1206,598],[1500,800]],'original_native_dropdown':True,'original_elvui_dropdown_skin':True,'archive':str(args.archive)if args.archive else None,'live_client_rendered':False}))
if tmp:tmp.cleanup()
