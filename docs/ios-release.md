# Releasing to the App Store without a Mac

The iOS build runs on a GitHub-hosted macOS runner. `.github/workflows/ios-release.yml`
takes a version and a build number, builds an obfuscated, signed IPA with
`flutter build ipa`, keeps the Dart symbols and the IPA as artifacts, and hands the
IPA to App Store Connect with `xcrun altool`. Apple's build tools only ever run
there, never here: this page is everything that has to exist once before the first
run, and it is all doable from Windows.

This is true - a macOS runner is a real Mac in the cloud with Xcode on it, which is
all `flutter build ipa` has ever needed. What a runner does *not* have is a signed-in
developer account, so the distribution certificate and the provisioning profile
have to be handed to it as secrets. That is the only difference from building on a
Mac, and it is also the reason the setup below spends most of its words on signing.

App Store Connect will not let anybody but the account holder create the app record,
the certificate or the API key, so those steps are done in the browser at
[developer.apple.com](https://developer.apple.com) and
[appstoreconnect.apple.com](https://appstoreconnect.apple.com) - not in Xcode,
which is why the missing Mac does not get in the way.

## What happens on a run

1. The `xcode-27` runner image (GitHub's label, arm64) with its default Xcode 27,
   CocoaPods, and Flutter 3.50.3 - the version `.github/workflows/ci.yml` pins, so
   a release is built by the SDK that gated it. The image is pinned rather than
   `macos-latest` because App Store Connect refuses a binary built with an older
   iOS SDK: `macos-26` stops at Xcode 26.6. A step before the build prints the
   Xcode and iOS SDK and fails if the SDK is not 27.x, so a wrong image costs
   seconds instead of a rejected upload.
2. The `.p12` and the `.mobileprovision` secrets are installed into a throwaway
   keychain and into both provisioning-profile directories.
3. `ios/Flutter/Release.xcconfig` gets `DEVELOPMENT_TEAM`, `CODE_SIGN_STYLE=Manual`
   and `PROVISIONING_PROFILE_SPECIFIER` appended, and the project's
   `CODE_SIGN_IDENTITY` is switched from `iPhone Developer` to `Apple Distribution`.
   Both edits live in the runner's checkout only - the repository is not changed,
   so the team id is not in a commit and a regenerated profile does not need one.
4. `flutter build ipa --export-method app-store` archives, signs and exports. Flutter
   writes the `ExportOptions.plist` itself; because it detects manual signing it
   adds `teamID`, `signingStyle=manual` and the profile's UUID.
5. The IPA, the `.symbols` file and the generated `Podfile`/`Podfile.lock` are kept
   as an artifact for 90 days.
6. `altool --validate-app` and then `altool --upload-app` with an App Store Connect
   API key. Validation first, because it names the reasons a binary would bounce
   without spending a build number.
7. Optionally the Dart symbols go to Crashlytics. That step never fails the release.

Uploading puts the build into TestFlight. Attaching it to a version and submitting
it for review stays a manual act in App Store Connect, exactly as uploading an
`.aab` to Play stays manual there.

## One-time setup

Everything here is done once. The only part that repeats is creating a new
provisioning profile when one expires (they last a year).

### 1. Bundle ID

developer.apple.com → *Certificates, Identifiers & Profiles* → **Identifiers** → +
→ **App IDs** → **App**.

- Description: `WikiTree Viewer`
- Bundle ID (explicit): `io.github.under3415.wikitreeviewer`

That is the same string as `PRODUCT_BUNDLE_IDENTIFIER` in
`ios/Runner.xcodeproj/project.pbxproj` and as the Android `applicationId`. The two
stores are separate namespaces, so sharing it costs nothing and keeps the app
recognisable in both consoles. No capabilities need to be enabled: the app uses no
push notifications, no in-app purchases and no iCloud, and `flutter build ipa` takes
care of associated domains later if universal links are ever wanted.

### 2. The distribution certificate, without a Mac

A certificate is a public certificate from Apple plus a private key that never
leaves you. Xcode normally generates the pair through Keychain Access; `openssl`,
which ships with Git for Windows, does the same job.

```powershell
mkdir "$HOME\keys" -Force
openssl genrsa -out "$HOME\keys\ios-distribution.key" 2048
openssl req -new -key "$HOME\keys\ios-distribution.key" `
  -out "$HOME\keys\ios-distribution.certSigningRequest" `
  -subj "/emailAddress=you@example.com/CN=WikiTree Viewer/C=US"
```

Then developer.apple.com → *Certificates, Identifiers & Profiles* →
**Certificates** → + → **Apple Distribution** → upload that
`.certSigningRequest` → download `distribution.cer`. Finally turn the pair into the
`.p12` the workflow imports:

```powershell
openssl x509 -inform DER -in "$HOME\keys\distribution.cer" -out "$HOME\keys\distribution.pem"
openssl pkcs12 -export -inkey "$HOME\keys\ios-distribution.key" `
  -in "$HOME\keys\distribution.pem" `
  -name "Apple Distribution" `
  -certpbe PBE-SHA1-3DES -keypbe PBE-SHA1-3DES -macalg sha1 `
  -out "$HOME\keys\distribution.p12"
```

Those three `-pbe`/`-macalg` flags are not decoration: OpenSSL 3 defaults to
AES-256/SHA-256, which the `security` tool on some macOS versions refuses with a
vague *MAC verification failed*. 3DES/SHA-1 is what every macOS still reads.

Notes worth having:

- **One Apple Distribution certificate signs every app in the account.** If one
  already exists and its private key is still available, reuse it and skip this
  step; Apple issues at most three of them.
- Keep `ios-distribution.key` and the `.p12` password somewhere durable. Losing
  them means revoking the certificate, which invalidates nothing already shipped -
  it only means a new one.
- If `security import` on the runner complains the `.p12` cannot be read, re-export
  it with `-legacy` added: OpenSSL 3 defaults to an encryption flavour older
  macOS keychains refuse.

### 3. The provisioning profile

developer.apple.com → **Profiles** → + → *Distribution* → **App Store Connect**
(older accounts call it *App Store*) → the App ID from step 1 → the certificate
from step 2 → name it, for example `wikitree-viewer-appstore` → download the
`.mobileprovision`.

The **name is a value the workflow needs** (`IOS_PROFILE_NAME`), because
`PROVISIONING_PROFILE_SPECIFIER` is matched by name, not by file. The workflow also
checks that the profile's team and bundle id agree with the project and with
`APPLE_TEAM_ID`, and says so in one line instead of letting `xcodebuild` fail with
"no profiles were found".

One capability is enabled on the App ID - **Associated Domains**, which is what
makes shared links open the app on iOS (see [docs/app-links](../app-links/README.md)) -
and the profile carries it, as `com.apple.developer.associated-domains = *`. The
domains themselves live in `ios/Runner/Runner.entitlements`, and the project signs
with that file (`CODE_SIGN_ENTITLEMENTS` in all three Runner configurations). If a
capability is ever enabled later, the profile has to be regenerated (*Profiles →
the profile → Edit → Save → Download*) and `IOS_PROVISIONING_PROFILE` replaced: a
build against the old profile fails with *"doesn't include the
com.apple.developer.associated-domains entitlement"*.

### 4. The App Store Connect API key

appstoreconnect.apple.com → **Users and Access** → **Integrations** (older accounts:
*Keys*) → **App Store Connect API** → **Team Keys** → +. Role **App Manager** is
enough to upload builds. The `.p8` can be downloaded **once**; the *Key ID* (ten
characters) and the *Issuer ID* (a UUID above the key list) are shown afterwards.

This key is what makes uploading possible from a machine that has never been signed
in to iTunes Connect, and it is also what `altool --validate-app` answers to.

### 5. Variables and secrets in GitHub

Repository → *Settings* → *Secrets and variables* → *Actions*. Variables are plain
text, secrets are encrypted; which is which matters only because a secret cannot be
read back.

**Variables**

| Name | Value |
| --- | --- |
| `APPLE_TEAM_ID` | Membership details on developer.apple.com - the ten-character Team ID |
| `IOS_PROFILE_NAME` | the name given to the profile in step 3 |
| `APPSTORE_ISSUER_ID` | Issuer ID from step 4 |
| `APPSTORE_KEY_ID` | Key ID from step 4 |
| `CRASHLYTICS_IOS_APP_ID` | optional, see step 6; leave unset to skip the symbol upload |

**Secrets**

| Name | Value |
| --- | --- |
| `IOS_DISTRIBUTION_P12` | base64 of `distribution.p12` |
| `IOS_DISTRIBUTION_P12_PASSWORD` | the password chosen when exporting it |
| `IOS_PROVISIONING_PROFILE` | base64 of the `.mobileprovision` |
| `APPSTORE_API_KEY_P8_BASE64` | base64 of `AuthKey_XXXXXXXXXX.p8` |
| `FIREBASE_SERVICE_ACCOUNT_JSON_BASE64` | optional, step 6 |

Base64 rather than the file itself: a `.p12` and a `.p8` are binary, and pasting
them into a text box is where these setups usually go wrong. PowerShell does it in
one line, and `Set-Clipboard` puts it straight where it belongs:

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$HOME\keys\distribution.p12")) | Set-Clipboard
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$HOME\keys\wikitree-viewer-appstore.mobileprovision")) | Set-Clipboard
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$HOME\keys\AuthKey_XXXXXXXXXX.p8")) | Set-Clipboard
```

### 6. Firebase, for iOS

`lib/firebase_options.dart` still carries an iOS block generated for
`com.example.wikitreeViewer`, and there is no `GoogleService-Info.plist`, so crash
reporting is switched off on iOS today (`CrashReporter.start` gives up quietly when
`Firebase.initializeApp` fails). Before the first upload:

1. Firebase console → project `wikitree-viewer` → *Project settings* → **Add app**
   → iOS → bundle ID `io.github.under3415.wikitreeviewer`.
2. `dart pub global activate flutterfire_cli` and
   `flutterfire configure --project=wikitree-viewer --platforms=ios`. That rewrites
   `lib/firebase_options.dart` (with the real `iosBundleId`), writes
   `ios/Runner/GoogleService-Info.plist` and `ios/Runner/firebase_app_id_file.json`,
   and merges an iOS entry into `firebase.json` - commit all of it.
3. Google Cloud console → *APIs & Services* → *Credentials* → the iOS key → restrict
   it to the bundle ID, the way the Android key is already restricted.
4. Copy the Crashlytics iOS app id (`1:810951891372:ios:...`) into the
   `CRASHLYTICS_IOS_APP_ID` variable, and the *Service accounts* JSON key from
   Firebase project settings into `FIREBASE_SERVICE_ACCOUNT_JSON_BASE64`.

Two things follow from that, and both are useful to know before the first build:

- `firebase_crashlytics.podspec` runs a Ruby script during `pod install` that adds
  Crashlytics' `upload-symbols` build phase to `Runner.xcodeproj`, reading
  `firebase_app_id_file.json`. It edits the project file, so a machine that builds
  locally would see `project.pbxproj` change; on the runner the checkout is thrown
  away at the end, so nothing is committed and nothing drifts.
- dSYMs alone are not enough for an obfuscated build. The Dart symbols are uploaded
  separately by the workflow, exactly as `tool/build.ps1` does it for Android.

## The app in App Store Connect

A build can only be uploaded to an app record that already exists - unlike Play,
where the first `.aab` can create one.

appstoreconnect.apple.com → **My Apps** → + → **New App**:

- Platform **iOS**, name `WikiTree Viewer`, primary language English
- Bundle ID: the one from step 1
- SKU: anything unique over time (`wikitreeviewer-ios`); it is internal
- User access: full

Then the metadata, which is `store/listings.md` translated into Apple's boxes:

- **Screenshots.** App Store Connect wants pixels, not device names, and the
  iPhone size it accepts moves with each generation: 1206x2622 (6.3-inch Pro) and
  1179x2556 (6.1-inch) today - the 6.9-inch Pro Max's 1320x2868 is refused.
  Because `TARGETED_DEVICE_FAMILY = "1,2"` the app claims iPad too, so a 13" iPad
  set (2064x2752) is required as well. `.github/workflows/ios-screenshots.yml`
  shoots every one of them in the simulator and prints each file's size; to ship
  iPhone-only instead, set that to `"1"` in
  `ios/Runner.xcodeproj/project.pbxproj` and drop the iPad set.
- **App Privacy.** *Diagnostics → Crash Data*, not linked to the user's identity,
  not used for tracking, and collection can be switched off in Settings - which is
  what `CrashReporter` does and what `docs/privacy` already says.
- **Export compliance.** `ITSAppUsesNonExemptEncryption` is `false` in `Info.plist`,
  so App Store Connect stops asking about encryption on every upload: the app uses
  HTTPS through `package:http` and nothing else.
- **Age rating, category, support URL, marketing URL, privacy policy URL.** The
  privacy policy at `docs/privacy` is the same document Play accepted.
- **Review notes.** Say plainly that this is an unofficial, read-only viewer for
  WikiTree.com, that all data comes from WikiTree's public API, that there are no
  accounts and no login, and that the app is not affiliated with WikiTree. Apple
  asks about third-party content under guideline 5.2; the attribution the app
  already shows is the answer, and it is worth pointing at by name.
- **Build.** Attach the TestFlight build, then *Add for Review*.

## Running it

*Actions* → **iOS release** → *Run workflow*:

| Input | Meaning |
| --- | --- |
| `build-name` | empty uses the version in `pubspec.yaml`; a submission needs a version string Apple has not seen, so `1.0.9` → `1.0.10` |
| `build-number` | empty uses the pubspec build number plus one; it must be higher than every build already uploaded |
| `upload` | `testflight` builds and uploads; `build-only` stops after the artifact, which is the safe way to try the pipeline the first time |

The first run takes 20-30 minutes, most of it CocoaPods and the Firebase pods. When
it finishes, the build appears under TestFlight once Apple has processed it (five to
thirty minutes), and from there the order is: test it, attach it to the version,
submit.

Android keeps its own numbering: `tool/build.ps1 -Version N` writes `1.0.N+N` to
`pubspec.yaml`, and the iOS workflow reads the same file, so the default build
number walks after the Android one. The two stores count separately, so that is
harmless - but on a day both stores get a release, pass `build-number` explicitly so
the iOS build number is not one an earlier iOS upload already used.

Cost: macOS runner minutes bill at ten times the Linux rate. On a public repository
they are free; otherwise an iOS release costs about what ten times half an hour of
Linux minutes does.

## When something goes wrong

| Message | What it means |
| --- | --- |
| `No profiles for 'io.github...' were found` | `PROVISIONING_PROFILE_SPECIFIER` does not match the profile's *Name*, or a different profile is installed - the step before prints the name it actually installed |
| `No signing certificate "iPhone Developer" found` | the `sed` that switches the identity did not apply; that step prints how many lines it changed, and it must not print `0` |
| `security import`: *unable to decode* / *could not be found in the keychain* | the `.p12` came from OpenSSL 3; re-export it with `-legacy` and update the secret |
| `altool`: `401` or *AUTHENTICATION_FAILED* | wrong Key ID / Issuer ID pair, or the `.p8` is not the key those ids belong to |
| `ITMS-4238 Redundant Binary Upload` | that build number is already in App Store Connect; run again with a higher one |
| `ITMS-90725 SDK Version Issue` | the runner's Xcode was older than Apple's current minimum. The workflow runs on the `xcode-27` image and checks the iOS SDK before building; when Apple asks for iOS 28, move `runs-on` to the image carrying Xcode 28 and widen the check in *Check the iOS SDK is one App Store Connect accepts* |
| `ITMS-91053 Missing API declaration` | a plugin calls a required-reason API without a privacy manifest; bump that plugin - the Flutter ones this app uses (`shared_preferences_foundation`, `url_launcher_ios`, `share_plus`, `app_links`) all ship one today |
| `Invalid Signature` / `ITMS-90035` | the IPA was signed with the wrong identity, almost always the `iPhone Developer` line above |
| `Provisioning profile ... doesn't include signing certificate` | the profile was created before the certificate, or with a different one; make a new profile |
| *Communication with Apple failed* / *No account for team* as a **warning** | harmless: the profile is installed and local, so `-allowProvisioningUpdates` has nothing to fetch. Only an **error** with that text means the profile name or team is wrong |

The `.xcarchive` is not kept as an artifact - it runs to hundreds of megabytes once
the Firebase frameworks are inside it. What failed is in the job's log, and if a
build ever has to be re-signed for a different purpose, the IPA in the artifact can
be re-signed instead of rebuilt.

## Alternatives, for the record

- **Xcode Cloud** is included with the developer programme (25 compute hours a
  month) and no longer needs a Mac to configure: it is set up from App Store
  Connect, and it manages certificates and profiles itself. It expects Xcode to do
  the building, so a Flutter app needs a `ci_scripts/ci_post_clone.sh` that installs
  the Flutter SDK before `xcodebuild` runs. Less to maintain than the workflow here,
  less control over it too.
- **Codemagic** and **Bitrise** are Flutter-first CI services; both handle iOS
  signing through their own dashboards. They are the least work of all, and the only
  ones on this list that cost money per build.
- **A rented Mac** (MacStadium, Scaleway, AWS EC2 mac) would make the iOS half of
  `tool/build.ps1` possible on a machine that stays available, for a monthly price
  instead of a per-minute one.

The workflow here was chosen because the repository already has CI, the secrets stay
in one place, and a release looks like the Android one: one deliberate action, an
artifact to keep, and the symbols filed away with it.
