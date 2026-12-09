--[[
<summary>The two standard, human-readable whisper commands. Whispers create requests,
never edits. Explicit authorized approval is required before relationships, external
records, manual profile values or native notes can change.</summary>
]]
if not GRM335 or not GRM335.Enabled then return end
local U,S,P,J = GRM335.Util,GRM335.Store,GRM335.Permissions,GRM335.Json
local R,Profile = GRM335.Roster,GRM335.Profile
local Q = { cooldown={},verified={},selfReports={},initialized=false }
GRM335.Requests=Q
GRM335.Modules.Requests=true
local fields={ id=true,sender=true,kind=true,argument=true,submittedAt=true,owner=true,status=true,decisionBy=true,
    decisionAt=true,result=true,external=true,baseHash=true }
local terminal={approved=true,rejected=true,failed=true,review=true}

-- <summary>Initialize the protected request table in the existing guild database.</summary>
local function state()
    local guild=S.GetGuild()
    if not guild then return nil end
    guild.requestsV2=guild.requestsV2 or {}
    return guild.requestsV2
end
-- <summary>Reject malformed requester and target character names before interpretation.</summary>
local function cleanName(value)
    return type(value)=="string" and #value>=2 and #value<=24 and not value:find("[%s%d|:%-;\r\n%(%)]")
end
-- <summary>Persist a versioned request change and notify the protected inbox view.</summary>
local function setState(value)
    local db=state()
    if not db then return end
    db[value.id]={v=U.DeepCopy(value),r=S.NextRevision(),at=U.Now(),by=U.PlayerName(),d=false}
    GRM335.Emit("VIEW_CHANGED","Q")
    GRM335.Emit("REQUESTS_CHANGED")
end
-- <summary>Send a bounded ordinary whisper outcome without exposing internal rejection details.</summary>
local function reply(sender,text)
    if GRM335.WhisperReply then GRM335.WhisperReply(sender,text);return end
    if SendChatMessage and cleanName(sender) then pcall(SendChatMessage,"[GRM] "..text:sub(1,230),"WHISPER",nil,sender) end
end

-- <summary>Copy only fields allowed in a replicated protected request record.</summary>
function Q.Project(value)
    if type(value)~="table" then return nil end
    local result={}
    for key in pairs(fields) do
        local item=value[key]
        if type(item)=="string" then if #item>500 then return nil end; result[key]=item
        elseif type(item)=="number" or type(item)=="boolean" then result[key]=item end
    end
    return result
end
-- <summary>Validate the sender, owner, command kind and lifecycle state of a request.</summary>
function Q.Validate(value)
    return type(value)=="table" and type(value.id)=="string" and #value.id<=60 and cleanName(value.sender)
        and cleanName(value.owner) and (value.kind=="main" or value.kind=="profile")
        and type(value.argument)=="string" and #value.argument<=100
        and (value.status=="pending" or value.status=="applying" or terminal[value.status])
        and type(value.submittedAt)=="number" and type(value.baseHash)=="string"
end

