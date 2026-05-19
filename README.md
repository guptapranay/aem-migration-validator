# AEM Migration Validator

`aem-migration-validator` is a reusable command-line accelerator for validating migrated AEM Sites pages at scale. It compares source and target pages using Playwright + TypeScript + Node.js and generates HTML, Excel, JSON, screenshots, and logs.

## What MVP-1 validates

1. Broken link validation on the target page
2. Broken image validation on the target page
3. Source vs target title, H1, and optional `og:title` comparison
4. Page-level and block-level text comparison
5. Page health validation for source and target
6. Old domain reference checks across links, images, HTML, canonical/meta references
7. Optional header/footer validation with grouping by locale/template

## Design principles

- Config-driven; no client-specific hardcoding
- Browser-rendered validation using Playwright
- Page stabilization before extraction: DOMContentLoaded, safe network-idle wait, font readiness, cookie handling, optional dynamic content expansion, scroll-to-bottom lazy-load trigger, image readiness wait, and post-scroll wait
- Source and target extraction are independent
- Each validator runs independently
- One bad URL does not stop the batch
- One failed validation does not stop other validations on the same page
- Reports are generated even when pages or validators fail

## Folder structure

```text
aem-migration-validator/
├── config/
│   ├── site-config.json
│   └── ignore-rules.json
├── input/
│   ├── urls.csv
│   └── urls.xlsx
├── reports/
│   └── .gitkeep
├── sample-pages/
│   ├── source-home.html
│   ├── target-home-pass.html
│   ├── target-home-fail.html
│   ├── broken-link.html
│   └── broken-image.html
├── src/
│   ├── cli/
│   ├── core/
│   ├── validators/
│   ├── extractors/
│   ├── reporters/
│   └── utils/
├── package.json
├── tsconfig.json
├── README.md
└── .env.example
```

## Prerequisites

- Node.js 18 or later
- npm

## Setup

```bash
npm install
npx playwright install chromium
```

## Run against the included sample pages

Open one terminal and serve the sample pages:

```bash
npm run serve:samples
```

Open a second terminal and run validation:

```bash
npm run validate -- --input input/urls.xlsx --config config/site-config.json
```

You can also run with CSV:

```bash
npm run validate -- --input input/urls.csv --config config/site-config.json
```

## Expected reports

After execution, reports are generated under `reports/`:

```text
reports/
├── summary.html
├── detailed-report.xlsx
├── raw-results.json
├── failed-pages.json
├── html-details/
│   └── one page-detail HTML file per URL
├── text-details/
│   └── dedicated text comparison details per page when text differences exist
├── screenshots/
└── logs/
```

## Input format

The input file must contain these columns:

| Column | Description |
|---|---|
| pageId | Unique page identifier |
| sourceUrl | Pre-migration/source URL |
| targetUrl | Post-migration/target URL |
| locale | Locale or language grouping |
| template | Template/component grouping |

Example:

```csv
pageId,sourceUrl,targetUrl,locale,template
HOME_001,https://oldsite.com/en/home.html,https://newsite.com/en/home.html,en,Home Page
PROD_001,https://oldsite.com/en/products/product-a.html,https://newsite.com/en/products/product-a.html,en,Product Detail
```

## Key configuration areas

`config/site-config.json` controls:

- Browser and headless mode
- Concurrency
- Navigation, link, and image timeouts
- Retry counts
- Smart page stabilization, lazy loading scroll behavior, image/font readiness, and safe network-idle waits
- Cookie banner handling
- Optional accordion/tab expansion
- Validation toggles
- Text comparison selectors and threshold
- Header/footer strategy
- Ignore rules
- Old domain patterns
- Severity rules
- Screenshot strategy


## Smart page stabilization

AEM pages often load content after the initial DOM is ready. The framework therefore uses a smarter, best-effort stabilization flow before validators extract links, images, titles, metadata, and text.

Default stabilization config:

