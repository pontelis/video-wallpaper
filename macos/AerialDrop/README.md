# Aerial encoder

Derived from [AerialDrop](https://github.com/YapWH1208/AerialDrop/tree/a682415f27c112696548d1184ce965bbb63c531f), copyright 2026 Yap Wei Herng. See the included [MIT license](LICENSE).

VideoProcessor and VideoGeometry implement the HEVC writer, frame layout, loop validation and thumbnail generation. VideoProcessor has a macOS 26 availability annotation, a 30 fps timestamp correction for small frame gaps, and a full-timeline fallback for short clips with frame loss at passthrough boundaries. ConversionOptions includes only the options and sizing functions needed by the encoder. Types contains the relevant error cases and allows M4V files with supported codecs. Video Wallpaper manages its own queue, catalogue and selection backups.
