"""Regression for ghost ownership, sticky legacy registry, and refresh scroll jumps."""
from pathlib import Path
import runpy,json,zipfile
HERE=Path(__file__).parent
cold=runpy.run_path(str(HERE/'test_cold_start.py'))

def boot(released=False):
    if not released:
        v,errors,_=cold['boot']();assert not errors,errors
    else:
        v=cold['setup']()
        with zipfile.ZipFile(cold['DEV']/'Package/ElvUI_GRM_v2.4.0_beta3.zip') as z:
            for name in z.read('ElvUI_GRM/ElvUI_GRM.toc').decode('utf-8-sig').splitlines():
                name=name.replace('\\','/')
                if name.endswith('.lua'):v.execute(z.read('ElvUI_GRM/'+name).decode('utf-8-sig'),name=name+'#beta3')
    return v

setup='''
G=GRM335;P=G.Personal;U=G.PersonalUI;I=G.PersonalIndex
G.UI.frames.contentTabs={};P:Login()
ghost=P:Key("ForeignStub");stored=P:Key("StoredGhost");partial=P:Key("ForeignInspect")
T.dsCharacters.Default.Icecrown.ForeignStub=ghost;T.dsCharacters.Default.Icecrown.ForeignInspect=partial
T.modules.DataStore_Characters.Characters[ghost]={played=0}
T.modules.DataStore_Characters.Characters[partial]={lastUpdate=T.epoch,level=80,englishClass="MAGE"}
T.modules.DataStore_Inventory.Characters[partial]={lastUpdate=T.epoch,Inventory={[1]="item:999"}}
P:DB().characters[stored]={key=stored,name="StoredGhost",realm="Icecrown",account="Default",class="WARRIOR",level=80,lastUpdate=T.epoch,extra={marker="preserved"}}
P:Invalidate()
local content=CreateFrame("Frame",nil,UIParent);content:SetSize(1500,800);U:Create(content);U.frame:Show()
function finish()
 local n=0
 while I.pendingAt or I.job or U.job or U.pendingAt do
  n=n+1;assert(n<10000,"worker did not settle");T.clock=T.clock+.2
  if I.pendingAt or I.job then I.frame:Fire("OnUpdate",.1) end
  U.frame:Fire("OnUpdate",.1)
 end
 assert(not U.lastViewError,U.lastViewError)
end
finish()
-- Enough real saved equipment rows to require vertical paging.
local inventory=T.modules.DataStore_Inventory.Characters[P:SelfKey()].Inventory
for slot=1,19 do inventory[slot]="item:"..(100+slot) end
P:Invalidate(P:SelfKey());U:SelectCharacter(P:SelfKey());U:ShowPage("gear");finish()
U.detailText.GetStringHeight=function() return 2000 end
'''
old=boot(True);old.execute(setup)
negative=old.execute('''
local ghosts=P:Get(ghost)~=nil and P:Get(stored)~=nil and P:Get(partial)~=nil
U.next:Fire("OnClick");local before=U.offset
U:RequestRefresh();finish();local after=U.offset
U:Detail(U.view.rows[1]);U.detailScroll:SetVerticalScroll(180);U:Paint();local detail=U.detailScroll:GetVerticalScroll()
return {ghosts=ghosts,page_before=before,page_after=after,detail_after=detail}
''')
negative=dict(negative.items())
assert negative['ghosts'] and negative['page_before']>0 and negative['page_after']==0 and negative['detail_after']==0,negative

