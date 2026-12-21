# ios-secrets-obfuscation

A demo iOS app and write-up that show how to keep API keys out of an iOS binary. Secrets are injected at build time and obfuscated with [Swift Confidential](https://github.com/securevale/swift-confidential).

📖 **Full article with code:** [ARTICLE.md](ARTICLE.md)

## The problem

Hardcoded Swift constants end up in plain text in the compiled app:

```swift
enum Secrets {
    static let apiKey = "sk_51HxKey0123456789abcdefABCDEF" // demo value, not a real key
}
```

```bash
strings SecretsDemo.app/SecretsDemo | grep sk_51
# sk_51HxKey0123456789abcdefABCDEF
```

Anyone with the `.ipa` can extract them. Moving them to `Info.plist`, `.xcconfig` or bundled JSON doesn't help.

## What's in this repo

| Path | Contents |
|---|---|
| `SecretsDemo/` | SwiftUI demo app that stores its API key as a plain-text constant (the baseline) |
| `project.yml` | [XcodeGen](https://github.com/yonaskolb/XcodeGen) spec for the Xcode project |
| `ARTICLE.md` | The design and general implementation of the build-time injection pipeline |

The repo has only the baseline app. The pipeline scripts are in the article as examples to adapt to your project.

## How the pipeline works

**Retrieve → Inject → Obfuscate → Embed**

```mermaid
flowchart LR
    A[Keychain cache] -->|miss or invalid| B[Google Secret Manager]
    A -->|local build| D
    B -->|local build| D
    C[Bitrise Secret Storage] -->|CI build| D
    D["confidential.yml<br/>(git-ignored)"] --> E["Swift Confidential plug-in"]
    E --> F[App binary<br/>obfuscated bytes only]
```

1. **Retrieve.** Local builds read secrets from a Keychain cache, or fetch them from Remote Secret Manager when the cache is missing or doesn't match the template.
2. **Inject.** A script renders the git-ignored `confidential.yml` from the committed `confidential.template.yml`, and fails if any secret is missing.
3. **Obfuscate.** The Swift Confidential build tool plug-in generates an `AppSecrets` enum whose values are obfuscated at compile time.
4. **Embed.** Xcode compiles the obfuscated bytes into the app.

The app reads a secret through its projected value, which de-obfuscates it in memory on access:

```swift
let key = AppSecrets.$apiKey
```

## Pipeline files (described in the article)

```text
.
├── confidential.template.yml          # committed: secret names and algorithm only
├── confidential.yml                   # git-ignored: rendered with real values
├── .githooks/pre-commit               # strips values from the template before commit
└── scripts/secrets/
    ├── get-secrets.sh                 # scheme build pre-action (local builds)
    └── update-confidential-yml.sh     # renders confidential.yml (local and CI)
```

Template example:

```yaml
defaultNamespace: create AppSecrets
algorithm: random
secrets:
  - name: apiKey
    value:
```

## Running the demo

Requirements: Xcode 26 or later, an iOS 17+ simulator, and XcodeGen.

```bash
xcodegen generate
```

```bash
open SecretsDemo.xcodeproj
```

Run the `SecretsDemo` scheme, then tap **Show** to see the key.

## Adopting the pipeline

1. Add `swift-confidential` and `swift-confidential-plugin` (same version, *Up to Next Minor*) to the project, link `ConfidentialKit`, and add the `Confidential` plug-in under **Build Phases → Run Build Tool Plug-ins**. Note that XcodeGen 2.35 ignores `buildToolPlugins` in `project.yml`, so on that version add the plug-in in Xcode.
2. Add `confidential.template.yml` to the project's top-level directory, and `confidential.yml` to `.gitignore`.
3. Add `update-confidential-yml.sh` and `get-secrets.sh` from the article, and wire `get-secrets.sh` as a shared scheme **build pre-action**.
4. On CI, run `update-confidential-yml.sh` before the Xcode build step, and pass `-skipMacroValidation -skipPackagePluginValidation` to `xcodebuild`.
5. Enable the pre-commit hook in each clone:

   ```bash
   git config core.hooksPath .githooks
   ```

Each developer also stores the Google service account key in their Keychain once:

```bash
security add-generic-password -s "service_account_key" -a "secrets_cli" -w 'JSON_KEY_HERE'
```

### Adding a new secret

Add a secret to every store **before** code references it. Use the same name everywhere.

1. Add the key and value to the secret bundle in Google Secret Manager.
2. Add a Bitrise secret with the same name.
3. Add `- name: <secretName>` with an empty `value:` to `confidential.template.yml`.
4. Use it in code as `AppSecrets.$<secretName>`.

## Limitations

- **Obfuscation is not encryption with a key you control.** It defeats `strings` and static analysis, but an attacker who runs the app (debugger, Frida) can read a secret once the app accesses it. Secrets that must stay secret belong on a backend.
- **Plain text still exists on build machines:** in `confidential.yml`, in the Keychain cache, and in the generated Swift file in DerivedData.
- **Xcode ignores pre-action failures and hides their output.** The script deletes `confidential.yml` on failure so the build fails at compile time. Details are in `$TMPDIR/get-secrets.log`.
- **Rotated values aren't picked up** until the Keychain cache is cleared:

  ```bash
  security delete-generic-password -s ios_app_cached_secrets -a "$USER"
  ```

See [ARTICLE.md](ARTICLE.md) for the full scripts, design notes, verification status and references.
