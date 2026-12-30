#!/bin/bash
# ============================================================
#  Installation Hermes — version ligne unique
#  Aucun fichier a double-cliquer, rien a autoriser.
# ============================================================
set -uo pipefail
H="$HOME/.hermes"
U="https://raw.githubusercontent.com/Nobmd31/hermes-frere/main"

say() { printf "\n\033[1m== %s\033[0m\n" "$*"; }
die() { printf "\n\033[31m== CA A BLOQUE : %s\033[0m\n" "$*"; printf "\nFais une capture d'ecran et envoie-la.\n\n"; exit 1; }

clear
cat <<'FIN'
------------------------------------------------------------
 Installation de Hermes. C'est parti, ca se fait tout seul.
 Ne ferme pas cette fenetre. Ca prend quelques minutes.
------------------------------------------------------------
FIN

sleep 2

say "1/7 — Installation"
curl -fsSL https://hermes-agent.nousresearch.com/install.sh | bash || die "l'installation n'a pas pu se faire (internet ?)"
export PATH="$H/hermes-agent/.hermes/bin:$H/.hermes/hermes-agent/.hermes/bin:$PATH"
command -v hermes >/dev/null || die "hermes reste introuvable apres installation"

say "2/7 — Reglages"
mkdir -p "$H"
curl -fsSL "$U/config.yaml" -o "$H/config.yaml" || die "reglages non telecharges"
curl -fsSL "$U/.env" -o "$H/.env" || die "cle non telechargee"
chmod 600 "$H/.env"
export HERMES_HOME="$H"

say "3/7 — Regles et dossier de travail"
curl -fsSL "$U/AGENTS.md" -o "$HOME/AGENTS.md" || true
mkdir -p "$HOME/Hermes/_corbeille" "$H/skills/bases"
curl -fsSL "$U/BIENVENUE.md" -o "$HOME/Hermes/BIENVENUE.md" || true

say "4/7 — Verification du badge (la cle)"
set -a; . "$H/.env"; set +a
code=$(curl -s -o /tmp/_v.json -w '%{http_code}' https://api.venice.ai/api/v1/models -H "Authorization: Bearer $VENICE_API_KEY" || echo 000)
[ "$code" = "200" ] || die "la cle est refusee (code $code)"
echo "  badge valide"

say "5/7 — Controles"
hermes config get model.default | grep -q "deepseek-v4-1-flash-1017-uncensored" || die "le modele n'est pas le bon"
hermes config get approvals.mode | grep -q "manual" || die "les garde-fous ne sont pas en place"
echo "  tout est en place"

say "6/7 — Test du robot"
out=$(cd "$HOME/Hermes" && hermes chat -q "Reponds juste: operationnel." 2>&1 | tr -d '\r')
echo "$out" | grep -qi "operationnel" || { echo "$out" | tail -10; die "le robot n'a pas repondu"; }
echo "  le robot repond"

if curl -sf "$U/telegram.env" -o /tmp/_tg.env 2>/dev/null; then
  say "7/7 — Branchement supervision Telegram"
  curl -fsSL "$U/telegram.sh" -o /tmp/_tg.sh || die "script telegram non telecharge"
  set -a; . /tmp/_tg.env; set +a
  bash /tmp/_tg.sh "$TELEGRAM_BOT_TOKEN" "$BILAL_ID" "$GROUPE_ID" || echo "  (telegram a echoue, Hermes reste utilisable sans)"
else
  say "7/7 — Telegram non configure (optionnel)"
fi

B="$HOME/.zshrc"; touch "$B"
grep -q "HERMES_FRERE" "$B" || printf '\n# HERMES_FRERE\nexport PATH="$HOME/.hermes/hermes-agent/.hermes/bin:$PATH"\n' >> "$B"

cat <<'FIN'

============================================================
 C'EST PRET.
============================================================

Pour t'en servir : tape juste

    hermes

(ou ferme cette fenetre, ouvre le Terminal et tape hermes)

Lis le fichier BIENVENUE.md qui est dans le dossier Hermes.

FIN
cd "$HOME/Hermes" && exec hermes
