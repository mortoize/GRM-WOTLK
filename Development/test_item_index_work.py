"""Whole-module bank scope, immutable item subindexes and cooperative work."""
import os,unittest
from pathlib import Path
from test_registry_invalidation import machine as registry_machine,read as runtime
from test_personal_domains import plain

def read(name):
    source=os.environ.get('GRM_INDEX_TEST_SOURCE')
    return (Path(source)/Path(name).name).read_text('utf-8-sig')if source else runtime(name)

def machine():
    v=registry_machine()
    v.execute('''GRM335.Translate=function(a)return a end;GRM335.PersonalReference={nodes={},skills={}};GRM335.PersonalProviders={}
      GK='Default.Realm.Guild';FK='OtherAccount.OtherRealm.ForeignGuild';OK='Default.Realm.Orphan'
      Core.OtherAccount={OtherRealm={Foreign='OtherAccount.OtherRealm.Foreign'}}
      Raw['OtherAccount.OtherRealm.Foreign']={level=80,englishClass='MAGE'}
      Modules.DataStore_Containers={Characters={},Guilds={}}
      Bank={faction='Alliance',lastUpdate=700,Tabs={[1]={ids={[1]=200},counts={[1]=2},ClientTime=800,visitedBy='Self'}}}
      Modules.DataStore_Containers.Guilds[GK]=Bank
      Modules.DataStore_Containers.Guilds[FK]={Tabs={[1]={ids={[1]=201},counts={[1]=50}}}}
      Modules.DataStore_Containers.Guilds[OK]={Tabs={[1]={ids={[1]=202},counts={[1]=50}}}}
      GuildLists={Default={Realm={Guild=GK}},OtherAccount={OtherRealm={ForeignGuild=FK}}};GuildQueries={}
      function DataStore:GetRealms(account)Counts.realms=Counts.realms+1;local out={};for realm in pairs(Core[account]or {})do out[realm]=true end;return out end
      function DataStore:GetGuilds(realm,account)Counts.guilds=(Counts.guilds or 0)+1;GuildQueries[#GuildQueries+1]=account..':'..realm
        return GuildLists[account]and GuildLists[account][realm]or {}end
      Rows={[K]={{link='item:100',cells={'Item','Self','Bag',3},source='Bag',stamp=800},
                  {link='item:101',cells={'Mail','Self','unconfirmed',2},source='Mail',expires=1200},
                  {link='item:102',cells={'Mail','Self','Inbox',4},source='Mail',expires=900}},
            [A]={{link='item:100',cells={'Item','Alt','Bag',2},source='Bag',stamp=800}}}
      GRM335.PersonalViews={ItemRows=function(_,key)if RowFailure then error('synthetic item read failure')end;return Rows[key]or {}end}
      Modules.DataStore_Crafts={Characters={[K]={Professions={Alchemy={Crafts={'0|Category','1|1001','2|1002'}}},lastUpdate=600},
                                           [A]={Professions={Alchemy={Crafts={'1|1001'}}},lastUpdate=500}}}
      Modules.DataStore_Pets={Characters={[K]={MOUNT={'x|Mount|2001'},CRITTER={'x|Pet|2002'},lastUpdate=600},
                                         [A]={MOUNT={'x|Other mount|2001'},lastUpdate=500}}}
      Modules.DataStore_Currencies={Characters={[K]={Currencies={1},lastUpdate=700}}}
      function DataStore:GetCurrencyInfo(key,index)if CurrencyHeaders then return true,nil,0,nil end;return false,nil,2,500 end
      function GetItemInfo(id)return 'Item'..id,'item:'..id,4,251,1,'Armor','Cloth',1,'INVTYPE_HEAD','icon'end
      function debugprofilestop()return 0 end
      P:Invalidate();P:Refresh()
    ''')
    for name in ('PersonalScope.lua','PersonalArchive.lua','PersonalIndex.lua'):v.execute(read('Modules/'+name))
    v.execute('''I=GRM335.PersonalIndex
      function Tick(dt)Now=Now+(dt or .125);if I.frame.visible then I.frame.scripts.OnUpdate()end end
      function Finish()for n=1,3000 do Tick();if not I.frame.visible then assert(not I.job and #Errors==0);return end end;error('index did not finish')end
      Finish();assert(I.ready and #I.rows==6 and I:Counts(100).total==5 and I:Counts(200).total==2)
      ResetCounts();GuildQueries={}
    ''')
    return v

