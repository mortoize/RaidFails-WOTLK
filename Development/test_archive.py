"""Lossless opt-in history, isolated Lua5.1; no private data or game writes."""
from pathlib import Path
import os,unittest,zipfile
from lupa.lua51 import LuaRuntime
D=Path(__file__).resolve().parent;ROOT=D.parent/'Source'
def env():
    l=LuaRuntime(unpack_returned_tuples=True)
    l.execute('''Now=0;Clock=0;Combat=false;SlashCmdList={MORTOIZESRAIDFAILS=function()end}
      function GetTime()return Now end;function debugprofilestop()Clock=Clock+.01;return Clock end
      function InCombatLockdown()return Combat end
      function CreateFrame()return {shown=false,scripts={},Show=function(s)s.shown=true end,
        Hide=function(s)s.shown=false end,SetScript=function(s,k,f)s.scripts[k]=f end}end''')
    for name in ['Engine.lua','Review.lua','Rules.lua','Catalog.lua']:
        l.execute(read(name))
    l.execute('''M=MortoizesRaidFails
      M.UIScope=function(self)return self.db.history end
      M.Export=function(self,p)return self:Copy(p)end
      M.Print=function(self,s)self.notice=s end
      function pull(id)
        return {id=id,boss='Test',status='FINAL',result='WIPE',started=1,ended=10,
          roster={G='Player'},incidents={{id='i',affected={G='Player'},playerReviews={},
            evidence={{amount=17.25,text='binary\\0and\\255',flag=false}},reviewAudit={{reason='kept'}}}},
          timeline={{time=2.5,event='SPELL_DAMAGE'}},dkp={enabled=false,cap=100}}
      end
    ''')
    l.execute(read('StorageCodec.lua'));l.execute(read('Archive.lua'))
    l.execute('''db={history={pull('p1')},maxPulls=5};assert(M:InitializeStore(db,{},0))
      function step()local f=M.archiveWorker;if f and f.scripts.OnUpdate then f.scripts.OnUpdate(f,.016)end
        local r=M.archiveReadWorker;if r and r.scripts.OnUpdate then r.scripts.OnUpdate(r,.016)end end
      function finish()for i=1,10000 do if not M.archiveRunning then return end;step()end;error('worker did not stop')end
    ''')
    return l
def read(name):
    archive=os.environ.get('MRF_ARCHIVE_ZIP')
    if archive:
        with zipfile.ZipFile(archive)as z:return z.read('Mortoizes_RaidFails/'+name).decode('utf-8-sig')
    return (ROOT/'Mortoizes_RaidFails'/name).read_text('utf-8-sig')
