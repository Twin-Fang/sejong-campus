-- 사용하는 날 아침에 사용허가서를 챙기라고 알릴 강의실 예약. 알리거나 그날이 지나면 지운다
CREATE TABLE classroom_reservation (
    member_id  UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    number     VARCHAR(50) NOT NULL,
    building   VARCHAR(100) NOT NULL,
    room       VARCHAR(100) NOT NULL,
    use_date   DATE        NOT NULL,
    start_time TIME        NOT NULL,
    end_time   TIME        NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (member_id, number)
);
CREATE INDEX idx_classroom_reservation_use_date ON classroom_reservation (use_date);
