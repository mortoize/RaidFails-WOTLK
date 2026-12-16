"""Changed kernel against frozen previous behavior, real Lua5.1/LuaJIT.
Host API fixtures are not a native WoW/FPS acceptance claim.
"""
from pathlib import Path
import importlib,os,unittest,zipfile,json
ROOT=Path(__file__).resolve().parents[1]
RUNTIME='Source/Mortoizes_RaidFails/ExportWork.lua'
REFERENCE='Development/luajit_reference/ExportWork.lua'
def raw(old=False):
 if old:return (ROOT/REFERENCE).read_text(encoding='utf-8-sig')
 archive=os.environ.get('LUAJIT_KERNEL_ARCHIVE')
 if archive:
  mapping=json.loads((ROOT/'release-manifest.json').read_text(encoding='utf-8-sig'))['files']
  key=next(k for k,v in mapping.items()if v==RUNTIME)
  with zipfile.ZipFile(archive)as z:return z.read(key).decode('utf-8-sig')
 source=os.environ.get('REALMTOOLS_TEST_SOURCE')
 if source:return (Path(source)/RUNTIME.split('Source/Mortoizes_RealmTools/',1)[1]).read_text(encoding='utf-8-sig')
 return (ROOT/RUNTIME).read_text(encoding='utf-8-sig')
def vm(engine,mode='native'):
 v=importlib.import_module('lupa.'+engine).LuaRuntime(unpack_returned_tuples=True)
 if mode=='missing':v.execute('jit=nil;require=nil')
 if mode=='denied':v.execute('require=function()error("module denied")end')
 v.execute(r"""
 function Up(fn,key)for i=1,100 do local n,x=debug.getupvalue(fn,i);if not n then break end;if n==key then return x end end;error('Missing boundary '..key)end
 function Sorted(t)local k={};for x in pairs(t)do k[#k+1]=x end
  table.sort(k,function(a,b)if type(a)==type(b)and(type(a)=='number'or type(a)=='string')then return a<b end;return type(a)..tostring(a)<type(b)..tostring(b)end);return k end
 function Canon(t)if type(t)~='table'then return type(t)..':'..tostring(t)end
  local out={};for _,k in ipairs(Sorted(t))do out[#out+1]=Canon(k)..'='..Canon(t[k])end;return '{'..table.concat(out,';')..'}'end
 """)
 return v

import export_fixture
class KernelTests(unittest.TestCase):
 def test_full_toc_export_text_cancellation_and_backend_absence(self):
  for engine in ('lua51','luajit21'):
   export_fixture.LuaRuntime=importlib.import_module('lupa.'+engine).LuaRuntime
   for mode in ('native','missing','denied'):
    v=export_fixture.client(full_toc=True)
    if mode=='missing':v.execute('jit=nil;require=nil')
    if mode=='denied':v.execute('require=function()error("denied")end')
    v.execute(raw())
    v.execute("""ExportClock=0;debugprofilestop=function()ExportClock=ExportClock+.3;return ExportClock end;Hot(10);local expected=M:Export(P,true);M:ExportSelection()
      assert(not Ready());ExportTick();assert(not Ready());DrainExport()
      assert(Ready()and M.exportEdit:GetText()==expected)
      M.exportWindow:Hide();M:ExportSelection();ExportTick();M:CancelExport();DrainExport();assert(not Ready())
      M:ExportSelection();DrainExport();assert(Ready()and M.exportEdit:GetText()==M:Export(P,true))
    """)

if __name__=="__main__":unittest.main(verbosity=2)
