-- 학교 누리집의 안내 쪽을 나눈 조각. 쪽마다 다시 수집할 때 그 쪽의 조각을 통째로 바꾼다
CREATE TABLE school_page_chunk (
    url          TEXT        NOT NULL,
    chunk_index  INT         NOT NULL,
    title        TEXT        NOT NULL,
    content      TEXT        NOT NULL,
    embedding    VECTOR(768) NOT NULL,
    collected_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (url, chunk_index)
);
