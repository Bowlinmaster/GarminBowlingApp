import Toybox.Lang;

const BOWLING_FULL_RACK = 0x3ff;

class BowlingThrow {
    var pins as Number;
    // Optional identity of the knocked-down pins.
    var pinMask as Number or Null;

    function initialize(pinCount as Number, knockedDownPinMask as Number or Null) {
        pins = pinCount;
        pinMask = knockedDownPinMask;
    }

    function toStorage() {
        return {
            "pins" => pins,
            "pinMask" => pinMask
        };
    }
}

class BowlingFrame {
    var rolls as Array<BowlingThrow>;
    var frameIndex as Number;

    function initialize(index as Number) {
        frameIndex = index;
        rolls = [] as Array<BowlingThrow>;
    }

    function addThrow(ball as BowlingThrow) {
        rolls.add(ball);
    }

    function removeLastThrow() {
        if (rolls.size() == 0) {
            return null;
        }

        var removed = rolls[rolls.size() - 1];
        rolls = rolls.slice(0, -1);
        return removed;
    }

    function getRollCount() {
        return rolls.size();
    }

    function getPinsAt(index as Number) as Number or Null {
        if (index < 0 || index >= rolls.size()) {
            return null;
        }

        return rolls[index].pins;
    }

    function totalPins() {
        var total = 0;
        for (var i = 0; i < rolls.size(); i++) {
            total += rolls[i].pins;
        }

        return total;
    }

    function isTenthFrame() {
        return frameIndex == 9;
    }

    function isStrike() {
        return rolls.size() > 0 && rolls[0].pins == 10;
    }

    function isSpare() {
        return rolls.size() > 1 && rolls[0].pins < 10 && (rolls[0].pins + rolls[1].pins) == 10;
    }

    function isComplete() {
        if (!isTenthFrame()) {
            return isStrike() || rolls.size() >= 2;
        }

        if (rolls.size() < 2) {
            return false;
        }

        var first = rolls[0].pins;
        var second = rolls[1].pins;
        if (first == 10 || (first + second) == 10) {
            return rolls.size() >= 3;
        }

        return true;
    }

    function toStorage() {
        var storedRolls = [];
        for (var i = 0; i < rolls.size(); i++) {
            storedRolls.add(rolls[i].toStorage());
        }

        return storedRolls;
    }
}

class BowlingGame {
    var frames as Array<BowlingFrame>;
    var currentFrame as Number;
    var isComplete as Boolean;
    var pinEntry as Boolean = false;

    function initialize() {
        frames = [] as Array<BowlingFrame>;
        for (var i = 0; i < 10; i++) {
            frames.add(new BowlingFrame(i));
        }

        currentFrame = 0;
        isComplete = false;
    }

    function recordThrow(pinCount as Number) {
        return recordThrowWithPins(pinCount, null);
    }

    function recordThrowWithPins(pinCount as Number, knockedDownPinMask as Number or Null) {
        if (isComplete || !isLegalPinCount(pinCount)) {
            return false;
        }

        frames[currentFrame].addThrow(new BowlingThrow(pinCount, knockedDownPinMask));
        advanceIfNeeded();
        return true;
    }

    function isFreshRack() as Boolean {
        var ball = getCurrentBallNumber();
        if (ball == 1) {
            return true;
        }

        var frame = frames[currentFrame];
        if (ball == 2) {
            return frame.isStrike();
        }

        return ball == 3 && (frame.isSpare() || (frame.isStrike() && frame.getPinsAt(1) == 10));
    }

    function getAvailablePinMask() as Number {
        if (isFreshRack()) {
            return BOWLING_FULL_RACK;
        }

        var available = BOWLING_FULL_RACK;
        var frame = frames[currentFrame];
        var start = frame.isStrike() ? 1 : 0;
        for (var roll = start; roll < frame.rolls.size(); roll++) {
            var mask = frame.rolls[roll].pinMask;
            if (mask != null) {
                available &= ~mask;
            }
        }
        return available;
    }

    static function countPins(mask as Number) as Number {
        var count = 0;
        while (mask > 0) {
            mask &= mask - 1;
            count++;
        }
        return count;
    }

    function recordStandingPins(standing as Number) as Boolean {
        if (isComplete) {
            return false;
        }
        var available = getAvailablePinMask();
        if ((standing & available) != standing) {
            return false;
        }
        var down = available ^ standing;
        return recordThrowWithPins(countPins(down), down);
    }

