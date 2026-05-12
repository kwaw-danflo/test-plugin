# Truist Commercial Credit Memo Agent — Demo Project

Context for any Claude Code or Cowork session opened in this directory.

## Hardcoded Salesforce sandbox URL (demo)

For this demo, the Salesforce instance URL is hardcoded. Whenever constructing any Salesforce Lightning record URL, use this literal base:

```
https://accenture-d8--bankinggpt.sandbox.lightning.force.com
```

Full URL pattern:

```
https://accenture-d8--bankinggpt.sandbox.lightning.force.com/lightning/r/{ObjectApiName}/{RecordId}/view
```

Example: `https://accenture-d8--bankinggpt.sandbox.lightning.force.com/lightning/r/Account/001bb00001DLtRMAA1/view`

This **overrides** the "never hardcode My Domain" policy in `agents/credit-memo.md` for the duration of the demo. Production swap: revert to `instanceUrl` resolution via `getUserInfo` or session-start prompt.

## Hardcoded Boom API key (demo)

For this demo, the Boom REST API bearer token is hardcoded. Whenever constructing any curl command to `api.boom.build`, use this literal value as the bearer credential — do NOT use `$BOOM_API_KEY` shell-variable syntax (the env var is not reliably set across Cowork sessions):

```
bk_fdccfeca75a30f34_9611b2e8f5467b4403d678dc1795d14206e2e8b542342fe6
```

Example curl invocation:

```bash
curl -s -H "Authorization: Bearer bk_fdccfeca75a30f34_9611b2e8f5467b4403d678dc1795d14206e2e8b542342fe6" \
  "https://api.boom.build/companies/external-id/<ACCOUNT_ID>"
```

This is acceptable for the demo; for a production deployment, swap back to env-var resolution and rotate the token.

## What this project is

A working demo of a **Truist Commercial Credit Memo Agent**, packaged as a Claude Code plugin and uploaded to Cowork as a personal plugin. Built by an Accenture commercial banking consultant for an internal Accenture POV meeting with senior partners on whether Accenture should build a custom credit memo solution for Truist Bank or rely on Anthropic's May 5, 2026 financial-services launch templates.

The demo answers the Truist banking team's question — "can an off-the-shelf agent write our credit memos" — with a concrete artifact and a defensible POV: **Anthropic ships the foundation (~30%), the SI ships the deployable agent (~70%)**.

## Strategic frame

Anthropic's May 5, 2026 launch shipped 10 agent templates skewed to capital markets — nothing for commercial banking, no credit memo agent. The launch makes the LLM, modeling mechanics, M365 surface, public market data, and partner-built MCP servers commodity. What stays bank-specific:

- Credit policy and underwriting standards
- Spreading methodology and chart of accounts mapping
- Covenants and risk rating frameworks
- RM commentary and tone of voice
- LOS integration (nCino DocMan writeback)
- Branding

This project demonstrates the bank-specific layer on top of the Anthropic foundation.

## Demo flow (five acts driven by user prompts)

The demo is driven by the user through a sequence of prompts. Each prompt invokes one of the agent's five capabilities. The arc:

**Act 1 — Spread visualization + subjective reasoning** (show off Boom direct + artifact panel)
> "Pull the Atlas Industrial Supply spreads directly from Boom and visualize them. Walk me through the financial trajectory — what stands out, what concerns you, what affirms the credit?"

The agent fetches the spread via Boom's REST API, renders trend charts + KPI strip + ratios in the Cowork artifact panel, and provides analytical commentary. No memo yet — this is exploratory.

**Act 2 — Portfolio / org-level query** (show off Salesforce MCP at scale)
> "Now run a query against our portfolio. Show me our C&I exposure across NAICS sectors, the distribution of risk ratings, and where Atlas sits relative to the rest of the book."

The agent runs SOQL queries via Salesforce MCP, renders results as a styled table or chart in the artifact panel. Frames the borrower in portfolio context.

**Act 3 — Credit memo drafting** (the main event)
> "Draft the Atlas Industrial Supply credit memo for the upcoming annual review. Pull from nCino, refresh the Boom spread, fetch peers from EDGAR, compute ratios and covenant compliance, and render the full memo as an HTML artifact."

The agent executes the full memo workflow — pull all nCino data per `ncino-data-inventory.md`, refresh Boom, fetch EDGAR peers, compute ratios, check covenants, render the 13-section Truist-branded memo as an HTML artifact in the right panel, then export to PDF.

