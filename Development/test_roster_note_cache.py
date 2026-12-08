"""Fresh native guild snapshots with reusable, isolated note interpretation."""
from pathlib import Path
import os,unittest,zipfile
from lupa.lua51 import LuaRuntime

ROOT=Path(__file__).resolve().parents[1]

def game():
    v=LuaRuntime(unpack_returned_tuples=True)
    v.execute('''Now=100;Reads=0;PermissionReads=0;Audits=0;Events={};ParseCalls=0
      function GetTime()return Now end;function time()return 1800000000+Now end
      function UnitName()return 'Main'end;function GetRealmName()return Realm or 'Icecrown'end
      function CreateFrame()local f={};function f:Hide()end;function f:Show()end
       function f:SetScript(k,fn)self[k]=fn end;return f end
      Rows={{name='Main',officer='',public='',online=true},{name='Second',officer='Main',public='',online=true},
       {name='Peer',officer='',public='alt: Main',online=true},{name='Lost',officer='alt: Future',public='',online=false}}
      Guild={key='guild',realm='Icecrown',roster={}};CurrentGuild=Guild
      GRM335={Enabled=true,Modules={},State={realm='Icecrown'},Profile={ParseGearScoreFromNote=function()return 0 end}}
      function GRM335.Emit(e,...)Events[#Events+1]={event=e,...}end
      GRM335.Permissions={Can=function()return false end,Refresh=function(rows)
       PermissionReads=PermissionReads+1;PermissionSnapshot=rows end}
      GRM335.Store={GetGuild=function()return CurrentGuild end,RefreshGuildContext=function()return CurrentGuild end,
       GetSettings=function()return {}end,BeginBatch=function()end,EndBatch=function()end,
       EnsureBootstrapCharacter=function()end,FindRecentNoteAudit=function()end,
       RecordNoteChange=function()Audits=Audits+1 end,AddLocalAudit=function()Audits=Audits+1 end}
      function GetNumGuildMembers()return #Rows end
      function GetGuildRosterInfo(i)
       Reads=Reads+1;if NativeError then error(NativeError,0)end
       if i==Missing then return end;local r=Rows[i];if not r then return end
       return r.name,'Member',2,80,'Mage',r.zone or 'Dalaran',r.public,r.officer,r.online,'','MAGE'
      end
    ''')
    archive=os.environ.get('GRM_NOTE_TEST_ARCHIVE')
    for rel in ['Util.lua','Modules/OfficerNote.lua','Roster.lua']:
        if archive:
            with zipfile.ZipFile(archive)as z:raw=z.read('ElvUI_GRM/'+rel)
        else:raw=(ROOT/'Source/ElvUI_GRM'/rel).read_bytes()
        v.execute(raw.decode('utf-8-sig'),name='@Interface/AddOns/ElvUI_GRM/'+rel)
    v.execute('''G=GRM335;R=G.Roster;K=G.Util.CharacterKey
      for i=1,40 do local name,fn=debug.getupvalue(R.Scan,i);if not name then break end
       if name=='parseAltSuggestion'then debug.setupvalue(R.Scan,i,function(...)
        ParseCalls=ParseCalls+1;return fn(...)end);break end end
      function scan()Now=Now+1;local ok,e=R.Scan('test');assert(ok,e)end
    ''')
    return v

