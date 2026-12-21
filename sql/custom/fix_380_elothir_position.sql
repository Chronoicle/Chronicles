-- #380 (owner asked 2026-12-21): Elothir 92783 in Dreadroot stood about 5 yards up on the tree roots, facing away from the player.
-- He rides 97052 (vehicle_template_accessory), so the mount's spawn row moves him. Needs a worldserver restart.
-- Undo: sql/custom/undo_380_elothir_position.sql. Guarded on the old values: a second run changes nothing.
-- Sources: Wowhead npc=92783 maps him at 66.2, 44.4 to 44.6, which matches the present x and y (3330.33 5959.69), so those stay.
-- Its 2018 screenshot shows him with a foot on the ground between the roots, facing the mound where Tyrande 104728 stands.
-- orientation: old value + pi. The accessory row holds that half turn (offsetO 3.14159), but Vehicle.cpp seats riders with SetFacing(0).
-- position_z: puts him at the terrain height, 247.528 (GroundZ in .gps, Christian 2026-12-21). The root model there tops out at
-- 249.521 (vmapZ); the terrain is used because the screenshot shows his foot on the soil beside the roots.
-- The row says 246.528 because the mount hovers (creature_template_addon bytes1) and Creature::Create adds HoverHeight 1.
UPDATE world.creature SET position_z = 246.528, orientation = 3.56524
WHERE guid = 285360 AND id = 97052 AND ABS(position_z - 253.645) < 0.01 AND ABS(orientation - 0.423652) < 0.001;
