-- Original 3.3.5a locale and EC adapter. No collector locale mutation.
local ADDON,NS=...
local L=_G["ElvUI_GRM_DocumentationLocale"]
local A=GRM335
if not A then return end
L.legacySelection=function()return ElvUI_GRMLanguage end
L.rootKey="grm";L.helpKey="help"
L.standalone=false
L.title="|cff76b8e7Mortoize's|r |cffd7b56dGuildRosterManager|r"
A.DocumentationLocale=L
local function text(en,hu,language)return L:Text(en,hu,language)end
local function branch()return L:Language()=="huHU"and"hu"or"en"end
local function open(first,second)return L:OpenHelp(first==A and second or first)end
A.Translate=text
A.GetLanguage=branch
A.SetLanguage=function(v)return L:SetSelection(v)end
A.HelpPages=function(language)return L:Pages(language)end
A.BuildHelpOptions=function()return L:HelpOptions()end
A.OpenHelp=open
local prior=A.LocalizeText
A.LocalizeText=function(value,...)return L:Source(prior and prior(value,...)or value)end
local function wrap(object,name)
 local old=object and object[name]
 if type(old)~="function"then return end
 object[name]=function(...)
  local function pack(...)return{n=select("#",...),...}end
  local result=pack(old(...));L:InstallOptions();return unpack(result,1,result.n)
 end
end
for _,name in ipairs({"InstallOptions","BuildOptions","InsertOptions","RebuildOptions","RegisterOptions"})do wrap(A,name)end
L:Start()
