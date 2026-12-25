-- Add two optional question languages and require a Japanese prompt for every question.
DROP VIEW question_bank_publishable;

CREATE TABLE questions_with_locales (
  id TEXT PRIMARY KEY CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^a-z0-9_-]*'),
  inmu INTEGER NOT NULL CHECK (inmu IN (0, 1)),
  zh TEXT CHECK (zh IS NULL OR length(trim(zh)) > 0),
  ja TEXT NOT NULL CHECK (length(trim(ja)) > 0),
  ko TEXT CHECK (ko IS NULL OR length(trim(ko)) > 0),
  en TEXT CHECK (en IS NULL OR length(trim(en)) > 0),
  zh_tw TEXT CHECK (zh_tw IS NULL OR length(trim(zh_tw)) > 0),
  ca_es TEXT CHECK (ca_es IS NULL OR length(trim(ca_es)) > 0),
  source_locale TEXT NOT NULL DEFAULT 'ja'
    CHECK (source_locale IN ('zh-Hans', 'zh-TW', 'ja', 'ko', 'en', 'ca-ES')),
  origin TEXT NOT NULL CHECK (length(trim(origin)) > 0),
  explanation TEXT NOT NULL DEFAULT '{}' CHECK (json_type(explanation) = 'object'),
  kana TEXT,
  romaji TEXT,
  enabled INTEGER NOT NULL DEFAULT 1 CHECK (enabled IN (0, 1))
) STRICT;

INSERT INTO questions_with_locales (id, inmu, zh, ja, ko, en, source_locale, origin, explanation, kana, romaji, enabled)
SELECT id, inmu, zh, ja, ko, en, source_locale, origin, explanation, kana, romaji, enabled
FROM questions;

DROP TABLE questions;
ALTER TABLE questions_with_locales RENAME TO questions;

ALTER TABLE question_contributions ADD COLUMN zh_tw TEXT NOT NULL DEFAULT '';
ALTER TABLE question_contributions ADD COLUMN ca_es TEXT NOT NULL DEFAULT '';

