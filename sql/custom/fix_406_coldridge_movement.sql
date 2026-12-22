-- Issue #406: Coldridge Valley (zone 6176) wildlife and camp mobs stand still.
-- Undo: sql/custom/undo_406_coldridge_movement.sql. Live after a worldserver restart (no .reload).
--
-- Cause: 389 of the 390 spawns in the zone have MovementType 0 and spawndist 0 (world snapshot of 2026-12-21),
-- although creature_template.MovementType of 186 of them is 1 (random). The spawn value wins, so the animals never
-- move. Same cause and same rule as fix_teldrassil_movement.sql: MovementType 1, spawndist 5.
-- Only spawns whose template says random, with no npcflag, no creature_addon row, no path, stand state or emote in
-- creature_template_addon, no formation and no game event. No spawn in the zone has MovementType 2 without a path.
-- Held back after review (2026-12-22): the 15 Coldridge Mountaineers (853, guard posts) and the 15 Frostmane Hovel
-- spawns (14 Frostmane Novice 946 + Frostmane Troll Whelp guid 83771, cave, need a test first).
-- Changed: Ragged Timber Wolf 704 x15, Ragged Young Wolf 705 x37, Frostmane Troll Whelp 706 x36, Small Crag Boar 708
-- x46, Rabbit 721 x22 = 156 spawns.
UPDATE world.creature SET MovementType = 1, spawndist = 5 WHERE MovementType = 0 AND spawndist = 0 AND guid IN (
  83725, 83727, 83728, 83730, 83731, 83732, 83734, 83735,
  83736, 83738, 83739, 83741, 83742, 83743, 83744, 83745,
  83749, 83751, 83754, 83756, 83759, 83761, 83762, 83774,
  83780, 83786, 83790, 83792, 83801, 83802, 83803, 83804,
  83805, 83806, 83807, 83808, 83809, 83810, 83815, 83816,
  83818, 83831, 83833, 83834, 83835, 83836, 83837, 83838,
  83840, 83841, 83842, 83843, 83844, 83845, 83846, 83847,
  83848, 83849, 83850, 83853, 83855, 83856, 83857, 83858,
  83859, 83860, 83861, 83862, 83864, 83865, 83866, 83867,
  83868, 83869, 83870, 83871, 83872, 83873, 83874, 83876,
  83877, 83878, 83881, 83882, 83883, 83884, 83885, 83886,
  83887, 83890, 83891, 83893, 83894, 83896, 83897, 83898,
  83899, 83901, 83902, 83904, 83905, 83906, 83907, 83908,
  83910, 83911, 83912, 83913, 83914, 83915, 83916, 83920,
  83922, 83923, 83924, 83925, 83926, 83927, 83930, 83931,
  83932, 83933, 83936, 83937, 83939, 83940, 83945, 83947,
  83948, 83952, 83954, 83955, 83957, 83964, 83975, 83986,
  83990, 83998, 83999, 84002, 84012, 84013, 84015, 84019,
  84020, 84024, 84057, 84065, 84069, 84070, 84077, 84080,
  84088, 84089, 84090, 84101
);
