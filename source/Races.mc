import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

// Order must match the listEntry values in resources/settings/settings.xml.
module Races {
    const CUSTOM = 7;
    const MIN_KM = 0.4;
    const METERS = [5000.0, 10000.0, 15000.0, 16093.44, 21097.5, 42195.0, 50000.0] as Array<Float>;
    const SHORT = ["5K", "10K", "15K", "10MI", "HALF", "FULL", "50K"] as Array<String>;
    const TITLES = [
        Rez.Strings.Race0, Rez.Strings.Race1, Rez.Strings.Race2, Rez.Strings.Race3,
        Rez.Strings.Race4, Rez.Strings.Race5, Rez.Strings.Race6, Rez.Strings.Race7
    ] as Array<ResourceId>;

    function selected() as Number {
        var i = Application.Properties.getValue("raceIndex");
        if (i instanceof Number && i >= 0 && i <= CUSTOM && (i != CUSTOM || customKm() > 0)) {
            return i;
        }
        return 4;
    }

    function select(index as Number) as Void {
        Application.Properties.setValue("raceIndex", index);
    }

    // 0 until a distance has been set.
    function customKm() as Float {
        var km = Application.Properties.getValue("customKm");
        if ((km instanceof Float || km instanceof Number || km instanceof Double) && km > 0) {
            return km < MIN_KM ? MIN_KM : km.toFloat();
        }
        return 0.0;
    }

    function setCustomKm(km as Float) as Void {
        Application.Properties.setValue("customKm", km <= 0 ? 0.0 : (km < MIN_KM ? MIN_KM : km));
    }

    function customText() as String {
        var km = customKm();
        return km > 0 ? km.format("%.2f") + " km" : "Not set";
    }

    // For the finish label, such as 5K, HALF or 8.54K.
    function shortName(index as Number) as String {
        if (index != CUSTOM) {
            return SHORT[index];
        }
        // Drop zeros at the end: 100K, 8.5K.
        var s = customKm().format("%.2f");
        while (s.substring(s.length() - 1, s.length()).equals("0")) {
            s = s.substring(0, s.length() - 1) as String;
        }
        if (s.substring(s.length() - 1, s.length()).equals(".")) {
            s = s.substring(0, s.length() - 1) as String;
        }
        return s + "K";
    }

    // For menus: the race's name, or the distance if it is the custom one.
    function describe(index as Number) as String or ResourceId {
        return index == CUSTOM ? "Custom " + customText() : TITLES[index];
    }

    function meters(index as Number) as Float {
        return index == CUSTOM ? customKm() * 1000.0 : METERS[index];
    }
}
