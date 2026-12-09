"""Reviewed HU terminology and bounded, addon-owned button captions (Lua 5.1)."""
import unittest
from test_localization import runtime

CASES = [(' incidents need review | ', ' incidens ellenőrzésre vár | '), (' selected encounters | Retained records only; full raid coverage is not guaranteed.', ' kijelölt encounter | Csak megőrzött rekordok; a teljes raid lefedettsége nem garantált.'), (' | Not deducted', ' | Nincs levonva'), ('Active tank may hold position', 'Az aktív tank maradhat a helyén'), ('Default: report to Self after kills and wipes. Reports and the review panel are independent. Settings are captured at pull start; turning reporting off cancels queued output.', 'Alapból kill és wipe után saját chatbe jelent. A jelentés és az ellenőrzőpanel külön működik. A beállítások pullkezdéskor rögzülnek; a jelentés kikapcsolása törli a várakozó kimenetet.'), ('Each retained raid includes all its pulls. Reload resumes the same raid. Leaving the raid group closes it after 30 seconds; leaving the instance alone does not. End the current raid here to start a separate visit to the same instance. Legacy history without raid IDs is discarded on migration; settings remain.', 'Minden megőrzött raid az összes pullját tartalmazza. Reload után ugyanaz a raid folytatódik. A raid elhagyása 30 másodperc után lezárja; önmagában az instance elhagyása nem. Ugyanott új látogatáshoz itt zárd le az aktuális raidet. Migráláskor a raidazonosító nélküli régi előzmények törlődnek, a beállítások megmaradnak.'), ('End current raid', 'Aktuális raid lezárása'), ('Expected tank hits and assigned soaks are context, not personal failures. Native assigned role plus source-specific threat identifies the active tank. Missing evidence stays Unknown. Changes apply to the next pull.', 'A szándékosan fogadott tanktalálat és a kiosztott soak önmagában nem személyes hiba. Az aktív tankot a natív szerep és az adott támadóhoz tartozó threat azonosítja. Hiányzó adatnál az állapot Ismeretlen. A módosítások a következő pulltól érvényesek.'), ('RL and assistants can review local observations. Only the raid leader automatically reports publicly; assistants may report manually. Demo reports are Self only. Review completion is not a DKP deduction. No network review synchronization.', 'Az RL és az assistek átnézhetik a helyi megfigyeléseket. Automatikus nyilvános jelentést csak az RL küld; az assistek kézzel jelenthetnek. A demó csak saját chatbe ír. Az ellenőrzés lezárása nem von le DKP-t. Az ellenőrzés állapota nem szinkronizálódik a hálózaton.'), ('Raid modules', 'Raidmodulok'), ('Raid modules load automatically on instance entry or before the first encounter. Settings and retained history use the core catalog without loading every raid. Loaded modules remain in memory until reload; only the current encounter processes events. Install all module folders beside the core and restart the client after adding them.', 'A raidmodulok instance-belépéskor vagy az első encounter előtt töltődnek be. A beállítások és az előzmények az alapkatalógust használják, a többi raid betöltése nélkül. A betöltött modulok reloadig a memóriában maradnak; csak az aktuális encounter dolgozza fel az eseményeket. Az összes modulmappát az alapaddon mellé telepítsd, majd indítsd újra a klienst.'), ('Retained raids (including active)', 'Megőrzött raidek (az aktívval együtt)'), ('Review closed | No penalties', 'Ellenőrzés lezárva | Nincs büntetés'), ('Select a raid and boss in the left tree. Only that boss is displayed. Observation = working detector, not validated personal blame. Catalog only = detector not ported; monitoring cannot be enabled. Changes apply to the next pull.', 'A bal oldali fában válassz raidet és bosst. Csak a kiválasztott boss látszik. Megfigyelés: működő detektor, a személyes felelősség még nem igazolt. Csak katalógus: a detektor nincs átültetve, a figyelés nem kapcsolható be. A módosítások a következő pulltól érvényesek.')]
ALIASES = []
HAS_BUTTON_LAYOUT = True

def client():
    v=runtime('huHU')
    if v.globals().L is None:v.globals().L=v.globals().A.Locale
    return v

