# (Mario) The Music Box Remastered, 3DS version

A horror fan game by Team Ari, converted to run on the New 3DS as a CIA. Based on Remastered version 1.0.6 for PC.

**[Download MusicBox.cia](../../releases/latest)** (186 MB, on the Releases page)

Or scan this with FBI to install it straight onto your 3DS:

<img src="qr.png" alt="QR code for installing MusicBox.cia with FBI" width="300">

## Content warning

Not for kids. The game warns you itself when it starts: death, suicide, self-harm, violence, murder and heavy gore.

## What you need

- A New 3DS, New 3DS XL or New 2DS XL with custom firmware (Luma3DS). It was built for the New models and hasn't been tested on older ones.
- FBI, to install the file.
- About 190 MB free on the SD card if you use the QR code. If you copy the file over yourself, it's about 400 MB until you delete the `.cia` afterwards.

You do **not** need EasyRPG Player. The game has everything built in, with no other apps, game folders or RTP files to copy.

## How to install

### With the QR code

1. Connect the 3DS to Wi-Fi and open FBI.
2. Choose **Remote Install > Scan QR Code**.
3. Point the 3DS's camera at the QR code at the top of this page, on a computer or phone screen.
4. Confirm the install and leave the 3DS open until it's done. It's a 186 MB download, so it can take a while.
5. Go back to the HOME Menu and open The Music Box.

If the camera won't pick it up, make the code bigger, turn the screen brightness down a bit and hold the 3DS further away.

### With the SD card

1. Download `MusicBox.cia` from the [Releases page](../../releases/latest) and copy it into the `cias` folder on your SD card.
2. Put the card in the 3DS and open FBI.
3. Go to **SD > cias > MusicBox.cia** and choose **Install CIA**.
4. Go back to the HOME Menu and open The Music Box.

To update, install the newer version over the old one either way. Your saves stay.

To check your download, the SHA-256 of `MusicBox.cia` should be `7e1e49a6ab536131460a65070d9330e66eb924115ccc082d3c158479860c13f4`.

## Controls

| Button | What it does |
|---|---|
| D-Pad or Circle Pad | Move |
| A | Look, talk, confirm |
| B or X | Open the menu, cancel |
| Y | Use the UV Light (once you have it) |
| Hold R | Fast-forward |
| L | Show or hide the frame rate |
| START | Settings (video, audio, buttons, exit) |

On the touch screen, tap the icon in the top right corner to turn the bottom screen off. Tap anywhere to turn it back on.

## Starting a game

On the title screen, press A, then left or right to pick New Game, Continue, Gallery or Exit.

A new game asks you two things first:

- Text sound effect on or off. You can't change this later.
- Whether to play the intro movie. Press B to skip it once it's running.

## Saving

Press B, move left or right to the feather (Save) and press A. There are 15 save files. The menu also has your Key Items, your Journal and Quit.

Save often, and keep more than one file. The game has several endings and plenty of ways to die.

Saves are kept on the SD card in `easyrpg-player/000400000F6D4B00`. The folder has that name because the game runs on EasyRPG's engine. To back up your progress, copy that folder to your computer. It also holds your gallery unlocks. PC saves won't work here.

## If something goes wrong

**No sound:** hold L + D-Pad Down and press SELECT to open the Rosalina menu, then choose **Miscellaneous options > Dump DSP firmware**. Restart the game. You only have to do this once.

**It won't install:** check the free space on the SD card, then try again. If you copied the file yourself, copy it over once more and eject the card properly before you take it out of the computer. If the QR code download fails, use the SD card way instead.

**It crashes:** open an [issue](../../issues) here and say where you were in the game. If there's a new file on the SD card in `luma/dumps/arm11`, attach it.

## Credits

Game by Team Ari:

- Jessica Marcec (CorpseSyndrome), lead artist and writer
- Chloe Marcec (ogniK), programmer
- JerryStuffRo, music
- Everyone else is in the game's own credits.

Runs on [EasyRPG Player](https://easyrpg.org) 0.8.1.1, modified for this game. EasyRPG is free software under the GPLv3, and the changes are in [player-source](player-source).

Mario and all related characters belong to Nintendo. This is a free, non-profit fan game.

This is an unofficial 3DS version, shared with Team Ari's okay. Please don't send them bug reports about it, use the issues page here instead. You can get the original PC game from Team Ari for free.
