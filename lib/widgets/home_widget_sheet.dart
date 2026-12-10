import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/home_widget_service.dart';
import '../state/expense_store.dart';
import '../utils/format.dart';
import 'app_sheet.dart';
import 'spendora_brand.dart';
import 'ui.dart';
import '../theme/palette.dart';

bool get _onAndroid =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

Future<void> showHomeWidgetSheet(BuildContext context, ExpenseStore store) {
  HapticFeedback.lightImpact();
  return showAppSheet<void>(
    context: context,
    builder: (_) => _HomeWidgetSheet(store: store),
  );
}

class _HomeWidgetSheet extends StatelessWidget {
  const _HomeWidgetSheet({required this.store});
  final ExpenseStore store;

  @override
  Widget build(BuildContext context) {
    return AppSheet(
      title: 'Home screen widget',
      subtitle: 'Live balance and one-tap entry, without opening the app.',
      icon: Icons.widgets_outlined,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SpendoraWidgetPreview(store: store),
          const SizedBox(height: 16),
          const _Benefit(
            icon: Icons.bolt_rounded,
            title: 'Instant glance',
            subtitle: 'Live balance and this month’s spend, always current.',
          ),
          const _Benefit(
            icon: Icons.add_circle_outline_rounded,
            title: 'One-tap entry',
            subtitle: 'Spent, Received and Move open straight from the widget.',
          ),
          const _Benefit(
            icon: Icons.sync_rounded,
            title: 'Updates itself',
            subtitle:
                'Every entry you save refreshes the widget automatically.',
          ),
          const SizedBox(height: 14),
          WidgetPinPanel(store: store),
        ],
      ),
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: s.primaryContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: s.onPrimaryContainer),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: s.onSurface,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.35,
                    color: s.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Pixel-faithful, live preview of the launcher widget. Reused by the
/// walkthrough so both surfaces show the same real numbers.
class SpendoraWidgetPreview extends StatelessWidget {
  const SpendoraWidgetPreview({
    super.key,
    required this.store,
    this.showLiveBadge = true,
  });
  final ExpenseStore store;
  final bool showLiveBadge;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final balance = formatRupees(store.scopeBalancePaise / 100);
        final spent = formatRupees(
          HomeWidgetService.monthSpentPaise(store) / 100,
        );
        return Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Palette.tealLight, Palette.tealDark],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: Palette.mintAccent.withValues(alpha: 0.28),
            ),
            boxShadow: [
              BoxShadow(
                color: Palette.tealDark.withValues(alpha: 0.18),
                blurRadius: 18,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const _PulseDot(),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      store.scopeName.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                        color: Palette.creamText.withValues(alpha: 0.72),
                      ),
                    ),
                  ),
                  if (showLiveBadge) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: Palette.mintAccent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Palette.mintAccent.withValues(alpha: 0.32),
                        ),
                      ),
                      child: const Text(
                        'LIVE',
                        style: TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                          color: Palette.mintAccent,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  const SpendoraMark(size: 22),
                ],
              ),
              const SizedBox(height: 10),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  balance,
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.9,
                    height: 1.05,
                    color: Palette.creamText,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Spent this month · $spent',
                style: TextStyle(
                  fontSize: 11.5,
                  color: Palette.creamText.withValues(alpha: 0.68),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                height: 1,
                color: Palette.creamText.withValues(alpha: 0.14),
              ),
              const SizedBox(height: 12),
              const Row(
                children: [
                  Expanded(
                    child: _ActionChip(
                      icon: Icons.north_east_rounded,
                      label: 'Spent',
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: _ActionChip(
                      icon: Icons.south_west_rounded,
                      label: 'Received',
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: _ActionChip(
                      icon: Icons.swap_horiz_rounded,
                      label: 'Move',
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 13, color: Palette.mintAccent),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Palette.creamText,
            ),
          ),
        ],
      ),
    );
  }
}