```json
"stabilization": {
  "waitUntil": "domcontentloaded",
  "additionalWaitMs": 3000,
  "waitForNetworkIdle": true,
  "networkIdleTimeoutMs": 5000,
  "waitForImages": true,
  "imageWaitTimeoutMs": 10000,
  "waitForFonts": true,
  "scrollToBottom": true,
  "scrollStepPx": 700,
  "scrollDelayMs": 500,
  "scrollBackToTop": true,
  "postScrollWaitMs": 1000
}
```

How it behaves:

- Opens the page and waits for `DOMContentLoaded`.
- Safely tries `networkidle`, but continues if analytics or third-party calls keep the network busy.
- Waits for configured additional time so AEM client libraries and delayed components can settle.
- Waits for web fonts where supported.
- Scrolls gradually from top to bottom to trigger lazy-loaded AEM components, Dynamic Media images, responsive images, and below-the-fold content.
- Re-checks page height while scrolling, so pages that grow during lazy loading still get covered.
- Waits for images after scrolling, but continues after timeout instead of failing the page.
- Scrolls back to top and applies a final post-scroll wait.

All smart waits are non-fatal. If network idle, fonts, or images do not settle within their timeout, the framework continues validation and captures validator-level findings separately.

## Text comparison strategy

Text compare is not just one `body.innerText` comparison.

The utility performs:

1. Page-level normalized visible text comparison
2. Intelligent section/root extraction using configured root selectors. The utility no longer blindly picks the first matched root; it evaluates candidate roots and chooses the one with the largest meaningful cleaned text length.
3. Block-level comparison for headings, paragraphs, list items, table cells, CTA labels, and configured AEM component selectors
4. Optional component attribution using `.cmp-*` classes when available

Header, footer, navigation, cookie banners, and dynamic widgets are excluded from main text compare by default through config.

## Header/footer strategy

Header and footer are treated as global components and should not create duplicate defects across thousands of pages.

Default behavior in the provided config:

- Header/footer validation is disabled to avoid noisy global-component defects until site-specific selectors are confirmed
- When enabled, header/footer comparison can run once per locale group
- Header/footer findings are reported separately under the `Header Footer` Excel sheet and HTML failed-page details

To validate header/footer on every page, set:

```json
"globalComponents": {
  "enabled": true,
  "compareHeaderFooterOnce": false,
  "groupBy": "locale"
}
```

## Exit code behavior

- Exit code `0`: all pages passed
- Exit code `1`: at least one page has a failure, warning, or error-level result

This is useful for CI/CD gates. If you want non-blocking CI behavior for early migration dry runs, run the command with shell-level handling such as `|| true`.

## MVP-1 exclusions

MVP-1 intentionally does not include:

- AI-based comparison
- Agentic AI
- Jira integration
- Web UI
- EXE packaging
- BrowserStack integration
- Percy visual comparison
- Advanced visual regression
- Database storage
- Dashboard server

## Future phase ideas

MVP-2:

- AI-based mismatch explanation
- Defect classification
- Executive summary generation
- Jira-ready defect descriptions
- Previous run vs current run comparison
- Migration readiness score

MVP-3:

- Agentic QA Assistant
- Jira defect creation
- Rerun failed pages automatically
- Trend dashboard
- Web UI wrapper
- Role-based access
- CI/CD dashboard

## Text compare modes

The framework supports two flavours of text comparison.

### 1. Threshold mode

Use this for large migration runs where minor differences are acceptable but must still be visible in the report.

```json
"textCompare": {
  "mode": "threshold",
  "similarityThreshold": 90,
  "blockSimilarityThreshold": 85,
  "strictPageMatch": false,
  "strictBlockMatch": false,
  "showBlockDiff": true
}
```

Behavior:

- Page-level result uses `similarityThreshold`.
- Block-level result uses `blockSimilarityThreshold`.
- Changed blocks show source text, target text, similarity score, deleted text, inserted text, and changed words.
- Small differences can be reported without necessarily failing the entire page if the overall threshold is met.

### 2. Strict mode

Use this when business-critical migrated content must match exactly.

```json
"textCompare": {
  "mode": "strict",
  "similarityThreshold": 100,
  "blockSimilarityThreshold": 100,
  "strictPageMatch": true,
  "strictBlockMatch": true,
  "showBlockDiff": true
}
```

