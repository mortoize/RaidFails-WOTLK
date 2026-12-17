"""Actual RF ingress/rules/evidence and adversarial unit binding regressions."""
import hashlib,json,unittest
from wrath_helper_fixture import D,ENGINES,client,payload

class WrathCorrectnessTests(unittest.TestCase):
    def run_lua(self,code,standalone=False):
        for engine in ENGINES:
            with self.subTest(engine=engine):
                l=client(engine,standalone);l.execute(code)

    def test_empty_ingress_drops_before_normalize(self):
        self.run_lua('''TankPull();local calls=0;local old=M.Normalize
M.Normalize=function(self,...)calls=calls+1;return old(self,...)end
M.frame.scripts.OnEvent(M.frame,'COMBAT_LOG_EVENT_UNFILTERED')
assert(calls==0 and #M.db.current.incidents==0);Damage();assert(calls==1 and #M.db.current.incidents==1)''')

    def test_stable_actual_tank_incident_and_defensive_evidence(self):
        self.run_lua('''TankPull();Buffs.P1={{'Defensive',nil,nil,nil,nil,nil,110,nil,nil,nil,48707}};Damage()
local p=M.db.current;local i=p.incidents[1];local s=i.mechanicPlayers.P1
assert(s.state=='EXPECTED'and s.tankGUID=='P1'and s.tankSourceGUID==SourceGUID)
assert(#s.defensives==1 and s.defensives[1].spellId==48707)
assert(i.verdict=='OBSERVATION'and i.review=='PENDING'and i.evidence[1].mechanic.state=='EXPECTED')
assert(M:Preview(p).total==0 and not M:Preview(p).eligible)''')

    def test_role_assignment_rebind_is_unknown(self):
        self.run_lua('''TankPull();GetPartyAssignment=function()GUID.raid1='P2';return true end
local role,via=M:MechanicRole('P1');assert(role==nil and via=='Role unavailable')''')

    def test_role_assigned_group_result_and_false_are_guarded(self):
        for answer in ['TANK','HEALER','DAMAGER']:
            self.run_lua("TankPull();GetPartyAssignment=function()return false end;UnitGroupRolesAssigned=function()GUID.raid1='P2';return'"+answer+"'end;assert(M:MechanicRole('P1')==nil)")

    def test_stable_non_tank_false_and_missing_role_nil_stay_distinct(self):
        self.run_lua('''TankPull();assert(M:MechanicRole('P2')==false)
GetPartyAssignment=nil;UnitGroupRolesAssigned=nil;assert(M:MechanicRole('P1')==nil)''')

    def test_defensive_query_rebind_at_termination_discards_partial_list(self):
        self.run_lua('''TankPull();UnitBuff=function(_,index)
if index==1 then return'Defensive',nil,nil,nil,nil,nil,110,nil,nil,nil,48707 end
GUID.raid1='P2';return nil end
assert(M:MechanicDefensives('P1')==nil)''')

    def test_defensive_limit_exit_also_checks_binding(self):
        self.run_lua('''TankPull();local calls=0;UnitBuff=function(_,index)calls=calls+1;if index==8 then GUID.raid1='P2'end
return'Defensive',nil,nil,nil,nil,nil,110,nil,nil,nil,48707 end
assert(M:MechanicDefensives('P1')==nil and calls==8)''')

    def test_defensive_whitelist_empty_and_owned_result_keep_contract(self):
        self.run_lua('''TankPull();assert(#M:MechanicDefensives('P1')==0)
Buffs.P1={{'Other',nil,nil,nil,nil,nil,111,nil,nil,nil,133},{'Defensive',nil,nil,nil,nil,nil,112,nil,nil,nil,48707}}
local a=M:MechanicDefensives('P1');local b=M:MechanicDefensives('P1')
assert(#a==1 and a[1].expires==112 and a~=b and a[1]~=b[1]);b[1].expires=0;assert(a[1].expires==112)''')

    def test_threat_participant_rebind_discards_tank_and_blocks_old_fallback(self):
        self.run_lua('''TankPull();UnitDetailedThreatSituation=function(unit)if GUID[unit]=='P1'then GUID[unit]='P2';return true,3 end;return false,1 end
local tank,observed=M:ReadMechanicTank(SourceGUID,nil,now);assert(tank==nil and observed==true)''')

    def test_threat_source_rebind_discards_tank(self):
        self.run_lua('''TankPull();UnitDetailedThreatSituation=function()GUID.target=Npc(99999);return true,3 end
local tank,observed=M:ReadMechanicTank(SourceGUID,nil,now);assert(tank==nil and observed==true)''')

    def test_threat_role_subquery_cannot_rebind_mob_after_threat_read(self):
        self.run_lua('''TankPull();GetPartyAssignment=function()GUID.target=Npc(99999);return true end
local tank,observed=M:ReadMechanicTank(SourceGUID,nil,now);assert(tank==nil and observed==true)''')

    def test_previously_found_tank_rebind_in_later_participant_query_is_rejected(self):
        self.run_lua('''TankPull();local first,calls;calls=0;GetPartyAssignment=function()return true end
UnitDetailedThreatSituation=function(unit)calls=calls+1;if not first then first=unit;return true,3 end
GUID[first]='REBOUND';return true,1 end
local tank,observed=M:ReadMechanicTank(SourceGUID,nil,now)
assert(calls>=2 and tank==nil and observed==true)''')

    def test_actual_incident_uses_unknown_when_earlier_tank_rebinds_later(self):
        self.run_lua('''TankPull();local units=M:MechanicUnits();local firstGUID,firstUnit=next(units)
local dest=firstGUID=='P1'and'P2'or'P1'
GetPartyAssignment=function(_,unit)return GUID[unit]==firstGUID end;UnitGroupRolesAssigned=function()return'DAMAGER'end
UnitDetailedThreatSituation=function(unit)if unit==firstUnit then return true,3 end;GUID[firstUnit]='REBOUND';return true,1 end
local args=RoutePacket('SPELL_DAMAGE',TankSpell,SourceGUID,dest)
M.frame.scripts.OnEvent(M.frame,'COMBAT_LOG_EVENT_UNFILTERED',unpack(args,1,args.n))
local i=M.db.current.incidents[1];assert(i.mechanicPlayers[dest].state=='UNKNOWN'and i.evidence[1].mechanic.state=='UNKNOWN')''')

    def test_ambiguous_tanks_remain_unknown(self):
        self.run_lua('''TankPull();GetPartyAssignment=function()return true end;UnitDetailedThreatSituation=function()return true,3 end
local tank,observed=M:ReadMechanicTank(SourceGUID,nil,now);assert(tank==nil and observed==true)''')

    def test_defensive_role_and_threat_context_reset_discard_old_query(self):
        for query,hook,body in [
            ("M:MechanicDefensives('P1')",'UnitBuff',"M:ResetMechanicContext();return nil"),
            ("M:MechanicRole('P1')",'GetPartyAssignment',"M:ResetMechanicContext();return true"),
            ("M:ReadMechanicTank(SourceGUID,nil,now)",'UnitDetailedThreatSituation',"M:ResetMechanicContext();return true,3")]:
            self.run_lua('TankPull();'+hook+'=function()'+body+' end;assert('+query+'==nil)')

    def test_world_and_roster_epochs_discard_inflight_read(self):
        for event in ['PLAYER_ENTERING_WORLD','PLAYER_LEAVING_WORLD','ZONE_CHANGED_NEW_AREA','RAID_INSTANCE_WELCOME','RAID_ROSTER_UPDATE']:
            self.run_lua("TankPull();GetPartyAssignment=function()M.frame.scripts.OnEvent(M.frame,'"+event+"');return true end;assert(M:MechanicRole('P1')==nil)")

    def test_world_gap_clears_live_query_context_but_preserves_pull_evidence(self):
        self.run_lua('''TankPull();Damage();local p=M.db.current;local old=M.mechanicLive
M.mechanicLive.pins.old={};M.mechanicLive.auras.P1={at=now,sourceGUID='P2'}
M.frame.scripts.OnEvent(M.frame,'PLAYER_LEAVING_WORLD')
assert(M.db.current==p and #p.incidents==1 and p.incidents[1].evidence[1].amount==100)
assert(M.mechanicLive~=old and next(M.mechanicLive.tanks)==nil and next(M.mechanicLive.pins)==nil and next(M.mechanicLive.auras)==nil)''')

    def test_actual_damage_pipeline_retains_unknown_when_threat_binding_lost(self):
        self.run_lua('''TankPull();M.mechanicLive.tanks[SourceGUID]={guid='P1',at=now,sourceGUID=SourceGUID}
UnitDetailedThreatSituation=function()GUID.target=Npc(99999);return true,3 end;Damage()
local i=M.db.current.incidents[1];assert(i.mechanicPlayers.P1.state=='UNKNOWN')
assert(i.evidence[1].mechanic.state=='UNKNOWN'and i.verdict=='OBSERVATION'and i.review=='PENDING')''')

    def test_actual_damage_pipeline_never_stores_rebound_defensive(self):
        self.run_lua('''TankPull();M.db.current.mechanicAssignments[TankRule]={P1=true}
UnitBuff=function(_,n)if n==1 then return'Defensive',nil,nil,nil,nil,nil,110,nil,nil,nil,48707 end;GUID.raid1='P2';return nil end
Damage();local i=M.db.current.incidents[1];assert(i.mechanicPlayers.P1.state=='ASSIGNED')
assert(i.mechanicPlayers.P1.defensives==nil and i.evidence[1].mechanic.defensives==nil)''')

    def test_pull_change_in_classification_does_not_publish_to_old_or_new_pull(self):
        self.run_lua('''TankPull();local old=M.db.current;GetPartyAssignment=function()SwapPull();return true end
Damage();assert(M.db.current~=old and #old.incidents==0 and #M.db.current.incidents==0)''')

    def test_epoch_change_in_classification_does_not_publish_stale_incident(self):
        self.run_lua('''TankPull();GetPartyAssignment=function()M:ResetMechanicContext();return true end
Damage();assert(#M.db.current.incidents==0)''')

    def test_followup_route_cannot_reuse_old_event_after_pull_changed(self):
        # A second valid route is an adversarial routing mutation, not a new mechanic.
        self.run_lua('''TankPull();local old=M.db.current;local pack=M.raidPacks.ICC
pack.researchRoutes['SPELL_DAMAGE:'..TankSpell]={TankRule}
local role=GetPartyAssignment;GetPartyAssignment=function(...)GetPartyAssignment=role;SwapPull();return true end
Damage();assert(M.db.current~=old and #old.incidents==0 and #M.db.current.incidents==0)''')

    def test_pull_change_in_actual_tank_tracking_stops_observe_before_timeline(self):
        self.run_lua('''TankPull();local old=M.db.current;GetPartyAssignment=function()SwapPull();return true end
M.frame.scripts.OnEvent(M.frame,'COMBAT_LOG_EVENT_UNFILTERED',42,'SWING_DAMAGE',SourceGUID,'Boss',0,'P1','One',0,100,-1,1)
assert(M.db.current~=old and #old.incidents==0 and #old.timeline==0 and #M.db.current.incidents==0 and #M.db.current.timeline==0)''')

    def test_normalize_reentrancy_does_not_send_old_event_into_new_pull(self):
        self.run_lua('''TankPull();local old=M.db.current;local normalize=M.Normalize
M.Normalize=function(self,...)local e=normalize(self,...);SwapPull();return e end
Damage();assert(M.db.current~=old and #old.incidents==0 and #M.db.current.incidents==0)''')

    def test_timeline_notify_reentrancy_stops_old_event_before_new_pull_routing(self):
        self.run_lua('''TankPull();local old=M.db.current;M.raidPacks.ICC.researchRoutes['SPELL_INTERRUPT:'..TankSpell]={TankRule}
local notify=M.Notify;local armed=true;M.Notify=function(self)notify(self);if armed then armed=false;SwapPull()end end
local args=RoutePacket('SPELL_INTERRUPT',TankSpell,SourceGUID,'P1',133)
M.frame.scripts.OnEvent(M.frame,'COMBAT_LOG_EVENT_UNFILTERED',unpack(args,1,args.n))
assert(M.db.current~=old and #old.timeline==1 and #old.incidents==0)
assert(#M.db.current.timeline==0 and #M.db.current.incidents==0)''')

    def test_no_pull_does_not_query_native_getter(self):
        self.run_lua('''M:InitializeStore({}, {},now);local n=0;CombatLogGetCurrentEventInfo=function()n=n+1;error('stale')end
M.frame.scripts.OnEvent(M.frame,'COMBAT_LOG_EVENT_UNFILTERED');assert(n==0)''')

    def test_standalone_legacy_ingress_does_not_require_wa_elvui_or_dbm(self):
        self.run_lua('''assert(WeakAuras==nil and ElvUI==nil and DBM==nil);TankPull();Damage()
assert(#M.db.current.incidents==1 and M.db.current.incidents[1].review=='PENDING')''',standalone=True)

    def test_api1_shared_library_is_bootstrapped_in_standalone_toc(self):
        self.run_lua('''assert(WeakAuras==nil and ElvUI==nil and DBM==nil)
local lib=LibStub('LibMortoizeWrathAPI-1.0',true);assert(lib and lib.API_VERSION==1 and lib.MINOR>=1)
assert(lib:GetContractVersion()==1);local status=lib:GetCapability('combatlog');assert(status=='available')''',standalone=True)

    def test_vendor_payload_is_exact_pinned_source_with_original_bootstrap(self):
        lock=json.loads((D/'wrath-helper-lock.json').read_text('utf-8'))
        self.assertEqual('8a270fff4c4d6d269be722edecc1dfe3570c288d',lock['commit'])
        self.assertEqual((1,1),(lock['api_version'],lock['minor']))
        data=payload();self.assertEqual(5,len(lock['files']))
        for name,expected in lock['files'].items():
            self.assertEqual(expected,hashlib.sha256(data['Mortoizes_RaidFails/Libs/LibMortoizeWrathAPI-1.0/'+name]).hexdigest(),name)

    def test_namespace_only_native_getter_is_supported(self):
        self.run_lua('''local args=Capture(42,'UNIT_DIED','S','S',0,'P1','One',0);Provider('native',args)
C_CombatLog={GetCurrentEventInfo=CombatLogGetCurrentEventInfo};CombatLogGetCurrentEventInfo=nil
EqualTuple(args,Capture(M:GetCombatLogEventInfo(unpack(args,1,args.n))));assert(GetterCalls==1)''')

    def test_full_tuple_arity_internal_trailing_nil_and_alias_preserved(self):
        self.run_lua('''local shared={value=1}
local args=Capture(42,'SPELL_DAMAGE','SG','S',0,'DG','D',0,133,'Spell',4,100,nil,4,nil,false,shared,shared,nil,nil)
for _,profile in ipairs({'legacy','native','stale','throw','empty','partial','malformed'})do
 Provider(profile,args);EqualTuple(args,Capture(M:GetCombatLogEventInfo(unpack(args,1,args.n))))
 if profile~='legacy'then assert(GetterCalls==1)end
end''')

    def test_partial_or_throwing_shared_service_preserves_supplied_legacy_once(self):
        self.run_lua('''local args=Capture(42,'SPELL_DAMAGE','SG','S',0,'DG','D',0,133,'Spell',4,100,nil)
local stub=LibStub
local profiles={{},{API_VERSION=2},{API_VERSION=1,GetCombatLogEventInfo=true},
 {API_VERSION=1,GetCombatLogEventInfo=function()error('partial')end},
 {API_VERSION=1,GetCombatLogEventInfo=function()end},
 {API_VERSION=1,GetCombatLogEventInfo=function()return 1 end}}
for _,profile in ipairs(profiles)do local calls=0;local expected=0
 if type(profile.GetCombatLogEventInfo)=='function'then
  expected=1;local getter=profile.GetCombatLogEventInfo;profile.GetCombatLogEventInfo=function(...)calls=calls+1;return getter(...)end
  profile.GetCapability=function()return'available','native'end
 end
 LibStub={GetLibrary=function()return profile end}
 EqualTuple(args,Capture(M:GetCombatLogEventInfo(unpack(args,1,args.n))));assert(calls==expected)end
LibStub={GetLibrary=function()error('broken loader')end};EqualTuple(args,Capture(M:GetCombatLogEventInfo(unpack(args,1,args.n))))
LibStub=nil;EqualTuple(args,Capture(M:GetCombatLogEventInfo(unpack(args,1,args.n))));LibStub=stub''')

    def test_metadata_index_metamethod_cannot_break_original_legacy_fallback(self):
        self.run_lua('''local args=Capture(42,'UNIT_DIED','S','S',0,'P1','One',0);local stub=LibStub
local mt={__index=function()error('metadata trap')end}
for _,lib in ipairs({setmetatable({},mt),setmetatable({API_VERSION=1},mt)})do
 LibStub={GetLibrary=function()return lib end};EqualTuple(args,Capture(M:GetCombatLogEventInfo(unpack(args,1,args.n))))end
LibStub=setmetatable({},mt);EqualTuple(args,Capture(M:GetCombatLogEventInfo(unpack(args,1,args.n))));LibStub=stub''')

    def test_partial_or_throwing_capability_uses_original_without_shared_getter(self):
        self.run_lua('''local args=Capture(42,'UNIT_DIED','S','S',0,'P1','One',0);local stub=LibStub;local calls=0
local caps={false,true,function()error('capability failed')end,function()return'available'end,
 function()return'unsupported','native'end,function()return'available','legacy'end}
for _,cap in ipairs(caps)do
 LibStub={GetLibrary=function()return{API_VERSION=1,GetCapability=cap,GetCombatLogEventInfo=function()calls=calls+1;error('must bypass')end}end}
 EqualTuple(args,Capture(M:GetCombatLogEventInfo(unpack(args,1,args.n))))
end
LibStub=stub;assert(calls==0)''')

    def test_actual_no_native_ingress_bypasses_result_pack_and_recovers_late_provider(self):
        self.run_lua('''TankPull();local lib=LibStub('LibMortoizeWrathAPI-1.0',true)
local get,cap=lib.GetCombatLogEventInfo,lib.GetCapability;local gets,caps=0,0
lib.GetCombatLogEventInfo=function(...)gets=gets+1;return get(...)end
lib.GetCapability=function(...)caps=caps+1;return cap(...)end
CombatLogGetCurrentEventInfo=nil;C_CombatLog=nil
for i=1,2000 do Damage()end
local incident=M.db.current.incidents[1];assert(gets==0 and caps==2000 and incident.count==2000 and #incident.evidence==24 and incident.omitted==1976)
local packet=RoutePacket('SPELL_DAMAGE',TankSpell,SourceGUID,'P1');local native=NativePacket(packet)
CombatLogGetCurrentEventInfo=function()return unpack(native,1,native.n)end
Damage();assert(gets==1 and caps==2001 and incident.count==2001)
CombatLogGetCurrentEventInfo=nil;Damage();assert(gets==1 and caps==2002 and incident.count==2002)
lib.GetCombatLogEventInfo,lib.GetCapability=get,cap''')

    def test_short_ingress_without_own_adapter_drops_before_normalize(self):
        self.run_lua('''TankPull();M.GetCombatLogEventInfo=nil;local calls=0;local normalize=M.Normalize
M.Normalize=function(self,...)calls=calls+1;return normalize(self,...)end
local args=Capture(42,'UNIT_DIED','S','S',0,'P1','One',0)
for n=0,7 do M.frame.scripts.OnEvent(M.frame,'COMBAT_LOG_EVENT_UNFILTERED',unpack(args,1,n))end
assert(calls==0);Damage();assert(calls==1 and #M.db.current.incidents==1)''')

    def test_native_only_short_and_marker_profiles_do_not_read_latest_event(self):
        self.run_lua('''TankPull();local calls=0;CombatLogGetCurrentEventInfo=function()calls=calls+1;return 42,'UNIT_DIED',false,'S','S',0,0,'P1','One',0,0 end
WRATH_CLASSIC_API_VERSION=99999;for n=0,7 do
 local args=Capture(42,'UNIT_DIED','S','S',0,'P1','One',0)
 assert(Capture(M:GetCombatLogEventInfo(unpack(args,1,n))).n==0)
 M.frame.scripts.OnEvent(M.frame,'COMBAT_LOG_EVENT_UNFILTERED',unpack(args,1,n))
end;assert(calls==0 and #M.db.current.incidents==0)''')

    def test_two_identical_native_callbacks_are_not_deduplicated(self):
        self.run_lua('''TankPull();local args=RoutePacket('SPELL_DAMAGE',TankSpell,SourceGUID,'P1');Provider('native',args)
for n=1,2 do M.frame.scripts.OnEvent(M.frame,'COMBAT_LOG_EVENT_UNFILTERED',unpack(args,1,args.n))end
local i=M.db.current.incidents[1];assert(i.count==2 and #i.evidence==2 and GetterCalls==2)
assert(i.evidence[1]~=i.evidence[2]);i.evidence[2].amount=999;assert(i.evidence[1].amount==100)''')

    def test_nested_getter_falls_back_to_outer_callback_without_losing_inner(self):
        self.run_lua('''TankPull();local outer=RoutePacket('SPELL_DAMAGE',TankSpell,SourceGUID,'P1');local inner=RoutePacket('SPELL_DAMAGE',TankSpell,SourceGUID,'P1')
inner[12]=200;local native=NativePacket(inner);local entered=false;local calls=0
CombatLogGetCurrentEventInfo=function()calls=calls+1;if not entered then entered=true;M.frame.scripts.OnEvent(M.frame,'COMBAT_LOG_EVENT_UNFILTERED',unpack(inner,1,inner.n))end;return unpack(native,1,native.n)end
M.frame.scripts.OnEvent(M.frame,'COMBAT_LOG_EVENT_UNFILTERED',unpack(outer,1,outer.n))
local i=M.db.current.incidents[1];assert(calls==2 and i.count==2 and #i.evidence==2)
assert(i.evidence[1].amount==200 and i.evidence[2].amount==100)''')

    def test_shared_adapter_pull_change_is_guarded_before_normalize(self):
        self.run_lua('''TankPull();local old=M.db.current;local calls=0;local normalize=M.Normalize
M.Normalize=function(self,...)calls=calls+1;return normalize(self,...)end
LibStub={GetLibrary=function()return{API_VERSION=1,GetCapability=function()return'available','native'end,GetCombatLogEventInfo=function(_,...)SwapPull();return ... end}end}
Damage();assert(calls==0 and M.db.current~=old and #old.incidents==0 and #M.db.current.incidents==0)''')

    def test_all_527_actual_routes_keep_full_incident_state_in_all_provider_profiles(self):
        self.run_lua('''assert(LibStub('LibMortoizeWrathAPI-1.0',true).API_VERSION==1)
local routes=AllRoutes();assert(#routes==527);RouteExecutions=0
for _,route in ipairs(routes)do
 local baseline,calls=RunRoute(route,'legacy');assert(calls==0);RouteExecutions=RouteExecutions+1
 for _,profile in ipairs({'native','stale','throw','empty','partial','malformed'})do
  local actual,n=RunRoute(route,profile);assert(actual==baseline,'consumer output changed '..route.id..':'..profile)
  assert(n==1);RouteExecutions=RouteExecutions+1
 end
end
assert(RouteExecutions==3689)''')

if __name__=='__main__':unittest.main(verbosity=2)
