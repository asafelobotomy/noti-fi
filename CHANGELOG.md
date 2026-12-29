# Changelog

## 0.33.8

- A malformed message from another program can no longer cut noti-fi off from D-Bus (security update of the zbus library).

## 0.33.7

- The files that build and check noti-fi are updated. Nothing changes in how it looks or works.

## 0.33.6

- **A notification can't make its popup contact a web address.** Only complete picture tags were taken out of a notification's text. One that never ended was still read, and the picture it named was fetched. The app's window now shows names and sites from notifications as plain text everywhere too, tooltips and lists included.

## 0.33.5

- **The selected rule can be read.** Its text was light on light blue.
- The picked choice in a row of buttons, such as a notification's corner or size, stands out from the others.

## 0.33.4

- Two of the libraries noti-fi is built on are updated (the tray icon and logging). Nothing looks or works differently.

## 0.33.3

- **Scroll bars are thin and stay where you can see them.** Every list shows a thin scroll bar while there is more than fits, in uQ's colours and with room of its own, so it never covers a row. Settings › Look and layouts › Windows in uQ sets how wide it is and whether it hides until you scroll (uQ 0.3.112 or newer). The notification center has one now as well.

## 0.33.2

- Every problem this app can report has a way out in uQ's Settings › Problems: a button that fixes it, a page to open or a command to copy. A crash record can be read only by you.
- noti-fi waits when another program shows notifications, and takes over when that one stops. It used to give up after five tries and stay off, for example when uQ's bar had stepped in while noti-fi restarted.
- When it waits, uQ says which program is in the way and what to do about it.

## 0.33.1

- **A preview of a window no longer counts as sharing your screen** on Hyprland. Pictures of windows in uQ's overview, Alt+Tab or a taskbar held notifications back for a moment. A window you really share through a browser or call still does.

## 0.33.0

- **Changed settings stand out.** On noti-fi's page in uQ Settings, a setting that isn't at its default is tinted, and a button beside it says what the default is and puts it back.

## 0.32.0

Every animation reviewed on 60 fps recordings, and the ones that were slow, broken or missing redone:

- **Closing a notification is one movement.** The popup fades out while its neighbours close the gap, in about 0.2 s. Before, it vanished at once, then the others moved in two steps over half a second and were cut off on the way.
- **Popups arrive cleanly.** They fade as they slide, from the screen edge their place is on, and are no longer cut off at the window's side. Top and bottom centre slide down and up instead of sideways.
- **Stacks open, close and grow smoothly.** A new notification slides onto the front of its pile, and the heading stays put when the first one is dismissed.
- **Pills turn into cards without a see-through flash**, doubled text or cutting into the popup next to them.
- **Popups at the bottom and middle of the screen no longer jump** for a frame when one arrives or leaves. The `center` place is in the centre again; it had moved to the right edge.
- **The notification list opens and closes with a fade**, stays on its edge as notifications arrive, and moves its rows when one goes. The keyboard selection survives opening a stack, and Delete moves on to the next row.
- **Volume, brightness and Do not disturb** slide in from their edge; the bar starts at the level being shown, not the last one.
- **The countdown is smooth and says when it waits:** it dims while the pointer holds a popup open. With no countdown shown, the daemon no longer redraws for it.
- **uQ's Reduce motion is followed**, and `theme.motion: "none"` now covers closing, stacks, pills, the list and the volume popup too.
- The download heatmap takes its colours from the theme, so it reads on light ones.

## 0.31.0

- **The last two mouse-only spots have keyboard paths:**
  - **P in the notification list plays a notification's audio or video clip** (in the default player), for notifications a rule gives a player. The clip is kept with the notification in the history.
  - **Settings › Appearance › "show the graph as soon as the popup opens"** (`transfer.open`, off by default) shows a download's rate graph without a click, drawn as **Graph shown as** says. A graph opened this way doesn't hold the popup open; one opened by hand still does.

## 0.30.0

- **Every click has a keyboard path.** A mouse alone, a keyboard alone and a controller alone (which uQ turns into arrows, Return, Escape and Tab) now do the same things:
  - In the notification list, **Delete on an app's heading clears that app** (its **Clear** button), as Enter there already closed the stack (**Show less**).
  - In the settings window, Tab reaches the colour swatches and, while a group is selected, the nine places on the zone map; Return or Space picks one. A History row takes Tab, and Return, Enter or Space opens and closes it. Each shows uQ's focus ring.
- CI: uQ's uq-nav kit (`scripts/check-uq-nav.sh`) fails the build on a click target the keyboard can't reach. Popups never take the keyboard, so their clicks are marked with the list's keys that do the same; a media clip's Play and a transfer's graph stay popup-only for now.

## 0.29.0

- **Stacks point away from the nearest edge.** A collapsed stack's pile of cards now peeks out on the side away from the screen edge its zone is closest to: down from the top, up from the bottom, inwards from the middle of a side. A free zone measures its distance to each edge.

## 0.28.1

- **Settings page looks like uQ's own.** An icon on every setting row in its uQ Settings page, and the page laid out like uQ's own.

## 0.28.0

Three ideas taken from how macOS shows notifications:

- **The list stacks each app's notifications.** In the notification list, an app with more than one notification in a group shows its newest, with the others' edges peeking out below and "N more". A click (or Enter) opens the stack under a heading with **Show less** and **Clear**; the stack's × clears all of it. Groups still fold away from their heading.
- **Options for the rest of the buttons.** A popup with more than three buttons shows View, the app's first button and **Options**, which opens the others as a list in the card. The card stays open while the list is open.
- **When it arrived.** A popup's app line ends with "now", "4 min" and so on, as the list's rows already did. A replaced notification counts as new.
- Release: merging a release PR starts the release build again (the tag job now passes the tag to it).

## 0.27.5

- **Pills keep their buttons in view.** A pill's title had no limit on its width, so a long title (a browser's "@someone liked your video…", a group chat's name) pushed View, the close button and a stack's "3+" off the end of the pill, where they were cut off. Now the words take only the room the buttons leave, as a macOS banner does: the title is cut short with "…", and the start of the text shows only when there is room for a few words of it. App names take at most a quarter of the pill.
- **Popup buttons never clip their labels.** A button grows with the font size, and a label longer than the popup is cut short with "…".

## 0.27.4

