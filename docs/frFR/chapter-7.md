# Lutte contre le contexte et l'exportation

Aperçu comprend le contexte de combat et les tâches. Les enregistrements contextuels peuvent contenir des interruptions, des dissipations, des décès, des résurrections et des événements choisis.  Chaque rencontre a sa propre origine temporelle ; le tableau identifie la rencontre. Ce n'est pas un journal de combat complet.

Les résultats de l'affectation demeurent des rapports de producteurs : SUCCÈS, AVIATION, INNOVATION ET ANNULÉ ne deviennent pas automatiquement des pénalités. Raid Cooldowns possède des missions et leur évaluation. Raid Fails ne lance pas de sorts ou réassigner les joueurs.

Plus > La sélection d'exportation ouvre le texte copiable pour chaque tirage sélectionné, y compris les preuves, les décisions, les révisions de vérification, le contexte d'attribution, les examens invalidés et les compteurs de données abandonnés. Les limites par tirage réel demeurent 500 incidents, 24 rangées de preuves par incident, 2000 événements contextuels et 200 résultats d'affectation.  Une exportation synthétique est explicitement marquée DEMO.

## Export direct vers un fichier

Avec LuaJIT sous Windows x64, `/mrf exportfile` écrit les rencontres sélectionnées dans un nouveau fichier sans ouvrir tout le texte dans un champ de saisie. Le chemin apparaît dans le chat local. `/mrf exportfile stop` annule la tâche. L’historique et les réglages d’origine restent la référence. Les autres clients ouvrent l’export habituel à copier. Chaque export est limité à 64 Mio ; sélectionnez moins de rencontres si nécessaire. Les données DEMO permettent un essai. La synchronisation finale peut bloquer le fil principal ; ce n’est ni une migration du stockage ni une garantie d’accès au disque entièrement non bloquant.
