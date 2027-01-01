# Microsoft.Maui.Testing on Android and the new filter protocol of `dotnet test`

dotnet/android `main` taught `dotnet test` to filter and list tests on a device. The released Android SDK doesn't have this yet.
Microsoft.Maui.Testing doesn't answer the new protocol, so `--filter` stops with an error and `--list-tests` finds no test.

Issue: https://github.com/dotnet/maui-labs/issues/1135

## Run it

With .NET SDK 11.0.101, workload set 11.0.101.2 (`dotnet workload install maui-android`) and a running emulator:

```bash
./repro.sh bug
```

It builds `Microsoft.Android.Run` from dotnet/android `main` (a pinned commit) and uses it with the released SDK.

**Expected:** `dotnet test --filter FullyQualifiedName~FailsOnPurpose` runs one test, and `dotnet test --list-tests` lists two.

**Actual:** the first stops with "The installed Android test instrumentation does not support filtered tests". The second lists 0 tests and returns 8.

## What is here

- `dotnet new mauitest` from Microsoft.Maui.Testing.Templates 0.1.0-preview.19.26623.4, trimmed to Android.
  .NET MAUI is pinned to 11.0.20, because the template's default version doesn't restore.
- `Test1.cs`: one test passes, one fails.
- `repro.sh`: the three jobs of [the workflow](.github/workflows/repro.yml).
  - `bug` passes while the bug is there.
  - `control` runs `dotnet test` without a filter: two tests.
  - `fix` applies `fix.patch`, which answers the protocol in the project, and runs one test with `--filter`.
    It doesn't cover `--filter-uid` and `--list-tests`.
