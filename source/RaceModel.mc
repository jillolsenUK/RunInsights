import Toybox.Lang;

// All race maths. Distances in metres, times in milliseconds, paces in ms per metre.
class RaceModel {
    // Recent pace is measured over the last SAMPLES * SAMPLE_M metres (1 km).
    private const SAMPLE_M = 50.0;
    private const SAMPLES = 20;
    // Too little distance to say anything useful before this.
    private const MIN_M = 100.0;
    // Share of the remaining distance predicted from recent pace; the rest uses average pace.
    private const RECENT_WEIGHT = 0.5;
    // This close to the end of a course counts as finished.
    private const COURSE_END_M = 15.0;
    // If the course vanishes this close to its end, the watch has marked it complete.
    private const COURSE_NEAR_M = 60.0;
    // Seconds without course data before going back to the chosen race.
    private const COURSE_LOST_S = 30;
    // A jump this big after nearly reaching the end means it was only the next turn.
    private const COURSE_JUMP_M = 100.0;

    // Distance being predicted: the course if one is loaded, otherwise the chosen race.
    var raceM as Float = 21097.5;
    var onCourse as Boolean = false;
    var distM as Float = 0.0;
    var timeMs as Number = 0;
    var lap as Number = 1;
    // Official time once the race distance is covered; stays put if you keep running.
    var finishMs as Number?;
    // The lap before this one.
    var lastLapMs as Number?;
    var lastLapPace as Float?;

    // The estimate on screen is worked out again this often, so it doesn't flicker every second.
    var everyMs as Number = 15000;
    private var _shownMs as Number?;
    private var _shownAt as Number = 0;

    private var _chosenM as Float = 21097.5;
    private var _courseLeftM as Float = 0.0;
    private var _courseLostS as Number = 0;
    private var _courseUnusable as Boolean = false;
    private var _lapDistM as Float = 0.0;
    private var _lapTimeMs as Number = 0;
    private var _ringD as Array<Float> = [] as Array<Float>;
    private var _ringT as Array<Number> = [] as Array<Number>;

    function initialize() {
        reset();
    }

    function reset() as Void {
        raceM = _chosenM;
        onCourse = false;
        _courseLostS = 0;
        _courseUnusable = false;
        distM = 0.0;
        timeMs = 0;
        lap = 1;
        finishMs = null;
        _shownMs = null;
        lastLapMs = null;
        lastLapPace = null;
        _lapDistM = 0.0;
        _lapTimeMs = 0;
        _ringD = [0.0] as Array<Float>;
        _ringT = [0] as Array<Number>;
    }

    function setRace(meters as Float) as Void {
        if (meters == _chosenM) {
            return;
        }
        _chosenM = meters;
        if (!onCourse) {
            useChosenRace();
        }
    }

    private function useChosenRace() as Void {
        onCourse = false;
        raceM = _chosenM;
        finishMs = null;
        _shownMs = null;
        if (distM >= raceM && distM > 0) {
            // Switched to a distance already covered: best estimate is average pace.
            finishMs = (timeMs * (raceM / distM)).toNumber();
        }
    }

    function update(newDistM as Float, newTimeMs as Number) as Void {
        if (newDistM < distM || newTimeMs < timeMs) {
            reset();
        }
        if (finishMs == null && newDistM >= raceM && newDistM > distM) {
            // Interpolate between the two samples either side of the line.
            var f = (raceM - distM) / (newDistM - distM);
            finishMs = (timeMs + f * (newTimeMs - timeMs)).toNumber();
        }
        distM = newDistM;
        timeMs = newTimeMs;

        if (distM - _ringD[_ringD.size() - 1] >= SAMPLE_M) {
            _ringD.add(distM);
            _ringT.add(timeMs);
            if (_ringD.size() > SAMPLES + 1) {
                _ringD = _ringD.slice(1, null) as Array<Float>;
                _ringT = _ringT.slice(1, null) as Array<Number>;
            }
        }
    }

    // Call after update() with the watch's distance to the end of the course, or null.
    function updateCourse(leftM as Float?) as Void {
        if (_courseUnusable) {
            return;
        }
        if (leftM != null && onCourse && _courseLeftM <= COURSE_NEAR_M && leftM > _courseLeftM + COURSE_JUMP_M) {
            // Some watches report the distance to the next turn instead of the end. A loop
            // starting over jumps too, so keep a finish at about the chosen race distance.
            if (finishMs == null || distM < _chosenM * 0.9) {
                _courseUnusable = true;
                useChosenRace();
            }
            return;
        }
        if (finishMs != null) {
            return;
        }
        if (leftM == null) {
            if (!onCourse) {
                return;
            }
            _courseLostS++;
            if (_courseLeftM <= COURSE_NEAR_M) {
                finishCourse();
            } else if (_courseLostS >= COURSE_LOST_S) {
                useChosenRace();
            }
            return;
        }
        _courseLostS = 0;
        if (leftM > COURSE_END_M) {
            if (!onCourse) {
                _shownMs = null; // a new distance needs a new estimate straight away
            }
            onCourse = true;
            _courseLeftM = leftM;
            raceM = distM + leftM;
        } else if (onCourse && _courseLeftM <= COURSE_NEAR_M) {
            raceM = distM + leftM;
            finishCourse();
        }
        // Otherwise it is a loop whose end is also its start: wait for a real distance.
    }

    private function finishCourse() as Void {
        // Allows for the last few metres. Stays null if you have barely run.
        finishMs = predictedMs();
    }

    function markLap() as Void {
        // A workout step can report both a step end and a lap at the same moment.
        if (lap > 1 && timeMs == _lapTimeMs) {
            return;
        }
        lastLapMs = lapTime();
        lastLapPace = lapPace();
        lap++;
        _lapDistM = distM;
        _lapTimeMs = timeMs;
    }

    function averagePace() as Float? {
        return distM >= 10.0 ? timeMs / distM : null;
    }

    function lapDistance() as Float {
        return distM - _lapDistM;
    }

    function lapTime() as Number {
        return timeMs - _lapTimeMs;
    }

    function lapPace() as Float? {
        var d = lapDistance();
        return d >= 10.0 ? lapTime() / d : null;
    }

    function recentPace() as Float? {
        var d = distM - _ringD[0];
        return d >= MIN_M ? (timeMs - _ringT[0]) / d : null;
    }

    // Call once a second, after update() and updateCourse().
    function refreshEstimate() as Void {
        if (_shownMs == null || timeMs - _shownAt >= everyMs) {
            _shownMs = predictedMs();
            _shownAt = timeMs;
        }
    }

    // What to show: the estimate as last worked out, or the actual finish once you are there.
    function estimateMs() as Number? {
        return finishMs != null ? finishMs : _shownMs;
    }

    // Predicted finish right now, or the actual one once you are there.
    function predictedMs() as Number? {
        if (finishMs != null) {
            return finishMs;
        }
        var avg = averagePace();
        var recent = recentPace();
        if (avg == null || recent == null) {
            return null;
        }
        var pace = recent * RECENT_WEIGHT + avg * (1.0 - RECENT_WEIGHT);
        var ms = timeMs + (raceM - distM) * pace;
        return ms < 2.1e9 ? ms.toNumber() : null; // about 580 hours, the most a Number holds
    }

    function progress() as Float {
        var p = distM / raceM;
        return p > 1.0 ? 1.0 : p;
    }
}
