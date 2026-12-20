-- Undo of fix_219_warglaives_object_name.sql: restores the exact old bytes of the name and the old caption.
UPDATE world.gameobject_template
   SET name = CONVERT(UNHEX('C390E28098C390C2BEC390C2B5C390C2B2C391E280B9C390C2B520C390C2BAC390C2BBC390C2B8C390C2BDC390C2BAC390C2B820C390C2B8C390C2BBC390C2BBC390C2B8C390C2B4C390C2B0C391E282ACC390C2B8') USING utf8mb4), castBarCaption = 'Extract'
 WHERE entry = 241553
   AND name = 'Illidari Warglaives'
   AND castBarCaption = '';
