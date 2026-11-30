# Reviewed reservation claims: November 30, 2026

[English README](../README.md) · [日本語README](../README.ja.md)

## What was tested

The kernel verifies a proof of the supplied statement. That does not show that the statement is still the one a maintainer reviewed. The trial added a separate check of the reservation theorem types before assessing a candidate.

| Change in the trial | Lean build and axiom audit | Reviewed-statement check |
| --- | --- | --- |
| Original model and claims | Pass | Pass |
| Rewrite proof bodies, leaving the claims unchanged | Pass | Pass |
| Narrow the acceptance theorem from `≤` to `<`, without changing runtime behavior | Pass | Rejected |
| Keep theorem statements unchanged and change a shared predicate from `≤` to `<` | Candidate compiles | Rejected in an isolated local follow-up with the PR #4 checker |

In the original local baseline experiment the narrowed theorem also passed 518 executable comparisons each in Python and TypeScript. Those outputs were not changed by the theorem edit. In [the GitHub-hosted native Windows trial](https://github.com/moruku36/lean-code-assurance-lab/actions/runs/46373071168), Python, TypeScript, and Rust each matched Lean on 141 cases using the separate three-language harness. These are finite comparisons, not proofs of those implementations.

## What is proposed, not installed

[Draft PR #4](https://github.com/moruku36/lean-code-assurance-lab/pull/4) separates the reviewed model and theorem types from the candidate. The proposed Windows check reads the contract at the exact PR base revision; it compares both the model definition and theorem types. [Its initial CI run](https://github.com/moruku36/lean-code-assurance-lab/actions/runs/46373236257) tested the proposed contract in bootstrap mode, not a protected base. Branch protection and independent approval are not installed. This documentation does not merge the checker, workflow, or ownership settings.

[Forall-Lean-Agent](https://arxiv.org/abs/2610.00885) motivated separating statement review from proof checking. [ProofPatch §7.2](https://arxiv.org/html/2611.01357#S7.SS2) also tracks dependencies and invalidates review records when their basis changes. This reservation experiment only covers one frozen model and three claims; it does not implement ProofPatch's general dependency tracking or review records.

## 日本語まとめ

- 証明の書き方だけを変えると通過し、「上限ちょうどでも受理」を「上限未満なら受理」に弱めると命題照合で不合格。後者もLeanのビルドと公理監査は通った。
- 定理本文を変えず、参照先の条件だけを変えた場合も、予約モデルで再現して照合が拒否することを確認した。この追加試験はローカルであり、一般の依存関係を監視する実装ではない。
- GitHub Actionsの同じWindows環境でPython・TypeScript・Rustが各141件、Leanと一致。これは有限の実行比較で、3言語実装を証明したわけではない。
- 照合基準を候補とは別に管理し、PRの比較元から読む導入案はドラフト。初回CIは通過したが `main` の保護・独立した承認経路は未設定。この記録で検証機能を有効化したわけではない。
