# V1 Desktop

A Windows x64 desktop companion by **2sixmcht**. An independent fan project inspired by **Hakita’s ULTRAKILL**.

[Download the Windows installer](https://github.com/CanKucukarslan/V1-Desktop/releases/latest/download/V1-Desktop-Kurulum.exe) · [Release notes](https://github.com/CanKucukarslan/V1-Desktop/releases)

![V1 Desktop setup](distribution/preview.png)

V1 walks across the desktop, jumps between exposed window edges and rests on the taskbar. Drag and throw the character, try petting it, or launch the app twice for a duel. Right-click V1 or the tray icon for controls. The companion can hide when a recognized game has focus.

## Install and update

Close any running copies of V1 Desktop before installing. Run the installer as your normal Windows user. It selects the Windows display language and offers English, German, Italian, Simplified Chinese, Japanese and Turkish on the first page. Unsupported languages fall back to English. The companion menu is in Turkish.

Choose whether to create a desktop shortcut, start with Windows, or use New Year mode. The installer writes to the current user’s local Programs folder. To update, run a newer installer over the existing installation. Uninstalling first removes preferences. To remove V1 and its settings, use Windows Settings → Apps → Installed apps.

The installed app checks GitHub’s latest stable release endpoint on startup and caches successful results for 24 hours. An arrow and a menu entry indicate a newer version. Choose **Güncellemeleri denetle** or the new version in the menu to check manually or open the release page. You choose when to download and run the installer. The application does not download or execute updates automatically.

## Local integration

The Windows helper uses window geometry, foreground process information and local media playback state for movement, game detection and music reactions. Duels use loopback networking. The release check contacts GitHub without sending window or media information. The helper and cached settings live under the Godot user data folder for V1 Desktop.

## Project layout

| Folder | Contents |
| --- | --- |
| [src/pet](src/pet) | [Main scene](src/pet/pet.tscn), movement, personality and activities |
| [src/desktop](src/desktop) | Window tracking, tray menu and release checks |
| [src/combat](src/combat) | Duels, tactics, weapons and projectiles |
| [src/visuals](src/visuals) | Character details, shaders and visual effects |
| [art](art) | Pixel art and animation sheets |
| [native](native) | Windows helper and application icon |
| [distribution](distribution) | Installer, translations and build scripts |
| [tests](tests) | Behaviour and rendering checks |

## Build on Windows

Use Godot 4.8 stable, the Windows SDK with Windows.winmd, .NET Framework 4.8, PowerShell 7 and Unicode NSIS 3. Use a clean checkout. Executables and build caches are deliberately excluded.

1. Run `./native/build.ps1` to compile the window helper.
2. Open `project.godot` with Godot or run `godot --headless --import`. The tray icon and duel coordination are enabled in exported builds.
3. Provide a matching Windows x64 release template at `templates/windows-release.exe`. A standard Godot template works for development. For the smaller build, follow [the template notes](distribution/BUILD.md).
4. Run `./distribution/build.ps1 -Godot godot -NSIS makensis` from the project root, substituting full paths if needed. The installer and desktop executable are written to `distribution/out/`.

### Checks

- `godot --headless --script res://tests/verify.gd --fixed-fps 60 --quit-after 1800`
- `godot --script res://tests/anchors.gd --fixed-fps 60`
- `godot --script res://tests/render_bounds.gd --fixed-fps 60`
- `godot --script res://tests/shared_sprites.gd --fixed-fps 60`
- `godot --script res://tests/effects_canvas.gd --fixed-fps 60`
- Run the installer with `--preview <absolute-output-directory>` to render four pages in each language without installing.

## Türkçe

V1 Desktop, 2sixmcht tarafından Hakita’nın ULTRAKILL oyunundan esinlenerek geliştirilen bağımsız bir hayran projesidir. İlk ekranda kurulum dilini değiştirebilirsin. Güncellemek için V1’i kapatıp yeni kurulum dosyasını çalıştır. Ayarlarını korumak için önceki sürümü kaldırmana gerek yok.

## Credits and licensing

Original code and documentation are available under the [MIT license](LICENSE). The license does not cover characters, artwork, logos, trademarks or third-party assets. See [NOTICE.txt](NOTICE.txt) for credits and exclusions, including Godot. This is not an official ULTRAKILL release.
