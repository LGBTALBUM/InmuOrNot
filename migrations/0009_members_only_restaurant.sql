INSERT INTO questions (id, inmu, zh, ja, ko, en, zh_tw, ca_es, source_locale, origin, explanation, kana, romaji)
VALUES (
  'members-only-restaurant-yada', 1,
  '鸭蛋摸鸭蛋，牡蛎摸牡蛎',
  'やだもーやだ、無理もー無理',
  'Yada mooo yada, muri mooo muri.',
  'Yada mooo yada, muri mooo muri.',
  '鴨蛋摸鴨蛋，牡蠣摸牡蠣',
  'Yada mooo yada, muri mooo muri.',
  'ja',
  'BLACK HOLE 8 糞喰漢「糞尿レストランへようこそ」',
  json_object(
    'zh-Hans', '出自《BLACK HOLE 8 糞喰漢》的「会员制餐厅」一段。',
    'zh-TW', '出自《BLACK HOLE 8 糞喰漢》的「會員制餐廳」一段。',
    'ja', '『BLACK HOLE 8 糞喰漢』の「糞尿レストランへようこそ」より。',
    'ko', '『BLACK HOLE 8 糞喰漢』의 회원제 식당 장면에서 나온 대사.',
    'en', 'From the members-only restaurant segment of BLACK HOLE 8 糞喰漢.',
    'ca-ES', 'De l’escena del restaurant exclusiu per a socis de BLACK HOLE 8 糞喰漢.'
  ),
  'やだもーやだ、むりもーむり',
  'Yada mooo yada, muri mooo muri.'
);

INSERT INTO question_bank_versions (questions)
VALUES ((SELECT questions FROM question_bank_publishable));

UPDATE question_contributions
SET status = 'added'
WHERE status = 'pending'
  AND submitted_at = '2026-12-25 11:58:12'
  AND ja = 'やだもーやだ、無理も無理'
  AND zh_tw = '鴨蛋摸鴨蛋，牡蠣摸牡蠣';
