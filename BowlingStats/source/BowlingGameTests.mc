import Toybox.Application;
import Toybox.Lang;
import Toybox.Test;

(:test)
function testGutterGame(logger) {
    var game = new BowlingGame();
    for (var i = 0; i < 20; i++) {
        game.recordThrow(0);
    }

    return game.isGameComplete() && game.getScore() == 0;
}

(:test)
function testAllOnes(logger) {
    var game = new BowlingGame();
    for (var i = 0; i < 20; i++) {
        game.recordThrow(1);
    }

    return game.isGameComplete() && game.getScore() == 20;
}

(:test)
function testSpareBonus(logger) {
    var game = new BowlingGame();
    game.recordThrow(7);
    game.recordThrow(3);
    game.recordThrow(4);
    game.recordThrow(2);

    return game.getFrameScore(0) == 14 && game.getScore() == 20;
}

(:test)
function testStrikeBonus(logger) {
    var game = new BowlingGame();
    game.recordThrow(10);
    game.recordThrow(3);
    game.recordThrow(4);

    return game.getFrameScore(0) == 17 && game.getScore() == 24;
}

(:test)
function testPerfectGame(logger) {
    var game = new BowlingGame();
    for (var i = 0; i < 12; i++) {
        game.recordThrow(10);
    }

    return game.isGameComplete() && game.getScore() == 300;
}

(:test)
function testTenthFrameSpare(logger) {
    var game = new BowlingGame();
    for (var i = 0; i < 18; i++) {
        game.recordThrow(0);
    }

    game.recordThrow(7);
    game.recordThrow(3);
    game.recordThrow(5);

    return game.isGameComplete() && game.getFrameScore(9) == 15 && game.getScore() == 15;
}

(:test)
function testUndoAfterStrike(logger) {
    var game = new BowlingGame();
    game.recordThrow(10);
    game.recordThrow(4);

    var beforeUndoFrame = game.getCurrentFrameNumber();
    game.undoLastThrow();
    var afterUndoFrame = game.getCurrentFrameNumber();

    return beforeUndoFrame == 2 && afterUndoFrame == 2 && game.getCurrentBallNumber() == 1;
}

(:test)
function testLegalPinsForSecondThrow(logger) {
    var game = new BowlingGame();
    game.recordThrow(6);

    return game.getPinsRemaining() == 4 && !game.recordThrow(5) && game.recordThrow(4);
}

(:test)
function testPotentialScoreForCurrentThrow(logger) {
    var game = new BowlingGame();
    game.recordThrow(7);
    game.recordThrow(3);

    return game.getPotentialScoreForCurrentThrow(5) == 20;
}

(:test)
function testPotentialPerfectGameScore(logger) {
    var game = new BowlingGame();
    for (var i = 0; i < 11; i++) {
        game.recordThrow(10);
    }

    return !game.isGameComplete() && game.getPotentialScoreForCurrentThrow(10) == 300;
}

(:test)
function testRejectsPinsOutsideLegalRange(logger) {
    var game = new BowlingGame();

    return !game.recordThrow(-1) &&
           !game.recordThrow(11) &&
           game.getRecordedRollCount() == 0 &&
           game.getCurrentFrameNumber() == 1;
}

(:test)
function testTenthFrameStrikeResetsPinsAfterSecondStrike(logger) {
    var game = buildGameThroughNineFramesForTest();
    game.recordThrow(10);
    var maxAfterFirstStrike = game.getMaxPinsForCurrentThrow();
    game.recordThrow(10);
    var maxAfterSecondStrike = game.getMaxPinsForCurrentThrow();

    return maxAfterFirstStrike == 10 &&
           maxAfterSecondStrike == 10 &&
           game.recordThrow(7) &&
           game.isGameComplete() &&
           game.getScore() == 27;
}

(:test)
function testTenthFramePinsDoNotResetAfterNonStrikeBonus(logger) {
    var game = buildGameThroughNineFramesForTest();
    game.recordThrow(10);
    game.recordThrow(7);

    return game.getMaxPinsForCurrentThrow() == 3 &&
           !game.recordThrow(4) &&
           game.recordThrow(3) &&
           game.isGameComplete() &&
           game.getScore() == 20;
}

(:test)
function testOpenTenthCompletesWithoutBonusRoll(logger) {
    var game = buildGameThroughNineFramesForTest();
    game.recordThrow(4);
    game.recordThrow(5);

    return game.isGameComplete() &&
           game.getRecordedRollCount() == 20 &&
           !game.recordThrow(1) &&
           game.getScore() == 9;
}

(:test)
function testUndoCompletedGameRestoresFinalRoll(logger) {
    var game = buildGameThroughNineFramesForTest();
    game.recordThrow(4);
    game.recordThrow(5);

    return game.undoLastThrow() &&
           !game.isGameComplete() &&
           game.getCurrentFrameNumber() == 10 &&
           game.getCurrentBallNumber() == 2 &&
           game.getPinsRemaining() == 6;
}

(:test)
function testSavedGameRecordPacksPerfectGame(logger) {
    var game = new BowlingGame();
    for (var i = 0; i < 12; i++) {
        game.recordThrow(10);
    }

    var record = BowlingSavedGameStore.buildRecord(game, 1770000000);
    var decoded = BowlingSavedGameStore.decodeRecord(record, 0) as Lang.Dictionary;
    var pins = decoded[BOWLING_SAVED_GAME_PIN_COUNTS] as Array<Number>;

    return record.size() == BOWLING_SAVED_GAME_RECORD_SIZE &&
           decoded[BOWLING_SAVED_GAME_SAVED_AT] == 1770000000 &&
           decoded[BOWLING_SAVED_GAME_SCORE] == 300 &&
           decoded[BOWLING_SAVED_GAME_ROLL_COUNT] == 12 &&
           pins.size() == 12 &&
           pins[0] == 10 &&
           pins[11] == 10;
}

