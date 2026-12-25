-- Initial question data comes from data/questions.json. See data/LICENSE.md.
CREATE TABLE questions (
  id TEXT PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^a-z0-9_-]*'),
  inmu INTEGER NOT NULL CHECK (inmu IN (0, 1)),
  zh TEXT CHECK (zh IS NULL OR length(trim(zh)) > 0),
  ja TEXT CHECK (ja IS NULL OR length(trim(ja)) > 0),
  ko TEXT CHECK (ko IS NULL OR length(trim(ko)) > 0),
  en TEXT CHECK (en IS NULL OR length(trim(en)) > 0),
  source_locale TEXT NOT NULL DEFAULT 'ja' CHECK (source_locale IN ('zh-Hans', 'ja', 'ko', 'en')),
  origin TEXT NOT NULL CHECK (length(trim(origin)) > 0),
  explanation TEXT NOT NULL DEFAULT '{}' CHECK (json_type(explanation) = 'object'),
  sources TEXT NOT NULL DEFAULT '[]' CHECK (json_type(sources) = 'array'),
  kana TEXT,
  romaji TEXT,
  enabled INTEGER NOT NULL DEFAULT 1 CHECK (enabled IN (0, 1)),
  CHECK (CASE source_locale
    WHEN 'zh-Hans' THEN zh
    WHEN 'ja' THEN ja
    WHEN 'ko' THEN ko
    WHEN 'en' THEN en
  END IS NOT NULL)
) STRICT;

CREATE TABLE question_bank_versions (
  revision INTEGER PRIMARY KEY AUTOINCREMENT,
  questions TEXT NOT NULL CHECK (json_type(questions) = 'array'),
  published_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
) STRICT;

CREATE VIEW question_bank_publishable AS
SELECT json_group_array(json_object(
  'id', id,
  'inmu', json(CASE inmu WHEN 1 THEN 'true' ELSE 'false' END),
  'text', json_object('zh-Hans', zh, 'ja', ja, 'ko', ko, 'en', en),
  'sourceLocale', source_locale,
  'origin', origin,
  'explanation', json(explanation),
  'kana', kana,
  'romaji', romaji
) ORDER BY id) AS questions
FROM questions
WHERE enabled = 1
HAVING count(zh) FILTER (WHERE inmu = 1) >= 5 AND count(zh) FILTER (WHERE inmu = 0) >= 5
   AND count(ja) FILTER (WHERE inmu = 1) >= 5 AND count(ja) FILTER (WHERE inmu = 0) >= 5
   AND count(ko) FILTER (WHERE inmu = 1) >= 5 AND count(ko) FILTER (WHERE inmu = 0) >= 5
   AND count(en) FILTER (WHERE inmu = 1) >= 5 AND count(en) FILTER (WHERE inmu = 0) >= 5
   AND count(zh) = count(DISTINCT zh) AND count(ja) = count(DISTINCT ja)
   AND count(ko) = count(DISTINCT ko) AND count(en) = count(DISTINCT en);

