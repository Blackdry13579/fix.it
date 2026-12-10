import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:fixit_app/core/result/result.dart';
import 'package:fixit_app/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:fixit_app/features/profile/presentation/cubit/settings_cubit.dart';
import 'package:fixit_app/features/stats/domain/entities/stats_data.dart';
import 'package:fixit_app/features/stats/domain/repositories/stats_repository.dart';
import 'package:fixit_app/features/stats/domain/usecases/get_stats.dart';
import 'package:fixit_app/features/stats/presentation/bloc/stats_bloc.dart';
import 'package:fixit_app/features/stats/presentation/pages/stats_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _Notifications extends MockBloc<NotificationsEvent, NotificationsState>
    implements NotificationsBloc {}

class _Repo implements StatsRepository {
  DateTime? start, end;
  int calls = 0;
  @override
  Future<Result<StatsData>> load({required int days}) async => const Ok(_data);
  @override
  Future<Result<StatsData>> loadPeriod({DateTime? start, DateTime? end}) async {
    this.start = start;
    this.end = end;
    calls++;
    return const Ok(_data);
  }
}

const _data = StatsData(
  days: 7,
  total: 0,
  resolutionRate: 0,
  averageResolutionHours: 0,
  byPlace: {},
  byCategory: {},
  statusCounts: {'fresh': 0, 'active': 0, 'closed': 0, 'blocked': 0},
);

void main() {
  setUpAll(() async {
    final font = File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf');
    if (await font.exists()) {
      final data = await font.readAsBytes();
      for (final family in ['Roboto', 'Poppins']) {
        final loader = FontLoader(family)
          ..addFont(Future.value(ByteData.sublistView(data)));
        await loader.load();
      }
    }
  });
  testWidgets('périodes calendrier, onglets et calendrier personnalisé', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = _Repo();
    final stats = StatsBloc(GetStats(repo));
    final notifications = _Notifications();
    final settings = SettingsCubit();
    addTearDown(stats.close);
    addTearDown(settings.close);
    when(
      () => notifications.state,
    ).thenReturn(const NotificationsState(status: LoadStatus.loaded));
    final router = GoRouter(
      routes: [GoRoute(path: '/', builder: (_, __) => const StatsPage())],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<StatsBloc>.value(value: stats),
          BlocProvider<NotificationsBloc>.value(value: notifications),
          BlocProvider<SettingsCubit>.value(value: settings),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    final now = DateTime.now();
    expect(repo.start, DateTime(now.year, now.month));
    expect(repo.end, DateTime(now.year, now.month + 1));
    await tester.tap(find.byTooltip('Choisir la période'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cette semaine').last);
    await tester.pumpAndSettle();
    final today = DateTime(now.year, now.month, now.day);
    expect(
      repo.start,
      DateTime(today.year, today.month, today.day - today.weekday + 1),
    );
    expect(
      repo.end,
      DateTime(repo.start!.year, repo.start!.month, repo.start!.day + 7),
    );
    await tester.tap(find.text('Équipe'));
    await tester.pumpAndSettle();
    expect(find.text('Aucune intervention'), findsOneWidget);
    await tester.tap(find.byTooltip('Choisir la période'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Toutes les dates').last);
    await tester.pumpAndSettle();
    expect(repo.start, isNull);
    expect(repo.end, isNull);
    await tester.tap(find.byTooltip('Choisir la période'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Période personnalisée').last);
    await tester.pumpAndSettle();
    expect(find.byType(DateRangePickerDialog), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  test(
    'une réponse lente ne remplace pas la dernière période choisie',
    () async {
      final first = Completer<Result<StatsData>>(),
          second = Completer<Result<StatsData>>();
      final repo = _SlowRepo(first, second);
      final bloc = StatsBloc(GetStats(repo));
      final a = DateTime(2025, 1, 1),
          b = DateTime(2025, 2, 1),
          c = DateTime(2025, 3, 1);
      bloc.add(StatsRequested.range(a, b));
      await Future<void>.delayed(Duration.zero);
      bloc.add(StatsRequested.range(b, c));
      await Future<void>.delayed(Duration.zero);
      second.complete(const Ok(_data));
      await Future<void>.delayed(Duration.zero);
      first.complete(const Ok(_data));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.start, b);
      expect(bloc.state.end, c);
      await bloc.close();
    },
  );
}

class _SlowRepo implements StatsRepository {
  _SlowRepo(this.first, this.second);
  final Completer<Result<StatsData>> first, second;
  int calls = 0;
  @override
  Future<Result<StatsData>> load({required int days}) async => const Ok(_data);
  @override
  Future<Result<StatsData>> loadPeriod({DateTime? start, DateTime? end}) =>
      calls++ == 0 ? first.future : second.future;
}
