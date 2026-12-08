-- Generated help index. Body strings are in the optional documentation addon.
local L=_G["ElvUI_GRM_DocumentationLocale"]
L.guide={order={"installation","start","roster","profile","notes","permissions","whisper","inbox","qdkp","rules","sync","external","upgrade","personal","compact","professionlink","localization"},locales={}}
L.guideDataAddon="ElvUI_GRM_Documentation"
L.guideState="not-ready"
function L:EnsureGuide()
 if self.guideDataReady then self.guideState="ready";return true end
 if self.guideState=="loading"or self.guideState=="error"then return false end
 if InCombatLockdown and InCombatLockdown()then return false end
 self.guideState="loading"
 local ok,reason
 if LoadAddOn then
  local success,value,err=pcall(LoadAddOn,self.guideDataAddon)
  ok=success and value;reason=success and err or value
 end
 if ok and self.guideDataReady then self.guideState="ready";self.guideError=nil;return true end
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
 ["start"]=page("enUS","start","Getting started"),
 ["roster"]=page("enUS","roster","Roster and main / alt"),
 ["profile"]=page("enUS","profile","Builds and profiles"),
 ["notes"]=page("enUS","notes","Public and protected notes"),
 ["permissions"]=page("enUS","permissions","Permissions"),
 ["whisper"]=page("enUS","whisper","The two whisper commands"),
 ["inbox"]=page("enUS","inbox","Approving requests"),
 ["qdkp"]=page("enUS","qdkp","DKP and native notes"),
 ["rules"]=page("enUS","rules","Rules and verified dates"),
 ["sync"]=page("enUS","sync","Synchronization"),
 ["external"]=page("enUS","external","External characters"),
 ["upgrade"]=page("enUS","upgrade","Upgrade and troubleshooting"),
 ["personal"]=page("enUS","personal","Own characters"),
 ["compact"]=page("enUS","compact","Roster reports and traffic"),
 ["professionlink"]=page("enUS","professionlink","Online profession link"),
 ["localization"]=page("enUS","localization","Languages and the EC guide"),
}
L.guide.locales["huHU"]={
 ["installation"]=page("huHU","installation","Telepítés és frissítés"),
 ["start"]=page("huHU","start","Első lépések"),
 ["roster"]=page("huHU","roster","Roster és main–alt csoportok"),
 ["profile"]=page("huHU","profile","Build 1, Build 2 és profilok"),
 ["notes"]=page("huHU","notes","Nyilvános és védett adatok"),
 ["permissions"]=page("huHU","permissions","Jogosultságok és rangpárok"),
 ["whisper"]=page("huHU","whisper","A két whisper parancs"),
 ["inbox"]=page("huHU","inbox","Kérelmek jóváhagyása"),
 ["qdkp"]=page("huHU","qdkp","DKP-védelem és natív note-ok"),
 ["rules"]=page("huHU","rules","Szabályok és ellenőrzött dátumok"),
 ["sync"]=page("huHU","sync","Szinkron és adatvédelem"),
 ["external"]=page("huHU","external","Ellenőrzött külső karakterek"),
 ["upgrade"]=page("huHU","upgrade","Frissítés és hibaelhárítás"),
 ["personal"]=page("huHU","personal","Saját karakterek"),
 ["compact"]=page("huHU","compact","Taglista: adatközlés és forgalom"),
 ["professionlink"]=page("huHU","professionlink","Online szakmalink"),
 ["localization"]=page("huHU","localization","Nyelvek és az EC súgó"),
}
L.guide.locales["deDE"]={
 ["installation"]=page("deDE","installation","Installation und Aktualisierungen"),
 ["start"]=page("deDE","start","Angefangen haben"),
 ["roster"]=page("deDE","roster","Roster und Main / Alt"),
 ["profile"]=page("deDE","profile","Builds und Profile"),
 ["notes"]=page("deDE","notes","Öffentliche und geschützte Notizen"),
 ["permissions"]=page("deDE","permissions","Genehmigungen"),
 ["whisper"]=page("deDE","whisper","Die beiden Flüsterbefehle"),
 ["inbox"]=page("deDE","inbox","Genehmigung von Anträgen"),
 ["qdkp"]=page("deDE","qdkp","DKP und native Notes"),
 ["rules"]=page("deDE","rules","Regeln und verifizierte Daten"),
 ["sync"]=page("deDE","sync","Synchronisation"),
 ["external"]=page("deDE","external","Externe Zeichen"),
 ["upgrade"]=page("deDE","upgrade","Upgrade und Troubleshooting"),
 ["personal"]=page("deDE","personal","Eigene Charaktere"),
 ["compact"]=page("deDE","compact","Roster-Berichte und Traffic"),
 ["professionlink"]=page("deDE","professionlink","Online-Berufslink"),
 ["localization"]=page("deDE","localization","Sprachen und der EG-Leitfaden"),
}
L.guide.locales["frFR"]={
 ["installation"]=page("frFR","installation","Installation et mises à jour"),
 ["start"]=page("frFR","start","Commencer"),
 ["roster"]=page("frFR","roster","Liste et main / alt"),
 ["profile"]=page("frFR","profile","Constructions et profils"),
 ["notes"]=page("frFR","notes","Notes publiques et protégées"),
 ["permissions"]=page("frFR","permissions","Autorisations"),
 ["whisper"]=page("frFR","whisper","Les deux ordres murmurent"),
 ["inbox"]=page("frFR","inbox","Approbation des demandes"),
 ["qdkp"]=page("frFR","qdkp","DKP et notes natives"),
 ["rules"]=page("frFR","rules","Règles et dates vérifiées"),
 ["sync"]=page("frFR","sync","Synchronisation"),
 ["external"]=page("frFR","external","Caractères externes"),
 ["upgrade"]=page("frFR","upgrade","Mise à jour et dépannage"),
 ["personal"]=page("frFR","personal","Caractères propres"),
 ["compact"]=page("frFR","compact","Rapports sur la liste et le trafic"),
 ["professionlink"]=page("frFR","professionlink","Lien professionnel en ligne"),
 ["localization"]=page("frFR","localization","Les langues et le guide de la CE"),
}
L.guide.locales["esES"]={
 ["installation"]=page("esES","installation","Instalación y actualizaciones"),
 ["start"]=page("esES","start","Comenzar"),
 ["roster"]=page("esES","roster","Listado y principal / alt"),
 ["profile"]=page("esES","profile","Construcciones y perfiles"),
 ["notes"]=page("esES","notes","Notas públicas y protegidas"),
 ["permissions"]=page("esES","permissions","Permisos"),
 ["whisper"]=page("esES","whisper","Los dos comandos de susurros"),
 ["inbox"]=page("esES","inbox","Solicitudes de aprobación"),
 ["qdkp"]=page("esES","qdkp","DKP y notas nativas"),
 ["rules"]=page("esES","rules","Reglas y fechas verificadas"),
 ["sync"]=page("esES","sync","Sincronización"),
 ["external"]=page("esES","external","Personajes externos"),
 ["upgrade"]=page("esES","upgrade","Actualización y solución de problemas"),
 ["personal"]=page("esES","personal","Personajes propios"),
 ["compact"]=page("esES","compact","Informes de la lista y tráfico"),
 ["professionlink"]=page("esES","professionlink","Enlace de profesión en línea"),
 ["localization"]=page("esES","localization","Idiomas y guía de la CE"),
}
L.guide.locales["esMX"]={
 ["installation"]=page("esMX","installation","Instalación y actualizaciones"),
 ["start"]=page("esMX","start","Comenzar"),
 ["roster"]=page("esMX","roster","Listado y principal / alt"),
 ["profile"]=page("esMX","profile","Construcciones y perfiles"),
 ["notes"]=page("esMX","notes","Notas públicas y protegidas"),
 ["permissions"]=page("esMX","permissions","Permisos"),
 ["whisper"]=page("esMX","whisper","Los dos comandos de susurros"),
 ["inbox"]=page("esMX","inbox","Solicitudes de aprobación"),
 ["qdkp"]=page("esMX","qdkp","DKP y notas nativas"),
 ["rules"]=page("esMX","rules","Reglas y fechas verificadas"),
 ["sync"]=page("esMX","sync","Sincronización"),
 ["external"]=page("esMX","external","Personajes externos"),
 ["upgrade"]=page("esMX","upgrade","Actualización y solución de problemas"),
 ["personal"]=page("esMX","personal","Personajes propios"),
 ["compact"]=page("esMX","compact","Informes de la lista y tráfico"),
 ["professionlink"]=page("esMX","professionlink","Enlace de profesión en línea"),
 ["localization"]=page("esMX","localization","Idiomas y guía de la CE"),
}
L.guide.locales["ruRU"]={
 ["installation"]=page("ruRU","installation","Установка и обновления"),
 ["start"]=page("ruRU","start","Начало работы"),
 ["roster"]=page("ruRU","roster","Реестр и основной / альт"),
 ["profile"]=page("ruRU","profile","Постройки и профили"),
 ["notes"]=page("ruRU","notes","Публичные и защищенные ноты"),
 ["permissions"]=page("ruRU","permissions","Разрешения"),
 ["whisper"]=page("ruRU","whisper","Две команды шепота"),
 ["inbox"]=page("ruRU","inbox","Утверждение просьб"),
 ["qdkp"]=page("ruRU","qdkp","DKP и нативные ноты"),
 ["rules"]=page("ruRU","rules","Правила и проверенные даты"),
 ["sync"]=page("ruRU","sync","Синхронизация"),
 ["external"]=page("ruRU","external","Внешние персонажи"),
 ["upgrade"]=page("ruRU","upgrade","Обновление и устранение неполадок"),
 ["personal"]=page("ruRU","personal","Собственные персонажи"),
 ["compact"]=page("ruRU","compact","Отчеты реестра и трафик"),
 ["professionlink"]=page("ruRU","professionlink","Ссылка на онлайн-профессию"),
 ["localization"]=page("ruRU","localization","Языки и руководство ЕС"),
}
L.guide.locales["koKR"]={
 ["installation"]=page("koKR","installation","설치 및 업데이트"),
 ["start"]=page("koKR","start","시작하기"),
 ["roster"]=page("koKR","roster","로스터 및 메인 / alt"),
 ["profile"]=page("koKR","profile","빌드 및 프로파일"),
 ["notes"]=page("koKR","notes","공개 및 보호 된 노트"),
 ["permissions"]=page("koKR","permissions","제출하기"),
 ["whisper"]=page("koKR","whisper","두 개의 수퍼 명령"),
 ["inbox"]=page("koKR","inbox","Approving 요청"),
 ["qdkp"]=page("koKR","qdkp","DKP 및 기본 노트"),
 ["rules"]=page("koKR","rules","규칙 및 검증된 날짜"),
 ["sync"]=page("koKR","sync","동기화 기능"),
 ["external"]=page("koKR","external","외부 문자"),
 ["upgrade"]=page("koKR","upgrade","업그레이드 및 문제 해결"),
 ["personal"]=page("koKR","personal","자기자명"),
 ["compact"]=page("koKR","compact","로스터 보고 및 교통"),
 ["professionlink"]=page("koKR","professionlink","온라인 직업 링크"),
 ["localization"]=page("koKR","localization","언어 및 EC 가이드"),
}
L.guide.locales["zhCN"]={
 ["installation"]=page("zhCN","installation","安装和更新"),
 ["start"]=page("zhCN","start","开始"),
 ["roster"]=page("zhCN","roster","名册和主要/备选案文"),
 ["profile"]=page("zhCN","profile","构建和配置"),
 ["notes"]=page("zhCN","notes","公开和受保护的笔记"),
 ["permissions"]=page("zhCN","permissions","权限"),
 ["whisper"]=page("zhCN","whisper","两个低语命令"),
 ["inbox"]=page("zhCN","inbox","核准请求"),
 ["qdkp"]=page("zhCN","qdkp","DKP 和原生笔记"),
 ["rules"]=page("zhCN","rules","规则和核实日期"),
 ["sync"]=page("zhCN","sync","同步"),
 ["external"]=page("zhCN","external","外部字符"),
 ["upgrade"]=page("zhCN","upgrade","升级和排除出问题"),
 ["personal"]=page("zhCN","personal","自有字符"),
 ["compact"]=page("zhCN","compact","名册报告和流量"),
 ["professionlink"]=page("zhCN","professionlink","在线职业链接"),
 ["localization"]=page("zhCN","localization","语文和欧共体指南"),
}
L.guide.locales["zhTW"]={
 ["installation"]=page("zhTW","installation","安裝和更新"),
 ["start"]=page("zhTW","start","開始"),
 ["roster"]=page("zhTW","roster","名冊和主要/備選案文"),
 ["profile"]=page("zhTW","profile","構建和配置"),
 ["notes"]=page("zhTW","notes","公開和受保護的筆記"),
 ["permissions"]=page("zhTW","permissions","許可權"),
 ["whisper"]=page("zhTW","whisper","兩個低語命令"),
 ["inbox"]=page("zhTW","inbox","核准請求"),
 ["qdkp"]=page("zhTW","qdkp","DKP 和原生筆記"),
 ["rules"]=page("zhTW","rules","規則和核實日期"),
 ["sync"]=page("zhTW","sync","同步"),
 ["external"]=page("zhTW","external","外部字元"),
 ["upgrade"]=page("zhTW","upgrade","升級和排除出問題"),
 ["personal"]=page("zhTW","personal","自有字元"),
 ["compact"]=page("zhTW","compact","名冊報告和流量"),
 ["professionlink"]=page("zhTW","professionlink","線上職業連結"),
 ["localization"]=page("zhTW","localization","語文和歐共體指南"),
}
