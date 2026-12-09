import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/study_room.dart';
import '../services/room_service.dart';

class RoomDiscoveryScreen extends StatefulWidget {
  const RoomDiscoveryScreen({super.key, this.roomStream, this.clock});

  // Optional dependencies for widget testing.
  final Stream<RoomSnapshot>? roomStream;
  final DateTime Function()? clock;

  @override
  State<RoomDiscoveryScreen> createState() => _RoomDiscoveryScreenState();
}

class _RoomDiscoveryScreenState extends State<RoomDiscoveryScreen> {
  late final Stream<RoomSnapshot> _roomStream;
  late Timer _refreshTimer;

  int _minimumCapacity = 0;

  final Set<String> _selectedAmenities = {};

  static const List<String> _amenities = [
    'Wi-Fi',
    'Whiteboard',
    'Monitor',
    'Power outlets',
  ];

  static final Uri _reservationUrl = Uri.parse(
    'https://rooms.library.gsu.edu/reserve/atlanta',
  );

  DateTime get _now => widget.clock?.call() ?? DateTime.now();

  @override
  void initState() {
    super.initState();

    // Create the stream once, not on every rebuild.
    _roomStream = widget.roomStream ?? RoomService().watchRooms();

    // Refresh occupancy status using the local clock.
    // This does not make additional Firestore reads.
    _refreshTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _refreshTimer.cancel();
    super.dispose();
  }

  Future<void> _openReservations() async {
    try {
      final opened = await launchUrl(
        _reservationUrl,
        mode: LaunchMode.externalApplication,
      );

      if (!opened && mounted) {
        _showReservationError();
      }
    } catch (_) {
      if (mounted) {
        _showReservationError();
      }
    }
  }

