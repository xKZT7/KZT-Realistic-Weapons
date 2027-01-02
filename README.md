# KZT Realistic Weapons

**A sound, muzzle flash and smoke overhaul for GTA VI (PC, story mode).**

https://github.com/user-attachments/assets/f8c782e5-55ef-4596-a524-995375592321

*Turn the sound on. Warning: flashing lights.*

### [Download the latest version](../../releases)

Take the file `KZT_Realistic_Weapons_….zip`. Do not take "Source code": GitHub adds it by itself and it does not contain the mod.

> **Any problem, bug or suggestion?** Join us here: **https://fluxer.gg/3hHRFekd**

## Trailer

[![Watch the KZT Realistic Weapons trailer on YouTube](media/trailer.jpg)](https://www.youtube.com/watch?v=4JA-LFJ5LL4)

*Click the picture to watch it on YouTube. Warning: flashing lights.*

## What it does

- **New gunshot sounds for every firearm**, made from real recordings, with separate versions outdoors, indoors and under bridges.
- **New suppressed sounds.**
- **Area echo:** gunshots bounce off the walls around you. Dry in the open, fuller in a street, a car park or next to a building.
- **Realistic muzzle flash and smoke**, in two styles: Subtle and Cinematic. Other characters have them too when they shoot near you.
- **Real weapon names** everywhere in the game: "Klose K17" becomes "Glock 17", "Duke 556" becomes "Colt M4A1"...
- **An in-game menu (F1)**, with mouse and controller support: volumes, effects, weapons, keys and extras.
- **Extras:** god mode, unlimited focus, unlimited ammo, no ragdoll, vehicle god mode, instant repair, never wanted, teleport to the map marker, and more.

No original game file is changed. Remove the mod and everything is back to normal.

## The menu

| Sound | Effects |
|:---:|:---:|
| <img src="media/menu_sound.png" alt="Sound tab: shot, NPC and suppressor volumes, volume of each weapon type, indoor, bridge and area echo" width="400"> | <img src="media/menu_effects.png" alt="Effects tab: style, flash intensity, smoke amount, NPC flash and smoke, pop-up messages" width="400"> |
| **Weapons** | **Extras** |
| <img src="media/menu_weapons.png" alt="Weapons tab: give a weapon, suppressor on the weapon in hand, unlimited ammo" width="400"> | <img src="media/menu_extras.png" alt="Extras tab: no ragdoll, vehicle god mode, instant repair, never wanted, freeze mental state, night time, teleport to map marker" width="400"> |

*These pictures show custom settings. By default, every volume, echo and effect is at 100% and the style is Subtle.*

## What you need

- Your own copy of GTA VI, version 1.0.2.1, already running on your PC with one of the launchers listed below. Nothing from the game is provided here.
- [VISE](https://github.com/letilav0/VISE/releases/latest), the free mod loader this mod runs on: version 1.0.1 or newer. Tequila and LMB 0.9.1 need VISE 1.1.0 or newer. Suspect Native needs VISE 1.2.1 or newer.
- Story mode only. Never use mods online.

## Install

Close the game completely before you start.

**With VISE Manager (easiest)**

1. Download the mod's zip and do **not** extract it.
2. In VISE Manager, choose your launcher, open the **Mods** page and click **+ Install Mod**.
3. Choose the zip. Start the game and press **F1**.

**By hand**

1. Extract the mod's zip.
2. Open the folder that contains `vise_core.dll` (see the list below).
3. Copy **both** folders, `packages` and `scripts`, into it. If Windows says that they already exist, accept to merge them.
4. Start the game and press **F1**.

You do not have VISE yet? The `README.txt` inside the zip explains everything from A to Z.

<details>
<summary><b>Which folder? (list for each launcher)</b></summary>

<br>

The rule for every launcher: the right folder is the one that contains `vise_core.dll`. These are the usual places.

| Launcher | Folder |
| --- | --- |
| Vodka | `%LOCALAPPDATA%\vodka` |
| Vodka-RDNA | the folder with its `vodka.exe`, usually `%LOCALAPPDATA%\vodka-rdna` |
| Vodka Continued | `%LOCALAPPDATA%\vodka-continued` |
| Larpcity (Community) | `%LOCALAPPDATA%\CNF-Larp-Community\bin` |
| Larp-AMD | `%LOCALAPPDATA%\CNF-Larp-AMD\bin` |
| VIctory - Bogdy | `%LOCALAPPDATA%\VIctoryBogdy` (NVIDIA version: `%LOCALAPPDATA%\victory-bogdy-n`) |
| LMB (Larp More Better) | `%LOCALAPPDATA%\larp-more-better` |
| Tequila | `%LOCALAPPDATA%\tequila-n` (not in the `native` folder) |
| Darner | `%LOCALAPPDATA%\darner` |
| Suspect | `%LOCALAPPDATA%\Suspect\classic` or `%LOCALAPPDATA%\Suspect\native` |
| Coroq | different: choose Coroq in VISE Manager, or read part 4 of `README.txt` |

The mod has been tested in game with Vodka and Vodka Continued. The other launchers use the same loader, and reports are very welcome.

</details>

## Keys

| Key | Action |
| --- | --- |
| F1 | open or close the menu |
| F2 | midnight / noon |
| F11 | switch style: Subtle / Cinematic |
| F12 | turn the mod on or off |
| Page Up / Page Down | shot volume |
| Controller | hold RB then press A (PlayStation: hold R1 then press X) |

Every key can be changed in the **Keys** tab of the menu.

When you turn the mod off with F12, gunshots are silent: the original sounds only come back when the mod is not installed, or is disabled in VISE Manager before you start the game.

## Something is wrong?

<details>
<summary><b>Common problems</b></summary>

<br>

- **F1 does nothing:** VISE is not loaded, or the `packages` folder is not next to `vise_core.dll`.
- **"Sounds not found":** you copied `packages` but not `scripts`.
- **"Gun sounds off: restart the game":** the file `plugins\kzt_module.asi` of the mod is not loaded. If the message comes back after a restart, your antivirus may have removed it.
- **The original gunshot plays on top of the new one:** update VISE, and remove any other weapon sound mod.
- **No cursor in the menu:** play in borderless window mode, or use a controller.

More answers are in the `README.txt` of the zip.

</details>

Still stuck? Join **https://fluxer.gg/3hHRFekd** with your `vise.log` file, the name and version of your launcher, and your version of VISE.

## Update and uninstall

- **Update:** close the game, install the new zip over the old one and replace the files. Your settings are kept. The changes of each version are in the [changelog](CHANGELOG.md).
- **Uninstall:** delete `packages\gta6_realistic_weapons_overhaul` and `scripts\kzt_sounds`.

## What is in this repository

The `source` folder holds the script of the mod and the code of its module. The mod itself is only in the [releases](../../releases). The sound part of the module is not published, because of the licence of the sounds.

The code in `source` is open source, under the [MIT license](LICENSE): you can use it, change it and share it, as long as you keep the license text with it. This license does not cover the sounds or the files of the releases.

## Credits and conditions

- Mod: KZT.
- Loader: [VISE](https://github.com/letilav0/VISE) by letilav0 (MIT licence), not included. The sound player uses some of its code, and dr_flac by David Reid (public domain).
- Sounds: redesigned from The Free Firearm Sound Library (public domain, CC0) and from the [Sonniss #GameAudioGDC bundles](https://sonniss.com/gameaudiogdc), with the written agreement of Sonniss for this mod.
- The sounds are part of this mod only: do not extract, resell or share them as sound effects, and do not use them to train an AI.

Free fan-made mod. Not made, approved or supported by Rockstar Games or Take-Two Interactive. Use it at your own risk and back up your saves.
