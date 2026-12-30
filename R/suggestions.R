# suggestions.R : jeux à reprendre, à rattraper, catalogue PS Plus et sorties 2027.
#
# Choisis d'après le profil PSN, le passé hors PSN (Skyrim, Age of Mythology, PS2, Nintendo, Advance Wars,
# Tales of Symphonia) et les goûts déclarés :
#   - pas de jeux anciens sans refonte récente (écart graphique difficile sur grand écran) ;
#   - pas de Persona (vie lycéenne), pas de Kingdom Hearts ni de NieR (gameplay qui n'accroche pas).
# Ces exclusions sont listées dans `exclus` et affichées dans le tableau de bord.
# Dates 2027 et catalogue PS Plus vérifiés le 21/12/2026 (sources en bas des pages concernées) :
# date_ok = "listes" (calendriers de sorties, à reconfirmer) ou "fenêtre".

suppressPackageStartupMessages(library(tibble))

# ── Goûts déclarés (hors données PSN) ──────────────────────────────────────
exclus <- tribble(
  ~quoi,                         ~pourquoi,
  "Jeux anciens non refaits",    "Écart graphique trop marqué sur grand écran : seulement des remakes ou remasters récents.",
  "Persona",                     "La vie de lycéen et le calendrier scolaire n'accrochent pas.",
  "Kingdom Hearts",              "Le gameplay ne prend pas.",
  "NieR",                        "Histoire intrigante, mais le gameplay ne prend pas.",
  "Souls-like, jeux-service",    "Constaté dans les données : Demon's Souls, Lords of the Fallen, Fortnite, Apex, Overwatch abandonnés."
)

# ── Déjà commencés sur le PSN ──────────────────────────────────────────────
a_reprendre <- tribble(
  ~jeu,                              ~etat,                    ~note, ~pourquoi,
  "Metaphor: ReFantazio",            "5 h · 10 % des trophées", 4, "Ton jeu en cours. Attention : c'est l'équipe de Persona, avec un calendrier et des liens sociaux, mais dans un monde de fantasy et sans lycée. Si cette routine te pèse comme dans Persona, tu peux le lâcher sans regret.",
  "Tales of Arise – Beyond the Dawn", "Arise : 77 h · 77 %",     4, "L'épilogue d'Arise (une quinzaine d'heures), ajouté au catalogue PS Plus en octobre 2026 avec le jeu. Idéal pour retrouver Alphen et Shionne.",
  "The Witcher 3",                   "0,6 h",                   3, "Le chaînon manquant entre Skyrim et Dragon Age Inquisition (59 h), en version next-gen (2022). Le démarrage est lent : le jeu décolle vraiment à Velen, après 5-6 h.",
  "Star Ocean The Divine Force / Fate/Samurai Remnant", "< 1 h (PS Plus)", 2, "Essayés une heure puis lâchés : pas prioritaires, sauf envie d'un JRPG d'action entre deux gros titres."
)

# ── Déjà sortis, à rattraper (PS5 sauf mention) ────────────────────────────
a_rattraper <- tribble(
  ~jeu,                                         ~sortie,   ~genre,                       ~note, ~pourquoi,
  "Unicorn Overlord",                           "2024",    "Tactique / JRPG",            5, "Vanillaware. Le pont idéal entre Advance Wars et tes JRPG : armée, carte stratégique, combats au tour par tour, superbe 2D peinte à la main qui tient très bien sur grand écran. (Sorti du PS Plus en août 2026 : à acheter.)",
  "Trails in the Sky 1st Chapter",              "2025",    "JRPG tour par tour",         5, "Refonte 3D complète du 1er Trails, par Falcom (Ys). 90 h et 54 % des trophées sur Ys : la série la plus logique à commencer, avec de quoi tenir des années.",
  "The Elder Scrolls IV: Oblivion Remastered",  "2025",    "RPG occidental",             5, "Skyrim poncé : Oblivion entièrement refait sous Unreal 5. Un vieux jeu, mais refait de zéro graphiquement : aucun écart à absorber.",
  "Tales of Xillia / Graces f Remastered",      "2025",    "JRPG action",                3, "Les Tales of que tu n'as pas faits. Remasters légers de jeux PS3 : l'écart graphique reste visible, d'où la note. Graces f a le meilleur système de combat de la série.",
  "Age of Mythology: Retold",                   "2025 (PS5)", "Stratégie temps réel",    4, "Ta nostalgie PC, refaite en 3D moderne et jouable à la manette sur PS5, avec la campagne et les extensions.",
  "Baldur's Gate 3",                            "2023",    "RPG occidental / tactique",  4, "Dragon Age + combats au tour par tour sur grille : la rencontre de tes deux goûts. Long (100 h+).",
  "Final Fantasy Tactics – The Ivalice Chronicles", "2025", "Tactique / JRPG",           3, "Le grand FF tactique, univers d'Ivalice (FF XII). Mais ce sont les sprites de 1997 nettoyés : à éviter si l'écart graphique te gêne trop.",
  "Octopath Traveler II",                       "2023",    "JRPG tour par tour",         3, "Le style HD-2D (pixels + éclairage moderne) passe mieux qu'un vieux jeu, mais reste rétro. Combats tour par tour exigeants, chapitres courts.",
  "Dragon Quest VII Reimagined",                "2026",    "JRPG tour par tour",         3, "Refonte complète en 3D d'un monument du genre, plus resserrée que l'original."
)

