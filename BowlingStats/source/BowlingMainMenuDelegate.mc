import Toybox.WatchUi;
import Toybox.Lang;
import Toybox.Time;

class BowlingMainMenuDelegate extends WatchUi.Menu2InputDelegate {
    var _activeGame;
    var _draft;
    var _menu;
    var _hasResumeItem;

    public function initialize(menu, draft) {
        WatchUi.Menu2InputDelegate.initialize();
        _activeGame = null;
        _draft = draft;
        _menu = menu;
        _hasResumeItem = draft != null;
    }

    public function onSelect(item as MenuItem) as Void {
        var id = item.getId() as String;

        if(id.equals("resumegame")) {
            resumeGame();
        } else if(id.equals("newgame")) {
            if (_hasResumeItem) {
                var confirmation = new WatchUi.Confirmation(bowlingString(Rez.Strings.ReplaceCurrentGameConfirmation));
                WatchUi.pushView(confirmation, new BowlingReplaceGameConfirmationDelegate(self), WatchUi.SLIDE_IMMEDIATE);
            } else {
                startNewGame();
            }
        } else if (id.equals("viewgames")) {
            var historyView = new BowlingHistoryMenuView();
            WatchUi.pushView(historyView, new BowlingHistoryMenuDelegate(historyView), WatchUi.SLIDE_IMMEDIATE);
        } else if (id.equals("settings")) {
            var settingsMenu = $.getApp().buildSettingsMenu();
            WatchUi.pushView(settingsMenu, new $.BowlingSettingsMenuDelegate(), WatchUi.SLIDE_IMMEDIATE);
        }
    }

    public function onBack() as Void {
        System.exit();
    }

    public function onGameComplete() {
        if (_activeGame == null) {
            return false;
        }

        var draft = BowlingActiveGameStore.loadGame();
        var savedAt = draft == null
            ? Time.now().value()
            : draft[BOWLING_ACTIVE_GAME_UPDATED_AT] as Number;
        if (!BowlingSavedGameStore.isNewestGame(_activeGame, savedAt) &&
            !BowlingSavedGameStore.saveGameAt(_activeGame, savedAt)) {
            return false;
        }
        if (!BowlingActiveGameStore.clearGame()) {
            return false;
        }

        _activeGame = null;
        removeResumeItem();
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        return true;
    }

    public function onDiscardUnsavedGame() as Void {
        BowlingActiveGameStore.clearGame();
        _activeGame = null;
        removeResumeItem();
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
    }

    public function replaceDraftWithNewGame() as Void {
        if (!BowlingActiveGameStore.clearGame()) {
            return;
        }

        removeResumeItem();
        startNewGame();
    }

    private function resumeGame() as Void {
        if (_draft == null) {
            _draft = BowlingActiveGameStore.loadGame();
        }
        if (_draft == null) {
            removeResumeItem();
            return;
        }

        var draft = _draft as Lang.Dictionary;
        launchGame(draft[BOWLING_ACTIVE_GAME_MODEL] as BowlingGame);
    }

    private function startNewGame() as Void {
        var game = new BowlingGame();
        game.pinEntry = $.getApp().usePinEntryMode;
        launchGame(game);
    }

    private function launchGame(game as BowlingGame) as Void {
        _activeGame = game;
        if (game.pinEntry) {
            var pinView = new PinEntryView(game, method(:onGameComplete), method(:onDiscardUnsavedGame));
            WatchUi.pushView(pinView, new PinEntryDelegate(pinView), WatchUi.SLIDE_IMMEDIATE);
            return;
        }

        var view = new SimpleEntryView(game, method(:onGameComplete), method(:onDiscardUnsavedGame));
        var delegate = new SimpleEntryDelegate(game, method(:onGameComplete));
        delegate.setView(view);
        WatchUi.pushView(view, delegate, WatchUi.SLIDE_IMMEDIATE);
    }

    private function removeResumeItem() as Void {
        _draft = null;
        if (_hasResumeItem) {
            _menu.deleteItem(0);
            _hasResumeItem = false;
        }
    }
}
