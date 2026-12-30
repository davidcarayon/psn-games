# preparer.R : lit psn-brut.json et prépare les tables du tableau de bord.
#
# Usage : source("R/preparer.R") depuis profil-joueur.qmd (ou Rscript R/preparer.R pour un résumé).
# Entrée : psn-brut.json (produit par ./psn_games.py --json psn-brut.json)
# Sorties (objets R) :
#   jeux      une ligne par jeu (versions PS4/PS5 fusionnées) : heures, sessions, dates, famille, saga
#   trophees  une ligne par liste de trophées (PS3, Vita, PS4, PS5)
#   heures_an estimation des heures par année et par famille
#   lancements heure locale des premières et dernières sessions

suppressPackageStartupMessages({
  library(jsonlite); library(dplyr); library(tidyr); library(stringr); library(purrr); library(lubridate)
})

# ── Paramètres ──────────────────────────────────────────────────────────────
FICHIER_JSON <- if (exists("FICHIER_JSON")) FICHIER_JSON else "psn-brut.json"
FUSEAU <- "Europe/Paris"

# Familles de jeu : classement plus fin que les genres du PSN (règles lues dans l'ordre,
# motif appliqué à la clé normalisée du titre). Ordre = ordre des couleurs du graphique.
FAMILLES <- c("JRPG", "RPG occidental", "Plates-formes", "Action-aventure",
              "FPS & compétitif", "Course & arcade", "Indé & divers")

REGLES <- tribble(
  ~motif,                                                            ~famille,           ~saga,
  "finalfantasy|crisiscore|strangerofparadise",                      "JRPG",             "Final Fantasy",
  "^talesof",                                                        "JRPG",             "Tales of",
  "^ys",                                                             "JRPG",             "Ys",
  "kingdomhearts",                                                   "JRPG",             "Kingdom Hearts",
  "metaphor|scarletnexus|granblue|starocean|nier|clairobscur|fatesamurai", "JRPG",       NA,
  "dragonage",                                                       "RPG occidental",   "Dragon Age",
  "skyrim|fallout|witcher|seigneurdesanneaux|lordsofthefallen",      "RPG occidental",   NA,
  "^jak",                                                            "Plates-formes",    "Jak & Daxter",
  "spyro",                                                           "Plates-formes",    "Spyro",
  "teamracing",                                                      "Course & arcade",  "Crash",
  "crash",                                                           "Plates-formes",    "Crash",
  "ratchet",                                                         "Plates-formes",    "Ratchet & Clank",
  "^sly",                                                            "Plates-formes",    "Sly",
  "yookalaylee|rayman",                                              "Plates-formes",    NA,
  "godofwar",                                                        "Action-aventure",  "God of War",
  "spiderman",                                                       "Action-aventure",  "Spider-Man",
  "styx|starwars|lastofus|metalgear|stellarblade|darksiders|assassin|devilmaycry|grandtheft|saros",
                                                                     "Action-aventure",  NA,
  "callofduty",                                                      "FPS & compétitif", "Call of Duty",
  "overwatch|apex|warframe|fortnite|blacklight|^xiii$|injustice",    "FPS & compétitif", NA,
  "rocketleague|trials|trackmania|wreckfest|racethesun|olliolli|titanattacks", "Course & arcade", NA
)

# ── Outils ──────────────────────────────────────────────────────────────────
normaliser <- function(x) {
  x |>
    str_replace_all("\u00a0|\u3000", " ") |>
    str_remove_all("[™®©•]") |>
    iconv(to = "ASCII//TRANSLIT", sub = "") |>
    str_to_lower() |>
    str_remove_all("\\b(ps4 & ps5|ps4|ps5|playstation ?[45])\\b") |>
    str_remove_all("edition legacy|definitive edition|the zodiac age|hd remaster|remastered|-? ?remix ?-?|trophees") |>
    str_remove_all("^the |^trophees ") |>
    str_remove_all("[^a-z0-9]")
}

