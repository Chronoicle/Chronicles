-- Undo of fix_401_seat_alleria_trigger.sql: eventobject 1602 back to its old 4-yard radius.
UPDATE world.eventobject_template SET radius = 4 WHERE entry = 1602 AND radius = 20;
