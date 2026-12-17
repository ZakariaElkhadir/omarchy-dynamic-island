# Dynamic Island Plus for Omarchy

A Dynamic Island in the middle of the [Omarchy](https://omarchy.org) bar that follows your theme.

![Dynamic Island Plus](preview.png)

## What it does

- **Follows your Omarchy theme**, live. Dark, Light and Liquid Glass looks too.
- **Music**: the album cover flies from its bubble into the player.
- **Coding agents**: Claude Code, Codex, Antigravity CLI and OpenCode sessions, with permission
  allow / deny on the island. A Claude mascot acts out what Claude Code is doing.
- **Timer**, stopwatch, screen recording, a file shelf and app shortcuts.
- **Banners** when Bluetooth, Wi-Fi, Ethernet or a VPN connects or disconnects.
- **Galaxy Buds**: batteries, noise control and find my earbuds.
- **Makes room**: the bar's widgets slide aside as the island grows.

## Install

Needs Omarchy 4.

```sh
omarchy plugin add https://github.com/ZakariaElkhadir/omarchy-dynamic-island.git
omarchy plugin enable io.github.zakariaelkhadir.dynamic-island --section center
```

Connect your coding agents (adds hooks to their settings, after a backup):

```sh
~/.config/omarchy/plugins/io.github.zakariaelkhadir.dynamic-island/bin/dynamic-island-agent-setup claude
```

Also `codex`, `antigravity`, `opencode` or `all`.

Optional extras: [`cava`](https://github.com/karlstav/cava) (the music glow moves with the sound) and
[GalaxyBudsClient](https://github.com/timschneeb/GalaxyBudsClient) (the Buds page).

## Use

| | |
|---|---|
| Click | Open |
| Right-click | Omarchy's calendar |
| Click a bubble | Open that activity |
| Right-click a bubble | Move it to the middle |
| Scroll | Volume |
| Drop a file on it | Keep it on the shelf |

Change the look from the button next to the flag on Home. All settings, shortcuts and details are in
the **[full guide](docs/GUIDE.md)** ([Türkçe](docs/GUIDE.tr.md)).

## Uninstall

```sh
~/.config/omarchy/plugins/io.github.zakariaelkhadir.dynamic-island/bin/dynamic-island-agent-setup --remove all
omarchy plugin remove io.github.zakariaelkhadir.dynamic-island
```

## Credits

A fork of [Dynamic Island](https://github.com/ofa14-prog/omarchy-dynamic-island) by
[Ömer Faruk Altıntaş](https://github.com/ofa14-prog), who built the island itself; use one or the
other, not both. Mascot animations by [Ayotomiwa Wale-Durojaye](https://ayotomcs.me/claude-mascot),
used with permission. Icons and trademarks: [icons/NOTICE.md](icons/NOTICE.md). Not affiliated with
Anthropic or Apple.

[MIT License](LICENSE)
