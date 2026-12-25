-- Adds Nakano-kun's steak and the "Un, oishii!" line, fills missing Korean texts,
-- refines a few strings, then publishes a new question bank version.
INSERT INTO questions (id, inmu, zh, ja, ko, en, source_locale, origin, explanation, sources, kana, romaji)
VALUES
  ('nakano-steak', 1, '明火烤肉', '直火焼きステーキ', '직화구이', 'Nakano-kun''s Steak', 'ja', '《职场淫猥白书9》中“大厨”中野君的得意之作', '{"ja":"『職場淫猥白書9』にて出張料理人・中野くんが披露した渾身のメインディッシュ。","zh-Hans":"出自《职场淫猥白书9》中“大厨”中野君的得意之作。","ko":"《직장 음란 백서 9》에서 출장 요리사 나카노 군이 선보인 회심의 메인 요리입니다.","en":"A legendary dish prepared by the \"professional\" private chef Nakano-kun in Shokuba Inwai Hakusho 9."}', '[]', 'じかびやきすてーき', 'Jikabiyaki suteeki'),
  ('un-oishii', 1, '嗯！OC！', 'うん、おいしい', '응, 맛있어!', 'Un, oishii!', 'ja', '《职场淫猥白书9》中品尝中野君牛排后的台词', '{"ja":"『職場淫猥白書9』で、出張料理人・中野くんのステーキを食べた人物の台詞。","zh-Hans":"出自《职场淫猥白书9》，是品尝“大厨”中野君做的牛排后的台词。","ko":"《직장 음란 백서 9》에서 출장 요리사 나카노 군의 스테이크를 먹은 인물이 한 대사입니다.","en":"The line spoken after tasting private chef Nakano-kun''s steak in Shokuba Inwai Hakusho 9."}', '["https://wiki.yjsnpi.nu/wiki/うん、おいしい！"]', 'うん、おいしい', 'Un, oishii!');

UPDATE questions SET ko = '맞아(편승)' WHERE id = 'sou-dayo' AND ko IS NULL;
UPDATE questions SET ko = '뒤틀림 없군.' WHERE id = 'billy-yugaminee' AND ko IS NULL;
UPDATE questions SET ko = '좋아, 기합이 들어갔군!',
  explanation = json_set(explanation, '$.ko', '영화 《아! 해군》에서 나왔습니다.')
WHERE id = 'gateway-to-glory-spirit' AND ko IS NULL;
UPDATE questions SET ko = '배짱이 두둑한데?' WHERE id = 'jie-youre-brave' AND ko IS NULL;
UPDATE questions SET ko = '왜 그렇게 소리를 질러!' WHERE id = 'pingwei-why-yelling' AND ko IS NULL;

UPDATE questions SET zh = '先来我家吧，我家有天台，要来晒太阳吗？' WHERE id = 'rooftop-tan';

-- Disclaimer: this line is associated with Inmu edits but is not from Inmu itself.
UPDATE questions SET explanation = json_set(explanation,
  '$.ja', '『機動戦士ガンダム 鉄血のオルフェンズ』第48話より。ニコニコ動画の「例のアレ」界隈で淫夢と深く結びついたが、淫夢本編ではない。',
  '$.zh-Hans', '出自《机动战士高达 铁血的奥尔芬斯》第48话。虽在例区常与淫梦二创深度联动，但本身并非淫梦本篇。',
  '$.ko', '《기동전사 건담 철혈의 오펀스》 제48화에서 나왔습니다. 니코동 ''그것(例のアレ)'' 카테고리에서 음몽과 자주 엮이지만 음몽 본편은 아닙니다.',
  '$.en', 'From episode 48 of Mobile Suit Gundam: Iron-Blooded Orphans. Often paired with Inmu memes in Niconico''s ''Rei no Are'' category, but not actually from Inmu.')
WHERE id = 'orga-keep-going';

INSERT INTO question_bank_versions (questions)
VALUES ((SELECT questions FROM question_bank_publishable));
