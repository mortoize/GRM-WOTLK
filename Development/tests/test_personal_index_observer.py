"""The visible loading result must change when the asynchronous index completes."""
from pathlib import Path
import runpy, json

HERE=Path(__file__).parent
base=runpy.run_path(str(HERE/'test_personal.py'))
lua,load=base['game']()
for name in ['personal_widget_mock.lua']:
    load(HERE/name)
for name in ['Modules/UIStyle.lua','Modules/InputStyle.lua','Modules/Launcher.lua','Modules/PersonalUI.lua']:
    load(base['SRC']/name)
result=lua.execute('''
local P,I,U=GRM335.Personal,GRM335.PersonalIndex,GRM335.PersonalUI
P:Login();local content=CreateFrame("Frame",nil,UIParent);content:SetSize(1240,740);U:Create(content)
I:Invalidate();U:ShowPage("bags");U.frame:Show();U.pendingAt=nil
while U.job do U.frame:Fire("OnUpdate",.1) end
local wasLoading=not I.ready and #U.view.rows==0
U.dirty=false;U.pendingAt=nil
T.clock=T.clock+1;while I.pendingAt or I.job do I.frame:Fire("OnUpdate",.1) end
local refreshed=U.pendingAt~=nil or U.dirty==true
return {wasLoading=wasLoading,indexReady=I.ready,observerRefresh=refreshed}
''')
out={k:bool(v) for k,v in result.items()}
assert out['wasLoading'] and out['indexReady'],out
assert out['observerRefresh'],out
print(json.dumps({'index_observer':out,'contract_check':True,'original_live_stall_reproduced':False}))
