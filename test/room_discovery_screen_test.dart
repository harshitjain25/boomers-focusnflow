import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focus_n_flow/models/study_room.dart';
import 'package:focus_n_flow/services/room_service.dart';
import 'package:focus_n_flow/screens/room_discovery_screen.dart';

void main() {
  // Fixed time makes occupancy tests reproducible.
  final now = DateTime.utc(2026, 12, 9, 14);

  // Helper to create sample rooms for testing.
  StudyRoom createRoom({
    String id = 'room_001',
    String name = 'Sample Room A',
    int capacity = 6,
    int? occupiedSeats = 2,
    DateTime? updatedAt,
    List<String> amenities = const ['Wi-Fi', 'Whiteboard'],
  }) {
    return StudyRoom(
      id: id,
      name: name,
      building: 'University Library',
      capacity: capacity,
      amenities: amenities,
      occupiedSeats: occupiedSeats,
      updatedAt: updatedAt,
      isSimulated: true,
    );
  }

  // Load the screen using injected data instead of live Firebase.
  Future<void> loadScreen(
    WidgetTester tester, {
    required List<StudyRoom> rooms,
    bool isFromCache = false,
    bool hasPendingWrites = false,
    DateTime Function()? clock,
  }) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));

    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RoomDiscoveryScreen(
            clock: clock ?? () => now,
            roomStream: Stream.value(
              RoomSnapshot(
                rooms: rooms,
                isFromCache: isFromCache,
                hasPendingWrites: hasPendingWrites,
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pump();
  }

  // Remove the screen and cancel its periodic timer.
  Future<void> disposeScreen(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
  }

  group('Room Discovery widget tests', () {
    // Test 1: Available room.
    testWidgets('Displays available room and free seats', (tester) async {
      await loadScreen(tester, rooms: [createRoom(updatedAt: now)]);

      expect(find.text('Sample Room A'), findsOneWidget);
      expect(find.text('Available'), findsOneWidget);
      expect(find.text('4 seats available'), findsOneWidget);
      expect(find.text('Simulated occupancy'), findsOneWidget);

      await disposeScreen(tester);
    });

    // Test 2: Full room.
    testWidgets('Displays full room', (tester) async {
      await loadScreen(
        tester,
        rooms: [createRoom(occupiedSeats: 6, updatedAt: now)],
      );

      expect(find.text('Full'), findsOneWidget);
      expect(find.text('No seats available'), findsOneWidget);

      await disposeScreen(tester);
    });

    // Test 3: Stale occupancy.
    testWidgets('Displays stale occupancy', (tester) async {
      await loadScreen(
        tester,
        rooms: [
          createRoom(updatedAt: now.subtract(const Duration(minutes: 6))),
        ],
      );

      expect(find.text('Stale'), findsOneWidget);

      expect(find.text('Occupancy needs a fresh reading.'), findsOneWidget);

      await disposeScreen(tester);
    });

    // Test 4: Unknown occupancy.
    testWidgets('Displays unknown occupancy', (tester) async {
      await loadScreen(
        tester,
        rooms: [createRoom(occupiedSeats: null, updatedAt: null)],
      );

      expect(find.text('Unknown'), findsOneWidget);

      expect(find.text('Occupancy information unavailable.'), findsOneWidget);

      await disposeScreen(tester);
    });

    // Test 5: Empty Firestore collection.
    testWidgets('Displays empty room state', (tester) async {
      await loadScreen(tester, rooms: []);

      expect(find.text('No study rooms have been added yet.'), findsOneWidget);

      await disposeScreen(tester);
    });

    // Test 6: Amenity filtering.
    testWidgets('Filters rooms by amenities', (tester) async {
      await loadScreen(tester, rooms: [createRoom(updatedAt: now)]);

      await tester.tap(find.widgetWithText(FilterChip, 'Monitor'));

      await tester.pumpAndSettle();

      expect(find.text('No rooms match your filters.'), findsOneWidget);

      expect(find.text('Sample Room A'), findsNothing);

      await disposeScreen(tester);
    });

    // Test 7: Cached data must not claim live availability.
    testWidgets('Cached data displays unverified availability', (tester) async {
      await loadScreen(
        tester,
        rooms: [createRoom(updatedAt: now)],
        isFromCache: true,
      );

      expect(find.text('Last known: Available'), findsOneWidget);

      expect(find.text('Current availability is unverified.'), findsOneWidget);

      expect(find.text('4 seats available'), findsNothing);

      await disposeScreen(tester);
    });

    // Test 8: Reading becomes stale without a Firestore update.
    testWidgets('Occupancy automatically becomes stale', (tester) async {
      var currentTime = now;

      await loadScreen(
        tester,
        rooms: [createRoom(updatedAt: now)],
        clock: () => currentTime,
      );

      expect(find.text('Available'), findsOneWidget);

      currentTime = now.add(const Duration(minutes: 5, seconds: 1));

      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Stale'), findsOneWidget);
      expect(find.text('Available'), findsNothing);

      await disposeScreen(tester);
    });

    // Test 9: Capacity filtering and clearing filters.
    testWidgets('Filters by capacity and resets filters', (tester) async {
      await loadScreen(
        tester,
        rooms: [
          createRoom(capacity: 6, updatedAt: now),
          createRoom(
            id: 'room_002',
            name: 'Sample Room B',
            capacity: 8,
            updatedAt: now,
          ),
        ],
      );

      expect(find.text('Sample Room A'), findsOneWidget);
      expect(find.text('Sample Room B'), findsOneWidget);

      // Open the capacity dropdown.
      await tester.tap(find.text('Any capacity'));
      await tester.pumpAndSettle();

      // Select rooms with at least eight seats.
      await tester.tap(find.text('8+ seats').last);
      await tester.pumpAndSettle();

      expect(find.text('Sample Room A'), findsNothing);
      expect(find.text('Sample Room B'), findsOneWidget);
      expect(find.text('1 rooms found'), findsOneWidget);

      // Reset the capacity and amenity filters.
      await tester.tap(find.text('Clear filters'));
      await tester.pumpAndSettle();

      expect(find.text('Any capacity'), findsOneWidget);
      expect(find.text('Sample Room A'), findsOneWidget);
      expect(find.text('Sample Room B'), findsOneWidget);
      expect(find.text('2 rooms found'), findsOneWidget);

      await disposeScreen(tester);
    });

    // Test 10: Pending writes must not claim confirmed occupancy.
    testWidgets('Pending writes display unverified availability', (
      tester,
    ) async {
      await loadScreen(
        tester,
        rooms: [createRoom(updatedAt: now)],
        hasPendingWrites: true,
      );

      expect(find.text('Last known: Available'), findsOneWidget);

      expect(find.text('Current availability is unverified.'), findsOneWidget);

      expect(find.text('4 seats available'), findsNothing);

      await disposeScreen(tester);
    });
  });
}
