-- Local lane specifications are keyed by the imported OSM area ID.
-- A refresh replaces the imported rows while keeping these specifications.
CREATE TABLE IF NOT EXISTS map.running_track_overrides (
    area_id bigint PRIMARY KEY,
    lane_count smallint NOT NULL CHECK (lane_count BETWEEN 1 AND 12),
    note text NOT NULL
);

CREATE OR REPLACE VIEW basemap.running_track_lanes AS
WITH tracks AS (
    SELECT l.area_id, ST_Transform(l.geom, 2100) AS geom_m,
           COALESCE(o.lane_count, 8) AS lane_count
    FROM basemap.land l
    LEFT JOIN map.running_track_overrides o USING (area_id)
    WHERE l.leisure = 'track'
      AND (o.area_id IS NOT NULL OR l.tags->>'sport' IN ('running', 'athletics'))
), lanes AS (
    SELECT t.area_id, n.lane_no,
           ST_Buffer(t.geom_m, -n.lane_no * 1.22, 'join=round') AS lane_polygon
    FROM tracks t
    CROSS JOIN LATERAL generate_series(1, t.lane_count) AS n(lane_no)
)
SELECT lanes.area_id, lanes.lane_no,
       ST_Transform(ST_ExteriorRing(part.geom), 4326) AS geom
FROM lanes
CROSS JOIN LATERAL ST_Dump(lanes.lane_polygon) AS part
WHERE GeometryType(part.geom) = 'POLYGON';

GRANT SELECT ON basemap.running_track_lanes TO maps;
