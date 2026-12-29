/// Écran d'état permanent du H10 (T-23) et appairage (T-22).
///
/// Affiche : connecté/déconnecté, pile H10 (%), qualité de contact des
/// électrodes (dernier battement < 5 s), débit R-R reçu, compteurs de lignes
/// écrites, cumul des déconnexions du jour, et les derniers événements du
/// journal. Accessible en un tap depuis l'accueil (T-23 : « accessible en un
/// tap depuis tout écran de guidage » — le guidage complet arrive en M1).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/providers.dart';
import '../application/session_acquisition_notifier.dart';
import '../core/theme/ifremmont_theme.dart';
import '../core/theme/ifremmont_tokens.dart';
import '../domain/horodatage.dart';
import '../domain/modeles.dart';

class EtatH10Page extends ConsumerStatefulWidget {
  const EtatH10Page({super.key});

  @override
  ConsumerState<EtatH10Page> createState() => _EtatH10PageState();
}

class _EtatH10PageState extends ConsumerState<EtatH10Page> {
  final TextEditingController _controleurSerie = TextEditingController();

  @override
  void dispose() {
    _controleurSerie.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final SessionAcquisitionState etat = ref.watch(sessionAcquisitionProvider);
    final EtatH10 h10 = etat.h10;
    final TextTheme texteGuidage = IfremmontTheme.guidageTextTheme(context);
    final bool connecte = h10.connexion == EtatConnexionH10.connecte;

    return Scaffold(
      appBar: AppBar(title: const Text('État H10')),
      body: ListView(
        padding: const EdgeInsets.all(IfremmontTokens.space4),
        children: <Widget>[
          // --- État de connexion -----------------------------------------
          Card(
            child: Padding(
              padding: const EdgeInsets.all(IfremmontTokens.space4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    connecte ? 'H10 CONNECTÉ' : 'H10 DÉCONNECTÉ',
                    style: texteGuidage.titleLarge?.copyWith(
                      color: connecte
                          ? IfremmontTokens.successClair
                          : IfremmontTokens.alertClair,
                    ),
                  ),
                  const SizedBox(height: IfremmontTokens.space3),
                  Text('N° de série : ${h10.numeroSerie ?? '—'}',
                      style: texteGuidage.bodyMedium),
                  Text('Pile : ${h10.pilePourcent != null ? '${h10.pilePourcent} %' : '—'}',
                      style: texteGuidage.bodyMedium),
                  Text(
                    'Contact électrodes : '
                    '${h10.contactBon(DateTime.now()) ? 'bon' : 'à vérifier'}',
                    // T-23 : le critère « dernier battement < 5 s » est dans
                    // le code (EtatH10.contactBon), pas dans l'UI terrain.
                    style: texteGuidage.bodyMedium,
                  ),
                  Text(
                    'Dernier battement : '
                    '${h10.dernierBattement != null ? Horodatage.isoSecondes(h10.dernierBattement!) : '—'}',
                    style: texteGuidage.bodyMedium,
                  ),
                  Text('Déconnexions du jour : ${h10.cumulDeconnexions}',
                      style: texteGuidage.bodyMedium),
                  Text('Lignes R-R écrites : ${h10.lignesEcritesRR}',
                      style: texteGuidage.bodyMedium),
                  Text('Lignes ECG écrites : ${h10.lignesEcritesECG}',
                      style: texteGuidage.bodyMedium),
                ],
              ),
            ),
          ),
          const SizedBox(height: IfremmontTokens.space4),

          // --- Appairage (T-22) -------------------------------------------
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () =>
                  ref.read(sessionAcquisitionProvider.notifier).scanner(),
              child: const Text('Rechercher les H10'),
            ),
          ),
          // Retour visuel PENDANT le scan (leçon du 29/12 : un scan muet
          // fait croire à un échec alors que la détection est en cours).
          if (h10.connexion == EtatConnexionH10.scanEnCours) ...<Widget>[
            const SizedBox(height: IfremmontTokens.space3),
            const LinearProgressIndicator(),
            const SizedBox(height: IfremmontTokens.space2),
            Text('Scan en cours… ${etat.appareilsTrouves.length} appareil(s) trouvé(s)',
                style: texteGuidage.bodyMedium),
          ],
          const SizedBox(height: IfremmontTokens.space3),
          ...etat.appareilsTrouves.map((H10Appareil a) => Card(
                child: ListTile(
                  title: Text(a.nomAdvertise),
                  subtitle: Text('Série ${a.numeroSerie} · RSSI ${a.rssi} dBm'),
                  trailing: OutlinedButton(
                    onPressed: () => ref
                        .read(sessionAcquisitionProvider.notifier)
                        .connecter(a.numeroSerie),
                    child: const Text('Connecter'),
                  ),
                ),
              )),
          const SizedBox(height: IfremmontTokens.space3),
          TextField(
            controller: _controleurSerie,
            decoration: const InputDecoration(
              labelText: 'N° de série H10 (secours manuel)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: IfremmontTokens.space2),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => ref
                  .read(sessionAcquisitionProvider.notifier)
                  .connecter(_controleurSerie.text.trim()),
              child: const Text('Connecter par n° de série'),
            ),
          ),

          const SizedBox(height: IfremmontTokens.space2),
          // Aide opérateur (leçon du 29/12/2026) : la validation de
          // l'appairage SYSTEME est un point bloquant si elle est manquée.
          const Text(
            'Premier appairage : si Android affiche « Associer à Polar H10… », '
            'toucher « Associer » SANS cocher l\'accès aux contacts. '
            'Sans validation, la connexion expire (~15 s) et se relance en boucle.',
            style: TextStyle(fontSize: 13),
          ),

          if (etat.messageErreur != null) ...<Widget>[
            const SizedBox(height: IfremmontTokens.space3),
            Text(
              etat.messageErreur!,
              style: TextStyle(
                color: IfremmontTokens.alertClair,
                fontSize: 16,
              ),
            ),
          ],

          const SizedBox(height: IfremmontTokens.space6),
          Text('Journal récent',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: IfremmontTokens.space2),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(IfremmontTokens.space3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: etat.journalRecent.isEmpty
                    ? <Widget>[const Text('Aucun événement pour l\'instant.')]
                    : etat.journalRecent
                        .take(10)
                        .map((String l) => Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 2),
                              child: Text(l,
                                  style: const TextStyle(fontSize: 13)),
                            ))
                        .toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
