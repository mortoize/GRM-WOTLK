if not GRM335 or not GRM335.Enabled then return end
local W=type(LibStub)=="table" and LibStub.GetLibrary and LibStub:GetLibrary("LibMortoizeWhisper-1.0",true)
if not W then return end
local G,P=GRM335,GRM335.Permissions
G.Whisper=W
local p={apiVersion=1,id="grm",module="GRM",version=G.Version,roots={"?grm","?profile"},
    title={enUS="Main/alt and profile",huHU="Main/alt és profil"}}
p.status=function() return P.Can("ApproveRequests") and "ready" or "restricted" end
p.visible=function(ctx)
    return (ctx.localOnly or ctx.character and (P.Member(ctx.character) or P.PolicyValid() and P.Policy().allowExternalRequests==true)) and true or false
end
p.help=function(ctx,topic)
    if topic and topic~="main" and topic~="profile" then return {W:T("Topic not found. Use ?help grm.","Nincs ilyen téma. Használd: ?help grm.",ctx.language)} end
    if topic=="profile" then return {
        "?grm profile Ret/Holy, 6.2k/4.3k (Eng, JC)",
        W:T("?grm profile clear - request clearing manual fields.","?grm profile clear - kézi mezők törlésének kérelme.",ctx.language),
        W:T("Short form: ?profile ...; requests require officer approval.","Rövid alak: ?profile ...; a kérelmekhez officer jóváhagyása kell.",ctx.language)} end
    return {W:T("?grm main MainName - main/alt link request.","?grm main Mainnév - main/alt-kapcsolási kérelem.",ctx.language),
        W:T("?grm main none - unlink request. DKP-bank is separate.","?grm main none - kapcsolatbontási kérelem. A DKP-bank külön adat.",ctx.language),
        W:T("Profile examples: ?help grm profile. Requests need officer approval.","Profilpéldák: ?help grm profile. A kérelmekhez officer jóváhagyása kell.",ctx.language)}
end
p.execute=function(ctx,root,arg)
    if not ctx.character then return end
    local command
    if root=="?profile" then command="?profile "..arg else
        local verb,body=arg:match("^(%S+)%s*(.-)$")
        verb=verb and verb:lower()
        if verb~="main" and verb~="profile" then return W:Notice(ctx.sender,W:T("Use ?grm main MainName or ?help grm profile.","Használat: ?grm main Mainnév vagy ?help grm profile.",ctx.language)) end
        command="?"..verb.." "..body
    end
    local _,reason=G.Requests.OnWhisper(command,ctx.character,true)
    if reason=="COOLDOWN" then W:Notice(ctx.sender,W:T("Please wait five seconds before another GRM request.","A következő GRM-kérés előtt várj öt másodpercet.",ctx.language)) end
end
W:RegisterProvider(p);G.WhisperProvider=true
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
    elseif text=="External requests are disabled." then hu="Külső karakterektől nálam nem fogadható kérelem."
    elseif text:find("needs officer review",1,true) then hu="A módosítás officer ellenőrzésére vár. Keresd a kérelem kezelőjét."
    elseif text=="Invalid GearScore" then hu="Érvénytelen GS-érték. Példa: ?profile Ret/Holy, 6.2k/4.3k"
    elseif text:find("Unknown specialization:",1,true)==1 then hu="Ismeretlen spec: "..text:sub(25)..". Példák: ?help grm profile"
    elseif text=="Specialization is not valid for this character's class" then hu="A spec nem használható ennek a karakternek a classához."
    elseif text=="Unknown or duplicate profession" then hu="Ismeretlen vagy ismételt szakma. Példák: ?help grm profile"
    elseif text=="Canonical Guild Note exceeds the 31-byte limit" then hu="A profil rövidített Guild Note formája hosszabb 31 bájtnál."
    end
    if en:find("request was approved.",1,true) or en:find("request was rejected.",1,true) or en:find("needs officer review",1,true) then return W:Outcome(sender,W:T(en,hu)) end
    return W:Notice(sender,W:T(en,hu))
end
