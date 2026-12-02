import Toybox.Lang;
import Toybox.WatchUi;

//! Handles touchscreen taps on Edge 840 (touchscreen) to page through completed effort rows.
class LapBlocksDelegate extends WatchUi.InputDelegate {

    private var _view as LapBlocksView;

    public function initialize(view as LapBlocksView) {
        InputDelegate.initialize();
        _view = view;
    }

    public function onTap(clickEvent as WatchUi.ClickEvent) as Boolean {
        var coords = clickEvent.getCoordinates();
        var y = coords[1];
        var h = _view.lastHeight;
        if (h <= 0) {
            return false;
        }

        // Bottom Card starts at y = 139 / 322; split upper/lower tap at y = 235 / 322
        var bottomTop = (h * 139) / 322;
        if (y >= bottomTop) {
            var midY = (h * 235) / 322;
            var delta = (y < midY) ? -2 : 2;
            _view.scrollHistory(delta);
            WatchUi.requestUpdate();
            return true;
        }
        return false;
    }
}
