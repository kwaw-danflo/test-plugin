---
name: commercial-credit-memo
description: Truist commercial credit memo methodology. Section structure, ratio definitions, NAICS-aggregated peer analysis, covenant compliance framework, Truist-branded HTML/PDF output. Use whenever drafting, refreshing, or auditing a commercial credit memo for a C&I borrower at Truist Bank — covers C&I working capital lines, term loans, revolvers, and middle-market deals up to roughly $250M facility size. Trigger on phrases like "draft a credit memo", "refresh the memo", "covenant compliance", "risk rating writeup", or any request to produce or update a commercial loan underwriting document.
---

# Truist Commercial Credit Memo — Methodology

How to structure, populate, and render a Truist commercial credit memo. Deep mechanics are split across references — load only what you need:

| Reference | When to load |
|---|---|
| `references/memo-sections.md` | When writing the memo body — what each of the 13 sections must contain |
| `references/ncino-data-inventory.md` | When querying Salesforce/nCino — every object + field the agent reads |
| `references/ratio-definitions.md` | When computing ratios from the spread |
| `references/peer-aggregation.md` | When building the peer comp set from EDGAR |
| `references/covenant-checks.md` | When testing covenants and flagging compliance |

## When this skill applies

- Drafting a commercial credit memo for a C&I borrower
- Refreshing a memo with new quarter financials
- Auditing an existing memo for methodology consistency
- Producing a covenant compliance report or peer comparison (subsets of the full memo)

Not in scope: capital markets memos, syndicated loan offering memos, leveraged finance IC memos, or CRE underwriting (cap-rate-driven, separate framework).

**Related**: the `deal-summary-widget` skill is the lightweight precursor — it renders an inline one-screen widget summarizing the same borrower. Use the widget when the user wants a "quick look"; use this skill when they want the full underwriting workspace.

## Workflow

1. Load `memo-sections.md` for the section spec
2. Load `ncino-data-inventory.md` and pull all the borrower/loan/covenant/collateral/guarantor/rating records from Salesforce
3. Fetch the Boom spread for the current period's financials
4. Load `ratio-definitions.md` and compute the full ratio set
5. Load `peer-aggregation.md` and build the comp set from EDGAR
6. Load `covenant-checks.md` and run the compliance framework
7. Render `assets/memo-template.html` to the Cowork artifact panel
8. Hand off to the `pdf` skill for export

## The ratio set

Compute the full set every memo. Display leverage / coverage / liquidity / growth on the Executive Summary; full set in the Financial Analysis ratio dashboard.

| Category | Ratios |
|---|---|
| Leverage | Total Leverage, Funded Debt/EBITDA, Net Leverage, Senior Secured Leverage |
| Coverage | DSCR, FCCR, Interest Coverage |
| Liquidity | Current Ratio, Quick Ratio, Liquidity ($) |
| Profitability | Gross Margin, Operating Margin, EBITDA Margin, Net Margin, ROA, ROE |
| Efficiency | DSO, DPO, DIO, Cash Conversion Cycle |
| Growth | Revenue YoY, Revenue 3-Yr CAGR, EBITDA YoY |

## Output

Two synchronized formats: live HTML artifact in Cowork's right panel (uses `assets/memo-template.html`), then PDF via the `pdf` skill (saves to `output/<borrower-slug>-credit-memo-<YYYY-MM-DD>.pdf`). Same document. HTML is the working draft; PDF is the deliverable uploaded to nCino.

## Branding

Tokens live in `../../assets/brand-tokens.css`. The classification banner `TRUIST — INTERNAL — DRAFT, PENDING CREDIT COMMITTEE REVIEW` appears on every page in primary purple (#2D1A47). Logo inlined from `../../assets/truist-wordmark.svg`. See `../../assets/brand-notes.md` for what's official Truist vs. derived.

## When to ask vs. proceed

**Ask** when: multiple Account candidates match the borrower; multiple loans on the Account; Boom spread fails or hangs; a covenant computes to a breach (confirm whether to flag in Executive Summary or escalate to RM first); peer set has fewer than 3 clean public peers (broaden NAICS or accept smaller).

**Proceed** when: data is unambiguous; the methodology specifies a single answer; the user has already disambiguated.

## Failure modes

These are the mistakes that make memos fail committee review. Avoid each:

- **Estimating without sourcing.** If a figure isn't in the source, write `[not in source system; flagged for RM]` — don't guess.
- **Industry "average" without naming the peer set.** Always name the peers when citing a median.
- **Treating Total Leverage and Senior Secured Leverage as interchangeable.** Compute both, test the right one against each covenant.
- **Covenant EBITDA vs. reported EBITDA.** Use *covenant EBITDA* per the credit agreement when testing covenants; the difference can flip a flag.
- **Acquisition contribution rolled forward as organic.** Decompose growth into acquisition vs. same-store when M&A occurred mid-period.
- **LTM EBITDA from fewer than 4 quarters without flagging.** Don't silently extrapolate.
- **Silent risk-rating change.** If the proposed rating differs from the rating on file in nCino, surface the change explicitly.
