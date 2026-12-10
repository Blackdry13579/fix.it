import 'package:bloc_test/bloc_test.dart';
import 'dart:typed_data';
import 'package:fixit_app/core/error/failure.dart';
import 'package:fixit_app/core/location/location_service.dart';
import 'package:fixit_app/core/result/result.dart';
import 'package:fixit_app/features/places/domain/entities/place.dart';
import 'package:fixit_app/features/places/domain/usecases/places_usecases.dart';
import 'package:fixit_app/features/tickets/domain/entities/ticket.dart';
import 'package:fixit_app/features/tickets/domain/entities/photo_attachment.dart';
import 'package:fixit_app/features/tickets/domain/usecases/tickets_usecases.dart';
import 'package:fixit_app/features/tickets/domain/usecases/upload_photo.dart';
import 'package:fixit_app/features/tickets/presentation/bloc/report_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/fixtures.dart';

class MockLocation extends Mock implements LocationService {}

class MockNearest extends Mock implements FindNearestPlace {}

class MockDuplicates extends Mock implements FindDuplicates {}

class MockPlusOne extends Mock implements AddPlusOne {}

class MockCreate extends Mock implements CreateTicket {}

class MockUploadPhoto extends Mock implements UploadPhoto {}

class FakeDraft extends Fake implements ReportDraft {}

