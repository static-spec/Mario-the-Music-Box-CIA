# Changes to EasyRPG Player

The game runs on the official EasyRPG Player 0.8.1.1 for 3DS with the patch in this folder. It makes drawing and file loading faster, and adds behaviour from RPG Maker XP that the player doesn't have: walking speed, camera, screen tones, fog, flashes, text speed and the game's own menus.

- `patch.S`: faster drawing, copying and screen conversion
- `hooks.c`, `glue.S`: the RPG Maker XP behaviour and where it hooks in
- `apply.py`: builds both and writes them into the player

## Building

You need Python 3 and the `arm-none-eabi` GCC and binutils (built with GCC 13.2).

1. Get `easyrpg-player-0.8.1.1-3ds.cia` from [easyrpg.org](https://easyrpg.org/downloads/player/0.8.1.1/).
2. Unpack its `code.bin` (decompressed) with ctrtool.
3. Run `python3 apply.py code.bin code_patched.bin`.
4. Build a CIA from `code_patched.bin` with makerom.

SHA-256 of the two files:

```
2637d6217c94d9113e7c2db480f4288ea24d1659a031714fff78ba5f5f81192e  code.bin
fd7eb4c3666ebacad11a17584eba75388e536697e9a56e3daddf16fe6042d921  code_patched.bin
```

The player's own source: [EasyRPG Player 0.8.1.1](https://github.com/EasyRPG/Player/tree/0.8.1.1), [liblcf 0.8.1](https://github.com/EasyRPG/liblcf/tree/0.8.1) and the [build scripts](https://github.com/EasyRPG/buildscripts). A copy of the first two is in `easyrpg-0.8.1.1-source.zip`.

## Licence

GPLv3 or later, the same as EasyRPG Player. See [COPYING](COPYING). This covers the player and these changes, not the game itself.