duree_h <- function(iso) {
  m <- str_match(iso, "^P(?:(\\d+)D)?(?:T(?:(\\d+)H)?(?:(\\d+)M)?(?:([\\d.]+)S)?)?$")
  n <- function(i) { v <- suppressWarnings(as.numeric(m[, i])); ifelse(is.na(v), 0, v) }
  (n(2) * 86400 + n(3) * 3600 + n(4) * 60 + n(5)) / 3600
}

classer <- function(cle) {
  res <- tibble(cle = cle, famille = "Indé & divers", saga = NA_character_)
  for (i in rev(seq_len(nrow(REGLES)))) {          # la première règle qui correspond gagne
    ok <- str_detect(cle, REGLES$motif[i])
    res$famille[ok] <- REGLES$famille[i]
    res$saga[ok]    <- REGLES$saga[i]
  }
  res
}

# ── Lecture ─────────────────────────────────────────────────────────────────
brut <- fromJSON(FICHIER_JSON, simplifyVector = FALSE)

joues <- map_dfr(brut$played, \(t) tibble(
  nom       = t$name,
  plateforme = recode(t$category %||% "unknown", ps5_native_game = "PS5", ps4_game = "PS4",
                      pspc_game = "PC", unknown = "PS4"),   # « unknown » = vieux titres PS4 (Spider-Man, Berseria…)
  service   = t$service %||% NA_character_,
  heures    = duree_h(t$playDuration %||% "PT0S"),
  sessions  = t$playCount %||% 0L,
  premiere  = ymd_hms(t$firstPlayedDateTime %||% NA, quiet = TRUE),
  derniere  = ymd_hms(t$lastPlayedDateTime %||% NA, quiet = TRUE),
  image     = t$imageUrl %||% NA_character_,
  genres_psn = paste(unique(unlist(t$concept$genres)), collapse = ", ")
)) |>
  mutate(cle = normaliser(nom),
         ps_plus = service == "ps_plus")

# Une ligne par jeu : versions PS4/PS5 et doublons de catalogue fusionnés
jeux <- joues |>
  group_by(cle) |>
  summarise(
    nom        = nom[which.max(heures)] |> str_remove_all("™|®|\\s+PS4 & PS5") |> str_replace_all("\u3000", " ") |> str_squish(),
    plateformes = paste(sort(unique(plateforme), decreasing = TRUE), collapse = " + "),
    heures     = sum(heures),
    sessions   = sum(sessions),
    premiere   = min(premiere, na.rm = TRUE),
    derniere   = max(derniere, na.rm = TRUE),
    image      = image[which.max(heures)],
    ps_plus    = all(ps_plus),
    genres_psn = genres_psn[which.max(heures)],
    .groups = "drop"
  ) |>
  left_join(classer(unique(joues$cle)), by = "cle") |>
  mutate(famille = factor(famille, levels = FAMILLES),
         nom = recode(nom, "FINAL FANTASY Ⅻ THE ZODIAC AGE" = "FINAL FANTASY XII The Zodiac Age"),
         min_session = if_else(sessions > 0, 60 * heures / sessions, NA_real_),
         duree_j = as.numeric(difftime(derniere, premiere, units = "days")),
         an_debut = year(premiere)) |>
  arrange(desc(heures))

# ── Trophées ────────────────────────────────────────────────────────────────
trophees <- map_dfr(brut$trophies, \(t) {
  def <- t$definedTrophies; gag <- t$earnedTrophies
  tibble(
    nom_trophees = t$trophyTitleName,
    plateforme   = t$trophyTitlePlatform |> str_replace("PSVITA", "Vita"),
    progression  = t$progress %||% 0,
    gagnes       = sum(unlist(gag)),
    definis      = sum(unlist(def)),
    or           = gag$gold %||% 0, argent = gag$silver %||% 0, bronze = gag$bronze %||% 0,
    platine      = (gag$platinum %||% 0) > 0,
    platine_possible = (def$platinum %||% 0) > 0,
    maj          = ymd_hms(t$lastUpdatedDateTime, quiet = TRUE)
  )
}) |>
  mutate(cle = normaliser(nom_trophees),
         generation = case_when(str_detect(plateforme, "PS5") ~ "PS5",
                                str_detect(plateforme, "PS4") ~ "PS4",
                                str_detect(plateforme, "PS3") ~ "PS3", TRUE ~ plateforme))

