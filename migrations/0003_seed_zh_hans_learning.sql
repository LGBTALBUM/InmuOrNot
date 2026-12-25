-- Five local zh-Hans rounds marked honest, with 50 answers and 44 correct.
-- Seed overall accuracy for Simplified Chinese before live item counts exist.
WITH pilot(question_id, total, correct) AS (
  VALUES
    ('student-24', 1, 1),
    ('yarimasu-nee', 1, 0),
    ('akushiro', 3, 3),
    ('sou-dayo', 1, 1),
    ('hakkiri', 1, 1),
    ('no-idea-anymore', 1, 0),
    ('right-here', 2, 2),
    ('come-in', 2, 2),
    ('thanks-eggplant', 1, 1),
    ('jlpt-walk', 2, 2),
    ('commando-waiting', 2, 1),
    ('no-problem', 1, 1),
    ('remove-dolphin', 1, 1),
    ('battle-dome', 3, 3),
    ('mou-ee-desho', 1, 0),
    ('change-the-world', 1, 1),
    ('orga-keep-going', 1, 1),
    ('not-the-meeting-room', 2, 2),
    ('already-dead', 2, 2),
    ('gateway-to-glory-spirit', 1, 1),
    ('jie-youre-brave', 1, 1),
    ('billy-yugaminee', 2, 2),
    ('shuzo-dont-give-up', 3, 3),
    ('brought-iced-tea', 1, 1),
    ('cant-sell-this', 3, 2),
    ('mur-hold-it', 3, 3),
    ('to-some-extent', 1, 1),
    ('okano-shita', 1, 1),
    ('meet-coming-up', 3, 2),
    ('van-fuck-you', 1, 1),
    ('lockerroom-wrong-door', 1, 1)
),
item_counters(key, value) AS (
  SELECT question_id || ':total', total FROM pilot
  UNION ALL
  SELECT question_id || ':correct', correct FROM pilot
)
INSERT INTO learning (locale, counters)
VALUES ('zh-Hans', (SELECT json_group_object(key, value) FROM item_counters))
ON CONFLICT (locale) DO UPDATE SET counters = json_patch(learning.counters, excluded.counters)
WHERE NOT EXISTS (
  SELECT 1 FROM json_each(learning.counters) WHERE key GLOB '*:total'
);
