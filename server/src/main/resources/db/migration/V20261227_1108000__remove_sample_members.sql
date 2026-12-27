-- 화면을 채우려고 넣은 예시 강의평, 족보와 가짜 회원(sample-1~8)을 지운다.
-- 누가 산 족보는 산 학생이 계속 받을 수 있게 남긴다. 판매자가 비면 판매는 멈춘다
WITH removed AS (
    DELETE FROM exam_material e USING member m
    WHERE m.id = e.seller_id AND m.student_id LIKE 'sample-%'
      AND NOT EXISTS (SELECT 1 FROM exam_purchase p WHERE p.material_id = e.id)
    RETURNING e.id
)
-- 저장소의 파일은 지운 파일을 정리하는 작업이 지운다
UPDATE stored_file f SET deleted_at = now(), kept = FALSE
FROM removed r WHERE f.purpose = 'EXAM_MATERIAL' AND f.target_id = r.id;

DELETE FROM member WHERE student_id LIKE 'sample-%';