Behavior:

- Exact normalized page text is required.
- Exact normalized block text is required.
- Even a one-word or one-character-level spelling change is reported through the block diff evidence.
- Excel and HTML show `Deleted From Target`, `Inserted In Target`, `Changed Words`, `Diff Summary`, `Exact Match`, and `Comparison Mode`.

## HTML report structure

The HTML reporting is intentionally minimal and scalable. `reports/summary.html` stays clean even when you run 20, 100, or 4,000 URLs.

`summary.html` contains:

- Total page, pass, warning, fail, and issue summary cards
- Validation-wise issue distribution
- Severity-wise issue distribution
- A compact page triage table
- Links to page-level details and text-compare details
- A small top-issues preview only

Detailed evidence is moved out of the summary into linked pages:

- `reports/html-details/*.html` contains page-level issue details grouped by validator
- `reports/text-details/*.html` contains readable source-vs-target text diff evidence with deleted, inserted, and changed words

For detailed QA triage, use `reports/detailed-report.xlsx`. The HTML summary is optimized for quick stakeholder review, while linked detail pages are optimized for QA/developer investigation.

## External link handling

Some external platforms such as LinkedIn, Facebook, YouTube, X/Twitter, or Instagram may return bot-protection responses such as HTTP 999, 403, or 429 during automation even when the link opens manually in a browser. The config supports treating those as warnings instead of high-severity broken links:

```json
"externalLinkHandling": {
  "treatBlockedExternalAsWarning": true,
  "blockedStatusCodes": [999, 403, 429],
  "allowDomains": ["linkedin.com", "facebook.com", "twitter.com", "x.com", "youtube.com", "instagram.com"]
}
```

## Latest text-compare enhancements

The framework now also generates full text evidence files so the HTML report stays clean but the QA team can still inspect complete extracted text.

Additional report output:

```text
reports/
├── text-dumps/
│   ├── <pageId>-source.txt
│   ├── <pageId>-target.txt
│   ├── <pageId>-source-normalized.txt
│   ├── <pageId>-target-normalized.txt
│   └── <pageId>-text-diff.json
```

The HTML text-detail page shows previews only and links to these full files.

Text compare now also detects:

- Page-level similarity breach
- Missing text blocks in target
- Extra text blocks in target
- Changed text blocks with word-level inserted/deleted evidence
- Duplicate text blocks in target when the same normalized block appears more times on target than source

### Threshold mode

```json
"textCompare": {
  "mode": "threshold",
  "similarityThreshold": 90,
  "blockSimilarityThreshold": 85,
  "strictPageMatch": false,
  "strictBlockMatch": false,
  "showBlockDiff": true
}
```

Threshold mode is useful for large-scale migration validation where small formatting or punctuation differences are acceptable but meaningful content drift should be reported.

### Strict mode

```json
"textCompare": {
  "mode": "strict",
  "similarityThreshold": 100,
  "blockSimilarityThreshold": 100,
  "strictPageMatch": true,
  "strictBlockMatch": true,
  "showBlockDiff": true
}
```

Strict mode is useful when business expects exact content parity. Even a small text mismatch can be reported.

## Authentication for protected source/target pages

The Excel input format does **not** change for authenticated projects. Keep using the same columns:

```text
pageId,sourceUrl,targetUrl,locale,template
```

Authentication is controlled through `config/site-config.json`, `.env`, and Playwright storage-state files under `.auth/`.

### Default public-page behavior

For public migrations, keep authentication disabled:

```json
"authentication": {
  "enabled": false
}
```

When authentication is disabled, the framework opens `sourceUrl` and `targetUrl` directly from the input file. This is the same behavior as earlier versions.

### Target pages require username/password

For the common case where only the target environment is protected, enable target authentication:

