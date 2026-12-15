# Working on Video Wallpaper

Applies to the repository and its subdirectories. Read [CONTRIBUTING.md](CONTRIBUTING.md) and the relevant platform section of [README.md](README.md) before editing a host.

## Project map

- `ui/src/host.ts` defines the messages exchanged with the native hosts. The shared React panel lives in `ui/src/main.tsx`. Prefer the existing shadcn/ui components and translate new user-facing strings in `ui/src/locales.json`.
- `macos/` contains the Swift desktop player, media library, power policy and optional Aerial sync. `macos/AerialDrop/` contains attributed third-party encoder code. Keep host logic outside that directory.
- `windows/` contains the Go host, desktop layer and optional WinRT still-frame helper. The build embeds the UI, player and helper into the executable.
- `linux/` contains the GTK host, mpv engine, lock screen adapters and package builder. Add runtime modules to the explicit file map in `linux/build.py`.
- `.github/workflows/checks.yml` lists the per-platform build and test commands. The output directory is `build/`.

## Change boundaries

- Inspect the working tree before editing. Preserve unrelated changes and follow the requested branch and review workflow.
- Keep playback local and muted. Lock screen sync is opt-in. Use the platform's existing wallpaper or plugin interfaces. Preserve the user's authentication settings and manual wallpaper choices.
- Keep private media, system configuration, credentials, computer-specific paths and generated archives out of the repository. Use fixtures and temporary directories for settings tests. Do not lock a user's real session as a test.
- Keep host-specific behavior behind the bridge. Update all affected hosts when shared message names, units or payloads change. Prefer focused functions and explicit error handling. Do not introduce a new abstraction just to share code between unrelated host languages.
- For user-facing changes, update the relevant guides. Keep the English language index and localized quick starts aligned with the UI catalogue.

## Verification

Run the relevant [contributor checks](CONTRIBUTING.md#build-and-verify) and `git diff --check`. Build the UI before building a native host. Exercise an empty playlist, a single clip, rotation, pause and the relevant power or lock screen transitions when they change. Check that disabling a feature stops further writes. State which targets you actually ran and which remain untested.

For requested pull requests, summarize the behavior, risk, test evidence and any remaining limitations. Leave merging, publishing releases and changing access controls to explicit user instructions.
