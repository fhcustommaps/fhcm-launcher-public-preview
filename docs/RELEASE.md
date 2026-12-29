# FHCM Community Preview release checks

## 0.2.2 setup path fix

Library setup now supplies missing launcher and FH2 path settings and handles indented, spaced and case-varied assignments. It preserves unrelated title configuration.

All eight setup cases passed through Setup.ps1 and the compiled Map Tool, including UTF-16 input and source-file preservation. The Rust suite passed 10 tests with the existing owned-garage test skipped. The desktop payload extracted from the installer completed first-run library setup against an owned FH2 source and the failing INI fixture. The source INI and all 26 source-save files matched their original hashes after setup. Game launch was outside this setup test.

| Download | SHA-256 |
| --- | --- |
| `FHCM-Community-Preview-0.2.2-x64-setup.exe` | `e3f103933b36dae6763f07a8ea8da747e6f1df769bc4ccc6b7877b7fbbc70212` |
| `FHCM-Map-Tool-0.2.2-win-x64.zip` | `5f6c3615a65189f977d6cd5ee0d34650db6788a65053dc35c47c108573f4492f` |

## Earlier release checks

- Release the Windows x64 NSIS installer and the separate FHCM Map Tool ZIP with SHA-256 checksums.
- Test original FH2 start, an imported PCH Drive, all four traffic profiles, both PCH racer modes, selected vehicle, weather and HUD, exit, and personal-save restoration on a clean supported Windows setup.
- Smoke-test the clean desktop installer on Windows before public publication. Use Standard for the first session and retain the Experimental label for Tour.
- Record the exact supported runtime and keep the release notes clear about the unsigned installer.
- Review redistribution of the map payload and game-derived launcher build inputs before sharing. Keep release assets and repositories private until that gate is resolved.

## 0.2.1 verification

The Windows x64 NSIS package contains FHCM Launcher and Map Tool 0.2.1. The Rust suite passed 10 tests. The owned Gunsai fixture test was skipped. The standalone tool created a clean library from an owned FH2 and Azimuth 0.9.10 fixture, imported PCH Beta 1, and prepared all four traffic selections and both parking spawns without starting the game. A later live Medium / Standard Drive with the exact California Plates ZIP verified a traffic car, a bus, and all 26 personal-save files after exit.

| Download | SHA-256 |
| --- | --- |
| `FHCM-Community-Preview-0.2.1-x64-setup.exe` | `3f20c916cd502633b456b4a536b6fd5fcbb9732d900a5ff9bc195618228aa957` |
| `FHCM-Map-Tool-0.2.1-win-x64.zip` | `0afae1cf9430ce3ed2b0979f882da20f46b2eb88844c91a96c1f6c0acf81d793` |
