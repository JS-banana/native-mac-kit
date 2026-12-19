# Distribution

Facts here are dated 2026-12-19 (macOS 27.2, Xcode 27.3, Homebrew 6.x,
Sparkle 2.x). Re-check the marked ones before a release depends on them.

## Pick the Path

| | This Mac only | Public, no paid account | Developer ID (paid) |
|---|---|---|---|
| Signing identity | Apple Development certificate from a free Apple ID (Xcode → Settings → Accounts), or the self-signed one | Self-signed certificate | Developer ID Application |
| First open after download | Not downloaded | Gatekeeper warning; Open Anyway once | Opens normally (notarized) |
| Privacy grants and keychain access after an update | Kept while the identity is the same | Kept while the same certificate signs | Kept |
| In-app updates | Rebuild | Sparkle with EdDSA | Sparkle |
| Homebrew | — | Personal tap | Official cask possible |
| iCloud, push, notarization | No | No | Yes |

## Signature Facts

- **Ad-hoc** (`codesign --sign -`): the designated requirement is the code
  hash, so every new build is a new app to privacy (TCC) and the keychain.
  Fine for CI smoke tests and throwaway builds; wrong for anything users
  update. (Apple TN3127)
- **Self-signed certificate**: the requirement is the bundle identifier
  plus the certificate, so grants survive updates while the same certificate
  signs. A certificate that has expired when you sign makes the signature
  invalid; issue it for ten years. Check with `codesign -d -r- <App>.app`:
  the requirement must name a certificate, not a `cdhash`.
- **Gatekeeper** treats both as unidentified. Since macOS 15, Control-click
  Open no longer bypasses it: the user tries to open the app, then goes to
  System Settings → Privacy & Security → Open Anyway. (Apple support 102445)
- **"App is damaged"** means the signature is broken: an unsealed bundle,
  or files changed after signing. Fix the signing; do not tell users to strip
  attributes to get past it.
- `xattr -dr com.apple.quarantine <App>.app` skips Gatekeeper's check
  entirely; acceptable as an expert fallback in the README, not as the main
  instruction.
- **Notarization** requires Developer ID; there is no free alternative.

## Create the Self-Signed Identity

Once per developer, reused for all of that developer's apps (bundle
identifiers keep the apps apart). Adapted from tinycast's `docs/signing.md`:

```sh
NAME="Your Name Code Signing"
openssl req -x509 -newkey rsa:2048 -nodes -days 3650 \
  -keyout /tmp/cs-key.pem -out /tmp/cs-cert.pem \
  -subj "/CN=$NAME" \
  -addext "basicConstraints=critical,CA:false" \
  -addext "keyUsage=critical,digitalSignature" \
  -addext "extendedKeyUsage=critical,codeSigning"
openssl pkcs12 -export -inkey /tmp/cs-key.pem -in /tmp/cs-cert.pem \
  -name "$NAME" -out /tmp/cs.p12 -passout pass:change-me
security import /tmp/cs.p12 -k ~/Library/Keychains/login.keychain-db \
  -P change-me -A -T /usr/bin/codesign
security find-identity -p codesigning | grep "$NAME"
```

Keep `/tmp/cs.p12` (with a real password) in a password manager as the
backup and as the CI secret, then delete the temporary files. Losing it
means users grant permissions once more after the next update; Sparkle keeps
working because it trusts the EdDSA key.

**In CI** (GitHub Actions), import into a temporary keychain. This follows
GitHub's "Signing Xcode applications" guide; it has not yet been tested
end to end with a self-signed certificate.

```sh
KEYCHAIN="$RUNNER_TEMP/signing.keychain-db"
echo -n "$SIGNING_P12_BASE64" | base64 --decode -o "$RUNNER_TEMP/cs.p12"
security create-keychain -p "$KEYCHAIN_PASSWORD" "$KEYCHAIN"
security set-keychain-settings -lut 21600 "$KEYCHAIN"
security unlock-keychain -p "$KEYCHAIN_PASSWORD" "$KEYCHAIN"
security import "$RUNNER_TEMP/cs.p12" -P "$SIGNING_P12_PASSWORD" -A -t cert -f pkcs12 -k "$KEYCHAIN"
security set-key-partition-list -S apple-tool:,apple: -k "$KEYCHAIN_PASSWORD" "$KEYCHAIN"
security list-keychain -d user -s "$KEYCHAIN"
```

## Sign the Bundle

Sign inside out, never with `--deep`:

1. Your own nested code: helper executables, XPC services, then each widget
   `.appex` with its own entitlements.