class ArchiveTests(unittest.TestCase):
    def test_compaction_is_opt_in_and_startup_keeps_cold_history_lazy(self):
        l=env();l.execute('''assert(M.archiveWorker==nil and db.schema==1)
          assert(M:StartArchive('compact'));finish();local p=db.history[1]
          assert(rawget(p,'incidents')==nil and p.archiveFormat=='MRFArchive1')
          local payload=p.archivePayload
          assert(M:InitializeStore(db,{},0));assert(p.archivePayload==payload and rawget(p,'incidents')==nil)
          assert(M:HasPendingReview(p) and rawget(p,'incidents')==nil)
          assert(not M.archiveRunning and M.archiveWorker.scripts.OnUpdate==nil)''')
    def test_materialize_preserves_evidence_review_binary_values_and_root_identity(self):
        l=env();l.execute('''local p=db.history[1];local shared={value=123};p.left=shared;p.right=shared
          assert(M:StartArchive('compact'));finish();assert(db.history[1]==p)
          assert(p.incidents[1].evidence[1].amount==17.25)
          assert(p.incidents[1].evidence[1].text=='binary\\0and\\255')
          assert(p.incidents[1].evidence[1].flag==false and p.incidents[1].reviewAudit[1].reason=='kept')
          assert(p.timeline[1].time==2.5 and p.roster.G=='Player' and p.left==p.right and p.left.value==123)
          assert(p.archiveFormat==nil and db.history[1]==p)''')
    def test_corrupt_archive_is_retained_and_export_fails_explicitly(self):
        l=env();l.execute('''assert(M:StartArchive('compact'));finish();local p=db.history[1]
          local original=p.archivePayload;p.archivePayload=original..'broken'
          for i=2,7 do db.history[i]=pull('p'..i)end
          M:TrimHistory();assert(db.history[1]==p)
          local result,why=M:Export(p,true);assert(result==nil and why:find('checksum'))
          assert(p.archivePayload==original..'broken' and p.archiveError)
          assert(M:HasPendingReview(p))
          local scope=M:UIScope();assert(M.uiMessage:find('Original archive retained'))''')
    def test_review_mutation_discards_inflight_job_without_overwriting_data(self):
        l=env();l.execute('''local p=db.history[1];p.large={};for i=1,10000 do p.large[i]={value=i}end
          assert(M:StartArchive('compact'));step();step();assert(M.archiveRunning)
          p.incidents[1].playerReviews.G={decision='INCLUDE',amount=25,reason='changed'};M:Notify()
          finish();assert(p.archiveFormat==nil and p.incidents[1].playerReviews.G.amount==25)
          assert(p.large[10000].value==10000)''')
    def test_combat_cancels_worker_and_expand_restores_without_deleting_pulls(self):
        l=env();l.execute('''local p=db.history[1]
          assert(M:StartArchive('compact'));step();Combat=true;step()
          assert(not M.archiveRunning and not p.archiveFormat and not M:StartArchive('compact'))
          Combat=false;assert(M:StartArchive('compact'));finish()
          assert(p.archiveFormat and M:StartArchive('expand'));finish()
          assert(not p.archiveFormat and #db.history==1 and p.incidents[1].affected.G=='Player')''')
    def test_copy_export_and_pending_reviews_remain_complete(self):
        l=env();l.execute('''for i=2,12 do db.history[i]=pull('p'..i)end
          assert(M:StartArchive('compact'));finish();assert(#db.history==12)
          M:TrimHistory();assert(#db.history==12)
          local p=db.history[1];local x=M:Copy(p)
          assert(x~=p and x.incidents~=p.incidents and x.incidents[1].reviewAudit[1].reason=='kept')
          assert(M:Export(db.history[2],true).timeline[1].event=='SPELL_DAMAGE')''')
    def test_ui_read_is_incremental_and_never_exposes_partial_totals(self):
        l=env();l.execute('''local p=db.history[1];p.large={};for i=1,3000 do p.large[i]={value=i}end
          assert(M:StartArchive('compact'));finish()
          function debugprofilestop()Clock=Clock+.5;return Clock end
          assert(#M:UIScope()==0 and M.archiveUILoading and p.archiveFormat)
          local frames=0;repeat step();frames=frames+1 until not M.archiveReadWorker.scripts.OnUpdate
          assert(frames>1 and frames<10000 and #M:UIScope()==1 and not M.archiveUILoading)
          assert(p.large[3000].value==3000 and not p.archiveFormat)''')
    def test_closed_external_correction_does_not_decode_cold_pull(self):
        l=env();l.execute('''local p=db.history[1];p.finalized=10
          p.externalEvents={['T:e']={revision=1,rule='EXT:T:r',incident=p.incidents[1]}}
          M.incidentSources={T={version='test',rules={r={en='Test'}}}}
          Now=100;assert(M:StartArchive('compact'));finish();assert(p.archiveFormat)
          local ok,why=M:PublishExternalIncident({apiVersion=2,sourceId='T',ruleId='r',eventId='e',revision=2,result='MISSED',pullId=p.id,occurredAt=2})
          assert(ok==nil and why=='correction_window_closed')
          assert(p.archiveFormat and rawget(p,'incidents')==nil and rawget(p,'externalEvents')==nil)''')
    def test_recent_final_pull_remains_hot_through_correction_window(self):
        l=env();l.execute('''local p=db.history[1];p.finalized=10;Now=40
          assert(M:StartArchive('compact'));finish();assert(not p.archiveFormat and #p.incidents==1)
          Now=40.001;assert(M:StartArchive('compact'));finish();assert(p.archiveFormat)''')
    def test_resolved_cold_review_status_is_truthful_but_retention_is_conservative(self):
        l=env();l.execute('''db.history={};for i=1,7 do local p=pull('p'..i);p.reviewArchived=true;db.history[i]=p end
          assert(M:StartArchive('compact'));finish()
          for _,p in ipairs(db.history)do assert(p.archiveFormat and not M:HasPendingReview(p) and rawget(p,'incidents')==nil)end
          M:TrimHistory();assert(#db.history==7)''')
if __name__=='__main__':unittest.main(verbosity=2)
