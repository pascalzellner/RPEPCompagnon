"""Analyse des flux REPEP (RR + ECG) recuperes par adb pull.

Usage : python analyse.py <dossier_avec_rr.csv_et_ecg.csv>

Produits :
- fenetres ECG detectees (trou > 5 s), duree, points, frequence reelle ;
- continuite R-R : trous > 2 s au total et par fenetre ECG ;
- pertes reelles de battements : intervals rr_ms > 1500 ms ;
- qualite des timestamps : reculs (non monotonique) et ampleur.
"""
import sys
from datetime import datetime


def parse(ts):
    return datetime.strptime(ts, '%Y-%m-%d %H:%M:%S.%f')


def lire_csv(chemin):
    with open(chemin) as f:
        lignes = f.read().strip().split('\n')
    return [(parse(l.split(',')[0]), int(l.split(',')[1])) for l in lignes[1:]]


def main(dossier):
    ecg = lire_csv(dossier + '/ecg.csv')
    rr = lire_csv(dossier + '/rr.csv')

    # --- Fenetres ECG ---
    fenetres = []
    debut = 0
    for i in range(1, len(ecg)):
        if (ecg[i][0] - ecg[i - 1][0]).total_seconds() > 5:
            fenetres.append((debut, i - 1))
            debut = i
    fenetres.append((debut, len(ecg) - 1))
    print('ECG : %d points, %d fenetre(s)' % (len(ecg), len(fenetres)))
    bornes = []
    for k, (a, b) in enumerate(fenetres, 1):
        t0, t1 = ecg[a][0], ecg[b][0]
        n = b - a + 1
        d = (t1 - t0).total_seconds()
        bornes.append((t0, t1))
        internes = [(ecg[i][0] - ecg[i - 1][0]).total_seconds() * 1000
                    for i in range(a + 1, b + 1)]
        micro = len([x for x in internes if x > 20])
        print('  Fenetre %d : %s -> %s | %.1f s | %d pts | %.1f pts/s | micro-trous>20ms: %d (%.2f%%)'
              % (k, t0.time(), t1.time(), d, n, n / d if d > 0 else 0,
                 micro, 100 * micro / max(1, len(internes))))

    # --- RR ---
    vals = [r[1] for r in rr]
    print('\nRR : %d battements de %s a %s'
          % (len(rr), rr[0][0].time(), rr[-1][0].time()))
    print('RR_ms : min=%d max=%d moy=%.0f | >1500 ms (pertes reelles) : %d'
          % (min(vals), max(vals), sum(vals) / len(vals),
             len([v for v in vals if v > 1500])))

    gaps = [((rr[i][0] - rr[i - 1][0]).total_seconds() * 1000,
             rr[i - 1][0], rr[i][0], rr[i][1]) for i in range(1, len(rr))]
    trous = [g for g in gaps if g[0] > 2000]
    print('Trous de timestamps > 2 s : %d' % len(trous))
    for k, (a, b) in enumerate(bornes, 1):
        dans = [g for g in trous if a <= g[1] <= b]
        print('  dont pendant fenetre ECG %d : %d' % (k, len(dans)))
    hors = [g for g in trous
            if not any(a <= g[1] <= b for a, b in bornes)]
    print('  dont hors fenetres ECG : %d' % len(hors))

    neg = [g for g in gaps if g[0] < 0]
    if neg:
        print('Reculs de timestamps (non monotonique) : %d, ampleur max %.0f ms'
              % (len(neg), -min(g[0] for g in neg)))
    else:
        print('Reculs de timestamps : 0 (monotone)')

    # Verification de coherence : le delta entre deux battements consecutifs
    # doit etre proche du rr_ms du second (a la latence de paquet pres).
    ecarts = []
    for i in range(1, len(rr)):
        delta = (rr[i][0] - rr[i - 1][0]).total_seconds() * 1000
        ecarts.append(abs(delta - rr[i][1]))
    ecarts.sort(reverse=True)
    print('Ecart |delta_timestamps - rr_ms| : mediane ~%.0f ms, max %.0f ms'
          % (ecarts[len(ecarts) // 2], ecarts[0]))


if __name__ == '__main__':
    main(sys.argv[1] if len(sys.argv) > 1 else '.')
