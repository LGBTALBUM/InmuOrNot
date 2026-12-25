# 题库说明

## 判题

- **○** 淫梦本篇、圈内相关作品，以及能追溯到这些出处的衍生梗。
- **×** 有独立出处的梗，即使后来被剪进淫梦二创。
- 出处存疑的题先搁置。

## 展示

每局从当前语言已有题面的题里抽 10 道，答案为 ○ 和 × 的各五道。整卷限时 2 分钟，交卷前可退回改答，超时未答完也会被留下。日语界面只显示题面。其他语言可展开原文及已有日语译文，日文附假名和纯 ASCII 罗马音。交卷后可展开查看出处解析。

## 发题

题库的数据源是 D1 里的 `questions` 表。

```sh
wrangler d1 execute inmu-or-not --remote --json --command "SELECT * FROM questions WHERE enabled = 1 ORDER BY id" > data/questions.json
```

发布时在同一个 D1 控制台执行下面的 SQL。返回的 `revision` 是新版本号。每个语种需要至少五道 ○ 和五道 ×，已启用题面在同一语种内须唯一。校验失败会保留当前线上版本。

```sql
INSERT INTO question_bank_versions (questions)
VALUES ((SELECT questions FROM question_bank_publishable))
RETURNING revision, published_at;
```

Worker 约每两分钟按需刷新题库缓存，各语种的学习权重约每五分钟刷新。开卷凭证绑定当时的版本，旧版本可供已开卷的用户交卷和查看解析。下架某题时，在 `questions` 把 `enabled` 改为 `0`，然后发布新版本。改动题意或标准答案时用新 ID，学习统计会按新题累积。

## 查看动态分值

```sh
mise run scores
mise run scores en
```

任务读取远程 D1 的最新已发布题库和学习统计，列出各语言的题目基准分、日文题面和所选语言的题面。题面语言默认是简中，可指定 `zh-Hans`、`zh-TW`、`ja`、`ko`、`en` 或 `ca-ES`。

## 翻译建议

交卷后提交的翻译建议会进入 D1 的 `translation_suggestions`。在控制台查看待审建议。

```sql
SELECT * FROM translation_suggestions
WHERE status = 'pending'
ORDER BY submitted_at;
```
