#!/usr/bin/env bash
# publier.sh : génère le tableau de bord et le publie sur GitHub Pages (branche gh-pages).
#
# Usage :
#   ./publier.sh                 aperçu : rendu et liste des fichiers, rien n'est poussé
#   ./publier.sh --oui           rendu puis publication
#   ./publier.sh --rafraichir    interroge d'abord l'API PSN (jeton NPSSO requis) ; cumulable avec --oui
#
# Prérequis : quarto, R et ses paquets, psn-brut.json, accès en écriture au dépôt distant.
# Effets de bord : avec --oui, la branche gh-pages du distant est REMPLACÉE par un commit unique
# (elle ne contient que le site généré). main et le dossier de travail ne sont pas touchés.
# psn-brut.json n'est jamais publié.
set -uo pipefail

# ── Paramètres ──
DOC="profil-joueur"
DONNEES="psn-brut.json"
DISTANT="${DISTANT:-origin}"
BRANCHE="gh-pages"

echouer() { echo "✖ $*" >&2; exit 1; }

OUI=non; RAFRAICHIR=non
for a in "$@"; do
  case "$a" in
    --oui) OUI=oui ;;
    --rafraichir) RAFRAICHIR=oui ;;
    -h|--help) sed -n '2,13s/^# \{0,1\}//p' "$0"; exit 0 ;;
    *) echouer "option inconnue : $a (voir --help)" ;;
  esac
done

cd "$(dirname "$(readlink -f "$0")")" || exit 1
command -v quarto >/dev/null || echouer "quarto introuvable"
URL=$(git remote get-url --push "$DISTANT") || echouer "distant « $DISTANT » introuvable"

if [[ $RAFRAICHIR == oui ]]; then
  ./psn_games.py -o jeux-psn.md --json "$DONNEES" || echouer "lecture du PSN impossible (jeton NPSSO expiré ?)"
fi
[[ -s $DONNEES ]] || echouer "$DONNEES absent : lancer ./publier.sh --rafraichir"

quarto render "$DOC.qmd" || echouer "rendu Quarto en échec : rien n'est publié"

SITE=$(mktemp -d) || exit 1
trap 'rm -rf "$SITE"' EXIT
cp "$DOC.html" "$SITE/index.html" && cp -r "${DOC}_files" "$SITE/" || echouer "copie du site impossible"
touch "$SITE/.nojekyll"      # fichiers servis tels quels, sans passage par Jekyll

echo "✓ Site prêt : $(find "$SITE" -type f | wc -l) fichiers, $(du -sh "$SITE" | cut -f1)"
echo "  données du $(date -r "$DONNEES" +%d/%m/%Y)"
if [[ $OUI != oui ]]; then
  echo "! Aperçu seulement : ouvrir $DOC.html, puis ./publier.sh --oui pour publier sur $URL ($BRANCHE)"
  exit 0
fi

NOM=$(git config user.name); MAIL=$(git config user.email)
git -C "$SITE" init -q -b "$BRANCHE" &&
  git -C "$SITE" add -A -f &&
  git -C "$SITE" -c user.name="$NOM" -c user.email="$MAIL" -c commit.gpgsign=false \
    commit -q -m "Publication du $(date '+%d/%m/%Y %H:%M')" &&
  git -C "$SITE" push -q --force "$URL" "$BRANCHE" || echouer "publication impossible"
echo "✓ Publié sur $URL, branche $BRANCHE (en ligne d'ici une à deux minutes)"
