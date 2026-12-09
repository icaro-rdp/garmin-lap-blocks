import Toybox.Activity;
import Toybox.Lang;
import Toybox.Math;
import Toybox.UserProfile;

//! Workout block state machine mirroring Garmin Connect IQ WorkoutStep / WorkoutIntervalStep
//! and the Edge 540/840 Lap Blocks visualizer rules.
class BlockTrackerEngine {

    public static const STATUS_NONE = 0;
    public static const STATUS_LOW  = 1;
    public static const STATUS_IN   = 2;
    public static const STATUS_HIGH = 3;

    public static const MODE_SESSION          = 0;
    public static const MODE_REPEAT           = 1;
    public static const MODE_POST_REPEAT_REST = 2;

    private var _hrZones as Array<Number>;

    // Active sub-step accumulators (Top 3 cards)
    public var stepSec as Number = 0;
    private var _stepW as Number = 0;
    private var _stepHR as Number = 0;
    private var _stepRPM as Number = 0;

    // Whole-block accumulators (Session Blocks summary)
    private var _blockSec as Number = 0;
    private var _blockW as Number = 0;
    private var _blockHR as Number = 0;
    private var _blockRPM as Number = 0;

    // Repeat block tracking state
    public var inRepeatBlock as Boolean = false;
    public var repeatTotal as Number = 0;
    public var repeatSubCount as Number = 2;
    public var completedCycles as Number = 0;
    public var currentRep as Number = 1;
    public var subStepPos as Number = 0;

    private var _pendingTotalReps as Number = 0;
    private var _pendingSubCount as Number = 2;
    private var _isPostRepeatRest as Boolean = false;
    private var _workoutObserved as Boolean = false;

    private var _activeRepeatRows as Array<Dictionary> = [] as Array<Dictionary>;
    private var _lastCompletedRepeatRows as Array<Dictionary>? = null;
    private var _lastCompletedRepeatTotal as Number = 0;
    private var _sessionRows as Array<Dictionary> = [] as Array<Dictionary>;

    public var scrollOffset as Number = 0;
    private var _manualScrollPinned as Boolean = false;

    public function initialize(hrZones as Array<Number>) {
        _hrZones = hrZones;
    }

    public function setHrZones(hrZones as Array<Number>) as Void {
        if (hrZones.size() >= 6) {
            _hrZones = hrZones;
        }
    }

    public function resetAll() as Void {
        resetSubStep();
        resetBlock();
        inRepeatBlock = false;
        repeatTotal = 0;
        repeatSubCount = 2;
        completedCycles = 0;
        currentRep = 1;
        subStepPos = 0;
        _pendingTotalReps = 0;
        _pendingSubCount = 2;
        _isPostRepeatRest = false;
        _workoutObserved = false;
        _activeRepeatRows = [] as Array<Dictionary>;
        _lastCompletedRepeatRows = null;
        _lastCompletedRepeatTotal = 0;
        _sessionRows = [] as Array<Dictionary>;
        scrollOffset = 0;
        _manualScrollPinned = false;
    }

    private function resetSubStep() as Void {
        stepSec = 0;
        _stepW = 0;
        _stepHR = 0;
        _stepRPM = 0;
    }

    private function resetBlock() as Void {
        _blockSec = 0;
        _blockW = 0;
        _blockHR = 0;
        _blockRPM = 0;
    }

    private function toInt(v as Object?) as Number? {
        if (v == null) {
            return null;
        }
        if (v instanceof Lang.Number) {
            return v as Number;
        }
        if (v instanceof Lang.Float || v instanceof Lang.Double) {
            return Math.round(v as Numeric).toNumber();
        }
        if (v instanceof Lang.Long) {
            return (v as Long).toNumber();
        }
        return null;
    }

    public function safeGetCurrentStep() as Activity.WorkoutStepInfo? {
        if (Activity has :getCurrentWorkoutStep) {
            return Activity.getCurrentWorkoutStep();
        }
        return null;
    }

    public function safeGetNextStep() as Activity.WorkoutStepInfo? {
        if (Activity has :getNextWorkoutStep) {
            return Activity.getNextWorkoutStep();
        }
        return null;
    }

