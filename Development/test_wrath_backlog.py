"""Actual TOC -> incident/query/UI/export and owned API backlog contracts."""
import unittest
from wrath_helper_fixture import ENGINES,client,payload

HOST='''
M:SetNativeDefensiveAurasEnabled(true)
NativeCalls,LegacyCalls=0,0;AuraRows={};local oldBuff=UnitBuff
function UnitExists(unit)return GUID[unit]~=nil end
function UnitIsVisible(unit)return GUID[unit]~=nil end
UnitBuff=function(...)LegacyCalls=LegacyCalls+1;return oldBuff(...)end
function Aura(id,name,expires)return{name=name or('Aura'..id),spellId=id,expirationTime=expires or 0,icon='icon',applications=1,dispelName=nil,duration=10,sourceUnit='player',isStealable=false}end
function InstallAura(mode)
 C_UnitAuras={GetAuraDataByIndex=function(unit,index,filter)
  assert(filter=='HELPFUL')
  NativeCalls=NativeCalls+1
  if mode=='throw'then error('native aura fault')end
  if mode=='scalar'then return false end
  if mode=='partial'and index==2 then return{name='Partial',spellId=48707}end
  return AuraRows[index]
 end}
end
function TickEvent(event)M.frame.scripts.OnEvent(M.frame,event)end
function GuardedRole()return M:MechanicRole('P1')end
'''

