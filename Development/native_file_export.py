"""Required Windows x64 actual FFI and full export actor in an owned temp root.

No installed game, user history, external path, C->Lua callback or OS setting.
"""
from pathlib import Path
import argparse,hashlib,json,os,subprocess,tempfile,time,zipfile,sys
from file_export_fixture import client
from lupa.luajit21 import LuaRuntime
ROOT=Path(__file__).resolve().parents[1]

def sha(b):return hashlib.sha256(b).hexdigest()
def run(archive=None):
    assert os.name=='nt','Native file-export verification requires Windows; it is not a skipped success.'
    original=os.getcwd();previous=os.environ.get('MRF_TEST_SOURCE');rows=[]
    with tempfile.TemporaryDirectory(prefix='mrf-file-export-native-')as tmp:
        temp=Path(tmp).resolve();assert temp.parent==Path(tempfile.gettempdir()).resolve()and temp.name.startswith('mrf-file-export-native-')
        if archive:
            payload=temp/'Payload';payload.mkdir()
            with zipfile.ZipFile(archive)as z:
                assert z.testzip()is None
                for n in z.namelist():
                    assert not n.startswith('/')and ':'not in n and '\\'not in n and '..'not in n.split('/')
                    if not n.endswith('/'):
                        p=payload/n;p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(z.read(n))
            source=payload/'Mortoizes_RaidFails'
        else:source=ROOT/'Source/Mortoizes_RaidFails'
        os.environ['MRF_TEST_SOURCE']=str(source)
        try:
            direct=temp/'Direct';direct.mkdir();os.chdir(direct)
            v=LuaRuntime(encoding=None,unpack_returned_tuples=True);v.execute(b'MortoizesRaidFails={}')
            v.execute((source/'FileExportIO.lua').read_bytes())
            v.globals().Input=b'binary\0UTF8:\xc3\xa1'*5000
            v.execute(b'''API,Why=MortoizesRaidFails:CreateFileExportBackend();assert(API,Why)
              assert(API:Open('20261216000000-12345-1'))
              function Complete()
               for i=1,200000 do local s,n=API:Poll();if s~='pending'then assert(s=='complete',n);return n end end
               error('native IO did not finish')
              end
              local offset=16
              for at=1,#Input,16384 do local s=Input:sub(at,at+16383);local state,why=API:Write(s,offset)
               assert(state=='pending'or state=='immediate',why);assert(Complete()==#s);offset=offset+#s
              end
              assert(API:Length()==#Input+16)
              for at=1,#Input,16384 do local n=math.min(16384,#Input-at+1);local state,why=API:Read(n,at+15)
               assert(state=='pending'or state=='immediate',why);assert(Complete()==n)
               assert(API:ReadText(n)==Input:sub(at,at+n-1))
              end
              local ok,path=API:Commit();assert(ok,path);FinalPath=path;assert(API.memory==nil and not API.handle)
              Other=assert(MortoizesRaidFails:CreateFileExportBackend());local opened,why=Other:Open('20261216000000-12345-1')
              assert(not opened and why=='exists');assert(Other:Shutdown())
              for _,token in ipairs({'../outside','x/y','20261216:123','20261216\\0bad'})do
               local a=assert(MortoizesRaidFails:CreateFileExportBackend());assert(not pcall(a.Open,a,token));assert(a:Shutdown())
              end
              Bad=assert(MortoizesRaidFails:CreateFileExportBackend());Bad.Attribute=function()return 1040 end
              local ready=Bad:Directories();assert(not ready);assert(Bad:Shutdown())
              Partial=assert(MortoizesRaidFails:CreateFileExportBackend());assert(Partial:Open('20261216000000-12345-2'))
              local state=Partial:Write('cancel\\0test',0);assert(state=='pending'or state=='immediate')
              assert(Partial:Cancel())
              for i=1,200000 do local s,n=Partial:Poll();if s~='pending'then assert(s=='complete'or s=='error'and n==995);break end end
              assert(not Partial.pending);assert(Partial:Discard());assert(Partial.memory==nil and not Partial.handle)
            ''')
            name=v.globals().FinalPath.decode();data=(direct/name).read_bytes();expected=b'binary\0UTF8:\xc3\xa1'*5000
            assert data==b'\0'*16+expected
            assert not list(direct.rglob('*.partial'))
            rows.append({'test':'native_binary_offsets_collision_invalid_token_reparse_and_cancel_cleanup','bytes':len(data),'sha256':sha(data),'passed':True})
            other=b'''local ffi=require('ffi')
              ffi.cdef[[typedef struct {uintptr_t a;uintptr_t b;unsigned long low;unsigned long high;void* event;} MRFTestOtherOverlapped;
               int __stdcall WriteFile(void*,const void*,unsigned long,unsigned long*,MRFTestOtherOverlapped*);
               unsigned long __stdcall GetFileAttributesW(const wchar_t*);]]
              assert(ffi.load('kernel32').WriteFile~=nil)'''
            for first in ('other','export'):
                x=LuaRuntime(encoding=None,unpack_returned_tuples=True);x.execute(b'MortoizesRaidFails={}')
                if first=='other':x.execute(other)
                x.execute((source/'FileExportIO.lua').read_bytes())
                if first=='export':x.execute(other)
                x.execute(b'''local api=assert(MortoizesRaidFails:CreateFileExportBackend())
                  assert(api:Open('20261216000000-12345-3'))
                  local state=api:Write('alias-test',0);assert(state=='pending'or state=='immediate')
                  for i=1,200000 do local s,n=api:Poll();if s~='pending'then assert(s=='complete'and n==10);break end end
                  assert(not api.pending);assert(api:Discard())''')
            rows.append({'test':'private_FFI_aliases_with_other_symbol_types_both_load_orders','passed':True})
            # A declaration-order collision would fail construction/calls here.
            lab=Path(os.environ.get('MRF_LAB_ASYNC_SOURCE',''))
            if lab.is_file():
                for first in ('lab','export'):
                    x=LuaRuntime(encoding=None,unpack_returned_tuples=True)
                    x.execute(b'MortoizeLuaLab={Module=function(_,n)return require(n)end};MortoizesRaidFails={}')
                    if first=='lab':x.execute(lab.read_bytes());x.execute(b'assert(MortoizeLuaLab:CreateAsyncBackend())')
                    x.execute((source/'FileExportIO.lua').read_bytes());x.execute(b'assert(MortoizesRaidFails:CreateFileExportBackend())')
                    if first=='export':x.execute(lab.read_bytes());x.execute(b'assert(MortoizeLuaLab:CreateAsyncBackend())')
                rows.append({'test':'LuaLab_private_FFI_aliases_both_load_orders','passed':True})
            driver=temp/'Driver';driver.mkdir();os.chdir(driver)
            g=client('luajit21',native=True)
            g.execute("Hot(12);Expected=CopyLines();Before=Canon(M.db);assert(M:ExportSelectionToFile())")
            deadline=time.perf_counter()+15
            while g.eval('M.FileExportDiagnostics.active'):
                g.globals().FileTick()
                assert time.perf_counter()<deadline,'Native full export did not finish'
            assert g.eval('M.FileExportDiagnostics.completed')==1,g.eval('M.FileExportDiagnostics.lastError')
            path=g.eval('M.FileExportDiagnostics.lastFile');content=(driver/path).read_bytes()
            assert content==g.globals().Expected.encode('utf-8')and g.eval('Canon(M.db)==Before and not Ready()')
            assert not list(driver.rglob('*.partial'))
            rows.append({'test':'native_full_actor_original_data_no_EditBox_and_exact_export_bytes','bytes':len(content),'sha256':sha(content),
                         'polls':g.eval('M.FileExportDiagnostics.polls'),'pending_dispatches':g.eval('M.FileExportDiagnostics.pending'),
                         'max_step_ms':g.eval('M.FileExportDiagnostics.maxStepMS'),'max_commit_ms':g.eval('M.FileExportDiagnostics.maxCommitMS'),
                         'passed':True})
            tested={n:sha((source/n).read_bytes())for n in ['FileExportIO.lua','FileExportWork.lua','ExportWork.lua','Archive.lua','StorageCodec.lua']}
        finally:
            os.chdir(original)
            if previous is None:os.environ.pop('MRF_TEST_SOURCE',None)
            else:os.environ['MRF_TEST_SOURCE']=previous
    commit=subprocess.check_output(['git','rev-parse','HEAD'],cwd=ROOT).decode().strip()
    matches=True
    for name,digest in tested.items():
        blob=subprocess.run(['git','show',commit+':Source/Mortoizes_RaidFails/'+name],cwd=ROOT,stdout=subprocess.PIPE,stderr=subprocess.PIPE)
        if blob.returncode or sha(blob.stdout)!=digest:matches=False
    return {'schema':1,'status':'passed','source_commit':commit,'tested_runtime_matches_source_commit':matches,
            'archive_sha256':sha(Path(archive).read_bytes())if archive else None,
            'tests':rows,'tested_runtime_sha256':tested,'failures':0,'skipped_required_tests':0,'native_game_acceptance':False,
            'owned_native_buffer_bytes':65568,'scope':'Isolated Windows host; buffered IO and read-back, no cold-cache/power-loss/FPS/RSS guarantee.'}

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--archive');p.add_argument('--output',required=True);a=p.parse_args()
    result=run(a.archive);out=Path(a.output);assert not out.exists();out.parent.mkdir(parents=True,exist_ok=True)
    out.write_text(json.dumps(result,indent=2)+'\n',encoding='utf-8',newline='\n');print(json.dumps(result,indent=2))