```json
"authentication": {
  "enabled": true,
  "source": {
    "enabled": false
  },
  "target": {
    "enabled": true,
    "mode": "autoLogin",
    "loginUrl": "",
    "loginUrlStrategy": "firstTargetUrl",
    "usernameEnv": "AEM_TARGET_USERNAME",
    "passwordEnv": "AEM_TARGET_PASSWORD",
    "storageStatePath": ".auth/target-storage-state.json",
    "selectors": {
      "username": "input[name='username'], input[name='email'], input[type='email'], #username, #email",
      "next": "button:has-text('Next'), button:has-text('Continue'), input[type='submit']",
      "password": "input[name='password'], input[type='password'], #password",
      "submit": "button[type='submit'], input[type='submit'], button:has-text('Sign in'), button:has-text('Login'), button:has-text('Log in')"
    },
    "postLogin": {
      "waitForSelector": "main, [role='main'], .cmp-container, body",
      "timeoutMs": 60000,
      "additionalWaitMs": 3000,
      "requireUrlChange": false,
      "verifyAfterLogin": true,
      "verificationUrl": "",
      "loginPageSelectors": [
        "input[type='password']",
        "input[name='password']",
        "#password"
      ],
      "failIfLoginPageStillVisible": true,
      "waitForRedirectCompletion": true,
      "redirectUrlPatterns": [
        "b2clogin.com",
        "login.microsoftonline.com",
        "okta.com",
        "/oauth2/",
        "/authorize",
        "/redirect.html",
        "id_token=",
        "code="
      ],
      "maxRedirectWaitMs": 60000,
      "stableUrlWaitMs": 2500,
      "saveSessionStorage": true
    }
  }
}
```

If `loginUrl` is provided, the framework uses that URL to login. If `loginUrl` is blank, the framework uses the first `targetUrl` from the input file. This supports protected pages that automatically redirect to a login page.

Credentials go into `.env`:

```env
AEM_TARGET_USERNAME=your.username@example.com
AEM_TARGET_PASSWORD=yourPassword
```

Do not commit `.env` or `.auth/` to Git.

### Auto-login command

Use this when the login page has automatable username/password fields:

```bash
npm run auth:login -- --config config/site-config.json --input input/urls.xlsx --side target
```

This command:

1. Opens the configured login URL, or first target URL if `loginUrl` is blank.
2. Fills username/password from environment variables.
3. Clicks Next if the optional `selectors.next` flow is configured.
4. Clicks submit.
5. Waits for the configured post-login state.
6. Opens the first target URL from Excel again, unless `postLogin.verificationUrl` is provided or `verifyAfterLogin` is false.
7. Fails clearly if the login form is still visible after verification.
8. Saves cookies/localStorage to `.auth/target-storage-state.json` and sessionStorage to `.auth/target-session-storage.json`.

Then run validation normally:

```bash
npm run validate -- --input input/urls.xlsx --config config/site-config.json
```

During validation, target pages reuse the saved storage state. Source pages remain public unless source authentication is also enabled.

### Auto-login during validation

If authentication is enabled, mode is `autoLogin`, and the storage-state file does not exist, `npm run validate` will automatically create and verify the storage state before validation starts.

If the storage-state file already exists, the framework reuses it. To force a fresh login, set:

```json
"forceRefreshStorageState": true
```

### Manual login for SSO/MFA/CAPTCHA

For SSO, MFA, Okta, Adobe IMS, Azure AD, or CAPTCHA-protected login, use manual login mode:

```json
"authentication": {
  "enabled": true,
  "target": {
    "enabled": true,
    "mode": "manualLogin",
    "loginUrl": "",
    "loginUrlStrategy": "firstTargetUrl",
    "storageStatePath": ".auth/target-storage-state.json"
  }
}
```

Then run:

```bash
npm run auth:manual -- --config config/site-config.json --input input/urls.xlsx --side target
```

The framework opens a headed browser. Complete the login manually. Once the protected page is accessible, press Enter in the terminal. The session will be saved and reused by validation.

### Source and target both require login

Enable both profiles and run auth creation for both sides:

```bash
npm run auth:login -- --config config/site-config.json --input input/urls.xlsx --side both
```

or for manual login:

```bash
npm run auth:manual -- --config config/site-config.json --input input/urls.xlsx --side both
```

The framework stores separate sessions:

```text
.auth/source-storage-state.json
.auth/target-storage-state.json
```

### Authentication priority

