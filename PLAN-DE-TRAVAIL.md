# REPEP Compagnon — Plan de travail de développement

Version 1.3 — établi à partir du CDC fonctionnel v0.2 (28/12/2026) et du CDC technique v0.1 (28/12/2026).
Statut : **plan validé le 28/12/2026 — développement en attente du feu vert de démarrage (M0 ne doit pas démarrer sans lui).**
Historique : v1.1 ajoute la charte graphique IFREMMONT (§1.1) ; v1.2 intègre le système de design complet fourni par le promoteur (`CharteGraphiqueIfremmont.pdf`, §1.1 réécrit) et les décisions du promoteur : plugin `polar` communautaire en premier choix (T-17), ECG à précision maximale pour l'EDR (T-63), dépôt GitHub **public** pour relecture par le CPP (§3) ; v1.3 : dépôt GitHub public initialisé — licence **PolyForm Noncommercial 1.0.0** retenue, `LICENSE.md`, `README.md` (règles d'usage et versions officielles) et `.gitignore` (secrets de signature exclus) poussés sur `pascalzellner/RPEPCompagnon`.

## 1. Rappel du cadre

- Application Flutter / Android uniquement, 100 % hors ligne (aucune permission `INTERNET`), distribuée par APK sideloadé.
- L'app **enregistre, guide et exporte** — aucune analyse sur site, aucune décision clinique, pas de captation SpO₂ (frontière PC figée).
- Traçabilité : chaque lot de travail référence les exigences `[T-xx]` du CDC-T ; la recette de chaque jalon rejoue les critères T-80 à T-83.
- Contraintes opérationnelles structurantes : froid, mouffles (cibles ≥ 64 dp), plein soleil, 8-9 h d'enregistrement continu, batterie critique, reprise après coupure sur l'état exact.

### 1.1 Charte graphique IFREMMONT — système de design (source : `CharteGraphiqueIfremmont.pdf`, promoteur)

L'application applique le **système de design IFREMMONT** (Institut de Formation et de Recherche en Médecine de Montagne, promoteur de l'étude). Le document source précise que les couleurs `summit` et `granite` sont relevées du logo, le reste (typographie, échelles, composants) étant « une proposition à valider » : **la transposition Flutter sera soumise à validation du promoteur à la revue d'architecture (fin phase 0)**. Principes de la charte qui rejoignent le CDC-T : « clair avant tout » (lecteurs « parfois en gants et en plein soleil », phrases courtes, consignes à l'infinitif, chiffres en évidence), rigueur scientifique (données avec unité), thème `dark` prévu pour les « applications de terrain » — notre cas d'usage.

**Palette (jetons, thèmes clair / sombre)** :

| Jeton | Clair | Sombre | Usage dans l'app |
| --- | --- | --- | --- |
| `summit` | `#FF9A10` | `#FF9A10` | Identité, **bouton principal**, pictos ; texte dessus = `on-summit` |
| `summit-ink` | `#9A5200` | `#FFAD3D` | Texte/lien orange accessible (5,86:1 sur blanc), anneau de focus |
| `summit-soft` | `#FFF3E2` | `#3A2A14` | Fonds de badge et de sélection |
| `on-summit` | `#2B2A2C` | `#2B2A2C` | Texte posé sur `summit` (6,7:1) — **jamais du blanc** |
| `granite` | `#7B797B` | `#8F8D90` | Grands titres ≥ 24 px, icônes — **pas de texte courant** |
| `ink` | `#2B2A2C` | `#EBE9E6` | Texte courant (13,1:1 / 12,5:1) |
| `ink-muted` | `#5F5D60` | `#A9A7AA` | Texte secondaire (5,9:1 / 6,3:1) |
| `surface` / `surface-alt` | `#FFFFFF` / `#F6F5F3` | `#1C1B1D` / `#26252B` | Fonds d'écrans et alternés |
| `line` | `#DEDCDA` | `#3A383B` | Filets et séparateurs |
| `glacier` / `glacier-soft` | `#1F6391` / `#E6F0F7` | `#7CBBE6` / `#16293A` | Information, données, encarts |
| `alert` / `alert-soft` | `#B3261E` / `#FBE9E7` | `#FF8A80` / `#3B1A18` | **Alertes et erreurs** → écran SVA, perte H10, batterie |
| `success` / `success-soft` | `#2E7048` / `#EBF3EC` | `#7FCF9C` / `#173024` | **Validation** → QC OK, `WASHOUT_OK` confirmé |

