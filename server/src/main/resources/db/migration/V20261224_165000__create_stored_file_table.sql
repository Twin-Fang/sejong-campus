-- 파일 자체는 저장소에 있고 여기에는 바뀌지 않는 값만 둔다. 저장 폴더와 주소의 도메인은 설정에서 정한다
CREATE TABLE stored_file (
    id            UUID PRIMARY KEY,
    -- 탈퇴해도 다른 기능에 연결된 파일의 기록은 남긴다
    owner_id      UUID         REFERENCES member (id) ON DELETE SET NULL,
    purpose       VARCHAR(40)  NOT NULL,
    storage_key   VARCHAR(200) NOT NULL UNIQUE,
    original_name VARCHAR(255) NOT NULL,
    file_type     VARCHAR(10)  NOT NULL,
    size_bytes    BIGINT       NOT NULL,
    sha256        CHAR(64)     NOT NULL,
    -- 파일을 쓰는 글이나 소개의 id. 비어 있으면 올리기만 하고 아직 쓰지 않은 파일이다
    target_id     UUID,
    sort_order    INTEGER      NOT NULL DEFAULT 0,
    -- 지우기로 한 때와 저장소에서 실제로 지운 때
    deleted_at    TIMESTAMPTZ,
    purged_at     TIMESTAMPTZ,
    created_at    TIMESTAMPTZ  NOT NULL,
    updated_at    TIMESTAMPTZ  NOT NULL
);
CREATE INDEX idx_stored_file_target ON stored_file (purpose, target_id, sort_order) WHERE deleted_at IS NULL;
CREATE INDEX idx_stored_file_owner ON stored_file (owner_id, created_at);
CREATE INDEX idx_stored_file_unpurged ON stored_file (created_at) WHERE purged_at IS NULL AND (target_id IS NULL OR deleted_at IS NOT NULL);
