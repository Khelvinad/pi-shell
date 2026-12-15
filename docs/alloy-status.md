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

## Second implementation pass
- Integrated app palette uses wallpaper-derived semantic surface roles, retaining the separate window-switcher implementation.
- Settings shell, static home hero, live theme preview and links to existing appearance controls.
- Activity page: named wallpaper/DND profiles, focus timer, recording-aware quiet policy and explicit-save local notes.
- Privacy activity page reuses the watcher, including when the privacy bar module is off.
- Live notification filtering; prototype-safe notification grouping.
- New pages currently use English labels. This is not full localization or a complete redesign of all apps.

## Widget/editor pass
- Outlined base frame for remaining widget variants (preserves their internal face), editor move/resize undo and redo, capped at 30 snapshots per edit session.
- Hidden calendar/weather timer gating.

## Panel and clipboard pass
- Restyled launcher search surface without changing geometry or model.
- Media, monitor, gaming and power-dialog surface styling.
- Clipboard text search and bounded pinned entries using existing local history persistence. Clear all still clears pins; lowering history limit may evict pins.
- Notification timeline defaults to individual entries; optional group-by-app toggle.

## Backend pass
- Infinite desktop read-only queries now prefer direct Hyprland IPC; the prior hyprctl path remains the fallback.
- Idle parallax sender waits on an event rather than waking at 120 Hz indefinitely. Active rate remains capped at 120 Hz.
- Rust cdylib implements the bounded read-only query protocol, enabled only with an explicit PI_CORE_LIB path. The Python input/magnet/zoom daemon is still required. No claim of measured memory savings.
- Added Python and Rust unit tests (not run on the GitHub branch in this environment).

## Window layouts
- Explicit save/restore/clear for already-running, uniquely matched windows; optional workspace moves, private state file, no app relaunch or ambiguous matches.
- Added mockable matching tests. No replacement of the existing special-workspace scratchpad or overview.

## Appearance controls
- Scoped Alloy glass toggle, opacity, outline strength and widget outlines; defaults do not overwrite the legacy global glass settings used by protected interfaces.
- Validated appearance JSON import/export text workflow. Only the four Alloy style settings are shared.
- Integrated apps opt into Alloy glass without changing the window overview.

## Notification history
- Opt-in local archive of 100 app names and summaries, with filtering and explicit deletion. No body retention; off by default.
- Individual or grouped timeline snooze for ten minutes (hides the tracked entry in the main timeline only, not other surfaces or app-side state).

## Activity, snapping and layout extensions
- Activity profiles now include recording, gaming-panel, low-battery and on-battery quiet rules; rule evaluation is driven by existing state bindings, with no new polling. Gaming-panel visibility is not game-process detection.
- Three magnet presets apply through the existing magnet configuration, preserving enable flags and keybindings. Snap-zone overlays are not implemented.
- Named layout files extend the default layout snapshot. Restore still matches already-running windows; it does not launch applications.
- Timeline can reveal all snoozed notifications early; disabling the archive exits its view.

## Scratchpads and privacy
- Named special workspaces can be populated, toggled and released from Activity settings. The original unnamed scratchpad and all existing keybindings are untouched.
- Privacy settings now offer an explicit, read-only snapshot of local listening sockets. No background network scanner or privileged process lookup.
- Added unit tests for scratchpad command validation and window matching.

## Integrated app and system surface pass
- File explorer, gallery, editor and music window surfaces now honor the shared Alloy opacity. Three app roots have adaptive outlines.
- Lock/greeter password surfaces, polkit and screenshot toolbar use the new visual language. Authentication and password input logic unchanged.
- Desktop CAVA wave animation uses one repaint driver while playing, and data-driven painting otherwise. Hidden desktop visualizer skips drawing. Actual savings require local measurement.

## Custom automation
- Persistent bounded custom rules with trigger/condition/action selection, independent enable switches and global pause.
- Temporary quiet-notification and economy desktop-wave policies combine with existing preferences without changing the manual DND state or disabling the visualizer.
- Rules are evaluated from existing QML state, with no new daemon or polling. No arbitrary command execution, app launching, or automatic game-process detection.

