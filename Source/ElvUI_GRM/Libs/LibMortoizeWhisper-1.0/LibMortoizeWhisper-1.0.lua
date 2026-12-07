-- LibMortoizeWhisper-1.0; original Mortoize ecosystem code, MIT license.
-- Original WoW 3.3.5a / Lua 5.1. No addon comm, saved chat or global API hooks.
local stub = _G.LibStub
if type(stub) ~= "table" or type(stub.NewLibrary) ~= "function" then return end
local W = stub:NewLibrary("LibMortoizeWhisper-1.0", 2)
if not W then return end
W.apiVersion = 1
W.providers = W.providers or {}
W.queue = W.queue or {}
W.buckets = W.buckets or {}
W.errors = W.errors or {}
W.settings = W.settings or {language="auto",publishInviteWord=false}
W.stats = W.stats or {help=0,commands=0,sent=0,dropped=0}
local order = {"dkp","grm","invite","dbm","cell"}
local aliases = {guilddkp="dkp",guildrostermanager="grm",mrc="invite",inv="invite",profile="grm"}
local reserved = {["?help"]=true,["?main"]=true,["?dkp"]=true,["?grm"]=true,["?profile"]=true}
local fixedOwners={["?dkp"]="dkp",["?grm"]="grm",["?profile"]="grm"}
local controls="["..string.char(1).."-"..string.char(31)..string.char(127).."]"
local function now() return GetTime and GetTime() or 0 end
function W:Trim(v) return type(v)=="string" and v:match("^ *(.-) *$") or "" end
function W:HasControl(v) return type(v)=="string" and (v:find(controls)~=nil or v:find("%z")~=nil) end
local languageCodes={enus="enUS",engb="enUS",en="enUS",huhu="huHU",hu="huHU",dede="deDE",frfr="frFR",eses="esES",esmx="esMX",ruru="ruRU",kokr="koKR",zhcn="zhCN",zhtw="zhTW"}
local localeOwners={"Mortoizes_WhisperHelper","ElvUI_GuildDKP","ElvUI_GRM","Mortoizes_RaidCooldowns"}
function W:Language(value)
 if type(value)=="string"and languageCodes[value:lower()]then return languageCodes[value:lower()]end
 for _,addon in ipairs(localeOwners)do local L=_G[addon.."_DocumentationLocale"];if L then return L:Language()end end
 if self.settings.language and languageCodes[self.settings.language:lower()]then return languageCodes[self.settings.language:lower()]end
 return languageCodes[(GetLocale and GetLocale()or"enUS"):lower()]or"enUS"
end
function W:T(en,hu,lang)
 local language=self:Language(lang)
 for _,addon in ipairs(localeOwners)do
  local L=_G[addon.."_DocumentationLocale"]
  if L and L.englishIndex[en]then return L:Text(en,hu,language)end
 end
 return language=="huHU"and(hu or en)or en
end
function W:ValidSender(v)
    return type(v)=="string" and #v>=2 and #v<=96 and not v:find("[ |;:]") and not self:HasControl(v) and v:sub(1,1)~="["
end
function W:LocalCharacter(v)
    if not self:ValidSender(v) then return end
    local name,realm=v:match("^([^%-]+)%-(.+)$")
    if not name then return v end
    local own=tostring(GetRealmName and GetRealmName() or ""):gsub("%s",""):lower()
    if realm:gsub("%s",""):lower()==own then return name end
end
function W:KnownSender(sender)
    local name=self:LocalCharacter(sender)
    if not name then return false end
    if UnitInRaid and UnitInRaid(name) or UnitInParty and UnitInParty(name) then return true end
    if GetNumGuildMembers and GetGuildRosterInfo then
        for i=1,GetNumGuildMembers(true) do
            local n=GetGuildRosterInfo(i)
            if n and n:lower()==name:lower() then return true end
        end
    end
    if GetNumFriends and GetFriendInfo then
        for i=1,GetNumFriends() do local n=GetFriendInfo(i);if n and n:lower()==name:lower() then return true end end
    end
    return false
