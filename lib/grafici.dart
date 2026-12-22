// Istogramma, radar e heatmap. Ogni valore si può cliccare.

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'foto.dart';
import 'scale.dart';
import 'stato.dart';
import 'tema.dart';

void _scrivi(Canvas c, String t, Offset centro, Color colore, {double corpo = 14}) {
  final p = TextPainter(
    text: TextSpan(
      text: t,
      style: TextStyle(fontFamily: 'Barlow', fontSize: corpo, color: colore),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  p.paint(c, centro - Offset(p.width / 2, p.height / 2));
}

String _corto(String nome) => nome.replaceFirst(' mm', '');

/// Un disegno che sa quale valore sta sotto il mouse: lo evidenzia, ne scrive
/// l'etichetta e al clic apre le foto.
class _Cliccabile extends StatefulWidget {
  const _Cliccabile(this.c, this.apri, {required this.altezza, required this.trova, required this.disegna});
  final Conteggio c;
  final ValueChanged<int> apri;
  final double altezza;
  final int? Function(Offset, Size) trova;
  final CustomPainter Function(int? sotto) disegna;

  @override
  State<_Cliccabile> createState() => _CliccabileState();
}

class _CliccabileState extends State<_Cliccabile> {
  int? _sotto;
  Offset _mouse = Offset.zero;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, v) {
      final misura = Size(v.maxWidth, widget.altezza), c = widget.c;
      final i = _sotto != null && _sotto! < c.nomi.length ? _sotto : null;
      final pieno = i != null && c.valori[i] > 0;
      return Semantics(
        label: [
          for (var j = 0; j < c.nomi.length; j++)
            if (c.valori[j] > 0) c.etichetta(j),
        ].join(', '),
        child: MouseRegion(
          cursor: pieno ? SystemMouseCursors.click : MouseCursor.defer,
          onHover: (e) => setState(() {
            _mouse = e.localPosition;
            _sotto = widget.trova(_mouse, misura);
          }),
          onExit: (_) => setState(() => _sotto = null),
          child: GestureDetector(
            onTapUp: (e) {
              final j = widget.trova(e.localPosition, misura);
              if (j != null && c.valori[j] > 0) widget.apri(j);
            },
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                CustomPaint(size: misura, painter: widget.disegna(i)),
                if (i != null)
                  Positioned(
                    left: min(_mouse.dx + 14, max(0, misura.width - 170)),
                    top: max(0, _mouse.dy - 40),
                    child: IgnorePointer(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.onSurface,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          c.etichetta(i),
                          style: TextStyle(fontSize: 14, color: Theme.of(context).colorScheme.surface),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class Istogramma extends StatelessWidget {
  const Istogramma(this.c, this.apri, {super.key});
  final Conteggio c;
  final ValueChanged<int> apri;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).colorScheme, tenue = Tinte.di(context).tenue;
    return _Cliccabile(
      c,
      apri,
      altezza: 330,
      trova: (p, m) => (p.dx / m.width * c.nomi.length).floor().clamp(0, c.nomi.length - 1),
      disegna: (i) => _PittoreIstogramma(c, i, t.primary, t.onSurface, tenue),
    );
  }
}

class _PittoreIstogramma extends CustomPainter {
  _PittoreIstogramma(this.c, this.sotto, this.rosso, this.testo, this.tenue);
  final Conteggio c;
  final int? sotto;
  final Color rosso, testo, tenue;

  @override
  void paint(Canvas canvas, Size m) {
    final largo = m.width / c.nomi.length, spazio = largo >= 48, base = m.height - 58, alto = base - 26;
    for (var i = 0; i < c.nomi.length; i++) {
      final x = (i + 0.5) * largo, h = c.valori[i] / c.massimo * alto, w = min(48.0, largo - 3);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(x - w / 2, base - h, w, h),
          topLeft: Radius.circular(min(4, h)),
          topRight: Radius.circular(min(4, h)),
        ),
        Paint()..color = i == sotto ? rosso.withValues(alpha: 0.7) : rosso,
      );
      final nome = _corto(c.nomi[i]);
      if (spazio) {
        _scrivi(canvas, percento(c.valori[i], c.totale), Offset(x, base - h - 13), testo);
        _scrivi(canvas, nome, Offset(x, base + 14), testo);
        _scrivi(canvas, '(${migliaia(c.valori[i])})', Offset(x, base + 34), tenue, corpo: 13);
      } else {
        final p = TextPainter(
          text: TextSpan(
            text: nome,
            style: TextStyle(fontFamily: 'Barlow', fontSize: 13, color: i == sotto ? testo : tenue),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        canvas
          ..save()
          ..translate(x + 4, base + 6)
          ..rotate(-pi / 3);
        p.paint(canvas, Offset(-p.width, -p.height / 2 + 2));
        canvas.restore();
      }
    }
    canvas.drawLine(Offset(0, base), Offset(m.width, base), Paint()..color = tenue);
  }

  @override
  bool shouldRepaint(_PittoreIstogramma v) => v.c != c || v.sotto != sotto || v.testo != testo;
}

class Radar extends StatelessWidget {
  const Radar(this.c, this.apri, {required this.centroLargo, required this.raggio, super.key});
  final Conteggio c;
  final ValueChanged<int> apri;
  final bool centroLargo;

  /// Cresce con il dettaglio della scala.
  final double raggio;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).colorScheme, tinte = Tinte.di(context);
    return LayoutBuilder(
      builder: (_, v) {
        final g = _Geometria(c, min(raggio, v.maxWidth / 2 - 46), centroLargo, v.maxWidth);
        return _Cliccabile(
          c,
          apri,
          altezza: g.raggio * 2 + 72,
          trova: (p, _) => g.trova(p),
          disegna: (i) => _PittoreRadar(g, i, t.primary, t.onSurface, tinte.linea),
        );
      },
    );
  }
}

class _Geometria {
  _Geometria(this.c, this.raggio, this.centroLargo, double larghezza) : centro = Offset(larghezza / 2, raggio + 36);
  final Conteggio c;
  final double raggio;
  final bool centroLargo;
  final Offset centro;

  /// Con il centro allargato la distanza va in radice quadrata: i valori
  /// piccoli si vedono, le percentuali scritte restano quelle vere.
  double distanza(double quota) => raggio * (centroLargo ? sqrt(quota) : quota);

  Offset punto(int i, double r) => centro + Offset.fromDirection(i / c.nomi.length * 2 * pi - pi / 2, r);
  Offset valore(int i) => punto(i, distanza(c.valori[i] / c.massimo));
  Offset nome(int i) => punto(i, raggio + 21);

  int? trova(Offset p) {
    int? migliore;
    var d = 16.0;
    for (var i = 0; i < c.nomi.length; i++) {
      // un pallino al centro (zero foto) non deve coprire gli altri
      final x = min(c.valori[i] > 0 ? (valore(i) - p).distance : d, (nome(i) - p).distance);
      if (x < d) {
        d = x;
        migliore = i;
      }
    }
    return migliore;
  }
}

class _PittoreRadar extends CustomPainter {
  _PittoreRadar(this.g, this.sotto, this.rosso, this.testo, this.linea);
  final _Geometria g;
  final int? sotto;
  final Color rosso, testo, linea;

  @override
  void paint(Canvas canvas, Size m) {
    final n = g.c.nomi.length;
    final griglia = Paint()
      ..color = linea
      ..style = PaintingStyle.stroke;
    Path poligono(Offset Function(int) f) => Path()..addPolygon([for (var i = 0; i < n; i++) f(i)], true);
    for (final q in const [0.25, 0.5, 0.75, 1.0]) {
      canvas.drawPath(poligono((i) => g.punto(i, g.distanza(q))), griglia);
    }
    for (var i = 0; i < n; i++) {
      canvas.drawLine(g.centro, g.punto(i, g.raggio), griglia);
    }
    final forma = poligono(g.valore);
    canvas.drawPath(forma, Paint()..color = rosso.withValues(alpha: 0.2));
    canvas.drawPath(
      forma,
      Paint()
        ..color = rosso
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
    // Se i nomi non ci stanno tutti se ne scrive uno ogni tanto.
    final salto = (32 / (2 * pi * (g.raggio + 21) / n)).ceil();
    for (var i = 0; i < n; i++) {
      if (g.c.valori[i] > 0) canvas.drawCircle(g.valore(i), i == sotto ? 8 : 5, Paint()..color = rosso);
      if (i % salto == 0) _scrivi(canvas, _corto(g.c.nomi[i]), g.nome(i), testo);
    }
  }

  @override
  bool shouldRepaint(_PittoreRadar v) =>
      v.g.c != g.c ||
      v.sotto != sotto ||
      v.g.centroLargo != g.centroLargo ||
      v.g.raggio != g.raggio ||
      v.testo != testo;
}

class Heatmap extends StatelessWidget {
  const Heatmap(this.incrocio, this.foto, this.apri, {super.key});
  final (Dato, Dato) incrocio;
  final List<Foto> foto;
  final void Function(String titolo, List<Foto> elenco) apri;

  /// ISO e tempi vanno a stop interi, il diaframma a terzi finché ci sta: con
  /// più di 14 punte le caselle sarebbero troppo strette per i numeri.
  static Scala scala(Dato d, List<Foto> foto) {
    if (d != Dato.diaframma) return Scala(d, passo: 1);
    final terzi = Scala(d), punte = foto.map(terzi.indice).nonNulls;
    return punte.isNotEmpty && punte.reduce(max) - punte.reduce(min) >= 14 ? Scala(d, passo: 1) : terzi;
  }

  @override
  Widget build(BuildContext context) {
    final tinte = Tinte.di(context), tema = Theme.of(context), t = tema.colorScheme;
    final righe = scala(incrocio.$1, foto), colonne = scala(incrocio.$2, foto), celle = <(int, int), List<Foto>>{};
    for (final f in foto) {
      final y = righe.indice(f), x = colonne.indice(f);
      if (y != null && x != null) (celle[(y, x)] ??= []).add(f);
    }
    final titolo = Text(nomeIncrocio(incrocio), style: tema.textTheme.titleLarge);
    if (celle.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [titolo, const Text('Dati mancanti in queste foto.')],
      );
    }
    final ys = celle.keys.map((k) => k.$1), xs = celle.keys.map((k) => k.$2);
    final y0 = ys.reduce(min), y1 = ys.reduce(max), x0 = xs.reduce(min), x1 = xs.reduce(max);
    final massimo = celle.values.map((l) => l.length).reduce(max), stile = TextStyle(fontSize: 13, color: tinte.tenue);

    Widget cella(int y, int x) {
      final l = celle[(y, x)];
      final forma = BorderRadius.circular(3);
      if (l == null) {
        return Container(
          height: 34,
          decoration: BoxDecoration(color: tinte.fondo, borderRadius: forma),
        );
      }
      final q = sqrt(l.length / massimo);
      final nome = '${righe.nomi[y]}, ${incrocio.$2 == Dato.iso ? 'ISO ' : ''}${colonne.nomi[x]}';
      return Tooltip(
        message: '$nome: ${quota(l.length, foto.length)}',
        child: Material(
          color: Color.lerp(t.surface, t.primary, 0.12 + 0.88 * q),
          borderRadius: forma,
          child: InkWell(
            borderRadius: forma,
            onTap: () => apri(nome, l),
            child: SizedBox(
              height: 34,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${l.length}',
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(fontSize: 13, color: q > 0.72 ? t.onPrimary : t.onSurface),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        titolo,
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const SizedBox(width: 60),
            for (var x = x0; x <= x1; x++)
              Expanded(
                child: Center(
                  child: RotatedBox(quarterTurns: 3, child: Text(colonne.nomi[x], style: stile)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        for (var y = y0; y <= y1; y++)
          Row(
            children: [
              SizedBox(width: 60, child: Text(righe.nomi[y], style: stile)),
              for (var x = x0; x <= x1; x++)
                Expanded(
                  child: Padding(padding: const EdgeInsets.all(1), child: cella(y, x)),
                ),
            ],
          ),
      ],
    );
  }
}
