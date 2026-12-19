# Distribution

Facts here are dated 2026-12-19 (macOS 27.2, Xcode 27.3, Homebrew 7.x,
Sparkle 2.11). Re-check the marked ones before a release depends on them.

## Pick the Path

| | This Mac only | Public, no paid account | Developer ID (paid) |
|---|---|---|---|
| Signing identity | Apple Development certificate from a free Apple ID (Xcode → Settings → Accounts), or the self-signed one | Self-signed certificate | Developer ID Application |
| First open after download | Not downloaded | Gatekeeper warning; Open Anyway once | Opens normally (notarized) |
| Privacy grants after an update | Kept while builds satisfy the same requirement | Kept while the same certificate signs | Kept |
| In-app updates | Rebuild | Sparkle with EdDSA | Sparkle |
| Homebrew | — | Personal tap | Official cask possible |
| iCloud, push, notarization | No | No | Yes |

## Signature Facts

- **Ad-hoc** (`codesign --sign -`): the designated requirement is the code
  hash, so each new build no longer matches what privacy grants recorded
  (Apple TN3127). Fine for CI smoke tests and throwaway builds; wrong for
  anything users update.
- **Self-signed certificate**: the requirement names the bundle identifier
  and the certificate, so grants carry across builds while the same
  certificate signs (Apple TN2206; tinycast; yabai). Issue it for ten
  years; replacing it changes the requirement, and users grant permissions
  once more. Check with `codesign -d -r- <App>.app`: the requirement must
  name a certificate, not a `cdhash`.
- **Gatekeeper** treats both as unidentified. Since macOS 15, Control-click
  Open no longer bypasses it: the user tries to open the app, then goes to
  System Settings → Privacy & Security → Open Anyway (Apple support 102445).
- **"App is damaged"** means the signature is broken: an unsealed bundle,
  or files changed after signing. Fix the signing; do not tell users to
  strip attributes to get past it.
- `xattr -dr com.apple.quarantine <App>.app` skips Gatekeeper's check;
  acceptable as an expert fallback in the README, not as the instruction.
- **Notarization** requires Developer ID; there is no free alternative.

## Create the Self-Signed Identity

Once per developer, reused for all of that developer's apps (bundle
identifiers keep the apps apart). The commands prompt for a password, so
the owner runs them in a terminal. Adapted from tinycast's
`docs/signing.md` and checked on macOS 27.2:

```sh
NAME="Your Name Code Signing"
WORK=$(mktemp -d) && chmod 700 "$WORK"
/usr/bin/openssl req -x509 -newkey rsa:2048 -nodes -days 3650 \
  -keyout "$WORK/key.pem" -out "$WORK/cert.pem" \
  -subj "/CN=$NAME" \
  -addext "basicConstraints=critical,CA:false" \
  -addext "keyUsage=critical,digitalSignature" \
  -addext "extendedKeyUsage=critical,codeSigning"
/usr/bin/openssl pkcs12 -export -inkey "$WORK/key.pem" -in "$WORK/cert.pem" \
  -name "$NAME" -out "$WORK/signing.p12"
security import "$WORK/signing.p12" -k ~/Library/Keychains/login.keychain-db \
  -T /usr/bin/codesign
security find-identity -p codesigning | grep "$NAME"
```

`pkcs12 -export` asks for an export password and `security import` asks
for it again; there is deliberately no `-A`.

