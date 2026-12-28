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

Déroulement proposé (à ajuster avec le promoteur le jour J) :
- **Matin (1 h 30)** : R1 appairage par n° de série → R2 coexistence R-R +
  ECG pendant 60 min (point décisif plugin `polar` vs wrapper) → R4
  déconnexions (naturelles en déambulation) → R5 écran éteint.
- **Journée (6 h)** : R3 acquisition R-R continu en déambulation, coupure
  provoquée en milieu de journée (arrêt forcé + redémarrage) puis reprise ;
  le PC peut être éteint pendant ce bloc, échanges par messages.
- **Fin de journée** : récupération des fichiers (adb pull), mesures,
  consignation dans `docs/recette-M0.md`, décision go/no-go pour M1.

Préparation côté promoteur avant lundi : H10 **chargé**, téléphone chargé +
**powerbank** (budget batterie, R3), dernière version de l'APK installée,
câble USB, noter le **n° de série du H10** (utile pour R1).

## En cours / bloqué

- **Build APK debug : RÉUSSI** (28/12/2026, 505 s, première compilation Gradle) :
  `build/app/outputs/flutter-apk/app-debug.apk`.
- **Installation sur l'appareil : contournement en cours (installation
  manuelle)**. Le `adb install` est refusé par HyperOS
  (`INSTALL_FAILED_USER_RESTRICTED`) : restriction Xiaomi exigeant SIM +
  compte Mi pour l'« installation via USB », y compris avec les options
  développeur activées (constaté le 28/12 sur Xiaomi HyperOS V816,
  Android 16). **Contournement appliqué** : APK poussé par `adb push` dans
  `/sdcard/Download/REPEPCompagnon-debug.apk` (le push n'est pas soumis à
  cette restriction) ; installation manuelle depuis le gestionnaire de
  fichiers du téléphone (autoriser « sources inconnues » pour l'app Fichiers).
  **Décision pour la procédure de déploiement (T-08, M3)** : retenir cette
  méthode manuelle — elle évite tout compte constructeur sur les appareils
  de dotation (conforme T-14) et ne nécessite pas de SIM. À documenter dans
  la notice opérateur.
- **Recette MATÉRIEL M0 (T-80) : BLOQUÉE** en attendant un créneau avec le
  H10 **porté** + l'appareil. H10 confirmé disponible par le promoteur ;
  créneaux à convenir (l'appareil n'a pas besoin d'être connecté en
  permanence — voir échange du 28/12). Protocole : `docs/recette-M0.md`.

## Prochaine action

1. **Action promoteur** : réinstaller l'APK mis à jour (mêmes étapes
   manuelles : Fichiers → Téléchargements → REPEPCompagnon-debug.apk), puis
   poursuivre les tests de navigation (écran État H10, écran Enregistrement)
   et me faire part de vos observations UI.
2. Vérification du lancement (UI, thème IFREMMONT, logo, écrans).
3. Avec le promoteur : planifier le créneau de recette M0 (R1 appairage,
   R2 coexistence 60 min, R3 test 6 h avec coupure, R4 déconnexions,
   R5 écran éteint).
4. Puis **M1** : machine à états complète, chronologie observateur, exports
   et marqueurs, import randomisation, alertes SVA.

## Repères techniques

- Tests : `flutter test` (43 tests) ; analyse : `flutter analyze`.
- Génération drift : `dart run build_runner build --delete-conflicting-outputs`.
- Build : `flutter build apk --debug` ; installation : `flutter install`.
- Structure : `lib/{core/theme, domain, data, ble, services, application, ui}` ;
  tests miroir dans `test/{domaine, data, integration}`.
