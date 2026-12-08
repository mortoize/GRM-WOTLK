"""Exact original Lua51 hash contract against independent zlib and actual ID callers."""
from pathlib import Path
import os,random,unittest,zipfile,zlib
from lupa.lua51 import LuaRuntime

def source(leaf):
    archive=os.environ.get('GRM_NOTE_TEST_ARCHIVE')
    if archive:
        with zipfile.ZipFile(archive)as z:return z.read('ElvUI_GRM/'+leaf)
    return(Path(__file__).resolve().parent.parent/'Source/ElvUI_GRM'/leaf).read_bytes()

def game():
    v=LuaRuntime(encoding=None,unpack_returned_tuples=True)
    v.execute(b'''GRM335={Enabled=true,Modules={},State={}}
      function CreateFrame()return{Hide=function()end,Show=function()end,SetScript=function()end}end
      function UnitName()return 'Fixture'end
      function GetRealmName()return 'Realm'end
      function GetTime()return 12.5 end
      function time()return 1700000000 end
    ''')
    v.execute(source('Util.lua').removeprefix(b'\xef\xbb\xbf'),name=b'@actual/ElvUI_GRM/Util.lua')
    return v

class AdlerWorkTests(unittest.TestCase):
    def test_known_vectors_preserve_unsigned_adler_and_uppercase_hex(self):
        v=game();u=v.globals()[b'GRM335'][b'Util']
        for case,payload,expected in [('empty',b'',1),('wiki',b'Wikipedia',0x11E60398),
            ('pangram',b'The quick brown fox jumps over the lazy dog',0x5BDC0FDA)]:
            with self.subTest(case=case):
                self.assertEqual(u[b'Adler32'](payload),expected)
                self.assertEqual(u[b'HashHex'](payload),f'{expected:08X}'.encode())

    def test_group_edges_and_modulo_wrap_match_independent_zlib(self):
        v=game();u=v.globals()[b'GRM335'][b'Util']
        sizes=list(range(34))+[63,64,65,255,256,257,1023,1024,1025,5551,5552,5553,65520,65521,65522]
        for size in sizes:
            with self.subTest(size=size):
                payload=b'\xff'*size;expected=zlib.adler32(payload)&0xffffffff
                self.assertEqual(u[b'Adler32'](payload),expected)
                self.assertEqual(u[b'HashHex'](payload),f'{expected:08X}'.encode())

    def test_binary_utf8_and_seeded_random_payloads_match_zlib(self):
        v=game();adler=v.globals()[b'GRM335'][b'Util'][b'Adler32'];rng=random.Random(7331)
        payloads=[bytes(range(256))*5,b'a\0b\xffc\x80', 'Árvíztűrő tükörfúrógép DKP őű'.encode()]
        payloads += [rng.randbytes(rng.randrange(10001))for _ in range(120)]
        for case,payload in enumerate(payloads):
            with self.subTest(case=case):self.assertEqual(adler(payload),zlib.adler32(payload)&0xffffffff)

    def test_long_payloads_keep_unsigned_high_bit_and_tail_values(self):
        v=game();u=v.globals()[b'GRM335'][b'Util'];high=False
        for case,payload in enumerate([b'\xff'*131072,b'\0'*65521,bytes(range(256))*1024+b'tail123']):
            with self.subTest(case=case):
                expected=zlib.adler32(payload)&0xffffffff;high=high or expected>=0x80000000
                self.assertEqual(u[b'Adler32'](payload),expected)
                self.assertEqual(u[b'HashHex'](payload),f'{expected:08X}'.encode())
        self.assertTrue(high)

    def test_tostring_false_nil_and_error_identity_remain_unchanged(self):
        v=game();g=v.globals();u=g[b'GRM335'][b'Util']
        convert=v.eval(b'function(x)return tostring(x or "")end')
        for case,value in enumerate([None,False,True,0,-12,1.25,float('inf'),float('-inf'),float('nan')]):
            with self.subTest(case=case):self.assertEqual(u[b'Adler32'](value),zlib.adler32(convert(value))&0xffffffff)
        v.execute(b'''Calls=0;Object=setmetatable({},{__tostring=function()Calls=Calls+1;return 'a\\000\\255b'end})''')
        self.assertEqual(u[b'Adler32'](g[b'Object']),zlib.adler32(b'a\0\xffb')&0xffffffff)
        self.assertEqual(g[b'Calls'],1)
        v.execute(b'''local marker={};local object=setmetatable({},{__tostring=function()error(marker,0)end})
          local ok,e=pcall(GRM335.Util.Adler32,object);assert(not ok and rawequal(e,marker))
          ok,e=pcall(GRM335.Util.HashHex,object);assert(not ok and rawequal(e,marker))
        ''')

    def test_eight_byte_groups_reduce_native_byte_calls_with_exact_output(self):
        v=game();g=v.globals();u=g[b'GRM335'][b'Util']
        v.execute(b'''ByteCalls=0;local native=string.byte
          string.byte=function(...)ByteCalls=ByteCalls+1;return native(...)end''')
        for size in [0,1,7,8,9,16,31,4096,4099]:
            with self.subTest(size=size):
                g[b'ByteCalls']=0;payload=b'\xff'*size
                self.assertEqual(u[b'Adler32'](payload),zlib.adler32(payload)&0xffffffff)
                self.assertEqual(g[b'ByteCalls'],size//8+size%8)

    def test_actual_generated_and_revision_ids_keep_wire_shape_and_values(self):
        v=game();g=v.globals();u=g[b'GRM335'][b'Util']
        seed=b'payload\0\xff';expected=zlib.adler32(seed+b':Fixture:1700000000:12.5')&0xffffffff
        self.assertEqual(u[b'GenerateId'](b'OP',seed),b'OP-'+f'{expected:08X}'.encode())
        v.execute(source('Store.lua').removeprefix(b'\xef\xbb\xbf'),name=b'@actual/ElvUI_GRM/Store.lua')
        v.execute(b'GRM335DB={clock=7,nodeId="FixtureNode"}')
        store=g[b'GRM335'][b'Store'];identifier,revision=store[b'NewId'](b'OP')
        self.assertEqual(identifier,b'OP-'+f'{zlib.adler32(b"FixtureNode:8")&0xffffffff:08X}'.encode())
        self.assertEqual((revision[b'c'],revision[b'n']),(8,b'FixtureNode'))
        identifier,revision=store[b'NewId'](None)
        self.assertEqual(identifier,b'ID-'+f'{zlib.adler32(b"FixtureNode:9")&0xffffffff:08X}'.encode())
        self.assertEqual(revision[b'c'],9)

if __name__=='__main__':unittest.main()
