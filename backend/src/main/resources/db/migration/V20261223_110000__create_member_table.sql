CREATE TABLE member (
    id UUID PRIMARY KEY,
    student_id VARCHAR(255) NOT NULL UNIQUE,
    name VARCHAR(255) NOT NULL,
    department VARCHAR(255),
    grade VARCHAR(255),
    interests VARCHAR(255)[] NOT NULL DEFAULT '{}',
    created_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL
);
