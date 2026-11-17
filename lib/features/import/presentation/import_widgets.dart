import 'package:flutter/widgets.dart';

import '../../../core/theme/pandigo_theme.dart';

/// Couleur de l'étiquette d'un format (prototype : CSV vert, XLSX
/// turquoise, PDF rose, autre ardoise).
Color fileKindColor(PdgColors c, String kind) => switch (kind) {
  'CSV' || 'TXT' => c.category(PdgCategoryColor.green),
  'XLSX' || 'XLS' => c.category(PdgCategoryColor.teal),
  'PDF' => c.category(PdgCategoryColor.pink),
  _ => c.category(PdgCategoryColor.slate),
};

/// Taille d'un fichier : « 4 Ko », « 1,4 Mo ».
String fileSizeLabel(int bytes) {
  if (bytes < 1024 * 1024) {
    final kb = (bytes / 1024).ceil();
    return '${kb < 1 ? 1 : kb} Ko';
  }
  final mb = bytes / (1024 * 1024);
  return '${mb.toStringAsFixed(1).replaceFirst('.', ',')} Mo';
}

/// Pastille de document du prototype : feuille `surface2` (ou `surface`),
/// bordure `line2`, coin replié, étiquette du format en bas (texte blanc
/// 600 ; 700 dans le prototype, Inter n'est embarquée qu'en 400 à 600).
class FileBadge extends StatelessWidget {
  const FileBadge({
    super.key,
    required this.kind,
    this.width = 40,
    this.height = 48,
    this.radius = 8,
    this.fold = 12,
    this.labelSize = PdgTextSize.s10,
    this.raised = false,
  });

  /// Grande pastille de la lecture : 64 × 78, rayon 10, `surface`.
  const FileBadge.large({super.key, required this.kind})
    : width = 64,
      height = 78,
      radius = 10,
      fold = 0,
      labelSize = PdgTextSize.s12,
      raised = true;

  final String kind;
  final double width;
  final double height;
  final double radius;
  final double fold;
  final PdgTextSize labelSize;

  /// Fond `surface` (lecture) au lieu de `surface2`.
  final bool raised;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    final tag = Container(
      padding: EdgeInsets.symmetric(
        horizontal: raised ? 6 : 4,
        vertical: raised ? 2 : 1,
      ),
      decoration: BoxDecoration(
        color: fileKindColor(c, kind),
        borderRadius: BorderRadius.circular(raised ? 5 : 4),
      ),
      child: Text(
        kind,
        style: t
            .text(labelSize, weight: 600, color: const Color(0xFFFFFFFF))
            .copyWith(letterSpacing: 0.2),
      ),
    );
    return ExcludeSemantics(
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          children: [
            Positioned.fill(
              child: Container(
                padding: EdgeInsets.only(bottom: raised ? 8 : 5),
                alignment: Alignment.bottomCenter,
                decoration: BoxDecoration(
                  color: raised ? c.surface : c.surface2,
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(color: c.line2),
                ),
                child: tag,
              ),
            ),
            if (fold > 0)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  width: fold,
                  height: fold,
                  decoration: BoxDecoration(
                    color: c.line2,
                    borderRadius: BorderRadius.only(
                      topRight: Radius.circular(radius),
                      bottomLeft: const Radius.circular(4),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Pastille d'information (`surface`, ombre, rayon [radius]) : lecture du
/// fichier (« Séparateur « ; » ») ou décompte de la vérification avec son
/// point de couleur.
class InfoPill extends StatelessWidget {
  const InfoPill({
    super.key,
    required this.label,
    this.dot,
    this.height = 28,
    this.radius = 8,
    this.weight = 500,
  });

  /// Décompte de la vérification : 30, rayon 9, 600, point de 8.
  const InfoPill.count({super.key, required this.label, required this.dot})
    : height = 30,
      radius = 9,
      weight = 600;

  final String label;
  final Color? dot;
  final double height;
  final double radius;
  final int weight;

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: c.cardShadow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot != null) ...[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: t.text(
              PdgTextSize.s12,
              weight: weight,
              color: dot == null ? c.text2 : c.text,
            ),
          ),
        ],
      ),
    );
  }
}

/// Barre de lecture : 200 × 6, piste `track`, remplissage `primary` qui
/// avance en 1,3 s puis recommence (`pdg-load`).
class LoadingBar extends StatefulWidget {
  const LoadingBar({super.key});

  @override
  State<LoadingBar> createState() => _LoadingBarState();
}

class _LoadingBarState extends State<LoadingBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: Container(
        width: 200,
        height: 6,
        color: c.track,
        alignment: Alignment.centerLeft,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => FractionallySizedBox(
            widthFactor: Curves.easeInOut.transform(_controller.value),
            child: Container(
              decoration: BoxDecoration(
                color: c.primary,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bordure pointillée arrondie (puce « À classer »).
class DashedBorderPainter extends CustomPainter {
  const DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          Radius.circular(radius),
        ).deflate(0.75),
      );
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + 4), paint);
        distance += 7;
      }
    }
  }

  @override
  bool shouldRepaint(DashedBorderPainter old) =>
      old.color != color || old.radius != radius;
}