    public function onWorkoutStarted() as Void {
        resetAll();
        _workoutObserved = true;
        inspectWorkoutContext();
    }

    private function inspectWorkoutContext() as Void {
        var curInfo = safeGetCurrentStep();
        var nextInfo = safeGetNextStep();

        if (!inRepeatBlock) {
            if (curInfo != null && curInfo.step instanceof Activity.WorkoutIntervalStep) {
                var ivCur = curInfo.step as Activity.WorkoutIntervalStep;
                var repsCur = toInt(ivCur.repetitionNumber);
                inRepeatBlock = true;
                repeatTotal = (repsCur != null && repsCur > 0) ? repsCur : 1;
                repeatSubCount = (ivCur.restStep != null) ? 2 : 1;
                completedCycles = 0;
                currentRep = 1;
                subStepPos = 0;
                _pendingTotalReps = 0;
            } else if (nextInfo != null && nextInfo.step instanceof Activity.WorkoutIntervalStep) {
                var ivNext = nextInfo.step as Activity.WorkoutIntervalStep;
                var repsNext = toInt(ivNext.repetitionNumber);
                _pendingTotalReps = (repsNext != null && repsNext > 0) ? repsNext : 1;
                _pendingSubCount = (ivNext.restStep != null) ? 2 : 1;
            }
        }
    }

    public function tick(power as Number?, hr as Number?, cadence as Number?) as Void {
        var curInfo = safeGetCurrentStep();
        if (curInfo != null && !_workoutObserved) {
            _workoutObserved = true;
        }
        inspectWorkoutContext();

        stepSec += 1;
        _blockSec += 1;

        if (power != null) {
            _stepW += power;
            _blockW += power;
        }
        if (hr != null) {
            _stepHR += hr;
            _blockHR += hr;
        }
        if (cadence != null) {
            _stepRPM += cadence;
            _blockRPM += cadence;
        }
    }

