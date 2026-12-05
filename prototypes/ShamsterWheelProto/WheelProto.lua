-- ShamsterWheelProto: THROWAWAY prototype. Nothing here survives into Shamster.
--
-- Question (wayfinder ticket "Does the hover Wheel work and feel right in combat?"):
-- does a Wheel that opens when the mouse enters the Category Button cast
-- reliably in combat on WoW Forever, and does it feel right?
--
-- Plan: one Category Button, one Wheel of up to 12 totems, and two ways of
-- closing the Wheel, switchable with /swp mode:
--   autohide  the game's own hover driver hides the Wheel a grace time after
--             the cursor leaves the Wheel's square (RegisterAutoHide)
--   hitframe  the Wheel's square is an invisible mouse-motion frame; the Wheel
--             hides the instant the cursor leaves the square
-- Size, radius, grace and count are changed with /swp. Everything that
-- happens is written to the HUD and to SavedVariables (read after /reload).

local ADDON = ...
local PREFIX = "|cff0070ddSWP|r: "

local DEFAULTS = {
    mode = "autohide",   -- autohide | hitframe
    grace = 0.25,        -- seconds, autohide mode only
    radius = 70,         -- centre of Category Button to centre of a Wheel spell
    size = 36,           -- Wheel spell button size
    centre = 44,         -- Category Button size
    count = 8,           -- spells on the Wheel
    pad = 6,             -- extra margin of the Wheel's square beyond the buttons
    closeoncast = false, -- hide the Wheel after a Wheel click
    box = false,         -- draw the Wheel's square (the area that counts as "inside")
    hud = true,
    x = 0, y = -120,     -- Category Button offset from screen centre
}

local LIMITS = {
    grace = { 0, 3 }, radius = { 30, 300 }, size = { 16, 80 },
    centre = { 16, 100 }, count = { 2, 12 }, pad = { 0, 100 },
    x = { -2000, 2000 }, y = { -2000, 2000 },
}

-- Highest known ranks on the test shaman. First four are one per Element.
local SPELLS = {
    6365,  -- Searing Totem IV
    10407, -- Stoneskin Totem V
    6377,  -- Healing Stream Totem III
    10613, -- Windfury Totem II
    10586, -- Magma Totem III
    8161,  -- Strength of Earth Totem III
    10496, -- Mana Spring Totem III
    8835,  -- Grace of Air Totem I
    10427, -- Stoneclaw Totem V
    2484,  -- Earthbind Totem
    8143,  -- Tremor Totem
    8177,  -- Grounding Totem
}

local db
local buttons = {}
local hudLines = {}
local pendingApply = false
local UpdateHud

local function say(msg)
    print(PREFIX .. tostring(msg))
end

local function S(v)
    if issecretvalue then
        local ok, secret = pcall(issecretvalue, v)
        if ok and secret then
            return "<secret>"
        end
    end
    return tostring(v)
end

