import Toybox.Application;
import Toybox.Lang;

// The changeable places on the screen, and what each one shows (a Metric id).
// The predicted finish is always bottom right, so it has no slot.
module Slots {
    enum {
        MAIN,
        TOP_LEFT,
        TOP_RIGHT,
        BOTTOM_LEFT,
        BOTTOM_LINE,
        COUNT
    }

    const TITLES = ["Main number", "Top left", "Top right", "Bottom left", "Bottom line"] as Array<String>;
    // Must match the slot defaults in resources/settings/settings.xml.
    const DEFAULTS = [
        Metric.PACE, Metric.DISTANCE, Metric.TIMER,
        Metric.AVG_PACE, Metric.LAP_PACE
    ] as Array<Number>;

    function get(slot as Number) as Number {
        var id = Application.Properties.getValue("slot" + slot.format("%d"));
        if (id instanceof Number && id >= 0 && id < Metric.COUNT) {
            return id;
        }
        return DEFAULTS[slot];
    }

    function set(slot as Number, metric as Number) as Void {
        Application.Properties.setValue("slot" + slot.format("%d"), metric);
    }
}
