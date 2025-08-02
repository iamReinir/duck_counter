create table config (
    config_key text primary key,
    config_value text,
    created_at TEXT DEFAULT (datetime('now'))
);

insert into config(config_key, config_value, created_at) values 
    ('CAM_URL', 'http://192.168.110.247:4747/video', '2025-07-23 01:33:30');

insert into config(config_key, config_value, created_at) values
    ('FOOTAGE_SECTION_LENGTH_MIN', '60', '2025-07-23 01:33:30');

insert into config(config_key, config_value, created_at) values
    ('FOOTAGE_MAX_AGE_HOUR', '48', '2025-07-23 01:33:30');