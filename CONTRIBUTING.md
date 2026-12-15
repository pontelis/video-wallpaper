# Contributing to Video Wallpaper

Bug reports, fixes and translations are welcome. Start with [open issues](https://github.com/pontelis/video-wallpaper/issues) and [pull requests](https://github.com/pontelis/video-wallpaper/pulls) to see what others are working on. Small fixes can go straight to a pull request.

## Report a problem

Include your OS version, desktop environment, display setup, app version, steps to reproduce, expected behavior and actual result. For playback, include the codec, container and approximate resolution. For power saving, include the battery setting and whether the charger was connected.

Use a short, redistributable test clip if a sample is useful. Remove private filenames, home directories, account names and tokens from logs and screenshots. Never upload a real wallpaper catalogue, system preferences, a recording of a password prompt or someone else's video without permission. For a security issue, use GitHub private vulnerability reporting if available or arrange a private channel with the maintainers before sharing details.

## Send a change

1. Fork the repository on GitHub. Clone your fork and create a topic branch from the current upstream main branch.
2. Run the tests for the parts you change. Build the shared UI before packaging any platform.
3. Commit the source, tests and relevant documentation. Leave local media, caches, installers and generated bundles out of Git.
4. Push the branch to your fork and open a pull request targeting `pontelis/video-wallpaper:main`. Describe the behavior, test results, remaining gaps and any user-visible changes to settings. For UI changes, a cropped screenshot with test data helps.

Outside contributors can submit pull requests through forks. Direct pushes and merges need write access. A successful CI run does not merge a pull request.

## Build and verify

Run commands from the project root. See the [build guide](README.md#build-and-test) for prerequisites and the [workflow](.github/workflows/checks.yml) for complete commands.

| Area | Useful checks |
| --- | --- |
| Controls | `cd ui && npm ci && npm test && npm run build` |
| macOS | Run all three Swift test executables in the build guide and `bash macos/build.sh`. The store test uses temporary files. |
| Windows | `cd windows && bash build.sh && go test ./... && GOOS=windows GOARCH=amd64 go vet ./...` |
| Linux | `cd linux && python3 -m unittest -v && python3 build.py` |
| Linux integrations | In an isolated session, run `cd linux && python3 check_plugins.py` and `dbus-run-session -- xvfb-run -a bash smoke.sh` with the dependencies in CI. |

For a macOS playback check, run `/tmp/vw-displays /path/to/test.mp4` after the build guide's display tests. Use a non-sensitive local H.264 clip. Two small video windows appear briefly, one per screen if available. The test covers and uncovers them and simulates a monitor reconnect without editing any wallpaper settings.

On Windows, set `VW_TEST_VIDEO` to a local test MP4 to exercise frame extraction. The test skips the system wallpaper write. For an actual lock screen check, use your own disposable test profile. Confirm that manual selection, timer rotation, a missing file, disabling sync and switching back to a system wallpaper behave as documented. Distinguish tests in a virtual display from testing a real desktop session.

## Translations

Edit [the shared catalogue](ui/src/locales.json). Keep the same keys in every language and use the language's own name for `name`. Check long labels at minimum panel width and the right-to-left Arabic layout. The default guide is [README.md](README.md). Localized quick starts use `README.<language>.md` and link back to the build guide. Keep platform limitations and privacy warnings accurate. The UI test checks language coverage and local guide links.

## Licensing

Contributions are distributed under the [MIT license](LICENSE). Preserve upstream notices and document any new redistributed dependency in [THIRD-PARTY-NOTICES.txt](THIRD-PARTY-NOTICES.txt). Keep the encoder attribution in [macos/AerialDrop](macos/AerialDrop/README.md).
