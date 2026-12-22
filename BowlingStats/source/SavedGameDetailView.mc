import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

class SavedGameDetailView extends WatchUi.View {
    var _gameCount as Number;
    var _selectedIndex as Number;
    var _selectedGame as Lang.Dictionary or Null;
    var _page as Number;
    private var _pinFrame as Number = -1;
    private var _gridLeft as Number = 0;
    private var _rowStride as Number = 60;
    private var _rowGap as Number = 4;
    private var _gridTop as Number = 0;
    private var _cellWidth as Number = 0;

    function initialize(selectedIndex) {
        WatchUi.View.initialize();
        _gameCount = BowlingSavedGameStore.getSavedGameCount();
        _selectedIndex = selectedIndex;
        _page = 0;
        loadSelectedGame();
    }

    function onShow() as Void {
        WatchUi.requestUpdate();
    }

    function nextPage() as Void {
        _page = (_page + 1) % 5;
        WatchUi.requestUpdate();
    }

    function previousPage() as Void {
        _page = (_page + 4) % 5;
        WatchUi.requestUpdate();
    }

    function browsePins(frameIndex as Number) as Boolean {
        if (_page != 0 || _selectedGame == null || !BowlingEntryLayoutProfiles.supportsPinEntry()) {
            return false;
        }
        var game = _selectedGame[BOWLING_SAVED_GAME_MODEL] as BowlingGame;
        if (!game.pinEntry) {
            return false;
        }
        _pinFrame = frameIndex;
        WatchUi.requestUpdate();
        return true;
    }

    function movePinFrame(delta as Number) as Boolean {
        return _pinFrame >= 0 && browsePins((_pinFrame + delta + 10) % 10);
    }

    function exitPinBrowse() as Boolean {
        return _pinFrame >= 0 && browsePins(-1);
    }

    function tapFrame(point as Array<Number>) as Boolean {
        var x = point[0] - _gridLeft;
        var y = point[1] - _gridTop;
        var stride = _rowStride;
        if (_cellWidth == 0 || x < 0 || x >= _cellWidth * 5 || y < 0 || y >= stride * 2 ||
            y % stride >= stride - _rowGap) {
            return false;
        }
        return browsePins((y / stride) * 5 + x / _cellWidth);
    }

    function onUpdate(dc) {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        var width = dc.getWidth();
        var height = dc.getHeight();
        var centerX = width / 2;

        if (_selectedGame == null) {
            drawEmptyState(dc, centerX, height / 2);
            return;
        }

        var savedGame = _selectedGame as Lang.Dictionary;
        var game = savedGame[BOWLING_SAVED_GAME_MODEL] as BowlingGame;

        if (_page > 0) {
            BowlingStatisticsRenderer.draw(
                dc,
                BowlingStatistics.forGame(game),
                false,
                false,
                _page - 1,
                _page + 1,
                5,
                bowlingString(Rez.Strings.GameStatistics)
            );
            return;
        }

        var scorecardTop = drawHeader(dc, savedGame, centerX, width, height);
        var rowHeight = _pinFrame >= 0 ? height * 36 / 280 : (width <= 280 ? height / 5 : height * 18 / 100);
        _rowGap = width <= 280 ? 4 : 6;
        _rowStride = rowHeight + _rowGap;
        _gridTop = scorecardTop;
        _cellWidth = BowlingScorecard.draw(dc, game, width, height, scorecardTop, rowHeight, _pinFrame);
        _gridLeft = (width - _cellWidth * 5) / 2;
        if (_pinFrame >= 0) {
            drawPinRacks(dc, game.getFrame(_pinFrame), centerX, scorecardTop + _rowStride * 2);
        } else if (game.pinEntry && BowlingEntryLayoutProfiles.supportsPinEntry()) {
            drawCenteredText(dc, centerX, height - 38, Graphics.FONT_XTINY, bowlingString(Rez.Strings.ViewPins));
        } else {
            drawPosition(dc, centerX, height);
        }
    }

    private function drawEmptyState(dc, centerX, centerY) {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        drawCenteredText(dc, centerX, centerY - 12, Graphics.FONT_SMALL, bowlingString(Rez.Strings.NoSavedGames));

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        drawCenteredText(dc, centerX, centerY + 14, Graphics.FONT_XTINY, bowlingString(Rez.Strings.FinishGameFirst));
    }