# ── Catalogue PS Plus Extra/Premium (inclus dans ton abonnement Premium) ──
# Vérifié le 21/12/2026 sur la liste du catalogue (store US, 19/12) et les annonces mensuelles.
# Le catalogue français peut différer légèrement : vérifier sur le Store avant de compter dessus.
ps_plus <- tribble(
  ~jeu,                                 ~plateforme, ~genre,                     ~note, ~quand,                      ~pourquoi,
  "Astro Bot",                          "PS5",       "Plates-formes",            5, "ajouté le 15/12/2026",      "Le meilleur jeu de plates-formes PlayStation récent, truffé de clins d'œil à Jak, Ratchet, Sly, Spyro et Crash. Ton ADN PS2 en version 2024. 12-15 h, à dévorer.",
  "Marvel's Spider-Man 2",              "PS5",       "Action-aventure",          5, "depuis février 2026",       "Tu as fait les deux premiers (54 h, 66 % des trophées) : la suite directe, avec Peter et Miles, plus belle et plus fluide.",
  "Ghost of Tsushima Director's Cut",   "PS5",       "Action-aventure",          5, "depuis longtemps",          "Un monde ouvert splendide et épuré (pas de mini-carte, le vent te guide) : sur grand écran, c'est un régal. Combat au sabre précis mais pas Souls-like. Avec l'extension Iki.",
  "Horizon Zero Dawn + Forbidden West", "PS5",       "Action-RPG",               4, "Forbidden West ajouté en octobre 2026", "Action-RPG à l'histoire très soignée, vitrine technique. Si tu as aimé FF XVI et God of War, c'est dans la même veine.",
  "Mass Effect Legendary Edition",      "PS4 (PS5)", "RPG occidental",           4, "ajouté le 15/12/2026",      "Trilogie remasterisée en 2021. Pour l'amateur de Dragon Age (même studio). Le 1er épisode a un peu vieilli malgré le remaster ; les 2 et 3 tiennent très bien.",
  "Tales of Arise – Beyond the Dawn",   "PS5",       "JRPG action",              4, "annoncé en octobre 2026",   "L'épilogue de ton Tales of le plus joué. Absent de la liste US consultée : vérifier qu'il est bien dans le catalogue français.",
  "XCOM 2",                             "PS4",       "Tactique tour par tour",   4, "depuis longtemps",          "LE jeu de tactique au tour par tour moderne : escouade, couverture, base à gérer. Le meilleur moyen gratuit de combler l'angle mort Advance Wars.",
  "Like a Dragon: Infinite Wealth",     "PS5",       "JRPG tour par tour",       3, "quitte le catalogue le 19/01/2027", "JRPG au tour par tour moderne, drôle et touchant, à Hawaï. Mais 60 h+ : impossible à finir avant son départ, à tester seulement si tu veux voir si la série te plaît.",
  "Kingdom Come: Deliverance II",       "PS5",       "RPG occidental",           3, "depuis août 2026",          "Le RPG médiéval réaliste en vue subjective le plus abouti. Pour le fan de Skyrim, mais exigeant (combat et survie) : à tester.",
  "Sackboy: A Big Adventure",           "PS5",       "Plates-formes",            3, "depuis longtemps",          "Plates-formes 3D colorées, parfait à deux. Après Astro Bot si tu en veux encore.",
  "Death Stranding 2",                  "PS5",       "Action-aventure",          3, "ajouté en novembre 2026",   "Kojima : magnifique et singulier. Le rythme (livraisons) divise, mais c'est un des plus beaux jeux de la PS5.",
  "Hogwarts Legacy",                    "PS4 (PS5)", "Action-RPG",               2, "dans le catalogue",          "Monde ouvert agréable, mais seule la version PS4 est incluse : moins belle sur PS5 et grand écran."
)

