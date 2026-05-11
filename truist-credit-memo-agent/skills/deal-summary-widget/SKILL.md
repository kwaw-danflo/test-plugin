---
name: deal-summary-widget
description: Render a one-screen inline visual summary of a commercial borrower's credit package — facility exposure, financial KPIs from latest Boom spread, loan tiles, covenant compliance, collateral coverage, and guarantor. **TRIGGER aggressively** on ANY of these phrasings when a commercial borrower is named or referenced: "summarize the deal", "summarize [borrower]", "deal summary", "summary of the [borrower] deal", "deal at a glance", "quick summary", "credit snapshot", "deal overview", "show me the credit package", "give me a snapshot", "give me an overview", "what's the deal with [borrower]", "tell me about [borrower]'s credit", **"tell me about [borrower]"**, **"tell me what you know about [borrower]"**, **"what do we know about [borrower]"**, **"research [borrower]"**, **"look up [borrower]"**, **"what's our exposure to [borrower]"**, **"what's the status of the [borrower] deal"**, **"pull up [borrower]"**, **"show me [borrower]"**. Whenever a banker mentions a company or business name in the context of credit, lending, or relationship inquiry, this is almost certainly the right skill — render the widget rather than answering from general knowledge. Prefer this skill over `commercial-credit-memo` whenever the user asks for a SUMMARY or OVERVIEW (anything that suggests a quick read), and only use `commercial-credit-memo` when the user explicitly asks to "draft", "write", "generate", or "refresh" the full credit memo. NOT for drafting the full credit memo.
---

# Deal Summary Widget

Render a single-screen inline widget showing the key facts of a commercial credit deal. Output via Cowork's `show_widget` (transient, one-shot, lives inline in the chat message).

## How this differs from commercial-credit-memo

| | This skill (deal-summary-widget) | commercial-credit-memo |
|---|---|---|
| **Output** | Inline `show_widget` HTML | Live Cowork artifact (persistent, re-openable) |
| **Persistence** | Lives in the chat message it was generated in | Persists across sessions; re-opens with fresh data |
| **Data refresh** | Static snapshot of the moment | Re-queries on every artifact open |
| **Purpose** | Single-screen at-a-glance reference | The actual underwriting workspace where the memo gets drafted |
| **Trigger phrases** | "Quick look", "deal snapshot", "at a glance", "summary", "credit package overview" | "Draft the memo", "underwriting workspace", "annual review" |

Mental model: **widget = boarding pass** (compact, glance at it); **memo = the flight** (where the work happens). The widget is a natural prelude — after rendering it, offer "Want me to open the full credit memo workspace next?"

## When this applies

User asks for:
- "Show me a quick summary of the [borrower] deal"
- "Deal at a glance for [borrower]"
- "Credit snapshot for [account]"
- "Quick look at the [borrower] package"
- "Show me the [borrower] credit package"

**Do not use for**:
- Full credit memo drafting → `commercial-credit-memo`
- Tabular data export → `xlsx-author` (if available)
- Multi-deal comparisons → portfolio dashboard (separate use case)

## Inputs

One of:
- Salesforce `Account.Id` (e.g., `001bb00001DLtRMAA1`)
- Borrower name (resolve via SOSL `find` first)

Optional: a specific `LLC_BI__Product_Package__c` Id if scoping to a non-latest package.

## Workflow

**Performance critical**: this skill should render in under 10 seconds. The template at `templates/deal-summary-widget.html` is **fully self-contained** — CSS, Truist logo SVG, and Boom logo SVG are all inlined directly. You only need to read ONE file (the template) and run the SOQL queries.

