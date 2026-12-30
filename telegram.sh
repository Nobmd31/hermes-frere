#!/bin/bash
# ============================================================
#  Branchement Telegram — supervision par le grand frere
#  A lancer une fois l'installation terminee, avec le token en argument.
#  Usage : bash telegram.sh <token> [id_bilal] [id_groupe]
# ============================================================
set -uo pipefail
H="$HOME/.hermes"
TOKEN="${1:?donne le token en argument}"
BILAL="${2:-}"
GROUPE="${3:-}"

say() { printf "\n\033[1m== %s\033[0m\n" "$*"; }
die() { printf "\n\033[31mECHEC: %s\033[0m\n" "$*"; exit 1; }

[ -f "$H/.env" ] || die "Hermes n'est pas installe ici"
export HERMES_HOME="$H"
export PATH="$H/hermes-agent/.hermes/bin:$PATH"

say "1/4 — Verification du bot"
me=$(curl -s "https://api.telegram.org/bot$TOKEN/getMe")
echo "$me" | grep -q '"ok":true' || die "token refuse par Telegram"
NOM=$(echo "$me" | python3 -c "import sys,json;print(json.load(sys.stdin)['result']['username'])")
echo "  bot : @$NOM"

say "2/4 — Ecriture du token"
grep -q "^TELEGRAM_BOT_TOKEN=" "$H/.env" && sed -i '' '/^TELEGRAM_BOT_TOKEN=/d' "$H/.env"
printf 'TELEGRAM_BOT_TOKEN=%s\n' "$TOKEN" >> "$H/.env"
chmod 600 "$H/.env"

say "3/4 — Allowlist"
IDS="$BILAL"
[ -n "$GROUPE" ] && IDS="$IDS,$GROUPE"
IDS=$(printf '%s' "$IDS" | sed 's/^,//')
[ -n "$IDS" ] || die "aucun id fourni (les IDs se recuperent avec getUpdates)"
grep -q "^TELEGRAM_ALLOWED_USERS=" "$H/.env" && sed -i '' '/^TELEGRAM_ALLOWED_USERS=/d' "$H/.env"
printf 'TELEGRAM_ALLOWED_USERS=%s\nGATEWAY_ALLOWED_USERS=%s\n' "$IDS" "$IDS" >> "$H/.env"
echo "  autorises : $IDS"

say "4/4 — Demarrage du gateway au boot"
hermes gateway install >/dev/null 2>&1 || hermes gateway start >/dev/null 2>&1 || die "gateway non demarre"
sleep 4
hermes gateway status 2>&1 | head -8

cat <<'FIN'

------------------------------------------------------------
Telegram branche. Le bot repond dans le groupe autorise.
Les demandes d'approbation y arrivent : le grand frere peut
valider ou refuser a distance, sans toucher au Mac.
------------------------------------------------------------
FIN
