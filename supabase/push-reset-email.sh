#!/usr/bin/env bash
# Sets the hosted project's "Reset Password" email to supabase/templates/recovery.html,
# which includes the 6-digit code ({{ .Token }}) the app's Reset password page asks for.
#
# Changes only the reset email's subject and body: unlike `supabase config push`, it
# leaves every other auth setting on the live project alone. Saves a backup first.
#
#   bash supabase/push-reset-email.sh            # uses your `supabase login`
#   SUPABASE_ACCESS_TOKEN=sbp_... bash supabase/push-reset-email.sh
set -euo pipefail

REF="${SUPABASE_PROJECT_REF:-gsfoxyeojycoruzotlfd}"   # whatsinstore-dev
SUBJECT="Your whatsinstore password reset code"
DIR="$(cd "$(dirname "$0")" && pwd)"
TEMPLATE="$DIR/templates/recovery.html"
API="https://api.supabase.com/v1/projects/$REF/config/auth"

TOKEN="${SUPABASE_ACCESS_TOKEN:-}"
if [ -z "$TOKEN" ]; then
  TOKEN="$(security find-generic-password -s 'Supabase CLI' -w 2>/dev/null || true)"
  case "$TOKEN" in
    go-keyring-base64:*) TOKEN="$(printf %s "${TOKEN#go-keyring-base64:}" | base64 -d)" ;;
  esac
fi
if [ -z "$TOKEN" ]; then
  echo "No Supabase token found. Run 'supabase login', or set SUPABASE_ACCESS_TOKEN" >&2
  echo "(create one at https://supabase.com/dashboard/account/tokens)." >&2
  exit 1
fi

backup="$DIR/.reset-email-backup-$(date +%Y%m%d-%H%M%S).json"
curl -fsS -H "Authorization: Bearer $TOKEN" "$API" | python3 -c '
import json, sys
d = json.load(sys.stdin)
json.dump({k: d.get(k) for k in ("mailer_subjects_recovery", "mailer_templates_recovery_content")}, sys.stdout, indent=2)
' > "$backup"
echo "Backed up the current reset email to $backup"

payload="$(python3 -c '
import json, sys
print(json.dumps({
    "mailer_subjects_recovery": sys.argv[1],
    "mailer_templates_recovery_content": open(sys.argv[2]).read(),
}))
' "$SUBJECT" "$TEMPLATE")"

curl -fsS -X PATCH -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -d "$payload" "$API" > /dev/null

curl -fsS -H "Authorization: Bearer $TOKEN" "$API" | python3 -c '
import json, sys
d = json.load(sys.stdin)
body = d.get("mailer_templates_recovery_content") or ""
print("Subject now:", d.get("mailer_subjects_recovery"))
print("Body has the code ({{ .Token }}):", "{{ .Token }}" in body)
print("Code length:", d.get("mailer_otp_length"), "digits; expires after", d.get("mailer_otp_exp"), "seconds")
'
