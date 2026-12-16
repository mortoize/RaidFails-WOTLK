"""Private archive byte-writer equivalence on both real engines and actual ZIP.

No installed game, personal data or native frame/FPS claim.
"""
from pathlib import Path
import importlib, os, unittest, zipfile, tempfile
from contextlib import contextmanager

ROOT=Path(__file__).resolve().parents[1]
REFERENCE=ROOT/'Development/luajit_reference/StorageCodec_v0103.lua'

def source():
    archive=os.environ.get('MRF_ARCHIVE_BUFFER_ARCHIVE')
    if archive:
        with zipfile.ZipFile(archive)as z:return z.read('Mortoizes_RaidFails/StorageCodec.lua')
    return (ROOT/'Source/Mortoizes_RaidFails/StorageCodec.lua').read_bytes()

@contextmanager
def archive_source():
    archive=os.environ.get('MRF_ARCHIVE_BUFFER_ARCHIVE')
    if not archive:
        yield
        return
    previous=os.environ.get('MRF_TEST_SOURCE')
    with tempfile.TemporaryDirectory(prefix='mrf-buffer-installer-')as tmp:
        with zipfile.ZipFile(archive)as z:
            for name in z.namelist():
                assert not name.startswith('/')and '..'not in name.split('/')and ':'not in name and '\\'not in name
                if name.startswith('Mortoizes_RaidFails/')and not name.endswith('/'):
                    p=Path(tmp)/name;p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(z.read(name))
        os.environ['MRF_TEST_SOURCE']=str(Path(tmp)/'Mortoizes_RaidFails')
        try:yield
        finally:
            if previous is None:os.environ.pop('MRF_TEST_SOURCE',None)
            else:os.environ['MRF_TEST_SOURCE']=previous

def vm(engine,mode='native'):
    v=importlib.import_module('lupa.'+engine).LuaRuntime(encoding=None,unpack_returned_tuples=True)
    v.execute(b'MortoizesRaidFails={}')
    v.execute(REFERENCE.read_bytes());v.execute(b'OldFactory=MortoizesRaidFails.NewStorageCodecInstance')
    if mode=='missing':v.execute(b'jit=nil;require=nil')
    elif mode=='denied':v.execute(b'jit={};require=function()error("module denied")end')
    elif mode=='constructor_error':v.execute(b'jit={};require=function()return {new=function()error("allocation refused")end}end')
    elif mode=='partial':v.execute(b'jit={};require=function()return {new=function()return {put=function()error("must not run")end}end}end')
    elif mode=='bad_object':v.execute(b'jit={};require=function()return {new=function()return 42 end}end')
    elif mode=='spy':
        assert engine=='luajit21'
        v.execute(b'''local native=require('string.buffer');Stats={created=0,freed=0,writes=0,gets=0}
          local original=require
          require=function(name)
           if name~='string.buffer'then return original(name)end
           return {new=function()
            local sink=native.new();Stats.created=Stats.created+1
            return {put=function(_,s)Stats.writes=Stats.writes+1;sink:put(s)end,
             get=function()Stats.gets=Stats.gets+1;return sink:get()end,
             free=function()Stats.freed=Stats.freed+1;sink:free()end}
           end}
          end''')
    v.execute(source());v.execute(b'NewFactory=MortoizesRaidFails.NewStorageCodecInstance')
    return v

DATA='''function Data(n)
 local shared={name='Tank',binary='x\\0y',empty='',falseValue=false,zero=0}
 local t={id='synthetic',rows={},left=shared,right=shared};t.self=t
 for i=1,n do t.rows[i]={id=i,spell=12345,time=i*.25,name='Player',detail='UTF-8: Ã¡',involved=shared}end
 return t
end
function Equal(old,new,...)
 local a=old:Serialize(...);local b=new:Serialize(...);assert(a==b,'wire bytes differ')
 local ok,value=new:Deserialize(a);assert(ok and type(value)=='table')
 local oldOK,legacy=old:Deserialize(b);assert(oldOK and type(legacy)=='table')
 return b
end'''.encode('utf-8')

