-- <summary>Shared, byte-preserving DKP ownership rules for every GRM native Officer Note writer.</summary>
if not GRM335 or not GRM335.Enabled then return end
local U=GRM335.Util
local N={}
GRM335.OfficerNote=N
GRM335.Modules.OfficerNote=true

-- <summary>Locate the first QDKP2 field without normalizing its original payload bytes.</summary>
local qdkpLabels={"net","dkp","total","tot","spent","spt","hours","hrs","n","t","g","s","h"}
local function qdkpStart(text)
    local lower,first=text:lower(),nil
    for _,label in ipairs(qdkpLabels) do
        local position=1
        while position<=#text do
            local start,last=lower:find(label,position,true);if not start then break end
            local before=start>1 and text:sub(start-1,start-1) or ""
            if start==1 or before:match("[%s,;|/]") then
                local cursor=last+1
                while text:sub(cursor,cursor):match("%s") do cursor=cursor+1 end
                local separator=text:sub(cursor,cursor)
                local configured=tostring(QDKP2_NOTE_DASH or "")
                if separator==":" or separator=="=" or separator=="-" or configured~="" and separator==configured then
                    cursor=cursor+1;while text:sub(cursor,cursor):match("%s") do cursor=cursor+1 end
                    if text:sub(cursor,cursor):match("[+-]") then cursor=cursor+1 end
                    if text:sub(cursor,cursor):match("%d") and (not first or start<first) then first=start end
                end
            end
            position=last+1
        end
    end
    return first
end

-- <summary>Recognize the bare character-name format shared by GuildDKP and GRM relationships.</summary>
function N.IsName(text)
    return type(text)=="string" and #text>=2 and #text<=12 and text:match("^%a+$")~=nil
end

-- <summary>Parse the supplied GuildDKP 1.7.78 format and QDKP2 while retaining the original raw note.</summary>
function N.Parse(note)
    local raw=tostring(note or "")
    local net,gross,bank=raw:match("^%s*[Nn]%s*:%s*(-?%d+)%s+[Bb]%s*:%s*(-?%d+)%s*([Gg]?)%s*$")
    if net and gross then return {provider="GuildDKP",kind="balance",net=tonumber(net),gross=tonumber(gross),bank=bank~="",raw=raw} end
    if raw:find("[Nn]%s*:") and raw:find("[Bb]%s*:") then
        return {provider="GuildDKP",kind="invalid",raw=raw}
    end
    local start=qdkpStart(raw)
    if start then return {provider="QDKP2",kind="payload",prefix=U.Trim(raw:sub(1,start-1)),payload=raw:sub(start),raw=raw} end
    local name=U.Trim(raw)
    if N.IsName(name) then return {kind="relation",name=name,raw=raw} end
    return {kind=raw=="" and "empty" or "unmanaged",raw=raw}
end

-- <summary>Reject all DKP balance changes and require an identical QDKP2 payload even for explicit or forced writes.</summary>
function N.CanWrite(current,desired)
    current,desired=tostring(current or ""),tostring(desired or "")
    if current==desired then return true,"unchanged" end
    local before,after=N.Parse(current),N.Parse(desired)
    if before.provider=="GuildDKP" or after.provider=="GuildDKP" then
        return false,"GuildDKP owns this complete Officer Note; change balances/bank markers in GuildDKP"
    end
    if before.provider=="QDKP2" then
        if after.provider~="QDKP2" or after.payload~=before.payload then
            return false,"QDKP2 payload protected; refusing to replace or truncate DKP data"
        end
        if before.prefix=="" and after.prefix~="" then return false,"QDKP2 balance has no relationship prefix; nothing was changed" end
        if before.prefix~="" and not N.IsName(before.prefix) and not before.prefix:match("^[Aa][Ll][Tt]%s*:%s*%a+$") then
            return false,"QDKP2 has an unmanaged relationship prefix; manual review required"
        end
    elseif after.provider=="QDKP2" then return false,"DKP payload creation is managed by the DKP addon" end
    return true
end

-- <summary>Compose a relationship update without changing a DKP-owned complete note or payload.</summary>
function N.BuildRelation(current,mainName,allowUnmanaged)
    current,mainName=tostring(current or ""),U.Trim(mainName)
    if mainName~="" and not N.IsName(mainName) then return nil,"Main must be a bare 3.3.5 character name" end
    local parsed=N.Parse(current)
    if parsed.provider=="GuildDKP" then return nil,"GuildDKP balance/bank note preserved; manage DKP ownership in GuildDKP" end
    if parsed.provider=="QDKP2" then
        if parsed.prefix=="" and mainName=="" then return current end
        if not N.IsName(parsed.prefix) and not parsed.prefix:match("^[Aa][Ll][Tt]%s*:%s*%a+$") then
            return nil,"QDKP2 payload has no safe main-name prefix; nothing was changed"
        end
        local desired=(mainName~="" and mainName.." " or "")..parsed.payload
        if #desired>31 then return nil,"Main plus QDKP2 payload exceeds 31 bytes; nothing was truncated" end
        return desired
    end
    if parsed.kind=="unmanaged" and not allowUnmanaged then return nil,"Unmanaged Officer Note; manual review required" end
    return mainName
end

-- <summary>Read local authorized DKP metadata without publishing it through public profile synchronization.</summary>
function N.GetDetails(character)
    -- <summary>Check native Officer Note visibility without trusting shared addon permissions.</summary>
    local function allowed(api)
        if type(api)~="function" then return false end
        local ok,value=pcall(api);return ok and (value==true or value==1)
    end
    if not allowed(CanViewOfficerNote) and not allowed(CanEditOfficerNote) then return nil end
    local R=GRM335.Roster
    local record=R and R.GetRecord(character)
    if not record then return nil end
    local parsed=N.Parse(record.officerNote)
    if parsed.kind=="relation" then
        local owner=R.GetRecord(parsed.name)
        local balance=owner and N.Parse(owner.officerNote)
        if balance and balance.provider=="GuildDKP" and balance.kind=="balance" then
            balance.owner=owner.name;balance.linked=true;return balance
        end
    end
    if parsed.provider then parsed.owner=record.name;return parsed end
end
