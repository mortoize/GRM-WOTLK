--[[
<summary>Protocol 2 transport for original WotLK. Guild discovery carries public metadata
only. All data documents are targeted, scoped and checked before enqueue, before every
packet, and again on receipt. Hash manifests implement record-level delta catch-up.</summary>
]]
if not GRM335 or not GRM335.Enabled then return end
local U, S, P, V, J = GRM335.Util, GRM335.Store, GRM335.Permissions, GRM335.DataView, GRM335.Json
local Sync = { queue = {}, queueHead = 1, queueTail = 0, outgoing = {}, incoming = {}, peers = {},
    sequence = 0, dirty = {}, pulls = {}, received = {}, accepted = {}, lastPull = {}, lastHelloAt = {}, lastSnapshotAt = {} }
GRM335.Sync = Sync
GRM335.Modules.Sync = true
local PREFIX, CHUNK, MAX_CHUNKS, MAX_QUEUE = GRM335.AddonPrefix, 160, 350, 2500
local SEND_INTERVAL, ACK_TIMEOUT, MAX_RETRIES, SESSION_TIMEOUT = 0.16, 6, 2, 120
local kinds = { HELLO=true, POLICY=true, POLREQ=true, ASK=true, MANIFEST=true, GET=true, DATA=true,
    PING=true, PONG=true, SELF=true }
Sync.stats = { queued=0,sent=0,received=0,documentsSent=0,documentsReceived=0,bytesSent=0,bytesReceived=0,
    rejected=0,checksumErrors=0,decodeErrors=0,retries=0,revoked=0,lastError="",lastSender="",lastReceiveAt=0,lastSendAt=0 }
local pump = CreateFrame("Frame", "GRM335SyncPumpFrame")
pump:Hide()
local elapsed = 0
-- <summary>Return the number of packets still waiting in the bounded send queue.</summary>
local function queueCount() return math.max(0, Sync.queueTail - Sync.queueHead + 1) end
local function status() GRM335.Emit("SYNC_STATUS") end
local function fail(message) Sync.stats.lastError = tostring(message); status(); return false, message end
-- <summary>Normalize a peer name for local transport bookkeeping.</summary>
local function peerKey(name) return U.NormalizeName(name) end
local function myself(name) return peerKey(name) == peerKey(U.PlayerName()) end
function Sync.SupportsProfileScores(name)
    local peer=Sync.peers[peerKey(name)]
    return myself(name) or (peer and peer.profileScores==1) or false
end
local function member(name) return P.Member(name) ~= nil end
-- <summary>Build a per-peer and per-scope bookkeeping key.</summary>
local function pairKey(name, scope) return peerKey(name) .. ":" .. scope end
local function nextId()
    Sync.sequence = Sync.sequence + 1
    return U.HashHex(tostring(GRM335DB.nodeId) .. ":" .. tostring(GetTime()) .. ":" .. Sync.sequence)
end
-- <summary>Evaluate message-kind, direction and scope permissions against current native membership.</summary>
local function allow(kind, scope, other, outgoing)
    if not S.IsSyncEnabled() or not member(other) or not member(U.PlayerName()) then return false end
    if kind == "POLICY" or kind == "POLREQ" or kind == "HELLO" or kind == "PING" or kind == "PONG" then return scope == "C" end
    if kind == "SELF" then
        return scope == "F" and (outgoing and P.Can("EditProfile", other) or not outgoing and P.Can("EditProfile"))
    end
    if not P.ScopeWriter[scope] then return false end
    if kind == "ASK" or kind == "GET" then
        return outgoing and P.CanRead(scope) and P.CanPublish(scope, other)
            or not outgoing and P.CanPublish(scope) and P.CanRead(scope, other)
    end
    if kind == "MANIFEST" or kind == "DATA" then
        return outgoing and P.CanPublish(scope) and P.CanRead(scope, other)
            or not outgoing and P.CanPublish(scope, other) and P.CanRead(scope)
    end
    return false
end

-- <summary>Append a packet only while the configured queue capacity is available.</summary>
local function enqueue(item)
    if queueCount() >= MAX_QUEUE then return false end
    Sync.queueTail = Sync.queueTail + 1
    Sync.queue[Sync.queueTail] = item
    Sync.stats.queued = queueCount()
    pump:Show()
    return true
end

