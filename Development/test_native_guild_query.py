"""Actual shared library: original-client numeric guild membership, no row walks."""
import json
import os
from pathlib import Path
import unittest
import zipfile
from lupa.lua51 import LuaRuntime

REPO=Path(__file__).resolve().parents[1]
def source():
    manifest=json.loads((REPO/'release-manifest.json').read_text(encoding='utf-8-sig'))
    members=[p for p in manifest['files']if p.endswith('/LibMortoizeWhisper-1.0.lua')]
    assert len(members)==1
    archive=os.environ.get('GUILD_QUERY_TEST_ARCHIVE')
    if archive:
        with zipfile.ZipFile(archive)as z:return z.read(members[0]).decode('utf-8-sig')
    return(REPO/manifest['files'][members[0]]).read_text(encoding='utf-8-sig')

def fixture(upgrade=False):
    v=LuaRuntime(unpack_returned_tuples=True)
    v.execute('''Guild={Member=true};NativeCalls={};Friends={};Raid=false;Party=false
      function GetRealmName()return 'Icecrown'end
      function UnitIsInMyGuild(name)
        NativeCalls[#NativeCalls+1]=name
        for n in pairs(Guild)do if n:lower()==name:lower()then return 1 end end
      end
      function GetNumGuildMembers()error('membership query enumerated guild')end
      function GetGuildRosterInfo()error('membership query read detailed guild row')end
      function UnitInRaid()return Raid end;function UnitInParty()return Party end
      function GetNumFriends()return #Friends end
      function GetFriendInfo(i)return Friends[i]end
      LibStub={minor=0}
      function LibStub:NewLibrary(name,minor)
        assert(name=='LibMortoizeWhisper-1.0')
        if self.minor>=minor then return end
        self.minor=minor;self.library=self.library or {};return self.library
      end
    ''')
    if upgrade:v.execute('''LibStub.minor=2;LibStub.library={providers={keep={id='keep'}},queue={{text='kept'}},settings={language='huHU'}}
      Before=LibStub.library;function Before:KnownSender()error('old implementation survived')end''')
    v.execute(source());v.execute('W=LibStub.library')
    return v

class NativeGuildQueryTests(unittest.TestCase):
    def test_numeric_native_membership_and_unknown_sender_use_no_detailed_rows(self):
        v=fixture()
        self.assertTrue(v.eval("W:KnownSender('mEmBeR')"))
        self.assertFalse(v.eval("W:KnownSender('Stranger')"))
        self.assertEqual(['mEmBeR','Stranger'],list(v.globals().NativeCalls.values()))
        self.assertGreaterEqual(v.globals().LibStub.minor,3)

    def test_group_shortcut_and_friend_fallback_preserve_sender_decisions(self):
        v=fixture();v.execute("Raid=true;assert(W:KnownSender('Raider'));Raid=false;Party=true;assert(W:KnownSender('Party'));Party=false")
        self.assertEqual(0,len(v.globals().NativeCalls))
        v.execute("Friends={'Friend'}")
        self.assertTrue(v.eval("W:KnownSender('Friend')"))
        self.assertEqual(['Friend'],list(v.globals().NativeCalls.values()))
        v.execute('UnitIsInMyGuild=nil')
        self.assertTrue(v.eval("W:KnownSender('Friend')"))
        self.assertFalse(v.eval("W:KnownSender('Member')"))

    def test_realm_and_invalid_sender_guards_precede_native_query(self):
        v=fixture()
        for value in (None,42,'','bad name','Member-OtherRealm','[Member]'):
            with self.subTest(value=value):self.assertFalse(v.globals().W.KnownSender(v.globals().W,value))
        self.assertEqual(0,len(v.globals().NativeCalls))
        self.assertTrue(v.eval("W:KnownSender('Member-Icecrown')"))
        self.assertEqual(['Member'],list(v.globals().NativeCalls.values()))

    def test_live_native_changes_and_library_upgrade_preserve_shared_state(self):
        v=fixture(True)
        self.assertTrue(v.eval('W==Before'))
        self.assertEqual('keep',v.globals().W.providers.keep.id)
        self.assertEqual('kept',v.globals().W.queue[1].text)
        self.assertEqual('huHU',v.globals().W.settings.language)
        self.assertTrue(v.eval("W:KnownSender('Member')"))
        v.execute('Guild={}')
        self.assertFalse(v.eval("W:KnownSender('Member')"))
        v.execute(source())
        self.assertTrue(v.eval('LibStub.library==Before'))
        self.assertEqual(2,len(v.globals().NativeCalls))

if __name__=='__main__':unittest.main(verbosity=2)
