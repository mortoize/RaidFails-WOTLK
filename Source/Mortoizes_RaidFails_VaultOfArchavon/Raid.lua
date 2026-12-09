-- Generated raid payload; no frames, SavedVariables, polling or protected operations.
local M=MortoizesRaidFails
local ok,why=M:RegisterRaidPack("VaultOfArchavon","0.10.0-RC8",{
["apiVersion"]=1,
["contextSpells"]={[58965]=true,[64216]=true,[66684]=true,[67332]=true},
["damageRules"]={[64215]="EMALON_CHAIN"},
["destinationNPC"]={},
["episodeKeys"]={},
["mechanicRules"]={["Fail_Emalon_LightningNova"]={["kind"]="ASSIGN",["sources"]={[33993]=true}}},
["numericGates"]={},
["positiveRules"]={},
["researchRoutes"]={["SPELL_DAMAGE:64216"]={"Fail_Emalon_LightningNova"},["SPELL_DAMAGE:66684"]={"Fail_Koralon_FlameCinder"},["SPELL_DAMAGE:67332"]={"Fail_Koralon_FlameCinder"},["SPELL_PERIODIC_DAMAGE:58965"]={"Fail_Archavon_ChokingCloud"},["SPELL_PERIODIC_DAMAGE:66684"]={"Fail_Koralon_FlameCinder"},["SPELL_PERIODIC_DAMAGE:67332"]={"Fail_Koralon_FlameCinder"}},
["rules"]={["EMALON_CHAIN"]={["boss"]="Emalon",["en"]="Chain Lightning",["gap"]=2,["hu"]="Chain Lightning",["id"]="EMALON_CHAIN",["legacyEvent"]="Fail_Emalon_ChainLightning",["spells"]={64215},["validated"]=false},["Fail_Archavon_ChokingCloud"]={["boss"]="Archavon",["en"]="Choking Cloud",["gap"]=3,["id"]="Fail_Archavon_ChokingCloud",["observationSummary"]="Observed damage to a raid participant. Review role, strategy and circumstances before assigning responsibility.",["participant"]="target",["playerOnly"]=true,["researchSource"]="Research_Closure_2026_11_12/IMPLEMENTATION_CARDS.json",["spells"]={58965},["supported"]=true,["validated"]=false},["Fail_Emalon_LightningNova"]={["boss"]="Emalon",["en"]="Lightning Nova",["gap"]=3,["id"]="Fail_Emalon_LightningNova",["observationSummary"]="Observed damage to a raid participant. Review role, strategy and circumstances before assigning responsibility.",["participant"]="target",["playerOnly"]=true,["researchSource"]="Research_Closure_2026_11_12/IMPLEMENTATION_CARDS.json",["spells"]={64216},["supported"]=true,["validated"]=false},["Fail_Koralon_FlameCinder"]={["boss"]="Koralon",["en"]="Flaming Cinder",["gap"]=3,["id"]="Fail_Koralon_FlameCinder",["observationSummary"]="Observed damage to a raid participant. Review role, strategy and circumstances before assigning responsibility.",["participant"]="target",["playerOnly"]=true,["researchSource"]="Research_Closure_2026_11_12/IMPLEMENTATION_CARDS.json",["spells"]={66684,67332},["supported"]=true,["validated"]=false},["Fail_Koralon_MeteorFist"]={["boss"]="UNPORTED",["en"]="Koralon - Meteor Fist",["gap"]=3,["id"]="Fail_Koralon_MeteorFist",["legacyEvent"]="Fail_Koralon_MeteorFist",["playerOnly"]=true,["representativeSpell"]=68161,["spells"]={},["supported"]=false,["unavailableReason"]="Requires a distinct state/ownership/target/extra-payload detector, not direct exposure.",["validated"]=false}},
["sharedRules"]={["EMALON_CHAIN"]=true},
["specialRoutes"]={},
})
if not ok then M.raidModuleErrors["VaultOfArchavon"]=why end
