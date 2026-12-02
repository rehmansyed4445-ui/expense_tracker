import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../services/notification_service.dart';
import '../utils/format.dart';
import '../widgets/app_surfaces.dart';

Future<void> openNotifications(BuildContext context) {
  return Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => const NotificationsScreen()));
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _svc = NotificationService.instance;
  List<PendingNotificationRequest> _pending = const [];
  List<ActiveNotification> _active = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final p = await _svc.pending();
    final a = await _svc.active();
    await _svc.refreshBadge();
    if (!mounted) return;
    setState(() {
      _pending = p;
      _active = a;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final log = _svc.log;

    return Scaffold(
      backgroundColor: s.surface,
      appBar: AppBar(
        title: const Text('Notifications'),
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
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: s.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: s.outlineVariant),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _Figure(
                            label: 'SCHEDULED',
                            value: '${_pending.length}',
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 38,
                          color: s.outlineVariant,
                        ),
                        Expanded(
                          child: _Figure(
                            label: 'IN SHADE',
                            value: '${_active.length}',
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 38,
                          color: s.outlineVariant,
                        ),
                        Expanded(
                          child: _Figure(
                            label: 'DELIVERED',
                            value: '${log.length}',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (!_svc.ready)
                    AppEmpty(
                      icon: Icons.notifications_off_outlined,
                      title: 'Notifications unavailable',
                      message: _svc.status,
                    )
                  else if (_pending.isEmpty && _active.isEmpty && log.isEmpty)
                    const AppEmpty(
                      icon: Icons.notifications_none_rounded,
                      title: 'Nothing here yet',
                      message:
                          'Add an upcoming bill or a recurring rule and reminders will queue up here.',
                    )
                  else ...[
                    if (_active.isNotEmpty) ...[
                      _Section(label: 'In your shade now', trailing: null),
                      for (final a in _active)
                        _Card(
                          icon: Icons.notifications_active_outlined,
                          title: a.title ?? 'Notification',
                          body: a.body ?? '',
                          meta: 'Visible now',
                          onDismiss: () async {
                            await _svc.dismiss(a.id ?? 0);
                            await _load();
                          },
                        ),
                      const SizedBox(height: 14),
                    ],
                    if (_pending.isNotEmpty) ...[
                      _Section(
                        label: 'Scheduled',
                        trailing: TextButton(
                          onPressed: () async {
                            await _svc.cancelManaged();
                            await _load();
                          },
                          child: const Text('Cancel all'),
                        ),
                      ),
                      for (final p in _pending)
                        _Card(
                          icon: Icons.schedule_rounded,
                          title: p.title ?? 'Reminder',
                          body: p.body ?? '',
                          meta: _metaFor(p.payload),
                          onDismiss: () async {
                            await _svc.dismiss(p.id);
                            await _load();
                          },
                        ),
                      const SizedBox(height: 14),
                    ],
                    if (log.isNotEmpty) ...[
                      _Section(
                        label: 'Delivered',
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
                          icon: Icons.done_all_rounded,
                          title: e.title,
                          body: e.body,
                          meta: '${e.channel} · ${formatDay(e.at)}',
                        ),
                    ],
                  ],
                ],
              ),
            ),
    );
  }

  String _metaFor(String? payload) {
    if (payload == null) return 'Queued';
    if (payload.startsWith('bill:')) return 'Upcoming bill';
    if (payload.startsWith('rule:')) return 'Recurring rule';
    if (payload.startsWith('budget:')) return 'Budget alert';
    return 'Queued';
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
              color: s.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: s.primary,
            ),
          ),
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
  const _Card({
    required this.icon,
    required this.title,
    required this.body,
    required this.meta,
    this.onDismiss,
  });

  final IconData icon;
  final String title;
  final String body;
  final String meta;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 13, 8, 13),
        decoration: BoxDecoration(
          color: s.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: s.outlineVariant),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: s.surfaceContainer,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 17, color: s.onSurfaceVariant),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: s.onSurface,
                    ),
                  ),
                  if (body.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      body,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.35,
                        color: s.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 5),
                  Text(
                    meta,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.3,
                      color: s.primary,
                    ),
                  ),
                ],
              ),
            ),
            if (onDismiss != null)
              IconButton(
                tooltip: 'Dismiss',
                visualDensity: VisualDensity.compact,
                onPressed: onDismiss,
                icon: Icon(
                  Icons.close_rounded,
                  size: 17,
                  color: s.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