-- <summary>Parse a canonical, optionally partial dual-build profile; unknown/trailing content is rejected.</summary>
function Q.ParseProfile(text,character,verifiedClass)
    text=U.Trim(text)
    if text:lower()=="clear" then return {clear=true},"clear" end
    if text=="" or #text>100 or text:find("[|\r\n\t]") then return nil,"Use ?profile Retri/Holy, 6.2k/4.3k (Eng, JC), or ?profile clear" end
    local result,parts={},{ }
    local professionText=text:match("%(([^()]*)%)$")
    if professionText then
        text=U.Trim(text:sub(1,#text-#professionText-2)):gsub(",%s*$","")
        local tokens=U.Split(professionText,",")
        if #tokens<1 or #tokens>2 then return nil,"One or two professions are allowed" end
        for index,token in ipairs(tokens) do
            local value=Profile.NormalizeProfessionInput(U.Trim(token))
            if not value or index==2 and result.profession1==value then return nil,"Unknown or duplicate profession" end
            result["profession"..index]=value
        end
    end
    if text:find("[()]") then return nil,"Invalid profession parentheses" end
    -- A space can separate specs from GS too. Keep the complete GS suffix so
    -- trailing/duplicate input is still rejected by the normal strict parser.
    if not text:find(",",1,true) then
        local specs,scores=text:match("^(.-)%s+(%d.*)$")
        if specs and not specs:match("^%d") then text=U.Trim(specs)..", "..scores end
    end
    local tokens=text~="" and U.Split(text,",") or {}
    if #tokens>2 then return nil,"Too many profile components" end
    for _,token in ipairs(tokens) do
        token=U.Trim(token)
        if token=="" then return nil,"Empty profile component" end
        local builds=U.Split(token,"/")
        if #builds<1 or #builds>2 then return nil,"Only Build 1 and Build 2 are supported" end
        local numeric=U.Trim(builds[1]):match("^%d")~=nil
        for index,build in ipairs(builds) do
            build=U.Trim(build)
            if numeric then
                if result["gs"..index] then return nil,"Duplicate GearScore component" end
                build=build:gsub("%s+[Gg][Ss]$","")
                if not build:match("^%d+%.?%d*[kK]?$") then return nil,"Invalid GearScore" end
                local value=Profile.ParseGearScoreInput(build)
                if not value or value<=0 or value>10000 then return nil,"GearScore must be between 1000 and 9999" end
                result["gs"..index]=value
            else
                if result["spec"..index] then return nil,"Duplicate specialization component" end
                local record=character and R.GetRecord(character)
                local class=verifiedClass or (record and record.classFile)
                local value=GRM335.SpecModel.ParseInput(build,class)
                if class and not GRM335.SpecModel.Id(class,value) then value=nil end
                if not value then return nil,"Unknown specialization: "..build end
                if character or verifiedClass then
                    local allowed=false
                    local choices=character and Profile.GetSpecChoices(character) or Profile.GetSpecChoicesForClass(verifiedClass)
                    for _,choice in ipairs(choices) do if choice.value==value then allowed=true end end
                    if not allowed then return nil,"Specialization is not valid for this character's class" end
                end
                result["spec"..index]=value
            end
        end
    end
    if not next(result) then return nil,"Profile is empty" end
    if result.spec1 then parts[#parts+1]=result.spec1..(result.spec2 and "/"..result.spec2 or "") end
    local function scoreText(value)
        local compact=Profile.FormatGearScore(value)
        return Profile.ParseGearScoreInput(compact)==value and compact or tostring(value)
    end
    if result.gs1 then parts[#parts+1]=scoreText(result.gs1)..(result.gs2 and "/"..scoreText(result.gs2) or "") end
    local canonical=table.concat(parts,", ")
    if result.profession1 then
        local prof=Profile.GetProfessionAbbreviation(result.profession1)
        if result.profession2 then prof=prof..", "..Profile.GetProfessionAbbreviation(result.profession2) end
        canonical=canonical..(canonical~="" and " " or "").."("..prof..")"
    end
    if #canonical>31 then return nil,"Canonical Guild Note exceeds the 31-byte limit" end
    return result,canonical
end

-- Constrained field aliases still produce the existing profile request shape.
function Q.ProfileCommand(field,text,character)
    local allowed={spec={spec1=true,spec2=true},gs={gs1=true,gs2=true},prof={profession1=true,profession2=true}}
    if not allowed[field] then return nil,"Unknown profile field" end
    text=U.Trim(text)
    if #text>100 then return nil,"Profile input exceeds 100 bytes" end
    if field=="prof" and text:sub(1,1)~="(" then
        local whole=Profile.NormalizeProfessionInput(text)
        if whole then text="("..whole..")"
        elseif text:find(",",1,true) then text="("..text..")"
        else
            local values={};for value in text:gmatch("%S+") do values[#values+1]=value end
            text="("..table.concat(values,", ")..")"
        end
    end
    local parsed,canonical=Q.ParseProfile(text,character)
    if not parsed then return nil,canonical end
    if parsed.clear then return nil,"To clear manual data, use ?grm profile clear" end
    for key in pairs(parsed) do
        if not allowed[field][key] then return nil,"To combine fields, use ?grm profile" end
    end
    return canonical
end

-- <summary>Hash the relevant current relation, profile and native note for optimistic approval.</summary>
local function baseline(sender,kind)
    local key=R.ResolveCharacterKey(sender)
    if not key then return "external" end
    local record=R.GetRecord(key)
    if kind=="main" then
        return U.HashHex(J.Encode({person=S.GetPersonIdForCharacter(key),main=S.GetMainKey(S.GetPersonIdForCharacter(key)),
            note=record and record.officerNote or ""}))
    end
    return U.HashHex(J.Encode({profile=GRM335.DataView.ProfileProjection(Profile.GetProfile(key) or {}),
        note=record and record.publicNote or ""}))
end

-- <summary>Accept one of the two command families as pending work without changing roster data.</summary>
function Q.OnWhisper(message,sender,canonical)
    if type(message)~="string" or not cleanName(sender) or not P.Can("ApproveRequests") then return end
    local command,arg=U.Trim(message):match("^(%?%a+)%s*(.-)$")
    command=command and command:lower()
    if command~="?main" and command~="?profile" then return end
    if command=="?main" and canonical~=true then
        if GRM335.Whisper then GRM335.Whisper:Notice(sender,table.concat(GRM335.Whisper:Clarification(arg,GRM335.Whisper:Context(sender))," "))
        elseif not IsAddOnLoaded or not IsAddOnLoaded("ElvUI_GuildDKP") then reply(sender,"Use ?grm main MainName or ?dkp link MainName; a full client restart is required.") end
        return
    end
    local now=U.Now()
    if now-(Q.cooldown[U.NormalizeName(sender)] or 0)<5 then return false,"COOLDOWN" end
    Q.cooldown[U.NormalizeName(sender)]=now
    local kind=command:sub(2)
    local key=R.ResolveCharacterKey(sender)
    local record=key and R.GetRecord(key)
    local member,memberReason=P.Member(sender)
    if memberReason=="ROSTER_STALE" then
        reply(sender,"The guild roster changed. Please retry after the roster refresh.")
        return false,"ROSTER_PENDING"
    end
    local external=not member
    if external and (not P.PolicyValid() or P.Policy().allowExternalRequests~=true) then reply(sender,"External requests are disabled."); return end
    local canonical
    if kind=="main" then
        if arg:lower()=="none" then canonical="none"
        elseif cleanName(arg) then canonical=arg
        else reply(sender,"Use ?main MainCharacter or ?main none."); return end
    else
        local parsed,errorText=Q.ParseProfile(arg,record and key or nil)
        if not parsed then reply(sender,errorText); return end
        canonical=errorText
    end
    local db=state()
    if not db then return end
    -- Coalesce the same request sent to several officers within a five-minute window.
    local id="REQ-"..U.HashHex(P.guildKey..":"..U.NormalizeName(sender)..":"..kind..":"..canonical:lower()..":"..math.floor(now/300))
    if db[id] then reply(sender,"Request already recorded: "..db[id].v.status.."."); return end
    if U.TableCount(db)>=300 then
        local oldest
        for rid,item in pairs(db) do if terminal[item.v.status] and (not oldest or item.v.submittedAt<db[oldest].v.submittedAt) then oldest=rid end end
        if oldest then db[oldest]=nil else reply(sender,"Request inbox is full. Contact an officer."); return end
    end
    local value={id=id,sender=sender,kind=kind,argument=canonical,submittedAt=now,owner=U.PlayerName(),status="pending",
        external=external,baseHash=baseline(sender,kind),result=external and "External sender: verify before approval" or "Awaiting officer approval"}
    setState(value)
    reply(sender,"Request queued for officer approval: "..command.." "..canonical..".")
    GRM335.Print("Whisper request from "..sender..": "..command.." "..canonical.." (/grm requests)")
end

-- <summary>Terminal decisions cannot be overwritten by an older/pending replica.</summary>
function Q.MergeRecord(id,incoming,sender)
    if not Q.Validate(incoming.v) or incoming.v.id~=id then return false end
    local db=state(); local current=db[id]
    if current then
        local a,b=current.v,incoming.v
        if a.sender~=b.sender or a.kind~=b.kind or a.argument~=b.argument then return false end
        if terminal[a.status] and not terminal[b.status] then return false end
        if not terminal[b.status] and a.status=="applying" and b.status=="pending" then return false end
        if a.status=="pending" and b.status=="pending" then
            -- A deterministic owner wins when two receivers observed the same request.
            if a.owner:lower()<b.owner:lower() then return false end
            if a.owner:lower()==b.owner:lower() and U.CompareRevision(incoming.r,current.r)<=0 then return false end
        elseif not (terminal[b.status] and not terminal[a.status]) and U.CompareRevision(incoming.r,current.r)<=0 then return false end
    end
    db[id]=U.DeepCopy(incoming); S.ObserveRevision(incoming.r)
    GRM335.Emit("REQUESTS_CHANGED")
    return true
end

-- <summary>Return requests only when the local character has inbox approval permission.</summary>
function Q.List()
    if not P.Can("ApproveRequests") then return {} end
    local rows={}
    for _,item in pairs(state() or {}) do rows[#rows+1]=U.DeepCopy(item.v) end
    table.sort(rows,function(a,b) if a.status=="pending" and b.status~="pending" then return true end
        if b.status=="pending" and a.status~="pending" then return false end
        if a.submittedAt~=b.submittedAt then return a.submittedAt>b.submittedAt end
        return a.id<b.id end)
    return rows
end

-- <summary>Verify an External requester through a live unit or exact who lookup without creating a record.</summary>
function Q.Verify(id,unit,callback)
    if not P.Can("ApproveRequests") then return false,"Read-only" end
    local item=(state() or {})[id]
    if not item or item.v.status~="pending" then return false,"Request is not pending" end
    local function accept(metadata,err)
        if metadata and U.NormalizeName(metadata.name)==U.NormalizeName(item.v.sender) then
            Q.verified[id]=metadata
            if callback then callback(true,"Sender verified; explicit approval is still required") end
        elseif callback then callback(false,err or "Verification did not match the sender") end
    end
    if unit and unit~="who" then
        local metadata,err=GRM335.External.VerifyUnit(unit)
        accept(metadata,err)
        return metadata~=nil,err
    end
    return GRM335.External.BeginWhoVerification(item.v.sender,function(success,metadata,reason)
        accept(success and metadata or nil,reason)
    end)
end

-- <summary>Require an actionable request and current local approval rights.</summary>
local function getPending(id)
    if not P.Can("ApproveRequests") then return nil,"Approval permission required" end
    local item=(state() or {})[id]
    if not item or item.v.status~="pending" then return nil,"Request is not pending" end
    if U.NormalizeName(item.v.owner)~=U.NormalizeName(U.PlayerName()) then return nil,"Only the assigned owner can decide; take ownership after the owner goes offline" end
    return U.DeepCopy(item.v)
end

-- <summary>Transfer pending ownership only when the previous native owner is offline.</summary>
function Q.TakeOwnership(id)
    if not P.Can("ApproveRequests") then return false,"Approval permission required" end
    local item=(state() or {})[id]
    if not item or item.v.status~="pending" then return false,"Request is not pending" end
    local owner=P.Member(item.v.owner)
    if owner and owner.online then return false,"The current owner is online" end
    local value=U.DeepCopy(item.v)
    value.owner=U.PlayerName(); value.baseHash=baseline(value.sender,value.kind)
    setState(value)
    return true
end

-- <summary>Record an explicit rejection while keeping its internal reason out of the requester reply.</summary>
function Q.Reject(id,reason)
    local value,err=getPending(id)
    if not value then return false,err end
    value.status="rejected"; value.decisionBy=U.PlayerName(); value.decisionAt=U.Now()
    value.result=U.Trim(reason)~="" and U.Trim(reason):sub(1,240) or "Rejected by officer"
    setState(value)
    -- Internal operator text is never echoed automatically to the requester.
    reply(value.sender,"Your "..value.kind.." request was rejected. Contact "..U.PlayerName().." for details.")
    return true
end

-- <summary>Persist the confirmed application outcome and send a neutral requester response.</summary>
local function finish(value,ok,message)
    local current=(state() or {})[value.id]
    if not current then return end
    value=U.DeepCopy(current.v)
    value.status=ok and "approved" or "failed"
    value.result=tostring(message or (ok and "Applied" or "Native note update failed")):sub(1,400)
    value.decisionAt=U.Now(); value.decisionBy=U.PlayerName()
    setState(value)
    reply(value.sender,ok and ("Your "..value.kind.." request was approved.") or "The addon update needs officer review; contact the request owner.")
end

-- <summary>Validate the entire request again at approval time, including current permissions and stale-state checks.</summary>
function Q.Approve(id)
    local value,err=getPending(id)
    if not value then return false,err end
    if U.Now()-value.submittedAt<5 then return false,"Allow the request to synchronize before approving it" end
    if baseline(value.sender,value.kind)~=value.baseHash then return false,"Character data changed. Refresh the request baseline after reviewing the current values." end
    local key=R.ResolveCharacterKey(value.sender)
    local record=key and R.GetRecord(key)
    local cap=value.kind=="main" and "ManageMainAlt" or "EditProfile"
    if not P.Can(cap) then return false,"Permission required: "..cap end
    if not record then
        if not Q.verified[id] then return false,"External sender must be verified using target, mouseover or exact /who first" end
        if not P.Can("ManageMainAlt") then return false,"External creation requires ManageMainAlt" end
    end
    local parsed,target
    if value.kind=="profile" then
        parsed,err=Q.ParseProfile(value.argument,record and key or nil,
            not record and Q.verified[id] and Q.verified[id].classFile or nil)
        if not parsed then return false,err end
        if record and record.status=="member" and not Profile.CanWriteNote("public") then return false,"Native Guild Note permission is required" end
    elseif value.argument~="none" then
        target=R.ResolveCharacterKey(value.argument)
        if not target or not S.GetPersonIdForCharacter(target) then return false,"Main must be a known guild or verified External character" end
        if target==key then return false,"Use ?main none to make this character independent" end
        if GRM335.GuildStructure and GRM335.GuildStructure.IsMainEligible then
            local eligible, eligibilityError = GRM335.GuildStructure.IsMainEligible(target)
            if not eligible then return false, eligibilityError end
        end
    end
    if value.kind=="main" and record and record.status=="member" and not Profile.CanWriteNote("officer") then
        return false,"Native Officer Note permission is required for a guild relationship request"
    end
    local desired,before
    if value.kind=="main" and record then
        local pid=S.GetPersonIdForCharacter(key)
        if S.GetMainKey(pid)==key and #S.GetCharactersForPerson(pid,true)>1 then return false,"This main owns other alts; use the roster editor to reorganize the group first" end
        if record.status=="member" then
            before=tostring(record.officerNote or "")
            desired,err=Profile.BuildOfficerRelationText(before,target and (R.GetRecord(target).name or U.ShortName(target)) or "")
            if not desired then return false,err end
        end
    end
    -- No external record is created before the explicit approval reaches this point.
    if not record then
        local pid,addError=GRM335.External.AddVerified(Q.verified[id])
        if not pid then return false,addError end
        Q.verified[id]=nil
        key=R.ResolveCharacterKey(value.sender); record=key and R.GetRecord(key)
        if not record then return false,"Verified external character could not be materialized" end
        if value.kind=="profile" then parsed,err=Q.ParseProfile(value.argument,key); if not parsed then return false,err end end
    end
    value.status="applying"; value.decisionBy=U.PlayerName(); value.decisionAt=U.Now(); value.result="Applying approved request"
    setState(value)
    if value.kind=="main" then
        local originalPerson=S.GetPersonIdForCharacter(key)
        local originalTarget=target and S.GetPersonIdForCharacter(target)
        local function applyRelationship()
            if not P.Can("ApproveRequests") or not P.Can("ManageMainAlt") then
                finish(value,false,"Permission changed before relationship application"); return false,"Permission changed"
            end
            local currentPerson=S.GetPersonIdForCharacter(key)
            if target and S.GetPersonIdForCharacter(target)~=originalTarget then
                finish(value,false,"Target group changed; re-review the native note and relationship"); return false,"Target group changed"
            end
            if currentPerson~=originalPerson and (not target or currentPerson~=originalTarget) then
                finish(value,false,"Sender group changed while the native note was pending"); return false,"Sender group changed"
            end
            local operation,operationError
            if target then
                if currentPerson~=originalTarget then operation,operationError=S.LinkCharacter(key,target) else operation=true end
            else
                if S.GetMainKey(currentPerson)==key then operation=true else operation,operationError=S.UnlinkCharacter(key) end
            end
            if not operation then finish(value,false,operationError); return false,operationError end
            finish(value,true,"Relationship applied; required native note readback confirmed")
            return true
        end
        if record.status=="member" and desired~=before then
            -- Write/confirm first: otherwise a roster refresh can re-link an explicitly
            -- unlinked character from its still-unchanged native Officer Note.
            local queued,queueError=Profile.QueueExplicitNote(key,"officer",desired,before,function(ok,msg)
                if ok then applyRelationship() else finish(value,false,msg) end
            end)
            if not queued then finish(value,false,"Native note not queued; relationship unchanged: "..tostring(queueError)) end
            return queued,queueError
        end
        return applyRelationship()
    else
        local clear=parsed.clear
        if clear or parsed.spec1 then Profile.SetSpecOverride(key,clear and "" or parsed.spec1) end
        if clear or parsed.spec2 then Profile.SetOffSpecOverride(key,clear and "" or parsed.spec2) end
        if clear or parsed.gs1 then Profile.SetGearScoreOverride(key,clear and "" or tostring(parsed.gs1)) end
        if clear or parsed.gs2 then Profile.SetOffGearScoreOverride(key,clear and "" or tostring(parsed.gs2)) end
        if clear or parsed.profession1 then Profile.SetProfessionFields(key,clear and "" or parsed.profession1,clear and "" or parsed.profession2 or "") end
        if record.status=="member" then
            local note,noteError=Profile.BuildPublicNote(key)
            if not note then finish(value,false,noteError); return false,noteError end
            local queued,queueError=Profile.QueueExplicitNote(key,"public",note,tostring(record.publicNote or ""),function(ok,msg) finish(value,ok,msg) end)
            if not queued then finish(value,false,"Profile applied; native note not queued: "..tostring(queueError)) end
            return queued,queueError
        end
        finish(value,true,"External profile applied; native notes do not exist for External characters")
    end
    return true
end

-- <summary>Require an explicit review before accepting changed source data for a pending request.</summary>
function Q.RefreshBaseline(id)
    local value,err=getPending(id)
    if not value then return false,err end
    value.baseHash=baseline(value.sender,value.kind); value.result="Current values reviewed; ready for explicit approval"
    setState(value)
    return true
end

-- <summary>Automatic self-reports are a narrow observation path, never a general edit request.</summary>
function Q.AcceptSelfProfile(sender,body)
    if not S.IsLiveGuild() or not P.Can("EditProfile") or not P.Member(sender) or type(body.profile)~="table" then return false,"Self-report rejected" end
    local key=R.ResolveCharacterKey(sender)
    if not key or body.characterKey~=key then return false,"A self-report may describe only its actual sender" end
    local now=U.Now()
    if now-(Q.selfReports[key] or 0)<15 then return true end
    local allowed={spec=true,offSpec=true,gearScore=true,offGearScore=true,profession1=true,profession2=true,activeTalentGroup=true}
    for field in pairs(Profile.GearLensFields) do allowed[field]=true end
    if not Profile.ValidateGearLensFields(body.profile) then return false,"Invalid self GearLensScore" end
    local patch={}
    for field,value in pairs(body.profile) do
        if not allowed[field] then return false,"Self-report contains a forbidden field" end
        if Profile.GearLensFields[field] then
            patch[field]=value
        elseif field=="gearScore" or field=="offGearScore" then
            if type(value)~="number" or value~=value or value<0 or value>10000 then return false,"Invalid self GearScore" end
            if value>0 then patch[field]=value; patch[field.."DetectedAt"]=now end
        elseif field=="activeTalentGroup" then if value~=1 and value~=2 then return false,"Invalid talent group" end; patch[field]=value
        elseif field=="spec" or field=="offSpec" then
            if type(value)~="string" then return false,"Invalid specialization" end
            if value~="" then
                local record=R.GetRecord(key)
                value=GRM335.SpecModel.Normalize(record and record.classFile,value)
                local valid=false
                for _,choice in ipairs(Profile.GetSpecChoices(key)) do if choice.value==value then valid=true end end
                if not valid then return false,"Class specialization mismatch" end
                patch[field]=value; patch[field.."DetectedAt"]=now
            end
        else
            if type(value)~="string" then return false,"Invalid profession" end
            if value~="" then if not Profile.NormalizeProfessionInput(value) then return false,"Unknown profession" end; patch[field]=value; patch[field.."DetectedAt"]=now end
        end
    end
    local guild=S.GetGuild(); guild.profiles[key]=guild.profiles[key] or {}
    Profile.MergeScoreFields(guild.profiles[key],body.profile,true)
    for field,value in pairs(patch) do guild.profiles[key][field]=value end
    guild.profiles[key].source="self-report:"..sender
    Q.selfReports[key]=now
    GRM335.Emit("PROFILE_UPDATED",key,guild.profiles[key])
    return true
end

-- <summary>Report local detected profile components to an eligible publisher without granting edit rights.</summary>
function Q.ReportSelf(key,profile)
    if P.Can("EditProfile") or not P.Member(U.PlayerName()) or key~=U.CharacterKey(U.PlayerName(),GetRealmName()) then return end
    local now=U.Now()
    if now-(Q.lastSelfReport or 0)<30 then return end
    local candidates={}
    for _,peer in ipairs(GRM335.Sync.GetPeers()) do if P.Can("EditProfile",peer.name) then candidates[#candidates+1]=peer.name end end
    table.sort(candidates,function(a,b)
        local modernA,modernB=GRM335.Sync.SupportsProfileScores(a),GRM335.Sync.SupportsProfileScores(b)
        if modernA~=modernB then return modernA end
        return a<b
    end)
    if not candidates[1] then return end
    local observed={}
    for _,field in ipairs({"spec","offSpec","gearScore","offGearScore","profession1","profession2","activeTalentGroup"}) do observed[field]=profile[field] end
    if GRM335.Sync.SupportsProfileScores(candidates[1]) then
        observed.scoreDataVersion=1
        for field in pairs(Profile.GearLensFields) do
            if field~="scoreDataVersion" then observed[field]=profile[field] end
        end
    end
    local digest=U.HashHex(J.Encode(observed))
    if Q.lastSelfReportTarget==candidates[1] and Q.lastSelfReportDigest==digest then return end
    if GRM335.Sync.SendDocument(candidates[1],"SELF",{characterKey=key,profile=observed},"F") then
        Q.lastSelfReport=now;Q.lastSelfReportTarget=candidates[1];Q.lastSelfReportDigest=digest
    end
end

-- <summary>Connect request recovery, normal whispers and own-profile observations to lifecycle events.</summary>
function Q.Initialize()
    if Q.initialized then return end
    Q.initialized=true
    -- An interrupted native write is never blindly replayed after a reload.
    if P.Can("ApproveRequests") then
        for _,item in pairs(state() or {}) do
            if item.v.status=="applying" and item.v.owner==U.PlayerName() then
                local value=U.DeepCopy(item.v); value.status="review"; value.result="Reload interrupted application; verify actual roster/native note state manually"; setState(value)
            end
        end
    end
    GRM335.On("PROFILE_UPDATED",Q.ReportSelf)
    GRM335.On("PERMISSIONS_CHANGED",function()
        if not P.Can("ApproveRequests") then Q.verified={}; return end
        if Q.recoveredGuild==P.guildKey then return end
        Q.recoveredGuild=P.guildKey
        for _,item in pairs(state() or {}) do
            if item.v.status=="applying" and item.v.owner==U.PlayerName() then
                local value=U.DeepCopy(item.v); value.status="review"
                value.result="Reload interrupted application; verify actual roster/native note state manually"; setState(value)
            end
        end
    end)
end
