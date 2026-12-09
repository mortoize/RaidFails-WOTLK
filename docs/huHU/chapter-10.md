# Parancsok és integrációk

A raidmodulok instance-belépéskor vagy encounterkezdés előtt automatikusan betöltődnek. Az alapaddont és mind a kilenc modulmappát együtt telepítsd, majd indítsd újra a klienst. ElvUI > Raidmodulok alatt látható az állapot és a Modul betöltése művelet. A beállítások, demó és korábbi ellenőrzés az összes raid betöltése nélkül is működik. A hiányzó vagy eltérő verziójú modul hibát jelez.

Az ElvUI Mechanikaszerepek oldala pull előtt állítja a várt tankmechanikákat és a kiosztott soakokat. A natív MAINTANK/TANK szerep és a friss, támadóhoz tartozó threat együtt azonosítja az aktív tankot; a class vagy egy defensive önmagában kevés. Az Aktív tank maradhat a helyén alapból be van kapcsolva Blistering Cold, Slime Spray és Festergut Malleable Goo esetén. Co-tank és más soaker mechanikánként választható. A kiosztás és stratégia a következő pullhoz rögzül; korábbi előzményt nem ír át. A várt, kiosztott, kivédett és küszöb alatti hatások az Incidensek > Kontextus alatt maradnak, személyes függő számláló nélkül. Hiányzó szerep/forrásadatnál a kontextus Ismeretlen; indokolt kézi ellenőrzés lehetséges. Defile, Shadow Trap, Twilight Cutter és Frost Bomb esetén nincs általános tankkivétel.

/mrf: teljes kezelőablak. /mrf after: kompakt encounterösszefoglaló. /mrf help: kereshető súgó az ElvUI-ban. /mrf demo: kitalált encounterek betöltése/alaphelyzetbe állítása. /mrf cleardemo: demó eltávolítása. /mrf start <DBM mod ID>: támogatott kézi megfigyelés indítása harcon kívül. /mrf stop: lezárás. A kézi lezárás nem igazolt bosskill.

Az ElvUI adja a profil médiáját, fontjait, skinjeit és beállításait. Az ElvUI_OptionsUI igény szerint töltődik, nem TOC-függőség. A DBM kezeli az encounter életciklusát és a combat log rögzítését; a Raid Fails nem indítja vagy állítja le a combat-log fájlt.

A Raid Cooldowns verziózott helyi eredmény-API-t használ. A SavedVariables nevei, sémája és korábbi fogyasztói megmaradnak. Minden pénzügyi adat a GuildDKP tulajdona. Nincs távoli ellenőrzésszinkron, tetszőleges bejövő pénzügyi parancs, noteírás, inspectloop vagy LibFail-csere.
