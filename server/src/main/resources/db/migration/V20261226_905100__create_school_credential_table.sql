-- 끊긴 학교 접속을 서버가 다시 잇는 데 쓰는 포털 비밀번호. 암호문만 두고 푸는 키는 서버 설정에 있다
CREATE TABLE school_credential (
    member_id  UUID PRIMARY KEY REFERENCES member (id) ON DELETE CASCADE,
    ciphertext BYTEA       NOT NULL,
    nonce      BYTEA       NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL
);
