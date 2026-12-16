"""Actual archive request owners, source identity and private graph lifetime."""
import hashlib,os,unittest
from pathlib import Path
from archive_fixture import client

class ArchiveInterestTests(unittest.TestCase):
    def setUp(self):self.l=client()
    def test_new_visible_selection_preempts_obsolete_large_ui_read(self):
        self.l.execute('''Cold();M:ShowUI('EVENTS');ReadTick();assert(P.archiveFormat)
          M:SetUIScope({Q});M:RefreshUI();for i=1,8 do ReadTick()end
          assert(not Q.archiveFormat and P.archiveFormat and M:UIScope()[1]==Q)
          DrainRead();assert(P.archiveFormat and not M.archiveUILoading)''')
    def test_hide_abandons_ui_only_read_and_reopen_starts_fresh(self):
        self.l.execute('''Cold();M:ShowUI('EVENTS');PauseInDecode();M.window:Hide();DrainRead()
          assert(P.archiveFormat and not rawget(P,'incidents'))
          M:ShowUI('EVENTS');assert(M.archiveUILoading);DrainRead();M:RefreshUI()
          assert(not P.archiveFormat and M:UIScope()[1]==P and P.large[3000].value==3000)''')
    def test_explicit_interest_survives_ui_hide_and_preserves_shared_graph(self):
        self.l.execute('''Cold();M:ShowUI('EVENTS');ReadTick();M:QueueHistoryRead(P)
          M.window:Hide();DrainRead()
          assert(not P.archiveFormat and P.left==P.right and P.left.value==123 and P.large[3000].value==3000)''')
    def test_explicit_expand_yields_to_current_ui_then_finishes_after_hide(self):
        self.l.execute('''Cold();assert(M:StartArchive('expand'));ArchiveTick();ReadTick()
          M:SetUIScope({Q});M:ShowUI('EVENTS');for i=1,8 do ReadTick()end
          assert(not Q.archiveFormat and P.archiveFormat)
          M.window:Hide();DrainArchive();assert(not P.archiveFormat and M.archiveLastResult=='complete')''')
    def test_show_main_replaces_pending_after_review_interest(self):
        self.l.execute('''Cold();M:ShowAfterEncounter(P);ReadTick();assert(M.archivePendingAfter==P)
          M:SetUIScope({Q});M:ShowUI('EVENTS');for i=1,8 do ReadTick()end
          assert(not Q.archiveFormat and P.archiveFormat and not M.archivePendingAfter)
          M:RefreshPresentationState();assert(not M.afterWindow or not M.afterWindow:IsShown())''')
    def test_changed_checksum_during_private_decode_never_publishes_old_graph(self):
        self.l.execute('''Cold();M:QueueHistoryRead(P);PauseInDecode()
          local payload=P.archivePayload;P.archiveChecksum=P.archiveChecksum+1;DrainRead()
          assert(P.archiveFormat and P.archivePayload==payload and not rawget(P,'incidents')and not P.archiveError)''')
    def test_changed_scalar_header_or_fields_identity_preserves_new_source(self):
        for field in ('name','archiveFields'):
            with self.subTest(field=field):
                v=client();v.globals().Field=field
                v.execute('''Cold();M:QueueHistoryRead(P);PauseInDecode()
                  if Field=='name'then P.name='corrected header'else P.archiveFields=M:Copy(P.archiveFields)end
                  DrainRead();assert(P.archiveFormat and not rawget(P,'incidents')and not P.archiveError)
                  if Field=='name'then assert(P.name=='corrected header')end''')
    def test_changed_payload_requires_a_fresh_request_and_never_uses_partial_old_result(self):
        self.l.execute('''Cold();M:QueueHistoryRead(P);PauseInDecode();local original=P.archivePayload
          P.archivePayload=original..'broken';DrainRead();assert(P.archivePayload==original..'broken'and P.archiveFormat)
          P.archivePayload=original;M:QueueHistoryRead(P);DrainRead()
          assert(not P.archiveFormat and P.large[3000].value==3000)''')
    def test_db_replacement_and_root_removal_cancel_without_materialization(self):
        for kind in ('db','history','root'):
            with self.subTest(kind=kind):
                v=client();v.globals().Kind=kind
                v.execute('''Cold();M:QueueHistoryRead(P);PauseInDecode()
                  if Kind=='db'then local db={};for k,x in pairs(M.db)do db[k]=x end;M.db=db
                  elseif Kind=='history'then M.db.history={P,Q}else M.db.history={Q}end
                  DrainRead();assert(P.archiveFormat and not rawget(P,'incidents')and not P.archiveError)''')
    def test_cancelled_private_graph_is_collected(self):
        self.l.execute('''Cold();M:ShowUI('EVENTS');PauseInDecode();assert(GraphCount()>0)
          M.window:Hide();DrainRead();collectgarbage('collect');collectgarbage('collect')
          assert(GraphCount()==0 and P.archiveFormat)''')
    def test_synchronous_other_pull_read_cannot_corrupt_yielded_reader(self):
        self.l.execute('''Cold();M:QueueHistoryRead(P);PauseInDecode()
          assert(M:MaterializeHistory(Q)==Q and Q.left==Q.right)
          DrainRead();assert(not P.archiveFormat and not P.archiveError and P.left==P.right and P.large[3000].value==3000)''')
    def test_independent_codec_reference_tables_survive_interleaved_decoders(self):
        self.l.execute('''local factory=M.NewStorageCodecInstance or function()return setmetatable({},{__index=M.StorageCodec})end
          local a,b=factory(),factory();local shared={value='shared'};local source={}
          for n=1,20 do source[n]={name='repeated name',first=shared,second=shared}end
          local payload=M.StorageCodec:Serialize(source);local other=M.StorageCodec:Serialize({name='different',t={1,2,3}})
          local read=a._ReadObject;a._ReadObject=function(self,...)coroutine.yield();return read(self,...)end
          local co=coroutine.create(function()return a:DeserializeValue(payload)end);local result
          for n=1,10000 do
           local ok,value=coroutine.resume(co);assert(ok,value)
           if coroutine.status(co)=='dead'then result=value;break end
           local ok,value=b:Deserialize(other);assert(ok and value.name=='different')
          end
          assert(result and #result==20)
          for n=1,20 do assert(result[n].name=='repeated name'and result[n].first==result[n].second and result[n].first.value=='shared')end''')
    def test_codec_body_outside_owned_writer_hook_is_unchanged(self):
        source=Path(os.environ['MRF_TEST_SOURCE'])if os.environ.get('MRF_TEST_SOURCE')else Path(__file__).parent.parent/'Source/Mortoizes_RaidFails'
        text=(source/'StorageCodec.lua').read_text('utf-8-sig')
        prefix='-- Each owned archive job needs independent closure-local reference tables.\nlocal function newCodec()\n'
        suffix='return LibSerialize\nend\nMortoizesRaidFails.NewStorageCodecInstance = newCodec\nMortoizesRaidFails.StorageCodec = newCodec()\nreturn MortoizesRaidFails.StorageCodec\n'
        self.assertTrue(prefix in text and text.endswith(suffix))
        text=prefix+text.split(prefix,1)[1]
        hook='    if createBufferWriter then\n        local write,flush=createBufferWriter()\n        if write then return write,flush end\n    end\n'
        self.assertEqual(text.count(hook),1)
        text=text.replace(hook,'',1)
        self.assertEqual(hashlib.sha256(text[len(prefix):-len(suffix)].encode()).hexdigest(),'021dd4bd0af9ae57783afc67ba023aba16d73854691a307590e6e6d207c070b1')
    def test_invalid_archive_headers_are_retained_with_explicit_error(self):
        for field in ('archiveFields','archivePayload','archiveFormat'):
            with self.subTest(field=field):
                v=client();v.globals().Field=field
                v.execute('''Cold();P[Field]=42;M:QueueHistoryRead(P);DrainRead()
                  assert(P.archiveFormat and P.archiveError and not rawget(P,'incidents'))''')
    def test_in_place_field_mask_change_cancels_the_captured_source(self):
        self.l.execute('''Cold();M:QueueHistoryRead(P);PauseInDecode()
          P.archiveFields.extra=true;DrainRead()
          assert(P.archiveFormat and not P.archiveError and not rawget(P,'incidents'))''')
    def test_full_explicit_queue_reserves_current_interest_and_expand_retries_capacity(self):
        self.l.execute('''Cold(30000)
          M.db.history={P}
          for n=1,205 do M.db.history[#M.db.history+1]=MakePull('Q:'..n,0)end
          assert(M:StartArchive('compact'));DrainArchive()
          assert(M:StartArchive('expand'))
          -- Fill explicit requests while the large first read stays private.
          for n=1,201 do M.archiveWorker.scripts.OnUpdate(M.archiveWorker,.016)end
          M.selected=M.db.history[202];M.scopeAnchor=M.selected;M.scopeIds=nil;M:ShowUI('EVENTS')
          for n=1,8 do ReadTick()end
          assert(not M.selected.archiveFormat and P.archiveFormat and M.ArchiveReadDiagnostics.peakJobs<=201)
          M.window:Hide();DrainArchive()
          for _,p in ipairs(M.db.history)do assert(not p.archiveFormat and p.incidents[1].id)end
          assert(M.archiveLastResult=='complete')''')
    def test_expand_keeps_requesting_remaining_pulls_when_main_window_is_open(self):
        self.l.execute('''Cold();assert(M:StartArchive('expand'));ArchiveTick()
          M:SetUIScope({Q});M:ShowUI('EVENTS')
          for n=1,8 do ArchiveTick()end
          assert(M.archiveRunning and not Q.archiveFormat and P.archiveFormat)
          DrainArchive();assert(not P.archiveFormat and not Q.archiveFormat and M.window:IsShown()and M.archiveLastResult=='complete')''')
    def test_preempted_explicit_intent_restarts_with_only_one_partial_graph(self):
        self.l.execute('''Cold();M:QueueHistoryRead(P);PauseInDecode()
          local old=setmetatable({},{__mode='k'});for graph in pairs(WeakGraph)do old[graph]=true end
          assert(next(old));M:SetUIScope({Q});M:ShowUI('EVENTS');ReadTick()
          assert(not Q.archiveFormat and P.archiveFormat and M.ArchiveReadDiagnostics.restarts==1)
          collectgarbage('collect');collectgarbage('collect');assert(next(old)==nil)
          M.window:Hide();DrainRead();assert(not P.archiveFormat and P.large[3000].value==3000)''')
    def test_completed_warm_read_reuses_native_root_without_new_job(self):
        self.l.execute('''Cold();M:QueueHistoryRead(Q);DrainRead()
          local started=M.ArchiveReadDiagnostics.started
          M:SetUIScope({Q});M:ShowUI('EVENTS');for n=1,20 do M:RefreshUI()end
          assert(M:UIScope()[1]==Q and not Q.archiveFormat and M.ArchiveReadDiagnostics.started==started)''')
    def test_source_or_interest_changed_inside_final_resume_is_revalidated(self):
        for change in ('header','hide'):
            with self.subTest(change=change):
                v=client();v.globals().Change=change
                v.execute('''Cold();local factory=M.NewStorageCodecInstance
                  M.NewStorageCodecInstance=function()
                   local codec=factory();local read=codec.DeserializeValue
                   codec.DeserializeValue=function(self,...)
                    local value=read(self,...)
                    if Change=='header'then P.name='changed inside decoder'else M.window:Hide()end
                    return value
                   end
                   return codec
                  end
                  if Change=='header'then M:QueueHistoryRead(P)else M:ShowUI('EVENTS')end
                  DrainRead();assert(P.archiveFormat and not rawget(P,'incidents')and not P.archiveError)
                  if Change=='header'then assert(P.name=='changed inside decoder')end''')
    def test_compactor_and_expand_controller_cancel_on_source_replacement(self):
        for action in ('compact','expand'):
            with self.subTest(action=action):
                v=client();v.globals().Action=action
                v.execute('''Cold()
                  if Action=='compact'then assert(M:MaterializeHistory(P))end
                  assert(M:StartArchive(Action));ArchiveTick();ArchiveTick()
                  WeakDB=setmetatable({M.db},{__mode='v'});
                  (function()local db={};for k,value in pairs(M.db)do db[k]=value end;db.history={P,Q};M.db=db end)()
                  ArchiveTick();collectgarbage('collect');collectgarbage('collect')
                  assert(not M.archiveRunning and M.archiveLastResult:find('source changed',1,true))
                  assert(WeakDB[1]==nil,'finished controller retained its old database')
                  if Action=='compact'then assert(not P.archiveFormat and P.large[3000].value==3000)
                  else assert(P.archiveFormat and not rawget(P,'incidents'))end''')
    def test_unchanged_nan_scalar_does_not_invalidate_a_valid_cold_source(self):
        self.l.execute('''Cold();assert(M:MaterializeHistory(P));P.unknown=0/0
          assert(M:StartArchive('compact'));DrainArchive();assert(P.archiveFormat)
          M:QueueHistoryRead(P);DrainRead()
          assert(not P.archiveFormat and P.unknown~=P.unknown and not P.archiveError)''')
    def test_combat_and_current_pull_pause_without_losing_explicit_request(self):
        self.l.execute('''Cold();M:QueueHistoryRead(P);ReadTick();local count=DecodedObjects
          Combat=true;for i=1,10 do ReadTick()end;assert(P.archiveFormat and DecodedObjects==count)
          Combat=false;M.db.current={id='live'};for i=1,10 do ReadTick()end;assert(P.archiveFormat and DecodedObjects==count)
          M.db.current=nil;DrainRead();assert(not P.archiveFormat)''')
    def test_corrupt_mixed_selection_stays_atomic_and_can_recover_to_valid_scope(self):
        self.l.execute('''Cold();P.archiveChecksum=0;M:SetUIScope({P,Q});M:ShowUI('OVERVIEW');DrainRead();M:RefreshUI()
          assert(P.archiveFormat and P.archiveError and #M:UIScope()==0 and M.archiveUIUnavailable)
          assert(not M.finishButton:IsEnabled()and not M.closeEncounter:IsShown())
          M:SetUIScope({Q});M:RefreshUI();DrainRead();M:RefreshUI()
          assert(not M.archiveUIUnavailable and M:UIScope()[1]==Q)''')
    def test_stop_inside_resume_does_not_consume_a_replacement_request(self):
        self.l.execute('''Cold();M:QueueHistoryRead(P);local timer=debugprofilestop;local count=0
          debugprofilestop=function()
           count=count+1;if count==3 then M:StopArchive();M:QueueHistoryRead(Q)end
           return timer()
          end
          ReadTick();debugprofilestop=timer;DrainRead()
          assert(P.archiveFormat and not Q.archiveFormat and Q.incidents[1].id=='Q:i')''')
    def test_native_retention_prune_cancels_pending_after_and_reader(self):
        self.l.execute('''Cold();M:ShowAfterEncounter(P);PauseInDecode()
          M.db.raidRuns={serial=0,order={},runs={},active=nil};M:TrimHistory()
          DrainRead();assert(P.archiveFormat and not M.archivePendingAfter and not M.deferredAfterReview)''')

if __name__=='__main__':unittest.main(verbosity=2)