    public function onWorkoutStepComplete() as Void {
        var curAfter = safeGetCurrentStep();
        var nextAfter = safeGetNextStep();

        if (inRepeatBlock) {
            if (stepSec > 0) {
                var secs = stepSec;
                var rowNum = _activeRepeatRows.size() + 1;
                _activeRepeatRows.add({
                    :index => rowNum,
                    :avgW => (_stepW + (secs / 2)) / secs,
                    :avgHR => (_stepHR + (secs / 2)) / secs,
                    :avgRPM => (_stepRPM + (secs / 2)) / secs
                });
            }

            subStepPos += 1;
            if (subStepPos >= repeatSubCount) {
                subStepPos = 0;
                completedCycles += 1;
                currentRep = (completedCycles + 1 <= repeatTotal) ? (completedCycles + 1) : repeatTotal;
            }

            var exitedRepeat = (completedCycles >= repeatTotal) || (curAfter == null);
            // Also detect early exit if next step is cooldown or non-interval single step after last active
            if (!exitedRepeat && curAfter != null && !(curAfter.step instanceof Activity.WorkoutIntervalStep)) {
                if (curAfter.intensity == Activity.WORKOUT_INTENSITY_COOLDOWN) {
                    exitedRepeat = true;
                }
            }

            if (exitedRepeat) {
                var saved = [] as Array<Dictionary>;
                for (var i = 0; i < _activeRepeatRows.size(); i++) {
                    saved.add(_activeRepeatRows[i]);
                }
                _lastCompletedRepeatRows = saved;
                _lastCompletedRepeatTotal = repeatTotal;

                if (_blockSec > 0) {
                    var bSecs = _blockSec;
                    _sessionRows.add({
                        :index => _sessionRows.size() + 1,
                        :avgW => (_blockW + (bSecs / 2)) / bSecs,
                        :avgHR => (_blockHR + (bSecs / 2)) / bSecs,
                        :avgRPM => (_blockRPM + (bSecs / 2)) / bSecs
                    });
                }

                _activeRepeatRows = [] as Array<Dictionary>;
                inRepeatBlock = false;
                repeatTotal = 0;
                completedCycles = 0;
                currentRep = 1;
                subStepPos = 0;
                resetBlock();
                _manualScrollPinned = false;
                var isBetweenRepeats = (curAfter != null &&
                                        !(curAfter.step instanceof Activity.WorkoutIntervalStep) &&
                                        nextAfter != null &&
                                        nextAfter.step instanceof Activity.WorkoutIntervalStep);
                _isPostRepeatRest = isRestInfo(curAfter) || isBetweenRepeats;

                if (nextAfter != null && nextAfter.step instanceof Activity.WorkoutIntervalStep) {
                    var ivN = nextAfter.step as Activity.WorkoutIntervalStep;
                    var repsN = toInt(ivN.repetitionNumber);
                    _pendingTotalReps = (repsN != null && repsN > 0) ? repsN : 1;
                    _pendingSubCount = (ivN.restStep != null) ? 2 : 1;
                }
            }
        } else {
            if (_blockSec > 0 || stepSec > 0) {
                var bS = (_blockSec > 0) ? _blockSec : stepSec;
                _sessionRows.add({
                    :index => _sessionRows.size() + 1,
                    :avgW => (_blockW + (bS / 2)) / bS,
                    :avgHR => (_blockHR + (bS / 2)) / bS,
                    :avgRPM => (_blockRPM + (bS / 2)) / bS
                });
            }
            resetBlock();
            _manualScrollPinned = false;

            if (_pendingTotalReps > 0 || (curAfter != null && curAfter.step instanceof Activity.WorkoutIntervalStep)) {
                inRepeatBlock = true;
                if (curAfter != null && curAfter.step instanceof Activity.WorkoutIntervalStep) {
                    var ivC = curAfter.step as Activity.WorkoutIntervalStep;
                    var repsC = toInt(ivC.repetitionNumber);
                    repeatTotal = (repsC != null && repsC > 0) ? repsC : ((_pendingTotalReps > 0) ? _pendingTotalReps : 1);
                    repeatSubCount = (ivC.restStep != null) ? 2 : 1;
                } else {
                    repeatTotal = _pendingTotalReps;
                    repeatSubCount = _pendingSubCount;
                }
                completedCycles = 0;
                currentRep = 1;
                subStepPos = 0;
                _pendingTotalReps = 0;
                _lastCompletedRepeatRows = null;
                _isPostRepeatRest = false;
            } else {
                _lastCompletedRepeatRows = null;
                _isPostRepeatRest = false;
                if (nextAfter != null && nextAfter.step instanceof Activity.WorkoutIntervalStep) {
                    var ivNext2 = nextAfter.step as Activity.WorkoutIntervalStep;
                    var repsNext2 = toInt(ivNext2.repetitionNumber);
                    _pendingTotalReps = (repsNext2 != null && repsNext2 > 0) ? repsNext2 : 1;
                    _pendingSubCount = (ivNext2.restStep != null) ? 2 : 1;
                }
            }
        }

        resetSubStep();
        autoScrollToLatest();
    }

    private function isRestInfo(info as Activity.WorkoutStepInfo?) as Boolean {
        if (info == null) {
            return false;
        }
        return (info.intensity == Activity.WORKOUT_INTENSITY_REST ||
                info.intensity == Activity.WORKOUT_INTENSITY_RECOVERY);
    }

    public function getHrZone(hr as Number) as Number {
        if (hr <= 0 || _hrZones.size() < 6) {
            return 1;
        }
        if (hr <= _hrZones[1]) { return 1; }
        if (hr <= _hrZones[2]) { return 2; }
        if (hr <= _hrZones[3]) { return 3; }
        if (hr <= _hrZones[4]) { return 4; }
        return 5;
    }

    public function scrollBy(delta as Number) as Void {
        var ctx = getDisplayContext();
        var rows = ctx[:rows] as Array<Dictionary>;
        var maxOff = rows.size() - 6;
        if (maxOff < 0) {
            maxOff = 0;
        }
        var nextOff = scrollOffset + delta;
        if (nextOff < 0) { nextOff = 0; }
        if (nextOff > maxOff) { nextOff = maxOff; }
        scrollOffset = nextOff;
        _manualScrollPinned = (scrollOffset < maxOff);
    }

