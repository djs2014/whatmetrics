# WhatMetrics: Bug Fixes & Memory/Speed Plan

Scoped strictly to verified bugs and concrete memory/speed bottlenecks in the current codebase (no new speculative features).

---

## Phase 1 — Correctness & Bug Fixes

### 1.1 Settings & Storage Key Mismatches
- **Grade sensitivity never applies** ([DataFieldSettingsMenu.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/menu/DataFieldSettingsMenu.mc#L264-L274), [whatmetricsApp.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/whatmetricsApp.mc#L282-L285)): Menu writes `"grade_sensitivity"`, but `onSettingsChanged()` reads `"slope_calculation_sensitivity"`. Align both on `"slope_calculation_sensitivity"` (and migrate any saved `"grade_sensitivity"` if non-null).
- **`target_cadence` overwritten on initial setup** ([whatmetricsApp.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/whatmetricsApp.mc#L305-L306)): Second `Storage.setValue("target_cadence", $.gTargetCadenceLow)` overwrites high cadence instead of setting `"target_cadence_low"`. Fix key to `"target_cadence_low"`.
- **`setFallbackField` off-by-one bounds** ([whatmetricsApp.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/whatmetricsApp.mc#L474)): Change `if (idx > $.FieldTypeCount)` to `if (idx >= $.FieldTypeCount)`.
- **`sunevent_degrees_difference` menu formatting** ([DataFieldSettingsMenu.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/menu/DataFieldSettingsMenu.mc#L708-L715)): Stored as `Double` (`1.0d`) but formatted with `getStorageNumberAsString()`. Use `getStorageFloatAsString()` (and normalize numeric `toFloat()` inside `getStorageFloatAsString` / `getStorageNumberAsString` so `Number`/`Float`/`Double` never throws on cast/format).
- **Duplicate `onSettingsChanged` reads & menu entries**: Remove duplicate reads of `hiit_vo2maxbg` ([whatmetricsApp.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/whatmetricsApp.mc#L268-L272)) and `focus_*` ([L340-L350](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/whatmetricsApp.mc#L340-L350)), and duplicate `FTGearIndex` in `fieldHasFallback` ([DataFieldSettingsMenu.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/menu/DataFieldSettingsMenu.mc#L1430-L1431)).

### 1.2 NumericInputView Input & Wrap-Around Bugs
- **Wrap-around out-of-bounds** ([NumericInputView.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/menu/numberpicker/NumericInputView.mc#L462-L464)): `previousSelected()` sets `selectedIndex = max`, which is past `_controls` (`0..max-1`). Set to `max - 1`.
- **Empty tap advances cursor** ([NumericInputView.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/menu/numberpicker/NumericInputView.mc#L410-L414), [L485-L533](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/menu/numberpicker/NumericInputView.mc#L485-L533)): Tapping outside keys passes `""` into `onKey("")`, hitting `addKey("", _insert)` and incrementing `_cursorPos`. Return early when `key.length() == 0`.
- **Double border draw** ([NumericInputView.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/menu/numberpicker/NumericInputView.mc#L649-L664)): Remove the redundant `dc.drawRectangle(...)` before the `if (keys[idxKey].equals(selected))` branch.

### 1.3 Metrics & Sensor Calculation Bugs
- **WeatherTrend dead for first 3 hours** ([WeatherTrend.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/metrics/WeatherTrend.mc#L40)): `if (pressureHistory[0] != 0.0f)` prevents trend calculation until all 12 15-minute slots shift to index `0` (3 hours). Check `pressureHistory[HISTORICAL_POINTS - 1] != 0.0f` instead.
- **SlopeCalc skips sea-level rides (`0.0f` altitude)** ([SlopeCalc.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/metrics/SlopeCalc.mc#L131-L138)): `rawAltitude == 0.0f` returns early and drops grade updates at 0 m elevation. Drop the `rawAltitude == 0.0f` check (keep null guard and `currentDistance <= 0.0f`).
- **ClimbTracker missing negative-distance reset guard** ([ClimbTracker.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/metrics/ClimbTracker.mc#L32-L38)): Guard `distanceTraveled < 0.0f` (reset `lastDistance = currentDistance` and `distanceInState = 0.0f`) on lap/activity distance resets.
- **Normalized Power stale state across rides** ([what_metrics.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/metrics/what_metrics.mc#L384-L386)): `resetAverageNP()` only zeroes `mCurrentNP`. Also reset `mSumPowerToFourth = 0.0d`, `mTotalNPSamples = 0l`, and clear `mPowerDataPer30Sec` (and `mPowerDataPerSec`).
- **HIIT VO2max age-bracket off-by-one & 0-second countdown** ([what_hitt.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/metrics/what_hitt.mc#L267-L290), [L584-L593](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/metrics/what_hitt.mc#L584-L593)):
  - Reverse `getVo2MaxPercentile` scan to iterate `0 .. chart.size() - 1` stopping when `userAge <= vo2MaxChart[0]`, so e.g. age 35 maps to the `<=39` row instead of `29`.
  - Change `hiitCounter == 0` checks to `hiitCounter <= 0` so `0`-second countdown settings don't underflow to `-1` and miss state transitions.
- **Location update ordering & due-N/S/E/W caching** ([location_utils.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/location_utils.mc#L44), [L180-L210](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/location_utils.mc#L180-L210)):
  - Call `setLocation(location)` before `onLocationChanged()` so callbacks receive the new coordinates.
  - Use `mLat != lat || mLon != lon` instead of `&&`.

### 1.4 View, Sun Events, Color & Layout Bugs
- **Sun event color & null/post-sunset edge cases** ([whatmetricsView.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/whatmetricsView.mc#L1498-L1658), [utils.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/utils.mc#L324)):
  - Remove `mIsAtDayLiteTime = false;` in `getSunColor()` so daytime color transition actually runs.
  - Guard `mSunriseTomorrow == null` in `FTPerc2SunUpDown`/`FTPerc2SunUpDownLoop`, and mark `fi.available = false` / `fi.text = "--"` when `now_sec >= ss_sec` for non-loop `FTPerc2SunUpDown` (and keep `"--:--"` when `t2next <= 0` in `FTTime2SunUpDown`).
  - Fix `[80, 230, 116, 341]` in `PERC_COLORS_GREEN_RED` (blue `341` > `255`).
  - Guard `setColorByPerc()` / `percentageToColor()` when `!$.gCreateColors` if ever invoked on older devices.
- **FL8Fields pause x-offset overlap** ([whatmetricsView.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/whatmetricsView.mc#L1905-L1917)): Index `1` appears in both right (`1, 5, 8`) and left (`1, 4, 6`) checks; change right-edge list to `3, 5, 8`.
- **Graphic bar layout & zone-divider misalignment** ([whatmetricsView.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/whatmetricsView.mc#L621-L697)):
  - Advance `ey` and `divider` only when `eft != FTUnknown && targetDataAvailable(eft)` (matching `onLayout` height calculation).
  - Position zone divider `zoneY` at `mGraphicFieldHeight` (top) when `mBarPosition == BPTop`, and `dc.getHeight()` (bottom) when `mBarPosition == BPBottom`.
- **Focus border lower-bound & pen-width leak** ([whatmetricsView.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/whatmetricsView.mc#L566-L598)): Draw border and reset `dc.setPenWidth(1)` whenever either upper (`focusPerc > $.gFocusPerc`) or lower (`hasLower && focusPerc < 100 - $.gFocusPerc`) threshold triggers, and only when `$.gFocusField != FocusOff`.
- **Units overflow check uses canvas `xUnits` against relative `fieldWidth`** ([whatmetricsView.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/whatmetricsView.mc#L2148)): Compare `xUnits + dims_units[0] > x + fieldWidth`.

---

## Phase 2 — Memory & Speed Improvements (DataField 1 Hz Hot Path)

> Goal: Eliminate per-second heap allocations, redundant `dc.getTextDimensions()` calls, string-replace loops, and flash writes on low-RAM Edge devices (530/830/1030).

### 2.1 Zero-Allocation Per-Frame State in `whatmetricsView`
- **Reuse `FieldInfo` instance** ([whatmetricsView.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/whatmetricsView.mc#L99), [L757](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/whatmetricsView.mc#L757)): Activate `mFi` with `mFi.reset()` instead of `new FieldInfo(...)` (~10–15 object allocations/sec saved).
- **Avoid per-cell `fbProcessed` & `dims_*` array allocations**: Only track fallback cycle detection when `!fi.available` (simple hop limit or reused array cleared via `.slice(0, 0)`), and avoid `[0, 0]` allocations when `prefix`/`decimals`/`units` are empty.
- **Cache `Time.now()` and background check per tick**: Call `Time.now()` once in `compute` / `onUpdate` (avoiding `new Time.Duration(...)` per frame where integer seconds suffice, or only creating `Duration` when `FTEta` is active), and use cached `mBackgroundIsWhite` instead of calling `getBackgroundColor()` inside `getIconColor*()`.

### 2.2 Font Matching & Title Cropping Cache
- **Cache `getMatchingFont` results** ([utils.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/utils.mc#L243-L265), [whatmetricsView.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/whatmetricsView.mc#L2029-L2043)): Numeric fonts are monospaced on Garmin devices (or depend on `(fieldWidth, height, charCount, isNumberFont)`). Cache the chosen font per cell `(cellIndex, textLength, isText)` and reset on `onLayout()`. Eliminates ~20–40 `dc.getTextDimensions()` calls/sec.
- **Cache cropped titles** ([utils.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/utils.mc#L267-L287)): Only re-run `cropTextToFit` when `(cellIndex, title)` changes instead of character-by-character substring allocation every paused second.

### 2.3 Eliminate String-Replace Loops & Array Slicing in `compute()`
- **Direct `Lang.format` for time strings** ([utils.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/utils.mc#L524-L589)): Replace `stringReplace()` chains in `millisecondsToShortTimeString`, `secondsToCompactTimeString`, and `secondsToHourMinutes` with direct `Lang.format` / string concatenation (and extract one shared `splitDecimal(fi, valueStr)` helper in `whatmetricsView.mc` to deduplicate `stringLeft`/`stringRight` blocks).
- **Fixed ring buffers + running sums for rolling power & slope** ([what_metrics.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/metrics/what_metrics.mc#L335-L365), [SlopeCalc.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/metrics/SlopeCalc.mc#L168-L173), [L310-L349](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/metrics/SlopeCalc.mc#L310-L349)):
  - Replace `.slice(1, ...)` + `Math.mean()` in `calculatePower` and `calculatePower30` with circular index + running sum (O(1), 0 allocations/sec).
  - Replace `.slice(1, null)` in `SlopeCalc` with circular buffer (and fast inline median-of-3 without allocating `new [3]` every second).
- **Move `WeatherTrend` rate calculation inside the 15-minute sample gate** ([WeatherTrend.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/metrics/WeatherTrend.mc#L40-L83)): No need to scan `pressureHistory` every second when samples only change every 900 seconds.
- **Throttle `Storage.setValue("latest_latlng", ...)` & cache `toDegrees()`** ([location_utils.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/location_utils.mc#L44-L48), [L156-L216](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/location_utils.mc#L156-L216)): Only persist cached GPS coordinates when moved significantly (e.g. >= 0.01° or first valid fix) instead of writing flash every second; call `location.toDegrees()` once per `onCompute()`.

### 2.4 Code Size / Dead Code Cleanup
- **Static VO2max chart & settings lookup arrays** ([what_hitt.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/metrics/what_hitt.mc#L631-L657)): Store `Vo2MaxChart0`/`Vo2MaxChart1` as `const` instead of rebuilding 2D array literals on function call.
- **Trim verified dead code** (after verifying no references): unused functions in `geo_utils.mc` (`getDistanceFromLatLonInKm`, `getRhumbLineBearing`, `getPointOnCircle`, `getBearingPointOnCircle`, `convertGeoToPixel`), `utils.mc` (`drawPercentageCircleTarget`, `drawPercentageCircle`, `meterToFeet`, `kilometerToMile`, `getMedianValue`), and `whatmetricsView.mc` (`drawPowerBatteryLevel`, `showDebugValues`, `getIconColorGreenToRed`, `getDynamicColor`, `mTestTick`). *(Keep `Background` in `whatmetricsBackground.mc` if `layouts.xml` stays, or remove both if unused.)*

---

## Phase 3 — Verification Plan
1. **Compile & typecheck** via Connect IQ SDK (`monkeyc`) for target devices (low-RAM `edge530`/`edge1030` and high-res `edge1050`).
2. **Run existing unit tests** in [testSlope.mc](file:///mnt/dbw/0_development/projects/ConnectIQWorkspace/whatmetrics/source/tests/testSlope.mc) (`testSteepClimbWithJitter_Matrix`, `testFastDescentWithBaroLag_Matrix`, `testSlowMTBClimb_Matrix`).
3. **Add focused checks** (in `source/tests/`, stripped from release builds via `(:test)`):
   - `SlopeCalc` at `0.0f` sea-level altitude + ring-buffer parity vs original output.
   - `WeatherTrend` producing non-zero delta after 2 samples (30 min) instead of waiting 3 hours.
   - `WhatHiitt.getVo2MaxPercentile` age brackets (`25, 35, 45`) and `0`-second countdown transitions.
   - `WhatMetrics` rolling power / NP ring-buffer parity and `resetAverageNP()` clearing state.
4. **Simulator check**: Verify peak memory / object count in Connect IQ Simulator Active Memory viewer before and after Phase 2.

---

## Skipped / Deferred (Ponytail)
- **Sensor/GPS listeners only when active** (`todo.md` line 19) → skipped: `DataField.compute(info)` is pushed by firmware without extra sensor listeners registered; add only if `Sensor` / `Position` events are ever enabled.
- **Full `FieldInfo` redesign or `Layouts.xml` adoption** → skipped: reusing `mFi.reset()` achieves zero-allocation frames without rewriting drawing coordinates.
- **VAM / PowerBalance / new fields in `todo.md`** → skipped: out of scope for bug fixes and memory/speed improvements.
