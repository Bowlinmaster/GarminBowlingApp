import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

const BOWLING_WHATS_NEW_STORAGE_KEY = "whatsNew.lastShown";
// Increment when a new startup announcement is published.
const BOWLING_WHATS_NEW_NOTICE_ID = 1;

class BowlingStatsApp extends Application.AppBase {
    const ENTRY_MODE_STORAGE_KEY = "entryMode";
    const ENTRY_MODE_SIMPLE = "simple";
    const ENTRY_MODE_PIN = "pin";

    var usePinEntryMode = false;

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
        loadSettings();
    }

    function onStop(state as Dictionary?) as Void {
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var draft = BowlingActiveGameStore.loadGame();
        if (draft != null) {
            var draftGame = draft[BOWLING_ACTIVE_GAME_MODEL] as BowlingGame;
            var draftUpdatedAt = draft[BOWLING_ACTIVE_GAME_UPDATED_AT] as Number;
            if (draftGame.isGameComplete() &&
                BowlingSavedGameStore.isNewestGame(draftGame, draftUpdatedAt) &&
                BowlingActiveGameStore.clearGame()) {
                draft = null;
            }
        }

        var menu = buildMainMenu(draft != null);
        var delegate = new $.BowlingMainMenuDelegate(menu, draft);
        if (shouldShowWhatsNew()) {
            return [new BowlingWhatsNewView(BOWLING_WHATS_NEW_NOTICE_ID), new BowlingWhatsNewDelegate(menu, delegate)];
        }
        return [menu, delegate];
    }

    private function shouldShowWhatsNew() as Boolean {
        if (!BowlingEntryLayoutProfiles.supportsPinEntry()) {
            return false;
        }
        try {
            var lastShown = Application.Storage.getValue(BOWLING_WHATS_NEW_STORAGE_KEY);
            return !(lastShown instanceof Number) || lastShown < BOWLING_WHATS_NEW_NOTICE_ID;
        } catch (ex) {
            return false;
        }
    }

    function buildMainMenu(hasDraft as Boolean) as WatchUi.Menu2 {
        var menu = new WatchUi.Menu2({ :title => bowlingString(Rez.Strings.MainMenuTitle) });
        if (hasDraft) {
            menu.addItem(new WatchUi.MenuItem(bowlingString(Rez.Strings.ResumeGame), null, "resumegame", null));
        }
        menu.addItem(new WatchUi.MenuItem(bowlingString(Rez.Strings.StartNewGame), null, "newgame", null));
        menu.addItem(new WatchUi.MenuItem(bowlingString(Rez.Strings.ViewGames), null, "viewgames", null));
        menu.addItem(new WatchUi.MenuItem(bowlingString(Rez.Strings.Settings), null, "settings", null));

        return menu;
    }

    function buildSettingsMenu() as WatchUi.Menu2 {
        var menu = new WatchUi.Menu2({ :title => bowlingString(Rez.Strings.Settings) });
        if (BowlingEntryLayoutProfiles.supportsPinEntry()) {
            var entryModeLabel = Lang.format(bowlingString(Rez.Strings.EntryModeFormat), [getEntryModeLabel()]);
            menu.addItem(new WatchUi.MenuItem(entryModeLabel, null, "togglemode", null));
        }
        if (BowlingEntryLayoutProfiles.supportsPinEntry()) {
            menu.addItem(new WatchUi.MenuItem(bowlingString(Rez.Strings.WhatsNewTitle), null, "whatsnew", null));
        }
        menu.addItem(new WatchUi.MenuItem(bowlingString(Rez.Strings.ClearSavedGames), null, "cleargames", null));

        return menu;
    }

    function getEntryModeLabel() {
        return usePinEntryMode ? bowlingString(Rez.Strings.EntryModePin) : bowlingString(Rez.Strings.EntryModeSimple);
    }

    function toggleEntryMode() {
        setUsePinEntryMode(!usePinEntryMode);
    }

    function setUsePinEntryMode(value) {
        usePinEntryMode = BowlingEntryLayoutProfiles.supportsPinEntry() && value;
        Application.Storage.setValue(ENTRY_MODE_STORAGE_KEY, usePinEntryMode ? ENTRY_MODE_PIN : ENTRY_MODE_SIMPLE);
    }

    private function loadSettings() {
        var entryMode = Application.Storage.getValue(ENTRY_MODE_STORAGE_KEY);
        usePinEntryMode = BowlingEntryLayoutProfiles.supportsPinEntry() &&
            entryMode instanceof String && entryMode.equals(ENTRY_MODE_PIN);
    }

}

function getApp() as BowlingStatsApp {
    return Application.getApp() as BowlingStatsApp;
}