    function getRecordedPinMaskAt(index as Number) as Number or Null {
        for (var frameIndex = 0; frameIndex < frames.size(); frameIndex++) {
            var rolls = frames[frameIndex].rolls;
            if (index >= 0 && index < rolls.size()) {
                return rolls[index].pinMask;
            }
            index -= rolls.size();
        }
        return null;
    }

    function undoLastThrow() {
        if (currentFrame == 0 && frames[0].getRollCount() == 0) {
            return false;
        }

        if (isComplete) {
            isComplete = false;
        } else if (frames[currentFrame].getRollCount() == 0 && currentFrame > 0) {
            currentFrame -= 1;
        }

        if (frames[currentFrame].removeLastThrow() == null && currentFrame > 0) {
            currentFrame -= 1;
            frames[currentFrame].removeLastThrow();
        }

        return true;
    }

    function getLegalPinCounts() {
        var values = [] as Array<Number>;
        var maxPins = getMaxPinsForCurrentThrow();
        if (maxPins == null) {
            return values;
        }

        for (var i = 0; i <= maxPins; i++) {
            values.add(i);
        }

        return values;
    }

    function getMaxPinsForCurrentThrow() {
        if (isComplete) {
            return null;
        }

        var frame = frames[currentFrame];
        var rollCount = frame.getRollCount();

        if (currentFrame < 9) {
            if (rollCount == 0) {
                return 10;
            }

            return 10 - frame.getPinsAt(0);
        }

        if (rollCount == 0) {
            return 10;
        }

        var first = frame.getPinsAt(0);
        if (rollCount == 1) {
            if (first == 10) {
                return 10;
            }

            return 10 - first;
        }

        var second = frame.getPinsAt(1);
        if (first == 10) {
            return second == 10 ? 10 : 10 - second;
        }

        if ((first + second) == 10) {
            return 10;
        }

        return null;
    }

    function isLegalPinCount(pinCount) {
        var maxPins = getMaxPinsForCurrentThrow();
        return maxPins != null && pinCount >= 0 && pinCount <= maxPins;
    }

    function getPinsRemaining() {
        var maxPins = getMaxPinsForCurrentThrow();
        return maxPins == null ? 0 : maxPins;
    }

    function getCurrentFrameNumber() {
        return currentFrame + 1;
    }

    function getCurrentBallNumber() {
        if (isComplete) {
            return 0;
        }

        return frames[currentFrame].getRollCount() + 1;
    }

    function getFrame(index as Number) as BowlingFrame {
        return frames[index];
    }

    function getRecordedRollCount() {
        var rollCount = 0;
        for (var frameIndex = 0; frameIndex < frames.size(); frameIndex++) {
            rollCount += frames[frameIndex].getRollCount();
        }

        return rollCount;
    }

    function getRecordedPinsAt(rollIndex as Number) as Number or Null {
        var currentRoll = 0;
        for (var frameIndex = 0; frameIndex < frames.size(); frameIndex++) {
            var frame = frames[frameIndex];
            for (var frameRoll = 0; frameRoll < frame.getRollCount(); frameRoll++) {
                if (currentRoll == rollIndex) {
                    return frame.getPinsAt(frameRoll);
                }

                currentRoll += 1;
            }
        }

        return null;
    }

    function getScore() {
        var score = 0;
        for (var i = 0; i < 10; i++) {
            var frameScore = getFrameScore(i);
            if (frameScore == null) {
                return score;
            }

            score += frameScore;
        }

        return score;
    }

    function getFrameScore(index as Number) as Number or Null {
        var frame = frames[index];
        if (!frame.isComplete()) {
            return null;
        }

        if (index == 9) {
            return frame.totalPins();
        }

        if (frame.isStrike()) {
            var strikeBonus = getNextRolls(index, 2);
            if (strikeBonus.size() < 2) {
                return null;
            }

            return 10 + strikeBonus[0] + strikeBonus[1];
        }

        if (frame.isSpare()) {
            var spareBonus = getNextRolls(index, 1);
            if (spareBonus.size() < 1) {
                return null;
            }

            return 10 + spareBonus[0];
        }

        return frame.totalPins();
    }

    function getCumulativeScoreThrough(index as Number) as Number or Null {
        var score = 0;
        for (var i = 0; i <= index; i++) {
            var frameScore = getFrameScore(i);
            if (frameScore == null) {
                return null;
            }

            score += frameScore;
        }

        return score;
    }

