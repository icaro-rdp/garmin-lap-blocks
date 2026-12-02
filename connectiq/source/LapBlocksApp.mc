import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

//! Main Connect IQ application entry point for the Lap Blocks DataField.
class LapBlocksApp extends Application.AppBase {

    public function initialize() {
        AppBase.initialize();
    }

    public function onStart(state as Dictionary?) as Void {
    }

    public function onStop(state as Dictionary?) as Void {
    }

    public function getInitialView() as [Views] or [Views, InputDelegates] {
        var view = new $.LapBlocksView();
        var delegate = new $.LapBlocksDelegate(view);
        return [view, delegate];
    }
}
