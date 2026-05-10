# Boom API Error Handling

How to handle every error condition the Boom API returns, plus async-processing failure modes that aren't HTTP errors.

---

## HTTP error codes

### 400 — Bad Request

Validation error or malformed request body. Boom returns a JSON body describing the issue.

**Action**: read the error message, fix the request, retry. Don't retry the same request — it'll fail the same way.

Common causes:
- Missing required field (`fileName`, `companyId`)
- Invalid `externalUniqueId` format
- Invalid `Content-Type` header

### 401 — Unauthorized

Bearer token is missing or invalid.

**Action**: do not retry. Ask the user to verify `BOOM_API_KEY` environment variable is set and the token is current. Don't surface the token value in any output.

### 403 — Forbidden

Token is valid but doesn't have permission for the requested resource. Common on `/auth/file-validation-session/{fileId}` if the file belongs to a different org.

**Action**: stop and surface to the user — typically means the API key is scoped to a different org.

### 404 — Not Found

Resource doesn't exist (Company, File, or external ID lookup failed).

**Action**: depends on context. For `companies/external-id/{eid}` returning 404, create the Company. For `files/{id}` returning 404 after creation, the file ID is wrong — surface the bug. For external-ID lookups on files, the file was never created — proceed with creation.

### 409 — Conflict

`Resource with this external ID already exists but does not match the request.` The error body includes `existingResourceId`.

**Action**: do not retry the creation. Fetch the existing resource via its ID and use that. Most commonly happens when the agent retries a Company or File creation after a network blip — the prior request actually succeeded.

```json
{
  "error": "Resource with this external ID already exists but does not match the request",
  "existingResourceId": "uuid"
}
```

### 5xx — Server Error

Boom's server had a problem.

**Action**: retry with exponential backoff. Wait 5 seconds, then 15, then 45. After 3 failures, escalate to the user.

---

## Async processing failure modes

These aren't HTTP errors — they show up in the `status` field of a File response.

### `status: failed`

Boom received the file and triggered processing, but couldn't extract a usable spread. Common causes:
- File is corrupt or unreadable
- File is image-only (scanned PDF without OCR text layer)
- File format isn't supported
- File doesn't contain financial statements (user uploaded the wrong document)

**Action**: do not auto-retry. Surface the failure to the user with the file's `id` and ask whether to (a) re-upload the same file (won't help unless the source was retransmitted), (b) upload a different format, (c) skip Boom and use a manual spread.

### `status: processing` for too long

Boom processing typically completes in 30 seconds to 2 minutes. If still `processing` after 5 minutes, something is stuck.

**Polling cadence**:
- First check: 10 seconds after `POST /files/{id}/process`
- Subsequent: every 15 seconds
- Hard timeout: 5 minutes (300 seconds)

**Action at timeout**: surface to the user. Don't keep polling indefinitely. The agent can offer to keep checking, but the demo flow should not stall the conversation.

### `status: waiting_for_upload`

You called `POST /files/{id}/process` but the file isn't in S3 yet. The S3 upload step (Workflow B Step 3) failed silently or wasn't executed.

**Action**: re-run the S3 upload with the original `uploadUrl` and `uploadFormFields` from the file's creation response. If you've lost those, you need to create a new File and start over — the uploadUrl is one-shot.

### `validationStatus: not_validated`

The file completed processing but wasn't reviewed by a Boom user. For demo, this is fine. For production credit committee, validated spreads may be required.

**Action**: not an error per se; flag it in Exhibit D (Source Inventory) so the reader knows the spread is machine-only, not human-reviewed.

---

## S3 direct upload failures

The S3 upload step (`POST $uploadUrl`) can fail for reasons specific to S3:

- **Missing form fields**: the response from `POST /files` includes specific form fields that must be sent in order. Sending the file before the form fields causes S3 to reject.
- **Wrong Content-Type**: the form fields include a specific Content-Type expected by S3. Sending a different one causes a SignatureDoesNotMatch error.
- **Pre-signed URL expired**: the uploadUrl is valid for a limited window (typically 15 minutes). If too much time passes between `POST /files` and the S3 upload, the URL expires.

**Action**: if the S3 upload fails, create a new File entirely. The uploadUrl is single-use — don't try to retry against the same URL.

---

## Rate limiting

Not documented in the OpenAPI spec. Handle empirically:

- If you see 429 responses, back off with exponential delay (5s, 15s, 45s).
- If polling, never exceed 1 request per 10 seconds per file.
- For bulk operations (listing many Companies), use the `limit` parameter (1-100) and don't fan out more than 5 parallel requests.

---

## Network errors

For connection-level errors (DNS, timeout, connection refused):
- Retry once after 5 seconds
- If still failing, retry after 30 seconds
- After 2 retries, surface to the user — Boom may be down or the agent's network is impaired

Don't retry indefinitely. Don't burn through requests when something is structurally broken.

---

## When to escalate to the user vs. retry silently

**Retry silently**: 5xx server errors (with backoff), 429 rate limits (with backoff), transient network errors.

**Escalate immediately**: 401, 403, 404 (when context says the resource should exist), file `status: failed`, processing timeout, validation errors that can't be fixed by code, S3 upload failures after one retry.

The general principle: retry when the error is likely environmental (network blip, brief server outage). Escalate when the error means the user has to make a decision (wrong file, missing credentials, wrong borrower record).

---

## Debugging tips

- Save the response body of any 4xx or 5xx — Boom's error messages are useful and include context.
- The `externalUniqueId` you set should match the Salesforce Account ID. If you can't find a Company you expected to exist, double-check the external ID format.
- File processing logs are not exposed through the API — if you need to debug a `failed` status, you'll need the user to check Boom's UI directly.
- The file's `uploadUrl` is single-use. If you need to re-upload, create a new File.
