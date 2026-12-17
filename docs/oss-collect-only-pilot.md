# OSS contribution pilot: the `collect-only` decision / OSS貢献の試験運用

**Scope:** one local, report-only review. **Status:** prepared, not run. No CI requirement, scheduler change, target enablement, or upstream submission.

## 対象と仕様

[参照実装](https://github.com/moruku36/oss-contributor-agent/blob/4f515732b16a04545e9484e74b1339042df400fe/src/config.py#L62-L75) の `Target.ensure_attempt_allowed` だけを対象にする。対象のソースコミットは `4f515732b16a04545e9484e74b1339042df400fe`。Lean側の仕様はレビューした版のコミットに固定し、候補コードと同時に書き換えない。

- 無効な対象は拒否。対象が有効でも、`collect-only` は拒否。それ以外のターゲット設定で拒否を上書きできない。
- 有効、かつモードが明示的に `full` の場合だけ、この関数の判定を通る。**通過は実行・送信の承認ではない。** テストの `full` はメモリ上の合成オブジェクトだけに使う。
- 既定値は `collect-only`。入力ファイルの検証は既存テストで確認し、このパイロットのLean定理の対象外とする。

| 有効 | モード | 期待 |
| --- | --- | --- |
| false | collect-only | 拒否 |
| false | full | 拒否 |
| true | collect-only | 拒否 |
| true | full | この判定だけ通過 |

## 実行役への手順

1. 2つのリポジトリを隔離した作業場所で用意する。初回は上記の固定コミットを候補として、変更を加えずにベースラインを測る。トークンや認証データは作業環境へ渡さない。既存のローカル依存を利用できなければ未実行と報告する。
2. OSS側では `python -m pytest -q tests/test_config.py` を実行する。続いてLean側の独立モデルで「無効は拒否」「収集専用は拒否」「有効な full は通過」を証明する。Leanはこのリポジトリの `lean-toolchain` に固定し、警告をエラーにしてビルドし、各定理の `#print axioms` を確認する。未完の証明や新たな仮定を追加して通過させない。
3. 上表の各入力をLeanの実行可能モデルと**実際のPythonメソッド**に渡して照合する。実装側では正常リターンだけを通過、`CollectOnlyViolation` だけを拒否とし、その他の例外は実行エラーにする。たとえば `build_command` と `test_command` が設定された有効な収集専用オブジェクトも拒否と照合する。コマンドの文字列は実行しない。負の対照として、メモリ上だけで「有効なら収集専用でも通す」判定を用意し、対応する行で落ちることを確認する。
4. 報告に、両リポジトリのSHA、コマンドとバージョン、通常テストの結果、Leanの定理名と公理、実コードとの一致件数、負の対照、最初の不一致か未実行理由を分けて残す。**仕様の証明・有限ケースでの一致・運用フロー全体の保証は別物。** 既存テストと同じ結果しか得られなかった場合もそう記す。

このパイロットは1回だけ手動で実行する。朝の収集設定、承認フロー、CI必須化、外部OSSへの投稿やPR作成は変更しない。わざと壊した判定もコミットしない。

## Operator summary (English)

Freeze a reviewed specification before checking a candidate. At the pinned revision, exercise only the pure authorization decision: allow entry to the next local stage iff the target is enabled and its mode is explicitly `full`. “Allowed by this gate” never grants approval to submit. Use synthetic in-memory targets, not configuration changes. Run the project's configuration tests, check the Lean claims and their axioms, compare the actual Python method against the executable specification on the four rows above plus the populated-command case, and demonstrate that the comparison rejects an intentionally incorrect local control. Report all results separately. This is not a proof of every caller, configuration parsing, actual operations, or the submission workflow. No production, scheduler, CI, or upstream changes.