(:test)
function testSavedGameRecordPacksMaxRollCount(logger) {
    var game = new BowlingGame();
    for (var i = 0; i < 21; i++) {
        game.recordThrow(5);
    }

    var record = BowlingSavedGameStore.buildRecord(game, 1770000100);
    var decoded = BowlingSavedGameStore.decodeRecord(record, 0) as Lang.Dictionary;
    var pins = decoded[BOWLING_SAVED_GAME_PIN_COUNTS] as Array<Number>;

    return game.isGameComplete() &&
           game.getScore() == 150 &&
           decoded[BOWLING_SAVED_GAME_ROLL_COUNT] == 21 &&
           pins.size() == 21 &&
           pins[20] == 5;
}

(:test)
function testSavedGameStoreSavesAndReadsCompletedGame(logger) {
    BowlingSavedGameStore.clearSavedGames();

    var game = new BowlingGame();
    for (var i = 0; i < 12; i++) {
        game.recordThrow(10);
    }

    var saved = BowlingSavedGameStore.saveGameAt(game, 1770000200);
    var savedGame = BowlingSavedGameStore.getSavedGame(0) as Lang.Dictionary;
    var metadata = Application.Storage.getValue(BOWLING_SAVED_GAMES_META_KEY) as Lang.Array;
    var page = Application.Storage.getValue(BOWLING_SAVED_GAMES_PAGE_KEY_PREFIX + "0") as Lang.ByteArray;
    var legacy = Application.Storage.getValue(BOWLING_SAVED_GAMES_STORAGE_KEY);
    BowlingSavedGameStore.clearSavedGames();

    return saved &&
           savedGame[BOWLING_SAVED_GAME_SAVED_AT] == 1770000200 &&
           savedGame[BOWLING_SAVED_GAME_SCORE] == 300 &&
           metadata[0] == BOWLING_SAVED_GAMES_FORMAT_VERSION &&
           page.size() == BOWLING_SAVED_GAME_BYTE_RECORD_SIZE &&
           legacy == null;
}

(:test)
function testSavedGameStoreClearsGames(logger) {
    BowlingSavedGameStore.clearSavedGames();

    var game = new BowlingGame();
    for (var i = 0; i < 12; i++) {
        game.recordThrow(10);
    }

    BowlingSavedGameStore.saveGameAt(game, 1770000300);
    var savedCount = BowlingSavedGameStore.getSavedGameCount();
    BowlingSavedGameStore.clearSavedGames();

    return savedCount == 1 && BowlingSavedGameStore.getSavedGameCount() == 0;
}

(:test)
function testSavedGameStoreRejectsIncompleteGame(logger) {
    BowlingSavedGameStore.clearSavedGames();

    var game = new BowlingGame();
    game.recordThrow(10);

    return !BowlingSavedGameStore.saveGameAt(game, 1770000400) &&
           BowlingSavedGameStore.getSavedGameCount() == 0;
}

(:test)
function testSavedGameStoreRejectsInvalidIndexes(logger) {
    BowlingSavedGameStore.clearSavedGames();

    return BowlingSavedGameStore.getSavedGame(-1) == null &&
           BowlingSavedGameStore.getSavedGame(0) == null &&
           BowlingSavedGameStore.getSavedGameSummary(-1) == null &&
           BowlingSavedGameStore.getSavedGameSummary(0) == null;
}

(:test)
function testSavedGameStoreEvictsOldestAtCapacity(logger) {
    BowlingSavedGameStore.clearSavedGames();

    var perfectGame = buildPerfectGameForStorageTest();
    var firstSavedAt = 1770000450;
    for (var i = 0; i <= BOWLING_SAVED_GAMES_MAX_COUNT; i++) {
        if (!BowlingSavedGameStore.saveGameAt(perfectGame, firstSavedAt + i)) {
            BowlingSavedGameStore.clearSavedGames();
            return false;
        }
    }
    var newest = BowlingSavedGameStore.getSavedGameSummary(0) as Lang.Dictionary?;
    var oldest = BowlingSavedGameStore.getSavedGameSummary(BOWLING_SAVED_GAMES_MAX_COUNT - 1) as Lang.Dictionary?;
    var count = BowlingSavedGameStore.getSavedGameCount();
    var aggregate = BowlingSavedGameStore.getAggregateStatistics();
    BowlingSavedGameStore.clearSavedGames();

    return count == BOWLING_SAVED_GAMES_MAX_COUNT &&
           newest != null && newest[BOWLING_SAVED_GAME_SAVED_AT] == firstSavedAt + BOWLING_SAVED_GAMES_MAX_COUNT &&
           oldest != null && oldest[BOWLING_SAVED_GAME_SAVED_AT] == firstSavedAt + 1 &&
           aggregate[BOWLING_STAT_GAME_COUNT] == BOWLING_SAVED_GAMES_MAX_COUNT + 1;
}