    function getPotentialScoreForCurrentThrow(pinCount as Number) as Number or Null {
        if (isComplete) {
            return getScore();
        }

        if (!isLegalPinCount(pinCount)) {
            return null;
        }

        return getPotentialScoreThrough(currentFrame, pinCount);
    }

    function isGameComplete() {
        return isComplete;
    }

    function toStorage() {
        var storedFrames = [];
        for (var i = 0; i < frames.size(); i++) {
            storedFrames.add(frames[i].toStorage());
        }

        return {
            "score" => getScore(),
            "frames" => storedFrames
        };
    }

    private function advanceIfNeeded() {
        if (!frames[currentFrame].isComplete()) {
            return;
        }

        if (currentFrame >= 9) {
            isComplete = true;
            return;
        }

        currentFrame += 1;
    }

    private function getNextRolls(frameIndex as Number, count as Number) as Array<Number> {
        var nextRolls = [] as Array<Number>;
        var index = frameIndex + 1;

        while (index < 10 && nextRolls.size() < count) {
            var frame = frames[index];
            for (var roll = 0; roll < frame.getRollCount() && nextRolls.size() < count; roll++) {
                nextRolls.add(frame.getPinsAt(roll));
            }

            index += 1;
        }

        return nextRolls;
    }

    private function getPotentialScoreThrough(index as Number, pendingPinCount as Number) as Number or Null {
        var score = 0;
        for (var i = 0; i <= index; i++) {
            var frameScore = getPotentialFrameScore(i, pendingPinCount);
            if (frameScore == null) {
                return null;
            }

            score += frameScore;
        }

        return score;
    }

    private function getPotentialFrameScore(index as Number, pendingPinCount as Number) as Number or Null {
        var first = getPotentialPinsAt(index, 0, pendingPinCount);
        if (first == null) {
            return null;
        }

        if (index == 9) {
            return getPotentialFrameTotal(index, pendingPinCount);
        }

        if (first == 10) {
            var strikeBonus = getPotentialNextRolls(index, 2, pendingPinCount);
            var strikeScore = 10;
            for (var strikeIndex = 0; strikeIndex < strikeBonus.size(); strikeIndex++) {
                strikeScore += strikeBonus[strikeIndex];
            }

            return strikeScore;
        }

        var second = getPotentialPinsAt(index, 1, pendingPinCount);
        if (second == null) {
            return first;
        }

        if ((first + second) == 10) {
            var spareBonus = getPotentialNextRolls(index, 1, pendingPinCount);
            if (spareBonus.size() == 0) {
                return 10;
            }

            return 10 + spareBonus[0];
        }

        return first + second;
    }

    private function getPotentialFrameTotal(index as Number, pendingPinCount as Number) as Number {
        var total = 0;
        var rollCount = getPotentialRollCount(index);
        for (var roll = 0; roll < rollCount; roll++) {
            var pins = getPotentialPinsAt(index, roll, pendingPinCount);
            if (pins != null) {
                total += pins;
            }
        }

        return total;
    }

    private function getPotentialNextRolls(frameIndex as Number, count as Number, pendingPinCount as Number) as Array<Number> {
        var nextRolls = [] as Array<Number>;
        var index = frameIndex + 1;

        while (index < 10 && nextRolls.size() < count) {
            var rollCount = getPotentialRollCount(index);
            for (var roll = 0; roll < rollCount && nextRolls.size() < count; roll++) {
                var pins = getPotentialPinsAt(index, roll, pendingPinCount);
                if (pins != null) {
                    nextRolls.add(pins);
                }
            }

            index += 1;
        }

        return nextRolls;
    }

    private function getPotentialRollCount(index as Number) as Number {
        var rollCount = frames[index].getRollCount();
        if (!isComplete && index == currentFrame) {
            return rollCount + 1;
        }

        return rollCount;
    }

    private function getPotentialPinsAt(index as Number, rollIndex as Number, pendingPinCount as Number) as Number or Null {
        var frame = frames[index];
        var pins = frame.getPinsAt(rollIndex);
        if (pins != null) {
            return pins;
        }

        if (!isComplete && index == currentFrame && rollIndex == frame.getRollCount()) {
            return pendingPinCount;
        }

        return null;
    }
}