## Idle scheduling and retention
- Canvas pan loop sleeps on a keyboard-state event when neither dragging nor gliding; active cadence and inertia algorithm unchanged.
- Optional clipboard retention (1 hour, 24 hours, 7 days or disabled) prunes only unpinned text history. Single-shot next-expiry scheduling, no periodic polling. Existing system clipboard remains untouched.
- On-demand NetworkManager active-connection list in Privacy settings, including managed VPN/WireGuard profiles where available. No claim of comprehensive VPN detection.

## Launcher hardening
- File search uses a positional shell argument for the search pattern, prunes node_modules directories, and passes selected paths directly to Kitty/Yazi instead of interpreting file names as shell code. Launcher layout and file-opening workflow unchanged.

## Explicit app restoration
- Named saved layouts can request reopening missing installed apps via unique desktop-entry ID or StartupWMClass matches. Already-running and ambiguous applications are skipped; up to 16 launches per explicit request. No stored shell commands or automatic startup.
- Window geometry restoration remains a separate operation once apps are ready. Reopening specific documents or browser tabs and automatic workspace placement for newly launched apps are not supported.

## Activity restoration
- Activity snapshots now include validated widget geometry/visibility and custom rules. On wallpaper changes, the service restores activity settings after the wallpaper profile switch, without depending on the settings page staying loaded.
- Activity-specific settings do not overwrite fonts or bar geometry. Existing per-wallpaper profile behavior is retained.

## Window placement zones
- Visual placement chooser with half, quarter, asymmetric and full work-area layouts for selected floating windows. Uses the target monitor's logical dimensions, scale, transform and reserved edges.
- Explicit placement only; no live drag-triggered snap overlay. Original magnet and overview behavior is retained.

## Shared visual components and QML checks
- Shared settings sections, file explorer content frame, music player window frame, secondary slider cards and screenshot completion toasts use Alloy geometry and wallpaper-derived outlines. Secondary sliders use the industrial meter.
- CI now parses changed QML files with Qt tooling in a separate job. This checks syntax, not Quickshell imports, dynamic bindings or compositor behavior.

## Application audio mixer
- On-demand per-application playback volume and mute controls in Sound settings. Uses the existing PulseAudio compatibility layer via pactl; no persistent process or polling.
- Validates stream identity again before changing it. Volume changes are explicit and capped at 100%; existing output boost controls remain unchanged.

## Native IPC build and integration
- Dependency-free Rust shared library now has a checkout-local release build helper. Explicitly building it in an Alloy checkout enables native read-only queries for that checkout; PI_CORE_LIB=off disables the native library for comparisons.
- The common Hyprland query helper uses bounded direct IPC for supported single read-only commands, with the original hyprctl timeout and fallback. All compositor mutations remain on the proven existing path.
- The input, zoom, magnet and D-Bus portal implementations remain Python. Rewriting them before parity and performance evidence would risk existing desktop behavior; this is a hybrid backend, not a complete Rust migration.

## Live magnet feedback
- Optional noninteractive, screen-local outline of the existing magnet's actual target during Super+drag. Throttled updates, a short stale-preview timeout, and no overlay or IPC activity while idle. Existing snapping and release behavior remains unchanged.
- This is visual feedback for existing magnet snaps, not an automatic edge-to-zone placement gesture; the explicit zone chooser remains available.

## Idle input and portal correction
- The existing mouse-edge pan and both magnet workers now wait for modifier/button state changes when inactive, while preserving active-loop timing. Inactive mouse movement no longer accumulates into the next edge-pan gesture.
- Magnet queries can use the native read-only IPC implementation with the original socket path as fallback.
- Portal requests enter a single fallback phase; late shell checks cannot start duplicate GTK file dialogs. The Python D-Bus portal is not rewritten.

## Remaining app styling and checkout imports
- File explorer tabs/sidebar, gallery filter, editor header/search pane, music playlist selection and dialog, and wallpaper-picker cards now use compact outlines and the existing adaptive Alloy surfaces. Navigation and content layout are unchanged.
- Removed two unresolved directory imports from shell.qml. CI checks the quoted relative imports in changed QML files before parsing them; this does not establish runtime type or binding correctness.

## Combined session restoration
- Restore session combines explicit missing-app reopening with a bounded wait for new windows, then restores eligible layouts under the desktop lock.
- A unique newly launched class or desktop-entry alias can match even if its initial title changed; ambiguous, previously running, special and fullscreen windows are not guessed. The user can still use the separate reopen and layout actions.
- Application-internal document/tab state is not captured or reconstructed.

