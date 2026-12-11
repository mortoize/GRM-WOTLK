"""Whole Lua5.1 registry: data-domain work, native events, ownership and recovery."""
import os,unittest,zipfile
from pathlib import Path
from lupa.lua51 import LuaRuntime
ROOT=Path(__file__).resolve().parents[1]/'Source/ElvUI_GRM'

def read(name):
    archive=os.environ.get('GRM_PERSONAL_TEST_ARCHIVE')
    if archive:
        with zipfile.ZipFile(archive)as z:return z.read('ElvUI_GRM/'+name).decode('utf-8-sig')
    return (ROOT/name).read_text('utf-8-sig')

def machine():
    v=LuaRuntime(unpack_returned_tuples=True)
    v.execute('''Now=1000;Player='Self';Realm='Realm';NativeGuild='Guild';Frames={};Notices={};Errors={};Counts={accounts=0,realms=0,characters=0,modules=0}
      function GetTime()return Now end;function time()return Now end
      function UnitName()return Player end;function GetRealmName()return Realm end
      function UnitGUID()return 'SelfGUID'end;function UnitLevel()return 80 end
      function UnitClass()return 'Mage','MAGE'end;function UnitFactionGroup()return 'Alliance'end
      function GetGuildInfo()return NativeGuild end;function IsInGuild()return NativeGuild~=nil end;function IsLoggedIn()return true end
      function CreateFrame()local f={scripts={},visible=false};function f:RegisterEvent()end;function f:SetScript(k,fn)self.scripts[k]=fn end
        function f:Show()self.visible=true end;function f:Hide()self.visible=false end;Frames[#Frames+1]=f;return f end
      local function copy(t)if type(t)~='table'then return t end;local o={};for k,v in pairs(t)do o[k]=copy(v)end;return o end
      GRM335={Enabled=true,Handlers={},Util={DeepCopy=copy},Error=function(e)Errors[#Errors+1]=e end}
      K='Default.Realm.Self';A='Default.Realm.Alt';B='Default.Other.Zed'
      Core={Default={Realm={Self=K,Alt=A}}}
      Raw={[K]={level=80,englishClass='MAGE',englishRace='Human',faction='Alliance',guildName='Guild',lastUpdate=900,money=10,XP=5},
           [A]={level=70,englishClass='WARRIOR',faction='Alliance',guildName='Guild',lastUpdate=900,money=0,XP=0}}
      Modules={DataStore_Characters={Characters=Raw},DataStore_Inventory={Characters={[K]={value=1},[A]={value=2}}}}
      DataStore={}
      function DataStore:GetAccounts()Counts.accounts=Counts.accounts+1;return Core end
      function DataStore:GetRealms(account)Counts.realms=Counts.realms+1;return Core[account]end
      function DataStore:GetCharacters(realm,account)Counts.characters=Counts.characters+1;return Core[account][realm]end
      function DataStore:GetModules()Counts.modules=Counts.modules+1;return Modules end
      function ResetCounts()Counts={accounts=0,realms=0,characters=0,modules=0}end
      function AddOwned()Core.Default.Other={Zed=B};Raw[B]={level=60,englishClass='PRIEST',lastUpdate=999,money=0,XP=0}end
    ''')
    boot=read('Bootstrap.lua');v.execute(boot[boot.index('function GRM335.On('):])
    source=os.environ.get('GRM_REGISTRY_TEST_SOURCE')
    v.execute((Path(source)/'PersonalData.lua').read_text('utf-8-sig')if source else read('Modules/PersonalData.lua'))
    v.execute('''P=GRM335.Personal;P:Login();assert(#P:Refresh()==2 and P:Get(A).ownership.kind=='personal-snapshot')
      GRM335.On('PERSONAL_UPDATED',function(...)Notices[#Notices+1]={...}end)
      function Native(event,arg)P.eventFrame.scripts.OnEvent(P.eventFrame,event,arg)end
      ResetCounts();Notices={}
    ''')
    return v

