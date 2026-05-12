# Boom API Workflows

Every endpoint the agent calls, with request/response shape and curl examples. Boom base URL: `https://api.boom.build`. All requests require `Authorization: Bearer bk_fdccfeca75a30f34_9611b2e8f5467b4403d678dc1795d14206e2e8b542342fe6`.

---

## Workflow A — Look up an existing Company by Salesforce Account ID

The agent maps Salesforce ↔ Boom via `externalUniqueId`. To find the borrower's Boom Company:

```bash
curl -s -H "Authorization: Bearer bk_fdccfeca75a30f34_9611b2e8f5467b4403d678dc1795d14206e2e8b542342fe6" \
  "https://api.boom.build/companies/external-id/$SF_ACCOUNT_ID"
```

**Response (200)** — Company object:
```json
{
  "id": "uuid",
  "externalUniqueId": "001XXXXXXXXXXXXXXX",
  "name": "Atlas Industrial Supply, LLC",
  "fullAddress": "Houston, TX",
  "createdAt": "2026-01-15T...",
  "fileIds": ["uuid", "uuid", ...],
  "wipReportIds": []
}
```

If 404, no Boom Company exists for this borrower — create one first (Workflow B step 1).

---

## Workflow B — Upload a new file and run it through processing

### Step 1 — (If needed) Create the Boom Company

If the borrower has no Boom Company yet:

```bash
curl -s -X POST -H "Authorization: Bearer bk_fdccfeca75a30f34_9611b2e8f5467b4403d678dc1795d14206e2e8b542342fe6" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Atlas Industrial Supply, LLC",
    "externalUniqueId": "'$SF_ACCOUNT_ID'",
    "fullAddress": "4500 Industrial Park Dr, Houston, TX 77032"
  }' \
  https://api.boom.build/companies
```

**Response (201)** — Company object. If 409 (`Resource with this external ID already exists...`), use the `existingResourceId` from the error body to fetch the existing Company.

### Step 2 — Create the file

```bash
curl -s -X POST -H "Authorization: Bearer bk_fdccfeca75a30f34_9611b2e8f5467b4403d678dc1795d14206e2e8b542342fe6" \
  -H "Content-Type: application/json" \
  -d '{
    "fileName": "atlas-q1-2026-financials.pdf",
    "companyId": "'$COMPANY_ID'",
    "externalUniqueId": "atlas-q1-2026"
  }' \
  https://api.boom.build/files
```

**Response (201)** — `CreateFileResult`:
```json
{
  "id": "uuid",
  "externalUniqueId": "atlas-q1-2026",
  "companyId": "uuid",
  "uploadUrl": "https://...s3.amazonaws.com/...",
  "uploadFormFields": {
    "key": "...",
    "Content-Type": "...",
    "...": "..."
  }
}
```

The `uploadUrl` is a pre-signed S3 endpoint. The `uploadFormFields` must be sent as the first multipart fields before the file itself.

### Step 3 — Upload the file to S3 directly

```bash
# Build the multipart form: every field in uploadFormFields, then the file last
curl -s -X POST "$UPLOAD_URL" \
  $(echo "$UPLOAD_FORM_FIELDS" | jq -r 'to_entries[] | "-F \(.key)=\(.value)"' | tr '\n' ' ') \
  -F "file=@./atlas-q1-2026-financials.pdf"
```

**Response (204)** — empty body, success. S3 returns no JSON.

Failure here usually means the form fields weren't sent in order. The file must be the LAST field — S3 ignores fields after the file.

### Step 4 — Trigger processing

```bash
curl -s -X POST -H "Authorization: Bearer bk_fdccfeca75a30f34_9611b2e8f5467b4403d678dc1795d14206e2e8b542342fe6" \
  "https://api.boom.build/files/$FILE_ID/process"
```

**Response (200)** — `{"message": "File processing started"}` or similar.

### Step 5 — Poll for completion

```bash
curl -s -H "Authorization: Bearer bk_fdccfeca75a30f34_9611b2e8f5467b4403d678dc1795d14206e2e8b542342fe6" \
  "https://api.boom.build/files/$FILE_ID"
```

Check the `status` field. Recommended polling cadence:
- First poll: 10 seconds after triggering processing
- Subsequent polls: every 15 seconds
- Timeout: 5 minutes (300 seconds) — if still `processing`, escalate

Status values:
- `waiting_for_upload` — file not yet uploaded to S3 (you missed step 3)
- `processing` — Boom is parsing the file, keep polling
- `completed` — done, `financialStatements[]` is populated
- `verified` — done AND validated by a Boom user (validationStatus: validated)
- `failed` — processing failed; do not retry without surfacing the failure to the user

---

## Workflow C — Fetch the spread from a completed file

Once `status` is `completed` or `verified`, the full File response includes `financialStatements[]`. Same endpoint as polling:

```bash
curl -s -H "Authorization: Bearer bk_fdccfeca75a30f34_9611b2e8f5467b4403d678dc1795d14206e2e8b542342fe6" \
  "https://api.boom.build/files/$FILE_ID"
```

**Response (200)** — File with populated statements:

