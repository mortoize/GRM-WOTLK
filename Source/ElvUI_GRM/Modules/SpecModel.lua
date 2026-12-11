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

-- Read-only canonical input/help catalog. Unknown Class does not invent an identity.
M.ClassOrder={"DEATHKNIGHT","DRUID","HUNTER","MAGE","PALADIN","PRIEST","ROGUE","SHAMAN","WARLOCK","WARRIOR"}
M.ClassNames={DEATHKNIGHT="Death Knight",DRUID="Druid",HUNTER="Hunter",MAGE="Mage",PALADIN="Paladin",PRIEST="Priest",ROGUE="Rogue",SHAMAN="Shaman",WARLOCK="Warlock",WARRIOR="Warrior"}
local fullNames={BDK="Blood",FDK="Frost",UDK="Unholy",Boomy="Balance",Feral="Feral Combat",Cat="Feral Cat",Bear="Feral Bear",Resto="Restoration",BM="Beast Mastery",MM="Marksmanship",SV="Survival",Arc="Arcane",Fire="Fire",Frost="Frost",Holy="Holy",Prot="Protection",Ret="Retribution",Disc="Discipline",SH="Shadow",Assa="Assassination",Combat="Combat",Sub="Subtlety",Ele="Elemental",Enha="Enhancement",Affli="Affliction",Demo="Demonology",Destro="Destruction",Arms="Arms",Fury="Fury"}
function M.ResolveClass(value)
    local key=string.upper(tostring(value or "")):gsub("[%s_%-]","")
    if key=="DK" then key="DEATHKNIGHT" end
    return M.Trees[key] and key or nil
end
function M.ParseInput(value,class)
    local text=U.Trim(value)
    if class then
        local key=M.ResolveClass(class)
        return key and lookup[key][string.lower(text)] or nil
    end
    local found,ambiguous
    for _,key in ipairs(M.ClassOrder) do
        local token=lookup[key][string.lower(text)]
        if token then if found and found~=token then ambiguous=true end;found=found or token end
    end
    -- Keep ambiguous tree words such as Frost for verification with the real Class.
    return found and (ambiguous and text or found) or nil
