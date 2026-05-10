# Truist Commercial Credit Memo Agent — Demo Project

Context for any Claude Code or Cowork session opened in this directory.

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

## Demo flow (the one prompt the agent should handle end-to-end)

> "I just got an email from [Borrower] with their Q1 2026 financials attached. Find the email in my Gmail, upload the attachment to Boom for spreading, pull the loan record + covenants from BankingGPT sandbox via Salesforce MCP, fetch a NAICS-aggregated peer set from EDGAR for benchmarking, draft a Truist Commercial Credit Memo, render it as an HTML artifact for live review, generate a Truist-branded PDF, and upload to nCino as a draft document on the loan's DocMan record."

Output: HTML artifact in Cowork's right panel → PDF (via the `pdf` skill) → uploaded to nCino as `ContentVersion` + `ContentDocumentLink` against `LLC_BI__Loan__c`, populating DocMan classification for the Credit Memo placeholder.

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
| Boom REST API | `api.boom.build`, bearer auth, OpenAPI at `/openapi.json` | **Cowork environment variable `BOOM_API_KEY`** |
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
    │   ├── commercial-credit-memo/
    │   │   ├── SKILL.md               # methodology entry point
    │   │   ├── references/            # progressive-disclosure refs
    │   │   │   ├── memo-sections.md
    │   │   │   ├── ratio-definitions.md
    │   │   │   ├── peer-aggregation.md
    │   │   │   └── covenant-checks.md
    │   │   └── assets/
    │   │       └── memo-template.html
    │   └── boom-spreading/
    │       ├── SKILL.md
    │       └── references/
    │           ├── api-workflows.md
    │           └── error-handling.md
    └── assets/
        ├── truist-logo.png
        └── brand-tokens.css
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