- Use the system `/usr/bin/openssl` (LibreSSL). A Homebrew OpenSSL 3 or
  later writes a `.p12` that `security import` rejects ("MAC verification
  failed") unless `pkcs12 -export` gets `-legacy`.
- The identity is listed with `CSSMERR_TP_NOT_TRUSTED`; that is expected
  for a self-signed certificate, and `codesign` still signs with it. Do not
  add `-v` to `find-identity`, which hides untrusted identities.
- The proof is a signed build: `codesign -d -r- <App>.app` must print
  `designated => identifier "<bundle id>" and certificate leaf = H"..."`.
  An ad-hoc build prints `designated => cdhash H"..."` instead.
- Store `signing.p12` and its password in a password manager (the backup
  and the CI secret), then `rm -rf "$WORK"`. `-A` would let any app use the
  key without asking; leave it out.

**In CI** (GitHub Actions), import into a temporary keychain before
anything signs. This follows GitHub's "Signing Xcode applications" guide; it
has not been tested end to end with a self-signed certificate.

```sh
KEYCHAIN="$RUNNER_TEMP/signing.keychain-db"
echo -n "$SIGNING_P12_BASE64" | base64 --decode -o "$RUNNER_TEMP/signing.p12"
security create-keychain -p "$KEYCHAIN_PASSWORD" "$KEYCHAIN"
security set-keychain-settings -lut 21600 "$KEYCHAIN"
security unlock-keychain -p "$KEYCHAIN_PASSWORD" "$KEYCHAIN"
security import "$RUNNER_TEMP/signing.p12" -P "$SIGNING_P12_PASSWORD" -A -t cert -f pkcs12 -k "$KEYCHAIN"
security set-key-partition-list -S apple-tool:,apple: -k "$KEYCHAIN_PASSWORD" "$KEYCHAIN"
security list-keychain -d user -s "$KEYCHAIN"
```

`-A` is acceptable here: the keychain is temporary and the runner is
discarded after the job.

## Sign the Bundle

Pick one path per project and write it in its AGENTS.md:

- **Xcode signs (Xcode projects).** Import the identity first, set
  `CODE_SIGN_STYLE = Manual` and `CODE_SIGN_IDENTITY = <name>` for Release
  in the xcconfig, confirm the final values with `xcodebuild
  -showBuildSettings` (settings stored in the target win over the config;
  see [Project setup](project-setup.md#build-settings)), then
  `xcodebuild archive`. Xcode signs every target with
  its own entitlements in the right order. Take the app from
  `<archive>.xcarchive/Products/Applications/`.
- **Script signs (Swift package bundles, or builds made with
  `CODE_SIGNING_ALLOWED=NO`).** Sign inside out, never with `--deep`:
  1. Your own nested code: helper executables, XPC services, then each
     `.appex` with its own entitlements file
     (`codesign --force --sign "$ID" --entitlements <file> <path>`).
  2. The app, with the app's entitlements.
  3. Verify: `codesign --verify --deep --strict --verbose=2 <App>.app` and
     `codesign -d -r- <App>.app`.

Either way, leave Sparkle's framework, XPC services, and helpers with the
signatures they ship with unless the app is sandboxed or notarized
(Sparkle's sandboxing guide covers re-signing).

**Hardened runtime without Developer ID.** Library validation accepts only
Apple-signed code or code with the same Team ID; a self-signed app has no
Team ID, so Sparkle may fail to load (Sparkle documentation). Either sign
without the hardened runtime (simplest; it is required only for
notarization) or keep it and add
`com.apple.security.cs.disable-library-validation`.

## Sparkle 2

- Add Sparkle with Swift Package Manager. Create one
  `SPUStandardUpdaterController` for the app's lifetime and add a "Check for
  Updates…" command; `updater.automaticallyChecksForUpdates` backs the
  setting.
- Info.plist: `SUFeedURL` and `SUPublicEDKey`; optional
  `SUEnableAutomaticChecks`. `CFBundleVersion` must increase with every
  release.
- Keys: run Sparkle's `generate_keys` once; it stores the private key in the
  login keychain and prints the public key. Export with
  `generate_keys -x <file>` for the CI secret and an offline backup; import
  on another Mac with `-f`.
- Publishing: put the update archives in a folder and run
  `generate_appcast <folder>`, which signs them and writes `appcast.xml`
  (`sign_update` only prints a signature for hand-written feeds). In CI pass
  the key on standard input with `--ed-key-file -`, never as an argument.
- Feed URL: attach `appcast.xml` to each release and point `SUFeedURL` at
  `https://github.com/<owner>/<repo>/releases/latest/download/appcast.xml`.
  Drafts and pre-releases are not "latest", so the feed returns 404 until
  the first public release.
- How Sparkle decides (source `SUUpdateValidator`): an update is accepted
  when its EdDSA signature verifies with the installed app's public key, or
  when the new app's code signature satisfies the installed app's
  designated requirement. The new app must be signed at least ad-hoc.
  After installing, Sparkle removes the quarantine attribute, so updates do
  not trigger Gatekeeper again.
- **Losing the EdDSA key**: with ad-hoc builds there is no recovery; users
  reinstall by hand. With a stable self-signed certificate, Sparkle's
  normal validation path can accept an update whose code signature
  satisfies the installed app's requirement and whose archive verifies with
  the new key in the new app. That path is closed when the installed app
  enables `SUVerifyUpdateBeforeExtraction`, whose fallback requires a
  matching Developer ID. Before attempting recovery, read the shipped
  version's Sparkle settings, then prove the update from that exact shipped
  build. Back up the key either way.
- A sandboxed app needs Sparkle's installer launcher service and
  mach-lookup exceptions, plus the downloader service when it lacks the
  outgoing-network entitlement (Sparkle's sandboxing guide). A
  non-sandboxed app avoids this.
- For a tiny tool, a lighter alternative is to compare the version with the
  GitHub Releases API and open the download page; no in-place install.

## CI Release Outline

On a version tag:

1. Select Xcode; import the signing identity.
2. Build and sign Release by the project's chosen path; verify the
   signature and requirement.
3. `ditto -c -k --keepParent <App>.app <App>-<version>.zip`, and a DMG with
   `hdiutil create -volname <App> -srcfolder <dir> -ov -format UDZO <App>-<version>.dmg`.
4. Generate `appcast.xml` with Sparkle; write checksums with
   `shasum -a 256 <App>-<version>.zip <App>-<version>.dmg > SHA256SUMS`.
5. `gh release create v<version> <zip> <dmg> appcast.xml SHA256SUMS --draft --notes-file <notes>`.
6. A person accepts the draft (below), then publishes it; optionally bump
   the Homebrew tap. A draft is not "latest", so the production feed keeps
   pointing at the previous release until publishing.

Keep the signing and Sparkle secrets in a GitHub environment that only the
default branch and release tags can use.

**Developer ID path** (paid): sign with the hardened runtime and a secure
timestamp, submit with `xcrun notarytool submit <zip> --wait`, then
`xcrun stapler staple <App>.app` before packaging.

**Runner labels** (dated): `macos-latest` and `macos-26` run macOS 26 with
Xcode 26 by default; `xcode-27` runs macOS 27 with Xcode 27; `macos-15` is
deprecated from 2027-08-02 and removed 2027-11-29. Standard macOS runners
are free for public repositories; Free, Pro, and Team plans run up to five
macOS jobs at once.

## Release Acceptance

Three stages, each on the same files:

1. **Draft files, before publishing**: checksums match `SHA256SUMS`;
   a clean first install from the DMG on a Mac or user account that never
   had the app goes through the documented Gatekeeper steps, launches, and
   runs the core flow.
2. **Update path, before publishing**: install the previous version the
   user actually has (the last public release, or for a never-published app
   the last build in use), point it at a test feed that lists the draft's
   archive (a local `appcast.xml` served for the test), and update. Data
   and settings survive, privacy grants and keychain access still work,
   widgets show the new build. The very first release has no update path to
   test.
3. **After publishing**: the "latest" download and feed URLs serve the new
   files, and an installed previous version finds the update through the
   production feed.

## Homebrew

- The official `homebrew/cask` disabled casks that fail Gatekeeper on
  2026-09-01, so unsigned or self-signed apps belong in a personal tap
  (`<owner>/homebrew-tap`), which Homebrew does not check for signing.
- Users install with the full name, `brew install --cask <owner>/tap/<app>`,
  which also satisfies tap trust (Homebrew 6 and later).
- `--no-quarantine` is gone (not available since Homebrew 6.0); do not
  document it.
- A tap may clear the quarantine attribute after install with
  `postflight_steps`; Homebrew 7.0 deprecated Ruby `postflight` blocks for
  third-party taps (warnings until 2027-12-11). Say in the README that the
  cask does this.

```ruby
cask "example" do
  version "1.2.3"
  sha256 "<sha256 of the zip>"
  url "https://github.com/<owner>/<repo>/releases/download/v#{version}/Example-#{version}.zip"
  name "Example"
  desc "One-line description"
  homepage "https://github.com/<owner>/<repo>"

  auto_updates true
  depends_on macos: ">= :sonoma"

  app "Example.app"

  postflight_steps do
    run "/usr/bin/xattr", args: ["-d", "com.apple.quarantine", "{{appdir}}/Example.app"], must_succeed: false
  end
end
```

`auto_updates true` tells Homebrew that Sparkle updates the app, so the two
do not fight.

## README Install Section

Every public build without Developer ID tells users, in order: where to
download (the DMG for a first install), drag to Applications, the
first-open steps through Open Anyway, how to check the SHA-256 against the
release, and that later updates arrive in the app. Mention `xattr` only as a
fallback.
