"""Read-only composition of shipped GRM workers and actual provider callbacks."""
import hashlib,json,unittest,zipfile
from pathlib import Path
from lupa.lua51 import LuaRuntime,lua_type
import os
W=Path(__file__).parent
P=W.parent/'Source/ElvUI_GRM'
paths=['Bootstrap.lua','Modules/PersonalData.lua','Modules/PersonalIndex.lua','Modules/PersonalIntegrations.lua']
archive=os.environ.get('GRM_PERSONAL_TEST_ARCHIVE')
if archive:
 with zipfile.ZipFile(archive)as z:source={n:z.read('ElvUI_GRM/'+n)for n in paths}
else:source={n:(P/n).read_bytes()for n in paths}
def machine():
 v=LuaRuntime(unpack_returned_tuples=True)
 v.execute('''Now=100;Reads=0;Frames={};EventErrors={}
 function time()return 1000 end;function GetTime()return Now end
 function debugprofilestop()return 0 end
 function GetItemInfo(id)Reads=Reads+1;return 'Item','item:'..id,1,80,1,'Armor','Cloth',1,'INVTYPE_HEAD','icon'end
 function CreateFrame()local f={visible=false,scripts={}}
  function f:Show()self.visible=true end;function f:Hide()self.visible=false end
  function f:RegisterEvent()end;function f:SetScript(k,fn)self.scripts[k]=fn end
  Frames[#Frames+1]=f;return f end
 GRM335={Enabled=true,Handlers={},Error=function(e)EventErrors[#EventErrors+1]=e end,
 Translate=function(a)return a end,PersonalReference={nodes={},skills={}},PersonalProviders={}}
 C={key='Default.Realm.Self',name='Self',realm='Realm',account='Default',class='Mage',faction='Alliance'}
 GRM335.Personal={revision=0,dirty=false,Refresh=function()return {C}end,
 SelfKey=function()return C.key end,Source=function()return {}end,Call=function()end,Guilds=function()return {}end}
 GRM335.PersonalViews={ItemRows=function()return {{link='item:123',cells={'Item','Self','Bag',1},source='Bag'}}end}
 local function provider()return {handlers={},RegisterMessage=function(self,event,fn)self.handlers[event]=fn end}end
 DataStore_Stats=provider();DataStore_Achievements=provider()
 MortoizeCarboniteRevisited={CharacterBridge={RegisterCallback=function(self,owner,fn)self.owner=owner;self.callback=fn end}}
 ''')
 boot=source['Bootstrap.lua'].decode('utf-8-sig');a=boot.index('function GRM335.On(');v.execute(boot[a:])
 data=source['Modules/PersonalData.lua'].decode('utf-8-sig')
 a=data.index('function P:Invalidate(');b=data.index('function P:Ownership(',a)
 a2=data.index('function P:WatchProviderUpdates()');b2=data.index('function P:ApplyLocalMode()',a2)
 v.execute('local G,P=GRM335,GRM335.Personal;local providerMessages={}\n'+data[a:b]+'\n'+data[a2:b2])
 v.execute(source['Modules/PersonalIndex.lua'].decode('utf-8-sig'))
 v.execute('GRM335.PersonalIndex.Tooltip=function()end')
 v.execute(source['Modules/PersonalIntegrations.lua'].decode('utf-8-sig'))
 v.execute('''P=GRM335.Personal;I=GRM335.PersonalIndex;X=GRM335.PersonalIntegrations
 P:WatchProviderUpdates()
 function drain()
  for n=1,100 do Now=Now+1
   for _,f in ipairs(Frames)do if f.visible and f.scripts.OnUpdate then f.scripts.OnUpdate()end end
   if not I.frame.visible and not X.frame.visible then assert(#EventErrors==0);return end
  end;error('did not drain')
 end
 drain();assert(I.ready and I.revision==1)
 ''')
 return v
