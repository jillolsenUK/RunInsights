import Toybox.Activity;
import Toybox.Lang;
import Toybox.System;
import Toybox.UserProfile;

// Everything a slot can show. Ids are saved on the watch: add new ones at the end.
module Metric {
    enum {
        PACE, AVG_PACE, BEST_PACE, RECENT_PACE,
        DISTANCE, DISTANCE_LEFT, TIMER, ELAPSED, FINISH, CLOCK,
        LAP_PACE, LAP_DISTANCE, LAP_TIME, LAST_LAP_PACE, LAST_LAP_TIME,
        HR, AVG_HR, MAX_HR, HR_ZONE,
        CADENCE, AVG_CADENCE, MAX_CADENCE,
        SPEED, AVG_SPEED, STRIDE,
        POWER, AVG_POWER, MAX_POWER,
        ELEVATION, ASCENT, DESCENT,
        CALORIES, TRAINING_EFFECT, BATTERY,
        COUNT
    }

    // Menu names in id order. Built on demand so they only use memory while a menu is open.
    function names() as Array<String> {
        return [
            "Pace", "Average pace", "Best pace", "Pace, last 1 km",
            "Distance", "Distance left", "Timer", "Elapsed time", "Predicted finish", "Time of day",
            "Lap pace", "Lap distance", "Lap time", "Last lap pace", "Last lap time",
            "Heart rate", "Average HR", "Max HR", "HR zone",
            "Cadence", "Average cadence", "Max cadence",
            "Speed", "Average speed", "Stride length",
            "Power", "Average power", "Max power",
            "Elevation", "Total ascent", "Total descent",
            "Calories", "Training effect", "Battery %"
        ] as Array<String>;
    }

    // Maps a value onto five equal segments (0.0 to 5.0) given their six limits.
    function gaugePosition(value as Number?, limits as Array<Number>?) as Float? {
        if (value == null || limits == null || limits.size() < 6) {
            return null;
        }
        if (value <= limits[0]) {
            return 0.0;
        }
        for (var i = 0; i < 5; i++) {
            if (value < limits[i + 1]) {
                return i + (value - limits[i]).toFloat() / (limits[i + 1] - limits[i]);
            }
        }
        return 5.0;
    }
}

// Turns a metric id into the label and value to draw.
class MetricReader {
    private const MILE = 1609.344;
    // Live pace is averaged over this many seconds to calm GPS jitter.
    private const SMOOTH_S = 5;
    private const MIN_SPEED = 0.5;

    var model as RaceModel;
    var race as Number = 4;
    var info as Activity.Info?;
    var hrZones as Array<Number>?;

    private var _speeds as Array<Float> = [] as Array<Float>;
    private var _paceUnitM as Float = 1000.0;
    private var _distUnitM as Float = 1000.0;
    private var _feet as Boolean = false;

    function initialize() {
        model = new RaceModel();
    }

    function loadProfile() as Void {
        var settings = System.getDeviceSettings();
        _paceUnitM = settings.paceUnits == System.UNIT_STATUTE ? MILE : 1000.0;
        _distUnitM = settings.distanceUnits == System.UNIT_STATUTE ? MILE : 1000.0;
        _feet = settings.elevationUnits == System.UNIT_STATUTE;
        hrZones = UserProfile.getHeartRateZones(UserProfile.HR_ZONE_SPORT_RUNNING);
    }

    function reset() as Void {
        model.reset();
        _speeds = [] as Array<Float>;
    }

    function update(newInfo as Activity.Info) as Void {
        info = newInfo;
        var dist = newInfo.elapsedDistance;
        var time = newInfo.timerTime;
        model.update(dist != null ? dist : 0.0, time != null ? time : 0);

        // Not every watch has this.
        model.updateCourse(newInfo has :distanceToDestination ? newInfo.distanceToDestination : null);
        model.refreshEstimate();

        var speed = newInfo.currentSpeed;
        _speeds.add(speed != null ? speed : 0.0);
        if (_speeds.size() > SMOOTH_S) {
            _speeds = _speeds.slice(1, null) as Array<Float>;
        }
    }