## Optional screen-edge drop placement
- Super+Shift+left drag (existing Hyprland binding) can opt into screen-edge zone preview and placement on release; normal Super+drag and its edge panning are unchanged. Disabled by default. Cancels if modifiers are released first; revalidates the active floating window and monitor before placement.
- Tests cover logical edge/corner selection. Actual gesture behavior requires compositor testing.

## Privacy session history and automation
- Optional bounded in-memory history of observed camera/microphone transitions and shell recording state, cleared when disabled or on shell restart. Device/app names are never persisted by this feature.
- Camera, microphone and media-playing triggers extend the declarative rules. Only enabled privacy history or camera/microphone rules keep the existing privacy watcher active outside the privacy page and bar. No additional daemon.

## Native input and motion hot paths
- The optional native library now reads batches of Linux 64-bit input_event records and performs canvas exponential inertia integration. Existing device discovery, keyboard/mouse state, compositor dispatch, magnet and zoom policy remain Python.
- CI builds the release shared library and exercises its actual ctypes ABI against synthetic input events and Python motion results. No input device access is needed by tests.
- Native mode remains optional and can be disabled with PI_CORE_LIB=off. No CPU/RAM savings are asserted without real measurements.

## Common app controls and secondary panels
- Shared app fields, action buttons and active icon controls use outlined compact geometry. Existing settings groups, calendar/weather/media/monitor bulges, clipboard card and secondary control panel surfaces use the Alloy style.
- The secondary control-center notification list now reuses the same chronological timeline delegate and snooze state as the main notification center. Existing dismissal/clear animations and recording card remain available.
- Snap feedback uses the existing WindowLoader lifecycle, rather than a generic visual loader.

## Not implemented yet
Full visual redesign of all remaining panels/apps, application-internal document/tab restoration, complete Rust daemon migration, rendering profiling and full regression testing. No dedicated performance inspector. No replacement overview.

## Test safely
The standalone visual sandbox uses Qt Quick and Qt Quick Controls only, with simulated colors and controls. It does not load the shell root, acquire notification ownership or alter your configuration. From the clone, run `bash preview/run.sh`. This is a visual preview, not a full-shell integration test.

Clone this branch into a separate directory. Do not run bootstrap.sh or install.sh on your daily host. Do not run a second full shell on the same compositor and D-Bus session: notification ownership, layer surfaces, home-relative paths, IPC and system integrations can conflict. Full-shell testing requires a disposable VM (or a dedicated isolated test session with separate home and system services). Install in the disposable VM only. The benchmark can be run on the existing machine without installing the branch:
```sh
python3 benchmarks/sample.py --seconds 30 > alloy-sample.csv
```
Use matched workloads and record PSS + SwapPss alongside RSS; missing values indicate inaccessible memory data or a new PID.

See [the consolidated acceptance sequence](alloy-acceptance.md) for one full test pass and the benchmark comparison tool.

## Acceptance before merging
Verify the original launcher and bar arrangement, exact workspace overview, fonts, settings compatibility, controls and notifications (including DND, grouping, clear and reload), widget drag/resize, color modes and contrast. Compare CPU and memory on matching desktop workloads and test lock/authentication separately. The source edits have not been run in Hyprland here.

## State protection
Notification archive data is stored under XDG_STATE_HOME (or ~/.local/state) in a private atomic file, not in the repository. New preferences writes use private temporary files. These are local plaintext files, not encrypted storage.

## Automated checks
`bash scripts/check-alloy.sh` runs Python unit tests and AST parsing, Rust unit tests, preview shell syntax validation, and a protected-file diff against the original main commit. GitHub Actions runs the same checks on the Alloy branch. These checks do not exercise Quickshell or Hyprland; the full desktop must still be verified in isolation. CI results must be inspected before declaring the branch tested.

## QML parser correction
The first parser run caught an inline comment that swallowed a closing brace in SettingsHomePage.qml. The static artwork bindings were corrected, and the check remains mandatory rather than suppressing the error.

The import validator assembles the standalone greeter using its existing build.sh before checking its generated relative imports. Session restoration tracks successful launch requests and prevents multiple placements of the same window address.

Native library CI caught and corrected a crate-level documentation comment placed after a module declaration. Compilation and ABI tests remain mandatory.
