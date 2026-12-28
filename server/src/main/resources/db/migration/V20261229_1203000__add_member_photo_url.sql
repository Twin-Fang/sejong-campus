-- 올린 프로필 사진의 주소. 사진은 stored_file(purpose PROFILE_PHOTO)에 있고, 비어 있으면 avatar의 캐릭터를 보인다
ALTER TABLE member ADD COLUMN photo_url VARCHAR(100);
