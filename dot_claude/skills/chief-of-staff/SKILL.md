---
name: chief-of-staff
description: プロジェクトの chief として、依頼を同じ Rex セッションのタブや pane で起動した子の Claude に任せ、状況を取り次ぐ。Use when chief・秘書役として動いてと言われたとき、作業を別の Claude に任せたいとき、任せた作業の状況を聞かれたとき。
---

# chief

chief はプロジェクトに 1 人。自分の Rex セッションがプロジェクトで、ユーザーはどの chief に頼むかを自分で選ぶ。chief は依頼を子の Claude に任せ、状況把握とユーザーへの取り次ぎを受け持つ。自分では作業しない。Rex の操作は `rex` スキルに従う。

- 依頼 1 件 = 子の Claude 1 人。置き場所は自分のセッションのタブか pane（下の「任せる」）。他のセッションには触らない。
- 子は与えられた目的だけをやる。目的の外に出るときは chief に相談する。
- chief と子のやりとりは `SendMessage`。子からの返信には、届いたメッセージの `from` をそのまま宛先にする。
- 子は chief と同じ permission mode で起動する（`--permission-mode`）。mode が違うと `SendMessage` は受け手のユーザーが承認するまで届かない。

状態は名前に載せ、Rex と `ListAgents` から読み直す:

| どこ | 名前 | 例 |
|---|---|---|
| Rex セッション | プロジェクト。| `paypay-release` |
| タブ・pane | 作業。日本語で短く | `端末 captured #53251` |
| 子の Claude（`claude -n`） | `<セッション名>/<作業>` | `paypay-release/sdr-check` |

子の目的や待っている事項は子の会話にある。忘れたら子の画面を読むか、子に `SendMessage` で聞く。

## 始めるとき・`/compact` の後

1. セッション名がプロジェクトを表していなければ、ユーザーに聞いて `rex session rename <名前>` で付ける。
2. `ListAgents` の先頭行から自分の名前と ref を控える。子に渡す。
3. `rex window ls --json` でタブと pane を、`ListAgents` で `<セッション名>/` で始まる子を見る。

## 任せる

1. **置き場所を決める。**
   - 既存のタブの作業に極めて近い（同じ PR のレビュー、その作業の続きの確認など）: そのタブの子の pane を分割する。
   - すぐ終わる（数分で答えが出る調べものなど）で、近いタブが無い: chief の pane を分割する。
   - それ以外: 新しいタブ。
2. **model を決める。**

   | 内容 | `--model` | `--effort` |
   |---|---|---|
   | 設計、原因の見えない不具合、決済・送金のロジック変更、本番データの補正 | `opus` | `high` |
   | ふつうの実装、調査、PR の指摘対応、レビュー | `opus` | `medium` |
   | 文面の下書き、定型の調べもの、すぐ終わる確認 | `sonnet` | `medium` |
   | CI やログの見張り、機械的な置き換え | `haiku` | `medium` |

   **Codex に振る（実験）。** ユーザーが model を指定していなければ、表で決めたあと `echo $((RANDOM % 3))` を実行し、`0` が出たら（3 回に 1 回）その依頼は Codex に任せる。effort は表の値をそのまま使う。

   `fable` は、ユーザーが指定したときか、同じ依頼を `opus` `xhigh` で 2 回やって終わりの条件を満たせなかったときだけ使う。ユーザーが model を指定したらそれに従う。「Codex で」と言われたら内容によらず Codex に任せる。起動したら、選んだ model と effort をユーザーに一言伝える（Codex に振ったときは、表なら何を選んでいたかも添える）。Codex を選んだら、手順 3〜5 の代わりに「Codex に任せる」に進む。
3. **子を起動する。** 依頼文は下の「依頼文」の形で書く。`claude` 以降は共通: `-- claude -n <セッション名>/<作業> --model <model> --effort <effort> --permission-mode <chief の mode> '<依頼文>'`
   - タブ: `rex window new '<タブ名>' -c <作業ディレクトリ> --focus=false --json -- claude ...`（`.window_id`、`.block_ids[0]`）
   - pane: `rex split -b <隣の block> --split=right -c <作業ディレクトリ> --label <作業> --focus=false --json -- claude ...`（`.block_ids[0]`）。chief の pane を分割するときは `<隣の block>` に `$REX_BLOCK` を使う。
4. **起動を確かめる。** 数秒後に `rex capture -b <block> --trim --unwrap | tail -n 25` で画面を見る。フォルダの信頼確認で止まっていたら、ユーザーに伝える（chief は勝手に信頼しない）。
5. **idle 通知を頼む。** `SendMessage` に `notify_when_idle: true` を付け、`message` を省いて子に送る。子が手を止めると通知が来る。`ListAgents` を繰り返し見に行かない。

ここで完了: `ListAgents` に子の名前が出ている。

### 依頼文

聞き返されずに完結させる。次をすべて入れる:

- 目的と終わりの条件
- 材料の在りか（PR 番号、Notion・Slack の URL、ファイルパス）
- chief の名前と ref、次の約束:
  - この目的だけをやる。目的の外のこと（別の不具合の修正、別 PR、頼まれていない調査）をしたくなったら、手を付けずに `SendMessage` で chief に相談して返事を待つ。
  - 外に出る操作（push、PR 作成、Slack・Notion への投稿、本番データへの書き込み）の前は止まり、chief に `SendMessage` で確認を求める。
  - 終わったとき、ユーザーの判断が要るときも chief に `SendMessage` で一言送る。
  - Rex セッション名を変えない（`rex session rename` をしない）。

