import Toybox.Activity;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.WatchUi;

class RacePaceView extends WatchUi.DataField {
    private const CENTER = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    // Blank rows in each font's height, from tools/MakeFonts.java.
    private const FONT_PAD = 4;
    // Cadence gauge: ends of the scale and Garmin's zone limits in between.
    private const CADENCE = [133, 153, 164, 174, 184, 204] as Array<Number>;

    private var _reader as MetricReader;
    private var _slots as Array<Number> = [] as Array<Number>;
    private var _colors as Array<Number> = [] as Array<Number>;

    private var _huge as FontType = Graphics.FONT_NUMBER_HOT;
    private var _big as FontType = Graphics.FONT_NUMBER_HOT;
    private var _large as FontType = Graphics.FONT_NUMBER_MILD;
    private var _medium as FontType = Graphics.FONT_NUMBER_MILD;
    private var _clock as FontType = Graphics.FONT_SMALL;
    private var _label as FontType = Graphics.FONT_XTINY;

    // Zone colours, lowest zone first. MIP screens only have 64 colours.
    private var _hrBright as Array<Number>;
    private var _hrMuted as Array<Number>;
    private var _cadBright as Array<Number>;
    private var _cadMuted as Array<Number>;
    private var _unlit as Number;
    private var _bar as Number;

    function initialize() {
        DataField.initialize();
        _reader = new MetricReader();

        var settings = System.getDeviceSettings();
        var amoled = settings has :requiresBurnInProtection && settings.requiresBurnInProtection;
        if (amoled) {
            _hrBright = [0xB0B0B8, 0x1E90FF, 0x2FBF5B, 0xFF9A1A, 0xF0413A];
            _hrMuted = [0x5A5A62, 0x165A9C, 0x1F7A3C, 0x9A5A12, 0x98282A];
            _cadBright = [0xF0413A, 0xFF9A1A, 0x2FBF5B, 0x1E90FF, 0xA060F0];
            _cadMuted = [0x98282A, 0x9A5A12, 0x1F6B35, 0x165A9C, 0x5E3A92];
            _unlit = 0x33333B;
            _bar = 0xF5A11E;
        } else {
            _hrBright = [0xFFFFFF, 0x00AAFF, 0x00FF55, 0xFFAA00, 0xFF0000];
            _hrMuted = [0xAAAAAA, 0x0055AA, 0x00AA00, 0xAA5500, 0xAA0000];
            _cadBright = [0xFF0000, 0xFFAA00, 0x00FF55, 0x00AAFF, 0xAA55FF];
            _cadMuted = [0xAA0000, 0xAA5500, 0x00AA00, 0x0055AA, 0x5500AA];
            _unlit = 0x555555;
            _bar = 0xFFAA00;
        }
        loadSettings();
    }

    function loadSettings() as Void {
        _reader.race = Races.selected();
        _reader.model.setRace(Races.meters(_reader.race));
        _reader.model.refreshEstimate();
        _reader.model.everyMs = Updates.seconds() * 1000;
        var slots = [] as Array<Number>;
        for (var i = 0; i < Slots.COUNT; i++) {
            slots.add(Slots.get(i));
        }
        _slots = slots;
        var colors = [] as Array<Number>;
        for (var i = 0; i < Colors.COUNT; i++) {
            colors.add(Colors.VALUES[Colors.get(i)]);
        }
        _colors = colors;
    }

    function onLayout(dc as Dc) as Void {
        _huge = WatchUi.loadResource(Rez.Fonts.Huge) as FontType;
        _big = WatchUi.loadResource(Rez.Fonts.Big) as FontType;
        _large = WatchUi.loadResource(Rez.Fonts.Large) as FontType;
        _medium = WatchUi.loadResource(Rez.Fonts.Medium) as FontType;
        _clock = WatchUi.loadResource(Rez.Fonts.Clock) as FontType;
        _label = WatchUi.loadResource(Rez.Fonts.Label) as FontType;
    }

    function onShow() as Void {
        _reader.loadProfile();
        loadSettings();
    }

    function onTimerLap() as Void {
        _reader.model.markLap();
    }

    function onWorkoutStepComplete() as Void {
        _reader.model.markLap();
    }

    function onTimerReset() as Void {
        _reader.reset();
    }

    // Called once a second, whether or not this screen is showing.
    function compute(info as Activity.Info) as Void {
        _reader.update(info);
    }

    function onUpdate(dc as Dc) as Void {
        var screen = System.getDeviceSettings();
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        if (dc.getWidth() == screen.screenWidth && dc.getHeight() == screen.screenHeight) {
            drawFull(dc);
        } else {
            drawSlot(dc);
        }
    }

