import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class RacePaceApp extends Application.AppBase {
    private var _view as RacePaceView?;

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var view = new RacePaceView();
        _view = view;
        return [view];
    }

    // Race and screen layout, changed on the watch itself.
    function getSettingsView() as [Views] or [Views, InputDelegates] or Null {
        return [new SettingsMenu(), new SettingsMenuDelegate()];
    }

    // Settings changed from the phone.
    function onSettingsChanged() as Void {
        reload();
    }

    function reload() as Void {
        var view = _view;
        if (view != null) {
            view.loadSettings();
        }
        WatchUi.requestUpdate();
    }
}
