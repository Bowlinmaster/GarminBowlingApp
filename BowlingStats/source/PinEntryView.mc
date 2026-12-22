import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

class PinEntryView extends WatchUi.View {
    private const SHORTCUT = 0;
    private const DONE = 11;
    private const PIN_RADIUS = 13;
    // Pin numbers run from the head pin to the back row.
    private const PIN_X = [0, -17, 17, -34, 0, 34, -51, -17, 17, 51];
    private const PIN_Y = [107, 78, 78, 49, 49, 49, 20, 20, 20, 20];
    private var _game as BowlingGame;
    private var _onComplete as Method;
    private var _onDiscard as Method;
    private var _available as Number = 0;
    private var _standing as Number = 0;
    private var _initial as Number = 0;
    private var _focus as Number = 0;
    private var _initialFocus as Number = 0;
    private var _center as Number = 140;
    private var _height as Number = 280;

    private function compactSize(value as Number) as Number {
        return value * (_height < 280 ? _height : 280) / 280;
    }

    private function screenY(y as Number) as Number {
        return y * _height / 280;
    }
    private var _saveFailed as Boolean = false;
    private var _draftFailed as Boolean = false;
    private var _discardRequested as Boolean = false;

    function initialize(game as BowlingGame, onComplete as Method, onDiscard as Method) {
        WatchUi.View.initialize();
        _game = game;
        _onComplete = onComplete;
        _onDiscard = onDiscard;
        resetShot();
    }

    private function resetShot() as Void {
        if (_game.isGameComplete()) {
            _focus = DONE;
            return;
        }
        _available = _game.getAvailablePinMask();
        _standing = _game.isFreshRack() ? 0 : _available;
        _initial = _standing;
        _focus = SHORTCUT;
        _initialFocus = SHORTCUT;
    }

    function onShow() as Void {
        if (_discardRequested) {
            _onDiscard.invoke();
            return;
        }
        WatchUi.requestUpdate();
    }

    function requestDiscard() as Void {
        _discardRequested = true;
    }

    function discard() as Void {
        var message = _saveFailed
            ? bowlingString(Rez.Strings.DiscardUnsavedGameConfirmation)
            : bowlingString(Rez.Strings.DiscardCurrentGameConfirmation);
        WatchUi.pushView(new WatchUi.Confirmation(message),
            new BowlingDiscardGameConfirmationDelegate(self), WatchUi.SLIDE_IMMEDIATE);
    }

    function moveFocus(down as Boolean) as Void {
        if (_game.isGameComplete()) {
            return;
        }
        // The navigation ring is shortcut, pins 10 through 1, then Done.
        var position = _focus == SHORTCUT || _focus == DONE ? _focus : 11 - _focus;
        do {
            position = (position + (down ? 1 : 11)) % 12;
            _focus = position == SHORTCUT || position == DONE ? position : 11 - position;
        } while (_focus != SHORTCUT && _focus != DONE && !isAvailable(_focus));
        WatchUi.requestUpdate();
    }

    private function isAvailable(pin as Number) as Boolean {
        return (_available & (1 << (pin - 1))) != 0;
    }

    function activate() as Void {
        if (_game.isGameComplete()) {
            _saveFailed = _onComplete.invoke() == false;
        } else if (_focus == SHORTCUT || _focus == DONE) {
            if (_game.recordStandingPins(_focus == SHORTCUT ? 0 : _standing)) {
                _draftFailed = !BowlingActiveGameStore.saveGame(_game);
                if (_draftFailed) {
                    _game.undoLastThrow();
                } else {
                    resetShot();
                }
            }
        } else {
            _standing ^= 1 << (_focus - 1);
        }
        WatchUi.requestUpdate();
    }

    function back() as Void {
        if (_saveFailed) {
            discard();
            return;
        }

        if (!_game.isGameComplete() && _standing != _initial) {
            _standing = _initial;
            _focus = _initialFocus;
        } else {
            var down = _game.getRecordedPinMaskAt(_game.getRecordedRollCount() - 1);
            if (down == null || !_game.undoLastThrow()) {
                _onDiscard.invoke();
                return;
            }

            _draftFailed = !(_game.getRecordedRollCount() == 0
                ? BowlingActiveGameStore.clearGame() : BowlingActiveGameStore.saveGame(_game));
            if (_draftFailed) {
                _game.recordStandingPins(_game.getAvailablePinMask() ^ down);
            } else {
                resetShot();
                _standing = _available ^ down;
                _initial = _standing;
                _focus = DONE;
                _initialFocus = DONE;
            }
        }
        WatchUi.requestUpdate();
    }

    function tap(point as Array<Number>) as Void {
        var x = point[0];
        var y = point[1];
        if (_game.isGameComplete()) {
            if (x >= _center - 65 && x <= _center + 65 && (y - BowlingScorecard.finishActionY(_height)).abs() <= compactSize(15)) {
                activate();
            } else if (_saveFailed && x >= _center - 65 && x <= _center + 65 && (y - BowlingScorecard.discardActionY(_height)).abs() <= compactSize(15)) {
                discard();
            }
            return;
        }
        for (var pin = 1; pin <= 10; pin++) {
            var dx = x - (_center + compactSize(PIN_X[pin - 1]));
            var dy = y - screenY(70 + PIN_Y[pin - 1]);
            if (isAvailable(pin) && dx * dx + dy * dy <= compactSize(PIN_RADIUS) * compactSize(PIN_RADIUS)) {
                _focus = pin;
                activate();
                return;
            }
        }
        if ((y - screenY(223)).abs() <= compactSize(15)) {
            var offset = x - _center;
            if ((offset >= -compactSize(83) && offset <= -compactSize(5)) || (offset >= compactSize(5) && offset <= compactSize(83))) {
                _focus = offset < 0 ? SHORTCUT : DONE;
                activate();
            }
        }
    }

