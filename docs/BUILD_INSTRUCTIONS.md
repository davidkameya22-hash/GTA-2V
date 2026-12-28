# Builds

| Workflow | File | Output |
|---|---|---|
| Android | `.github/workflows/build-android.yml` | Debug-signed ARM64 APK |
| Windows | `.github/workflows/build-windows.yml` | x86_64 EXE, PCK and ZIP |

Both run on pushes to `main`, pull requests and manual dispatch. No secrets are needed.
Godot comes from `godotengine/godot-builds` and is checked against its SHA-512 list (`ci/install_godot.sh`).
`ci/validate.sh` imports the project, runs the smoke test and launches the game before export.

These are development builds, not store releases.

**Debug key:** generated in CI and kept in the Actions cache, never committed or uploaded. GitHub can evict
the cache (for example after 7 unused days). A new key means you must uninstall the old APK first, which deletes its save.

**Pinning:** actions are pinned to major version tags. Pin to commit SHAs for stricter supply-chain control.

**Run validation locally:** `bash ci/validate.sh /path/to/godot`

**If a build fails:** open the failed step, or download the `android-logs` / `windows-logs` artifact.