(:test)
function testSavedGameStoreRollsOverToANewPage(logger) {
    BowlingSavedGameStore.clearSavedGames();
    var game = buildPerfectGameForStorageTest();
    var firstSavedAt = 1770005000;
    for (var i = 0; i <= BOWLING_SAVED_GAMES_PAGE_SIZE; i++) {
        if (!BowlingSavedGameStore.saveGameAt(game, firstSavedAt + i)) {
            BowlingSavedGameStore.clearSavedGames();
            return false;
        }
    }

    var firstPage = Application.Storage.getValue(BOWLING_SAVED_GAMES_PAGE_KEY_PREFIX + "0") as Lang.ByteArray;
    var secondPage = Application.Storage.getValue(BOWLING_SAVED_GAMES_PAGE_KEY_PREFIX + "1") as Lang.ByteArray;
    var newest = BowlingSavedGameStore.getSavedGameSummary(0) as Lang.Dictionary;
    var oldest = BowlingSavedGameStore.getSavedGameSummary(BOWLING_SAVED_GAMES_PAGE_SIZE) as Lang.Dictionary;
    BowlingSavedGameStore.clearSavedGames();

    return firstPage.size() == BOWLING_SAVED_GAMES_PAGE_SIZE * BOWLING_SAVED_GAME_BYTE_RECORD_SIZE &&
           secondPage.size() == BOWLING_SAVED_GAME_BYTE_RECORD_SIZE &&
           newest[BOWLING_SAVED_GAME_SAVED_AT] == firstSavedAt + BOWLING_SAVED_GAMES_PAGE_SIZE &&
           oldest[BOWLING_SAVED_GAME_SAVED_AT] == firstSavedAt;
}

(:test)
function testPinEntryModeFollowsDeviceAvailability(logger) {
    var app = $.getApp();
    app.setUsePinEntryMode(true);
    var supportsPinEntry = BowlingEntryLayoutProfiles.supportsPinEntry();
    var selectedPinMode = app.usePinEntryMode == supportsPinEntry;
    app.usePinEntryMode = false;
    app.onStart(null);
    var restoredPinMode = app.usePinEntryMode == supportsPinEntry;

    app.setUsePinEntryMode(false);
    app.usePinEntryMode = true;
    app.onStart(null);

    return selectedPinMode && restoredPinMode && !app.usePinEntryMode &&
        app.getEntryModeLabel().equals(bowlingString(Rez.Strings.EntryModeSimple));
}

(:test)
function testActiveGameDraftRoundTripsPartialGame(logger) {
    BowlingActiveGameStore.clearGame();
    var game = new BowlingGame();
    game.recordThrow(10);
    game.recordThrow(7);

    var saved = BowlingActiveGameStore.saveGameAt(game, 1770010000);
    var stored = Application.Storage.getValue(BOWLING_ACTIVE_GAME_STORAGE_KEY) as Lang.ByteArray;
    var draft = BowlingActiveGameStore.loadGame();
    var restored = draft == null ? null : draft[BOWLING_ACTIVE_GAME_MODEL] as BowlingGame;
    var passed = saved && stored.size() == BOWLING_ACTIVE_GAME_RECORD_SIZE &&
        draft[BOWLING_ACTIVE_GAME_UPDATED_AT] == 1770010000 &&
        restored.getRecordedRollCount() == 2 &&
        restored.getRecordedPinsAt(0) == 10 &&
        restored.getRecordedPinsAt(1) == 7 &&
        restored.getCurrentFrameNumber() == 2 &&
        restored.getCurrentBallNumber() == 2;
    BowlingActiveGameStore.clearGame();
    return passed;
}

(:test)
function testActiveGameDraftTracksUndo(logger) {
    BowlingActiveGameStore.clearGame();
    var game = new BowlingGame();
    game.recordThrow(8);
    game.recordThrow(2);
    game.recordThrow(6);
    game.undoLastThrow();

    BowlingActiveGameStore.saveGameAt(game, 1770010100);
    var draft = BowlingActiveGameStore.loadGame();
    var restored = draft[BOWLING_ACTIVE_GAME_MODEL] as BowlingGame;
    var passed = restored.getRecordedRollCount() == 2 &&
        restored.getCurrentFrameNumber() == 2 &&
        restored.getCurrentBallNumber() == 1;
    BowlingActiveGameStore.clearGame();
    return passed;
}

(:test)
function testActiveGameDraftRestoresCompletedGame(logger) {
    BowlingActiveGameStore.clearGame();
    var game = buildPerfectGameForStorageTest();
    BowlingActiveGameStore.saveGameAt(game, 1770010200);

    var draft = BowlingActiveGameStore.loadGame();
    var restored = draft[BOWLING_ACTIVE_GAME_MODEL] as BowlingGame;
    var passed = restored.isGameComplete() && restored.getScore() == 300 &&
        restored.getRecordedRollCount() == 12;
    BowlingActiveGameStore.clearGame();
    return passed;
}

(:test)
function testActiveGameDraftRejectsCorruption(logger) {
    BowlingActiveGameStore.clearGame();
    var game = new BowlingGame();
    game.recordThrow(9);
    BowlingActiveGameStore.saveGameAt(game, 1770010300);

    var stored = Application.Storage.getValue(BOWLING_ACTIVE_GAME_STORAGE_KEY) as Lang.ByteArray;
    stored[6] = stored[6] ^ 0x01;
    Application.Storage.setValue(BOWLING_ACTIVE_GAME_STORAGE_KEY, stored);
    var checksumRejected = BowlingActiveGameStore.loadGame() == null &&
        Application.Storage.getValue(BOWLING_ACTIVE_GAME_STORAGE_KEY) == null;

    Application.Storage.setValue(BOWLING_ACTIVE_GAME_STORAGE_KEY, "invalid");
    var wrongTypeRejected = BowlingActiveGameStore.loadGame() == null &&
        Application.Storage.getValue(BOWLING_ACTIVE_GAME_STORAGE_KEY) == null;
    BowlingActiveGameStore.clearGame();
    return checksumRejected && wrongTypeRejected;
}

