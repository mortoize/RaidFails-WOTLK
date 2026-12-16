# Combatkontextus és export

Az Áttekintés Combatkontextus és Kiosztások nézetet is tartalmaz. A kontextusban interruptok, dispellek, halálok, resurrectionök és kiválasztott spellesemények szerepelhetnek. Minden encounter saját időkezdettel rendelkezik; a táblázat jelzi, melyik encounterhez tartozik a sor. Ez nem teljes combat log.

A kiosztási eredmény a küldő addon jelentése: SUCCESS, DEVIATION, UNKNOWN és CANCELLED nem válik automatikusan büntetéssé. A kiosztást és értékelését a Raid Cooldowns kezeli. A Raid Fails nem castol spellt, és nem oszt át játékosokat.

A Továbbiak > Kijelölés exportálása minden kijelölt pull másolható adatait nyitja meg: bizonyíték, döntés, auditverzió, kiosztási kontextus, érvénytelenített ellenőrzés és kihagyottadat-számlálók. Valódi pullonként legfeljebb 500 incidens, incidensenként 24 bizonyítéksor, továbbá 2000 kontextusesemény és 200 kiosztási eredmény tárolható. A szintetikus export DEMO jelölést kap.

## Közvetlen fájlexport

Windows x64 LuaJIT kliensen a `/mrf exportfile` új fájlba írja a kijelölt encountereket anélkül, hogy a teljes szöveget szerkesztőmezőbe töltené. A fájl útvonala a helyi chatben jelenik meg. A `/mrf exportfile stop` megszakítja a munkát. Az eredeti előzmények és beállítások maradnak az adatforrások. Más klienseken a szokásos másolható export nyílik meg. Egy export legfeljebb 64 MiB; szükség esetén jelölj ki kevesebb encountert. Kipróbálható DEMO adatokkal is. A lezáró flush megakaszthatja a főszálat; ez nem tárolómigráció vagy teljesen várakozásmentes lemezkezelés.