class RosterNoteCacheTests(unittest.TestCase):
    def test_unchanged_notes_skip_parsing_while_native_fields_and_permissions_refresh(self):
        v=game();v.execute('''scan();assert(ParseCalls==4 and Reads==4 and PermissionReads==1)
          Rows[1].zone='Icecrown';Rows[1].online=false;scan()
          assert(ParseCalls==4 and Reads==8 and PermissionReads==2)
          local r=Guild.roster[K('Main','Icecrown')]
          assert(r.zone=='Icecrown' and r.online==false and PermissionSnapshot[r.key]==r)
          assert(R.GetNoteSuggestion('Second').mainKey==K('Main','Icecrown'))''')

    def test_note_changes_invalidate_one_row_and_returned_suggestions_are_isolated(self):
        v=game();v.execute('''scan();local old=R.GetNoteSuggestion('Second');old.mainName='poison';old.autoApply=false
          scan();assert(ParseCalls==4 and R.GetNoteSuggestion('Second').mainName=='Main')
          local reused=R.GetNoteSuggestion('Second');reused.mainName='poison';reused.autoApply=false
          scan();assert(ParseCalls==4 and R.GetNoteSuggestion('Second').mainName=='Main' and R.GetNoteSuggestion('Second').autoApply)
          Rows[2].officer='Peer';scan();assert(ParseCalls==5 and R.GetNoteSuggestion('Second').mainName=='Peer')
          Rows[2].public='alt: Main';scan();local s=R.GetNoteSuggestion('Second')
          assert(ParseCalls==6 and s.conflict.mainName=='Main' and s.autoApply==false)
          scan();s=R.GetNoteSuggestion('Second');s.conflict.mainName='poison';scan();assert(ParseCalls==6 and R.GetNoteSuggestion('Second').conflict.mainName=='Main')
          Rows[2].officer='';Rows[2].public='';scan();assert(ParseCalls==7 and R.GetNoteSuggestion('Second')==nil and Audits>0)
          scan();assert(ParseCalls==7)''')

    def test_name_membership_and_bank_changes_recompute_resolved_and_negative_results(self):
        v=game();v.execute('''scan();assert(not R.GetNoteSuggestion('Lost').resolved)
          table.insert(Rows,{name='Future',officer='',public='',online=true});scan()
          assert(ParseCalls==9 and R.GetNoteSuggestion('Lost').mainKey==K('Future','Icecrown'))
          Rows[1].officer='N: 1 B: 2 G';scan();assert(ParseCalls==14 and R.GetNoteSuggestion('Second')==nil)
          Rows[1].officer='N: 1 B: 2';scan();assert(ParseCalls==19 and R.GetNoteSuggestion('Second').mainName=='Main')
          table.remove(Rows,5);scan();assert(ParseCalls==23 and not R.GetNoteSuggestion('Lost').resolved)
          scan();assert(ParseCalls==23)''')

    def test_partial_and_failed_reads_do_not_commit_interpretation_or_hide_error_identity(self):
        v=game();v.execute('''scan();Rows[2].officer='Peer';Missing=3
          local ok=R.Scan('partial');assert(not ok and ParseCalls==4 and R.GetNoteSuggestion('Second').mainName=='Main')
          Missing=nil;local marker={};NativeError=marker;local success,e=pcall(R.Scan,'error')
          assert(not success and e==marker and ParseCalls==4)
          NativeError=nil;scan();assert(ParseCalls==5 and R.GetNoteSuggestion('Second').mainName=='Peer')
          scan();assert(ParseCalls==5 and PermissionReads==3)''')

    def test_new_guild_and_leave_rejoin_do_not_reuse_previous_context(self):
        v=game();v.execute('''scan();local first=Guild
          Realm='OtherRealm';Guild={key='new',realm=Realm,roster={}};CurrentGuild=Guild;G.State.realm=Realm
          scan();assert(ParseCalls==8 and R.GetNoteSuggestion('Second').mainKey==K('Main',Realm))
          CurrentGuild=nil;local ok=R.Scan('leave');assert(not ok)
          CurrentGuild=Guild;scan();assert(ParseCalls==12)
          CurrentGuild=first;Guild=first;Realm='Icecrown';G.State.realm=Realm;scan()
          assert(ParseCalls==16 and R.GetNoteSuggestion('Second').mainKey==K('Main',Realm))''')

    def test_external_removal_and_display_name_change_invalidate_known_context(self):
        v=game();v.execute('''Guild.roster[K('Visitor','Icecrown')]={name='Visitor',status='external'}
          Rows[4].officer='alt: Visitor';scan();assert(R.GetNoteSuggestion('Lost').resolved)
          Guild.roster[K('Visitor','Icecrown')]=nil;scan()
          assert(ParseCalls==8 and not R.GetNoteSuggestion('Lost').resolved)
          Rows[1].name='MAIN';scan();assert(ParseCalls==12 and R.GetNoteSuggestion('Second').mainName=='MAIN')
          scan();assert(ParseCalls==12)''')

if __name__=='__main__':unittest.main()
