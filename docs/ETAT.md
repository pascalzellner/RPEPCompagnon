# État d'avancement — REPEP Compagnon

Dernière mise à jour : **2026-12-28** (session de lancement M0).

## Règle d'utilisation (continuité de session)

Ce fichier est le **point de reprise** en cas d'interruption (tokens épuisés,
extinction du PC, nouvelle session). Une nouvelle session lit ce fichier +
`PLAN-DE-TRAVAIL.md` + le dépôt Git, et repart de la rubrique « Prochaine
action ». Le mettre à jour à chaque étape significative.

## Fait

### Phase 0 (28/12/2026)

- Dépôt Git local + GitHub public `pascalzellner/RPEPCompagnon` : licence
  **PolyForm Noncommercial 1.0.0**, README (règles d'usage, versions
  officielles), `.gitignore` anti-secrets (keystore jamais commité).
- Squelette Flutter 3.38.7 / Dart 3.10.7, **Android uniquement**, package
  `fr.ifremmont.repepcompagnon`, version `0.1.0+1` (convention T-20).
- `minSdk 26`, `targetSdk 34` (T-02) ; portrait + `singleTask` (T-03) ;
  manifest à permissions en liste fermée (T-21), **sans INTERNET** dans le
  manifest principal (T-06).
- Charte IFREMMONT intégrée : jetons clair/sombre (`lib/core/theme/`),
  polices **Barlow / Barlow Condensed** en TTF + licences OFL
  (`assets/fonts/`), logo (`assets/images/ifremmont-logo.png`).
- Service en avant-plan `connectedDevice` Kotlin + `BootReceiver` +
  MethodChannel (T-19/T-32).
- Architecture Riverpod : providers injectables, notifier central (T-16).

### M0 — code et tests (28/12/2026)

- **Domaine pur** : Karvonen / seuil SVA 75 %, FC lissée 5 R-R (T-29),
  artefacts QC (T-55), horodatage **Europe/Paris forcé** résolution ms
  (T-04/T-62/T-63), formats et nommage du kit (T-61 à T-66), SHA-256 (T-65),
  `SessionState` sérialisable (T-78).
- **FluxCsvWriter crash-safe** : append-only, flush 5 s, tampon borné
  10 000 lignes avec overflow journalisé (T-30/T-31), UTF-8 sans BOM / LF.
- **H10Source** : `PolarH10Source` (scan flutter_blue_plus + flux plugin
  `polar` 7.10.1, choix n°1 acté) + `SimulatedH10Source` déterministe (T-79).
- **Persistance drift** (`SessionRow` + `JournalBleRow`) derrière des
  contrats injectables (implémentations Memo pour les tests).
- **Reprise après coupure** : réouverture en append dans les MÊMES fichiers,
  `EVENEMENT_COUPURE` journalisé, propriété bit à bit testée (T-32/T-78).
- **Crash handler** (T-33) : `log_crash_AAAA-MM-JJ.txt` sans donnée sujet.
- **Écrans** : accueil / À propos (version + smartphone_id, T-15/T-20),
  état H10 (T-23), enregistrement de test (chrono sur horloge murale T-40,
  FC lissée T-29, bouton REPOS ECG T-26).
- **Tests : 43/43 au vert** (`flutter test`), `flutter analyze` sans erreur
  (28/12/2026).