    private function autoScrollToLatest() as Void {
        if (_manualScrollPinned) {
            return;
        }
        var ctx = getDisplayContext();
        var rows = ctx[:rows] as Array<Dictionary>;
        var maxOff = rows.size() - 6;
        scrollOffset = (maxOff > 0) ? maxOff : 0;
    }

    public function getDisplayContext() as Dictionary {
        var curInfo = safeGetCurrentStep();
        var nextInfo = safeGetNextStep();
        var nextSummary = summarizeNext(nextInfo);

        if (inRepeatBlock) {
            var rem = repeatTotal - completedCycles;
            if (rem < 0) { rem = 0; }
            return {
                :mode => MODE_REPEAT,
                :headerLeft => rem.toString() + " remaining (" + completedCycles.toString() + "/" + repeatTotal.toString() + ")",
                :headerRight => nextSummary,
                :emptyText => "Completes #1 after step",
                :rows => _activeRepeatRows
            };
        }

        if (_isPostRepeatRest && _lastCompletedRepeatRows != null) {
            return {
                :mode => MODE_POST_REPEAT_REST,
                :headerLeft => "Set done (" + _lastCompletedRepeatTotal.toString() + "/" + _lastCompletedRepeatTotal.toString() + ")",
                :headerRight => nextSummary,
                :emptyText => "",
                :rows => _lastCompletedRepeatRows
            };
        }

        var hdrLeft = (curInfo == null && _sessionRows.size() > 0)
            ? "Workout Done (" + _sessionRows.size().toString() + ")"
            : "Blocks (" + _sessionRows.size().toString() + ")";

        return {
            :mode => MODE_SESSION,
            :headerLeft => hdrLeft,
            :headerRight => nextSummary,
            :emptyText => "No completed blocks yet",
            :rows => _sessionRows
        };
    }

    private function summarizeNext(nextInfo as Activity.WorkoutStepInfo?) as String {
        if (nextInfo == null) {
            return "";
        }
        var st = nextInfo.step as Object?;
        if (st == null) {
            return "";
        }
        if (st instanceof Activity.WorkoutIntervalStep) {
            var iv = st as Activity.WorkoutIntervalStep;
            var repsInt = toInt(iv.repetitionNumber);
            var reps = ((repsInt != null && repsInt > 0) ? repsInt : 1).toString() + "x";
            var aDur = formatShortDuration(iv.activeStep);
            if (iv.restStep != null) {
                return "Next: " + reps + " " + aDur + "/" + formatShortDuration(iv.restStep);
            }
            return "Next: " + reps + " " + aDur;
        }
        if (!(st instanceof Activity.WorkoutStep)) {
            return "";
        }
        var ws = st as Activity.WorkoutStep;
        var dur = formatShortDuration(ws);
        if (nextInfo.intensity == Activity.WORKOUT_INTENSITY_WARMUP) { return "Next: Warm " + dur; }
        if (nextInfo.intensity == Activity.WORKOUT_INTENSITY_COOLDOWN) { return "Next: Cool " + dur; }
        if (nextInfo.intensity == Activity.WORKOUT_INTENSITY_REST || nextInfo.intensity == Activity.WORKOUT_INTENSITY_RECOVERY) {
            return "Next: Rest " + dur;
        }
        return "Next: " + dur;
    }

    private function formatShortDuration(ws as Activity.WorkoutStep?) as String {
        if (ws == null) {
            return "Step";
        }
        if (ws.durationType == Activity.WORKOUT_STEP_DURATION_OPEN) {
            return "Open";
        }
        if (ws.durationType == Activity.WORKOUT_STEP_DURATION_TIME) {
            var s = toInt(ws.durationValue);
            if (s == null || s < 0) {
                return "Step";
            }
            if (s < 60) {
                return s.toString() + "s";
            }
            if ((s % 60) == 0) {
                return (s / 60).toString() + "m";
            }
            return (s / 60).toString() + "m" + (s % 60).toString() + "s";
        }
        return "Step";
    }

