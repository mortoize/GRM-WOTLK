-- LibMortoizeWhisper-1.0; original Mortoize ecosystem code, MIT license.
-- Original WoW 3.3.5a / Lua 5.1. No addon comm, saved chat or global API hooks.
local stub = _G.LibStub
if type(stub) ~= "table" or type(stub.NewLibrary) ~= "function" then return end
local W = stub:NewLibrary("LibMortoizeWhisper-1.0", 8)
if not W then return end
W.apiVersion = 1
W.libraryMinor = 8
W.capabilities = {helpArguments=1,deliveryCallbacks=1,catalogue=1,documentationCatalog=1,commandHelp=1,structuredHelp=1}
W.providers = W.providers or {}
W.helpProviders = W.helpProviders or {}
W.queue = W.queue or {}
W.buckets = W.buckets or {}
W.errors = W.errors or {}
W.settings = W.settings or {language="auto",publishInviteWord=false}
W.stats = W.stats or {help=0,commands=0,sent=0,dropped=0}
for _,key in ipairs({"expired","invalidated","failed","callbackErrors"}) do W.stats[key]=W.stats[key] or 0 end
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
    -- Original 3.3.5a returns numeric 1 or nil; avoid detailed roster walks.
    if type(UnitIsInMyGuild)=="function" and UnitIsInMyGuild(name) then return true end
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
-- Documentation cannot claim a command or act as an execution provider.
function W:RegisterHelp(p)
    if type(p)~="table" or type(p.id)~="string" or not p.id:match("^[a-z]+$") or type(p.help)~="function"
        or p.roots~=nil or p.execute~=nil or p.token~=nil or p.status~=nil or p.visible~=nil then return false,"HELP_API" end
    if self.helpProviders[p.id] then return false,"DUPLICATE_HELP" end
    local help={id=p.id,apiVersion=1,module=p.module,title=p.title,help=p.help,topics=p.topics,catalogueTopics=p.catalogueTopics,
        helpArguments=p.helpArguments,helpMode=p.helpMode,manualOnly=true,helpWhenUnavailable=true,status=function()return "unavailable" end}
    self.helpProviders[p.id]=help;return true
end
function W:HelpProvider(id,ctx)
    local p=self.providers[id]
    if p and (p.helpVisible==true or self:Visible(p,ctx)) then return p end
    return self.helpProviders[id]
