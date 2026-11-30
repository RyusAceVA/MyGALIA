import 'package:flutter/material.dart';

import 'package:mygalia/core/presentation/expressive/segmented_list_card.dart';
import 'package:mygalia/core/utils/date_format_fr.dart';
import 'package:mygalia/features/schedule/domain/course.dart';

/// Carte d'une séance : horaires, matière, formateur, salle, groupe.
/// La présence en entreprise est affichée comme telle, en teinte neutre.
///
/// Optimisée 120 Hz : suppression de `IntrinsicHeight` (double passe de layout)
/// au profit d'un liseré peint directement en phase de peinture (`CustomPaint`)
/// et prise en charge native du style segmenté M3E ([SegmentedListCard]).
class CourseTile extends StatelessWidget {
  const CourseTile({
    super.key,
    required this.course,
    this.highlighted = false,
    this.segmentedIndex,
    this.segmentedCount,
  });

  final Course course;

  /// Séance en cours : bordure accentuée.
  final bool highlighted;

  /// Position dans une liste segmentée M3E (facultatif).
  final int? segmentedIndex;
  final int? segmentedCount;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final Color muted = scheme.onSurfaceVariant;
    final bool company = course.isCompanyPresence;
    final Color accent = company ? scheme.outline : subjectColor(course.subject);
    final String? teachers = company ? null : course.teachers;
    final String? group = course.group;

    final Widget content = CustomPaint(
      painter: _AccentStripePainter(color: accent, width: 6),
      child: Padding(
        padding: const EdgeInsets.only(left: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Colonne des horaires à sa largeur naturelle : jamais tronquée.
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 16, 4, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    DateFormatFr.time(course.start),
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    DateFormatFr.time(course.end),
                    style: theme.textTheme.bodySmall?.copyWith(color: muted),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 14, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      company ? 'Présence en entreprise' : course.subject,
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    if (company)
                      const _IconLine(icon: Icons.business_center_outlined, text: 'En entreprise')
                    else ...[
                      _IconLine(icon: Icons.person_outline_rounded, text: teachers ?? '—'),
                      _IconLine(icon: Icons.place_outlined, text: course.room ?? '—'),
                    ],
                    if (group != null) _IconLine(icon: Icons.groups_outlined, text: group),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );

    final int? idx = segmentedIndex;
    final int? count = segmentedCount;
    if (idx != null && count != null) {
      return RepaintBoundary(
        child: SegmentedListCard(
          index: idx,
          count: count,
          selected: highlighted,
          selectedContainerColor: scheme.primaryContainer.withValues(alpha: 0.45),
          borderColor: highlighted ? scheme.primary : null,
          child: content,
        ),
      );
    }

    return RepaintBoundary(
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: highlighted
              ? BorderSide(color: scheme.primary, width: 1.5)
              : BorderSide.none,
        ),
        child: content,
      ),
    );
  }
}

class _AccentStripePainter extends CustomPainter {
  const _AccentStripePainter({required this.color, required this.width});

  final Color color;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, width, size.height),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _AccentStripePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.width != width;
}

class _IconLine extends StatelessWidget {
  const _IconLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color muted = theme.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        children: [
          Icon(icon, size: 16, color: muted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(text, style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
          ),
        ],
      ),
    );
  }
}

/// Couleur stable d'une matière, dérivée de son libellé (les données réelles
/// n'en fournissent pas, §3.3).
Color subjectColor(String subject) {
  const List<Color> palette = [
    Color(0xFF6366F1),
    Color(0xFF0EA5E9),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFFEF4444),
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
    Color(0xFF14B8A6),
  ];
  int hash = 0;
  for (final int unit in subject.codeUnits) {
    hash = (hash * 31 + unit) & 0x7fffffff;
  }
  return palette[hash % palette.length];
}
