# RPEPCompagnon

Application Android compagne de l'**étude REPEP** (REmanence de la Pression Expiratoire Positive à l'Aiguille du Midi, 3 842 m).

**Promoteur : IFREMMONT** — Institut de Formation et de Recherche en Médecine de Montagne (<https://www.ifremmont.com>).

## À propos

Application Flutter/Android 100 % hors ligne remise aux volontaires de l'étude : enregistrement des intervalles R-R (ceinture Polar H10) et ECG fenêtré, guidage des séances PEP et des phases de la journée, chronologie temps réel et contrôle qualité. L'application **enregistre, guide et exporte** : aucune analyse n'est effectuée sur site, tous les critères sont calculés a posteriori.

**Aucune donnée de l'étude n'est présente dans ce dépôt** : les données restent sur les appareils de dotation, sans aucun transfert réseau.

Documents de référence : cahier des charges fonctionnel v0.2 et cahier des charges technique v0.1 (28/12/2026).

## Licence

Ce projet est publié sous **[PolyForm Noncommercial License 1.0.0](LICENSE.md)**.

En résumé (seul le texte de la licence fait foi) :

- **Autorisé** : consulter, utiliser, modifier et redistribuer le code à des fins **non commerciales** — y compris par les organismes de recherche publics, institutions éducatives et organisations de santé publique (relecture par le CPP, recherche collaborative).
- **Soumis à licence séparée** : tout usage **commercial**. Pour un usage commercial, contacter IFREMMONT.
- Le **nom et le logo IFREMMONT ne sont pas concédés** par cette licence et ne peuvent être utilisés sans autorisation écrite préalable.

## Versions officielles et usage dans l'étude

Seuls les **APK des releases taggées**, construits et signés par IFREMMONT, sont validés pour l'étude REPEP (numéro de version consigné dans les métadonnées de chaque journée). **Toute version modifiée ou recompilée par un tiers n'est pas validée** et ne doit pas être utilisée pour collecter des données dans le cadre de l'étude.

## Garantie

Logiciel de recherche fourni « en l'état », sans aucune garantie (voir section *No Liability* de la licence). Ce logiciel n'est pas un dispositif médical.

## Contributions

Les contributions externes sont soumises à **accord écrit préalable d'IFREMMONT**, afin de préserver l'intégrité du code validé dans le cadre de l'étude.

## Statut

Développement planifié par jalons (M0 à M3) selon un plan de travail validé le 28/12/2026.

- **Phase 0 et M0 (code)** : disponibles — squelette Flutter/Android, charte graphique IFREMMONT, acquisition H10 crash-safe (R-R continu, ECG fenêtré), persistance et reprise après coupure. `flutter analyze` sans erreur, **43 tests unitaires et d'intégration au vert** (28/12/2026).
- **Recette matériel M0** : à exécuter avec la ceinture Polar H10 (protocole dans `docs/recette-M0.md`) ; le jalon M0 n'est pas déclaré validé tant qu'elle n'est pas consignée.
- **Prochain jalon** : M1 (machine à états de guidage, chronologie observateur, exports et marqueurs, import de la randomisation, alerte SVA).

Guides : `docs/ETAT.md` (avancement et reprise de session), `docs/relecture.md` (ordre de lecture et points de vigilance), `docs/recette-M0.md` (recette matériel).
