import Toybox.Application;
import Toybox.Lang;
import Toybox.Time;

const BOWLING_ACTIVE_GAME_STORAGE_KEY = "game.draft.v1";
const BOWLING_ACTIVE_GAME_FORMAT_VERSION = 1;
const BOWLING_ACTIVE_GAME_PIN_VERSION = 2;
const BOWLING_ACTIVE_GAME_RECORD_SIZE = 18;
const BOWLING_ACTIVE_GAME_MAX_ROLLS = 21;
const BOWLING_ACTIVE_GAME_PIN_BYTES = 11;
const BOWLING_ACTIVE_GAME_TIMESTAMP_EPOCH = 1577836800;
const BOWLING_ACTIVE_GAME_MODEL = "g";
const BOWLING_ACTIVE_GAME_UPDATED_AT = "t";

class BowlingActiveGameStore {
    static function saveGame(game as BowlingGame) as Boolean {
        return saveGameAt(game, Time.now().value());
    }

    static function saveGameAt(game as BowlingGame, updatedAt as Number) as Boolean {
        var rollCount = game == null ? 0 : game.getRecordedRollCount();
        if (rollCount < 1 || rollCount > BOWLING_ACTIVE_GAME_MAX_ROLLS ||
            !canEncodeTimestamp(updatedAt)) {
            return false;
        }

        try {
            var record = []b;
            record.add(game.pinEntry ? BOWLING_ACTIVE_GAME_PIN_VERSION : BOWLING_ACTIVE_GAME_FORMAT_VERSION);
            record.add(rollCount);
            writeUInt32(record, updatedAt - BOWLING_ACTIVE_GAME_TIMESTAMP_EPOCH);

            if (game.pinEntry) {
                for (var roll = 0; roll < rollCount; roll++) {
                    var mask = game.getRecordedPinMaskAt(roll);
                    if (mask == null) {
                        return false;
                    }
                    record.add(mask & 0xff);
                    record.add(mask >> 8);
                }
            } else {
                for (var byteIndex = 0; byteIndex < BOWLING_ACTIVE_GAME_PIN_BYTES; byteIndex++) {
                    var firstRollIndex = byteIndex * 2;
                    var firstPins = firstRollIndex < rollCount ? game.getRecordedPinsAt(firstRollIndex) : 0;
                    var secondRollIndex = firstRollIndex + 1;
                    var secondPins = secondRollIndex < rollCount ? game.getRecordedPinsAt(secondRollIndex) : 0;
                    record.add((firstPins & 0x0f) | ((secondPins & 0x0f) << 4));
                }
            }

            record.add(checksum(record));
            Application.Storage.setValue(BOWLING_ACTIVE_GAME_STORAGE_KEY, record);
            return true;
        } catch (ex) {
            return false;
        }
    }

    static function loadGame() as Lang.Dictionary or Null {
        try {
            var stored = Application.Storage.getValue(BOWLING_ACTIVE_GAME_STORAGE_KEY);
            if (stored == null) {
                return null;
            }
            if (stored instanceof Lang.ByteArray) {
                var record = stored as Lang.ByteArray;
                if (record.size() > 0 && record[0] > BOWLING_ACTIVE_GAME_PIN_VERSION) {
                    return null;
                }
                var decoded = decode(record);
                if (decoded != null) {
                    return decoded;
                }
            }
        } catch (ex) {
        }

        clearGame();
        return null;
    }

    static function clearGame() as Boolean {
        try {
            Application.Storage.deleteValue(BOWLING_ACTIVE_GAME_STORAGE_KEY);
            return true;
        } catch (ex) {
            return false;
        }
    }

