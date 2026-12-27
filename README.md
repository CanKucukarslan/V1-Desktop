# V1 Desktop

**A pixel-art companion for Windows x64.** V1 hops between your windows, reacts to music and occasionally stops to fish out of a bucket. Built in Godot by **2sixmcht**, inspired by **Hakita’s ULTRAKILL**.

[**Download installer**](https://github.com/CanKucukarslan/V1-Desktop/releases/latest/download/V1-Desktop-Kurulum.exe) · [**Download portable ZIP**](https://github.com/CanKucukarslan/V1-Desktop/releases/latest/download/V1-Desktop-Portable.zip) · [Scan results & checksums](docs/verification-1.2.1.md) · [Türkçe](#türkçe)

![V1 reaching for the cursor, climbing a window edge and dancing](docs/media/desktop.gif)

| Try this | What happens |
| --- | --- |
| Drag V1 onto the top edge of a window | V1 can walk along it or sit with its legs dangling. Move the window to drop V1. |
| Flick V1 across the desktop | V1 tumbles, bounces off walls and lands dizzy. Try doing it a few times in a row. |
| Play music | V1 can nod along or dance. |
| Right-click V1 or the system tray icon | Pause, toggle game mode, switch on the New Year hat or quit. |

## V1 vs V2

**Launch the app twice.** Open V1 Desktop and wait for V1 to appear. Leave it running and open the same shortcut or `V1-Desktop.exe` again. The second launch brings in V2. One monitor is enough.

![V1 parrying a sliding shotgun attack from V2 on two window ledges](docs/media/duel.gif)

Leave a few windows at different heights to give them room to jump. Watch for coin ricochets, last-second parries and rocket surfing. The losing instance closes automatically and the winner stays on your desktop.

<details>
<summary>Watch a rocket surf</summary>

![V1 riding a rocket across the desktop](docs/media/rocket.gif)

</details>

*The previews replay the app’s animations on simple backgrounds. On your desktop, the space around them is transparent.*

## Resource use

Windows 11 Pro · Ryzen 7 8845HS · 16 logical processors · v1.2.0

| Sample | Average CPU | Peak CPU | Average RAM | Peak RAM |
| --- | ---: | ---: | ---: | ---: |
| [One companion](docs/normal.csv), 30 samples | 0.25% | 0.68% | 187 MiB | 188 MiB |
| [V1 vs V2](docs/duel.csv), 10 samples | 2.49% | 3.98% | 415 MiB | 417 MiB |

Measured about once a second after startup with the portable release. CPU is a percentage of total logical processor capacity. RAM sums the working sets of the app and its Windows helper, including both pairs during a duel. Shared pages can count twice. These short samples show one machine’s performance. Your results will vary.

## Install and update

![V1 Desktop installer with language selection](distribution/preview.png)

Close any running copies of V1 Desktop before installing. Run the installer as your normal Windows user. It selects the Windows display language and offers English, German, Italian, Simplified Chinese, Japanese and Turkish on the first page. Unsupported languages fall back to English. The companion menu is in Turkish.

Choose whether to create a desktop shortcut, start with Windows, or use New Year mode. The installer writes to the current user’s local Programs folder. To remove V1 and its settings, use Windows Settings → Apps → Installed apps.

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

**V1 ile V2’yi dövüştürmek için uygulamayı iki kez aç.** V1 masaüstünde göründüğünde onu kapatmadan aynı kısayola veya EXE’ye tekrar çift tıkla. V2 gelir ve açık pencerelerin üzerinde savaş başlar. Kaybeden kapanır, kazanan masaüstünde kalır.

1.2.0 sürümünde test bilgisayarında normal kullanımda ortalama %0,25 CPU ve 187 MiB RAM, düelloda %2,49 CPU ve 415 MiB RAM ölçtük. [Defender taraması ve dosya doğrulama](docs/verification-1.2.1.md)

V1 Desktop, 2sixmcht tarafından Hakita’nın ULTRAKILL oyunundan esinlenerek geliştirilen bağımsız bir hayran projesidir. İlk ekranda kurulum dilini değiştirebilirsin. Kurulumsuz kullanım için ZIP’i yazılabilir bir klasöre çıkarıp `V1-Desktop.exe` dosyasını aç. 1.2.0 ve sonrasında V1 her açılışta güncellemeleri denetler, yeni sürümü doğrulayıp otomatik yükler ve yeniden başlar. Eski sürüm kullanıyorsan V1’i kapatıp yeni kurulum dosyasını bir kez çalıştır. Ayarlarını korumak için önceki sürümü kaldırmana gerek yok.

## Credits and licensing

Original code and documentation are available under the [MIT license](LICENSE). The license does not cover characters, artwork, logos, trademarks or third-party assets. See [NOTICE.txt](NOTICE.txt) for credits and exclusions, including Godot. This is not an official ULTRAKILL release.
