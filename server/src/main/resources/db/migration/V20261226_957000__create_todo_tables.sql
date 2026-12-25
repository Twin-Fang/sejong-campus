-- 할 일을 처음 연 회원. 이 줄을 만들 때 첫 분류도 함께 만들고, 분류를 바꾸는 동안 이 줄을 잠근다
CREATE TABLE todo_setting (
    member_id      UUID PRIMARY KEY REFERENCES member (id) ON DELETE CASCADE,
    -- 집현캠퍼스의 과제와 영상 마감을 함께 볼지
    show_deadlines BOOLEAN NOT NULL DEFAULT TRUE
);

-- tone은 앱과 웹이 함께 쓰는 색 번호(0~4)다
CREATE TABLE todo_category (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    member_id       UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    name            VARCHAR(20) NOT NULL,
    tone            INT         NOT NULL,
    friends_visible BOOLEAN     NOT NULL DEFAULT FALSE,
    position        INT         NOT NULL
);
CREATE INDEX idx_todo_category_member ON todo_category (member_id);

-- 반복은 날짜마다 줄을 만들지 않고 규칙 하나로 둔다. repeat_days는 월요일이 1, 일요일이 64인 비트의 합이고, 0이면 한 번만 한다.
-- end_date는 마지막 날이다. 한 번만 하면 start_date와 같고, 끝나지 않은 반복이면 비어 있다.
-- 반복을 중간에 고치면 줄이 나뉘고, 나뉜 줄은 series_id가 같다
CREATE TABLE todo (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    series_id   UUID         NOT NULL DEFAULT gen_random_uuid(),
    category_id UUID         NOT NULL REFERENCES todo_category (id) ON DELETE CASCADE,
    content     VARCHAR(100) NOT NULL,
    start_date  DATE         NOT NULL,
    end_date    DATE,
    repeat_days INT          NOT NULL,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now()
);
CREATE INDEX idx_todo_category ON todo (category_id, start_date);
CREATE INDEX idx_todo_series ON todo (series_id);

-- 한 날
CREATE TABLE todo_done (
    todo_id UUID NOT NULL REFERENCES todo (id) ON DELETE CASCADE,
    day     DATE NOT NULL,
    PRIMARY KEY (todo_id, day)
);

-- 반복에서 이 날만 지운 날
CREATE TABLE todo_skip (
    todo_id UUID NOT NULL REFERENCES todo (id) ON DELETE CASCADE,
    day     DATE NOT NULL,
    PRIMARY KEY (todo_id, day)
);

-- 친구의 응원. 한 것에만 남기므로 체크를 풀면 함께 지워진다
CREATE TABLE todo_cheer (
    todo_id   UUID NOT NULL,
    day       DATE NOT NULL,
    member_id UUID NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    PRIMARY KEY (todo_id, day, member_id),
    FOREIGN KEY (todo_id, day) REFERENCES todo_done (todo_id, day) ON UPDATE CASCADE ON DELETE CASCADE
);
CREATE INDEX idx_todo_cheer_member ON todo_cheer (member_id);
