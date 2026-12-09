T={clock=100,epoch=1800000000,key="icecrown:tester",active=1,gs=6500,gls=6200,
    version=3,editor=true,metrics=true,fingerprint=1001,handlers={}}
function GetTime() return T.clock end
function time() return T.epoch end
function GetRealmName() return "Icecrown" end
function UnitName() return "Tester" end
function UnitClass() return "Mage","MAGE" end
function UnitGUID() return "Player-Tester" end
function UnitExists(unit) return unit=="player" or unit=="target" end
function UnitIsPlayer() return true end
function InCombatLockdown() return false end
function CanInspect() return true end
function GetGuildInfo() return "TestGuild" end
function GetInventoryItemLink(unit,slot) if slot~=4 then return "item:"..(10000+slot)..":0:0:0:0:0:0:0:80" end end
function GetItemInfo(link) return "Known",link,4,264,80,"Armor","Cloth",1,"INVTYPE_CHEST" end
function GetItemStats() return {ITEM_MOD_INTELLECT_SHORT=40,ITEM_MOD_SPELL_POWER_SHORT=80} end
T.guild={key="guild",realm="Icecrown",profiles={},persons={},links={},roster={},audit={}}
T.record={key=T.key,name="Tester",class="Mage",classFile="MAGE",status="member",publicNote="",officerNote=""}
T.guild.roster[T.key]=T.record
GRM335={Enabled=true,Modules={},State={guildKey="guild"},SchemaVersion=1,ProtocolVersion=2,AddonPrefix="GRM335V2"}
function GRM335.On(event,fn)
    T.handlers[event]=T.handlers[event] or {};table.insert(T.handlers[event],fn)
end
function GRM335.Emit(event,...)
    for _,fn in ipairs(T.handlers[event] or {}) do fn(...) end
end
GRM335.Store={
    GetGuild=function() return T.guild end,IsLiveGuild=function() return true end,
    GetSettings=function() return {profileCaptureEnabled=true,profileAutoUpdatePublicNote=false,autoSync=false} end,
    GuildWritesEnabled=function() return false end,IsSyncEnabled=function() return true end,
    NextRevision=function() T.revision=(T.revision or 0)+1;return {c=T.revision,n="node"} end,
    ObserveRevision=function() end,MergeSyncState=function() return true end,Invalidate=function() end,
}
GRM335.Roster={
    ResolveCharacterKey=function(value) if value=="Tester" or value==T.key then return T.key end end,
    GetRecord=function() return T.record end,CanViewOfficerNotes=function() return false end,
}
GRM335.Permissions={
    ready=true,guildKey="guild",ScopeWriter={F="EditProfile"},ScopeLabels={F="Profiles"},
    Can=function(_,name) return name=="Officer" or T.editor end,Member=function() return {online=true} end,
    CanRead=function() return true end,CanPublish=function() return true end,
    IsGM=function() return false end,Policy=function() return {revision=1} end,
    PolicyValid=function() return true end,IsPublic=function() return true end,
}
GRM335DB={nodeId="node"}
ElvUI[1].InspectData={}
local I=ElvUI[1].InspectData
function T.Snapshot()
    local equipment={}
    for slot=1,18 do if slot~=4 then equipment[slot]=GetInventoryItemLink("player",slot) end end
    T.snapshot={guid="Player-Tester",class="MAGE",equipment=equipment,activeGroup=T.active,
        points=T.active==1 and {71,0,0} or {0,71,0},stamp=T.epoch,gearComplete=true}
end
T.Snapshot()
function I:GetCharacter() return T.snapshot,T.state or "U" end
function I:TalentRank(record,tab) return record.points[tab] end
function I:Fingerprint() return tostring(T.fingerprint) end
function I:GetMetric(_,provider)
    if provider=="GearScore" then return {value=T.gs,version=1,signature="GearScoreLite-3x04",snapshot=tostring(T.fingerprint)} end
    if T.metrics then return {value=T.gls,version=T.version,profile=T.active==1 and "ARCANE" or "FIRE",
        snapshot=tostring(T.fingerprint),signature="metric",stamp=T.snapshot.stamp,partial=false} end
end
function I:Request() return true end
ElvUI[1].GearLens={
    characterFormulaVersion=3,
    CharacterScore=function() return I:GetMetric() end,
    LegacyOutfitScore=function() return T.gs,264 end,
}
