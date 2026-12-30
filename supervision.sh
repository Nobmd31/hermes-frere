#!/bin/bash
# ============================================================
#  Supervision a distance — a lancer SUR LE MAC DU FRERE,
#  une fois Tailscale installe et connecte au tailnet du grand frere.
#  Usage : bash supervision.sh <mot_de_passe>
# ============================================================
set -uo pipefail
H="$HOME/.hermes"
PW="${1:?donne un mot de passe en argument}"
export HERMES_HOME="$H"
export PATH="$H/hermes-agent/.hermes/bin:$PATH"

say() { printf "\n\033[1m== %s\033[0m\n" "$*"; }
die() { printf "\n\033[31mECHEC: %s\033[0m\n" "$*"; exit 1; }

command -v tailscale >/dev/null || die "Tailscale n'est pas installe (brew install --cask tailscale, puis se connecter)"
tailscale status >/dev/null 2>&1 || die "Tailscale n'est pas connecte"

say "1/4 — Mot de passe de la webapp"
printf '%s\n' "$PW" | hermes webapp password --username bilal --password-stdin || die "mot de passe refuse"

say "2/4 — Ecoute locale seulement"
hermes config set webapp.enabled true
hermes config set webapp.host 127.0.0.1
hermes config set webapp.port 9120

say "3/4 — Redemarrage du gateway"
hermes gateway restart >/dev/null 2>&1 || hermes gateway start >/dev/null 2>&1 || die "gateway non demarre"
sleep 5

say "4/4 — Publication dans le tailnet"
tailscale serve --bg 9120 2>&1 | tail -5

URL=$(tailscale serve status 2>/dev/null | grep -o 'https://[^ ]*' | head -1)
cat <<FIN

------------------------------------------------------------
Si c'est en place, l'adresse est :

  $URL

Le grand frere ouvre cette adresse, se connecte avec
l'utilisateur "bilal" et le mot de passe choisi.
Il voit la session en direct et peut approuver les commandes.
Rien n'est expose sur internet, seulement dans le tailnet.
------------------------------------------------------------
FIN
