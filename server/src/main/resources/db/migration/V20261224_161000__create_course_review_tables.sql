CREATE TABLE course_review (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    member_id     UUID         NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    course_number VARCHAR(20)  NOT NULL,
    course_name   VARCHAR(100) NOT NULL,
    instructor    VARCHAR(50)  NOT NULL,
    rating        INTEGER      NOT NULL CHECK (rating BETWEEN 1 AND 5),
    workload      VARCHAR(20)  NOT NULL,
    exam          VARCHAR(20)  NOT NULL,
    content       VARCHAR(500) NOT NULL,
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    hidden_at     TIMESTAMPTZ,
    hidden_by     VARCHAR(255),
    UNIQUE (member_id, course_number)
);

CREATE INDEX idx_course_review_course ON course_review (course_number, instructor, created_at DESC);

CREATE TABLE course_review_like (
    review_id  UUID        NOT NULL REFERENCES course_review (id) ON DELETE CASCADE,
    member_id  UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    PRIMARY KEY (review_id, member_id)
);

CREATE TABLE course_review_report (
    review_id  UUID         NOT NULL REFERENCES course_review (id) ON DELETE CASCADE,
    member_id  UUID         NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    reason     VARCHAR(200) NOT NULL,
    created_at TIMESTAMPTZ  NOT NULL DEFAULT now(),
    handled_at TIMESTAMPTZ,
    PRIMARY KEY (review_id, member_id)
);

-- 같은 일로 보상을 두 번 주지 않게 남긴다. 회수한 보상은 amount가 0이다
CREATE TABLE credit_reward (
    member_id  UUID         NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    reward_key VARCHAR(150) NOT NULL,
    type       VARCHAR(255) NOT NULL,
    amount     INTEGER      NOT NULL,
    created_at TIMESTAMPTZ  NOT NULL DEFAULT now(),
    PRIMARY KEY (member_id, reward_key)
);
