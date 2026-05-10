# Atlas Industrial Supply — Sandbox Seeding Spec

Complete record set to create in the BankingGPT Salesforce sandbox before running the demo. Organized by Salesforce object, following the inventory in `truist-credit-memo-agent/skills/commercial-credit-memo/references/ncino-data-inventory.md`.

The borrower is fictional. Financial profile (leverage, FCCR, EBITDA margin, growth, segment mix) is modeled on DXP Enterprises' Q1 2026 10-Q at ~1/5 scale, sized for a typical Truist Commercial middle-market deal.

---

## 1. Account record

**Object**: `Account`

| Field | Value |
|---|---|
| `Name` | Atlas Industrial Supply, LLC |
| `BillingStreet` | 4500 Industrial Park Drive |
| `BillingCity` | Houston |
| `BillingState` | TX |
| `BillingPostalCode` | 77032 |
| `BillingCountry` | USA |
| `Industry` | Wholesale Distribution |
| `NumberOfEmployees` | 650 |
| `AnnualRevenue` | 420,000,000 |
| `Phone` | (713) 555-0142 |
| `Website` | atlasindustrialsupply.com |
| `Description` | Specialty distributor of industrial machinery, pumping systems, rotating equipment, and MRO supplies serving energy, water/wastewater, food & beverage, and general industrial end markets across the Gulf Coast. |
| `OwnerId` | <demo Truist Commercial RM user> |
| `LLC_BI__NAICS_Code__c` | 423830 |
| `LLC_BI__Legal_Form__c` | Limited Liability Company |
| `LLC_BI__Date_Established__c` | 1908-04-15 |
| `LLC_BI__Tax_ID__c` | 76-XXXXXXX (placeholder) |
| `LLC_BI__Account_Status__c` | Active |
| `Credit_Officer__c` | <demo Truist credit officer user> |
| `Region__c` | Texas / Gulf Coast |
| `Industry_Vertical__c` | Industrial Distribution |

### Narrative fields (custom long-text on Account)

**`History_Description__c`** (~1,200 chars):
> Atlas Industrial Supply was founded in 1908 as a regional supplier of valves and fittings to the burgeoning Texas oil and gas industry. The company expanded into broader industrial distribution through the mid-20th century, building a network of service centers across Texas, Louisiana, and Oklahoma. The Henderson family acquired controlling interest in 1962 and operated the business as a family-held distributor for six decades. In 2023, Atlas accepted minority growth equity from Stonebridge Industrial Partners, a Houston-based middle-market private equity firm, with the Henderson family retaining majority ownership and operational control. Since the Stonebridge investment, Atlas has completed five tuck-in acquisitions, expanding into the Innovative Pumping Solutions segment (engineered pump packages for industrial process applications) and the Supply Chain Services segment (managed inventory programs at customer sites).

**`Ownership_Description__c`** (~400 chars):
> Closely held. The Henderson family retains 62% ownership across three branches of the founding family, with the third-generation CEO James Henderson holding the largest individual stake at 27%. Stonebridge Industrial Partners holds the remaining 38% from its 2023 growth equity investment, with two board seats and standard minority-protection provisions. No imminent change-of-control anticipated; Stonebridge investment has a 7-year hold target with no put rights triggered before 2028.

**`Segments_Description__c`** (~800 chars):
> Three reportable segments. (1) Service Centers — 47 regional MRO distribution locations, ~64% of revenue, traditional inventory-stocking distribution model serving local industrial customers. (2) Innovative Pumping Solutions — engineered pump packages and rotating equipment for oil/gas, water/wastewater, and chemical process applications, ~26% of revenue, higher-margin project-based business with longer cash conversion. (3) Supply Chain Services — vendor-managed inventory and integrated supply programs at customer sites, ~10% of revenue but fastest-growing segment, characterized by multi-year contracts and high customer stickiness.

**`End_Markets_Description__c`** (~500 chars):
> End-market mix (LTM): Energy (upstream + midstream oil/gas, refining): 28%. Water and wastewater: 18%. Chemicals and petrochemicals: 16%. Food & beverage processing: 12%. General industrial: 14%. Mining and aggregates: 7%. Government and infrastructure: 5%. Energy concentration warrants narrative attention given cyclicality; offset by long-term contracted relationships in midstream and refining (lower volatility than upstream).

