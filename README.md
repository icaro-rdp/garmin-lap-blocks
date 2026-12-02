# Garmin Lap Blocks (Edge 540 / 840 Connect IQ DataField)

A full-screen Garmin Connect IQ DataField (`246 × 322 px`) that groups repeating workout intervals (like `10x 30/30` or `4x 1m/4m` Over-Unders) into unified blocks without duplicating live data in the completed efforts list.

## Project Structure

- `visualizer/index.html`: Interactive browser-based `246 × 322 px` Edge 540 / 840 simulator with an Intervals.icu workout parser, `WorkoutStep` / `WorkoutIntervalStep` state machine, Day/Night themes, and timeline scrubbing.
- `connectiq/`: Complete Garmin Connect IQ `DataField` project (`manifest.xml`, `monkey.jungle`, `source/LapBlocksApp.mc`, `source/LapBlocksDelegate.mc`, `source/BlockTrackerEngine.mc`, `source/LapBlocksView.mc`, and resources).
- `workouts/` & `scripts/generate_fit_workouts.py`: Pure-Python `.fit` workout generator producing verified cycling workouts (`vo2max_30_30.fit`, `over_under_4x.fit`, `single_blocks.fit`, `hr_and_cadence.fit`).
- `scripts/build.sh`, `scripts/sim.sh`, `scripts/package_iq.sh`: CLI build, simulator launch, and `.iq` store packaging scripts. See [PUBLISHING.md](PUBLISHING.md) for SDK device download, USB sideloading, and Connect IQ Store upload instructions.

## Design Rules

- **Screen**: `246 × 322 px`, high-contrast monochrome everywhere except target compliance cards.
- **Top Card**: Active sub-step `LAP TIMER` (counts down on timed steps, counts up on `Press Lap` open steps) + target prescription (`W` or `HR` + cadence cue).
- **Middle Cards (`AVG W` | `AVG HR` | `AVG RPM`)**: Three equal `76 px` cards (`4 px` gaps). Each card fills **Blue (`< target`, `▼`) / Green (`in target`, `✓`) / Red (`> target`, `▲`)** whenever the active workout step defines a target for that metric (`W`/`% FTP`/`Ramp` with `±3%` buffer on single-point targets, `Z1–Z5 HR`/`% HR`/`% LTHR`/`bpm`, or `rpm` with `±3 rpm` buffer on single-point cadence); any untargeted card stays clean monochrome (`AVG HR` always shows cycling zone `Z1–Z5`).
- **Bottom Card (Centered Headers & Progressive `1, 2, 3…` Rows)**: Completed efforts only (zero duplicated live data).
  - Centered column header row (`W` | `HR` | `RPM`) sits directly above the 3 columns.
  - Inside any repeat block, every completed sub-step appends a uniform monochrome row numbered sequentially (`1, 2, 3, …`) as soon as that step finishes, without relying on error-prone `ON/OFF` or `1a/1b` heuristics.
  - Header counts full repetition cycles (`${N - done} remaining (${done}/${N})`) with up to 6 rows visible and auto-scroll. During post-set recovery, the finished set stays visible for review.
