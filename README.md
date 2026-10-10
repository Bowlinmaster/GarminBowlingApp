# Bowling Stats

Bowling Stats is a Garmin Connect IQ watch app for recording ten-pin bowling
games as they happen. Enter each roll from the watch, follow the score frame by
frame, and save completed games for later review and statistical analysis.

<p align="center">
  <img src="publishing/screenshots/fr970/00-main-menu.jpg" alt="Bowling Stats main menu" width="220">
  <img src="publishing/screenshots/fr970/02-score-preview.jpg" alt="Entering a roll with a live score preview" width="220">
  <img src="publishing/screenshots/fr970/06-game-detail.jpg" alt="A completed game scorecard" width="220">
</p>

## How It Works

1. Select **Start New Game** from the main menu.
2. Choose the number of pins knocked down on each roll and confirm the entry.
3. Follow the scorecard as the app handles strikes, spares, open frames, and
   the extra rolls in the tenth frame.
4. Confirm the completed game to save it on the watch.
5. Open **View Games** to review individual scorecards, series, and statistics.

The score entry screen shows the pending roll and its potential score before
the roll is confirmed. The available pin count is constrained by the pins still
standing, so an invalid second roll cannot be entered.

Each confirmed roll is also saved as an in-progress game. If the app closes or
the watch restarts before the game is completed, **Resume Game** restores the
recorded rolls. Starting another game while one is in progress requires
confirmation before the existing game is replaced.

## Features

- Frame-by-frame ten-pin bowling score entry
- Automatic strike, spare, open-frame, and tenth-frame scoring
- Live roll and potential-score previews before confirmation
- Automatic recovery of an unfinished game after an app restart
- Saved history for up to 500 detailed games
- Complete scorecard review for individual games
- Statistics across all games, bowling series, and individual games
- Average score, high and low games, and first-ball average
- Individual-game and series `+/-` relative to a 200 average, with total
  pinfall shown for each series
- Strike, spare-conversion, single-pin spare, multi-pin spare, and clean-frame
  rates with made/attempt counts
- Open-frame totals and other supporting game statistics
- Automatic grouping of games played close together into a bowling series
- Button controls on all supported devices and touch input where available
- Device-specific layouts for round, semi-round, and rectangular displays
- On-watch settings with confirmation before clearing saved game data

## Data And Privacy

Game history and settings are stored only in Bowling Stats' private application
storage on the watch. The app does not require an account, network connection,
or cloud service, and it does not collect or transmit personal data.

Saved games use a compact encoded format to minimize storage use while keeping
the final score readily available for history lists and statistics. Clearing
saved data from Settings or uninstalling the app permanently removes that local
history.

See the full [privacy policy](publishing/privacy-policy.md) for details.

## Device Support

Bowling Stats uses explicit layout profiles so each supported Garmin product
can be tuned and visually validated independently. The current compatibility
matrix covers devices across the Approach, D2, Descent, Enduro, epix, fenix,
Forerunner, Instinct, MARQ, Venu, and vivoactive families.

The authoritative device list, support policy, and device-addition checklist
are in [SUPPORTED_DEVICES.md](BowlingStats/SUPPORTED_DEVICES.md). Requests for
additional devices are welcome through
[GitHub Issues](https://github.com/Bowlinmaster/GarminBowlingApp/issues).

## Current Limitations

- The implemented entry mode records the number of pins knocked down per roll.
  Selecting the specific standing pins is planned but not yet available.
- Saved data remains local to the watch and is not synchronized between devices.
- Layout support is intentionally enabled per device after compatibility and
  visual checks are completed.

Planned work is tracked in the project [roadmap](ROADMAP.md).

## Development Setup

### Prerequisites

- Garmin Connect IQ SDK 9.2 or newer
- A Garmin developer key
- PowerShell 5.1 or newer for the repository tooling
- Visual Studio Code with Garmin's Monkey C extension, or the SDK command-line
  tools

Clone the repository and enter its root directory:

```powershell
git clone https://github.com/Bowlinmaster/GarminBowlingApp.git
cd GarminBowlingApp
```

Run the repository's compatibility checks, replacing the key path with your
own:

```powershell
.\tools\Test-Compatibility.ps1 -DeveloperKey C:\path\to\developer_key
```

To compile and launch one target directly from PowerShell, start the Connect IQ
simulator first and then run:

```powershell
$sdk = (Get-Content "$env:APPDATA\Garmin\ConnectIQ\current-sdk.cfg" -Raw).Trim()
& "$sdk\bin\connectiq.bat"
& "$sdk\bin\monkeyc.bat" -f .\BowlingStats\monkey.jungle -d fenix7x `
    -o .\BowlingStats\bin\BowlingStats.prg -y C:\path\to\developer_key -w -l 1
& "$sdk\bin\monkeydo.bat" .\BowlingStats\bin\BowlingStats.prg fenix7x
```

The app project itself is rooted at
[`BowlingStats/monkey.jungle`](BowlingStats/monkey.jungle). The minimum Connect
IQ API level is 3.1.0.

## Testing

Run the full compatibility workflow with tests and release packaging while the
simulator is running:

```powershell
.\tools\Test-Compatibility.ps1 `
    -DeveloperKey C:\path\to\developer_key `
    -RunTests `
    -Package
```

UI changes should also be checked against the committed visual baselines. For
example, this command captures and compares the fenix 7X scenarios:

```powershell
.\tools\Capture-VisualGallery.ps1 `
    -DeveloperKey C:\path\to\developer_key `
    -Device fenix7x `
    -Overwrite
```

Review generated differences and shape-aware previews before using
`-UpdateBaselines`. Detailed instructions are in the
[visual regression guide](BowlingStats/visual-baselines/README.md).

## Project Structure

| Path | Purpose |
| --- | --- |
| `BowlingStats/source` | Monkey C application, scoring, storage, statistics, views, and delegates |
| `BowlingStats/resources*` | Shared and device-specific resources |
| `BowlingStats/visual-baselines` | Visual regression manifest and committed reference images |
| `tools` | Build, compatibility, device inventory, and screenshot automation |
| `publishing` | Store listing, privacy, support, screenshots, and release assets |

## Contributing

Contributions are welcome, including bug fixes, new device profiles, layout
improvements, and scoring or statistics enhancements. Read
[CONTRIBUTING.md](CONTRIBUTING.md) before opening a pull request, especially for
the required compatibility and visual-regression checks.

For usage help and issue-reporting guidance, see
[publishing/support.md](publishing/support.md).
