// Rifà le schermate del README con foto inventate:
//   flutter test tool/schermate.dart

import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:dashboard_fotografo/foto.dart';
import 'package:dashboard_fotografo/main.dart';
import 'package:dashboard_fotografo/stato.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double _terzo(double stop) => (stop * 3).round() / 3;

List<Foto> _inventate() {
  final caso = Random(7);
  double campana(double centro, double largo) =>
      centro + largo * sqrt(-2 * log(1 - caso.nextDouble())) * cos(2 * pi * caso.nextDouble());

  final foto = <Foto>[];
  void scatta(int quante, String macchina, String obiettivo, List<double> focali, double Function(double) apertura) {
    for (var i = 0; i < quante; i++) {
      // Gli estremi di uno zoom si usano più del centro.
      final focale = focali[min(caso.nextInt(focali.length + 3), focali.length - 1)];
      final massima = apertura(focale);
      final f = _terzo(2 * log(massima) / ln2 + (caso.nextDouble() < 0.5 ? 0 : campana(1, 0.8).abs()));
      // La luce della scena: all'aperto oppure al chiuso.
      final luce = caso.nextDouble() < 0.35 ? campana(12.5, 1.5) : campana(8, 2);
      final sicuro = log(focale * 1.5 * (0.6 + caso.nextDouble() * 2)) / ln2;
      final iso = max(f + sicuro - luce, campana(1.3, 0.8)).clamp(0.0, 7.0);
      final tempo = (luce + iso - f).clamp(3.0, 13.0);
      foto.add(
        Foto(
          percorso: '/foto/2026/DSCF${1000 + foto.length}.RAF',
          macchina: macchina,
          obiettivo: obiettivo,
          firma: 'Esempio',
          quando: '',
          focale: focale,
          crop: 1.5,
          diaframma: pow(2, f / 2).toDouble(),
          tempo: 1 / pow(2, _terzo(tempo)),
          iso: 100 * pow(2, _terzo(iso)).toDouble(),
        ),
      );
    }
  }

  scatta(1480, 'X-T5', 'XF 18-55mm f/2.8-4', [
    18,
    18,
    23,
    28,
    35,
    35,
    44,
    55,
  ], (x) => x < 24 ? 2.8 : (x < 40 ? 3.6 : 4));
  scatta(620, 'X-T5', 'XF 35mm f/1.4', [35], (_) => 1.4);
  scatta(410, 'X-T5', 'XF 70-300mm f/4-5.6', [70, 100, 135, 200, 300], (x) => x < 110 ? 4 : 5.6);
  scatta(530, 'X-E4', 'XF 35mm f/1.4', [35], (_) => 1.4);
  return foto;
}

void main() {
  testWidgets('schermate del README', (prova) async {
    final tela = GlobalKey();
    Future<void> carattere(String nome, List<String> file) async {
      final l = FontLoader(nome);
      for (final f in file) {
        l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
      }
      await l.load();
    }

    late Stato s;
    await prova.runAsync(() async {
      await carattere('Barlow', ['font/Barlow-400.ttf', 'font/Barlow-500.ttf', 'font/Barlow-600.ttf']);
      await carattere('BarlowSemiCondensed', ['font/BarlowSemiCondensed-600.ttf']);
      final flutter = Platform.environment['FLUTTER_ROOT']!;
      await carattere('MaterialIcons', ['$flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
      s = Stato(preferenze: File('${Directory.systemTemp.createTempSync('schermate').path}/p.json'));
    });
    s.foto = _inventate();
    s.scegliGruppi({});

    Future<void> salva(String nome, Size misura) async {
      prova.view
        ..devicePixelRatio = 1.5
        ..physicalSize = misura * 1.5;
      await prova.pumpAndSettle();
      await prova.runAsync(() async {
        final disegno = tela.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final immagine = await disegno.toImage(pixelRatio: 1.5);
        final png = await immagine.toByteData(format: ui.ImageByteFormat.png);
        File('docs/$nome.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
    }

    await prova.pumpWidget(RepaintBoundary(key: tela, child: App(s)));
    s
      ..vai(Via.macchine, macchina: 'X-T5')
      ..vai(Via.macchine, macchina: 'X-T5', obiettivo: 'XF 18-55mm f/2.8-4')
      ..cambiaScheda(3);
    await salva('iso', const Size(1280, 740));
    s
      ..vai(Via.macchine, macchina: 'X-T5')
      ..cambiaScheda(4);
    await salva('incroci', const Size(1280, 960));
  });
}
