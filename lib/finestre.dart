// Le due finestre: l'elenco delle foto e la scelta di quali considerare.

import 'package:material_ui/material_ui.dart';

import 'foto.dart';
import 'scale.dart';
import 'stato.dart';
import 'tema.dart';

Future<void> mostraElenco(BuildContext context, String titolo, String dove, List<Foto> foto) =>
    showDialog(context: context, builder: (_) => _Elenco(titolo, dove, foto));

String _tempo(double t) => t == 0
    ? ''
    : t < 0.3
    ? '1/${(1 / t).round()}'
    : '${_numero(t)} s';
String _numero(double x) => x == x.roundToDouble() ? '${x.round()}' : x.toStringAsFixed(1);

typedef _Colonna = ({String nome, double larga, String Function(Foto) testo, Comparable<Object> Function(Foto) ordine});

final List<_Colonna> _colonne = [
  (nome: 'Foto', larga: 190, testo: (f) => f.nome, ordine: (f) => f.nome),
  (nome: 'Cartella', larga: 160, testo: (f) => f.cartella, ordine: (f) => f.cartella),
  (nome: 'Macchina', larga: 140, testo: (f) => f.macchina, ordine: (f) => f.macchina),
  (nome: 'Obiettivo', larga: 260, testo: (f) => f.obiettivo, ordine: (f) => f.obiettivo),
  (nome: 'Focale', larga: 90, testo: (f) => f.focale > 0 ? '${_numero(f.focale)} mm' : '', ordine: (f) => f.focale),
  (
    nome: 'Diaframma',
    larga: 115,
    testo: (f) => f.diaframma > 0 ? 'f/${_numero(f.diaframma)}' : '',
    ordine: (f) => f.diaframma,
  ),
  (nome: 'Tempo', larga: 90, testo: (f) => _tempo(f.tempo), ordine: (f) => f.tempo),
  (nome: 'ISO', larga: 80, testo: (f) => f.iso > 0 ? '${f.iso.round()}' : '', ordine: (f) => f.iso),
];

class _Elenco extends StatefulWidget {
  const _Elenco(this.titolo, this.dove, this.foto);
  final String titolo, dove;
  final List<Foto> foto;

  @override
  State<_Elenco> createState() => _ElencoState();
}

class _ElencoState extends State<_Elenco> {
  final _orizzontale = ScrollController(), _verticale = ScrollController();
  int _colonna = 0;
  bool _cresce = true;
  late List<Foto> _foto;

  @override
  void initState() {
    super.initState();
    _ordina();
  }

  @override
  void dispose() {
    _orizzontale.dispose();
    _verticale.dispose();
    super.dispose();
  }