-- Traditional Chinese and Catalan prompts from PR #1, with their localized explanations.
WITH translations(id, zh_tw, ca_es, zh_tw_explanation, ca_es_explanation) AS (
  VALUES
  ('student-24', '24 歲，是學生。', 'Tinc 24 anys. Soc estudiant.',
    '出自《ザ・フェチ Vol.3》和《変態面接官 SUPER S 17》的野獸先輩面試。', 'De les entrevistes d’en Yajū Senpai a The Fetish Vol. 3 i Hentai Mensetsukan Super S 17.'),
  ('yarimasu-nee', '做得不錯嘛！', 'Molt bé, eh!',
    '出自野獸先輩在《Discovery》第 6 號的訪談。', 'De l’entrevista a en Yajū Senpai al número 6 de Discovery.'),
  ('rooftop-tan', '先來我家吧，我家有屋頂……要不要來曬太陽？', 'Escolta, a casa tinc terrassa… et ve de gust prendre el sol?',
    '出自《真夏の夜の淫夢》第 4 章。', 'Del capítol 4 d’A Midsummer Night’s Lewd Dream.'),
  ('akushiro', '快點啊。', 'Afanya''t d''una vegada.',
    '出自《真夏の夜の淫夢》第 1 章。', 'Del capítol 1 d’A Midsummer Night’s Lewd Dream.'),
  ('sou-dayo', '就是啊（附和）。', 'Sí, això mateix (m''hi afegeixo).',
    '出自《誘惑のラビリンス》第 3 章。', 'Del capítol 3 de Labyrinth of Temptation.'),
  ('number-114514', '114514', '114514',
    '出自《真夏の夜の淫夢》第 4 章。', 'Del capítol 4 d’A Midsummer Night’s Lewd Dream.'),
  ('good-times-arrive', '好時代，來臨力！', 'Que arribin els bons temps!',
    '源自《真夏の夜の淫夢》第 4 章的「いいよ、来いよ！」。', 'És una variant d’una frase del capítol 4 d’A Midsummer Night’s Lewd Dream.'),
  ('hakkiri', '很明顯嘛。', 'Es veu ben clar.',
    '出自《真夏の夜の淫夢》第 4 章。', 'Del capítol 4 d’A Midsummer Night’s Lewd Dream.'),
  ('no-idea-anymore', '我現在真的搞不懂了。', 'Ara ja no ho entenc gens.',
    '出自《真夏の夜の淫夢》第 4 章。', 'Del capítol 4 d’A Midsummer Night’s Lewd Dream.'),
  ('right-here', '這↑裡↓', 'Aquí↑ mateix↓',
    '出自《真夏の夜の淫夢》第 4 章。', 'Del capítol 4 d’A Midsummer Night’s Lewd Dream.'),
  ('come-in', '請進，請進！', 'Endavant, passa!',
    '出自《真夏の夜の淫夢》第 4 章。', 'Del capítol 4 d’A Midsummer Night’s Lewd Dream.'),
  ('ramen-tonight', '那就晚上去吧～。', 'Doncs anem-hi aquesta nit, va.',
    '出自《誘惑のラビリンス》第 3 章。', 'Del capítol 3 de Labyrinth of Temptation.'),
  ('pour-cabbage', '我來加點白菜囉。', 'Ara t''hi poso una mica de col xinesa, d''acord?',
    '出自《誘惑のラビリンス》第 3 章。', 'Del capítol 3 de Labyrinth of Temptation.'),
  ('thanks-eggplant', '謝謝茄子！', 'Gràcies, albergínia!',
    '出自《悶絶少年 其の伍》的「SM倶楽部」一節。', 'Del segment «SM Club» de Monzetsu Shōnen No. 5.'),
  ('jlpt-walk', '天氣很好，我們去散步吧。', 'Fa bon temps. Anem a fer un tomb.',
    '出自日本語能力試驗（JLPT）的聽力試音。', 'De la prova de so de comprensió oral del JLPT, l’examen oficial de japonès.'),
  ('commando-waiting', '別這麼說，我一直在等你。', 'I ara, t''estava esperant.',
    '出自朝日電視台《日曜洋画劇場》版《魔鬼司令》的日語配音。', 'Del doblatge japonès de Commando emès al programa Nichiyō Yōga Gekijō de TV Asahi.'),
  ('no-problem', '沒問題。', 'Estic bé, no hi ha cap problema.',
    '出自《El Shaddai》的宣傳影片。', 'Del tràiler d’El Shaddai.'),
  ('remove-dolphin', '怎麼把你移除？', 'Com et puc eliminar?',
    '出自日文版 Microsoft Office 海豚小幫手的搜尋欄截圖。', 'D’una captura del quadre de cerca de l’assistent dofí del Microsoft Office en japonès.'),
  ('battle-dome', '超！刺激！', 'Superemocionant!',
    '出自日本版《バトルドーム》的電視廣告。', 'De l’anunci televisiu japonès de Battle Dome.'),
  ('mou-ee-desho', '差不多了吧。', 'Ja n''hi ha prou, no?',
    '出自 Netflix 影集《地面師》。', 'De la sèrie de Netflix Tokyo Swindlers.'),
  ('change-the-world', '我想改變這個世界。', 'Vull canviar aquest món.',
    '出自野野村龍太郎在 2014 年的記者會。', 'De la roda de premsa de Ryūtarō Nonomura del 2014.'),
  ('orga-keep-going', '不要停下來啊！', 'No t''aturis!',
    '出自《機動戰士鋼彈 鐵血孤兒》第 48 集。Niconico 的「例のアレ」區常把這句和淫夢梗混剪，原台詞有獨立出處。', 'De l’episodi 48 de Mobile Suit Gundam: Iron-Blooded Orphans. A la categoria «Rei no Are» de Niconico, sovint apareix en muntatges amb mems d’Inmu.'),
  ('not-the-meeting-room', '事件不是在會議室發生的。', 'El cas no passa en una sala de reunions.',
    '出自電影《大搜查線》。', 'De la pel·lícula Bayside Shakedown.'),
  ('already-dead', '你已經死了。', 'Ja ets mort.',
    '出自《北斗神拳》。', 'De Fist of the North Star.'),
  ('gateway-to-glory-spirit', '好！要有氣勢！', 'Molt bé! Es nota que hi poses ganes!',
    '出自電影《啊！海軍》。', 'De la pel·lícula Gateway to Glory.'),
  ('jie-youre-brave', '你很勇喔。', 'Tens valor, eh?',
    '出自臺灣宣導短片《如果早知道：男生也會被性侵》。', 'Del curtmetratge educatiu taiwanès 如果早知道：男生也會被性侵.'),
  ('billy-yugaminee', '做得還不錯嘛', 'Això sí que és fer-ho bé!',
    '出自比利·海靈頓的影片，也就是網路上所稱的「ガチムチパンツレスリング」。', 'D’un vídeo de Billy Herrington conegut a internet com a Gachimuchi Pants Wrestling.'),
  ('shuzo-dont-give-up', '不要放棄！', 'No et rendeixis!',
    '出自松岡修造的打氣影片。', 'D’un vídeo motivacional d’en Shūzō Matsuoka.'),
  ('brought-iced-tea', '久等了！只有冰紅茶，可以嗎？', 'Perdona l''espera! Només tenia te gelat. Et va bé?',
    '出自《真夏の夜の淫夢》第 4 章。', 'Del capítol 4 d’A Midsummer Night’s Lewd Dream.'),
  ('head-or-angry', '真讓人生氣。', 'Això em posa dels nervis.',
    '出自《誘惑のラビリンス》第 3 章。', 'Del capítol 3 de Labyrinth of Temptation.'),
  ('cant-sell-this', '這樣根本賣不出去。', 'Així no ho podrem vendre.',
    '出自《真夏の夜の淫夢》第 2 章。', 'Del capítol 2 d’A Midsummer Night’s Lewd Dream.'),
  ('mur-hold-it', '啊，等一下！', 'Ei, espera!',
    '出自《誘惑のラビリンス》第 3 章。', 'Del capítol 3 de Labyrinth of Temptation.'),
  ('to-some-extent', '嗯，多少有一點吧？', 'Bé, una mica, sí.',
    '出自《誘惑のラビリンス》第 3 章。', 'Del capítol 3 de Labyrinth of Temptation.'),
  ('okano-shita', '知道了。', 'Entesos.',
    '出自《誘惑のラビリンス》第 3 章。', 'Del capítol 3 de Labyrinth of Temptation.'),
  ('meet-coming-up', '大賽快到了嘛，沒辦法。', 'El torneig ja és a tocar; què hi farem.',
    '出自《真夏の夜の淫夢》第 4 章。', 'Del capítol 4 d’A Midsummer Night’s Lewd Dream.'),
  ('oh-its-open', '哦，開著耶～！', 'Oh, està obert!',
    '出自《俺達の復讐》第 1 章。', 'Del capítol 1 d’A Revenge Tragedy.'),
  ('three-times', '三次喔，三次。', 'Tres vegades. Tres.',
    '出自《真夏の夜の淫夢》第 1 章。', 'Del capítol 1 d’A Midsummer Night’s Lewd Dream.'),
  ('pingwei-why-yelling', '你在大聲什麼啦！', 'Per què crides així?!',
    '出自臺灣媒體 2012 年採訪陳平偉的機車維修費爭議報導。', 'D’un reportatge taiwanès del 2012 sobre la disputa d’en Chen Ping-wei per una factura de reparació d’una moto.'),
  ('nobody-showed-up', '結果一個人都沒來呢。', 'No hi va aparèixer ningú.',
    '出自 syamu 在 2014 年回顧那場無人到場的見面會的影片。', 'D’un vídeo del 2014 en què en syamu explica que no va venir ningú a la seva trobada.'),
  ('ran-ran-ru', '藍藍路！', 'Ran Ran Rū!',
    '出自日本麥當勞的「ドナルドのウワサ！」廣告。', 'De l’anunci japonès de McDonald’s Donald no Uwasa!'),
  ('abe-yaranai-ka', '要不要來一發？', 'En fem una?',
    '出自山川純一的漫畫《くそみそテクニック》，是阿部高和的台詞。', 'Una frase de Takakazu Abe al manga Kuso Miso Technique, de Junichi Yamakawa.'),
  ('van-fuck-you', 'Fuck♂You↘', 'Fuck♂You↘',
    '出自《Lords of the Lockerroom》的更衣室場景，是 Van Darkholme 的台詞。', 'Una frase d’en Van Darkholme a l’escena del vestidor de Lords of the Lockerroom.'),
  ('lockerroom-wrong-door', '欸，老兄，你走錯門了。皮革俱樂部在前面兩個街區。', 'Ei, company, t''has equivocat de porta. El club de cuir és dues cantonades més enllà.',
    '出自《Lords of the Lockerroom》。這是馬克·沃爾夫在更衣室場景的開場台詞。', 'És la frase amb què en Mark Wolff obre l’escena del vestidor de Lords of the Lockerroom.'),
  ('nakano-steak', '直火烤牛排', 'Filet a la brasa',
    '出自《職場淫猥白書 9》，是中野君做的招牌菜。', 'És el plat estrella que prepara en Nakano a Shokuba Inwai Hakusho 9.'),
  ('un-oishii', '嗯，好吃！', 'Mmm, que bo!',
    '出自《職場淫猥白書 9》。這句話是在品嘗中野君做的牛排後說的。', 'Una frase de Shokuba Inwai Hakusho 9 que es diu després de tastar el filet que ha preparat en Nakano.'),
  ('gundam-even-my-dad', '我爸都沒打過我！', 'El meu pare no m''havia pegat mai!',
    '出自初代《機動戰士鋼彈》第 9 集。阿姆羅挨了布萊特一巴掌後說了這句。', 'De l’episodi 9 de Mobile Suit Gundam. L’Amuro ho diu després que en Bright li clavi una bufetada.'),
  ('blade-why-just-watch', '為什麼在一旁看著！難道你真的背叛了嗎？！', 'Per què només mires?! De debò ens has traït?!',
    '出自《假面騎士劍》第 1 集。劍崎質問在旁看著的橘，後半句的空耳成了「Ondul 語」的代表。', 'Del primer episodi de Kamen Rider Blade. La manera com en Kenzaki crida la segona part va donar lloc al meme de la llengua Ondul.'),
  ('zero-twenty-thousand-years', '你還早兩萬年呢！', 'Encara et falten vint mil anys!',
    '超人力霸王傑洛的招牌台詞，常用來調侃對方還差得遠。', 'La frase emblemàtica d’Ultraman Zero. La fa servir per dir a algú que encara li falta molt.'),
  ('touhou-yukkuri', '油庫里！', 'Pren-t''ho amb calma!!',
    '出自《東方 Project》的同人文字圖。大頭靈夢和魔理沙用這句打招呼，「ゆっくり」音譯為「油庫里」。', 'La salutació d’un dibuix ASCII fet per fans de Touhou Project amb els caps de la Reimu i la Marisa.'),
  ('airmoto-head-went-pop', '腦袋啪地炸了！', 'El cap m''ha fet «paf»!',
    '出自創價學會的宣傳片。久本雅美形容自己聽到稱讚時的感受，這段話後來成了剪輯梗。', 'El meme Airmoto prové d’un vídeo promocional de Soka Gakkai en què surt Masami Hisamoto. Es va popularitzar amb muntatges de fans.'),
  ('jojo-but-i-refuse', '但是，我拒絕！', 'Però m''hi nego!',
    '出自《JoJo 的奇妙冒險》第四部。岸邊露伴在「公路之星」篇拒絕對方提出的交易時說了這句。', 'En Rohan Kishibe ho diu quan rebutja un tracte a l’arc de Highway Star, a la quarta part de JoJo’s Bizarre Adventure.')
)
UPDATE questions
SET zh_tw = translations.zh_tw,
    ca_es = translations.ca_es,
    explanation = json_insert(
      questions.explanation,
      '$."zh-TW"', translations.zh_tw_explanation,
      '$."ca-ES"', translations.ca_es_explanation
    )
FROM translations
WHERE questions.id = translations.id;

CREATE VIEW question_bank_publishable AS
SELECT json_group_array(json_object(
  'id', id,
  'inmu', json(CASE inmu WHEN 1 THEN 'true' ELSE 'false' END),
  'text', json_object('zh-Hans', zh, 'zh-TW', zh_tw, 'ja', ja, 'ko', ko, 'en', en, 'ca-ES', ca_es),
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
   AND count(zh_tw) FILTER (WHERE inmu = 1) >= 5 AND count(zh_tw) FILTER (WHERE inmu = 0) >= 5
   AND count(ca_es) FILTER (WHERE inmu = 1) >= 5 AND count(ca_es) FILTER (WHERE inmu = 0) >= 5
   AND count(zh) = count(DISTINCT zh) AND count(zh_tw) = count(DISTINCT zh_tw)
   AND count(ja) = count(DISTINCT ja) AND count(ko) = count(DISTINCT ko)
   AND count(en) = count(DISTINCT en) AND count(ca_es) = count(DISTINCT ca_es);

INSERT INTO question_bank_versions (questions)
VALUES ((SELECT questions FROM question_bank_publishable));
