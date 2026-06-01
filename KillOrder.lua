local ADDON_NAME = ...

local Koa = CreateFrame("Frame")

local LOCALE = GetLocale and GetLocale() or "enUS"
local L = {
    ADDON_NAME = "Kill Order",
    TITLE = "Kill Order",
    DESCRIPTION = "Configure the kill order, CCs, and use the /ko macro to announce.",
    ANNOUNCE_NOW = "Test/Announce now",
    CREATE_MACRO = "Create macro",
    USE_RAID_WARNING = "Use Raid Warning in raids",
    USE_RAID_WARNING_TOOLTIP = "When enabled, announcements in a raid use /rw instead of raid chat.",
    KILL_ORDER = "Kill Order",
    KILL_ORDER_HEADER = "--- Kill Order ---",
    KILL_ORDER_HELP = "Each position must use a different raid marker.",
    CCS = "CCs",
    CCS_HEADER = "--- CCs ---",
    CCS_HELP = "The same CC type can use more than one raid marker.",
    NONE = "None",
    REMOVE = "Remove",
    ADD_CC = "Add CC",
    NO_KILL_MARKS = "No raid markers set.",
    NO_CCS = "No CCs set.",
    LEAVE_COMBAT = "Leave combat to create or update the macro.",
    MACRO_UPDATED = "Macro updated:",
    MACRO_CREATED = "Macro created:",
    MACRO_FULL = "There is no room to create a global macro. Create a macro manually with: /ko",
    COMMANDS = "commands: /ko, /ko macro, /ko config",
    LOADED = "loaded. Use /ko config or /ko.",
    MARK_SKULL = "Skull",
    MARK_CROSS = "Cross",
    MARK_STAR = "Star",
    MARK_CIRCLE = "Circle",
    MARK_DIAMOND = "Diamond",
    MARK_TRIANGLE = "Triangle",
    MARK_MOON = "Moon",
    MARK_SQUARE = "Square",
    CC_SHEEP = "Sheep",
    CC_TRAP = "Trap",
    CC_SAP = "Sap",
    CC_BANISH = "Banish",
    CC_FEAR = "Fear",
    CC_SHACKLE = "Shackle",
    CC_HIBERNATE = "Hibernate",
    CC_ROOT = "Root",
    CC_MIND_CONTROL = "Mind Control",
}

if LOCALE == "ptBR" then
    L = {
        ADDON_NAME = "Kill Order",
        TITLE = "Kill Order",
        DESCRIPTION = "Configure a ordem de kill, os CCs e use a macro /ko para anunciar.",
        ANNOUNCE_NOW = "Testar/Anunciar agora",
        CREATE_MACRO = "Criar macro",
        USE_RAID_WARNING = "Usar Aviso de Raid em raids",
        USE_RAID_WARNING_TOOLTIP = "Quando ativo, anuncios em raid usam /rw em vez do chat da raid.",
        KILL_ORDER = "Ordem de Kill",
        KILL_ORDER_HEADER = "--- Ordem de Kill ---",
        KILL_ORDER_HELP = "Cada posicao deve usar uma marca diferente.",
        CCS = "CCs",
        CCS_HEADER = "--- CCs ---",
        CCS_HELP = "O mesmo tipo de CC pode aparecer em varias marcas.",
        NONE = "Nenhum",
        REMOVE = "Remover",
        ADD_CC = "Adicionar CC",
        NO_KILL_MARKS = "Nenhuma marca definida.",
        NO_CCS = "Nenhum CC definido.",
        LEAVE_COMBAT = "Saia de combate para criar ou atualizar a macro.",
        MACRO_UPDATED = "Macro atualizada:",
        MACRO_CREATED = "Macro criada:",
        MACRO_FULL = "Nao ha espaco para criar uma macro geral. Crie manualmente uma macro com: /ko",
        COMMANDS = "comandos: /ko, /ko macro, /ko config",
        LOADED = "carregado. Use /ko config ou /ko.",
        MARK_SKULL = "Caveira",
        MARK_CROSS = "X",
        MARK_STAR = "Estrela",
        MARK_CIRCLE = "Circulo",
        MARK_DIAMOND = "Diamante",
        MARK_TRIANGLE = "Triangulo",
        MARK_MOON = "Lua",
        MARK_SQUARE = "Quadrado",
        CC_SHEEP = "Polimorfia",
        CC_TRAP = "Armadilha",
        CC_SAP = "Sap",
        CC_BANISH = "Banimento",
        CC_FEAR = "Medo",
        CC_SHACKLE = "Aprisionar",
        CC_HIBERNATE = "Hibernar",
        CC_ROOT = "Enraizar",
        CC_MIND_CONTROL = "Controle Mental",
    }
