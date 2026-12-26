-- 학생과 동아리가 올리는 교내 소식. 승인해야 보인다. club_id가 있으면 동아리 이름으로, 없으면 member_id의 이름으로 올린 것이다.
-- 둘 다 비어 있으면 관리자가 세종캠퍼스 이름으로 만든 소식이다. 본인 이름으로 올린 소식은 탈퇴할 때 서버가 먼저 지운다.
-- 포스터는 stored_file(purpose STUDENT_NEWS_POSTER)에 있고 순서는 poster_ids를 따른다
CREATE TABLE student_news (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    member_id     UUID          REFERENCES member (id) ON DELETE SET NULL,
    club_id       UUID          REFERENCES club (id) ON DELETE CASCADE,
    status        VARCHAR(20)   NOT NULL,
    kind          VARCHAR(20)   NOT NULL,
    title         VARCHAR(60)   NOT NULL,
    starts_at     TIMESTAMPTZ   NOT NULL,
    ends_at       TIMESTAMPTZ   NOT NULL,
    place         VARCHAR(100),
    description   VARCHAR(1000) NOT NULL,
    link_url      VARCHAR(500),
    poster_ids    UUID[]        NOT NULL,
    -- 돌려보내거나 관리자가 내린 까닭. 올린 사람이 직접 내렸으면 비어 있다
    reason        VARCHAR(200),
    -- 관리자가 본 뒤에 내용이 바뀌면 승인되지 않게 한다
    version       BIGINT        NOT NULL DEFAULT 0,
    applied_at    TIMESTAMPTZ   NOT NULL DEFAULT now(),
    created_at    TIMESTAMPTZ   NOT NULL DEFAULT now(),
    -- 지운 뒤 90일 동안 관리자만 보고 되돌릴 수 있다. 까닭은 관리자가 지웠을 때만 있다
    deleted_at    TIMESTAMPTZ,
    delete_reason VARCHAR(200),
    CHECK (ends_at > starts_at),
    CHECK (cardinality(poster_ids) BETWEEN 1 AND 5)
);
CREATE INDEX idx_student_news_live ON student_news (ends_at) WHERE status = 'APPROVED' AND deleted_at IS NULL;
CREATE INDEX idx_student_news_member ON student_news (member_id, created_at);
CREATE INDEX idx_student_news_club ON student_news (club_id);

-- 올라간 소식을 고친 내용. 승인하면 student_news로 옮기고 지운다. reason이 있으면 돌려보낸 것이다
CREATE TABLE student_news_edit (
    news_id     UUID PRIMARY KEY REFERENCES student_news (id) ON DELETE CASCADE,
    member_id   UUID          REFERENCES member (id) ON DELETE SET NULL,
    kind        VARCHAR(20)   NOT NULL,
    title       VARCHAR(60)   NOT NULL,
    starts_at   TIMESTAMPTZ   NOT NULL,
    ends_at     TIMESTAMPTZ   NOT NULL,
    place       VARCHAR(100),
    description VARCHAR(1000) NOT NULL,
    link_url    VARCHAR(500),
    poster_ids  UUID[]        NOT NULL,
    reason      VARCHAR(200),
    applied_at  TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CHECK (ends_at > starts_at),
    CHECK (cardinality(poster_ids) BETWEEN 1 AND 5)
);
CREATE INDEX idx_student_news_edit_member ON student_news_edit (member_id);

CREATE TABLE student_news_save (
    news_id    UUID        NOT NULL REFERENCES student_news (id) ON DELETE CASCADE,
    member_id  UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (news_id, member_id)
);
CREATE INDEX idx_student_news_save_member ON student_news_save (member_id, created_at DESC);

-- 신고한 학생이 탈퇴해도 신고는 남긴다
CREATE TABLE student_news_report (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    news_id    UUID        NOT NULL REFERENCES student_news (id) ON DELETE CASCADE,
    member_id  UUID        REFERENCES member (id) ON DELETE SET NULL,
    reason     VARCHAR(20) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    handled_at TIMESTAMPTZ,
    handled_by VARCHAR(255),
    UNIQUE (news_id, member_id)
);
CREATE INDEX idx_student_news_report_member ON student_news_report (member_id);