(:test)
function testNewestSavedGameDetectsCompletedDraftRetry(logger) {
    BowlingSavedGameStore.clearSavedGames();
    var game = buildPerfectGameForStorageTest();
    var savedAt = 1770010400;
    BowlingSavedGameStore.saveGameAt(game, savedAt);

    var differentGame = new BowlingGame();
    for (var index = 0; index < 20; index++) {
        differentGame.recordThrow(0);
    }
    var passed = BowlingSavedGameStore.isNewestGame(game, savedAt) &&
        !BowlingSavedGameStore.isNewestGame(game, savedAt + 1) &&
        !BowlingSavedGameStore.isNewestGame(differentGame, savedAt);
    BowlingSavedGameStore.clearSavedGames();
    return passed;
}

(:test)
function testSavedGameStoreRejectsMalformedMetadata(logger) {
    var game = buildPerfectGameForStorageTest();
    var record = BowlingSavedGameStore.buildRecord(game, 1770000500);

    var invalidTimestamp = record.slice(0, record.size()) as Lang.Array;
    invalidTimestamp[0] = -1;
    var invalidScore = record.slice(0, record.size()) as Lang.Array;
    invalidScore[1] = 299;
    var invalidRollCount = record.slice(0, record.size()) as Lang.Array;
    invalidRollCount[2] = 22;
    var invalidPackedPins = record.slice(0, record.size()) as Lang.Array;
    invalidPackedPins[3] = -1;
    var invalidPinCount = record.slice(0, record.size()) as Lang.Array;
    invalidPinCount[3] = 15;

    return BowlingSavedGameStore.decodeRecord(invalidTimestamp, 0) == null &&
           BowlingSavedGameStore.decodeRecord(invalidScore, 0) == null &&
           BowlingSavedGameStore.decodeRecord(invalidRollCount, 0) == null &&
           BowlingSavedGameStore.decodeRecord(invalidPackedPins, 0) == null &&
           BowlingSavedGameStore.decodeRecord(invalidPinCount, 0) == null;
}

(:test)
function testSavedGameStoreRejectsIllegalRollSequence(logger) {
    var game = new BowlingGame();
    for (var i = 0; i < 20; i++) {
        game.recordThrow(0);
    }

    var record = BowlingSavedGameStore.buildRecord(game, 1770000600);
    record[3] = 8 | (5 << 4);

    return BowlingSavedGameStore.decodeRecord(record, 0) == null;
}

(:test)
function testSavedGameStoreRemovesBadRecordWhenRead(logger) {
    BowlingSavedGameStore.clearSavedGames();

    var validRecord = BowlingSavedGameStore.buildRecord(buildPerfectGameForStorageTest(), 1770000700);
    var invalidRecord = validRecord.slice(0, validRecord.size()) as Lang.Array;
    invalidRecord[1] = 299;
    var stored = buildPerfectGameStoreForTest(2);
    stored.addAll(invalidRecord);
    stored.addAll(validRecord);
    Application.Storage.setValue(BOWLING_SAVED_GAMES_STORAGE_KEY, stored);

    var countBeforeRead = BowlingSavedGameStore.getSavedGameCount();
    var savedGame = BowlingSavedGameStore.getSavedGame(0) as Lang.Dictionary;
    var countAfterRead = BowlingSavedGameStore.getSavedGameCount();
    BowlingSavedGameStore.clearSavedGames();

    return countBeforeRead == 1 && countAfterRead == 1 &&
           savedGame[BOWLING_SAVED_GAME_SCORE] == 300;
}

(:test)
function testSavedGameStoreHandlesMalformedHeader(logger) {
    Application.Storage.setValue(BOWLING_SAVED_GAMES_STORAGE_KEY, [BOWLING_SAVED_GAMES_VERSION_FIVE, "two"]);
    var invalidCount = BowlingSavedGameStore.getSavedGameCount();

    Application.Storage.setValue(BOWLING_SAVED_GAMES_STORAGE_KEY, [999, 1]);
    var invalidVersionCount = BowlingSavedGameStore.getSavedGameCount();
    BowlingSavedGameStore.clearSavedGames();

    return invalidCount == 0 && invalidVersionCount == 0;
}

(:test)
function testSavedGameStoreValidatesLegacyRecordsDuringMigration(logger) {
    BowlingSavedGameStore.clearSavedGames();

    var validRecord = BowlingSavedGameStore.buildRecord(buildPerfectGameForStorageTest(), 1770000800);
    var invalidRecord = validRecord.slice(0, validRecord.size()) as Lang.Array;
    invalidRecord[1] = 299;
    var stored = buildPerfectGameStoreForTest(2);
    stored.addAll(invalidRecord);
    stored.addAll(validRecord);
    Application.Storage.setValue(BOWLING_SAVED_GAMES_STORAGE_KEY, stored);

    var newGame = new BowlingGame();
    for (var i = 0; i < 20; i++) {
        newGame.recordThrow(0);
    }

    var saved = BowlingSavedGameStore.saveGameAt(newGame, 1770000900);
    var storedAfterSave = Application.Storage.getValue(BOWLING_SAVED_GAMES_META_KEY) as Lang.Array;
    var newestGame = BowlingSavedGameStore.getSavedGame(0) as Lang.Dictionary;
    var countBeforeHistoricalRead = BowlingSavedGameStore.getSavedGameCount();
    var olderGame = BowlingSavedGameStore.getSavedGame(1) as Lang.Dictionary;
    var countAfterHistoricalRead = BowlingSavedGameStore.getSavedGameCount();
    BowlingSavedGameStore.clearSavedGames();

    return saved && storedAfterSave[BOWLING_SAVED_GAMES_COUNT_INDEX] == 2 &&
           newestGame[BOWLING_SAVED_GAME_SCORE] == 0 &&
           countBeforeHistoricalRead == 2 &&
           olderGame[BOWLING_SAVED_GAME_SCORE] == 300 &&
           countAfterHistoricalRead == 2;
}

