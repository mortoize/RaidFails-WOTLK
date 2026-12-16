# Fight context and export

Overview includes Fight context and Assignments. Context records can contain interrupts, dispels, deaths, resurrections and selected spell events. Each encounter has its own time origin; the table identifies the encounter. It is not a full combat log.

Assignment results remain producer reports: SUCCESS, DEVIATION, UNKNOWN and CANCELLED do not automatically become penalties. Raid Cooldowns owns assignments and their evaluation. Raid Fails does not cast spells or reassign players.

More > Export selection opens copyable text for every selected pull, including evidence, decisions, audit revisions, assignment context, invalidated reviews and dropped-data counters. Limits per real pull remain 500 incidents, 24 evidence rows per incident, 2000 context events and 200 assignment results. A synthetic export is explicitly marked DEMO.

## Direct file export

On Windows x64 LuaJIT, `/mrf exportfile` writes the selected encounters to a new file without opening the full text in an edit box. The file path appears in local chat. `/mrf exportfile stop` cancels the job. The original history and settings remain authoritative. Other clients open the normal copyable export. Each export is limited to 64 MiB; select fewer encounters if needed. DEMO data can be used to try this safely. A final flush can pause the main thread; this is not a storage migration or a fully nonblocking disk guarantee.
