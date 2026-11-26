# Ladybird GNOME theme

A GNOME look for the [Ladybird](https://ladybird.org) browser on Linux: a header bar with the window controls, and
rounded tabs in a row below it, in libadwaita's colors.

![Ladybird with the GNOME header bar](screenshot.png)

Ladybird draws its interface in C++, so there is no theme file to drop into a profile. This is a patch on Ladybird's
source, with a script that fetches Ladybird, applies the patch and builds it.

## What it changes

- The toolbar is the window's header bar and holds the window controls.
- Tabs sit in a row below it and share the whole row. Titles are centered.
- A tab shows its close button only under the pointer.
- The tab row has no new tab button. Open a tab with `Ctrl+T` or from the Ladybird menu.
- Colors, corner radii and the window's 15 px corners come from libadwaita 1.10.

It is active on Linux only. Ladybird's "Tabs on the side" and "Everything in the sidebar" layouts work as before.

## Limit

Ladybird cannot clip a page to a rounded corner, so with 15 px corners a 6 px band in the header bar's color runs along
the sides and the bottom of the page.

## Install

Install Ladybird's
[build prerequisites](https://github.com/LadybirdBrowser/ladybird/blob/master/Documentation/BuildInstructionsLadybird.md)
first. On Arch:

```bash
sudo pacman -S --needed autoconf-archive base-devel ccache cmake curl git less libgl libpulse nasm ninja python qt6-base qt6-positioning qt6-tools ttf-liberation tar unzip wayland xcb-util-wm zip
```

Then:

```bash
git clone https://github.com/simmmmm/ladybird-gnome-theme.git
cd ladybird-gnome-theme
./install.sh
```

This fetches Ladybird into `./ladybird` at the commit in `UPSTREAM_COMMIT`, applies `patches/`, builds, and adds a
launcher at `~/.local/bin/ladybird-gnome` with a desktop entry. The first build takes a long while and several
gigabytes.

To use a Ladybird checkout elsewhere, put this in a file named `config.local` next to the scripts:

```bash
LADYBIRD_DIR=/path/to/ladybird
```

## Update

The patch is pinned to one Ladybird commit, so an install does not break when Ladybird moves on. To take a newer pin
once it is published here:

```bash
git pull
./install.sh
```

## Moving the theme to a newer Ladybird

For whoever maintains the theme: this rewrites `UPSTREAM_COMMIT` and `patches/`.

```bash
./update.sh --check   # does the patch still apply to the newest Ladybird? Changes nothing.
./update.sh           # move to the newest Ladybird
```

`update.sh` fetches the newest Ladybird, applies the patch and builds. When the build succeeds it moves the pin and
rewrites `patches/`; commit and push those two. When the patch does not apply, nothing changes and it prints the
commands to resolve the conflict by hand, ending with `./update.sh --adopt`. When the new Ladybird does not build, it
rebuilds the previous one.

Most of the patch is in `UI/Qt/TabBar.cpp`, which Ladybird changes often, so conflicts will happen now and then.

## Uninstall

```bash
rm ~/.local/bin/ladybird-gnome ~/.local/share/applications/ladybird-gnome.desktop
rm -rf ladybird
```

## License

BSD 2-Clause, the same as Ladybird.
