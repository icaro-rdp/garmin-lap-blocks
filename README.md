# Lap Blocks — workout screen for Garmin Edge 540 / 840

A full-screen Connect IQ data field for structured cycling workouts. It shows how long is left in the current step, whether you are on target, and the averages of every step you have already finished, all on one page.

👉 **[Download on the Garmin Connect IQ Store](https://apps.garmin.com/en-US/apps/69070784-a64e-4c76-aaec-4196b28e56ed)**

<p align="center">
  <img src="docs/screenshots/02-30-30-midset.png" width="300" alt="Lap Blocks during a 10x 30/30 VO2max set">
</p>

> [!NOTE]
> The screenshots come from the browser preview in [`visualizer/`](visualizer/index.html), which uses the same layout and rules as the device code. Fonts on the real Edge look slightly different.

## How the screen works

The screen has three parts, top to bottom.

### 1. Step timer

- **Top left:** the current step: `WARMUP`, `REP 3/10`, `REST`, `WORK`, `COOLDOWN`. Steps that end when you press Lap show `· OPEN`.
- **Top right:** the target for this step, for example `324–351W`, `140–155bpm` or `85–95rpm`. When a second cadence target is present in the step notes or name (e.g. from Intervals.icu), it is shown alongside the main target (`324–351W · 105-115rpm`).
- **Big number:** counts **down** on timed steps (`0:30 → 0:00`) and counts **up** on Lap-button steps.

### 2. Live averages (`AVG W` · `AVG HR` · `AVG RPM`)

Each card shows your average since the current step started, not a 3-second value. That makes it easier to pace a whole interval.

A card is only colored when the step has a target for that metric:

| Color | Meaning | Icon |
|---|---|---|
| Blue | below target | ▼ |
| Green | in target | ✓ |
| Red | above target | ▲ |

Cards without a target stay black and white. The heart-rate card always shows your cycling HR zone (`Z1`–`Z5`), taken from your Garmin user profile.

Single-value targets get some tolerance, so you aren't flagged for a 1-watt miss: ±3% for power, ±3 bpm for heart rate, ±3 rpm for cadence.

### 3. Completed steps list

The bottom card lists only steps you have **finished**. The step you are riding now is never repeated here, because its numbers are already in the cards above.

- **Inside a repeat set** (e.g. `10x 30s/30s`), every finished step gets its own row, numbered `1, 2, 3…`. Work and recovery steps both count. The title shows how many full repeats are left, e.g. `8 remaining (2/10)`.
- **During the recovery right after a set,** the finished set stays on screen under `Set done (10/10)` so you can review it.
- **Outside a repeat set** (warmup, single steady blocks, cooldown), each finished block gets one row under `Blocks (n)`.
- **Top right of the list:** what comes next, e.g. `Next: 10x 30s/30s` or `Next: Cool 10m`.
- Up to 6 rows fit at once. Longer lists scroll to the newest rows on their own and show `▲▼`. On the Edge 840 you can tap the top or bottom half of the list to scroll.

## Feature: Dual Targets with Intervals.icu (Power/HR + Cadence)

Garmin's built-in workout screen—and Garmin's Connect IQ API—only supports **one structured target per step** (power, heart rate, *or* cadence). When you write a step with both power and cadence in **Intervals.icu**, the standard Garmin workout page only shows the power target and drops the cadence target.

**Lap Blocks** bridges that gap automatically: it checks each step's notes and name for a cadence range (`105-115rpm` or `105-115 rpm`) or single cadence (`95rpm`, with ±3 rpm tolerance), displays both targets in the header, and color-codes **`AVG W`** (or **`AVG HR`**) and **`AVG RPM`** independently.

### Intervals.icu example

```text
10x
- 30s 120-130% 105-115rpm
- 30s 50-60%
```

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/02-30-30-midset.png" width="260" alt="Dual Power and Cadence targets in green"><br>
      <b>Both targets hit.</b> Power (<code>324–351W</code>) and cadence (<code>105-115rpm</code>) both appear in the top bar, and both cards light up green.
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/03-off-target-alerts.png" width="260" alt="Independent power low and cadence high alerts"><br>
      <b>Independent alerts.</b> Power below target turns blue (▼) while cadence above target turns red (▲) at the same time.
    </td>
  </tr>
</table>

## Examples

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/01-warmup-open.png" width="260" alt="Open warmup"><br>
      <b>Open warmup.</b> The timer counts up until you press Lap. Watts are in target. No steps finished yet.
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/02-30-30-midset.png" width="260" alt="30/30 mid-set"><br>
      <b>10x 30/30, rep 3.</b> 18 s left. Power and cadence both in target. Rows 1–4 are the first two work/recovery pairs.
    </td>
  </tr>
  <tr>
    <td align="center">
      <img src="docs/screenshots/03-off-target-alerts.png" width="260" alt="Off-target alerts"><br>
      <b>Off target.</b> Power below target (blue), cadence above target (red). The list has scrolled to the latest rows.
    </td>
    <td align="center">
      <img src="docs/screenshots/04-post-set-recovery.png" width="260" alt="Post-set recovery"><br>
      <b>Recovery after the set.</b> The whole set stays visible for review while the next set is shown as up next.
    </td>
  </tr>
  <tr>
    <td align="center">
      <img src="docs/screenshots/05-over-under.png" width="260" alt="Over-unders"><br>
      <b>4x over-unders (1 min over / 4 min under).</b> Single-watt targets get ±3% tolerance. Each over and under is its own row.
    </td>
    <td align="center">
      <img src="docs/screenshots/06-single-blocks.png" width="260" alt="Single blocks"><br>
      <b>Steady blocks.</b> While riding a 20 min effort, the list shows the warmup, the 10 min block and the rest as separate blocks.
    </td>
  </tr>
  <tr>
    <td align="center">
      <img src="docs/screenshots/07-hr-target.png" width="260" alt="Heart-rate target"><br>
      <b>Heart-rate target.</b> Only the HR card is colored. Power and cadence have no target, so they stay plain.
    </td>
    <td align="center">
      <img src="docs/screenshots/08-night-cadence.png" width="260" alt="Night mode with cadence target"><br>
      <b>Night mode, cadence drills.</b> Black background. Only the cadence card is colored.
    </td>
  </tr>
</table>

## Installation (Garmin Connect IQ Store)

1. Install **Lap Blocks** from the [Garmin Connect IQ Store](https://apps.garmin.com/en-US/apps/69070784-a64e-4c76-aaec-4196b28e56ed) (or search **Lap Blocks** in the Connect IQ phone app).
2. Sync your Edge 540 or Edge 840 with Garmin Connect or Garmin Express.
3. On your Edge, add it to a full-screen page: **Activity Profile → Data Screens → Add New → Data Screen → 1 Field → Connect IQ → Lap Blocks**.
4. Start any structured workout (from Garmin Connect, Intervals.icu, TrainingPeaks, etc.).

Garmin still runs the workout (alerts, step changes, auto-lap). Lap Blocks just displays it on one screen.

---

## Building from source & USB sideloading

Only needed if you want to modify the code, run it in the simulator, or sideload `.prg` builds over USB.

### Prerequisites

- The Connect IQ SDK: `brew install --cask connectiq connectiq-sdk-manager`.
- Java 17: `brew install openjdk@17`.
- The Edge 540 and Edge 840 device profiles, downloaded from **SdkManager → Devices → API level 6.0**.
- A developer signing key at `connectiq/keys/developer_key.der`. It is git-ignored, so generate your own:
  ```sh
  mkdir -p connectiq/keys && cd connectiq/keys
  openssl genrsa -out developer_key.pem 4096
  openssl pkcs8 -topk8 -inform PEM -outform DER -in developer_key.pem -out developer_key.der -nocrypt
  ```

### Commands

| Command | What it does |
|---|---|
| `./scripts/build.sh edge840` | Builds `connectiq/bin/LapBlocks-edge840.prg` (or pass `edge540`) |
| `./scripts/sim.sh edge840` | Builds and opens it in the Connect IQ simulator |
| `./scripts/package_iq.sh` | Builds `connectiq/bin/LapBlocks.iq` for the Connect IQ Store |
| `python3 scripts/generate_fit_workouts.py` | Regenerates the test `.fit` workouts |

### Sideloading a local build via USB

1. Build the `.prg`: `./scripts/build.sh edge840` (or `edge540`).
2. Connect the Edge. On a Mac, use [OpenMTP](https://openmtp.ganeshrvel.com/) (`brew install --cask openmtp`) to browse its files.
3. Copy `connectiq/bin/LapBlocks-edge840.prg` (or `-edge540.prg`) into `GARMIN/Apps/`.
4. Optional test workouts: copy any `.fit` file from [`workouts/`](workouts/) into `GARMIN/NewFiles/`.
5. On the Edge: **Activity Profile → Data Screens → Add New → Data Screen → 1 Field → Connect IQ → Lap Blocks**.

Store upload steps are in [PUBLISHING.md](PUBLISHING.md).

## Project layout

```
connectiq/
  manifest.xml               app id, Edge 540 / 840, permissions
  source/LapBlocksView.mc    drawing (cards, colors, list)
  source/BlockTrackerEngine.mc  step tracking, averages, target checks
  source/LapBlocksDelegate.mc   touch scrolling on Edge 840
visualizer/index.html        browser preview of the screen
workouts/                    test workouts (.fit)
scripts/                     build, simulator, packaging, workout generator
docs/screenshots/            images used in this README
```

## Notes & Limitations

- Because Garmin only sends one native target per step over Connect IQ, secondary cadence targets rely on the step name or notes containing `rpm` (e.g. `105-115rpm` or `95rpm`), as exported by Intervals.icu.
- Averages count elapsed timer seconds. While the timer is paused, nothing is added.

## License

[MIT](LICENSE)
