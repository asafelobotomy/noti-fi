Tests for the Notifications page in uQ Settings (`uq/pages/noti-fi/`).

```
logic.test.mjs     Node: logic.js, page.toml, what the page may send   node --test 'tests/uq/*.test.mjs'
page.test.mjs      Node: reports.js (history, check-up, updates), what is shown, the QML and its words
load-logic.mjs     loads logic.js and reports.js (no Qt calls in them; `.import`s followed) for Node
toml-lite.mjs      the small TOML reader the Node tests use for page.toml
tst_*.qml          QML: the page, tab by tab, against a fake ctx (needs Qt 6; CI runs it); PageHarness.qml is what they share
stub/ FakeContext.qml tst_components.qml load-logic.mjs toml-lite.mjs
                   uQ's kit uq-pagetest, unchanged, at the version pinned in uq/native.toml
                   (scripts/check-uq-native.sh checks it; `--sync UQ_DIR` updates it).
fixtures/          what the `notify` commands print (README inside)
```

Run the QML tests offscreen (`/usr/lib/qt6/bin/qmltestrunner` on Arch, from `qt6-declarative`); `QML_XHR_ALLOW_FILE_READ`
lets the page test read `fixtures/`:

```
QML_XHR_ALLOW_FILE_READ=1 QT_QPA_PLATFORM=offscreen qmltestrunner -import tests/uq/stub -input tests/uq
```

Check the folder itself (uQ's own checker, built from the pinned commit; see `.github/workflows/ci.yml`):

```
uqctl integrations check uq/
```

`notify settings`, `notify set`, `notify config` and the plans (`history --clear --dry-run`), which the page uses, are tested
in `crates/notify-cli/tests/settings.rs` and `config.rs` (`cargo test -p notify-cli --test settings --test config`); those
tests also check `fixtures/` against the real commands and the protocol types
(`UPDATE_FIXTURES=1 cargo test -p notify-cli --test config` rewrites the plan and history fixtures).
