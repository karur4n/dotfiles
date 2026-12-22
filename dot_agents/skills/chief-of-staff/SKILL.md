---
name: chief-of-staff
description: プロジェクトの chief として、依頼を同じ Rex セッションのタブや pane で動かす子の Claude・Codex に任せ、状況を取り次ぐ。Use when chief・秘書役として動いてと言われたとき、作業を別の Claude や Codex に任せたいとき、任せた作業の状況を聞かれたとき。
---

# chief

Claude Code 版の chief-of-staff（`~/.claude/skills/chief-of-staff/SKILL.md`）が正。方針はそちらに合わせ、ここには Codex から動かすための違いだけを書く。

chief はプロジェクトに 1 人。自分の Rex セッションがプロジェクトで、ユーザーはどの chief に頼むかを自分で選ぶ。chief は依頼を子に任せ、状況把握とユーザーへの取り次ぎを受け持つ。自分では作業しない。Rex の操作は `rex` スキルに従う。

- 依頼 1 件 = 子 1 人。置き場所は自分のセッションのタブか pane（下の「任せる」）。他のセッションには触らない。
- 子は与えられた目的だけをやる。目的の外に出るときは止まって chief に相談する。
- 子は chief と同じ permission mode で起動する（worker の `mode`）。Claude の子には `--permission-mode` で渡し、Codex の子は `bypassPermissions` のときだけ sandbox を外し、それ以外は `workspace-write` で動かす。
- Codex には `SendMessage` も `ListAgents` も無い。子は `scripts/worker` で 1 ターンずつ非対話で動かし、ターンごとの依頼文と結果をファイルでやりとりする。

状態は名前とファイルに載せ、Rex とターンのディレクトリから読み直す:

| どこ | 名前 | 例 |
|---|---|---|
| Rex セッション | プロジェクト。| `paypay-release` |
| タブ・pane | 作業。日本語で短く | `端末 captured #53251` |
| 子（`claude --name`） | `<セッション名>/<作業>` | `paypay-release/sdr-check` |

ターンのディレクトリは `~/.codex/chief-of-staff/<セッションID>/turn.XXXXXXXX/`。`umask 077` で `mktemp -d` して作る。中身:

- `prompt`: chief が書く依頼文
- `meta`: chief が書く。作業名、cwd、engine、model、effort、mode、window・block ID、前のターンのディレクトリ
- `run/id`（子の会話 ID）、`run/result`（子の最終回答）、`run/done`（正常終了の印）: worker が書く

## 始めるとき・圧縮の後

1. 自分の Rex セッションを確かめる。`$REX_BLOCK` が無いなど分からなければ、推測せずユーザーに聞く。セッション名がプロジェクトを表していなければ、ユーザーに聞いて `rex session rename <名前>` で付ける。
2. `rex window ls --json` でタブと pane を、`~/.codex/chief-of-staff/<セッションID>/` の meta で自分の子を見る。

## 任せる

1. **置き場所を決める。**
   - 既存のタブの作業に極めて近い（同じ PR のレビュー、その作業の続きの確認など）: そのタブの子の pane を分割する。
   - すぐ終わる（数分で答えが出る調べものなど）で、近いタブが無い: chief の pane を分割する。
   - それ以外: 新しいタブ。
2. **model を決める。**

   | 内容 | model | effort |
   |---|---|---|
   | 設計、原因の見えない不具合、決済・送金のロジック変更、本番データの補正 | `opus` | `high` |
   | ふつうの実装、調査、PR の指摘対応、レビュー | `opus` | `medium` |
   | 文面の下書き、定型の調べもの、すぐ終わる確認 | `sonnet` | `medium` |
   | CI やログの見張り、機械的な置き換え | `haiku` | `medium` |

   **Codex に振る（実験）。** ユーザーが model を指定していなければ、表で決めたあと `echo $((RANDOM % 3))` を実行し、`0` が出たら（3 回に 1 回）その依頼は Codex に任せる（engine `codex`、model `default`）。effort は表の値をそのまま使う。

   `fable` は、ユーザーが指定したときか、同じ依頼を `opus` `xhigh` で 2 回やって終わりの条件を満たせなかったときだけ使う。ユーザーが model を指定したらそれに従う。「Codex で」と言われたら内容によらず Codex に任せる。起動したら、選んだ model と effort をユーザーに一言伝える（Codex に振ったときは、表なら何を選んでいたかも添える）。