void main() {
  late MockLocation location;
  late MockNearest nearest;
  late MockDuplicates duplicates;
  late MockPlusOne plusOne;
  late MockCreate create;
  late MockUploadPhoto upload;

  const place = Place(
    id: 'p1',
    name: 'Bâtiment A',
    kind: 'Bâtiment',
    rooms: [],
  );

  setUpAll(() => registerFallbackValue(FakeDraft()));

  setUp(() {
    location = MockLocation();
    nearest = MockNearest();
    duplicates = MockDuplicates();
    plusOne = MockPlusOne();
    create = MockCreate();
    upload = MockUploadPhoto();
  });

  ReportBloc build() => ReportBloc(
    locationService: location,
    findNearestPlace: nearest,
    findDuplicates: duplicates,
    addPlusOne: plusOne,
    createTicket: create,
    uploadPhoto: upload,
  );

  /// État où l'étape 2 est complète et prête pour l'étape 3.
  final ready = ReportState(
    step: 2,
    placeId: 'p1',
    placeName: 'Bâtiment A',
    categoryId: 'cat_elec',
    title: 'Lampe grillée',
    photos: [
      PhotoAttachment(
        bytes: Uint8List(0),
        name: 'photo.jpg',
        mime: 'image/jpeg',
        url: 'https://example.test/photo.jpg',
      ),
    ],
  );

  group('étape 1 : lieu', () {
    blocTest<ReportBloc, ReportState>(
      'continuer sans lieu : on reste à l’étape 1 avec un message',
      build: build,
      act: (b) => b.add(const ReportNextPressed()),
      expect: () => [
        isA<ReportState>()
            .having((s) => s.step, 'étape', 1)
            .having((s) => s.notice, 'notice', isNotNull),
      ],
    );

    blocTest<ReportBloc, ReportState>(
      'position trouvée : le lieu le plus proche est choisi',
      setUp: () {
        when(() => location.currentPosition()).thenAnswer(
          (_) async => const Ok(
            GeoPosition(latitude: 12.37, longitude: -1.51, accuracy: 8),
          ),
        );
        when(
          () => nearest(
            latitude: any(named: 'latitude'),
            longitude: any(named: 'longitude'),
          ),
        ).thenAnswer((_) async => const Ok(place));
      },
      build: build,
      act: (b) => b.add(const ReportLocateRequested()),
      verify: (b) {
        expect(b.state.geoStatus, GeoStatus.done);
        expect(b.state.placeId, 'p1');
        expect(b.state.autoPlace, true);
        expect(b.state.accuracy, 8);
      },
    );

    blocTest<ReportBloc, ReportState>(
      'si la recherche du lieu échoue, l’ancien lieu automatique est effacé',
      setUp: () {
        when(() => location.currentPosition()).thenAnswer(
          (_) async => const Ok(
            GeoPosition(latitude: 12.38, longitude: -1.52, accuracy: 10),
          ),
        );
        when(
          () => nearest(
            latitude: any(named: 'latitude'),
            longitude: any(named: 'longitude'),
          ),
        ).thenAnswer((_) async => const Err(NotFoundFailure()));
      },
      build: build,
      seed: () => const ReportState(
        geoStatus: GeoStatus.done,
        latitude: 12.37,
        longitude: -1.51,
        placeId: 'p1',
        placeName: 'Ancien lieu',
        autoPlace: true,
        room: 'Salle 1',
      ),
      act: (b) => b.add(const ReportLocateRequested()),
      verify: (b) {
        expect(b.state.geoStatus, GeoStatus.done);
        expect(b.state.placeId, isNull);
        expect(b.state.room, isNull);
        expect(b.state.autoPlace, false);
        expect(b.state.notice?.text, contains('Choisissez un lieu'));
      },
    );

    blocTest<ReportBloc, ReportState>(
      'position refusée : retour à idle avec un message',
      setUp: () => when(
        () => location.currentPosition(),
      ).thenAnswer((_) async => const Err(ServerFailure('GPS coupé'))),
      build: build,
      act: (b) => b.add(const ReportLocateRequested()),
      verify: (b) {
        expect(b.state.geoStatus, GeoStatus.idle);
        expect(b.state.notice, isNotNull);
        expect(b.state.notice!.isError, true);
      },
    );

    blocTest<ReportBloc, ReportState>(
      'choisir un lieu puis continuer : étape 2',
      build: build,
      act: (b) => b
        ..add(const ReportPlaceSelected(id: 'p1', name: 'Bâtiment A'))
        ..add(const ReportNextPressed()),
      verify: (b) {
        expect(b.state.step, 2);
        expect(b.state.placeId, 'p1');
        expect(b.state.autoPlace, false);
      },
    );
  });

  group('étape 2 : détails', () {
    final photo = PhotoAttachment(
      bytes: Uint8List.fromList([1, 2]),
      name: 'photo.jpg',
      mime: 'image/jpeg',
    );

    blocTest<ReportBloc, ReportState>(
      'échec du stockage : la photo est retirée et le message est une erreur',
      setUp: () => when(() => upload(photo)).thenAnswer(
        (_) async => const Err(
          ServerFailure('Le stockage des photos est indisponible.'),
        ),
      ),
      build: build,
      act: (bloc) => bloc.add(ReportPhotoPicked(photo)),
      verify: (bloc) {
        expect(bloc.state.photos, isEmpty);
        expect(bloc.state.notice?.isError, true);
        expect(
          bloc.state.notice?.text,
          'Le stockage des photos est indisponible.',
        );
      },
    );

    blocTest<ReportBloc, ReportState>(
      '« Autre » sans précision : le champ « other » est marqué en erreur',
      build: build,
      seed: () =>
          ready.copyWith(categoryId: 'cat_other', categoryIsOther: true),
      act: (b) => b.add(const ReportNextPressed()),
      verify: (b) {
        expect(b.state.step, 2);
        expect(b.state.invalidField, 'other');
      },
    );

    blocTest<ReportBloc, ReportState>(
      'titre vide : le champ « title » est marqué en erreur',
      build: build,
      seed: () => ready.copyWith(title: '  '),
      act: (b) => b.add(const ReportNextPressed()),
      verify: (b) {
        expect(b.state.step, 2);
        expect(b.state.invalidField, 'title');
      },
    );

    blocTest<ReportBloc, ReportState>(
      'écrire dans le titre efface l’erreur',
      build: build,
      seed: () => ready.copyWith(invalidField: 'title'),
      act: (b) => b.add(const ReportTitleChanged('Lampe')),
      verify: (b) => expect(b.state.invalidField, isNull),
    );

    blocTest<ReportBloc, ReportState>(
      'tout est rempli, pas de doublon : étape 3 sans avertissement',
      setUp: () => when(
        () => duplicates(categoryId: 'cat_elec', placeId: 'p1'),
      ).thenAnswer((_) async => const Ok(<Ticket>[])),
      build: build,
      seed: () => ready,
      act: (b) => b.add(const ReportNextPressed()),
      verify: (b) {
        expect(b.state.step, 3);
        expect(b.state.duplicate, isNull);
        expect(b.state.checkingDuplicate, false);
      },
    );

    blocTest<ReportBloc, ReportState>(
      'panne semblable trouvée : elle est proposée à l’étape 3',
      setUp: () => when(
        () => duplicates(categoryId: 'cat_elec', placeId: 'p1'),
      ).thenAnswer((_) async => Ok([demoTicket()])),
      build: build,
      seed: () => ready,
      act: (b) => b.add(const ReportNextPressed()),
      verify: (b) {
        expect(b.state.step, 3);
        expect(b.state.duplicate?.id, 't1');
      },
    );
  });

  group('étape 3 : envoi', () {
    blocTest<ReportBloc, ReportState>(
      '« Non, c’est différent » : l’avertissement disparaît',
      build: build,
      seed: () => ready.copyWith(step: 3, duplicate: demoTicket()),
      act: (b) => b.add(const ReportDuplicateIgnored()),
      verify: (b) {
        expect(b.state.duplicate, isNull);
        expect(b.state.ignoreDuplicate, true);
      },
    );

    blocTest<ReportBloc, ReportState>(
      '« C’est le même problème » : plusOneTicketId est rempli',
      setUp: () =>
          when(() => plusOne('t1')).thenAnswer((_) async => Ok(demoTicket())),
      build: build,
      seed: () => ready.copyWith(step: 3, duplicate: demoTicket()),
      act: (b) => b.add(const ReportPlusOnePressed('t1')),
      verify: (b) => expect(b.state.plusOneTicketId, 't1'),
    );

    blocTest<ReportBloc, ReportState>(
      'envoi réussi : created est rempli',
      setUp: () =>
          when(() => create(any())).thenAnswer((_) async => Ok(demoTicket())),
      build: build,
      seed: () => ready.copyWith(step: 3),
      act: (b) => b.add(const ReportSubmitted()),
      verify: (b) {
        expect(b.state.created?.id, 't1');
        expect(b.state.submitting, false);
        final draft =
            verify(() => create(captureAny())).captured.single as ReportDraft;
        expect(draft.title, 'Lampe grillée');
        expect(draft.placeId, 'p1');
        expect(draft.latitude, isNull); // pas de position envoyée
      },
    );

    blocTest<ReportBloc, ReportState>(
      'envoi refusé par le serveur : message, pas de created',
      setUp: () => when(
        () => create(any()),
      ).thenAnswer((_) async => const Err(NetworkFailure())),
      build: build,
      seed: () => ready.copyWith(step: 3),
      act: (b) => b.add(const ReportSubmitted()),
      verify: (b) {
        expect(b.state.created, isNull);
        expect(b.state.submitting, false);
        expect(b.state.notice, isNotNull);
      },
    );

    blocTest<ReportBloc, ReportState>(
      'erreur de validation du titre : retour aux détails avec le message du serveur',
      setUp: () => when(() => create(any())).thenAnswer(
        (_) async => const Err(
          ValidationFailure(
            'Données invalides',
            fieldErrors: {'title': 'Titre trop court'},
          ),
        ),
      ),
      build: build,
      seed: () => ready.copyWith(step: 3),
      act: (b) => b.add(const ReportSubmitted()),
      verify: (b) {
        expect(b.state.step, 2);
        expect(b.state.fieldErrors['title'], 'Titre trop court');
        expect(b.state.created, isNull);
      },
    );

    blocTest<ReportBloc, ReportState>(
      'retour : de l’étape 3 à l’étape 2',
      build: build,
      seed: () => ready.copyWith(step: 3),
      act: (b) => b.add(const ReportBackPressed()),
      verify: (b) => expect(b.state.step, 2),
    );
  });
}
