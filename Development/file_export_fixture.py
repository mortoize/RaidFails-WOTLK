"""Actual export/archive/UI chain with a controlled file backend on both VMs."""
from pathlib import Path
import importlib,os
import export_fixture,cleu_fixture
HERE=Path(__file__).resolve().parent

def client(engine='lua51',full_toc=True,native=False):
    ctor=importlib.import_module('lupa.'+engine).LuaRuntime
    export_fixture.LuaRuntime=cleu_fixture.LuaRuntime=ctor
    v=export_fixture.client(full_toc=full_toc)
    source=Path(os.environ.get('MRF_TEST_SOURCE',HERE.parent/'Source/Mortoizes_RaidFails'))
    if not v.eval('M.ExportSelectionToFile~=nil'):
        v.execute((source/'FileExportIO.lua').read_bytes())
        v.execute((source/'FileExportWork.lua').read_bytes())
    v.execute('''function FileTick()
 ReadTick();local f=M.fileExportWorker
 if f and f.scripts.OnUpdate then f.scripts.OnUpdate(f,.016);return true end
 return false
end
function DrainFile()
 for i=1,30000 do if not FileTick()then return i-1 end end;error('file export stuck')
end
function AwaitFileWrite()
 for i=1,10000 do FileTick();if LastAPI and LastAPI.pending and LastAPI.kind=='write'then return end end
 error('did not enter pending write')
end
function CopyLines()
 local rows={};for i,p in ipairs(M:ArchiveExportScope())do
  if i>1 then rows[#rows+1]=''end
  M:WriteExportLines(p,function(text)rows[#rows+1]=tostring(text)end,true)
 end;return table.concat(rows,'\\n')
end''')
    if native:return v
    v.execute('''FileOutputs={};FileStages={};CreatedAPIs={};FactoryCalls=0;OpenCollisions=0;PollDelay=0
function M:CreateFileExportBackend()
 FactoryCalls=FactoryCalls+1;if FactoryMode=='unavailable'then return nil,'unavailable'end
 local api={maxFile=TestMaxFile or 67108864,pid=123,maxChunk=0,writeCount=0,readCount=0,freeCount=0,commits=0,discards=0}
 CreatedAPIs[#CreatedAPIs+1]=api;LastAPI=api
 function api:Now()return 0 end
 function api:Open(token)
  if OpenCollisions>0 then OpenCollisions=OpenCollisions-1;return nil,'exists'end
  if Failure=='open'then return nil,5 end
  self.token=token;self.data='';self.memory=true;FileStages[token]=self;return true
 end
 function api:Write(text,offset)
  assert(not self.pending and not self.closed and #text<=32768 and offset==#self.data)
  if Failure=='write'then return 'error',112 end
  self.pending=true;self.kind='write';self.text=text;self.n=#text;self.delay=PollDelay
  self.maxChunk=math.max(self.maxChunk,#text);self.writeCount=self.writeCount+1;return 'pending'
 end
 function api:Read(n,offset)
  assert(not self.pending and not self.closed and n<=32768)
  if Failure=='read'then return 'error',5 end
  self.pending=true;self.kind='read';self.text=self.data:sub(offset+1,offset+n);self.n=n;self.delay=PollDelay
  self.readCount=self.readCount+1;return 'pending'
 end
 function api:Poll()
  assert(self.pending and self.memory)
  if self.delay>0 then self.delay=self.delay-1;return 'pending'end
  self.pending=false
  if self.cancelRequested and not CompletionWins then return 'error',995 end
  if self.kind=='write'then self.data=self.data..self.text end
  return 'complete',Failure=='short'and(self.n-1)or self.n
 end
 function api:ReadText(n)
  assert(not self.pending and self.memory)
  if Failure=='corrupt'then return string.rep('!',n)end
  return self.text
 end
 function api:Length()return Failure=='length'and(#self.data+1)or #self.data end
 function api:Commit()
  assert(not self.pending and not self.closed and self.memory)
  if Failure=='commit'or Failure=='close'then return nil,5 end
  self.commits=self.commits+1;self.closed=true;self.memory=false;self.freeCount=self.freeCount+1
  FileStages[self.token]=nil;FileOutputs[#FileOutputs+1]=self.data
  return true,'MortoizeData/Mortoizes_RaidFails/Exports/synthetic.txt'
 end
 function api:Cancel()self.cancelRequested=true;return true,0 end
 function api:Discard()
  assert(not self.pending,'freed pending IO');self.discards=self.discards+1
  if Failure=='close'then return nil,5 end
  self.closed=true;if self.memory then self.memory=false;self.freeCount=self.freeCount+1 end
  if self.token then FileStages[self.token]=nil end;return true
 end
 function api:Shutdown()
  self.shutdown=true
  if self.pending or Failure=='close'then self.retainedUntilProcessExit=true;return nil,'retained'end
  return self:Discard()
 end
 return api
end''')
    return v
