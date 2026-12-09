-- <summary>Compare complete note content without treating dual-talent order as data.</summary>
if not GRM335 or not GRM335.Enabled then return end
local U,P,M=GRM335.Util,GRM335.Profile,GRM335.SpecModel
local N={}
GRM335.NoteSemantics=N
GRM335.Modules.NoteSemantics=true

-- <summary>Parse one or two slash-separated components without dropping duplicate builds.</summary>
local function split(text)
    local values={}
    for value in string.gmatch(text,"[^/]+") do values[#values+1]=U.Trim(value) end
    if #values<1 or #values>2 or text:match("^%s*/") or text:match("/%s*$") or text:find("/%s*/") then return nil end
    return values
end

-- <summary>Parse only supported, fully consumed note syntax; unrelated text never compares equal.</summary>
function N.Parse(note,class)
    local text=U.Trim(note):gsub("(%d),(%d)","%1.%2")
    if text=="" then return {builds={},professions={}} end
    local professions={}
    local body=text:match("%(([^()]*)%)%s*$")
    if body then
        local allowed={}
        for _,choice in ipairs(P.GetProfessionChoices()) do
            if choice.value~="" then
                allowed[choice.value:lower()]=choice.value
                allowed[P.GetProfessionAbbreviation(choice.value):lower()]=choice.value
            end
        end
        for token in body:gmatch("[^,]+") do
            local value=allowed[U.Trim(token):lower()]
            if not value then return nil end
            professions[#professions+1]=value
        end
        if #professions<1 or #professions>2 or body:match(",%s*$") or body:find(",%s*,") then return nil end
        text=U.Trim(text:gsub("[, ]*%([^()]*%)%s*$",""))
    end
    if text:find("[()]") then return nil end
    local specs,scores,builds={},{},{}
    if text~="" then
        -- Canonical form: Ret/Holy, 6.2k/4.3k (Eng, JC).
        local components={}
        for component in text:gmatch("[^,]+") do components[#components+1]=U.Trim(component) end
        if #components>2 or text:match(",%s*$") or text:find(",%s*,") then return nil end
        local inline=split(text)
        local inlineBuilds={}
        if #components==1 and inline then
            for _,component in ipairs(inline) do
                local spec,score=component:match("^(.-)%s+(%d+%.?%d*[kK]?)%s*$")
                local id=spec and M.Id(class,spec)
                local gs=score and P.ParseGearScoreInput(score)
                if not id or not gs or gs<=0 then inlineBuilds={};break end
                inlineBuilds[#inlineBuilds+1]=id..":"..P.FormatGearScore(gs)
            end
        end
        if #inlineBuilds>0 then builds=inlineBuilds
        else
            for _,component in ipairs(components) do
                local pair=split(component)
                if not pair then return nil end
                local isScore=pair[1]:match("^%d")~=nil
                local target=isScore and scores or specs
                if #target>0 then return nil end
                for _,value in ipairs(pair) do
                    if isScore then
                        value=value:gsub("%s+[Gg][Ss]$","")
                        if not value:match("^%d+%.?%d*[kK]?$") then return nil end
                        local gs=P.ParseGearScoreInput(value)
                        if not gs or gs<=0 then return nil end
                        target[#target+1]=P.FormatGearScore(gs)
                    else
                        local id=M.Id(class,value)
                        if not id then return nil end
                        target[#target+1]=id
                    end
                end
            end
            -- A mismatched partial pair has no unambiguous spec/score association.
            if #specs>0 and #scores>0 and #specs~=#scores then return nil end
            for index=1,math.max(#specs,#scores) do builds[#builds+1]=(specs[index] or "?")..":"..(scores[index] or "?") end
        end
    end
    table.sort(builds);table.sort(professions)
    return {builds=builds,professions=professions}
end

-- Ownership accepts supported partial/legacy profile text without inventing
-- a spec-to-score association. Semantic equality remains the stricter parser.
function N.IsProfileText(note,class)
    if N.Parse(note,class)then return true end
    local text=U.Trim(note):gsub("(%d),(%d)","%1.%2")
    if text==""or text:find("[^%w%.,/%s%(%)%+&]")or text:gsub("%b()",""):find("[()]")then return false end
    local specs,scores,professions,tokens,labels=0,0,0,0,0
    for token in text:gmatch("[%w%.]+")do
        tokens=tokens+1
        if M.Id(class,token)then specs=specs+1
        elseif token:match("^%d+%.?%d*[kK]?$")then
            local score=P.ParseGearScoreInput(token)
            if not score and tonumber(token)and tonumber(token)>=1 and tonumber(token)<10 then score=tonumber(token)*1000 end
            if not score or score<1000 or score>9999 then return false end
            scores=scores+1
        elseif token:lower()=="gs"then
            labels=labels+1
        else
            local first=P.ParseProfessionsFromNote("("..token..")",class)
            if first==""then return false end
            professions=professions+1
        end
    end
    return tokens>0 and specs<=2 and scores<=2 and professions<=2 and labels<=2 and(labels==0 or scores>0)and(specs+scores+professions)>0
end

-- <summary>Compare unordered build tuples and professions at published GearScore precision.</summary>
function N.Equal(left,right,class)
    if tostring(left or "")==tostring(right or "") then return true end
    local a,b=N.Parse(left,class),N.Parse(right,class)
    return a~=nil and b~=nil and GRM335.Json.Encode(a)==GRM335.Json.Encode(b)
end

-- <summary>Recover a score by spec identity, never by the position of a reordered build.</summary>
function N.ScoreForSpec(note,class,spec)
    local parsed=N.Parse(note,class)
    local id=M.Id(class,spec)
    if not parsed or not id then return 0 end
    local result
    for _,tuple in ipairs(parsed.builds) do
        if tuple:sub(1,#id+1)==id..":" or (#parsed.builds==1 and tuple:sub(1,2)=="?:") then
            local score=P.ParseGearScoreInput(tuple:match(":([^:]+)$"))
            if not score or score<=0 or (result and result~=score) then return 0 end
            result=score
        end
    end
    return result or 0
end