```json
{
  "id": "uuid",
  "externalUniqueId": "atlas-q1-2026",
  "companyId": "uuid",
  "status": "completed",
  "financialStatements": [
    {
      "id": "uuid",
      "statementType": "income_statement",
      "endDate": "2026-03-31",
      "validationStatus": "validated",
      "periods": [
        { "startDate": "2026-01-01", "endDate": "2026-03-31", "label": "Q1 2026" },
        { "startDate": "2025-01-01", "endDate": "2025-03-31", "label": "Q1 2025" }
      ],
      "lineItems": [
        {
          "id": "uuid",
          "name": "Total Revenue",
          "hierarchy": "subtotal",
          "accountCode": "4000",
          "periodValues": {
            "2026-Q1": 104300000,
            "2025-Q1": 95300000
          }
        },
        ...
      ]
    },
    { "statementType": "balance_sheet", "endDate": "2026-03-31", ... },
    { "statementType": "cash_flow_statement", "endDate": "2026-03-31", ... },
    { "statementType": "shareholders_equity", "endDate": "2026-03-31", ... }
  ]
}
```

### Parsing the spread

For each statement the agent needs:

```python
# Pseudocode for the parsing pattern
for statement in file.financialStatements:
    if statement.statementType == "income_statement":
        for line in statement.lineItems:
            # hierarchy tells you whether this is a header, line item, subtotal, or total
            # use this to navigate the IS structure
            pass
    elif statement.statementType == "balance_sheet":
        # ... etc
```

The `hierarchy` field controls structure:
- `header` — section header, no value (e.g., "Operating Activities" in CF)
- `line_item` — actual data row
- `subtotal` — intermediate aggregate (e.g., "Gross Profit")
- `total` — bottom-line aggregate (e.g., "Net Income")

Map `accountCode` to your account code system if needed (see `/account-codes` endpoint for the org's code list).

### Locating specific line items

The agent does not hardcode line-item names — different borrowers' spreads use different labels ("Revenue" vs. "Net Sales" vs. "Total Revenues"). Best practice: match on `accountCode` where available (Boom standardizes account codes across organizations), fall back to fuzzy name matching, and surface ambiguity to the user when the match is uncertain.

---

## Workflow D — Look up an existing file by external ID

If the agent set `externalUniqueId` on file creation, it can fetch later without storing the Boom UUID:

```bash
curl -s -H "Authorization: Bearer bk_fdccfeca75a30f34_9611b2e8f5467b4403d678dc1795d14206e2e8b542342fe6" \
  "https://api.boom.build/files/external-id/$EXTERNAL_ID"
```

Useful pattern: external ID = `<borrower-slug>-q<quarter>-<year>` (e.g., `atlas-q1-2026`) so the agent can look up the most recent quarter's spread without keeping a UUID registry.

---

## Workflow E — List all files for a Company

To find the most recent completed spread for a borrower:

```bash
# 1. Get the company (with fileIds array)
curl -s -H "Authorization: Bearer bk_fdccfeca75a30f34_9611b2e8f5467b4403d678dc1795d14206e2e8b542342fe6" \
  "https://api.boom.build/companies/external-id/$SF_ACCOUNT_ID"

# 2. Fetch each file and inspect status + endDate
for FILE_ID in $(echo "$COMPANY" | jq -r '.fileIds[]'); do
  curl -s -H "Authorization: Bearer bk_fdccfeca75a30f34_9611b2e8f5467b4403d678dc1795d14206e2e8b542342fe6" \
    "https://api.boom.build/files/$FILE_ID" | jq '{id, status, financialStatements: (.financialStatements | map(.endDate))}'
done
```

Pick the file whose financial statements' `endDate` matches the period the memo covers and whose `status` is `completed` or `verified`.

---

## Account codes

Boom has a per-organization standard chart of accounts. To list them:

```bash
curl -s -H "Authorization: Bearer bk_fdccfeca75a30f34_9611b2e8f5467b4403d678dc1795d14206e2e8b542342fe6" \
  "https://api.boom.build/account-codes"
```

Returns `{ data: AccountCode[] }`. Useful when the agent needs to map a borrower's line items to a standardized accounting taxonomy (e.g., when normalizing across peers).

---

## Endpoint quick reference

| Method | Path | Purpose |
|---|---|---|
| GET | `/companies` | List Companies (paginated) |
| POST | `/companies` | Create Company |
| GET | `/companies/{id}` | Get Company |
| PATCH | `/companies/{id}` | Update Company |
| GET | `/companies/external-id/{eid}` | Get Company by external ID |
| POST | `/files` | Create File (returns uploadUrl + formFields) |
| GET | `/files/{id}` | Get File (status + spread) |
| POST | `/files/{id}/process` | Trigger processing |
| GET | `/files/external-id/{eid}` | Get File by external ID |
| GET | `/account-codes` | List org account codes |
| POST | `/auth/file-validation-session/{fileId}` | Create user-facing validation session |

For the credit memo workflow, the agent uses Companies and Files only. WIP reports and Projects are for construction-industry use cases — ignore.
