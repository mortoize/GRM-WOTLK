"""Reviewed HU terminology and bounded, addon-owned button captions (Lua 5.1)."""
import unittest
from test_localization import runtime

CASES = [('\n\nGuild banks:\n', '\n\nGuildbankok:\n'), ('\nBuild 1 GS: ', '\nBuild 1 GS: '), ('   |   Build 2 GS: ', '   |   Build 2 GS: '), ('   |   Build 2 ilvl: ', '   |   Build 2 ilvl: '), ('   |   Level/class: ', '   |   Szint / class: '), ('   |   Professions: ', '   |   Szakmák: '), ('   |   no profile components captured', '   |   Nincs rögzített profiladat'), (' / Officer ', ' / Officer '), (' and queued for officer synchronization', ' és officer-szinkronizálásra vár'), (' high-confidence main/alt link(s)', ' megbízható main/alt-kapcsolat'), (' mapped Alt Officer Note update(s) queued', ' hozzárendelt alt Officer Note frissítése várakozik'), (' people | ', ' személy | '), (' retained | only the assigned owner decides', ' megőrizve | csak a kijelölt tulajdonos dönt'), (' sources in Item sources', ' forrás a Itemforrások nézetben'), (' total | ', ' összesen | '), ('. Applying another rank creates a local exception until the main/mapping changes.', '. Más rang alkalmazása helyi kivételt hoz létre a main vagy a hozzárendelés megváltozásáig.'), ('Add as new main', 'Hozzáadás új mainként'), ('Add as selected alt', 'Hozzáadás a kijelölt altjaként'), ('Add as selected main', 'Hozzáadás a kijelölt mainjeként'), ('Addon-owned person-level note. Not the native Officer Note.', 'Az addon saját, személyhez tartozó jegyzete. Különbözik a natív Officer Note-tól.'), ('Apply all generated Guild / Officer Notes', 'Generált Guild Note / Officer Note alkalmazása'), ('Automatic Alt mapping: ', 'Automatikus alt-hozzárendelés: '), ('Build 1', 'Build 1'), ('Build 1 GS', 'Build 1 GS'), ('Build 1 GearScore edit cancelled', 'Build 1 GearScore szerkesztése megszakítva'), ('Build 1 GearScore fallback cleared', 'Build 1 tartalék GearScore törölve'), ('Build 1 GearScore fallback saved', 'Build 1 tartalék GearScore mentve'), ('Build 1 GearScore fallback unchanged', 'Build 1 tartalék GearScore változatlan'), ('Build 1 ilvl: ', 'Build 1 ilvl: '), ('Build 1 manual fallback cleared', 'Build 1 kézi tartalékértéke törölve'), ('Build 1 manual fallback set to ', 'Build 1 kézi tartalékértéke: '), ('Build 1 spec', 'Build 1 spec'), ('Build 1 specialization unchanged', 'A Build 1 spec változatlan'), ('Build 1/2 are talent-group slots, not main/off roles. Manual values are fallbacks; every later successful detection replaces the affected value.', 'A Build 1/2 a két talentcsoport helye. Az MS/OS ettől külön szerep. A kézi értékek tartalékok; a későbbi sikeres megfigyelés felülírja az érintett értéket.'), ('Build 2', 'Build 2'), ('Build 2 GS', 'Build 2 GS'), ('Build 2 GearScore edit cancelled', 'Build 2 GearScore szerkesztése megszakítva'), ('Build 2 GearScore fallback cleared', 'Build 2 tartalék GearScore törölve'), ('Build 2 GearScore fallback saved', 'Build 2 tartalék GearScore mentve'), ('Build 2 GearScore fallback unchanged', 'Build 2 tartalék GearScore változatlan'), ('Build 2 manual fallback cleared', 'Build 2 kézi tartalékértéke törölve'), ('Build 2 manual fallback set to ', 'Build 2 kézi tartalékértéke: '), ('Build 2 spec', 'Build 2 spec'), ('Build 2 specialization unchanged', 'A Build 2 spec változatlan'), ('Container grid instead of combined item list', 'Tárolórács az összevont itemlista helyett'), ('Current / generated Officer Note', 'Jelenlegi / generált Officer Note'), ('Current guild snapshot | Live actions remain in the main roster', 'Aktuális guildmentés | Az élő műveletek a fő taglistában érhetők el'), ('Current: <not in this guild - no Blizzard Guild Note>', 'Jelenlegi: <nem guildtag - nincs Blizzard Guild Note>'), ('Current: <not in this guild - no Blizzard Officer Note>', 'Jelenlegi: <nem guildtag - nincs Blizzard Officer Note>'), ('Detected main/alt relationship applied', 'Felismert main/alt-kapcsolat alkalmazva'), ('Explicit Officer Note writes replace the complete native note with the bare main name after creating a rollback snapshot. Background automation remains conservative.', 'A kifejezett Officer Note írás visszaállítási pillanatképet készít, majd a teljes natív note-ot a main nevére cseréli. A háttérautomatika továbbra is óvatosan frissít.'), ('External characters are synchronized between officers, but no Blizzard Guild/Officer Note can be written for them.', 'A külső karakterek szinkronizálhatók az officerek között, de Blizzard Guild Note / Officer Note nem írható hozzájuk.'), ('Generate creates compact, independently importable JSON parts. Audit, journal and duplicate roster snapshots stay in SavedVariables and officer sync, so the 3.3.5a client never has to render a multi-hundred-kilobyte EditBox.', 'A Generálás kompakt, külön importálható JSON-részeket készít. Az audit, napló és ismétlődő rosterpillanatképek a SavedVariables-ban és az officer-szinkronban maradnak; a 3.3.5a kliensnek nem kell több száz kilobájtos EditBoxot megjelenítenie.'), ('Guild Note queued for ', 'Guild Note írására vár: '), ('Guild note projection', 'Guild Note előnézet'), ('Guild synchronization', 'Guildszinkronizálás'), ('Guild writes are disabled in ElvUI > GuildRosterManager > Note management', 'A guildírás tiltva: ElvUI > GuildRosterManager > Jegyzetkezelés'), ('Guild:', 'Guild:'), ('Item', 'Item'), ('Item / money', 'Item / pénz'), ('Item / slot', 'Item / slot'), ('Item index failed; other categories remain usable. ', 'Az itemindex hibás; a többi adatkör használható. '), ('Item, recipe or ID', 'Item, recept vagy ID'), ('Items / storage / upgrades', 'Itemek / tárolók / upgrade'), ('Known personal subtotal. Guild bank, incoming and expired observations are separate; unobserved storage can contain additional items.', 'Ismert személyes részösszeg. Guildbank, érkező és lejárt megfigyelések külön; a nem megfigyelt tárolókban további itemek lehetnek.'), ('Main', 'Main'), ('Main -> Alt rangok', 'Main -> Alt rangok'), ('Main character updated', 'Main karakter frissítve'), ('Main: ', 'Main: '), ('Next guild', 'Következő guild'), ('No saved guild', 'Nincs mentett guild'), ('No specialization', 'Nincs spec'), ('Not currently in a guild', 'Jelenleg nem vagy guildtag'), ('Observed stock excludes incoming mail from the owned total. Item metadata filters exclude unknown metadata.', 'Az érkező levélcache nem növeli a saját készletet. Itemszűrőnél az ismeretlen metaadat nem feltételezett találat.'), ('Officer Note queued for ', 'Officer Note írására vár: '), ('Officer:', 'Officer:'), ('Original build 12340 skill reference. Trainer, reputation, specialization, race/class and server availability still need checking.', 'Eredeti build 12340 skillreferencia. Trainer, reputáció, spec, race/class és szerverelérhetőség továbbra is ellenőrzendő.'), ('Previous guild', 'Előző guild'), ('Private Notes follow the configured read/write rules. Tags are guild-public. Guild and native Officer Notes remain on the Characters page.', 'A Private Notes a beállított olvasási és írási jogokat követi. A címkék minden guildtag számára láthatók. A Guild Note és a natív Officer Note a Karakterek oldalon marad.'), ('Quest log: ', 'Quest log: '), ('RESOLVED | ', 'RENDEZVE | '), ('Read-only: this character cannot view the officer request inbox.', 'Csak olvasható: ez a karakter nem láthatja az officer-kérelmeket.'), ('Recorded gems are not a socket-capacity check. A short item link leaves enhancements unknown.', 'A rögzített gemek száma nem socketellenőrzés. Rövid item linknél az enchant és a gem ismeretlen.'), ('Restore Guild', 'Guild Note visszaállítása'), ('Restore Officer', 'Officer Note visszaállítása'), ('Rules and verified dates are local to this guild/client. Use one officer executor. Nothing runs automatically.', 'A szabályok és ellenőrzött dátumok ehhez a guildhez és klienshez tartoznak. Egy officer hajtsa végre a műveleteket. Semmi sem fut automatikusan.'), ('Safe mode updates empty or GRM-managed Guild Notes and canonical alt Officer Notes. GuildDKP complete balance/bank notes and QDKP2 payloads are protected, including Force mode.', 'A biztonságos mód az üres vagy GRM által kezelt Guild Note-okat és a szabványos alt Officer Note-okat frissíti. A teljes GuildDKP-egyenleg, a banknote és a QDKP2-adatok Force módban is védettek.'), ('Saved guild snapshot | Read-only | Public fields only', 'Mentett guildadatok | Csak olvasható | Csak nyilvános mezők'), ('Set as person main', 'Beállítás mainként'), ('Skill-up colour differs from item rarity. Select a recipe, then Craft inputs for quantities and local stock.', 'A skill-up szín különbözik az item qualitytől. Receptsor után a Craft alapanyagok mutat mennyiséget és helyi készletet.'), ('Snapshots are local rollback material and are never synchronized to guild peers.', 'A pillanatképek helyi visszaállításra szolgálnak; nem szinkronizálódnak a guildtagokhoz.'), ('Sources for this item', 'Az item forrásai'), ('Target main or any managed character of the target person', 'A célszemély mainje vagy bármely kezelt karaktere'), ('Teaching item currently unusable', 'A tanító item jelenleg nem használható'), ('Unknown item or profile', 'Ismeretlen item vagy profil'), ('Unlearned; native teaching item usable', 'Nem ismert; a tanító item natívan használható'), ('Unlearned; native teaching item usable (current character)', 'Nem ismert; a tanító item natívan használható (aktuális karakter)'), ('Whisper requests / officer approval', 'Whisperkérelmek / officer-jóváhagyás'), ('Write Guild Note', 'Guild Note írása'), ('Write canonical Alt Officer Note', 'Szabványos alt Officer Note írása'), ('Write generated Guild Note', 'Generált Guild Note írása'), ('main', 'main'), ('spell:', 'spell:')]
ALIASES = [(' forrás a Tárgyforrások nézetben', ' forrás a Itemforrások nézetben', 'SOURCES_IN_ITEM_SOURCES_3736DCEC'), ('Tárolórács az összevont tárgylista helyett', 'Tárolórács az összevont itemlista helyett', 'CONTAINER_GRID_INSTEAD_OF_COMBINED_ITEM_LIST_BB7BEE16'), ('Tárgy / pénz', 'Item / pénz', 'ITEM_MONEY_7564197C'), ('A tárgyindex hibás; a többi adatkör használható. ', 'Az itemindex hibás; a többi adatkör használható. ', 'ITEM_INDEX_FAILED_OTHER_CATEGORIES_REMAIN_USABLE_6F981837'), ('Tárgy, recept vagy ID', 'Item, recept vagy ID', 'ITEM_RECIPE_OR_ID_53A27CE5'), ('Tárgyak / tárolók / upgrade', 'Itemek / tárolók / upgrade', 'ITEMS_STORAGE_UPGRADES_42921A24'), ('Ismert személyes részösszeg. Guildbank, érkező és lejárt megfigyelések külön; a nem megfigyelt tárolókban további tárgyak lehetnek.', 'Ismert személyes részösszeg. Guildbank, érkező és lejárt megfigyelések külön; a nem megfigyelt tárolókban további itemek lehetnek.', 'KNOWN_PERSONAL_SUBTOTAL_GUILD_BANK_INCOMING_AND_EXPI_19149C82'), ('Nincs specializáció', 'Nincs spec', 'NO_SPECIALIZATION_7139BB28'), ('Az érkező levélcache nem növeli a saját készletet. Tárgyszűrőnél az ismeretlen metaadat nem feltételezett találat.', 'Az érkező levélcache nem növeli a saját készletet. Itemszűrőnél az ismeretlen metaadat nem feltételezett találat.', 'OBSERVED_STOCK_EXCLUDES_INCOMING_MAIL_FROM_THE_OWNED_B3EBC5A0'), ('Eredeti build 12340 skillreferencia. Trainer, reputáció, specializáció, race/class és szerverelérhetőség továbbra is ellenőrzendő.', 'Eredeti build 12340 skillreferencia. Trainer, reputáció, spec, race/class és szerverelérhetőség továbbra is ellenőrzendő.', 'ORIGINAL_BUILD_12340_SKILL_REFERENCE_TRAINER_REPUTAT_494C4F42'), ('A rögzített gemek száma nem socketellenőrzés. Rövid tárgylinknél az enchant és a gem ismeretlen.', 'A rögzített gemek száma nem socketellenőrzés. Rövid item linknél az enchant és a gem ismeretlen.', 'RECORDED_GEMS_ARE_NOT_A_SOCKET_CAPACITY_CHECK_A_SHOR_7643C4C6'), ('A skill-up szín különbözik a tárgyminőségtől. Receptsor után a Craft alapanyagok mutat mennyiséget és helyi készletet.', 'A skill-up szín különbözik az item qualitytől. Receptsor után a Craft alapanyagok mutat mennyiséget és helyi készletet.', 'SKILL_UP_COLOUR_DIFFERS_FROM_ITEM_RARITY_SELECT_A_RE_A46F0275'), ('A tárgy forrásai', 'Az item forrásai', 'SOURCES_FOR_THIS_ITEM_EEA1C01A'), ('A tanító tárgy jelenleg nem használható', 'A tanító item jelenleg nem használható', 'TEACHING_ITEM_CURRENTLY_UNUSABLE_470A20CF'), ('Ismeretlen tárgy vagy profil', 'Ismeretlen item vagy profil', 'UNKNOWN_ITEM_OR_PROFILE_BDDD356F'), ('Nem ismert; a tanító tárgy natívan használható', 'Nem ismert; a tanító item natívan használható', 'UNLEARNED_NATIVE_TEACHING_ITEM_USABLE_B0EB9B00'), ('Nem ismert; a tanító tárgy natívan használható (aktuális karakter)', 'Nem ismert; a tanító item natívan használható (aktuális karakter)', 'UNLEARNED_NATIVE_TEACHING_ITEM_USABLE_CURRENT_CHARAC_0D21E879')]
HAS_BUTTON_LAYOUT = True

def client():
    v=runtime('huHU')
    if v.globals().L is None:v.globals().L=v.globals().A.Locale
    return v

class TerminologyLayoutTests(unittest.TestCase):
    def test_corrected_source_labels_keep_multilingual_aliases(self):
        v=client();g=v.globals()
        for i,(before,after,key) in enumerate(ALIASES):
            with self.subTest(case=i):
                g.before=before;g.after=after;g.key=key
                for code in ('huHU','enUS','deDE','frFR','ruRU','zhCN'):
                    g.code=code
                    self.assertEqual(v.eval('L:Source(after,code)'),v.eval('L:TextID(key,code)'))
                    self.assertEqual(v.eval('L:Source(before,code)'),v.eval('L:Source(after,code)'))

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
