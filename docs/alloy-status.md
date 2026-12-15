# Alloy overhaul — development snapshot

This branch is experimental and not ready to replace a daily session. Main remains the reference for feature parity.

## First implementation
- Scoped wallpaper-based Alloy surface, raised, outline and text roles, leaving legacy palette roles in place for protected layouts.
- Smoked floating control-center surface, outlined network tiles and asymmetric default control-center row weights. Existing saved custom rows are not overwritten; reset the grid in a disposable test session to see the new defaults.
- Outlined resizable desktop card frame (not every existing widget variant).
- Grouped live notification timeline styling and in-memory receipt timestamps. No persistent notification archive or snooze yet.
- Opt-in industrial segmented meter for control-center brightness, microphone and volume; existing slider input behavior retained.
- Guard against zero-width slider division.
- Standalone visual sandbox using the shared meter; no desktop services or system controls.
- PID-aware, read-only CSV sampling.

## Not implemented yet
Full visual redesign of all remaining panels/apps, other widget variants, activity profiles, automation rules, advanced snapping, theme studio, privacy center, notes, session restoration, scratchpads, focus mode, Rust migration, rendering profiling and full regression testing. No dedicated performance inspector. No replacement overview.

## Test safely
The standalone visual sandbox uses Qt Quick and Qt Quick Controls only, with simulated colors and controls. It does not load the shell root, acquire notification ownership or alter your configuration. From the clone, run `bash preview/run.sh`. This is a visual preview, not a full-shell integration test.

Clone this branch into a separate directory. Do not run bootstrap.sh or install.sh on your daily host. Do not run a second full shell on the same compositor and D-Bus session: notification ownership, layer surfaces, home-relative paths, IPC and system integrations can conflict. Full-shell testing requires a disposable VM (or a dedicated isolated test session with separate home and system services). Install in the disposable VM only. The benchmark can be run on the existing machine without installing the branch:
```sh
python3 benchmarks/sample.py --seconds 30 > alloy-sample.csv
```
Use matched workloads and record PSS + SwapPss alongside RSS; missing values indicate inaccessible memory data or a new PID.

## Acceptance before merging
Verify the original launcher and bar arrangement, exact workspace overview, fonts, settings compatibility, controls and notifications (including DND, grouping, clear and reload), widget drag/resize, color modes and contrast. Compare CPU and memory on matching desktop workloads and test lock/authentication separately. The source edits have not been run in Hyprland here.
