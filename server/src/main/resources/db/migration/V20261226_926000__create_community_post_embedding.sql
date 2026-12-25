-- 게시판, 장터, 연구실 모집 글의 임베딩. 내용이나 임베딩 모델이 바뀌면 source_hash가 달라져 다시 만든다. embedding이 비어 있으면 만들다 실패한 글이다
CREATE TABLE community_post_embedding (
    post_id     UUID        PRIMARY KEY REFERENCES community_post (id) ON DELETE CASCADE,
    source_hash TEXT        NOT NULL,
    embedding   VECTOR(768),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);
