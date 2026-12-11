"""Original8-prefix field parity, retained evidence and real stopped-GC cost."""
import hashlib,unittest
from pathlib import Path
from cleu_fixture import client

EVENTS=['SWING_DAMAGE','SPELL_DAMAGE','SPELL_PERIODIC_DAMAGE','SPELL_DRAIN','SPELL_HEAL',
 'SPELL_MISSED','SPELL_PERIODIC_MISSED','SPELL_DISPEL','SPELL_STOLEN','SPELL_INTERRUPT',
 'SPELL_AURA_APPLIED','SPELL_AURA_REMOVED','SPELL_AURA_REFRESH','SPELL_AURA_APPLIED_DOSE',
 'SPELL_AURA_REMOVED_DOSE','UNIT_DIED','SPELL_RESURRECT','SWING_MISSED','SPELL_CAST_SUCCESS','UNKNOWN_EVENT']
class CLEUNormalizationTests(unittest.TestCase):
    def setUp(self):self.l=client()
    def test_exact_frozen_original_function_remains_the_oracle(self):
        self.assertEqual(hashlib.sha256((Path(__file__).parent/'tests/normalize_before.lua').read_bytes()).hexdigest(),'2f2790a9096549bd6c6021b583648d98d478f18d39e78650cca40c81fc1f76a2')
    def test_original_eight_prefix_arguments_and_clock_are_preserved(self):
        self.l.execute("""now=731;local e=M:Normalize(17,'SPELL_DAMAGE','sg','sn',11,'dg','dn',22,123,'Spell',4,90,3,7,2,6,9)
          assert(e.time==731 and e.logTime==17 and e.event=='SPELL_DAMAGE'and e.sourceGUID=='sg'and e.sourceName=='sn'and e.destGUID=='dg'and e.destName=='dn')
          assert(e.spellId==123 and e.spellName=='Spell'and e.amount==90 and e.overkill==3 and e.absorbed==9)
          assert(e.sourceFlags==nil and e.destFlags==nil)""")
    def test_all_supported_and_unknown_event_shapes_match_original(self):
        for event in EVENTS:
            with self.subTest(event=event):
                self.l.globals().Event=event
                self.l.execute("Compare(Event,{[1]=123,[2]='Spell',[3]=4,[4]=90,[5]=7,[6]=16,[7]=21,[8]=22,[9]=9,[10]=888,[11]=999,n=12})")
    def test_each_nil_suffix_position_and_truncated_tail_matches_original(self):
        self.l.globals().Events=self.l.table_from(EVENTS)
        self.l.execute("""for _,event in ipairs(Events)do
          for n=0,12 do local a={123,'Spell',4,90,7,16,21,22,9,888,999};a.n=n;Compare(event,a)end
          for n=1,12 do local a={123,'Spell',4,90,7,16,21,22,9,888,999};a[n]=nil;a.n=12;Compare(event,a)end
         end""")
    def test_zero_false_numeric_strings_invalid_numbers_and_extra_tail_keep_meaning(self):
        self.l.globals().Events=self.l.table_from(EVENTS)
        self.l.execute("""for _,event in ipairs(Events)do for _,value in ipairs({0,false,'0','-1','1e3','bad',{},-1,1/0,0/0})do
          local a={value,value,value,value,value,value,value,value,value,value};a.n=20;Compare(event,a)
         end end""")
    def test_swing_overkill_damage_absorb_heal_drain_and_extra_spell_positions(self):
        self.l.execute("""local a={101,'Spell',4,204,205,206,207,208,209}
          local e=Compare('SWING_DAMAGE',a);assert(e.spellId==0 and e.spellName=='Melee'and e.amount==101 and e.overkill==nil and e.absorbed==nil)
          e=Compare('SPELL_DAMAGE',a);assert(e.amount==204 and e.overkill==205 and e.absorbed==209)
          e=Compare('SPELL_HEAL',a);assert(e.healAmount==204 and e.overheal==205 and e.amount==nil)
          e=Compare('SPELL_DRAIN',a);assert(e.drained==204 and e.powerType==205 and e.amount==nil)
          for _,event in ipairs({'SPELL_DISPEL','SPELL_STOLEN','SPELL_INTERRUPT'})do assert(Compare(event,a).extraSpellId==204)end
          assert(Compare('SPELL_AURA_APPLIED_DOSE',a).stacks==205 and Compare('SPELL_AURA_REFRESH',a).auraType==204)
          assert(Compare('SPELL_PERIODIC_MISSED',a).outcome==204)""")
    def test_returned_events_have_independent_retained_identity(self):
        self.l.execute("""local a=M:Normalize(1,'SPELL_DAMAGE','s','S',0,'d','D',0,1,'One',4,10)
          local b=M:Normalize(2,'SPELL_DAMAGE','s','S',0,'d','D',0,2,'Two',4,20)
          assert(a~=b and a.spellId==1 and a.amount==10);b.amount=99;assert(a.amount==10)
          assert(a.healAmount==nil and a.stacks==nil and a.absorbed==0)""")
    def test_temporary_suffix_allocation_is_removed_per_native_event(self):
        old=self.l.eval('Allocate(OldM.Normalize,5000)');new=self.l.eval('Allocate(M.Normalize,5000)')
        self.assertLess(new,old*.9,{'old_bytes_per_event':old,'new_bytes_per_event':new})
    def test_native_ingress_preserves_unindexed_mechanic_timeline_and_ending_grace(self):
        states=[]
        for old in (True,False):
            v=client();v.globals().UseOld=old
            v.execute("""M:InitializeStore({}, {}, now);if UseOld then M.Normalize=OldM.Normalize end
             assert(M:Start({boss='Halion',observer='observer',epoch=1000,roster=M:Roster()},100))
             Seen={};local track=M.TrackMechanicEvent
             M.TrackMechanicEvent=function(self,e)Seen[#Seen+1]=e.event;return track(self,e)end
             local function native(event,spell,extra)
              M.frame.scripts.OnEvent(M.frame,'COMBAT_LOG_EVENT_UNFILTERED',42,event,'boss','Halion',0,'raid1','A',0,spell,'Spell',32,extra or 100,0,32,5,0,20)
             end
             now=101;native('SPELL_DAMAGE',77846);now=102;native('SPELL_DAMAGE',77846)
             assert(#M.db.current.incidents==1 and M.db.current.incidents[1].count==2 and #M.db.current.incidents[1].evidence==2)
             native('SPELL_INTERRUPT',999999,77846);native('SPELL_DISPEL',999999,77846)
             native('SPELL_RESURRECT',999999);native('UNIT_DIED');native('UNKNOWN_EVENT',999999)
             assert(#Seen==7 and #M.db.current.timeline>=4)
             now=105;assert(M:End('KILL',now));now=106;native('SPELL_DAMAGE',77846)
             assert(M.db.current.incidents[#M.db.current.incidents].afterEnd)
             local count=#M.db.current.incidents;now=109;native('SPELL_DAMAGE',77846);assert(#M.db.current.incidents==count)
             M:Finalize(109);assert(not M.db.current and #M.db.history==1)
             assert(M.db.history[1].incidents[1].evidence[1].amount==100)
             State=Canon(M.db)..Canon(Seen)""")
            states.append(v.globals().State)
        self.assertEqual(*states)
if __name__=='__main__':unittest.main(verbosity=2)