- **Lancement validé sur appareil réel** (28/12/2026, 20:10, Xiaomi Android 16) :
  installation manuelle OK, processus actif (`pidof`), aucun crash au logcat,
  capture d'écran inspectée : logo IFREMMONT sur cartouche blanc arrondi,
  thème clair, boutons orange `summit` + texte `on-summit`, polices **Barlow
  confirmées** (FontManifest.json de l'APK + rendu à pleine résolution).
- **Retour promoteur (28/12/2026, 20:23)** : mise à jour installée, lancement
  sans problème, **mode nuit opérationnel**, captures d'écran relues
  (accueil, État H10, Enregistrement). Suite à cette revue : références
  `[T-xx]` retirées de TOUS les écrans (État H10 et Enregistrement
  comprenaient encore « T-23 », « T-22 », « T-24 », « T-29 ») — règle
désormais : aucune référence d'exigence dans les textes visibles, elles
  restent dans les commentaires de code. APK reconstruit et repoussé ;
  analyze propre, 43/43 tests.

## Décisions et écarts documentés (à valider en revue d'architecture)

- **Riverpod épinglé 2.6.1** (API `Notifier` stable, maîtrise équipe) ;
  **drift épinglé 2.28.2** (drift 2.36+ exige Dart 3.11, indisponible avec
  Flutter 3.38) ; build_runner ^2.7.2.
- Dépendance **`timezone` ajoutée** (hors liste T-18) : indispensable pour
  forcer Europe/Paris (T-04), `intl` seul ne convertit pas les fuseaux.
- Permissions **BLUETOOTH / BLUETOOTH_ADMIN** (maxSdkVersion 30) ajoutées à
  la liste T-21 : indispensables au scan BLE sur Android ≤ 11 (minSdk 26).
- **INTERNET conservé dans les manifests debug/profile** (outillage Flutter :
  hot reload, VM service) ; ils ne sont jamais inclus dans l'APK release.
  T-06 est vérifié sur le build RELEASE à la recette (R0).
- **Horodatage des flux** (choix d'implémentation) : dernier échantillon du
  paquet ancré à l'instant de réception smartphone, précédents rekonstitués
  par les deltas relatifs du capteur. Précision absolue à valider en recette
  (comparaison R-R vs ECG sur une même fenêtre).
- **POST_NOTIFICATIONS** : demande runtime à ajouter en M1 (Android 13+).
- Dépendances **M1** restant à ajouter (choix figés T-18) : `vibration`,
  `audioplayers`, `audio_session`, `file_picker` (SAF randomisation).

## Rendez-vous recette M0 planifié

**Lundi 4 janvier 2027, journée complète** (promoteur disponible, tests en
déambulation avec le H10 porté — conditions proches du terrain, le BLE
travaillera réellement : pertes et reconnexions naturelles).

Déroulement convenu avec le promoteur (28/12/2026) :
- **Matin (1 h 30, téléphone CONNECTÉ au PC)** : R1 appairage par n° de
  série → R2 coexistence R-R + ECG pendant 60 min (point décisif plugin
  `polar` vs wrapper) → R4 déconnexions → R5 écran éteint. Vérifications
  faites avec le téléphone branché, l'agent guide pas à pas.
- **Journée (6 h)** : R3 acquisition R-R continu en déambulation, coupure
  provoquée en milieu de journée (arrêt forcé + redémarrage) puis reprise.
  **Guidage à distance via l'app Vibe sur le téléphone** (messages aux
  étapes clés : début, coupure de midi, fin) ; PC éteint possible pendant
  ce bloc, l'acquisition tourne en autonomie sur le téléphone.
- **Fin de journée** : téléphone reconnecté au PC, récupération des
  fichiers (adb pull), mesures, consignation dans `docs/recette-M0.md`,
  décision go/no-go pour M1.

Préparation côté promoteur avant lundi : H10 **chargé**, téléphone chargé +
**powerbank** (budget batterie, R3), dernière version de l'APK installée,
câble USB, noter le **n° de série du H10** (utile pour R1).

## État des chantiers (28-29/12/2026)

- **R1 + acquisition R-R réel : VALIDÉS le 29/12/2026** (Xiaomi Android 16,
  H10 série **6B39C52E**) : appairage système validé (« Associer » sans
  cocher les contacts), connexion stable, acquisition R-R continu avec
  **vraies données** (148 lignes en ~2 min, RR 812-859 ms ≈ 74 bpm,
  timestamps ms Europe/Paris, flush 5 s opérationnel). Fichier :
  `REPEP/2026-12-29/P01_2026-12-29/03_h10/P01_2026-12-29_rr.csv`.
- **Améliorations issues du terrain (29/12)** : pré-remplissage automatique
  du n° de série dans la configuration (capteur connecté/détecté) ; aide à
  l'écran pour la validation de l'appairage système ; consigne documentée
  dans `docs/recette-M0.md` (R1) et à reprendre dans la notice opérateur (M3).
- **Bugs corrigés le 29/12** (tests de non-régression ajoutés, T-84) :
  scan muet (filtre withKeywords + absence de retour live → scan sans
  filtre, détections en direct, repli SDK Polar) ; carte H10 invisible
  (largeur infinie des boutons dans ListTile.trailing + CrashHandler
  silencieux → thème corrigé, erreurs de nouveau visibles en debug) ;
  **chrono continuant après « Arrêter »** (durée désormais figée à l'arrêt,
  `dureeArretMs` + helper `DureeFormat` ; vérifié sur le terrain que
  l'arrêt réel fonctionnait : fichier stable à 3 661 lignes).
- **R0 (vérifications statiques de la recette M0) : FAIT** — build release
  OK ; `aapt dump permissions` sur l'APK release : **aucune permission
  INTERNET** (T-06 ✅) ; `sdkVersion 26` / `targetSdkVersion 34` (T-02 ✅) ;
  polices et logo embarqués (T-07 ✅). Détail dans `docs/recette-M0.md`.
- **Build APK debug : RÉUSSI** ; **installation manuelle RÉUSSIE** et
  **lancement validé** sur l'appareil (processus actif, aucun crash,
  captures relues par le promoteur, mode nuit opérationnel). Méthode retenue
  pour le déploiement (T-08, M3) : installation manuelle depuis les fichiers —
  `adb install` est refusé par HyperOS (restriction SIM + compte Mi), ce qui
  a l'avantage de respecter T-14 (aucun compte constructeur sur les appareils
  de dotation). À documenter dans la notice opérateur.