-- All new character traffic shares the existing paced, bounded transport.
function Sync.QueueCharacterPackets(packets)
    if type(packets) ~= "table" or #packets < 1 or #packets > 16 or queueCount() + #packets > MAX_QUEUE then return false, "Transport capacity exceeded" end
    for _, item in ipairs(packets) do
        if item.prefix ~= "GRMSELF1" or type(item.message) ~= "string" or #item.message > 245
            or not GRM335.GuildProfiles or not GRM335.GuildProfiles:CanSend(item) then return false, "Character transmission denied" end
    end
    for _, item in ipairs(packets) do enqueue(item) end
    return true
end

function Sync.DropCharacterPackets(kind, token)
    local kept={}
    for index=Sync.queueHead,Sync.queueTail do
        local item=Sync.queue[index]
        if item and not (item.characterKind and (not kind or item.characterKind==kind) and (not token or item.characterToken==token)) then kept[#kept+1]=item end
    end
    Sync.queue=kept;Sync.queueHead=1;Sync.queueTail=#kept;Sync.stats.queued=#kept
    if #kept==0 then pump:Hide() end
end

-- <summary>Queue a bounded control packet with its original guild and disclosure context.</summary>
local function raw(target, text, kind, scope, channel)
    if #text > 245 then return false end
    return enqueue({ target=target, message=text, kind=kind, scope=scope or "C",
        channel=channel or "WHISPER", guildKey=P.guildKey })
end

-- <summary>Reset volatile transport state on guild changes without carrying queued data across guilds.</summary>
function Sync.Reset()
    if Sync.dirtyHandle then Sync.dirtyHandle:Cancel();Sync.dirtyHandle=nil end
    Sync.queue, Sync.incoming, Sync.outgoing, Sync.peers, Sync.pulls, Sync.received = {}, {}, {}, {}, {}, {}
    Sync.queueHead, Sync.queueTail = 1, 0
    Sync.accepted, Sync.lastPull, Sync.dirty = {}, {}, {}
    Sync.stats.queued = 0
    pump:Hide()
end

-- <summary>Serialize and fragment an authorized scoped document into a bounded outgoing session.</summary>
function Sync.SendDocument(target, kind, body, scope)
    scope = scope or "C"
    if not kinds[kind] or not allow(kind, scope, target, true) then return false, "Transmission permission denied" end
    local ok, text = pcall(J.Encode, { protocol=2, guildKey=P.guildKey, body=body })
    if not ok then return fail(text) end
    local total = math.max(1, math.ceil(#text / CHUNK))
    if total > MAX_CHUNKS or queueCount() + total > MAX_QUEUE then return false, "Transport capacity exceeded" end
    local session = { id=nextId(), target=target, kind=kind, scope=scope, checksum=U.HashHex(text),
        guildKey=P.guildKey, createdAt=U.Now(), remaining=total, retries=0, packets={} }
    for index=1,total do
        local packet = "D|" .. session.id .. "|" .. kind .. "|" .. scope .. "|" .. index .. "|" .. total .. "|"
            .. session.checksum .. "|" .. text:sub((index-1)*CHUNK+1,index*CHUNK)
        if #packet > 245 then return false, "Packet exceeds legacy safe size" end
        session.packets[#session.packets+1] = packet
    end
    Sync.outgoing[session.id] = session
    for _, packet in ipairs(session.packets) do enqueue({ session=session.id, message=packet }) end
    Sync.stats.documentsSent = Sync.stats.documentsSent + 1
    return true, session.id
end

-- <summary>Decode supplied JSON before using the normal authorized document pipeline.</summary>
function Sync.SendDocumentRaw(target, kind, text, scope)
    local value, err = J.Decode(text)
    if not value then return false, err end
    return Sync.SendDocument(target, kind, value, scope)
end

-- <summary>Check the current native rank immediately before every fragment, including retries.</summary>
function Sync.PumpOne()
    if queueCount() == 0 then pump:Hide(); return false end
    local item = Sync.queue[Sync.queueHead]
    Sync.queue[Sync.queueHead] = nil
    Sync.queueHead = Sync.queueHead + 1
    if queueCount() == 0 then Sync.queueHead, Sync.queueTail = 1, 0 end
    local session = item.session and Sync.outgoing[item.session]
    if item.session and not session then return true end
    local target, channel = session and session.target or item.target, item.channel or "WHISPER"
    local kind, scope = session and session.kind or item.kind, session and session.scope or item.scope
    local guildKey = session and session.guildKey or item.guildKey
    local allowed = guildKey == P.guildKey and P.guildKey ~= nil and S.IsSyncEnabled() and P.Member(U.PlayerName()) ~= nil
    if item.characterKind then allowed = allowed and GRM335.GuildProfiles and GRM335.GuildProfiles:CanSend(item)
    elseif session then allowed = allowed and allow(kind, scope, target, true)
    elseif channel == "GUILD" then allowed = allowed and (kind == "HELLO_RAW" or P.IsPublic(scope) and P.CanPublish(scope))
    elseif kind == "ACK" then allowed = allowed and member(target) and (scope == "C" or P.CanRead(scope) and P.CanRead(scope,target))
    elseif kind == "NOTICE" then allowed = allowed and P.CanPublish(scope) and P.CanRead(scope,target)
    else allowed = false end
    if not allowed then
        if session then Sync.outgoing[session.id] = nil end
        Sync.stats.revoked = Sync.stats.revoked + 1
        return true
    end
    local ok, err = pcall(SendAddonMessage, item.characterKind and item.prefix or PREFIX, item.message, channel, target)
    if not ok then fail(err) end
    if session then
        session.remaining = math.max(0, session.remaining - 1)
        if session.remaining == 0 then session.completedAt = U.Now() end
    end
    if ok then
        Sync.stats.sent=Sync.stats.sent+1; Sync.stats.bytesSent=Sync.stats.bytesSent+#item.message
        Sync.stats.lastSendAt=U.Now()
    end
    Sync.stats.queued = queueCount()
    return true
end
pump:SetScript("OnUpdate", function(_, delta)
    elapsed=elapsed+delta
    if elapsed >= SEND_INTERVAL then elapsed=0; Sync.PumpOne() end
end)

-- <summary>Refresh metadata for an authenticated peer observed through addon traffic.</summary>
local function updatePeer(sender)
    local key = peerKey(sender)
    local peer = Sync.peers[key] or { name=U.ShortName(sender), protocol=2, digests={}, lastSyncAt=0, lastResult="Discovered" }
    peer.lastSeenAt=U.Now()
    Sync.peers[key]=peer
    return peer
end

-- <summary>Send public discovery metadata and the local node identity to a current member.</summary>
function Sync.SendHello(target, reply)
    if not P.ready or not S.IsSyncEnabled() then return false, "Roster not ready" end
    if not target then
        return raw(nil, "H|2|" .. GRM335.Version .. "|" .. U.HashHex(P.guildKey or ""), "HELLO_RAW", "C", "GUILD")
    end
    local digests = {}
    for _, scope in ipairs(V.Scopes) do
        if P.CanPublish(scope) and P.CanRead(scope,target) then digests[scope]=V.Digest(scope,target) end
    end
    Sync.lastHelloAt[peerKey(target)] = U.Now()
    return Sync.SendDocument(target,"HELLO",{ version=GRM335.Version, reply=reply==true, digests=digests,
        policyRevision=P.Policy() and P.Policy().revision or 0, nodeId=GRM335DB.nodeId,profileScores=1 },"C")
end

-- <summary>Start a permitted scope reconciliation without requesting an unrestricted snapshot.</summary>
function Sync.RequestManifest(target,scope,force)
    if not allow("ASK",scope,target,true) then return false,"Scope unavailable" end
    local key=pairKey(target,scope)
    if not force and U.Now()-(Sync.lastPull[key] or 0)<10 then return false,"Pull throttled" end
    Sync.lastPull[key]=U.Now()
    return Sync.SendDocument(target,"ASK",{},scope)
end

-- <summary>Send bounded pages of recipient-filtered record hashes.</summary>
local function sendManifest(target,scope)
    local entries=V.Manifest(scope,target)
    local keys=U.SortedKeys(entries)
    local cycle=nextId()
    local total=math.max(1,math.ceil(#keys/70))
    local digest=U.HashHex(J.Encode(entries))
    for part=1,total do
        local page={}
        for index=(part-1)*70+1,math.min(part*70,#keys) do page[keys[index]]=entries[keys[index]] end
        local ok,err=Sync.SendDocument(target,"MANIFEST",{ entries=page,cycle=cycle,part=part,total=total,digest=digest },scope)
        if not ok then return false,err end
    end
    return true
end

-- <summary>Send only requested allowed records using bounded data pages.</summary>
local function sendRecords(target,scope,body)
    if type(body.keys)~="table" or #body.keys>70 or type(body.cycle)~="string" then return false,"Invalid record request" end
    local all=V.Build(scope,target)
    local page,bytes={},0
    for _, key in ipairs(body.keys) do
        if type(key)~="string" then return false,"Invalid record key" end
        if all[key] then
            local size=#J.Encode(all[key])+#key+8
            if bytes+size>14000 or U.TableCount(page)>=25 then
                local ok,err=Sync.SendDocument(target,"DATA",{ records=page,cycle=body.cycle },scope)
                if not ok then return false,err end
                page,bytes={},0
            end
            page[key]=all[key]; bytes=bytes+size
        end
    end
    if next(page) then return Sync.SendDocument(target,"DATA",{ records=page,cycle=body.cycle },scope) end
    return true
end

-- <summary>Remember the accepted digest pair after a scope reconciliation completes.</summary>
local function finishPull(sender,scope)
    local key=pairKey(sender,scope)
    local pull=Sync.pulls[key]
    if pull and pull.pages==pull.total and not next(pull.pending) then
        Sync.accepted[key]={ remote=pull.digest, own=V.Digest(scope) }
        Sync.pulls[key]=nil
        local peer=updatePeer(sender)
        peer.lastSyncAt=U.Now(); peer.lastResult=P.ScopeLabels[scope] .. " up to date"
        status()
    end
end

-- <summary>Collect a manifest and request only records missing or different locally.</summary>
local function onManifest(sender,scope,body)
    if type(body.entries)~="table" or U.TableCount(body.entries)>70 or type(body.cycle)~="string" or #body.cycle>32
        or type(body.total)~="number" or body.total<1 or body.total>1000 or type(body.part)~="number"
        or body.part<1 or body.part>body.total or type(body.digest)~="string" then return false,"Invalid manifest" end
    local key=pairKey(sender,scope)
    local pull=Sync.pulls[key]
    if not pull or pull.cycle~=body.cycle then
        pull={ cycle=body.cycle,total=body.total,digest=body.digest,parts={},pages=0,pending={},at=U.Now() }
        Sync.pulls[key]=pull
    end
    if pull.total~=body.total or pull.digest~=body.digest then return false,"Manifest changed mid-transfer" end
    if pull.parts[body.part] then return true end
    pull.parts[body.part]=true; pull.pages=pull.pages+1
    local own=V.Manifest(scope)
    local needed={}
    local ownKey=U.CharacterKey(U.PlayerName(),GetRealmName())
    for id,hash in pairs(body.entries) do
        if type(id)~="string" or #id>180 or type(hash)~="string" or #hash~=8 then return false,"Invalid manifest entry" end
        if own[id]~=hash then needed[#needed+1]=id; pull.pending[id]=true end
        if scope=="F" and id=="f:"..ownKey then pull.hasOwnProfile=true end
    end
    if #needed>0 then Sync.SendDocument(sender,"GET",{ cycle=body.cycle,keys=needed },scope) end
    if scope=="F" and pull.pages==pull.total and not pull.hasOwnProfile and not P.Can("EditProfile") and GRM335.Requests then
        local profile=GRM335.Profile.GetProfile(ownKey)
        if profile then
            GRM335.Requests.lastSelfReportDigest=nil;GRM335.Requests.lastSelfReport=0
            GRM335.Requests.ReportSelf(ownKey,profile)
        end
    end
    finishPull(sender,scope)
    return true
end

-- <summary>Select one currently reachable publisher per view for automatic viewer catch-up.</summary>
function Sync.PreferredPublisher(scope)
    local candidates = {}
    if P.CanPublish(scope) then candidates[#candidates + 1] = U.PlayerName() end
    for _,peer in pairs(Sync.peers) do
        local native=P.Member(peer.name)
        if native and native.online and P.CanPublish(scope,peer.name) then candidates[#candidates+1]=peer.name end
    end
    table.sort(candidates,function(a,b)
        if scope=="F" then
            local modernA,modernB=Sync.SupportsProfileScores(a),Sync.SupportsProfileScores(b)
            if modernA~=modernB then return modernA end
        end
        local ga,gb=P.IsGM(a),P.IsGM(b)
        if ga~=gb then return ga end
        return a:lower()<b:lower()
    end)
    return candidates[1]
end
-- <summary>Check whether this peer should serve the local viewer for a scope.</summary>
local function sourceSelected(sender,scope)
    if P.CanPublish(scope) then return true end
    local preferred=Sync.PreferredPublisher(scope)
    return not preferred or peerKey(preferred)==peerKey(sender)
end

-- <summary>Start scoped pulls when advertised allowed digests indicate missing changes.</summary>
local function requestChanged(sender,digests)
    for scope,digest in pairs(digests or {}) do
        if P.ScopeWriter[scope] and P.CanPublish(scope,sender) and P.CanRead(scope) and sourceSelected(sender,scope) and type(digest)=="string" then
            local own=V.Digest(scope)
            local previous=Sync.accepted[pairKey(sender,scope)]
            if digest~=own and not (previous and previous.remote==digest and previous.own==own) then
                Sync.RequestManifest(sender,scope,false)
            end
        end
    end
end

-- <summary>Dispatch an authenticated document to policy, delta or request-specific handling.</summary>
local function handleDocument(sender,kind,scope,body)
    if type(body)~="table" then return false,"Invalid body" end
    local peer=updatePeer(sender)
    if kind=="POLICY" then return P.Accept(body,sender) end
    if kind=="POLREQ" then
        local policy=P.Policy()
        if policy and P.Can("ManagePermissions") then
            return Sync.SendDocument(sender,"POLICY",policy,"C")
        end
        return true
    end
    if kind=="HELLO" then
        peer.version=tostring(body.version or ""):sub(1,40)
        peer.profileScores=body.profileScores==1 and 1 or nil
        peer.nodeId=type(body.nodeId)=="string" and body.nodeId:sub(1,100) or ""
        if peer.nodeId~="" and peer.nodeId==GRM335DB.nodeId then S.RegenerateNodeId("duplicate peer "..sender) end
        if not body.reply then Sync.SendHello(sender,true) end
        if not P.PolicyValid() or (P.Policy() and tonumber(body.policyRevision) and body.policyRevision>P.Policy().revision) then
            Sync.SendDocument(sender,"POLREQ",{},"C")
        end
        if S.GetSettings().autoSync then requestChanged(sender,body.digests) end
        if GRM335.Requests and not P.Can("EditProfile") then
            local key=U.CharacterKey(U.PlayerName(),GetRealmName())
            local profile=GRM335.Profile.GetProfile(key)
            if profile then GRM335.Requests.ReportSelf(key,profile) end
        end
        return true
    end
    if kind=="ASK" then return sendManifest(sender,scope) end
    if kind=="MANIFEST" then return onManifest(sender,scope,body) end
    if kind=="GET" then return sendRecords(sender,scope,body) end
    if kind=="DATA" then
        local before=P.CanPublish(scope) and V.Digest(scope) or nil
        local ok,err=V.Merge(scope,body.records,sender)
        if not ok then return false,err end
        if before and before~=V.Digest(scope) then Sync.MarkDirty(scope) end
        local pull=Sync.pulls[pairKey(sender,scope)]
        if pull and pull.cycle==body.cycle then
            for key in pairs(body.records) do pull.pending[key]=nil end
            finishPull(sender,scope)
        end
        peer.lastSyncAt=U.Now(); peer.lastResult=P.ScopeLabels[scope] .. " delta received"
        return true
    end
    if kind=="SELF" then
        if not GRM335.Requests then return false,"Self profile handler unavailable" end
        return GRM335.Requests.AcceptSelfProfile(sender,body)
    end
    if kind=="PING" then return Sync.SendDocument(sender,"PONG",{ sentAt=body.sentAt },"C") end
    if kind=="PONG" then peer.latency=math.max(0,(GetTime()-(tonumber(body.sentAt) or GetTime()))*1000); return true end
    return false,"Unknown document"
end

-- <summary>Validate and assemble bounded fragments, then acknowledge a successfully handled document.</summary>
local function onChunk(sender,message)
    local id,kind,scope,indexText,totalText,checksum,chunk=message:match("^D|([^|]+)|([^|]+)|([^|]+)|(%d+)|(%d+)|([^|]+)|(.*)$")
    local index,total=tonumber(indexText),tonumber(totalText)
    if not id or #id~=8 or not kinds[kind] or not allow(kind,scope,sender,false) or not index or not total
        or total<1 or total>MAX_CHUNKS or index<1 or index>total or #checksum~=8 or #chunk>CHUNK then
        Sync.stats.rejected=Sync.stats.rejected+1; return
    end
    local key=peerKey(sender)..":"..id
    local completed = Sync.received[key]
    if completed then
        if completed.checksum == checksum and completed.scope == scope and completed.kind == kind then
            raw(sender,"A|"..id.."|"..checksum,"ACK",scope)
        else Sync.stats.rejected=Sync.stats.rejected+1 end
        return
    end
    local incoming=Sync.incoming[key]
    if not incoming then
        local count=0
        for _,candidate in pairs(Sync.incoming) do if peerKey(candidate.sender)==peerKey(sender) then count=count+1 end end
        if U.TableCount(Sync.incoming)>=24 or count>=4 then Sync.stats.rejected=Sync.stats.rejected+1; return end
        incoming={ sender=sender,id=id,kind=kind,scope=scope,total=total,checksum=checksum,chunks={},count=0,at=U.Now(),guildKey=P.guildKey }
        Sync.incoming[key]=incoming
    end
    if incoming.kind~=kind or incoming.scope~=scope or incoming.total~=total or incoming.checksum~=checksum then
        Sync.incoming[key]=nil; Sync.stats.rejected=Sync.stats.rejected+1; return
    end
    if not incoming.chunks[index] then incoming.chunks[index]=chunk; incoming.count=incoming.count+1 end
    incoming.at=U.Now()
    if incoming.count~=total then return end
    Sync.incoming[key]=nil
    local text=table.concat(incoming.chunks)
    if U.HashHex(text)~=checksum then Sync.stats.checksumErrors=Sync.stats.checksumErrors+1; return end
    local decoded,err=J.Decode(text)
    if not decoded or type(decoded)~="table" or decoded.protocol~=2 or decoded.guildKey~=P.guildKey then
        Sync.stats.decodeErrors=Sync.stats.decodeErrors+1; return
    end
    if not allow(kind,scope,sender,false) then Sync.stats.rejected=Sync.stats.rejected+1; return end
    local called,ok,reason=pcall(handleDocument,sender,kind,scope,decoded.body)
    if called and ok then
        Sync.received[key]={at=U.Now(),scope=scope,sender=sender,checksum=checksum,kind=kind}
        raw(sender,"A|"..id.."|"..checksum,"ACK",scope)
        Sync.stats.documentsReceived=Sync.stats.documentsReceived+1
    else
        Sync.stats.rejected=Sync.stats.rejected+1
        fail("Rejected "..kind.." from "..sender..": "..tostring(called and reason or ok))
    end
end

-- <summary>Reject incompatible prefixes and route native-sender-validated protocol messages.</summary>
function Sync.OnAddonMessage(prefix,message,distribution,sender)
    if prefix~=PREFIX or type(message)~="string" or #message>245 or not S.IsSyncEnabled() or myself(sender) then return end
    if not member(sender) then Sync.stats.rejected=Sync.stats.rejected+1; return end
    if distribution~="GUILD" and distribution~="WHISPER" then Sync.stats.rejected=Sync.stats.rejected+1; return end
    Sync.stats.received=Sync.stats.received+1; Sync.stats.bytesReceived=Sync.stats.bytesReceived+#message
    Sync.stats.lastSender=sender; Sync.stats.lastReceiveAt=U.Now()
    if message:sub(1,2)=="H|" and distribution=="GUILD" then
        local protocol,version,guildHash=message:match("^H|(%d+)|([^|]+)|([^|]+)$")
        if protocol~="2" or guildHash~=U.HashHex(P.guildKey or "") then return end
        local peer=updatePeer(sender); peer.version=version
        if U.Now()-(Sync.lastHelloAt[peerKey(sender)] or 0)>15 then
            local guildKey=GRM335.State.guildKey
            local generation=GRM335.State.contextGeneration
            U.After(0.3+(tonumber(U.HashHex(U.PlayerName()..sender):sub(1,3),16) or 0)%150/100,function()
                if guildKey==GRM335.State.guildKey and generation==GRM335.State.contextGeneration and member(sender) then Sync.SendHello(sender,false) end
            end)
        end
    elseif message:sub(1,2)=="V|" then
        local scope=message:match("^V|([PTRFGNWQ])$")
        if scope and (distribution=="WHISPER" or P.IsPublic(scope)) and P.CanRead(scope)
            and P.CanPublish(scope,sender) and sourceSelected(sender,scope) and S.GetSettings().autoSync then Sync.RequestManifest(sender,scope,false) end
    elseif distribution=="WHISPER" then
        if message:sub(1,2)=="D|" then onChunk(sender,message)
        elseif message:sub(1,2)=="A|" then
            local id,checksum=message:match("^A|([^|]+)|([^|]+)$")
            local outgoing=id and Sync.outgoing[id]
            if outgoing and peerKey(outgoing.target)==peerKey(sender) and outgoing.checksum==checksum then
                Sync.outgoing[id]=nil
                updatePeer(sender)
            end
        end
    else Sync.stats.rejected=Sync.stats.rejected+1 end
end

-- <summary>Coalesce scope change notifications without publishing private digests to the guild.</summary>
function Sync.MarkDirty(scope)
    if V.applying or not P.ScopeWriter[scope] then return end
    Sync.dirty[scope]=true
    if Sync.dirtyHandle then return end
    Sync.dirtyHandle=U.After(0.8,function()
        Sync.dirtyHandle=nil
        local dirty=Sync.dirty; Sync.dirty={}
        if not S.GetSettings().autoSync then return end
        for changed in pairs(dirty) do
            if P.CanPublish(changed) then
                if P.IsPublic(changed) then raw(nil,"V|"..changed,"NOTICE",changed,"GUILD")
                else
                    for _,peer in pairs(Sync.peers) do
                        if P.CanRead(changed,peer.name) then raw(peer.name,"V|"..changed,"NOTICE",changed) end
                    end
                end
            end
        end
    end)
end

-- <summary>Advertise the changed operation scope instead of broadcasting the raw operation.</summary>
function Sync.BroadcastOperation(operation)
    local _,scope=P.OperationCapability(operation)
    if scope then Sync.MarkDirty(scope) end
    return scope and 1 or 0
end
-- <summary>Advertise only an explicitly classified allowed audit scope.</summary>
function Sync.BroadcastAudit(entry)
    if entry.grmScope then Sync.MarkDirty(entry.grmScope); return 1 end
    return 0
end
Sync.QueueAuditBroadcast=Sync.BroadcastAudit
-- <summary>Request safe scope reconciliation rather than sending an unrestricted legacy operation.</summary>
function Sync.SendOperation(target,operation)
    local _,scope=P.OperationCapability(operation)
    if not scope then return false,"Unknown operation" end
    return sendManifest(target,scope)
end
-- <summary>Retain the old API entry point while using permission-filtered manifest reconciliation.</summary>
function Sync.SendSnapshot(target,force)
    local sent=0
    for _,scope in ipairs(V.Scopes) do
        if P.CanPublish(scope) and P.CanRead(scope,target) then if sendManifest(target,scope) then sent=sent+1 end end
    end
    return sent>0,sent>0 and nil or "No publishable scope"
end
-- <summary>Reconcile readable and publishable scopes with one actual guild peer.</summary>
function Sync.SyncTarget(target,force)
    if GRM335.GuildContext then GRM335.GuildContext.ResumeCurrentSync() end
    if not member(target) then return false,"Target is not in the native guild roster" end
    Sync.SendHello(target,false)
    Sync.SendDocument(target,"POLREQ",{},"C")
    for _,scope in ipairs(V.Scopes) do
        if P.CanRead(scope) and P.CanPublish(scope,target) then Sync.RequestManifest(target,scope,force) end
        if force and P.CanPublish(scope) and P.CanRead(scope,target) then sendManifest(target,scope) end
    end
    return true
end
-- <summary>Start authorized reconciliation with reachable guild peers.</summary>
function Sync.SyncAll(force)
    if GRM335.GuildContext then GRM335.GuildContext.ResumeCurrentSync() end
    local count=0
    Sync.SendHello()
    for _,peer in pairs(Sync.peers) do if member(peer.name) then Sync.SyncTarget(peer.name,force); count=count+1 end end
    return count
end
-- <summary>Advertise public peer discovery when automatic synchronization is enabled.</summary>
function Sync.AutoHello()
    if not S.GetSettings().autoSync then return end
    Sync.SendHello()
    for _,peer in pairs(Sync.peers) do
        if member(peer.name) then Sync.SendHello(peer.name,false) end
    end
end
-- <summary>Send a bounded control ping to a current native guild peer.</summary>
function Sync.Ping(target) return Sync.SendDocument(target,"PING",{sentAt=GetTime()},"C") end

-- <summary>Bounded retransmission starts after the final fragment was actually sent.</summary>
function Sync.Maintain()
    local now=U.Now()
    for id,session in pairs(Sync.outgoing) do
        if not allow(session.kind,session.scope,session.target,true) or session.guildKey~=P.guildKey then
            Sync.outgoing[id]=nil; Sync.stats.revoked=Sync.stats.revoked+1
        elseif session.completedAt and now-session.completedAt>ACK_TIMEOUT then
            if session.retries<MAX_RETRIES and queueCount()+#session.packets<=MAX_QUEUE then
                session.retries=session.retries+1; session.remaining=#session.packets; session.completedAt=nil
                Sync.stats.retries=Sync.stats.retries+1
                for _,packet in ipairs(session.packets) do enqueue({session=id,message=packet}) end
            elseif session.retries>=MAX_RETRIES then Sync.outgoing[id]=nil; fail("ACK timeout: "..session.kind.." to "..session.target) end
        elseif now-session.createdAt>900 then Sync.outgoing[id]=nil end
    end
    for key,incoming in pairs(Sync.incoming) do
        if now-incoming.at>SESSION_TIMEOUT or not allow(incoming.kind,incoming.scope,incoming.sender,false) then Sync.incoming[key]=nil end
    end
    for key,entry in pairs(Sync.received) do
        if now-entry.at>SESSION_TIMEOUT or (entry.scope~="C" and not P.CanRead(entry.scope)) then Sync.received[key]=nil end
    end
    for key,pull in pairs(Sync.pulls) do
        local scope=key:sub(-1)
        if now-pull.at>SESSION_TIMEOUT or not P.CanRead(scope) then Sync.pulls[key]=nil; Sync.lastPull[key]=nil end
    end
    for key in pairs(Sync.accepted) do if not P.CanRead(key:sub(-1)) then Sync.accepted[key]=nil end end
    for _,peer in pairs(Sync.peers) do
        for scope in pairs(peer.digests or {}) do if not P.CanRead(scope) then peer.digests[scope]=nil end end
    end
    -- Drop revoked payload bytes now, not only when they eventually reach the pump.
    local queue={}
    for index=Sync.queueHead,Sync.queueTail do
        local item=Sync.queue[index]
        if item and (not item.session or Sync.outgoing[item.session]) then
            local scope=item.scope
            if not scope or scope=="C" or P.CanRead(scope) and (not item.target or P.CanRead(scope,item.target)) then queue[#queue+1]=item end
        end
    end
    Sync.queue,Sync.queueHead,Sync.queueTail=queue,1,#queue
    Sync.stats.queued=#queue
    if #queue==0 then pump:Hide() end
    for key,peer in pairs(Sync.peers) do if not member(peer.name) or now-peer.lastSeenAt>180 then Sync.peers[key]=nil end end
end

-- <summary>Return a stable peer list for the retained synchronization interface.</summary>
function Sync.GetPeers()
    local result={}
    for _,peer in pairs(Sync.peers) do result[#result+1]=peer end
    table.sort(result,function(a,b) return a.name:lower()<b.name:lower() end)
    return result
end
-- <summary>Expose current transport counters and optionally permitted scope digests.</summary>
function Sync.GetStatus(includeDigest)
    local public={}
    if includeDigest then for _,scope in ipairs(V.Scopes) do if P.IsPublic(scope) then public[scope]=V.Digest(scope) end end end
    return { queue=queueCount(),incoming=U.TableCount(Sync.incoming),outgoing=U.TableCount(Sync.outgoing),peers=U.TableCount(Sync.peers),
        stats=U.DeepCopy(Sync.stats),digest=includeDigest and U.HashHex(J.Encode(public)) or nil,nodeId=GRM335DB and GRM335DB.nodeId or "" }
end

-- <summary>Register transport events and periodic discovery independent of the window visibility.</summary>
function Sync.Initialize()
    if Sync.initialized then return end
    Sync.initialized=true
    if RegisterAddonMessagePrefix then pcall(RegisterAddonMessagePrefix,PREFIX) end
    GRM335.On("LOCAL_OPERATION",Sync.BroadcastOperation)
    GRM335.On("SHARED_AUDIT",Sync.BroadcastAudit)
    GRM335.On("VIEW_CHANGED",Sync.MarkDirty)
    GRM335.On("ROSTER_UPDATED",function() Sync.Maintain() end)
    GRM335.On("PERMISSIONS_CHANGED",function() Sync.Maintain() end)
    GRM335.On("POLICY_CHANGED",function(policy)
        for _,peer in pairs(Sync.peers) do Sync.SendDocument(peer.name,"POLICY",policy,"C") end
        Sync.AutoHello()
    end)
    GRM335.On("POLICY_ACCEPTED",function() Sync.AutoHello() end)
    U.NewTicker(3,Sync.Maintain)
    U.NewTicker(45,Sync.AutoHello)
    U.After(4,Sync.AutoHello)
end