(:test)
function testSavedGameSummaryReadsMetadataWithoutBuildingGame(logger) {
    BowlingSavedGameStore.clearSavedGames();

    var game = buildPerfectGameForStorageTest();
    BowlingSavedGameStore.saveGameAt(game, 1770001000);
    var summary = BowlingSavedGameStore.getSavedGameSummary(0) as Lang.Dictionary?;
    BowlingSavedGameStore.clearSavedGames();

    return summary != null &&
           summary[BOWLING_SAVED_GAME_SAVED_AT] == 1770001000 &&
           summary[BOWLING_SAVED_GAME_SCORE] == 300 &&
           !summary.hasKey(BOWLING_SAVED_GAME_MODEL) &&
           !summary.hasKey(BOWLING_SAVED_GAME_PIN_COUNTS);
}

(:test)
function testSavedGameSummaryRemovesMalformedRecord(logger) {
    BowlingSavedGameStore.clearSavedGames();

    var validRecord = BowlingSavedGameStore.buildRecord(buildPerfectGameForStorageTest(), 1770001100);
    var invalidRecord = validRecord.slice(0, validRecord.size()) as Lang.Array;
    invalidRecord[0] = 0;
    var stored = buildPerfectGameStoreForTest(2);
    stored.addAll(invalidRecord);
    stored.addAll(validRecord);
    Application.Storage.setValue(BOWLING_SAVED_GAMES_STORAGE_KEY, stored);

    var summary = BowlingSavedGameStore.getSavedGameSummary(0) as Lang.Dictionary?;
    var remainingCount = BowlingSavedGameStore.getSavedGameCount();
    BowlingSavedGameStore.clearSavedGames();

    return summary != null &&
           summary[BOWLING_SAVED_GAME_SAVED_AT] == 1770001100 &&
           summary[BOWLING_SAVED_GAME_SCORE] == 300 &&
           remainingCount == 1;
}

(:test)
function testPagedStoreRemovesCorruptRecordWhenRead(logger) {
    BowlingSavedGameStore.clearSavedGames();
    BowlingSavedGameStore.saveGameAt(buildPerfectGameForStorageTest(), 1770001150);

    var gutterGame = buildGameThroughNineFramesForTest();
    gutterGame.recordThrow(0);
    gutterGame.recordThrow(0);
    BowlingSavedGameStore.saveGameAt(gutterGame, 1770001160);

    var pageKey = BOWLING_SAVED_GAMES_PAGE_KEY_PREFIX + "0";
    var page = Application.Storage.getValue(pageKey) as Lang.ByteArray;
    page[BOWLING_SAVED_GAME_BYTE_RECORD_SIZE + 6] = 22;
    Application.Storage.setValue(pageKey, page);

    var recovered = BowlingSavedGameStore.getSavedGame(0) as Lang.Dictionary?;
    var remainingCount = BowlingSavedGameStore.getSavedGameCount();
    BowlingSavedGameStore.clearSavedGames();

    return recovered != null &&
           recovered[BOWLING_SAVED_GAME_SCORE] == 300 &&
           remainingCount == 1;
}

(:test)
function testPerGameStatisticsUseFirstBallFrameOpportunities(logger) {
    var game = new BowlingGame();
    game.recordThrow(10);
    game.recordThrow(7);
    game.recordThrow(3);
    game.recordThrow(7);
    game.recordThrow(2);
    for (var frame = 3; frame < 9; frame++) {
        game.recordThrow(0);
        game.recordThrow(0);
    }
    game.recordThrow(5);
    game.recordThrow(5);
    game.recordThrow(5);

    var statistics = BowlingStatistics.forGame(game);
    return game.isGameComplete() &&
           statistics[BOWLING_STAT_FIRST_BALL_PINS] == 29 &&
           statistics[BOWLING_STAT_FIRST_BALL_ATTEMPTS] == 10 &&
           statistics[BOWLING_STAT_STRIKES] == 1 &&
           statistics[BOWLING_STAT_SPARE_ATTEMPTS] == 9 &&
           statistics[BOWLING_STAT_SPARES] == 2 &&
           statistics[BOWLING_STAT_OPEN_FRAMES] == 7 &&
           statistics[BOWLING_STAT_SINGLE_PIN_ATTEMPTS] == 0 &&
           statistics[BOWLING_STAT_MULTI_PIN_ATTEMPTS] == 9 &&
           statistics[BOWLING_STAT_MULTI_PIN_SPARES] == 2 &&
           statistics[BOWLING_STAT_CLEAN_FRAMES] == 3;
}

(:test)
function testPerfectGameStatisticsHaveNoSpareAttempts(logger) {
    var statistics = BowlingStatistics.forGame(buildPerfectGameForStorageTest());

    return statistics[BOWLING_STAT_FIRST_BALL_PINS] == 100 &&
           statistics[BOWLING_STAT_STRIKES] == 10 &&
           statistics[BOWLING_STAT_SPARE_ATTEMPTS] == 0 &&
           statistics[BOWLING_STAT_SPARES] == 0 &&
           statistics[BOWLING_STAT_OPEN_FRAMES] == 0 &&
           statistics[BOWLING_STAT_CLEAN_FRAMES] == 10 &&
           BowlingStatistics.formatPercent(0, 0).equals("--");
}

(:test)
function testStatisticsFormatPlusMinusAgainstTwoHundredAverage(logger) {
    return BowlingStatistics.formatPlusMinus(620, 3).equals("+20") &&
           BowlingStatistics.formatPlusMinus(548, 3).equals("-52") &&
           BowlingStatistics.formatPlusMinus(200, 1).equals("+0");
}

