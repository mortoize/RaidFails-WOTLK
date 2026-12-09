-- Generated raid payload; no frames, SavedVariables, polling or protected operations.
local M=MortoizesRaidFails
local ok,why=M:RegisterRaidPack("ObsidianSanctum","0.10.0-RC8",{
["apiVersion"]=1,
["contextSpells"]={[56908]=true,[57491]=true,[57581]=true},
["damageRules"]={},
["destinationNPC"]={},
["episodeKeys"]={},
["mechanicRules"]={["Fail_Sartharion_Breath"]={["kind"]="TANK",["sources"]={[28860]=true}}},
["numericGates"]={},
["positiveRules"]={},
["researchRoutes"]={["SPELL_DAMAGE:56908"]={"Fail_Sartharion_Breath"},["SPELL_DAMAGE:57491"]={"Fail_Sartharion_LavaWaves"},["SPELL_DAMAGE:57581"]={"Fail_Sartharion_VoidZone"},["SPELL_PERIODIC_DAMAGE:57491"]={"Fail_Sartharion_LavaWaves"}},
["rules"]={["Fail_Sartharion_Breath"]={["boss"]="Sartharion",["en"]="Flame Breath",["gap"]=3,["id"]="Fail_Sartharion_Breath",["observationSummary"]="Observed damage to a raid participant. Review role, strategy and circumstances before assigning responsibility.",["participant"]="target",["playerOnly"]=true,["researchSource"]="Research_Closure_2026_11_12/IMPLEMENTATION_CARDS.json",["spells"]={56908},["supported"]=true,["validated"]=false},["Fail_Sartharion_LavaWaves"]={["boss"]="Sartharion",["en"]="Flame Tsunami",["gap"]=3,["id"]="Fail_Sartharion_LavaWaves",["observationSummary"]="Observed damage to a raid participant. Review role, strategy and circumstances before assigning responsibility.",["participant"]="target",["playerOnly"]=true,["researchSource"]="Research_Closure_2026_11_12/IMPLEMENTATION_CARDS.json",["spells"]={57491},["supported"]=true,["validated"]=false},["Fail_Sartharion_TailLash"]={["boss"]="UNPORTED",["en"]="Sartharion - Tail Lash",["gap"]=3,["id"]="Fail_Sartharion_TailLash",["legacyEvent"]="Fail_Sartharion_TailLash",["playerOnly"]=true,["representativeSpell"]=56910,["spells"]={},["supported"]=false,["unavailableReason"]="No exact player-positive raw fixture. Candidate effect may target an NPC; kept disabled.",["validated"]=false},["Fail_Sartharion_VoidZone"]={["boss"]="Sartharion",["en"]="Void Blast",["gap"]=3,["id"]="Fail_Sartharion_VoidZone",["observationSummary"]="Observed damage to a raid participant. Review role, strategy and circumstances before assigning responsibility.",["participant"]="target",["playerOnly"]=true,["researchSource"]="Research_Closure_2026_11_12/IMPLEMENTATION_CARDS.json",["spells"]={57581},["supported"]=true,["validated"]=false}},
["sharedRules"]={},
["specialRoutes"]={},
})
if not ok then M.raidModuleErrors["ObsidianSanctum"]=why end
