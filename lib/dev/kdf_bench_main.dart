// Essai E-2 (IMPLEMENTATION_PLAN.md) : durée de la dérivation de clé de la
// sauvegarde sur téléphone, avant de figer ADR-0013. Outil de développement,
// jamais livré (D-12).
import 'package:cryptography/cryptography.dart';
import 'package:flutter/widgets.dart';

void main() => runApp(const _Bench());

class _Bench extends StatefulWidget {
  const _Bench();

  @override
  State<_Bench> createState() => _BenchState();
}

class _BenchState extends State<_Bench> {
  final _lines = <String>['Essai E-2…'];

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _measure(String label, KdfAlgorithm kdf) async {
    final salt = List<int>.generate(16, (i) => i);
    final watch = Stopwatch()..start();
    await kdf.deriveKeyFromPassword(
      password: 'mangue pirogue soleil',
      nonce: salt,
    );
    watch.stop();
    final line = '$label : ${watch.elapsedMilliseconds} ms';
    debugPrint('E2 $line');
    setState(() => _lines.add(line));
  }

  Future<void> _run() async {
    await Future<void>.delayed(const Duration(seconds: 1));
    await _measure(
      'Argon2id m=19 Mio t=2 p=1',
      Argon2id(parallelism: 1, memory: 19456, iterations: 2, hashLength: 32),
    );
    await _measure(
      'Argon2id m=64 Mio t=3 p=4',
      Argon2id(parallelism: 4, memory: 65536, iterations: 3, hashLength: 32),
    );
    await _measure(
      'PBKDF2-SHA256 600 000',
      Pbkdf2.hmacSha256(iterations: 600000, bits: 256),
    );
    setState(() => _lines.add('Fin'));
    debugPrint('E2 Fin');
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: ColoredBox(
      color: const Color(0xFF0A0A0F),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 120, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final l in _lines)
              Text(
                l,
                style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 18),
              ),
          ],
        ),
      ),
    ),
  );
}