# Ce qui est au catalogue mais écarté exprès
ps_plus_ecartes <- "Persona 5 Royal (lycée), Dragon Quest III HD-2D (rétro), Returnal et Wo Long (trop proches des Souls), les PS Classics du Premium (jeux PS1/PS2 non refaits, comme le Ratchet & Clank PS2 ajouté ce mois-ci)"

# ── Sorties 2027 ──────────────────────────────────────────────────────────
sorties_2027 <- tribble(
  ~jeu,                                 ~date,        ~date_ok,     ~libelle_date,           ~plateformes,                   ~genre,                ~note, ~pourquoi,
  "Romancing SaGa 3: Destinies United", "2027-02-04", "listes",     "4 février",             "PS5, Switch 2, Xbox, PC",       "JRPG tour par tour",  2, "Refonte d'un jeu SNES, tour par tour exigeant et très libre. À juger sur les images : la refonte sera-t-elle assez moderne ?",
  "Fable",                              "2027-02-23", "listes",     "fin février (18 ou 23)", "PS5, Xbox, PC",                "RPG occidental",      3, "RPG d'action à l'anglaise, plus léger que Skyrim, très beau. À surveiller selon les tests.",
  "Eternal Anima",                      "2027-03-04", "listes",     "4 mars",                "PS5, Switch 2, PC",             "JRPG tour par tour",  2, "Nouveau JRPG Marvelous au tour par tour ; à juger sur les premiers retours.",
  "Final Fantasy VII Revelation",       "2027-04-08", "fenêtre",    "printemps (8 avril ?)", "PS5, Switch 2, Xbox, PC",       "JRPG action",         5, "LA sortie de ton année : fin de la trilogie, après 160 h sur Remake, Rebirth et Crisis Core. Garde tes sauvegardes (bonus de matéria).",
  "God of War Laufey",                  "2027-05-20", "listes",     "20 mai (2027 annoncé)", "PS5",                           "Action-aventure",     3, "Spin-off centré sur Faye, en parallèle de GoW (2018) et Ragnarök, que tu as faits (43 h).",
  "Tales of the Abyss Reprise",         "2027-07-01", "fenêtre",    "2027",                  "PS5, Switch 2, Xbox, PC",       "JRPG action",         5, "Refonte complète (pas un simple remaster) d'un des meilleurs Tales of. Tu as fait Symphonia, Vesperia, Zestiria, Berseria, Arise : incontournable.",
  "Beaten Path / Calame",               "2027-07-01", "fenêtre",    "2027",                  "PS5, Xbox, PC (+ Switch)",      "Tactique tour par tour", 3, "Deux tactical-RPG au tour par tour annoncés pour 2027 : pour la fibre Advance Wars.",
  "Trails beyond the Horizon II",       "2027-10-01", "fenêtre",    "automne 2027 (Japon)",  "PS5, Switch 2, PC",             "JRPG tour par tour",  2, "Pour plus tard : version occidentale sans doute en 2028, et seulement si Trails in the Sky t'accroche.",
  "Pokémon Winds / Waves",              "2027-11-15", "fenêtre",    "2027 (novembre ?)",     "Switch 2",                      "RPG Pokémon",         4, "10e génération, monde ouvert d'îles. Seulement si tu reprends une console Nintendo.",
  "Kingdom Hearts IV",                  "2027-12-01", "fenêtre",    "fin 2027",              "PS5, Switch 2, Xbox, PC",       "Action-RPG",          1, "Pour mémoire : le gameplay KH ne t'accroche pas. À reconsidérer seulement si les tests annoncent un vrai changement de système de combat."
)

# Sorties 2027 écartées d'après tes goûts (affichées pour mémoire)
sorties_2027_ecartees <- "Persona 4 Revival (18 février, lycée), Terranigma (14 janvier) et Lufia I & II (22 avril), deux portages SNES sans refonte graphique"
