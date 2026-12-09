enum OccupancyStatus { available, full, stale, unknown }

class StudyRoom {
  final String id;
  final String name;
  final String building;
  final int capacity;
  final List<String> amenities;
  final int? occupiedSeats;
  final DateTime? updatedAt;
  final bool isSimulated;

  static const Duration staleThreshold = Duration(minutes: 5);

  StudyRoom({
    required this.id,
    required this.name,
    required this.building,
    required this.capacity,
    required List<String> amenities,
    this.occupiedSeats,
    this.updatedAt,
    this.isSimulated = true,
  }) : amenities = List.unmodifiable(amenities);

  // Check whether the occupancy reading is valid.
  bool get hasValidOccupancy {
    final occupied = occupiedSeats;

    return capacity > 0 &&
        occupied != null &&
        occupied >= 0 &&
        occupied <= capacity &&
        updatedAt != null;
  }

  // Determine occupancy status at a given time.
  OccupancyStatus occupancyStatus(DateTime now) {
    if (!hasValidOccupancy) {
      return OccupancyStatus.unknown;
    }

    final age = now.difference(updatedAt!);

    // Future timestamps are treated as invalid readings.
    if (age.isNegative) {
      return OccupancyStatus.unknown;
    }

    if (age > staleThreshold) {
      return OccupancyStatus.stale;
    }

    if (occupiedSeats == capacity) {
      return OccupancyStatus.full;
    }

    return OccupancyStatus.available;
  }

  // Return available seats only when the reading is current.
  int? availableSeats(DateTime now) {
    final status = occupancyStatus(now);

    if (status == OccupancyStatus.stale || status == OccupancyStatus.unknown) {
      return null;
    }

    return capacity - occupiedSeats!;
  }

  // Match the room against selected search filters.
  bool matchesFilters({
    int minimumCapacity = 0,
    List<String> requiredAmenities = const [],
  }) {
    if (capacity <= 0 || capacity < minimumCapacity) {
      return false;
    }

    final normalizedAmenities = amenities
        .map((amenity) => amenity.trim().toLowerCase())
        .toSet();

    return requiredAmenities.every(
      (amenity) => normalizedAmenities.contains(amenity.trim().toLowerCase()),
    );
  }
}