class _PulseDot extends StatefulWidget {
  const _PulseDot();
  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = Tween<double>(
      begin: 0.85,
      end: 1.18,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOutSine));
    return AnimatedBuilder(
      animation: scale,
      builder: (context, _) => Transform.scale(
        scale: scale.value,
        child: Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: Palette.mintAccent,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Palette.mintAccent.withValues(alpha: 0.45),
                blurRadius: 6,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Status-aware pin control, shared by the widget sheet and the walkthrough.
/// supported  → system pin dialog via requestPinAppWidget
/// unsupported → numbered manual steps + "Go to home screen"
/// non-Android → honest note, no dead button
class WidgetPinPanel extends StatefulWidget {
  const WidgetPinPanel({super.key, required this.store, this.compact = false});
  final ExpenseStore store;
  final bool compact;

  @override
  State<WidgetPinPanel> createState() => _WidgetPinPanelState();
}

class _WidgetPinPanelState extends State<WidgetPinPanel> {
  bool _checking = true;
  bool _supported = false;
  bool _requested = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final ok = await HomeWidgetService.isPinSupported();
    if (!mounted) return;
    setState(() {
      _checking = false;
      _supported = ok;
    });
  }

  Future<void> _pin() async {
    if (_busy) return;
    setState(() => _busy = true);
    HapticFeedback.mediumImpact();
    final ok = await HomeWidgetService.requestPin(widget.store);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _requested = ok;
      // Graceful degrade: if the launcher refused, reveal manual steps.
      if (!ok) _supported = false;
    });
    showAppToast(
      context,
      message: ok
          ? 'Pin request sent — tap Add on the popup'
          : 'Launcher refused the pin — use the manual steps',
    );
  }

  void _goHome() {
    HapticFeedback.selectionClick();
    SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;

    if (_checking) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: s.primary,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Checking your launcher…',
              style: TextStyle(fontSize: 12.5, color: s.onSurfaceVariant),
            ),
          ],
        ),
      );
    }

    if (!_onAndroid) {
      return const SheetNote(
        icon: Icons.phone_android_rounded,
        text:
            'Home screen widgets run on Android. Open Spendora on an '
            'Android phone to pin it there.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_requested)
          _PinStatusCard(
            icon: Icons.check_circle_rounded,
            title: 'Request sent',
            body:
                'Tap Add / Place widget on the system popup. If it '
                'dismissed, send the request again.',
            tint: Palette.mintAccent,
          )
        else if (_supported)
          SheetNote(
            icon: Icons.auto_awesome_rounded,
            text: widget.compact
                ? 'Tap below, then confirm the system popup.'
                : 'Your launcher supports instant pinning — tap below, '
                      'then confirm the system popup.',
          )
        else ...[
          const _ManualSteps(),
          if (!widget.compact) ...[
            const SizedBox(height: 8),
            Text(
              'This launcher can’t pin from inside apps, so add it manually.',
              style: TextStyle(fontSize: 11.5, color: s.onSurfaceVariant),
            ),
          ],
        ],
        const SizedBox(height: 12),
        SizedBox(
          height: 50,
          child: FilledButton.icon(
            onPressed: _busy ? null : (_supported ? _pin : _goHome),
            style: FilledButton.styleFrom(
              backgroundColor: Palette.tealDark,
              foregroundColor: Palette.creamText,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            icon: _busy
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Palette.creamText,
                    ),
                  )
                : Icon(
                    _supported
                        ? Icons.add_to_home_screen_rounded
                        : Icons.home_rounded,
                    size: 19,
                    color: Palette.mintAccent,
                  ),
            label: Text(
              _busy
                  ? 'Sending…'
                  : _supported
                  ? (_requested
                        ? 'Send pin request again'
                        : 'Add to home screen')
                  : 'Go to home screen',
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PinStatusCard extends StatelessWidget {
  const _PinStatusCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.tint,
  });
  final IconData icon;
  final String title;
  final String body;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tint.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: Palette.tealLight),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: s.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: s.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ManualSteps extends StatelessWidget {
  const _ManualSteps();

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: s.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: s.outlineVariant),
      ),
      child: Column(
        children: const [
          _StepRow(n: 1, text: 'Long-press an empty spot on your home screen'),
          _StepRow(n: 2, text: 'Tap Widgets, then find Spendora'),
          _StepRow(n: 3, text: 'Drag the Spendora widget into place'),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.n, required this.text});
  final int n;
  final String text;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Palette.tealDark,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$n',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: Palette.mintAccent,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.35,
                color: s.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
