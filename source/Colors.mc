import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// The colour of each number on the screen. Places are the Slots ids, then the predicted finish.
module Colors {
    const FINISH = Slots.COUNT;
    const COUNT = Slots.COUNT + 1;
    const NAMES = [
        "White", "Yellow", "Orange", "Red", "Pink", "Purple", "Blue", "Cyan", "Green", "Gray"
    ] as Array<String>;
    // Only 00, 55, AA and FF, so they look the same on watches with 64 colours.
    const VALUES = [
        0xFFFFFF, 0xFFFF00, 0xFFAA00, 0xFF5555, 0xFF55AA, 0xAA55FF, 0x55AAFF, 0x55FFFF, 0x55FF55, 0xAAAAAA
    ] as Array<Number>;

    // Position in NAMES and VALUES. White until something else is chosen.
    function get(place as Number) as Number {
        var i = Application.Properties.getValue("color" + place.format("%d"));
        return i instanceof Number && i >= 0 && i < VALUES.size() ? i : 0;
    }

    function set(place as Number, index as Number) as Void {
        Application.Properties.setValue("color" + place.format("%d"), index);
    }

    function title(place as Number) as String {
        return place == FINISH ? "Predicted finish" : Slots.TITLES[place];
    }
}

// Every place with its colour.
class ColorsMenu extends WatchUi.Menu2 {
    function initialize() {
        Menu2.initialize({:title => Rez.Strings.ColorsTitle});
        for (var i = 0; i < Colors.COUNT; i++) {
            var color = Colors.get(i);
            addItem(new WatchUi.IconMenuItem(Colors.title(i), Colors.NAMES[color], i, new Swatch(color), null));
        }
    }
}

class ColorsMenuDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as MenuItem) as Void {
        var place = item.getId() as Number;
        WatchUi.pushView(new ColorMenu(place), new ColorMenuDelegate(place, item as IconMenuItem), WatchUi.SLIDE_LEFT);
    }
}

// The colours to choose from for one place.
class ColorMenu extends WatchUi.Menu2 {
    function initialize(place as Number) {
        Menu2.initialize({:title => Colors.title(place)});
        for (var i = 0; i < Colors.NAMES.size(); i++) {
            addItem(new WatchUi.IconMenuItem(Colors.NAMES[i], null, i, new Swatch(i), null));
        }
        setFocus(Colors.get(place));
    }
}

class ColorMenuDelegate extends WatchUi.Menu2InputDelegate {
    private var _place as Number;
    private var _parent as IconMenuItem;

    function initialize(place as Number, parent as IconMenuItem) {
        Menu2InputDelegate.initialize();
        _place = place;
        _parent = parent;
    }

    function onSelect(item as MenuItem) as Void {
        save(item.getId() as Number);
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }

    function save(color as Number) as Void {
        Colors.set(_place, color);
        _parent.setSubLabel(Colors.NAMES[color]);
        _parent.setIcon(new Swatch(color));
        (Application.getApp() as RacePaceApp).reload();
    }
}

// A filled circle in the colour, for menus.
class Swatch extends WatchUi.Drawable {
    private var _color as Number;

    function initialize(color as Number) {
        Drawable.initialize({});
        _color = Colors.VALUES[color];
    }

    function draw(dc as Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        dc.setColor(_color, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(w / 2, h / 2, (w < h ? w : h) * 0.3);
    }
}