(:test)
function testStatisticsSeparateSingleAndMultiPinSpares(logger) {
    var game = new BowlingGame();
    game.recordThrow(9);
    game.recordThrow(1);
    game.recordThrow(9);
    game.recordThrow(0);
    game.recordThrow(8);
    game.recordThrow(2);
    for (var frame = 3; frame < 10; frame++) {
        game.recordThrow(0);
        game.recordThrow(0);
    }

    var statistics = BowlingStatistics.forGame(game);
    return game.isGameComplete() &&
           statistics[BOWLING_STAT_SINGLE_PIN_ATTEMPTS] == 2 &&
           statistics[BOWLING_STAT_SINGLE_PIN_SPARES] == 1 &&
           statistics[BOWLING_STAT_MULTI_PIN_ATTEMPTS] == 8 &&
           statistics[BOWLING_STAT_MULTI_PIN_SPARES] == 1 &&
           BowlingStatistics.formatPercent(1, 2).equals("50%");
}

(:test)
function testSavedGameStoreMaintainsLifetimeStatistics(logger) {
    BowlingSavedGameStore.clearSavedGames();
    BowlingSavedGameStore.saveGameAt(buildPerfectGameForStorageTest(), 1770001200);

    var gutterGame = buildGameThroughNineFramesForTest();
    gutterGame.recordThrow(0);
    gutterGame.recordThrow(0);
    BowlingSavedGameStore.saveGameAt(gutterGame, 1770001300);

    var statistics = BowlingSavedGameStore.getAggregateStatistics();
    BowlingSavedGameStore.clearSavedGames();

    return statistics[BOWLING_STAT_GAME_COUNT] == 2 &&
           statistics[BOWLING_STAT_TOTAL_SCORE] == 300 &&
           statistics[BOWLING_STAT_HIGH_SCORE] == 300 &&
           statistics[BOWLING_STAT_LOW_SCORE] == 0 &&
           statistics[BOWLING_STAT_FIRST_BALL_PINS] == 100 &&
           statistics[BOWLING_STAT_STRIKES] == 10 &&
           statistics[BOWLING_STAT_SPARE_ATTEMPTS] == 10 &&
           statistics[BOWLING_STAT_SPARES] == 0 &&
           statistics[BOWLING_STAT_OPEN_FRAMES] == 10 &&
           statistics[BOWLING_STAT_CLEAN_FRAMES] == 10 &&
           statistics[BOWLING_STAT_SERIES_COUNT] == 1 &&
           statistics[BOWLING_STAT_HIGH_SERIES] == 300 &&
           BowlingStatistics.formatAverage(300, 2).equals("150.0") &&
           BowlingStatistics.formatPercent(10, 20).equals("50%");
}

(:test)
function testClearingGamesAlsoClearsLifetimeStatistics(logger) {
    BowlingSavedGameStore.clearSavedGames();
    BowlingSavedGameStore.saveGameAt(buildPerfectGameForStorageTest(), 1770001400);
    BowlingSavedGameStore.clearSavedGames();

    var statistics = BowlingSavedGameStore.getAggregateStatistics();
    return BowlingSavedGameStore.getSavedGameCount() == 0 &&
           statistics[BOWLING_STAT_GAME_COUNT] == 0 &&
           statistics[BOWLING_STAT_TOTAL_SCORE] == 0 &&
           statistics[BOWLING_STAT_HIGH_SCORE] == 0 &&
           statistics[BOWLING_STAT_LOW_SCORE] == 0 &&
           statistics[BOWLING_STAT_SERIES_COUNT] == 0 &&
           statistics[BOWLING_STAT_HIGH_SERIES] == 0;
}

(:test)
function testSavedGameStoreGroupsNearbyGamesIntoSeries(logger) {
    BowlingSavedGameStore.clearSavedGames();
    BowlingSavedGameStore.saveGameAt(buildPerfectGameForStorageTest(), 1770002000);

    var gutterGame = buildGameThroughNineFramesForTest();
    gutterGame.recordThrow(0);
    gutterGame.recordThrow(0);
    BowlingSavedGameStore.saveGameAt(gutterGame, 1770002000 + BOWLING_SAVED_GAME_SERIES_GAP_SECONDS);
    BowlingSavedGameStore.saveGameAt(buildPerfectGameForStorageTest(), 1770002001 + (BOWLING_SAVED_GAME_SERIES_GAP_SECONDS * 2));

    var statistics = BowlingSavedGameStore.getAggregateStatistics();
    BowlingSavedGameStore.clearSavedGames();

    return statistics[BOWLING_STAT_GAME_COUNT] == 3 &&
           statistics[BOWLING_STAT_SERIES_COUNT] == 2 &&
           statistics[BOWLING_STAT_HIGH_SERIES] == 300 &&
           BowlingStatistics.formatAverage(statistics[BOWLING_STAT_TOTAL_SCORE] as Number, statistics[BOWLING_STAT_SERIES_COUNT] as Number).equals("300.0") &&
           BowlingStatistics.formatAverage(statistics[BOWLING_STAT_GAME_COUNT] as Number, statistics[BOWLING_STAT_SERIES_COUNT] as Number).equals("1.5");
}

