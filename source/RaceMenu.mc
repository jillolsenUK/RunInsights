import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

// First screen: the race, then each place on the data screen.
class SettingsMenu extends WatchUi.Menu2 {
    static const RACE = -1;
    static const UPDATES = -2;
    static const COLORS = -3;

    function initialize() {
        Menu2.initialize({:title => Rez.Strings.AppName});
        addItem(new WatchUi.MenuItem(Rez.Strings.RaceTitle, Races.describe(Races.selected()), RACE, null));
        addItem(new WatchUi.MenuItem(Rez.Strings.UpdateTitle, Updates.text(Updates.seconds()), UPDATES, null));
        var names = Metric.names();
        for (var i = 0; i < Slots.COUNT; i++) {
            addItem(new WatchUi.MenuItem(Slots.TITLES[i], names[Slots.get(i)], i, null));
        }
        addItem(new WatchUi.MenuItem(Rez.Strings.ColorsTitle, null, COLORS, null));
    }
}

class SettingsMenuDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as MenuItem) as Void {
        var id = item.getId() as Number;
        if (id == SettingsMenu.RACE) {
            WatchUi.pushView(new RaceMenu(), new RaceMenuDelegate(item), WatchUi.SLIDE_LEFT);
        } else if (id == SettingsMenu.UPDATES) {
            WatchUi.pushView(new UpdateMenu(), new UpdateMenuDelegate(item), WatchUi.SLIDE_LEFT);
        } else if (id == SettingsMenu.COLORS) {
            WatchUi.pushView(new ColorsMenu(), new ColorsMenuDelegate(), WatchUi.SLIDE_LEFT);
        } else {
            WatchUi.pushView(new MetricMenu(id), new MetricMenuDelegate(id, item), WatchUi.SLIDE_LEFT);
        }
    }
}

class RaceMenu extends WatchUi.Menu2 {
    function initialize() {
        Menu2.initialize({:title => Rez.Strings.RaceTitle});
        for (var i = 0; i < Races.TITLES.size(); i++) {
            var sub = i == Races.CUSTOM ? Races.customText() : null;
            addItem(new WatchUi.MenuItem(Races.TITLES[i], sub, i, null));
        }
        setFocus(Races.selected());
    }
}

class RaceMenuDelegate extends WatchUi.Menu2InputDelegate {
    private var _parent as MenuItem;

    function initialize(parent as MenuItem) {
        Menu2InputDelegate.initialize();
        _parent = parent;
    }

    function onSelect(item as MenuItem) as Void {
        var race = item.getId() as Number;
        if (race == Races.CUSTOM) {
            var steps = new DistancePickerDelegate(item, _parent);
            WatchUi.pushView(steps.picker(), steps, WatchUi.SLIDE_LEFT);
            return;
        }
        Races.select(race);
        _parent.setSubLabel(Races.describe(race));
        (Application.getApp() as RacePaceApp).reload();
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}

class UpdateMenu extends WatchUi.Menu2 {
    function initialize() {
        Menu2.initialize({:title => Rez.Strings.UpdateTitle});
        for (var i = 0; i < Updates.CHOICES.size(); i++) {
            addItem(new WatchUi.MenuItem(Updates.text(Updates.CHOICES[i]), null, Updates.CHOICES[i], null));
        }
        setFocus(Updates.CHOICES.indexOf(Updates.seconds()));
    }
}

class UpdateMenuDelegate extends WatchUi.Menu2InputDelegate {
    private var _parent as MenuItem;

    function initialize(parent as MenuItem) {
        Menu2InputDelegate.initialize();
        _parent = parent;
    }

    function onSelect(item as MenuItem) as Void {
        Updates.set(item.getId() as Number);
        _parent.setSubLabel(item.getLabel());
        (Application.getApp() as RacePaceApp).reload();
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}

class MetricMenu extends WatchUi.Menu2 {
    function initialize(slot as Number) {
        Menu2.initialize({:title => Slots.TITLES[slot]});
        var names = Metric.names();
        for (var i = 0; i < names.size(); i++) {
            addItem(new WatchUi.MenuItem(names[i], null, i, null));
        }
        setFocus(Slots.get(slot));
    }
}

class MetricMenuDelegate extends WatchUi.Menu2InputDelegate {
    private var _slot as Number;
    private var _parent as MenuItem;

    function initialize(slot as Number, parent as MenuItem) {
        Menu2InputDelegate.initialize();
        _slot = slot;
        _parent = parent;
    }

    function onSelect(item as MenuItem) as Void {
        Slots.set(_slot, item.getId() as Number);
        _parent.setSubLabel(item.getLabel());
        (Application.getApp() as RacePaceApp).reload();
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}
