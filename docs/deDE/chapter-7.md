# Kampfkontext und Export

Die Übersicht enthält Kampfkontext und Zuweisungen. Kontextaufzeichnungen können Interrupts, Dispels, Todesfälle, Auferstehungen und ausgewählte Zauberereignisse enthalten. Jede Begegnung hat ihren eigenen Zeitursprung; die Tabelle identifiziert die Begegnung. Es ist kein vollständiges Kampfprotokoll.

Zuordnungsergebnisse bleiben Produzentenberichte: ERFOLG, VERWEISUNG, UNKNOWN und CANCELLED werden nicht automatisch zu Strafen. Raid Cooldowns besitzt Aufgaben und deren Auswertung. Raid Fails wirft keine Zaubersprüche aus oder weist Spieler neu zu.

Mehr > Die Exportauswahl öffnet kopierbaren Text für jeden ausgewählten Zug, einschließlich Beweisen, Entscheidungen, Revisionen von Audits, Zuordnungskontext, ungültig gemachten Bewertungen und Datenzählern. Die Limits pro realem Pull bleiben 500 Vorfälle, 24 Beweisreihen pro Vorfall, 2000 Kontextereignisse und 200 Zuordnungsergebnisse. Ein synthetischer Export wird ausdrücklich als DEMO gekennzeichnet.

## Direkter Dateiexport

Unter Windows x64 mit LuaJIT schreibt `/mrf exportfile` die ausgewählten Begegnungen in eine neue Datei, ohne den gesamten Text in einem Eingabefeld zu öffnen. Der Dateipfad erscheint im lokalen Chat. `/mrf exportfile stop` bricht den Vorgang ab. Der ursprüngliche Verlauf und die Einstellungen bleiben maßgeblich. Andere Clients öffnen den normalen kopierbaren Export. Ein Export ist auf 64 MiB begrenzt; wähle bei Bedarf weniger Begegnungen. DEMO-Daten eignen sich zum Ausprobieren. Das abschließende Flush kann den Hauptthread anhalten; dies ist keine Speichermigration und keine Garantie für vollständig blockierungsfreie Dateioperationen.
