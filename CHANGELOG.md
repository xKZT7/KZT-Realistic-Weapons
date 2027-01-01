# Changelog

All notable changes to KZT Realistic Weapons, newest version first.
Every version can be downloaded from the [releases](../../releases) page.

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

[0.9.1 Beta]: ../../releases/tag/v0.9.1-beta
[0.9 Beta]: ../../releases/tag/v0.9-beta