class TerminologyLayoutTests(unittest.TestCase):
    def test_game_terms_ignore_obsolete_inline_hungarian(self):
        v=client()
        for i,term in enumerate(('Guild','Main','Alt','Class','Spec','Spell','Talent','Glyph','Quest','Loot','Cooldown','Premade','Healer','Tank','Strength','Armor Penetration')):
            with self.subTest(case=i):
                v.globals().term=term
                self.assertEqual(v.eval('L:Text(term,"Elavult magyarítás")'),term)

    def test_reviewed_hungarian_reaches_legacy_and_catalog_paths(self):
        v=client();g=v.globals()
        for i,(english,expected) in enumerate(CASES):
            with self.subTest(case=i):
                g.english=english;g.expected=expected
                self.assertEqual(v.eval('L:Text(english,"obsolete translation")'),expected)
                self.assertEqual(v.eval('L:TextID(L.englishIndex[english])'),expected)
                self.assertEqual(v.eval('L:Source(english)'),expected)

    def test_unreviewed_manual_text_and_non_hungarian_locale_keep_their_contract(self):
        v=client();g=v.globals()
        self.assertEqual(v.eval('L:Text("Uncatalogued local caption","Egyedi felirat")'),'Egyedi felirat')
        for i,(english,_) in enumerate(CASES):
            with self.subTest(case=i):
                g.english=english
                for code in ('enUS','deDE','frFR','ruRU','zhCN'):
                    g.code=code
                    self.assertEqual(v.eval('L:Text(english,"obsolete translation",code)'),v.eval('L:TextID(L.englishIndex[english],code)'))
        self.assertEqual(v.eval('GetLocale()'),'huHU')

    def layout(self):
        v=client()
        self.assertIsNotNone(v.globals().L.FitButton,'Caption layout API must exist')
        v.execute('''
        function widget(width)
         local b={width=width,scripts={}}
         local f={points={},text="Very long Hungarian caption",font="profile font",size=15,wrap=true}
         function f:ClearAllPoints()self.points={}end
         function f:SetPoint(point,parent,relative,x,y)self.points[point]={parent=parent,x=x,y=y}end
         function f:SetWordWrap(value)self.wrap=value end
         function f:SetNonSpaceWrap(value)self.nonspace=value end
         function f:SetJustifyV(value)self.vertical=value end
         function f:GetText()return self.text end
         function f:GetStringWidth()return #self.text*8 end
         function f:GetWidth()
          local left=self.points.LEFT;local right=self.points.RIGHT
          if left and right then return right.parent.width+right.x-left.x end
          return #self.text*8
         end
         function b:GetFontString()return f end
         function b:GetScript(event)return self.scripts[event]end
         function b:SetScript(event,handler)self.scripts[event]=handler end
         function b:IsProtected()return self.protected end
         b.label=f;return b
        end
        GameTooltip={visible=false}
        function GameTooltip:SetOwner(owner)self.owner=owner end
        function GameTooltip:GetOwner()return self.owner end
        function GameTooltip:SetText(text)self.text=text end
        function GameTooltip:Show()self.visible=true end
        function GameTooltip:Hide()self.visible=false end
        ''')
        return v

    def test_caption_bounds_follow_resize_without_changing_text_or_profile_font(self):
        v=self.layout();v.execute('b=widget(100);L:FitButton(b)')
        self.assertEqual(v.eval('b.label:GetWidth()'),92)
        v.execute('b.width=52')
        self.assertEqual(v.eval('b.label:GetWidth()'),44)
        self.assertEqual(v.eval('b.label.text'),'Very long Hungarian caption')
        self.assertEqual(v.eval('b.label.font'),'profile font')
        self.assertEqual(v.eval('b.label.size'),15)
        self.assertFalse(v.eval('b.label.wrap'));self.assertFalse(v.eval('b.label.nonspace'))
        v.execute('b.width=400')
        self.assertEqual(v.eval('b.label:GetWidth()'),392)

    def test_clipped_caption_tooltip_preserves_existing_handlers_and_owner(self):
        v=self.layout();v.execute('b=widget(80);L:FitButton(b);b.scripts.OnEnter(b)')
        self.assertTrue(v.eval('GameTooltip.visible'))
        self.assertEqual(v.eval('GameTooltip.text'),'Very long Hungarian caption')
        v.execute('other={};GameTooltip.owner=other;b.scripts.OnLeave(b)')
        self.assertTrue(v.eval('GameTooltip.visible'))
        v.execute('GameTooltip.owner=b;b.scripts.OnLeave(b)')
        self.assertFalse(v.eval('GameTooltip.visible'))
        v.execute('b.width=400;b.scripts.OnEnter(b)')
        self.assertFalse(v.eval('GameTooltip.visible'))
        v.execute('''
        b.scripts.OnEnter=nil;b.scripts.OnLeave=nil
        L:FitButton(b);enter=b.scripts.OnEnter;leave=b.scripts.OnLeave
        L:FitButton(b)
        assert(b.scripts.OnEnter==enter and b.scripts.OnLeave==leave)
        c=widget(80);handler=function()end;c.scripts.OnEnter=handler
        L:FitButton(c);assert(c.scripts.OnEnter==handler and c.scripts.OnLeave==nil)
        ''')

    def test_protected_and_label_free_buttons_are_untouched(self):
        v=self.layout();v.execute('''
        b=widget(80);b.protected=true;L:FitButton(b)
        assert(next(b.label.points)==nil and next(b.scripts)==nil and b.label.wrap)
        c={GetFontString=function()end};L:FitButton(c);L:FitButton(nil)
        ''')

if __name__=='__main__':unittest.main()
