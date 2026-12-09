-- Generated raid payload; no frames, SavedVariables, polling or protected operations.
local M=MortoizesRaidFails
local ok,why=M:RegisterRaidPack("EyeOfEternity","0.10.0-RC8",{
["apiVersion"]=1,
["contextSpells"]={},
["damageRules"]={},
["destinationNPC"]={},
["episodeKeys"]={},
["mechanicRules"]={},
["numericGates"]={},
["positiveRules"]={},
["researchRoutes"]={},
["rules"]={["Fail_Malygos_ArcaneBreath"]={["boss"]="UNPORTED",["en"]="Malygos - Arcane Breath",["gap"]=3,["id"]="Fail_Malygos_ArcaneBreath",["legacyEvent"]="Fail_Malygos_ArcaneBreath",["playerOnly"]=true,["representativeSpell"]=56272,["spells"]={},["supported"]=false,["unavailableReason"]="No positive corpus event for this exact effect/player-exposure candidate; reference IDs are not enough.",["validated"]=false},["Fail_Malygos_Dot"]={["boss"]="UNPORTED",["en"]="Malygos - Dot",["gap"]=3,["id"]="Fail_Malygos_Dot",["legacyEvent"]="Fail_Malygos_Dot",["playerOnly"]=true,["representativeSpell"]=56092,["spells"]={},["supported"]=false,["unavailableReason"]="Requires a distinct state/ownership/target/extra-payload detector, not direct exposure.",["validated"]=false}},
["sharedRules"]={},
["specialRoutes"]={},
})
if not ok then M.raidModuleErrors["EyeOfEternity"]=why end
