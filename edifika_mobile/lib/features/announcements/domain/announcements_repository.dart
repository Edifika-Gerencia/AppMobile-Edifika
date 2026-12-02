import 'announcement.dart';

/// Anuncios del edificio (Communications), del más reciente al más antiguo.
abstract class AnnouncementsRepository {
  Future<List<Announcement>> getByBuilding(int buildingId);

  /// Ids de los anuncios que el usuario del token ya confirmó (`GET /announcements/reads/me`).
  Future<Set<int>> getMyReadIds();

  /// `POST /announcements/{id}/read` con `{userId}`. Si ya estaba leído el backend responde error.
  Future<void> confirmRead({required int announcementId, required int userId});
}
