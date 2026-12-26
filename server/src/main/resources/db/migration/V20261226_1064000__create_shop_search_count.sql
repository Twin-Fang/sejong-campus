-- 앱이 부탁해 서버가 카카오맵에서 가게를 찾은 횟수. 회원마다 오늘과 이번 1분만 세고, 무엇을 찾았는지는 남기지 않는다
CREATE TABLE shop_search_count (
    member_id    UUID PRIMARY KEY REFERENCES member (id) ON DELETE CASCADE,
    day          DATE        NOT NULL,
    day_count    INT         NOT NULL,
    minute       TIMESTAMPTZ NOT NULL,
    minute_count INT         NOT NULL
);
