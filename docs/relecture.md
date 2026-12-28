# Guide de relecture — REPEP Compagnon (jalon M0)

**Public** : promoteur (IFREMMONT) et relecteurs du CPP.
**Dépôt public** : <https://github.com/pascalzellner/RPEPCompagnon>
**Licence** : PolyForm Noncommercial 1.0.0 (voir `LICENSE.md`).

## Comment relire

Chaque fichier porte un en-tête expliquant **pourquoi** il existe et quelles
exigences `[T-xx]` du CDC technique il couvre. Les commentaires sont en
français et expliquent les règles métier et les choix d'implémentation.

**Ordre de lecture conseillé** :

1. `PLAN-DE-TRAVAIL.md` — plan validé, jalons et critères de recette.
2. `pubspec.yaml` — dépendances et versions épinglées (commentées).
3. `android/app/src/main/AndroidManifest.xml` — permissions (T-21), absence
   d'INTERNET (T-06), portrait/singleTask (T-03), service et receiver.
4. `lib/domain/` — règles pures, testables sans Android :
   - `karvonen.dart` : seuil SVA 75 %, FC lissée, artefacts QC ;
   - `horodatage.dart` : Europe/Paris forcé, formats ms ;
   - `formats_fichiers.dart` : nommage et canevas du kit ;
   - `session_state.dart` : état persisté, propriété bit à bit (T-78) ;
   - `empreinte.dart` : SHA-256 (T-65).
5. `lib/data/flux_csv_writer.dart` — écriture crash-safe (flush 5 s, tampon
   borné, append-only).
6. `lib/ble/` — `h10_source.dart` (contrat injectable T-79),
   `polar_h10_source.dart` (matériel réel), `simulated_h10_source.dart`
   (doublure de test déterministe).
7. `lib/application/session_acquisition_notifier.dart` — **le cœur** :
   acquisition, journal, persistance, reprise après coupure.
8. `lib/ui/` — écrans (charte IFREMMONT, cibles ≥ 64 dp, échelle majorée
   T-10 sur les écrans de guidage).
9. `android/app/src/main/kotlin/` — service en avant-plan, `BootReceiver`,
   `MainActivity` (MethodChannel).
10. `test/` — 43 tests ; les vecteurs attendus sont calculés à la main dans
    les commentaires (revue possible du calcul comme du code).

## Points de vigilance (sécurité / conformité)

- **T-06** : aucune permission `INTERNET` dans le manifest principal. Les
  manifests `src/debug` et `src/profile` en déclarent une **uniquement pour
  l'outillage Flutter** (hot reload) ; ils ne sont jamais inclus dans l'APK
  release — vérification prévue à la recette (R0 de `docs/recette-M0.md`).
- **T-05 / RGPD** : aucun champ nom/date de naissance ; codes sujet validés
  par expression régulière `^[SP][0-9]{2}$` ; rappel « jamais de nom » prévu
  à la saisie des commentaires (M1).
- **T-25** : aucune valeur R-R n'est filtrée à l'écriture ; aucun calcul
  statistique pendant l'enregistrement (seule la FC lissée d'affichage,
  T-29). Tous les critères sont calculés a posteriori.
- **Frontière PC figée** : pas de SpO₂, pas de décision de washout dans
  l'app ; les dossiers `01_oxymetre/` et `02_capture_usb/` ne sont pas créés.
- **T-30/T-32** : perte maximale ≤ 5 s par coupure (flush 5 s) ; reprise
  dans les mêmes fichiers en append, titre non dupliqué.
- **Charte IFREMMONT** : l'orange n'est jamais un texte sur fond clair ;
  texte des boutons `on-summit` (6,7:1) ; contrastes documentés dans
  `lib/core/theme/ifremmont_tokens.dart`.
- **Secrets** : `.gitignore` exclut keystores et fichiers de signature ;
  le keystore de release sera généré localement, jamais commité.

## État de validation (28/12/2026)

- `flutter analyze` : **sans erreur**.
- `flutter test` : **43/43 au vert** (domaine, writers, intégration simulée).
- **Recette matériel M0 (T-80) : À FAIRE** avec la ceinture Polar H10 —
  voir `docs/recette-M0.md`. Tant qu'elle n'est pas exécutée et consignée,
  le jalon M0 n'est **pas** déclaré validé.