v=boot();v.execute(setup)
checks=v.execute('''
local n=0;local function check(ok,msg) n=n+1;assert(ok,msg) end
check(not P:Get(ghost) and not P:Get(partial),"enumerated/default/inspect records do not establish ownership")
check(not P:Get(stored) and not P:DB().characters[stored],"already persisted ghosts leave the active own registry")
check(P:DB().unverifiedCharacters[stored].extra.marker=="preserved","migration retains uncertain legacy data")
check(T.modules.DataStore_Inventory.Characters[partial].Inventory[1]=="item:999","foreign provider data is not deleted")
check(I:Counts(999,{}).total==0,"unknown ownership cannot leak into own stock totals")
local zero=P:Key("ZeroMoneyXP")
T.dsCharacters.Default.Icecrown.ZeroMoneyXP=zero
T.modules.DataStore_Characters.Characters[zero]={lastUpdate=T.epoch,money=0,XP=0,level=80}
P:Invalidate();finish();check(P:Get(zero)~=nil,"observed zero money and max-level XP still establish a personal snapshot")
local native=P:Key("LegacyLogin")
P:DB().characters[native]={key=native,name="LegacyLogin",realm="Icecrown",account="Default",guid="Player-LegacyLogin",lastLogin=T.epoch,generation=1}
P:Invalidate();finish();check(P:Get(native)~=nil,"prior native GRM logins survive without a DataStore record")
local collector=T.modules.DataStore_Characters;T.modules.DataStore_Characters=nil;P:Invalidate();finish()
check(P:Get(zero) and P:Get(native),"previously established ownership survives a disabled collector")
T.modules.DataStore_Characters=collector;P:Invalidate();finish()
local name=T.name;T.name="StoredGhost";P:Login();T.name=name;P:Login();finish()
check(P:Get(stored) and not P:DB().unverifiedCharacters[stored],"a real later login restores an uncertain character")
check(P:Get(stored).extra.marker=="preserved","later login keeps the retained character data")
check(P:Delete(stored,false),"restored non-active own character can be removed")
finish();check(not P:Get(stored),"ownership does not bypass a user removal tombstone")
T.name="StoredGhost";P:Login();T.name=name;P:Login();finish();check(P:Get(stored)~=nil,"the next real login still revokes a removal")
-- Drive the production pager and refresh handlers, rather than assigning a fake result.
U:SelectCharacter(P:SelfKey());U:ShowPage("gear");finish();U.next:Fire("OnClick")
local offset=U.offset;check(offset>0,"equipment fixture actually needs another page")
local top=U.rows[1].data.link
for i=1,5 do
 U:RequestRefresh();finish()
 check(U.offset==offset and U.rows[1].data.link==top,"background view refresh preserves the visible equipment page")
end
I:Invalidate(P:SelfKey());finish();check(U.offset==offset,"index completion does not reset the equipment page")
local selected=U.rows[1].data;U.selected=selected;U:Detail(selected);U.detailScroll:SetVerticalScroll(180)
U:Paint();check(U.detailScroll:GetVerticalScroll()==180,"repainting the same record preserves detail scroll")
U:RequestRefresh();finish()
check(U.detailScroll:GetVerticalScroll()==180 and U.selected~=selected and U.selected.link==selected.link,"refresh rebinds the same logical row and preserves detail scroll")
U:Detail(U.rows[2].data);check(U.detailScroll:GetVerticalScroll()==0,"a different detail record starts at its beginning")
U.search:SetText("Item");finish();check(U.offset==0,"an intentional search change starts at the beginning")
U.next:Fire("OnClick");U:Sort(2);finish();check(U.offset==0,"an intentional sort change starts at the beginning")
U:SelectCharacter("Default.Icecrown.Alt");finish();check(U.offset==0 and U.page=="gear","character changes reset position while preserving the view")
-- The same rule applies to icon grids and the dashboard scroll container.
local bags=T.modules.DataStore_Containers.Characters[P:SelfKey()].Containers
bags.Bag0.size=300;bags.Bag0.freeslots=299
U:SelectCharacter(P:SelfKey());U:ShowPage("bags");finish();U.next:Fire("OnClick")
local grid=U.gridOffset;check(grid>0,"grid fixture actually overflows")
U:RequestRefresh();finish();check(U.gridOffset==grid,"background refresh preserves icon grid position")
U:OpenCharacterDashboard();finish();U.dashboardScroll:SetVerticalScroll(70);U:RequestRefresh();finish()
check(U.dashboardScroll:GetVerticalScroll()==70,"background refresh preserves dashboard scroll")
check(#T.sent==0,"registry and scroll maintenance send no addon messages")
return n
''')
report={'passed':True,'checks':checks,'released_beta3_reproduction':negative,
        'legacy_data_preserved':True,'local_saved_variables_files_modified':False,'live_client_tested':False}
(HERE/'PERSONAL_REGISTRY_SCROLL_RESULTS.json').write_text(json.dumps(report,indent=2)+'\n',encoding='utf-8')
print(json.dumps(report))