    private function drawHeader(dc, savedGame as Lang.Dictionary, centerX, width, height) {
        var dateText = getSavedAtText(savedGame);
        var safeInset = BowlingScreenGeometry.getSafeInset(width, height);
        var dateY = BowlingScreenGeometry.fitTopCenteredTextY(
            dc,
            width,
            height,
            Graphics.FONT_XTINY,
            dateText,
            height < 260 ? 18 : 24,
            safeInset
        );

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        drawCenteredText(dc, centerX, dateY, Graphics.FONT_XTINY, dateText);

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        var score = savedGame[BOWLING_SAVED_GAME_SCORE];
        var scoreText = Lang.format(bowlingString(Rez.Strings.ScoreFormat), [score]);
        var scoreY = dateY + (dc.getFontHeight(Graphics.FONT_XTINY) / 2) +
            (dc.getFontHeight(Graphics.FONT_MEDIUM) / 2) + 2;
        drawCenteredText(dc, centerX, scoreY, Graphics.FONT_MEDIUM, scoreText);

        return scoreY + (dc.getFontHeight(Graphics.FONT_MEDIUM) / 2) + 8;
    }

    private function drawPinRacks(dc, frame as BowlingFrame, centerX as Number, top as Number) as Void {
        var rackOffset = dc.getWidth() < 240 ? 39 : 48;
        var first = frame.rolls[0].pinMask as Number;
        var count = frame.getRollCount();
        var second = count > 1 ? frame.rolls[1].pinMask as Number : 0;
        var third = count > 2 ? frame.rolls[2].pinMask as Number : 0;
        if (count < 3) {
            drawRack(dc, centerX, top, first, second, count == 1 ? "1" : "1-2");
        } else if (first == BOWLING_FULL_RACK && second == BOWLING_FULL_RACK && third == BOWLING_FULL_RACK) {
            drawRack(dc, centerX, top, first, 0, "1-3");
        } else if (first == BOWLING_FULL_RACK && second != BOWLING_FULL_RACK) {
            drawRack(dc, centerX - rackOffset, top, first, 0, "1");
            drawRack(dc, centerX + rackOffset, top, second, third, "2-3");
        } else {
            drawRack(dc, centerX - rackOffset, top, first, first == BOWLING_FULL_RACK ? 0 : second, "1-2");
            drawRack(dc, centerX + rackOffset, top, third, 0, "3");
        }
    }

    private const PIN_X = [0, -11, 11, -22, 0, 22, -33, -11, 11, 33];
    private const PIN_Y = [39, 26, 26, 13, 13, 13, 0, 0, 0, 0];

    private function drawRack(dc, x as Number, top as Number, first as Number, second as Number, balls as String) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        drawCenteredText(dc, x, top + 9, Graphics.FONT_XTINY,
            Lang.format(bowlingString(Rez.Strings.PinRackBalls), [balls]));
        for (var pin = 0; pin < 10; pin++) {
            var bit = 1 << pin;
            var px = x + PIN_X[pin] * (dc.getWidth() < 240 ? 240 : 280) / 280;
            var py = top + 29 + PIN_Y[pin] * (dc.getHeight() < 260 ? dc.getHeight() : 280) / 280;
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            if ((first & bit) != 0) {
                dc.drawCircle(px, py, 5);
            } else {
                dc.fillCircle(px, py, 5);
                if ((second & bit) != 0) {
                    dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
                    dc.fillCircle(px, py, 3);
                }
            }
        }
    }

    private function drawPosition(dc, centerX, height) {
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        var positionText = "1/5";
        var preferredY = height - (height < 260 ? 20 : 28);
        var y = BowlingScreenGeometry.fitBottomCenteredTextY(
            dc,
            dc.getWidth(),
            height,
            Graphics.FONT_XTINY,
            positionText,
            preferredY,
            BowlingScreenGeometry.getSafeInset(dc.getWidth(), height)
        );
        drawCenteredText(dc, centerX, y, Graphics.FONT_XTINY, positionText);
    }

    private function loadSelectedGame() {
        _selectedGame = BowlingSavedGameStore.getSavedGame(_selectedIndex);
        _gameCount = BowlingSavedGameStore.getSavedGameCount();

        if (_gameCount == 0) {
            _selectedIndex = 0;
            _selectedGame = null;
        } else if (_selectedIndex >= _gameCount) {
            _selectedIndex = _gameCount - 1;
            _selectedGame = BowlingSavedGameStore.getSavedGame(_selectedIndex);
        }
    }

    private function getSavedAtText(savedGame as Lang.Dictionary) {
        var savedAt = savedGame[BOWLING_SAVED_GAME_SAVED_AT] as Number;
        var info = Gregorian.info(new Time.Moment(savedAt), Time.FORMAT_SHORT);
        var year = info.year % 100;

        return info.month.format("%02d") + "/" +
               info.day.format("%02d") + "/" +
               year.format("%02d") + " " +
               info.hour.format("%02d") + ":" +
               info.min.format("%02d");
    }

    private function drawCenteredText(dc, x, y, font, text) {
        dc.drawText(x, y, font, text, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
