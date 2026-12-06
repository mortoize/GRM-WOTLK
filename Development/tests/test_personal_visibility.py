"""Section occlusion with the installed ElvUI template and profile-update bodies."""
from pathlib import Path
import argparse, contextlib, hashlib, io, json, runpy, tempfile, zipfile

HERE = Path(__file__).resolve().parent
p = argparse.ArgumentParser()
p.add_argument('--archive', type=Path)
p.add_argument('--pixel-mode', action='store_true')
p.add_argument('--elvui-root', type=Path, default=Path('E:/world of warcraft 3.3.5a hd/Interface/AddOns/ElvUI'))
args = p.parse_args()
with contextlib.redirect_stdout(io.StringIO()):
    cold = runpy.run_path(str(HERE / 'test_cold_start.py'))
old = (HERE / 'test_personal_layout.py').read_text('utf-8-sig')
scope = {'__file__': str(HERE / 'test_personal_layout.py')}
with contextlib.redirect_stdout(io.StringIO()):
    exec(compile(old.split("v,errors,_=cold['boot']", 1)[0], scope['__file__'], 'exec'), scope)
toolkit_path, core_path = args.elvui_root / 'Core/Toolkit.lua', args.elvui_root / 'Core/Core.lua'
toolkit, core = toolkit_path.read_text('utf-8-sig'), core_path.read_text('utf-8-sig')
native = ('local E=ElvUI[1]\n' + toolkit[toolkit.index('local backdropr,'):toolkit.index('local function Size(')]
          + toolkit[toolkit.index('local function SetTemplate('):toolkit.index('local function CreateBackdrop(')]
          + '\nT.nativeSetTemplate=SetTemplate\n'
          + core[core.index('function E:UpdateFrameTemplates()'):core.index('function E:UpdateFontTemplates()')])

def prepare(v):
    scope['prepare'](v)
    v.execute('''
    local E=ElvUI[1];E.mult=1;E.PixelMode=false;E.frames={};E.unitFrameElements={}
    E.media.backdropcolor={.1,.1,.1,1};E.media.backdropfadecolor={.1,.1,.1,.6}
    E.media.bordercolor={.15,.16,.17,1};E.media.blankTex="native-blank";E.media.glossTex="native-gloss"
    ''')
    v.execute('ElvUI[1].PixelMode=' + ('true' if args.pixel_mode else 'false'))
    v.execute(native, name='original ElvUI SetTemplate/profile updates')
    v.execute('''
    local create=CreateFrame
    CreateFrame=function(...)
     local f=create(...)
     f.SetTemplate=T.nativeSetTemplate
     function f:SetInside(parent) self:SetAllPoints(parent) end
     function f:SetOutside(parent) self:SetAllPoints(parent) end
     return f
    end
    ''')

tmp = None
if args.archive:
    tmp = tempfile.TemporaryDirectory(prefix='grm-visibility-')
    with zipfile.ZipFile(args.archive) as z:
        for name in z.namelist():
            assert (Path(tmp.name) / name).resolve().is_relative_to(Path(tmp.name).resolve())
        z.extractall(tmp.name)
    cold['boot'].__globals__['SRC'] = Path(tmp.name) / 'ElvUI_GRM'
v, errors, _ = cold['boot'](prepare=prepare)
assert not errors, errors
result = v.execute('''
local checks=0;local function check(x,msg)checks=checks+1;assert(x,msg)end
local G,E=GRM335,ElvUI[1];local U,C,P=G.PersonalUI,G.PersonalCharacterUI,G.Personal
G.UI.frames.contentTabs={};P:Login()
local host=CreateFrame("Frame",nil,UIParent);host:SetSize(1500,800);U:Create(host);U.frame:Show();U:SelectCharacter(P:SelfKey())
local function settle()
 for n=1,2000 do
  T.clock=T.clock+.2
  if G.PersonalIndex.pendingAt or G.PersonalIndex.job then G.PersonalIndex.frame:Fire("OnUpdate",.016)end
  U.frame:Fire("OnUpdate",.016)
  if not (G.PersonalIndex.pendingAt or G.PersonalIndex.job or U.job or U.pendingAt) then break end
 end
 check(not U.lastViewError,U.lastViewError or "view loads")
end
local function visibleContents()
 local sections=0
 for _,f in ipairs(C.sections)do if f:IsShown()then
  sections=sections+1
  local backdrop=f:GetBackdrop()
  check(backdrop and backdrop.edgeFile,"section keeps the native ElvUI edge")
  check(not backdrop.bgFile,"section fill cannot occlude live text/icons even after a late native raise")
  check(f:GetFrameLevel()<C.content:GetFrameLevel(),"content follows the current scroll-child level")
  check(not f:IsMouseEnabled(),"grouping outline cannot intercept content input")
 end end
 check(sections>0,"current character screen has visible grouping sections")
 for _,f in ipairs(C.texts)do if f:IsShown()then check(f.parent==C.content,"text remains in the content layer")end end
 for _,b in ipairs(C.buttons)do if b:IsShown()then check(b:GetFrameLevel()>C.sections[1]:GetFrameLevel(),"item/spell/recipe button is above outline")end end
 for _,b in ipairs(C.controls)do if b:IsShown()then check(b:GetFrameLevel()>C.sections[1]:GetFrameLevel(),"pooled controls follow their content layer")end end
end
settle()
local pages={"dashboard","charactersheet","spells","recipes","storage","quests","pets","achievements"}
for _,size in ipairs({{1006,538},{1500,800}})do
 host:SetSize(size[1],size[2]);U.frame:SetSize(size[1],size[2])
 for _,page in ipairs(pages)do
  U:ShowPage(page);settle();U:Paint();check(U.view.characterScreen~=nil,"uses native character renderer")
  visibleContents()
  -- Model a scroll-child/ancestor rebase after this content layer was created.
  C.child:SetFrameLevel(C.content:GetFrameLevel()+50)
  U:Paint();visibleContents()
  -- These are the real fork's profile-change functions, not a no-op skin stub.
  E:UpdateFrameTemplates();E:UpdateBackdropColors();E:UpdateBorderColors();visibleContents()
  U:ShowPage("summary");settle();U:ShowPage(page);settle();visibleContents()
 end
end
U:ShowPage("dashboard");settle()
local widgets,builds=#T.widgets,G.PersonalExperience.stats.builds
for n=1,100 do U:Paint() end
check(#T.widgets==widgets,"100 visibility repaints allocate no additional widgets")
check(G.PersonalExperience.stats.builds==builds,"layer repair does not rebuild data models")
check(C.repSearch and C.repSearch:IsShown(),"reputation input remains visible")
C.repSearch:SetFocus();C.repSearch:SetText("Wyrmrest");check(C.repSearch:HasFocus(),"reputation search keeps native focus while repainting")
check(#T.sent==0,"visibility repair sends no addon traffic")
return {checks=checks,pages=#pages,sizes=2,additionalWidgetsAfter100Paints=#T.widgets-widgets}
''')
report = dict(result)
report.update(passed=True, archive=str(args.archive) if args.archive else None, pixel_mode=args.pixel_mode,
              real_elvui_template=True, real_elvui_profile_updates=True,
              toolkit_sha256=hashlib.sha256(toolkit_path.read_bytes()).hexdigest(),
              core_sha256=hashlib.sha256(core_path.read_bytes()).hexdigest(), native_client_rendered=False)
print(json.dumps(report))
if tmp:
    tmp.cleanup()
