# 题库说明

## 判题

- **○** 淫梦本篇、圈内相关作品，以及能追溯到这些出处的衍生梗。
- **×** 有独立出处的梗，即使后来被剪进淫梦二创。
- 出处存疑的题先搁置。

## 展示

每局从当前语言已有题面的题里抽 10 道，答案为 ○ 和 × 的各五道。整卷限时 2 分钟，交卷前可退回改答，超时未答完也会被留下。日语界面只显示题面。其他语言可展开原文及已有日语译文，日文附假名和纯 ASCII 罗马音。交卷后可展开查看出处解析。

## 发题

GitHub Actions 首次应用 `0004_question_bank.sql` 时，把初始题库导入 D1 并生成第一个发布版本。以后在 D1 控制台编辑 `questions`，题目审完后再发布。

例如，为简中新增一道题时，替换下面的题号、答案、题面和出处。答案为 ○ 时填 `1`，× 时填 `0`。有译文可填写 `ja`、`ko` 或 `en`。单独提供出处也能显示交卷解析。

```sql
INSERT INTO questions (id, inmu, zh, source_locale, origin)
VALUES ('new-question-id', 1, '换成简中题面', 'zh-Hans', '换成来源与说明');
```

发布时在同一个 D1 控制台执行下面的 SQL。返回的 `revision` 是新版本号。每个语种需要至少五道 ○ 和五道 ×，已启用题面在同一语种内须唯一。校验失败会保留当前线上版本。

```sql
INSERT INTO question_bank_versions (questions)
VALUES ((SELECT questions FROM question_bank_publishable))
RETURNING revision, published_at;
```

Worker 约每两分钟按需刷新题库缓存，各语种的学习权重约每五分钟刷新。开卷凭证绑定当时的版本，旧版本可供已开卷的用户交卷和查看解析。下架某题时，在 `questions` 把 `enabled` 改为 `0`，然后发布新版本。改动题意或标准答案时用新 ID，学习统计会按新题累积。

