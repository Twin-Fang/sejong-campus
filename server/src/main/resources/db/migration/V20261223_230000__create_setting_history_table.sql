CREATE TABLE setting_history (
    id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    setting_key   VARCHAR(100) NOT NULL,
    setting_value TEXT,
    changed_at    TIMESTAMPTZ,
    changed_by    VARCHAR(255)
);

CREATE INDEX idx_setting_history_key ON setting_history (setting_key, id);
