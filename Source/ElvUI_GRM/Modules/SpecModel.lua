-- <summary>Class-scoped spec identifiers, Warmane aliases and original 3.3.5 talent observations.</summary>
if not GRM335 or not GRM335.Enabled then return end
local U = GRM335.Util
local M = {}
GRM335.SpecModel = M
GRM335.Modules.SpecModel = true
M.Trees = {
    DEATHKNIGHT={"BDK","FDK","UDK"}, DRUID={"Boomy","Feral","Resto"},
    HUNTER={"BM","MM","SV"}, MAGE={"Arc","Fire","Frost"},
    PALADIN={"Holy","Prot","Ret"}, PRIEST={"Disc","Holy","SH"},
    ROGUE={"Assa","Combat","Sub"}, SHAMAN={"Ele","Enha","Resto"},
    WARLOCK={"Affli","Demo","Destro"}, WARRIOR={"Arms","Fury","Prot"},
}
local aliases = {
    DEATHKNIGHT={BDK={"blood"},FDK={"frost"},UDK={"unholy","uh"}},
    DRUID={Boomy={"balance","boom","boomkin","moonkin"},Cat={"kitty","feral-cat","feral cat"},
        Bear={"feral-bear","feral bear","feral tank"},Feral={"feral combat"},Resto={"restoration"}},
    HUNTER={BM={"beast mastery","beastmastery"},MM={"marksmanship"},SV={"surv","survival"}},
    MAGE={Arc={"arcane"},Fire={},Frost={}}, PALADIN={Holy={},Prot={"protection"},Ret={"retri","retribution"}},
    PRIEST={Disc={"discipline","disco"},Holy={},SH={"shadow","sp","spriest"}},
    ROGUE={Assa={"assassination"},Combat={},Sub={"subtlety"}},
    SHAMAN={Ele={"elemental","elem","es"},Enha={"enhancement","enh","ench","enhance"},
        Resto={"restoration","rsham","restosham"}},
    WARLOCK={Affli={"affliction"},Demo={"demonology"},Destro={"destruction"}},
    WARRIOR={Arms={},Fury={},Prot={"protection"}},
}
local lookup = {}
for class, specs in pairs(aliases) do
    lookup[class] = {}
    for token, values in pairs(specs) do
        lookup[class][string.lower(token)] = token
        for _, value in ipairs(values) do lookup[class][value] = token end
    end
end

-- <summary>Resolve only aliases that are valid for the supplied character class.</summary>
function M.Normalize(class, value)
    local text = U.Trim(value)
    local classLookup = lookup[string.upper(tostring(class or ""))]
    if classLookup then return classLookup[string.lower(text)] or text end
    return text
end

-- <summary>Keep comparison identifiers independent from visible abbreviations.</summary>
function M.Id(class, value)
    class=string.upper(tostring(class or ""))
    local token = M.Normalize(class, value)
    if not (lookup[class] and lookup[class][string.lower(token)]) then return nil end
    local ids={BDK="blood",FDK="frost",UDK="unholy",Boomy="balance",SH="shadow",Enha="enhancement",SV="survival"}
    return string.lower(class or "") .. ":" .. (ids[token] or string.lower(token))
end

-- <summary>Return selectable specs; feral role choices do not change talent-tree numbering.</summary>
function M.Choices(class)
    class=string.upper(tostring(class or ""))
    local result = U.DeepCopy(M.Trees[class] or {})
    if class == "DRUID" then result[#result+1]="Cat"; result[#result+1]="Bear" end
    return result
end

-- <summary>Read every rank and verify it against the native tree point totals.</summary>
function M.ReadGroup(class, inspect, group)
    local sample={points={},ranks={},signature="",complete=true,index=0,spec="",confidence="unknown"}
    local signature, best, bestPoints, tie = {}, 0, -1, false
    for tab=1,3 do
        local ok,_,_,points=pcall(GetTalentTabInfo,tab,inspect==true,false,group)
        points=ok and tonumber(points) or nil
        if not points or points<0 then sample.complete=false; points=0 end
        sample.points[tab]=points
        if points>bestPoints then best,bestPoints,tie=tab,points,false elseif points==bestPoints then tie=true end
        local ranks, sum = {}, 0
        local countOk,count=false,0
        if type(GetNumTalents)=="function" then countOk,count=pcall(GetNumTalents,tab,inspect==true,false) end
        count=tonumber(count) or 0
        if not countOk or count<1 or type(GetTalentInfo)~="function" then sample.complete=false end
        for talent=1,count do
            local success,name,_,tier,column,rank=pcall(GetTalentInfo,tab,talent,inspect==true,false,group)
            rank=tonumber(rank)
            if not success or not name or not rank or not tier or not column then sample.complete=false
            else
                ranks[tostring(tier)..":"..tostring(column)]=rank
                sum=sum+rank
                signature[#signature+1]=tab..":"..talent..":"..rank
            end
        end
        if sum~=points then sample.complete=false end
        sample.ranks[tab]=ranks
    end
    sample.signature=table.concat(signature,";")
    if bestPoints<=0 or tie or not M.Trees[class] then return sample end
    sample.index=best
    sample.spec=M.Trees[class][best]
    sample.confidence=sample.complete and bestPoints>=31 and "high" or "low"
    if class=="DRUID" and best==2 then
        local r=sample.ranks[2]
        local protector,natural,predatory=r["8:1"] or 0,r["6:1"] or 0,r["8:3"] or 0
        if sample.complete and protector>=2 and natural>=2 and predatory==0 then sample.spec="Bear"
        elseif sample.complete and predatory>=2 and protector==0 then sample.spec="Cat"
        else sample.spec="Feral"; sample.confidence="low" end
    end
    return sample
end

-- <summary>Read neutral build slots without assigning the active build to slot one.</summary>
function M.ReadBuilds(class, inspect)
    local countOk,count=pcall(GetNumTalentGroups,inspect==true)
    local activeOk,active=pcall(GetActiveTalentGroup,inspect==true)
    count,active=tonumber(count),tonumber(active)
    local valid=countOk and activeOk and count and active and count>=1 and count<=2
        and count==math.floor(count) and active>=1 and active<=count and active==math.floor(active)
    count=U.Clamp(math.floor(tonumber(count) or 1),1,2)
    active=U.Clamp(math.floor(tonumber(active) or 1),1,count)
    local builds={count=count,active=active,groups={},samples={},complete=valid==true}
    for group=1,count do
        local sample=M.ReadGroup(class,inspect,group)
        builds.groups[group]=sample.index
        builds.samples[group]=sample
        builds.complete=builds.complete and sample.complete
    end
    builds.complete=builds.complete and builds.samples[active].complete
    return builds
end
