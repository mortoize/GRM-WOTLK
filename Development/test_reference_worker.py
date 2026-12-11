"""Actual GRM reference worker: domains, deadlines, atomic publish and recovery."""
import os,unittest
from pathlib import Path
import test_personal_domains as domains

def machine():
    original=domains.source['Modules/PersonalIntegrations.lua']
    source=os.environ.get('GRM_REFERENCE_TEST_SOURCE')
    if source:domains.source['Modules/PersonalIntegrations.lua']=(Path(source)/'PersonalIntegrations.lua').read_bytes()
    try:v=domains.machine()
    finally:domains.source['Modules/PersonalIntegrations.lua']=original
    v.execute('''Records={C};QuestReads=0;Refreshes=0;Starts=0;QuestData={}
      QuestData[C.key]={History={[1]=true},Quests={}}
      function P:Refresh()Refreshes=Refreshes+1;return Records end
      function P:Source(kind,c)
        if kind~='Quests'then return {}end
        QuestReads=QuestReads+1
        if SlowRead and coroutine.running()then coroutine.yield();coroutine.yield();coroutine.yield()end
        if FailRead then error('synthetic Quest source failure')end
        return QuestData[c.key]
      end
      function P:Call(method,key,index)
        if method=='GetQuestLogInfo'then local q=QuestData[key];local id=q and q.Quests[index];if id then return 'Quest'..id,'quest:'..id end end
      end
      function P:Get(key)for _,c in ipairs(Records)do if c.key==key then return c end end end
      function P:Matches()return true end
      function P:DB()return {settings={}}end
      function GetRealmName()return 'Realm'end;function UnitFactionGroup()return 'Alliance'end
      GRM335.PersonalReference.nodes={Ore=700};I.info[700]={known=true,name='Known ore'}
      X:RebuildReferences(true)
      local rebuild=X.RebuildReferences
      function X:RebuildReferences(force)Starts=Starts+1;LastStart=Now;return rebuild(self,force)end
      function Tick(dt)Now=Now+(dt or 0);if X.frame.visible then X.frame.scripts.OnUpdate()end end
      function FinishRefs()
        for n=1,1000 do Tick(.125);if not X.frame.visible then assert(not X.job and not X.pending);return end end
        error('reference worker did not finish')
      end
      DataStore_Inventory={handlers={},RegisterMessage=function(self,event,fn)self.handlers[event]=fn end};P:WatchProviderUpdates()
      QuestReads=0;Refreshes=0;Starts=0
    ''')
    return v