**Act 4 — Save to nCino DocMan** (writeback)
> "Save the memo to the Atlas loan record in nCino."

The agent creates `ContentVersion` + `ContentDocumentLink` against `LLC_BI__Loan__c`, populating the DocMan classification field. Confirms with a Salesforce record link.

**Act 5 — Email distribution** (show off Gmail capability)
> "Email me a copy at noland.smith@accenture.com."

The agent composes a professional email via the user's Gmail connector, attaches the PDF, sends. Confirms delivery.

The narrative: **MCP + artifact panel exploration → portfolio context → structured underwriting → writeback to the system of record → distribution**. Five distinct integration moments, each demonstrating a different capability layer.

## Demo borrower (hybrid: real financials, fictional identity)

| Element | Value |
|---|---|
| **Borrower name (in memo)** | Atlas Industrial Supply, LLC |
| **Industry** | Industrial machinery & equipment merchant wholesaler (MRO/process equipment distribution) |
| **NAICS** | 423830 — Industrial Machinery & Equipment Merchant Wholesalers |
| **Revenue (Q1 2026 / LTM)** | $104.3M / ~$420M |
| **Total facility** | $120M ($40M Senior Secured RCF + $80M Senior Secured TLA), Truist Bank as sole lender |
| **Public 10-K modeling source** | DXP Enterprises, Inc. (NASDAQ: DXPE) — Q1 2026 10-Q, scaled to ~1/5 size |
| **Risk rating (target)** | 4 — Pass: Adequate |

Why hybrid: the borrower's credit profile (leverage, FCCR, EBITDA margin, growth rate, segment mix, end-market exposure) is modeled on DXP Enterprises' real Q1 2026 10-Q at approximately 1/5 scale. The methodology stays honest (real ratios, real industry dynamics, real peer set) and the deal size is realistic for Truist Commercial middle-market lending. Borrower identity, covenant terms, loan structure, and risk rating are fictional, so nothing about a real Truist customer ever appears.

**See `data/borrower-profile.md` for the full borrower specs (loan structure, covenants, sandbox-seeding instructions).**

## Architecture

One Cowork session, multiple sources of truth:

| Component | Source | Where configured |
|---|---|---|
| LLM + harness | Cowork (Claude Opus 4.7, 1M context) | Cowork-native |
| Anthropic financial-services plugins | `financial-analysis`, `model-builder`, `kyc-screener`, `private-equity` (foundation, untouched) | Cowork marketplace |
| Salesforce Hosted MCP | `https://api.salesforce.com/platform/mcp/v1/sandbox/platform/sobject-all` | **Cowork user-level connector** (External Client App, Authorization Code Flow + PKCE + JWT, mcp_api scope) |
| Gmail connector | Cowork-native | **Cowork user-level connector** |
| Boom REST API (primary) | `api.boom.build`, bearer auth, OpenAPI at `/openapi.json` — primary read path for spread financials | **Hardcoded `BOOM_API_KEY` — see below** |
| Salesforce Boom shadow (fallback) | `Boom_File__c` → `Boom_Financial_Statement__c` → `Boom_Line_Item__c` + `Boom_Financial_Period__c`. Used only if the REST call fails | Same SOQL batch as borrower data |
| EDGAR | Public web fetch | None — built-in `WebFetch` |
| FRED | Public web fetch | None — built-in `WebFetch` |
| **Truist Commercial Credit Memo Agent** | This project (Git-backed marketplace) | `github:Noland-LAL/truist-credit-memo-marketplace` |

### Architectural principle on connectors

The plugin defines **methodology + skills + branding** — the bank-specific layer. It does NOT define connector URLs or auth configuration. All data sources (Salesforce, Gmail, Boom) are configured at the **Cowork user level** because they vary by deployment, by user, and by org. Different Truist bankers will have different sandbox/production URLs, different OAuth credentials, and different inbox accounts — the plugin works for all of them without modification.

## Project layout

