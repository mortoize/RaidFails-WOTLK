"""Actual own export/UI/archive modules and frozen previous public behavior."""
import os
from pathlib import Path
from lupa.lua51 import LuaRuntime
from archive_fixture import client as archive_client
D=Path(__file__).resolve().parent
def client(full_toc=False):
    source=Path(os.environ['MRF_TEST_SOURCE'])if os.environ.get('MRF_TEST_SOURCE')else D.parent/'Source/Mortoizes_RaidFails'
    def full_core():
        l=LuaRuntime(unpack_returned_tuples=True)
        for name in ['tests/cleu335.lua','ui_mock.lua']:l.execute((D/name).read_text('utf-8'))
        l.execute("function GetLocale()return 'enUS'end;function GetRealmName()return 'Fixture'end;function LibStub()return nil end")
        load=l.eval('function(s,n,a)return assert(loadstring(s,n))(n,a)end')
        for line in (source/'Mortoizes_RaidFails.toc').read_text('utf-8-sig').splitlines():
            if line.endswith('.lua'):load((source/line).read_text('utf-8-sig'),'Mortoizes_RaidFails',l.table())
        from raid_loader_fixture import install
        install(l)
        return l
    v=archive_client(core_factory=full_core if full_toc else None,loaded_archive=full_toc)
    if not full_toc and(source/'ExportWork.lua').exists():v.execute((source/'ExportWork.lua').read_text('utf-8-sig'))
    v.execute('OldM=setmetatable({},{__index=M});do local M=OldM\n'+(D/'tests/export_before.lua').read_text('utf-8')+'\nend')
    v.globals().OldLayout=v.execute((D/'tests/export_layout_before.lua').read_text('utf-8'))
    v.execute('''function Canon(value)
 if type(value)=='number'and value~=value then return 'number:nan'end
 if type(value)=='table'then local rows={};for key,item in pairs(value)do rows[#rows+1]=Canon(key)..'='..Canon(item)end;table.sort(rows);return '{'..table.concat(rows,';')..'}'end
 return type(value)..':'..tostring(value)
end
function ExportTick()
 ReadTick()
 local f=M.exportWorker;if f and f.scripts.OnUpdate then f.scripts.OnUpdate(f,.016);return true end
 return false
end
function DrainExport()
 for n=1,20000 do if not ExportTick()then return end end;error('export worker stuck')
end
function Hot(count)
 P=MakePull('export',0);local base=P.incidents[1];P.incidents={}
 for n=1,count or 10 do local i=M:Copy(base);i.id='i'..n
  for k=1,24 do i.evidence[k]={time=2+k/100,event='SPELL_DAMAGE',spellId=123,sourceName='Source',destName='Player',amount=17}end
  for k=1,200 do i.reviewAudit[k]={guid='G',after={decision='EXCLUDE',amount=0,reason=string.rep('x',100),actor='Reviewer',at=1000}}end
  P.incidents[n]=i
 end
 Q=MakePull('Q',0);M.db.history={P,Q};M:SetUIScope({P});M:ShowUI('EVENTS')
 -- Settle the original operational presentation checks before beginning work.
 M:RefreshPresentationState();M:RefreshUI()
end
function Ready()return M.exportWindow and M.exportWindow:IsShown()end
function Pack(...)return {n=select('#',...),...}end
''')
    return v
