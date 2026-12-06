local A = GRM335
if not A or not A.Enabled then return end
local E = ElvUI[1]

function A.GetLanguage()
    local language = ElvUI_GRMLanguage
    if language == "hu" or language == "en" then return language end
    return "en"
end

function A.Translate(english, hungarian)
    if A.GetLanguage() == "hu" then return hungarian end
    return english
end

A.HelpTitle = "Mortoize's GuildRosterManager"

function A.SetLanguage(value)
    if value ~= "en" and value ~= "hu" then return end
    ElvUI_GRMLanguage = value
    local registry=E.Libs and E.Libs.AceConfigRegistry
    if registry then registry:NotifyChange("ElvUI") end
end

function A.OpenHelp(topic)
    E.MortoizeHelp(A, topic)
end

function A.BuildHelpOptions()
    return {type="execute", order=90, width="double",
        name=function() return A.Translate("Open Help","Súgó megnyitása") end,
        func=function() A.OpenHelp() end}
end

SlashCmdList = SlashCmdList or {}
SLASH_ELVUI_GRMHELP1 = "/grmhelp"
SlashCmdList.ELVUI_GRMHELP = function() A.OpenHelp() end

local english = {
    ["Roster megnyitása"] = "Open roster",
    ["Általános"] = "General",
    ["Guildszinkron"] = "Guild sync",
    ["Automatikus szinkron"] = "Automatic synchronization",
    ["Keresés Officer Note-ban"] = "Search Officer Notes",
    ["Automatikus összekötés Guild Note alapján"] = "Automatically link from Guild Notes",
    ["Minimap gomb"] = "Minimap button",
    ["Szinkronizálás most"] = "Sync now",
    ["Hibakeresési üzenetek"] = "Debug messages",
    ["Armory URL-sablon"] = "Armory URL template",
    ["Alap Armory URL visszaállítása"] = "Reset Armory URL",
    ["Guildbeállítások"] = "Guild setup",
    ["Main -> Alt rangok"] = "Main -> Alt ranks",
    ["Note-kezelés"] = "Note management",
    ["Guildmódosítások engedélyezése"] = "Enable guild changes",
    ["Officer Note-kapcsolatok automatikus megosztása"] = "Automatically share Officer Note links",
    ["Automatikus Guild Note"] = "Automatic Guild Notes",
    ["Automatikus Alt Officer Note"] = "Automatic Alt Officer Notes",
    ["Nem kezelt note-ok felülírása"] = "Overwrite unmanaged notes",
    ["Note-mentések"] = "Note backups",
    ["Note-pillanatkép készítése"] = "Create note snapshot",
    ["Generált note-ok áttekintése"] = "Review generated notes",
    ["Érvényes note-kapcsolatok alkalmazása"] = "Apply valid note links",
    ["Karbantartás"] = "Maintenance",
    ["Guildlista frissítése"] = "Refresh guild roster",
    ["Ütközésnapló ürítése"] = "Clear conflict log",
    ["Rosterablak helyzetének visszaállítása"] = "Reset roster window position",
    ["Guildbeállítások szerkesztése"] = "Edit guild settings",
    ["Olvasói hozzáférés"] = "Read-only access",
    ["Védett adatok olvasása ettől a rangtól"] = "Protected data access from rank",
    ["Inaktivitási küszöb (hónap)"] = "Inactivity threshold (months)",
    ["Külső whisper kérelmek"] = "External whisper requests",
    ["Automatikus alt-rangigazítás ezen a karakteren"] = "Automatic alt rank alignment on this character",
    ["Rangok egyeztetése"] = "Reconcile ranks",
    ["Nem lehet main"] = "Ineligible as main",
    ["GRM profilok rögzítése"] = "GRM profile capture",
    ["Profilok rögzítése"] = "Capture profiles",
    ["Célpont profiljának rögzítése"] = "Capture target profile",
    ["Egér alatti karakter profiljának rögzítése"] = "Capture mouseover profile",
}

function A.L(text)
    return A.Translate(english[text] or text, text)
end

function A.LocalizeOptions(node)
    for _, key in ipairs({"name","desc"}) do
        local label = node[key]
        if type(label) == "string" and english[label] then
            node[key] = function() return A.L(label) end
        end
    end
    if node.args then
        for _, child in pairs(node.args) do A.LocalizeOptions(child) end
    end
end
