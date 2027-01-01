-- 개발 DB 전용 시드(ADR 0008). 운영 DB에는 넣지 않는다.
-- 여러 번 실행해도 같은 결과가 되도록 고정 UUID와 ON CONFLICT를 쓴다.
INSERT INTO couples (id) VALUES ('0b6f5a52-7c1e-4d3a-9a8b-1c2d3e4f5a6b')
ON CONFLICT DO NOTHING;

-- 나: 6f1c2a4e-3b5d-4c7e-9f10-2a3b4c5d6e7f, 상대(수지): 7a2d3b5f-4c6e-4d8f-8a21-3b4c5d6e7f80
INSERT INTO users (id, couple_id, name) VALUES
  ('6f1c2a4e-3b5d-4c7e-9f10-2a3b4c5d6e7f', '0b6f5a52-7c1e-4d3a-9a8b-1c2d3e4f5a6b', '민수'),
  ('7a2d3b5f-4c6e-4d8f-8a21-3b4c5d6e7f80', '0b6f5a52-7c1e-4d3a-9a8b-1c2d3e4f5a6b', '수지')
ON CONFLICT DO NOTHING;

INSERT INTO questions (id, seq, content) VALUES
  ('a1000000-0000-4000-8000-000000000001', 1, '요즘 서로에게 가장 고마웠던 순간은 언제였나요?'),
  ('a1000000-0000-4000-8000-000000000002', 2, '처음 만난 날 상대의 첫인상은 어땠나요?'),
  ('a1000000-0000-4000-8000-000000000003', 3, '이번 주말에 함께 하고 싶은 일은?'),
  ('a1000000-0000-4000-8000-000000000004', 4, '상대가 가장 멋있어 보였던 순간을 떠올려 볼까요? 그때 어떤 기분이 들었는지도 함께 남겨 주세요.'),
  ('a1000000-0000-4000-8000-000000000005', 5, '우리만 아는 별명이나 말버릇이 있나요?')
ON CONFLICT DO NOTHING;
