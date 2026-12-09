-- Generated raid payload; no frames, SavedVariables, polling or protected operations.
local M=MortoizesRaidFails
local ok,why=M:RegisterRaidPack("RubySanctum","0.10.0-RC8",{
["apiVersion"]=1,
["contextSpells"]={},
["damageRules"]={[74648]="Fail_Halion_MeteorStrike",[75877]="Fail_Halion_MeteorStrike",[75878]="Fail_Halion_MeteorStrike",[75879]="Fail_Halion_MeteorStrike",[75947]="Fail_Halion_MeteorStrike",[75948]="Fail_Halion_MeteorStrike",[75949]="Fail_Halion_MeteorStrike",[75950]="Fail_Halion_MeteorStrike",[75951]="Fail_Halion_MeteorStrike",[75952]="Fail_Halion_MeteorStrike",[77846]="HALION_CUTTER"},
["destinationNPC"]={},
["episodeKeys"]={},
["mechanicRules"]={},
["numericGates"]={},
["positiveRules"]={},
["researchRoutes"]={},
["rules"]={["Fail_Halion_MeteorStrike"]={["boss"]="Halion",["en"]="Halion - Meteor Strike",["gap"]=3,["id"]="Fail_Halion_MeteorStrike",["legacyEvent"]="Fail_Halion_MeteorStrike",["playerOnly"]=true,["representativeSpell"]=75952,["spells"]={74648,75877,75878,75879,75952,75951,75950,75949,75948,75947},["supported"]=true,["validated"]=false},["HALION_CUTTER"]={["boss"]="Halion",["en"]="Twilight Cutter",["gap"]=3,["hu"]="Twilight Cutter",["id"]="HALION_CUTTER",["legacyEvent"]="Fail_Halion_TwilightCutter",["spells"]={77846},["validated"]=false}},
["sharedRules"]={},
["specialRoutes"]={},
})
if not ok then M.raidModuleErrors["RubySanctum"]=why end
