import Toybox.Application;
import Toybox.Lang;

// How often the predicted finish is worked out again.
module Updates {
    // Must match the listEntry values in resources/settings/settings.xml.
    const CHOICES = [1, 5, 10, 15, 30, 60] as Array<Number>;
    const DEFAULT = 15;

    function seconds() as Number {
        var s = Application.Properties.getValue("estimateSeconds");
        return s instanceof Number && CHOICES.indexOf(s) >= 0 ? s : DEFAULT;
    }

    function set(s as Number) as Void {
        Application.Properties.setValue("estimateSeconds", s);
    }

    function text(s as Number) as String {
        return s == 1 ? "Every second" : "Every " + s + " sec";
    }
}