#!/usr/bin/env bash
# Usage: ./send_test.sh happy_path   (needs jq; n8n workflow must be active/listening)
CASE=${1:-happy_path}
URL=${N8N_WEBHOOK_URL:-http://localhost:5678/webhook-test/email-triage}
jq ".${CASE}" "$(dirname "$0")/test_cases.json" | curl -s -X POST "$URL" -H "Content-Type: application/json" -d @- 
echo
