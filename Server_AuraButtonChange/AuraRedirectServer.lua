local AuraRedirectEnabled = true

-- ─────────────────────────────────────────────────────────────
-- Tabella generalizzata: mentre AuraID è attiva, castare
-- SpellOriginale applica invece l'effetto di SpellNuova.
--
-- Deve essere IDENTICA (stessi SpellOriginale/SpellNuova/AuraID)
-- alla tabella specchio in AuraRedirectClient.lua, esattamente
-- come CaricheInfoBase è duplicata fra ChargesSystemClient.lua e
-- ChargesSystemServer.lua: qui decidiamo l'effetto di gameplay,
-- lì il client decide solo cosa mostrare, leggendo l'aura da solo.
--
-- CooldownMs NON è più necessario: viene letto automaticamente dal
-- RecoveryTime nativo dello spell sostitutivo (vedi OttieniCooldownMs
-- sotto), tramite LookupEntry("Spell", id), l'accessor DBC generico di
-- ALE che restituisce un vero SpellEntry (a differenza del global
-- GetSpellInfo(), che restituisce un SpellInfo senza dati di cooldown).
-- ─────────────────────────────────────────────────────────────
local AuraRedirectTable = {
    -- Frostbolt (90074) -> Fireball (90073) mentre l'aura 90076 è attiva
    { SpellOriginale = 90074, SpellNuova = 90073, AuraID = 90076 },

    -- altre entry, stesso schema:
    -- { SpellOriginale = 12345, SpellNuova = 54321, AuraID = 99999 },
}

local RedirectMap = {}   -- [SpellOriginale] = entry
for _, entry in ipairs(AuraRedirectTable) do
    RedirectMap[entry.SpellOriginale] = entry
end

-- ─────────────────────────────────────────────────────────────
-- Cooldown da applicare al pulsante dopo il redirect: RecoveryTime
-- nativo dello spell sostitutivo. Se è 0 (spell senza cooldown
-- proprio, es. solo GCD) uso lo StartRecoveryTime (il GCD vero e
-- proprio); se anche quello è 0, fallback a 1.5s.
-- ─────────────────────────────────────────────────────────────
local function OttieniCooldownMs(entry)
    local spellEntry = LookupEntry("Spell", entry.SpellNuova)
    if not spellEntry then return 1500 end

    local recovery = spellEntry:GetRecoveryTime()
    if recovery and recovery > 0 then
        return recovery
    end

    local gcd = spellEntry:GetStartRecoveryTime()
    if gcd and gcd > 0 then
        return gcd
    end

    return 1500
end

local function SendSpellCooldownPacket(player, spellId, cooldownMs)
    local data = CreatePacket(0x134, 8 + 1 + 4 + 4)
    data:WriteGUID(player:GetGUID())
    data:WriteUByte(0x1)
    data:WriteULong(spellId)
    data:WriteULong(cooldownMs)
    player:SendPacket(data)
end

local function ApplicaCooldown(player, spellId, cooldownMs)
    player:ResetSpellCooldown(spellId)
    player:AddSpellCooldown(spellId, 0, cooldownMs)
    SendSpellCooldownPacket(player, spellId, cooldownMs)
end

-- ─────────────────────────────────────────────────────────────
-- Hook principale: SPELL_EVENT_ON_PREPARE (event = 1)
-- Uso PREPARE e non CAST: CAST scatta da dentro Spell::cast(),
-- cioè DOPO che il pacchetto di lancio/proiettile è già stato
-- inviato ai client (per questo con CAST il proiettile originale
-- partiva comunque). PREPARE scatta prima, quindi cancel() qui
-- impedisce anche il proiettile/visual dello spell originale.
--
-- Nessuna modifica ad actionbar/attributi secure: solo cast()/
-- cancel() lato server, quindi funziona identico in e fuori
-- dal combattimento, ed è del tutto indipendente da qualunque
-- stato del client (niente da sincronizzare, niente da desincro-
-- nizzare con un /reload).
-- ─────────────────────────────────────────────────────────────
local function AlPrepareSpell(event, caster, spell)
    local spellId = spell:GetEntry()
    local entry = RedirectMap[spellId]
    if not entry then return end
    if not caster:HasAura(entry.AuraID) then return end

    local target = spell:GetTarget() or caster

    -- Annullo lo spell originale prima che applichi i suoi effetti...
    spell:Cancel()

    -- ...e lancio al suo posto lo spell sostitutivo con un cast vero e
    -- proprio (triggered = false): rispetta il suo cast time, il costo
    -- in mana, il GCD ed è interrompibile normalmente, invece di essere
    -- un effetto istantaneo "proc-like".
    caster:CastSpell(target, entry.SpellNuova, false)

    ApplicaCooldown(caster, spellId, OttieniCooldownMs(entry))
end

if AuraRedirectEnabled then
    for SpellOriginale, _ in pairs(RedirectMap) do
        RegisterSpellEvent(SpellOriginale, 1, AlPrepareSpell)  -- SPELL_EVENT_ON_PREPARE (event, caster, spell)
    end
end