end
function W:IDs(includeHelp)
    local ids,seen={},{}
    local available={}
    for id in pairs(self.providers) do available[id]=true end
    if includeHelp then for id in pairs(self.helpProviders) do available[id]=true end end
    for _,id in ipairs(order) do if available[id] then ids[#ids+1]=id;seen[id]=true end end
    local extra={}
    for id in pairs(available) do if not seen[id] then extra[#extra+1]=id end end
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
    if p.manualOnly then return "unavailable","DOCUMENTATION" end
    if self.errors[p.id]=="DUPLICATE_PROVIDER" or self.errors[p.id]=="DUPLICATE_ROOT" then return "unavailable","CONFLICT" end
    local ok,state,reason=pcall(p.status,ctx)
    if not ok then self.errors[p.id]="PROVIDER_STATUS";return "error","provider" end
    if self.errors[p.id]=="PROVIDER_STATUS" then self.errors[p.id]=nil end
    return state or "unavailable",reason
end
function W:Visible(p,ctx)
    if ctx.localOnly then return true end
    if not p.visible then return true end
    local ok,value=pcall(p.visible,ctx)
    if not ok then self.errors[p.id]="PROVIDER_VISIBILITY";return false end
    if self.errors[p.id]=="PROVIDER_VISIBILITY" then self.errors[p.id]=nil end
    return value==true
end
function W:Context(sender,lang,localOnly)
    return {sender=sender,character=self:LocalCharacter(sender),language=self:Language(lang),localOnly=localOnly==true}
end
function W:Unavailable(ctx,id,state,reason)
    local module=id=="invite" and "AutoInvite" or id:upper()
    if state=="inactive" then return module..self:T(" is stopped here. No operation was started."," nálam most leállított. Nem indult művelet.",ctx.language) end
    if state=="pending" then return module..self:T(" is waiting for a fresh guild roster. Please retry in a few seconds."," a friss guildnévsorra vár. Próbáld újra néhány másodperc múlva.",ctx.language) end
    if state=="unknown" then return module..self:T(" has unsupported or missing capabilities here."," szükséges képességei hiányoznak vagy nem támogatottak.",ctx.language) end
    if state=="restricted" and reason=="RESERVED_TOKEN" then return self:T("The invitation word conflicts with a reserved command; ask the organizer to change it.","A meghívási szó foglalt paranccsal ütközik; a szervező módosítsa.",ctx.language) end
    if state=="restricted" and reason=="RECEIVER_NOTE_RIGHTS" then return self:T("The receiver's client currently reports no note-edit permission (Guild Note/Officer Note). On the receiver: /mwh -> Overview.","A fogadó karakternek a kliens most nem jelez note-írási jogot (Guild Note/Officer Note). A fogadónál: /mwh -> Áttekintés.",ctx.language) end
    if state=="restricted" then return module..self:T(" is loaded, but this request is not permitted here. Ask an officer with note-edit rights."," be van töltve, de ezt a kérést itt nem engedélyezett kezelni. Keresd a note-írási joggal rendelkező officert.",ctx.language) end
    if state=="error" then return module..self:T(" encountered an internal provider error. Check Swatter before retrying."," belső providerhibát jelzett. Újrapróbálás előtt ellenőrizd a Swattert.",ctx.language) end
    return module..self:T(" is not available here. Ask the current module operator."," nálam most nem elérhető. Kérj segítséget az aktuális kezelőtől.",ctx.language)
end
function W:TokenConflict(token)
    token=self:Trim(token)
    local first=token:match("^(%S+)")
    local root=first and first:lower()
    local owner,conflict
    if root then owner,conflict=self:Owner(root) end
    local dbm=token=="status" and IsAddOnLoaded and IsAddOnLoaded("DBM-Core") and DBM and type(DBM.CHAT_MSG_WHISPER)=="function"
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
function W:BuildHelp(query,ctx,allPages)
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
        for _,id in ipairs(self:IDs(true)) do
            local p=self:HelpProvider(id,ctx)
            if p then
                local state,reason=self:Status(p,ctx)
                local title=type(p.title)=="table" and (p.title[ctx.language] or p.title.enUS) or id
                if type(title)~="string" then title=id end
                local labels={inactive=self:T("stopped","leállított",ctx.language),pending=self:T("waiting for roster","névsorra vár",ctx.language),restricted=self:T("restricted","korlátozott",ctx.language),error=self:T("provider error","providerhiba",ctx.language),unknown=self:T("unsupported capabilities","nem támogatott képességek",ctx.language),unavailable=self:T("unavailable","nem elérhető",ctx.language)}
                local label=p.manualOnly and self:T("guide only; commands unavailable here","csak súgó; a parancs itt nem futtatható",ctx.language) or labels[state] or labels.unavailable
                lines[#lines+1]=title.." ("..(p.module or id:upper()).."): ?help "..id..(state~="ready" and " ["..label.."]" or "")
            end
        end
        if #lines==0 then lines[1]=self:T("No whisper module is available here.","Nálam most nincs elérhető whispermodul.",ctx.language) end
        return lines
    end
    if key=="main" then return self:Clarification("",ctx) end
    local id=aliases[key] or key
    local p=self:HelpProvider(id,ctx)
    if not p then
        local suggestion=key:sub(1,3)=="dkp" and key~="dkp" and "dkp" or key:sub(1,3)=="grm" and key~="grm" and "grm" or nil
        if suggestion then return {self:T("Try: ","Próbáld: ",ctx.language).."?help "..suggestion} end
        return {self:T("This command guide is unavailable here. Catalogue: ?help","Ez a parancsleírás nálam nem elérhető. Katalógus: ?help",ctx.language)}
    end
    local page=1
    local explicitPage=tonumber(tokens[#tokens])~=nil
    if tonumber(tokens[#tokens]) then page=tonumber(table.remove(tokens)) end
    if page%1~=0 or page<1 or page>64 then return {self:T("Invalid help page.","Érvénytelen súgóoldal.",ctx.language)} end
    local topic=tokens[2] or (key=="profile" and "profile" or nil)
    local argument=tokens[3]
    if #tokens>3 or argument and not p.helpArguments then return {self:T("Use ?help module [topic] [argument] [page] [language].","Használat: ?help modul [téma] [paraméter] [oldal] [nyelv].",ctx.language)} end
    local state,reason=self:Status(p,ctx)
    if state~="ready" and not (p.helpWhenUnavailable and state~="error" and reason~="CONFLICT") then return {self:Unavailable(ctx,id,state,reason)} end
    local ok,lines=pcall(p.help,ctx,topic,argument)
    if not ok or type(lines)~="table" then self.errors[id]="PROVIDER_HELP";return {self:Unavailable(ctx,id,"error")} end
    if self.errors[id]=="PROVIDER_HELP" then self.errors[id]=nil end
    local chunks={}
    if state~="ready" and not p.manualOnly and not p.helpStatusAtEnd then chunks[#chunks+1]=self:Unavailable(ctx,id,state,reason) end
    for i=1,math.min(#lines,24) do
        if type(lines[i])~="string" then self.errors[id]="PROVIDER_HELP";return {self:Unavailable(ctx,id,"error")} end
        for _,line in ipairs(self:Split(lines[i],240)) do chunks[#chunks+1]=line end
    end
    local note=p.manualOnly and self:T(" [guide only; commands unavailable here]"," [csak súgó; itt nem futtatható]",ctx.language)
        or state~="ready" and p.helpStatusAtEnd and (" "..self:Unavailable(ctx,id,state,reason))
    if note then
        if #chunks>0 and #chunks[#chunks]+#note<240 then chunks[#chunks]=chunks[#chunks]..note
        else chunks[#chunks+1]=note end
    end
    local streaming=p.helpMode=="stream" and not explicitPage and #chunks<=16
    local perPage=streaming and 16 or (#chunks>3 and 2 or 3)
    local pages=math.max(1,math.ceil(#chunks/perPage))
    if page>pages then return {self:T("No such page. ","Nincs ilyen oldal. ",ctx.language).."?help "..id} end
    local result={}
    for i=allPages and 1 or (page-1)*perPage+1,allPages and #chunks or math.min(page*perPage,#chunks) do result[#result+1]=chunks[i] end
    if not allPages and page<pages then result[#result+1]=self:T("More: ","Tovább: ",ctx.language).."?help "..id..(topic and " "..topic or "")..(argument and " "..argument or "").." "..(page+1).." "..ctx.language end
    local stamp
    if p.stamp then
        local valid,value=pcall(p.stamp)
        if not valid then self.errors[id]="PROVIDER_STAMP";return {self:Unavailable(ctx,id,"error")} end
        stamp=value;if self.errors[id]=="PROVIDER_STAMP" then self.errors[id]=nil end
    end
    return result,function()
        if self:HelpProvider(id,ctx)~=p then return false end
        local current,currentReason=self:Status(p,ctx)
        if current~=state or currentReason~=reason then return false end
        if p.stamp then
            local valid,value=pcall(p.stamp)
            if not valid then self.errors[id]="PROVIDER_STAMP";return false end
            if self.errors[id]=="PROVIDER_STAMP" then self.errors[id]=nil end
            return value==stamp
        end
        return true
    end,streaming and 16 or 3
end
-- Full local reader: same provider help, every topic/page; no send or execute path.
function W:Catalogue(id,language)
    local sender=UnitName and UnitName("player") or "Preview"
    local ctx=self:Context(sender,language,true)
    local p=self:HelpProvider(id,ctx)
    if not p then return self:Preview(id,language) end
    local result={table.concat(self:BuildHelp(id,ctx,true),"\n")}
    for _,topic in ipairs(p.catalogueTopics or p.topics or {}) do
        if type(topic)=="string" then result[#result+1]="?help "..id.." "..topic.."\n"..table.concat(self:BuildHelp(id.." "..topic,ctx,true),"\n") end
    end
    return table.concat(result,"\n\n")
end
-- Split by complete UTF-8 bytes; remove chat markup/control codes in helper output.
function W:Split(value,limit)
    local text=tostring(value or ""):gsub("|H.-|h(.-)|h","%1"):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("|",";"):gsub(controls," "):gsub("%z"," ")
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
-- A completed send is an API success, never a server delivery acknowledgement.
function W:FinishRow(row,ok,reason)
    if not ok then
        self.stats.dropped=self.stats.dropped+1
        if reason and self.stats[reason] then self.stats[reason]=self.stats[reason]+1 end
    end
    local batch=row.batch
    if batch then
        batch.pending=batch.pending-1;batch.failed=batch.failed or not ok
        if batch.pending==0 and batch.complete then
            local success=pcall(batch.complete,not batch.failed)
            if not success then self.stats.callbackErrors=self.stats.callbackErrors+1 end
        end
    end
end
function W:CancelHelp(target)
    for i=#self.queue,1,-1 do
        if self.queue[i].kind=="help" and self.queue[i].target:lower()==target:lower() then
            local row=table.remove(self.queue,i);self:FinishRow(row,false,"invalidated")
        end
    end
end
function W:Reply(target,lines,kind,guard,complete,maxMessages)
    if not self:ValidSender(target) then return false end
    kind=kind or "notice"
    if kind=="help" then self:CancelHelp(target) end
    if type(lines)=="string" then lines={lines} end
    if type(lines)~="table" then return false end
    local prepared={}
    local limit=math.min(kind=="help" and 16 or 5,math.max(1,tonumber(maxMessages) or 3))
    for i=1,math.min(#lines,limit) do
        for _,line in ipairs(self:Split(lines[i],240)) do
            if #prepared<limit then prepared[#prepared+1]=line end
        end
    end
    if #prepared==0 then return false end
    local priority={help=1,notice=2,outcome=3}
    while #self.queue+#prepared>32 do
        local victim
        for i,row in ipairs(self.queue) do
            if (priority[row.kind] or 2)<(priority[kind] or 2) and (not victim or (priority[row.kind] or 2)<(priority[self.queue[victim].kind] or 2)) then victim=i end
        end
        if not victim then self.stats.dropped=self.stats.dropped+#prepared;return false end
        self:FinishRow(table.remove(self.queue,victim),false,"invalidated")
    end
    local batch=type(complete)=="function" and {pending=#prepared,complete=complete,failed=false} or nil
    for _,line in ipairs(prepared) do
        self.queue[#self.queue+1]={target=target,text="[Mortoize] "..line,expires=now()+(kind=="outcome" and 60 or 30),kind=kind,guard=guard,batch=batch,attempts=0}
    end
    if self.frame then self.frame:SetScript("OnUpdate",function() W:Pump() end);self:Pump() end
    return true
end
function W:Pump()
    local t=now()
    for i=#self.queue,1,-1 do
        if self.queue[i].expires<=t then self:FinishRow(table.remove(self.queue,i),false,"expired") end
    end
    if #self.queue==0 then if self.frame then self.frame:SetScript("OnUpdate",nil) end;return end
    if t<(self.nextSend or 0) then return end
    local priority={help=1,notice=2,outcome=3};local index=1
    for i,row in ipairs(self.queue) do if (priority[row.kind] or 2)>(priority[self.queue[index].kind] or 2) then index=i end end
    local kind=self.queue[index].kind
    if self.queue[index].target==self.lastTarget then
        for i,row in ipairs(self.queue) do if row.kind==kind and row.target~=self.lastTarget then index=i;break end end
    end
    local row=table.remove(self.queue,index)
    local allowed=true
    if row.guard then local ok,result=pcall(row.guard);allowed=ok and result==true end
    if not allowed then self:FinishRow(row,false,"invalidated")
    else
        row.attempts=(row.attempts or 0)+1
        local ok,result=false,false
        if SendChatMessage then ok,result=pcall(SendChatMessage,row.text,"WHISPER",nil,row.target) end
        self.lastTarget=row.target;self.nextSend=t+1
        if ok and result~=false then self.stats.sent=self.stats.sent+1;self:FinishRow(row,true)
        elseif row.kind=="outcome" and row.attempts<3 then self.queue[#self.queue+1]=row
        else self:FinishRow(row,false,"failed") end
    end
    if #self.queue==0 and self.frame then self.frame:SetScript("OnUpdate",nil) end
end
function W:Notice(target,text)
    if not self:ValidSender(target) or not self:Consume(target,"notice") then return false end
    return self:Reply(target,text,"notice")
end
function W:Outcome(target,text,complete)
    if not self:ValidSender(target) or not self:Consume(target,"outcome") then return false end
    return self:Reply(target,text,"outcome",nil,complete)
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
        local lines,guard,limit
        if root=="?help" then lines,guard,limit=self:BuildHelp(arg,ctx) else lines=self:Clarification(arg,ctx) end
        self.stats.help=self.stats.help+1;self:Reply(sender,lines,"help",guard,nil,limit or (#lines>3 and 5 or 3));return true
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
    -- A bare command can ask for syntax without authorizing any native operation.
    if type(p.helpQuery)=="function" then
        local ok,query=pcall(p.helpQuery,ctx,root,arg)
        if not ok then self.errors[id]="PROVIDER_HELP_QUERY";self:Notice(sender,self:Unavailable(ctx,id,"error"));return true end
        if self.errors[id]=="PROVIDER_HELP_QUERY" then self.errors[id]=nil end
        if type(query)=="string" then
            if self:Consume(sender,"help") then
                local lines,guard,limit=self:BuildHelp(query,ctx)
                self.stats.help=self.stats.help+1;self:Reply(sender,lines,"help",guard,nil,limit)
            end
            return true
        end
    end
    local state,reason=self:Status(p,ctx)
    if state~="ready" then
        if self:Visible(p,ctx) or id~="invite" then self:Notice(sender,self:Unavailable(ctx,id,state,reason)) end
        return true
    end
    if not p.executeHidden and not self:Visible(p,ctx) then self:Notice(sender,self:Unavailable(ctx,id,self.errors[id]=="PROVIDER_VISIBILITY" and "error" or "restricted"));return true end
    if not p.execute then return false end
    local ok=pcall(p.execute,ctx,root,arg,text)
    if not ok then self.errors[id]="PROVIDER_EXECUTE";self:Notice(sender,self:Unavailable(ctx,id,"error"))
    else if self.errors[id]=="PROVIDER_EXECUTE" then self.errors[id]=nil end;self.stats.commands=self.stats.commands+1 end
    return true
end
function W:Preview(query,language)
    local sender=UnitName and UnitName("player") or "Preview"
    local ctx=self:Context(sender,language,true)
    local lines=self:BuildHelp(query,ctx)
    return table.concat(lines,"\n")
end
function W:Diagnostics()
    local rows={self:T("Output queue: ","Válaszsor: ")..#self.queue.."/32; "..self:T("sent/expired/invalidated/failed: ","elküldött/lejárt/érvénytelenített/hibás: ")..self.stats.sent.."/"..self.stats.expired.."/"..self.stats.invalidated.."/"..self.stats.failed}
    for _,id in ipairs(self:IDs(true)) do
        local p=self.providers[id]
        if p then
            local state,reason=self:Status(p,self:Context(UnitName and UnitName("player") or "Preview",nil,true))
    local states={ready={"Available","Elérhető"},inactive={"Stopped","Leállított"},pending={"Waiting for roster","Névsorra vár"},restricted={"Restricted","Korlátozott"},
                unavailable={"Unavailable","Nem elérhető"},error={"Provider error","Providerhiba"},unknown={"Unsupported capabilities","Nem támogatott képességek"}}
            local label=states[state] or states.unavailable
            rows[#rows+1]=(p.module or id)..": "..self:T(label[1],label[2]).." / "..tostring(p.version or "?")
            if type(p.diagnostics)=="function" then
                local ok,details=pcall(p.diagnostics,self:Context(UnitName and UnitName("player") or "Preview",nil,true))
                if ok and type(details)=="table" then
                    for i=1,math.min(#details,12) do if type(details[i])=="string" then rows[#rows+1]=details[i] end end
                    if self.errors[id]=="PROVIDER_DIAGNOSTICS" then self.errors[id]=nil end
                else self.errors[id]="PROVIDER_DIAGNOSTICS" end
            end
        elseif self.helpProviders[id] then
            rows[#rows+1]=(self.helpProviders[id].module or id)..self:T(": command guide available; execution bridge missing.",": parancsleírás elérhető; a végrehajtó bridge hiányzik.")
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
        elseif event=="PLAYER_LOGOUT" then W.ready=false;for _,row in ipairs(W.queue) do W:FinishRow(row,false,"invalidated") end;W.queue={};W.buckets={};W.frame:SetScript("OnUpdate",nil)
        else W:Handle(event,...) end
    end)
    if #W.queue>0 then W.frame:SetScript("OnUpdate",function() W:Pump() end) end
end
if IsLoggedIn and IsLoggedIn() then W.ready=true end
