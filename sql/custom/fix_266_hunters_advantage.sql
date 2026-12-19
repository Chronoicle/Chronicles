-- #266 Hunter's Advantage (artifact trait 197178): the pet takes 35 percent LESS damage from Misdirection, not 50 percent MORE.
-- Row spell_trigger (197178 -> 211138) used option 0 (SPELL_TRIGGER_BP): the core casts 211138 with the amount of 197178 (50) as base points
-- (Unit.cpp SpellProcTriggered, case SPELL_TRIGGER_BP), so the damage-taken aura 87 got +50. Option 1 (SPELL_TRIGGER_BP_CUSTOM) casts it with bp0 from this row.
-- Changes exactly that row, and only while it still has its old values (option 0, bp0 0). Takes effect after a worldserver restart (no .reload).
UPDATE `spell_trigger` SET `option` = 1, `bp0` = -35 WHERE `spell_id` = 197178 AND `spell_trigger` = 211138 AND `option` = 0 AND `bp0` = 0;