INSERT INTO questions (id, inmu, zh, ja, ko, en, source_locale, origin, explanation, sources, kana, romaji)
VALUES
  ('student-24', 1, '24岁，是学生。', '24歳、学生です。', '24세, 학생입니다', 'I''m 24. I''m a student.', 'ja', '《ザ・フェチ Vol.3》和《変態面接官 SUPER S 17》的野兽先辈面试', '{"ja":"『ザ・フェチ Vol.3』と『変態面接官 SUPER S 17』の野獣先輩の面接より。","zh-Hans":"出自《ザ・フェチ Vol.3》和《変態面接官 SUPER S 17》的野兽先辈面试。","ko":"《ザ・フェチ Vol.3》와 《変態面接官 SUPER S 17》의 야수 선배 면접에서 나왔습니다.","en":"From Yajū Senpai’s interviews in The Fetish Vol. 3 and Hentai Mensetsukan SUPER S 17."}', '["https://wiki.yjsnpi.nu/wiki/24歳、学生です"]', 'にじゅうよんさい、がくせいです。', 'Nijuuyonsai, gakusei desu.'),
  ('yarimasu-nee', 1, '压力马斯内！', 'やりますねぇ！', '야리마스네!', 'Yeah, I do!', 'ja', '野兽先辈在《Discovery》第六号的问答', '{"ja":"『Discovery』第6号の野獣先輩のインタビューより。","zh-Hans":"出自野兽先辈在《Discovery》第六号的问答。","ko":"《Discovery》 제6호의 야수 선배 인터뷰에서 나왔습니다.","en":"From Yajū Senpai’s interview in Discovery No. 6."}', '["https://wiki.yjsnpi.nu/wiki/やりますねぇ！"]', 'やりますねぇ！', 'Yarimasu nee!'),
  ('rooftop-tan', 1, '不来晒一发吗？', 'まずうちさぁ、屋上…あんだけど、焼いてかない？', '일단 우리집 말야 옥상 있는데 선탠하고 갈래?', 'So, I''ve got a rooftop at my place… want to get some sun?', 'ja', '《真夏の夜の淫夢》第4章', '{"ja":"『真夏の夜の淫夢』第4章より。","zh-Hans":"出自《真夏の夜の淫夢》第4章。","ko":"《한여름 밤의 음몽》 제4장에서 나왔습니다.","en":"From chapter 4 of A Midsummer Night’s Lewd Dream."}', '["https://wiki.yjsnpi.nu/wiki/まずうちさぁ、屋上…あんだけど、焼いてかない？"]', 'まずうちさぁ、おくじょう…あんだけど、やいてかない？', 'Mazu uchi saa, okujou... an dakedo, yaite kanai?'),
  ('akushiro', 1, '快点啊', 'あくしろよ。', '빨리 하라고', 'Hurry up.', 'ja', '《真夏の夜の淫夢》第1章', '{"ja":"『真夏の夜の淫夢』第1章より。","zh-Hans":"出自《真夏の夜の淫夢》第1章。","ko":"《한여름 밤의 음몽》 제1장에서 나왔습니다.","en":"From chapter 1 of A Midsummer Night’s Lewd Dream."}', '["https://wiki.yjsnpi.nu/wiki/あくしろよ"]', 'あくしろよ。', 'Aku shiro yo.'),
  ('sou-dayo', 1, '就是啊（便乘）', 'そうだよ（便乗）', NULL, 'Yeah, exactly (piling on).', 'ja', '《誘惑のラビリンス》第3章', '{"ja":"『誘惑のラビリンス』第3章より。","zh-Hans":"出自《誘惑のラビリンス》第3章。","ko":"《유혹의 라비린스》 제3장에서 나왔습니다.","en":"From chapter 3 of Labyrinth of Temptation."}', '["https://wiki.yjsnpi.nu/wiki/そうだよ（便乗）","https://wiki.yjsnpi.nu/wiki/何で見る必要なんかあるんですか（正論）"]', 'そうだよ（びんじょう）', 'Sou da yo (binjou).'),
  ('number-114514', 1, '114514', '114514', '114514', '114514', 'ja', '《真夏の夜の淫夢》第4章', '{"ja":"『真夏の夜の淫夢』第4章より。","zh-Hans":"出自《真夏の夜の淫夢》第4章。","ko":"《한여름 밤의 음몽》 제4장에서 나왔습니다.","en":"From chapter 4 of A Midsummer Night’s Lewd Dream."}', '["https://wiki.yjsnpi.nu/wiki/いいよ、来いよ！胸にかけて！胸に！"]', NULL, NULL),
  ('good-times-arrive', 1, '好时代，来临力！', '良い世、来いよ！', '좋은 세상이여, 오너라.', 'The good times are here!', 'ja', '《真夏の夜の淫夢》第4章「いいよ、来いよ！」的衍生梗', '{"ja":"『真夏の夜の淫夢』第4章の「いいよ、来いよ！」の派生。","zh-Hans":"源自《真夏の夜の淫夢》第4章的「いいよ、来いよ！」。","ko":"《한여름 밤의 음몽》 제4장의 ‘いいよ、来いよ！’에서 파생됐습니다.","en":"Derived from a line in chapter 4 of A Midsummer Night’s Lewd Dream."}', '["https://wiki.yjsnpi.nu/wiki/いいよ、来いよ！胸にかけて！胸に！"]', 'いいよ、こいよ！', 'Ii yo, koi yo!'),
  ('hakkiri', 1, '很明显嘛', 'はっきりわかんだね。', '확실히 알아보겠네', 'You can see it plain as day.', 'ja', '《真夏の夜の淫夢》第4章', '{"ja":"『真夏の夜の淫夢』第4章より。","zh-Hans":"出自《真夏の夜の淫夢》第4章。","ko":"《한여름 밤의 음몽》 제4장에서 나왔습니다.","en":"From chapter 4 of A Midsummer Night’s Lewd Dream."}', '["https://wiki.yjsnpi.nu/wiki/はっきりわかんだね"]', 'はっきりわかんだね。', 'Hakkiri wakanda ne.'),
  ('no-idea-anymore', 1, '我现在完全不知道了。', 'これもうわかんねぇな。', '이거 원 못 알아보겠네', 'Now I can''t even tell.', 'ja', '《真夏の夜の淫夢》第4章', '{"ja":"『真夏の夜の淫夢』第4章より。","zh-Hans":"出自《真夏の夜の淫夢》第4章。","ko":"《한여름 밤의 음몽》 제4장에서 나왔습니다.","en":"From chapter 4 of A Midsummer Night’s Lewd Dream."}', '["https://wiki.yjsnpi.nu/wiki/これもうわかんねぇな"]', 'これもうわかんねぇな。', 'Kore mou wakannee na.'),
  ('right-here', 1, '这↑里↓', 'こ↑こ↓', '여↑기↓', 'Right here.', 'ja', '《真夏の夜の淫夢》第4章', '{"ja":"『真夏の夜の淫夢』第4章より。","zh-Hans":"出自《真夏の夜の淫夢》第4章。","ko":"《한여름 밤의 음몽》 제4장에서 나왔습니다.","en":"From chapter 4 of A Midsummer Night’s Lewd Dream."}', '["https://wiki.yjsnpi.nu/wiki/こ↑こ↓"]', 'ここ', 'Koko.'),
  ('come-in', 1, '进来吧，请。', '入って、どうぞ！', '들어오세요.', 'Come on in!', 'ja', '《真夏の夜の淫夢》第4章', '{"ja":"『真夏の夜の淫夢』第4章より。","zh-Hans":"出自《真夏の夜の淫夢》第4章。","ko":"《한여름 밤의 음몽》 제4장에서 나왔습니다.","en":"From chapter 4 of A Midsummer Night’s Lewd Dream."}', '[]', 'はいって、どうぞ！', 'Haitte, douzo!'),
  ('ramen-tonight', 1, '那就晚上去吧。', 'じゃけん夜行きましょうね～。', '그럼 밤에 가죠.', 'So let''s go tonight, yeah?', 'ja', '《誘惑のラビリンス》第3章', '{"ja":"『誘惑のラビリンス』第3章より。","zh-Hans":"出自《誘惑のラビリンス》第3章。","ko":"《유혹의 라비린스》 제3장에서 나왔습니다.","en":"From chapter 3 of Labyrinth of Temptation."}', '["https://wiki.yjsnpi.nu/wiki/じゃけん夜行きましょうね～"]', 'じゃけん よる いきましょうね～。', 'Jaken yoru ikimashou ne.'),
  ('pour-cabbage', 1, '我加点白菜。', '白菜かけますね。', '배추 좀 얹을게요.', 'I''ll pour some napa cabbage on you, okay?', 'ja', '《誘惑のラビリンス》第3章', '{"ja":"『誘惑のラビリンス』第3章より。","zh-Hans":"出自《誘惑のラビリンス》第3章。","ko":"《유혹의 라비린스》 제3장에서 나왔습니다.","en":"From chapter 3 of Labyrinth of Temptation."}', '["https://wiki.yjsnpi.nu/wiki/白菜かけますね"]', 'はくさい かけますね。', 'Hakusai kakemasu ne.'),
  ('thanks-eggplant', 1, '谢谢茄子', 'ありがとナス！', '아리가토나스', 'Thanks, eggplant!', 'ja', '《悶絶少年 其の伍》「SM倶楽部」', '{"ja":"『悶絶少年 其の伍』「SM倶楽部」より。","zh-Hans":"出自《悶絶少年 其の伍》「SM倶楽部」。","ko":"《悶絶少年 其の伍》의 ‘SM倶楽部’ 편에서 나왔습니다.","en":"From the SM Club segment of Monzetsu Shōnen No. 5."}', '["https://wiki.yjsnpi.nu/wiki/ありがとナス！"]', 'ありがとなす！', 'Arigato nasu!'),
  ('jlpt-walk', 0, '天气不错，我们一起去散步吧。', '天気がいいから、散歩しましょう。', '날씨가 좋으니까 산책합시다.', 'The weather''s nice. Let''s go for a walk.', 'ja', '日本语能力考试（JLPT）的听解试音', '{"ja":"日本語能力試験（JLPT）の聴解の音量確認より。","zh-Hans":"出自日本语能力考试（JLPT）的听解试音。","ko":"일본어능력시험(JLPT) 청해 음량 확인에서 나왔습니다.","en":"From the JLPT listening sound check."}', '[]', 'てんきが いいから、さんぽしましょう。', 'Tenki ga ii kara, sanpo shimashou.'),
  ('commando-waiting', 0, '当然不是。我一直都在等你。', 'とんでもねえ、待ってたんだ。', '말도 안 되는 소리야, 기다리고 있었어.', 'Of course not. I''ve been waiting for you.', 'ja', '电视朝日《日曜洋画劇場》版《魔鬼司令》的日语配音', '{"ja":"『日曜洋画劇場』版『コマンドー』の日本語吹替より。","zh-Hans":"出自电视朝日《日曜洋画劇場》版《魔鬼司令》的日语配音。","ko":"TV 아사히에서 방영한 《코만도》의 일본어 더빙에서 나왔습니다.","en":"From TV Asahi’s Japanese dub of Commando."}', '[]', 'とんでもねえ、まってたんだ。', 'Tondemonee, matteta n da.'),
  ('no-problem', 0, '大丈夫，萌大奶。', '大丈夫だ、問題ない。', '괜찮아, 문제없어.', 'I''m fine. No problem.', 'ja', '《El Shaddai》的宣传片', '{"ja":"『エルシャダイ』のPVより。","zh-Hans":"出自《El Shaddai》的宣传片。","ko":"《엘 샤다이》 예고편에서 나왔습니다.","en":"From the El Shaddai trailer."}', '[]', 'だいじょうぶだ、もんだいない。', 'Daijoubu da, mondai nai.'),
  ('remove-dolphin', 0, '怎样才能删掉你', 'お前を消す方法', '네놈을 없애는 방법', 'How to get rid of you.', 'ja', '日文版 Microsoft Office 海豚助手的搜索框截图', '{"ja":"日本語版Microsoft Officeのイルカの検索画面より。","zh-Hans":"出自日文版 Microsoft Office 海豚助手的搜索框截图。","ko":"일본판 Microsoft Office 돌고래 도우미의 검색 화면에서 나왔습니다.","en":"From a screenshot of the dolphin assistant in Japanese Microsoft Office."}', '[]', 'おまえを けす ほうほう', 'Omae o kesu houhou.'),
  ('battle-dome', 0, '超刺激！', '超！エキサイティン！', '초! 엑시사이팅!', 'Super! Exciting!', 'ja', '日本版《バトルドーム》的电视广告', '{"ja":"『バトルドーム』のテレビCMより。","zh-Hans":"出自日本版《バトルドーム》的电视广告。","ko":"일본의 《배틀 돔》 TV 광고에서 나왔습니다.","en":"From the Japanese Battle Dome TV ad."}', '[]', 'ちょう！えきさいてぃん！', 'Chou! Ekisaitin!'),
  ('mou-ee-desho', 0, '差不多了吧！', 'もうええでしょう。', '이제 됐잖아요.', 'That''ll do, won''t it?', 'ja', 'Netflix 剧集《地面师》', '{"ja":"Netflixのドラマ『地面師たち』より。","zh-Hans":"出自Netflix 剧集《地面师》。","ko":"넷플릭스 드라마 《도쿄 사기꾼들》에서 나왔습니다.","en":"From the Netflix series Tokyo Swindlers."}', '[]', 'もう ええでしょう。', 'Mou ee deshou.'),
  ('change-the-world', 0, '我想改变这个世界。', 'この世の中を変えたい。', '이 세상을 바꾸고 싶어.', 'I want to change this world.', 'ja', '野野村龙太郎 2014 年的记者会', '{"ja":"野々村竜太郎の2014年の記者会見より。","zh-Hans":"出自野野村龙太郎 2014 年的记者会。","ko":"노노무라 류타로의 2014년 기자회견에서 나왔습니다.","en":"From Ryūtarō Nonomura’s 2014 press conference."}', '[]', 'この よのなかを かえたい。', 'Kono yo no naka o kaetai.'),
  ('orga-keep-going', 0, '不要停下来啊！', '止まるんじゃねぇぞ。', '멈추지 마', 'Don''t you stop.', 'ja', '《机动战士高达 铁血的奥尔芬斯》第48话', '{"ja":"『機動戦士ガンダム 鉄血のオルフェンズ』第48話より。","zh-Hans":"出自《机动战士高达 铁血的奥尔芬斯》第48话。","ko":"《기동전사 건담 철혈의 오펀스》 제48화에서 나왔습니다.","en":"From episode 48 of Mobile Suit Gundam: Iron-Blooded Orphans."}', '[]', 'とまるんじゃねぇぞ。', 'Tomaru n ja nee zo.'),
  ('not-the-meeting-room', 0, '事件不是在会议室发生的', '事件は会議室で起きてるんじゃない。', '사건은 회의실에서 일어나지 않는다!', 'The crime isn''t happening in a conference room.', 'ja', '电影《跳跃大搜查线》', '{"ja":"映画『踊る大捜査線 THE MOVIE』より。","zh-Hans":"出自电影《跳跃大搜查线》。","ko":"영화 《춤추는 대수사선》에서 나왔습니다.","en":"From the film Bayside Shakedown."}', '[]', 'じけんは かいぎしつで おきてるんじゃない。', 'Jiken wa kaigishitsu de okiteru n ja nai.'),
  ('already-dead', 0, '你已经死了。', 'お前はもう死んでいる。', '넌 이미 죽어 있다.', 'You''re already dead.', 'ja', '《北斗神拳》', '{"ja":"『北斗の拳』より。","zh-Hans":"出自《北斗神拳》。","ko":"《북두의 권》에서 나왔습니다.","en":"From Fist of the North Star."}', '[]', 'おまえは もう しんでいる。', 'Omae wa mou shinde iru.'),
  ('gateway-to-glory-spirit', 0, '好，很有精神！', 'よし、気合いが掛かっとる！', NULL, 'Good! That''s the spirit!', 'ja', '电影《啊！海军》', '{"ja":"映画『あゝ海軍』より。","zh-Hans":"出自电影《啊！海军》。","ko":"영화 《あゝ海軍》에서 나왔습니다.","en":"From the film Gateway to Glory."}', '[]', 'よし、きあいが かかっとる！', 'Yoshi, kiai ga kakattoru!'),
  ('jie-youre-brave', 0, '你很勇哦。', '度胸あるじゃん。', NULL, 'You''ve got guts, huh?', 'zh-Hans', '台湾宣导片《如果早知道：男生也会被性侵》', '{"ja":"台湾の啓発映像『如果早知道：男生也會被性侵』より。","zh-Hans":"出自台湾宣导片《如果早知道：男生也会被性侵》。","ko":"대만의 교육 영상 《如果早知道：男生也會被性侵》에서 나왔습니다.","en":"From the Taiwanese educational short 如果早知道：男生也會被性侵."}', '[]', 'どきょう あるじゃん。', 'Dokyou aru jan.'),
  ('billy-yugaminee', 0, '你很结实啊。', '歪みねぇな。', NULL, 'You''re solid, man.', 'ja', '比利·海灵顿的「ガチムチパンツレスリング」视频', '{"ja":"ビリー・ヘリントンの「ガチムチパンツレスリング」動画より。","zh-Hans":"出自比利·海灵顿的「ガチムチパンツレスリング」视频。","ko":"빌리 헤링턴의 ‘ガチムチパンツレスリング’ 영상에서 나왔습니다.","en":"From a Billy Herrington video known as Gachimuchi Pants Wrestling."}', '[]', 'ゆがみねぇな。', 'Yugaminee na.'),
  ('shuzo-dont-give-up', 0, '不要放弃', 'あきらめんなよ！', '포기하지 마!', 'Don''t give up!', 'ja', '松冈修造的打气视频', '{"ja":"松岡修造の応援メッセージ動画より。","zh-Hans":"出自松冈修造的打气视频。","ko":"마쓰오카 슈조의 응원 영상에서 나왔습니다.","en":"From Shūzō Matsuoka’s motivational video."}', '[]', 'あきらめんなよ！', 'Akiramen na yo!'),
  ('brought-iced-tea', 1, '只有红茶可以吗？', 'おまたせ！アイスティーしかなかったけどいいかな？', '기다렸지? 아이스티밖에 없는데 괜찮겠어?', 'Sorry to keep you waiting! I only had iced tea. Is that okay?', 'ja', '《真夏の夜の淫夢》第4章', '{"ja":"『真夏の夜の淫夢』第4章より。","zh-Hans":"出自《真夏の夜の淫夢》第4章。","ko":"《한여름 밤의 음몽》 제4장에서 나왔습니다.","en":"From chapter 4 of A Midsummer Night’s Lewd Dream."}', '["https://wiki.yjsnpi.nu/wiki/おまたせ！アイスティーしかなかったけどいいかな？"]', 'おまたせ！あいすてぃーしか なかったけど いいかな？', 'Omatase! Aisutii shika nakatta kedo ii kana?'),
  ('head-or-angry', 1, '真让人生气。', '頭にきますよ。', '화가 나네요.', 'That''s really getting on my nerves.', 'ja', '《誘惑のラビリンス》第3章', '{"ja":"『誘惑のラビリンス』第3章より。","zh-Hans":"出自《誘惑のラビリンス》第3章。","ko":"《유혹의 라비린스》 제3장에서 나왔습니다.","en":"From chapter 3 of Labyrinth of Temptation."}', '["https://wiki.yjsnpi.nu/wiki/頭にきますよ"]', 'あたまに きますよ。', 'Atama ni kimasu yo.'),
  ('cant-sell-this', 1, '这样卖不出去。', 'こんなんじゃ商品になんねぇんだよ。', '이렇게는 상품이 될 수 없어.', 'We can''t sell it like this.', 'ja', '《真夏の夜の淫夢》第2章', '{"ja":"『真夏の夜の淫夢』第2章より。","zh-Hans":"出自《真夏の夜の淫夢》第2章。","ko":"《한여름 밤의 음몽》 제2장에서 나왔습니다.","en":"From chapter 2 of A Midsummer Night’s Lewd Dream."}', '["https://wiki.yjsnpi.nu/wiki/だからこんなんじゃ商品になんねぇんだよ（棒読み）"]', 'こんなんじゃ しょうひんに なんねぇんだよ。', 'Konnan ja shouhin ni nannee n da yo.'),
  ('mur-hold-it', 1, '啊，等一下！', 'あっ、おい待てい！', '어이 잠깐', 'Ah, hey, hold it!', 'ja', '《誘惑のラビリンス》第3章', '{"ja":"『誘惑のラビリンス』第3章より。","zh-Hans":"出自《誘惑のラビリンス》第3章。","ko":"《유혹의 라비린스》 제3장에서 나왔습니다.","en":"From chapter 3 of Labyrinth of Temptation."}', '["https://wiki.yjsnpi.nu/wiki/あっ、おい待てい（江戸っ子）"]', 'あっ、おい まてい！', 'A, oi, matei!'),
  ('to-some-extent', 1, '嘛，多少有点。', 'ま、多少はね？', '뭐, 어느 정도는?', 'Well, a little, I guess?', 'ja', '《真夏の夜の淫夢》第4章', '{"ja":"『真夏の夜の淫夢』第4章より。","zh-Hans":"出自《真夏の夜の淫夢》第4章。","ko":"《한여름 밤의 음몽》 제4장에서 나왔습니다.","en":"From chapter 4 of A Midsummer Night’s Lewd Dream."}', '["https://wiki.yjsnpi.nu/wiki/ま、多少はね？"]', 'ま、たしょうはね？', 'Ma, tashou wa ne?'),
  ('okano-shita', 1, '知道了', 'おかのした。', '알겠습니다', 'Got it.', 'ja', '《誘惑のラビリンス》第3章', '{"ja":"『誘惑のラビリンス』第3章より。","zh-Hans":"出自《誘惑のラビリンス》第3章。","ko":"《유혹의 라비린스》 제3장에서 나왔습니다.","en":"From chapter 3 of Labyrinth of Temptation."}', '["https://wiki.yjsnpi.nu/wiki/おかのした"]', 'おかのした。', 'Okano shita.'),
  ('meet-coming-up', 1, '大会快到了，没办法。', '大会近いからね、しょうがないね。', '대회가 곧 다가오니까, 어쩔 수 없어.', 'The meet''s coming up. Can''t be helped.', 'ja', '《真夏の夜の淫夢》第4章', '{"ja":"『真夏の夜の淫夢』第4章より。","zh-Hans":"出自《真夏の夜の淫夢》第4章。","ko":"《한여름 밤의 음몽》 제4장에서 나왔습니다.","en":"From chapter 4 of A Midsummer Night’s Lewd Dream."}', '["https://wiki.yjsnpi.nu/wiki/大会近いからね、しょうがないね"]', 'たいかい ちかいからね、しょうがないね。', 'Taikai chikai kara ne, shou ga nai ne.'),
  ('oh-its-open', 1, '哦，开着呢～！', 'おっ、開いてんじゃ～ん！', '오, 열려있어～!', 'Oh, it''s open!', 'ja', '《俺達の復讐》第1章', '{"ja":"『俺達の復讐』第1章より。","zh-Hans":"出自《俺達の復讐》第1章。","ko":"《俺達の復讐》 제1장에서 나왔습니다.","en":"From chapter 1 of A Revenge Tragedy."}', '["https://wiki.yjsnpi.nu/wiki/おっ、開いてんじゃ～ん！"]', 'おっ、あいてんじゃ～ん！', 'O, aiten jaan!'),
  ('three-times', 1, '三回啊三回', '三回だよ三回。', '세 번이야, 세 번.', 'Three times. Three.', 'ja', '《真夏の夜の淫夢》第1章', '{"ja":"『真夏の夜の淫夢』第1章より。","zh-Hans":"出自《真夏の夜の淫夢》第1章。","ko":"《한여름 밤의 음몽》 제1장에서 나왔습니다.","en":"From chapter 1 of A Midsummer Night’s Lewd Dream."}', '["https://wiki.yjsnpi.nu/wiki/三回だよ三回"]', 'さんかいだよ さんかい。', 'Sankai da yo sankai.'),
  ('pingwei-why-yelling', 0, '你在大声什么啦！', '何でそんな大声出してんだよ！', NULL, 'What are you yelling for?!', 'zh-Hans', '台湾 2012 年采访陈平伟的摩托车维修费争议报道', '{"ja":"2012年に台湾で報じられた陳平偉のバイク修理代トラブルより。","zh-Hans":"出自台湾 2012 年采访陈平伟的摩托车维修费争议报道。","ko":"2012년 대만에서 보도한 천핑웨이의 오토바이 수리비 분쟁에서 나왔습니다.","en":"From a 2012 Taiwanese news report on Chen Ping-wei’s repair bill dispute."}', '[]', 'なんで そんな おおごえ だしてんだよ！', 'Nande sonna oogoe dashiten da yo!'),
  ('nobody-showed-up', 0, '一个人都没有来呢。', '誰一人来ることなかったですね。', '누구 한 명도 오지 않았어요.', 'Not a single person showed up.', 'ja', 'syamu 2014 年的「オフ会0人」回顾视频', '{"ja":"syamuの2014年の「オフ会0人」報告動画より。","zh-Hans":"出自syamu 2014 年的「オフ会0人」回顾视频。","ko":"syamu의 2014년 ‘오프 모임 0명’ 영상에서 나왔습니다.","en":"From syamu’s 2014 video about his meetup with zero attendees."}', '[]', 'だれひとり くること なかったですね。', 'Dare hitori kuru koto nakatta desu ne.'),
  ('ran-ran-ru', 0, '蓝蓝路！', 'ランランルー！', '란란루!', 'Ran Ran Rū!', 'ja', '日本麦当劳的「ドナルドのウワサ！」广告', '{"ja":"日本マクドナルドの「ドナルドのウワサ！」CMより。","zh-Hans":"出自日本麦当劳的「ドナルドのウワサ！」广告。","ko":"일본 맥도날드의 ‘ドナルドのウワサ！’ 광고에서 나왔습니다.","en":"From the Japanese McDonald’s ad Donald no Uwasa!"}', '[]', 'らんらんるー！', 'Ran ran ruu!'),
  ('abe-yaranai-ka', 0, '不来一发吗？', 'やらないか？', '하지 않겠는가?', 'Shall we do it?', 'ja', '山川纯一的漫画《くそみそテクニック》中阿部高和的台词', '{"ja":"山川純一の漫画『くそみそテクニック』の阿部高和の台詞。","zh-Hans":"出自山川纯一的漫画《くそみそテクニック》，是阿部高和的台词。","ko":"야마카와 준이치의 만화 《엉망진창 테크닉》에 나오는 아베 타카카즈의 대사입니다.","en":"A line by Takakazu Abe in Junichi Yamakawa’s manga Kuso Miso Technique."}', '[]', 'やらないか？', 'Yaranai ka?'),
  ('van-fuck-you', 0, 'Fuck♂You↘', 'Fuck♂You↘', 'Fuck♂You↘', 'Fuck♂You↘', 'en', '《Lords of the Lockerroom》更衣室里 VAN 的台词', '{"ja":"『Lords of the Lockerroom』のロッカールームでのVan Darkholmeの台詞。","zh-Hans":"出自《Lords of the Lockerroom》更衣室里 VAN 的台词。","ko":"《Lords of the Lockerroom》 라커룸 장면에서 반 다크홈이 한 대사입니다.","en":"Van Darkholme’s line in the locker-room scene of Lords of the Lockerroom."}', '[]', NULL, NULL),
  ('lockerroom-wrong-door', 0, '你也是个广东人♂所以我们是老乡♂', 'おい相棒、ドアを間違えてるぜ。レザークラブは2ブロック先だ。', '이봐 친구, 로커를 잘못 찾아온 것 같은데, 가죽 클럽은 두 블럭 아래라고.', 'Hey buddy, I think you''ve got the wrong door. The leather club''s two blocks down.', 'en', '《Lords of the Lockerroom》更衣室里魔男（Mark Wolff）的开场台词', '{"ja":"『Lords of the Lockerroom』のロッカールームでのMark Wolffの台詞。","zh-Hans":"出自《Lords of the Lockerroom》更衣室里魔男（Mark Wolff）的开场台词。","ko":"《Lords of the Lockerroom》 라커룸 장면에서 마크 울프가 한 첫 대사입니다.","en":"Mark Wolff’s opening line in the locker-room scene of Lords of the Lockerroom."}', '[]', 'おい あいぼう、どあを まちがえてるぜ。れざーくらぶは にぶろっく さきだ。', 'Oi aibou, doa o machigaeteru ze. Rezaa kurabu wa ni burokku saki da.');

INSERT INTO question_bank_versions (questions)
VALUES ((SELECT questions FROM question_bank_publishable));