class ItemIndexWorkTests(unittest.TestCase):
    def test_scoped_banks_skip_global_account_realm_walk_and_keep_fresh_contents(self):
        v=machine();v.execute('''Bank.Tabs[1].counts[1]=7;Bank.Tabs[1].ClientTime=Now
          P:Invalidate(K,false,'Inventory');Finish()
          assert(Counts.accounts==0 and Counts.realms==0 and Counts.guilds==1,'index enumerated unrelated account/realm scopes')
          assert(#GuildQueries==1 and GuildQueries[1]=='Default:Realm'and I:Counts(200).total==7)
          assert(I.byItem[201]==nil and I.byItem[202]==nil)''')

    def test_public_guilds_default_and_include_deleted_still_enumerate_original_scope(self):
        v=machine();v.execute('''local visible=P:Guilds();assert(#visible==1 and visible[1].key==GK)
          local all=P:Guilds(nil,true);assert(#all==2 and all[1].key==GK and all[2].key==FK)
          assert(Counts.accounts==2 and Counts.realms==4)
          P:DB().deletedGuilds={[GK]=Now};assert(#P:Guilds()==0 and #P:Guilds(nil,true)==2)''')

    def test_imported_newer_bank_wins_but_deleted_and_unrepresented_banks_stay_hidden(self):
        v=machine();v.execute('''P:DB().importedGuilds={[GK]={key=GK,name='Guild',realm='Realm',account='Default',data={faction='Alliance',lastUpdate=900,Tabs={[1]={ids={[1]=300},counts={[1]=5},ClientTime=900}}}},
          [FK]={key=FK,name='ForeignGuild',realm='OtherRealm',account='OtherAccount',data={Tabs={[1]={ids={[1]=301}}}}}}
          P:Invalidate();Finish();assert(I.byItem[200]==nil and I:Counts(300).total==5 and I.byItem[301]==nil)
          P:DB().deletedGuilds={[GK]=Now};P:Invalidate('guilds',false,'Guilds');Finish();assert(I.byItem[300]==nil)
          assert(P:DB().importedGuilds[GK].data.Tabs[1].ids[1]==300 and Bank.Tabs[1].ids[1]==200)''')

    def test_guild_leave_exclusion_and_source_deletion_never_resurrect_stale_banks(self):
        v=machine();v.execute('''P:ExcludeGuild(GK,true);Finish();assert(I:Counts(200).total==0)
          P:ExcludeGuild(GK,false);Finish();assert(I:Counts(200).total==2)
          GuildLists.Default.Realm.Guild=nil;P:Invalidate('guilds',false,'Guilds');Finish();assert(I.byItem[200]==nil and Modules.DataStore_Containers.Guilds[GK]==Bank)
          GuildLists.Default.Realm.Guild=GK;P:Invalidate('guilds',false,'Guilds');Finish();assert(I:Counts(200).total==2)
          NativeGuild=nil;P:CaptureGuild(true);Finish();assert(I.byItem[200]==nil and Bank.Tabs[1].ids[1]==200)''')

    def test_owned_cross_account_realm_scope_is_read_once_and_bank_order_is_preserved(self):
        v=machine();v.execute('''AddOwned();P:DB().characters[B]={key=B,name='Zed',realm='Other',account='Default',ownership={kind='local-archive',at=1},guild='Second',guildAt=Now}
          local key='Default.Other.Second';GuildLists.Default.Other={Second=key};Modules.DataStore_Containers.Guilds[key]={Tabs={[1]={ids={[1]=400},counts={[1]=6}}}}
          P:Invalidate();Finish();ResetCounts();GuildQueries={};P:Invalidate(K,false,'Inventory');Finish()
          assert(Counts.accounts==0 and Counts.realms==0 and Counts.guilds==2)
          local banks={};for _,r in ipairs(I.rows)do if r.guild then banks[#banks+1]=r.guild end end
          assert(#banks==2 and banks[1]==key and banks[2]==GK and I:Counts(400).total==6)''')

    def test_item_domains_reuse_recipe_collection_chunks_and_aggregate_maps(self):
        for domain in ('Inventory','Containers'):
            with self.subTest(case=domain):
                v=machine();v.globals().Domain=domain
                v.execute('''local source=P.Source;local reads=0;P.Source=function(self,kind,...)if kind=='Crafts'or kind=='Pets'then reads=reads+1 end;return source(self,kind,...)end
                  I:Invalidate();Finish();reads=0
                  local recipes,collections=I.recipes,I.collections;local own,alt=I.cache[K],I.cache[A]
                  Rows[K][1].cells[4]=9;P:Invalidate(K,false,Domain);Finish()
                  assert(reads==0 and I.cache[K].recipes==own.recipes and I.cache[K].collections==own.collections,'item update reread unrelated datasets')
                  assert(I.recipes==recipes and I.collections==collections and I.cache[A]==alt and I:Counts(100).total==11)''')

    def test_crafts_pets_full_unknown_and_direct_invalidations_rebuild_subindexes(self):
        for case,domain in [('crafts','Crafts'),('pets','Pets'),('unknown','FutureDomain'),('default',None)]:
            with self.subTest(case=case):
                v=machine();v.globals().Domain=domain
                v.execute('''Modules.DataStore_Crafts.Characters[K].Professions.Alchemy.Crafts={'1|9001'}
                  Modules.DataStore_Pets.Characters[K].MOUNT={'x|New mount|9002'};P:Invalidate(K,false,Domain);Finish()
                  assert(I.recipes[9001][1].character==K and I.collections[9002][1].character==K)
                  assert(#I.recipes[1001]==1 and I.recipes[1001][1].character==A)''')
        v=machine();v.execute('''Modules.DataStore_Crafts.Characters[K].Professions.Alchemy.Crafts={'1|9001'};I:Invalidate(K);Finish();assert(I.recipes[9001])''')

    def test_mixed_dirty_domains_never_downgrade_required_full_character_read(self):
        for order in ('items_first','items_last'):
            with self.subTest(case=order):
                v=machine();v.globals().Order=order
                v.execute('''Modules.DataStore_Crafts.Characters[K].Professions.Alchemy.Crafts={'1|9001'}
                  if Order=='items_first'then P:Invalidate(K,false,'Inventory');P:Invalidate(K,false,'Crafts')
                  else P:Invalidate(K,false,'Crafts');P:Invalidate(K,false,'Inventory')end
                  Finish();assert(I.recipes[9001]and #I.recipes[1001]==1)''')

    def test_provider_absence_return_and_module_owner_replacement_rebuild_all_character_inputs(self):
        v=machine();v.execute('''local provider=DataStore;DataStore=nil;P:Invalidate();Finish();assert(next(I.recipes)==nil and next(I.collections)==nil and I.byItem[200]==nil)
          DataStore=provider;P:Invalidate(K,false,'Inventory');Finish();assert(#I.recipes[1001]==2 and #I.collections[2001]==2 and I:Counts(200).total==2)
          local replacement={Characters={[K]={Professions={Alchemy={Crafts={'1|9991'}}}},[A]={Professions={Alchemy={Crafts={'1|9992'}}}}}}
          Modules.DataStore_Crafts=replacement;P:Invalidate(K,false,'Inventory');Finish()
          assert(I.recipes[9991]and I.recipes[9992]and I.recipes[9991][1].character==K and I.recipes[9992][1].character==A and I.recipes[1001]==nil)''')

    def test_character_removal_prunes_recipes_collections_and_preserves_surviving_order(self):
        v=machine();v.execute('''assert(I.recipes[1001][1].character==A and I.recipes[1001][2].character==K)
          assert(P:Delete(A,false));Finish();assert(#I.recipes[1001]==1 and I.recipes[1001][1].character==K)
          assert(#I.collections[2001]==1 and I.collections[2001][1].character==K and I:Counts(100).total==3)''')

    def test_inplace_character_order_change_rebuilds_ordered_aggregate_lists(self):
        v=machine();v.execute('''local chars=P.records;chars[1],chars[2]=chars[2],chars[1]
          I:Invalidate('guilds');Finish()
          assert(I.recipes[1001][1].character==K and I.recipes[1001][2].character==A)
          assert(I.collections[2001][1].character==K and I.rows[1].character==K)''')

    def test_same_module_character_table_replacement_invalidates_reused_recipe_inputs(self):
        v=machine();v.execute('''Modules.DataStore_Crafts.Characters={[K]={Professions={Alchemy={Crafts={'1|9001'}}}},[A]={Professions={Alchemy={Crafts={'1|9002'}}}}}
          P:Invalidate(K,false,'Inventory');Finish();assert(I.recipes[9001]and I.recipes[9002]and I.recipes[9001][1].character==K and I.recipes[9002][1].character==A and I.recipes[1001]==nil)''')

    def test_bank_only_registry_refresh_reuses_unchanged_character_chunks(self):
        v=machine();v.execute('''local source=P.Source;local reads=0;P.Source=function(self,kind,...)if kind=='Crafts'or kind=='Pets'then reads=reads+1 end;return source(self,kind,...)end
          I:Invalidate();Finish();reads=0
          local own,alt,recipes,collections=I.cache[K],I.cache[A],I.recipes,I.collections
          Bank.Tabs[1].counts[1]=8;P:Invalidate('guilds',false,'Guilds');Finish()
          assert(reads==0 and I.cache[K]==own and I.cache[A]==alt and I.recipes==recipes and I.collections==collections)
          assert(I:Counts(200).total==8)''')

    def test_source_reader_adapter_replacement_forces_fresh_subindexes(self):
        v=machine();v.execute('''local source=P.Source
          P.Source=function(self,kind,c)if kind=='Crafts'and c.key==K then return {Professions={Alchemy={Crafts={'1|9001'}}}}end;return source(self,kind,c)end
          P:Invalidate(K,false,'Inventory');Finish();assert(I.recipes[9001]and I.recipes[9001][1].character==K and #I.recipes[1001]==1)''')

    def test_replaced_character_owner_refreshes_that_character_without_reusing_old_recipe_inputs(self):
        v=machine();v.execute('''local old=P:Get(A);local replacement={};for key,value in pairs(old)do replacement[key]=value end
          P:DB().characters[A]=replacement;Modules.DataStore_Crafts.Characters[A].Professions.Alchemy.Crafts={'1|9001'}
          P:Invalidate(A,false,'Inventory');Finish();assert(I.recipes[9001]and I.recipes[9001][1].character==A and #I.recipes[1001]==1 and I.recipes[1001][1].character==K)
          replacement.guid='ChangedGUID';Modules.DataStore_Crafts.Characters[A].Professions.Alchemy.Crafts={'1|9002'}
          P:Invalidate(A,false,'Inventory');Finish();assert(I.recipes[9002]and I.recipes[9002][1].character==A and I.recipes[9001]==nil)''')

    def test_counts_queries_and_old_snapshot_identity_survive_incremental_publish(self):
        v=machine();v.execute('''local rows,recipes=I.rows,I.recipes;local old=I.cache[K]
          assert(I:Counts(101).incoming==2 and I:Counts(102).expired==4)
          assert(#I:Find('',{character=K})==4 and #I:RecipeOwners(1001)==2)
          Rows[K][1].cells[4]=8;P:Invalidate(K,false,'Inventory');Finish()
          assert(I.rows~=rows and I.recipes==recipes and old.rows[1].count==3 and I.cache[K].rows[1].count==8)
          assert(I:Counts(100).total==10 and I:Counts(101).incoming==2 and I:Counts(102).expired==4)''')

    def test_error_retains_complete_snapshot_and_recovers_dirty_domain_state(self):
        v=machine();v.execute('''local rows,recipes,collections=I.rows,I.recipes,I.collections
          RowFailure=true;P:Invalidate(K,false,'Crafts');P:Invalidate(K,false,'Inventory');Finish()
          assert(I.state=='error'and I.rows==rows and I.recipes==recipes and I.collections==collections and I.dirty[K])
          RowFailure=false;Modules.DataStore_Crafts.Characters[K].Professions.Alchemy.Crafts={'1|9001'}
          P:Invalidate(K,false,'Inventory');Finish();assert(I.ready and I.recipes[9001]and #I.recipes[1001]==1)''')

    def test_direct_full_domain_survives_error_and_later_item_only_invalidation(self):
        v=machine();v.execute('''RowFailure=true;I:Invalidate(K,'Crafts');Finish();assert(I.state=='error'and not I.full)
          RowFailure=false;Modules.DataStore_Crafts.Characters[K].Professions.Alchemy.Crafts={'1|9001'}
          I:Invalidate(K,'Inventory');Finish();assert(I.recipes[9001]and #I.recipes[1001]==1)''')

    def test_new_domains_during_yielded_job_preserve_progress_and_queue_final_read(self):
        v=machine();v.execute('''P:Invalidate(K,false,'Inventory');Now=Now+1;Tick(0);local job=I.job;assert(job)
          Modules.DataStore_Crafts.Characters[K].Professions.Alchemy.Crafts={'1|9001'};P:Invalidate(K,false,'Crafts')
          assert(I.job==job and I.rerun);Finish();assert(I.ready and I.recipes[9001]and #I.recipes[1001]==1)''')

    def test_adapter_changed_during_job_is_not_marked_as_the_old_snapshot_reader(self):
        v=machine();v.execute('''P:Invalidate(K,false,'Inventory');Now=Now+1;Tick(0);local job=I.job;assert(job)
          local source=P.Source;P.Source=function(self,kind,c)if kind=='Crafts'and c.key==K then return {Professions={Alchemy={Crafts={'1|9001'}}}}end;return source(self,kind,c)end
          P:Invalidate(K,false,'Inventory');assert(I.job==job and I.rerun);Finish()
          assert(I.recipes[9001]and I.recipes[9001][1].character==K and #I.recipes[1001]==1 and I.revision==3)''')

    def test_api_error_during_bank_read_cannot_publish_partial_index(self):
        v=machine();v.execute('''local rows=I.rows;local getter=DataStore.GetGuilds
          DataStore.GetGuilds=function()error('synthetic bank API failure')end
          P:Invalidate(K,false,'Inventory');Finish();assert(I.state=='error'and I.rows==rows,'bank failure published an incomplete index')
          DataStore.GetGuilds=getter;Bank.Tabs[1].counts[1]=6;P:Invalidate(K,false,'Inventory');Finish();assert(I.ready and I:Counts(200).total==6)''')

    def test_invalid_item_rows_yield_before_completing_normalization(self):
        v=machine();v.execute('''Rows[K]={};Modules.DataStore_Crafts.Characters[K]={};Modules.DataStore_Pets.Characters[K]={};Modules.DataStore_Currencies.Characters[K]={}
          for n=1,600 do Rows[K][n]={link='invalid',cells={'Item','Self','Bag',1},source='Bag'}end
          local job=coroutine.create(function()return I:ReadCharacter(P:Get(K))end)
          assert(coroutine.resume(job));assert(coroutine.status(job)=='suspended','invalid rows bypassed cooperative checkpoint')
          local result;while coroutine.status(job)~='dead'do local ok,value=coroutine.resume(job);assert(ok);result=value or result end
          assert(#result.rows==0)''')

    def test_currency_headers_yield_even_when_no_item_row_is_emitted(self):
        v=machine();v.execute('''Rows[K]={};Modules.DataStore_Crafts.Characters[K]={};Modules.DataStore_Pets.Characters[K]={};CurrencyHeaders=true
          local data={};for n=1,600 do data[n]=n end;Modules.DataStore_Currencies.Characters[K]={Currencies=data}
          local job=coroutine.create(function()return I:ReadCharacter(P:Get(K))end)
          assert(coroutine.resume(job));assert(coroutine.status(job)=='suspended','currency headers bypassed cooperative checkpoint')
          while coroutine.status(job)~='dead'do assert(coroutine.resume(job))end''')

    def test_large_collection_read_yields_and_preserves_every_entry(self):
        v=machine();v.execute('''Rows[K]={};Modules.DataStore_Crafts.Characters[K]={};Modules.DataStore_Currencies.Characters[K]={}
          local mounts={};for n=1,600 do mounts[n]='x|Mount'..n..'|'..(8000+n)end;Modules.DataStore_Pets.Characters[K]={MOUNT=mounts}
          local job=coroutine.create(function()return I:ReadCharacter(P:Get(K))end)
          assert(coroutine.resume(job));assert(coroutine.status(job)=='suspended','collection read bypassed cooperative checkpoint')
          local result;while coroutine.status(job)~='dead'do local ok,value=coroutine.resume(job);assert(ok);result=value or result end
          assert(#result.collections==600 and result.collections[600].spell==8600)''')

    def test_large_recipe_collection_merge_yields_before_atomic_publish(self):
        v=machine();v.execute('''local read=I.ReadCharacter;local old=I.rows
          I.ReadCharacter=function(self,c)local out=read(self,c);if c.key==K then
            out.recipes={};out.collections={};for n=1,600 do out.recipes[n]={spell=9000+n,character=K};out.collections[n]={spell=10000+n,character=K}end
          end;return out end
          P:Invalidate(K,false,'Crafts');Now=Now+1;Tick(0);assert(I.job and I.rows==old);Tick(0)
          assert(I.job and I.rows==old,'large merge published without cooperative slices')
          Finish();assert(I.recipes[9600][1].character==K and I.collections[10600][1].character==K)''')

    def test_empty_bank_tabs_still_yield_before_atomic_publish(self):
        v=machine();v.execute('''local old=I.rows;Bank.Tabs={};for n=1,600 do Bank.Tabs[n]={ids={}}end
          I:Invalidate('guilds');Now=Now+1;Tick(0);assert(I.job and I.rows==old);Tick(0)
          assert(I.job and I.rows==old,'empty bank tabs bypassed cooperative checkpoint');Finish();assert(I.byItem[200]==nil and #I.rows==5)''')

    def test_elapsed_slice_budget_stops_one_resume_and_default_caps_at_two(self):
        v=machine();v.execute('''Rows[K]={};for n=1,600 do Rows[K][n]={link='invalid',cells={'Item','Self','Bag',1},source='Bag'}end
          local resume=coroutine.resume;local count=0
          coroutine.resume=function(job,...)if job==I.job then count=count+1 end;return resume(job,...)end
          local clock=0;debugprofilestop=function()clock=clock+3;return clock end
          P:Invalidate(K,false,'Inventory');Now=Now+1;Tick(0);assert(count==1 and I.job)
          debugprofilestop=function()return 0 end;Tick(0);assert(count==3 and I.job);Finish();assert(I.ready)''')

if __name__=='__main__':unittest.main(verbosity=2)