    public function getLiveMetrics() as Dictionary {
        var curInfo = safeGetCurrentStep();
        var secs = (stepSec > 0) ? stepSec : 1;
        var avgW = (stepSec > 0) ? ((_stepW + (secs / 2)) / secs) : 0;
        var avgHR = (stepSec > 0) ? ((_stepHR + (secs / 2)) / secs) : 0;
        var avgRPM = (stepSec > 0) ? ((_stepRPM + (secs / 2)) / secs) : 0;

        var timerStr = formatClock(stepSec);
        var stepLabel = "FREE RIDE";
        var targetText = "";
        var powerStatus = STATUS_NONE;
        var hrStatus = STATUS_NONE;
        var cadStatus = STATUS_NONE;

        if (curInfo != null) {
            var ws = extractActiveWorkoutStep(curInfo);
            var isOpen = (ws != null && ws.durationType == Activity.WORKOUT_STEP_DURATION_OPEN);

            var durSec = (ws != null && ws.durationType == Activity.WORKOUT_STEP_DURATION_TIME)
                ? toInt(ws.durationValue)
                : null;
            if (durSec != null && durSec > 0) {
                var rem = durSec - stepSec;
                if (rem < 0) { rem = 0; }
                timerStr = formatClock(rem);
            } else {
                timerStr = formatClock(stepSec);
            }

            if (inRepeatBlock) {
                stepLabel = "REP " + currentRep.toString() + "/" + repeatTotal.toString();
            } else {
                stepLabel = intensityLabel(curInfo.intensity);
                if (isOpen) {
                    stepLabel = stepLabel + " · OPEN";
                }
            }

            var cadRange = parseCadenceFromInfo(curInfo);
            var primaryTargets = decodeTargets(ws);

            var pLow = primaryTargets[:pLow] as Number?;
            var pHigh = primaryTargets[:pHigh] as Number?;
            var pSingle = primaryTargets[:pSingle] as Boolean;

            var hLow = primaryTargets[:hLow] as Number?;
            var hHigh = primaryTargets[:hHigh] as Number?;
            var hSingle = primaryTargets[:hSingle] as Boolean;

            var cLow = primaryTargets[:cLow] as Number?;
            var cHigh = primaryTargets[:cHigh] as Number?;
            var cSingle = primaryTargets[:cSingle] as Boolean;

            // Fallback secondary cadence cue from step notes/name if primary target isn't cadence
            if (cLow == null && cadRange != null) {
                cLow = cadRange[:low] as Number;
                cHigh = cadRange[:high] as Number;
                cSingle = cadRange[:single] as Boolean;
            }

            if (pLow != null && pHigh != null) {
                var pEffLow = pLow;
                var pEffHigh = pHigh;
                if (pSingle) {
                    var pMid = (pLow + pHigh) / 2.0;
                    pEffLow = Math.round(pMid * 0.97).toNumber();
                    pEffHigh = Math.round(pMid * 1.03).toNumber();
                    targetText = Math.round(pMid).toNumber().toString() + "W (±3%)";
                } else {
                    targetText = pLow.toString() + "-" + pHigh.toString() + "W";
                }
                if (cadRange != null) {
                    targetText = targetText + " · " + (cadRange[:text] as String);
                }
                if (stepSec > 0) {
                    if (avgW < pEffLow) { powerStatus = STATUS_LOW; }
                    else if (avgW > pEffHigh) { powerStatus = STATUS_HIGH; }
                    else { powerStatus = STATUS_IN; }
                }
            } else if (hLow != null && hHigh != null) {
                var hEffLow = hLow;
                var hEffHigh = hHigh;
                if (hSingle) {
                    var hMid = (hLow + hHigh) / 2.0;
                    hEffLow = Math.round(hMid - 3).toNumber();
                    hEffHigh = Math.round(hMid + 3).toNumber();
                    targetText = Math.round(hMid).toNumber().toString() + "bpm (±3)";
                } else {
                    targetText = hLow.toString() + "-" + hHigh.toString() + "bpm";
                }
                if (cadRange != null) {
                    targetText = targetText + " · " + (cadRange[:text] as String);
                }
                if (stepSec > 0) {
                    if (avgHR < hEffLow) { hrStatus = STATUS_LOW; }
                    else if (avgHR > hEffHigh) { hrStatus = STATUS_HIGH; }
                    else { hrStatus = STATUS_IN; }
                }
            } else if (cLow != null && cHigh != null) {
                targetText = cSingle
                    ? (cLow.toString() + "rpm (±3)")
                    : (cLow.toString() + "-" + cHigh.toString() + "rpm");
            }

            if (cLow != null && cHigh != null && stepSec > 0) {
                var cEffLow = cLow;
                var cEffHigh = cHigh;
                if (cSingle) {
                    var cMid = (cLow + cHigh) / 2.0;
                    cEffLow = Math.round(cMid - 3).toNumber();
                    cEffHigh = Math.round(cMid + 3).toNumber();
                }
                if (avgRPM < cEffLow) { cadStatus = STATUS_LOW; }
                else if (avgRPM > cEffHigh) { cadStatus = STATUS_HIGH; }
                else { cadStatus = STATUS_IN; }
            }
        }

        return {
            :timerStr => timerStr,
            :stepLabel => stepLabel,
            :targetText => targetText,
            :avgW => avgW,
            :avgHR => avgHR,
            :avgRPM => avgRPM,
            :hasData => (stepSec > 0),
            :powerStatus => powerStatus,
            :hrStatus => hrStatus,
            :cadStatus => cadStatus
        };
    }

