# TaskTag for Plasma

Five terminals open, five identical icons in the taskbar. TaskTag lets you put a color or a short text on each of them, so you can tell which one is which.

<img src="docs/taskbar.png" width="630" alt="Five terminals between other windows in the taskbar, first without tags, then with a red and a yellow circle, the text prod and a green star">

It's a widget for Plasma 6 on Wayland. You add it to the panel once and never see it again: all it does is add a row to the context menu of the taskbar icons. Tags belong to a window and are gone when you close it.

## Install

Download the `.plasmoid` file from the [releases page](https://github.com/Algotrix/plasma-tasktag/releases), then:

```
kpackagetool6 -t Plasma/Applet -i tasktag-*.plasmoid
```

Now add "TaskTag for Plasma" to the panel your taskbar is in. Other panels are not affected.

For updates use `-u` instead of `-i` and restart Plasma:

```
systemctl --user restart plasma-plasmashell
```

Your tags and presets survive that.

## Usage

Right-click a taskbar icon. The new row has six presets, a text field, `T` to show the window title, `…` for the settings and a red X that clears the tag.

<img src="docs/usage.gif" width="600" alt="Tagging a terminal with a red circle and the text prod from the context menu, then the one next to it with a yellow circle">

`T` shows the window title instead, and it follows along when the title changes. Your own text isn't lost, it comes back when you turn the title off.

Some shapes you can pick from:

<img src="docs/shapes.png" width="590" alt="Taskbar with different windows, each tagged with another shape. The box surrounds the whole entry, icon and text">

In the settings you can change color, shape and opacity for a window. "Presets…" is where you replace the six presets from the menu with your own. Windows you've already tagged keep their look.

<img src="docs/settings.png" width="479" alt="Settings window">

## Other features

If one line of text is not enough, press Enter in the settings to get a second one:

<img src="docs/two-lines.png" width="327" alt="Taskbar with a two-line text">

If the taskbar gets full, texts are cut off, and when there's really no room left you still get the first three letters on top of the icon:

<img src="docs/full.png" width="760" alt="Full taskbar, the same tag is down to the letters bac on the icon">

English and German are included, Plasma picks the language.

## What doesn't work, yet :)

- Grouped windows can't be tagged.
- It's made for a horizontal panel with a single row and the icons-only task manager. Two rows, or the task manager with titles, only get the color and the three letters. Vertical panels get no text and no row in the menu.
- If you don't use Breeze, or your menu font is a lot bigger than the rest, the row in the menu may sit slightly off.
- The settings window shows up in the taskbar while it's open.

## Disclaimer

Most of the code was written by AI (Claude). The idea, the design and the decisions are mine.

I've hardly tested it in other environments yet. It runs on my own Kubuntu machine and in virtual test sessions with Plasma 6.6 and 6.7. On 6.4 it works too, but the row in the menu sits a few pixels off. Other versions are untested. If something looks off on your setup, let me know.

## License

GPL-2.0-or-later, see [LICENSE](LICENSE). Versions up to 0.3.1 were MIT.
