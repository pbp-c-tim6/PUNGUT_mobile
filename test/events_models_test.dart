import 'package:flutter_test/flutter_test.dart';
import 'package:pungut/modules/events/models.dart';

void main() {
  group('CleanupEvent JSON', () {
    test('parses an API event including status, cover and join state', () {
      final event = CleanupEvent.fromJson({
        'id': 7,
        'title': 'Bersih taman',
        'description': 'Aksi komunitas',
        'location_name': 'Taman Kota',
        'latitude': '-6.20',
        'longitude': '106.80',
        'event_date': '2026-12-10T02:00:00Z',
        'event_end': '2026-12-10T04:00:00Z',
        'quota': 20,
        'category': 'park',
        'category_label': 'Taman kota',
        'status': 'published',
        'cover_image': '/media/events/cover.jpg',
        'lifecycle_status': 'not_started',
        'lifecycle_status_label': 'Belum Dimulai',
        'organizer': 'chelly',
        'organizer_display_name': 'Chelly',
        'participant_count': 5,
        'is_joined': true,
        'can_cancel_join': true,
      });

      expect(event.id, 7);
      expect(event.categoryLabel, 'Taman kota');
      expect(event.eventDate, DateTime.utc(2026, 12, 10, 2));
      expect(event.latitude, -6.2);
      expect(event.coverImage, '/media/events/cover.jpg');
      expect(event.participantCount, 5);
      expect(event.isJoined, isTrue);
      expect(event.canCancelJoin, isTrue);
    });

    test('keeps publication, lifecycle, and archive states independent', () {
      final event = CleanupEvent.fromJson({
        'id': 19,
        'title': 'Draf yang diarsipkan',
        'status': 'draft',
        'lifecycle_status': 'not_started',
        'is_archived': true,
      });

      expect(event.status, 'draft');
      expect(event.lifecycleStatus, 'not_started');
      expect(event.isArchived, isTrue);
      expect(event.eventDate, isNull);
    });

    test('accepts paginated lists and optional fields', () {
      final events = CleanupEvent.listFromJson({
        'results': [
          {'id': 1, 'title': 'Event'},
        ],
      });

      expect(events, hasLength(1));
      expect(events.single.locationName, isEmpty);
      expect(events.single.eventDate, isNull);
    });
  });

  group('LocationReport JSON', () {
    test('parses report evidence and verified contribution status', () {
      final report = LocationReport.fromJson({
        'id': 12,
        'title': 'Sampah plastik',
        'reporter': 'chelly',
        'reporter_display_name': 'Chelly',
        'is_owner': true,
        'location_name': 'Tepi sungai',
        'category': 'plastic',
        'category_label': 'Sampah Plastik',
        'urgency': 'high',
        'urgency_label': 'Mendesak',
        'photo_file': '/media/reports/evidence.png',
        'cleanup_status': 'cleaned',
        'cleanup_status_label': 'Sudah dilakukan clean-up',
        'collected_weight_kg': '2.50',
        'verification_status': 'verified',
        'verification_status_label': 'Verified',
        'is_verified_contribution': true,
        'submission_key': 'test-key',
      });

      expect(report.id, 12);
      expect(report.isOwner, isTrue);
      expect(report.photoFile, '/media/reports/evidence.png');
      expect(report.collectedWeightKg, 2.5);
      expect(report.isVerifiedContribution, isTrue);
      expect(report.verificationStatusLabel, 'Verified');
    });

    test('reports invalid response shapes clearly', () {
      expect(
        () => LocationReport.listFromJson({'not': 'a list'}),
        throwsFormatException,
      );
    });
  });

  test('EventComment parses author and current like state', () {
    final comment = EventComment.fromJson({
      'id': 3,
      'user': 'chelly',
      'author_display_name': 'Chelly',
      'content': 'Saya ikut!',
      'created_at': '2026-12-07T10:00:00Z',
      'like_count': 2,
      'is_liked': true,
    });

    expect(comment.authorDisplayName, 'Chelly');
    expect(comment.content, 'Saya ikut!');
    expect(comment.likeCount, 2);
    expect(comment.copyWith(isLiked: false).isLiked, isFalse);
  });
}