local function Log(msg)
    local line = string.format("%.2f %s %s", GetTime(), InCombatLockdown() and "C" or "-", msg)
    if db then
        local log = db.log
        log[#log + 1] = line
        if #log > 3000 then
            table.remove(log, 1)
        end
    end
    hudLines[#hudLines + 1] = line
    if #hudLines > 12 then
        table.remove(hudLines, 1)
    end
    if UpdateHud then
        UpdateHud()
    end
end

-- Errors go to SavedVariables as well as the normal error window.
local previousHandler = geterrorhandler()
seterrorhandler(function(err)
    if db then
        local e = db.errors
        if #e < 60 then
            e[#e + 1] = {
                t = GetTime(),
                combat = InCombatLockdown() and true or false,
                msg = S(err),
                stack = debugstack and debugstack(2) or nil,
            }
        end
    end
    return previousHandler(err)
end)

---------------------------------------------------------------------------
-- Frames
---------------------------------------------------------------------------

local core = CreateFrame("Frame", "SWPCore", UIParent, "SecureHandlerBaseTemplate")

local wheel = CreateFrame("Frame", "SWPWheel", UIParent, "SecureHandlerBaseTemplate")
wheel:SetFrameStrata("MEDIUM")
wheel:SetFrameLevel(10)
wheel:Hide()
wheel.box = wheel:CreateTexture(nil, "BACKGROUND")
wheel.box:SetAllPoints()
wheel.box:SetColorTexture(0.2, 0.6, 1, 0.12)

local function StyleButton(b)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints()
    b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    b:SetPushedTexture("Interface\\Buttons\\UI-Quickslot-Depress")
end

local centre = CreateFrame("Button", "SWPCategoryButton", UIParent, "SecureActionButtonTemplate")
centre:SetFrameStrata("MEDIUM")
centre:SetFrameLevel(30)
centre:RegisterForClicks("AnyDown")
centre:SetAttribute("useOnKeyDown", true)
centre:SetAttribute("type1", "spell")
StyleButton(centre)
centre.icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
centre.ring = centre:CreateTexture(nil, "OVERLAY")
centre.ring:SetPoint("TOPLEFT", -3, 3)
centre.ring:SetPoint("BOTTOMRIGHT", 3, -3)
centre.ring:SetColorTexture(1, 0.82, 0, 0.35)
centre.ring:SetDrawLayer("BACKGROUND")

-- Shift + right-drag moves the Category Button (out of combat).
centre:SetMovable(true)
centre:RegisterForDrag("RightButton")
centre:SetScript("OnDragStart", function(self)
    if IsShiftKeyDown() and not InCombatLockdown() then
        self.moving = true
        -- The game stops watching the Wheel for auto-hide once it moves, so
        -- it would stay open. Close it for the move instead.
        SecureHandlerExecute(core, "MOVING = true")
        wheel:Hide()
        self:StartMoving()
    end
end)
-- Ends a drag. Must also run when combat starts mid-drag: once combat locks
-- the button, the drag can no longer be stopped and it rides the cursor.
local function FinishMove()
    if not centre.moving then
        return
    end
    centre.moving = false
    centre:StopMovingOrSizing()
    wheel:Hide()
    SecureHandlerExecute(core, "MOVING = false")
    local cx, cy = centre:GetCenter()
    local ux, uy = UIParent:GetCenter()
    db.settings.x = math.floor(cx - ux + 0.5)
    db.settings.y = math.floor(cy - uy + 0.5)
    centre:ClearAllPoints()
    centre:SetPoint("CENTER", UIParent, "CENTER", db.settings.x, db.settings.y)
    Log(string.format("MOVED x=%d y=%d", db.settings.x, db.settings.y))
end
centre:SetScript("OnDragStop", FinishMove)

local function ShowSpellTip(self, spell)
    if not spell then
        return
    end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetSpellByID(spell)
    GameTooltip:Show()
end

centre:SetScript("OnEnter", function(self)
    Log("enter CategoryButton")
    ShowSpellTip(self, self:GetAttribute("spell1"))
end)
centre:SetScript("OnLeave", function(self)
    Log("leave CategoryButton" .. (self:IsMouseOver() and " (cursor STILL over it)" or ""))
    GameTooltip:Hide()
end)
centre:SetScript("PostClick", function(self, button, down)
    Log(string.format("CLICK CategoryButton %s down=%s spell1=%s", S(button), S(down), S(self:GetAttribute("spell1"))))
end)

wheel:SetScript("OnEnter", function()
    Log("enter wheel-area")
end)
wheel:SetScript("OnLeave", function()
    Log("leave wheel-area")
end)

for i = 1, #SPELLS do
    local b = CreateFrame("Button", "SWPWheelB" .. i, wheel, "SecureActionButtonTemplate")
    b:RegisterForClicks("AnyDown")
    b:SetAttribute("useOnKeyDown", true)
    b:SetAttribute("type", "spell")
    b:SetAttribute("spell", SPELLS[i])
    b.index = i
    StyleButton(b)
    b:SetScript("OnEnter", function(self)
        Log("enter b" .. self.index)
        ShowSpellTip(self, SPELLS[self.index])
    end)
    b:SetScript("OnLeave", function(self)
        Log("leave b" .. self.index .. (self:IsMouseOver() and " (cursor STILL over it)" or ""))
        GameTooltip:Hide()
    end)
    buttons[i] = b
end

---------------------------------------------------------------------------
-- Secure wiring. Snippets must not contain the f-word for a Lua closure or
-- curly brackets, so they carry no comments.
---------------------------------------------------------------------------

SecureHandlerSetFrameRef(core, "wheel", wheel)
SecureHandlerSetFrameRef(core, "centre", centre)
SecureHandlerExecute(core, [[ MODE = "autohide" GRACE = 0.25 CLOSEONCAST = false ]])

SecureHandlerWrapScript(centre, "OnEnter", core, [[
    if MOVING then
        return
    end
    local W = owner:GetFrameRef("wheel")
    W:Show()
    if MODE == "autohide" then
        W:RegisterAutoHide(GRACE)
    end
]])

SecureHandlerWrapScript(centre, "OnLeave", core, [[
    local W = owner:GetFrameRef("wheel")
    if not W:IsUnderMouse() then
        W:Hide()
    end
]])

local LEAVE_OTHER = [[
    if MODE == "hitframe" then
        local W = owner:GetFrameRef("wheel")
        if not W:IsUnderMouse() then
            W:Hide()
        end
    end
]]

SecureHandlerWrapScript(wheel, "OnLeave", core, LEAVE_OTHER)

for i = 1, #buttons do
    SecureHandlerWrapScript(buttons[i], "OnLeave", core, LEAVE_OTHER)
    SecureHandlerWrapScript(buttons[i], "OnClick", core, [[
        local s = self:GetAttribute("spell")
        owner:GetFrameRef("centre"):SetAttribute("spell1", s)
        owner:CallMethod("OnRingClick", s, button, down)
        if CLOSEONCAST then
            return nil, "close"
        end
    ]], [[
        owner:GetFrameRef("wheel"):Hide()
    ]])
end

local textures = {}

function core:OnRingClick(spell, button, down)
    centre.icon:SetTexture(textures[spell] or "Interface\\Icons\\INV_Misc_QuestionMark")
    Log(string.format("CLICK wheel spell=%s %s down=%s", S(spell), S(button), S(down)))
end

---------------------------------------------------------------------------
-- Open / close bookkeeping (insecure, read-only)
---------------------------------------------------------------------------

local tOut, everInside, stuckLogged

wheel:HookScript("OnShow", function()
    tOut, everInside, stuckLogged = nil, false, false
    Log("OPEN")
end)

wheel:HookScript("OnHide", function()
    if tOut then
        Log(string.format("CLOSE %.2fs after cursor left the square", GetTime() - tOut))
    else
        Log("CLOSE with cursor inside the square")
    end
end)

local watcher = CreateFrame("Frame")
local hudTick = 0
watcher:SetScript("OnUpdate", function(_, elapsed)
    hudTick = hudTick + elapsed
    if hudTick > 0.25 then
        hudTick = 0
        if UpdateHud then
            UpdateHud()
        end
    end
    if not wheel:IsShown() then
        return
    end
    if wheel:IsMouseOver() then
        everInside = true
        tOut = nil
        stuckLogged = false
    else
        local now = GetTime()
        if not tOut then
            tOut = now
        end
        if not stuckLogged and now - tOut > 3 then
            stuckLogged = true
            Log("STUCK OPEN: cursor outside the square for 3s, everInside=" .. tostring(everInside))
        end
    end
end)

---------------------------------------------------------------------------
-- HUD
---------------------------------------------------------------------------

local hud = CreateFrame("Frame", "SWPHud", UIParent)
hud:SetSize(430, 250)
hud:SetPoint("LEFT", UIParent, "LEFT", 20, 120)
hud:SetFrameStrata("LOW")
hud.bg = hud:CreateTexture(nil, "BACKGROUND")
hud.bg:SetAllPoints()
hud.bg:SetColorTexture(0, 0, 0, 0.6)
hud.text = hud:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
hud.text:SetPoint("TOPLEFT", 6, -6)
hud.text:SetPoint("BOTTOMRIGHT", -6, 6)
hud.text:SetJustifyH("LEFT")
hud.text:SetJustifyV("TOP")

UpdateHud = function()
    if not db or not hud:IsShown() then
        return
    end
    local s = db.settings
    local head = string.format(
        "|cffffd100Shamster Wheel PROTOTYPE|r  (/swp for help)\n"
            .. "mode |cff00ff00%s|r  grace %.2f  radius %d  size %d  centre %d  count %d  pad %d\n"
            .. "closeoncast %s   combat %s   wheel %s   keydown cvar %s%s\n ",
        s.mode, s.grace, s.radius, s.size, s.centre, s.count, s.pad,
        s.closeoncast and "on" or "off",
        InCombatLockdown() and "|cffff2020YES|r" or "no",
        wheel:IsShown() and "|cff00ff00OPEN|r" or "closed",
        tostring(GetCVar("ActionButtonUseKeyDown")),
        pendingApply and "   |cffff8000change waiting for combat to end|r" or ""
    )
    hud.text:SetText(head .. "\n" .. table.concat(hudLines, "\n"))
end

---------------------------------------------------------------------------
-- Layout (out of combat only)
---------------------------------------------------------------------------

local function Apply()
    if InCombatLockdown() then
        pendingApply = true
        say("in combat: the change will apply when combat ends")
        return
    end
    pendingApply = false
    local s = db.settings

    centre:SetSize(s.centre, s.centre)
    centre:ClearAllPoints()
    centre:SetPoint("CENTER", UIParent, "CENTER", s.x, s.y)

    local d = 2 * s.radius + s.size + 2 * s.pad
    wheel:Hide()
    wheel:SetSize(d, d)
    wheel:ClearAllPoints()
    wheel:SetPoint("CENTER", centre, "CENTER", 0, 0)
    if s.mode == "hitframe" then
        wheel:EnableMouse(true)
        wheel:SetMouseClickEnabled(false)
        wheel:SetMouseMotionEnabled(true)
    else
        wheel:EnableMouse(false)
    end
    wheel.box:SetShown(s.box)

    for i, b in ipairs(buttons) do
        if i <= s.count then
            local a = math.rad(90 - (i - 1) * 360 / s.count)
            b:SetSize(s.size, s.size)
            b:ClearAllPoints()
            b:SetPoint("CENTER", wheel, "CENTER", s.radius * math.cos(a), s.radius * math.sin(a))
            b:Show()
        else
            b:Hide()
        end
    end

    SecureHandlerExecute(core, string.format(
        "MODE = %q GRACE = %s CLOSEONCAST = %s",
        s.mode, tostring(s.grace), tostring(s.closeoncast and true or false)
    ))

    hud:SetShown(s.hud)
    Log(string.format(
        "APPLY mode=%s grace=%.2f radius=%d size=%d centre=%d count=%d pad=%d closeoncast=%s",
        s.mode, s.grace, s.radius, s.size, s.centre, s.count, s.pad, tostring(s.closeoncast)
    ))
end

---------------------------------------------------------------------------
-- Slash command
---------------------------------------------------------------------------

local function Help()
    say("Shift + right-drag the button to move it. Settings change out of combat only.")
    say("/swp mode autohide|hitframe    how the Wheel closes")
    say("/swp grace <sec>               autohide grace time (0 to 3)")
    say("/swp radius|size|centre|count|pad <n>")
    say("/swp closeoncast on|off        hide the Wheel after a Wheel click")
    say("/swp box on|off  /swp hud on|off")
    say("/swp cvar 0|1                  set ActionButtonUseKeyDown (put it back after!)")
    say("/swp note <text>               save a remark for the write-up")
    say("/swp clear | /swp reset")
end

local function OnOff(v)
    if v == "on" or v == "1" or v == "true" then
        return true
    end
    if v == "off" or v == "0" or v == "false" then
        return false
    end
    return nil
end

SLASH_SWP1 = "/swp"
SlashCmdList.SWP = function(input)
    local cmd, rest = string.match(input or "", "^%s*(%S*)%s*(.-)%s*$")
    cmd = string.lower(cmd or "")
    local s = db.settings
    if cmd == "" or cmd == "help" then
        Help()
    elseif cmd == "mode" then
        if rest == "autohide" or rest == "hitframe" then
            s.mode = rest
            Apply()
        else
            say("mode is autohide or hitframe")
        end
    elseif LIMITS[cmd] then
        local n = tonumber(rest)
        if not n then
            say(cmd .. " is " .. tostring(s[cmd]))
            return
        end
        n = math.max(LIMITS[cmd][1], math.min(LIMITS[cmd][2], n))
        if cmd ~= "grace" then
            n = math.floor(n + 0.5)
        end
        s[cmd] = n
        Apply()
    elseif cmd == "closeoncast" or cmd == "box" or cmd == "hud" then
        local v = OnOff(string.lower(rest))
        if v == nil then
            say(cmd .. " on|off")
            return
        end
        s[cmd] = v
        Apply()
    elseif cmd == "cvar" then
        if rest == "0" or rest == "1" then
            if InCombatLockdown() then
                say("not in combat")
                return
            end
            if db.originalKeyDown == nil then
                db.originalKeyDown = GetCVar("ActionButtonUseKeyDown")
            end
            SetCVar("ActionButtonUseKeyDown", rest)
            Log("CVAR ActionButtonUseKeyDown=" .. rest .. " (was " .. tostring(db.originalKeyDown) .. " before the prototype)")
        else
            say("ActionButtonUseKeyDown is " .. tostring(GetCVar("ActionButtonUseKeyDown"))
                .. ", was " .. tostring(db.originalKeyDown) .. " before the prototype")
        end
    elseif cmd == "note" then
        Log("NOTE " .. rest)
        say("noted")
    elseif cmd == "clear" then
        wipe(db.log)
        wipe(db.errors)
        wipe(hudLines)
        Log("log cleared")
    elseif cmd == "reset" then
        for k, v in pairs(DEFAULTS) do
            s[k] = v
        end
        Apply()
    else
        Help()
    end
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("UI_ERROR_MESSAGE")
events:RegisterEvent("ADDON_ACTION_BLOCKED")
events:RegisterEvent("ADDON_ACTION_FORBIDDEN")
events:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
events:RegisterUnitEvent("UNIT_SPELLCAST_FAILED", "player")
events:RegisterUnitEvent("UNIT_SPELLCAST_FAILED_QUIET", "player")
events:RegisterUnitEvent("UNIT_SPELLCAST_INTERRUPTED", "player")

events:SetScript("OnEvent", function(_, event, a1, a2, a3)
    if event == "ADDON_LOADED" then
        if a1 ~= ADDON then
            return
        end
        ShamsterWheelProtoDB = ShamsterWheelProtoDB or {}
        db = ShamsterWheelProtoDB
        db.settings = db.settings or {}
        db.log = db.log or {}
        db.errors = db.errors or {}
        for k, v in pairs(DEFAULTS) do
            if db.settings[k] == nil then
                db.settings[k] = v
            end
        end
        local build, buildNumber = GetBuildInfo()
        Log(string.format("=== LOAD %s %s %s ===", tostring(build), tostring(buildNumber), date("%Y-%m-%d %H:%M:%S")))
        for i, id in ipairs(SPELLS) do
            local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)
            local tex = C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(id)
            textures[id] = tex
            buttons[i].icon:SetTexture(tex or "Interface\\Icons\\INV_Misc_QuestionMark")
            local known = IsPlayerSpell and IsPlayerSpell(id)
            if not name or known == false then
                Log(string.format("SPELL b%d id=%d name=%s known=%s", i, id, tostring(name), tostring(known)))
            end
        end
        Apply()
        say("loaded. /swp for help.")
    elseif event == "PLAYER_REGEN_DISABLED" then
        FinishMove()
        Log("COMBAT START")
    elseif event == "PLAYER_REGEN_ENABLED" then
        Log("COMBAT END")
        if pendingApply then
            Apply()
        end
    elseif event == "UI_ERROR_MESSAGE" then
        Log("UIERROR " .. S(a2))
    elseif event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
        Log(event .. " addon=" .. S(a1) .. " func=" .. S(a2))
    else
        Log(event .. " spell=" .. S(a3))
    end
end)
