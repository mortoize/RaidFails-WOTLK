"""Use the actual maintained runtime fixture without its script-side writes."""
import os
from pathlib import Path
from lupa.lua51 import LuaRuntime
D=Path(__file__).resolve().parent
def client():
    source=Path(os.environ['MRF_TEST_SOURCE'])if os.environ.get('MRF_TEST_SOURCE')else D.parent/'Source/Mortoizes_RaidFails'
    lua=LuaRuntime(unpack_returned_tuples=True)
    lua.execute((D/'tests/cleu335.lua').read_text('utf-8'))
    lua.execute((D/'ui_mock.lua').read_text('utf-8'))
    for name in ['Engine','Review','Rules','Catalog','Runtime','UI','Help','Demo','RuleNavigation','Options']:
        lua.execute((source/(name+'.lua')).read_text('utf-8'))
    from raid_loader_fixture import install
    install(lua)
    oracle=(D/'tests/normalize_before.lua').read_text('utf-8')
    lua.execute('OldM={};do local M=OldM;local clock=GetTime\n'+oracle+'\nend')
    lua.execute('''M=MortoizesRaidFails
function Canon(v)
 if type(v)=='number'and v~=v then return 'number:nan'end
 if type(v)=='table'then local rows={};for k,x in pairs(v)do rows[#rows+1]=Canon(k)..'='..Canon(x)end;table.sort(rows);return '{'..table.concat(rows,';')..'}'end
 return type(v)..':'..tostring(v)
end
function Compare(event,a)
 local old=OldM:Normalize(42,event,'source','Source',111,'dest','Dest',222,unpack(a,1,a.n or 12))
 local new=M:Normalize(42,event,'source','Source',111,'dest','Dest',222,unpack(a,1,a.n or 12))
 assert(Canon(old)==Canon(new),'changed normalization for '..event)
 return new
end
function Allocate(fn,n)
 collectgarbage('collect');collectgarbage('stop')
 local before=collectgarbage('count')
 for i=1,n do fn(M,42,'SPELL_DAMAGE','source','Source',111,'dest','Dest',222,77846,'Cutter',32,123,7,32,1,2,30,4,5,6)end
 local bytes=(collectgarbage('count')-before)*1024
 collectgarbage('restart');collectgarbage('collect')
 return bytes/n
end
''')
    return lua
