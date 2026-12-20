-- #219: the Illidari Warglaives object of Our Last Hope (38669) has a garbled Russian name on the rebuilt
-- database (Russian text stored double-encoded). fix_vault_warglaives_155.sql only matched the clean Russian
-- strings, so it changed nothing. End state equals the twin object 253189: English name, no cast bar caption.
-- Guarded on the exact bytes read from the realm on 2026-12-20, so it does nothing on any other state.
-- Needs a restart. Players must clear the client Cache folder to see the new name.
-- Undo: undo_219_warglaives_object_name.sql
UPDATE world.gameobject_template
   SET name = 'Illidari Warglaives', castBarCaption = ''
 WHERE entry = 241553
   AND HEX(name) = 'C390E28098C390C2BEC390C2B5C390C2B2C391E280B9C390C2B520C390C2BAC390C2BBC390C2B8C390C2BDC390C2BAC390C2B820C390C2B8C390C2BBC390C2BBC390C2B8C390C2B4C390C2B0C391E282ACC390C2B8'
   AND castBarCaption = 'Extract';
