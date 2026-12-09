"""GRM request input and read-only help, from actual source/installer bytes."""
import os
from pathlib import Path
import unittest
import zipfile
from lupa.lua51 import LuaRuntime
ROOT=Path(__file__).resolve().parents[1]
def source(name):
    archive=os.environ.get('WHISPER_TEST_ARCHIVE')
    if archive:
        with zipfile.ZipFile(archive)as z:return z.read('ElvUI_GRM/'+name).decode('utf-8-sig')
    return (ROOT/'Source/ElvUI_GRM'/name).read_text('utf-8-sig')
def runtime():
    v = LuaRuntime(unpack_returned_tuples=True)
    v.execute((ROOT / 'Development' / 'IntegrationFixtures/integration_whisper335.lua').read_text('utf-8'))
    v.execute((ROOT / 'Development' / 'IntegrationFixtures/integration_libstub.lua').read_text('utf-8'))
    v.execute('''
    GRM335=nil;ElvUI={{}};Me='Officer';GuildNames={'Officer','Hunter','Main'}
    NativeEditor=true;NoteWrites=0
    function GuildRosterSetPublicNote()NoteWrites=NoteWrites+1 end
    function GuildRosterSetOfficerNote()NoteWrites=NoteWrites+1 end
    local create=CreateFrame
    function CreateFrame(...)local f=create(...);f.Hide=function()end;f.Show=function()end;return f end
    function CanEditPublicNote()return NativeEditor end
    function CanEditOfficerNote()return NativeEditor end
    function GetGuildInfo()return 'Integration Guild','Officer',1 end
    function UnitGUID()return '0x0000000000000001'end
    function GetNumTalentGroups()return 2 end
    function GetActiveTalentGroup()return 1 end
    function GetGuildRosterInfo(i)
      local n=GuildNames[i];if n then return n,i==1 and 'Officer'or'Member',i==1 and 1 or 2,80,i==2 and 'Hunter'or'Paladin','Dalaran','','',true,'',i==2 and 'HUNTER'or'PALADIN'end
    end
    GRM335DB={schema=1,nodeId='INTEGRATION',clock=0,settings={guildWritesEnabled=false},guilds={}}
    ''')
    for name in ('Bootstrap.lua', 'Util.lua', 'Json.lua', 'Store.lua', 'Roster.lua',
                 'Modules/SpecModel.lua', 'Profile.lua', 'Modules/ProfileScores.lua',
                 'Modules/Permissions.lua', 'Modules/DataView.lua', 'Modules/Requests.lua'):
        v.execute(source(name))
    v.execute('''
    GRM335.Store.Initialize()
    local g=GRM335.Store.GetGuild()
    for i,n in ipairs(GuildNames)do
      local key='icecrown:'..n:lower()
      g.roster[key]={key=key,name=n,fullName=n,realm='Icecrown',level=80,classFile=i==2 and'HUNTER'or'PALADIN',status='member',rosterIndex=i,rankIndex=i==1 and 1 or 2,rankName=i==1 and'Officer'or'Member',online=true,publicNote='',officerNote=''}
    end
    GRM335.Permissions.Refresh(g.roster,{[0]='Guild Master',[1]='Officer',[2]='Member'})
    ''')
    v.execute(source('Libs/LibMortoizeWhisper-1.0/LibMortoizeWhisper-1.0.lua'))
    v.execute(source('WhisperProvider.lua'))
    v.execute("W=LibStub('LibMortoizeWhisper-1.0');W.settings.language='huHU';W.ready=true")
    return v
