import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/study_room.dart';

class RoomSnapshot {
  final List<StudyRoom> rooms;
  final bool isFromCache;
  final bool hasPendingWrites;

  RoomSnapshot({
    required List<StudyRoom> rooms,
    required this.isFromCache,
    required this.hasPendingWrites,
  }) : rooms = List.unmodifiable(rooms);
}

class RoomService {
  final FirebaseFirestore _firestore;

  RoomService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  // Listen for real-time changes to study rooms.
  Stream<RoomSnapshot> watchRooms() {
    return _firestore
        .collection('rooms')
        .limit(50)
        .snapshots(includeMetadataChanges: true)
        .map((snapshot) {
          final rooms = snapshot.docs.map((document) {
            return parseRoom(document.id, document.data());
          }).toList();

          rooms.sort((a, b) => a.name.compareTo(b.name));

          return RoomSnapshot(
            rooms: rooms,
            isFromCache: snapshot.metadata.isFromCache,
            hasPendingWrites: snapshot.metadata.hasPendingWrites,
          );
        });
  }

  // Convert Firestore data into a StudyRoom object.
  static StudyRoom parseRoom(String id, Map<String, dynamic> data) {
    final timestamp = data['updatedAt'];
    final occupied = data['occupiedSeats'];
    final capacity = data['capacity'];
    final amenities = data['amenities'];

    return StudyRoom(
      id: id,
      name: data['name'] is String ? data['name'] as String : 'Unnamed room',
      building: data['building'] is String
          ? data['building'] as String
          : 'Unknown building',
      capacity: capacity is int ? capacity : 0,
      amenities: amenities is List
          ? amenities.whereType<String>().toList()
          : [],
      occupiedSeats: occupied is int ? occupied : null,
      updatedAt: timestamp is Timestamp ? timestamp.toDate() : null,
      // All room occupancy in this project is simulated.
      isSimulated: true,
    );
  }
}
