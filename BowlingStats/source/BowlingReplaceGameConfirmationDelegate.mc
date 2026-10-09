import Toybox.WatchUi;

class BowlingReplaceGameConfirmationDelegate extends WatchUi.ConfirmationDelegate {
    private var _mainMenuDelegate;

    function initialize(mainMenuDelegate) {
        WatchUi.ConfirmationDelegate.initialize();
        _mainMenuDelegate = mainMenuDelegate;
    }

    function onResponse(response) {
        if (response == WatchUi.CONFIRM_YES) {
            _mainMenuDelegate.replaceDraftWithNewGame();
        }

        return true;
    }
}
