# WallFrames

**Your photos as a living wall.** Overlapping white-framed prints, each tilted and slowly drifting, one swapped for the
next every few seconds, from a [Piwigo](https://piwigo.org/) photo gallery. No captions, no clutter: just pictures.
For a TV, a spare monitor, or a Roku.

![Overlapping tilted prints of landscape pictures on a black background](docs/screenshots/wall.jpg)

> 📸 **To add:** a short GIF or video of the wall moving: prints fading in and drifting (`docs/screenshots/wall.gif`).

## Two editions

| | **Web** (`web/`) | **Roku** (`roku/`) |
|---|---|---|
| Runs on | any browser | a Roku, as a screensaver |
| Reads | Piwigo's API, from the browser | Piwigo's API, on the Roku itself |
| Settings | the bar at the bottom (it hides when idle) | Settings › Theme › Screensavers › WallFrames › Custom settings |
| Needs | a web server for the files | developer mode, to sideload |

Both read only what your Piwigo shows to visitors who aren't logged in (public albums).

> 📸 **To add:** a photo of the Roku edition on a TV (`docs/screenshots/roku.jpg`).

## The wall

- **Seven prints at a time** (you can choose), each 50–70 % of the screen wide, tilted up to 18°, with a slow zoom and
  drift (Ken Burns), 22 seconds each way.
- **Every 4 seconds,** a print whose time is up (about 20 seconds) fades out and comes back somewhere new with the
  next picture.
- **Upright photos are made narrower**, and any picture too tall for the screen narrower still, so nothing runs off.
- **In order or shuffled,** every picture before any repeats; never the same picture twice on the wall.
- **Hard to break:** a picture that won't load is skipped; if Piwigo is down it says so and tries again every minute;
  the list is re-read every 30 minutes, so new photos join a running wall.

![The settings panel above the bottom bar](docs/screenshots/settings.jpg)

## Get started: web

1. Put the contents of `web/` on a web server, ideally the same machine as Piwigo.
2. Open it. It looks for Piwigo on the same host (port 80); point it elsewhere in **Settings › Piwigo address**, or
   with `?piwigo=http://your-piwigo`.
3. Pick an album, or **All pictures**. Link straight to one with `?album_id=<id>`.

**If Piwigo is on another address** (another host or port), Piwigo has to let the wall's page read its API: add a
CORS header for that page's address to Piwigo's web server, for example in nginx:

```nginx
add_header Access-Control-Allow-Origin "http://your-wall-address:8080" always;
```

Name the wall's address, not `*`: with `*`, any website a visitor opens could read your album list.

## Get started: Roku

1. Turn on developer mode on the Roku (Home ×3, Up ×2, Right, Left, Right, Left, Right) and note the password it sets.
2. Install the screensaver:

   ```sh
   ROKU_DEV_PASSWORD=your-password roku/install --saver <roku address>
   ```

3. On the Roku: **Settings › Theme › Screensavers › WallFrames**, then **Custom settings** for the gallery address,
   album and order.

A Roku holds one sideloaded app at a time: installing replaces whatever was there. After changing the code, bump
`build_version` in `roku/manifest`, or the Roku answers "Identical to previous version". `roku/make-images.py` draws
the icons and splash screen.

## How it's built

The web edition is plain HTML, CSS and JavaScript (`core/engine-prints.js` is the wall). The Roku edition is
SceneGraph and BrightScript, with the same wall in `roku/components/screens/` (`ScreensPrints`).

**Sibling apps:** [Kitchen Timer](https://github.com/JohnnyKITT/kitchen-timer) ·
[Timer App](https://github.com/JohnnyKITT/timer-app) ·
[Directory Slideshow](https://github.com/JohnnyKITT/directory-slideshow) ·
[Time Hacker 3000](https://github.com/JohnnyKITT/time-hacker-3000).

## Credits and licence

Pictures from [Piwigo](https://piwigo.org/) through its web API; screen-awake fallback by
[NoSleep.js](https://github.com/richtr/NoSleep.js). Full list in [CREDITS.md](CREDITS.md).

[MIT](LICENSE) © Andy Kendrick. Written with AI help (Anthropic's Claude).
