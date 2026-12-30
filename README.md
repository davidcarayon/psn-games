# psn-games

Exporte dans une note Markdown la liste des jeux PlayStation auxquels j'ai joué :
temps de jeu, sessions, première et dernière partie (PS4/PS5) et progression des trophées (PS3, Vita, PS4, PS5).

Utilise les endpoints non officiels de l'app PlayStation, en Python 3 standard (aucune dépendance).

## Jeton NPSSO

1. Se connecter sur <https://www.playstation.com>.
2. Ouvrir <https://ca.account.sony.com/api/v1/ssocookie> et copier la valeur `npsso`.
3. La ranger hors du repo :

   ```bash
   mkdir -p ~/.config/psn && install -m 600 /dev/null ~/.config/psn/npsso
   echo 'LE_JETON' > ~/.config/psn/npsso
   ```

   (ou `export PSN_NPSSO=...`). Le jeton expire au bout de quelques semaines : refaire l'étape 2.

## Usage

```bash
./psn_games.py -o ~/chemin/vers/jeux-psn.md            # note Markdown
./psn_games.py -o jeux-psn.md --json psn-brut.json      # + réponses brutes de l'API
./psn_games.py --from-json psn-brut.json -o jeux-psn.md # régénère la note sans appeler l'API
```

## Tableau de bord « Profil de joueur »

`profil-joueur.qmd` (Quarto, R : dplyr, plotly, DT) lit `psn-brut.json` et produit `profil-joueur.html` :
vue d'ensemble, évolution, style de jeu, sagas, jeux à reprendre ou à rattraper, sorties 2027.

```bash
./psn_games.py -o jeux-psn.md --json psn-brut.json   # rafraîchir les données
quarto render profil-joueur.qmd
```

- `R/preparer.R` : fusion PS4/PS5, familles de jeu (règles `REGLES`), rapprochement des trophées, heures par année ;
- `R/suggestions.R` : jeux à reprendre, à rattraper et sorties 2027 (à tenir à jour à la main) ;
- `theme.scss` : apparence.

## Publication sur GitHub Pages

Le rendu se fait sur le poste (les données restent hors de git) et seul le site généré est poussé sur la branche `gh-pages`.

```bash
./publier.sh                      # aperçu : rendu local, rien n'est poussé
./publier.sh --oui                # rendu et publication
./publier.sh --rafraichir --oui   # relit d'abord le PSN (jeton NPSSO valide)
```

Une seule fois, après la première publication : sur GitHub, *Settings → Pages → Deploy from a branch*,
branche `gh-pages`, dossier `/ (root)`. Le site est ensuite à l'adresse <https://davidcarayon.github.io/psn-games/>.

La page est publique : elle contient la bibliothèque complète, les temps de jeu et les dates de première et dernière session.