  void _ordina() {
    final o = _colonne[_colonna].ordine;
    _foto = [...widget.foto]
      ..sort((a, b) {
        final x = o(a).compareTo(o(b));
        return (x != 0 ? x : a.nome.compareTo(b.nome)) * (_cresce ? 1 : -1);
      });
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme, tinte = Tinte.di(context);
    final larga = _colonne.fold(0.0, (s, c) => s + c.larga);
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.titolo, style: t.headlineMedium),
                        Text('${migliaia(_foto.length)} foto in ${widget.dove}', style: TextStyle(color: tinte.tenue)),
                      ],
                    ),
                  ),
                  OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Chiudi')),
                ],
              ),
              const SizedBox(height: 14),
              Expanded(
                child: Scrollbar(
                  controller: _orizzontale,
                  child: SingleChildScrollView(
                    controller: _orizzontale,
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: larga,
                      child: Column(
                        children: [
                          Row(
                            children: [
                              for (final (i, c) in _colonne.indexed)
                                SizedBox(
                                  width: c.larga,
                                  child: InkWell(
                                    onTap: () => setState(() {
                                      _cresce = i == _colonna ? !_cresce : true;
                                      _colonna = i;
                                      _ordina();
                                    }),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                      child: Row(
                                        children: [
                                          Text(
                                            c.nome,
                                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                                          ),
                                          if (i == _colonna)
                                            Icon(_cresce ? Icons.arrow_upward : Icons.arrow_downward, size: 15),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          Expanded(
                            child: SelectionArea(
                              child: ListView.builder(
                                controller: _verticale,
                                itemCount: _foto.length,
                                itemExtent: 36,
                                itemBuilder: (_, r) => DecoratedBox(
                                  decoration: BoxDecoration(
                                    border: Border(top: BorderSide(color: tinte.linea)),
                                  ),
                                  child: Row(
                                    children: [
                                      for (final (i, c) in _colonne.indexed)
                                        SizedBox(
                                          width: c.larga,
                                          child: Text(
                                            c.testo(_foto[r]),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: i == 0 ? FontWeight.w600 : FontWeight.w400,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Al primo avvio non si può chiudere senza confermare.
Future<void> mostraSelettore(BuildContext context, Stato s) => showDialog(
  context: context,
  barrierDismissible: !s.daScegliere,
  builder: (_) => PopScope(canPop: !s.daScegliere, child: _Selettore(s)),
);

class _Selettore extends StatefulWidget {
  const _Selettore(this.s);
  final Stato s;

  @override
  State<_Selettore> createState() => _SelettoreState();
}

class _SelettoreState extends State<_Selettore> {
  late final Set<String> _spenti = {
    for (final f in widget.s.foto)
      if (widget.s.spenti.contains(f.gruppo)) f.gruppo,
  };

  void _metti(Iterable<String> gruppi, bool accesi) =>
      setState(() => accesi ? _spenti.removeAll(gruppi) : _spenti.addAll(gruppi));

  @override
  Widget build(BuildContext context) {
    final foto = widget.s.foto, tinte = Tinte.di(context), tenue = TextStyle(color: tinte.tenue);
    final accese = foto.where((f) => !_spenti.contains(f.gruppo)).length;

    Widget riga(String testo, int n, bool? valore, ValueChanged<bool> cambia, {bool macchina = false}) => InkWell(
      onTap: () => cambia(valore != true),
      child: Padding(
        padding: EdgeInsets.only(left: macchina ? 0 : 28, right: 8),
        child: Row(
          children: [
            Checkbox(value: valore, tristate: valore == null, onChanged: (_) => cambia(valore != true)),
            Expanded(
              child: Text(testo, style: TextStyle(fontWeight: macchina ? FontWeight.w600 : FontWeight.w400)),
            ),
            Text(migliaia(n), style: tenue),
          ],
        ),
      ),
    );

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Quali foto considero?', style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 8),
              Text(
                'Le foto sono divise per macchina e firma. Quelle spente restano in memoria: le riaccendi quando vuoi.',
                style: tenue,
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final (m, n) in conta(foto, (f) => f.macchina))
                      Builder(
                        builder: (_) {
                          final firme = conta(foto.where((f) => f.macchina == m), (f) => f.firma);
                          final gruppi = [for (final (x, _) in firme) '$m|$x'],
                              su = gruppi.where((g) => !_spenti.contains(g)).length;
                          return Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              border: Border(top: BorderSide(color: tinte.linea)),
                            ),
                            child: Column(
                              children: [
                                riga(
                                  m,
                                  n,
                                  su == gruppi.length
                                      ? true
                                      : su == 0
                                      ? false
                                      : null,
                                  (v) => _metti(gruppi, v),
                                  macchina: true,
                                ),
                                for (final (x, k) in firme)
                                  riga(
                                    x.isEmpty ? 'Senza firma' : x,
                                    k,
                                    !_spenti.contains('$m|$x'),
                                    (v) => _metti(['$m|$x'], v),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
              Divider(color: tinte.linea),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      accese == 0
                          ? 'Accendi almeno un gruppo'
                          : '${migliaia(accese)} accese, ${migliaia(foto.length - accese)} spente',
                      style: tenue,
                    ),
                  ),
                  FilledButton(
                    onPressed: accese == 0
                        ? null
                        : () {
                            widget.s.scegliGruppi(_spenti);
                            Navigator.pop(context);
                          },
                    child: const Text('Conferma'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
