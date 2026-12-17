-- Generated help index. Body strings are in the optional documentation addon.
local L=_G["Mortoizes_RaidFails_DocumentationLocale"]
L.guide={order={"installation","chapter-1","chapter-2","chapter-3","chapter-4","chapter-5","chapter-6","chapter-7","chapter-8","chapter-9","chapter-10","chapter-11","localization"},locales={}}
L.guideDataAddon="Mortoizes_RaidFails_Documentation"
L.guideState="not-ready"
function L:EnsureGuide()
 if self.guideDataReady then self.guideState="ready";return true end
 if self.guideState=="loading"or self.guideState=="error"then return false end
 if InCombatLockdown and InCombatLockdown()then return false end
 self.guideState="loading"
 local ok,reason
 local owner=_G.MortoizesRaidFails
 if type(owner)=="table"and type(owner.LoadOwnedAddOn)=="function"then
  local success,value,err,native=owner:LoadOwnedAddOn(self.guideDataAddon)
  if native and not success and not self.guideDataReady and LoadAddOn then success,value,err=pcall(LoadAddOn,self.guideDataAddon)end
  ok=success and value;reason=success and err or value
 elseif LoadAddOn then
  local success,value,err=pcall(LoadAddOn,self.guideDataAddon)
  ok=success and value;reason=success and err or value
 end
 if self.guideDataReady then self.guideState="ready";self.guideError=nil;return true end
 self.guideState="error";self.guideError=tostring(reason or"MISSING");return false
end
local function page(code,id,title)
 return setmetatable({title=title},{__index=function(t,key)
  if key~="text"then return end
  if not L:EnsureGuide()then
   return (L.TextID and L:TextID("HELP")or"Help")..": "..L.guideDataAddon.." ("..tostring(L.guideError or"combat")..")"
  end
  local selected=L.guideBodies[code]or{}
  local value=selected[id]or(L.guideBodies.enUS or{})[id]or""
  rawset(t,"text",value);return value
 end})