Règle d'or de la charte, **conforme à l'arbitrage contraste du CDC-T (T-10)** : « l'orange n'est jamais une couleur de texte sur fond clair » (`summit` sur blanc = 2,13:1, insuffisant). L'orange signe l'identité et l'action principale ; `granite` et `ink` portent le contenu.

**Typographie** : **Barlow** (titres et texte) et **Barlow Condensed** (sur-titres, badges, en-têtes, boutons, valeurs mesurées en chiffres tabulaires) — licence SIL Open Font License. Échelle de référence : display 44, h1 32, h2 24, h3 19, body 16, small 14, label 13 (Condensed), **data 32 / data-small 18 (Condensed)** — le style `data` servira aux **chronos géants et à l'affichage FC**. Les fichiers fournis sont des `.woff2` non inclus dans le PDF : **récupérer les TTF Barlow/Barlow Condensed (Google Fonts, licence OFL) en phase 0** et les embarquer dans l'APK (exigence T-07 : ressources embarquées, aucun téléchargement réseau).

**Espacement et formes** : grille 4 px (`space-1`=4 à `space-12`=48) ; rayons `radius-sm`=4 (champs, badges), `radius-md`=8 (**boutons**), `radius-lg`=16 (cartes), `radius-pill`=999 ; une seule ombre `shadow-card` (2 calques, 8 % clair / 40 % sombre), le reste se sépare par des filets `line`.

**Composants** : bouton `primary` (`summit` + `on-summit`), `secondary` (contour), `quiet` (texte `summit-ink`), désactivé ; badge (`summit`/`glacier`/`alert`/`success`) ; carte (`radius-lg` + `shadow-card`) ; **stat** (valeur mesurée + unité, style `data`, passant à `alert` hors seuil — utile pour la FC et les compteurs).

**Règles rédactionnelles appliquées aux libellés de l'app** : français, vouvoiement ; **verbe d'abord sur les boutons** ; consignes à l'infinitif, phrases courtes ; unités du Système international avec **espace insécable** avant l'unité (ex. « FC 112 bpm ») ; pas d'emoji ni de point d'exclamation dans les contenus médicaux ; IFREMMONT toujours en capitales.

**Logo** (`aaaIF256.png`, PNG 256 × 211) : zone de protection = hauteur du « i » de « ifremmont » tout autour ; taille minimale **96 px de large à l'écran** ; sur fond sombre, le poser sur un **cartouche `surface` blanc arrondi `radius-lg`** (pas de version négative) ; ne pas recolorer, étirer, ombrer ni séparer le symbole de la signature. Usages : écran d'accueil/choix du rôle, écran « À propos » (avec `smartphone_id` et `app_version`, T-15/T-20), écran de fin de journée ; icône de notification du service en avant-plan (T-19). Une version vectorielle (SVG/PDF) pourra être réclamée à l'agence d'origine si un grand format est nécessaire.

