// Menu a sinistra: quali foto guardare.

import 'package:material_ui/material_ui.dart';

import 'finestre.dart';
import 'foto.dart';
import 'main.dart';
import 'scale.dart';
import 'stato.dart';
import 'tema.dart';

const _chiaro = Color(0xFFF1EDED), _spento = Color(0xFFB9B0B0);

class MenuLaterale extends StatelessWidget {
  const MenuLaterale(this.s, {super.key});
  final Stato s;

  @override
  Widget build(BuildContext context) {
    final foto = s.accese;
    final stileBottone = OutlinedButton.styleFrom(
      foregroundColor: _chiaro,
      side: const BorderSide(color: Color(0xFF5A5252)),
      minimumSize: const Size.fromHeight(42),
    );
    return Material(
      color: Theme.of(context).brightness == Brightness.light ? const Color(0xFF232121) : const Color(0xFF0D0C0C),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 22, 12, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 16),
              child: Text(
                'Dashboard del fotografo',
                style: Theme.of(context).textTheme.titleLarge!.copyWith(color: _chiaro),
              ),
            ),
            Expanded(
              child: ListView(
                children: [
                  _voce('Generale', Via.generale, n: foto.length),
                  ..._ramo('Macchine', Via.macchine, foto, (f) => f.macchina, (f) => f.obiettivo),
                  ..._ramo('Obiettivi', Via.obiettivi, foto, (f) => f.obiettivo, (f) => f.macchina),
                ],
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              style: stileBottone,
              onPressed: () => mostraSelettore(context, s),
              child: const Text('Scegli le foto'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              style: stileBottone,
              onPressed: s.leggendo ? null : () => scegliCartella(s),
              child: Text(s.leggendo ? 'Leggo le foto…' : 'Cambia cartella'),
            ),
          ],
        ),
      ),
    );
  }

  Iterable<Widget> _ramo(
    String titolo,
    Via via,
    List<Foto> foto,
    String Function(Foto) primo,
    String Function(Foto) secondo,
  ) sync* {
    final k = via == Via.macchine ? 'M' : 'O', macchine = via == Via.macchine;
    yield _voce(titolo, via, chiave: k);
    if (!s.aperti.contains(k)) return;
    for (final (x, n) in conta(foto, primo)) {
      yield _voce(x, via, n: n, livello: 1, chiave: '$k$x', macchina: macchine ? x : '', obiettivo: macchine ? '' : x);
      if (!s.aperti.contains('$k$x')) continue;
      for (final (y, m) in conta(foto.where((f) => primo(f) == x), secondo)) {
        yield _voce(y, via, n: m, livello: 2, macchina: macchine ? x : y, obiettivo: macchine ? y : x);
      }
    }
  }

  /// Senza [n] la voce è solo un titolo che si apre e si chiude.
  Widget _voce(
    String testo,
    Via via, {
    int? n,
    int livello = 0,
    String? chiave,
    String macchina = '',
    String obiettivo = '',
  }) {
    final attiva = n != null && s.via == via && s.macchina == macchina && s.obiettivo == obiettivo;
    final aperta = chiave != null && s.aperti.contains(chiave);
    return Padding(
      padding: EdgeInsets.only(left: livello * 13 + (livello > 1 ? 48 : 0), bottom: 2),
      child: Row(
        children: [
          if (chiave != null)
            IconButton(
              iconSize: 20,
              constraints: const BoxConstraints.tightFor(width: 32, height: 40),
              padding: EdgeInsets.zero,
              color: _spento,
              tooltip: '${aperta ? 'Chiudi' : 'Apri'} $testo',
              onPressed: () => s.apriChiudi(chiave),
              icon: Icon(aperta ? Icons.expand_more : Icons.chevron_right),
            ),
          Expanded(
            child: Semantics(
              selected: attiva,
              child: Material(
                color: attiva ? rossoMenu : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
                child: InkWell(
                  borderRadius: BorderRadius.circular(6),
                  hoverColor: Colors.white12,
                  onTap: n == null
                      ? () => s.apriChiudi(chiave!)
                      : () => s.vai(via, macchina: macchina, obiettivo: obiettivo),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 40),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            testo.replaceAll('/', '/\u2060'), // non va a capo dopo f/
                            style: TextStyle(
                              fontSize: 15,
                              height: 1.2,
                              color: _chiaro,
                              fontWeight: attiva ? FontWeight.w600 : FontWeight.w400,
                            ),
                          ),
                        ),
                        if (n != null)
                          Text(migliaia(n), style: TextStyle(fontSize: 13, color: attiva ? Colors.white : _spento)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
