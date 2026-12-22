// La parte destra: titolo, menu orizzontale e contenuto della scheda.

import 'package:material_ui/material_ui.dart';

import 'finestre.dart';
import 'foto.dart';
import 'grafici.dart';
import 'scale.dart';
import 'stato.dart';
import 'tema.dart';

class Vista extends StatelessWidget {
  const Vista(this.s, {super.key});
  final Stato s;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme, n = s.scelte.length, tutte = s.accese.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(36, 24, 36, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.titolo, style: t.headlineLarge),
              const SizedBox(height: 4),
              Text(
                '${migliaia(n)} foto${n < tutte ? ', ${percento(n, tutte)} del totale' : ''}',
                style: t.bodyMedium!.copyWith(color: Tinte.di(context).tenue),
              ),
            ],
          ),
        ),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 36), child: _Schede(s)),
        Expanded(
          child: SingleChildScrollView(
            key: ValueKey((s.scheda, s.titolo)),
            padding: const EdgeInsets.fromLTRB(36, 20, 36, 40),
            child: SizedBox(
              width: double.infinity,
              child: s.scheda < Dato.values.length ? _SchedaDato(s, Dato.values[s.scheda]) : _DatiIncrociati(s),
            ),
          ),
        ),
      ],
    );
  }
}

class _Schede extends StatelessWidget {
  const _Schede(this.s);
  final Stato s;

  @override
  Widget build(BuildContext context) {
    final rosso = Theme.of(context).colorScheme.primary;
    final nomi = [for (final d in Dato.values) d.scheda, 'Dati incrociati'];
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Tinte.di(context).linea)),
      ),
      child: Wrap(
        spacing: 4,
        children: [
          for (final (i, nome) in nomi.indexed)
            Semantics(
              selected: i == s.scheda,
              child: InkWell(
                onTap: () => s.cambiaScheda(i),
                child: Container(
                  height: 46,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(width: 3, color: i == s.scheda ? rosso : Colors.transparent)),
                  ),
                  child: Text(
                    nome,
                    style: TextStyle(
                      fontWeight: i == s.scheda ? FontWeight.w600 : FontWeight.w500,
                      color: i == s.scheda ? rosso : null,
                    ),
                  ),
                ),
              ).stretto,
            ),
        ],
      ),
    );
  }
}

extension on Widget {
  Widget get stretto => IntrinsicWidth(child: this);
}

class Spunta extends StatelessWidget {
  const Spunta(this.testo, this.valore, this.cambia, {super.key});
  final String testo;
  final bool valore;
  final ValueChanged<bool> cambia;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(6),
    onTap: () => cambia(!valore),
    child: Padding(
      padding: const EdgeInsets.only(right: 10),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Checkbox(value: valore, onChanged: (v) => cambia(v!)),
          Text(testo),
        ],
      ),
    ),
  );
}

class _SchedaDato extends StatelessWidget {
  const _SchedaDato(this.s, this.dato);
  final Stato s;
  final Dato dato;

  @override
  Widget build(BuildContext context) {
    final foto = s.scelte, titolo = Theme.of(context).textTheme.titleLarge;
    final focale = dato == Dato.focale, eq = focale && s.equivalente;
    final c = Conteggio(dato, foto, passo: s.passo, equivalente: eq);
    final fisso = focale && _obiettivoFisso(foto);

    void apri(int i) {
      final prefisso = switch (dato) {
        Dato.iso => 'ISO ',
        Dato.tempo => 'Tempo ',
        _ => '',
      };
      mostraElenco(context, '$prefisso${c.nomi[i]}${eq ? ' equivalenti' : ''}', s.titolo, [
        for (final f in foto)
          if (c.scala.indice(f) == c.primo + i) f,
      ]);
    }

    final istogramma = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Istogramma', style: titolo),
        const SizedBox(height: 12),
        Istogramma(c, apri),
      ],
    );
    final radar = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Radar', style: titolo),
        const SizedBox(height: 12),
        if (fisso || c.nomi.length < 3)
          Text('Con una o due focali il radar non serve.', style: TextStyle(color: Tinte.di(context).tenue))
        else
          Radar(
            c,
            apri,
            centroLargo: s.centroLargo,
            raggio: focale ? 180 : const [0, 135, 185, 235][s.passo].toDouble(),
          ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 18,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (focale)
              _selettore([(false, 'Reale'), (true, 'Equivalente')], s.equivalente, (v) => s.equivalente = v)
            else
              _selettore([(1, '1 stop'), (2, '1/2 stop'), (3, '1/3 di stop')], s.passo, s.cambiaPasso),
            Spunta('Centro allargato', s.centroLargo, s.cambiaCentro),
          ],
        ),
        const SizedBox(height: 18),
        if (c.nomi.isEmpty)
          Text('Queste foto non contengono il dato: ${dato.nome}.')
        else
          LayoutBuilder(
            builder: (_, v) => v.maxWidth < 860
                ? Column(children: [istogramma, const SizedBox(height: 32), radar])
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: istogramma),
                      const SizedBox(width: 40),
                      Expanded(child: radar),
                    ],
                  ),
          ),
      ],
    );
  }

  Widget _selettore<T extends Object>(List<(T, String)> voci, T attuale, ValueChanged<T> cambia) => SegmentedButton<T>(
    showSelectedIcon: false,
    segments: [for (final (v, t) in voci) ButtonSegment(value: v, label: Text(t))],
    selected: {attuale},
    onSelectionChanged: (x) => cambia(x.first),
  );
}

bool _obiettivoFisso(List<Foto> foto) => {for (final f in foto) f.focale}.length == 1;

class _DatiIncrociati extends StatelessWidget {
  const _DatiIncrociati(this.s);
  final Stato s;

  @override
  Widget build(BuildContext context) {
    final foto = s.scelte, tinte = Tinte.di(context), fisso = _obiettivoFisso(foto);
    final quali = [
      for (final (i, c) in incroci.indexed)
        if (s.heatmap.contains(i) && !(fisso && c.$1 == Dato.focale)) c,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: s.apriMatita,
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text('Scegli le heatmap'),
            ),
            Text(
              '${quali.length} su 6${fisso ? '. Obiettivo fisso: gli incroci con la focale non servono' : ''}',
              style: TextStyle(color: tinte.tenue),
            ),
          ],
        ),
        if (s.matita)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: tinte.fondo, borderRadius: BorderRadius.circular(8)),
            child: Wrap(
              spacing: 14,
              children: [
                for (final (i, c) in incroci.indexed)
                  SizedBox(
                    width: 215,
                    child: Spunta(nomeIncrocio(c), s.heatmap.contains(i), (_) => s.cambiaHeatmap(i)),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 22),
        if (quali.isEmpty) const Text('Nessuna heatmap da mostrare. Accendine una con la matita.'),
        LayoutBuilder(
          builder: (_, v) {
            // Due per riga, quella che avanza al centro; una sola a tutta larghezza.
            final due = quali.length > 1 && v.maxWidth >= 820;
            return SizedBox(
              width: v.maxWidth,
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 32,
                runSpacing: 28,
                children: [
                  for (final c in quali)
                    SizedBox(
                      width: due ? (v.maxWidth - 33) / 2 : v.maxWidth,
                      child: Heatmap(c, foto, (titolo, elenco) => mostraElenco(context, titolo, s.titolo, elenco)),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
