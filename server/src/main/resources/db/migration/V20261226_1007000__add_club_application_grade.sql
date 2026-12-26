-- 신청할 때 고른 권한. 권한을 고르기 전에 낸 신청과 배포하는 동안 이전 서버가 넣는 신청은 비어 있고 role에 적은 글이 있다
ALTER TABLE club_application ADD COLUMN grade VARCHAR(20);