class WhisperCatalogTests(unittest.TestCase):
    def test_public_help_survives_pending_roster_and_external_request_denial(self):
        v=runtime();v.execute("GRM335.Permissions.Policy().allowExternalRequests=false;GRM335.Permissions.ready=false")
        for query,expected in [('grm','?help grm prof'),('grm prof','Engineering'),('grm spec druid','Feral Bear')]:
            with self.subTest(query=query):
                self.assertIn(expected,v.eval("table.concat(W:BuildHelp(...,W:Context('Outsider','huHU'),true),'\\n')",query))
        v.execute("Event('CHAT_MSG_WHISPER','?grm profile MM, 5800','Outsider');Drain()")
        self.assertEqual(0,v.eval('Count(GRM335.Store.GetGuild().requestsV2)'))
        self.assertEqual(0,v.eval('NoteWrites'))
        v.execute("GRM335.Permissions.ready=true;Advance(6);Event('CHAT_MSG_WHISPER','?grm profile MM, 5800','Outsider');Drain()")
        self.assertEqual(0,v.eval('Count(GRM335.Store.GetGuild().requestsV2)'))
        self.assertEqual(0,v.eval('NoteWrites'))

    def test_qualified_main_profile_and_alias_reach_only_native_request_owner(self):
        for command,kind,argument in [('?grm main Main','main','Main'),('?grm profile MM, 5800','profile','MM, 5.8k'),('?profile MM, 5800','profile','MM, 5.8k')]:
            with self.subTest(command=command):
                v=runtime();v.globals().command=command
                v.execute("Event('CHAT_MSG_WHISPER',command,'Hunter');Drain()")
                self.assertEqual(1,v.eval('Count(GRM335.Store.GetGuild().requestsV2)'))
                self.assertEqual(0,v.eval('NoteWrites'))
                request=v.eval('next(GRM335.Store.GetGuild().requestsV2)')[1].v
                self.assertEqual('pending',request.status)
                self.assertEqual(kind,request.kind)
                self.assertEqual(argument,request.argument)

    def test_all_gs_inputs_round_trip_without_precision_loss(self):
        v=runtime();v.execute("for gs=1000,9999 do local p,text=GRM335.Requests.ParseProfile('MM, '..gs,'icecrown:hunter');assert(p,text);local q,error=GRM335.Requests.ParseProfile(text,'icecrown:hunter');assert(q,error);assert(q.gs1==gs,text)end")
        for value in (0,999,10000):
            with self.subTest(case='invalid_gs_'+str(value)):
                self.assertIsNone(v.globals().GRM335.Requests.ParseProfile('MM, '+str(value),'icecrown:hunter')[0])
    def test_high_gs_public_note_format_stays_in_supported_range(self):
        v=runtime();v.execute("for gs=9950,9999 do local text=GRM335.Profile.FormatGearScore(gs);assert(GRM335.Profile.ParseGearScoreInput(text)==gs,text)end")
        self.assertEqual('9.9k',v.eval('GRM335.Profile.FormatGearScore(9949)'));self.assertEqual('9950',v.eval('GRM335.Profile.FormatGearScore(9950)'));self.assertEqual('9999',v.eval('GRM335.Profile.FormatGearScore(9999)'))
    def test_canonical_catalogues_contain_all_ten_classes_and_eleven_professions(self):
        expected={'DEATHKNIGHT':['BDK','FDK','UDK'],'DRUID':['Boomy','Feral','Resto','Cat','Bear'],'HUNTER':['BM','MM','SV'],'MAGE':['Arc','Fire','Frost'],'PALADIN':['Holy','Prot','Ret'],'PRIEST':['Disc','Holy','SH'],'ROGUE':['Assa','Combat','Sub'],'SHAMAN':['Ele','Enha','Resto'],'WARLOCK':['Affli','Demo','Destro'],'WARRIOR':['Arms','Fury','Prot']}
        v=runtime();self.assertEqual(list(expected),list(v.globals().GRM335.SpecModel.ClassOrder.values()))
        for class_name,tokens in expected.items():
            with self.subTest(case=class_name):self.assertEqual(tokens,[x.value for x in v.globals().GRM335.SpecModel.Describe(class_name).values()])
        self.assertEqual(['Alchemy','Blacksmithing','Enchanting','Engineering','Herbalism','Inscription','Jewelcrafting','Leatherworking','Mining','Skinning','Tailoring'],[x.value for x in v.globals().GRM335.Profile.GetProfessionChoices().values() if x.value])
    def test_catalogue_specs_and_professions_are_accepted_with_and_without_class(self):
        v=runtime();v.execute("for _,class in ipairs(GRM335.SpecModel.ClassOrder)do for _,row in ipairs(GRM335.SpecModel.Describe(class))do local p,text=GRM335.Requests.ParseProfile(row.value,nil,class);assert(p,text);assert(p.spec1==row.value);p,text=GRM335.Requests.ParseProfile(row.value);assert(p,text);for _,alias in ipairs(row.aliases)do p,text=GRM335.Requests.ParseProfile(alias,nil,class);assert(p,text);assert(p.spec1==row.value)end end end;for _,p in ipairs(GRM335.Profile.GetProfessionChoices())do if p.value~=''then local r,error=GRM335.Requests.ParseProfile('('..GRM335.Profile.GetProfessionAbbreviation(p.value)..')');assert(r,error);assert(r.profession1==p.value)end end")
        self.assertEqual('Engineering',v.globals().GRM335.Requests.ParseProfile('(Engi)')[0].profession1)
    def test_help_topics_and_class_argument_are_read_only(self):
        v=runtime();text=v.eval("W:Catalogue('grm','huHU')")
        for word in ('Build 1','1000-9999','Engineering','Marksmanship','clear','jóváhagyás'):self.assertIn(word,text)
        self.assertIn('Feral Cat',v.eval("table.concat(W:BuildHelp('grm spec druid',W:Context('Hunter','huHU'),true),' ')"))
        self.assertEqual(0,v.eval('Count(GRM335.Store.GetGuild().requestsV2)'));self.assertEqual(0,v.eval('NoteWrites'));self.assertEqual(0,len(v.globals().Sent))
    def test_hidden_and_restricted_help_preserve_request_permissions(self):
        v=runtime();v.execute("NativeEditor=false;Event('CHAT_MSG_WHISPER','?help grm profile','Hunter');Drain()")
        self.assertIn('korlátozott',v.eval("W:Preview('','huHU')"));self.assertIn('clear',v.eval("W:Catalogue('grm','huHU')"))
        v.execute("Event('CHAT_MSG_WHISPER','?grm profile MM, 5800','Hunter');Drain()")
        self.assertEqual(0,v.eval('Count(GRM335.Store.GetGuild().requestsV2)'));self.assertEqual(0,v.eval('NoteWrites'))
    def test_profile_limits_class_validation_and_partial_components(self):
        v=runtime()
        for index,value in enumerate(('Ret, 5800','MM, 5800 (Eng, Eng)','MM/MM/MM','MM, 6,2k','MM, 5800 trailing','MM, 5800 (Unknown)')):
            with self.subTest(case='invalid_profile_'+str(index)):
                self.assertIsNone(v.globals().GRM335.Requests.ParseProfile(value,'icecrown:hunter')[0])
        cases=[('spec_score','MM, 5800',('MM',None,5800,None,None,None,None)),('dual_build','MM/MM, 5800/4321',('MM','MM',5800,4321,None,None,None)),('professions','(Eng, JC)',(None,None,None,None,'Engineering','Jewelcrafting',None)),('spec_only','MM',('MM',None,None,None,None,None,None)),('clear','clear',(None,None,None,None,None,None,True))]
        for label,value,expected in cases:
            with self.subTest(case=label):
                result,error=v.globals().GRM335.Requests.ParseProfile(value,'icecrown:hunter')
                self.assertIsNotNone(result,error)
                self.assertEqual(expected,(result.spec1,result.spec2,result.gs1,result.gs2,result.profession1,result.profession2,result.clear))
    def test_help_pages_remain_utf8_bounded_and_keep_the_class_and_language(self):
        v=runtime()
        for query in ('grm profile','grm spec druid','grm spec all','grm prof','grm examples','grm requests'):
            with self.subTest(case=query.replace(' ','_')):
                v.globals().query=query
                v.execute("local page=1;local seen=0;while true do local lines=W:BuildHelp(query..' '..page..' huHU',W:Context('Hunter','huHU'));assert(#lines<=3);local more=false;for _,line in ipairs(lines)do assert(#('[Mortoize] '..line)<=255);if line:find('Tovább:',1,true)then assert(line:find(query..' '..(page+1)..' huHU',1,true));more=true else seen=seen+1 end end;if not more then break end;page=page+1;assert(page<=16)end;assert(seen>=3)")
        self.assertEqual(0,v.eval('Count(GRM335.Store.GetGuild().requestsV2)'));self.assertEqual(0,v.eval('NoteWrites'))
    def test_external_aliases_are_revalidated_against_verified_class(self):
        v=runtime();self.assertIsNotNone(v.globals().GRM335.Requests.ParseProfile('BDK')[0])
        self.assertIsNone(v.globals().GRM335.Requests.ParseProfile('BDK',None,'HUNTER')[0])
        self.assertEqual('BDK',v.globals().GRM335.Requests.ParseProfile('Blood',None,'DEATHKNIGHT')[0].spec1)
if __name__=='__main__':unittest.main(verbosity=2)
