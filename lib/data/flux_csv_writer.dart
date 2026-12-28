/// Écriture CSV « crash-safe » des flux (T-30, T-31, T-61, T-62, T-63).
///
/// Principes figés par le CDC-T :
/// - **append-only**, fichier ouvert UNE SEULE FOIS par jour (T-30) ; après
///   une coupure, on rouvre le MÊME fichier en append (T-32) — jamais de
///   réécriture, jamais de suffixe « final » ou « corrigé » (kit §1) ;
/// - **flush + fsync toutes les 5 s** et à chaque changement de phase :
///   après une coupure batterie, le fichier contient tout ce qui a été reçu
///   jusqu'au dernier flush (perte maximale ≤ 5 s par coupure, T-30) ;
/// - **tampon mémoire borné** (10 000 lignes, T-31) : si le disque est plus
///   lent que la réception (flash dégradée par le froid), les lignes les plus
///   anciennes sont écrites en priorité et un événement BUFFER_OVERFLOW est
///   journalisé — JAMAIS de perte silencieuse ;
/// - encodage UTF-8 sans BOM, fins de ligne **LF**, séparateur virgule,
///   titre unique sur la première ligne (T-61).
///
/// Note d'implémentation sur le « fsync » : [RandomAccessFile.flush] demande
/// au système d'écrire les données sur le support physique (fsync sur
/// POSIX/Android). Ce point est vérifié empiriquement à la recette M0
/// (coupure batterie réelle, voir docs/recette-M0.md).
library;

import 'dart:async';
import 'dart:io';

/// Signature du callback de journalisation des événements d'écriture
/// (overflow tampon, erreurs disque). Branché sur le journal H10.
typedef CallbackEvenementEcriture = void Function(String type, String detail);

class FluxCsvWriter {
  final File fichier;
  final String entete;

  /// Taille maximale du tampon mémoire en lignes (T-31 : 10 000).
  final int tailleTamponMax;

  /// Période de flush automatique (T-30 : 5 s).
  final Duration periodeFlush;

  final CallbackEvenementEcriture? surEvenement;

  RandomAccessFile? _raf;
  final List<String> _tampon = <String>[];
  Timer? _timer;
  int _lignesFlushees = 0;
  bool _overflowJournalise = false;
  bool _ferme = false;

  FluxCsvWriter._({
    required this.fichier,
    required this.entete,
    required this.tailleTamponMax,
    required this.periodeFlush,
    required RandomAccessFile raf,
    this.surEvenement,
  }) : _raf = raf;

  /// Ouvre (ou rouvre en append) le fichier de flux et démarre le flush
  /// périodique. Si le fichier est nouveau ou vide, écrit la ligne de titre.
  static Future<FluxCsvWriter> ouvrir({
    required File fichier,
    required String entete,
    int tailleTamponMax = 10000,
    Duration periodeFlush = const Duration(seconds: 5),
    CallbackEvenementEcriture? surEvenement,
  }) async {
    await fichier.parent.create(recursive: true);
    final bool nouveau = !await fichier.exists() || await fichier.length() == 0;
    // FileMode.append : on écrit TOUJOURS à la fin, y compris après une
    // reprise sur le fichier du jour (T-32).
    final RandomAccessFile raf = await fichier.open(mode: FileMode.append);
    final FluxCsvWriter writer = FluxCsvWriter._(
      fichier: fichier,
      entete: entete,
      tailleTamponMax: tailleTamponMax,
      periodeFlush: periodeFlush,
      raf: raf,
      surEvenement: surEvenement,
    );
    if (nouveau) {
      // Titre unique sur la première ligne (T-61).
      raf.writeStringSync('$entete\n');
      await raf.flush();
    }
    writer._demarrerFlushPeriodique();
    return writer;
  }

  void _demarrerFlushPeriodique() {
    _timer = Timer.periodic(periodeFlush, (_) {
      // Erreur disque : on journalise, on ne perd pas silencieusement (T-31).
      flush().catchError((Object e) {
        surEvenement?.call('ERREUR_DISQUE', e.toString());
      });
    });
  }

  /// Ajoute une ligne au tampon. Déclenche un flush prioritaire si le tampon
  /// est plein (T-31).
  Future<void> ajouter(String ligne) async {
    if (_ferme) {
      throw StateError('Écriture sur un writer fermé : ${fichier.path}');
    }
    if (_tampon.length >= tailleTamponMax) {
      // Le disque est plus lent que la réception : on vide d'abord les lignes
      // les plus anciennes (FIFO), puis on journalise l'overflow UNE fois.
      await flush();
      if (!_overflowJournalise) {
        _overflowJournalise = true;
        surEvenement?.call(
          'BUFFER_OVERFLOW',
          'Tampon de ${fichier.path} plein ($tailleTamponMax lignes) : '
          'flush prioritaire effectué.',
        );
      }
    }
    _tampon.add(ligne);
  }

  /// Écrit le tampon dans le fichier et force le flush système (T-30).
  /// Appelé aussi à chaque transition de phase par le notifier.
  Future<void> flush() async {
    final RandomAccessFile? raf = _raf;
    if (raf == null || _tampon.isEmpty) return;
    final List<String> lignes = List<String>.of(_tampon);
    _tampon.clear();
    try {
      // LF explicite (T-61), pas de retour chariot.
      await raf.writeString('${lignes.join('\n')}\n');
      await raf.flush();
      _lignesFlushees += lignes.length;
    } catch (e) {
      // En cas d'erreur, on REMET les lignes dans le tampon pour ne rien
      // perdre, et on journalise.
      _tampon.insertAll(0, lignes);
      surEvenement?.call('ERREUR_DISQUE', e.toString());
      rethrow;
    }
  }

  /// Nombre de lignes réellement écrites sur le support (flushées).
  int get lignesFlushees => _lignesFlushees;

  /// Nombre de lignes en attente dans le tampon.
  int get lignesEnTampon => _tampon.length;

  /// Flush final + fermeture du fichier. À utiliser à FIN_PARTICIPATION
  /// (M1) ou à l'arrêt de l'acquisition de test.
  Future<void> fermer() async {
    if (_ferme) return;
    _ferme = true;
    _timer?.cancel();
    await flush();
    await _raf?.close();
    _raf = null;
  }
}
