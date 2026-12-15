# Alloy consolidated acceptance

This branch is a candidate for isolated testing, not a replacement for the installed desktop. Do not run its installer on a daily system or run a second complete shell in the same Wayland/D-Bus session.

## Before testing
- Check both GitHub Actions jobs (backend and QML syntax) for the exact commit under test.
- Use a disposable Arch VM with a snapshot and the same Hyprland/Quickshell versions as the daily machine where possible. Use an independent user, home and D-Bus session. Do not mount the real home or pass through host input devices.
- Clone the branch in the VM; follow the normal installation procedure there only. Do not use the main-branch bootstrap command for the Alloy checkout.
- The standalone preview is only a Qt mockup, not an integration test.

## Consolidated sequence
1. Confirm login, lock/unlock, suspend/resume and polkit in the VM. Keep a separate VM console available.
2. Compare bar layout, launcher arrangement, fonts, all keybindings and the existing overview against main. Test notch/island/pills modes, different screen sizes, light/dark, wallpapers and existing custom profiles.
3. Test control-center sliders, Wi-Fi/Bluetooth, audio playback, per-app mixer, notification DND/focus/snooze/archive, clipboard pins/search/expiry and screenshots/recording. Verify clipboard and archive deletion.
4. Test desktop widgets, edit undo/redo, activity restoration, named layouts, app reopening, combined session restoration, scratchpads, magnets, zone placement, zoom and inertia. Test multiple monitors if available.
5. Test file explorer operations, gallery/viewer, text editor save/dirty-state behavior, music playback and all portal open/save dialogs. Test localized labels and contrast.
6. Capture matching 60-second idle, active interaction and media-visualizer workloads on main and Alloy; keep wallpapers, resolution, refresh rate, applications and power state identical. Do not compare VM absolute memory with host memory.
7. In the VM checkout only, run `bash core/build.sh` and compare the native mode with `PI_CORE_LIB=off` in separate otherwise identical sessions. Native IPC is optional. Test desktop behavior before measuring.

Example comparison (collect each CSV during its respective session):
```sh
python3 benchmarks/sample.py --seconds 60 > baseline-idle.csv
# In the isolated candidate session:
python3 benchmarks/sample.py --seconds 60 > alloy-idle.csv
python3 benchmarks/compare.py baseline-idle.csv alloy-idle.csv
```

The comparator reports mean/peak and sample coverage. PSS+SwapPss is a logical footprint, not resident RAM. Missing samples are not zeros. The comparison does not establish statistical significance, and no improvement is claimed until measurements are available.

## Acceptance gates
No regressions in protected interactions, no crashes or critical QML binding errors, correct auth and portal behavior, successful feature checks, and matched-workload performance evidence. Do not merge or replace the current installation if any gate fails. Roll back by discarding the VM snapshot/checkout.

## Known scope limits
The native implementation is a hybrid IPC/input/motion library, not a full Rust port of input/magnets/zoom or the portal. Window placement uses an explicit chooser, optional magnet feedback and optional Super+Shift+drag screen-edge placement. Test the opt-in gesture separately. Reopened apps are matched conservatively and documents/tabs are not reconstructed. A complete visual overhaul of every component, full compositor regression tests, and measured performance improvements remain unverified or unfinished.
