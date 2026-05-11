#!/usr/bin/env bash
# End-to-end test of the ncino-docman skill workflow.
# Follows the SKILL.md steps verbatim — verifies that the documented flow produces
# a working "Credit Memo" placeholder on the Piedmont Product Package.

set -euo pipefail

PDF_PATH="/Users/nolandsmitth/Desktop/Credit Memo/output/piedmont-credit-memo-compact.pdf"
PRODUCT_PACKAGE_ID="a5Fbb000000HA1NEAW"
ORG_ALIAS="bankinggpt"

# Step 0 — Resolve instance URL (per skill's "Never hardcode My Domain" rule)
echo "===Step 0: Resolve instanceUrl from connector==="
ACCESS_TOKEN=$(sf org display --target-org "$ORG_ALIAS" --json 2>/dev/null | grep -o '"accessToken": "[^"]*"' | head -1 | sed 's/"accessToken": "//;s/"$//')
INSTANCE_URL=$(sf org display --target-org "$ORG_ALIAS" --json 2>/dev/null | grep -o '"instanceUrl": "[^"]*"' | head -1 | sed 's/"instanceUrl": "//;s/"$//')
echo "instanceUrl: $INSTANCE_URL"
API="$INSTANCE_URL/services/data/v60.0"
NDOC="$INSTANCE_URL/services/apexrest/NDOC/api/v1/document-management"
echo ""

# Step 1 — Upload the PDF as a ContentVersion (NO FirstPublishLocationId per skill)
echo "===Step 1: Upload ContentVersion (no FirstPublishLocationId, per skill)==="
python3 <<PYEOF > /tmp/cv-payload.json
import base64, json
with open("$PDF_PATH", "rb") as f:
    b64 = base64.b64encode(f.read()).decode('ascii')
print(json.dumps({
    "Title": "Piedmont Precision Components - Commercial Credit Memo - $(date +%Y-%m-%d)",
    "PathOnClient": "piedmont-precision-credit-memo-$(date +%Y-%m-%d).pdf",
    "VersionData": b64
}))
PYEOF

CV_RESPONSE=$(curl -s -X POST -H "Authorization: Bearer $ACCESS_TOKEN" -H "Content-Type: application/json" \
  --data-binary @/tmp/cv-payload.json \
  "$API/sobjects/ContentVersion")
echo "$CV_RESPONSE"
CV_ID=$(echo "$CV_RESPONSE" | python3 -c "import sys, json; print(json.loads(sys.stdin.read(), strict=False)['id'])")
echo "ContentVersion ID: $CV_ID"
echo ""

# Step 2 — Search for existing "Credit Memo" placeholder on Product Package
echo "===Step 2: Search for existing 'Credit Memo' placeholder==="
SEARCH_RESPONSE=$(curl -s -X POST -H "Authorization: Bearer $ACCESS_TOKEN" -H "Content-Type: application/json" \
  -d "{\"contextIds\":[\"$PRODUCT_PACKAGE_ID\"],\"loadWithDocuments\":false,\"loadWithDocumentVersions\":false,\"paginationPageNumber\":0,\"resultsPerPage\":0}" \
  "$NDOC/placeholders/search")