end
L.guide.locales["enUS"]={
 ["installation"]=page("enUS","installation","Installation and updates"),
 ["chapter-1"]=page("enUS","chapter-1","Getting started"),
 ["chapter-2"]=page("enUS","chapter-2","Rules by raid / boss"),
 ["chapter-3"]=page("enUS","chapter-3","Incidents and involvement"),
 ["chapter-4"]=page("enUS","chapter-4","Review step by step"),
 ["chapter-5"]=page("enUS","chapter-5","DKP penalties and permissions"),
 ["chapter-6"]=page("enUS","chapter-6","History and archiving"),
 ["chapter-7"]=page("enUS","chapter-7","Fight context and export"),
 ["chapter-8"]=page("enUS","chapter-8","Demo / visual testing"),
 ["chapter-9"]=page("enUS","chapter-9","Troubleshooting"),
 ["chapter-10"]=page("enUS","chapter-10","Commands / integrations"),
 ["chapter-11"]=page("enUS","chapter-11","After encounter and external addons"),
 ["localization"]=page("enUS","localization","Languages and the EC guide"),
}
L.guide.locales["huHU"]={
 ["installation"]=page("huHU","installation","Telepítés és frissítés"),
 ["chapter-1"]=page("huHU","chapter-1","Első lépések"),
 ["chapter-2"]=page("huHU","chapter-2","Szabályok raid és boss szerint"),
 ["chapter-3"]=page("huHU","chapter-3","Incidensek és érintett játékosok"),
 ["chapter-4"]=page("huHU","chapter-4","Ellenőrzés lépésenként"),
 ["chapter-5"]=page("huHU","chapter-5","DKP-büntetések és jogosultságok"),
 ["chapter-6"]=page("huHU","chapter-6","Előzmények és archiválás"),
 ["chapter-7"]=page("huHU","chapter-7","Combatkontextus és export"),
 ["chapter-8"]=page("huHU","chapter-8","Demó és vizuális próba"),
 ["chapter-9"]=page("huHU","chapter-9","Hibaelhárítás"),
 ["chapter-10"]=page("huHU","chapter-10","Parancsok és integrációk"),
 ["chapter-11"]=page("huHU","chapter-11","Encounter után és külső addonok"),
 ["localization"]=page("huHU","localization","Nyelvek és az EC súgó"),
}
L.guide.locales["deDE"]={
 ["installation"]=page("deDE","installation","Installation und Aktualisierungen"),
 ["chapter-1"]=page("deDE","chapter-1","Angefangen haben"),
 ["chapter-2"]=page("deDE","chapter-2","Regeln von Raid / Boss"),
 ["chapter-3"]=page("deDE","chapter-3","Vorfälle und Beteiligung"),
 ["chapter-4"]=page("deDE","chapter-4","Review Schritt für Schritt"),
 ["chapter-5"]=page("deDE","chapter-5","DKP Strafen und Berechtigungen"),
 ["chapter-6"]=page("deDE","chapter-6","Geschichte und Archivierung"),
 ["chapter-7"]=page("deDE","chapter-7","Kampfkontext und Export"),
 ["chapter-8"]=page("deDE","chapter-8","Demo / Visuelle Prüfung"),
 ["chapter-9"]=page("deDE","chapter-9","Fehlerbehebung"),
 ["chapter-10"]=page("deDE","chapter-10","Befehle/Integrationen"),
 ["chapter-11"]=page("deDE","chapter-11","Nach Begegnung und externen Addons"),
 ["localization"]=page("deDE","localization","Sprachen und der EG-Leitfaden"),
}
L.guide.locales["frFR"]={
 ["installation"]=page("frFR","installation","Installation et mises à jour"),
 ["chapter-1"]=page("frFR","chapter-1","Commencer"),
 ["chapter-2"]=page("frFR","chapter-2","Règles par raid / patron"),
 ["chapter-3"]=page("frFR","chapter-3","Incidents et participation"),
 ["chapter-4"]=page("frFR","chapter-4","Examen étape par étape"),
 ["chapter-5"]=page("frFR","chapter-5","DKP sanctions et autorisations"),
 ["chapter-6"]=page("frFR","chapter-6","Histoire et archivage"),
 ["chapter-7"]=page("frFR","chapter-7","Lutte contre le contexte et l'exportation"),
 ["chapter-8"]=page("frFR","chapter-8","Démo / test visuel"),
 ["chapter-9"]=page("frFR","chapter-9","Dépannage"),
 ["chapter-10"]=page("frFR","chapter-10","Commandes / intégrations"),
 ["chapter-11"]=page("frFR","chapter-11","Après la rencontre et les addons externes"),
 ["localization"]=page("frFR","localization","Les langues et le guide de la CE"),
}
L.guide.locales["esES"]={
 ["installation"]=page("esES","installation","Instalación y actualizaciones"),
 ["chapter-1"]=page("esES","chapter-1","Comenzar"),
 ["chapter-2"]=page("esES","chapter-2","Reglas por asalto / jefe"),
 ["chapter-3"]=page("esES","chapter-3","Incidentes y participación"),
 ["chapter-4"]=page("esES","chapter-4","Paso a paso"),
 ["chapter-5"]=page("esES","chapter-5","DKP sanciones y permisos"),
 ["chapter-6"]=page("esES","chapter-6","Historia y archivo"),
 ["chapter-7"]=page("esES","chapter-7","Contexto de lucha y exportación"),
 ["chapter-8"]=page("esES","chapter-8","Demo / pruebas visuales"),
 ["chapter-9"]=page("esES","chapter-9","Solución de problemas"),
 ["chapter-10"]=page("esES","chapter-10","Comandos / integraciones"),
 ["chapter-11"]=page("esES","chapter-11","Después del encuentro y adiciones externas"),
 ["localization"]=page("esES","localization","Idiomas y guía de la CE"),
}
L.guide.locales["esMX"]={
 ["installation"]=page("esMX","installation","Instalación y actualizaciones"),
 ["chapter-1"]=page("esMX","chapter-1","Comenzar"),
 ["chapter-2"]=page("esMX","chapter-2","Reglas por asalto / jefe"),
 ["chapter-3"]=page("esMX","chapter-3","Incidentes y participación"),
 ["chapter-4"]=page("esMX","chapter-4","Paso a paso"),
 ["chapter-5"]=page("esMX","chapter-5","DKP sanciones y permisos"),
 ["chapter-6"]=page("esMX","chapter-6","Historia y archivo"),
 ["chapter-7"]=page("esMX","chapter-7","Contexto de lucha y exportación"),
 ["chapter-8"]=page("esMX","chapter-8","Demo / pruebas visuales"),
 ["chapter-9"]=page("esMX","chapter-9","Solución de problemas"),
 ["chapter-10"]=page("esMX","chapter-10","Comandos / integraciones"),
 ["chapter-11"]=page("esMX","chapter-11","Después del encuentro y adiciones externas"),
 ["localization"]=page("esMX","localization","Idiomas y guía de la CE"),
}
L.guide.locales["ruRU"]={
 ["installation"]=page("ruRU","installation","Установка и обновления"),
 ["chapter-1"]=page("ruRU","chapter-1","Начало работы"),
 ["chapter-2"]=page("ruRU","chapter-2","Правила рейда / босс"),
 ["chapter-3"]=page("ruRU","chapter-3","Инциденты и участие"),
 ["chapter-4"]=page("ruRU","chapter-4","Обзор шаг за шагом"),
 ["chapter-5"]=page("ruRU","chapter-5","DKP штрафы и разрешения"),
 ["chapter-6"]=page("ruRU","chapter-6","История и архивирование"),
 ["chapter-7"]=page("ruRU","chapter-7","Борьба с контекстом и экспортом"),
 ["chapter-8"]=page("ruRU","chapter-8","Демо / визуальное тестирование"),
 ["chapter-9"]=page("ruRU","chapter-9","устранение неполадок"),
 ["chapter-10"]=page("ruRU","chapter-10","Команды / Интеграции"),
 ["chapter-11"]=page("ruRU","chapter-11","После встречи и внешних дополнений"),
 ["localization"]=page("ruRU","localization","Языки и руководство ЕС"),
}
L.guide.locales["koKR"]={
 ["installation"]=page("koKR","installation","설치 및 업데이트"),
 ["chapter-1"]=page("koKR","chapter-1","시작하기"),
 ["chapter-2"]=page("koKR","chapter-2","raid / 보스에 의해 규칙"),
 ["chapter-3"]=page("koKR","chapter-3","사고 및 관련"),
 ["chapter-4"]=page("koKR","chapter-4","단계별 검토"),
 ["chapter-5"]=page("koKR","chapter-5","DKP 처벌 및 허가"),
 ["chapter-6"]=page("koKR","chapter-6","역사와 아카이브"),
 ["chapter-7"]=page("koKR","chapter-7","Fight 컨텍스트 및 수출"),
 ["chapter-8"]=page("koKR","chapter-8","데모 / 시각 테스트"),
 ["chapter-9"]=page("koKR","chapter-9","관련 링크"),
 ["chapter-10"]=page("koKR","chapter-10","명령 / 통합"),
 ["chapter-11"]=page("koKR","chapter-11","만남과 외부 애드온 후"),
 ["localization"]=page("koKR","localization","언어 및 EC 가이드"),
}
L.guide.locales["zhCN"]={
 ["installation"]=page("zhCN","installation","安装和更新"),
 ["chapter-1"]=page("zhCN","chapter-1","开始"),
 ["chapter-2"]=page("zhCN","chapter-2","搜查规则/头儿"),
 ["chapter-3"]=page("zhCN","chapter-3","事件和参与"),
 ["chapter-4"]=page("zhCN","chapter-4","逐步审查"),
 ["chapter-5"]=page("zhCN","chapter-5","DKP 处罚和许可"),
 ["chapter-6"]=page("zhCN","chapter-6","历史和档案"),
 ["chapter-7"]=page("zhCN","chapter-7","战斗背景和导出"),
 ["chapter-8"]=page("zhCN","chapter-8","演示/视觉测试"),
 ["chapter-9"]=page("zhCN","chapter-9","解决问题"),
 ["chapter-10"]=page("zhCN","chapter-10","命令/整合"),
 ["chapter-11"]=page("zhCN","chapter-11","遇到和外加后"),
 ["localization"]=page("zhCN","localization","语文和欧共体指南"),
}
L.guide.locales["zhTW"]={
 ["installation"]=page("zhTW","installation","安裝和更新"),
 ["chapter-1"]=page("zhTW","chapter-1","開始"),
 ["chapter-2"]=page("zhTW","chapter-2","搜查規則/頭兒"),
 ["chapter-3"]=page("zhTW","chapter-3","事件和參與"),
 ["chapter-4"]=page("zhTW","chapter-4","逐步審查"),
 ["chapter-5"]=page("zhTW","chapter-5","DKP 處罰和許可"),
 ["chapter-6"]=page("zhTW","chapter-6","歷史和檔案"),
 ["chapter-7"]=page("zhTW","chapter-7","戰鬥背景和匯出"),
 ["chapter-8"]=page("zhTW","chapter-8","演示/視覺測試"),
 ["chapter-9"]=page("zhTW","chapter-9","解決問題"),
 ["chapter-10"]=page("zhTW","chapter-10","命令/整合"),
 ["chapter-11"]=page("zhTW","chapter-11","遇到和外加後"),
 ["localization"]=page("zhTW","localization","語文和歐共體指南"),
}
