import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/events/data_changes.dart';
import '../../../core/widgets/app_top_banner.dart';
import '../../auth/presentation/session_cubit.dart';
import '../application/device_notifications.dart';
import '../application/notifications_poller.dart';
import '../domain/app_notification.dart';

/// Une el polling de avisos con el ciclo de vida de la app y la sesión:
///
/// - sesión iniciada + app en primer plano → polling (al abrir, al volver y cada 45 s);
/// - app en segundo plano o sesión cerrada → se detiene;
/// - aviso nuevo → [AppTopBanner] con su título; tocarlo abre `/home/notifications/:id`;
/// - tocar una notificación del sistema (Android) también abre el detalle.
class NotificationsWatcher extends StatefulWidget {
  const NotificationsWatcher({
    super.key,
    required this.router,
    required this.poller,
    required this.device,
    required this.child,
  });

  final GoRouter router;
  final NotificationsPoller poller;
  final DeviceNotifications device;
  final Widget child;

  @override
  State<NotificationsWatcher> createState() => _NotificationsWatcherState();
}

class _NotificationsWatcherState extends State<NotificationsWatcher> with WidgetsBindingObserver {
  final _subscriptions = <StreamSubscription<Object?>>[];
  bool _foreground = true;
  int? _userId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _subscriptions
      ..add(widget.poller.fresh.listen(_announce))
      ..add(widget.device.opened.listen(_openDetail));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_subscriptions.length == 2) {
      final session = context.read<SessionCubit>();
      _subscriptions
        ..add(session.stream.listen(_onSession))
        // Lecturas (detalle, lista) → recalcular el contador.
        ..add(context.read<DataChanges>().stream.listen((_) {
          if (widget.poller.isRunning) widget.poller.refresh();
        }));
      _onSession(session.state);
    }
  }

  void _onSession(SessionState state) {
    final user = state.status == SessionStatus.authenticated ? state.user : null;
    if (user?.id == _userId) return;
    _userId = user?.id;
    if (user == null) {
      widget.poller.reset();
      unawaited(widget.device.onSignedOut());
      return;
    }
    if (_foreground) widget.poller.start(user.id);
    unawaited(widget.device.onSignedIn(user.id));
    unawaited(widget.device.takeLaunchNotificationId().then((id) {
      if (id != null) _openDetail(id);
    }));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    if (foreground == _foreground) return;
    _foreground = foreground;
    if (!foreground) {
      widget.poller.stop();
    } else if (_userId != null) {
      widget.poller.start(_userId!);
    }
  }

  void _announce(List<AppNotification> fresh) {
    final overlay = widget.router.routerDelegate.navigatorKey.currentState?.overlay;
    if (overlay == null || !mounted) return;
    final latest = fresh.first;
    AppTopBanner.showOn(
      overlay,
      title: latest.title,
      message: fresh.length == 1 ? latest.content : 'Y ${fresh.length - 1} aviso(s) más. Toca para ver el detalle.',
      tone: latest.isDebtNotice ? AppTopBannerTone.warning : AppTopBannerTone.info,
      onTap: () => _openDetail(latest.id),
    );
  }

  void _openDetail(int id) {
    if (_userId == null) return;
    widget.router.go('/home/notifications/$id');
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final s in _subscriptions) {
      s.cancel();
    }
    widget.poller.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
