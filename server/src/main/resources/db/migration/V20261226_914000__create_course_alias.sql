-- 검색할 글을 견주기 좋은 모양으로 바꾼다. 띄어쓰기, 기호, 대소문자, 로마 숫자의 차이를 없앤다
-- 숫자 사이에는 빈칸을 하나 남겨 "아이폰 7 128GB"의 7과 128이 한 숫자가 되지 않게 한다
-- 시간표는 DB에 묻지 않고 메모리에서 찾아 SearchText.normalize가 같은 일을 한다. 한쪽을 고치면 다른 쪽도 고친다
CREATE FUNCTION search_text(value TEXT) RETURNS TEXT
LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE AS $$
  SELECT regexp_replace(regexp_replace(regexp_replace(regexp_replace(regexp_replace(regexp_replace(regexp_replace(
      lower(normalize(translate(value, 'ⅠⅡⅢⅣⅰⅱⅲⅳ', '12341234'), NFKC)),
      '(?<![a-z])iii(?![a-z])', '3', 'g'),
      '(?<![a-z])ii(?![a-z])', '2', 'g'),
      '(?<![a-z])iv(?![a-z])', '4', 'g'),
      '([가-힣][\s(-]*|[a-z]{2}\s+)i(?![a-z0-9''’-]|[/&][a-z])', '\11', 'g'),
      '(?<![a-z]|[a-z]\+)[+#]', ' ', 'g'),
      '[^a-z0-9+#|\u00c0-\u04ff\u1100-\u11ff\u3040-\u30ff\u4e00-\u9fff\uac00-\ud7a3]+', ' ', 'g'),
      '(?<![0-9]) | (?![0-9])', '', 'g')
$$;

-- 과목의 영어 이름과 줄임말. 줄임말이 없는 과목도 빈 목록으로 남겨 AI에 다시 묻지 않는다
CREATE TABLE course_alias (
    course_name TEXT        PRIMARY KEY,
    aliases     TEXT[]      NOT NULL,
    edited      BOOLEAN     NOT NULL DEFAULT FALSE,
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);