    private function livePace() as Float? {
        var n = _speeds.size();
        // Show dashes as soon as you stop rather than a slowly fading pace.
        if (n == 0 || _speeds[n - 1] < MIN_SPEED) {
            return null;
        }
        var sum = 0.0;
        for (var i = 0; i < n; i++) {
            sum += _speeds[i];
        }
        return 1000.0 * n / sum;
    }

    function finishLabel() as String {
        if (model.onCourse) {
            return model.finishMs != null ? "DONE" : "EST COURSE";
        }
        return (model.finishMs != null ? "DONE " : "EST ") + Races.shortName(race);
    }

    // The main number has room for the full pace unit.
    function mainLabel(id as Number) as String {
        return id == Metric.PACE ? (_paceUnitM == MILE ? "PACE (MIN/MI)" : "PACE (MIN/KM)") : label(id);
    }

    // Label and value on one line. The finish label is shortened: the full one does not fit.
    function lineLabel(id as Number) as String {
        return id == Metric.FINISH ? (model.finishMs != null ? "DONE" : "EST") : label(id);
    }

    function clockText() as String {
        var now = System.getClockTime();
        var hour = now.hour;
        if (!System.getDeviceSettings().is24Hour) {
            hour = hour % 12 == 0 ? 12 : hour % 12;
        }
        return hour.format("%d") + ":" + now.min.format("%02d");
    }

    // Only characters in the Label font: A-Z, 0-9, colon, full stop, hyphen, space, brackets, slash.
    function label(id as Number) as String {
        var unit = _distUnitM == MILE ? "MI" : "KM";
        var speed = _distUnitM == MILE ? "MPH" : "KPH";
        switch (id) {
            case Metric.PACE: return _paceUnitM == MILE ? "PACE (MI)" : "PACE (KM)";
            case Metric.AVG_PACE: return "AVG PACE";
            case Metric.BEST_PACE: return "BEST";
            case Metric.RECENT_PACE: return "LAST 1K";
            case Metric.DISTANCE: return "DIST (" + unit + ")";
            case Metric.DISTANCE_LEFT: return unit + " LEFT";
            case Metric.TIMER: return "TIME";
            case Metric.ELAPSED: return "ELAPSED";
            case Metric.FINISH: return finishLabel();
            case Metric.CLOCK: return "CLOCK";
            case Metric.LAP_PACE: return "LAP " + model.lap.format("%d");
            case Metric.LAP_DISTANCE: return "LAP " + unit;
            case Metric.LAP_TIME: return "LAP TIME";
            case Metric.LAST_LAP_PACE: return "LAST LAP";
            case Metric.LAST_LAP_TIME: return "LAST TIME";
            case Metric.HR: return "HR";
            case Metric.AVG_HR: return "AVG HR";
            case Metric.MAX_HR: return "MAX HR";
            case Metric.HR_ZONE: return "HR ZONE";
            case Metric.CADENCE: return "SPM";
            case Metric.AVG_CADENCE: return "AVG SPM";
            case Metric.MAX_CADENCE: return "MAX SPM";
            case Metric.SPEED: return speed;
            case Metric.AVG_SPEED: return "AVG " + speed;
            case Metric.STRIDE: return "STRIDE M";
            case Metric.POWER: return "WATTS";
            case Metric.AVG_POWER: return "AVG W";
            case Metric.MAX_POWER: return "MAX W";
            case Metric.ELEVATION: return _feet ? "ELEV FT" : "ELEV M";
            case Metric.ASCENT: return _feet ? "UP FT" : "UP M";
            case Metric.DESCENT: return _feet ? "DOWN FT" : "DOWN M";
            case Metric.CALORIES: return "CAL";
            case Metric.TRAINING_EFFECT: return "TRAIN EFF";
            case Metric.BATTERY: return "BATTERY";
        }
        return "";
    }