    // ---- Full screen ----

    private function drawFull(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();

        text(dc, 0.50, 0.072, _clock, _reader.clockText());
        drawMain(dc);

        drawHeartRate(dc);
        drawCadence(dc);
        drawProgress(dc);

        drawPair(dc, 0.217, 0.300, _slots[Slots.TOP_LEFT], _colors[Slots.TOP_LEFT],
            _slots[Slots.TOP_RIGHT], _colors[Slots.TOP_RIGHT]);
        drawPair(dc, 0.712, 0.793, _slots[Slots.BOTTOM_LEFT], _colors[Slots.BOTTOM_LEFT],
            Metric.FINISH, _colors[Colors.FINISH]);

        drawLine(dc, _slots[Slots.BOTTOM_LINE], _colors[Slots.BOTTOM_LINE]);
    }
    // The bottom line: a grey label, then the value, centred together.
    private function drawLine(dc as Dc, id as Number, color as Number) as Void {
        var name = _reader.lineLabel(id) + "  ";
        var value = _reader.value(id);
        var nameW = dc.getTextWidthInPixels(name, _label);
        var x = (dc.getWidth() - nameW - dc.getTextWidthInPixels(value, _label)) / 2;
        var y = dc.getHeight() * 0.878;
        var left = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, _label, name, left);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x + nameW, y, _label, value, left);
    }

    // The big number in the middle, in the first font that fits between heart rate and cadence.
    private function drawMain(dc as Dc) as Void {
        var id = _slots[Slots.MAIN];
        var s = _reader.value(id);
        var fonts = [_huge, _big, _large, _medium] as Array<FontType>;
        var font = _clock;
        for (var i = 0; i < fonts.size(); i++) {
            if (dc.getTextWidthInPixels(s, fonts[i]) <= dc.getWidth() * 0.465) {
                font = fonts[i];
                break;
            }
        }
        drawValue(dc, 0.50, 0.490, 0.604, font, s, _colors[Slots.MAIN], _reader.mainLabel(id));
    }

    // Two metrics side by side, in the largest font that fits both between the gauges.
    private function drawPair(dc as Dc, valueY as Float, labelY as Float, leftId as Number, leftColor as Number,
            rightId as Number, rightColor as Number) as Void {
        var w = dc.getWidth().toFloat();
        var left = _reader.value(leftId);
        var right = _reader.value(rightId);
        var fonts = [_large, _medium, _clock] as Array<FontType>;
        var font = _clock;
        var leftW = 0.0;
        var rightW = 0.0;
        var room = 0.0;
        for (var i = 0; i < fonts.size(); i++) {
            font = fonts[i];
            leftW = cellWidth(dc, left, font);
            rightW = cellWidth(dc, right, font);
            // The screen is round: measure at the edge of the text furthest from the middle.
            var dy = (valueY - 0.5).abs() + (dc.getFontHeight(font) - FONT_PAD) / w / 2;
            var labelDy = (labelY - 0.5).abs() + (dc.getFontHeight(_label) - FONT_PAD) / w / 2;
            if (labelDy > dy) {
                dy = labelDy;
            }
            room = 2 * Math.sqrt(0.442 * 0.442 - dy * dy);
            if (leftW + rightW + 0.025 <= room) {
                break;
            }
        }
        var gap = room - leftW - rightW;
        if (gap > 0.05) {
            gap = 0.05;
        }
        var x = 0.5 - (leftW + gap + rightW) / 2;
        drawValue(dc, x + leftW / 2, valueY, labelY, font, left, leftColor, _reader.label(leftId));
        drawValue(dc, x + leftW + gap + rightW / 2, valueY, labelY, font, right, rightColor, _reader.label(rightId));
    }

    // Width as a fraction of the screen, with a minimum so short values leave room for their label.
    private function cellWidth(dc as Dc, s as String, font as FontType) as Float {
        var width = dc.getTextWidthInPixels(s, font) / dc.getWidth().toFloat();
        return width < 0.24 ? 0.24 : width;
    }

    // A value with its grey label below. Positions are fractions of the screen.
    private function drawValue(dc as Dc, x as Float, valueY as Float, labelY as Float, font as FontType,
            s as String, color as Number, label as String) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        text(dc, x, valueY, font, s);
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        text(dc, x, labelY, _label, label);
    }
    private function text(dc as Dc, x as Float, y as Float, font as FontType, s as String) as Void {
        dc.drawText(dc.getWidth() * x, dc.getHeight() * y, font, s, CENTER);
    }

    private function drawProgress(dc as Dc) as Void {
        var w = dc.getWidth();
        var x = w * 0.25;
        var y = dc.getHeight() * 0.355;
        var len = w * 0.50;
        var h = w * 0.018;
        dc.setColor(_unlit, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(x, y, len, h, h / 2);
        var done = len * _reader.model.progress();
        if (done >= h) {
            dc.setColor(_bar, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(x, y, done, h, h / 2);
        }
    }

    private function drawHeartRate(dc as Dc) as Void {
        // Position on the gauge, 0.0 to 5.0; the whole part is the zone index.
        var info = _reader.info;
        var hr = info != null ? info.currentHeartRate : null;
        var pos = Metric.gaugePosition(hr, _reader.hrZones);
        var zone = pos != null ? pos.toNumber() : -1;
        if (zone > 4) {
            zone = 4;
        }
        for (var i = 0; i < 5; i++) {
            var color = i > zone ? _unlit : (i == zone ? _hrBright[i] : _hrMuted[i]);
            drawSegment(dc, i, true, color);
        }
        if (pos != null) {
            drawDot(dc, pos, true, Graphics.COLOR_WHITE);
        }

        dc.setColor(zone >= 0 ? _hrBright[zone] : Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        text(dc, 0.160, 0.472, _medium, hr != null ? hr.format("%d") : "--");
        text(dc, 0.160, 0.547, _label, zone >= 0 ? "Z" + (zone + 1).format("%d") : "HR");
    }

    private function drawCadence(dc as Dc) as Void {
        var info = _reader.info;
        var cadence = info != null ? info.currentCadence : null;
        var pos = cadence != null && cadence > 0 ? Metric.gaugePosition(cadence, CADENCE) : null;
        var zone = pos != null ? pos.toNumber() : -1;
        if (zone > 4) {
            zone = 4;
        }
        for (var i = 0; i < 5; i++) {
            drawSegment(dc, i, false, i == zone ? _cadBright[i] : _cadMuted[i]);
        }
        if (pos != null) {
            drawDot(dc, pos, false, Graphics.COLOR_WHITE);
        }

        dc.setColor(zone >= 0 ? _cadBright[zone] : Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        text(dc, 0.840, 0.472, _medium, pos != null ? (cadence as Number).format("%d") : "--");
        text(dc, 0.840, 0.547, _label, "SPM");
    }

    // Gauges run bottom to top, 24 degrees per segment, 120 degrees in all.
    private function drawSegment(dc as Dc, i as Number, left as Boolean, color as Number) as Void {
        var w = dc.getWidth();
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth((w * 0.040).toNumber());
        if (left) {
            dc.drawArc(w / 2, w / 2, w * 0.462, Graphics.ARC_CLOCKWISE, 239 - 24 * i, 217 - 24 * i);
        } else {
            dc.drawArc(w / 2, w / 2, w * 0.462, Graphics.ARC_COUNTER_CLOCKWISE,
                (301 + 24 * i) % 360, (323 + 24 * i) % 360);
        }
        dc.setPenWidth(1);
    }

    private function drawDot(dc as Dc, pos as Float, left as Boolean, color as Number) as Void {
        var w = dc.getWidth();
        var a = Math.toRadians(-60.0 + 24.0 * pos);
        var dx = w * 0.462 * Math.cos(a);
        var x = w * 0.5 + (left ? -dx : dx);
        var y = w * 0.5 - w * 0.462 * Math.sin(a);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, w * 0.029);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, w * 0.021);
    }

    // ---- Sharing a screen with other fields: just the predicted finish ----

    private function drawSlot(dc as Dc) as Void {
        var bg = getBackgroundColor();
        var fg = bg == Graphics.COLOR_BLACK ? Graphics.COLOR_WHITE : Graphics.COLOR_BLACK;
        dc.setColor(fg, bg);
        dc.clear();

        var w = dc.getWidth();
        var h = dc.getHeight();
        var s = _reader.value(Metric.FINISH);
        var labelH = dc.getFontHeight(_label);
        var fonts = [_huge, _big, _large, _medium] as Array<FontType>;
        var font = _clock;
        for (var i = 0; i < fonts.size(); i++) {
            if (dc.getTextWidthInPixels(s, fonts[i]) <= w * 0.75
                    && dc.getFontHeight(fonts[i]) + labelH * 2 <= h * 0.80) {
                font = fonts[i];
                break;
            }
        }
        var valueH = dc.getFontHeight(font);
        var top = (h - valueH - labelH * 1.5) / 2;
        dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, top + labelH / 2, _label, _reader.finishLabel(), CENTER);
        dc.drawText(w / 2, top + labelH * 1.5 + valueH / 2, font, s, CENTER);
    }
}