- **View starts an app on the session bus.** notifd's Quickshell runs on its own private bus, and an app that View started (a notification with no "default" action, from an app with no window open) inherited that bus. It then found no tray, no desktop portal and none of its own services: Hauler, for one, logged "SNI unavailable" and "Failed to register with host portal" and never got its tray icon. `notify serve` now hands Quickshell the session bus's address, and View starts apps with it (and with the session's own `QT_LOGGING_RULES`).
- **No portal warning from notifd at login.** Qt registers every app with the desktop portal; on notifd's private bus there is none by design, so that warning is turned off for notifd's Quickshell.
- **`view` on the control socket**, as on `qs ipc call notifd`: what the View button does.

## 0.27.3

- **On uQ, `notify portal` and `takeover` leave portal routing to uQ.** uQ routes the Notification portal itself (its own `uq-portals.conf`, or a `uqd.portal` that serves Notification), so in a uQ session noti-fi writes no routing file and no longer needs xdg-desktop-portal-gtk. A `~/.config/xdg-desktop-portal/uq-portals.conf` left by an older noti-fi is removed, because it would hide uQ's. `takeover` records no portal file there, so `restore` has nothing to undo. Elsewhere nothing changes.
- **`notify portal` says who serves Notification.** Every run ends with "Notification is served by …", worked out the way xdg-desktop-portal does it (`XDG_DESKTOP_PORTAL_DIR` is honoured). On uQ, `notify doctor` reports that uQ routes notifications to uqd instead of asking you to run `notify portal`.

## 0.27.2

- **Popups follow uQ's theme on older installs.** noti-fi 0.18.1 and older wrote the daemon's six stock colours into `rules.json`, and a colour there wins over the desktop's theme, so on those installs popups and the list kept the same colours through every theme change. `notify serve` now removes each of those colours that still has its stock value (keeping `rules.json.bak`); a colour you chose is kept. Without uQ nothing looks different.
- **serde_json 1.0.157**, which fixes RUSTSEC-2026-0649 and RUSTSEC-2026-0650.
- uQ kits and shared checks updated to uQ 0.3.85 (uq-theme 1.2.0).

## 0.27.1

- **Updates download through Hauler.** When Hauler 0.3.0 or newer is installed, `notify upgrade` and the panel's update fetch the release archive with `hauler curl`, so it shows in Hauler's list as from noti-fi (with Hauler's "From other apps" setting on; otherwise `hauler curl` runs curl itself). The `.sha256` check is unchanged. `NOTI_FI_HAULER=` (empty) turns this off.

## 0.27.0

- **Notifications make a sound that fits them.** The popup sound used to be off unless you typed a sound name. Now the default ("Matches the notification") picks by the notification: urgent ones, emails, calls, devices, finished or failed downloads and network changes each have their own sound, and everything else plays the new-message sound. An app's own sound-name or sound-file still wins, suppress-sound still silences, and the switch still turns it all off. You can still pick one sound for every popup.
- **On uQ, sounds follow Settings › Sound › Sounds.** Named sounds play through `uqctl sound play`, so uQ's chosen pack, loudness and group switches decide what you hear (the Notifications group off means no popup sound). Elsewhere canberra-gtk-play plays them as before.
- **The sound preview matches what plays.** The panel's ▶ and the daemon now agree: the default plays the new-message sound in both, through uQ where it is installed.
- **uQ Settings' noti-fi page picks the sound from a list** (Matches the notification, Message, Email, Information, Bell, Done) instead of a text box.

## 0.26.6

- **Logging out no longer leaves a noti-fi error in uQ Settings › Problems.** When the compositor closed, Quickshell stopped and `notify serve` logged NOTIFI-009 ("A noti-fi service stopped on an error") and exited 1, so systemd marked notifd failed after every logout and shutdown. When the Wayland compositor no longer answers, notifd now stops with an info line and exit 3, which its unit counts as a clean stop and doesn't restart. Quickshell stopping while the compositor is still there is NOTIFI-009 as before. The unit is rewritten on the next update.

## 0.26.5

- **View on a Telegram notification goes to Telegram.** Telegram's desktop id is `org.telegram.desktop`, which ends in `.desktop`, and noti-fi cut that off before looking the app up, so View found neither its window (class `org.telegram.desktop`) nor its launcher. Names are now tried as written and without `.desktop`.

## 0.26.4

- Errors, codes and ids have a Copy to clipboard icon beside them that copies exactly what they say (uQ's uq-copy kit).

## 0.26.3

- `notify-panel --version` and `--help` answer on the terminal. Without a display they used to abort before printing anything.
- `noti-fi-bin` keeps its licence under `/usr/share/licenses/noti-fi-bin` (uQ's shared -bin packaging).

## 0.26.2

- **The mouse wheel only scrolls.** In the panel, scrolling a page with the pointer passing over a drop-down box, slider or number box changed that setting. The wheel now scrolls the page and never changes a control (uQ's `uq-wheel` kit, pinned in `uq/native.toml`). An open drop-down list still scrolls. The Notifications page in uQ Settings gets the same fix with uQ 0.3.65.

## 0.26.1

- **The countdown line no longer underlines a pill's text.** With popups as pills and the time left shown as a line, the line was drawn 4 px above the pill's bottom edge, straight under the words, where it looked like an underline. It now lies on the pill's bottom edge, a little thinner, and runs between the round ends. A download's progress line on a pill sits in the same place. Full cards are unchanged.

## 0.26.0

- **A stack is one pile.** A collapsed stack shows the edges of up to three cards behind its front popup, and a count with a plus ("4+"). It works the same for full cards and for slim pills.
- **An X closes the whole stack, unread.** The X on a collapsed stack (on a pill, its close button) closes every notification in it at once and leaves them unread in the notification list. **Clear all** on an opened stack does the same.
- **An opened stack shows its newest five.** Clicking a stack opens it as a list of its five newest notifications (it used to follow "Popups at once"); the mouse wheel scrolls through the rest, and the header says which ones are in view.
- **Open all for stacks of pills.** When popups are pills, an opened stack's header has **Open all**, which shows every pill in it as its full card, and **Pills** to go back. A new setting, "Open a stack of pills as full cards" (`theme.stackOpenPills`, off by default), makes an opened stack start with full cards. It is under Appearance › Shape and layout in uQ Settings, on the panel's Appearance page and in `notify config`.
- `notify` control: the `stack` call takes `full` (Open all / Pills), and `clear` leaves the notifications unread.

## 0.25.1

- **No more Python.** Screen-share detection for automatic Do Not Disturb (on Plasma) is now `notify share-watch`, built into noti-fi, instead of a Python script, so the package no longer needs `python`. It works the same way: it follows `pw-dump --monitor` and reports the programs reading KWin's screen captures as they start and stop.
- Smaller, faster release builds (thin LTO, one codegen unit).

## 0.25.0

- **Popups from the same app stack by default.** When an app (or a site, or one kind of notification from an app) sends several notifications, they now share one place on the screen as a pile with a count, instead of each taking a place of its own and pushing the rest off screen. Click the stack to open it (the newest shown first, the mouse wheel scrolls through the rest), click its header to fold it again, or clear them all at once. Notifications of a group still stack under the group's name. To have every notification on its own again, turn off **Stack popups from the same app** (uQ Settings › Notifications › Popups, the panel's Appearance page) or run `notify config set theme.stack off`. A rule or a group can still say `"stack": false` (or `true`) for itself.

## 0.24.1

- **Settings and state files are written the same safe way everywhere.** The `notify` command, the panel and the daemon's helpers each had their own code for writing a file in one step, finding a program on `PATH`, finding the config and data folders and decoding `file://` paths. They now share uQ's `uq-fs` kit (the new `notify-fs` crate, pinned in `uq/native.toml`). A file is written to a temporary file beside it, flushed to disk and renamed over the old one, so a crash or a full disk leaves the old file whole. Nothing changes in how noti-fi looks or behaves.

## 0.24.0

- **The Notifications page of uQ Settings is laid out by what you want to change.** The one long Preferences tab of text boxes is gone. There are now seven tabs: Overview, Quiet, **Popups** (where they show, how long and how many, sound), **Appearance** (shape and layout, motion and time left, colours, text and corners), History (with the notification list's settings), Rules and Health. Every setting has the control that fits it: a switch, a list of named choices, a number box with its unit (a popup's time is in seconds, not milliseconds), a slider for opacity, tick boxes for the time-left indicator, and a colour swatch that opens a colour picker. **Show samples** on the Popups and Appearance tabs shows real sample popups with the settings as they are.
- **Where each group's popups show is a setting.** "Where popups show" has a row per group with the nine places on the screen. `notify config set zones.<group>.anchor <place>` does the same from a terminal, and `notify config show` lists the rows.
- **Three new appearance settings.** *Spacing* (`theme.density`: `comfortable` or `compact`; compact uses a smaller icon and less room around the text), *Lines of text* (`theme.bodyLines`, 0 to 10, default 4: how much of a notification's text a popup shows; 0 shows the title only) and *A popup arrives by* (`theme.motion`: `slide`, `fade` or `none`). All three are in uQ Settings, the panel's Appearance page and `notify config`.
- **Settings left to uQ's theme show the theme's value.** The colours, font, text size and corner radius showed noti-fi's own defaults even while popups followed the theme. They now show what the popups really use, and Reset shows only on a setting you changed.
- **A setting changed while popups are on screen redraws them.** A change of shape, spacing or colour used to reach only the next popup.
- Fixed: `notify config reset` refused every switch (`sound.enabled`, `history.persist`, `dnd.allowCritical`, `autoDnd.*`) with "'' is not true or false".
- Fixed: a change made while sample popups were showing was undone when the samples ended.
- Fixed: a popup whose icon name is not in the icon theme drew a magenta checkerboard; it now shows no icon.
- Fixed: `center.anchor` offered `free`, which the daemon refuses. Turning "Keep after restart" on or off is saved at once, not at the next notification.
- The page's rows line up: hints sit under their labels, the counts on Overview and the verdict on Rules are rows of their own, and the history list names a group by its label.

## 0.23.1

- **No more coloured bar on the left of a notification.** The bar in the group's colour beside every popup (card and pill), beside the rows of the notification list and in the panel's preview is gone. A popup is now exactly as wide as its width setting (the bar took 7 pixels of it). The group still shows in the colour of the app's name, the hover outline and the time-left indicator.

## 0.23.0

- **Popups can be slim pills.** A new setting, "Show popups as" (`theme.popupStyle`: `card` or `pill`), draws a popup as one slim line instead of the full card: the icon, the app, the title, **View** when the notification has somewhere to go, and a close button. A stack's count, a High or Urgent mark, a progress line and the time-left indicator show on the pill too. The card stays the default. A rule or a group can set `popupStyle` of its own, so a chat app can keep its full card (and its reply box) while everything else is a pill.
- **A pill opens into its full card, on hover or on click.** "A pill opens on" (`theme.pillExpand`): with `hover` (the default) the card opens when the pointer rests on the pill and becomes a pill again shortly after the pointer leaves; a pointer that only crosses a pill opens nothing, and a card in use (pinned, a reply being typed, a player or graph open) stays open. With `click`, a click on the pill opens the card (a chevron on the pill says so) and a **Show less** button beside Pin makes it a pill again. The time left waits while the pointer is on the pill, as it does on the card.
- **A click still never goes to the source.** In `hover` a click closes the notification, as on the card. In `click` the click on a pill opens the card instead, so the pill's close button is the way to close it there; once the card is open a click closes it as before. View stays the only way to the source.
- Both settings are on the Notifications page of uQ Settings (Preferences, "Popup shape"), in the panel's Appearance page, and in `notify config set`. The card opens with uQ's popup motion (140 ms, from 96% of its size, from the edge the pill sits on).

## 0.22.0

- **A click on a notification closes it, and nothing else.** Since 0.21.0 a click on a popup also ran the app's click action, so closing a browser or chat notification with a click jumped to its tab or window. A click now only closes the popup again (a collapsed stack still opens), and a click on a notification in the list only marks it read.
- **View goes to the source.** Every notification that has somewhere to go shows a **View** button first, in its popup and in the notification list. It runs the app's own click action (the freedesktop `default` action: a browser opens the page's tab, a chat app the conversation) and brings the app's window forward. When the app sent no click action, View focuses the app's window, or starts the app when it has none open. Only a notification with no installed app behind it (a script's `notify-send`) has no View.
- **Buttons checked over.** A button without a label is no longer shown as an empty box in a popup (the list already left it out); two buttons with the same label are shown once; an app's own "View" button stands in for ours. A finished copy or move had two buttons that both opened the folder (the hidden click action and **Open folder**): it now has **View** alone. Popup buttons are announced as buttons to screen readers.

## 0.21.11

- **One web notification is one popup again.** When a site shows the same notification several times in a burst (a backlog of push messages arriving together, or a tag shown again before the first was answered), Chromium-based browsers such as Brave send each as a new notification, keep only the last one's id and delete the others' icon files. notifd then showed a stack of identical popups, the older ones with a magenta checkerboard icon, and the browser never closed them. `notify serve` now sends a repeat that the same program sent within 2 s, with the same title, text, buttons and site, as a replacement of the first, and answers with the first one's id. Other programs (each `notify-send` is its own) and different text are never merged.
- A popup whose icon file is gone (a browser deleted it) shows no icon instead of the checkerboard.

## 0.21.10

- **Upgrading noti-fi with pacman or the AUR now updates the daemon.** A package upgrade replaced `notify` and the panel but not notifd's own files in `~/.local/share/notifd`, so notifd kept running the files of the version that first installed it (fixes such as 0.21.6's crash fix and 0.21.9's theme following never reached it). `notify serve` now replaces them with its own version's before Quickshell starts, keeping the old ones in `~/.local/share/notifd.prev` as `notify update` does, and records the version in `.noti-fi-version`. Files a version put there on purpose (`notify update --payload` from a checkout) are kept until another version starts. `notify doctor` (and uQ Settings' check-up) says when the daemon files are from another version; `NOTIFI-016` if they could not be replaced.

## 0.21.9

- **The panel follows the uQ theme through uQ's shared code.** The panel's KDE colour-scheme following (`cpp/theme.cpp`) is now uQ's uq-theme 1.1.0 `uqkdetheme` module, the same one hauler uses, instead of a copy of its own; behaviour is unchanged. CI checks every vendored uQ kit with uQ's single `scripts/check-uq-native.sh` and `uq/native.toml`, replacing the two diag check scripts.

## 0.21.8

- **noti-fi's problems show in uQ.** noti-fi uses uQ's shared uq-diag module (`crates/notify-diag`, uq-diag 1.0.1). `notify serve`, `notify jobs` and the panel log in uQ's format, so the journal files warnings as warnings, and their warnings and errors have codes (`NOTIFI-001` to `NOTIFI-015`, including notifd's own: rules.json rejected, state not saved, a notification shown plainly) that `uqctl explain`, `uqctl log` (which reads `notifd.service` and `notifd-jobs.service`) and uQ 0.3.35's Settings › Problems explain in plain words from `/usr/share/uq/diag/noti-fi.toml`. A panic in `notify` or the panel leaves a crash record there with a report to copy. CI checks the vendored copy and that the codes and the list agree.

## 0.21.7

- Ships the notifd crash fix from 0.21.6, whose release build stopped on a test before publishing (0.21.6 was never published).
- **A uQ theme that appears together with its folder is picked up at once.** A change in uQ's theme folder can arrive while the new tokens file is still being written; notifd now reads it once more 400 ms later instead of leaving it to the 30 s re-read.
- The theme test says what notifd had when it fails.

## 0.21.6

- **notifd no longer crashes on some notifications.** When an app sent a theme icon name as the notification's picture (Thunderbird, software updaters, lock-screen notices and others do), the large picture and the small icon both loaded that icon at once, one of them on Qt's image reader thread. Quickshell's icon provider is not safe off the GUI thread, so the two loads could corrupt each other and crash notifd (segfault or abort in `QIcon::pixmap`). The large picture now only shows real pictures (a file or the notification's own image data); a theme icon stays the small icon.

## 0.21.5

- **Badges, pills and the OSD follow the theme radius.** The Urgent/High and Pin badges, the graph's mode buttons, a stack's header and back cards, the "+N more" pill and the volume/brightness OSD round to uQ's radius (controls: radius minus 2, capped at a pill) instead of fixed 6 to 26 px. The panel's popup preview draws the configured radius too.

- **Less idle work:** automatic Do Not Disturb's 4-second keep-alive check no longer runs when both its triggers (full screen, screen sharing) are off. Turning a trigger off now also stops the KWin full-screen watcher.
- CI enforces `cargo fmt` (house style in `rustfmt.toml`) and `cargo clippy -D warnings`; the code is formatted and lint-clean. No change in behaviour.

## 0.21.4

- The panel follows the uQ theme live: colours, icons and font change with uQ's theme without reopening it (it kept the colours it started with). Nothing changes outside uQ.
- `notify doctor` no longer says another program owns notifications when nothing does; it names the owner when there is one and says how to install the takeover.

## 0.21.3

- Dependency updates: rusqlite 0.43 and jiff 1.0 (no change in behaviour).

## 0.21.2

- **The group-colour stripe sits beside the card.** On popups and Center rows the coloured bar on the left no longer draws over the card's border and rounded corner; it is its own bar just outside the card edge.

## 0.21.1

- **Controls follow the theme radius.** Buttons, the reply box and Center rows round to uQ's radius minus 2, like uQ's own controls, instead of a fixed 6 or 8.
- **Less idle work:** notifd no longer re-reads uQ's theme file every 2 s. It follows the file and its folder for changes and keeps a 30 s read as a safety net, so a theme change still shows at once.

## 0.21.0

- chrono (flagged unmaintained, RUSTSEC-2026-0543) is replaced by jiff for the few local-time stamps the CLI prints.

- **Website rules now work for Chromium browsers (Brave, Chrome, Chromium):** `notify serve` now advertises the `x-kde-origin-name` capability. Without it a browser folds the site into the notification text instead of sending it as the origin hint, so a rule matching a site's `origin` never matched and its notifications fell through to the default group (Personal). Restart the browser after updating, since it reads the capabilities once.

- **Clicking a popup runs the app's default action:** a notification's own click action (the freedesktop `default` action) now runs when you click its popup, and the app's window is brought forward like after a button. A browser notification opens or focuses the page's tab; a chat app opens the conversation. The `default` action is no longer shown as a button (Chromium sent it as "Activate"). Clicking still dismisses the popup; a collapsed stack still just opens.
- **Pictures in browser notifications:** `notify serve` now advertises `body-images`, so Brave, Chrome and Chromium send the large picture of a notification (the web `image` option) as a local file in the body. The proxy takes that `<img>` out of the text (history and rules see only the words) and passes the path to the popup, which shows it as the large picture (Appearance: pictures). Only local files are used; any other `<img>` is dropped and never fetched. Restart the browser after updating.

## 0.20.0

- **A rebuilt Notifications page in uQ Settings (needs uq_api 3):** six tabs laid out like uQ's own pages. Overview: Do Not Disturb, focus mode, counts of what is on screen and unread, and a test notification. Quiet: a switch per group, automatic Do Not Disturb, urgent notifications. History: how much is kept, and the recent notifications by app (with its icon), group, time and why it was held back, filterable to what was held back; the notification's words are never read. Clear history first shows how many notifications would go, by app. Rules: their names, and the verdict of `notify rules`. Health: the `notify doctor` check-up grouped by area, and update checks and installs with a progress bar. Preferences: every setting `notify config` lists (popup timing and size, sound, colours, font, the list and transfer chart), followed live from `rules.json`, each row showing the daemon's own refusal and a Reset. Skeleton bars show while something loads.
- **`notify config`:** `notify config show [--json]` lists every scalar setting in `rules.json` that the panel edits, with its type, default, current value and, for a few, the choices; it reads the file, so it works while notifd is stopped. `notify config set <key> <value>` and `notify config reset <key>` change one after notifd has validated the result, the same atomic, conflict-checked save as `notify set` (which stays). `--dry-run` says what would change (with `--json`: one plan document `{summary, changes, would_refuse, reason}`).
- **Dry runs for the page's confirmations:** `notify history --clear --dry-run` says how many notifications would go, by app (with `--json`: a plan plus `would_remove`, `oldest`, `newest`), and `notify upgrade --plan --json` says what `--apply` would replace, or why it would refuse (a package install). `notify history --no-text` leaves every title and text out.

## 0.19.1

- **Fixed: a popup's View or Open button didn't bring the app's window forward on Hyprland.** The app's own request to be raised carries no activation token (notifd has none to pass on), so Hyprland ignored it. After a button runs, notifd now finds the app's window and focuses it. It matches the window class against the notification's desktop entry, app name and icon, and against the desktop file's `StartupWMClass` and command, so apps whose class differs from their name are found. The focus goes out as the Lua dispatcher (`hl.dsp.focus`, as uQ's own config needs), with the older `focuswindow` as a fallback.
- **Fixed: `notify takeover --now` on uQ rolled back.** uQ's shell is a Quickshell, so the check counted it as notifd and printed no warning; and when uQ held the notification name, the takeover waited only 10 s for uQ to hand it over. notifd is now told apart from uQ by its systemd unit, and when another program holds the name the takeover says who and waits up to 45 s (uQ from 0.3.0-rc.3 hands over within about 3 s; rc.2 can take 30 s).
- **Fixed: the System page talked about Plasma on Hyprland.** Outside Plasma, Restore reads "Hand notifications back to the desktop", and Take over no longer warns that the Plasma shell restarts.

## 0.19.0

- **`notify settings` and `notify set`:** `notify settings --json` prints what the daemon runs for history, urgent-through-Do-Not-Disturb and automatic Do Not Disturb, plus the names of your rules and the zones' labels (no notification text). `notify set <key> <value>` changes one of `history.limit` (50, 100, 200, 500, 1000), `history.persist`, `dnd.allowCritical`, `autoDnd.fullscreen` and `autoDnd.screenShare` (on or off). It edits `rules.json` through the panel's own draft and atomic save, after the running daemon has validated the result: a refusal, an error already in the file or a hand edit in the meantime leaves it untouched. A desktop's settings page can use both without the panel. `notify-cli` now depends on `notify-panel-core` (no new crates).

- **A Notifications page for uQ Settings:** with uQ 0.3 or newer installed, Settings shows noti-fi under Apps: Do Not Disturb, focus mode, a mute switch per group, automatic Do Not Disturb (full screen, screen sharing), how much history to keep and whether it survives a restart, letting urgent notifications through Do Not Disturb, clearing the history (asked first), the names of your rules (edit them in noti-fi's own app, one button away) and an Open noti-fi button. It follows `state.json` and `rules.json`, so it updates when anything else changes them, shows no notification text, and says so when noti-fi isn't running. The page lives in `uq/pages/noti-fi/`; the package (`optdepends=uq`) and `PREFIX=/usr ./install.sh` install it to `/usr/share/uq/settings/pages/noti-fi/` (a `~/.local` install doesn't: uQ reads pages from `/usr/share/uq` only). `install.sh` also learns `DESTDIR`. CI has a `uq` job: Node and QML tests of the page, a packaging check and uQ's own `uqctl integrations check`.

- **SQLite advisory fixed rather than ignored:** rusqlite 0.41 (libsqlite3-sys 0.39) is outside RUSTSEC-2026-0459's range, so `deny.toml` no longer needs the exception. Building now needs Rust 1.89 (was 1.85).

- **Fixed: uQ's theme didn't reach noti-fi on a stock install.** The `rules.json` that `notify takeover` writes set the six theme colours explicitly, and settings in `rules.json` win over a desktop's tokens, so `theme.tokens: "auto"` never showed uQ's colours. The shipped file now leaves them out; the daemon's defaults are the same colours, so nothing changes without uQ. An existing `rules.json` keeps its colours: remove `card`, `border`, `text`, `subtext`, `button` and `buttonHover` from its `theme` to follow uQ.

## 0.18.1

- **Audit fixes (daemon):** while the screen is shared, popups also hide their button labels and the reply hint, and the socket's `history` and `notification`/`updated` events carry no title or text (`hidden: true`). A replaced notification's history entry now follows it (shown or held, urgency, icon, and unread again), and only this run's entries are matched by id (ids restart with notifd). The list's keys act only while the list has focus, and a button of a notification its app just closed no longer fails. Turning screen-share or full-screen holding back on during a share applies at once. The PipeWire watcher no longer leaves `pw-dump`/`python3` behind. Theme tokens accept only `#rgb`/`#rrggbb`; `theme.tokens` also takes `"off"`. History caps titles at 300 characters; sound names cannot start with "-"; an app called "constructor" no longer breaks the seen-apps count; a rule's `silent` must be true or false.
- **Audit fixes (`notify serve`, CLI, job bridge):** Quickshell and the private bus are stopped on every failed start; stale `notifd-bus-*` folders are swept; it refuses to run without `XDG_RUNTIME_DIR`; a dead helper thread stops it (so systemd restarts it) instead of silently dropping signals; inhibitions are retried until notifd takes them. The job bridge forgets its notification ids when notifd restarts. `restore` removes a KWin script that never loaded and carries on past a shortcut it cannot remove. `notify upgrade` and the pre-flight test daemon use private folders (not `/tmp`); Brave backups are private; downloads are capped at 300 MB. `notify rules` (without a daemon) now refuses what notifd refuses. `doctor` checks for `pw-dump` and `python3`.
- **Audit fixes (panel):** says when a focus mode holds notifications; the tray tooltip names full-screen, sharing and app holds; Save no longer stays disabled after notifd restarts mid-edit; History opens the right row after a restart; new controls for corners, following uQ's theme, the list's nine positions and "focused monitor"; app and check text is plain text everywhere.
- **Packaging, CI, tests:** the PKGBUILD depends on `dbus`, `pipewire` and `python` (and no longer on `git`, with a `prepare()` that fetches crates); CI runs the `notify-update` and `notify-bus` unit tests and `--test lifecycle`; the `version` test also checks the PKGBUILD, metainfo and changelog; the CLI smoke test uses a private bus and home; the schema checker knows maximums and lengths; the schema accepts `group` in focus modes; the QML tests fail in CI if their runner is missing.

- **AUR-ready package:** each release also uploads a source archive (`noti-fi-<version>.tar.gz`) with its checksum, and the PKGBUILD builds from it. The release's `aur` artifact holds the PKGBUILD with the real checksum and a `.SRCINFO`, ready to push to the AUR.

- **Fixed: hovering a taskbar entry hid notifications.** Plasma draws its window previews from short-lived KWin captures read by plasmashell, which counted as screen sharing. Captures read by plasmashell no longer count, nor does a capture stream nobody reads (KDE's remote-control sessions keep an idle one open). Checked live by hovering taskbar entries.

- **Who is capturing the screen:** the screen-share watch now names the programs reading KWin's capture (`sharingBy` in `status`), and `autoDnd.ignoreCaptureBy` lists programs whose captures do not count as sharing. Found because Claude's computer use (`kwin-portal-bridge`) captures the screen and so hid notifications, which looked like another app's doing.

- **Hyprland: screen sharing and full screen hold popups.** notifd follows Hyprland's own events (`HyprlandWatch.qml`, which also gives the focused monitor): a screen capture counts as sharing (text hidden, popups held) until 1.5 s after its last frame, and a full-screen window (not a maximised one) holds popups as the KWin script does on Plasma. Tested on a real Hyprland with `wf-recorder` and a full-screen terminal.
- **The notification list from the keyboard:** arrow keys, Home/End and PageUp/PageDown move; Enter or Space opens a notification or folds a group; Delete removes one; 1-9 press its buttons; Tab reaches the header buttons (Enter presses them). Tested with real key presses on Hyprland (`wtype`) and in `tst_centernav.qml`.

- **Dependencies:** rusqlite 0.40 and sha2 0.11 (the newest that build with Rust 1.85); GitHub Actions checkout 7, cache 6, upload-artifact 7, download-artifact 8 (Dependabot's updates, taken on main in one tested change).
- **Hygiene:** the command-line definitions moved from `main.rs` (399 lines) to `cli.rs`, and a popup's buttons from `Popup.qml` (400) to `PopupButtons.qml`, so neither sits at the line limit; Python bytecode is no longer committed; the README lists every daemon file, crate and test suite.

## 0.18.0

- **Screen sharing is seen at once:** notifd now follows PipeWire as it changes (`pw-dump --monitor`) instead of checking every 4 s, and KDE's screen-share portal's "Screen sharing in progress" inhibition counts as sharing too, so a notification arriving as a share starts no longer shows its text.
- **One notifd at a time:** `notify serve` refuses to start while another notifd answers on the control socket (a second one used to take the socket's path and leave the running one unreachable).
- **Hyprland, tested for real:** `tests/hyprland/run.sh` runs notifd behind `notify serve` in a nested Hyprland (0.56) in a container: the focused monitor, `"screen": "focused"`, the level OSD and unplugging a monitor. `status` gains `screens` (`{popups, osd, focused}`).
- **Fixed:** a binding-loop warning from the OSD window.

- **Notification center:** a left click on the tray icon opens a list of recent notifications next to the tray, under each group's heading in its colour (fold a group into a stack with a click on its heading). **Mark all read** and **Clear all** at the top; click one to mark it read, × to forget it. Escape or a click elsewhere closes it. Its corner is `center.anchor` (default bottom-right), also on the panel's Appearance page.
- **Hyprland and other desktops:** outside KDE (or with `notify takeover --plain`) notifd installs as a plain user service of the graphical session, with no Plasma takeover, fallback or KWin script; `restore` and `update` follow. `"screen": "focused"` puts popups and the list on Hyprland's focused monitor.
- **For desktop shells (uQ):** the socket greeting has `name: "notifd"`; `state` gains `sharing` and `latest` (`{id, t, appName, appIcon, summary, read}`, no title while sharing); a new `osd` command draws a volume, mic or brightness level. The OSD and the confirmation pill appear on Hyprland's focused monitor, and every window picks another screen when its monitor is unplugged.
- **Design tokens:** `theme.tokens` ("auto" = uQ's `~/.local/state/uq/theme/tokens.json` when present, a path, or "" for none) gives the theme its colours, corner radius (new `theme.radius`) and font; your own `theme` settings win. Read every 2 s so uQ's whole-folder swaps are seen; a broken file keeps the last good tokens.
- **Privacy while sharing:** while the screen is being shared, popups and the notification list show only the app: no title, text, pictures or players.
- **Inhibit:** apps can ask for notifications to be held (`Inhibit`/`UnInhibit` and the `Inhibited` property, Plasma's extension, used for presentations, calls and screen recordings). notifd holds popups like Do Not Disturb while any app does (critical ones still show), and the hold ends when the app lifts it or quits. Quickshell cannot answer these, so `notifd.service` now runs `notify serve` (crate `notify-bus`), which owns the notification name, runs Quickshell on a private bus behind it and passes everything else straight through. `notify update` installs the new unit; status shows `inhibitors`, and `holding` is `inhibited`.
- **Buttons in the notification list:** a popup that times out now stays open for its app (like Plasma), so the list shows its buttons and clicking it does what clicking the popup would. Removing it, **Clear all**, or pressing a button closes it for the app; at most `center.keep` (default 50, 0 = the old behaviour; also on the panel's Appearance page) are kept, oldest closed first. Notifications held by Do Not Disturb or a mute are kept the same way. Protocol: `invoke`, history `live` and `actions`, status `kept`.
- **Keyboard:** `notify center [toggle|open|close]` opens and closes the list; `notify hotkey --center [KEYS]` binds it to a global shortcut (default Meta+N), and the panel's System page can set it up.
- **Unread count on the tray icon:** while anything is unread the icon shows the number on a disc split into the colours of the groups the unread notifications are in. The menu gains **Mark all as read** and **Clear all**; the tooltip lists unread per group. A popup you close yourself counts as read, one that times out does not.
- **Protocol:** `status` has `unread`, `unreadPerZone` and `center`; history entries have `read`; new methods `center`, `markRead`, `removeHistory` (and `qs ipc` `center`, `markAllRead`).
- **Fixed (security): the notification list could load remote images.** Its app line, title and button labels used Qt's automatic text format, which reads HTML-looking text as rich text, and escaped markup (`&lt;img src=…&gt;`) was turned back into tags; a notification could make the list fetch a URL when opened (leaking your IP). Every app-supplied string in the list is now plain text; in the panel, labels that cannot be plain text (buttons, list rows) never contain `<` or `>`. Popups were not affected. The no-fetch test now covers app names, escaped markup, button labels and the list.
- **Fixed: a popup's buttons closed it.** A click on a button also counted as a click on the popup, which dismisses it, so a resident notification (a running copy's **Pause**) vanished instead of turning into **Resume**.
- **Fixed: screen sharing was never detected.** KWin's capture stream names itself only in `node.name`/`media.name` (`kwin_wayland`, `kwin-screencast-…`), which the probe did not read. Checked against a real OBS capture.
- **Fixed:** the panel's launcher names `notify-panel` by its full path when installed to a prefix (such as `~/.local`), which not every launcher has on its PATH.
- **`notify restore`** also removes the global shortcuts `notify hotkey` set up.
- **Cleanup:** the old Python CLI (`legacy/notify-py`), its parity test and the finished planning documents are gone; a new Rust test (`--test lifecycle`) runs takeover, update, portal and restore in a fake home instead. `notify` links the system SQLite instead of building its own. The panel finds its QML files by itself and reads its JSON through one helper; the job bridge reads launchers through `notify-apps`.
- **Daemon:** `shell.qml` (1010 lines) is split into `Config.qml`, `Rows.qml`, `Api.qml`, `Control.qml`, `Preview.qml`, `Sound.qml` and `AutoDnd.qml`; it is now 333 lines and the last file exempt from the 400-line limit is gone. No change in behaviour.

## 0.17.0

- **Dolphin's file operations show again:** copy, move, delete, extract (any KIO job from any KDE app) appear as one notifd popup per job with a live progress bar, speed and time left, **Pause**/**Cancel**, and the result when it ends ("Copied · 10 files, 2.1 GiB · To ~/Downloads", with **Open folder**). Failures stay; cancelled and quick jobs leave nothing. KDE reports these to Plasma's job tracker, not as notifications, so with Plasma's notification applet gone they had nowhere to appear.
- **New `notifd-jobs.service`** (`notify jobs`, crate `notify-jobs`): owns `org.kde.JobViewServer` and `org.kde.kuiserver` (JobViewServer V1 and V2, JobView V2 and V3). It starts before plasmashell, which otherwise claims the names for good. `takeover` installs it, `update` adds it to existing installs (active from the next login), `restore` removes it and restarts plasmashell so Plasma takes job progress back. `status` and `doctor` show who holds the job tracker.

## 0.16.0

- **Groups:**
  - **Zones are now Groups.** Apps and websites belong to a group (Business, Personal, any you create), and the old zone map is now the "Where groups appear on screen" section of the Groups page.
  - **What a group shows:** each group lists its apps and websites as chips. Remove one with ×; add one with "Add app…" (any app, searchable) or "Add website…" (the sites seen in your notifications, or type one).
- **System is locked:**
  - **Always there:** the System group always exists. notifd adds it if the config leaves it out, and it cannot be deleted or renamed.
  - **The system's own notifications always land in System:** the kernel, systemd, power, disks, network, polkit and KWin. No rule can move or silence them, and muting System or a focus mode does not hide them; only Do Not Disturb holds them, and critical ones still pass.
  - **Stock system apps:** they can be taken out of System by adding them to another group, and other apps can be added to it.
- **Rules can apply to a group:**
  - **New condition:** "In group" means every notification in that group (the group decided by the rules that do not test the group). A rule like that changes how the group looks and behaves; it cannot move them to another group.
  - **New template:** "Change how a whole group looks".
  - **Rules still apply to single apps** as before.
- **History, add to a group:**
  - **One click:** opening an entry now offers its group directly.
  - **Keywords:** alongside "from this app", "from this website" and "of this type", you can pick words from the notification ("And mentions: invoice"); title words must be in the title, text words in the text.
  - **Preview:** the preview shows how many recent notifications that would catch.
- **Wording:** "zone" is now "group" across the panel and the tray menu ("Mute a group"). The config file keeps the key `zones`.
- **Daemon:** routing (decide) moved from `shell.qml` into `Route.qml`; a rule's `match` accepts `group`; `notify rules` checks it too.

## 0.15.0

- **Look settings are part of the page:** the "Change how it looks and behaves…" buttons are gone; the look editor sits directly in a rule, an app, a notification type and a zone, under "How it looks and behaves".
- **Preview at the top:** the rule tester is opened with a **Preview** button at the top of the rule editor, and its result shows there, above the rule.
- Fixed a warning: the colour picker's list of swatches clashed with a built-in Qt property.
- **Rule editor order:** name, then how it looks and behaves (so the preview is in view first), then "When a notification matches" and "Then". In a full-screen window "When" and "Then" sit side by side and the rule list takes a third of the width.
- **One sidebar, grouped:** Overview, History · Appearance, Focus modes · Apps, Zones, Rules · General, System. Apps, Zones and Rules are entries of their own (the second side panel is gone). In a medium window the sidebar shows icons only; in a small one it hides behind the menu button.
- Fixed: a zone drop-down could show "(leave to later rules)" or the wrong zone after its list refreshed.
- **Change a notification from History:** click an entry to open it.
  - **Choose what "like this" means:** from this app, from this website, of this type; the box shows how many recent notifications that would match.
  - **Then pick** the zone (with the mini screen), how long they stay, whether to show them at all, and the full look editor.
  - **Its own rule:** the first change creates a rule just for these notifications, at the top of the list so it wins over broader rules; later changes edit the same rule. Save and Revert are right there, and "Open in Rules" shows the rule.
- **History records more:** each entry now keeps the sender's desktop entry, the notification's type (category) and how it arrived, so a rule can match exactly; the rule preview counts these too (entries recorded before this version lack them, which it says).

## 0.14.0

Release 1 of the panel redesign (see `docs/design/ui-redesign-combined.html`): choose, don't type.

- **New look editor** for zones, apps, notification types and rules:
  - **Styles:** pick a ready-made style first (As inherited, Compact, Glass, Loud, Minimal), each shown as a thumbnail.
  - **Tabs:** then adjust under three tabs: Look (text size, width, font, background), Timing (which time-left indicators) and Behaviour (priority, stacking, pictures and players, clicks, keyboard focus, group).
  - **Choices:** every setting is a set of choices.
  - **Inheritance:** an unchanged setting says what it inherits ("from the theme: 380 px"), a changed one has an undo button, and "Reset this level" clears everything changed here. A breadcrumb (Theme › Zone › App › Rule) shows the levels a popup's look passes through.
  - **Live preview:** click a part of the popup (title, edge, timer bar) to jump to its setting; "Hold to compare" shows it without this level's changes.
- **Timeouts are named choices in seconds** (App's own, Glance 3 s, Read 6 s, Long 15 s, Until closed, or Custom with a slider) for rules, apps and the default for all zones; no more milliseconds to type.
- **Zone colours** are picked from swatches (Plasma's accent first) or any colour from the colour dialog.
- **Appearance:**
  - **Font:** a searchable list where each font is drawn in its own face.
  - **Text size:** Small to Largest.
  - **Time left:** Nothing, Footer line, Circle or Frame, in any mix.
  - **Sound:** chosen from the installed sound themes, with a play button.
  - **History:** keeps 50 to 1000 notifications.

## 0.13.1

- **Audit fixes:**
  - **Wide windows:** Overview, History, General, System, Focus, Apps and Appearance keep a readable width, centred, instead of stretching labels and their switches across the whole window.
  - **Zone names:** zones are shown by name ("Business") everywhere they are picked (Rules, Apps, an app's notification types, the default zone), not by their id ("business").
  - **Rules list:** a rule reads as words when its conditions are plain lists ("website is shop or chat → business", "urgency is critical"); real regular expressions still show as patterns.
  - **Urgency and how a notification arrives** accept a bare word ("critical") as a tag; before, it was treated as a regular expression.
  - **Apps:** an app's details show where its popups appear (the mini screen was missing).
  - **Overview:** the zone switch reads "Mute", the action, rather than "Muted".
  - **`notify --help`:** every argument and option has a description.

## 0.13.0

- **Show, don't tell:**
  - **Live popup preview:** in the look settings for a zone, an app or a rule, a sample popup is drawn with that level's changes (opacity, width, font, time-left style). The timer runs, so a timeout and an indicator can be seen. On the Appearance page the preview now stays in view while you scroll.
  - **Rules:** "Would have matched N of your last M notifications" with examples from History as you edit the conditions; a mini screen next to "Show in zone" marks where the popups will appear.
  - **Apps:** a mini screen shows where an app's popups appear.
  - **Zones:** each zone on the map is drawn as the stack of popups it would show, to scale (width, gap between popups, distance from the screen edge, popups per zone).

## 0.12.0

- **Routing side panel:** Apps, Zones and Rules are chosen from a side panel on the left (icons only in a narrow window) instead of tabs along the top.
- **Apps:** view as Grid, List or List (compact), and every app is filed under its system category (Messaging and email, Internet, Office, Development, Media, Graphics, Games, Education, System, Utilities, Other). Categories that hold an app that has sent something open by themselves; click a heading to open or close it. In the grid, click a tile for its settings.
- **Zones and Rules use a wide window:** Zones puts the map and the zone's settings side by side; Rules puts the list and the editor side by side (they used to stack even in a wide window). Rule fields have their label above them so nothing is cut off.
- **Less duplication:** one "Add rule" menu (blank or a template) with the move, duplicate and delete buttons beside it; one Add zone button next to the zone buttons; the Place drop-down on a zone is gone (the map and the Snap/Freeform switch do that).

- **Routing tabs tidied:** Zones shows one zone at a time (pick it from the row of zone buttons, on the map, or add a new one), with the screen, default zone and size/spacing settings under "All zones". Apps keeps one line per app; the look and the per-type settings open separately under the arrow. Rules hides the look section and the sample-notification tester until asked for.

## 0.11.0

- **One Routing page:** Apps, Zones and Rules are now three tabs of a single page with one Save, so a tab switch never loses an edit.
- **Apps:** compact rows (icon, activity, zone, mute); timeout, Flatpak permission, look and notification types open with the arrow.
- **Zones:** a Snap to grid / Freeform switch. Snapping drops a dragged zone on the nearest of nine places; freeform places it anywhere.
- **Rules:** conditions are tags with suggestions from your history and apps (patterns that are real regular expressions stay editable as text); only the conditions in use are shown, with "Add a condition"; "New from template" for common rules (mute an app, send it to a zone, keep popups until dismissed, critical stays, silence a website, hide by title); the look section opens only when a rule changes something.
- **Panel layout pass:** the General page now scrolls and is grouped as Window and tray, Start at login, Updates, with shorter help text. Help text on General, Rules, Focus and Appearance is the small font it was meant to be (it rendered large). Focus mode cards stack their fields so nothing runs past the card. Section headings have breathing room, the Appearance heading no longer clips, and the System page buttons line up.

## 0.10.0

- **System page in the panel:** the health checks (`notify doctor`) and the install actions (take over, restore, make Brave deliver, update the daemon). Every action shows its plan first and only runs after a second click and a confirmation.
- **First run:** when notifd was never installed, the panel and `notify` now say so and show the two commands to run, instead of "notifd is not running".
- **Panel:** a "Hide to tray" button on the General page (Wayland never reports a minimise, so the minimise-to-tray option cannot work there; the button does the same job on demand).
- **Popups** announce themselves to screen readers (alert role with app, title and text).
- **Packaging:** an AppStream metainfo file and a scalable icon (`org.notify.Panel`).
- **Repo:** SECURITY.md, CONTRIBUTING.md, issue templates, Dependabot, and a `cargo deny` job in CI (advisories, licences, sources). README "Known limits" now lists what is unverified or unsupported.
- **Tests:** popup interaction tests (tap, pin, stack, click-through, drag-resize) with Qt Quick Test, a sound-playback test with a stand-in player, a System page smoke test; one timing-sensitive daemon test given a wider margin.
- **Internal:** clippy is clean; `draft.rs`, `install.rs`, `model.rs`, the protocol and apps crates, `Popup.qml`, `RulesPage.qml` and the daemon test suite are now under the 400-line limit (`shell.qml` is down from 1394 to 1073 lines and stays baselined).

## 0.9.1

- **Fix: `notify update` / `notify upgrade --apply` from 0.9.0 failed its smoke test and left the daemon on the old version** (nothing was broken: the check exists to stop exactly this). The binary's hand-kept list of daemon files was missing `TimerRing.qml`. The list is now generated from the `notifd/` folder at build time, and tests check that every file there is embedded and that the embedded daemon starts on a private bus.

## 0.9.0

- **Time left on each popup.** Three optional indicators, alone or together: a footer line that shortens, a circle that empties (in the popup's header), and a frame around the card that shrinks from the top middle clockwise. Set `timerStyle` (`none`, or any of `line`, `circle`, `frame` separated by commas) on the theme, a zone, an app, a kind of notification or a rule; the Appearance page and the look sections of the Rules, Zones and Apps pages have a picker. New installs default to the footer line; existing configs stay as they are (off) until you choose.
- Hovering, a reply box, a pin, a playing media file or an open graph now *pause* a popup's countdown instead of restarting it, and the indicators freeze with it.
- Internal: the daemon's transfer sampling and media-file lookup moved into `Transfers.qml` and `MediaFile.qml`, the protocol's config model into its own file, and the test harnesses copy every `*.qml` in `notifd/` instead of keeping a list.

## 0.8.2

- **The panel now runs on any Qt 6, not just the one it was built with.** Qt compiles QML ahead of time into code that uses its private interfaces, which is what made 0.7.0 and 0.8.0 fail to start on a machine with a different Qt. The panel's build now skips that step (the QML is compiled when the panel starts, which is a little slower to open) and so uses no private interfaces. Release archives mark such a panel `portable-qml`, and `install.sh` and `notify upgrade --apply` install it on any Qt 6; the Qt-version guard from 0.8.1 still protects older, non-portable archives. Set `NOTIFI_QML_AOT=1` when building to keep Qt's ahead-of-time compilation.

## 0.8.1

- **Fix: the prebuilt panel could not start on a machine whose Qt differs from the one it was built with** (the first releases were built against Qt 6.12 and failed on Qt 6.11 with an undefined-symbol error). The panel's compiled QML only runs on the Qt it was built against, so now:
  - the release archive records the Qt version it was built with (`qt-version`);
  - `install.sh` and `notify upgrade --apply` replace the command-line tool as before but leave an existing panel alone when the Qt versions are not compatible, and say how to build one for this machine;
  - `packaging/PKGBUILD` builds noti-fi against the Qt installed on your machine (`makepkg -si`), which is the recommended way to install the panel on Arch and Manjaro.

## 0.8.0

- **Updates**: `notify upgrade` looks for a newer release (and `notify upgrade --apply` downloads it, checks its checksum, replaces `notify` and `notify-panel`, and refreshes the daemon). The panel's General page has the same: Check now, Install, Restart, and an opt-in daily check (off by default; nothing is contacted unless you ask). Only this project's GitHub release downloads over HTTPS are accepted, and files are replaced by rename so a running program is never overwritten in place.

## 0.7.0

The control panel and a large set of notification features.

- **Control panel** (Rust, cxx-qt, Kirigami): Overview, History, Apps, Rules (with simulator and preview), Zones and layout, Appearance, Focus modes, General. System tray icon with a status menu, close to tray, start at login, one panel at a time.
- **Placement**: nine places on a 3x3 grid, or free placement.
- **Look and behaviour per rule, zone, app or kind of notification**: transparency, click-through, no focus, width (and drag to resize), fonts, groups, priority, stacking with counts, pictures and opt-in audio/video players, pin from the popup.
- **Focus modes** (only important notifications get through), priorities, expandable download/transfer graphs (line, bars, heatmap).
- **Apps**: every app that sent a notification, and installed apps that could; per-app and per-kind controls; Flatpak permissions.
- **Security and performance**: no `/tmp` fallback for sockets, fenced test hooks, pattern limits, service hardening, lighter hidden panel.
- **Project**: a 400-line limit per source file (ratcheted), CI and release workflows, MIT licence.

## 0.6.0

The notification daemon, the Rust CLI and the control socket.
