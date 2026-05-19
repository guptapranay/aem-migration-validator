# AEM Migration Validator - VDI EXE Build Guide

This package is prepared for Windows VDI delivery.

## Build EXE files

Run from project root:

```powershell
npm install
npm run build:delivery
```

This creates/copies:

```text
runtime/aem-validator.exe
runtime/aem-auth-login.exe
runtime/aem-auth-manual.exe
```

## Install matching Playwright browser binaries

This build uses Playwright **1.59.1**.

Run from project root:

```powershell
$env:PLAYWRIGHT_BROWSERS_PATH="runtime\ms-playwright"
npx playwright@1.59.1 install chromium
```

Do not delete `runtime/ms-playwright` after this step.

## Run validation without auth

```powershell
cd runtime
.\run.bat
```

## Auto auth, then validate

```powershell
cd runtime
.\auth-login.bat --side both
.\run.bat
```

Available side values:

```text
both
source
target
```

## Manual auth, then validate

```powershell
cd runtime
.\auth-manual.bat --side both
.\run.bat
```

## Final delivery folder

After build and browser install, you can keep only:

```text
customer/
runtime/
```

Do not delete:

```text
runtime/ms-playwright/
runtime/.env
```

if your execution depends on them.

## Packaging notes

The EXE packaging uses:

```text
pkg
--no-bytecode
--public
--public-packages "*"
--config package.json
```

Important package.json settings included:

```json
"pkg": {
  "assets": [
    "node_modules/playwright-core/browsers.json"
  ]
},
"overrides": {
  "into-stream": "6.0.0"
}
```

These are required because of Playwright + pkg packaging behavior on Windows.
