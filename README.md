# Lean Code Assurance Lab

**English** · [日本語](README.ja.md)  |  [Run the example](#replay-it) · [Results](#lean-4-results-so-far) · [Architecture](docs/architecture.md) · [Reading list](docs/sources.md)

Can Lean help reviewers catch mistakes in AI-generated code? This lab takes one decision at a time, proves a rule about a Lean model, then runs the same inputs through real implementations in Python, TypeScript or Rust.

## Start with a reservation

**Seven of ten places are booked.** A request for three should fill the last places. A request for four should be refused in full.

![Seven places are booked. Adding three reaches the limit of ten and succeeds. Adding four would reach eleven, so the entire request is refused.](docs/diagrams/capacity.en.svg)

“Never exceed capacity” sounds like a good rule. A function that rejects every request satisfies it too. That is why [the specification](Reservation.lean) also says **when the service must accept** and exactly which total it must return.

## What the proof covers

![Lean checks three claims about the model for all natural numbers. A separate test compares the compiled definition with Python and TypeScript on 518 inputs each.](docs/diagrams/evidence.en.svg)

| Evidence from the [first recorded run](evidence/reservation-baseline.json) | How to read it |
| --- | --- |
| [Three theorems](Reservation.lean) · [Axiom audit](Audit.lean) | Lean checked acceptance, refusal and the capacity bound for the model. The audit reported no axiom dependencies for these claims. |
| [Python and TypeScript](examples/reservation/) · 518 matches each | All 512 triples with values from 0 to 7, plus six large-integer cases, agreed with the executable Lean definition. |
| [Deliberately incorrect version](scripts/check.py) · 40 differences | Changing `≤` to `<` rejects exact fills. The first disagreement was `(0, 0, 0)`. Lean returned zero and the altered version refused. |

**Scope.** The proof applies to a single request in the model. The implementation results cover the tested inputs. API parsing, simultaneous writes and production behavior need separate tests. [Evidence boundaries](docs/architecture.md)

## Replay it

Install [Lean via Elan](https://lean-lang.org/install/), Python 3.10+ and Node.js 24+. Run this from the repository root. Elan may download the [pinned Lean version](lean-toolchain) on the first run.

```sh
python scripts/check.py
```

Use `python3` if needed. The [runner](scripts/check.py) builds the model, checks the theorem dependencies and compares outputs. In its JSON report, read `model_claim_axioms`, `matching_rows` and `negative_control` separately.

[Walk through the proof](docs/walkthrough.md) · [Linux replay logs](https://github.com/moruku36/lean-code-assurance-lab/actions/workflows/assurance.yml) · [Windows review checks](.github/workflows/reviewed-reservation.yml)

## Lean 4 results so far

**Did Lean find more bugs?** In the [six-revision pilot](docs/stage-1-lean-pilot-results.md), both reviewers found all three defects and accepted all three valid changes. Adding Lean found **no additional defects** in this small comparison. The [research plan](docs/experiments.md) describes how to test that question on fresh cases.

### Implementations and review

| Case | Recorded result |
| --- | --- |
| [Three-language reservations](docs/lean4agent.md#three-language-reservation-pilot) | Python, TypeScript and Rust matched **141 cases each** on a shared unsigned 64-bit input domain. The [Windows replay](docs/reviewed-claims-pilot.md) repeated the split-host result. |
| [Reviewed claims](reviewed/README.md) | An earlier check missed a change to a theorem statement. The [Windows PR workflow](.github/workflows/reviewed-reservation.yml) now checks the model and theorem types against the [contract at the PR base](reviewed/ReservationClaims.lean). Enforcing independent review requires repository settings. |
| [MemWhale shell completion](docs/memwhale-recap-completion.ja.md) (Japanese) | After `mw recap --json` and a space, two date flags should remain. Bash, Fish, PowerShell and Zsh each matched **20/20** cases. |

### Checkpoint pagination

| Case | Recorded result |
| --- | --- |
| [Exact pagination](docs/checkpoint-page.md) | **54 requests per language** and **12 alternating traversals** matched the reference. Both implementations rejected a stale cursor after the snapshot changed. |
| [One-buffer traversal](docs/checkpoint-walk.md) | The same **28 pages** from 1,000 synthetic rows took **one file open instead of 28** on Linux. Elapsed time was not measured. |
| [Cursor handoff](docs/checkpoint-handoff.md) | **40 handoffs** matched. Converting a decimal key to JavaScript `Number` could round it and repeat a row even with the correct snapshot hash. |

<details>
<summary>Replay the checkpoint experiments</summary>

Use a full Git clone so the scripts can read the baseline revisions. Run each command from the repository root with Lean 4.19.0 on your path. To count file opens on Linux, add `--linux-file-events` to the second command.

```sh
python -B scripts/check_checkpoint_page.py
python -B scripts/check_checkpoint_walk.py
python -B scripts/check_checkpoint_handoff.py
```

[Recorded results](evidence/) · [Lean4Agent workflow notes](docs/lean4agent.md)

</details>

## Where the research goes next

- **Prepared, not run** · The [collect-only pilot](docs/oss-collect-only-pilot.md) covers one Python decision for OSS contributions. It is an optional review exercise with no submission authority.
- **Planned** · [Rust source translation with Aeneas](docs/architecture.md#language-adapters) would connect a proof to translated code. The existing Rust experiment compares outputs.
- **Bring a service** · Pin one function and revision, state the input domain, then supply sanitized examples of both acceptance and refusal. [Agent instructions](AGENTS.md) · [Study protocol](docs/experiments.md)