class RegistryInvalidationTests(unittest.TestCase):
    def test_known_data_domains_reuse_registry_and_preserve_every_notification(self):
        for domain in ('Containers','Inventory','Stats','Achievements','Quests'):
            for metadata in (False,True):
                with self.subTest(case=domain,metadata=metadata):
                    v=machine();v.globals().Domain=domain;v.globals().Metadata=metadata
                    v.execute('''local records=P.records;local revision=P.revision
                      for _,key in ipairs({K,A})do P:Invalidate(key,Metadata,Domain);assert(P:Get(key))end
                      assert(Counts.accounts==0 and P.records==records and not P.dirty,'data update repeated registry discovery')
                      assert(P.revision==revision+2 and #Notices==2 and #Errors==0)
                      for i,key in ipairs({K,A})do assert(Notices[i][1]==revision+i and Notices[i][2]==key and Notices[i][3]==Metadata and Notices[i][4]==Domain)end''')

    def test_native_data_events_do_not_override_scoped_registry_invalidation(self):
        cases=[('BAG_UPDATE','Containers',False),('PLAYER_EQUIPMENT_CHANGED','Inventory',False),
               ('ACHIEVEMENT_EARNED','Achievements',True),('QUEST_LOG_UPDATE','Quests',True),('QUEST_QUERY_COMPLETE','Quests',True)]
        for event,domain,metadata in cases:
            with self.subTest(case=event):
                v=machine();v.globals().Event=event
                v.execute('Native(Event);assert(P:Get(K));assert(Counts.accounts==0 and not P.dirty,"native event overrode scoped invalidation")')
                self.assertEqual(domain,v.eval('Notices[1][4]'));self.assertEqual(metadata,v.eval('Notices[1][3]'))

    def test_data_rows_remain_fresh_without_rebuilding_character_list(self):
        v=machine();v.execute('''local records=P.records;Modules.DataStore_Inventory.Characters[K].value=99
          P:Invalidate(K,false,'Inventory');assert(P:Source('Inventory',P:Get(K)).value==99)
          assert(Counts.accounts==0 and P.records==records and #Notices==1)''')

    def test_unknown_full_guild_and_unlisted_domains_keep_full_discovery(self):
        cases=[('full',None,'Inventory'),('guild','guilds','Inventory'),('missing','Unknown','Inventory'),
               ('unknown','Default.Realm.Self','FutureDomain'),('all','Default.Realm.Self','All'),
               ('default','Default.Realm.Self',None),('characters','Default.Realm.Self','Characters'),
               ('membership','Default.Realm.Self','Membership'),('crafts','Default.Realm.Self','Crafts')]
        for case,key,domain in cases:
            with self.subTest(case=case):
                v=machine();v.globals().Key=key;v.globals().Domain=domain
                v.execute('''P:Invalidate(Key,true,Domain);assert(P.dirty);P:Refresh();assert(Counts.accounts==1 and not P.dirty)''')

    def test_unknown_owned_key_is_discovered_and_foreign_inspect_key_is_rejected(self):
        v=machine();v.execute('''AddOwned();Core.Default.Realm.Foreign='Default.Realm.Foreign'
          Raw['Default.Realm.Foreign']={level=80,englishClass='MAGE',guid='ForeignGUID',lastUpdate=999}
          P:Invalidate(B,false,'Inventory');assert(P:Get(B).name=='Zed'and #P.records==3 and Counts.accounts==1)
          assert(P:Get('Default.Realm.Foreign')==nil and P:DB().characters['Default.Realm.Foreign']==nil)''')

    def test_existing_full_dirty_state_is_not_cleared_by_data_events(self):
        v=machine();v.execute('''AddOwned();P:Invalidate(nil,false,'Membership')
          for n=1,20 do P:Invalidate(K,false,'Inventory');assert(P.dirty)end
          assert(P:Get(B)and Counts.accounts==1 and not P.dirty and #Notices==21)''')

    def test_registry_database_and_character_table_replacement_force_full_discovery(self):
        for case in ('database','characters'):
            with self.subTest(case=case):
                v=machine();v.globals().Case=case
                v.execute('''AddOwned();local d=P:DB()
                  if Case=='database'then local replacement={};for k,value in pairs(d)do replacement[k]=value end;GRM335PersonalDB=replacement
                  else local replacement={};for k,value in pairs(d.characters)do replacement[k]=value end;d.characters=replacement end
                  P:Invalidate(K,false,'Inventory');assert(P.dirty);assert(P:Get(B)and Counts.accounts==1)''')

    def test_replaced_target_record_is_not_hidden_behind_cached_bykey(self):
        v=machine();v.execute('''local replacement={key=A,name='Alt',realm='Realm',account='Default',ownership={kind='local-archive',at=1}}
          P:DB().characters[A]=replacement;Raw[A].level=75
          P:Invalidate(A,false,'Inventory');assert(P:Get(A)==replacement and replacement.level==75 and Counts.accounts==1)''')

    def test_tombstones_and_explicit_deletion_cannot_be_resurrected_by_data_events(self):
        v=machine();v.execute('''local d=P:DB();d.deleted[A]={at=Now};P:Invalidate(A,false,'Inventory')
          assert(P:Get(A)==nil and Counts.accounts==1);P:Invalidate();P:Refresh();assert(P:Get(A)==nil)
          assert(Raw[A]~=nil and Core.Default.Realm.Alt==A)''')
        v=machine();v.execute('''assert(P:Delete(A,false));P:Invalidate(K,false,'Inventory');assert(P:Get(A)==nil and P:DB().deleted[A])
          assert(not P:Delete(K,false));assert(P:Get(K)and Raw[A]~=nil)''')

    def test_lost_or_malformed_ownership_is_rechecked_before_skipping_discovery(self):
        for case in ('lost','wrong_identity'):
            with self.subTest(case=case):
                v=machine();v.globals().Case=case
                v.execute('''local c=P:Get(A)
                  if Case=='lost'then c.ownership=nil;Raw[A].money=nil;Raw[A].XP=nil else c.name='Other'end
                  P:Invalidate(A,false,'Inventory');assert(P.dirty)
                  if Case=='wrong_identity'then assert(P:Get(A)==c and c.name=='Alt'and Counts.accounts==1);return end
                  assert(P:Get(A)==nil and Counts.accounts==1)
                  assert(P:DB().unverifiedCharacters[A]==c and P:DB().characters[A]==nil)
                  c.name='Alt';Raw[A].money=0;Raw[A].XP=0;P:Invalidate(A,false,'Inventory')
                  assert(P:Get(A)==c and c.ownership.kind=='personal-snapshot')''')

    def test_provider_replacement_forces_discovery_of_new_owned_character(self):
        v=machine();v.execute('''AddOwned();local replacement={};for k,value in pairs(DataStore)do replacement[k]=value end;DataStore=replacement
          P:Invalidate(K,false,'Inventory');assert(P.dirty and P:Get(B)and Counts.accounts==1)''')

    def test_provider_absence_keeps_owned_archive_and_return_rechecks_new_keys(self):
        v=machine();v.execute('''local provider=DataStore;DataStore=nil;P:Invalidate(K,false,'Inventory')
          assert(#P:Refresh()==2 and P:Get(A)and P:Source('Inventory',P:Get(K))==nil)
          AddOwned();DataStore=provider;ResetCounts();P:Invalidate(K,false,'Inventory')
          assert(P.dirty and P:Get(B)and Counts.accounts==1 and #P.records==3)''')

    def test_transient_enumeration_error_stays_dirty_until_same_provider_recovers(self):
        v=machine();v.execute('''local get=DataStore.GetAccounts;DataStore.GetAccounts=function()error('synthetic registry error')end
          P:Invalidate();assert(#P:Refresh()==2 and P.dirty,'failed discovery was marked clean')
          AddOwned();DataStore.GetAccounts=get;ResetCounts();P:Invalidate(K,false,'Inventory')
          assert(P:Get(B)and not P.dirty and Counts.accounts==1 and #Errors==0)''')

    def test_incomplete_enumeration_and_module_catalog_wait_for_recovery(self):
        for method in ('GetAccounts','GetRealms','GetCharacters','GetModules'):
            with self.subTest(case=method):
                v=machine();v.globals().Method=method
                v.execute('''local original=DataStore[Method];DataStore[Method]=function()return nil end
                  P:Invalidate();P:Refresh();assert(P.dirty,'incomplete discovery was marked clean')
                  DataStore[Method]=original;AddOwned();P:Invalidate(K,false,'Inventory');assert(P:Get(B)and not P.dirty)''')

    def test_later_source_error_after_valid_catalog_keeps_registry_dirty_for_recovery(self):
        v=machine();v.execute('''local original=DataStore.GetModules;local calls=0;Raw[K].level=81
          DataStore.GetModules=function(self)calls=calls+1;if calls==2 then error('synthetic source error')end;return original(self)end
          P:Invalidate();P:Refresh();assert(P.dirty and P.byKey[K].level==80,'source failure was marked clean')
          DataStore.GetModules=original;P:Invalidate(K,false,'Inventory');assert(P:Get(K).level==81 and not P.dirty)''')

    def test_unexpected_import_exception_preserves_pending_full_refresh(self):
        v=machine();v.execute('''local copy=GRM335.Util.DeepCopy;AltoholicDB={global={Characters={[A]={Friends={Buddy=true}}}}}
          GRM335.Util.DeepCopy=function()error('synthetic import error')end
          P:Invalidate();assert(not pcall(P.Refresh,P)and P.dirty)
          GRM335.Util.DeepCopy=copy;P:Invalidate(K,false,'Inventory');assert(P:Get(A).extra.Friends.Buddy and not P.dirty)''')

    def test_new_full_invalidation_during_refresh_is_not_lost(self):
        v=machine();v.execute('''local original=DataStore.GetAccounts;local fired=false
          DataStore.GetAccounts=function(self)if not fired then fired=true;P:Invalidate(nil,false,'Membership')end;return original(self)end
          P:Invalidate();P:Refresh();assert(P.dirty,'refresh dropped a newer invalidation')
          AddOwned();DataStore.GetAccounts=original;assert(P:Get(B)and not P.dirty)''')

    def test_provider_changed_during_refresh_is_rechecked_on_next_read(self):
        v=machine();v.execute('''local provider=DataStore;local original=provider.GetAccounts
          provider.GetAccounts=function(self)local nextProvider={};for k,value in pairs(provider)do nextProvider[k]=value end
            nextProvider.GetAccounts=original;DataStore=nextProvider;return original(self)end
          P:Invalidate();P:Refresh();assert(P.dirty,'refresh accepted a changing provider identity')
          AddOwned();assert(P:Get(B)and not P.dirty)''')

    def test_native_character_metadata_and_guild_leave_are_still_refreshed(self):
        v=machine();v.execute('''Raw[K].level=81;Native('PLAYER_LEVEL_UP');assert(P:Get(K).level==81 and Counts.accounts==1)
          NativeGuild=nil;Native('PLAYER_GUILD_UPDATE');assert(P:Get(K).guild==''and P:Get(K).guildAt==Now)
          assert(Raw[K].guildName=='Guild'and Counts.accounts==2)''')

    def test_world_entry_and_no_notification_native_fallback_keep_full_recheck(self):
        for event,arg in [('PLAYER_ENTERING_WORLD',None),('ADDON_LOADED','UnrelatedDocumentation')]:
            with self.subTest(case=event):
                v=machine();v.globals().Event=event;v.globals().Arg=arg
                v.execute('''AddOwned();Native(Event,Arg);assert(P.dirty and P:Get(B)and Counts.accounts==1)''')

    def test_native_missing_character_without_notification_still_rechecks_registry(self):
        v=machine();v.execute('''local old=P:Get(K);P:DB().characters[K]=nil;Native('BAG_UPDATE')
          assert(#Notices==0 and P.dirty);assert(P:Get(K)~=old and Counts.accounts==1 and #P.records==2)''')

    def test_login_and_local_group_changes_preserve_metadata_and_unknown_fallback(self):
        v=machine();v.execute('''assert(P:SetGroup(A,'raid'));assert(P:Get(A).group=='raid'and Counts.accounts==1)
          assert(Notices[1][3]==true and Notices[1][4]=='All');ResetCounts();Now=Now+1;P:Login()
          assert(P:Get(K).generation==2 and P:Get(K).lastLogin==Now and Counts.accounts==1)
          assert(not P:SetGroup(A,'invalid')and P:Get(A).group=='raid')''')

    def test_legacy_import_ownership_and_deleted_import_guards_remain_effective(self):
        v=machine();v.execute('''Core.Default.Other={Zed=B};P:DB().imports={[B]={items={1}}}
          AltoholicDB={global={Characters={[B]={Friends={Buddy=true}}}}}
          P:Invalidate(B,false,'Inventory');assert(P:Get(B).ownership.kind=='local-archive'and P:Get(B).extra.Friends.Buddy)
          assert(P:Delete(B,false));assert(P:DB().imports[B]==nil);P:Invalidate(K,false,'Inventory');P:Refresh();assert(P:Get(B)==nil)''')

    def test_provider_callbacks_keep_revision_and_current_data_without_global_discovery(self):
        for domain in ('Inventory','Stats','Achievements'):
            with self.subTest(case=domain):
                v=machine();v.globals().Domain=domain
                v.execute('''local addon={handlers={},RegisterMessage=function(self,event,fn)self.handlers[event]=fn end};_G['DataStore_'..Domain]=addon
                  P:WatchProviderUpdates();addon.handlers.MORTOIZE_DATASTORE_UPDATED('MORTOIZE_DATASTORE_UPDATED',Domain)
                  assert(P:Get(K)and Counts.accounts==0 and #Notices==1 and Notices[1][4]==Domain)''')

if __name__=='__main__':unittest.main(verbosity=2)