    private static function decode(record as Lang.ByteArray) as Lang.Dictionary or Null {
        if (record.size() >= 7 && record[0] == BOWLING_ACTIVE_GAME_PIN_VERSION) {
            return decodePinGame(record);
        }
        if (record.size() != BOWLING_ACTIVE_GAME_RECORD_SIZE ||
            record[0] != BOWLING_ACTIVE_GAME_FORMAT_VERSION ||
            record[BOWLING_ACTIVE_GAME_RECORD_SIZE - 1] !=
                checksum(record.slice(0, BOWLING_ACTIVE_GAME_RECORD_SIZE - 1) as Lang.ByteArray)) {
            return null;
        }

        var rollCount = record[1];
        if (rollCount < 1 || rollCount > BOWLING_ACTIVE_GAME_MAX_ROLLS) {
            return null;
        }

        var timestampOffset = readUInt32(record, 2);
        if (timestampOffset > 0x7fffffff) {
            return null;
        }

        var game = new BowlingGame();
        for (var rollIndex = 0; rollIndex < rollCount; rollIndex++) {
            var packed = record[6 + (rollIndex / 2)];
            var pins = (rollIndex % 2) == 0 ? packed & 0x0f : (packed >> 4) & 0x0f;
            if (pins > 10 || !game.recordThrow(pins)) {
                return null;
            }
        }

        for (var unusedIndex = rollCount; unusedIndex < BOWLING_ACTIVE_GAME_MAX_ROLLS; unusedIndex++) {
            var unusedPacked = record[6 + (unusedIndex / 2)];
            var unusedPins = (unusedIndex % 2) == 0 ? unusedPacked & 0x0f : (unusedPacked >> 4) & 0x0f;
            if (unusedPins != 0) {
                return null;
            }
        }

        return {
            BOWLING_ACTIVE_GAME_MODEL => game,
            BOWLING_ACTIVE_GAME_UPDATED_AT => timestampOffset + BOWLING_ACTIVE_GAME_TIMESTAMP_EPOCH
        };
    }

    private static function decodePinGame(record as Lang.ByteArray) as Lang.Dictionary or Null {
        var count = record[1];
        var end = record.size() - 1;
        var timestamp = readUInt32(record, 2);
        if (count < 1 || count > BOWLING_ACTIVE_GAME_MAX_ROLLS || end != 6 + count * 2 ||
            timestamp > 0x7fffffff || record[end] != checksum(record.slice(0, end) as Lang.ByteArray)) {
            return null;
        }

        var game = new BowlingGame();
        game.pinEntry = true;
        for (var offset = 6; offset < end; offset += 2) {
            var down = record[offset] | (record[offset + 1] << 8);
            var available = game.getAvailablePinMask();
            if ((down & available) != down || !game.recordStandingPins(available ^ down)) {
                return null;
            }
        }

        return {
            BOWLING_ACTIVE_GAME_MODEL => game,
            BOWLING_ACTIVE_GAME_UPDATED_AT => timestamp + BOWLING_ACTIVE_GAME_TIMESTAMP_EPOCH
        };
    }

    private static function checksum(bytes as Lang.ByteArray) as Number {
        var value = 0xa5;
        for (var index = 0; index < bytes.size(); index++) {
            value = value ^ bytes[index];
        }
        return value & 0xff;
    }

    private static function writeUInt32(bytes as Lang.ByteArray, value as Number) as Void {
        bytes.add(value & 0xff);
        bytes.add((value >> 8) & 0xff);
        bytes.add((value >> 16) & 0xff);
        bytes.add((value >> 24) & 0xff);
    }

    private static function readUInt32(bytes as Lang.ByteArray, offset as Number) as Number {
        return bytes[offset] | (bytes[offset + 1] << 8) |
            (bytes[offset + 2] << 16) | (bytes[offset + 3] << 24);
    }

    private static function canEncodeTimestamp(timestamp) as Boolean {
        return timestamp instanceof Number && timestamp >= BOWLING_ACTIVE_GAME_TIMESTAMP_EPOCH &&
            timestamp - BOWLING_ACTIVE_GAME_TIMESTAMP_EPOCH <= 0x7fffffff;
    }
}
