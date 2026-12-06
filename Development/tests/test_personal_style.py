"""Use installed, unmodified ElvUI skin bodies; reproduce beta1's empty-pool defect."""
from pathlib import Path
import runpy,zipfile,json,hashlib
HERE=Path(__file__).parent
cold=runpy.run_path(str(HERE/'test_cold_start.py'))
SRC=cold['SRC'];DEV=cold['DEV']
CLIENT=Path('E:/world of warcraft 3.3.5a hd/Interface/AddOns/ElvUI')
skins=(CLIENT/'Modules/Skins/Skins.lua').read_text(encoding='utf-8-sig')
toolkit=(CLIENT/'Core/Toolkit.lua').read_text(encoding='utf-8-sig')
strip=toolkit.split('local function StripTextures',1)[1].split('\nlocal function FontTemplate',1)[0]
button=skins.split('function S:HandleButton(',1)[1].split('\nfunction S:HandleButtonHighlight',1)[0]
edit=skins.split('function S:HandleEditBox(',1)[1].split('\nlocal dropdownArrowColor',1)[0]

def prepare(v):
    v.execute('local function StripTextures'+strip+'\nGRM_TEST_STRIP=StripTextures')
    v.execute('''
local E=ElvUI[1]
-- This fork has no media.textcolor; inherited GameFontNormal is yellow.
E.media.textcolor=nil;E.media.backdropcolor={.1,.1,.1};E.media.bordercolor={0,0,0};E.media.rgbvaluecolor={1,.5,.2}
HIGHLIGHT_FONT_COLOR={r=1,g=1,b=1};GRAY_FONT_COLOR={r=.6,g=.6,b=.6}
local create=CreateFrame
CreateFrame=function(kind,name,parent,template)
 local f=create(kind,name,parent,template)
 function f:IsObjectType(k) return k==kind end
 function f:GetNumRegions() return #self.regions end
 function f:StripTextures(...) return GRM_TEST_STRIP(self,...) end
 function f:CreateBackdrop() self.backdrop=CreateFrame("Frame",nil,self) end
 local texture=f.CreateTexture
 function f:CreateTexture(...)
  local r=texture(self,...);function r:IsObjectType(k) return k=="Texture" end;return r
 end
 if kind=="Button" and template~="UIPanelButtonTemplate" then function f:GetFontString() return nil end end
 if template=="UIPanelButtonTemplate" or template=="InputBoxTemplate" then
  f.originalArt={};for i=1,3 do local r=f:CreateTexture();r:SetTexture("BlizzardTemplateArt");f.originalArt[i]=r end
 end
 return f
end
local S=E:GetModule("Skins")
function S.SetModifiedBackdrop() end;function S.SetOriginalBackdrop() end
''')
    v.execute('local S=ElvUI[1]:GetModule("Skins");function S:HandleButton('+button+'\nfunction S:HandleEditBox('+edit)

def run(released=False):
    v,errors,_=cold['boot'](prepare=prepare);assert not errors,errors
    if released:
        with zipfile.ZipFile(DEV/'Package/ElvUI_GRM_v2.4.0_beta1.zip') as z:
            for name in ('Modules/UIStyle.lua','Modules/PersonalWorkspace.lua'):
                v.execute(z.read('ElvUI_GRM/'+name).decode('utf-8-sig'),name=name+'#released')
    result=v.execute('''
local G,U=GRM335,GRM335.PersonalUI
G.UI.frames.contentTabs={};G.Personal:Login()
local content=CreateFrame("Frame",nil,UIParent);content:SetSize(1500,800);U:Create(content)
local unresolved=0
for _,pool in ipairs({U.subButtons,U.actionButtons,U.characterButtons}) do for _,b in ipairs(pool) do
 b:SetText("Later assigned caption")
 if not b.isSkinned then unresolved=unresolved+1 end
end end
return {unskinned=unresolved}
''')
    return v,int(result['unskinned'])

old,unskinned=run(True)
assert unskinned>0,'Negative fixture did not reproduce the screenshot defect'
v,unskinned_now=run()
assert unskinned_now==0,unskinned_now
checks=v.execute('''
local n=0;local function check(ok,msg) n=n+1;assert(ok,msg) end
local G,U,S=GRM335,GRM335.PersonalUI,GRM335.Style
for _,pool in ipairs({U.subButtons,U.actionButtons,U.characterButtons,U.chapterButtons}) do for _,b in ipairs(pool) do
 check(b.isSkinned and b.grmNativeSkin,"every pooled text button has an actual ElvUI skin before receiving its label")
 for _,r in ipairs(b.originalArt or {}) do check(not r.texture[1],"anonymous template art is stripped") end
 local f=b:GetFontString();check(f.color[1]==1 and f.color[2]==1 and f.color[3]==1 or b.grmSelected,"ordinary button text does not inherit Blizzard yellow")
end end
for _,r in ipairs(U.search.originalArt) do check(not r.texture[1],"anonymous input art is stripped") end
local b=U.subButtons[1];S:Select(b,true);check(b.grmSelection:IsShown() and b.grmSelectionLine:IsShown(),"selection has persistent blue fill and underline")
b:Fire("OnLeave");check(b.grmSelected and b.grmSelectionLine:IsShown(),"selection survives mouse leave")
S:Select(b,false);check(not b.grmSelection:IsShown() and not b.grmSelectionLine:IsShown(),"deselection clears both markers")
-- An unavailable skin is not marked complete; a later traversal retries it.
local E=ElvUI[1];local get=E.GetModule;E.GetModule=function() return nil end
local delayed=CreateFrame("Button",nil,U.frame,"UIPanelButtonTemplate");delayed:SetText("");S:Control(delayed)
check(not delayed.grmNativeSkin,"missing skin is not reported as applied")
E.GetModule=get;S:Tree(U.frame);check(delayed.isSkinned,"later children and temporarily unavailable skins are retried")
return n
''')
report={'passed':True,'checks':checks,'released_beta1_unskinned_pooled_buttons':unskinned,
        'current_unskinned_pooled_buttons':unskinned_now,'original_elvui_handle_button':True,
        'original_elvui_handle_editbox':True,'original_elvui_striptextures':True,
        'native_skin_sha256':hashlib.sha256(skins.encode()).hexdigest(),'live_client_rendered':False}
(HERE/'PERSONAL_STYLE_RESULTS.json').write_text(json.dumps(report,indent=2)+'\n',encoding='utf-8')
print(json.dumps(report))
