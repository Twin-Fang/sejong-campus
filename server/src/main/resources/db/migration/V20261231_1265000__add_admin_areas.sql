-- 관리자마다 쓸 수 있는 영역. 최고 관리자는 영역과 상관없이 모두 쓸 수 있고 한 명뿐이다
ALTER TABLE app_admin ADD COLUMN owner BOOLEAN NOT NULL DEFAULT false;
ALTER TABLE app_admin ADD COLUMN areas TEXT[] NOT NULL DEFAULT '{}';
CREATE UNIQUE INDEX uk_app_admin_owner ON app_admin (owner) WHERE owner;

-- 이미 등록한 관리자는 앱에서 하던 일을 그대로 할 수 있게 한다
UPDATE app_admin SET areas = '{REPORT,INQUIRY,MEMBER,CLUB,PROMOTION,APP}';
