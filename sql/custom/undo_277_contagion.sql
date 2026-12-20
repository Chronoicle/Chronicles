-- Undo fix_277_contagion.sql: put back the row 30108 -> 233494 with its exact old values. Only if it is not there.
INSERT INTO `world`.`spell_linked_spell` (`spell_trigger`,`spell_effect`,`type`,`caster`,`target`,`hastype`,`hastalent`,`hasparam`,`hastype2`,`hastalent2`,`hasparam2`,`chance`,`cooldown`,`duration`,`hitmask`,`removeMask`,`effectMask`,`targetCountType`,`targetCount`,`actiontype`,`group`,`param`,`randList`,`comment`)
SELECT 30108,233494,0,0,0,0,196105,0,0,0,0,0,0,8000,1,0,0,0,-1,21,0,0,'','Заражение' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM `world`.`spell_linked_spell` WHERE `spell_trigger` = 30108 AND `spell_effect` = 233494);
