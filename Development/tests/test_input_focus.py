"""Full GRM constructors plus original AceGUI/EditBox/multiline/slider and ElvUI skins."""
from pathlib import Path
import runpy,json,sys,zipfile,hashlib
HERE=Path(__file__).resolve().parent
cold=runpy.run_path(str(HERE/'test_cold_start.py'));DEV=cold['DEV'];SRC=cold['SRC']
def build(v):
 v.execute('''local G=GRM335;for _,name in ipairs({'RefreshRoster','RefreshStatus','RefreshAudit','RefreshSync','RefreshExport'}) do G.UI[name]=function()end end
 G.Roster.RequestScan=function()end;G.Personal:Login();G.UI.Initialize();G.UI.frames.main:Show();G.UI.ShowTab('PERSONAL')
 G.PersonalUI:SelectCharacter(G.Personal:SelfKey());G.PersonalUI:ShowPage('dashboard');for n=1,100 do if not G.PersonalUI.job then break end;G.PersonalUI.frame:Fire('OnUpdate',.016)end;G.GuildContext.Open();G.PersonalUI:OpenFilters();G.PersonalUI:OpenLocalArchive();G.GuildProfiles:OpenLinkWindow('Peer');ElvUI[1].MortoizeHelp(G,'personal')''')
v,errors,_=cold['boot']();assert not errors,errors;build(v)
runtime=dict(v.execute('''
local n,total,multi=0,0,0;local function check(ok,msg) n=n+1;assert(ok,msg) end
local G,S,U=GRM335,GRM335.Style,GRM335.PersonalUI
local function blue(f) local r,g,b,a=f:GetBackdropBorderColor();return math.abs(r-118/255)<.00001 and math.abs(g-184/255)<.00001 and math.abs(b-231/255)<.00001 and a==1 end
for _,f in ipairs(T.widgets) do if f.kind=='EditBox' then
 total=total+1;check(f.grmInputStyled and f.blinkSpeed==.5,'all runtime textboxes have common focus and native blink')
 if f.grmInputViewport then multi=multi+1;check(f.grmInputBorder==f.grmInputViewport or f.grmInputBorder==f.grmInputViewport.backdrop,'multiline border is on viewport') end
 local p=f;while p do p:Show();p=p:GetParent() end;f:EnableMouse(true);f:EnableKeyboard(true)
 local border=f.grmInputBorder or f.backdrop or f;border:SetBackdropBorderColor(.1,.2,.3,.6)
 f:Fire('OnMouseDown','LeftButton');check(f:HasFocus() and blue(border),'runtime pointer callback uses native focus and blue border')
 border:SetBackdropBorderColor(.3,.2,.1,.4);check(blue(border),'profile/hover writes do not erase active border')
 f:ClearFocus();local r,g,b,a=border:GetBackdropBorderColor();check(r==.3 and g==.2 and b==.1 and a==.4,'blur restores latest resting RGBA')
 f:SetFocus();f:EnableKeyboard(false);check(not f:HasFocus() and not blue(border),'keyboard disable clears focus and border')
 f:EnableMouse(false);f:EnableMouse(true);f:Fire('OnMouseDown','LeftButton');check(not f:HasFocus(),'mouse enable does not override keyboard disable');f:EnableKeyboard(true)
 f:SetFocus();f:GetParent():Hide();check(not f:HasFocus() and not blue(border),'parent hide clears active input');f:GetParent():Show()
end end
check(total>=35 and multi>=3,'runtime audit covers main dialogs, scroll editors, rules, guild manager, own data and links: '..total..' / '..multi)
local search=U.search;local parent=search;while parent do parent:Show();parent=parent:GetParent() end
search:SetFocus();search:SetText('Focus fixture');check(U.query=='Focus fixture','search change callback preserved');search:Fire('OnEscapePressed');check(not search:HasFocus(),'existing Escape behavior preserved')
local count=#T.widgets;for i=1,30 do search:SetFocus();search:ClearFocus() end;check(#T.widgets==count,'focus uses no overlay or animation frames')
-- Execute the actual registered options builder, not a handwritten option table.
local module;for i=1,20 do local name,value=debug.getupvalue(ElvUI[1].startupModules.GuildRosterManager,i);if name=='Module' then module=value end end
local insert;for i=1,30 do local name,value=debug.getupvalue(module.Initialize,i);if name=='insertOptions' then insert=value end end
check(insert~=nil,'real plugin option constructor found')
local gui={versions={}};function gui:GetWidgetVersion(key) return self.versions[key] end;function gui:RegisterWidgetType(key,constructor,version) self.versions[key]=version end
local old=LibStub;LibStub=function(name,...) if name=='AceGUI-3.0' then return gui end;return old(name,...) end
local E=ElvUI[1];E.Options={args={}};E.InspectData.InsertOptions=function() E.Options.args.inspectData={args={}} end;insert()
local inputs,ranges=0,0;local function audit(node)
 if node.type=='input' then inputs=inputs+1;check(node.dialogControl==(node.multiline and 'GRM335MultiInput' or 'GRM335Input'),'actual GRM EC input uses scoped widget')
 elseif node.type=='range' then ranges=ranges+1;check(node.dialogControl=='GRM335Range','EC numeric slider box uses scoped widget') end
 for _,child in pairs(node.args or {}) do audit(child) end
end;audit(E.Options.args.grm);check(inputs>5 and ranges>=3,'options audit includes help, reminders and numeric settings')
check(#T.sent==0,'focus and native option creation send no addon messages')
return {checks=n,runtime_editors=total,viewport_editors=multi,ec_inputs=inputs,ec_ranges=ranges}
'''))
# Negative full released build, with exactly the same modeled primitive APIs.
old=cold['setup']()
with zipfile.ZipFile(DEV/'Package/ElvUI_GRM_v2.5.0_beta1.zip') as z:
 for name in z.read('ElvUI_GRM/ElvUI_GRM.toc').decode('utf-8-sig').splitlines():
  if name.endswith('.lua'):old.execute(z.read('ElvUI_GRM/'+name.replace('\\','/')).decode('utf-8-sig'))
