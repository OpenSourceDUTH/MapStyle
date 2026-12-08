-- The enclosing tennis area (1446489078) overlaps the two individual courts.
INSERT INTO map.pitch_marking_specs (area_id, sport, note)
VALUES
    (321799824, 'tennis', 'Kavala campus individual tennis court'),
    (321799825, 'tennis', 'Kavala campus individual tennis court'),
    (1365036405, 'soccer', 'Kavala campus asphalt soccer pitch'),
    (1375675987, 'basketball', 'Kavala campus basketball court'),
    (1375675996, 'volleyball', 'Kavala campus volleyball court'),
    (1375675998, 'beachvolleyball', 'Kavala campus beach volleyball court'),
    (1376431561, 'soccer', 'Kavala campus grass soccer pitch inside the track')
ON CONFLICT (area_id) DO NOTHING;
