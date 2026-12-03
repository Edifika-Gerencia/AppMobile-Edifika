import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../domain/app_notification.dart';
import '../domain/notifications_repository.dart';
import 'notification_cursor_store.dart';

/// Polling de avisos SIN Firebase, solo con la app en primer plano.
///
/// - [start] al abrir la app / volver a primer plano: recarga completa (contador de no leídas)
///   y luego cada [interval] (45 s) pide solo lo nuevo con `GET /notifications/me?since=`.
/// - [stop] al pasar a segundo plano: no quedan timers ni llamadas.
/// - Los avisos nuevos (posteriores a la marca guardada) salen por [fresh]; la primera vez que
///   un usuario usa la app solo se fija la marca (no se anuncian avisos viejos).
class NotificationsPoller {
  NotificationsPoller(
    this._repository, {
    NotificationCursorStore? cursor,
    this.interval = const Duration(seconds: 45),
  }) : _cursor = cursor ?? MemoryNotificationCursorStore();

  final NotificationsRepository _repository;
  final NotificationCursorStore _cursor;
  final Duration interval;

  /// No leídas del usuario (badge de la campana). `null` hasta la primera carga exitosa.
  final ValueNotifier<int?> unread = ValueNotifier<int?>(null);

  final _fresh = StreamController<List<AppNotification>>.broadcast();

  /// Avisos nuevos detectados (más reciente primero).
  Stream<List<AppNotification>> get fresh => _fresh.stream;

  int? _userId;
  Timer? _timer;
  Future<void>? _inFlight;

  bool get isRunning => _timer != null;
  int? get userId => _userId;

  /// Arranca (o reanuda) para [userId]: carga completa ahora y luego cada [interval].
  void start(int userId) {
    if (_userId != userId) {
      _userId = userId;
      unread.value = null;
    }
    _timer?.cancel();
    _timer = Timer.periodic(interval, (_) => poll());
    unawaited(refresh());
  }

  /// Segundo plano: cancela el timer (no hay polling en background).
  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// Cierre de sesión.
  void reset() {
    stop();
    _userId = null;
    unread.value = null;
  }

  /// Carga completa: recalcula el contador y anuncia lo posterior a la marca.
  Future<void> refresh() => _run(full: true);

  /// Solo lo nuevo (`since` = marca guardada).
  Future<void> poll() => _run(full: false);

  /// Un ciclo a la vez: un `poll` se suma al que esté en curso; un `refresh` espera y corre después.
  Future<void> _run({required bool full}) async {
    while (_inFlight != null) {
      if (!full) return _inFlight;
      await _inFlight;
    }
    final cycle = _cycle(full: full);
    _inFlight = cycle;
    try {
      await cycle;
    } finally {
      _inFlight = null;
    }
  }

  Future<void> _cycle({required bool full}) async {
    final userId = _userId;
    if (userId == null) return;
    try {
      final cursor = await _cursor.read(userId);
      final list = full || cursor == null ? await _repository.getMine() : await _repository.getMine(since: cursor);
      if (userId != _userId) return; // cambió la sesión mientras tanto
      if (full || cursor == null) unread.value = list.where((n) => !n.read).length;

      final newest = list.map((n) => n.createdAt).whereType<String>().fold<String?>(
            null,
            (best, c) => best == null || isAfterIso(c, best) ? c : best,
          );
      if (cursor == null) {
        // Primera vez en este dispositivo: solo se fija la marca.
        if (newest != null) await _cursor.write(userId, newest);
        return;
      }
      final fresh = list.where((n) => !n.read && n.createdAt != null && isAfterIso(n.createdAt!, cursor)).toList();
      if (newest != null && isAfterIso(newest, cursor)) await _cursor.write(userId, newest);
      if (fresh.isEmpty) return;
      if (!full) unread.value = (unread.value ?? 0) + fresh.length;
      _fresh.add(fresh);
    } on ApiException {
      // Sin red o servicio dormido: se reintenta en el próximo ciclo.
    }
  }

  void dispose() {
    stop();
    _fresh.close();
    unread.dispose();
  }
}