**Arbitrages CDC-T ↔ charte (documentés, à faire valider en revue d'architecture)** :
1. **T-10 (police ≥ 20 sp sur écrans de guidage) prime sur l'échelle body 16 de la charte** : les écrans de guidage utiliseront une échelle majorée dérivée (consignes 20-24 sp, chronos style `data` 32-44) ; la charte s'applique telle quelle sur les autres écrans (configuration, QC, à propos).
2. **Alerte SVA plein écran (T-44)** : fond `alert` `#B3261E` avec texte blanc (6,54:1, conforme) dans les deux thèmes, pour une consigne de sécurité identique partout.
3. **T-09 (cibles tactiles ≥ 64 dp)** : boutons d'action pleine largeur, hauteur ≥ 64 dp, `radius-md` conservé ; pas de geste fin.

## 2. Principes d'organisation

- **Séquencement par jalons à critères de sortie** (pas de date calendaire fixée à ce stade) : un jalon n'est déclaré terminé que lorsque ses critères de recette sont mesurés et documentés.
- **Dépôt Git unique** dans `C:\REPEPAPP` (branches `main`/`dev`, tags de build `vX.Y.Z+build`, `versionName` exporté dans `00_metadata.csv`).
- **Non-régression systématiques** (T-84) : chaque jalon rejoue la journée simulée du M1 sur des fichiers de référence inchangés ; tout bogue corrigé s'accompagne d'un test unitaire qui le reproduit.
- **Testabilité** : source BLE simulée injectable (T-79) permettant de développer et tester l'ensemble de la logique sans matériel, en parallèle des tests réels.
- **Matériel de test disponible dès le M0** : ceinture Polar H10 + appareil Android connecté au poste de développement.
- **Points de validation utilisateur** : revue d'architecture en fin de phase 0, recette de chaque jalon M0-M3, feu vert avant la journée pilote.
- **Commentaires de code détaillés en français** (demande du promoteur, 28/12/2026, pour faciliter sa relecture et celle du CPP) : chaque fichier porte un en-tête expliquant son rôle et les exigences `[T-xx]` qu'il implémente ; les règles métier, transitions de la machine à états, formats de données et points de sécurité sont commentés en expliquant le **pourquoi** (pas seulement le quoi), avec référence à l'exigence correspondante ; le code courant (UI simple, boilerplate) reste sobrement commenté pour ne pas noyer la relecture ; les commentaires sont **maintenus synchronisés avec le code** à chaque jalon. Un **guide de relecture** (`docs/relecture.md`) indique à chaque recette par où commencer et dans quel ordre lire les fichiers.
- **Continuité de session** (préoccupation tokens du promoteur, 28/12/2026) : un fichier d'état d'avancement (`docs/ETAT.md`) est tenu à jour à chaque étape — fait, en cours, prochaine action, points bloquants. En cas d'interruption (tokens épuisés, changement de session), une nouvelle session repart de ce fichier + du dépôt Git + du présent plan, sans rien perdre. Mode « frugal » activable sur demande (lectures ciblées, notes externalisées).

## 3. Phase 0 — Cadrage et initialisation

**Objectif** : lever les points ouverts bloquants et poser les fondations techniques.

- Points ouverts du CDC-T — **décisions du promoteur intégrées (28/12/2026)** :
  - **T-17** : **plugin `polar` communautaire retenu dans un premier temps** ; le wrapper maison Kotlin sur `polar-sdk-android` reste le repli documenté si la recette M0 révèle une limite (coexistence R-R + ECG [T-27] ou sélection par numéro de série).
  - **T-63** : **ECG à la précision maximale** (horodatage milliseconde conservé) afin de permettre le calcul a posteriori de la **fréquence respiratoire (EDR)** ; la validation formelle du canevas de fichier par le gestionnaire de données reste à obtenir (sans bloquer le M0).
  - **T-27** : coexistence R-R continu + ECG fenêtré toujours **à trancher en M0 sur matériel réel** (H10 disponible).
- Initialiser le dépôt Git local et le squelette Flutter (T-01/T-02/T-03 : minSdk 26, target 34, portrait verrouillé, singleTask).
- **Publier sur GitHub en dépôt public** (décision du promoteur : relecture possible par le CPP) — **fait en v1.3** : dépôt `pascalzellner/RPEPCompagnon` initialisé (branche `main`), licence **PolyForm Noncommercial 1.0.0**, `README.md` et `.gitignore` en ligne, push authentique fonctionnel. Reste à faire en phase 0 : pousser le code au fil de l'eau. Garde-fous actifs : le dépôt ne contient **que du code et de la documentation** — aucune donnée de l'étude, aucun identifiant sujet, **aucun secret** ; le **keystore de signature APK est généré localement et jamais commité** (signature manuelle locale, procédure documentée dans la notice de déploiement) ; README présentant le projet, le cadre CPP et la licence des dépendances.
- Appliquer le manifest à permissions en liste fermée, **sans `INTERNET`** (T-06/T-21) — vérifiable automatiquement.
- Mettre en place l'architecture Riverpod figée (T-16) : `SessionNotifier` central, providers injectables, couche domaine pure testable sans Android.
- Intégrer le **système de design IFREMMONT** (§1.1) : logo dans `assets/`, polices **Barlow / Barlow Condensed en TTF** (licence SIL OFL, à récupérer) embarquées dans l'APK, thèmes clair/sombre construits sur les jetons `summit`/`granite`/`ink`/`alert`/`success` avec les arbitrages de contraste documentés.

**Critère de sortie** : revue d'architecture validée ; squelette qui compile et s'installe sur l'appareil de test ; décision documentée sur la stratégie BLE (avec plan de test M0 associé).

## 4. M0 — Squelette + acquisition H10 (jalon critique)

**Périmètre** : T-22 à T-33 (module A), fondations T-19, T-30 à T-33, tests domaine T-77.

- Appairage BLE par numéro de série préchargé, seçim manuelle de secours journalisée, écran d'état permanent (connexion, pile, contact électrodes, débit R-R).
- Reconnexion automatique en backoff exponentiel sans limite, journal `evenements_h10` exhaustif.
- **R-R continu crash-safe** : CSV append-only ouvert une fois par jour, flush + fsync toutes les 5 s et à chaque transition, tampon borné (10 000 lignes) avec `EVENEMENT_BUFFER_OVERFLOW` sans perte silencieuse.
- **Service en avant-plan `connectedDevice`** : acquisition écran éteint, en Doze, notification permanente.
- **Reprise après coupure totale** : restauration de l'état exact (phase, timings, compteurs) dans les mêmes fichiers CSV ; `EVENEMENT_COUPURE` journalisé.
- ECG fenêtré (bouton REPOS, marge 2 min) : implémenté et testé en coexistence avec le R-R.
- Tests unitaires de la couche domaine : Karvonen, formats de fichiers, horodatages Europe/Paris résolution ms, SHA-256 sur vecteurs connus.

**Recette M0 (T-80)** — tout est mesurable en plaine avec le H10 disponible :
1. appairage automatique par n° de série ;
2. R-R continu ≥ 6 h avec coupure/relaunch batterie : **≤ 5 s de perte**, fichier réouvert en append ;
3. session ≥ 60 min R-R continu + ECG fenêtré simultanés, **zéro perte de paquets R-R attribuable à l'ECG** → validation du plugin communautaire `polar` (choix n°1 acté) ou activation documentée du repli wrapper maison (arbitrage possible : priorité au R-R, ECG abandonnable car exploratoire) ;
4. journal des déconnexions complet ; reprise sur l'état exact démontrée.

**Critère de sortie** : les 4 points de recette mesurés et consignés ; stratégie BLE figée pour la suite.

## 5. M1 — Machine à états + chronologie + exports

**Périmètre** : T-34 à T-54 (modules B et C), T-59 à T-66 (formats et stockage).

- Configuration sujet verrouillée : code sujet en liste fermée, **import `randomisation.csv` via SAF affiché en lecture seule** (aucune saisie de durée à la tente), valve, FCrepos/FCmax, seuil SVA calculé (Karvonen 75 %), déverrouillage par PIN investigateur journalisé.
- **Machine à états complète** (10 états) : transitions en liste blanche (toute transition absente du diagramme est refusée et journalisée `EVENEMENT_TRANSITION_REFUSEE`), chronos sur **horloge murale** (exacts après reprise), passage de phase **manuel confirmé** jamais automatique.
- Boutons **REPOS** et **PEP** : chronos dédiés, marquage `REPOS_DEBUT/FIN`, `PEP_DEBUT/FIN` dans les marqueurs et la chronologie ; bouton **EVENEMENT** partout (commentaire obligatoire).
- **Boucle de décroissance** : fenêtre assise toujours en premier après `SEANCE_FIN`, compteur de fenêtres, temps écoulé, plafond +90 min / 30 min affiché, `PLAFOND_90MIN` avec `washout_complet=non` ; l'app ne calcule jamais le washout.
- **Alerte SVA** : FC lissée sur 5 derniers R-R, dépassement > 10 s consécutifs, vibration + son fort + écran rouge, bornes `ALERTE_SVA_DEBUT/FIN` journalisées.
- Chronologie observateur : liste fermée exacte du kit, horodatage automatique, **`WASHOUT_OK` gated** (case « feu vert confirmé par le PC »), pas d'édition/suppression (correction par `EVENEMENT`).
- Exports : arborescence miroir du kit, CSV UTF-8 sans BOM / LF / virgule, noms de fichiers exacts, résolution ms, **SHA-256** affiché et consigné, lecture seule après finalisation.
- Horloge : affichage Europe/Paris permanent, écran de calage avec saisie de l'offset.

**Recette M1 (T-81)** : journée simulée de bout en bout (sujet factice, source BLE simulée) ; tous les fichiers produits conformes au kit (noms, colonnes, encodage, résolution ms) ; transitions refusées impossibles ; `WASHOUT_OK` gated ; SHA-256 vérifiés indépendamment avec les outils PC du kit. Ces fichiers deviennent les **fichiers de référence** de la non-régression.

**Dépendance externe** : obtenir le fichier `randomisation.csv` réel du promoteur (canevas `code_sujet,seance1_duree_min,seance2_duree_min`) pour valider le parseur sur un cas réel.

**Critère de sortie** : recette M1 passée ; fichiers de référence gelés.

## 6. M2 — QC du soir + métadonnées + mode pilote

**Périmètre** : T-55 à T-58 (module D), T-66, T-82.

- Écran QC par sujet **pré-rempli automatiquement** : durée H10, % artefacts (hors [300 ; 2 000] ms ou saut > 50 %), recoupements marqueurs ↔ chronologie (± 2 s), séances = 2, offsets présents, fichiers présents/lisibles, checksums recalculés.
- Statuts OK / ANOMALIE_MINEURE / ANOMALIE_MAJEURE ; **anomalie majeure non signalée = finalisation bloquée** ; écran de saisie `journal_corrections.csv`.
- Check-lists matin (calages, n° de série, batterie, espace, appairage test, version) et soir (exports, checksums, double sauvegarde, réinitialisation), horodatées et archivées.
- **Réinitialisation du lendemain** protégée par code investigateur, après double confirmation exports + sauvegarde, purge irréversible journalisée.
- Complétion du `00_metadata.csv` partiel (champs alimentés par l'app, annexe C du CDC-T).
- **Mode pilote** P01-P04 : logs verbeux, journal batterie horodaté (toutes les 15 min).

**Recette M2 (T-82)** : écran QC pré-rempli exact sur une journée simulée avec anomalies injectées (déconnexions en rafale, coupure en milieu de séance, randomisation malformée) ; journal des corrections fonctionnel ; check-lists et purge vérifiées.

**Critère de sortie** : recette M2 passée sur scénarios dégradés.

## 7. M3 — Durcissement environnemental + répétition générale

**Périmètre** : T-68 à T-72, T-83, T-85.

- **Budget batterie** : mesure sur journée type (objectif ≤ 70 % sur 9 h) ; dégradation gracieuse < 20 % (mode économie) et < 10 % (suspension ECG, R-R jusqu'à l'épuisement) ; powerbank dans la notice.
- **Contrôle bloquant au démarrage** : exclusion Doze/optimisation batterie et alarmes exactes vérifiées, enregistrement impossible sinon (écran correctif).
- **Tests au froid** : démarrage et appairage après refroidissement ; sons d'alerte ≥ 80 dB à 30 cm mesurés, doublés de vibrations à motifs distincts ; UI validée avec mouffles (cibles ≥ 64 dp, contrastes ≥ 4,5:1, police ≥ 20 sp).
- **Répétition générale** : journée simulée complète à 3 « sujets » en parallèle sur 3 appareils + appareil observateur, avec coupures programmées et chevauchements de phases (pression de saisie de la chronologie).
- **Documentation livrée avec l'APK versionné** : notice opérateur (installation, permissions, calage, exports, réinitialisation), mode d'emploi volontaire (1 page, gros caractères), procédure de déploiement (T-08/T-70), inventaire des dépendances (`pubspec.lock`), note technique CPP à jour, CDC-T tenu à jour des écarts d'implémentation.

**Recette M3 (T-83)** : budget batterie mesuré ; tests froid/sons passés ; répétition générale 3 sujets sans anomaly bloquante ; procédure de déploiement Recettée.

**Critère de sortie** : feu vert pour la journée pilote.

## 8. Journée pilote (P01-P04) — répétition générale finale en conditions réelles

Valider sur le terrain (kit §11) : pertes de paquets BLE à froid et journal des déconnexions, tenue batterie 8-9 h, alerte SVA, concordance marqueurs ↔ chronologie, réalisme de la mesure des offsets, concordance feu vert ↔ `WASHOUT_OK` à 100 %, QC du soir sans délai excessif, convention de nommage sans aucun écart. Retour d'expérience consigné et CDC-T/notice mis à jour avant les inclusions S01-S24.

## 9. Risques principaux et parades (rappel CDC-T §11)

| Risque | Parade prévue au plan |
| --- | --- |
| Coexistence R-R + ECG non tenable (R1) | Tranchée en M0 sur matériel réel ; priorité absolue au R-R, ECG abandonnable (exploratoire) |
| Pertes BLE chroniques au froid (R2) | Reconnexion illimitée en backoff, flush 5 s, journal exhaustif, % artefacts mesuré au QC |
| Batterie insuffisante sur 9 h (R3) | Budget mesuré en M3, dégradation gracieuse, dotation ≥ 4 500 mAh, powerbank |
| Coupure/redémarrage involontaire (R4) | Reprise sur état exact, append dans les mêmes fichiers, chronos sur horloge murale |
| Doze/optimisation constructeur (R5) | Service en avant-plan + contrôle bloquant au démarrage |
| Plugin `polar` non maintenu (R9) | Wrapper maison sur SDK officiel en repli documenté, décision en M0 |
| Erreur humaine de saisie à la tente (R6) | Randomisation en lecture seule, listes fermées, verrouillage, confirmations à deux boutons |

## 10. Ce qui est nécessaire de votre côté

1. **Feu vert de démarrage** → déclenche la phase 0 puis le M0 (le plan est validé, aucun développement n'a été lancé).
2. **Dépôt GitHub** : résolu en v1.3 — `https://github.com/pascalzellner/RPEPCompagnon` (public), push authentique fonctionnel avec les identifiants Git du poste.
3. **Validation formelle du gestionnaire de données** sur le canevas du fichier ECG à résolution milliseconde (T-63) — le besoin est tranché (précision maximale pour l'EDR), reste la validation du format ; à lancer en parallèle, sans bloquer le M0.
4. **Fichier `randomisation.csv` réel** du promoteur pour le M1.
5. Accès régulier au **H10 et à l'appareil Android de test** pour les recettes M0 puis M3.
6. Arbitrages aux points de validation : revue d'architecture (fin phase 0, incluant la **validation de la transposition Flutter de la charte graphique** §1.1), recettes M0-M3, feu vert journée pilote.

## 11. Hors périmètre (rappel figé)

- Aucun calcul d'analyse sur site (tous les critères sont calculés a posteriori).
- Pas de captation SpO₂/PPG ni de décision de washout dans l'app (frontière PC de captation).
- Aucune donnée nominative, aucun cloud, aucun réseau, aucun transfert hors UE.
- 2 séances PEP par sujet, jamais 3 (toute 3e durée nécessiterait un amendement de protocole).
