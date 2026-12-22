-- Undo of fix_401_seat_alleria_trigger.sql: eventobject 1602 back to no phase, its old spot and its 4-yard radius.
UPDATE world.eventobject SET PhaseId = '', position_x = 5693.7, position_y = 10756.1, position_z = 23.3943
  WHERE guid = 12003 AND id = 1602 AND PhaseId = '8683';
UPDATE world.eventobject_template SET radius = 4 WHERE entry = 1602 AND radius = 8;
