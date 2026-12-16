"""Direct buffer quotes vs the accepted previous encoder on both real engines."""
from pathlib import Path
import importlib,os,unittest,zipfile
ROOT=Path(__file__).resolve().parents[1]
ENGINES=('lua51','luajit21')
def source(old=False):
    if old:return (ROOT/'Development/luajit_reference/Json_v295.lua').read_bytes()
    if os.environ.get('LUAJIT_KERNEL_ARCHIVE'):
        with zipfile.ZipFile(os.environ['LUAJIT_KERNEL_ARCHIVE'])as z:return z.read('ElvUI_GRM/Json.lua')
    return (ROOT/'Source/ElvUI_GRM/Json.lua').read_bytes()
def vm(engine,old=False,mode='native'):
    v=importlib.import_module('lupa.'+engine).LuaRuntime(encoding=None,unpack_returned_tuples=True)
    v.execute(b'''function Sorted(t)local k={};for x in pairs(t)do k[#k+1]=x end
     table.sort(k,function(a,b)if type(a)==type(b)and(type(a)=='number'or type(a)=='string')then return a<b end;return type(a)..tostring(a)<type(b)..tostring(b)end);return k end
     GRM335={Enabled=true,Util={SortedKeys=Sorted},Modules={}}''')
    if mode=='missing':v.execute(b'jit=nil;require=nil')
    if mode=='denied':v.execute(b'require=function()error("denied")end')
    if mode=='partial':v.execute(b'require=function()return {new=false}end')
    v.execute(source(old));return v
def both(engine,program,mode='native'):
    values=[]
    for old in (True,False):values.append(vm(engine,old,mode).execute(program))
    assert values[0]==values[1];return values[1]
class StringWriterTests(unittest.TestCase):
    def test_every_byte_escape_utf8_and_large_values_and_keys(self):
        program=b'''local J=GRM335.Json;local chars={};for i=0,255 do chars[#chars+1]=string.char(i)end
          local all=table.concat(chars);local text=J.Encode({[all]=all,utf8='\xc3\xa1rv\xc3\xadz',large=string.rep('x',1048576),empty='',quotes='"\\\\'})
          return text,J.Encode(all),J.Encode('')'''
        short={8:b'\\b',9:b'\\t',10:b'\\n',12:b'\\f',13:b'\\r',34:b'\\"',92:b'\\\\'}
        expected=b'"'+b''.join(short.get(i,('\\u%04x'%i).encode()if i<32 else bytes([i]))for i in range(256))+b'"'
        for engine in ENGINES:
            for mode in ('native','missing','denied','partial'):
                with self.subTest(engine=engine,mode=mode):
                    result=both(engine,program,mode);self.assertEqual(result[1],expected);self.assertEqual(result[2],b'""')

    def test_array_object_numeric_null_order_and_shared_subtree(self):
        program=b'''local J=GRM335.Json;local shared={a='same',zero=0,no=false,null=J.Null}
          return J.Encode({[7]='numeric key',a={1,true,false,J.Null},z=shared,y=shared,empty={},nan=0/0,inf=math.huge,ninf=-math.huge})'''
        for engine in ENGINES:
            for mode in ('native','missing','denied'):
                self.assertIn(b'"nan":null',both(engine,program,mode))

    def test_errors_do_not_publish_partial_or_contaminate_next_encode(self):
        program=b'''local J=GRM335.Json;local direct={};direct.self=direct
          local a,b={},{};a.next=b;b.next=a
          for _,value in ipairs({direct,a,{ok='before',bad=function()end},{ok='before',bad=coroutine.create(function()end)}})do
            local ok,err=pcall(J.Encode,value);assert(not ok and type(err)=='string')
            assert(err:find('cannot JSON encode',1,true));assert(J.Encode({a='clean'})=='{"a":"clean"}')
          end;return J.Encode({[function()end]='skipped',a=1})'''
        for engine in ENGINES:
            for mode in ('native','missing','denied'):self.assertEqual(both(engine,program,mode),b'{"a":1}')

    def test_no_personal_string_cache_after_mutation_or_interleaving(self):
        program=b'''local J=GRM335.Json;local t={name='First',note='old'}
          local first=J.Encode(t);t.name='Second';t.note='new'
          local c=coroutine.create(function()coroutine.yield(J.Encode(t));return J.Encode({separate=true})end)
          local ok,s=coroutine.resume(c);assert(ok and s~=first)
          assert(J.Encode({inside='main'})=='{"inside":"main"}')
          local ok,last=coroutine.resume(c);assert(ok);return first,s,last'''
        for engine in ENGINES:both(engine,program)

    def test_buffer_receives_unquoted_content_and_delimiters_directly(self):
        v=importlib.import_module('lupa.luajit21').LuaRuntime(encoding=None,unpack_returned_tuples=True)
        v.execute(b'''local native=require('string.buffer');local real=require
          require=function(name)if name~='string.buffer'then return real(name)end
           return {new=function()local b=native.new();return {put=function(self,...)
             if select('#',...)==3 and select(1,...)=='"'and select(2,...)=='Personal unescaped note'and select(3,...)=='"'then Direct=true end
             b:put(...);return self end,get=function()return b:get()end}end}end
          GRM335={Enabled=true,Util={SortedKeys=function()return {'note'}end},Modules={}}''')
        v.execute(source());self.assertEqual(v.execute(b"return GRM335.Json.Encode({note='Personal unescaped note'})"),b'{"note":"Personal unescaped note"}')
        self.assertTrue(v.globals().Direct)

    def test_original_classic_encoder_body_is_unchanged(self):
        marker=b'-- Optional built-in LuaJIT buffer'
        self.assertEqual(source().split(marker)[0].replace(b'\r\n',b'\n'),source(True).split(marker)[0].replace(b'\r\n',b'\n'))

if __name__=='__main__':unittest.main(verbosity=2)
