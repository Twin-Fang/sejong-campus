-- 올린 족보 파일 안의 구매 코드에서 읽은 구매. 산 학생이 탈퇴하면 구매 기록이 지워져서 참조를 걸지 않는다
ALTER TABLE stored_file ADD COLUMN exam_purchase_id UUID;
-- 다른 족보와 내용을 비교한 때. 비어 있으면 아직 비교하지 않았다
ALTER TABLE stored_file ADD COLUMN fingerprinted_at TIMESTAMPTZ;
CREATE INDEX idx_stored_file_exam_sha256 ON stored_file (sha256) WHERE purpose = 'EXAM_MATERIAL';

-- 이미 있는 족보를 다시 올리려다 막힌 기록
CREATE TABLE exam_block (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    file_id     UUID         NOT NULL UNIQUE REFERENCES stored_file (id) ON DELETE CASCADE,
    member_id   UUID         NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    course_name VARCHAR(100) NOT NULL,
    -- 같은 족보. 코드만 읽었고 구매 기록이 지워졌으면 비어 있다
    source_id   UUID         REFERENCES exam_material (id) ON DELETE SET NULL,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    handled_at  TIMESTAMPTZ,
    handled_by  VARCHAR(255),
    -- 문제없음으로 처리해 그 학생이 같은 파일을 올릴 수 있다
    allowed     BOOLEAN      NOT NULL DEFAULT false
);
CREATE INDEX idx_exam_block_member ON exam_block (member_id);
CREATE INDEX idx_exam_block_source ON exam_block (source_id);

-- 쪽마다 그림과 글자를 줄인 값(256비트). 글자가 적거나 그림 파일이면 text_hash가 비어 있다
CREATE TABLE exam_page_hash (
    file_id    UUID    NOT NULL REFERENCES stored_file (id) ON DELETE CASCADE,
    page       INTEGER NOT NULL,
    image_hash BYTEA   NOT NULL,
    text_hash  BYTEA,
    PRIMARY KEY (file_id, page)
);

-- 다른 학생이 먼저 올린 족보와 내용이 비슷한 족보
CREATE TABLE exam_similarity (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    material_id   UUID        NOT NULL REFERENCES exam_material (id) ON DELETE CASCADE,
    source_id     UUID        NOT NULL REFERENCES exam_material (id) ON DELETE CASCADE,
    similar_pages INTEGER     NOT NULL,
    -- 관리자가 나란히 볼 처음 비슷한 쪽
    file_id       UUID        NOT NULL,
    page          INTEGER     NOT NULL,
    source_file_id UUID       NOT NULL,
    source_page   INTEGER     NOT NULL,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    handled_at    TIMESTAMPTZ,
    UNIQUE (material_id, source_id)
);
CREATE INDEX idx_exam_similarity_source ON exam_similarity (source_id);
