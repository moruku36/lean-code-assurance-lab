# `mw recap` の補完候補をLeanで証明し、4つのシェルで確かめる

[日本語README](../README.ja.md) · [仕様の証明と実装の照合](architecture.ja.md)

`mw recap --json ` と打ち、末尾に空白を置いて Tab を押す。もう一度 `--json` が出てはいけない。では、何も出なければ正しいのか？ **日付はまだ選べるので、`--week` と `--yesterday` の両方が必要**だ。これが今回のケース04だ。

[MemWhale Issue #842](https://github.com/wuisabel-gif/MemWhale/issues/842) に対する [PR #901](https://github.com/wuisabel-gif/MemWhale/pull/901) では、この「何を出し、何を出さないか」を独立したLeanモデルで証明した。難しかったのは、シェルが本当に候補を出していないのか、測り方が悪くて見えないのかを区別することだった。

検証した版：[変更前 `43a492190d210a465fe40e24d079c99ca1de449c`](https://github.com/wuisabel-gif/MemWhale/commit/43a492190d210a465fe40e24d079c99ca1de449c) → [変更後 `89b38e3d92251e9a01f9338d0d0bb5c941168899`](https://github.com/wuisabel-gif/MemWhale/commit/89b38e3d92251e9a01f9338d0d0bb5c941168899)

## 1. 実装前に期待値を決める

Issueと変更前のCLI仕様をもとに、日付と出力形式を別々に扱うことにした。**確定した単語**は完全一致で判定する。**入力中の単語**は候補を絞る接頭辞にしか使わない。引用符のない小文字のASCII入力で、カーソルは行末にあるとした。

| ID | `mw recap` の後の確定語 | 入力中 | 期待する候補 |
| --- | --- | --- | --- |
| 01 | なし | 空 | `--json`, `--week`, `--yesterday` |
| 04 | `--json` | 空 | `--week`, `--yesterday` |
| 05 | `--week --json` | 空 | なし |
| 11 | `--week` | `--y` | なし |
| 12 | `--week` | `--j` | `--json` |
| 16 | `--markdown` | 空 | `--week`, `--yesterday` |
| 18 | `--weekly` | 空 | `--json`, `--week`, `--yesterday` |

`--markdown` は形式の選択として数えるが、今回の候補には加えない。`--weekly` は `--week` ではない。重複や競合を含む入力も、コマンドが有効かではなく「次に何を提示するか」で判定する。こうして20例と期待値、証明する5命題、わざと間違える対照例を先に固定した。

各シェルの実装を変更した後、まず通常のテストを行った。最終版ではBash・Zsh・Fishの構文検査、`python3 -B scripts/test-completion-commands.py -v`（7件）、`bash scripts/test-recap-completion.bash`（20件）、`pwsh -NoProfile -NonInteractive -NoLogo -File scripts/test-powershell-completion.ps1` が通った。

## 2. Leanで「出すべき場合」まで証明する

確定語のリストを `xs`、接頭辞を `p`、候補を `f` とし、判定を `offers xs p f : Bool` に絞った。`dateUsed` は日付のどちらかが指定済みか、`formatUsed` はJSONかMarkdownが指定済みかを返す。以下は20例に限らず、任意の文字列リストと接頭辞についての命題だ。

| 定理 | モデルで示したこと |
| --- | --- |
| `date_iff` | 日付候補を出す ⇔ 接頭辞が一致し、日付が未指定 |
| `json_iff` | `--json` を出す ⇔ 接頭辞が一致し、形式が未指定 |
| `date_block` | 日付が指定済みなら、日付候補は両方とも出さない |
| `json_block` | 形式が指定済みなら、`--json` を出さない |
| `other_block` | 上の3候補以外の文字列は出さない |

後ろの3つだけなら、常に `false` を返す関数でも通ってしまう。最初の2つの **⇔（必要十分条件）** が、ケース04で日付候補を両方とも出すことを要求する。

たとえば `json_iff` では `unfold offers` で定義を開く。`--json` と日付2種の比較は偽、自分自身との比較は真だ。このような定数同士の比較を `by decide` で補助定理にして `rw` で置き換えると、残るのは接頭辞の一致と形式の使用状況だけになる。2つの真偽値を `cases` で場合分けし、`simp` で各場合を閉じた。入力文字列そのものを列挙する必要はない。

初回は `other_block` 用の補助定理 `beq_false_of_ne` が標準の同名定理と衝突して失敗した。自作の宣言だけを削り、標準定理で「等しくない」という仮定から `==` が `false` になることを導いた。仕様も5命題も変えていない。`#check` で各定理の型を照合し、`#print axioms` で調べた公理は5つとも `[propext]`（同値な命題を等しいとみなす公理）のみだった。

## 3. 実際の補完と照合する

ここからは当時のLinux上での実測記録だ。末尾のLeanファイルだけで再実行できる範囲とは異なる。証明に使った同じ `offers` を20例で評価し、**事前の期待値・Leanの出力・各シェルの候補**を照合した。説明文や順序、ファイル候補は無視し、対象の3フラグと、出てはいけない `--markdown` は重複を残して比較した。

| シェル | どこで候補を観測したか | 最終版の一致 |
| --- | --- | --- |
| Bash 5.2.15 | `linux/completions/mw.bash` の `_mw_complete` が返す `COMPREPLY` | 20/20 |
| Fish 3.6.0 | `linux/completions/mw.fish` を読み込み `complete -C` | 20/20 |
| PowerShell 7.7.1 | `crates/mw-cli/shell/mw-completion.ps1` を読み込み `TabExpansion2` の `CompletionText` | 20/20 |
| Zsh 5.9 | `linux/completions/_mw` を呼ぶ行エディタ（ZLE）の候補数と挿入結果 | 20/20 |

**実装の問題を見つけたのは、証明ではなく実測だ。** 通常テストと証明が通った初期版でも、ケース01でFishとZshの対象候補が空だった。

- **Fish** は12/20。空の接頭辞では長いオプションの登録だけでは候補が出なかった。`--` を足して試すと候補は出たが、それでは別の入力になる。空のときだけ候補を明示する処理を追加した。
- **Zsh** は全20例で空。期待も空だった8例すら成功と数えなかった。通常のTab操作と `_arguments` の追跡で、候補探索の手前で処理が止まると分かった。確定語から残りの候補を決め、`words` と `CURRENT` を局所的に設定して、`recap` と入力中の語を `_arguments` に渡すようにした。
- **Zshの測り方**も直した。修正後は通常のTabで候補が見えるのに、`compadd` の呼び出しを捕捉する方法では拾えなかった。そこでZLEの `compstate[nmatches]` を読み、候補を1つずつ挿入した後の `BUFFER` を記録した。最終版ではケース01は3件、05は0件。空の8例は補完関数の呼び出しと戻り値も確認し、候補を使い切ったか接頭辞が合わない場合に限っていた。

20例の外にも問題があった。別途レビューと実測で、Fishで `mw search recap --j` にも候補が出ることと、Bashで `mw health --x` の終了状態が変わることを確認した。新しい処理を `recap` に限定し、変更前との比較と上の検査をやり直した。

**負の対照：** 各シェルのケース04の観測結果にだけ、メモリ上で `--json` を足した。同じ照合で4シェルとも04だけが不一致になった。これは比較が余計な候補を検出できるかの検査で、提出した実装に誤りを入れたわけではない。

## 4. 自分で証明と20例を再実行する

末尾のコードを `Recap.lean` として保存し、Lean 4.19.0 の環境で実行する。使うのは標準ライブラリだけで、予約の例の検査スクリプトは使わない。

```sh
lean --version
lean -DwarningAsError=true Recap.lean
```

終了コードは0。5つの定理の型、各定理の `depends on axioms: [propext]`、最後に `#eval` の20行が出る。たとえば `04|J|.|WY` は「04番、JSON指定済み、接頭辞なし、候補は日付2種」。`#eval` が出すのはモデルの計算結果なので、下の期待値と別に照合する。

<details>
<summary>20行の期待値（ID | 確定語 | 接頭辞 | 候補）</summary>

`J` = `--json`、`W` = `--week`、`Y` = `--yesterday`、`M` = `--markdown`、`X` = `--weekly`。`-` は確定語または候補なし、`.` は空の接頭辞。

```text
01|-|.|JWY
02|W|.|J
03|Y|.|J
04|J|.|WY
05|WJ|.|-
06|JW|.|-
07|YJ|.|-
08|JY|.|-
09|-|--j|J
10|J|--w|W
11|W|--y|-
12|W|--j|J
13|J|--j|-
14|WY|.|J
15|JJ|.|WY
16|M|.|WY
17|MW|.|-
18|X|.|JWY
19|-|--q|-
20|J|--y|Y
```

</details>

**限界：** 証明の対象はLeanの判定関数であり、実装との一致は固定した20例×4シェルの範囲に限る。シェルの比較器はこの文書に含まれない。引用符、行の途中での補完、端末の表示、`mw` 本体の実行やデータ処理は検証していない。この事例はCIの必須チェックではない。

<details>
<summary>Recap.lean（検証した全文）</summary>

```lean
import Std

def flagJson : String := "--json"
def flagWeek : String := "--week"
def flagYesterday : String := "--yesterday"
def flagMarkdown : String := "--markdown"
def flagWeekly : String := "--weekly"

def dateUsed (xs : List String) : Bool :=
  xs.contains flagWeek || xs.contains flagYesterday

def formatUsed (xs : List String) : Bool :=
  xs.contains flagJson || xs.contains flagMarkdown

def offers (xs : List String) (pref : String) (f : String) : Bool :=
  f.startsWith pref &&
    (((f == flagWeek || f == flagYesterday) && !dateUsed xs) ||
     (f == flagJson && !formatUsed xs))

private theorem week_beq_week : (flagWeek == flagWeek) = true := by decide
private theorem week_beq_json : (flagWeek == flagJson) = false := by decide
private theorem yesterday_beq_week : (flagYesterday == flagWeek) = false := by decide
private theorem yesterday_beq_yesterday : (flagYesterday == flagYesterday) = true := by decide
private theorem yesterday_beq_json : (flagYesterday == flagJson) = false := by decide
private theorem json_beq_week : (flagJson == flagWeek) = false := by decide
private theorem json_beq_yesterday : (flagJson == flagYesterday) = false := by decide
private theorem json_beq_json : (flagJson == flagJson) = true := by decide

theorem date_iff (xs : List String) (p f : String)
    (hf : f = flagWeek ∨ f = flagYesterday) :
    offers xs p f = true ↔ f.startsWith p = true ∧ dateUsed xs = false := by
  cases hf with
  | inl h =>
    subst h
    unfold offers
    rw [week_beq_week, week_beq_json]
    cases flagWeek.startsWith p <;> cases dateUsed xs <;> simp
  | inr h =>
    subst h
    unfold offers
    rw [yesterday_beq_week, yesterday_beq_yesterday, yesterday_beq_json]
    cases flagYesterday.startsWith p <;> cases dateUsed xs <;> simp

theorem json_iff (xs : List String) (p : String) :
    offers xs p flagJson = true ↔ flagJson.startsWith p = true ∧ formatUsed xs = false := by
  unfold offers
  rw [json_beq_week, json_beq_yesterday, json_beq_json]
  cases flagJson.startsWith p <;> cases formatUsed xs <;> simp

theorem date_block (xs : List String) (p : String) (h : dateUsed xs = true) :
    offers xs p flagWeek = false ∧ offers xs p flagYesterday = false := by
  constructor
  · unfold offers
    rw [week_beq_week, week_beq_json, h]
    cases flagWeek.startsWith p <;> rfl
  · unfold offers
    rw [yesterday_beq_week, yesterday_beq_yesterday, yesterday_beq_json, h]
    cases flagYesterday.startsWith p <;> rfl

theorem json_block (xs : List String) (p : String) (h : formatUsed xs = true) :
    offers xs p flagJson = false := by
  unfold offers
  rw [json_beq_week, json_beq_yesterday, json_beq_json, h]
  cases flagJson.startsWith p <;> rfl

theorem other_block (xs : List String) (p f : String)
    (hw : f ≠ flagWeek) (hy : f ≠ flagYesterday) (hj : f ≠ flagJson) :
    offers xs p f = false := by
  have hbw : (f == flagWeek) = false := beq_false_of_ne hw
  have hby : (f == flagYesterday) = false := beq_false_of_ne hy
  have hbj : (f == flagJson) = false := beq_false_of_ne hj
  unfold offers
  rw [hbw, hby, hbj]
  cases f.startsWith p <;> rfl

#check date_iff
#check json_iff
#check date_block
#check json_block
#check other_block

#print axioms date_iff
#print axioms json_iff
#print axioms date_block
#print axioms json_block
#print axioms other_block

structure CaseInput where
  caseId : String
  completedCodes : List Char
  pref : String

def codeToFlag : Char → String
  | 'J' => flagJson
  | 'W' => flagWeek
  | 'Y' => flagYesterday
  | 'M' => flagMarkdown
  | 'X' => flagWeekly
  | _   => ""

def completedKey (codes : List Char) : String :=
  if codes.isEmpty then "-" else String.mk codes

def prefKey (pref : String) : String :=
  if pref.isEmpty then "." else pref

def encodeOffers (xs : List String) (pref : String) : String :=
  let out : List Char :=
    (if offers xs pref flagJson then ['J'] else []) ++
    (if offers xs pref flagWeek then ['W'] else []) ++
    (if offers xs pref flagYesterday then ['Y'] else [])
  if out.isEmpty then "-" else String.mk out

def renderCase (c : CaseInput) : String :=
  let xs := c.completedCodes.map codeToFlag
  let out := encodeOffers xs c.pref
  s!"{c.caseId}|{completedKey c.completedCodes}|{prefKey c.pref}|{out}"

def fixedCases : List CaseInput :=
  [ ⟨"01", [], ""⟩
  , ⟨"02", ['W'], ""⟩
  , ⟨"03", ['Y'], ""⟩
  , ⟨"04", ['J'], ""⟩
  , ⟨"05", ['W', 'J'], ""⟩
  , ⟨"06", ['J', 'W'], ""⟩
  , ⟨"07", ['Y', 'J'], ""⟩
  , ⟨"08", ['J', 'Y'], ""⟩
  , ⟨"09", [], "--j"⟩
  , ⟨"10", ['J'], "--w"⟩
  , ⟨"11", ['W'], "--y"⟩
  , ⟨"12", ['W'], "--j"⟩
  , ⟨"13", ['J'], "--j"⟩
  , ⟨"14", ['W', 'Y'], ""⟩
  , ⟨"15", ['J', 'J'], ""⟩
  , ⟨"16", ['M'], ""⟩
  , ⟨"17", ['M', 'W'], ""⟩
  , ⟨"18", ['X'], ""⟩
  , ⟨"19", [], "--q"⟩
  , ⟨"20", ['J'], "--y"⟩
  ]

def evalCases : IO Unit := do
  for c in fixedCases do
    IO.println (renderCase c)

#eval evalCases
```

</details>
