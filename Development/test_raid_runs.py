"""Whole-run retention uses real Lua engine and persistent reload state."""
from pathlib import Path
import os,unittest,zipfile
from lupa.lua51 import LuaRuntime
ROOT=Path(__file__).resolve().parents[1]/'Source/Mortoizes_RaidFails'
def read(name):
    if os.environ.get('MRF_ARCHIVE_ZIP'):
        with zipfile.ZipFile(os.environ['MRF_ARCHIVE_ZIP']) as z:return z.read('Mortoizes_RaidFails/'+name).decode('utf-8-sig')
    return (ROOT/name).read_text('utf-8-sig')
def env():
    l=LuaRuntime(unpack_returned_tuples=True)
    l.execute('''Now=0;Group=25;function GetTime()return Now end
      function GetNumRaidMembers()return Group end;function InCombatLockdown()return false end
      function CreateFrame()return {SetScript=function()end,Show=function()end,Hide=function()end}end
      SlashCmdList={MORTOIZESRAIDFAILS=function()end}''')
    for f in ['Engine.lua','Review.lua','Rules.lua','Catalog.lua','StorageCodec.lua','Archive.lua','RaidRuns.lua']:l.execute(read(f))
    l.execute('''M=MortoizesRaidFails;M.bossRaid={A="ICC",B="ICC",C="RS"}
      M.EnsureRaidPack=function()return true end;M.AfterEncounter=function()end
      db={rules={kept={dkp=17}},enabled=true};assert(M:InitializeStore(db,{},0));M:ObserveRaidWorld('PLAYER_ENTERING_WORLD')
      function pull(b)Now=Now+1;assert(M:Start({boss=b or 'A',epoch=1000+Now,observer='G'},Now));return db.current end
      function finish()M:End('WIPE',Now);M:Finalize(Now+3)end
    ''')
    return l
class RaidRunTests(unittest.TestCase):
    def test_idle_without_an_active_run_does_not_poll_group_or_notify_ui(self):
        l=env();l.execute('''local polls,notices=0,0
          GetNumRaidMembers=function()polls=polls+1;return 0 end
          M.Notify=function()notices=notices+1 end
          for n=1,1000 do M:TickRaidRun(n)end
          assert(polls==0 and notices==0)''')
    def test_group_disbanded_during_disconnect_closes_only_after_world_ready_and_grace(self):
        l=env();l.execute('''pull();finish();local id=db.raidRuns.active
          assert(M:InitializeStore(db,{},10));Group=0
          M:TickRaidRun(20);M:TickRaidRun(100);assert(db.raidRuns.active==id)
          M:ObserveRaidWorld('PLAYER_ENTERING_WORLD');M:TickRaidRun(101)
          M:TickRaidRun(130.9);assert(db.raidRuns.active==id)
          M:ObserveRaidWorld('PLAYER_LEAVING_WORLD');M:TickRaidRun(200)
          assert(db.raidRuns.active==id)
          M:ObserveRaidWorld('PLAYER_ENTERING_WORLD');M:TickRaidRun(201);M:TickRaidRun(231)
          assert(db.raidRuns.active==nil and db.raidRuns.runs[id].reason=='left_raid')''')
    def test_one_and_three_raids_keep_every_pull_and_prune_whole_runs(self):
        l=env();l.execute('''M:SetRaidRetention(1);local first
          for n=1,205 do local p=pull(n%2==0 and 'A' or 'B');first=first or p.runId;assert(p.runId==first);finish()end
          assert(#db.history==205);assert(M:CloseRaidRun(Now))
          local p=pull('A');assert(p.runId~=first and #db.history==0);finish()
          M:SetRaidRetention(3)
          for n=1,4 do assert(M:CloseRaidRun(Now));pull();finish()end
          assert(#db.history==3 and #db.raidRuns.order==3)
          for _,p in ipairs(db.history)do assert(db.raidRuns.runs[p.runId])end''')
    def test_reload_and_corpse_outside_instance_keep_the_same_run(self):
        l=env();l.execute('''local p=pull();local id=p.runId
          assert(M:InitializeStore(db,{},5));assert(db.history[1].result=='INTERRUPTED')
          Group=0;M:TickRaidRun(50);M:TickRaidRun(100);assert(db.raidRuns.active==id)
          Group=25;M:TickRaidRun(101);local next=pull('B');assert(next.runId==id)
          assert(not M:CloseRaidRun(102));finish();assert(#db.history==2)''')
    def test_group_leave_grace_and_instance_change_define_boundaries(self):
        l=env();l.execute('''pull();finish();M:TickRaidRun(1);local old=db.raidRuns.active
          Group=0;M:TickRaidRun(10);M:TickRaidRun(39.99);assert(db.raidRuns.active==old)
          M:TickRaidRun(40);assert(db.raidRuns.active==nil)
          pull();finish();local next=db.raidRuns.active;pull('C');assert(db.current.runId~=next)
          assert(db.raidRuns.runs[next].reason=='raid_changed')''')
    def test_migration_drops_only_legacy_history_and_preserves_interrupted_current(self):
        l=env();l.execute('''db.raidRunVersion=nil;db.history={{id='old',incidents={proof=true}}}
          db.current={id='current',raidKey='ICC',status='ACTIVE',observer='G',epoch=11,started=11}
          assert(M:InitializeStore(db,{keep=1},12));assert(db.schema==3 and db.removedLegacyPulls==1)
          assert(db.rules.kept.dkp==17 and #db.history==1 and db.history[1].id=='current')
          assert(db.history[1].runId==db.raidRuns.active)
          assert(M:InitializeStore(db,{},13));assert(db.removedLegacyPulls==1 and #db.history==1)''')
    def test_archive_headers_are_pruned_without_reading_evidence_or_stale_workers(self):
        l=env();l.execute('''M:SetRaidRetention(1);local p=pull();finish();local id=p.runId
          db.history[1]=setmetatable({runId=id,archiveFormat='MRFArchive1',archivePending=true},
            {__index=function()error('cold payload must not be read')end})
          assert(M:CloseRaidRun(Now));local cancelled=0
          M.StopArchive=function()cancelled=cancelled+1 end
          pull();assert(#db.history==0 and cancelled==1 and db.current.runId~=id)''')
    def test_failed_pull_creates_no_run_and_invalid_limits_are_bounded(self):
        l=env();l.execute('''db.enabled=false;assert(not M:Start({boss='A'},1));assert(#db.raidRuns.order==0)
          for _,v in ipairs({-2,0,1.9,4,0/0,math.huge})do M:SetRaidRetention(v);assert(db.maxRaids>=1 and db.maxRaids<=3)end
          db.enabled=true;pull();local id=db.current.runId;M:SetRaidRetention(1)
          assert(db.raidRuns.active==id and db.current.runId==id)
          local future={schema=99,history={{keep=true}}};assert(not M:InitializeStore(future,{},1));assert(#future.history==1)''')
if __name__=='__main__':unittest.main()
