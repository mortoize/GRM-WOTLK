local function __m(value) local L=_G["ElvUI_GRM_DocumentationLocale"];return L and L:Source(value)or value end
local E = ElvUI and ElvUI[1]
if not E or E.MortoizeHelp then return end
local S = GRM335 and GRM335.Style

local frame, owner, selected
local rows = {}
local function font(parent, template, point, x, y)
    local label = parent:CreateFontString(nil, "OVERLAY", template)
    label:SetPoint(point, parent, point, x, y)
    if S then S:Font(label) end
    return label
end

local function button(parent, label, width, x, y, onClick)
    local control = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    control:SetSize(width, 23)
    control:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    control:SetText(label)
    if S then S:Control(control) end
    control:SetScript("OnClick", onClick)
    return control
end

local function render()
    if not owner then return end
    local pages = owner.HelpPages()
    local query = frame.search:GetText():lower()
    local visible = 0
    local first, active
    for _, page in ipairs(pages) do
        if query == "" or page.title:lower():find(query, 1, true) or page.text:lower():find(query, 1, true) then
            visible = visible+1
            local row = rows[visible]
            if not row then
                row = button(frame, "", 192, 14, -105-(visible-1)*26, function(self)
                    selected = self.page.id
                    render()
                end)
                rows[visible] = row
            end
            row.page = page
            row:SetText(page.title)
            if S then S:Select(row,page.id==selected) end
            row:Show()
            first = first or page
            if page.id == selected then active = page end
        end
    end
    for index = visible+1,#rows do rows[index].page=nil; rows[index]:Hide() end
    active = active or first
    selected = active and active.id
    frame.title:SetText(owner.HelpTitle .. "  |  " .. owner.Translate("Help","Súgó"))
    frame.searchLabel:SetText(owner.Translate("Search topics","Témák keresése"))
    frame.section:SetText(active and active.title or "")
    frame.text:SetText(active and active.text or owner.Translate("No matching topic.","Nincs megfelelő témakör."))
    frame.body:SetHeight(math.max(1, frame.text:GetStringHeight()+18))
    if frame.scroll.UpdateScrollChildRect then frame.scroll:UpdateScrollChildRect() end
    frame.scroll:SetVerticalScroll(0)
end

local function build()
    frame = CreateFrame("Frame", "MortoizeElvUIHelpFrame", UIParent)
    frame:Hide()
    frame:SetSize(850, 540)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart",frame.StartMoving)
    frame:SetScript("OnDragStop",frame.StopMovingOrSizing)
    if frame.SetTemplate then
        frame:SetTemplate("Transparent")
    else
        frame:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
        frame:SetBackdropColor(.05,.06,.08,.98)
        frame:SetBackdropBorderColor(.24,.34,.46,1)
    end
    UISpecialFrames = UISpecialFrames or {}
    table.insert(UISpecialFrames, "MortoizeElvUIHelpFrame")
    frame.title = font(frame,"GameFontNormalLarge","TOPLEFT",14,-15)
    frame.section = font(frame,"GameFontNormal","TOPLEFT",224,-68)
    frame.searchLabel = font(frame,"GameFontHighlightSmall","TOPLEFT",14,-55)
    local close = CreateFrame("Button",nil,frame,"UIPanelCloseButton")
    close:SetPoint("TOPRIGHT",frame,"TOPRIGHT",-4,-4)
    close:SetScript("OnClick",function() frame:Hide() end)
    button(frame,__m("English"),80,626,-12,function() owner.SetLanguage("en");render() end)
    button(frame,__m("Magyar"),80,710,-12,function() owner.SetLanguage("hu");render() end)
    local search = CreateFrame("EditBox",nil,frame,"InputBoxTemplate")
    search:SetSize(184,22)
    search:SetPoint("TOPLEFT",frame,"TOPLEFT",18,-73)
    search:SetAutoFocus(false)
    search:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    search:SetScript("OnTextChanged",render)
    frame.search=search
    if S then S:Control(search) end
    local scroll = CreateFrame("ScrollFrame","MortoizeElvUIHelpScroll",frame,"UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT",frame,"TOPLEFT",224,-95)
    scroll:SetPoint("BOTTOMRIGHT",frame,"BOTTOMRIGHT",-34,18)
    local body=CreateFrame("Frame",nil,scroll)
    body:SetWidth(592)
    body:SetHeight(1)
    scroll:SetScrollChild(body)
    local text=font(body,"GameFontHighlight","TOPLEFT",0,-2)
    text:SetWidth(588)
    text:SetJustifyH("LEFT")
    text:SetJustifyV("TOP")
    text:SetWordWrap(true)
    frame.scroll,frame.body,frame.text=scroll,body,text
    if S then S:Font(frame.title,15,"blue");S:Font(frame.section,nil,"gold");S:Close(close);S:Tree(frame) end
    frame:SetScript("OnHide",function()
        search:ClearFocus()
        frame.text:SetText("")
        for _,row in ipairs(rows) do row.page=nil;row:Hide() end
        owner=nil
    end)
end

function E.MortoizeHelp(addon, topic)
    if not frame then build() end
    owner, selected = addon, topic
    frame.search:SetText("")
    render()
    frame:Show()
end