end
function W:RegisterProvider(p)
    if type(p)~="table" or p.apiVersion~=1 or type(p.id)~="string" or not p.id:match("^[a-z]+$")
        or type(p.help)~="function" or type(p.status)~="function" then return false,"PROVIDER_API" end
    if p.roots~=nil and type(p.roots)~="table" then return false,"PROVIDER_ROOTS" end
    for _,root in ipairs(p.roots or {}) do
        if type(root)~="string" or not root:match("^%?[a-z][a-z0-9%-]*$") or root=="?help" or root=="?main" or fixedOwners[root] and fixedOwners[root]~=p.id then return false,"PROVIDER_ROOTS" end
    end
    local current=self.providers[p.id]
    if current and current~=p then self.errors[p.id]="DUPLICATE_PROVIDER";return false,"DUPLICATE_PROVIDER" end
    self.providers[p.id]=p;return true
end
function W:IDs()
    local ids,seen={},{}
    for _,id in ipairs(order) do if self.providers[id] then ids[#ids+1]=id;seen[id]=true end end
    local extra={}
    for id in pairs(self.providers) do if not seen[id] then extra[#extra+1]=id end end
    table.sort(extra);for _,id in ipairs(extra) do ids[#ids+1]=id end
    return ids
end
function W:Owner(root)
    local owner
    for id,p in pairs(self.providers) do
        for _,claim in ipairs(p.roots or {}) do
            if claim==root then
                if owner and owner~=id then self.errors[owner]="DUPLICATE_ROOT";self.errors[id]="DUPLICATE_ROOT";return nil,"CONFLICT" end
                owner=id
            end
        end
    end
    return owner
end
function W:Owns(id) return self.providers[id]~=nil end
function W:Status(p,ctx)
    if self.errors[p.id]=="DUPLICATE_PROVIDER" or self.errors[p.id]=="DUPLICATE_ROOT" then return "unavailable","CONFLICT" end
    local ok,state,reason=pcall(p.status,ctx)
    if not ok then self.errors[p.id]="PROVIDER_STATUS";return "unavailable","provider" end
    return state or "unavailable",reason
end
function W:Visible(p,ctx)
    if ctx.localOnly then return true end
    if not p.visible then return true end
    local ok,value=pcall(p.visible,ctx)
    if not ok then self.errors[p.id]="PROVIDER_VISIBILITY";return false end
    return value==true
end
function W:Context(sender,lang,localOnly)
    return {sender=sender,character=self:LocalCharacter(sender),language=self:Language(lang),localOnly=localOnly==true}
end
function W:Unavailable(ctx,id,state)
    local module=id=="invite" and "AutoInvite" or id:upper()
    if state=="inactive" then return module..self:T(" is stopped here. No operation was started."," nálam most leállított. Nem indult művelet.",ctx.language) end
    return module..self:T(" is not available here. Ask the current module operator."," nálam most nem elérhető. Kérj segítséget az aktuális kezelőtől.",ctx.language)
end
function W:TokenConflict(token)
    token=self:Trim(token)
    local first=token:match("^(%S+)")
    local root=first and first:lower()
    local owner,conflict
    if root then owner,conflict=self:Owner(root) end
    local dbm=token=="status" and IsAddOnLoaded and IsAddOnLoaded("DBM-Core") and GetAddOnMetadata and GetAddOnMetadata("DBM-Core","Version")=="10.1.13_alpha"
    return token=="" or #token>64 or token:find("|",1,true)~=nil or self:HasControl(token) or token:sub(1,1)=="["
        or root and reserved[root]==true or owner~=nil or conflict=="CONFLICT" or dbm==true or false
end
function W:Clarification(arg,ctx)
    local name=self:Trim(arg)
    if name=="" or #name>48 or name:find("[ %d|:%-;()]") or self:HasControl(name) then name=self:T("MainName","Mainnév",ctx.language) end
    return {self:T("Main/alt: ","Main/alt: ",ctx.language).."?grm main "..name.." | "..
        self:T("DKP bank: ","DKP-bank: ",ctx.language).."?dkp link "..name..". "..
        self:T("No request has been submitted.","Még nem küldtem kérelmet.",ctx.language)}
end
function W:BuildHelp(query,ctx)
    query=self:Trim(query)
    local tokens={}
    for token in query:gmatch("%S+") do tokens[#tokens+1]=token:lower() end
    if languageCodes[tokens[#tokens]] then
        ctx={sender=ctx.sender,character=ctx.character,localOnly=ctx.localOnly,language=languageCodes[tokens[#tokens]]}
        table.remove(tokens)
    end
    local key=tokens[1]
    if not key then
        local lines={}
        for _,id in ipairs(self:IDs()) do
            local p=self.providers[id]
            if p and self:Visible(p,ctx) then
                local state=self:Status(p,ctx)
                if state=="ready" or state=="inactive" then
                    local title=type(p.title)=="table" and (p.title[ctx.language] or p.title.enUS) or id
                    if type(title)~="string" then title=id end
                    lines[#lines+1]=title.." ("..(p.module or id:upper()).."): ?help "..id..
                        (state=="inactive" and self:T(" [stopped]"," [leállított]",ctx.language) or "")
                end
            end
        end
        if #lines==0 then lines[1]=self:T("No whisper module is available here.","Nálam most nincs elérhető whispermodul.",ctx.language) end
        local compact={}
        for i=1,#lines,2 do
            if lines[i+1] and #lines[i]+#lines[i+1]<230 then compact[#compact+1]=lines[i].." | "..lines[i+1]
            else compact[#compact+1]=lines[i];if lines[i+1] then compact[#compact+1]=lines[i+1] end end
        end
        return compact
    end
    if key=="main" then return self:Clarification("",ctx) end
    local id=aliases[key] or key
    local p=self.providers[id]
    if not p or not self:Visible(p,ctx) then
        local suggestion=key:sub(1,3)=="dkp" and "dkp" or key:sub(1,3)=="grm" and "grm" or nil
        return {suggestion and self:T("Did you mean ","Talán ",ctx.language).."?help "..suggestion.."?" or
            self:T("No such help module here. Available modules: ?help","Ilyen súgómodul nálam nincs. Elérhető modulok: ?help",ctx.language)}
    end
    local state,reason=self:Status(p,ctx)
    if state~="ready" then return {self:Unavailable(ctx,id,state)} end
    local page=1
    if tonumber(tokens[#tokens]) then page=tonumber(table.remove(tokens)) end
    if page%1~=0 or page<1 or page>16 then return {self:T("Invalid help page.","Érvénytelen súgóoldal.",ctx.language)} end
    local topic=tokens[2] or (key=="profile" and "profile" or nil)
    if #tokens>2 then return {self:T("Use ?help module [topic] [page].","Használat: ?help modul [téma] [oldal].",ctx.language)} end
    local ok,lines=pcall(p.help,ctx,topic)
    if not ok or type(lines)~="table" then self.errors[id]="PROVIDER_HELP";return {self:Unavailable(ctx,id,"unavailable")} end
    local chunks={}
    for i=1,math.min(#lines,24) do
        for _,line in ipairs(self:Split(lines[i],240)) do chunks[#chunks+1]=line end
    end
    local perPage=#chunks>3 and 2 or 3
    local pages=math.max(1,math.ceil(#chunks/perPage))
    if page>pages then return {self:T("No such page. ","Nincs ilyen oldal. ",ctx.language).."?help "..id} end
    local result={}
    for i=(page-1)*perPage+1,math.min(page*perPage,#chunks) do result[#result+1]=chunks[i] end
    if page<pages then result[#result+1]=self:T("More: ","Tovább: ",ctx.language).."?help "..id..(topic and " "..topic or "").." "..(page+1) end
    local stamp
    if p.stamp then
        local valid,value=pcall(p.stamp)
        if not valid then self.errors[id]="PROVIDER_STAMP";return {self:Unavailable(ctx,id,"unavailable")} end
        stamp=value
    end
    return result,function()
        return self:Visible(p,ctx) and self:Status(p,ctx)=="ready" and (not p.stamp or p.stamp()==stamp)
    end
end
-- Split by complete UTF-8 bytes; remove chat markup/control codes in helper output.
function W:Split(value,limit)
    local text=tostring(value or ""):gsub("|H.-|h(.-)|h","%1"):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("|",""):gsub(controls," "):gsub("%z"," ")
    local result={};limit=math.max(32,math.min(240,limit or 240))
    while #text>limit do
        local cut=limit
        while cut>0 and text:byte(cut+1)>=128 and text:byte(cut+1)<192 do cut=cut-1 end
        local word=text:sub(1,cut):match(".*()%s")
        if word and word>cut-40 then cut=word-1 end
        result[#result+1]=text:sub(1,cut);text=self:Trim(text:sub(cut+1))
    end
    if text~="" then result[#result+1]=text end
    return result
end
function W:Consume(sender,kind)
    local key=sender:lower().."/"..kind
    local t=now();local b=self.buckets[key]
    if not b then
        local count,oldest=0
        for k,row in pairs(self.buckets) do count=count+1;if not oldest or row.at<self.buckets[oldest].at then oldest=k end end
        if count>=128 and oldest then self.buckets[oldest]=nil end
        b={tokens=2,at=t};self.buckets[key]=b
    end
    b.tokens=math.min(2,b.tokens+math.max(0,t-b.at)/5);b.at=t
    if b.tokens<1 then self.stats.dropped=self.stats.dropped+1;return false end
    b.tokens=b.tokens-1;return true
end
function W:CancelHelp(target)
    for i=#self.queue,1,-1 do
        if self.queue[i].kind=="help" and self.queue[i].target:lower()==target:lower() then table.remove(self.queue,i) end
    end
end
function W:Reply(target,lines,kind,guard)
    if not self:ValidSender(target) then return false end
    kind=kind or "notice"
    if kind=="help" then self:CancelHelp(target) end
    if type(lines)=="string" then lines={lines} end
    if type(lines)~="table" then return false end
    local added=0
    for i=1,math.min(#lines,3) do
        for _,line in ipairs(self:Split(lines[i],240)) do
            if added>=3 then break end
            if #self.queue>=32 and kind=="notice" then
                for n,row in ipairs(self.queue) do if row.kind=="help" then table.remove(self.queue,n);break end end
            end
            if #self.queue>=32 then self.stats.dropped=self.stats.dropped+1;break end
            self.queue[#self.queue+1]={target=target,text="[Mortoize] "..line,expires=now()+15,kind=kind,guard=guard}
            added=added+1
        end
    end
    if added>0 and self.frame then
        self.frame:SetScript("OnUpdate",function() W:Pump() end)
        self:Pump()
    end
    return added>0
end
function W:Pump()
    local t=now()
    for i=#self.queue,1,-1 do if self.queue[i].expires<=t then table.remove(self.queue,i) end end
    if #self.queue==0 then if self.frame then self.frame:SetScript("OnUpdate",nil) end;return end
    if t<(self.nextSend or 0) then return end
    local index=1
    for i,row in ipairs(self.queue) do if row.kind=="notice" then index=i;break end end
    local kind=self.queue[index].kind
    if self.queue[index].target==self.lastTarget then
        for i,row in ipairs(self.queue) do if row.kind==kind and row.target~=self.lastTarget then index=i;break end end
    end
    local row=table.remove(self.queue,index)
    local allowed=true
    if row.guard then local ok,result=pcall(row.guard);allowed=ok and result==true end
    if allowed and SendChatMessage then
        local ok,result=pcall(SendChatMessage,row.text,"WHISPER",nil,row.target)
        if ok and result~=false then self.stats.sent=self.stats.sent+1 end
        self.lastTarget=row.target
        self.nextSend=t+1
    end
    if #self.queue==0 and self.frame then self.frame:SetScript("OnUpdate",nil) end
end
function W:Notice(target,text)
    if not self:ValidSender(target) or not self:Consume(target,"notice") then return false end
    return self:Reply(target,text,"notice")
end
function W:Outcome(target,text)
    if not self:ValidSender(target) or not self:Consume(target,"outcome") then return false end
    return self:Reply(target,text,"notice")
end
function W:Handle(event,message,sender)
    if event~="CHAT_MSG_WHISPER" or not self.ready or not self:ValidSender(sender) or type(message)~="string" or #message>512 or self:HasControl(message) then return false end
    local own=UnitName and UnitName("player")
    if own and self:LocalCharacter(sender) and self:LocalCharacter(sender):lower()==own:lower() then return false end
    local text=self:Trim(message);local root,arg=text:match("^(%S+)%s*(.-)$")
    root=root and root:lower()
    local ctx=self:Context(sender)
    if root=="?help" or root=="?main" then
        if not self:Consume(sender,"help") then return true end
        local lines,guard
        if root=="?help" then lines,guard=self:BuildHelp(arg,ctx) else lines=self:Clarification(arg,ctx) end
        self.stats.help=self.stats.help+1;self:Reply(sender,lines,"help",guard);return true
    end
    local id,conflict=self:Owner(root)
    if conflict then self:Notice(sender,self:T("This command has conflicting owners. Contact the addon operator.","A parancsnak több kezelője van. Keresd az addon kezelőjét."));return true end
    id=id or fixedOwners[root]
    if not id then
        local p=self.providers.invite
        if p and p.token then
            local ok,token=pcall(p.token)
            if ok and self:Trim(token)==text and not self:TokenConflict(token) then id="invite" end
        end
    end
    if not id then return false end
    self:CancelHelp(sender)
    local p=self.providers[id]
    if not p then
        self:Notice(sender,self:Unavailable(ctx,id,"unavailable"));return true
    end
    local state=self:Status(p,ctx)
    if state~="ready" then
        if self:Visible(p,ctx) or id~="invite" then self:Notice(sender,self:Unavailable(ctx,id,state)) end
        return true
    end
    if not p.executeHidden and not self:Visible(p,ctx) then self:Notice(sender,self:Unavailable(ctx,id,"unavailable"));return true end
    if not p.execute then return false end
    local ok=pcall(p.execute,ctx,root,arg,text)
    if not ok then self.errors[id]="PROVIDER_EXECUTE";self:Notice(sender,self:Unavailable(ctx,id,"unavailable"))
    else self.stats.commands=self.stats.commands+1 end
    return true
end
function W:Preview(query,language)
    local sender=UnitName and UnitName("player") or "Preview"
    local ctx=self:Context(sender,language,true)
    local lines=self:BuildHelp(query,ctx)
    return table.concat(lines,"\n")
end
function W:Diagnostics()
    local rows={}
    for _,id in ipairs(self:IDs()) do
        local p=self.providers[id]
        if p then
            local state,reason=self:Status(p,self:Context(UnitName and UnitName("player") or "Preview",nil,true))
            local states={ready={"Available","Elérhető"},inactive={"Stopped","Leállított"},restricted={"Restricted","Korlátozott"},
                unavailable={"Unavailable","Nem elérhető"},unknown={"Unverified version","Nem ellenőrzött verzió"}}
            local label=states[state] or states.unavailable
            rows[#rows+1]=(p.module or id)..": "..self:T(label[1],label[2]).." / "..tostring(p.version or "?")
        end
    end
    for id,err in pairs(self.errors) do rows[#rows+1]=id..": "..err end
    if self.providers.invite and self.providers.invite.token then
        local ok,token=pcall(self.providers.invite.token)
        if ok and self:TokenConflict(token) then rows[#rows+1]="invite: RESERVED_TOKEN" end
    end
    for addon,id in pairs({ElvUI_GuildDKP="dkp",ElvUI_GRM="grm",Mortoizes_RaidCooldowns="invite"}) do
        if IsAddOnLoaded and IsAddOnLoaded(addon) and (not self.providers[id] or GetAddOnMetadata and GetAddOnMetadata(addon,"X-MWH-Provider")~="1") then
            rows[#rows+1]=addon..self:T(": update/restart required for whisper integration.",": whisperintegrációhoz frissítés/teljes restart szükséges.")
        end
    end
    return table.concat(rows,"\n")
end
if not W.frame and CreateFrame then W.frame=CreateFrame("Frame") end
if W.frame then
    W.frame:RegisterEvent("PLAYER_LOGIN");W.frame:RegisterEvent("CHAT_MSG_WHISPER")
    W.frame:RegisterEvent("PLAYER_LOGOUT")
    W.frame:SetScript("OnEvent",function(_,event,...)
        if event=="PLAYER_LOGIN" then W.ready=true
        elseif event=="PLAYER_LOGOUT" then W.ready=false;W.queue={};W.buckets={};W.frame:SetScript("OnUpdate",nil)
        else W:Handle(event,...) end
    end)
    if #W.queue>0 then W.frame:SetScript("OnUpdate",function() W:Pump() end) end
end
if IsLoggedIn and IsLoggedIn() then W.ready=true end
