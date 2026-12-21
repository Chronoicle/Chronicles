-- Undo of fix_198_bats_path.sql (#198): none of the four bats had a creature_addon row before.
DELETE FROM world.creature_addon WHERE (guid, path_id) IN ((387377, 387386), (387378, 387387), (387379, 387388), (387380, 387389));
