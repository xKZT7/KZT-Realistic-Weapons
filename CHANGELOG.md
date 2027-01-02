# Changelog

All notable changes to KZT Realistic Weapons, newest version first.
Every version can be downloaded from the [releases](../../releases) page.

## [0.9.3 Beta] - 2027-01-02

### Fixed
- **Real weapon names when the game is not in English.** In French, 94 of the 298 names kept the original words, including most base weapons. The mod no longer depends on the language of the game. Checked in the game in English and French; reports for the other languages are welcome.
- The names come back by themselves if the game reloads its texts.

### Changed
- `vise.log` now shows the language of the game, and the names the mod could not change.

## [0.9.2 Beta] - 2027-01-02

### Added
- **Real weapon names** everywhere in the game: weapon wheel, shops, inventory. "Klose K17" becomes "Glock 17", "Duke 556" becomes "Colt M4A1"... F12 gives the original names back.
- **Area echo.** The mod measures the walls around you, and gunshots bounce off them: dry in the open, fuller in a street, a car park or next to a building. Slider in the Sound tab.
- **Muzzle flash and smoke for other characters** when they shoot near you. Switch in the Effects tab. No measurable effect on the frame rate in our tests.

### Fixed
- Short freezes of 10 to 20 ms during gunfights, caused by the mod reading every bullet in the air.

### Changed
- The module that plays the sounds is now version 2.3.0. Close the game before you update.

## [0.9.1 Beta] - 2027-01-01

### Fixed
- **Random gunshots coming from nowhere.** When the game put an armed character away far from the player, the mod took it for a shot and played the sound, sometimes hundreds of meters away. A shot of another character is now played only when the game reports it, or when a bullet really leaves the gun.

### Changed
- `vise.log` now lists some of the shots of other characters, with the weapon and the distance. It makes sound bugs much easier to find.
- The menu shows the full version number.
- `README.txt`: how to see that the mod is in the wrong folder.

## [0.9 Beta] - 2027-01-01

First public version.

### Added
- **Sounds:** new gunshots for every firearm, with outdoor, indoor and under-bridge versions, and new suppressed sounds. Shots of other characters use them too, with their own volume.
- **Effects:** new muzzle flash and smoke, in two styles: Subtle and Cinematic (F11).
- **Menu (F1)** for mouse, keyboard and controller: volumes by weapon type, flash and smoke amounts, keys you can change, weapons, suppressors and unlimited ammo.
- **Extras:** god mode, unlimited focus, refill, no ragdoll, vehicle god mode, instant repair, never wanted, frozen mental state, night time, teleport to the map marker.

### Known limits
- Tested in game with Vodka and Vodka Continued. Reports for the other launchers are welcome.
- With "Never wanted", the search area can take a moment to disappear.

[0.9.3 Beta]: ../../releases/tag/v0.9.3-beta
[0.9.2 Beta]: ../../releases/tag/v0.9.2-beta
[0.9.1 Beta]: ../../releases/tag/v0.9.1-beta
[0.9 Beta]: ../../releases/tag/v0.9-beta
