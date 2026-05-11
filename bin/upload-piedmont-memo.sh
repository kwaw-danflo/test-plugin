#!/usr/bin/env bash
#
# Upload the Piedmont credit memo PDF to the Product Package's DocMan.
# Uses direct Salesforce REST API via curl + the access token from SF CLI.
#
# Prerequisites:
#   sf org login web --alias bankinggpt --instance-url https://test.salesforce.com

set -euo pipefail

ORG_ALIAS="bankinggpt"
CORRUPT_DOC_ID="069bb00000Iq2bFAAR"
PRODUCT_PACKAGE_ID="a5Fbb000000HA1NEAW"
PDF_PATH="/Users/nolandsmitth/Desktop/Credit Memo/output/piedmont-credit-memo-compact.pdf"

echo "===Validating auth + reading session token==="
ORG_INFO=$(sf org display --target-org "$ORG_ALIAS" --json 2>/dev/null)
if [[ -z "$ORG_INFO" ]]; then
  echo "ERROR: Not authenticated to org '$ORG_ALIAS'."
  echo "Run: sf org login web --alias $ORG_ALIAS --instance-url https://test.salesforce.com"
  exit 1
fi

ACCESS_TOKEN=$(echo "$ORG_INFO" | python3 -c "import sys, json; print(json.load(sys.stdin)['result']['accessToken'])")
INSTANCE_URL=$(echo "$ORG_INFO" | python3 -c "import sys, json; print(json.load(sys.stdin)['result']['instanceUrl'])")
echo "Authenticated. Instance: $INSTANCE_URL"
echo "Token: ${ACCESS_TOKEN:0:24}... (redacted)"
echo ""

echo "===Validating PDF exists==="
if [[ ! -f "$PDF_PATH" ]]; then
  echo "ERROR: PDF not found at $PDF_PATH"
  exit 1
fi
PDF_SIZE=$(wc -c < "$PDF_PATH" | tr -d ' ')
echo "PDF found: $PDF_PATH ($PDF_SIZE bytes)"
echo ""

API_BASE="${INSTANCE_URL}/services/data/v60.0"

echo "===Step 1: Delete corrupt ContentDocument $CORRUPT_DOC_ID==="
DELETE_RESPONSE=$(curl -s -w "\nHTTP_STATUS:%{http_code}" \
  -X DELETE \
  -H "Authorization: Bearer $ACCESS_TOKEN" \
  "$API_BASE/sobjects/ContentDocument/$CORRUPT_DOC_ID")
DELETE_STATUS=$(echo "$DELETE_RESPONSE" | grep "HTTP_STATUS:" | cut -d: -f2)
DELETE_BODY=$(echo "$DELETE_RESPONSE" | sed '/HTTP_STATUS:/d')

if [[ "$DELETE_STATUS" == "204" ]]; then
  echo "Deleted (HTTP 204)."
elif [[ "$DELETE_STATUS" == "404" ]]; then
  echo "Already gone (HTTP 404). Continuing."
else
  echo "Delete status: $DELETE_STATUS"
  echo "Body: $DELETE_BODY"
  echo "Continuing anyway — the new upload should still succeed."
fi
echo ""

echo "===Step 2: Build ContentVersion JSON payload==="
TIMESTAMP=$(date +%Y-%m-%d)
TITLE="Piedmont Precision Components - Commercial Credit Memo - $TIMESTAMP"
FILENAME="piedmont-precision-credit-memo-$TIMESTAMP.pdf"

# Build the JSON via Python — handles base64 + escaping robustly
python3 <<PYEOF > /tmp/cv-payload.json
import base64, json
with open("$PDF_PATH", "rb") as f:
    b64 = base64.b64encode(f.read()).decode('ascii')
payload = {
    "Title": "$TITLE",
    "PathOnClient": "$FILENAME",
    "FirstPublishLocationId": "$PRODUCT_PACKAGE_ID",
    "VersionData": b64,
    "ReasonForChange": "Replacing truncated upload from Cowork"
}
print(json.dumps(payload))
PYEOF

PAYLOAD_SIZE=$(wc -c < /tmp/cv-payload.json | tr -d ' ')
echo "Payload built: $PAYLOAD_SIZE bytes"
echo ""

echo "===Step 3: POST ContentVersion==="
POST_RESPONSE=$(curl -s -w "\nHTTP_STATUS:%{http_code}" \
  -X POST \
  -H "Authorization: Bearer $ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  --data-binary @/tmp/cv-payload.json \
  "$API_BASE/sobjects/ContentVersion")

POST_STATUS=$(echo "$POST_RESPONSE" | grep "HTTP_STATUS:" | cut -d: -f2)
POST_BODY=$(echo "$POST_RESPONSE" | sed '/HTTP_STATUS:/d')

echo "HTTP $POST_STATUS"
echo "$POST_BODY"
echo ""

if [[ "$POST_STATUS" == "201" ]]; then
  NEW_CV_ID=$(echo "$POST_BODY" | python3 -c "import sys, json; print(json.load(sys.stdin).get('id',''))" 2>/dev/null || echo "")
  echo "===SUCCESS==="
  echo "New ContentVersion ID: $NEW_CV_ID"
  echo ""
  echo "Salesforce links:"
  echo "  ContentVersion: ${INSTANCE_URL}/lightning/r/ContentVersion/$NEW_CV_ID/view"
  echo "  Product Package: ${INSTANCE_URL}/lightning/r/LLC_BI__Product_Package__c/$PRODUCT_PACKAGE_ID/view"
  rm -f /tmp/cv-payload.json
else
  echo "===UPLOAD FAILED==="
  echo "Payload preserved at /tmp/cv-payload.json"
  exit 1
fi
