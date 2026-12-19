# Lean Code Assurance Lab

[English](README.md) · **日本語**  |  [自分で試す](#自分で試す) · [検証結果](#lean-4の検証結果) · [全体設計](docs/architecture.ja.md) · [参考文献](docs/sources.md)

AI が書いたコードをレビューするとき、Lean を使うと見逃していた不具合を発見できるでしょうか。このラボでは、サービスの判定を一つ取り出し、Lean でモデルの性質を証明します。次に、同じ入力を Python・TypeScript・Rust などの実装に渡し、モデルと答えが一致するかを調べます。

## 最初の題材は予約の上限

**定員10枠のうち、予約済みは7枠。** あと3枠の申し込みは受け付け、4枠なら申し込み全体を断ります。

![7枠に3枠を足すと定員ちょうどの10枠で受理。4枠を足すと11枠になるため、4枠すべてを拒否。](docs/diagrams/capacity.ja.svg)

「定員を超えない」という条件だけなら、すべての予約を断るコードでも守れます。そこで[予約の仕様](Reservation.lean)には、**どんなときに必ず受理するか**と、そのときに返すべき合計も書きました。

## 証明と実装テストの違い

![Lean では自然数の全入力についてモデルの3つの性質を証明。同じ定義を実行し、Python と TypeScript の出力を各518件で照合。](docs/diagrams/evidence.ja.svg)

| [初回の実行記録](evidence/reservation-baseline.json) | 結果の読み方 |
| --- | --- |
| [3つの定理](Reservation.lean)・[公理の検査](Audit.lean) | 受理・拒否の条件と、受理後の合計が定員以下になることをモデル上で証明しました。3定理とも依存する公理はありませんでした。 |
| [Python と TypeScript](examples/reservation/) で各518件一致 | 3つの入力がそれぞれ0〜7の全512通りと、大きな整数を使う境界の6例で、Lean の答えと一致しました。 |
| [意図的に誤りを入れた対照](scripts/check.py)で40件の不一致 | `≤` を `<` に変えると満員ちょうどの予約を断ってしまいます。最初の不一致は `(定員, 予約済み, 申込数) = (0, 0, 0)`。Lean は 0 を返し、対照は拒否しました。 |

**保証の範囲**は、証明では1回の申し込みを扱うモデル、実装テストでは照合した入力までです。API での入力変換、同時予約、本番環境での動作には別の検証が必要です。[保証範囲の読み方](docs/architecture.ja.md)

## 自分で試す

[Elan を含む Lean 環境](https://lean-lang.org/install/)、Python 3.10 以上、Node.js 24 以上を用意し、リポジトリのルートで実行します。初回は[指定バージョンの Lean](lean-toolchain)を取得することがあります。

```sh
python scripts/check.py
```

環境に応じて `python3` を使ってください。[検証スクリプト](scripts/check.py)がモデルをビルドし、公理の検査と出力の照合を行います。結果の JSON では、公理への依存を `model_claim_axioms`、一致件数を `matching_rows`、対照実験を `negative_control` で確認できます。

[証明を順に読む](docs/walkthrough.ja.md) · [Linux の実行履歴](https://github.com/moruku36/lean-code-assurance-lab/actions/workflows/assurance.yml) · [Windows の検査手順](.github/workflows/reviewed-reservation.yml)

## Lean 4の検証結果

**Lean を加えると検出数は増えたか？**  [未見の変更6件を使った比較](docs/stage-1-lean-pilot-results.md#日本語)では、通常のテストだけでも、Lean を加えても、不具合3件をすべて検出し、正しい変更3件をすべて受け入れました。この小規模な比較で、**Lean による追加検出は0件**でした。[次の比較実験の設計](docs/experiments.ja.md)

### 実装とレビュー

| 題材 | 記録された結果 |
| --- | --- |
| [3言語での予約判定](docs/lean4agent.md#3言語の共通検証) | 入力を符号なし64ビット整数にそろえ、Python・TypeScript・Rust で**各141件**が一致しました。2台に分けた実験と[Windows 1台での追試](docs/reviewed-claims-pilot.md#日本語まとめ)で同じ結果でした。 |
| [レビュー済みの命題との照合](reviewed/README.md) | 以前の検査では命題の変更を見逃しました。現在の[Windows CI](.github/workflows/reviewed-reservation.yml)は、PR の比較元にある[契約](reviewed/ReservationClaims.lean)とモデルの定義・定理の型を照合します。独立したレビューを必須にするには別途設定が必要です。 |
| [MemWhale のシェル補完](docs/memwhale-recap-completion.ja.md) | `mw recap --json` の後に空白を入れると、日付の候補が2つ残るのが正解です。この例を含め、Bash・Fish・PowerShell・Zsh で**各20件すべて**が一致しました。 |

### チェックポイントのページ分割

| 題材 | 記録された結果 |
| --- | --- |
| [巨大整数とページ分割](docs/checkpoint-page.ja.md) | **各言語54件**のページ要求と、言語を交互に切り替える**12通り**の走査が一致しました。ファイルの内容が変わると、古いカーソルを拒否しました。 |
| [ファイルの一括走査](docs/checkpoint-walk.ja.md) | 合成データ1,000行から同じ28ページを取得。Linux でファイルを開く回数が**28回から1回**に減りました。処理時間は測っていません。 |
| [カーソルの引き継ぎ](docs/checkpoint-handoff.ja.md) | **40件**が期待値と一致しました。十進文字列のキーを JavaScript の `Number` に変換すると丸めが起き、ファイルのハッシュが正しくても同じ行が再表示される例がありました。 |

<details>
<summary>チェックポイントの実験を再現する</summary>

比較元のコミットを参照するため、履歴を含めてクローンします。Lean 4.19.0 が使える環境でリポジトリのルートから実行してください。Linux でファイルを開く回数も測るには、2つ目のコマンドに `--linux-file-events` を付けます。

```sh
python -B scripts/check_checkpoint_page.py
python -B scripts/check_checkpoint_walk.py
python -B scripts/check_checkpoint_handoff.py
```

[実行記録](evidence/) · [Lean4Agent の論文と検証手順](docs/lean4agent.md#日本語)

</details>

## 自分のサービスへの進め方

- **準備済み・未実行**　[OSS 貢献の収集専用モード](docs/oss-collect-only-pilot.md)では、Python の判定を一つだけ手動で確認する計画です。投稿や PR の承認には使いません。
- **計画中**　[Aeneas による Rust コードの変換](docs/architecture.ja.md)で、ソースと証明を結び付ける予定です。現在の Rust 実験では出力を照合しています。
- **既存サービスで試すには**　判定関数とその版、入力範囲を固定し、受理と拒否の両方について匿名化した例を用意します。[エージェントへの指示](AGENTS.md) · [実験計画](docs/experiments.ja.md)
