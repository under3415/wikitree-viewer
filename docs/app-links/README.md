# App Links for WikiTree Viewer

The app shares an ordinary `https://` link, and both platforms open it directly
once their association file is in place: **Android App Links** through
`assetlinks.json`, **iOS Universal Links** through `apple-app-site-association`.
The Android half is described first because it came first; the iOS half is at the
end, and both are live.

The app shares an ordinary `https://` link, because messengers and note apps
only turn http(s) URLs into something tappable:

```
https://under3415.github.io/wikitree-viewer/open/?id=Einstein-1
```

For Android to open that link in the app instead of a browser, three things have
to agree:

| Where | What |
| --- | --- |
| `android/app/src/main/AndroidManifest.xml` | the `autoVerify` intent filter for `https`, host `under3415.github.io`, `pathPrefix="/wikitree-viewer/open"` |
| `lib/core/deep_links.dart` | `DeepLink.webHost` / `DeepLink.webPath`, used to build and to parse the link |
| `https://under3415.github.io/.well-known/assetlinks.json` | this file, published by GitHub Pages |

## Publishing the files (one-time setup)

Two repositories are involved, because a project site (`/wikitree-viewer/`) can
never serve a file at the *host* root, and Android only reads
`https://<host>/.well-known/assetlinks.json`. The file is per host, not per path:
what is published at `under3415.github.io` therefore also verifies the links
under `/wikitree-viewer/open/`.

1. **`under3415/wikitree-viewer` (this repository) - the landing page.**
   Settings → Pages → Source: *Deploy from a branch*, branch `main`, folder
   `/docs`. That publishes:
   * `https://under3415.github.io/wikitree-viewer/open/` - the page people see
     when the app is not installed (`docs/open/index.html`).
   * `https://under3415.github.io/wikitree-viewer/install/` - where a shared
     message sends somebody who does not have the app, showing both stores
     (`docs/install/index.html`). It is outside the path prefix above, so it is
     never claimed by the app.

2. **`under3415/under3415.github.io` (new, public) - the verification file.**
   The repository name has to be exactly `under3415.github.io`, because that is
   what makes GitHub serve it from the host root. It needs two files:

   ```
   .nojekyll                      (empty)
   .well-known/assetlinks.json    (the file in this folder)
   ```

   The `.nojekyll` is not optional: GitHub Pages runs Jekyll, and Jekyll skips
   every file and directory whose name starts with a dot, so without it
   `/.well-known/assetlinks.json` returns 404. Then Settings → Pages → *Deploy
   from a branch*, branch `main`, folder `/ (root)`.

   Nothing else is needed in that repository; it can hold only those two files.

3. **Fix the fingerprints.** `assetlinks.json` must list every certificate an
   installed copy of the app is signed with:

   * **Play App Signing key** - Play Console → *Test and release* → *App
     integrity* → *App signing key certificate* → SHA-256. Replace the
     `REPLACE_WITH_THE_SHA-256_FROM_PLAY_CONSOLE_APP_SIGNING` line with it. This
     is the one that matters for everybody who installs from the Play Store,
     because Google re-signs the app with that key.
   * **Upload key** - already filled in, and only needed for a build installed
     by hand (sideloaded): `keytool -list -v -keystore %USERPROFILE%\keys\wikitree-viewer-upload.jks -alias upload`.

   A fingerprint that does not match, or a JSON file that does not parse, makes
   verification fail silently - the links keep working, they just open in the
   browser, and Android may ask which app should handle them.

4. **Check it.** Open
   <https://under3415.github.io/.well-known/assetlinks.json> in a browser: it
   must show the JSON, not an error and not a page starting with `---`
   (front-matter would mean the file went through Jekyll). Then, with the app
   installed from a build that contains the intent filter:

   ```powershell
   adb shell pm get-app-links io.github.under3415.wikitreeviewer
   ```

   `under3415.github.io` should show `verified`. Reinstalling the app forces the
   check; Google's
   <https://developers.google.com/digital-asset-links/tools/generator> also
   reports what it finds at the URL.

### The one-repository alternative

If a domain is available, point the Pages site at it (Settings → Pages → Custom
domain, plus a `CNAME` file in `docs/`). The host root then *is* this
repository's `docs/` folder, so the file moves to `docs/.well-known/assetlinks.json`
with a `docs/.nojekyll` beside it - no second repository. It also means changing
`AppInfo.appLinkHost` / `AppInfo.appLinkPath`, the intent filter in
`AndroidManifest.xml` and the numbers in `docs/open/index.html`.

## What happens when somebody taps a shared link