def plain(x):return {str(k):plain(v)for k,v in x.items()}if lua_type(x)=='table'else x
class PersonalDomainTests(unittest.TestCase):
 def test_stats_achievement_callbacks_leave_index_and_quest_workers_idle_and_still_notify_views(self):
  for domain in ['Stats','Achievements']:
   v=machine();v.execute("Notices={};GRM335.On('PERSONAL_UPDATED',function(...)Notices[#Notices+1]={...}end);BeforeRows=I.rows")
   v.execute("DataStore_"+domain+".handlers.MORTOIZE_DATASTORE_UPDATED('MORTOIZE_DATASTORE_UPDATED','"+domain+"')")
   self.assertTrue(v.eval('not I.frame.visible and not X.frame.visible and I.rows==BeforeRows and I.revision==1'))
   self.assertEqual(v.eval('Notices[1][4]'),domain);self.assertEqual(v.eval('Notices[1][2]'),'Default.Realm.Self')
   self.assertFalse(v.eval('Notices[1][3]'));self.assertEqual(v.eval('#Notices'),1)

 def test_quest_callback_updates_actual_quest_history_without_rebuilding_item_index(self):
  v=machine();v.execute("BeforeRows=I.rows;P.Source=function(_,kind)if kind=='Quests'then return {History={[777]=true}}end;return {}end;local b=MortoizeCarboniteRevisited.CharacterBridge;b.callback(b.owner,123)")
  self.assertTrue(v.eval('not I.frame.visible and X.frame.visible'))
  v.execute('drain()');self.assertTrue(v.eval("I.rows==BeforeRows and I.revision==1 and X.quests[777][C.key]=='Completed'"))

 def test_real_item_recipe_collection_and_guild_domains_remain_dirty_and_publish_new_rows(self):
  for domain in ['Containers','Inventory','Mails','Auctions','Currencies','Crafts','Pets','Guilds','All','Unknown',None]:
   with self.subTest(domain=domain):
    v=machine();v.globals().Domain=domain
    v.execute("""GRM335.PersonalViews.ItemRows=function()return {{link='item:456',cells={'New','Self','Bag',2},source='Bag'}}end
      P.Source=function(_,kind)if kind=='Crafts'then return {Professions={Tailoring={Crafts={'1|12345'}}}}
       elseif kind=='Pets'then return {MOUNT={'x|Mount|54321'}}end;return {}end
      P:Invalidate(C.key,false,Domain);assert(I.frame.visible);drain()
      assert(I.revision==2 and #I.rows==1 and I.rows[1].id==456 and I.rows[1].count==2 and I.byItem[123]==nil)
      assert(I.recipes[12345][1].character==C.key and I.collections[54321][1].name=='Mount')""")

 def test_full_and_guild_scope_are_never_filtered_even_with_an_unrelated_domain(self):
  for key in [None,'guilds']:
   for domain in ['Stats','Achievements','Quests']:
    v=machine();v.globals().ScopeKey=key;v.globals().Domain=domain
    v.execute('P:Invalidate(ScopeKey,false,Domain);assert(I.frame.visible and X.frame.visible);drain();assert(I.revision==2)')

 def test_metadata_only_notification_keeps_both_workers_idle_for_every_domain(self):
  for domain in ['Stats','Achievements','Quests','Containers',None]:
   v=machine();v.globals().Domain=domain
   v.execute('P:Invalidate(C.key,true,Domain);assert(not I.frame.visible and not X.frame.visible and I.revision==1)')

 def test_skipped_domains_do_not_delay_a_pending_real_refresh_or_request_a_second_build(self):
  v=machine();v.execute("""P:Invalidate(C.key,false,'Containers');local due=I.pendingAt;local xdue=X.pending
    for n=1,100 do Now=Now+.001;P:Invalidate(C.key,false,'Stats');P:Invalidate(C.key,false,'Achievements')end
    assert(I.pendingAt==due and X.pending==xdue and not I.rerun);drain();assert(I.revision==2)""")

 def test_skipped_domains_during_a_yielded_build_do_not_queue_rerun_but_real_changes_do(self):
  for domain,expected in [('Stats',False),('Achievements',False),('Quests',False),('Containers',True)]:
   v=machine();v.globals().Domain=domain;v.globals().Expected=expected
   v.execute("""local original=GRM335.PersonalViews.ItemRows
     GRM335.PersonalViews.ItemRows=function(...)coroutine.yield();coroutine.yield();coroutine.yield();return original(...)end
     P:Invalidate(C.key,false,'Containers');Now=Now+1;I.frame.scripts.OnUpdate();assert(I.job)
     P:Invalidate(C.key,false,Domain);assert((I.rerun==true)==Expected)
     drain();assert(I.revision==(Expected and 3 or 2))""")

 def test_failed_real_read_retains_snapshot_and_unrelated_domain_does_not_clear_dirty_recovery(self):
  v=machine();v.execute("""local original=GRM335.PersonalViews.ItemRows;local old=I.rows
    GRM335.PersonalViews.ItemRows=function()error('item read failed')end
    P:Invalidate(C.key,false,'Containers');drain();assert(I.state=='error'and I.rows==old and I.dirty[C.key])
    P:Invalidate(C.key,false,'Stats');assert(not I.frame.visible and I.dirty[C.key])
    GRM335.PersonalViews.ItemRows=original;P:Invalidate(C.key,false,'Inventory');drain();assert(I.ready and I.revision==2)""")

if __name__=='__main__':unittest.main(verbosity=2)
