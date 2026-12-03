import 'package:dio/dio.dart';

import '../../../core/config/api_endpoints.dart';
import '../../../core/events/data_changes.dart';
import '../../../core/network/api_client.dart';
import '../domain/app_notification.dart';
import '../domain/notifications_repository.dart';

class NotificationsRepositoryImpl implements NotificationsRepository {
  NotificationsRepositoryImpl(this._dio, [this._changes]);

  final Dio _dio;
  final DataChanges? _changes;

  @override
  Future<List<AppNotification>> getByUser(int userId) => guardApiCall(() async {
        final response = await _dio.get<Object>(
          ApiEndpoints.userNotifications(userId),
          queryParameters: {'page': 0, 'size': 50, 'sort': 'createdAt,desc'},
        );
        return parseList(response.data, AppNotification.fromJson);
      });

  @override
  Future<AppNotification> markAsRead(int notificationId) => guardApiCall(() async {
        final response = await _dio.patch<Map<String, dynamic>>(ApiEndpoints.notificationRead(notificationId));
        _changes?.notify();
        return AppNotification.fromJson(response.data!);
      });

  @override
  Future<AppNotification> markMineAsRead(int notificationId) => guardApiCall(() async {
        final response = await _dio.put<Map<String, dynamic>>(ApiEndpoints.notificationRead(notificationId));
        _changes?.notify();
        return AppNotification.fromJson(response.data!);
      });

  @override
  Future<List<AppNotification>> getMine({String? since}) => guardApiCall(() async {
        final response = await _dio.get<Object>(
          ApiEndpoints.myNotifications,
          queryParameters: {'since': ?since},
        );
        return parseList(response.data, AppNotification.fromJson);
      });

  @override
  Future<AppNotification> getById(int notificationId) => guardApiCall(() async {
        final response = await _dio.get<Map<String, dynamic>>(ApiEndpoints.notificationById(notificationId));
        return AppNotification.fromJson(response.data!);
      });
}
