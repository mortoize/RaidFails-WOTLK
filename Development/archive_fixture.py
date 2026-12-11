"""Portable actual own UI/archive/retention chain; no installed-game reads."""
import os
from pathlib import Path
from cleu_fixture import client as core_client
D=Path(__file__).resolve().parent
def client(core_factory=None,loaded_archive=False):
    l=(core_factory or core_client)()
    source=Path(os.environ['MRF_TEST_SOURCE'])if os.environ.get('MRF_TEST_SOURCE')else D.parent/'Source/Mortoizes_RaidFails'
    if not loaded_archive:
        for name in ['StorageCodec','Archive','RaidRuns']:l.execute((source/(name+'.lua')).read_text('utf-8-sig'))
    l.execute('''M=MortoizesRaidFails;Clock=0;Combat=false;DecodedObjects=0;WeakGraph=setmetatable({},{__mode='k'})
function debugprofilestop()Clock=Clock+.5;return Clock end
function InCombatLockdown()return Combat end
ElvUI[1].db={general={fontSize=12}}
M:InitializeStore({}, {},100)
function MakePull(id,n)
 local p={id=id,name=id,boss='Test',mode=4,status='FINAL',result='WIPE',started=1,ended=10,finalized=10,
  epoch=1000,coverage='local_observer',roster={G='Player'},incidents={{id=id..':i',rule='TEST',first=2,last=2,
  affected={G='Player'},playerReviews={},evidence={{time=2,event='SPELL_DAMAGE',amount=17,sourceName='Source',destName='Player'}},
  reviewAudit={}}},timeline={},assignments={},dkp={enabled=false,cap=100}}
 p.large={};for i=1,n or 0 do p.large[i]={value=i,text='payload'}end
 local shared={value=123};p.left=shared;p.right=shared
 return p
end
function ReadTick()
 local f=M.archiveReadWorker
 if f and f.scripts.OnUpdate then f.scripts.OnUpdate(f,.016);return true end
 return false
end
function DrainRead()for i=1,20000 do if not ReadTick()then return i-1 end end;error('read worker stuck')end
function ArchiveTick()
 if M.archiveWorker and M.archiveWorker.scripts.OnUpdate then M.archiveWorker.scripts.OnUpdate(M.archiveWorker,.016)end
 ReadTick()
end
function DrainArchive()for i=1,30000 do if not M.archiveRunning then DrainRead();return end;ArchiveTick()end;error('archive stuck')end
function Cold(n)
 P=MakePull('P',n or 3000);Q=MakePull('Q',0);M.db.history={P,Q};M.selected=P;M.scopeIds=nil;M.scopeAnchor=P
 M:BuildUI();M.window:Hide();assert(M:StartArchive('compact'));DrainArchive()
 assert(P.archiveFormat and Q.archiveFormat and not M.archiveRunning)
 local function watch(codec)
  local read=codec._ReadObject
  codec._ReadObject=function(self,...)
   local value=read(self,...);DecodedObjects=DecodedObjects+1
   if type(value)=='table'then WeakGraph[value]=true end
   return value
  end
  return codec
 end
 if M.NewStorageCodecInstance then
  local factory=M.NewStorageCodecInstance;M.NewStorageCodecInstance=function()return watch(factory())end
 else watch(M.StorageCodec)end
end
function PauseInDecode()
 for i=1,10000 do ReadTick();if DecodedObjects>500 then assert(P.archiveFormat);return end end
 error('did not enter private decoder')
end
function GraphCount()local n=0;for _ in pairs(WeakGraph)do n=n+1 end;return n end
''')
    return l
