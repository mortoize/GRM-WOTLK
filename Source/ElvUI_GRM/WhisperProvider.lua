if not GRM335 or not GRM335.Enabled then return end
local W=type(LibStub)=="table" and LibStub.GetLibrary and LibStub:GetLibrary("LibMortoizeWhisper-1.0",true)
if not W then return end
local G,P=GRM335,GRM335.Permissions
G.Whisper=W
local p={apiVersion=1,id="grm",module="GRM",version=G.Version,roots={"?grm","?profile"},
    title={enUS="Main/alt and profile",huHU="Main/alt és profil"}}
p.status=function()
    if not P.ready then
        return "pending","ROSTER_PENDING"
    end
    if P.Can("ApproveRequests") then return "ready" end
    return "restricted","RECEIVER_NOTE_RIGHTS"
end
p.visible=function(ctx)
    return (ctx.localOnly or ctx.character and (P.Member(ctx.character) or P.PolicyValid() and P.Policy().allowExternalRequests==true)) and true or false
end
p.helpWhenUnavailable=true
-- Public command syntax is independent of request eligibility and roster readiness.
p.helpVisible=true
p.helpArguments=true
p.topics={"main","profile","spec","prof","gs","examples","requests"}
p.catalogueTopics={"main","profile","prof","gs","examples","requests"}
for _,class in ipairs(G.SpecModel.ClassOrder) do p.catalogueTopics[#p.catalogueTopics+1]="spec "..class:lower() end
-- Syntax stays public; complete commands still use the native Requests owner.
p.helpStatusAtEnd=true
p.helpMode="stream"
p.executeHidden=true
local function senderClass(ctx)
    local key=ctx.character and G.Roster.ResolveCharacterKey(ctx.character)
    local record=key and G.Roster.GetRecord and G.Roster.GetRecord(key)
    return record and G.SpecModel.ResolveClass(record.classFile)
end
local examples={WARRIOR="Fury",HUNTER="MM",PALADIN="Ret",PRIEST="Disc",SHAMAN="Enha",DRUID="Boomy",MAGE="Fire",ROGUE="Combat",WARLOCK="Affli",DEATHKNIGHT="UDK"}
local function exampleSpec(class) return examples[class] end
local function profileExample(class)
    local spec=exampleSpec(class)
    return spec and "?grm profile "..spec.." 6400 (Eng, JC)" or "?grm profile (Eng, JC)"
end
p.helpQuery=function(ctx,root,arg)
    if root=="?profile" then if W:Trim(arg)=="" then return "grm profile" end;return end
    local verb,body=W:Trim(arg):match("^(%S+)%s*(.-)$")
    verb=verb and verb:lower()
    if not verb then return "grm" end
    if verb=="help" or verb=="?" then return "grm"..(body~="" and " "..body or "") end
    if verb=="main" or verb=="profile" then if body=="" then return "grm "..verb end;return end
    if verb=="spec" then
        local class=G.SpecModel.ResolveClass(body)
        if body=="" or body:lower()=="all" or class then return "grm spec"..(body~="" and " "..(class and class:lower() or body) or "") end
        return
    end
    if verb=="prof" or verb=="gs" then if body=="" then return "grm "..verb end;return end
    if verb=="examples" or verb=="requests" then return "grm "..arg end
    return "grm"
end
p.diagnostics=function(ctx)
    local function t(en,hu)return W:T(en,hu,ctx.language)end
    local function native(fn)
        if type(fn)~="function" then return t("API missing","API hiányzik") end
        local ok,value=pcall(fn)
        if not ok then return t("API error","API-hiba") end
        return (value==true or value==1) and t("yes","igen") or t("no","nem")
    end
    return {
        t("GRM receiver: ","GRM fogadó: ")..G.Util.PlayerName().." / "..tostring(GetRealmName and GetRealmName() or "?"),
        t("Guild Note edit: ","Guild Note-írás: ")..native(CanEditPublicNote),
        t("Officer Note edit: ","Officer Note-írás: ")..native(CanEditOfficerNote),
        t("GRM request permission: ","GRM kérelemkezelési jog: ")..(P.Can("ApproveRequests") and t("yes","igen") or t("no","nem")),
        t("Guild roster ready: ","Guildnévsor kész: ")..(P.ready and t("yes","igen") or t("no","nem"))}
end
p.help=function(ctx,topic,argument)
    local function t(en,hu)return W:T(en,hu,ctx.language)end
    local topics={specs="spec",professions="prof",profession="prof",fields="profile"}
    topic=topics[topic] or topic
    local model=G.SpecModel
    local ownClass=senderClass(ctx)
    local spec=exampleSpec(ownClass)
    local function label(row) return row.value==row.name and row.value or row.value.." ("..row.name..")" end
    if topic=="spec" then
        local class=argument and model.ResolveClass(argument) or not argument and ownClass
        local selected=argument and ownClass and model.ParseInput(argument,ownClass)
        if selected then class=ownClass end
        if argument and not class and argument~="all" then return {
            "GRM - Spec",
            t("Unknown Class or spec: ","Ismeretlen Class vagy spec: ")..argument,
            t("Your choices: ?help grm spec. Another Class: ?help grm spec warrior. Full list: ?help grm spec all.","Saját választások: ?help grm spec. Másik Class: ?help grm spec warrior. Teljes lista: ?help grm spec all.")}
        end
        if class then
            local rows=model.Describe(class);local choice=selected or exampleSpec(class) or rows[1].value
            local lines={"GRM - "..model.ClassNames[class]..t(" specs"," spec")}
            lines[#lines+1]=t("Choices:","Választható értékek:")
            for _,row in ipairs(rows) do lines[#lines+1]="  "..label(row) end
            lines[#lines+1]=t("Submit spec only: ","Csak spec beküldése: ").."?grm spec "..choice
            lines[#lines+1]=t("Submit spec + GS: ","Spec + GS beküldése: ").."?grm profile "..choice.." 6400"
            lines[#lines+1]=t("Two Builds: ","Két Build: ").."?grm profile "..rows[1].value.."/"..rows[2].value.." 6400/5800"
            lines[#lines+1]=t("Build 1/2 follow talent-group positions, not MS/OS. An officer approves submitted requests.","A Build 1/2 Talent-csoporthely, nem MS/OS. A beküldött kérelmet officer hagyja jóvá.")
            if class=="DRUID" then lines[#lines+1]=t("Feral is the general tree; Cat and Bear select the role explicitly.","A Feral az általános Talent-fa; a Cat és Bear kifejezetten szerepet választ.") end
            return lines
        end
        local lines={t("GRM - Full spec list, by Class","GRM - Teljes spec-lista, Classonként")}
        for _,key in ipairs(model.ClassOrder) do
            local values={};for _,row in ipairs(model.Describe(key)) do values[#values+1]=label(row) end
            lines[#lines+1]=model.ClassNames[key]..": "..table.concat(values,"; ")
        end
        lines[#lines+1]=t("Details for your character: ?help grm spec. Another Class: ?help grm spec warrior.","Saját karaktered részletei: ?help grm spec. Másik Class: ?help grm spec warrior.")
        lines[#lines+1]=t("Submit a spec: ?grm spec Fury (Warrior example). Use a spec valid for your own Class.","Spec beküldése: ?grm spec Fury (Warrior-példa). A saját Classodhoz érvényes specet használd.")
        return lines
    elseif argument then return {t("A Class or spec argument is supported only by ?help grm spec.","Class- vagy specparaméter csak a ?help grm spec témához adható.")}
    elseif topic=="prof" then
        local lines={t("GRM - Professions","GRM - Szakmák"),t("Choices (token = profession):","Választható értékek (rövidítés = szakma):")}
        for _,row in ipairs(G.Profile.GetProfessionChoices()) do
            if row.value~="" then lines[#lines+1]=G.Profile.GetProfessionAbbreviation(row.value).." = "..row.value end
        end
        lines[#lines+1]=t("Submit: ?grm prof Eng JC. Full names are accepted too: ?grm prof Engineering Jewelcrafting.","Beküldés: ?grm prof Eng JC. Teljes névvel is lehet: ?grm prof Engineering Jewelcrafting.")
        lines[#lines+1]=t("Choose at most two different professions. One value clears the second manual slot. Learned professions do not change; an officer approves the request.","Legfeljebb két különböző szakma. Egy érték törli a második kézi szakmahelyet. A tanult szakmák nem változnak; a kérelmet officer hagyja jóvá.")
        return lines
    elseif topic=="profile" then return {
        "GRM - "..(ownClass and model.ClassNames[ownClass].." " or "")..t("profile","profil"),
        t("Combined example: ","Együttes példa: ")..profileExample(ownClass),
        t("Individual fields:","Külön mezők:")..(spec and " ?grm spec "..spec..";" or "").." ?grm gs 6400; ?grm prof Eng JC",
        t("Specs and GS may be separated by a space or comma. Omitted fields stay unchanged. Short form: ?profile ...",
          "A spec és GS között szóköz vagy vessző is lehet. A kihagyott mező megmarad. Rövid alak: ?profile ..."),
        t("Clear manual data: ?grm profile clear. Detected talents, equipment and learned professions remain available.","Kézi adat törlése: ?grm profile clear. A megfigyelt Talent, felszerelés és tanult szakmák megmaradnak."),
        t("Choices: ?help grm spec; ?help grm prof; ?help grm gs. Maximum 2 Builds, 2 professions, 100 input bytes and 31 bytes in the canonical Guild Note.","Választások: ?help grm spec; ?help grm prof; ?help grm gs. Max. 2 Build, 2 szakma, 100 bemeneti bájt és 31 bájtos kanonikus Guild Note."),
        t("Result: a pending request, with no immediate note change. An officer approves the request.","Eredmény: függő kérelem, azonnali note-változás nélkül. A kérelmet officer hagyja jóvá.")}
    elseif topic=="main" then return {
        "GRM - Main/alt",
        t("Link your character to a main: ?grm main MainName. Replace MainName with your main character's name.","A karaktered mainhez kapcsolása: ?grm main MainNeve. A MainNeve helyére a fő karaktered nevét írd."),
        t("Remove the link: ?grm main none.","Kapcsolat bontása: ?grm main none."),
        t("DKP-bank is separate: ?dkp link MainName.","A DKP-bank külön adat: ?dkp link MainNeve."),
        t("Result: an officer-approved request. The chosen main must be eligible. A sender outside the guild needs the receiver's explicit permission.","Eredmény: officer-jóváhagyásra váró kérelem. A main legyen választható. Guilden kívüli küldő kérését a fogadónak külön engedélyeznie kell.")}
    elseif topic=="gs" then return {
        "GRM - GS (GearScore)",
        t("Submit GS only: ?grm gs 6400. Allowed: 1000-9999; 6.4k also means 6400.","Csak GS beküldése: ?grm gs 6400. Engedett: 1000-9999; a 6.4k is 6400."),
        t("Two Builds: ?grm gs 6400/5800. The first value belongs to Build 1, the second to Build 2.","Két Build: ?grm gs 6400/5800. Az első érték a Build 1-hez, a második a Build 2-höz tartozik."),
        t("Combined with a spec: ","Speccel együtt: ")..(spec and "?grm profile "..spec.." 6400" or "?help grm profile"),
        t("Use a decimal point. GLS and iLvl are different values; this command accepts GS only. An officer approves submitted manual data.","Tizedespontot használj. A GLS és az iLvl más érték; ez a parancs csak GS-t fogad. A kézi adat jóváhagyásra vár.")}
    elseif topic=="examples" then return {
        t("GRM - Examples for your character","GRM - Példák a saját karakteredhez"),
        profileExample(ownClass),
        t("Profession pair: ?grm prof Eng JC","Szakmapár: ?grm prof Eng JC"),
        t("GS: ?grm gs 6400. Clear manual data: ?profile clear.","GS: ?grm gs 6400. Kézi adat törlése: ?profile clear."),
        t("Each command is a separate whisper about the sending character. Use your own Class specs. Wait five seconds between requests; an officer approves changes.","Minden parancs külön whisper, a küldő karakterről. A saját Classod specjét használd. Kérések között várj öt másodpercet; a módosítást officer hagyja jóvá.")}
    elseif topic=="requests" then return {
        t("GRM - Request results","GRM - Kérelmek eredménye"),
        t("Received/pending: waiting for officer approval. No profile, main/alt link or Guild Note has changed yet.","Beérkezett/pending: officer-jóváhagyásra vár. A profil, main/alt-kapcsolat és Guild Note még nem változott."),
        t("Applying/writing: execution or native note readback is pending.","Applying/writing: végrehajtásra vagy natív note-visszaolvasásra vár."),
        t("Approved/rejected: final decision. Failed/review: contact the handling officer. Officer interface: /grm requests.","Approved/rejected: végső döntés. Failed/review: a kezelő officer segít. Officer-felület: /grm requests."),
        t("Duplicates stay one request. Native rights, verified Class and current note are checked before applying. A sent whisper is not a server delivery acknowledgement.","Az ismétlés egyetlen kérelem marad. Alkalmazás előtt ellenőrzik a natív jogot, az igazolt Classt és az aktuális note-ot. Az elküldött whisper nem szerveres kézbesítési igazolás.")}
    elseif topic then return {t("Unknown topic. Start here: ?help grm","Ismeretlen téma. Innen indulj: ?help grm")}
    end
    return {
        "GRM - Main/alt, "..t("profile and requests","profil és kérelmek"),
        t("Set your main: ?grm main MainName. Remove the link: ?grm main none.","Main megadása: ?grm main MainNeve. Kapcsolat bontása: ?grm main none."),
        t("Submit a spec: ","Spec beküldése: ")..(spec and "?grm spec "..spec or "?help grm spec"),
        t("Submit spec + GS: ","Spec + GS beküldése: ")..(spec and "?grm profile "..spec.." 6400" or "?help grm profile"),
        t("Submit professions: ?grm prof Eng JC. Submit GS only: ?grm gs 6400.","Szakmák beküldése: ?grm prof Eng JC. Csak GS: ?grm gs 6400."),
        t("Choice lists: ?help grm spec; ?help grm prof. Main details: ?help grm main. Combined fields: ?help grm profile.","Választási listák: ?help grm spec; ?help grm prof. Main részletei: ?help grm main. Mezők együtt: ?help grm profile."),
        t("Every change needs officer approval. Help and empty commands do not submit requests.","Minden módosítást officer hagy jóvá. A súgó és az üres parancs nem küld kérelmet.")}
end
p.execute=function(ctx,root,arg)
    if not ctx.character then return W:Notice(ctx.sender,W:T("Only local-realm characters are supported.","Csak azonos realmű karakter támogatott.",ctx.language)) end
    local command
    if root=="?profile" then command="?profile "..arg else
        local verb,body=arg:match("^(%S+)%s*(.-)$")
        verb=verb and verb:lower()
        if verb=="spec" or verb=="gs" or verb=="prof" then
            local key=G.Roster.ResolveCharacterKey(ctx.character)
            local canonical,error=G.Requests.ProfileCommand(verb,body,key)
            if not canonical then return G.WhisperReply(ctx.sender,error) end
            command="?profile "..canonical
        elseif verb=="main" or verb=="profile" then command="?"..verb.." "..body
        else return W:Notice(ctx.sender,W:T("Use ?grm main MainName or ?help grm profile.","Használat: ?grm main Mainnév vagy ?help grm profile.",ctx.language)) end
    end
    local _,reason=G.Requests.OnWhisper(command,ctx.character,true)
    if reason=="COOLDOWN" then W:Notice(ctx.sender,W:T("Please wait five seconds before another GRM request.","A következő GRM-kérés előtt várj öt másodpercet.",ctx.language)) end
end
local registered,registrationError=W:RegisterProvider(p)
G.WhisperProvider=registered==true
G.WhisperProviderError=registrationError
-- Keep the existing request lifecycle as the sole source of requester outcomes.
function G.WhisperReply(sender,text)
    local en=text
    local kind=text:match("^Your (%a+) request")
    local noun=kind=="main" and "main/alt-" or "profil"
    local hu=text
    if text:find("Request queued for officer approval:",1,true) then hu="A kérelmed beérkezett, officer jóváhagyására vár."
    elseif text:find("Request already recorded:",1,true) then
        local state=text:match(": (%a+)")
        local labels={pending="jóváhagyásra vár",approved="jóváhagyva",rejected="elutasítva",failed="ellenőrzés szükséges",review="officer ellenőrzésére vár",applying="írás-visszaigazolásra vár"}
        hu="Ez a kérelmed már rögzítve van: "..(labels[state] or "ellenőrzés szükséges")..". Nem indult új kérelem."
    elseif text:find("request was approved.",1,true) then hu="A "..noun.."kérelmedet jóváhagyták."
    elseif text:find("request was rejected.",1,true) then hu="A "..noun.."kérelmedet elutasították. Keresd a kérelmet kezelő officert."
    elseif text:find("Use ?main",1,true) then en="Use ?grm main MainName or ?grm main none.";hu="Használat: ?grm main Mainnév vagy ?grm main none."
    elseif text=="External requests are disabled." then hu="A fogadó guildnévsora nem igazolt guildtagként; guilden kívüli kérés itt nem fogadható. A fogadó ellenőrizze a guildnévsort és a külső kérések engedélyét."
    elseif text=="The guild roster changed. Please retry after the roster refresh." then hu="A guildnévsor sorrendje megváltozott; frissítésre várok. Próbáld újra néhány másodperc múlva."
    elseif text:find("needs officer review",1,true) then hu="A módosítás officer ellenőrzésére vár. Keresd a kérelem kezelőjét."
    elseif text=="GearScore must be between 1000 and 9999" then hu="A GS 1000 és 9999 közötti érték lehet. Formátumok: ?help grm gs"
    elseif text=="One or two professions are allowed" then hu="Egy vagy két különböző szakma adható meg. Lista: ?help grm prof"
    elseif text=="Only Build 1 and Build 2 are supported" then hu="Legfeljebb Build 1 és Build 2 adható meg. Példák: ?help grm examples"
    elseif text=="Invalid GearScore" then hu="Érvénytelen GS-érték. Példa: ?profile Ret/Holy, 6.2k/4.3k"
    elseif text:find("Unknown specialization:",1,true)==1 then hu="Ismeretlen spec: "..text:sub(25)..". Lista: ?help grm spec"
    elseif text=="Specialization is not valid for this character's class" then hu="A spec nem használható ennek a karakternek a classához."
    elseif text=="Unknown or duplicate profession" then hu="Ismeretlen vagy ismételt szakma. Lista: ?help grm prof"
    elseif text=="Canonical Guild Note exceeds the 31-byte limit" then hu="A profil rövidített Guild Note formája hosszabb 31 bájtnál."
    elseif text=="To clear manual data, use ?grm profile clear" then hu="Kézi adat törlése: ?grm profile clear. A spec/GS/szakma rövid parancsa nem törölhet teljes profilt."
    elseif text=="To combine fields, use ?grm profile" then hu="Több mező együtt: ?grm profile Fury 6400 (Eng, JC). A spec/gs/prof rövid parancs csak a megnevezett mezőt fogadja."
    elseif text=="Profile input exceeds 100 bytes" then hu="A profil bemenete legfeljebb 100 bájt lehet."
    end
    if en:find("request was approved.",1,true) or en:find("request was rejected.",1,true) or en:find("needs officer review",1,true) then return W:Outcome(sender,W:T(en,hu)) end
    return W:Notice(sender,W:T(en,hu))
end