The framework follows this priority:

1. If `authentication.enabled = false`, no login is attempted and public-page validation runs directly.
2. If authentication is enabled and storage state already exists, it is reused.
3. If authentication is enabled and `loginUrl` is provided, that URL is used for login.
4. If authentication is enabled and `loginUrl` is blank, the first source/target URL from Excel is used based on `loginUrlStrategy`.
5. Auto-login fills username/password using configured selectors and `.env` credentials.
6. Manual login is used for SSO/MFA/CAPTCHA or complex login flows.


### Post-login verification behavior

For auth runs, the framework does not save storage state immediately after clicking Submit. It first verifies that authentication is usable.

Default behavior:

1. Login through `loginUrl` if provided, otherwise through the first source/target URL from Excel.
2. Fill username/password and submit.
3. Wait for optional `postLogin.waitForUrlPattern` and/or `postLogin.waitForSelector`.
4. Open the first real source/target URL from Excel again.
5. Wait until OAuth/B2C redirect URLs such as `b2clogin.com` or `redirect.html?code=...` have settled.
6. Check that login-page selectors such as password fields are not still visible.
7. Only then save `.auth/source-storage-state.json` / `.auth/target-storage-state.json`.
8. Also save `.auth/source-session-storage.json` / `.auth/target-session-storage.json` for Azure B2C/MSAL-style applications that keep tokens in sessionStorage.

If both source and target require authentication, create both states in one command:

```bash
npm run auth:login -- --config config/site-config.json --input input/urls.xlsx --side both
```

Or run each side separately:

```bash
npm run auth:login -- --config config/site-config.json --input input/urls.xlsx --side source
npm run auth:login -- --config config/site-config.json --input input/urls.xlsx --side target
```


### Azure B2C / OAuth redirect login support

For login flows that redirect through Azure B2C/OAuth, for example `b2clogin.com` and then back to `/redirect.html?code=...&id_token=...`, the framework now waits for the redirect/token-processing URL to settle before opening the protected URL for verification.

It also saves and restores `sessionStorage` because some MSAL/Azure B2C implementations keep tokens there, while Playwright's normal `storageState` only stores cookies and localStorage.

For single-page username/password forms, do not configure `selectors.next`. Add `selectors.next` only for true two-step login pages where username and password are on separate screens.

## Auth login cookie banner handling

During `auth:login` and `auth:manual`, the framework now attempts to handle configured cookie banners before filling credentials and again before clicking submit. This helps when the same login page shows the cookie banner at the bottom on one machine but as a blocking modal overlay on another VDI/browser.

Configure these selectors in `config/site-config.json` under `cookieBanner`:

```json
"cookieBanner": {
  "enabled": true,
  "acceptSelectors": [
    "#onetrust-accept-btn-handler",
    "button:has-text('Accept All')",
    "button:has-text('Aceptar todo')",
    "button:has-text('Aceptar')"
  ],
  "closeSelectors": [
    ".cookie-close",
    "button:has-text('Close')",
    "button:has-text('Cerrar')"
  ],
  "declineSelectors": [
    "button:has-text('Decline Non-Required')",
    "button:has-text('Rechazar')"
  ]
}
```

## Auth field readiness and VDI layout handling

Auto-login uses a generic safe interaction flow for username, optional Next, password, and Submit:

1. Wait for the element to be visible.
2. Scroll the element into view if needed.
3. Fill or click the element.
4. Verify username/password fields have values before proceeding.
5. Handle the cookie banner again before submit.

This is intended to work in both headed and headless mode, including VDI layouts where the password or submit button may shift after accepting cookies.

Optional tuning is available per source/target auth profile:

```json
"authTiming": {
  "waitAfterCookieMs": 700,
  "waitAfterUsernameMs": 200,
  "waitAfterNextMs": 500,
  "waitBeforePasswordMs": 300,
  "waitAfterPasswordMs": 300,
  "waitBeforeSubmitMs": 700,
  "elementActionTimeoutMs": 30000
}
```

Keep these values low unless the login page is unstable. The framework primarily waits for real element readiness, so fixed waits are only small buffers.
