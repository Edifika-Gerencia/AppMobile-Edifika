import 'package:edifika_mobile/features/announcements/domain/announcements_repository.dart';
import 'package:edifika_mobile/features/auth/domain/auth_repository.dart';
import 'package:edifika_mobile/features/auth/domain/authenticated_user.dart';
import 'package:edifika_mobile/features/expenses/domain/expenses_repository.dart';
import 'package:edifika_mobile/features/notifications/domain/notifications_repository.dart';
import 'package:edifika_mobile/features/payments/domain/payment_models.dart';
import 'package:edifika_mobile/features/payments/domain/payments_repository.dart';
import 'package:edifika_mobile/features/profile/domain/profile_repository.dart';
import 'package:edifika_mobile/features/reservations/domain/reservation_models.dart';
import 'package:edifika_mobile/features/reservations/domain/reservations_repository.dart';
import 'package:edifika_mobile/features/residential/domain/residential_models.dart';
import 'package:edifika_mobile/features/residential/domain/residential_repository.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockResidentialRepository extends Mock implements ResidentialRepository {}

class MockPaymentsRepository extends Mock implements PaymentsRepository {}

class MockReservationsRepository extends Mock implements ReservationsRepository {}

class MockNotificationsRepository extends Mock implements NotificationsRepository {}

class MockAnnouncementsRepository extends Mock implements AnnouncementsRepository {}

class MockProfileRepository extends Mock implements ProfileRepository {}

class MockExpensesRepository extends Mock implements ExpensesRepository {}

const admin = AuthenticatedUser(
  id: 1,
  email: 'admin@edifika.com',
  token: 'fake-jwt-token-user-1',
  fullName: 'Ricardo Mendoza',
  roles: ['ADMIN'],
);

const owner = AuthenticatedUser(
  id: 3,
  email: 'owner@edifika.com',
  token: 'fake-jwt-token-user-3',
  fullName: 'Propietario Demo',
  roles: ['OWNER'],
);

const tenant = AuthenticatedUser(
  id: 2,
  email: 'resident@edifika.com',
  token: 'fake-jwt-token-user-2',
  fullName: 'Residente Demo',
  roles: ['TENANT'],
  buildingId: 1,
);

const building = Building(id: 1, name: 'Edificio Los Olivos');
const unit = Unit(id: 2, idBuilding: 1, unitNumber: 102, floor: 1);

Debt debt({int id = 1, double amount = 850, String due = '2026-06-30', String status = 'PENDING'}) =>
    Debt(id: id, unitId: 2, description: 'Cuota $id', amount: amount, dueDate: due, status: status);

const pool = CommonArea(
  id: 1,
  name: 'Piscina',
  status: 'AVAILABLE',
  maxCapacity: 10,
  openHour: 8,
  closeHour: 22,
  rules: CommonAreaRule(maxReservationHours: 3),
);

Reservation reservation({
  required int id,
  int residentId = 2,
  int areaId = 1,
  String date = '2026-10-20',
  required int slot,
  int? end,
  String status = 'ACTIVE',
}) =>
    Reservation(
      id: id,
      residentId: residentId,
      commonAreaId: areaId,
      commonAreaName: 'Piscina',
      reservationDate: date,
      timeSlot: slot,
      endSlot: end ?? slot + 1,
      status: status,
    );
