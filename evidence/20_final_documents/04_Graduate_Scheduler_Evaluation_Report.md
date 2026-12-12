# Graduate Scheduler Evaluation

FocusNFlow | Team Boomers | 11 December 2026 (America/New_York)
Tested main: `ba2c4b64cbb272f30ff76642f231fad7ac7834d4`

## Method and reproducibility

The unchanged repository tool/scheduler_evaluation.dart was invoked (eight original scenarios, 31 printed algorithm comparisons). A separate evidence-only Flutter harness then measured 23 structured scenarios across all four algorithms: 92 result records. Each used one warm-up plus 31 timed executions; median microseconds are reported. Repetitions are measurements, not unique tests.

Inputs, scheduled blocks, unscheduled reasons, all raw runtime samples, overlap/deadline/prerequisite counts, workload distribution and search-limit flags are retained in benchmark_results JSON and CSV. Scenario dates are deterministic 7 December 2026, independent of phone QA dates. The harness checks input immutability and applicable scheduling invariants.

| Algorithm | Actual implementation semantics |
| --- | --- |
| EDF | Orders by earliest deadline; places complete tasks into free windows. Does not enforce prerequisite ordering or configured breaks. |
| Slack | Prioritizes deadline slack using estimates; baseline lacks prerequisite/break constraints. Missing estimates measured by harness; UI can disable comparison when estimates are absent. |
| Prerequisite-aware | Respects prerequisite readiness and completion; reports cycles/missing dependencies; baseline does not impose bounded-search break semantics. |
| Bounded | Bounded search up to 10,000 states/depth64 with seeded solution; maximizes task count then importance*3+difficulty, minutes, lower daily peak. Inserts breaks; may reach limit without optimality guarantee. No daily cap exists. |

## Observed outcomes

Across all 92 structured records, overlaps=0 and deadline violations=0. Prerequisite-aware and bounded had zero prerequisite-order violations; EDF/Slack violations reflect their narrower contract. Do not compare their throughput as if every constraint were identical.

Search benefit: EDF 2/3, Slack 3/3, prerequisite-aware 2/3, bounded 3/3. Exact-fit baseline: all 1/1, with bounded slower. Daily balancing: all 2/2; peak workload EDF60 minutes versus bounded30. Large70: all schedule70 with the seed; bounded reaches limit and has median 10.068968 seconds versus baseline medians approximately 307-320 microseconds. Host debug timing does not equal Android release latency.

## Measured scenario table

Cells show tasks scheduled / eligible tasks. Full CSV includes each algorithm runtime, unscheduled minutes, daily load and all violation fields. The final column is bounded median microseconds.

| Scenario | EDF | Slack | Prerequisite-aware | Bounded search | Bounded us |
| --- | --- | --- | --- | --- | --- |
| Normal | 3/3 | 3/3 | 3/3 | 3/3 | 506 |
| Exact fit | 1/1 | 1/1 | 1/1 | 1/1 | 220 |
| Tight deadline | 1/1 | 1/1 | 1/1 | 1/1 | 216 |
| Insufficient time | 1/2 | 1/2 | 1/2 | 1/2 | 244 |
| Missing estimate | 1/2 | 1/2 | 1/2 | 1/2 | 227 |
| Conflicting deadlines | 1/2 | 1/2 | 1/2 | 1/2 | 243 |
| Circular prerequisites | 2/2 | 2/2 | 0/2 | 0/2 | 181 |
| Missing prerequisite | 1/1 | 1/1 | 0/1 | 0/1 | 180 |
| Completed prerequisite | 1/1 | 1/1 | 1/1 | 1/1 | 230 |
| Multiple prerequisites | 3/3 | 3/3 | 3/3 | 3/3 | 465 |
| Class conflict | 1/2 | 1/2 | 1/2 | 1/2 | 275 |
| Study breaks | 3/3 | 3/3 | 3/3 | 3/3 | 806 |
| Priority and difficulty | 1/2 | 1/2 | 1/2 | 1/2 | 240 |
| Daily balancing | 2/2 | 2/2 | 2/2 | 2/2 | 549 |
| Multiple days | 3/3 | 3/3 | 3/3 | 3/3 | 1402 |
| Overdue | 1/2 | 1/2 | 1/2 | 1/2 | 216 |
| Beyond horizon | 1/1 | 1/1 | 1/1 | 1/1 | 226 |
| No availability | 0/1 | 0/1 | 0/1 | 0/1 | 115 |
| Invalid windows | 0/1 | 0/1 | 0/1 | 0/1 | 153 |
| Overlapping windows | 2/3 | 2/3 | 2/3 | 2/3 | 534 |
| Large task set and limit | 70/70 | 70/70 | 70/70 | 70/70 | 10068968 |
| Search benefit | 2/3 | 3/3 | 2/3 | 3/3 | 524 |
| Search equal baseline | 1/1 | 1/1 | 1/1 | 1/1 | 225 |

![Measured scheduled-task counts in selected comparison scenarios; exact full records remain in CSV.](scheduler_comparison.svg)

## Sensitivity and history

The harness records 20% shorter estimates, 20% longer estimates and 20% less availability, plus history-adjustment calculations. Android screenshots show sensitivity panels and insufficient-history guidance after one completion. Enough-history model training/calibration on a real study history was not established.

Evidence paths: ../05_scheduling_algorithms/benchmark_results/scenario_inputs.json, measured_results.json, sensitivity_results.json, algorithm_comparison.csv and scheduler_execution.txt. The one supplemental harness is one automated test; it does not turn 92 measurements into 92 tests.

## Research and requirement limits

No claim is made that bounded search always wins, that a capped result is globally optimal, or that this benchmark reproduces missing original graduate-proposal scenarios. Daily cap is absent; successful-placement explanations were added in PR #27 and verified on final main. Original topic questions and official proposal must be reconciled manually.