class ReferenceWorkerTests(unittest.TestCase):
    def test_quiet_deadline_boundary_and_burst_coalesce_into_one_build(self):
        v=machine();v.execute('''Now=0;for n=1,100 do X:Schedule(C.key)end
          assert(Starts==0 and X.pending==.5);Tick(.499);assert(Starts==0)
          Now=.5;Tick();FinishRefs();assert(Starts==1 and QuestReads==1 and LastStart==.5)
          assert(X.quests[1][C.key]=='Completed')''')

    def test_continuous_events_start_by_first_pending_max_deadline(self):
        v=machine();v.execute('''Now=0;X:Schedule(C.key)
          for n=1,7 do Now=n*.125;X:Schedule(C.key);Tick();assert(Starts==0)end
          Now=1;X:Schedule(C.key);Tick();assert(Starts==1 and LastStart==1,'continuous events starved reference work')
          FinishRefs();assert(QuestReads==1 and X.quests[1][C.key]=='Completed')''')

    def test_new_batch_gets_its_own_deadline_while_current_job_finishes(self):
        v=machine();v.execute('''Now=0;SlowRead=true;X:Schedule(C.key);Now=.5;Tick();local job=X.job;assert(job)
          Now=.75;X:Schedule(C.key);assert(X.job==job and X.pending==1.25)
          SlowRead=false;FinishRefs();assert(Starts==2 and QuestReads==2 and not X.pendingSince)''')

    def test_cached_container_and_inventory_events_skip_quest_reads_through_index_ready(self):
        for domain in ('Containers','Inventory'):
            with self.subTest(case=domain):
                v=machine();v.globals().Domain=domain
                v.execute('''local oldCache=X.questCache[C.key];local oldReverse=X.quests
                  P:Invalidate(C.key,false,Domain);assert(I.frame.visible and not X.frame.visible,'item domain dirtied cached Quest history')
                  drain();assert(QuestReads==0 and X.questCache[C.key]==oldCache and X.quests==oldReverse)
                  assert(I.revision==2 and X.nodes.Ore==700)''')

    def test_real_inventory_provider_callback_keeps_views_notified_without_quest_work(self):
        v=machine();v.execute('''Notices={};GRM335.On('PERSONAL_UPDATED',function(...)Notices[#Notices+1]={...}end)
          DataStore_Inventory.handlers.MORTOIZE_DATASTORE_UPDATED('MORTOIZE_DATASTORE_UPDATED','Inventory')
          assert(#Notices==1 and Notices[1][2]==C.key and Notices[1][4]=='Inventory'and not X.frame.visible)
          drain();assert(QuestReads==0 and I.revision==2)''')

    def test_uncached_character_item_event_still_discovers_its_quest_history(self):
        for domain in ('Containers','Inventory'):
            with self.subTest(case=domain):
                v=machine();v.globals().Domain=domain
                v.execute('''local other={key='Default.Realm.Other',name='Other',realm='Realm',account='Default'}
                  Records={C,other};QuestData[other.key]={History={[9]=true},Quests={}}
                  P:Invalidate(other.key,false,Domain);assert(X.frame.visible);FinishRefs()
                  assert(QuestReads==1 and X.quests[1][C.key]=='Completed'and X.quests[9][other.key]=='Completed')''')

    def test_foreign_key_absent_from_owned_registry_never_becomes_a_quest_character(self):
        v=machine();v.execute('''QuestData.Foreign={History={[999]=true},Quests={}}
          P:Invalidate('Foreign',false,'Inventory');FinishRefs()
          assert(QuestReads==0 and X.questCache.Foreign==nil and X.quests[999]==nil and #Records==1)''')

    def test_full_guild_unknown_and_quest_fallbacks_remain_active(self):
        cases=[('full',None,'Inventory'),('guild','guilds','Inventory'),('unknown','Default.Realm.Self','FutureDomain'),
               ('all','Default.Realm.Self','All'),('quest','Default.Realm.Self','Quests')]
        for case,key,domain in cases:
            with self.subTest(case=case):
                v=machine();v.globals().Key=key;v.globals().Domain=domain
                v.execute('''P:Invalidate(Key,false,Domain);assert(X.frame.visible);FinishRefs();assert(Starts==1)''')
                if key!='guilds':self.assertEqual(1,v.eval('QuestReads'))

    def test_metadata_only_and_existing_unrelated_domains_keep_worker_idle(self):
        for domain in ('Containers','Inventory','Quests','Stats','Achievements','All'):
            with self.subTest(case=domain):
                v=machine();v.globals().Domain=domain
                v.execute('''P:Invalidate(C.key,true,Domain);assert(not X.frame.visible and Starts==0)''')
        for domain in ('Stats','Achievements'):
            v=machine();v.globals().Domain=domain;v.execute('''P:Invalidate(C.key,false,Domain);assert(not X.frame.visible and QuestReads==0)''')

    def test_skipped_item_domain_does_not_move_a_pending_quest_deadline(self):
        v=machine();v.execute('''Now=0;X:Schedule(C.key);local due=X.pending
          for n=1,4 do Now=n*.0625;P:Invalidate(C.key,false,'Inventory')end
          assert(X.pending==due and due==.5);Now=.5;Tick();FinishRefs();assert(Starts==1 and QuestReads==1)''')

    def test_index_ready_refreshes_node_names_without_copying_quest_tables(self):
        v=machine();v.execute('''local cache,reverse=X.questCache,X.quests;I.info[700].name='Updated ore'
          GRM335.Emit('PERSONAL_INDEX_READY',2);FinishRefs()
          assert(QuestReads==0 and X.questCache==cache and X.quests==reverse)
          assert(X.nodes['Updated ore']==700 and X.nodes['Known ore']==nil and X.nodes.Ore==700)''')

    def test_unchanged_quest_history_reuses_chunks_and_reverse_rows_without_snapshot_copy(self):
        v=machine();v.execute('''local cache,reverse,row=X.questCache,X.quests,X.quests[1]
          local original=pairs;CopiedRows=0
          function pairs(t)local it,s,k=original(t);if t~=reverse then return it,s,k end
            return function(state,key)local id,value=it(state,key);if id~=nil then CopiedRows=CopiedRows+1 end;return id,value end,s,k end
          X:Schedule(C.key);FinishRefs()
          assert(QuestReads==1 and CopiedRows==0 and X.questCache==cache and X.quests==reverse and X.quests[1]==row)''')

    def test_native_quest_events_update_active_history_without_item_index_rebuild(self):
        for event in ('QUEST_LOG_UPDATE','QUEST_QUERY_COMPLETE'):
            with self.subTest(case=event):
                v=machine();v.globals().Event=event
                v.execute('''QuestData[C.key]={History={[6]=true},Quests={6}}
                  X.frame.scripts.OnEvent(X.frame,Event);assert(X.frame.visible and not I.frame.visible)
                  FinishRefs();assert(X.quests[1]==nil and X.quests[6][C.key]=='Active'and I.revision==1)''')

    def test_yielded_build_keeps_complete_published_nodes_and_quests_until_commit(self):
        v=machine();v.execute('''local oldNodes,oldCache,oldReverse=X.nodes,X.questCache,X.quests
          function QuestLines(id)local tip={lines={},NumLines=function()return 0 end,Show=function()end}
            function tip:AddLine(text)self.lines[#self.lines+1]=text end;X:QuestTooltip(tip,'quest:'..id);return table.concat(tip.lines,'|')end
          QuestData[C.key]={History={[2]=true},Quests={3}};I.info[700].name='Updated ore';SlowRead=true
          X:Schedule(C.key);Now=Now+1;Tick();assert(X.job)
          assert(X.nodes==oldNodes and X.questCache==oldCache and X.quests==oldReverse,'yield exposed partial reference tables')
          assert(oldReverse[1]and oldReverse[1][C.key]=='Completed'and oldReverse[2]==nil and oldNodes['Known ore']==700)
          assert(QuestLines(1)=='|cff76b8e7GRM|r · Quest on own characters|Self: Completed')
          SlowRead=false;FinishRefs()
          assert(X.quests[1]==nil and X.quests[2][C.key]=='Completed'and X.quests[3][C.key]=='Active')
          assert(X.nodes['Updated ore']==700 and oldReverse[1]and oldReverse[1][C.key]=='Completed'and oldCache[C.key][1]=='Completed')''')
        self.assertEqual('',v.eval('QuestLines(1)'))
        self.assertEqual('|cff76b8e7GRM|r · Quest on own characters|Self: Active',v.eval('QuestLines(3)'))

    def test_dirty_chunk_rebuild_preserves_shared_quest_associations_and_unchanged_chunks(self):
        v=machine();v.execute('''local other={key='Default.Realm.Other',name='Other'};Records={C,other}
          QuestData[other.key]={History={[1]=true,[4]=true},Quests={}};X:RebuildReferences(true)
          local oldOther=X.questCache[other.key];local oldShared=X.quests[1];QuestReads=0
          QuestData[C.key]={History={[2]=true,[3]=true},Quests={3}};X:Schedule(C.key);FinishRefs()
          assert(QuestReads==1 and X.questCache[other.key]==oldOther)
          assert(X.quests[1][C.key]==nil and X.quests[1][other.key]=='Completed'and X.quests[4][other.key]=='Completed')
          assert(X.quests[2][C.key]=='Completed'and X.quests[3][C.key]=='Active')
          assert(oldShared[C.key]=='Completed'and oldShared[other.key]=='Completed','published old row was mutated')''')

    def test_removed_character_is_pruned_without_reloading_other_character_history(self):
        v=machine();v.execute('''local other={key='Default.Realm.Other',name='Other'};Records={C,other}
          QuestData[other.key]={History={[1]=true,[4]=true},Quests={}};X:RebuildReferences(true);QuestReads=0
          Records={other};P:Invalidate('guilds',false,'Membership');FinishRefs()
          assert(QuestReads==0 and X.questCache[C.key]==nil and X.quests[1][C.key]==nil)
          assert(X.quests[1][other.key]=='Completed'and X.quests[4][other.key]=='Completed')''')

    def test_events_during_job_preserve_progress_and_queue_one_final_dirty_batch(self):
        v=machine();v.execute('''SlowRead=true;X:Schedule(C.key);Now=Now+1;Tick();local job=X.job;assert(job)
          QuestData[C.key]={History={[7]=true},Quests={}}
          for n=1,50 do X:Schedule(C.key)end;assert(X.job==job and X.dirty[C.key])
          SlowRead=false;FinishRefs();assert(Starts==2 and QuestReads==2 and X.quests[7][C.key]=='Completed'and X.quests[1]==nil)''')

    def test_source_error_retains_snapshot_and_dirty_state_for_next_event_recovery(self):
        v=machine();v.execute('''local nodes,cache,quests=X.nodes,X.questCache,X.quests;FailRead=true
          X:Schedule(C.key);FinishRefs();assert(X.lastError:find('synthetic Quest source failure',1,true))
          assert(X.nodes==nodes and X.questCache==cache and X.quests==quests and quests[1][C.key]=='Completed','error damaged published snapshot')
          assert(X.dirty[C.key],'failed batch lost dirty character');local starts=Starts;Tick(10);assert(Starts==starts)
          FailRead=false;QuestData[C.key]={History={[8]=true},Quests={}};X:Schedule();FinishRefs()
          assert(X.quests[1]==nil and X.quests[8][C.key]=='Completed'and not next(X.dirty))''')

    def test_failed_full_refresh_preserves_full_recovery(self):
        v=machine();v.execute('''FailRead=true;X:Schedule(nil,true);FinishRefs();assert(X.full,'failed full refresh lost scope')
          FailRead=false;QuestData[C.key]={History={[8]=true},Quests={}};X:Schedule();FinishRefs()
          assert(X.quests[8][C.key]=='Completed'and X.quests[1]==nil and not X.full)''')

    def test_failed_job_merges_new_dirty_characters_and_recovers_on_pending_batch(self):
        v=machine();v.execute('''local old=X.quests;SlowRead=true;FailRead=true;X:Schedule(C.key);Now=Now+1;Tick();assert(X.job)
          local other={key='Default.Realm.Other',name='Other'};Records={C,other};QuestData[other.key]={History={[9]=true},Quests={}}
          X:Schedule(other.key);Tick();assert(not X.job and X.pending and X.dirty[C.key]and X.dirty[other.key]and X.quests==old)
          SlowRead=false;FailRead=false;FinishRefs();assert(X.quests[1][C.key]=='Completed'and X.quests[9][other.key]=='Completed')
          assert(Starts==2 and not next(X.dirty))''')

    def test_elapsed_slice_budget_stops_after_one_resume_and_default_caps_at_two(self):
        v=machine();v.execute('''local resume=coroutine.resume;ResumeCalls=0
          coroutine.resume=function(job,...)if job==X.job then ResumeCalls=ResumeCalls+1 end;return resume(job,...)end
          local timer=0;debugprofilestop=function()timer=timer+3;return timer end
          SlowRead=true;X:Schedule(C.key);Now=Now+1;Tick();assert(ResumeCalls==1 and X.job)
          debugprofilestop=function()return 0 end;Tick();assert(ResumeCalls==3 and X.job)
          SlowRead=false;FinishRefs();assert(X.quests[1][C.key]=='Completed')''')

    def test_missing_quest_provider_and_empty_history_recover_without_fabricated_rows(self):
        v=machine();v.execute('''QuestData[C.key]=nil;X:Schedule(C.key);FinishRefs()
          assert(next(X.quests)==nil and next(X.questCache[C.key])==nil)
          QuestData[C.key]={History={[4]=false},Quests={}};X:Schedule(C.key);FinishRefs();assert(next(X.quests)==nil)
          QuestData[C.key]={History={[5]=true},Quests={5}};X:Schedule(C.key);FinishRefs();assert(X.quests[5][C.key]=='Active')''')

    def test_large_history_yields_with_bounded_resumes_and_publishes_all_entries(self):
        v=machine();v.execute('''local history={};for id=10,1033 do history[id]=true end;QuestData[C.key]={History=history,Quests={20}}
          local old=X.quests;X:Schedule(C.key);Now=Now+1;Tick();assert(X.job and X.quests==old)
          FinishRefs();local n=0;for id,chars in pairs(X.quests)do n=n+1;assert(chars[C.key]==(id==20 and 'Active'or'Completed'))end
          assert(n==1024 and X.quests[1]==nil)''')

if __name__=='__main__':unittest.main(verbosity=2)
