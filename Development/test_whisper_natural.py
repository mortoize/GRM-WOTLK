"""Natural typed commands reach the existing native pending-request owner."""
import unittest
from test_whisper_catalog import runtime

def warrior():
    v=runtime();v.execute("GRM335.Store.GetGuild().roster['icecrown:hunter'].classFile='WARRIOR'")
    return v
def sent(v):return '\n'.join(r.text for r in v.globals().Sent.values())
def dispatch(v,command,sender='Hunter'):
    v.globals().Input=command;v.globals().Sender=sender
    v.execute("Event('CHAT_MSG_WHISPER',Input,Sender);Drain()")

class NaturalCommandTests(unittest.TestCase):
    def test_reported_spec_and_spaced_profile_create_native_pending_requests(self):
        for command,argument in [('?grm spec fury','Fury'),('?grm spec Fury','Fury'),('?grm profile Fury 6400','Fury, 6.4k'),('?profile Fury 6400','Fury, 6.4k')]:
            with self.subTest(command=command):
                v=warrior();dispatch(v,command)
                self.assertEqual(1,v.eval('Count(GRM335.Store.GetGuild().requestsV2)'))
                r=v.eval('(select(2,next(GRM335.Store.GetGuild().requestsV2))).v')
                self.assertEqual(('profile','pending',argument,False),(r.kind,r.status,r.argument,r.external))
                self.assertEqual(0,v.eval('NoteWrites'))

    def test_field_shortcuts_update_only_the_requested_profile_component(self):
        for command,argument in [('?grm spec Fury/Prot','Fury/Prot'),('?grm gs 6400','6.4k'),('?grm gs 6400/5800','6.4k/5.8k'),('?grm prof Eng JC','(Eng, JC)'),('?grm prof Engineering Jewelcrafting','(Eng, JC)'),('?grm prof (Eng, JC)','(Eng, JC)')]:
            with self.subTest(command=command):
                v=warrior();dispatch(v,command)
                self.assertEqual(1,v.eval('Count(GRM335.Store.GetGuild().requestsV2)'))
                self.assertEqual(argument,v.eval('(select(2,next(GRM335.Store.GetGuild().requestsV2))).v.argument'))
                self.assertEqual(0,v.eval('NoteWrites'))

    def test_shortcuts_reject_other_fields_and_never_clear_the_whole_profile(self):
        for command in ['?grm spec clear','?grm gs clear','?grm prof clear','?grm spec Fury 6400','?grm gs Fury 6400','?grm prof Eng JC Mining','?grm prof Eng Eng']:
            with self.subTest(command=command):
                v=warrior();dispatch(v,command)
                self.assertEqual(0,v.eval('Count(GRM335.Store.GetGuild().requestsV2)'))
                self.assertEqual(0,v.eval('NoteWrites'))
                self.assertTrue(len(v.globals().Sent)>0)

    def test_profile_space_separator_matches_comma_grammar_without_ignoring_trailing_input(self):
        for value,expected in [('Fury 6400','Fury, 6.4k'),('Fury / Prot 6400 / 5800','Fury/Prot, 6.4k/5.8k'),('Fury 6.4k (Eng, JC)','Fury, 6.4k (Eng, JC)'),('Protection 6400 GS','Prot, 6.4k')]:
            with self.subTest(value=value):
                v=warrior();parsed,canonical=v.globals().GRM335.Requests.ParseProfile(value,'icecrown:hunter')
                self.assertIsNotNone(parsed,canonical);self.assertEqual(expected,canonical)
        for value in ['Fury 6400 trailing','Fury 6400 5800','Fury 999','Fury 10000','Fury 6,4k','Fury, 6400, extra','Ret 6400']:
            with self.subTest(invalid=value):
                v=warrior();self.assertIsNone(v.globals().GRM335.Requests.ParseProfile(value,'icecrown:hunter')[0])

    def test_class_and_all_requests_remain_help_while_fury_is_a_value(self):
        for command in ['?grm spec','?grm spec warrior','?grm spec all','?help grm spec Fury']:
            with self.subTest(command=command):
                v=warrior();dispatch(v,command)
                self.assertIn('Fury',sent(v))
                self.assertNotIn('Ismeretlen Class',sent(v))
                self.assertEqual(0,v.eval('Count(GRM335.Store.GetGuild().requestsV2)'))

    def test_sender_policy_and_native_receiver_rights_still_guard_shortcuts(self):
        v=warrior();v.execute('NativeEditor=false');dispatch(v,'?grm spec Fury')
        self.assertEqual(0,v.eval('Count(GRM335.Store.GetGuild().requestsV2)'))
        v=warrior();v.execute('GRM335.Permissions.Policy().allowExternalRequests=false');dispatch(v,'?grm spec Fury','Outsider')
        self.assertEqual(0,v.eval('Count(GRM335.Store.GetGuild().requestsV2)'))
        v.execute('GRM335.Permissions.Policy().allowExternalRequests=true;Advance(6)');dispatch(v,'?grm spec Fury','Outsider')
        self.assertEqual(1,v.eval('Count(GRM335.Store.GetGuild().requestsV2)'))
        self.assertTrue(v.eval('(select(2,next(GRM335.Store.GetGuild().requestsV2))).v.external'))
        self.assertEqual(0,v.eval('NoteWrites'))

    def test_requested_complete_catalogue_streams_every_class_without_a_more_command(self):
        v=warrior();dispatch(v,'?help grm spec all')
        for name in ['Death Knight','Druid','Hunter','Mage','Paladin','Priest','Rogue','Shaman','Warlock','Warrior']:
            self.assertIn(name,sent(v))
        self.assertNotIn('Tovább:',sent(v))
        self.assertLessEqual(len(v.globals().Sent),16)
        self.assertEqual(0,v.eval('Count(GRM335.Store.GetGuild().requestsV2)'))

if __name__=='__main__':unittest.main(verbosity=2)
