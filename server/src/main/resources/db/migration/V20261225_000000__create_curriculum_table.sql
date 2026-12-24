-- 관리자가 올린 수강편람 정리 자료. 마지막에 올린 것을 쓰고, 없으면 서버에 든 curriculum.json을 쓴다
CREATE TABLE curriculum (
    id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    content     TEXT        NOT NULL,
    uploaded_by TEXT        NOT NULL,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);