**`Geographic_Footprint_Description__c`** (~300 chars):
> 47 service center locations across Texas (28), Louisiana (9), Oklahoma (6), Arkansas (2), and New Mexico (2). Distribution center hubs in Houston (HQ), New Orleans, and Tulsa. No international operations. Customer base concentrated in Texas Gulf Coast industrial corridor with diversification into broader South Central US.

**`Customer_Concentration_Description__c`** (~400 chars):
> Top customer: 4.8% of revenue (a major US petrochemical operator on a 5-year managed inventory contract). Top 10 customers: 22.7% of revenue. Top 50 customers: 51.4%. Customer base is broadly diversified across mid-size and small industrial buyers; concentration risk is moderate. Largest customer relationship is contracted through 2028 with annual renewal provisions.

**`Management_Description__c`** (~700 chars):
> Executive team — James Henderson (Chief Executive Officer, since 2018, 22-year tenure with Atlas, prior COO; third-generation Henderson family operator). Sarah Lin (Chief Financial Officer, since 2022, prior 8 years at Quanex Building Products; joined to lead post-Stonebridge growth strategy). Robert Marchetti (Chief Operating Officer, since 2024, hired from MSC Industrial; oversees Service Centers segment integration). Dr. Patricia Okonkwo (President, Innovative Pumping Solutions, since 2023, joined via acquisition; PhD in mechanical engineering, 20 years in rotating equipment). Strong second-tier bench; CFO and COO additions reflect Stonebridge's professionalization investment.

**`Industry_Context_Description__c`** (~600 chars):
> US industrial machinery and MRO distribution is a $180B+ market growing ~3-5% annually, tied to industrial production, capital spending, and replacement-cycle demand. The sector is moderately fragmented with the top five players (Fastenal, Grainger, MSC Industrial, Applied Industrial, HD Supply) accounting for ~25% of national market share; remainder is regional specialists like Atlas. Recent consolidation theme: scaled platforms acquire regional specialists for vertical density. Energy-exposed distributors saw volatility in 2020-2022 but have recovered with sustained energy capex and the maturation of the Permian Basin.

**`Competitive_Landscape_Description__c`** (~500 chars):
> Atlas competes regionally with national platform distributors (MSC Industrial, Applied Industrial) on standardized MRO products, where it differentiates on local technical service, customer relationships, and faster regional delivery. In the Innovative Pumping Solutions segment, primary competitors are DXP Enterprises and engineered pump specialists; Atlas competes on application engineering depth and Gulf Coast customer relationships. Supply Chain Services segment competes with national 3PL/MRO programs on customization and customer intimacy at the regional level.

---

## 2. Business_Segment__c records (child of Account)

Custom child object. Three records linked to the Atlas Account:

| Name | Pct_Revenue__c | End_Market__c | Description__c |
|---|---|---|---|
| Service Centers | 64% | Diversified industrial | 47 regional MRO distribution locations across the Gulf Coast and South Central US. Traditional inventory-stocking model. |
| Innovative Pumping Solutions | 26% | Energy / Process | Engineered pump packages and rotating equipment for oil/gas, water/wastewater, chemical process applications. Project-based, higher-margin. |
| Supply Chain Services | 10% | Diversified industrial | Vendor-managed inventory and integrated supply programs at customer sites. Multi-year contracts, fastest-growing segment. |

---

## 3. LLC_BI__Loan__c records

Two loan records linked to the Atlas Account via `LLC_BI__Account__c`.

### Loan 1 — Senior Secured Revolving Credit Facility

