-- #66: undo of sql/custom/fix_66_ashbringer_turn_in.sql. Needs a worldserver restart.
DELETE FROM world.conditions WHERE Comment LIKE '#66 42811:%' AND
  ((SourceTypeOrReferenceId = 22 AND SourceGroup = 1 AND SourceEntry = 118 AND SourceId = 13 AND ElseGroup = 1) OR
   (SourceTypeOrReferenceId = 23 AND SourceGroup = 139 AND SourceEntry = 3 AND SourceId = 0 AND ElseGroup IN (3, 4, 5)));