end

Koa.name = L.ADDON_NAME

local RAID_MARKS = {
    { id = 8, token = "{skull}", label = L.MARK_SKULL, icon = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8" },
    { id = 7, token = "{cross}", label = L.MARK_CROSS, icon = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_7" },
    { id = 1, token = "{star}", label = L.MARK_STAR, icon = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1" },
    { id = 2, token = "{circle}", label = L.MARK_CIRCLE, icon = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_2" },
    { id = 3, token = "{diamond}", label = L.MARK_DIAMOND, icon = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_3" },
    { id = 4, token = "{triangle}", label = L.MARK_TRIANGLE, icon = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_4" },
    { id = 5, token = "{moon}", label = L.MARK_MOON, icon = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_5" },
    { id = 6, token = "{square}", label = L.MARK_SQUARE, icon = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_6" },
}

local CC_TYPES = {
    "Sheep",
    "Trap",
    "Sap",
    "Banish",
    "Fear",
    "Shackle",
    "Hibernate",
    "Root",
    "Mind Control",
}

local CC_LABELS = {
    Sheep = L.CC_SHEEP,
    Trap = L.CC_TRAP,
    Sap = L.CC_SAP,
    Banish = L.CC_BANISH,
    Fear = L.CC_FEAR,
    Shackle = L.CC_SHACKLE,
    Hibernate = L.CC_HIBERNATE,
    Root = L.CC_ROOT,
    ["Mind Control"] = L.CC_MIND_CONTROL,
}

local DEFAULT_DB = {
    useRaidWarning = false,
    killOrder = { 8, 7 },
    ccs = {
        { type = "Sheep", mark = 5 },
        { type = "Trap", mark = 6 },
    },
}

local markById = {}
for _, mark in ipairs(RAID_MARKS) do
    markById[mark.id] = mark
end

local function CopyDefaults(source)
    local copy = {}
    for key, value in pairs(source) do
        if type(value) == "table" then
            copy[key] = CopyDefaults(value)
        else
            copy[key] = value
        end
    end
    return copy
end

local function EnsureDb()
    if type(KillingOrderDB) ~= "table" and type(KillingOrderAnnouncerDB) == "table" then
        KillingOrderDB = KillingOrderAnnouncerDB
    end

    if type(KillingOrderDB) ~= "table" then
        KillingOrderDB = CopyDefaults(DEFAULT_DB)
    end

    local db = KillingOrderDB
    if type(db.killOrder) ~= "table" then
        db.killOrder = CopyDefaults(DEFAULT_DB.killOrder)
    end
    if type(db.ccs) ~= "table" then
        db.ccs = CopyDefaults(DEFAULT_DB.ccs)
    end
    if db.useRaidWarning == nil then
        db.useRaidWarning = DEFAULT_DB.useRaidWarning
    end
    return db
end

local function GetMarkToken(markId)
    local mark = markById[tonumber(markId)]
    return mark and mark.token or nil
end

local function CanUseRaidWarning()
    if IsRaidLeader and IsRaidLeader() then
        return true
    end
    if IsRaidOfficer and IsRaidOfficer() then
        return true
    end

    local raidIndex = UnitInRaid and UnitInRaid("player")
    if raidIndex and GetRaidRosterInfo then
        local _, rank, _, _, _, _, _, _, _, role, isML = GetRaidRosterInfo(raidIndex)
        if rank and rank > 0 then
            return true
        end
        if role == "MAINTANK" or role == "MAINASSIST" then
            return true
        end
        if isML then
            return true
        end
    end

    return false
end

local function GetGroupChannel()
    local db = EnsureDb()
    if IsInRaid and IsInRaid() then
        if db.useRaidWarning and CanUseRaidWarning() then
            return "RAID_WARNING"
        end
        return "RAID"
    end
    if IsInGroup and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then
        return "INSTANCE_CHAT"
    end
    if GetNumSubgroupMembers and GetNumSubgroupMembers() > 0 then
        return "PARTY"
    end
    if GetNumPartyMembers and GetNumPartyMembers() > 0 then
        return "PARTY"
    end
    return nil
end

local function AddLine(lines, line)
    table.insert(lines, line)
end

local function BuildAnnouncement()
    local db = EnsureDb()
    local lines = {}

    AddLine(lines, L.KILL_ORDER_HEADER)
    local killCount = 0
    local seenKillMarks = {}

    for orderIndex = 1, 8 do
        local markId = db.killOrder[orderIndex]
        local token = GetMarkToken(markId)
        if token and not seenKillMarks[markId] then
            killCount = killCount + 1
            seenKillMarks[markId] = true
            AddLine(lines, killCount .. ") " .. token)
        end
    end

    if killCount == 0 then
        AddLine(lines, L.NO_KILL_MARKS)
    end

    local ccCounts = {}
    local ccRows = {}
    for _, cc in ipairs(db.ccs) do
        local token = cc and GetMarkToken(cc.mark)
        local ccType = cc and cc.type
        if token and ccType and ccType ~= "" then
            ccCounts[ccType] = (ccCounts[ccType] or 0) + 1
            table.insert(ccRows, { type = ccType, token = token, index = ccCounts[ccType] })
        end
    end

    if #ccRows > 0 then
        AddLine(lines, "")
        AddLine(lines, L.CCS_HEADER)
        for _, row in ipairs(ccRows) do
            local totalForType = ccCounts[row.type] or 0
            local ccLabel = CC_LABELS[row.type] or row.type
            local label = totalForType > 1 and (ccLabel .. " " .. row.index) or ccLabel
            AddLine(lines, label .. ": " .. row.token)
        end
    end

    return lines
end

local function GetMarkTexture(markId)
    local mark = markById[tonumber(markId)]
    if not mark then
        return nil
    end

    return "|T" .. mark.icon .. ":0|t"
end

local function RenderLocalRaidIcons(line)
    for _, mark in ipairs(RAID_MARKS) do
        line = line:gsub(mark.token, GetMarkTexture(mark.id))
    end
    return line
end

local function PrintLocalPreview(lines)
    local chatFrame = DEFAULT_CHAT_FRAME
    for _, line in ipairs(lines) do
        if line ~= "" then
            local renderedLine = RenderLocalRaidIcons(line)
            if chatFrame and chatFrame.AddMessage then
                chatFrame:AddMessage("|cff33ff99KO:|r " .. renderedLine)
            else
                print("|cff33ff99KO:|r " .. renderedLine)
            end
        end
    end
end

function Koa:Announce()
    local lines = BuildAnnouncement()
    local channel = GetGroupChannel()

    if not channel then
        PrintLocalPreview(lines)
        return
    end

    for _, line in ipairs(lines) do
        if line ~= "" then
            SendChatMessage(line, channel)
        end
    end
end

local function CreateOrUpdateMacro()
    if InCombatLockdown and InCombatLockdown() then
        print("|cff33ff99KO:|r " .. L.LEAVE_COMBAT)
        return
    end

    local macroName = "KO Announce"
    local macroBody = "/ko"
    local icon = "INV_Misc_Horn_01"
    local index = GetMacroIndexByName and GetMacroIndexByName(macroName)

    if index and index > 0 then
        EditMacro(index, macroName, icon, macroBody, 1, 1)
        print("|cff33ff99KO:|r " .. L.MACRO_UPDATED .. " " .. macroName)
        return
    end

    local globalMacros = GetNumMacros()
    if globalMacros >= (MAX_ACCOUNT_MACROS or 120) then
        print("|cff33ff99KO:|r " .. L.MACRO_FULL)
        return
    end

    CreateMacro(macroName, icon, macroBody, nil, nil)
    print("|cff33ff99KO:|r " .. L.MACRO_CREATED .. " " .. macroName)
end

local function CreateLabel(parent, text, x, y)
    local label = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    label:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    label:SetText(text)
    return label
end

local function CreateSmallText(parent, text, x, y)
    local label = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    label:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    label:SetText(text)
    label:SetJustifyH("LEFT")
    return label
end

local function SetDropdownText(dropdown, text)
    UIDropDownMenu_SetText(dropdown, text or L.NONE)
end

local function GetMarkLabel(markId)
    local mark = markById[tonumber(markId)]
    return mark and mark.label or L.NONE
end

local function InitMarkDropdown(dropdown, getValue, setValue, includeNone)
    UIDropDownMenu_Initialize(dropdown, function(self, level)
        local info = UIDropDownMenu_CreateInfo()
        if includeNone then
            info.text = L.NONE
            info.func = function()
                setValue(nil)
                SetDropdownText(dropdown, L.NONE)
                Koa:RefreshOptions()
            end
            UIDropDownMenu_AddButton(info, level)
        end

        for _, mark in ipairs(RAID_MARKS) do
            info = UIDropDownMenu_CreateInfo()
            info.text = mark.label
            info.icon = mark.icon
            info.func = function()
                setValue(mark.id)
                SetDropdownText(dropdown, GetMarkLabel(mark.id))
                Koa:RefreshOptions()
            end
            UIDropDownMenu_AddButton(info, level)
        end
    end)

    SetDropdownText(dropdown, getValue() and GetMarkLabel(getValue()) or L.NONE)
end

local function InitCcDropdown(dropdown, getValue, setValue)
    UIDropDownMenu_Initialize(dropdown, function(self, level)
        for _, ccType in ipairs(CC_TYPES) do
            local info = UIDropDownMenu_CreateInfo()
            info.text = CC_LABELS[ccType] or ccType
            info.func = function()
                setValue(ccType)
                SetDropdownText(dropdown, CC_LABELS[ccType] or ccType)
                Koa:RefreshOptions()
            end
            UIDropDownMenu_AddButton(info, level)
        end
    end)

    local value = getValue() or CC_TYPES[1]
    SetDropdownText(dropdown, CC_LABELS[value] or value)
end

local function ClearDynamicRows()
    if not Koa.dynamicRows then
        Koa.dynamicRows = {}
        return
    end

    for _, frame in ipairs(Koa.dynamicRows) do
        frame:Hide()
        frame:SetParent(nil)
    end
    wipe(Koa.dynamicRows)
end

local function TrackDynamic(frame)
    table.insert(Koa.dynamicRows, frame)
    return frame
end

local function CreateButton(parent, text, width, height)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width, height)
    button:SetText(text)
    return button
end

local function CreateOptionsPanel()
    local panel = CreateFrame("Frame", "KillingOrderOptionsPanel", UIParent)
    panel.name = L.ADDON_NAME
    panel:SetSize(650, 520)
    Koa.optionsPanel = panel

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText(L.TITLE)

    CreateSmallText(panel, L.DESCRIPTION, 16, -44)

    local announceButton = CreateButton(panel, L.ANNOUNCE_NOW, 160, 24)
    announceButton:SetPoint("TOPLEFT", 16, -78)
    announceButton:SetScript("OnClick", function()
        Koa:Announce()
    end)

    local macroButton = CreateButton(panel, L.CREATE_MACRO, 160, 24)
    macroButton:SetPoint("LEFT", announceButton, "RIGHT", 8, 0)
    macroButton:SetScript("OnClick", CreateOrUpdateMacro)

    local useRaidWarning = CreateFrame("CheckButton", nil, panel, "InterfaceOptionsCheckButtonTemplate")
    useRaidWarning:SetPoint("TOPLEFT", 16, -108)
    useRaidWarning.Text:SetText(L.USE_RAID_WARNING)
    useRaidWarning.tooltipText = L.USE_RAID_WARNING_TOOLTIP
    useRaidWarning:SetScript("OnClick", function(self)
        EnsureDb().useRaidWarning = self:GetChecked() and true or false
    end)
    Koa.useRaidWarningCheck = useRaidWarning

    CreateLabel(panel, L.KILL_ORDER, 16, -148)
    CreateSmallText(panel, L.KILL_ORDER_HELP, 16, -170)

    CreateLabel(panel, L.CCS, 280, -148)
    CreateSmallText(panel, L.CCS_HELP, 280, -170)

    if InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
    elseif Settings and Settings.RegisterCanvasLayoutCategory then
        local category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
        Settings.RegisterAddOnCategory(category)
    end

    panel:Hide()
    return panel
end

function Koa:ShowStandaloneOptions()
    if not self.configWindow then
        local window = CreateFrame("Frame", "KillingOrderConfigWindow", UIParent, "BasicFrameTemplateWithInset")
        window:SetSize(690, 560)
        window:SetPoint("CENTER")
        window:SetFrameStrata("DIALOG")
        window:SetMovable(true)
        window:EnableMouse(true)
        window:RegisterForDrag("LeftButton")
        window:SetScript("OnDragStart", window.StartMoving)
        window:SetScript("OnDragStop", window.StopMovingOrSizing)
        window:Hide()
        if UISpecialFrames then
            table.insert(UISpecialFrames, "KillingOrderConfigWindow")
        end

        local title = window:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        title:SetPoint("TOP", window, "TOP", 0, -6)
        title:SetText(L.TITLE)

        local content = CreateFrame("Frame", nil, window)
        content:SetPoint("TOPLEFT", 16, -32)
        content:SetPoint("BOTTOMRIGHT", -16, 16)
        window.content = content

        self.configWindow = window
    end

    self.optionsPanel:SetParent(self.configWindow.content)
    self.optionsPanel:ClearAllPoints()
    self.optionsPanel:SetPoint("TOPLEFT", self.configWindow.content, "TOPLEFT", 0, 0)
    self.optionsPanel:SetSize(650, 520)
    self.optionsPanel:Show()
    self:RefreshOptions()

    self.configWindow:Show()
end

function Koa:OpenConfig()
    self:ShowStandaloneOptions()
end

function Koa:RefreshOptions()
    if not self.optionsPanel then
        return
    end

    local db = EnsureDb()
    ClearDynamicRows()
    self.useRaidWarningCheck:SetChecked(db.useRaidWarning)

    local y = -198
    for index = 1, 8 do
        local row = TrackDynamic(CreateFrame("Frame", nil, self.optionsPanel))
        row:SetSize(240, 26)
        row:SetPoint("TOPLEFT", 16, y)

        local label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        label:SetPoint("LEFT", row, "LEFT", 0, 0)
        label:SetText(index .. ")")

        local dropdown = CreateFrame("Frame", nil, row, "UIDropDownMenuTemplate")
        dropdown:SetPoint("LEFT", label, "RIGHT", -8, -2)
        UIDropDownMenu_SetWidth(dropdown, 145)

        InitMarkDropdown(dropdown, function()
            return db.killOrder[index]
        end, function(value)
            if value then
                for otherIndex = 1, 8 do
                    local otherValue = db.killOrder[otherIndex]
                    if otherIndex ~= index and otherValue == value then
                        db.killOrder[otherIndex] = nil
                    end
                end
            end
            db.killOrder[index] = value
        end, true)

        y = y - 30
    end

    local ccY = -198
    for index, cc in ipairs(db.ccs) do
        local row = TrackDynamic(CreateFrame("Frame", nil, self.optionsPanel))
        row:SetSize(340, 26)
        row:SetPoint("TOPLEFT", 280, ccY)

        local ccDropdown = CreateFrame("Frame", nil, row, "UIDropDownMenuTemplate")
        ccDropdown:SetPoint("LEFT", row, "LEFT", -16, -2)
        UIDropDownMenu_SetWidth(ccDropdown, 105)
        InitCcDropdown(ccDropdown, function()
            return cc.type
        end, function(value)
            cc.type = value
        end)

        local markDropdown = CreateFrame("Frame", nil, row, "UIDropDownMenuTemplate")
        markDropdown:SetPoint("LEFT", ccDropdown, "RIGHT", -10, 0)
        UIDropDownMenu_SetWidth(markDropdown, 120)
        InitMarkDropdown(markDropdown, function()
            return cc.mark
        end, function(value)
            cc.mark = value
        end, false)

        local removeButton = CreateButton(row, L.REMOVE, 72, 22)
        removeButton:SetPoint("LEFT", markDropdown, "RIGHT", -4, 2)
        removeButton:SetScript("OnClick", function()
            table.remove(db.ccs, index)
            Koa:RefreshOptions()
        end)

        ccY = ccY - 30
    end

    local addButton = TrackDynamic(CreateButton(self.optionsPanel, L.ADD_CC, 120, 24))
    addButton:SetPoint("TOPLEFT", 280, ccY - 2)
    addButton:SetScript("OnClick", function()
        table.insert(db.ccs, { type = CC_TYPES[1], mark = 5 })
        Koa:RefreshOptions()
    end)
end

SLASH_KILLINGORDER1 = "/ko"
SlashCmdList.KILLINGORDER = function(message)
    message = (message or ""):lower()

    if message == "announce" or message == "anunciar" or message == "" then
        Koa:Announce()
        return
    end

    if message == "macro" then
        CreateOrUpdateMacro()
        return
    end

    if message == "config" or message == "options" or message == "opcoes" then
        Koa:OpenConfig()
        return
    end

    print("|cff33ff99KO:|r " .. L.COMMANDS)
end

Koa:SetScript("OnEvent", function(self, event, addonName)
    if event ~= "ADDON_LOADED" or addonName ~= ADDON_NAME then
        return
    end

    EnsureDb()
    CreateOptionsPanel()
    self:RefreshOptions()
    print("|cff33ff99KO:|r " .. L.LOADED)
end)

Koa:RegisterEvent("ADDON_LOADED")
