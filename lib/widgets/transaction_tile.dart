import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/transaction.dart';
import '../theme/palette.dart';
import '../utils/format.dart';

class TransactionTile extends StatefulWidget {
  const TransactionTile({super.key, required this.tx, this.onTap});

  final Transaction tx;
  final VoidCallback? onTap;

  @override
  State<TransactionTile> createState() => _TransactionTileState();
}

class _TransactionTileState extends State<TransactionTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final tx = widget.tx;
    final isIncome = tx.type == TxType.income;
    final isTransfer = tx.isTransfer;

    final icon = isTransfer ? Icons.swap_horiz_rounded : tx.category.icon;
    final badgeBg = isTransfer
        ? Palette.tealLight.withValues(alpha: isDark ? 0.28 : 0.12)
        : (isIncome
              ? Palette.mintAccent.withValues(alpha: isDark ? 0.22 : 0.24)
              : Palette.tealDark.withValues(alpha: isDark ? 0.34 : 0.08));
    final iconColor = isTransfer
        ? (isDark ? Palette.mintAccent : Palette.tealLight)
        : (isIncome
              ? (isDark ? Palette.mintAccent : Palette.tealLight)
              : (isDark ? Colors.white : Palette.tealDark));
    final amountColor = isTransfer
        ? scheme.onSurface
        : (isIncome
              ? (isDark ? Palette.mintAccent : Palette.tealLight)
              : (isDark ? Colors.white : Palette.tealDark));
    final sign = isTransfer ? '' : (isIncome ? '+' : '−');
    final subtitle = isTransfer
        ? 'Transfer · ${formatDay(tx.date)}'
        : '${tx.groupLabel} · ${formatDay(tx.date)}';
    final interactive = widget.onTap != null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: interactive ? (_) => setState(() => _pressed = true) : null,
        onTapUp: interactive ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: interactive
            ? () => setState(() => _pressed = false)
            : null,
        onTap: interactive
            ? () {
                HapticFeedback.selectionClick();
                widget.onTap!.call();
              }
            : null,
        child: AnimatedScale(
          scale: _pressed ? 0.975 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: _pressed ? Curves.easeOutCubic : Curves.easeOutBack,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: _pressed
                    ? Palette.tealLight.withValues(alpha: 0.55)
                    : scheme.outlineVariant.withValues(alpha: 0.8),
              ),
              boxShadow: [
                BoxShadow(
                  color: Palette.tealDark.withValues(
                    alpha: _pressed ? 0.10 : 0.04,
                  ),
                  blurRadius: _pressed ? 8 : 12,
                  offset: Offset(0, _pressed ? 2 : 4),
                ),
              ],
            ),
            child: Row(
              children: [
                AnimatedScale(
                  scale: _pressed ? 1.06 : 1.0,
                  duration: const Duration(milliseconds: 150),
                  curve: Curves.easeOutBack,
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(icon, color: iconColor, size: 20),
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tx.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2.5),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 11.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '$sign${formatRupees(tx.amountPaise / 100, exact: true)}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: amountColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (interactive) ...[
                  const SizedBox(width: 6),
                  AnimatedSlide(
                    offset: _pressed ? const Offset(0.14, 0) : Offset.zero,
                    duration: const Duration(milliseconds: 120),
                    curve: Curves.easeOutCubic,
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