(:test)
function testSavedSeriesSummariesAndStatistics(logger) {
    BowlingSavedGameStore.clearSavedGames();
    var firstSavedAt = 1770010000;
    BowlingSavedGameStore.saveGameAt(buildPerfectGameForStorageTest(), firstSavedAt);

    var gutterGame = buildGameThroughNineFramesForTest();
    gutterGame.recordThrow(0);
    gutterGame.recordThrow(0);
    BowlingSavedGameStore.saveGameAt(gutterGame, firstSavedAt + 1200);
    BowlingSavedGameStore.saveGameAt(
        buildPerfectGameForStorageTest(),
        firstSavedAt + 1201 + BOWLING_SAVED_GAME_SERIES_GAP_SECONDS
    );

    var seriesCount = BowlingSavedGameStore.getSavedSeriesCount();
    var newest = BowlingSavedGameStore.getSavedSeriesSummary(0) as Lang.Dictionary;
    var older = BowlingSavedGameStore.getSavedSeriesSummary(1) as Lang.Dictionary;
    var statistics = BowlingSavedGameStore.getSavedSeriesStatistics(older);
    BowlingSavedGameStore.clearSavedGames();

    return seriesCount == 2 &&
           newest[BOWLING_SAVED_SERIES_START_INDEX] == 0 &&
           newest[BOWLING_SAVED_SERIES_GAME_COUNT] == 1 &&
           newest[BOWLING_SAVED_SERIES_TOTAL_SCORE] == 300 &&
           older[BOWLING_SAVED_SERIES_START_INDEX] == 1 &&
           older[BOWLING_SAVED_SERIES_GAME_COUNT] == 2 &&
           older[BOWLING_SAVED_SERIES_STARTED_AT] == firstSavedAt &&
           older[BOWLING_SAVED_SERIES_TOTAL_SCORE] == 300 &&
           statistics[BOWLING_STAT_GAME_COUNT] == 2 &&
           statistics[BOWLING_STAT_TOTAL_SCORE] == 300 &&
           statistics[BOWLING_STAT_HIGH_SCORE] == 300 &&
           statistics[BOWLING_STAT_LOW_SCORE] == 0 &&
           statistics[BOWLING_STAT_FIRST_BALL_PINS] == 100 &&
           statistics[BOWLING_STAT_STRIKES] == 10 &&
           statistics[BOWLING_STAT_OPEN_FRAMES] == 10 &&
           statistics[BOWLING_STAT_CLEAN_FRAMES] == 10;
}

(:test)
function testVersionTwoStoreMigratesStatisticsOnce(logger) {
    BowlingSavedGameStore.clearSavedGames();
    var perfectRecord = BowlingSavedGameStore.buildRecord(buildPerfectGameForStorageTest(), 1770001500);
    var gutterGame = buildGameThroughNineFramesForTest();
    gutterGame.recordThrow(0);
    gutterGame.recordThrow(0);
    var gutterRecord = BowlingSavedGameStore.buildRecord(gutterGame, 1770001600);
    var legacy = [BOWLING_SAVED_GAMES_LEGACY_FORMAT_VERSION, 2] as Lang.Array;
    legacy.addAll(gutterRecord);
    legacy.addAll(perfectRecord);
    Application.Storage.setValue(BOWLING_SAVED_GAMES_STORAGE_KEY, legacy);

    var statistics = BowlingSavedGameStore.getAggregateStatistics();
    var migrated = Application.Storage.getValue(BOWLING_SAVED_GAMES_META_KEY) as Lang.Array;
    var legacyAfterMigration = Application.Storage.getValue(BOWLING_SAVED_GAMES_STORAGE_KEY);
    var savedCount = BowlingSavedGameStore.getSavedGameCount();
    BowlingSavedGameStore.clearSavedGames();

    return migrated[0] == BOWLING_SAVED_GAMES_FORMAT_VERSION &&
           migrated.size() == BOWLING_SAVED_GAMES_HEADER_SIZE &&
           legacyAfterMigration == null &&
           savedCount == 2 &&
           statistics[BOWLING_STAT_GAME_COUNT] == 2 &&
           statistics[BOWLING_STAT_TOTAL_SCORE] == 300 &&
           statistics[BOWLING_STAT_OPEN_FRAMES] == 10 &&
           statistics[BOWLING_STAT_SERIES_COUNT] == 1 &&
           statistics[BOWLING_STAT_HIGH_SERIES] == 300;
}

(:test)
function testVersionFourStoreMigratesDetailedStatistics(logger) {
    BowlingSavedGameStore.clearSavedGames();
    var perfectRecord = BowlingSavedGameStore.buildRecord(buildPerfectGameForStorageTest(), 1770001700);
    var gutterGame = buildGameThroughNineFramesForTest();
    gutterGame.recordThrow(0);
    gutterGame.recordThrow(0);
    var gutterRecord = BowlingSavedGameStore.buildRecord(gutterGame, 1770001800);
    var previous = [
        BOWLING_SAVED_GAMES_PREVIOUS_FORMAT_VERSION,
        2,
        2,
        300,
        300,
        100,
        10,
        10,
        0,
        10,
        1,
        300,
        300,
        2
    ] as Lang.Array;
    previous.addAll(gutterRecord);
    previous.addAll(perfectRecord);
    Application.Storage.setValue(BOWLING_SAVED_GAMES_STORAGE_KEY, previous);

    var statistics = BowlingSavedGameStore.getAggregateStatistics();
    var migrated = Application.Storage.getValue(BOWLING_SAVED_GAMES_META_KEY) as Lang.Array;
    BowlingSavedGameStore.clearSavedGames();

    return migrated[0] == BOWLING_SAVED_GAMES_FORMAT_VERSION &&
           migrated.size() == BOWLING_SAVED_GAMES_HEADER_SIZE &&
           statistics[BOWLING_STAT_LOW_SCORE] == 0 &&
           statistics[BOWLING_STAT_CLEAN_FRAMES] == 10 &&
           statistics[BOWLING_STAT_SINGLE_PIN_ATTEMPTS] == 0 &&
           statistics[BOWLING_STAT_MULTI_PIN_ATTEMPTS] == 10;
}

