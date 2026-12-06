"""Execute every production Lua file in its real TOC order with no GRM globals seeded."""
from pathlib import Path
import zipfile,json
from lupa.lua51 import LuaRuntime
HERE=Path(__file__).parent;DEV=HERE.parents[1];SRC=DEV/'Source/ElvUI_GRM'
OLD=DEV/'Package/ElvUI_GRM_v2.3.0_beta1.zip'
def setup():
 v=LuaRuntime(unpack_returned_tuples=True)
 for p in (DEV.parent/'ElvUI_GearLens/Development/tests/wow335_mock.lua',HERE/'scores_mock.lua',HERE/'personal_mock.lua',HERE/'personal_widget_mock.lua'):
  v.execute(p.read_text(encoding='utf-8-sig'),name=str(p))
 v.execute('''
 -- Dependency/native fixtures are ready. Remove EVERY synthetic GRM object before the TOC.
 GRM335=nil;GRM335DB=nil;GRM335PersonalDB=nil;GRM335CharDB=nil;ElvUI_GRMLanguage=nil
 function GetBuildInfo() return "3.3.5", "12340", "2010-06-24", 30300 end
 local E=ElvUI[1];E.startupModules={}
 function E:RegisterModule(name,fn) self.startupModules[name]=fn end
 ''')
 assert v.eval('GRM335==nil')
 return v
def boot(old=False,prepare=None):
 v=setup();failures=[];loaded=[]
 if prepare:prepare(v)
 archive=zipfile.ZipFile(OLD) if old else None
 def text(name):return archive.read('ElvUI_GRM/'+name).decode('utf-8-sig') if archive else (SRC/name).read_text(encoding='utf-8-sig')
 for name in text('ElvUI_GRM.toc').splitlines():
  name=name.replace('\\','/')
  if not name.endswith('.lua'):continue
  try:v.execute(text(name),name=name)
  except Exception as e:failures.append({'file':name,'error':str(e)})
  loaded.append(name)
 if archive:archive.close()
 return v,failures,loaded
old,errors,_=boot(True)
assert any(e['file']=='Modules/PersonalIntegrations.lua' and 'Translate' in e['error'] for e in errors),errors
v,errors,loaded=boot()
assert not errors,errors
checks=v.execute('''
local n=0;local function check(v,msg) n=n+1;assert(v,msg) end
check(type(GRM335.Translate)=="function","early real locale available")
check(GRM335.PersonalIntegrations~=nil and GRM335.RosterProfiles~=nil,"production integrations loaded")
check(ElvUI[1].startupModules.GuildRosterManager~=nil,"ElvUI initialization registered after all modules")
check(not GRM335.GuildProfileUI,"no separate guild profiles panel module")
-- SavedVariables are restored AFTER file execution, BEFORE the addon/login events.
ElvUI_GRMLanguage="hu";GRM335.PersonalIntegrations.frame:Fire("OnEvent","ADDON_LOADED","ElvUI_GRM")
check(BINDING_NAME_GRM335_PERSONAL=="GRM: Saját karakterek","restored HU binding name")
GRM335.SetLanguage("en")
check(BINDING_NAME_GRM335_PERSONAL=="GRM: Own characters","runtime EN binding name")
GRM335.SetLanguage("hu")
check(BINDING_NAME_GRM335_TOGGLE=="GRM: Ablak megnyitása / bezárása","runtime HU binding name")
return n
''')
result={'passed':True,'checks':checks,'toc_lua_files_loaded':len(loaded),'preseeded_grm_globals':False,'released_beta1_failure_reproduced':errors==[],'released_beta1_errors':[e for e in boot(True)[1]],'live_client_tested':False}
(HERE/'COLD_START_RESULTS.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(json.dumps(result,ensure_ascii=False))
