/// Écran d'enregistrement de test du M0.
///
/// Permet de valider en plaine, avant la machine à états complète (M1) :
/// - la configuration de la journée (code sujet + n° de série H10) ;
/// - le démarrage/arrêt de l'acquisition R-R continu (T-25) ;
/// - le bouton REPOS de test qui bascule l'ECG fenêtré (T-26) ;
/// - le chrono basé sur l'HORLOGE MURALE (T-40) : il reste exact après une
///   reprise sur coupure, car il est recalculé à chaque affichage à partir
///   de l'horodatage de début persisté, jamais à partir de ticks accumulés ;
/// - la FC lissée des 5 derniers R-R (T-29), « — » si indisponible ;
/// - les compteurs d'écriture (lignes flushées / en tampon, T-30/T-31).
///
/// Les écrans de guidage utilisent l'échelle de texte majorée (T-10 >= 20 sp,
/// arbitrage documenté plan §1.1) et des cibles tactiles >= 64 dp (T-09).
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/providers.dart';
import '../application/session_acquisition_notifier.dart';
import '../core/theme/ifremmont_theme.dart';
import '../core/theme/ifremmont_tokens.dart';
import '../domain/duree.dart';

class EnregistrementPage extends ConsumerStatefulWidget {
  const EnregistrementPage({super.key});

  @override
  ConsumerState<EnregistrementPage> createState() =>
      _EnregistrementPageState();
}

class _EnregistrementPageState extends ConsumerState<EnregistrementPage> {
  final TextEditingController _controleurSujet = TextEditingController();
  final TextEditingController _controleurSerie = TextEditingController();
  Timer? _timerAffichage;

  @override
  void initState() {
    super.initState();
    // Rafraîchissement 1 Hz du chrono (T-69 : rafraîchissement UI réduit ;
    // le chrono est recalculé depuis l'horloge murale, T-40).
    _timerAffichage = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    // Suggestion promoteur (29/12/2026) : pré-remplir le n° de série avec
    // celui du capteur CONNECTÉ ou détecté au scan, plutôt que de le saisir
    // à la main (le numéro gravé sur le capteur est illisible).
    WidgetsBinding.instance.addPostFrameCallback((_) => _prefillSerie());
  }

  /// Pré-remplit le champ n° de série depuis l'état courant (capteur
  /// connecté, session existante, ou premier appareil détecté au scan).
  /// Ne remplace jamais une saisie utilisateur déjà présente.
  void _prefillSerie() {
    if (!mounted) return;
    final SessionAcquisitionState etat = ref.read(sessionAcquisitionProvider);
    final String? serie = etat.h10.numeroSerie ??
        etat.session.h10NumeroSerie ??
        (etat.appareilsTrouves.isNotEmpty
            ? etat.appareilsTrouves.first.numeroSerie
            : null);
    if (serie != null && serie.isNotEmpty && _controleurSerie.text.isEmpty) {
      _controleurSerie.text = serie;
    }
  }

  @override
  void dispose() {
    _timerAffichage?.cancel();
    _controleurSujet.dispose();
    _controleurSerie.dispose();
    super.dispose();
  }

  /// Texte du chrono :
  /// - pendant l'acquisition : durée recalculée depuis l'horloge murale
  ///   (T-40), exacte même après une reprise ;
  /// - après arrêt : durée FIGÉE enregistrée à l'arrêt (correctif du 29/12/2026,
  ///   le chrono continuait auparavant de tourner après « Arrêter »).
  String _texteChrono(SessionAcquisitionState etat) {
    if (etat.enregistrementActif && etat.debutAcquisition != null) {
      return DureeFormat.formatChrono(
          DateTime.now().difference(etat.debutAcquisition!));
    }
    if (etat.dureeArretMs > 0) {
      return '${DureeFormat.formatChronoMs(etat.dureeArretMs)} (arrêté)';
    }
    return '00:00:00';
  }

  @override
  Widget build(BuildContext context) {
    final SessionAcquisitionState etat = ref.watch(sessionAcquisitionProvider);
    final TextTheme texteGuidage = IfremmontTheme.guidageTextTheme(context);
    final SessionAcquisitionNotifier notifier =
        ref.read(sessionAcquisitionProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Enregistrement (test M0)')),
      body: ListView(
        padding: const EdgeInsets.all(IfremmontTokens.space4),
        children: <Widget>[
          // --- Configuration de la journée (si pas encore faite) ----------
          if (etat.session.codeSujet == null) ...<Widget>[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(IfremmontTokens.space4),
                child: Column(
                  children: <Widget>[
                    Text('Configuration de la journée',
                        style: texteGuidage.titleLarge),
                    const SizedBox(height: IfremmontTokens.space3),
                    TextField(
                      controller: _controleurSujet,
                      decoration: const InputDecoration(
                        labelText: 'Code sujet (S01-S24, P01-P04)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: IfremmontTokens.space3),
                    TextField(
                      controller: _controleurSerie,
                      decoration: const InputDecoration(
                        labelText: 'N° de série du H10',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: IfremmontTokens.space2),
                    const Text(
                      'Pré-rempli avec le capteur connecté ou détecté — modifiable.',
                      style: TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: IfremmontTokens.space3),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => notifier.configurerJournee(
                          codeSujet: _controleurSujet.text.trim().toUpperCase(),
                          h10NumeroSerie: _controleurSerie.text.trim(),
                        ),
                        child: const Text('Configurer la journée'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else ...<Widget>[
            // --- Chrono et FC (écran de guidage, T-10) ---------------------
            Card(
              child: Padding(
                padding: const EdgeInsets.all(IfremmontTokens.space4),
                child: Column(
                  children: <Widget>[
                    Text('Sujet ${etat.session.codeSujet}'
                        ' · ${etat.session.dateJour}',
                        style: texteGuidage.bodyMedium),
                    const SizedBox(height: IfremmontTokens.space3),
                    Text(
                      _texteChrono(etat),
                      style: texteGuidage.displayLarge,
                    ),
                    const SizedBox(height: IfremmontTokens.space3),
                    Text(
                      etat.fcLissee != null
                          ? 'FC ${etat.fcLissee} bpm'
                          : 'FC — bpm',
                      style: texteGuidage.displayMedium,
                    ),
                    Text(
                      'FC lissée sur les 5 derniers R-R ; '
                      '« — » si moins de 5 battements.',
                      style: Theme.of(context).textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: IfremmontTokens.space3),
                    Text(
                      'R-R : ${etat.h10.lignesEcritesRR} lignes · '
                      'ECG : ${etat.h10.lignesEcritesECG} lignes'
                      '${etat.ecgActif ? ' · ECG EN COURS (REPOS)' : ''}',
                      style: texteGuidage.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: IfremmontTokens.space4),

            // --- Commandes --------------------------------------------------
            if (!etat.enregistrementActif)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => notifier.demarrerAcquisition(),
                  child: const Text('Démarrer l\'enregistrement'),
                ),
              )
            else ...<Widget>[
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => notifier.basculerECG(),
                  child: Text(
                      etat.ecgActif ? 'Fin REPOS (arrêter ECG)' : 'REPOS (ECG)'),
                ),
              ),
              const SizedBox(height: IfremmontTokens.space3),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => notifier.arreterAcquisition(),
                  child: const Text('Arrêter l\'acquisition'),
                ),
              ),
            ],
          ],

          if (etat.messageErreur != null) ...<Widget>[
            const SizedBox(height: IfremmontTokens.space3),
            Text(
              etat.messageErreur!,
              style: const TextStyle(
                color: IfremmontTokens.alertClair,
                fontSize: 16,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
