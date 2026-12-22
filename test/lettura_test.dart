// Prove sui conti, senza foto vere.

import 'dart:io';

import 'package:dashboard_fotografo/foto.dart';
import 'package:dashboard_fotografo/grafici.dart';
import 'package:dashboard_fotografo/scale.dart';
import 'package:dashboard_fotografo/stato.dart';
import 'package:flutter_test/flutter_test.dart';

Foto foto({
  String nome = 'A.CR3',
  String macchina = 'M',
  String firma = 'io',
  String quando = '',
  double focale = 50,
  double crop = 1.6,
  double f = 5.6,
  double t = 1 / 125,
  double iso = 400,
}) => Foto(
  percorso: '/x/$nome',
  macchina: macchina,
  obiettivo: 'O',
  firma: firma,
  quando: quando,
  focale: focale,
  crop: crop,
  diaframma: f,
  tempo: t,
  iso: iso,
);

String punta(Dato d, Foto f, {int passo = 3, bool eq = false}) {
  final s = Scala(d, passo: passo, equivalente: eq);
  return s.nomi[s.indice(f)!];
}

void main() {
  test('ogni diaframma a terzi va alla sua punta', () {
    for (final f in [1.0, 1.4, 1.8, 2.8, 3.5, 4.0, 4.5, 5.0, 5.6, 6.3, 7.1, 8.0, 11.0, 16.0, 22.0]) {
      final nome = f == f.roundToDouble() ? '${f.round()}' : '$f';
      expect(punta(Dato.diaframma, foto(f: f)), 'f/$nome');
    }
  });
  test('ogni ISO e ogni tempo a terzi vanno alla loro punta', () {
    for (final i in [100, 125, 160, 200, 320, 500, 640, 1250, 3200, 10000, 12800, 32000, 51200]) {
      expect(punta(Dato.iso, foto(iso: i.toDouble())), '$i');
    }
    for (final d in [4, 5, 8, 10, 13, 15, 20, 30, 40, 60, 100, 125, 160, 200, 250, 500, 1000, 4000, 8000]) {
      expect(punta(Dato.tempo, foto(t: 1 / d)), '1/$d');
    }
    expect(punta(Dato.tempo, foto(t: 30)), '30s');
    expect(punta(Dato.tempo, foto(t: 1)), '1s');
  });
  test('stop interi e mezzi', () {
    expect(punta(Dato.diaframma, foto(f: 6.3), passo: 1), 'f/5.6');
    expect(punta(Dato.diaframma, foto(f: 5), passo: 2), 'f/4.8');
    expect(punta(Dato.iso, foto(iso: 125), passo: 1), '100');
  });
  test('18 mm su APS-C vale 28', () {
    expect(punta(Dato.focale, foto(focale: 18)), '18 mm');
    expect(punta(Dato.focale, foto(focale: 18), eq: true), '28 mm');
    expect(cropNominale(1.6161), 1.6);
    expect(cropNominale(0.999), 1);
  });
  test('nelle heatmap il diaframma passa a stop interi se le caselle sono troppe', () {
    expect(Heatmap.scala(Dato.diaframma, [foto(f: 1.8), foto(f: 8)]).nomi, contains('f/6.3'));
    expect(Heatmap.scala(Dato.diaframma, [foto(f: 1.4), foto(f: 16)]).nomi, isNot(contains('f/6.3')));
  });
  test('un dato assente non finisce in nessuna punta', () {
    expect(Scala(Dato.diaframma).indice(foto(f: 0)), isNull);
    expect(Conteggio(Dato.diaframma, [foto(f: 0)]).nomi, isEmpty);
  });
  test('il JPG che ha già il RAW conta una volta sola', () {
    const q = '2026:12:16 10:00:00';
    final r = senzaDoppioni([
      foto(nome: 'A.JPG', quando: q),
      foto(nome: 'A.CR3', quando: q),
      foto(nome: 'B.CR3', quando: q), // raffica: stesso secondo, altra foto
      foto(nome: 'C.JPG', quando: '2026:12:16 11:00:00'),
      foto(nome: 'D.JPG'),
    ]);
    expect([for (final f in r) f.nome], ['A.CR3', 'B.CR3', 'C.JPG', 'D.JPG']);
  });
  test('percentuali sempre con il numero', () {
    expect(quota(2982, 4200), '71% (2.982)');
    expect(quota(1, 1000), '<1% (1)');
  });

  final vere = Platform.environment['FOTO'];
  test('foto vere: gruppi, scelta e memoria', () async {
    final pref = File('${Directory.systemTemp.createTempSync('dash').path}/p.json');
    final s = Stato(preferenze: pref), orologio = Stopwatch()..start();
    await s.cambiaCartella(vere!);
    // ignore: avoid_print
    print(
      '${s.foto.length} foto, ${s.illeggibili.length} illeggibili, ${s.accese.length} accese, ${orologio.elapsedMilliseconds} ms',
    );
    for (final d in Dato.values) {
      final c = Conteggio(d, s.accese, equivalente: true);
      // ignore: avoid_print
      print(
        [
          for (var i = 0; i < c.nomi.length; i++)
            if (c.valori[i] > 0) '${c.nomi[i]}=${c.valori[i]}',
        ].join(' '),
      );
    }
    expect(s.daScegliere, isTrue);
    s.scegliGruppi(s.spenti);
    final dopo = Stato(preferenze: pref);
    await dopo.avvia();
    expect(dopo.daScegliere, isFalse);
    expect(dopo.accese.length, s.accese.length);
  }, skip: vere == null ? 'serve FOTO=cartella' : false);
}
