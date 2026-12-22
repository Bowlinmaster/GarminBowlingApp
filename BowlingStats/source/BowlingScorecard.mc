import Toybox.Graphics;
import Toybox.Lang;

class BowlingScorecard {
    static function draw(dc, game, width, height, top, rowHeight, selectedFrame) as Number {
        // Built-in font sizes vary sharply between MIP and AMOLED devices. Keep the
        // miniature scorecard proportional to the screen instead of the system font.
        var rowGap = width <= 280 ? 4 : 6;
        var gridBottom = top + (rowHeight * 2) + rowGap;
        var safeInset = BowlingScreenGeometry.getSafeInset(width, height);
        var totalWidth = BowlingScreenGeometry.getSafeWidthForBand(width, height, top, gridBottom, safeInset);
        var maximumWidth;
        if (width != height) {
            maximumWidth = width - 20;
        } else if (width <= 240) {
            maximumWidth = width * 72 / 100;
        } else if (width <= 280) {
            maximumWidth = width * 74 / 100;
        } else {
            maximumWidth = width * 76 / 100;
        }
        if (totalWidth <= 0 || totalWidth > maximumWidth) {
            totalWidth = maximumWidth;
        }

        var cellWidth = totalWidth / 5;
        var left = (width - (cellWidth * 5)) / 2;

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        for (var frameIndex = 0; frameIndex < 10; frameIndex++) {
            var column = frameIndex % 5;
            var row = frameIndex / 5;
            var x = left + (column * cellWidth);
            var y = top + (row * (rowHeight + rowGap));
            drawMiniFrame(dc, game, frameIndex, x, y, cellWidth, rowHeight, selectedFrame);
        }
        return cellWidth;
    }

    static function drawFinish(dc as Dc, game as BowlingGame, failed as Boolean) as Void {
        var width = dc.getWidth();
        var height = dc.getHeight();
        var align = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(width / 2, height * 18 / 100, Graphics.FONT_SMALL,
            Lang.format(bowlingString(Rez.Strings.ScoreFormat), [game.getScore()]), align);
        draw(dc, game, width, height, height * 28 / 100, height * 14 / 100, -1);
        if (failed) {
            dc.setColor(Graphics.COLOR_RED, Graphics.COLOR_TRANSPARENT);
            dc.drawText(width / 2, height * 65 / 100, Graphics.FONT_XTINY,
                bowlingString(Rez.Strings.SaveFailed), align);
        }
    }

    static function finishActionY(height as Number) as Number {
        return height * 76 / 100;
    }

    static function discardActionY(height as Number) as Number {
        return height * 86 / 100;
    }

    private static function drawMiniFrame(dc, game, frameIndex, x, y, width, height, selectedFrame) {
        var headerHeight = height / 3;
        var rollHeight = height / 3;
        var scoreTop = y + headerHeight + rollHeight;
        var right = x + width - 1;

        if (frameIndex == selectedFrame) {
            dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x, y, width, height);
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawRectangle(x + 1, y + 1, width - 2, height - 2);
        }
        dc.drawRectangle(x, y, width, height);
        dc.drawLine(x, y + headerHeight, right, y + headerHeight);
        dc.drawLine(x, scoreTop, right, scoreTop);

        drawScorecardText(dc, x, y, width, headerHeight, (frameIndex + 1).toString());

        var frame = game.getFrame(frameIndex);
        drawScorecardText(dc, x, y + headerHeight, width, rollHeight, getFrameRollText(frame, frameIndex));