2. The app, with the app's entitlements.
3. Verify: `codesign --verify --deep --strict --verbose=2 <App>.app` and
   `codesign -d -r- <App>.app`.

Leave Sparkle's framework, XPC services, and helpers with the signatures
they ship with unless the app is sandboxed or notarized (Sparkle's
sandboxing guide covers re-signing).

**Hardened runtime without Developer ID.** Its library validation refuses
frameworks signed by a different identity, so Sparkle may fail to load
(Sparkle documentation). Either sign without the hardened runtime (simplest;
it is required only for notarization) or keep it and add
`com.apple.security.cs.disable-library-validation` to the app's
entitlements. Pick one per project and write it in its AGENTS.md.

## Sparkle 2

- Add Sparkle with Swift Package Manager. Create one
  `SPUStandardUpdaterController` for the app's lifetime and add a "Check for
  Updates…" command; its `updater.automaticallyChecksForUpdates` backs the
  setting.
- Info.plist: `SUFeedURL` and `SUPublicEDKey`; optional
  `SUEnableAutomaticChecks`. `CFBundleVersion` must increase with every
  release.
- Keys: run Sparkle's `generate_keys` once; it stores the private key in the
  login keychain and prints the public key. Export with
  `generate_keys -x <file>` for the CI secret and an offline backup; import
  on another Mac with `-f`. Losing the key strands every self-signed or
  ad-hoc user on their current version; they must reinstall by hand.
- Publishing: archive the app (zip for updates; a DMG for first installs),
  then `generate_appcast <folder>` or `sign_update <archive>`. In CI pass the
  key on standard input with `--ed-key-file -`; never as an argument.
- Feed URL: attach `appcast.xml` to each release and point `SUFeedURL` at
  `https://github.com/<owner>/<repo>/releases/latest/download/appcast.xml`.
  Drafts and pre-releases are not "latest", so the feed returns 404 until the
  first public release.
- How Sparkle decides (from `SUUpdateValidator`): it accepts an update when
  the EdDSA signature verifies with the old app's public key, or when the
  new app's code signature satisfies the old app's requirement. The new app
  must be signed at least ad-hoc. After installing, Sparkle removes the
  quarantine attribute, so updates do not trigger Gatekeeper again.
- A sandboxed app needs Sparkle's installer launcher service and mach-lookup
  exceptions (Sparkle's sandboxing guide). A non-sandboxed app avoids this.
- For a tiny tool, a lighter alternative is to compare the version with the
  GitHub Releases API and open the download page; no in-place install.

## CI Release Outline

On a version tag:

1. Select Xcode; build Release (`xcodebuild archive` or `swift build -c
   release` plus the bundle script).
2. Import the signing identity; sign inside out; verify.
3. `ditto -c -k --keepParent <App>.app <App>-<version>.zip`, and a DMG with
   `hdiutil create -volname <App> -srcfolder <dir> -ov -format UDZO <App>-<version>.dmg`.
4. Sign the archive for Sparkle and generate `appcast.xml`.
5. `gh release create v<version> <zip> <dmg> appcast.xml SHA256SUMS --notes-file <notes>`;
   create it as a draft when a person checks the build before publishing.
6. Optionally bump the Homebrew tap.

Keep the signing and Sparkle secrets in a GitHub environment that only the
default branch and release tags can use.

Runner labels (dated): `macos-latest` and `macos-26` run macOS 26 with
Xcode 26 by default; `xcode-27` runs macOS 27 with Xcode 27; `macos-15` is
deprecated from 2027-08-02 and removed 2027-11-29. Public repositories run
standard macOS runners free, up to five macOS jobs at once.

## Homebrew

- The official `homebrew/cask` disabled casks that fail Gatekeeper on
  2026-09-01, so unsigned or self-signed apps belong in a personal tap
  (`<owner>/homebrew-tap`), which Homebrew does not check for signing.
- Users install with the full name, `brew install --cask <owner>/tap/<app>`,
  which also satisfies Homebrew 6's tap trust.
- `--no-quarantine` was removed (2026-07); do not document it.
- A tap may clear the quarantine attribute after install with
  `postflight_steps` (the Ruby `postflight` block is deprecated for
  third-party taps, with warnings until 2027-12-11). Say in the README that
  the cask does this.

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

Every public build without Developer ID tells users, in this order: where to
download (the DMG for a first install), drag to Applications, the first-open
steps through Open Anyway, how to check the SHA-256 against the release, and
that later updates arrive in the app. Mention `xattr` only as a fallback.