class WrathBacklogTests(unittest.TestCase):
 def run_lua(self,code):
  for engine in ENGINES:
   with self.subTest(engine=engine):
    l=client(engine);l.globals().RuntimeCode=payload()['Mortoizes_RaidFails/Runtime.lua'].decode('utf-8-sig');l.execute(HOST);l.execute(code)

 def test_native_defensive_actual_incident_export_and_review_unchanged(self):
  self.run_lua('''TankPull();Buffs.P1={{'Aura48707',nil,nil,nil,nil,nil,110,nil,nil,nil,48707}};Damage()
local legacy=Canon(M.db.current);local text=M:Export(M.db.current,true)
TankPull();AuraRows={Aura(48707,nil,110)};InstallAura('valid');Damage()
assert(NativeCalls==2 and LegacyCalls==2) -- previous legacy scan only
local p=M.db.current;assert(Canon(p)==legacy and M:Export(p,true)==text)
assert(p.incidents[1].mechanicPlayers.P1.defensives[1].spellId==48707)
assert(p.incidents[1].review=='PENDING'and M:Preview(p).total==0)''')

 def test_native_empty_is_valid_and_does_not_scan_legacy(self):
  self.run_lua("TankPull();Buffs.P1={{'Legacy',nil,nil,nil,nil,nil,110,nil,nil,nil,48707}};InstallAura('valid');local a=M:MechanicDefensives('P1');assert(#a==0 and NativeCalls==1 and LegacyCalls==0)")

 def test_aura_session_pilot_default_closed_command_toggle_not_saved(self):
  for engine in ENGINES:
   with self.subTest(engine=engine):
    l=client(engine);l.execute('assert(not M:IsNativeDefensiveAurasEnabled())');l.execute(HOST)
    l.execute('''TankPull();Buffs.P1={{'Legacy',nil,nil,nil,nil,nil,110,nil,nil,nil,48707}};InstallAura('valid')
SlashCmdList.MORTOIZESRAIDFAILS('wrath legacy');assert(not M:IsNativeDefensiveAurasEnabled())
assert(M:MechanicDefensives('P1')[1].name=='Legacy'and NativeCalls==0)
SlashCmdList.MORTOIZESRAIDFAILS('wrath native');assert(M:IsNativeDefensiveAurasEnabled())
assert(#M:MechanicDefensives('P1')==0 and NativeCalls==1)
assert(M.db.wrathNativeDefensives==nil and M.char.wrathNativeDefensives==nil)
SlashCmdList.MORTOIZESRAIDFAILS('wrath legacy');assert(M:MechanicDefensives('P1')[1].name=='Legacy'and NativeCalls==1)''')

 def test_native_limits_order_whitelist_duplicates_and_owned_scalars(self):
  self.run_lua('''TankPull();for i=1,40 do AuraRows[i]=Aura(133,'Other')end
AuraRows[1]=Aura(48707,'First',0);AuraRows[3]=Aura(48707,'Duplicate',113);AuraRows[40]=Aura(642,'Last',140)
InstallAura('valid');local a=M:MechanicDefensives('P1');assert(#a==3 and NativeCalls==40 and a[1].expires==0 and a[2].name=='Duplicate'and a[3].name=='Last')
AuraRows[1].name='Changed';assert(a[1].name=='First')
NativeCalls=0;for i=1,40 do AuraRows[i]=Aura(48707,'D'..i,i)end
a=M:MechanicDefensives('P1');assert(#a==8 and NativeCalls==8 and a[8].name=='D8'and LegacyCalls==0)''')

 def test_all_fourteen_defensive_ids_and_only_forty_rows(self):
  self.run_lua('''TankPull();local ids={48707,48792,498,642,871,2565,12975,61336,22812,47585,19263,33206,47788,6940}
InstallAura('valid');for _,id in ipairs(ids)do AuraRows={Aura(id)};local a=M:MechanicDefensives('P1');assert(#a==1 and a[1].spellId==id)end
AuraRows={};for i=1,40 do AuraRows[i]=Aura(133)end;AuraRows[41]=Aura(48707)
local a=M:MechanicDefensives('P1');assert(#a==0)''')

 def test_partial_or_throw_restarts_whole_legacy_scan(self):
  for mode in ('throw','scalar','partial'):
   self.run_lua("TankPull();Buffs.P1={{'Legacy',nil,nil,nil,nil,nil,115,nil,nil,nil,642}};AuraRows={Aura(48707,'DiscardMe')};InstallAura('"+mode+"');local a=M:MechanicDefensives('P1');assert(#a==1 and a[1].name=='Legacy'and a[1].spellId==642 and LegacyCalls==2)")

 def test_malformed_fields_each_fall_back_instead_of_partial_evidence(self):
  for defect in ("a.name=nil","a.name=false","a.spellId='48707'","a.spellId=0/0","a.expirationTime=nil","a.expirationTime=-1"):
   self.run_lua("TankPull();Buffs.P1={{'Legacy',nil,nil,nil,nil,nil,0,nil,nil,nil,48707}};local a=Aura(48707);"+defect+";AuraRows={a};InstallAura('valid');assert(M:MechanicDefensives('P1')[1].name=='Legacy'and LegacyCalls==2)")

 def test_general_aura_index_receives_helpful_and_late_recovery(self):
  self.run_lua('''TankPull();Buffs.P1={{'Legacy',nil,nil,nil,nil,nil,110,nil,nil,nil,48707}}
assert(M:MechanicDefensives('P1')[1].name=='Legacy')
C_UnitAuras={GetAuraDataByIndex=function(u,n,filter)assert(filter=='HELPFUL');NativeCalls=NativeCalls+1;if n==1 then return Aura(642,'General')end end}
assert(M:MechanicDefensives('P1')[1].name=='General');C_UnitAuras=nil
assert(M:MechanicDefensives('P1')[1].name=='Legacy');InstallAura('valid');assert(#M:MechanicDefensives('P1')==0)''')

 def test_native_rebind_pull_epoch_and_provider_change_never_publish_stale(self):
  for body in ("GUID.raid1='P2'","M:ResetMechanicContext()","SwapPull()"):
   self.run_lua("TankPull();C_UnitAuras={GetAuraDataByIndex=function()"+body+";return Aura(48707)end};assert(M:MechanicDefensives('P1')==nil and LegacyCalls==0)")
  self.run_lua('''TankPull();Buffs.P1={{'Legacy',nil,nil,nil,nil,nil,110,nil,nil,nil,642}}
C_UnitAuras={GetAuraDataByIndex=function()C_UnitAuras.GetAuraDataByIndex=function()return end;return Aura(48707)end}
assert(M:MechanicDefensives('P1')[1].name=='Legacy')''')

 def test_query_errors_unknown_and_actual_classify_notify_drops_changed_pull(self):
  self.run_lua("TankPull();UnitBuff=function()error('legacy unavailable')end;InstallAura('throw');assert(M:MechanicDefensives('P1')==nil)")
  self.run_lua('''TankPull();local old=M.db.current;C_UnitAuras={GetAuraDataByIndex=function()SwapPull();return Aura(48707)end}
Damage();assert(M.db.current~=old and #old.incidents==0 and #M.db.current.incidents==0)''')

 def test_modern_dispatch_preserves_historical_roster_and_legacy_events(self):
  self.run_lua('''TankPull();Damage();local p=M.db.current;local epoch=M.mechanicQueryEpoch;local live=M.mechanicLive
GUID.raid2='P3';for _,event in ipairs({'GROUP_JOINED','GROUP_FORMED','GROUP_LEFT','GROUP_ROSTER_UPDATE','RAID_ROSTER_UPDATE'})do
 assert(M.frame.events[event]);TickEvent(event);assert(M.db.current==p and M.mechanicQueryEpoch>epoch and p.roster.P3 and p.roster.P2 and #p.incidents==1)
 epoch=M.mechanicQueryEpoch
end;assert(M.mechanicLive==live and p.incidents[1].evidence[1].amount==100)''')

 def test_modern_group_event_during_native_read_invalidates_query(self):
  self.run_lua("TankPull();C_UnitAuras={GetAuraDataByIndex=function()TickEvent('GROUP_ROSTER_UPDATE');return Aura(48707)end};assert(M:MechanicDefensives('P1')==nil)")

 def test_native_token_resolver_guard_and_fallback(self):
  self.run_lua('''TankPull();GUID.focus='P1';local seen
UnitTokenFromGUID=function(g)assert(g=='P1');return'focus'end
GetPartyAssignment=function(_,u)seen=u;return true end;assert(GuardedRole()==true and seen=='focus')
UnitTokenFromGUID=function()return'raid2'end;assert(GuardedRole()==true and seen=='raid1')
UnitTokenFromGUID=function()error('resolver')end;assert(GuardedRole()==true)
UnitTokenFromGUID=function()return'focus'end;GetPartyAssignment=function()GUID.focus='P2';return true end;assert(GuardedRole()==nil)''')

 def test_spell_names_typed_native_and_error_nil_fallback(self):
  self.run_lua('''local legacy=0;GetSpellInfo=function()legacy=legacy+1;return'Legacy spell'end
C_Spell={GetSpellName=function(id)assert(id==133);return'Native spell'end};assert(M:WrathSpellName(133)=='Native spell'and legacy==0)
C_Spell.GetSpellName=function()error('metadata')end;C_Spell.GetSpellInfo=function()return{name='Native table'}end
assert(M:WrathSpellName(133)=='Native table'and legacy==0)
C_Spell.GetSpellInfo=function()return{name=false}end;assert(M:WrathSpellName(133)=='Legacy spell'and legacy==1)
C_Spell=nil;assert(M:WrathSpellName(133)=='Legacy spell')''')

 def test_owned_widget_native_and_fallback_keep_exact_arguments(self):
  self.run_lua('''local t={};function t:SetTexture(...)self.old=Capture(...)end
function t:SetColorTexture(...)self.new=Capture(...)end
M:WrathSetColor(t,.1,.2,.3,.4);assert(t.new.n==4 and t.new[4]==.4 and not t.old)
t.SetColorTexture=function()error('unsupported widget')end;M:WrathSetColor(t,.4,.3,.2,1);assert(t.old[1]==.4)
local f={};function f:SetMinResize(...)self.old=Capture(...)end;function f:SetResizeBounds(...)self.new=Capture(...)end
M:WrathSetResize(f,480,420);assert(f.new.n==2 and f.new[1]==480 and not f.old)
f.SetResizeBounds=nil;M:WrathSetResize(f,480,420);assert(f.old[2]==420)''')

 def test_actual_owned_ui_build_native_widget_geometry_and_detail_name(self):
  self.run_lua('''TankPull();Damage();local create=CreateFrame;local colors=0;local resizes=0
CreateFrame=function(...)
 local f=create(...);f.SetResizeBounds=function(self,w,h)self.minWidth,self.minHeight=w,h;resizes=resizes+1 end
 local texture=f.CreateTexture;f.CreateTexture=function(self,...)
  local t=texture(self,...);t.SetColorTexture=function(self,...)colors=colors+1;self.texture={...}end;return t
 end;return f
end
M:BuildUI();assert(resizes==1 and M.window.minWidth==480 and M.window.minHeight==420 and colors>0)
local p=M.db.current;local i=p.incidents[1];i.evidence[1].spellName=nil
C_Spell={GetSpellName=function(id)assert(id==TankSpell);return'Actual native tooltip'end}
assert(M:DetailText(p,i,'EVIDENCE'):find('Actual native tooltip',1,true))
C_Spell.GetSpellName=function()error('metadata failed')end;GetSpellInfo=function()return'Legacy tooltip'end
assert(M:DetailText(p,i,'EVIDENCE'):find('Legacy tooltip',1,true))''')

 def test_shared_optional_index_contract_is_used_and_partial_keeps_legacy(self):
  self.run_lua('''TankPull();local lib=LibStub('LibMortoizeWrathAPI-1.0');local calls=0
lib.ReadAuraByIndex=function(_,u,n,filter)calls=calls+1;assert(u=='raid1'and filter=='HELPFUL');if n==1 then return'ok',Aura(642,'Shared')end;return'end'end
assert(M:MechanicDefensives('P1')[1].name=='Shared'and calls==2 and LegacyCalls==0)
Buffs.P1={{'Legacy',nil,nil,nil,nil,nil,110,nil,nil,nil,48707}}
lib.ReadAuraByIndex=function()return'ok',{name='Bad'}end
assert(M:MechanicDefensives('P1')[1].name=='Legacy'and LegacyCalls==2)''')

 def test_buff_only_port_capability_and_visibility_partial_fallback(self):
  self.run_lua('''TankPull();Buffs.P1={{'Legacy',nil,nil,nil,nil,nil,110,nil,nil,nil,48707}}
C_UnitAuras={GetBuffDataByIndex=function(u,n)NativeCalls=NativeCalls+1;if n==1 then return Aura(642,'Buff-only')end end}
assert(M:MechanicDefensives('P1')[1].name=='Buff-only'and NativeCalls==2 and LegacyCalls==0)
UnitIsVisible=function()return false end
assert(M:MechanicDefensives('P1')[1].name=='Legacy'and NativeCalls==2 and LegacyCalls==2)''')

 def test_modern_registration_absence_keeps_old_callback_and_recovery(self):
  # Registration failures must not abort Runtime loading on a stock frame.
  self.run_lua('''local create=CreateFrame
CreateFrame=function(...)
 local f=create(...);local register=f.RegisterEvent
 f.RegisterEvent=function(self,event)if event:find('GROUP_',1,true)then error('unknown event')end;return register(self,event)end;return f
end
assert(loadstring(RuntimeCode))()
assert(M.frame.events.RAID_ROSTER_UPDATE and not M.frame.events.GROUP_ROSTER_UPDATE)
TankPull();TickEvent('RAID_ROSTER_UPDATE');Damage();assert(#M.db.current.incidents==1)''')

 def test_same_arity_wrong_helper_never_changes_actual_event(self):
  self.run_lua('''TankPull();local lib=LibStub('LibMortoizeWrathAPI-1.0');CombatLogGetCurrentEventInfo=function()end
lib.GetCapability=function()return'available','native'end
lib.GetCombatLogEventInfo=function(_,...)local a=Capture(...);a[6]='P2';a[9]=999;return unpack(a,1,a.n)end
Damage();local i=M.db.current.incidents[1];assert(i.affected.P1 and not i.affected.P2 and i.evidence[1].spellId==TankSpell)''')

 def test_owned_pack_load_native_refusal_throw_after_register_and_reentrant(self):
  self.run_lua('''local legacy=LoadAddOn;local calls=0
C_AddOns={LoadAddOn=function(name)calls=calls+1;return legacy(name)end}
assert(M:EnsureRaidPack('ICC')and calls==1);assert(M:EnsureRaidPack('ICC')and calls==1)''')
  self.run_lua('''local legacy=LoadAddOn;local calls=0
C_AddOns={LoadAddOn=function(name)calls=calls+1;legacy(name);error('after registration')end}
assert(M:EnsureRaidPack('ICC')and calls==1 and not M.raidModuleErrors.ICC)''')
  self.run_lua('''local calls=0;LoadAddOn=function()calls=calls+1;error('must not retry refusal')end
C_AddOns={LoadAddOn=function()return false,'DISABLED'end};assert(not M:EnsureRaidPack('ICC')and calls==0)''')
  self.run_lua('''local original=LoadAddOn;local old=0;LoadAddOn=function(name)old=old+1;return original(name)end
C_AddOns={LoadAddOn=function()error('unsupported')end};assert(M:EnsureRaidPack('ICC')and old==1)''')

 def test_owned_guide_load_registration_wins_after_native_throw(self):
  self.run_lua('''local L=_G.Mortoizes_RaidFails_DocumentationLocale;local legacy=LoadAddOn;local calls=0
C_AddOns={LoadAddOn=function(name)calls=calls+1;legacy(name);error('registered documentation')end}
assert(L:EnsureGuide()and L.guideDataReady and L.guideState=='ready'and calls==1)
assert(type(L.guide.locales.enUS[L.guide.order[1]].text)=='string')''')

 def test_unsupported_control_geometry_and_wire_are_not_queried(self):
  self.run_lua('''local calls=0;local function unexpected()calls=calls+1;error('No current consumer')end
C_LossOfControl={GetActiveLossOfControlDataCount=function()return 1 end,GetActiveLossOfControlData=unexpected}
UnitPosition=unexpected;C_ChatInfo={SendAddonMessage=unexpected};C_Timer={NewTicker=unexpected}
TankPull();Damage();assert(calls==0 and M.db.current.incidents[1].review=='PENDING')''')

 def test_mutation_controls_detect_detached_native_and_partial_output(self):
  probes=[
   ('M.ReadDefensiveBuffs=nil',"TankPull();AuraRows={Aura(48707,'Native')};InstallAura('valid');local a=M:MechanicDefensives('P1');assert(#a==1 and a[1].name=='Native'and NativeCalls==2)"),
   ("M.WrathSpellName=function()return'Wrong'end","C_Spell={GetSpellName=function()return'Native'end};assert(M:WrathSpellName(133)=='Native')"),
   ("M.WrathSetResize=function(f,w,h)f:SetMinResize(w,h)end","local f={};function f:SetMinResize()end;function f:SetResizeBounds()self.native=true end;M:WrathSetResize(f,480,420);assert(f.native)"),
  ]
  for mutation,probe in probes:
   for engine in ENGINES:
    with self.subTest(engine=engine,mutation=mutation):
     l=client(engine);l.execute(HOST);l.execute(probe)
     l=client(engine);l.execute(HOST);l.execute(mutation)
     with self.assertRaises(Exception):l.execute(probe)

 def test_source_mutations_detect_partial_mix_and_scan_bound(self):
  original=payload()['Mortoizes_RaidFails/WrathAPI.lua'].decode('utf-8-sig')
  probes=[
   ('result=nil;break','return result',"TankPull();Buffs.P1={{'Legacy',nil,nil,nil,nil,nil,110,nil,nil,nil,642}};AuraRows={Aura(48707,'DiscardMe')};InstallAura('partial');local a=M:MechanicDefensives('P1');assert(#a==1 and a[1].name=='Legacy')"),
   ('for index=1,40 do','for index=1,41 do',"TankPull();for i=1,40 do AuraRows[i]=Aura(133)end;AuraRows[41]=Aura(48707);InstallAura('valid');assert(#M:MechanicDefensives('P1')==0 and NativeCalls==40)"),
  ]
  for old,new,probe in probes:
   changed=original.replace(old,new);self.assertNotEqual(original,changed)
   for engine in ENGINES:
    with self.subTest(engine=engine,mutation=old):
     l=client(engine);l.execute(HOST);l.execute(probe)
     l=client(engine);l.execute(changed);l.execute(HOST)
     with self.assertRaises(Exception):l.execute(probe)

 def test_lab_counts_real_incident_positives_empty_invalid_and_repeat_isolation(self):
  self.run_lua('''
local m={version=1,mode='baseline',counts={},starts={},finishes={}}
function m:Count(owner,k,n)
 assert(owner=='RF' and k:match('^[A-Za-z0-9_]+$') and #k<=24 and type(n)=='number')
 self.counts[k]=(self.counts[k] or 0)+n
end
function m:Start(owner,k)
 assert(owner=='RF');self.starts[k]=(self.starts[k] or 0)+1;return 0
end
function m:Finish(owner,k,t)
 assert(owner=='RF' and t==0);self.finishes[k]=(self.finishes[k] or 0)+1
end
MortoizeLabMeter=m
local c=m.counts

TankPull();Buffs.P1={{'Aura48707',nil,nil,nil,nil,nil,110,nil,nil,nil,48707}}
M:SetNativeDefensiveAurasEnabled(false)
Damage()
assert(c.cleu==1 and c.defRequest==1 and c.defLegacy==1 and c.defPositive==1 and c.defMatches==1 and c.defRows==2)
assert(not c.defRepeat and m.finishes.cleu==1 and m.finishes.defense==1)
local baseline=Canon(M.db.current);local report=M:Export(M.db.current,true)
for _,mode in ipairs({'candidate','verify'})do
 m.mode=mode;TankPull();Damage()
 assert(Canon(M.db.current)==baseline and M:Export(M.db.current,true)==report)
end
assert(c.defRequest==3 and not c.defRepeat)
local observe=M.Observe
local nested=false
M.Observe=function(self,e)
 self:MechanicDefensives('P1')
 if not nested then nested=true;Damage();nested=false end
 self:MechanicDefensives('P1')
end
Damage()
assert(c.defRepeat==2 and c.defRequest==7 and c.cleu==5)
M.Observe=observe
TankPull();Buffs.P1={};Damage()
assert(c.defEmpty==1 and c.defRepeat==2)
assert(#M.db.current.incidents[1].mechanicPlayers.P1.defensives==0)
M:SetNativeDefensiveAurasEnabled(true);InstallAura('partial');AuraRows={Aura(48707)}
TankPull();Damage()
assert(c.defNative==1 and c.defRestart==1 and c.defEmpty==2)
GUID.raid1='P2';M:InvalidateMechanicUnits()
assert(not M:MechanicDefensives('P1') and c.defUnknown==1 and c.defInvalid==1)
M.frame.scripts.OnEvent(M.frame,'COMBAT_LOG_EVENT_UNFILTERED')
assert(c.cleuShort==1)
local total=c.cleu
for _,bad in ipairs({true,{},{version=1},{version=2,Count=m.Count},{version=1,Count=error,Start=error,Finish=error}}) do
 MortoizeLabMeter=bad;TankPull();Damage();assert(#M.db.current.incidents==1)
end
MortoizeLabMeter=nil;TankPull();Damage()
assert(c.cleu==total and #M.db.current.incidents==1)
''')

if __name__=='__main__':unittest.main()
