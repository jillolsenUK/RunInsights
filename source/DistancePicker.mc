import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Sets one digit of the custom race distance, showing the whole distance.
// Each digit is its own system picker: a picker only reports its values once it is finished, and a
// screen we draw ourselves may not refresh, as watches can ignore WatchUi.requestUpdate() in a
// data field's settings.
class DistancePicker extends WatchUi.Picker {
    function initialize(digits as Array<Number>, pos as Number) {
        var title = new WatchUi.Text({
            :text => "Distance (km)",
            :color => Graphics.COLOR_WHITE,
            :font => Graphics.FONT_SMALL,
            :locX => WatchUi.LAYOUT_HALIGN_CENTER,
            :locY => WatchUi.LAYOUT_VALIGN_BOTTOM
        });
        Picker.initialize({
            :title => title,
            :pattern => [new DigitFactory(digits, pos)],
            :defaults => [digits[pos]]
        });
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        Picker.onUpdate(dc);
    }

    // Hundreds, tens and ones of km, tenths, hundredths.
    static function digits(km as Float) as Array<Number> {
        var h = (km * 100.0 + 0.5).toNumber();
        if (h > 99999) {
            h = 99999;
        }
        return [h / 10000, (h / 1000) % 10, (h / 100) % 10, (h / 10) % 10, h % 10] as Array<Number>;
    }

    static function toKm(d as Array<Number>) as Float {
        return (d[0] * 10000 + d[1] * 1000 + d[2] * 100 + d[3] * 10 + d[4]) / 100.0;
    }
}

class DigitFactory extends WatchUi.PickerFactory {
    private var _digits as Array<Number>;
    private var _pos as Number;

    function initialize(digits as Array<Number>, pos as Number) {
        PickerFactory.initialize();
        _digits = digits;
        _pos = pos;
    }

    function getSize() as Number {
        return 10;
    }

    function getValue(index as Number) as Object? {
        return index;
    }

    function getDrawable(index as Number, selected as Boolean) as Drawable? {
        return new DistanceText(_digits, _pos, index);
    }
}

// The whole distance, such as 046.88, with the digit being changed in orange.
class DistanceText extends WatchUi.Drawable {
    private var _parts as Array<String> = [] as Array<String>;
    private var _active as Number;

    function initialize(digits as Array<Number>, pos as Number, value as Number) {
        Drawable.initialize({});
        for (var i = 0; i < digits.size(); i++) {
            if (i == 3) {
                _parts.add(".");
            }
            _parts.add((i == pos ? value : digits[i]).toString());
        }
        _active = pos < 3 ? pos : pos + 1; // skip the decimal point
    }

    function text() as String {
        var s = "";
        for (var i = 0; i < _parts.size(); i++) {
            s += _parts[i];
        }
        return s;
    }

    function draw(dc as Dc) as Void {
        var font = Graphics.FONT_LARGE;
        var total = 0;
        for (var i = 0; i < _parts.size(); i++) {
            total += dc.getTextWidthInPixels(_parts[i], font);
        }
        var x = (dc.getWidth() - total) / 2;
        for (var i = 0; i < _parts.size(); i++) {
            dc.setColor(i == _active ? Graphics.COLOR_ORANGE : Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x, dc.getHeight() / 2, font, _parts[i], Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
            x += dc.getTextWidthInPixels(_parts[i], font);
        }
    }
}
// Runs the five steps. START goes on and finally saves, BACK goes back and finally cancels.
class DistancePickerDelegate extends WatchUi.PickerDelegate {
    private var _item as MenuItem;
    private var _parent as MenuItem;
    private var _digits as Array<Number>;
    private var _pos as Number = 0;

    // The "Custom" row in the race menu, and the race row in the first menu.
    function initialize(item as MenuItem, parent as MenuItem) {
        PickerDelegate.initialize();
        _item = item;
        _parent = parent;
        _digits = DistancePicker.digits(Races.customKm());
    }

    function picker() as DistancePicker {
        return new DistancePicker(_digits, _pos);
    }

    // Steps are pushed on top of each other; WatchUi.switchToView() isn't allowed in data fields.
    function onAccept(values as Array) as Boolean {
        if (choose(values[0] as Number)) {
            WatchUi.pushView(picker(), self, WatchUi.SLIDE_LEFT);
        } else {
            save();
            for (var i = 0; i < _digits.size(); i++) {
                WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
            }
            _pos = 0;
        }
        return true;
    }

    function onCancel() as Boolean {
        if (_pos > 0) {
            _pos--;
        }
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }
    // Keeps the digit and moves on. False if it was the last one.
    function choose(value as Number) as Boolean {
        _digits[_pos] = value;
        if (_pos == _digits.size() - 1) {
            return false;
        }
        _pos++;
        return true;
    }

    function save() as Void {
        Races.setCustomKm(DistancePicker.toKm(_digits));
        if (Races.customKm() > 0) { // 000.00 clears it
            Races.select(Races.CUSTOM);
        }
        _item.setSubLabel(Races.customText());
        _parent.setSubLabel(Races.describe(Races.selected()));
        (Application.getApp() as RacePaceApp).reload();
    }
}