    private function extractActiveWorkoutStep(info as Activity.WorkoutStepInfo) as Activity.WorkoutStep? {
        var st = info.step as Object?;
        if (st instanceof Activity.WorkoutIntervalStep) {
            var iv = st as Activity.WorkoutIntervalStep;
            if ((subStepPos == 1 || isRestInfo(info)) && iv.restStep != null) {
                return iv.restStep;
            }
            return iv.activeStep;
        }
        if (st instanceof Activity.WorkoutStep) {
            return st as Activity.WorkoutStep;
        }
        return null;
    }

    private function intensityLabel(intensity as Activity.WorkoutIntensity) as String {
        if (intensity == Activity.WORKOUT_INTENSITY_WARMUP) { return "WARMUP"; }
        if (intensity == Activity.WORKOUT_INTENSITY_COOLDOWN) { return "COOLDOWN"; }
        if (intensity == Activity.WORKOUT_INTENSITY_REST || intensity == Activity.WORKOUT_INTENSITY_RECOVERY) { return "REST"; }
        return "WORK";
    }

    private function decodeTargets(ws as Activity.WorkoutStep?) as Dictionary {
        var res = {
            :pLow => null, :pHigh => null, :pSingle => false,
            :hLow => null, :hHigh => null, :hSingle => false,
            :cLow => null, :cHigh => null, :cSingle => false
        };
        if (ws == null) {
            return res;
        }
        var t = ws.targetType;
        var low = toInt(ws.targetValueLow);
        var high = toInt(ws.targetValueHigh);
        if (low == null || high == null || low < 0 || high < 0) {
            return res;
        }
        if (low > high) {
            var tmp = low;
            low = high;
            high = tmp;
        }

        if (t == Activity.WORKOUT_STEP_TARGET_POWER ||
            t == Activity.WORKOUT_STEP_TARGET_POWER_3S ||
            t == Activity.WORKOUT_STEP_TARGET_POWER_10S ||
            t == Activity.WORKOUT_STEP_TARGET_POWER_30S ||
            t == Activity.WORKOUT_STEP_TARGET_POWER_LAP) {
            var pL = (low > 1000) ? (low - 1000) : low;
            var pH = (high > 1000) ? (high - 1000) : high;
            if (pL > 0 || pH > 0) {
                res[:pLow] = pL;
                res[:pHigh] = pH;
                res[:pSingle] = (pH - pL < 4);
            }
        } else if (t == Activity.WORKOUT_STEP_TARGET_HEART_RATE ||
                   t == Activity.WORKOUT_STEP_TARGET_HEART_RATE_LAP) {
            if (low >= 1 && high <= 6 && _hrZones.size() >= 6) {
                var zStart = low - 1;
                var zEnd = high;
                if (zStart < 0) { zStart = 0; }
                if (zEnd > 5) { zEnd = 5; }
                var zMin = (zStart == 0) ? _hrZones[0] : (_hrZones[zStart] + 1);
                var zMax = _hrZones[zEnd];
                res[:hLow] = zMin;
                res[:hHigh] = zMax;
                res[:hSingle] = false;
            } else {
                var hL = (low > 220) ? (low - 100) : low;
                var hH = (high > 220) ? (high - 100) : high;
                if (hL > 30 && hH > 30) {
                    res[:hLow] = hL;
                    res[:hHigh] = hH;
                    res[:hSingle] = (hH - hL < 3);
                }
            }
        } else if (t == Activity.WORKOUT_STEP_TARGET_CADENCE) {
            if (low > 0 || high > 0) {
                res[:cLow] = low;
                res[:cHigh] = high;
                res[:cSingle] = (high - low < 3);
            }
        }
        return res;
    }

