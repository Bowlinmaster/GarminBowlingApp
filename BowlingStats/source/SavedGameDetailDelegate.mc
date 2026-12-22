import Toybox.WatchUi;

class SavedGameDetailDelegate extends WatchUi.BehaviorDelegate {
    private var _view;

    function initialize(view) {
        WatchUi.BehaviorDelegate.initialize();
        _view = view;
    }

    function onNextPage() {
        if (!_view.movePinFrame(1)) { _view.nextPage(); }
        return true;
    }

    function onPreviousPage() {
        if (!_view.movePinFrame(-1)) { _view.previousPage(); }
        return true;
    }

    function onKey(event) {
        var key = event.getKey();
        if (key == WatchUi.KEY_UP) {
            if (!_view.movePinFrame(-1)) { _view.previousPage(); }
            return true;
        }
        if (key == WatchUi.KEY_DOWN) {
            if (!_view.movePinFrame(1)) { _view.nextPage(); }
            return true;
        }

        if (key == WatchUi.KEY_START || key == WatchUi.KEY_ENTER) {
            select();
            return true;
        }
        return false;
    }

    function onSelect() {
        // Physical Select and coordinate taps are handled separately.
        return false;
    }

    function onTap(event) {
        if (!_view.tapFrame(event.getCoordinates())) {
            select();
        }
        return true;
    }

    private function select() {
        if (!_view.movePinFrame(1) && !_view.browsePins(0)) {
            _view.nextPage();
        }
    }

    function onBack() {
        if (!_view.exitPinBrowse()) {
            WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        }
        return true;
    }
}