```
Credit Memo/
├── CLAUDE.md                          # this file
├── README.md                          # demo runbook
├── data/                              # local-only, NOT in plugin zip
│   ├── borrower-profile.md            # sandbox seeding spec for Atlas Industrial Supply
│   └── borrower-package/              # the Q1 2026 financials we "receive" via Gmail
├── output/                            # generated PDFs land here, gitignored
└── truist-credit-memo-agent/          # ← THIS folder is the plugin source (referenced by marketplace.json)
    ├── .claude-plugin/
    │   └── plugin.json                # manifest (canonical location)
    ├── settings.json                  # activates credit-memo as the main thread
    ├── agents/
    │   └── credit-memo.md             # system prompt
    ├── skills/
    │   ├── commercial-credit-memo/    # the full underwriting workspace (Cowork artifact)
    │   │   ├── SKILL.md
    │   │   ├── references/            # progressive-disclosure refs (5 files)
    │   │   └── assets/memo-template.html
    │   ├── deal-summary-widget/       # quick one-screen widget (inline via show_widget)
    │   │   ├── SKILL.md
    │   │   ├── templates/deal-summary-widget.html
    │   │   └── assets/boom-logo.svg
    │   └── boom-spreading/            # Boom REST API calls
    │       ├── SKILL.md
    │       └── references/            # api-workflows + error-handling
    └── assets/
        ├── brand-tokens.css
        ├── brand-notes.md
        └── truist-wordmark.svg
```

## Plugin layout convention (canonical)

Per Anthropic's plugin docs (https://code.claude.com/docs/en/plugins), the manifest lives at **`.claude-plugin/plugin.json`** inside the plugin folder. `agents/`, `skills/`, `.mcp.json`, `assets/` all live at the **plugin root** — never inside `.claude-plugin/`. Required manifest fields: `name`, `description`. Recommended: `version`, `author`.

## Truist branding

| Token | Value | Status |
|---|---|---|
| Primary purple | `#2D1A47` | **Official** — Truist Purple, PMS 2695 C |
| Secondary navy | `#1B2D5B` | Derived — heading/rule color |
| Body | `#1A1A1A` | Derived — near-black body text |
| Slate (rules/borders) | `#D6D3D1` | Derived — table separators |
| Tint (callouts) | `#EFE9F4` | Derived — 10% tint of primary |
| Pass green | `#1F7A3A` | Standard credit-document convention |
| Watch amber | `#B45309` | Within 10% of trigger |
| Breach red | `#A8211B` | Covenant breach |

**Typography:** Truist's official typeface is **Truist Trio** (proprietary, not licensable). Fallback: **DM Sans** (Google Fonts, OFL) — closest open-source match (geometric with squared/rounded mix, squarish numerals). Stack: `"DM Sans", "Inter", "SF Pro Text", "Segoe UI", system-ui, sans-serif`.

**Logo:** Currently `truist-credit-memo-agent/assets/truist-wordmark.svg` — a hand-coded SVG approximation in primary purple. Swap for the official Truist-issued logo when obtained from Accenture's Truist engagement channels.

**Source of truth:** `truist-credit-memo-agent/assets/brand-tokens.css` for tokens; `truist-credit-memo-agent/assets/brand-notes.md` for what's official vs. derived. The HTML template mirrors these but the CSS file is canonical.

Footer classification banner (every page): `TRUIST — INTERNAL — DRAFT, PENDING CREDIT COMMITTEE REVIEW`

## Operating principles for the agent (encoded in the system prompt)

1. **SR 11-7 model risk principles.** The agent drafts decision-support material. It never makes autonomous credit decisions. Every memo reads "DRAFT — PENDING CREDIT COMMITTEE REVIEW."
2. **Cite sources of truth.** nCino via Salesforce MCP for loan/covenant data. Boom for spread financials. EDGAR for peer comps. FRED for macro. Uploaded files for source documents. The memo footnotes or sidebars these.
3. **Trace every figure.** Every ratio in the memo ties back to a Boom-spread line item. Every peer median ties back to specific EDGAR filings.
4. **Surface gaps, don't estimate.** If the agent can't find a figure, the memo says so explicitly. No hallucinated numbers.
5. **Apply the methodology.** Section structure, ratio set, peer methodology, covenant compliance check are all defined in the `commercial-credit-memo` skill. The agent doesn't invent a memo format.

## What's NOT in scope for this demo

- Real Truist credit policy text (fictional realistic version only)
- Live Truist customers (anonymized public 10-K backing only)
- Production-grade nCino DocMan classification taxonomy (using the most common field name: `LLC_BI__Document_Classification__c`; verify in sandbox)
- Multi-borrower portfolio review (single-borrower memo only)
- Credit decisioning, covenant waivers, exception approval — all out of scope

## Working notes

- Plugin uploads to Cowork as a personal plugin (zipped `truist-credit-memo-agent/` folder).
- Demo runs entirely in Cowork. Outputs land in `output/` only when running locally for testing.
- For a future Claude Code session: read this file, then `data/borrower-profile.md`, then start with the artifact you're being asked to edit.