| Field | Value |
|---|---|
| `Name` | Atlas Industrial — Senior Secured RCF |
| `LLC_BI__Account__c` | (Atlas Account ID) |
| `LLC_BI__Loan_Type__c` | Revolving Line of Credit |
| `LLC_BI__Product_Type__c` | Senior Secured RCF |
| `LLC_BI__Original_Loan_Amount__c` | 40,000,000 |
| `LLC_BI__Net_Balance__c` | 12,500,000 |
| `LLC_BI__Available_Amount__c` | 27,500,000 |
| `LLC_BI__Origination_Date__c` | 2025-09-30 |
| `LLC_BI__Maturity_Date__c` | 2030-09-30 |
| `LLC_BI__Interest_Rate__c` | 7.225 (current all-in) |
| `LLC_BI__Rate_Index__c` | SOFR |
| `LLC_BI__Rate_Spread__c` | 225 |
| `LLC_BI__Amortization_Type__c` | Interest-Only |
| `LLC_BI__Use_of_Proceeds__c` | Working capital, letters of credit, general corporate purposes. |
| `LLC_BI__Collateral_Type__c` | All Assets — First Lien |
| `LLC_BI__Collateral_Description__c` | First-priority lien on substantially all assets of borrower and guarantors, pari passu with TLA. |
| `LLC_BI__Lien_Position__c` | 1st (pari passu with TLA) |
| `LLC_BI__Risk_Rating__c` | 4 |
| `LLC_BI__Loan_Status__c` | Active |
| `LLC_BI__Loan_Officer__c` | <demo Truist Commercial RM user> |
| `LLC_BI__Approval_Date__c` | 2025-09-15 |
| `LLC_BI__Annual_Review_Date__c` | 2025-04-30 |
| `LLC_BI__Next_Review_Date__c` | 2026-04-30 |
| `Pricing_Grid_Description__c` | Grid: 200 bps if total leverage ≤ 2.0x; 225 bps if 2.0-3.0x (current); 250 bps if 3.0-3.5x; 275 bps if 3.5x+. |

### Loan 2 — Senior Secured Term Loan A

| Field | Value |
|---|---|
| `Name` | Atlas Industrial — Senior Secured TLA |
| `LLC_BI__Account__c` | (Atlas Account ID) |
| `LLC_BI__Loan_Type__c` | Term Loan |
| `LLC_BI__Product_Type__c` | Senior Secured TLA |
| `LLC_BI__Original_Loan_Amount__c` | 80,000,000 |
| `LLC_BI__Net_Balance__c` | 76,000,000 |
| `LLC_BI__Origination_Date__c` | 2025-09-30 |
| `LLC_BI__Maturity_Date__c` | 2030-09-30 |
| `LLC_BI__Interest_Rate__c` | 7.725 |
| `LLC_BI__Rate_Index__c` | SOFR |
| `LLC_BI__Rate_Spread__c` | 275 |
| `LLC_BI__Amortization_Type__c` | Amortizing |
| `LLC_BI__Amortization_Years__c` | 5 (5% per annum, quarterly, bullet at maturity) |
| `LLC_BI__Use_of_Proceeds__c` | Refinancing of prior facility plus 2024 acquisition financing (Watson Pump Solutions, August 2024). |
| `LLC_BI__Collateral_Type__c` | All Assets — First Lien |
| `LLC_BI__Collateral_Description__c` | First-priority lien on substantially all assets of borrower and guarantors, pari passu with RCF. |
| `LLC_BI__Lien_Position__c` | 1st (pari passu with RCF) |
| `LLC_BI__Risk_Rating__c` | 4 |
| `LLC_BI__Loan_Status__c` | Active |
| `LLC_BI__Loan_Officer__c` | <demo Truist Commercial RM user> |

---

## 4. LLC_BI__Loan_Covenant__c records

Six covenant records, each linked via `LLC_BI__Loan__c` to *both* loans (or to one master credit agreement). Per nCino convention, you may need to create six records for each loan (12 total) or use a single credit-agreement-level covenant model — confirm with the sandbox structure.

