/// Écran d'accueil et « À propos » (T-15, T-20, charte IFREMMONT §1.1).
///
/// Charte : le logo IFREMMONT est posé sur un cartouche `surface` blanc
/// arrondi `radius-lg` (règle de la charte pour les fonds sombres ou les
/// photos, tant qu'une version négative n'existe pas) ; taille minimale
/// 96 px de large respectée ; ne jamais recolorer ni déformer le logo.
library;

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../application/providers.dart';
import '../core/theme/ifremmont_tokens.dart';
import 'etat_h10_page.dart';
import 'enregistrement_page.dart';

class AccueilPage extends ConsumerWidget {
  const AccueilPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeMode mode = ref.watch(themeModeProvider);
    final bool bootDetecte = ref.watch(bootDetecteProvider);
    final bool repriseDisponible =
        ref.watch(sessionAcquisitionProvider).repriseDisponible;

    return Scaffold(
      appBar: AppBar(
        title: const Text('REPEP Compagnon'),
        actions: <Widget>[
          // Bascule clair/sombre (T-10 : les deux thèmes doivent être
          // utilisables en tente, selon la luminosité).
          IconButton(
            tooltip: 'Basculer clair / sombre',
            icon: Icon(mode == ThemeMode.dark
                ? Icons.light_mode
                : Icons.dark_mode),
            onPressed: () {
              ref.read(themeModeProvider.notifier).state =
                  mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(IfremmontTokens.space4),
        children: <Widget>[
          Center(
            child: Container(
              // Cartouche blanc arrondi radius-lg (règle logo de la charte).
              padding: const EdgeInsets.all(IfremmontTokens.space6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius:
                    BorderRadius.circular(IfremmontTokens.radiusLg),
                border: Border.all(color: IfremmontTokens.lineClair),
              ),
              child: Image.asset(
                'assets/images/ifremmont-logo.png',
                height: 130,
              ),
            ),
          ),
          const SizedBox(height: IfremmontTokens.space4),
          Text(
            'REPEP Compagnon',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: IfremmontTokens.space2),
          const Text(
            'IFREMMONT — Étude REPEP · Aiguille du Midi, 3 842 m\n'
            'Enregistre, guide et exporte. Aucune analyse sur site.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14),
          ),
          const SizedBox(height: IfremmontTokens.space6),

          // --- À propos (T-15, T-20) -------------------------------------
          Card(
            child: Padding(
              padding: const EdgeInsets.all(IfremmontTokens.space4),
              child: FutureBuilder<(PackageInfo, AndroidDeviceInfo)>(
                future: _infosAppareil(),
                builder: (BuildContext context,
                    AsyncSnapshot<(PackageInfo, AndroidDeviceInfo)> snap) {
                  if (!snap.hasData) {
                    return const Text('Lecture des informations appareil…');
                  }
                  final PackageInfo package = snap.data!.$1;
                  final AndroidDeviceInfo android = snap.data!.$2;
                  // T-15 : modèle + ANDROID_ID tronqué, à recopier dans
                  // smartphone_id du 00_metadata.csv.
                  final String androidIdTronque = android.id.length > 8
                      ? android.id.substring(0, 8)
                      : android.id;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('À propos',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: IfremmontTokens.space2),
                      // T-20 : versionName affichée (app_version dans les
                      // métadonnées). Les références T-xx restent dans les
                      // commentaires de code, PAS dans l'UI terrain.
                      Text('Version : ${package.version}+${package.buildNumber}'),
                      // T-15 : modèle + ANDROID_ID tronqué, à recopier dans
                      // smartphone_id du 00_metadata.csv.
                      Text('Appareil : ${android.model} · $androidIdTronque'),
                      Text('Android : ${android.version.release}'
                          ' (API ${android.version.sdkInt})'),
                    ],
                  );
                },
              ),
            ),
          ),

          // --- Reprise après redémarrage (T-32) ---------------------------
          if (bootDetecte && repriseDisponible) ...<Widget>[
            const SizedBox(height: IfremmontTokens.space4),
            Card(
              color: IfremmontTokens.alertSoftClair,
              child: Padding(
                padding: const EdgeInsets.all(IfremmontTokens.space4),
                child: Column(
                  children: <Widget>[
                    const Text(
                      'Redémarrage de l\'appareil détecté. '
                      'Une session inachevée existe.',
                      style: TextStyle(fontSize: 18),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: IfremmontTokens.space3),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          final bool reprise = await ref
                              .read(sessionAcquisitionProvider.notifier)
                              .reprendreSession(coupureDetectee: true);
                          if (reprise && context.mounted) {
                            Navigator.of(context).push(MaterialPageRoute<void>(
                              builder: (_) => const EnregistrementPage(),
                            ));
                          }
                        },
                        child: const Text('Reprendre la journée'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: IfremmontTokens.space6),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const EtatH10Page(),
              )),
              child: const Text('Ouvrir l\'état H10'),
            ),
          ),
          const SizedBox(height: IfremmontTokens.space3),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const EnregistrementPage(),
              )),
              child: const Text('Enregistrement (test M0)'),
            ),
          ),
        ],
      ),
    );
  }

  /// Version de l'app (T-20) + informations appareil (T-15).
  static Future<(PackageInfo, AndroidDeviceInfo)> _infosAppareil() async {
    final PackageInfo package = await PackageInfo.fromPlatform();
    final AndroidDeviceInfo android =
        await DeviceInfoPlugin().androidInfo;
    return (package, android);
  }
}
