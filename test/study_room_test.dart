import 'package:flutter_test/flutter_test.dart';
import 'package:focus_n_flow/models/study_room.dart';

void main() {
  final now = DateTime.utc(2026, 12, 9, 12);

  StudyRoom createRoom({
    int capacity = 6,
    int? occupiedSeats = 2,
    DateTime? updatedAt,
  }) {
    return StudyRoom(
      id: 'room_001',
      name: 'Sample Room A',
      building: 'University Library',
      capacity: capacity,
      amenities: ['Wi-Fi', 'Whiteboard'],
      occupiedSeats: occupiedSeats,
      updatedAt: updatedAt,
      isSimulated: true,
    );
  }

  group('Room occupancy tests', () {
    test('Recent reading with free seats is available', () {
      final room = createRoom(updatedAt: now);

      expect(room.occupancyStatus(now), OccupancyStatus.available);

      expect(room.availableSeats(now), 4);
    });

    test('Room at maximum capacity is full', () {
      final room = createRoom(occupiedSeats: 6, updatedAt: now);

      expect(room.occupancyStatus(now), OccupancyStatus.full);

      expect(room.availableSeats(now), 0);
    });

    test('Reading younger than five minutes is current', () {
      final room = createRoom(
        updatedAt: now.subtract(const Duration(minutes: 4, seconds: 59)),
      );

      expect(room.occupancyStatus(now), OccupancyStatus.available);
    });

    test('Exactly five minutes old is still current', () {
      final room = createRoom(
        updatedAt: now.subtract(const Duration(minutes: 5)),
      );

      expect(room.occupancyStatus(now), OccupancyStatus.available);
    });

    test('Reading older than five minutes is stale', () {
      final room = createRoom(
        updatedAt: now.subtract(const Duration(minutes: 5, seconds: 1)),
      );

      expect(room.occupancyStatus(now), OccupancyStatus.stale);

      expect(room.availableSeats(now), isNull);
    });

    test('Missing occupancy is unknown', () {
      final room = createRoom(occupiedSeats: null, updatedAt: now);

      expect(room.occupancyStatus(now), OccupancyStatus.unknown);
    });

    test('Missing timestamp is unknown', () {
      final room = createRoom();

      expect(room.occupancyStatus(now), OccupancyStatus.unknown);
    });

    test('Negative occupancy is rejected', () {
      final room = createRoom(occupiedSeats: -1, updatedAt: now);

      expect(room.occupancyStatus(now), OccupancyStatus.unknown);
    });

    test('Occupancy above capacity is rejected', () {
      final room = createRoom(occupiedSeats: 7, updatedAt: now);

      expect(room.occupancyStatus(now), OccupancyStatus.unknown);
    });

    test('Future occupancy timestamp is unknown', () {
      final room = createRoom(updatedAt: now.add(const Duration(minutes: 1)));

      expect(room.occupancyStatus(now), OccupancyStatus.unknown);
    });

    test('Old full-room reading is stale instead of full', () {
      final room = createRoom(
        occupiedSeats: 6,
        updatedAt: now.subtract(const Duration(minutes: 6)),
      );

      expect(room.occupancyStatus(now), OccupancyStatus.stale);
    });

    test('Invalid room capacity is rejected', () {
      final room = createRoom(capacity: 0, occupiedSeats: 0, updatedAt: now);

      expect(room.occupancyStatus(now), OccupancyStatus.unknown);
    });
  });

  group('Room filtering tests', () {
    test('Room matches minimum capacity', () {
      final room = createRoom();

      expect(room.matchesFilters(minimumCapacity: 4), isTrue);
    });

    test('Room below minimum capacity is excluded', () {
      final room = createRoom();

      expect(room.matchesFilters(minimumCapacity: 8), isFalse);
    });

    test('Room matches all selected amenities', () {
      final room = createRoom();

      expect(
        room.matchesFilters(requiredAmenities: ['Wi-Fi', 'Whiteboard']),
        isTrue,
      );
    });

    test('Room without a required amenity is excluded', () {
      final room = createRoom();

      expect(room.matchesFilters(requiredAmenities: ['Projector']), isFalse);
    });

    test('Amenity filtering is case insensitive', () {
      final room = createRoom();

      expect(
        room.matchesFilters(requiredAmenities: ['wi-fi', 'WHITEBOARD']),
        isTrue,
      );
    });

    test('Room matches combined capacity and amenity filters', () {
      final room = createRoom();

      expect(
        room.matchesFilters(minimumCapacity: 6, requiredAmenities: ['Wi-Fi']),
        isTrue,
      );
    });
  });
}
