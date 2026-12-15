# Code health

Ranked findings from the last survey. A finding names a problem in words, says why it costs us, and gives an exit
criterion a reader can check. Numbers point at problems; they are never the exit criterion.

Last survey: <date>. Sensors: <commands run>.

| # | Where | Finding | Why it costs us | Done when | Status |
|---|---|---|---|---|---|
| 1 | `MorningPhase` | Owns the clock, spawning, recipes, patience, scoring, HUD and saving; rules mixed with `Instantiate` and `PlayerPrefs`; no blank lines | Changed in 40% of commits; every bug fix touches unrelated jobs; rules untestable | Each rule has a named owner testable without a scene; `Update` reads as gather, decide, act | open |
| 2 | | | | | |

## Learned

- <Patterns the survey showed: a missing primitive, a repeated mistake worth a lint rule.>
