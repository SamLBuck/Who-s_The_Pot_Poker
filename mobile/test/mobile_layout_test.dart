import 'dart:async';
import 'player_controller_screen_test.dart' as fixtures;
import 'package:whos_the_pot/src/models/table_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:whos_the_pot/src/features/connection/connection_setup_screen.dart';
import 'package:whos_the_pot/src/features/player/player_controller_screen.dart';
import 'package:whos_the_pot/src/features/table/table_display_screen.dart';
import 'package:whos_the_pot/src/models/private_player_state.dart';
import 'package:whos_the_pot/src/models/room_state.dart';
import 'package:whos_the_pot/src/network/connection_profile_repository.dart';
import 'package:whos_the_pot/src/network/connection_service.dart';
import 'package:whos_the_pot/src/network/transport_policy.dart';

void main() {
  const safePadding = EdgeInsets.only(top: 44, bottom: 34);
  final sizes = <Size>[
    const Size(360, 640),
    const Size(640, 360),
    const Size(800, 1280),
    const Size(1280, 800),
    const Size(390, 844),
    const Size(844, 390),
    const Size(1024, 1366),
    const Size(1366, 1024),
  ];

  for (final size in sizes) {
    for (final scale in <double>[1, 2]) {
      testWidgets('core modes fit $size at ${scale}x text', (tester) async {
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final service = ConnectionService(
          repository: ConnectionProfileRepository.inMemory(),
          transportPolicy:
              const TransportPolicy(allowDevelopmentCleartext: true),
          httpClient: MockClient((_) async => throw StateError('not called')),
        );
        const room = RoomState(
          code: 'ROOM',
          players: [PlayerPreview(id: 'p1', name: 'Ava', chips: 1000)],
        );
        final controllers = <StreamController<dynamic>>[];
        addTearDown(() async {
          for (final controller in controllers) {
            await controller.close();
          }
        });
        StreamController<T> openController<T>() {
          final controller = StreamController<T>();
          controllers.add(controller);
          return controller;
        }

        final tableUpdates = openController<TableState>()
          ..add(TableState.fromJson({
            'roomCode': 'ROOM',
            'handId': 'h1',
            'actionVersion': 4,
            'street': 'flop',
            'pot': 30,
            'handComplete': true,
            'communityCards': [
              {'rank': 'ACE', 'suit': 'HEARTS'}
            ],
            'players': [
              {'id': 'p1', 'name': 'Ava', 'chips': 980, 'acting': false}
            ],
            'result': {
              'completionReason': 'FOLD_WIN',
              'summary': 'Ava wins 30 chips.',
              'awards': [
                {'playerId': 'p1', 'chips': 30}
              ],
              'communityCards': [],
              'revealedHands': [],
            },
          }));
        final screens = <({Widget widget, List<Finder> critical})>[
          (
            widget: ConnectionSetupScreen(
              connectionSession: service,
              onConnected: () {},
            ),
            critical: [
              find.byKey(const Key('backend-origin-field')),
              find.byKey(const Key('test-connection-button')),
            ],
          ),
          (
            widget: TableDisplayScreen(
              initialRoom: room,
              administratorId: 'admin',
              roomUpdates: openController<RoomState>().stream,
              tableUpdates: tableUpdates.stream,
            ),
            critical: [
              find.byKey(const Key('board-card-0')),
              find.widgetWithText(FilledButton, 'Start Next Hand'),
            ],
          ),
          (
            widget: PlayerControllerScreen(
              initialRoom: room,
              playerName: 'Ava',
              playerId: 'p1',
              roomUpdates: openController<RoomState>().stream,
              playerUpdates: (openController<PrivatePlayerState>()
                    ..add(fixtures.state()))
                  .stream,
            ),
            critical: [
              find.text('A♥'),
              find.widgetWithText(OutlinedButton, 'Fold'),
            ],
          ),
        ];

        for (final screen in screens) {
          await tester.pumpWidget(MaterialApp(
            theme: ThemeData(
                platform: sizes.indexOf(size) >= 4
                    ? TargetPlatform.iOS
                    : TargetPlatform.android),
            home: MediaQuery(
              data: MediaQueryData(
                size: size,
                padding: safePadding,
                textScaler: TextScaler.linear(scale),
              ),
              child: screen.widget,
            ),
          ));
          await tester.pump();
          expect(tester.takeException(), isNull);

          final viewport = find.byType(ListView).first;
          _expectViewportInsideSafeArea(tester, viewport, size, safePadding);
          for (final critical in screen.critical) {
            await tester.scrollUntilVisible(
              critical,
              200,
              scrollable: find.byType(Scrollable).first,
            );
            await tester.pump();
            expect(tester.takeException(), isNull);
            expect(critical, findsOneWidget);
            _expectFinderInside(tester, critical, viewport);
          }
        }
      });
    }
  }
}

void _expectViewportInsideSafeArea(
  WidgetTester tester,
  Finder viewport,
  Size surface,
  EdgeInsets safePadding,
) {
  final rect = tester.getRect(viewport);
  expect(rect.left, greaterThanOrEqualTo(0));
  expect(rect.top, greaterThanOrEqualTo(safePadding.top));
  expect(rect.right, lessThanOrEqualTo(surface.width));
  expect(rect.bottom, lessThanOrEqualTo(surface.height - safePadding.bottom));
  expect(rect.width, greaterThan(0));
  expect(rect.height, greaterThan(0));
}

void _expectFinderInside(
  WidgetTester tester,
  Finder finder,
  Finder viewport,
) {
  final target = tester.getRect(finder);
  final bounds = tester.getRect(viewport);
  const tolerance = 0.5;
  expect(target.left, greaterThanOrEqualTo(bounds.left - tolerance));
  expect(target.top, greaterThanOrEqualTo(bounds.top - tolerance));
  expect(target.right, lessThanOrEqualTo(bounds.right + tolerance));
  expect(target.bottom, lessThanOrEqualTo(bounds.bottom + tolerance));
}