(:test)
function testVersionFiveStorePreservesLifetimeStatistics(logger) {
    BowlingSavedGameStore.clearSavedGames();
    var perfectRecord = BowlingSavedGameStore.buildRecord(buildPerfectGameForStorageTest(), 1770001900);
    var gutterGame = buildGameThroughNineFramesForTest();
    gutterGame.recordThrow(0);
    gutterGame.recordThrow(0);
    var gutterRecord = BowlingSavedGameStore.buildRecord(gutterGame, 1770002000);
    var versionFive = [
        BOWLING_SAVED_GAMES_VERSION_FIVE,
        2,
        3,
        600,
        300,
        200,
        20,
        10,
        0,
        10,
        2,
        600,
        300,
        1,
        0,
        0,
        0,
        10,
        0,
        20
    ] as Lang.Array;
    versionFive.addAll(gutterRecord);
    versionFive.addAll(perfectRecord);
    Application.Storage.setValue(BOWLING_SAVED_GAMES_STORAGE_KEY, versionFive);

    var statistics = BowlingSavedGameStore.getAggregateStatistics();
    var retainedCount = BowlingSavedGameStore.getSavedGameCount();
    var legacyAfterMigration = Application.Storage.getValue(BOWLING_SAVED_GAMES_STORAGE_KEY);
    BowlingSavedGameStore.clearSavedGames();

    return retainedCount == 2 &&
           legacyAfterMigration == null &&
           statistics[BOWLING_STAT_GAME_COUNT] == 3 &&
           statistics[BOWLING_STAT_TOTAL_SCORE] == 600 &&
           statistics[BOWLING_STAT_HIGH_SCORE] == 300 &&
           statistics[BOWLING_STAT_LOW_SCORE] == 0 &&
           statistics[BOWLING_STAT_STRIKES] == 20 &&
           statistics[BOWLING_STAT_OPEN_FRAMES] == 10;
}

function buildPerfectGameForStorageTest() as BowlingGame {
    var game = new BowlingGame();
    for (var i = 0; i < 12; i++) {
        game.recordThrow(10);
    }

    return game;
}

function buildGameThroughNineFramesForTest() as BowlingGame {
    var game = new BowlingGame();
    for (var i = 0; i < 18; i++) {
        game.recordThrow(0);
    }

    return game;
}

function buildPerfectGameStoreForTest(count as Number) as Lang.Array {
    return [
        BOWLING_SAVED_GAMES_VERSION_FIVE,
        count,
        count,
        count * 300,
        count > 0 ? 300 : 0,
        count * 100,
        count * 10,
        0,
        0,
        0,
        count > 0 ? 1 : 0,
        count * 300,
        count * 300,
        count,
        count > 0 ? 300 : 0,
        0,
        0,
        0,
        0,
        count * 10
    ] as Lang.Array;
}

(:test)
function testPinEntryDraftPreservesRackAndTenthFrameBonus(logger) {
    var game = new BowlingGame();
    game.pinEntry = true;
    for (var roll = 0; roll < 10; roll++) {
        game.recordStandingPins(0);
    }
    var leave = (1 << 5) | (1 << 9);
    game.recordStandingPins(leave);
    BowlingActiveGameStore.clearGame();
    var saved = BowlingActiveGameStore.saveGameAt(game, 1770010000);
    var draft = BowlingActiveGameStore.loadGame();
    BowlingActiveGameStore.clearGame();
    if (!saved || draft == null) {
        return false;
    }

    var restored = draft[BOWLING_ACTIVE_GAME_MODEL] as BowlingGame;
    return restored.pinEntry && !restored.isFreshRack() &&
        restored.getAvailablePinMask() == leave &&
        !restored.recordStandingPins(1) &&
        restored.recordStandingPins(1 << 9) && restored.isGameComplete() &&
        restored.getRecordedPinMaskAt(11) == (1 << 5) && restored.getScore() == 287;
}

(:test)
function testSavedPinGameRetainsExactLeaves(logger) {
    BowlingSavedGameStore.clearSavedGames();
    var game = new BowlingGame();
    game.pinEntry = true;
    var ten = 1 << 9;
    var six = 1 << 5;
    game.recordStandingPins(six | ten);
    game.recordStandingPins(ten);
    while (!game.isGameComplete()) {
        game.recordStandingPins(0);
    }

    var saved = BowlingSavedGameStore.saveGameAt(game, 1770010400);
    var loaded = BowlingSavedGameStore.getSavedGame(0);
    var newest = BowlingSavedGameStore.isNewestGame(game, 1770010400);
    BowlingSavedGameStore.clearSavedGames();
    if (!saved || loaded == null || !newest) {
        return false;
    }
    var restored = loaded[BOWLING_SAVED_GAME_MODEL] as BowlingGame;
    return restored.pinEntry && restored.getScore() == game.getScore() &&
        restored.getRecordedPinMaskAt(0) == (BOWLING_FULL_RACK ^ (six | ten)) &&
        restored.getRecordedPinMaskAt(1) == six;
}

(:test)
function testWhatsNewShowsOncePerNotice(logger) {
    var app = $.getApp();
    var key = BOWLING_WHATS_NEW_STORAGE_KEY;
    var prior = Application.Storage.getValue(key);
    try {
        Application.Storage.deleteValue(key);
        var view = app.getInitialView()[0];
        if (!BowlingEntryLayoutProfiles.supportsPinEntry()) {
            return !(view instanceof BowlingWhatsNewView);
        }
        if (!(view instanceof BowlingWhatsNewView)) {
            return false;
        }

        view.onShow();
        if (app.getInitialView()[0] instanceof BowlingWhatsNewView) {
            return false;
        }

        Application.Storage.setValue(key, BOWLING_WHATS_NEW_NOTICE_ID - 1);
        return app.getInitialView()[0] instanceof BowlingWhatsNewView;
    } finally {
        if (prior == null) {
            Application.Storage.deleteValue(key);
        } else {
            Application.Storage.setValue(key, prior);
        }
    }
}