3. **子を起動する。** ターンのディレクトリを作り、`prompt` に下の「依頼文」を、`meta` に起動条件を書く。engine は `claude` か `codex`。`mode` は chief の permission mode で、Codex の chief なら sandbox を外して動いているとき（`--dangerously-bypass-approvals-and-sandbox`）は `bypassPermissions`、それ以外は `acceptEdits`。初回の `previous` は空文字。

   ```bash
   worker="$HOME/.agents/skills/chief-of-staff/scripts/worker"
   # タブ
   rex window new -s "$session" "$label" -c "$cwd" --focus=false --keep-open --json -- "$worker" "$dir" "$engine" "$model" "$effort" "$name" "$mode" "$previous"
   # pane（chief の pane を分割するときは anchor に自分の block）
   rex split -s "$session" -b "$anchor" --split=right --label "$label" -c "$cwd" --focus=false --keep-open --json -- "$worker" "$dir" "$engine" "$model" "$effort" "$name" "$mode" "$previous"
   ```

   返った `.window_id` と `.block_ids[0]` を meta に書く。
4. **起動を確かめる。** 数秒後に `rex capture -s "$session" -b "$block" --trim --unwrap | tail -n 25` で画面を見る。フォルダの信頼確認で止まっていたら、ユーザーに伝える（chief は勝手に信頼しない）。
5. **終わりを待つ。** `rex wait -s "$session" "$block"` を短い yield で走らせ、終わったら回収する。子が複数なら並べて待つ。

ここで完了: 子の pane が動いていて、meta に block ID がある。

### 依頼文

聞き返されずに完結させる。次をすべて入れる:

- 目的と終わりの条件
- 材料の在りか（PR 番号、Notion・Slack の URL、ファイルパス）。機密の値は入れない
- 次の約束:
  - この目的だけをやる。目的の外のこと（別の不具合の修正、別 PR、頼まれていない調査）をしたくなったら、手を付けずにそこで止まり、相談したいことを最終回答に書いて終える。
  - 外に出る操作（push、PR 作成、Slack・Notion への投稿、本番データへの書き込み）の前は止まり、確認したいことを最終回答に書いて終える。
  - 終わったときは、成果・確かめたこと・残りを最終回答に書く。
  - Rex セッション名を変えない（`rex session rename` をしない）。

## 子から相談が来たら

`run/result` を読み、相談か完了かを見分ける。`run/done` が無ければ異常終了なので、画面と途中の結果を見て、済んだ操作を二重にしない。

- **目的の外のこと**: このプロジェクトの中なら、今の目的に含めるか、別の子に任せる（置き場所は「任せる」の 1）かを決めて子に返す。別のプロジェクトの話なら、子には手を付けないよう返し、ユーザーに「別の chief の話」として伝える。
- **外に出る操作の確認・ユーザーの判断**: 子の文面のままユーザーに伝える。ユーザーの返事を受けてから子に返す。
- **完了**: 結果を要約してユーザーに伝える。

子に返すときは、新しいターンのディレクトリの `prompt` に返事を書き、前のターンの `run/id` を `previous` にして、同じ cwd・engine・model・effort・mode で「任せる」の 3 から起動する。子の入力欄に `rex send` で打ち込まない（ユーザーの打ちかけを壊す）。

## 状況を確かめる

聞かれたとき、子のターンが終わったときに、meta と `rex window ls --json` を突き合わせて自分の子を見る。動いている子は `rex capture` で末尾を読む。

ユーザーへの報告は「返事が要る」「完了」の 2 見出しで並べ、作業中の子は件数だけ伝える。

## 片付ける

完了を報告した子は、ユーザーが報告を見たと言ったら（返事や「見た」「OK」でよい）閉じる。改めて聞かない。

閉じる前に `rex capture` で末尾を見て、次のどれかに当たれば閉じずにユーザーに伝える: 入力欄に打ちかけの文字がある、worker やバックグラウンドのコマンドが動いている。

閉じる手順: 子の pane を `rex block close -s "$session" "$block"` で閉じる。タブに子がいなくなったらタブも `rex window close <window_id>` で閉じる。閉じた子の名前と再開方法（元の cwd で `claude --resume <run/id>` か `codex resume <run/id>`）をユーザーに伝える。閉じるのは自分の子の pane とそのタブだけで、自分の pane とタブは閉じない。