EXISTING_PLACEHOLDER=$(echo "$SEARCH_RESPONSE" | python3 -c "
import sys, json
d = json.loads(sys.stdin.read(), strict=False)
credit = [p for p in d if p.get('attributes',{}).get('Name','').lower() == 'credit memo']
print(credit[0]['identity'] if credit else '')
" 2>/dev/null || echo "")

if [[ -n "$EXISTING_PLACEHOLDER" ]]; then
  echo "Found existing placeholder: $EXISTING_PLACEHOLDER — will use update path (3a)"
  USE_UPDATE=1
else
  echo "No existing placeholder — will use create path (3b)"
  USE_UPDATE=0
fi
echo ""

# Step 3 — Create or update the placeholder
if [[ "$USE_UPDATE" == "1" ]]; then
  echo "===Step 3a: Update existing placeholder with new version==="
  cat > /tmp/update-payload.json <<EOF
{
  "addNewVersion": true,
  "placeholders": [
    {
      "identity": "$EXISTING_PLACEHOLDER",
      "document": {
        "versions": [
          { "attributes": { "internalContent": "$CV_ID" } }
        ]
      }
    }
  ]
}
EOF
  RESP=$(curl -s -w "\nHTTP:%{http_code}\n" -X POST -H "Authorization: Bearer $ACCESS_TOKEN" -H "Content-Type: application/json" \
    --data-binary @/tmp/update-payload.json \
    "$NDOC/placeholders/update")
  echo "$RESP"
else
  # Step 2b — Look up the right DocType ID
  echo "===Step 2b: Query DocTypes on Product Package context==="
  DOCTYPES=$(curl -s -G -H "Authorization: Bearer $ACCESS_TOKEN" \
    --data-urlencode "q=SELECT Id, Name FROM LLC_BI__DocType__c WHERE LLC_BI__DocManager__r.LLC_BI__Type__c = 'LLC_BI__Product_Package__c' ORDER BY Name" \
    "$API/query/")
  echo "$DOCTYPES" | python3 -c "
import sys, json
d = json.loads(sys.stdin.read(), strict=False)
for r in d['records']:
    print(f\"  {r['Id']}: {r['Name']}\")
"
  # Pick the first one whose name contains 'Approval' or 'Credit'
  DOCTYPE_ID=$(echo "$DOCTYPES" | python3 -c "
import sys, json
d = json.loads(sys.stdin.read(), strict=False)
for r in d['records']:
    if 'Approval' in r['Name'] or 'Credit' in r['Name']:
        print(r['Id'])
        break
")
  echo "Selected DocType: $DOCTYPE_ID"
  echo ""

  echo "===Step 3b: Create new placeholder + associate document==="
  cat > /tmp/create-payload.json <<EOF
{
  "addNewVersion": true,
  "placeholders": [
    {
      "attributes": {
        "Name": "Credit Memo",
        "category": "$DOCTYPE_ID",
        "contextIdentity": "$PRODUCT_PACKAGE_ID"
      },
      "document": {
        "versions": [
          { "attributes": { "internalContent": "$CV_ID" } }
        ]
      }
    }
  ]
}
EOF
  RESP=$(curl -s -w "\nHTTP:%{http_code}\n" -X POST -H "Authorization: Bearer $ACCESS_TOKEN" -H "Content-Type: application/json" \
    --data-binary @/tmp/create-payload.json \
    "$NDOC/placeholders/create")
  echo "$RESP"
fi
echo ""

# Verification — search for it
echo "===Verification: confirm placeholder exists==="
curl -s -X POST -H "Authorization: Bearer $ACCESS_TOKEN" -H "Content-Type: application/json" \
  -d "{\"contextIds\":[\"$PRODUCT_PACKAGE_ID\"],\"loadWithDocuments\":true,\"loadWithDocumentVersions\":false,\"paginationPageNumber\":0,\"resultsPerPage\":0}" \
  "$NDOC/placeholders/search" | python3 -c "
import sys, json
d = json.loads(sys.stdin.read(), strict=False)
credit = [p for p in d if p.get('attributes',{}).get('Name','').lower() == 'credit memo']
if credit:
    p = credit[0]
    a = p['attributes']
    print(f\"✓ Placeholder ID: {p['identity']}\")
    print(f\"  Name: {a.get('Name')}\")
    print(f\"  File: {a.get('fileName')}\")
    print(f\"  Size: {a.get('fileSize')} bytes\")
    print(f\"  Mime: {a.get('mimeType')}\")
    print(f\"  Status: {a.get('reviewStatus')}\")
    print(f\"  Context: {a.get('contextIdentity')}\")
    print(f\"  Category: {a.get('category')}\")
else:
    print('✗ NO Credit Memo placeholder found — test FAILED')
    sys.exit(1)
"
echo ""
echo "===Per citation policy: link the Product Package, inline IDs for everything else==="
echo "  Product Package: $INSTANCE_URL/lightning/r/LLC_BI__Product_Package__c/$PRODUCT_PACKAGE_ID/view"
echo "  ContentVersion: $CV_ID (inline, no URL)"
echo "  DocMan placeholder: (see above, inline, no URL)"

rm -f /tmp/cv-payload.json /tmp/create-payload.json /tmp/update-payload.json