* **App installed, link verified** - Android opens the tree directly. This works
  from Viber, OneNote, e-mail, anywhere: the OS intercepts the https link before
  any browser is involved.
* **iPhone or iPad with the app installed** - the same, through Universal Links:
  iOS hands the URL to the app, `DeepLink.keyFrom` reads the code out of `?id=`,
  and the tree appears. Neither Safari nor the landing page is involved, and there
  is no "Open in WikiTree Viewer?" question.
* **App installed, not verified (or the tap happens inside an in-app WebView)** -
  the browser shows `docs/open/index.html`, which has an "Open in the app" button
  that uses an `intent://` URL, plus the family code to copy.
* **App not installed** - the same page explains what it is, offers both stores,
  and carries the family code to copy.

The `wikitreeviewer://person/<id>` scheme still works and is still registered, but
nothing shares it any more: most apps do not linkify custom schemes, so it was
dead text in Viber and OneNote.

## iOS: Universal Links

Same host, same share link, one more file beside `assetlinks.json`:

```
.well-known/apple-app-site-association      (no .json extension)
```

```json
{
  "applinks": {
    "details": [
      {
        "appIDs": ["KJAN93F498.io.github.under3415.wikitreeviewer"],
        "components": [
          { "/": "/wikitree-viewer/open/*", "comment": "shared family links" }
        ]
      }
    ]
  }
}
```

Three things have to agree, and two of them are in this repository:

| Where | What |
| --- | --- |
| `ios/Runner/Runner.entitlements` | `com.apple.developer.associated-domains` = `applinks:under3415.github.io` |
| `ios/Runner.xcodeproj/project.pbxproj` | `CODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements` in Debug, Release and Profile - without it the capability is never embedded and links quietly keep opening Safari |
| the App ID in the developer portal | the **Associated Domains** capability, ticked |

Ticking that capability changes the App ID, so the App Store profile has to be
regenerated (*Profiles → the profile → Edit → Save → Download*) and the
`IOS_PROVISIONING_PROFILE` secret replaced with the new file. A build against the
old profile fails signing with *"doesn't include the
com.apple.developer.associated-domains entitlement"* - that error means this step
was missed, not that the entitlement is wrong.

`components` keeps the claim narrow: only `/wikitree-viewer/open/*` opens the app,
so the privacy policy and the rest of the site stay in the browser. If
`AppInfo.appLinkPath` changes, this pattern changes with it.

### Checking it

1. `https://under3415.github.io/.well-known/apple-app-site-association` must return
   the JSON. GitHub Pages serves it as `application/octet-stream`, which Apple
   accepts; what it will not accept is a redirect or a 404.
2. `https://app-site-association.cdn-apple.com/a/v1/under3415.github.io` is Apple's
   own copy. It is fetched on first request and then cached for up to a day, so a
   change here is not instant.
3. On a real iPhone with a TestFlight build installed, open the link in Notes or
   Messages and tap it: the app must open. The first tap after installing may still
   reach Safari until the association has been fetched - retry, or reinstall the app
   to force it.

Universal Links cannot be checked in the iOS Simulator, which is why
`.github/workflows/ios-screenshots.yml` never uses a URL: it tells the app which
screen to open through its launch environment instead.

### Without the app

A shared message ends in `https://under3415.github.io/wikitree-viewer/install/`,
not in a store link: the message is written on the sender's phone and read on the
reader's, so naming one store would be wrong half the time. `docs/install/index.html`
offers both stores, puts the one matching the reader's device first, and never
redirects on its own. It carries Safari's own `apple-itunes-app` banner, which
appears once the app is released.

`docs/open/index.html` is still the answer for a shared *link*, and now shows both
stores too - matching one first, both always - instead of swapping a single button
by platform.

Both pages use the stores' own badges from `docs/badges/`, not text buttons:
`app-store-{black,white}-{en,de,es,fr,pt}.svg` and `google-play-{en,de,es,fr,pt}.png`.
They are the official artwork, unmodified and only scaled - Apple's file is
119.66x40 with no padding, Google's is 646x250 around 564x168 of artwork, so its
element is 60 px tall to give the same 40 px of visible badge. To refresh them:

* Apple - `https://toolbox.marketingtools.apple.com/api/v2/badges/download-on-the-app-store/{black|white}/{en-us,de-de,es-es,fr-fr,pt-br}`
* Google - `https://play.google.com/intl/{en_us,de_de,es_es,fr_fr,pt_br}/badges/static/images/badges/{en,de,es,fr,pt}_badge_web_generic.png`

Neither may be recoloured, cropped, stretched or retyped: both are trademarks with
published guidelines, and the pages only choose which file to show for the
reader's language and colour scheme.
