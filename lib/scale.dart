// Le scale dei grafici: a quale punta va ogni foto.

import 'dart:math';

import 'foto.dart';

enum Dato {
  diaframma('Diaframma', 'diaframma'),
  focale('Focale', 'focale'),
  tempo('Tempi', 'tempo'),
  iso('ISO', 'ISO');

  const Dato(this.scheda, this.nome);

  /// Nome sulla scheda e nome dentro una frase.
  final String scheda, nome;

  double di(Foto f) => switch (this) {
    diaframma => f.diaframma,
    focale => f.focale,
    tempo => f.tempo,
    iso => f.iso,
  };
}

List<String> _l(String s) => s.split(' ');

final _a3 = _l('1 1.1 1.2 1.4 1.6 1.8 2 2.2 2.5 2.8 3.2 3.5 4 4.5 5 5.6 6.3 7.1 8 9 10 11 13 14 16 18 20 22 25 29 32');
final _a2 = _l('1 1.2 1.4 1.8 2 2.5 2.8 3.5 4 4.8 5.6 6.7 8 9.5 11 13 16 19 22 27 32');
final _i3 = _l(
  '100 125 160 200 250 320 400 500 640 800 1000 1250 1600 2000 2500 3200 4000 5000 6400 8000 '
  '10000 12800 16000 20000 25600 32000 40000 51200 64000 80000 102400',
);
final _i2 = _l(
  '100 140 200 280 400 560 800 1100 1600 2200 3200 4500 6400 9000 12800 18000 25600 36000 51200 72000 102400',
);
final _t3 = _l(
  '30s 25s 20s 15s 13s 10s 8s 6s 5s 4s 3.2s 2.5s 2s 1.6s 1.3s 1s 0.8s 0.6s 0.5s 0.4s 0.3s '
  '1/4 1/5 1/6 1/8 1/10 1/13 1/15 1/20 1/25 1/30 1/40 1/50 1/60 1/80 1/100 1/125 1/160 1/200 1/250 1/320 '
  '1/400 1/500 1/640 1/800 1/1000 1/1250 1/1600 1/2000 1/2500 1/3200 1/4000 1/5000 1/6400 1/8000 1/10000 1/12800 1/16000',
);
final _t2 = _l(
  '30s 20s 15s 10s 8s 6s 4s 3s 2s 1.5s 1s 0.7s 0.5s 0.3s 1/4 1/6 1/8 1/10 1/15 1/20 1/30 1/45 1/60 '
  '1/90 1/125 1/180 1/250 1/350 1/500 1/750 1/1000 1/1500 1/2000 1/3000 1/4000 1/6000 1/8000 1/12000 1/16000',
);

List<String> _interi(List<String> terzi) => [for (var i = 0; i < terzi.length; i += 3) terzi[i]];

const focaliReali = [10, 14, 18, 24, 35, 50, 70, 100, 150, 200, 300, 400, 600];
const focaliEquivalenti = [16, 20, 24, 28, 35, 50, 85, 105, 135, 200, 300, 400];

double _log2(double x) => log(x) / ln2;

int _vicina(double v, List<int> l) {
  var b = 0;
  for (var i = 1; i < l.length; i++) {
    if (log(v / l[i]).abs() < log(v / l[b]).abs()) b = i;
  }
  return b;
}

class Scala {
  Scala._(this.dato, this.nomi, this._indice);

  /// [passo] è il numero di punte per stop: 1, 2 o 3. Per la focale conta
  /// [equivalente], che la riporta al full frame.
  factory Scala(Dato dato, {int passo = 3, bool equivalente = false}) {
    List<String> scegli(List<String> terzi, List<String> mezzi) => switch (passo) {
      3 => terzi,
      2 => mezzi,
      _ => _interi(terzi),
    };
    switch (dato) {
      case Dato.diaframma:
        final n = [for (final x in scegli(_a3, _a2)) 'f/$x'];
        return Scala._(dato, n, (f) => (2 * passo * _log2(f.diaframma)).round());
      case Dato.iso:
        return Scala._(dato, scegli(_i3, _i2), (f) => (passo * _log2(f.iso / 100)).round());
      case Dato.tempo:
        return Scala._(dato, scegli(_t3, _t2), (f) => (passo * (5 - _log2(f.tempo))).round());
      case Dato.focale:
        final l = equivalente ? focaliEquivalenti : focaliReali;
        return Scala._(dato, [
          for (final x in l) '$x mm',
        ], (f) => _vicina(equivalente ? f.focale * f.crop : f.focale, l));
    }
  }

  final Dato dato;
  final List<String> nomi;
  final int Function(Foto) _indice;

  /// La punta di una foto, o null se la foto non contiene quel dato.
  int? indice(Foto f) => dato.di(f) > 0 ? _indice(f).clamp(0, nomi.length - 1) : null;
}

/// I conti per istogramma e radar, limitati all'intervallo da mostrare.
class Conteggio {
  Conteggio._(this.scala, this.primo, this.nomi, this.valori, this.totale);

  factory Conteggio(Dato dato, List<Foto> foto, {int passo = 3, bool equivalente = false}) {
    final scala = Scala(dato, passo: passo, equivalente: equivalente);
    final v = List.filled(scala.nomi.length, 0);
    for (final f in foto) {
      final i = scala.indice(f);
      if (i != null) v[i]++;
    }
    var a = v.indexWhere((x) => x > 0), b = v.lastIndexWhere((x) => x > 0);
    if (a < 0) return Conteggio._(scala, 0, const [], const [], 0);
    switch (dato) {
      case Dato.iso: // sempre da 100 a 51200, uguale per tutti
        a = 0;
        b = max(b, 9 * passo);
      case Dato.diaframma: // dall'apertura massima usata fino almeno a f/8
        b = max(b, 6 * passo);
      case Dato.focale:
        if (equivalente) {
          a = 0;
          b = v.length - 1;
        }
      case Dato.tempo:
        break;
    }
    if (dato == Dato.diaframma || dato == Dato.tempo) {
      while (b - a < 4) {
        if (a > 0) a--;
        if (b - a < 4 && b < v.length - 1) b++;
      }
    }
    return Conteggio._(scala, a, scala.nomi.sublist(a, b + 1), v.sublist(a, b + 1), foto.length);
  }

  final Scala scala;

  /// Posizione nella scala della prima punta mostrata.
  final int primo;
  final List<String> nomi;
  final List<int> valori;
  final int totale;

  int get massimo => valori.fold(1, max);
  String etichetta(int i) => '${nomi[i]}: ${quota(valori[i], totale)}';
}

String migliaia(int n) => '$n'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '.');

String percento(int n, int totale) {
  if (n == 0 || totale == 0) return '0%';
  final p = n / totale * 100;
  return p < 1 ? '<1%' : '${p.round()}%';
}

/// La percentuale ha sempre accanto il numero reale di foto.
String quota(int n, int totale) => '${percento(n, totale)} (${migliaia(n)})';

/// I gruppi con quante foto hanno, dal più numeroso.
List<(String, int)> conta(Iterable<Foto> foto, String Function(Foto) chiave) {
  final m = <String, int>{};
  for (final f in foto) {
    m.update(chiave(f), (n) => n + 1, ifAbsent: () => 1);
  }
  return [for (final e in m.entries) (e.key, e.value)]..sort((a, b) => b.$2 - a.$2);
}
