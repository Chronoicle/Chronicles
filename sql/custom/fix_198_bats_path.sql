-- #198 item 12 (Claude 2026-12-21): Cathedral of Eternal Night cannot be finished after Domatrax.
-- Mephistroth only appears once the four Dreadwing bats (120405) are dead. The instance script sends each bat to its own
-- path (MovePath(GetWaypointPath())), but none had one, so they hovered about 20 yd up behind the room corners.
-- The paths are already in waypoint_data_script (387386 to 387389, one floor point per corner); this links each bat to its corner.
-- Needs a worldserver restart.
INSERT INTO world.creature_addon (guid, path_id) VALUES
(387377, 387386),
(387378, 387387),
(387379, 387388),
(387380, 387389);
