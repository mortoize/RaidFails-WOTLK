# LibMortoizeWrathAPI API1 – független RaidFails review

2026-12-17. Vizsgált termékforrás: a helper `8a270fff4c4d6d269be722edecc1dfe3570c288d` commitjának öt payloadja, változatlanul beágyazva. API1/minor1; a fő Lua SHA256 `c133839ed8032568e9510b5a7ce865e113de8a2c133097f0f5eb11c032be57f2`. A fájlonkénti pin a `wrath-helper-lock.json` része.

A root tényleges `Development/test_library.py` suite-ját külön, read-only futtattam: **50/50 PASS**, Lua5.1 és LuaJIT2.1. A review nem módosította a helper repositoryját. A tényleges RaidFails fő TOC és LoD payloadok saját suite-ja41tesztet futtat, köztük7378route-végrehajtást (527út ×7providerprofil ×2motor), és ugyanígy fut az actualZIP-ből. Ezek modellezett kliens-API-val végzett eredmények, nem natív C/FPS minősítés.

## Helyesség, hiba és callback-scope

- A GetCombatLogEventInfo csak legalább8supplied callbackértékkel használ native gettert. A teljes explicit arity és minden átadott érték a frissességi referencia; internal/trailingnil megmarad. Native-only/short ingress0return, verziómarker nem ad kivételt.
- A11→8fejlécadapter pontosan a3/7/11modern mezőt hagyja el, teljes tail mellett. A NativeHeader típusvizsgálata, finite/integer flag és raw equality megőrzi a false/nil/opaque-reference különbséget. Hiba/empty/stale/csonka/schemaeltérés eredeti legacytuple-t ad, egyszeri eredményként; a getter hibaszövege nem kerül a consumerbe.
- Getter helyreállhat, eltűnhet vagy namespace-only lehet: a forrás mindenhíváskor oldja fel, nincs tartós failure-blacklist. A capability `available` jelenlétet jelent; nem működés-/teljesítményelfogadás. A generation ebben a statelessverzióban minor, nem általános objektum-/eseményrevision.
- A nested/pre-entry latest-event felülírást dual-args mellett az eredeti callbackkel való összevetés kezeli. Két azonos valós esemény két getter/consumer dispatch marad. Native-only eseményt nem állít elő a library: a nem minősített C-context problémát nem rejti el egy frame-/timestamp-cache.
- A diagnostic CaptureCombatLogEvent új `.n` recordkonténert ad, és a library nem tartja meg. A szabványos CLEU skalármezői saját recordba kerülnek. Opaque/nem szabványos payloadobjektumok azonosságát az adapter szándékosan őrzi; ez nem általános mélymásoló graphserializer. A normál hot path továbbra a tuplegetter.

## Lifecycle és tulajdonos

Nem jön létre frame, timer, subscription, queue, közös eventbuffer vagy aura-cache. Emiatt nincs nullconsumer háttérscan és nincs új RF→WA/ElvUI runtimefüggés. A változatlan LibStub2 bootstrap és a library előbb töltődik be a saját adapterénél; a standalone RF fixture ezt tényleges TOC-val igazolja.

A NewLibrary azonosminor/nagyobbminor esetén nem írja felül az aktív facade-ot; a library implementációi a minor bejelentése előtt elkészülnek, végleges hozzárendelésük nem hív külső consumert. A teszt több beágyazott példányt, régebbi/newerminort és meglévő ownermező azonosságát vizsgálja. Ez jelenleg nem állapotos lease/cache migrációs bizonyíték; ilyen állapotot az első verzió nem vezet be. Ha később kerül bele aura/cache/dispatcher, külön staged-upgrade, nested borrowed-visitor, owner-release és callbackhiba kapu kell.

Az identitáshelper egyetlen typed/fresh UnitGUID olvasást ad; a callernek továbbra feladata a query előtti/utáni GUID és saját pull/world/roster epoch vizsgálata. Az RF ezért saját RAM-frissességi őreit megtartja. A helper nem szerepkör-, jogosultság-, assignment-, caster-felelősség- vagy pénzügyi döntési gazda.

## RaidFails befogadási határ

A vékony saját adapter API_VERSION1 és releváns methodtype szerint választ. Hiányos sharedservice, kivétel, üres vagy hibás arity esetén eredeti teljes legacytuple fallback; üres/rövid ingress explicit DROP Normalize előtt. A pcall/capture védőréteg költsége a teljes pipeline mérésének része, nem állítunk gyorsulást csak a library névből.

A későbbi RC3 review a no-native hot pathot külön lezárta: callbackenként friss, protected GetCapability eredmény `available/legacy` esetén az eredeti tuple közvetlenül visszatér, resultpack és shared tuplegetter nélkül. A tényleges Runtime2000eseményes kontrollja motoronként0shared tuplegetter-hívást igazol; a natív getter késői telepítése és eltávolítása a következő callbacken megfigyelt. Nincs capability/frame/timestamp cache. A methodcallcount nem natív CPU/FPS-mérés.

A valódi Runtime→Rules→incident/evidence tesztek kétmotoron ellenőrzik a role/defensive/threat rebindet, mob+participant kötést, pull/epochváltást, következő route leállítását, nested gettert és a történeti evidence megőrzését. Az eredeti8prefix normalizer és review/scope/MRC-owner/SV/wire változatlan. A worldgap csak az élő query/tank/pin/mirror kontextust üríti; a pull incident/timeline története nem törlődik.

**Eredmény:** a vizsgált stateless API1 szerződésre nem találtam blokkoló hibát. A pontos source/ZIP, kölcsönhatási és natív build/performance elfogadás külön kapu; a review nem teljesíti helyettük a hiányzó natív minősítést. Az indokolt legacy fallback és native-only tiltás ennek része.