build(old)
negative=old.execute('local n=0;for _,f in ipairs(T.widgets) do if f.kind=="EditBox" and not f.grmInputStyled then n=n+1 end end;return n')
assert negative>=35
# Reuse the existing primitive adapter, original native source loader and provenance.
AUCTIONS=DEV.parent/'Mortoizes_Auctions/Development';sys.path.insert(0,str(AUCTIONS))
native=runpy.run_path(str(AUCTIONS/'test_input_focus.py'));vm=native['client']()
vm.execute('GRM335={Enabled=true}')
for name in ('Modules/UIStyle.lua','Modules/InputStyle.lua'):vm.execute((SRC/name).read_text(encoding='utf-8-sig'),name=name)
native_result=dict(vm.execute(r'''
local S=GRM335.Style;local gui=LibStub('AceGUI-3.0');local n=0;local function check(v,msg)n=n+1;assert(v,msg)end
local function blue(f)local r,g,b,a=f:GetBackdropBorderColor();return math.abs(r-118/255)<.00001 and math.abs(g-184/255)<.00001 and math.abs(b-231/255)<.00001 and a==1 end
S:RegisterInputWidgets();local host=CreateFrame('Frame',nil,UIParent);host:SetSize(600,600);host:SetFrameLevel(180);host:Show()
local function show(w)w:SetParent({content=host});w.frame:Show();return w.editbox or w.editBox end
local w=gui:Create('GRM335Input');local e=show(w);w:SetText('23');local submits=0;w:SetCallback('OnEnterPressed',function(_,_,s)submits=submits+1;check(s=='23','native submit text')end)
e:GetScript('OnMouseDown')(e,'LeftButton');check(e:HasFocus() and blue(e.backdrop) and e.blinkSpeed==.5,'native single input focus/caret')
check(not e.backdrop:IsMouseEnabled() and e.backdrop:GetFrameLevel()<e:GetFrameLevel(),'native edit backdrop is below input')
e:GetScript('OnEnterPressed')(e);check(submits==1 and e:HasFocus(),'native Enter preserves submit and native focus retention')
e.backdrop:SetBackdropBorderColor(.2,.3,.4,.7);check(blue(e.backdrop),'native hover/profile write retains active blue');w:SetDisabled(true);local r,g,b,a=e.backdrop:GetBackdropBorderColor();check(not e:HasFocus() and r==.2 and a==.7,'native disable restores resting RGBA')
w:SetDisabled(false);e:SetFocus();gui:Release(w);check(not e:HasFocus() and not blue(e.backdrop),'release clears native field before pooling')
local reused=gui:Create('GRM335Input');check(reused==w,'own native pool reuse');show(reused);check(not e:HasFocus(),'reacquire stays unfocused')
local plain=gui:Create('EditBox');check(not plain.editbox.grmInputStyled,'standard widget pool and other addons untouched')
local multi=gui:Create('GRM335MultiInput');local me=show(multi);multi:SetText('one\ntwo');me:SetFocus();check(blue(multi.scrollBG) and me.blinkSpeed==.5,'native multiline uses viewport border')
check(multi.scrollBG:GetFrameLevel()<multi.scrollFrame:GetFrameLevel() and multi.scrollFrame:GetFrameLevel()<me:GetFrameLevel(),'native multiline levels keep input above viewport')
local slider=gui:Create('GRM335Range');local se=show(slider);slider:SetSliderValues(0,100,1);slider:SetValue(10);se:SetFocus();check(blue(se) and not blue(multi.scrollBG),'native numeric slider field receives focus')
slider:SetDisabled(true);check(not se:HasFocus() and not blue(se),'native numeric disable clears focus')
slider:SetDisabled(false);se:SetFocus();host:Hide();check(not se:HasFocus() and not blue(se),'native container hide clears field')
host:Show();host:SetFrameLevel(40);multi:SetParent({content=host});check(me:GetFrameLevel()<50 and me:GetText()=='one\ntwo','reuse rebases stale levels without losing multiline text')
gui:Release(reused);gui:Release(plain);gui:Release(multi);gui:Release(slider)
return {checks=n,original_acegui_widgets=true,original_elvui_ace3_skin=true,native_pool_isolated=true}
'''))
client=native['CLIENT'];files=[native['TOOLKIT'],native['SKINS'],native['ACE_SKIN'],native['GUI']/'AceGUI-3.0.lua']+[native['GUI']/f'widgets/AceGUIWidget-{w}.lua' for w in ('EditBox','MultiLineEditBox','Slider')]
result={'passed':True,'runtime':runtime,'native_ec':native_result,'released_beta1_unstyled_editors':negative,'native_source_sha256':{str(p):hashlib.sha256(p.read_bytes()).hexdigest() for p in files},'blink_seconds':.5,'live_client_tested':False}
(HERE/'INPUT_FOCUS_RESULTS.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n',encoding='utf-8');print(json.dumps(result,ensure_ascii=False))
