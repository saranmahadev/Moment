# Working agreement: TDD and git

## Branches

- `main` always builds and passes every test. Nothing is committed to it directly except merges.
- One short-lived branch per chunk of work: `feat/<topic>`, `fix/<topic>`, `chore/<topic>`.
- A chunk is a slice a person can review in one sitting: one rule, one screen, one pipeline.
- A chunk merges into `main` with `git merge --no-ff`, so every chunk stays visible in history as one unit.

## TDD inside a chunk

Each behaviour is two commits, in this order:

1. `test(<scope>): <behaviour>` : the failing test (red).
2. `feat(<scope>): <behaviour>` : the least code that makes it pass (green). Refactors get their own `refactor:` commit and never change behaviour.

Small related behaviours can share one red/green pair. Production code never lands without a test commit before it.

## Commit messages

Conventional Commits: `type(scope): summary` in the imperative, 72 characters or fewer, with a body saying why when it is not obvious.
Types: `feat`, `fix`, `test`, `refactor`, `chore`, `docs`, `ci`, `build`.

## Merge gate

Before a chunk merges into `main`:

- `dart format --set-exit-if-changed .` is clean.
- `flutter analyze` has no issues.
- `flutter test` is green.
- For UI chunks, golden images are approved against the mockup artboard.

## Releases

- Each phase ends with a tag `v0.1.0`, `v0.2.0`, `v0.3.0`, `v0.4.0`, and `v1.0.0` after Phase 5.
- A tag is created only after CI is green on the release commit and the phase exit gate in the roadmap is met.
- `CHANGELOG.md` gets one entry per release.
- Tags are made by the **Release** workflow (`.github/workflows/release.yml`), never by hand: Actions → Release → Run workflow, with the version (and the commit, when it is not the head of `main`). In one run it checks the version against `pubspec.yaml` and the changelog, analyses, tests, builds the release APKs (one per CPU type, and a common one that works on every phone but is about three times larger), checks the permissions of the release manifest, creates the annotated tag and publishes a GitHub Release with all of them attached: `moment-X.Y.Z-arm64-v8a.apk` (nearly every phone), `-armeabi-v7a` (old 32-bit phones), `-x86_64` (emulators) and `moment-X.Y.Z.apk` (common). If any step fails, nothing is tagged.
- Releasing an older commit (not the head of `main`): GitHub does not let a workflow tag a commit whose workflow files differ from `main`'s. Push that tag by hand (`git tag -a v0.1.0 <commit> -m "Moment 0.1.0" && git push origin v0.1.0`), then run the Release workflow with the same version and commit: it sees the tag, and builds and publishes the release for it.
- A release candidate is released the same way with a version like `1.0.0-rc.1` (in `pubspec.yaml` as `1.0.0-rc.1+N`, in `lib/app/app_info.dart` and as a `## 1.0.0-rc.1` changelog entry). It is published as a GitHub pre-release, so the site's "latest release" link keeps pointing at the last final one.
- Before tagging, the Release workflow runs `tool/release_check.dart` on the signed APKs: the permissions are exactly `expectedPermissions` (a new one needs adding there, with its reason), Android backup is off in every domain, each APK carries the encrypted SQLite and no plain one, the version agrees everywhere, and each APK is inside its size budget. A final release signed with the debug key fails; a candidate only warns.
- The **Frame budget** workflow scrolls the app with 20,000 logs on an Android emulator and checks frame build times against `test_driver/frame_budget.json`. It runs when the check itself changes, weekly on `main`, and by hand; run it before a release.
- `release-check.yml` builds the same APKs without releasing them; it runs automatically when dependencies or the `android/` project change.

### Signing the APK

Android only installs an update over an app signed with the same key. Until a release key is configured, the Release workflow signs with a throwaway debug key that is different on every run, so a new release will not install over the old one (back up in the app, uninstall, install, restore).

Gradle does the signing (`android/app/build.gradle.kts`): when `MOMENT_KEYSTORE_PATH` points at the key, with the passwords and alias in `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` and `ANDROID_KEY_PASSWORD`, every release build (the APKs and the Play bundle) is signed with it; without it, release builds fall back to the debug key. The Release workflow unpacks the key from the secrets below and sets these for the build.

To fix that once, run `bash tool/make_release_key.sh` on your own computer. It makes the key (outside the repository), prints the four secret values, and prints `gh secret set` commands if you use the GitHub CLI. The key itself never goes in git; keep a copy of `moment-release.jks` and its password somewhere safe, because losing either means no more in-place updates. The commands it wraps, if you prefer to do it by hand:

```
keytool -genkeypair -v -keystore moment-release.jks -alias moment \
  -keyalg RSA -keysize 4096 -validity 10000
base64 -w0 moment-release.jks   # macOS: base64 -i moment-release.jks
```

| Secret | Value |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | the base64 text printed above |
| `ANDROID_KEYSTORE_PASSWORD` | the keystore password you chose |
| `ANDROID_KEY_ALIAS` | `moment` |
| `ANDROID_KEY_PASSWORD` | the key password (leave unset if it is the same as the keystore's) |

### Google Play

The app ID is `in.saranmahadev.moment` (the Kotlin namespace stays `app.moment.moment`). Play never lets an app ID change after the first upload, and `tool/release_check.dart` fails a release that is not built with this ID or that targets an Android version older than API 36, which Play requires of new apps and updates.

With the release key configured, every Release run also builds the Android App Bundle that Play takes and keeps it as a workflow artifact named `moment-X.Y.Z-play-bundle` (90 days), not attached to the GitHub Release. Download it from the run's summary page and upload it in Play Console. With Google Play App Signing, the release key above is the **upload key**: Google signs what reaches phones with its own key, so a copy installed from GitHub and one from Play cannot update each other.

An update also needs a higher build number than the installed app: the number after the `+` in `pubspec.yaml` (`0.4.4+7`) goes up by one at every release, or Android refuses the install. The first release signed with the key still needs one uninstall (back up in the app first), because the phone has the old throwaway-key app; every release after that installs over the last.

## The site

The app's About screen and the store listing link to `https://moment.saranmahadev.in/privacy.html`, so the address has to work before a release. Once, in this order:

1. In your Firebase project, Hosting, add a site named `moment-saranmahadev`. If the name is taken, pick another and put it in `firebase.json`.
2. On that site, add the custom domain `moment.saranmahadev.in` and create the DNS records Firebase shows.
3. In this repository's Settings, Secrets and variables, Actions: add the variable `FIREBASE_PROJECT_ID` and the secret `FIREBASE_SERVICE_ACCOUNT` (a service account JSON key with the Firebase Hosting Admin role).
4. Merge to `main`. The **Site** workflow deploys on every change to `site/`.

## Never in git

Signing keys, `key.properties`, user data, generated `*.g.dart` files.
