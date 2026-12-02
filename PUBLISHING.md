# Building, Simulating, Sideloading & Publishing Lap Blocks

## 1. One-Time Device Download (Garmin SDK Manager)
The Connect IQ compiler (`monkeyc` 9.3.0) and simulator (`ConnectIQ.app`) are installed on your Mac, and your 4096-bit signing key is generated at `connectiq/keys/developer_key.der`.

Garmin requires signing in once inside `SdkManager.app` to download device profiles:
1. Open **SDK Manager**:
   ```bash
   open /Applications/SdkManager.app
   ```
2. Sign in with your Garmin account (accepting the Connect IQ SDK license if prompted).
3. Open the **Devices** tab and download **Edge 840** and **Edge 540** (plus any other Edge models in `connectiq/manifest.xml` if you plan to export a store `.iq` bundle).

---

## 2. Build & Test in the Garmin Simulator
Run from `/Users/icaroredepaolini/Personale/training/dev/garmin-lap-blocks`:

```bash
# Build and launch on simulated Edge 840 (or pass edge540)
./scripts/sim.sh edge840
```

Load a structured cycling workout into the running simulator:
1. In **ConnectIQ Simulator** menu: **Simulation → Activity Data → Workout FIT File** (or **Simulation → FIT Data → Simulate Data**).
2. Choose one of the pre-generated workouts in `workouts/`:
   - `workouts/vo2max_30_30.fit` (Open Warmup → 3× `[10× 30s/30s + 5m Rest]` → Open Cooldown)
   - `workouts/over_under_4x.fit` (Open Warmup → 2× `[4× 1m@292W / 4m@243W]` → Open Cooldown)
   - `workouts/single_blocks.fit` (Open Warmup → 10m@263W → 5m@135W → 20m@250W → Open Cooldown)
   - `workouts/hr_and_cadence.fit` (Cadence-only 6× repeats + Z2 HR cooldown)
3. Start the activity timer in the simulator (**Data Fields → Timer → Start**) and use **Lap** / step completion to watch live compliance colors and progressive effort rows update.

---

## 3. Sideload Directly Onto Your Edge 540 / 840 (USB)
1. Build the `.prg` binary for your exact device:
   ```bash
   ./scripts/build.sh edge840   # or edge540
   ```
2. Connect your Garmin Edge to your Mac via USB (it mounts as `GARMIN`).
3. Copy `connectiq/bin/LapBlocks-edge840.prg` (or `LapBlocks-edge540.prg`) into:
   ```
   /Volumes/GARMIN/GARMIN/Apps/
   ```
4. Safely eject the Edge and disconnect USB.
5. On the Edge: **Activity Profile → Data Screens → Add New → Data Screen → Layout: 1 Field → Connect IQ → Lap Blocks**.
6. Start a structured workout from **Training → Workouts** and switch to your **Lap Blocks** data screen.

---

## 4. Publish to the Garmin Connect IQ Store (`.iq`)
1. Ensure every `<iq:product>` listed in `connectiq/manifest.xml` is downloaded in `SdkManager.app` (or trim `connectiq/manifest.xml` to the devices you downloaded).
2. Package the signed release archive:
   ```bash
   ./scripts/package_iq.sh
   ```
   This outputs `connectiq/bin/LapBlocks.iq`.
3. Go to the **Garmin Connect IQ Developer Dashboard** (`https://apps.garmin.com/developer`), click **Upload a New App**, upload `connectiq/bin/LapBlocks.iq`, add screenshots (you can use the rendered screens or simulator captures), and submit for review (or keep it beta/private if you only want Connect IQ sync for yourself).