end
function M.Describe(class)
    local key=M.ResolveClass(class);local result={}
    if not key then return result end
    for _,token in ipairs(M.Choices(key)) do
        local names={};for _,value in ipairs(aliases[key][token] or {}) do names[#names+1]=value end
        result[#result+1]={value=token,name=fullNames[token] or token,aliases=names}
    end
    return result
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
local function nativeSelfSample(class,active,record)
    if type(record)~="table" or record.class~=class or record.activeGroup~=active
        or record.talentsComplete~=true or type(record.ranks)~="string" or #record.ranks>4096 then return end
    local witness=record.selfNativeBuild
    if type(witness)~="table" or witness.version~=1 or witness.class~=class or witness.activeGroup~=active
        or type(witness.ranks)~="table" or type(witness.signature)~="string" or #witness.signature>4096 then return end
    -- Check the entire positive encoding, not only fragments accepted by gmatch.
    local positive,encoded={{},{},{}},{}
    for tab,tier,column,rank in record.ranks:gmatch(";(%d+):(%d+):(%d+):(%d+);") do
        local text=tab..":"..tier..":"..column..":"..rank
        tab,tier,column,rank=tonumber(tab),tonumber(tier),tonumber(column),tonumber(rank)
        if tab<1 or tab>3 or tier<1 or tier>11 or column<1 or column>4 or rank<1 or rank>5 then return end
        if text~=tab..":"..tier..":"..column..":"..rank then return end
        local key=tier..":"..column
        if positive[tab][key] then return end
        positive[tab][key]=rank;encoded[#encoded+1]=text
    end
    if record.ranks~=";"..table.concat(encoded,";;")..";" then return end
    local counts,histograms,owned={},{},{{},{},{}}
    for tab=1,3 do
        if type(witness.ranks[tab])~="table" then return end
        local count,sum,histogram=0,0,{}
        for coordinate,rank in pairs(witness.ranks[tab]) do
            if type(coordinate)~="string" or type(rank)~="number" or rank~=math.floor(rank) or rank<0 or rank>5 then return end
            local tier,column=coordinate:match("^(%d+):(%d+)$")
            tier,column=tonumber(tier),tonumber(column)
            if not tier or tier<1 or tier>11 or column<1 or column>4 or coordinate~=tier..":"..column then return end
            if (positive[tab][coordinate] or 0)~=rank then return end
            owned[tab][coordinate]=rank;count=count+1;sum=sum+rank
            histogram[rank]=(histogram[rank] or 0)+1
        end
        for coordinate,rank in pairs(positive[tab]) do if owned[tab][coordinate]~=rank then return end end
        if count<1 or count>44 or type(record.points)~="table" or record.points[tab]~=sum then return end
        counts[tab],histograms[tab]=count,histogram
    end
    -- ABI1 attests ordinal-to-coordinate mapping. Check the native index sequence
    -- and each tree's rank multiset without assuming a coordinate sort order.
    local parts={};local tab,index=1,0
    for tree,talent,rank in witness.signature:gmatch("(%d+):(%d+):(%d+)") do
        local part=tree..":"..talent..":"..rank
        tree,talent,rank=tonumber(tree),tonumber(talent),tonumber(rank)
        if part~=tree..":"..talent..":"..rank then return end
        if index==counts[tab] then tab,index=tab+1,0 end
        if tree~=tab or talent~=index+1 or not histograms[tab] or not histograms[tab][rank]
            or histograms[tab][rank]<1 then return end
        histograms[tab][rank]=histograms[tab][rank]-1;index=index+1;parts[#parts+1]=part
    end
    if tab~=3 or index~=counts[3] or witness.signature~=table.concat(parts,";") then return end
    local shared=M.ReadSharedBuilds(record)
    local sample=shared and shared.samples[active]
    if not sample then return end
    sample.ranks=owned;sample.signature=witness.signature
    return sample
end

function M.ReadBuilds(class, inspect, selfRecord)
    local countOk,count=pcall(GetNumTalentGroups,inspect==true)
    local activeOk,active=pcall(GetActiveTalentGroup,inspect==true)
    count,active=tonumber(count),tonumber(active)
    local valid=countOk and activeOk and count and active and count>=1 and count<=2
        and count==math.floor(count) and active>=1 and active<=count and active==math.floor(active)
    count=U.Clamp(math.floor(tonumber(count) or 1),1,2)
    active=U.Clamp(math.floor(tonumber(active) or 1),1,count)
    local builds={count=count,active=active,groups={},samples={},complete=valid==true}
    local prepared=valid and not inspect and nativeSelfSample(class,active,selfRecord)
    for group=1,count do
        local sample=group==active and prepared or M.ReadGroup(class,inspect,group)
        builds.groups[group]=sample.index
        builds.samples[group]=sample
        builds.complete=builds.complete and sample.complete
    end
    builds.complete=builds.complete and builds.samples[active].complete
    return builds,prepared~=nil and prepared~=false
end

-- <summary>Consume the observed active build, never another unit's global inspect talents.
-- InspectData stores only this build; inactive profile tuples remain untouched.</summary>
function M.ReadSharedBuilds(record, profile)
    if type(record)~="table" or not M.Trees[record.class] or not record.talentsComplete then return end
    local active=record.activeGroup
    if active~=1 and active~=2 then return end
    local sample={points={},ranks={{},{},{}},signature="shared1:"..tostring(record.ranks or ""),
        complete=true,index=0,spec="",confidence="unknown"}
    local sums={0,0,0};local best,most,tie=0,-1,false
    for tab,tier,column,rank in tostring(record.ranks or ""):gmatch("(%d+):(%d+):(%d+):(%d+)") do
        tab,tier,column,rank=tonumber(tab),tonumber(tier),tonumber(column),tonumber(rank)
        if tab<1 or tab>3 or tier<1 or tier>11 or column<1 or column>4 or rank<1 or rank>5 then return end
        local key=tier..":"..column
        if sample.ranks[tab][key] then return end
        sample.ranks[tab][key]=rank;sums[tab]=sums[tab]+rank
    end
    for tab=1,3 do
        local points=tonumber(record.points and record.points[tab])
        if not points or points<0 or points~=sums[tab] then return end
        sample.points[tab]=points
        if points>most then best,most,tie=tab,points,false elseif points==most then tie=true end
    end
    if most>0 and not tie then
        sample.index=best;sample.spec=M.Trees[record.class][best]
        sample.confidence=most>=31 and "high" or "low"
        if record.class=="DRUID" and best==2 then
            local r=sample.ranks[2];local protector,natural,predatory=r["8:1"] or 0,r["6:1"] or 0,r["8:3"] or 0
            if protector>=2 and natural>=2 and predatory==0 then sample.spec="Bear"
            elseif predatory>=2 and protector==0 then sample.spec="Cat"
            else sample.spec="Feral";sample.confidence="low" end
        end
    end
    local count=math.max(active,math.min(2,tonumber(profile and profile.talentGroupCount) or active))
    local builds={count=count,active=active,groups={},samples={},complete=true,shared=true}
    for group=1,count do builds.samples[group]={signature="",confidence="unknown",complete=false} end
    builds.samples[active]=sample;builds.groups[active]=sample.index
    return builds
end
