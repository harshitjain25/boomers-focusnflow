import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_n_flow/models/study_room.dart';
import 'package:focus_n_flow/services/room_service.dart';

void main() {
  final now = DateTime.utc(2026, 12, 9, 12);

  group('RoomService parsing tests', () {
    test('Parses a valid Firestore room document', () {
      final room = RoomService.parseRoom('room_001', {
        'name': 'Sample Room A',
        'building': 'University Library',
        'capacity': 6,
        'amenities': ['Wi-Fi', 'Whiteboard'],
        'occupiedSeats': 2,
        'updatedAt': Timestamp.fromDate(now),
        'isSimulated': true,
      });

      expect(room.id, 'room_001');
      expect(room.name, 'Sample Room A');
      expect(room.capacity, 6);
      expect(room.occupiedSeats, 2);
      expect(room.amenities, ['Wi-Fi', 'Whiteboard']);
      expect(room.isSimulated, isTrue);
      expect(room.occupancyStatus(now), OccupancyStatus.available);
    });

    test('Missing occupancy produces unknown status', () {
      final room = RoomService.parseRoom('room_002', {
        'name': 'Sample Room B',
        'capacity': 4,
      });

      expect(room.occupiedSeats, isNull);
      expect(room.updatedAt, isNull);
      expect(room.occupancyStatus(now), OccupancyStatus.unknown);
    });

    test('Invalid field types are handled safely', () {
      final room = RoomService.parseRoom('room_003', {
        'capacity': 'six',
        'occupiedSeats': 'two',
        'updatedAt': 'invalid',
        'amenities': ['Wi-Fi', 123, null],
      });

      expect(room.capacity, 0);
      expect(room.occupiedSeats, isNull);
      expect(room.updatedAt, isNull);
      expect(room.amenities, ['Wi-Fi']);
      expect(room.occupancyStatus(now), OccupancyStatus.unknown);
    });

    test('Outdated Firestore timestamp becomes stale', () {
      final room = RoomService.parseRoom('room_004', {
        'capacity': 8,
        'occupiedSeats': 3,
        'updatedAt': Timestamp.fromDate(
          now.subtract(const Duration(minutes: 6)),
        ),
      });

      expect(room.occupancyStatus(now), OccupancyStatus.stale);
    });

    test('Room occupancy is always identified as simulated', () {
      final room = RoomService.parseRoom('room_005', {
        'capacity': 4,
        'isSimulated': false,
      });

      expect(room.isSimulated, isTrue);
    });

    test('Room snapshot preserves cache metadata', () {
      final snapshot = RoomSnapshot(
        rooms: [],
        isFromCache: true,
        hasPendingWrites: false,
      );

      expect(snapshot.rooms, isEmpty);
      expect(snapshot.isFromCache, isTrue);
      expect(snapshot.hasPendingWrites, isFalse);
    });
  });
}