# Rapprochement trophées → jeu (meilleure progression si plusieurs listes)
ALIAS <- c(finalfantasyxv = "finalfantasyxv", finalfantasyx = "finalfantasyxx2", finalfantasyx2 = "finalfantasyxx2",
           finalfantasyxvi = "finalfantasyxvi", skyrim = "elderscrollsvskyrimspecial",
           kingdomheartsfinalmix = "kingdomheartshd1525", ysviiilacrimosaofdana = "ysviiilacrimosaofdana",
           ysixmonstrumnox = "ysixmonstrumnox", devilmaycry5 = "devilmaycry5series",
           witcher3wildhunt = "witcher3wildhunt", racethesun = "racethesun",
           crashbandicoot = "crashbandicootnsanetrilogy", crashbandicoot2cortexstrikesback = "crashbandicootnsanetrilogy",
           crashbandicootwarped = "crashbandicootnsanetrilogy", spyrothedragon = "spyroreignitedtrilogy",
           spyro2riptosrage = "spyroreignitedtrilogy", spyro3yearofthedragon = "spyroreignitedtrilogy",
           seigneurdesanneauxlaguerredunord = "leseigneurdesanneauxlaguerredunord",
           leseigneurdesanneauxlaguerredunord = "leseigneurdesanneauxlaguerredunord",
           lordsofthefallen = "lordsofthefallen2014", jakx = "jakx")
trophees <- trophees |>
  mutate(cle_jeu = coalesce(ALIAS[cle], cle),
         cle_jeu = if_else(cle_jeu %in% jeux$cle, cle_jeu,
                           map_chr(cle_jeu, \(k) { m <- jeux$cle[str_starts(jeux$cle, fixed(k)) | str_starts(k, fixed(jeux$cle))]
                                                   if (length(m)) m[1] else NA_character_ })))

meilleur_trophee <- trophees |>
  filter(!is.na(cle_jeu)) |>
  group_by(cle = cle_jeu) |>
  summarise(progression = max(progression), platine = any(platine), .groups = "drop")

jeux <- jeux |> left_join(meilleur_trophee, by = "cle")

# ── Heures par année (estimation) ──────────────────────────────────────────
# Le PSN ne donne que le total, la première et la dernière session : on répartit les heures
# uniformément sur les jours entre ces deux dates. C'est une ESTIMATION, signalée dans le tableau de bord.
heures_an <- jeux |>
  filter(heures > 0) |>
  mutate(jours = map2(as_date(premiere), as_date(derniere), \(a, b) seq(a, b, by = "day"))) |>
  select(nom, famille, heures, jours) |>
  unnest(jours) |>
  group_by(nom) |> mutate(h = heures / n()) |> ungroup() |>
  count(annee = year(jours), famille, wt = h, name = "heures") |>
  complete(annee = full_seq(annee, 1), famille, fill = list(heures = 0))

# ── Heure de lancement ─────────────────────────────────────────────────────
lancements <- bind_rows(
  joues |> transmute(nom, t = premiere, type = "première session"),
  joues |> transmute(nom, t = derniere, type = "dernière session")
) |>
  filter(!is.na(t)) |>
  mutate(t = with_tz(t, FUSEAU), heure = hour(t),
         jour = wday(t, label = TRUE, abbr = FALSE, week_start = 1, locale = "fr_FR.UTF-8"))

if (sys.nframe() == 0) {
  cat(sprintf("%d jeux, %.0f h, %d listes de trophées\n", nrow(jeux), sum(jeux$heures), nrow(trophees)))
  print(jeux |> count(famille, wt = heures, sort = TRUE) |> mutate(part = round(100 * n / sum(n), 1)))
  print(jeux |> filter(is.na(progression)) |> select(nom, cle), n = 50)
  print(trophees |> filter(is.na(cle_jeu)) |> select(nom_trophees, cle), n = 60)
}