    private function parseCadenceFromInfo(info as Activity.WorkoutStepInfo) as Dictionary? {
        var r1 = parseCadenceText(info.notes);
        if (r1 != null) { return r1; }
        return parseCadenceText(info.name);
    }

    private function parseCadenceText(text as String?) as Dictionary? {
        if (text == null || text.length() < 4) {
            return null;
        }
        var lower = text.toLower();
        var rpmIdx = lower.find("rpm");
        if (rpmIdx == null || rpmIdx == 0) {
            return null;
        }

        // Walk backwards across optional spaces, then digits and one hyphen before "rpm".
        // n1 is the number before the hyphen (if any), n2 the number right before "rpm".
        var chars = lower.toCharArray();
        var pos = rpmIdx - 1;
        if (pos >= chars.size()) {
            pos = chars.size() - 1;
        }
        while (pos >= 0 && chars[pos] == ' ') {
            pos -= 1;
        }
        var n2 = 0;
        var mult = 1;
        var digits2 = 0;
        while (pos >= 0 && chars[pos] >= '0' && chars[pos] <= '9') {
            n2 += (chars[pos].toNumber() - 48) * mult;
            mult *= 10;
            digits2 += 1;
            pos -= 1;
        }
        if (digits2 == 0) {
            return null;
        }
        var n1 = -1;
        if (pos >= 1 && chars[pos] == '-') {
            pos -= 1;
            var v = 0;
            var m = 1;
            var digits1 = 0;
            while (pos >= 0 && chars[pos] >= '0' && chars[pos] <= '9') {
                v += (chars[pos].toNumber() - 48) * m;
                m *= 10;
                digits1 += 1;
                pos -= 1;
            }
            if (digits1 > 0) {
                n1 = v;
            }
        }

        if (n1 >= 0) {
            if (n1 > 20 && n2 >= n1 && n2 <= 200) {
                return {
                    :low => n1,
                    :high => n2,
                    :single => (n2 - n1 < 3),
                    :text => n1.toString() + "-" + n2.toString() + "rpm"
                };
            }
        } else {
            var n = n2;
            if (n > 20 && n <= 200) {
                return {
                    :low => n,
                    :high => n,
                    :single => true,
                    :text => n.toString() + "rpm"
                };
            }
        }
        return null;
    }

    public function formatClock(totalSeconds as Number) as String {
        var sInt = toInt(totalSeconds);
        var s = (sInt != null && sInt > 0) ? sInt : 0;
        var h = s / 3600;
        var m = (s % 3600) / 60;
        var sec = s % 60;
        var secStr = (sec < 10) ? ("0" + sec.toString()) : sec.toString();
        if (h > 0) {
            var mStr = (m < 10) ? ("0" + m.toString()) : m.toString();
            return h.toString() + ":" + mStr + ":" + secStr;
        }
        return m.toString() + ":" + secStr;
    }
}
