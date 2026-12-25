INSERT INTO questions (id, inmu, zh, ja, ko, en, source_locale, origin, explanation, kana, romaji)
VALUES
  (
    'gundam-even-my-dad', 0,
    '连我爸都没打过我！', '親父にもぶたれたことないのに！',
    '아버지에게도 맞은 적 없는데!', 'Not even my father hit me!',
    'ja', '《机动战士高达》第9集',
    json_object(
      'zh-Hans', '出自初代《机动战士高达》第9集。阿姆罗挨了布莱特一巴掌后说了这句。',
      'ja', '『機動戦士ガンダム』第9話で、ブライトに平手打ちされたアムロが言った台詞。',
      'ko', '《기동전사 건담》 9화에서 브라이트에게 뺨을 맞은 아무로가 한 대사.',
      'en', 'From episode 9 of Mobile Suit Gundam, after Bright slaps Amuro.'
    ),
    'おやじにも ぶたれたこと ないのに！', 'Oyaji ni mo butareta koto nai noni!'
  ),
  (
    'blade-why-just-watch', 0,
    '你为什么只是看着？难道你真的背叛了吗？！', 'なぜ見てるんです！ 本当に裏切ったんですか！？',
    '왜 보고만 있는 거예요? 정말로 배신한 건가요?!', 'Why are you just watching?! Did you really betray us?!',
    'ja', '《假面骑士剑》第1集',
    json_object(
      'zh-Hans', '出自《假面骑士剑》第1集。剑崎质问在一旁看着的橘，后半句的空耳成了「Ondul 语」的代表。',
      'ja', '『仮面ライダー剣』第1話で剣崎が橘に向けて叫んだ台詞。後半が「オンドゥルルラギッタンディスカー」と聞こえることで知られる。',
      'ko', '《가면라이더 블레이드》 1화에서 켄자키가 지켜보기만 하는 타치바나에게 외친 대사. 뒷부분의 발음이 온두루어 밈의 시작이 됐다.',
      'en', 'From episode 1 of Kamen Rider Blade. The way Kenzaki shouts the second part gave rise to the Ondul language meme.'
    ),
    'なぜ みてるんです！ ほんとうに うらぎったんですか！？', 'Naze miterun desu! Hontou ni uragittan desu ka!?'
  ),
  (
    'zero-twenty-thousand-years', 0,
    '你还早了两万年呢！', '2万年早いぜ！',
    '2만 년은 일러!', 'You''re 20,000 years too early!',
    'ja', '赛罗奥特曼的招牌台词',
    json_object(
      'zh-Hans', '赛罗奥特曼的招牌台词，常用来调侃对方想赢还早得很。',
      'ja', 'ウルトラマンゼロの決め台詞。相手にはまだ早いと言い放つときに使う。',
      'ko', '울트라맨 제로가 상대에게 아직 한참 멀었다며 던지는 단골 대사.',
      'en', 'Ultraman Zero''s catchphrase, used to tell someone they are nowhere near ready.'
    ),
    'にまんねん はやいぜ！', 'Nimannen hayai ze!'
  ),
  (
    'touhou-yukkuri', 0,
    '油库里！', 'ゆっくりしていってね！！',
    '느긋하게 있으라구!!!', 'Take it easy!!!',
    'ja', '《东方Project》同人文字画・油库里',
    json_object(
      'zh-Hans', '出自《东方Project》同人文字画。大头灵梦和魔理沙打招呼时说这句，简中圈常把「ゆっくり」音译为「油库里」。',
      'ja', '『東方Project』の二次創作AAで、霊夢と魔理沙をかたどった顔が発する挨拶。',
      'ko', '《동방 프로젝트》의 2차 창작 아스키 아트에서 레이무와 마리사를 닮은 얼굴들이 하는 인사.',
      'en', 'The greeting from the Touhou Project fan-made ASCII art of disembodied Reimu and Marisa heads.'
    ),
    'ゆっくり していってね！！', 'Yukkuri shiteitte ne!!'
  ),
  (
    'airmoto-head-went-pop', 0,
    '脑袋啪地炸了！', '頭がパーン！',
    '머리가 파앙!', 'My head went pop!',
    'ja', '创价学会宣传片《すばらしきわが人生 Part 2》',
    json_object(
      'zh-Hans', '素材出自创价学会的宣传片。久本雅美形容自己听到称赞时的感受，这段话后来被剪成鬼畜梗。',
      'ja', '創価学会の広報ビデオ『すばらしきわが人生 Part 2』での久本雅美の発言が、MAD動画で編集されて広まったもの。',
      'ko', '창가학회 홍보 영상에 나온 히사모토 마사미의 말이 매드 무비 소재로 편집돼 퍼진 밈.',
      'en', 'The Airmoto meme comes from a Soka Gakkai promotional video clip of Masami Hisamoto, which spread through fan edits.'
    ),
    'あたまが ぱーん！', 'Atama ga paan!'
  ),
  (
    'jojo-but-i-refuse', 0,
    '但是，我拒绝。', 'だが断る。',
    '허나 거절한다.', 'But I refuse.',
    'ja', '《JOJO 的奇妙冒险》第四部',
    json_object(
      'zh-Hans', '出自《JOJO 的奇妙冒险》第四部。岸边露伴在「公路之星」篇拒绝对方提出的交易时说了这句。',
      'ja', '『ジョジョの奇妙な冒険』第4部の「ハイウェイ・スター」編で、岸辺露伴が取引を断ったときの台詞。',
      'ko', '《죠죠의 기묘한 모험》 4부의 하이웨이 스타 에피소드에서 키시베 로한이 거래를 거절하며 한 대사.',
      'en', 'Rohan Kishibe says this when he turns down a deal in the Highway Star arc of JoJo''s Bizarre Adventure Part 4.'
    ),
    'だが ことわる。', 'Daga kotowaru.'
  );

INSERT INTO question_bank_versions (questions)
VALUES ((SELECT questions FROM question_bank_publishable));