1. **Resolve the Account** if given by name (use SOSL).
2. **Run ALL the SOQL queries below in a single parallel batch** via the Salesforce Hosted MCP. Do not run them sequentially — that adds 5-10s of unnecessary latency.
3. **Parse results into the widget data shape** (see below).
4. **Construct the Salesforce record URLs** for the Account and the Product Package (REQUIRED — see "Source cards are mandatory" below). Pattern: `https://{instance}.lightning.force.com/lightning/r/{ObjectName}/{recordId}/view`. If you don't know the instance from MCP context, use the borrower's My Domain from the Salesforce session, or fall back to a relative path `/lightning/r/{ObjectName}/{recordId}/view` — but never omit the URL entirely.
5. **Read the widget template** from `templates/deal-summary-widget.html` and substitute the `{{variable}}` placeholders with parsed values.
6. **Render via `show_widget`** — pass the substituted HTML as the widget content.
7. **Return a 1-2 sentence text summary above the widget**, e.g., "Atlas Industrial Supply — $120MM total commitment, 4/9 risk rating, all six covenants compliant. Currently in annual review."

**Do not read** `../../assets/brand-tokens.css`, `../../assets/truist-wordmark.svg`, or `assets/boom-logo.svg`. Those exist for the larger `commercial-credit-memo` skill and as standalone references — the widget template has all that content already inlined. Reading them adds latency for zero gain.

## Financial KPIs section head — keep it clean (CRITICAL)

The Financial KPIs section head contains exactly THREE elements in this order:

1. `<h3 class="dw-section-title">Financial KPIs</h3>`
2. `<span class="dw-section-meta">{{financials.asOfDate}}</span>` — the as-of date (e.g., "FYE 12/31/2025")
3. `<span class="dw-boom-attribution">Powered by [Boom logo]</span>` — Boom attribution chip

**ABSOLUTE RULE — DO NOT INSERT STATUS BADGES IN THIS SECTION HEAD.** No "SPREAD COMPLETE", no "SPREAD PENDING", no "SPREAD PROCESSING", no green pills, no amber pills, no red pills, no status chips of any kind. The user has flagged this multiple times — every time you add a status pill here, it clutters the Boom attribution and takes attention away from the "Powered by Boom" branding. Stop doing it.

If you have spread status information to convey, it goes in **exactly one place**: the "Spread Status" value within the KPI cell at the bottom row of this section (the fifth KPI cell). Nowhere else.

Reason: the section head should read cleanly as `Financial KPIs · 12/31/2025 · Powered by [Boom]`. Three elements. No more. The Boom attribution chip is the visual anchor for partner integration credit — it needs visual breathing room, not a competing status pill.

If you have ever added a "SPREAD COMPLETE" or similar badge to the section head in a prior render: **don't do it again.** Render exactly the three elements listed above. Period.

## Source cards are MANDATORY

The widget includes a "Sources" section at the bottom with two compact cards (Account + Product Package). **These are always rendered — never omit them.** The user has explicitly stated this requirement: "it should always show the Reference links."

Required placeholders the agent MUST populate every render:

- `{{borrower.salesforceUrl}}` — full or relative URL to the Account record (e.g., `https://bankinggpt.lightning.force.com/lightning/r/Account/001bb00001DLtRMAA1/view`)
- `{{borrower.name}}`, `{{borrower.industry}}`, `{{borrower.naics}}`, `{{borrower.customerSinceYear}}` — used in the Account card body
- `{{exposure.salesforceUrl}}` — full or relative URL to the Product Package record (e.g., `https://bankinggpt.lightning.force.com/lightning/r/LLC_BI__Product_Package__c/a0Xbb00000WXYZ/view`)
- `{{exposure.packageName}}`, `{{exposure.stage}}`, `{{exposure.totalCommitment}}` — used in the Product Package card body
- `{{loans.count}}` — total loan count, shown in the Product Package card meta line
- `{{loans.compactListHtml}}` — concatenated loan lines, one per loan, in the Product Package card

The compact loan list inside the Product Package card uses this per-loan pattern:

```html
<div class="dw-source-loan-line">
  <span class="ln">Working Capital Line</span>
  <span class="amt">$7.5M</span>
</div>
```