class ArchiveBufferTests(unittest.TestCase):
    def test_exact_bytes_and_cross_reader_cycles_shared_references_binary_and_reuse(self):
        for engine in ('lua51','luajit21'):
            with self.subTest(engine=engine):
                v=vm(engine);v.execute(DATA)
                v.execute(b'''local old,new=OldFactory(),NewFactory()
                  for _,n in ipairs({0,1,16,128,3000})do
                   local input=Data(n);local text=Equal(old,new,input)
                   local ok,value=new:Deserialize(text);assert(ok and value.self==value and value.left==value.right)
                   assert(value.left.binary=='x\\0y'and value.left.falseValue==false and value.left.zero==0)
                   assert(#value.rows==n)
                  end''')

    def test_number_encodings_nil_varargs_and_long_string_boundaries(self):
        for engine in ('lua51','luajit21'):
            v=vm(engine)
            v.execute(b'''local old,new=OldFactory(),NewFactory()
              local input={0,-1,127,128,255,256,65535,65536,2^32,0.125,-0.125}
              for _,n in ipairs({0,1,15,16,255,256,4095,4096,65536})do
               input.text=string.rep('x\\0',n);assert(old:Serialize(input,nil,false,0,'')==new:Serialize(input,nil,false,0,''))
              end
              for _,value in ipairs({2^53,-2^53,0/0,math.huge,-math.huge})do
               local a,x=pcall(old.Serialize,old,value);local b,y=pcall(new.Serialize,new,value)
               assert(a==b)
               if a then assert(x==y)else
                assert(tostring(x):gsub('^.-:%d+: ','')==tostring(y):gsub('^.-:%d+: ',''))
               end
              end
              assert(old:Serialize()==new:Serialize())''')

    def test_missing_denied_partial_and_failed_constructor_use_original_writer(self):
        for engine in ('lua51','luajit21'):
            for mode in ('missing','denied','partial','bad_object','constructor_error'):
                with self.subTest(engine=engine,mode=mode):
                    v=vm(engine,mode);v.execute(DATA)
                    v.execute(b'local input=Data(100);assert(OldFactory():Serialize(input)==NewFactory():Serialize(input))')

    def test_filters_errors_and_reuse_after_failed_serialization_keep_original_behavior(self):
        for engine in ('lua51','luajit21'):
            v=vm(engine);v.execute(DATA)
            v.execute(b'''local old,new=OldFactory(),NewFactory();local input=Data(30)
              input.functionValue=function()end
              local a,ea=pcall(old.Serialize,old,input);local b,eb=pcall(new.Serialize,new,input)
              assert(a==false and b==false)
              assert(tostring(ea):gsub('^.-:%d+: ','')==tostring(eb):gsub('^.-:%d+: ',''))
              local opts={errorOnUnserializableType=false};assert(old:SerializeEx(opts,input)==new:SerializeEx(opts,input))
              input.functionValue=nil;assert(old:Serialize(input)==new:Serialize(input))
              local callsA,callsB={},{}
              local function options(calls)return {filter=function(t,k,value)calls[#calls+1]=tostring(k);return k~='id'end}end
              local x=old:SerializeEx(options(callsA),input);local y=new:SerializeEx(options(callsB),input)
              assert(x==y and table.concat(callsA,'|')==table.concat(callsB,'|'))''')

    def test_interleaved_yielding_writers_keep_independent_bytes_and_callbacks(self):
        for engine in ('lua51','luajit21'):
            v=vm(engine);v.execute(DATA)
            v.execute(b'''local a,b=Data(230),Data(310);b.id='other'
              local expectedA,expectedB=OldFactory():Serialize(a),OldFactory():Serialize(b)
              local function job(input)
               local writer=NewFactory();local calls=0
               writer._cooperate=function()calls=calls+1;if calls%17==0 then coroutine.yield()end end
               return coroutine.create(function()return writer:Serialize(input)end)
              end
              local ca,cb=job(a),job(b);local ra,rb;local ticks=0
              while coroutine.status(ca)~='dead'or coroutine.status(cb)~='dead'do
               ticks=ticks+1;assert(ticks<20000)
               if coroutine.status(ca)~='dead'then local ok,value=coroutine.resume(ca);assert(ok,value);ra=value or ra end
               if coroutine.status(cb)~='dead'then local ok,value=coroutine.resume(cb);assert(ok,value);rb=value or rb end
              end
              assert(ticks>1 and ra==expectedA and rb==expectedB)''')

    def test_suspended_writer_does_not_change_another_writer(self):
        for engine in ('lua51','luajit21'):
            v=vm(engine);v.execute(DATA)
            v.execute(b'''local data=Data(120);local writer=NewFactory()
              writer._cooperate=function()coroutine.yield()end
              local cancelled=coroutine.create(function()return writer:Serialize(data)end)
              assert(coroutine.resume(cancelled));cancelled=nil;writer=nil
              collectgarbage('collect');collectgarbage('collect')
              local other=Data(20);assert(NewFactory():Serialize(other)==OldFactory():Serialize(other))''')

    def test_native_buffer_is_used_and_freed_at_each_successful_flush(self):
        v=vm('luajit21','spy');v.execute(DATA)
        v.execute(b'''local writer=NewFactory();local input=Data(300)
          assert(writer:Serialize(input)==OldFactory():Serialize(input))
          assert(Stats.created==1 and Stats.gets==1 and Stats.freed==1 and Stats.writes>100)
          writer:Serialize(input);assert(Stats.created==2 and Stats.gets==2 and Stats.freed==2)''')

    def test_actual_cooperative_archive_and_legacy_reader_keep_root_and_shared_values(self):
        import cleu_fixture,archive_fixture
        previous=cleu_fixture.LuaRuntime
        try:
            for engine in ('lua51','luajit21'):
                with self.subTest(engine=engine),archive_source():
                    cleu_fixture.LuaRuntime=importlib.import_module('lupa.'+engine).LuaRuntime
                    v=archive_fixture.client()
                    v.execute('SavedFactory=M.NewStorageCodecInstance;SavedCodec=M.StorageCodec')
                    v.execute(REFERENCE.read_bytes())
                    v.execute('''LegacyFactory=M.NewStorageCodecInstance;M.NewStorageCodecInstance=SavedFactory;M.StorageCodec=SavedCodec
                      Cold(800);local root=P;local payload=P.archivePayload
                      local ok,legacy=LegacyFactory():Deserialize(payload)
                      assert(ok and legacy.id=='P'and legacy.left==legacy.right and #legacy.large==800)
                      assert(M:QueueHistoryRead(P));DrainRead()
                      assert(P==root and not P.archiveFormat and P.left==P.right and #P.large==800 and P.incidents[1].id=='P:i')''')
        finally:cleu_fixture.LuaRuntime=previous

    def test_actual_archive_error_keeps_uncommitted_original_data(self):
        import cleu_fixture,archive_fixture
        previous=cleu_fixture.LuaRuntime
        try:
            for engine in ('lua51','luajit21'):
                with self.subTest(engine=engine),archive_source():
                    cleu_fixture.LuaRuntime=importlib.import_module('lupa.'+engine).LuaRuntime
                    v=archive_fixture.client()
                    v.execute('''P=MakePull('P',500);M.db.history={P};M.selected=P;M:BuildUI();M.window:Hide()
                      local root=P;local factory=M.NewStorageCodecInstance
                      M.NewStorageCodecInstance=function()
                       local writer=factory();local old=writer._WriteObject;local count=0
                       writer._WriteObject=function(self,...)
                        count=count+1;if count==40 then error('controlled archive writer failure')end
                        return old(self,...)
                       end
                       return writer
                      end
                      assert(M:StartArchive('compact'));DrainArchive()
                      assert(P==root and not P.archiveFormat and #P.large==500 and P.left==P.right)
                      assert(M.archiveLastResult:find('controlled archive writer failure',1,true))''')
        finally:cleu_fixture.LuaRuntime=previous

if __name__=='__main__':unittest.main(verbosity=2)
