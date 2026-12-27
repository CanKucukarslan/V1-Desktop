# V1 Desktop

A Windows x64 desktop companion by **2sixmcht**. An independent fan project inspired by **Hakita’s ULTRAKILL**.

[Download the Windows installer](https://github.com/CanKucukarslan/V1-Desktop/releases/latest/download/V1-Desktop-Kurulum.exe) · [Portable ZIP](https://github.com/CanKucukarslan/V1-Desktop/releases/latest/download/V1-Desktop-Portable.zip) · [Release notes](https://github.com/CanKucukarslan/V1-Desktop/releases)

![V1 Desktop setup](distribution/preview.png)

V1 walks across the desktop, jumps between exposed window edges and rests on the taskbar. Drag and throw the character, try petting it, or launch the app twice for a duel. Right-click V1 or the tray icon for controls. The companion can hide when a recognized game has focus.

## Install and update

Close any running copies of V1 Desktop before installing. Run the installer as your normal Windows user. It selects the Windows display language and offers English, German, Italian, Simplified Chinese, Japanese and Turkish on the first page. Unsupported languages fall back to English. The companion menu is in Turkish.

Choose whether to create a desktop shortcut, start with Windows, or use New Year mode. The installer writes to the current user’s local Programs folder. To update, run a newer installer over the existing installation. Uninstalling first removes preferences. To remove V1 and its settings, use Windows Settings → Apps → Installed apps.

**Portable option.** Extract the entire ZIP to a writable folder and run `V1-Desktop.exe`. Keep that filename for automatic updates. Both editions share settings and helper files under `%APPDATA%/Godot/app_userdata/V1 Desktop`.

**Automatic updates from 1.2.0.** The main instance checks GitHub for a stable release on each launch and every 24 hours while open. It downloads the portable package in the background, checks its SHA-256 digest and verifies the executable against the embedded publisher key and release version. V1 waits until duels, dragging and game hiding have ended before replacing its executable and restarting. Offline or failed checks leave the current version in place. Use **Güncellemeleri denetle** for a manual check.

On 1.1.0 or earlier, close V1 and run the new installer once to enable automatic updates. Keep the previous installation to preserve settings.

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

V1 Desktop, 2sixmcht tarafından Hakita’nın ULTRAKILL oyunundan esinlenerek geliştirilen bağımsız bir hayran projesidir. İlk ekranda kurulum dilini değiştirebilirsin. Kurulumsuz kullanım için ZIP’i yazılabilir bir klasöre çıkarıp `V1-Desktop.exe` dosyasını aç. 1.2.0 ve sonrasında V1 her açılışta güncellemeleri denetler, yeni sürümü doğrulayıp otomatik yükler ve yeniden başlar. Eski sürüm kullanıyorsan V1’i kapatıp yeni kurulum dosyasını bir kez çalıştır. Ayarlarını korumak için önceki sürümü kaldırmana gerek yok.

## Credits and licensing

Original code and documentation are available under the [MIT license](LICENSE). The license does not cover characters, artwork, logos, trademarks or third-party assets. See [NOTICE.txt](NOTICE.txt) for credits and exclusions, including Godot. This is not an official ULTRAKILL release.
