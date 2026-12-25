import Toybox.Lang;

module Format {
    // 5:22, 59:07 or 2:49:26. From 100 hours there is no room for seconds: 120:05
    function duration(ms as Number?) as String {
        if (ms == null || ms < 0) {
            return "--:--";
        }
        var s = ms / 1000;
        var h = s / 3600;
        var m = (s / 60) % 60;
        var tail = ":" + (s % 60).format("%02d");
        if (h > 99) {
            return h.format("%d") + ":" + m.format("%02d");
        }
        if (h > 0) {
            return h.format("%d") + ":" + m.format("%02d") + tail;
        }
        return m.format("%d") + tail;
    }

    // Pace in ms per metre, shown per unitM (1000 or one mile).
    function pace(msPerM as Float?, unitM as Float) as String {
        if (msPerM == null) {
            return "--:--";
        }
        var ms = msPerM * unitM + 500.0; // round to the nearest second
        return ms < 3600000.0 ? duration(ms.toNumber()) : "--:--";
    }

    // Truncated, so the display never claims distance you have not run.
    function distance(meters as Float, unitM as Float) as String {
        var hundredths = (meters / unitM * 100.0 + 0.001).toNumber();
        return (hundredths / 100).format("%d") + "." + (hundredths % 100).format("%02d");
    }
}
