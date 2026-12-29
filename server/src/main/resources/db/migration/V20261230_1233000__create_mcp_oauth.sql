-- 학생이 쓰는 AI 앱을 세종캠퍼스에 연결하는 OAuth. 앞의 두 표는 Spring Security Authorization Server가 정한 모양이고, 끝에 우리가 쓰는 칸을 더했다.
-- 등록된 앱. 누구나 등록할 수 있어 client_name은 믿을 수 없는 값이다
CREATE TABLE oauth2_registered_client (
    id                            VARCHAR(100) PRIMARY KEY,
    client_id                     VARCHAR(100) NOT NULL UNIQUE,
    client_id_issued_at           TIMESTAMPTZ  NOT NULL DEFAULT now(),
    client_secret                 VARCHAR(200),
    client_secret_expires_at      TIMESTAMPTZ,
    client_name                   VARCHAR(200) NOT NULL,
    client_authentication_methods VARCHAR(1000) NOT NULL,
    authorization_grant_types     VARCHAR(1000) NOT NULL,
    redirect_uris                 TEXT,
    post_logout_redirect_uris     TEXT,
    scopes                        VARCHAR(1000) NOT NULL,
    client_settings               VARCHAR(2000) NOT NULL,
    token_settings                VARCHAR(2000) NOT NULL,
    last_allowed_at               TIMESTAMPTZ
);

-- 학생이 허용한 연결 하나. access_token_value가 비어 있으면 아직 허용하는 중이다. 토큰과 코드는 SHA-256으로 바꿔 넣는다.
-- member_id는 라이브러리가 적은 principal_name에서 얻어, 탈퇴하면 연결도 함께 지워지게 한다
CREATE TABLE oauth2_authorization (
    id                            VARCHAR(100) PRIMARY KEY,
    registered_client_id          VARCHAR(100) NOT NULL REFERENCES oauth2_registered_client (id) ON DELETE CASCADE,
    principal_name                VARCHAR(200) NOT NULL,
    authorization_grant_type      VARCHAR(100) NOT NULL,
    authorized_scopes             VARCHAR(1000),
    attributes                    TEXT,
    state                         VARCHAR(500),
    authorization_code_value      TEXT,
    authorization_code_issued_at  TIMESTAMPTZ,
    authorization_code_expires_at TIMESTAMPTZ,
    authorization_code_metadata   TEXT,
    access_token_value            TEXT,
    access_token_issued_at        TIMESTAMPTZ,
    access_token_expires_at       TIMESTAMPTZ,
    access_token_metadata         TEXT,
    access_token_type             VARCHAR(100),
    access_token_scopes           VARCHAR(1000),
    oidc_id_token_value           TEXT,
    oidc_id_token_issued_at       TIMESTAMPTZ,
    oidc_id_token_expires_at      TIMESTAMPTZ,
    oidc_id_token_metadata        TEXT,
    refresh_token_value           TEXT,
    refresh_token_issued_at       TIMESTAMPTZ,
    refresh_token_expires_at      TIMESTAMPTZ,
    refresh_token_metadata        TEXT,
    user_code_value               TEXT,
    user_code_issued_at           TIMESTAMPTZ,
    user_code_expires_at          TIMESTAMPTZ,
    user_code_metadata            TEXT,
    device_code_value             TEXT,
    device_code_issued_at         TIMESTAMPTZ,
    device_code_expires_at        TIMESTAMPTZ,
    device_code_metadata          TEXT,
    member_id                     UUID        NOT NULL GENERATED ALWAYS AS (CAST(principal_name AS uuid)) STORED REFERENCES member (id) ON DELETE CASCADE,
    created_at                    TIMESTAMPTZ NOT NULL DEFAULT now(),
    last_used_at                  TIMESTAMPTZ
);
CREATE INDEX idx_oauth2_authorization_client ON oauth2_authorization (registered_client_id);
CREATE INDEX idx_oauth2_authorization_member ON oauth2_authorization (member_id);
CREATE INDEX idx_oauth2_authorization_state ON oauth2_authorization (state);
CREATE INDEX idx_oauth2_authorization_code ON oauth2_authorization (authorization_code_value);
CREATE INDEX idx_oauth2_authorization_access ON oauth2_authorization (access_token_value);
CREATE INDEX idx_oauth2_authorization_refresh ON oauth2_authorization (refresh_token_value);

-- 이미 새것으로 바꾼 refresh 토큰. 다시 쓰이면 새어 나간 것으로 보고 그 연결을 끊는다
CREATE TABLE oauth2_used_refresh_token (
    token_value      TEXT PRIMARY KEY,
    authorization_id VARCHAR(100) NOT NULL REFERENCES oauth2_authorization (id) ON DELETE CASCADE,
    used_at          TIMESTAMPTZ  NOT NULL DEFAULT now()
);
CREATE INDEX idx_oauth2_used_refresh_token_authorization ON oauth2_used_refresh_token (authorization_id);

-- 같은 코드나 refresh 토큰을 서버 두 대가 동시에 처리하지 않게 잠시 맡아 두는 표시
CREATE TABLE oauth2_token_claim (
    key        VARCHAR(100) PRIMARY KEY,
    expires_at TIMESTAMPTZ NOT NULL
);

-- 등록, 토큰, 도구를 정해진 시간 동안 몇 번 불렀는지
CREATE TABLE mcp_request_count (
    key          VARCHAR(120) PRIMARY KEY,
    window_start TIMESTAMPTZ NOT NULL,
    count        INT         NOT NULL
);
