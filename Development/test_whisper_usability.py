"""User-visible GRM help and native rights decisions, with real request owner."""
import unittest
from test_whisper_catalog import runtime

def joined(v):return '\n'.join(row.text for row in v.globals().Sent.values())
def help_lines(v,query):
    result=v.eval("W:BuildHelp(...,W:Context('Hunter','huHU'))",query)
    return list((result[0]if isinstance(result,tuple)else result).values())

class WhisperUsabilityTests(unittest.TestCase):
    def test_officer_note_only_receiver_accepts_native_profile_request(self):
        for officer in (True,1):
            with self.subTest(officer=officer):
                v=runtime();v.globals().OfficerRight=officer
                v.execute("function CanEditPublicNote()return nil end;function CanEditOfficerNote()return OfficerRight end;Event('CHAT_MSG_WHISPER','?grm profile MM, 5800','Hunter');Drain()")
                self.assertTrue(v.eval("GRM335.Permissions.Can('ApproveRequests')"))
                self.assertEqual('ready',v.eval('(W.providers.grm.status())'))
                self.assertEqual(1,v.eval('Count(GRM335.Store.GetGuild().requestsV2)'))
                request=v.eval('next(GRM335.Store.GetGuild().requestsV2)')[1].v
                self.assertEqual(('profile','pending','MM, 5.8k'),(request.kind,request.status,request.argument))
                self.assertEqual(0,v.eval('NoteWrites'))

    def test_empty_grm_commands_explain_usage_before_action_permissions(self):
        for command,expected in [('?grm','Main/alt'),('?grm profile','?grm profile'),('?profile','?grm profile'),('?grm main','?grm main')]:
            with self.subTest(command=command):
                v=runtime();v.execute('NativeEditor=false');v.globals().command=command
                v.execute("Event('CHAT_MSG_WHISPER',command,'Hunter');Drain()")
                text=joined(v)
                self.assertIn(expected,text)
                self.assertNotIn('Keresd a note-',text)
                self.assertEqual(0,v.eval('Count(GRM335.Store.GetGuild().requestsV2)'))
                self.assertEqual(0,v.eval('NoteWrites'))

    def test_sender_policy_denial_does_not_accuse_receiver_of_note_rights(self):
        v=runtime();v.execute("GRM335.Permissions.Policy().allowExternalRequests=false;Event('CHAT_MSG_WHISPER','?grm profile (Eng, JC)','Outsider');Drain()")
        self.assertTrue(v.eval("GRM335.Permissions.Can('ApproveRequests')"))
        self.assertIn('guildtag',joined(v))
        self.assertNotIn('note-írási joggal',joined(v))
        self.assertEqual(0,v.eval('Count(GRM335.Store.GetGuild().requestsV2)'))
        self.assertEqual(0,v.eval('NoteWrites'))

    def test_stale_native_sender_index_waits_and_recovers_without_external_classification(self):
        v=runtime();v.execute("GRM335.Permissions.Policy().allowExternalRequests=false;GuildNames[2]='Main';GuildNames[3]='Hunter';Event('CHAT_MSG_WHISPER','?grm profile (Eng, JC)','Hunter');Drain()")
        self.assertIn('guildnévsor',joined(v))
        self.assertIn('frissítésre várok',joined(v))
        self.assertNotIn('guilden kívüli kérés',joined(v))
        self.assertNotIn('note-írási joggal',joined(v))
        self.assertNotIn('Külső karakterektől',joined(v))
        self.assertEqual(0,v.eval('Count(GRM335.Store.GetGuild().requestsV2)'))
        v.execute("local g=GRM335.Store.GetGuild();g.roster['icecrown:hunter'].rosterIndex=3;g.roster['icecrown:main'].rosterIndex=2;GRM335.Permissions.Refresh(g.roster,{[0]='Guild Master',[1]='Officer',[2]='Member'});Advance(6);Event('CHAT_MSG_WHISPER','?grm profile (Eng, JC)','Hunter');Drain()")
        self.assertEqual(1,v.eval('Count(GRM335.Store.GetGuild().requestsV2)'))
        self.assertFalse(v.eval('(select(2,next(GRM335.Store.GetGuild().requestsV2))).v.external'))
        self.assertEqual(0,v.eval('NoteWrites'))

    def test_real_receiver_rights_denial_has_local_diagnostic_values(self):
        v=runtime();v.execute("NativeEditor=false;Event('CHAT_MSG_WHISPER','?grm profile MM, 5800','Hunter');Drain()")
        self.assertIn('kliens',joined(v))
        self.assertIn('/mwh',joined(v))
        self.assertEqual(0,v.eval('Count(GRM335.Store.GetGuild().requestsV2)'))
        diagnostic=v.eval('W:Diagnostics()')
        self.assertIn('Officer Note-írás: nem',diagnostic)
        self.assertIn('Guild Note-írás: nem',diagnostic)
        v.execute('NativeEditor=true')
        self.assertIn('Officer Note-írás: igen',v.eval('W:Diagnostics()'))

    def test_warrior_spec_first_page_contains_every_choice_and_an_action_example(self):
        v=runtime();v.execute("GRM335.Store.GetGuild().roster['icecrown:hunter'].classFile='WARRIOR'")
        lines=help_lines(v,'grm spec');text='\n'.join(lines)
        for value in ('Arms','Fury','Prot','Protection','?grm profile'):
            self.assertIn(value,text)
        self.assertLessEqual(len(lines),16)
        self.assertIn('GRM - Warrior',lines[0])
        self.assertNotIn('Tovább:',text)
        self.assertTrue(all(len(line.encode('utf-8'))<=240 for line in lines))

    def test_all_professions_are_visible_on_first_help_page_with_a_copyable_example(self):
        v=runtime();lines=help_lines(v,'grm prof');text='\n'.join(lines)
        for value in ('Alchemy','Blacksmithing','Enchanting','Engineering','Herbalism','Inscription','Jewelcrafting','Leatherworking','Mining','Skinning','Tailoring','?grm prof Eng JC'):
            self.assertIn(value,text)
        self.assertLessEqual(len(lines),16)
        self.assertEqual('GRM - Szakmák',lines[0])
        self.assertNotIn('Tovább:',text)
        self.assertEqual(0,v.eval('Count(GRM335.Store.GetGuild().requestsV2)'))

    def test_profile_example_matches_senders_class_instead_of_default_paladin(self):
        v=runtime();v.execute("GRM335.Store.GetGuild().roster['icecrown:hunter'].classFile='WARRIOR'")
        text='\n'.join(help_lines(v,'grm profile'))
        self.assertIn('Warrior',text)
        self.assertNotIn('Ret/Holy',text)
        self.assertIn('clear',text)
        self.assertIn('officer hagyja jóvá',text)
        self.assertIn('?grm profile',text)

if __name__=='__main__':unittest.main(verbosity=2)
