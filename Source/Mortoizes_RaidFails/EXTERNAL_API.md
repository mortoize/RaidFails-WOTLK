# Local external incident API 2

SavedVariables schema remains 1. No network transport and no financial commands are exposed. The producer and consumer must use the same client's GetTime() clock. Register once per session, before the pull where possible. Registration does not overwrite existing sources. A reload requires re-registration; historical incidents retain their readable title and source.

```lua
local F = MortoizesRaidFails
if F and F.GetCapabilities and F:GetCapabilities().externalIncidents == 2 then
    F:RegisterIncidentSource("ExampleCooldowns", {
        version = "1", displayName = "Example Cooldowns",
        rules = { dsac = {
            name = "Divine Guardian assignment", severity = "MEDIUM",
            description = "Assigned effect was not observed; review opportunity and cast/aura evidence."
        }}
    })
end
```

Publish only a producer-observed result. Do not manufacture MISSED from absence when the assignment was cancelled, opportunity was unknown, or the player was excluded. A cast is not proof that Divine Guardian affected its recipients.

```lua
local snapshot = F:GetEncounterSnapshot()
local ok, reason = F:PublishExternalIncident({
    apiVersion = 2, sourceId = "ExampleCooldowns", sourceVersion = "1",
    pullId = snapshot.pullId, ruleId = "dsac", eventId = "task:2",
    revision = 1, occurredAt = GetTime(), result = "LATE",
    involvedGUIDs = {casterGUID}, reason = "Cast observed after assigned deadline",
    assignment = {
        assignmentId = "task:2", planRevision = 1, coordinatorEpoch = 1,
        spellFamily = "Divine Guardian", expectedCasterGUID = casterGUID,
        expectedTargetGUID = targetGUID, windowStart = windowStart,
        windowEnd = deadline, observedCastAt = castTime,
        opportunity = "known"
    },
    evidence = {{time = castTime, event = "SPELL_CAST_SUCCESS",
        spellId = observedSpellId, sourceGUID = casterGUID}}
})
```

Use stable source+pull+event identity and an increasing positive integer revision. Results: MISSED, LATE, WRONG_TARGET, DEVIATION, UNKNOWN, SUCCESS, CANCELLED. Failure-like outcomes create reviewable observations, never Include decisions. UNKNOWN is context-only. SUCCESS/CANCELLED retract an existing incident; an initial success is kept as task state without adding an Events row.

Returns true for acceptance, false/stale for an old revision, nil/reason for rejection. Examples: schema_or_disabled, unknown_source_or_rule, source_disabled, wrong_pull, invalid_time, invalid_roster, rule_disabled, capacity, correction_window_closed. Inspect returns; registration and publication are not guaranteed simply because the addon is installed.

Limits: 20 sources, 50 rules/source, 200 external identities/pull, 500 total incidents/pull, 40 involved players, 24 evidence entries, 30 reviewed correction snapshots. Source ID 48 and rule ID 64 characters; event ID 128. IDs use letters/digits/underscore/dash/dot/colon. All participants and expected caster/target must belong to the pull roster. Evidence source/destination may reference NPCs. Numeric fields must be finite; event/evidence times must fit the local encounter window. Rendered strings strip WoW markup/control characters and are bounded.

Evidence fields: time, event, sourceGUID, destGUID, spellId, amount, outcome. Assignment fields: assignmentId, planRevision, coordinatorEpoch, spellFamily, expectedCasterGUID, expectedTargetGUID, windowStart/windowEnd, observedCastAt/observedAuraAt, opportunity, exclusionReason. Other fields are ignored. No arbitrary payload is retained by reference.

After FINAL, only an existing event may be corrected for 30 seconds, and only before another pull. The new timestamp/evidence must still refer to the completed encounter. Corrections invalidate current per-player decisions; prior decisions remain in export. Printed summaries cannot be recalled: corrections mark the pull and require manual reporting if desired. No refund, deduction or automatic re-sanction occurs.

EC > External addons enables/disables a registered source. Its rule configuration is under Rules > External addons > source. Existing rules snapshot at pull start; a source first registered during a pull snapshots on first accepted event. Producer registration is local cooperation, not a security boundary against malicious installed Lua.

The schema-1 PublishAssignmentResult API remains compatible. Its existing Cooldowns caller is bridged into generic DEVIATION/UNKNOWN observations and SUCCESS/CANCELLED retractions; it does not infer MISSED or fabricate deadlines. Raid Cooldowns itself was not changed by this release.