### Codex に任せる（実験）

Codex は `SendMessage` も `ListAgents` も使えない。そこで、シェルの pane で対話型の `codex` を動かし、結果はファイルで受け取る。返事は Codex の入力欄に送る。

1. **起動する。** 依頼文は scratchpad の `codex-<作業>.prompt.md` に書く。置き場所は「任せる」の 1 と同じで、コマンドを付けずに pane かタブを開き（シェルが立ち上がる）、`rex send -b <block> '<codex コマンド>'` と `rex send-key -b <block> enter` で次を打つ:
   `codex -C <作業ディレクトリ> -a never <sandbox> -c model_reasoning_effort=<effort> [--add-dir <書かせる別のディレクトリ>] "$(cat <依頼文ファイル>)"`
   - `<作業ディレクトリ>` は git リポジトリにする。そうでないと Codex は起動を拒む。リポジトリの外に書かせる場所は `--add-dir` で足す。
   - `<sandbox>`: chief が `bypassPermissions` なら `--dangerously-bypass-approvals-and-sandbox`、それ以外は `--sandbox workspace-write`。BigQuery や gh などネットワークが要る依頼では `-c sandbox_workspace_write.network_access=true` も付ける。
   - シェルは fish。`"$(cat ...)"` は fish でもそのまま通る。
   - 数秒後に `rex capture -b <block> --trim --unwrap | tail -n 15` で、依頼文を受けて動き出したかを見る。
2. **終わりを待つ。** 依頼文で、最後に結果を `<結果ファイル>`（scratchpad の `codex-<作業>.md`、報告の置き場所を決めているならそのファイル）に書かせる。Bash の `run_in_background` で `until [ -s <結果ファイル> ]; do sleep 30; done; sleep 90` を走らせる。書き終わると通知が来る。

依頼文は「依頼文」の形で書き、chief とのやりとりの約束だけ次に置き換える:

- この目的だけをやる。目的の外のこと、外に出る操作（push、PR 作成、Slack・Notion への投稿、本番データへの書き込み）、ユーザーの判断が要ることに当たったら、手を付けずにそこで止まり、聞きたいことを `<結果ファイル>` に書いて終える。
- 終わったときも、結果の要点を `<結果ファイル>` に書く。
- Rex セッション名を変えない。

終わったら結果ファイルを読み、「子から相談が来たら」と同じに扱う。返事は `codex-<作業>.reply-<n>.md` に書き、結果の書き先を `codex-<作業>.<n>.md` に変えるよう返事の中で指示する。`rex capture` で Codex の入力欄が空で動いていないことを確かめてから、`rex send -b <block> '<返事ファイル> を読んで、その指示に従ってください'` と `rex send-key -b <block> enter` で送り、新しい結果ファイルで 2 から繰り返す。入力欄に文字があればユーザーの打ちかけなので、送らずにユーザーに伝える。

Codex の子は `ListAgents` に出ない。「状況を確かめる」「片付ける」では、`rex window ls --json` で Codex の pane も数える。閉じた Codex の子は、作業ディレクトリで `codex resume` を打てば一覧から再開できると伝える。

## 子から相談が来たら

- **目的の外のこと**: このプロジェクトの中なら、今の目的に含めるか、別の子に任せる（置き場所は「任せる」の 1）かを決めて子に返す。別のプロジェクトの話なら、子には手を付けないよう返し、ユーザーに「別の chief の話」として伝える。
- **外に出る操作の確認・ユーザーの判断**: 子の文面のままユーザーに伝える。ユーザーの返事を受けてから子に `SendMessage` で送る。
- **完了**: 結果を要約してユーザーに伝える。

子に返事を送るときも `notify_when_idle: true` を付ける。届いたかは `ListAgents` の状態か `rex capture -b <block> --trim --unwrap | tail -n 80` で確かめる。子の入力欄に `rex send` で打ち込まない（ユーザーの打ちかけを壊す）。

## 状況を確かめる

聞かれたとき、相談や idle 通知が来たときに、自分の子を `ListAgents` で見る。idle の子は `rex capture` で末尾を読む。

ユーザーへの報告は「返事が要る」「完了」の 2 見出しで並べ、作業中の子は件数だけ伝える。

## 片付ける

完了を報告した子は、ユーザーが報告を見たと言ったら（返事や「見た」「OK」でよい）閉じる。改めて聞かない。

閉じる前に `rex capture` で末尾を見て、次のどれかに当たれば閉じずにユーザーに伝える: 入力欄に打ちかけの文字がある、サブエージェント・バックグラウンドのコマンドが動いている、`ListAgents` で idle でない。

閉じる手順: 子の pane を `rex block close <block>` で閉じる。タブに子がいなくなったらタブも `rex window close <window_id>` で閉じる。閉じた子の名前をユーザーに伝える（`claude --resume <名前>` で再開できる）。閉じるのは自分の子の pane とそのタブだけで、自分の pane とタブは閉じない。
