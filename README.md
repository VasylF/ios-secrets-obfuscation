# ios-secrets-obfuscation

A demo iOS app and write-up that show how to keep API keys out of an iOS binary and out of Git. Secrets are injected at build time and obfuscated with [Swift Confidential](https://github.com/securevale/swift-confidential).

## Before and after

| IPA file | API key | `strings -a SecretsDemo \| grep -F "sk_51"` |
|---|---|---|
| `SecretsDemo.ipa` (before) | Plain-text constant in `Secrets.swift` | Prints the key |
| `SecretsObfuscated.ipa` (after) | Injected at build time, obfuscated | Prints nothing |

The source code in this repository is the "after" version. The key is fictional.

## How it works

```mermaid
flowchart LR
    A[Keychain] -->|local build| C
    B[CI secret store] -->|CI build| C
    C["confidential.yml<br/>(git-ignored)"] --> D[Swift Confidential]
    D --> E["App binary<br/>(obfuscated bytes)"]
```

| Path | Purpose |
|---|---|
| `confidential.template.yml` | Secret names only, committed |
| `scripts/secrets/get-secrets.sh` | Scheme build pre-action: Keychain to environment variables (local builds) |
| `scripts/secrets/update-confidential-yml.sh` | Renders `confidential.yml` from environment variables (local and CI) |
| `scripts/secrets/check-binary.sh` | Fails if a secret is in plain text in the app bundle |
| `.github/workflows/build.yml` | CI build with GitHub Actions secrets |
| `.githooks/pre-commit` | Strips values from the template and blocks `confidential.yml` |

## Running the demo

Requirements: Xcode 26 or later.

1. Store the demo key in your Keychain. Enter `sk_51HxKey0123456789abcdefABCDEF` at the prompt:

   ```bash
   security add-generic-password -U -s SecretsDemo -a apiKey -w
   ```

2. Open `SecretsDemo.xcodeproj`, run the `SecretsDemo` scheme, and tap **Show**.

If the build fails, read `scripts/secrets/get-secrets.log`. Xcode doesn't show the output of pre-actions.

To check the binary yourself, use the Release configuration. In Debug, the code can be in `SecretsDemo.debug.dylib` instead of the main executable.

The Xcode project is committed, so you don't need XcodeGen. If you regenerate it from `project.yml`, use version 2.37 or later. Older versions silently drop the build tool plug-in.

## CI setup

Add a repository secret named `API_KEY` under **Settings → Secrets and variables → Actions**. The workflow passes it to the script as `apiKey`.

## Adding a new secret

1. Add `- name: <secretName>` with an empty `value:` to `confidential.template.yml`.
2. Store the value in the Keychain with `-a <secretName>`.
3. Add it to the CI secret store, and map it to `<secretName>` in both `env` blocks of the workflow.
4. Use it in code as `AppSecrets.$<secretName>`.

Values must be single-line strings. Enable the pre-commit hook once per clone:

```bash
git config core.hooksPath .githooks
```

## Limitations

- **Obfuscation is not access control.** It defeats `strings` and simple static analysis. An attacker who runs the app with a debugger or Frida can still read a secret when the app uses it. Secrets that must stay secret belong on a backend.
- **Plain text still exists on build machines:** in `confidential.yml` and in the generated Swift file in DerivedData.