| Name | Type | Frequency | Trigger | Operator | Direction | Active | Description |
|---|---|---|---|---|---|---|---|
| Maximum Total Leverage Ratio | Financial | Quarterly | 3.50 | ≤ | Maximum | Yes | Total Funded Debt / LTM Covenant EBITDA, tested quarterly on the last day of each fiscal quarter. Funded Debt includes all bank debt, capital leases, and subordinated seller notes. Covenant EBITDA per Annex II add-back menu. |
| Maximum Senior Secured Leverage Ratio | Financial | Quarterly | 3.00 | ≤ | Maximum | Yes | Senior Secured Debt / LTM Covenant EBITDA. Senior Secured Debt excludes subordinated seller notes. |
| Minimum Fixed Charge Coverage Ratio | Financial | Quarterly | 1.20 | ≥ | Minimum | Yes | (LTM EBITDA − Maintenance CapEx − Cash Taxes − Distributions) / (LTM Interest + LTM Scheduled Principal + LTM Rent). Tested quarterly. |
| Minimum Liquidity | Financial | Quarterly | 15,000,000 | ≥ | Minimum | Yes | Cash and Equivalents plus Undrawn Revolver Availability, measured on the last day of each fiscal quarter. |
| Annual CapEx Cap | Financial | Annually | 8,000,000 | ≤ | Maximum | Yes | Total Capital Expenditures during the fiscal year. Permits unused amounts to carry forward up to 50% to the next year. |
| Permitted Acquisitions — Leverage Trigger | Affirmative | Event-Driven | 3.00 | ≤ | Maximum | Conditional | Borrower may complete permitted acquisitions provided pro forma Total Leverage does not exceed 3.00x on a trailing-twelve-month basis including the acquired entity. |

---

## 5. LLC_BI__Collateral__c records

Two collateral records linked to each loan (or shared across the credit agreement):

| Type | Description | Appraised Value | Date | Lien Position | Advance Rate |
|---|---|---|---|---|---|
| All Assets | Blanket first-priority lien on substantially all assets — A/R, inventory, equipment, IP, equity interests in subsidiaries | (n/a — blanket) | 2025-09-30 (origination) | 1st | n/a |
| A/R + Inventory (informational) | A/R: $52M outstanding, 60-day aging weighted; Inventory: $78M FIFO valuation | $130,000,000 | 2026-03-31 | (component of blanket) | 85% A/R, 65% inventory (if ABL conversion considered) |

---

## 6. LLC_BI__Guarantor__c records

| Guarantor Type | Name | Guaranty Type | Amount |
|---|---|---|---|
| Corporate | Atlas Industrial Holdings, LLC (parent) | Unlimited Continuing | n/a |
| Corporate | Watson Pump Solutions, Inc. (acquired subsidiary) | Unlimited Continuing | n/a |
| Corporate | Atlas Service Centers, LLC (operating subsidiary) | Unlimited Continuing | n/a |

No personal guarantees (typical for $2B+ revenue institutional-PE-backed borrower).

---

## 7. LLC_BI__Risk_Rating__c records (rating history)

Three records linked to each loan (or to the credit relationship):

| Date | Rating | Rationale | Trigger |
|---|---|---|---|
| 2025-09-15 | 4 | Origination rating: leverage 2.4x at close, moderate sector concentration in energy, strong management team, growth equity sponsor adds professionalization. | New Money Origination |
| 2025-04-30 | 4 | Annual review affirms 4. Leverage stable at 2.5x. Sector cyclicality remains the binding constraint on improvement to a 3. | Annual Review |
| 2024-04-30 | 4 | (Prior facility) Pre-refinancing rating, with note that pending sponsor transaction (Stonebridge growth equity) was disclosed and considered. | Annual Review |

---

## 8. Contact records

| Name | Title | Email | Phone | Account |
|---|---|---|---|---|
| James Henderson | CEO | jhenderson@atlasindustrialsupply.com | (713) 555-0143 | Atlas Industrial Supply |
| Sarah Lin | CFO | slin@atlasindustrialsupply.com | (713) 555-0144 | Atlas Industrial Supply |
| Robert Marchetti | COO | rmarchetti@atlasindustrialsupply.com | (713) 555-0145 | Atlas Industrial Supply |
| Patricia Okonkwo | President, IPS | pokonkwo@atlasindustrialsupply.com | (713) 555-0146 | Atlas Industrial Supply |

Sarah Lin (CFO) is the email sender for the Q1 2026 financials that "arrive" via Gmail in the demo.

---

## 9. User records (bank-side)