    function onUpdate(dc as Dc) as Void {
        _center = dc.getWidth() / 2;
        _height = dc.getHeight();
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        if (_game.isGameComplete()) {
            BowlingScorecard.drawFinish(dc, _game, _saveFailed);
            drawAction(dc, _center, BowlingScorecard.finishActionY(dc.getHeight()), 130,
                bowlingString(_saveFailed ? Rez.Strings.PinRetry : Rez.Strings.PinFinish), true);
            if (_saveFailed) {
                drawAction(dc, _center, BowlingScorecard.discardActionY(dc.getHeight()), 130, bowlingString(Rez.Strings.PinDiscard), false);
            }
        } else {
            drawText(dc, _center, screenY(38), Lang.format(bowlingString(Rez.Strings.PinFrameBall),
                [_game.getCurrentFrameNumber(), _game.getCurrentBallNumber()]));
            drawText(dc, _center, screenY(63), bowlingString(Rez.Strings.PinStanding));
            for (var pin = 1; pin <= 10; pin++) {
                drawPin(dc, pin);
            }
            var pinsDown = BowlingGame.countPins(_available ^ _standing);
            var score = _game.getPotentialScoreForCurrentThrow(pinsDown);
            drawText(dc, _center, screenY(198), Lang.format(bowlingString(Rez.Strings.PinPreview),
                [pinsDown, score == null ? "-" : score]));
            drawAction(dc, _center - compactSize(44), screenY(223), compactSize(78),
                bowlingString(_game.isFreshRack() ? Rez.Strings.PinStrike : Rez.Strings.PinSpare),
                _focus == SHORTCUT);
            drawAction(dc, _center + compactSize(44), screenY(223), compactSize(78), bowlingString(Rez.Strings.PinDone), _focus == DONE);
        }

        if (_draftFailed && !_game.isGameComplete()) {
            drawText(dc, _center, screenY(254), bowlingString(Rez.Strings.SaveFailed));
        }
    }

    private function drawPin(dc as Dc, pin as Number) as Void {
        var x = _center + compactSize(PIN_X[pin - 1]);
        var y = screenY(70 + PIN_Y[pin - 1]);
        var standing = (_standing & (1 << (pin - 1))) != 0;
        dc.setColor(isAvailable(pin) ? Graphics.COLOR_WHITE : Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        if (standing) {
            dc.fillCircle(x, y, compactSize(10));
        } else {
            dc.drawCircle(x, y, compactSize(10));
        }
        if (_focus == pin) {
            dc.drawCircle(x, y, compactSize(PIN_RADIUS));
        }
        dc.setColor(standing ? Graphics.COLOR_BLACK : (isAvailable(pin) ? Graphics.COLOR_WHITE : Graphics.COLOR_DK_GRAY),
            Graphics.COLOR_TRANSPARENT);
        if (dc.getFontHeight(Graphics.FONT_XTINY) > 20) {
            BowlingScorecard.drawScorecardText(dc, x - 9, y - 8, 18, 16, pin.toString());
        } else {
            dc.drawText(x, y, Graphics.FONT_XTINY, pin.toString(), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    private function drawAction(dc as Dc, x as Number, y as Number, width as Number, label as String, focused as Boolean) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        var halfHeight = compactSize(15);
        if (focused) {
            dc.fillRectangle(x - width / 2, y - halfHeight, width, halfHeight * 2);
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        } else {
            dc.drawRectangle(x - width / 2, y - halfHeight, width, halfHeight * 2);
        }
        dc.drawText(x, y, Graphics.FONT_XTINY, label, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function drawText(dc as Dc, x as Number, y as Number, label as String) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, Graphics.FONT_XTINY, label, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}

class PinEntryDelegate extends WatchUi.BehaviorDelegate {
    private var _view as PinEntryView;

    function initialize(view as PinEntryView) {
        WatchUi.BehaviorDelegate.initialize();
        _view = view;
    }

    function onKey(event as KeyEvent) as Boolean {
        var key = event.getKey();
        if (key == WatchUi.KEY_DOWN || key == WatchUi.KEY_UP) {
            _view.moveFocus(key == WatchUi.KEY_DOWN);
            return true;
        }
        if (key == WatchUi.KEY_START || key == WatchUi.KEY_ENTER) {
            _view.activate();
            return true;
        }
        return false;
    }

    function onSelect() as Boolean {
        // Garmin maps both taps and Start to Select. Let the raw handlers
        // distinguish them so a tap is interpreted using its coordinates.
        return false;
    }

    function onTap(event as ClickEvent) as Boolean {
        _view.tap(event.getCoordinates());
        return true;
    }

    function onBack() as Boolean {
        _view.back();
        return true;
    }

    function onMenu() as Boolean {
        _view.discard();
        return true;
    }
}