        var score = game.getCumulativeScoreThrough(frameIndex);
        var scoreText = score == null ? "" : score.toString();
        drawScorecardText(dc, x, scoreTop, width, height - headerHeight - rollHeight, scoreText);
    }

    private static function drawScorecardText(dc, x, y, width, height, text) {
        if (text.equals("")) {
            return;
        }

        var characterCount = text.length();
        var gap = 1;
        var glyphHeight = height - 4;
        var glyphWidth = glyphHeight * 3 / 5;
        var availableWidth = width - 4;
        var textWidth = (glyphWidth * characterCount) + (gap * (characterCount - 1));

        if (textWidth > availableWidth) {
            glyphWidth = (availableWidth - (gap * (characterCount - 1))) / characterCount;
            glyphHeight = glyphWidth * 5 / 3;
            textWidth = (glyphWidth * characterCount) + (gap * (characterCount - 1));
        }

        if (glyphWidth < 3) {
            glyphWidth = 3;
        }
        if (glyphHeight < 5) {
            glyphHeight = 5;
        }

        var characterX = x + ((width - textWidth) / 2);
        var characterY = y + ((height - glyphHeight) / 2);
        dc.setPenWidth(1);
        for (var i = 0; i < characterCount; i++) {
            drawScorecardCharacter(dc, characterX, characterY, glyphWidth, glyphHeight, text.substring(i, i + 1));
            characterX += glyphWidth + gap;
        }
        dc.setPenWidth(1);
    }

    private static function drawScorecardCharacter(dc, x, y, width, height, character) {
        var right = x + width - 1;
        var middle = y + (height / 2);
        var bottom = y + height - 1;

        if (character.equals("X")) {
            dc.drawLine(x, y, right, bottom);
            dc.drawLine(right, y, x, bottom);
            return;
        }
        if (character.equals("/")) {
            dc.drawLine(right, y, x, bottom);
            return;
        }
        if (character.equals("-")) {
            dc.drawLine(x, middle, right, middle);
            return;
        }

        var mask = getDigitSegments(character.toNumber());
        if ((mask & 1) != 0) { dc.drawLine(x, y, right, y); }
        if ((mask & 2) != 0) { dc.drawLine(right, y, right, middle); }
        if ((mask & 4) != 0) { dc.drawLine(right, middle, right, bottom); }
        if ((mask & 8) != 0) { dc.drawLine(x, bottom, right, bottom); }
        if ((mask & 16) != 0) { dc.drawLine(x, middle, x, bottom); }
        if ((mask & 32) != 0) { dc.drawLine(x, y, x, middle); }
        if ((mask & 64) != 0) { dc.drawLine(x, middle, right, middle); }
    }

    private static function getDigitSegments(digit) {
        switch (digit) {
            case 0: return 63;
            case 1: return 6;
            case 2: return 91;
            case 3: return 79;
            case 4: return 102;
            case 5: return 109;
            case 6: return 125;
            case 7: return 7;
            case 8: return 127;
            case 9: return 111;
        }

        return 0;
    }

    private static function getFrameRollText(frame, frameIndex) {
        if (frameIndex < 9 && frame.isStrike()) {
            return "X";
        }

        var labels = [] as Array<String>;
        var maxRolls = frameIndex == 9 ? 3 : 2;
        for (var rollIndex = 0; rollIndex < maxRolls; rollIndex++) {
            var label = getRollLabel(frame, rollIndex);
            if (!label.equals("")) {
                labels.add(label);
            }
        }

        return joinLabels(labels);
    }

    private static function joinLabels(labels as Array<String>) as String {
        var text = "";
        for (var i = 0; i < labels.size(); i++) {
            text += labels[i];
        }

        return text;
    }

    private static function getRollLabel(frame, rollIndex) {
        var pins = frame.getPinsAt(rollIndex);
        if (pins == null) {
            return "";
        }

        if (pins == 0) {
            return "-";
        }

        if (rollIndex == 1) {
            var first = frame.getPinsAt(0);
            if (first != null && first < 10 && (first + pins) == 10) {
                return "/";
            }
        }

        if (rollIndex == 2) {
            var firstRoll = frame.getPinsAt(0);
            var secondRoll = frame.getPinsAt(1);
            if (firstRoll == 10 && secondRoll != null && secondRoll < 10 && (secondRoll + pins) == 10) {
                return "/";
            }
        }

        if (pins == 10) {
            return "X";
        }

        return pins.toString();
    }

}
