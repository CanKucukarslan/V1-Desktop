# Small Windows template

The 1.2.1 build uses Godot commit `6b1d9928daae3867beddb1110a99468b4b09cf34`, MSVC 14.44, Python and SCons. Work in a separate, clean Godot source checkout.

1. Apply `build.patch` with `git apply` from the engine root and copy `angle_compat.cpp` into `platform/windows/`. The patch adjusts compiler settings for the GDScript VM and includes MSVC compatibility functions for the ANGLE static library.
2. Use Godot’s `misc/scripts/install_angle.py` on Windows, or unpack the x86_64 MSVC ANGLE libraries from the godot-angle-static chromium/8118.1 release and set `angle_libs` to their directory.
3. Build with the following flags from a Visual Studio developer shell.

```text
scons platform=windows arch=x86_64 target=template_release optimize=size lto=none debug_symbols=no disable_3d=yes disable_physics_2d=yes disable_navigation_2d=yes vulkan=no d3d12=no angle=yes accesskit=no modules_enabled_by_default=no module_gdscript_enabled=yes module_webp_enabled=yes module_mbedtls_enabled=yes module_freetype_enabled=yes module_text_server_fb_enabled=yes module_svg_enabled=yes module_astcenc_enabled=yes minizip=no brotli=no
```

4. Copy the resulting Windows release GUI executable to `templates/windows-release.exe` under the V1 Desktop project. Run the distribution build from the project root.

The template is a build input, not a second product. The installer artwork and localized strings are under distribution. The NSIS payload handles per-user installation and removal. The WinForms wizard selects the locale and collects user choices.

## Publishing updates

Keep the version in project.godot, Wizard.cs and setup.nsi in sync. Build first, then run `./distribution/sign-release.ps1` under the publisher account. Publish `V1-Desktop-Kurulum.exe` and `V1-Desktop-Portable.zip` from distribution/out on the stable GitHub release tagged `vX.Y.Z`. Verify both asset digests before publishing. The ZIP carries a detached RSA-3072 / SHA-256 signature over the desktop executable for the in-app updater. Windows Authenticode signing is separate.

The non-exportable CNG signing key lives in the original publisher’s Windows profile. Only its public component belongs in native/release-public.xml. Losing the key requires a manual migration to a new trust anchor. Forks should change the GitHub endpoints in src/desktop/releases.gd and use their own key before distributing builds. For a new independent project, choose a unique key name, remove the original public key in your fork, run the signing script with `-Initialize` once, then rebuild.