- **Permission auto-générée détectée au R0** :
  `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` (plugin Gradle Android,
  Android 14, portée limitée à l'app) — écart documenté à présenter à la
  revue d'architecture (liste T-21).
- **Recette MATÉRIEL M0 (T-80) : PLANNÉE le lundi 4 janvier 2027**
  (voir section « Rendez-vous » ci-dessus) — R1 à R5 à exécuter avec le
  H10 porté. Protocole : `docs/recette-M0.md`.

## Prochaine action

1. **Bilan du bloc du 29/12/2026 (session terminée le soir)** : R1 ✅,
   R2 ✅ (données réelles), R5 ✅ (17,4 min écran éteint) ; **R4 non fait**
   (l'utilisateur a arrêté avant de le valider). Acquisition arrêtée
   proprement à 19:02:32 — **3 661 lignes R-R préservées** sur le téléphone
   (`REPEP/2026-12-29/P01_2026-12-29/03_h10/`). APK avec correctif chrono
   poussé dans Téléchargements, **pas encore installé**. **Correctif
   horodatage (ancrage unique + temps relatif capteur, classes
   `HorlogeRR`/`HorlogeECG`) : À IMPLÉMENTER avant lundi** — c'est le
   prochain chantier technique.
2. **Décision du promoteur (28/12/2026)** : **M1 en attente** jusqu'à la
   recette ; ne pas avancer sur le M1 d'ici là.
3. **La veille (3 janvier)** : rappeler la préparation (H10 chargé,
   powerbank, n° de série noté — désormais pré-rempli dans l'app —, dernier
   APK installé, câble USB).
4. **Lundi 4 janvier (reprise convenu le 29/12 au soir)** : installer l'APK
   à jour (correctifs chrono + horodatage), courte vérification de
   monotonicité des timestamps avec `tools/analyse_flux.py`, **R4**
   (déconnexion 30 s puis reconnexion), puis **R3** (6 h en déambulation
   avec coupure et reprise). Guidage par messages via l'app Vibe sur le
   téléphone ; PC au début et à la fin.
5. **Fin de recette** : mesures, consignation dans `docs/recette-M0.md`,
   décision **go/no-go pour M1**.
6. Puis **M1** : machine à états complète, chronologie observateur, exports
   et marqueurs, import randomisation, alertes SVA.

## Repères techniques

- Tests : `flutter test` (43 tests) ; analyse : `flutter analyze`.
- Génération drift : `dart run build_runner build --delete-conflicting-outputs`.
- Build : `flutter build apk --debug` ; installation : `flutter install`.
- Structure : `lib/{core/theme, domain, data, ble, services, application, ui}` ;
  tests miroir dans `test/{domaine, data, integration}`.