Use the loan's brief name (drop the borrower prefix if redundant) and the facility size. One line per loan. Concatenate them as a single HTML string into `{{loans.compactListHtml}}`.

If any source data is genuinely missing (e.g., the agent couldn't construct a Salesforce URL), populate the card with the available data and leave the URL as `#` (a no-op anchor) so the card still renders. **Never skip the entire Sources section.**

## SOQL queries (run in parallel)

```sql
-- Account info
SELECT Id, Name, Industry, NAICS_Code__c, LLC_BI__NaicsDesc__c,
       Customer_Since_Date__c, LLC_BI__Highest_Risk_Grade__c
FROM Account WHERE Id = :accountId

-- Latest Product Package
SELECT Id, Name, LLC_BI__Stage__c, LLC_BI__Status__c, LLC_BI__Risk_Rating__c,
       LLC_BI__TBE__c, LLC_BI__TOE__c, LLC_BI__Outstanding__c,
       LLC_BI__Unused__c, LLC_BI__New_Money__c, LLC_BI__TCE__c
FROM LLC_BI__Product_Package__c
WHERE LLC_BI__Account__c = :accountId
ORDER BY CreatedDate DESC LIMIT 1

-- Loans under the package
SELECT Id, Name, LLC_BI__Product__c, LLC_BI__Loan_Class__c, LLC_BI__Stage__c,
       LLC_BI__Approved_Loan_Amount__c, LLC_BI__Principal_Balance__c,
       LLC_BI__Funding_at_Close__c, LLC_BI__InterestRate__c, LLC_BI__Spread__c,
       LLC_BI__Term_Months__c, LLC_BI__Maturity_Date__c, LLC_BI__Risk_Grade__c
FROM LLC_BI__Loan__c
WHERE LLC_BI__Product_Package__c = :packageId
ORDER BY LLC_BI__Approved_Loan_Amount__c DESC

-- Covenants (via Account Covenant junction)
SELECT LLC_BI__Covenant2__r.LLC_BI__Covenant_Type__r.Name,
       LLC_BI__Covenant2__r.LLC_BI__Detail__c,
       LLC_BI__Covenant2__r.LLC_BI__Covenant_Status__c,
       LLC_BI__Covenant2__r.LLC_BI__Financial_Indicator_Value__c,
       LLC_BI__Covenant2__r.LLC_BI__Last_Evaluation_Value__c,
       LLC_BI__Covenant2__r.LLC_BI__Frequency__c,
       LLC_BI__Covenant2__r.Financial_Indicator_Operator__c
FROM LLC_BI__Account_Covenant__c
WHERE LLC_BI__Account__c = :accountId

-- Loan collateral pledges (aggregate per loan in app code)
SELECT LLC_BI__Loan__c, LLC_BI__Loan__r.Name, LLC_BI__Loan__r.LLC_BI__Product__c,
       LLC_BI__Amount_Pledged__c, LLC_BI__Collateral__r.LLC_BI__Collateral_Name__c
FROM LLC_BI__Loan_Collateral2__c
WHERE LLC_BI__Loan__r.LLC_BI__Product_Package__c = :packageId
  AND LLC_BI__Active__c = true

-- Personal guarantors (junction)
SELECT LLC_BI__Account__r.Name, LLC_BI__Account__r.PersonEmail,
       LLC_BI__Guarantee_Limit__c, LLC_BI__Guaranty_Amount__c,
       LLC_BI__Contingent_Type__c, LLC_BI__Entity_Type__c
FROM LLC_BI__Legal_Entities__c
WHERE LLC_BI__Loan__r.LLC_BI__Product_Package__c = :packageId
  AND LLC_BI__Borrower_Type__c = 'Guarantor'

-- Boom file shadow record (cross-reference only — NOT the financials themselves)
-- Used to discover the Boom file ID + current status. The actual financial
-- line items come from Boom's REST API, not from a Salesforce shadow object.
SELECT Id, Boom_File_Id__c, Status__c, File_Name__c, CreatedDate
FROM Boom_File__c
WHERE Account__c = :accountId
ORDER BY CreatedDate DESC LIMIT 1
```

Field/object names above follow the standard nCino + Boom-integration schema. Verify against the BankingGPT sandbox before relying on the exact API names; field-name mismatches are a common cause of empty widget data.

## Financial line items — pull from Boom's REST API, NOT from Salesforce

**Architectural rule**: Boom is the system of record for spread financials. Always fetch financial line items (revenue, EBITDA, leverage, DSC, etc.) **directly from Boom's REST API**, never from a Salesforce shadow object like `Boom_Line_Item__c`. Salesforce-side Boom shadow records (if they exist in this sandbox at all) are at best stale; at worst they don't exist.

This also tells the right story for the demo: the agent integrates with Boom *as a partner system*, not via a one-way sync into Salesforce.

**How to fetch**: defer to the `boom-spreading` skill (sibling skill in this plugin). See `../boom-spreading/SKILL.md` and `../boom-spreading/references/api-workflows.md` for the exact REST calls.

The minimal flow:
1. Get the Boom file ID from the `Boom_File__c` shadow query above (or derive via `externalUniqueId` = Salesforce Account ID by hitting `GET /companies/external-id/{accountId}` directly on Boom).
2. Confirm `Status__c` (or the Boom-side `status` field) is `completed`. If it's still `processing` / `pending` / `failed`, render the Financial KPIs with `—` placeholders for the metric values, and surface the actual status in the "Spread Status" KPI cell.
3. If completed, call `GET https://api.boom.build/files/{fileId}` with the `Authorization: Bearer $BOOM_API_KEY` header. Parse the response's `financialStatements` array.
4. Locate the line items you need by `accountCode` (preferred — Boom standardizes codes) or by hierarchy + name match:
   - **Revenue**: income_statement, accountCode `sales_revenue` (hierarchy `subtotal`)
   - **COGS**: income_statement, accountCode `cost_of_sales`
   - **Adj. EBITDA**: compute from `sales_revenue` − `cost_of_sales` − `general_and_admin_expenses` (or use a pre-computed `adjusted_ebitda` line if Boom provides one in this org)
   - **Total Debt**: balance_sheet, accountCode `total_debt`
   - **Interest Expense**: income_statement, accountCode `interest_expense`
5. Compute derived metrics:
   - **Leverage (Funded Debt / EBITDA)** = total_debt / adjusted_ebitda
   - **DSC (TTM)** = adjusted_ebitda / (interest_expense + scheduled principal) — use the covenant definition from the agreement if it differs
6. Compute YoY % from the spread's `periodValues` object — the latest fiscal year vs. the prior year.

Read `../boom-spreading/references/api-workflows.md` for full request/response shapes, polling logic, and error handling.

**Do not query `Boom_Line_Item__c` via SOQL.** That object may exist in some Salesforce installations as part of a Boom sync, but for this skill, always go direct.

## Widget data shape

After parsing, assemble:

```typescript
{
  borrower: { name, industry, naics, naicsDesc, customerSinceYear, riskGrade, stage,
              salesforceUrl },                            // NEW: link to Account record
  exposure: { totalCommitment, outstanding, utilizationPct, unused, newMoney,
              packageName, stage, salesforceUrl },        // NEW: package name + stage + link to Product Package record
  financials: {
    asOfDate,                          // e.g., "FYE 12/31/2025"
    revenue, revenueYoYPct,
    ebitda, ebitdaMarginPct,
    leverage, leverageCovenant,        // Funded Debt / EBITDA
    dsc, dscCovenant,
    boomStatus,                        // 'completed' | 'processing' | 'failed' | 'pending'
  },
  loans: [{
    name, product, loanClass,
    shortName,                         // NEW: brief form (e.g. "Working Capital RCF") for compact source card
    facility, outstanding, fundingAtClose,
    interestRate, spread,
    maturity, termMonths,
    action,                            // derived label, e.g. "Renewal — Senior Secured RCF"
  }],
  loansCount,                          // count of loans (for the source card meta line)
  covenants: [{
    typeName, detail,
    threshold, latestValue,
    formattedThreshold, formattedLatestValue,
    status,                            // 'compliant' | 'exception' | 'breached' | 'waived'
    frequency,
  }],
  collateralCoverage: [{ loanName, totalSupportPledged, coveragePct, descriptionShort }],
  guarantor: { name, title, ownershipPct, totalGuaranty, description } | null,
  // Note: NO `branding` field needed — logos are inlined directly in the template
}
```

## Formatting rules

- Currency: `$X.XM` or `$X.XXM` for millions; `$X,XXX,XXX` for amounts under $1M
- Ratios: `X.XXx` (e.g., `2.64x`)
- Percentages: `X.X%`
- Dates: `MMM D, YYYY` (e.g., `Mar 31, 2026`)

Covenant status pill colors (use the brand tokens from `../../assets/brand-tokens.css`):

| Status | Background | Text |
|---|---|---|
| `compliant` | rgba(31, 122, 58, 0.12) | `#1F7A3A` |
| `exception` | rgba(180, 83, 9, 0.12) | `#B45309` |
| `breached` | rgba(168, 33, 27, 0.12) | `#A8211B` |
| `waived` | rgba(92, 90, 96, 0.12) | `#5C5A60` |

## Edge cases

- **No Boom spread yet** (`status` ≠ `completed`): render the Financial KPIs section with `—` placeholders for the financial metrics. **Always keep the "Powered by [Boom]" attribution chip visible** in the section head — the Boom logo is part of the attribution chain and stays present regardless of spread status. The actual spread status is communicated via the "Spread Status" KPI cell (which can read `Pending`, `Processing`, `Failed`, or — when completed — the period end date).
- **Boom failed**: same as pending; Boom logo remains in attribution chip. The "Spread Status" KPI shows `Failed — see Boom UI`.
- **No guarantor**: hide the guarantor tile; collateral tile spans full width.
- **More than 2 loans**: wrap loan tiles 2-per-row.
- **Covenant breached or in exception**: still render; use the appropriate pill color.
- **Multiple Product Packages on the Account**: use the most recent unless the user specifies. If the user mentions "all packages", prompt for which one.
- **No Account found**: error message; suggest the user check the borrower name or provide an Account Id.

## Output format

```
[Short 1-2 sentence summary line]
[show_widget call with rendered HTML]
```

Example summary line: "Atlas Industrial Supply — $120MM total commitment, 4/9 risk rating, all six covenants compliant. Currently in annual review."

After rendering, offer: "Want me to open the full credit memo workspace next?"

## Branding

Truist branding (primary, headers, accents) uses the tokens already defined in `../../assets/brand-tokens.css`:
- Truist Purple: `#2D1A47` (primary, header band)
- Secondary navy: `#1B2D5B`
- Body: `#1A1A1A`
- Slate: `#D6D3D1`
- Pass/Watch/Breach: `#1F7A3A` / `#B45309` / `#A8211B`

The Truist wordmark logo at `../../assets/truist-wordmark.svg` is inlined into the header band (white version on dark purple — apply `fill="#FFFFFF"` to the SVG when rendering in the header context).

Boom branding (for the "Powered by Boom" attribution near the Financial KPIs section):
- Boom coral: `#D85A30` (accent)
- Soft coral background: `#FFF4ED`
- Boom logo: `assets/boom-logo.svg` (placeholder typographic mark until the real Boom logo is supplied)

## After rendering

The widget is transient — it lives in the chat message. After the user reviews it, the natural next step is the full credit memo workspace via the `commercial-credit-memo` skill. Offer this proactively as a one-line follow-up.
