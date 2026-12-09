import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/notification_service.dart';
import '../widgets/app_surfaces.dart';

Future<void> openNotifications(BuildContext context) {
  return Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => const NotificationsScreen()));
}

class _Row {
  const _Row({
    required this.id,
    required this.title,
    required this.body,
    required this.kind,
    this.when,
    this.dismiss,
  });
  final int id;
  final String title;
  final String body;
  final String kind;
  final DateTime? when;
  final VoidCallback? dismiss;
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _svc = NotificationService.instance;
  List<_Row> _scheduled = const [];
  List<_Row> _shade = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final pending = await _svc.pending();
    final active = await _svc.active();
    await _svc.refreshBadge();

    final scheduled = <_Row>[];
    for (final p in pending) {
      final parts = (p.payload ?? '').split('|');
      final kind = parts.isNotEmpty ? parts.first : '';
      final when = parts.length > 2 ? DateTime.tryParse(parts[2]) : null;
      final name = parts.length > 3 ? parts[3] : (p.title ?? 'Reminder');
      scheduled.add(
        _Row(
          id: p.id,
          title: name,
          body: p.body ?? '',
          kind: _kindLabel(kind),
          when: when,
          dismiss: () async {
            await _svc.dismiss(p.id);
            await _load();
          },
        ),
      );
    }
    scheduled.sort((a, b) {
      if (a.when == null) return 1;
      if (b.when == null) return -1;
      return a.when!.compareTo(b.when!);
    });

    final shade = <_Row>[
      for (final a in active)
        _Row(
          id: a.id ?? 0,
          title: a.title ?? 'Notification',
          body: a.body ?? '',
          kind: 'In your notification shade',
          dismiss: () async {
            await _svc.dismiss(a.id ?? 0);
            await _load();
          },
        ),
    ];

    if (!mounted) return;
    setState(() {
      _scheduled = scheduled;
      _shade = shade;
      _loading = false;
    });
  }

  static String _kindLabel(String k) {
    switch (k) {
      case 'bill':
        return 'Upcoming bill reminder';
      case 'rule':
        return 'Recurring entry';
      case 'budget':
        return 'Budget alert';
      default:
        return 'Reminder';
    }
  }

  static String _whenLabel(DateTime? t) {
    if (t == null) return 'Time not available';
    final now = DateTime.now();
    final day = DateTime(t.year, t.month, t.day);
    final today = DateTime(now.year, now.month, now.day);
    final diff = day.difference(today).inDays;
    final time = DateFormat('h:mm a').format(t);
    if (diff == 0) return 'Today at $time';
    if (diff == 1) return 'Tomorrow at $time';
    if (diff == -1) return 'Yesterday at $time';
    return '${DateFormat('d MMM').format(t)} at $time';
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final log = _svc.log;
    return Scaffold(
      backgroundColor: s.surface,
      appBar: AppBar(
        title: const Text('Reminders'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : AppScroll(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
                children: [
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: s.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: s.outlineVariant),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 18,
                          color: s.primary,
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Text(
                            'These are reminders Spendora has queued on this '
                            'phone. Nothing is sent anywhere — each one fires '
                            'at the time shown, even if the app is closed.',
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.45,
                              color: s.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _Stat(
                          value: '${_scheduled.length}',
                          label: 'WAITING',
                          hint: 'Will fire later',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _Stat(
                          value: '${_shade.length}',
                          label: 'SHOWING',
                          hint: 'In your shade now',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _Stat(
                          value: '${log.length}',
                          label: 'SENT',
                          hint: 'Already fired',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (!_svc.ready)
                    AppEmpty(
                      icon: Icons.notifications_off_outlined,
                      title: 'Reminders are unavailable',
                      message: _svc.status,
                    )
                  else if (_scheduled.isEmpty && _shade.isEmpty && log.isEmpty)
                    const AppEmpty(
                      icon: Icons.notifications_none_rounded,
                      title: 'Nothing queued',
                      message:
                          'Add an upcoming bill or a recurring rule and a reminder will appear here.',
                    )
                  else ...[
                    if (_shade.isNotEmpty) ...[
                      const _Section(
                        label: 'Showing right now',
                        trailing: null,
                      ),
                      for (final r in _shade)
                        _Card(row: r, icon: Icons.notifications_active_rounded),
                      const SizedBox(height: 16),
                    ],
                    if (_scheduled.isNotEmpty) ...[
                      _Section(
                        label: 'Waiting to fire',
                        trailing: TextButton(
                          onPressed: () async {
                            await _svc.cancelManaged();
                            await _load();
                          },
                          child: const Text('Cancel all'),
                        ),
                      ),
                      for (final r in _scheduled)
                        _Card(row: r, icon: Icons.schedule_rounded),
                      const SizedBox(height: 16),
                    ],
                    if (log.isNotEmpty) ...[
                      _Section(
                        label: 'Already sent',
                        trailing: TextButton(
                          onPressed: () async {
                            await _svc.clearLog();
                            await _load();
                          },
                          child: const Text('Clear'),
                        ),
                      ),
                      for (final e in log)
                        _Card(
                          row: _Row(
                            id: 0,
                            title: e.title,
                            body: e.body,
                            kind: e.channel,
                            when: e.at,
                          ),
                          icon: Icons.done_all_rounded,
                          past: true,
                        ),
                    ],
                  ],
                ],
              ),
            ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, required this.hint});
  final String value;
  final String label;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 11),
      decoration: BoxDecoration(
        color: s.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: s.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              height: 1.0,
              fontWeight: FontWeight.w700,
              color: s.primary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
              color: s.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 3),
          Text(hint, style: TextStyle(fontSize: 10, color: s.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.label, required this.trailing});
  final String label;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label.toUpperCase(),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.1,
                color: s.onSurfaceVariant,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.row, required this.icon, this.past = false});
  final _Row row;
  final IconData icon;
  final bool past;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final when = _NotificationsScreenState._whenLabel(row.when);
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 13, 6, 13),
        decoration: BoxDecoration(
          color: s.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: s.outlineVariant),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: past ? s.surfaceContainer : s.primaryContainer,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                icon,
                size: 18,
                color: past ? s.onSurfaceVariant : s.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.title,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: s.onSurface,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    row.body,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.35,
                      color: s.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      Icon(
                        past ? Icons.check_rounded : Icons.alarm_rounded,
                        size: 13,
                        color: past ? s.onSurfaceVariant : s.primary,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          past ? 'Sent $when' : when,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: past ? s.onSurfaceVariant : s.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    row.kind,
                    style: TextStyle(fontSize: 10.5, color: s.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            if (row.dismiss != null)
              IconButton(
                tooltip: 'Cancel this reminder',
                visualDensity: VisualDensity.compact,
                onPressed: row.dismiss,
                icon: Icon(
                  Icons.close_rounded,
                  size: 17,
                  color: s.onSurfaceVariant,
                ),
              )
            else
              const SizedBox(width: 10),
          ],
        ),
      ),
    );
  }
}