  void _showReservationError() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Unable to open GSU reservations. '
          'Please visit the GSU Library website.',
        ),
      ),
    );
  }

  void _clearFilters() {
    setState(() {
      _minimumCapacity = 0;
      _selectedAmenities.clear();
    });
  }

  String _statusLabel(OccupancyStatus status) {
    return switch (status) {
      OccupancyStatus.available => 'Available',
      OccupancyStatus.full => 'Full',
      OccupancyStatus.stale => 'Stale',
      OccupancyStatus.unknown => 'Unknown',
    };
  }

  Color _statusColor(OccupancyStatus status) {
    return switch (status) {
      OccupancyStatus.available => Colors.green.shade700,
      OccupancyStatus.full => Colors.red.shade700,
      OccupancyStatus.stale => Colors.orange.shade900,
      OccupancyStatus.unknown => Colors.grey.shade700,
    };
  }

  String _updatedLabel(DateTime? updatedAt, DateTime now) {
    if (updatedAt == null) {
      return 'No occupancy reading';
    }

    final age = now.difference(updatedAt);

    if (age.isNegative) {
      return 'Invalid reading timestamp';
    }

    if (age.inSeconds < 60) {
      return 'Updated just now';
    }

    if (age.inMinutes < 60) {
      return 'Updated ${age.inMinutes} min ago';
    }

    if (age.inHours < 24) {
      return 'Updated ${age.inHours} hr ago';
    }

    return 'Updated ${age.inDays} day(s) ago';
  }

  Widget _informationBanner(String message, IconData icon) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: colors.onSecondaryContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: colors.onSecondaryContainer),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Minimum capacity', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),

        DropdownButtonFormField<int>(
          key: ValueKey(_minimumCapacity),
          initialValue: _minimumCapacity,
          decoration: const InputDecoration(border: OutlineInputBorder()),
          items: const [
            DropdownMenuItem(value: 0, child: Text('Any capacity')),
            DropdownMenuItem(value: 2, child: Text('2+ seats')),
            DropdownMenuItem(value: 4, child: Text('4+ seats')),
            DropdownMenuItem(value: 6, child: Text('6+ seats')),
            DropdownMenuItem(value: 8, child: Text('8+ seats')),
          ],
          onChanged: (value) {
            setState(() {
              _minimumCapacity = value ?? 0;
            });
          },
        ),

        const SizedBox(height: 16),

        Text('Amenities', style: Theme.of(context).textTheme.titleSmall),

        const SizedBox(height: 8),

        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _amenities.map((amenity) {
            return FilterChip(
              label: Text(amenity),
              selected: _selectedAmenities.contains(amenity),
              onSelected: (selected) {
                setState(() {
                  if (selected) {
                    _selectedAmenities.add(amenity);
                  } else {
                    _selectedAmenities.remove(amenity);
                  }
                });
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildRoomCard(StudyRoom room, DateTime now, bool isUnverified) {
    final status = room.occupancyStatus(now);
    final availableSeats = room.availableSeats(now);

    final statusText =
        isUnverified &&
            (status == OccupancyStatus.available ||
                status == OccupancyStatus.full)
        ? 'Last known: ${_statusLabel(status)}'
        : _statusLabel(status);

    final statusColor = isUnverified
        ? Colors.grey.shade700
        : _statusColor(status);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.meeting_room_outlined),
                const SizedBox(width: 10),

                Expanded(
                  child: Text(
                    room.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),

                const SizedBox(width: 8),

                Flexible(
                  child: Text(
                    statusText,
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),
            Text(room.building),
            Text('Capacity: ${room.capacity} students'),

            const SizedBox(height: 12),

            if (isUnverified)
              const Text('Current availability is unverified.')
            else if (availableSeats != null)
              Text(
                availableSeats == 0
                    ? 'No seats available'
                    : '$availableSeats seats available',
              )
            else if (status == OccupancyStatus.stale)
              const Text('Occupancy needs a fresh reading.')
            else
              const Text('Occupancy information unavailable.'),

            if (!isUnverified &&
                availableSeats != null &&
                room.capacity > 0) ...[
              const SizedBox(height: 10),

              LinearProgressIndicator(
                value: room.occupiedSeats! / room.capacity,
                color: statusColor,
                minHeight: 6,
                semanticsLabel:
                    '${room.occupiedSeats} of ${room.capacity} seats occupied',
              ),
            ],

            const SizedBox(height: 12),

            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: room.amenities.map((amenity) {
                return Chip(
                  label: Text(amenity),
                  visualDensity: VisualDensity.compact,
                );
              }).toList(),
            ),

            const SizedBox(height: 8),

            Text(
              _updatedLabel(room.updatedAt, now),
              style: Theme.of(context).textTheme.bodySmall,
            ),

            const SizedBox(height: 4),

            const Text(
              'Simulated occupancy',
              style: TextStyle(fontStyle: FontStyle.italic),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<RoomSnapshot>(
      stream: _roomStream,
      builder: (context, snapshot) {
        final roomData = snapshot.data;
        final now = _now;

        final allRooms = roomData?.rooms ?? [];

        final filteredRooms = allRooms.where((room) {
          return room.matchesFilters(
            minimumCapacity: _minimumCapacity,
            requiredAmenities: _selectedAmenities.toList(),
          );
        }).toList();

        final isUnverified =
            roomData?.isFromCache == true || roomData?.hasPendingWrites == true;

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Find a Study Room',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            const Text(
              'Explore sample study spaces on the '
              'GSU Atlanta campus.',
            ),

            const SizedBox(height: 16),

            _informationBanner(
              'Room occupancy is simulated for demonstration. '
              'Use GSU reservations for actual bookings.',
              Icons.info_outline,
            ),

            const SizedBox(height: 16),

            FilledButton.icon(
              onPressed: _openReservations,
              icon: const Icon(Icons.open_in_new),
              label: const Text('Open GSU Reservations'),
            ),

            const SizedBox(height: 20),

            _buildFilters(),

            const SizedBox(height: 16),

            if (isUnverified)
              _informationBanner(
                'Showing cached or unconfirmed data. '
                'Current availability may be different.',
                Icons.cloud_off_outlined,
              ),

            if (snapshot.hasError)
              _informationBanner(
                'Unable to load study rooms. '
                'Check your connection and permissions.',
                Icons.error_outline,
              )
            else if (!snapshot.hasData)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${filteredRooms.length} rooms found',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  if (_minimumCapacity != 0 || _selectedAmenities.isNotEmpty)
                    TextButton(
                      onPressed: _clearFilters,
                      child: const Text('Clear filters'),
                    ),
                ],
              ),

              const SizedBox(height: 12),

              if (allRooms.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      isUnverified
                          ? 'No cached rooms available.'
                          : 'No study rooms have been added yet.',
                    ),
                  ),
                )
              else if (filteredRooms.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: Text('No rooms match your filters.')),
                )
              else
                ...filteredRooms.map(
                  (room) => _buildRoomCard(room, now, isUnverified),
                ),
            ],
          ],
        );
      },
    );
  }
}
