# WallFrames

A photo wall: overlapping white-framed prints, tilted and slowly drifting, one swapped every few seconds, from a
[Piwigo](https://piwigo.org/) gallery. No words on or around the pictures. Two editions:

- **`web/`**: plain files for any web server. It reads Piwigo's API from the browser, by default the Piwigo on the
  same host (port 80); set another in Settings or with `?piwigo=http://…`. Choose an album (or all pictures), in
  order or random; `?album_id=` links to one. Because the browser reads Piwigo directly, Piwigo must allow the page's
  address with a CORS header (`Access-Control-Allow-Origin`) when the two are on different addresses.
- **`roku/`**: a Roku screensaver that reads Piwigo itself. Sideload it on a Roku in developer mode:
  `ROKU_DEV_PASSWORD=… roku/install --saver <roku address>`; then Settings › Theme › Screensavers › WallFrames ›
  Custom settings sets the gallery address, album and order. Bump `build_version` in `roku/manifest` after a change.

It reads only what Piwigo shows to guests (public albums).

## Credits and licence

MIT, © Andy Kendrick. See `CREDITS.md`.