Identify two existing sandbox users to assign as:
- **Relationship Manager** — assigned to `Account.OwnerId` and `LLC_BI__Loan__c.LLC_BI__Loan_Officer__c` for both loans
- **Credit Officer** — assigned to `Account.Credit_Officer__c`

Confirm these users exist in BankingGPT sandbox and have appropriate read access for the demo session.

---

## 10. LLC_BI__Document__c records (prior memos and credit agreement)

Pre-stage at least two documents in DocMan linked to the Atlas Account / loans:

| Type | Title | Date | Notes |
|---|---|---|---|
| Credit Agreement | Atlas Industrial — Credit Agreement (Sep 2025) | 2025-09-30 | Reference document; contains full covenant definitions |
| Credit Memo | Atlas Industrial — Annual Review (Apr 2025) | 2025-04-30 | Prior memo for continuity reference |

The Q1 2026 memo the agent generates will land here as a new `LLC_BI__Document__c` with type "Credit Memo" and the resulting PDF as `ContentVersion` linked via `ContentDocumentLink`.

---

## 11. Source documents for the demo

Outside Salesforce, pre-stage:

- **Gmail email** from `slin@atlasindustrialsupply.com` to the user's demo Gmail, subject something like "Atlas Q1 2026 Financials — for Annual Review prep", with the Q1 2026 financial statements attached (PDF or Excel of IS, BS, CF — derived from DXP's actual Q1 2026 10-Q at 1/5 scale).

- **Boom Company** for Atlas, with `externalUniqueId` set to the Atlas Salesforce Account ID. The Q1 2026 attachment will be uploaded to this company.

---

## 12. Mapping back to DXP (for honesty/traceability)

Atlas's credit profile (leverage 2.64x, FCCR 2.5x, EBITDA margin 11.1%, revenue growth +9.5%, segment mix, end-market exposure, acquisition-driven growth narrative) is modeled on DXP Enterprises' Q1 2026 10-Q at approximately 1/5 scale. Absolute figures are scaled fictional values appropriate for a Truist Commercial middle-market deal.

The Q1 2026 financials uploaded to Boom in step 11 are derived from DXP's actual reported financial statements, scaled by 1/5, with line-item structure preserved so the agent gets a realistic IS/BS/CF to spread.

DXP sources:
- DXP Enterprises Q1 2026 10-Q (SEC EDGAR, CIK 0001020710)
- DXP Q1 2026 Earnings Call transcript (May 7, 2026)
- DXP Q1 2026 8-K earnings release

Loan structure, covenants, ownership, segment narrative, and risk rating are fictional, designed to be realistic for a $420M revenue middle-market industrial distributor with a $120M senior secured Truist-led credit facility.

---

## Seeding checklist

In order:

- [ ] Create custom fields on Account (12 narrative + 3 admin fields per inventory)
- [ ] Create custom child object Business_Segment__c (if not using existing nCino segment object)
- [ ] Create custom Loan fields if needed (Pricing_Grid_Description__c, Borrowing_Base_Description__c, Conditions_Precedent__c)
- [ ] Create the Atlas Industrial Supply `Account` record per Section 1
- [ ] Populate the 9 narrative long-text fields per Section 1
- [ ] Create 3 `Business_Segment__c` records per Section 2
- [ ] Create 2 `LLC_BI__Loan__c` records per Section 3
- [ ] Create 6 `LLC_BI__Loan_Covenant__c` records per Section 4 (or 12 if per-loan)
- [ ] Create `LLC_BI__Collateral__c` records per Section 5
- [ ] Create `LLC_BI__Guarantor__c` records per Section 6
- [ ] Create `LLC_BI__Risk_Rating__c` history records per Section 7
- [ ] Create `Contact` records per Section 8
- [ ] Confirm `User` records per Section 9 and assign to Account / Loans
- [ ] Pre-stage prior `LLC_BI__Document__c` records per Section 10
- [ ] Pre-stage Gmail email per Section 11
- [ ] Pre-stage Boom Company + Q1 2026 file per Section 11
- [ ] Verify field-level security and sharing rules allow the agent's MCP user to read all records
