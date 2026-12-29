# Protocole de recette M0 (T-80) — à exécuter avec le promoteur

**Session planifiée : lundi 4 janvier 2027, journée complète**, tests en
déambulation (H10 porté). R0 (vérifications statiques) réalisé en avance ;
R1 à R5 exécutés le jour J selon le déroulé de `docs/ETAT.md`.

**Prérequis materiels** : appareil Android de test, ceinture **Polar H10
chargée et PORTÉE** par une personne (le contact électrodes est indispensable
pour produire des R-R et de l'ECG), APK installé. Prévoir :
- un créneau de ~1 h 30 pour R1/R2/R4/R5 ;
- une journée (≥ 6 h) pour R3, le H10 porté pendant une journée normale.

L'appareil n'a pas besoin d'être connecté au PC pendant les tests longs :
l'acquisition tourne en autonomie sur le téléphone (service en avant-plan).
Les fichiers sont récupérés ensuite (USB/MTP ou `adb pull`).

## R0. Vérifications statiques (sans matériel) — **FAIT le 28/12/2026**

- [x] `flutter analyze` sans erreur ; `flutter test` : 43/43.
- [x] Build **RELEASE** effectué, puis inspection de l'APK avec `aapt`
      (`aapt dump permissions app-release.apk`, outil faisant foi) :
      **aucune permission `android.permission.INTERNET`** (critère T-06 ✅).
      Méthode retenue pour les prochaines recettes : `aapt dump permissions`
      sur l'APK, plutôt que la lecture des manifests intermédiaires.
- [x] `aapt dump badging` : `sdkVersion 26` / `targetSdkVersion 34` (T-02 ✅),
      `versionName 0.1.0`, `versionCode 1`.
- [x] Permissions de l'APK release = liste du manifest principal, plus une
      permission **auto-générée par le plugin Gradle Android** :
      `fr.ifremmont.repepcompagnon.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`
      (requise par Android 14 pour les receivers enregistrés à l'exécution ;
      portée limitée à l'app, sans impact confidentialité). À mentionner à la
      revue d'architecture comme écart documenté par rapport à T-21.
- [x] Ressources embarquées (T-07) : polices Barlow et logo présents dans
      l'APK (`assets/flutter_assets/…`), aucune ressource réseau.

## R1. Appairage par numéro de série (T-22)

**Partiellement validé le 29/12/2026** (Xiaomi HyperOS, Android 16, H10 série
**6B39C52E**) : scan avec détection en direct, n° de série récupéré
automatiquement, connexion **stable après validation de l'appairage**, journal
des événements opérationnel. Restent à tester : secours manuel avec un
**mauvais** n° (message d'erreur explicite).

- [ ] Configurer la journée avec le **vrai n° de série** du H10 ; lancer le
      scan : le H10 doit être détecté (« Polar H10 … ») et connectable.
- [ ] **Validation de l'appairage système — point bloquant découvert le
      29/12/2026, à documenter dans la notice opérateur (M3)** : au premier
      appairage, Android affiche « Associer à Polar H10 … ? ». Toucher
      **« Associer » SANS cocher** « Autoriser l'accès à vos contacts et à
      l'historique de vos appels » (option système inutile : la permission
      CONTACTS est interdite par T-21). **Sans cette validation, la
      connexion expire (~15 s, status=8) puis se relance en boucle** —
      symptôme observé puis résolu le 29/12. Une aide à l'écran rappelle
      désormais cette consigne (écran État H10).
- [ ] Secours manuel : saisir un **mauvais** n° → message d'erreur explicite ;
      saisir le bon → connexion.
- [ ] L'événement de connexion est horodaté dans le journal (écran État H10).

## R2. Coexistence R-R continu + ECG fenêtré, 60 min (T-27) — point décisif

**Première fenêtre mesurée le 29/12/2026 (18:19:05 → 18:28:42, 9,6 min)** :
- ECG : **75 263 points à 130,4 points/s** (fréquence nominale ~130 Hz ✅),
  amplitudes -699 / +1258 µV plausibles, timestamps ms continus.
- R-R pendant la fenêtre : **0 trou > 2 s** ✅.
- R-R sur tout l'enregistrement (1 427 battements, ~20 min) : intervalles
  **583–1 023 ms, moyenne 820 ms, AUCUN > 1 500 ms → aucune perte de
  battement** ✅.
- **Artefact identifié** : 55 sauts de timestamps > 2 s hors fenêtre ECG,
  avec rr_ms toujours normal (~800 ms) → **artefact de reconstruction**
  (ancrage de chaque paquet BLE à son instant de réception), PAS une perte
  de données. **Action prévue avant le R3 du 4 janvier** : ancrage unique
  puis timing relatif capteur (supprime les sauts artificiels, améliore
  l'alignement a posteriori avec les flux PC).
- **Critère R2 sur cette fenêtre : REMPLI** (l'ECG ne dégrade pas le R-R).
  À confirmer sur 2 fenêtres supplémentaires (dont une écran éteint = R5).

**Bilan complet du bloc du 29/12/2026 (analyse par `tools/analyse_flux.py`)**:
- 2 fenêtres ECG : 9,6 min puis **17,4 min écran éteint**, toutes deux à
  **130,4 pts/s** → **R5 validé** (acquisition en arrière-plan).
- R-R sur 47 min : 3 415 battements, 424–1 190 ms, **0 perte réelle**.
- Trous > 2 s pendant les fenêtres ECG : 0 puis 2 — et comme **aucun rr_ms
  ne dépasse 1 500 ms**, ce sont des artefacts de timestamps, pas des
  pertes → **R2 validé en données réelles**.
- **Défaut d'horodatage quantifié** : 589 reculs de timestamps (max 1 118 ms),
  écart médian |delta − rr_ms| ~240 ms → **correction en cours** (ancrage
  unique + temps relatif capteur, classe `HorlogeRR`/`HorlogeECG` dans
  `lib/domain/reconstruction_temporelle.dart`) avant le R3 du 4 janvier.

- [ ] Démarrer l'acquisition R-R, puis enchaîner plusieurs fenêtres REPOS
      (ECG) sur **60 min au total**.
- [ ] **Critère** : **zéro perte de paquets R-R attribuable au stream ECG**.
      Méthode : relever les trous dans les timestamps R-R du CSV pendant et
      après les fenêtres ECG (un trou > ~2 × RR moyen = suspicion).
- [ ] **Décision à consigner** : plugin `polar` validé, **ou** activation du
      repli wrapper maison Kotlin (T-17) avec arbitrage documenté (priorité
      absolue au R-R ; l'ECG est exploratoire et abandonnable).

## R3. R-R continu ≥ 6 h avec coupure / relance (T-30/T-32)

- [ ] Démarrer l'acquisition le matin, laisser tourner **≥ 6 h** (H10 porté
      toute la journée).
- [ ] Provoquer une coupure : arrêt forcé de l'app, puis redémarrage de
      l'appareil (ou épuisement batterie en fin de test).
- [ ] Au relancement : bandeau « Redémarrage détecté » → **Reprendre la
      journée** → reprise dans les **mêmes fichiers**.
- [ ] **Critères** :
      - perte **≤ 5 s** de données autour de la coupure (comparer les
        timestamps R-R avant/après dans le CSV) ;
      - titre de fichier **non dupliqué**, ancienne données préservées ;
      - `EVENEMENT_COUPURE` journalisé ;
      - chrono **exact** après reprise (horloge murale, T-40).

## R4. Journal des déconnexions (T-24)

- [ ] Éloigner le H10 (ou retirer la ceinture) ~30 s, puis le rapprocher.
- [ ] **Critère** : déconnexion **et** reconnexion journalisées avec
      horodatage et durée ; reconnexion automatique (backoff ≤ 15 s,
      tentatives illimitées).

## R5. Écran éteint / Doze (T-28) — **VALIDÉ le 29/12/2026**

- [x] Fenêtre ECG de **17,4 min écran éteint** : 136 145 points à
      **130,4 pts/s** (fréquence nominale maintenue).
- [x] R-R continu pendant la même période (aucune perte réelle de battement).
- [x] Le service en avant-plan maintient l'acquisition sans l'écran.

## Consignation

Cocher les cases, **noter les mesures** (pertes constatées, durées, modèles
d'appareils et versions d'Android), committer ce fichier. La recette M0 n'est
validée que lorsque R1 à R5 sont mesurés et consignés. Toute anomalie :
entrée dans le journal + correction accompagnée d'un **test unitaire qui
reproduit le défaut** (non-régression, T-84).
