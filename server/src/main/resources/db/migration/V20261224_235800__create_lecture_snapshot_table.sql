-- 학교에서 마지막으로 받은 학기별 개설 강의. 학교에 연결하지 못할 때 쓴다
CREATE TABLE lecture_snapshot (
    term       VARCHAR(7)  PRIMARY KEY,
    lectures   JSONB       NOT NULL,
    fetched_at TIMESTAMPTZ NOT NULL
);