    // Only characters in the number fonts: 0-9, colon, full stop, hyphen.
    function value(id as Number) as String {
        // Metrics from our own race maths.
        switch (id) {
            case Metric.PACE: return Format.pace(livePace(), _paceUnitM);
            case Metric.AVG_PACE: return Format.pace(model.averagePace(), _paceUnitM);
            case Metric.RECENT_PACE: return Format.pace(model.recentPace(), _paceUnitM);
            case Metric.DISTANCE: return Format.distance(model.distM, _distUnitM);
            case Metric.DISTANCE_LEFT:
                var left = model.raceM - model.distM;
                return Format.distance(left > 0 ? left : 0.0, _distUnitM);
            case Metric.TIMER: return Format.duration(model.timeMs);
            case Metric.FINISH: return Format.duration(model.estimateMs());
            case Metric.CLOCK: return clockText();
            case Metric.LAP_PACE: return Format.pace(model.lapPace(), _paceUnitM);
            case Metric.LAP_DISTANCE: return Format.distance(model.lapDistance(), _distUnitM);
            case Metric.LAP_TIME: return Format.duration(model.lapTime());
            case Metric.LAST_LAP_PACE: return Format.pace(model.lastLapPace, _paceUnitM);
            case Metric.LAST_LAP_TIME: return Format.duration(model.lastLapMs);
            case Metric.BATTERY: return System.getSystemStats().battery.format("%d");
        }

        // Metrics straight from the watch.
        var i = info;
        if (i == null) {
            return "--";
        }
        switch (id) {
            case Metric.BEST_PACE:
                var best = i.maxSpeed;
                return Format.pace(best != null && best >= MIN_SPEED ? 1000.0 / best : null, _paceUnitM);
            case Metric.ELAPSED: return Format.duration(i.elapsedTime);
            case Metric.HR: return whole(i.currentHeartRate);
            case Metric.AVG_HR: return whole(i.averageHeartRate);
            case Metric.MAX_HR: return whole(i.maxHeartRate);
            case Metric.HR_ZONE:
                var pos = Metric.gaugePosition(i.currentHeartRate, hrZones);
                // Top of the scale reads 5.9, not 6.0.
                return decimal(pos != null ? (pos > 4.9 ? 5.9 : pos + 1.0) : null, "%.1f");
            case Metric.CADENCE: return whole(i.currentCadence);
            case Metric.AVG_CADENCE: return whole(i.averageCadence);
            case Metric.MAX_CADENCE: return whole(i.maxCadence);
            case Metric.SPEED: return speedText(i.currentSpeed);
            case Metric.AVG_SPEED:
                var avg = model.averagePace();
                return speedText(avg != null && avg > 0 ? 1000.0 / avg : null);
            case Metric.STRIDE:
                var v = i.currentSpeed;
                var c = i.currentCadence;
                return decimal(v != null && c != null && c > 0 ? v * 60.0 / c : null, "%.2f");
            case Metric.POWER: return whole(i.currentPower);
            case Metric.AVG_POWER: return whole(i.averagePower);
            case Metric.MAX_POWER: return whole(i.maxPower);
            case Metric.ELEVATION: return height(i.altitude);
            case Metric.ASCENT: return height(i.totalAscent);
            case Metric.DESCENT: return height(i.totalDescent);
            case Metric.CALORIES: return whole(i.calories);
            case Metric.TRAINING_EFFECT: return decimal(i.trainingEffect, "%.1f");
        }
        return "--";
    }

    private function whole(n as Number?) as String {
        return n != null ? n.format("%d") : "--";
    }

    private function decimal(f as Float?, format as String) as String {
        return f != null ? f.format(format) : "--";
    }

    private function speedText(mps as Float?) as String {
        return decimal(mps != null ? mps * 3600.0 / _distUnitM : null, "%.1f");
    }

    private function height(meters as Numeric?) as String {
        if (meters == null) {
            return "--";
        }
        return (_feet ? meters * 3.28084 : meters).toNumber().format("%d");
    }
}
