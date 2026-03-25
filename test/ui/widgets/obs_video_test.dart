import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_companion/models/grid_widget.dart';
import 'package:stream_companion/ui/widgets/obs_video.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

abstract class MockPlayerInterface {
  Future<void> setProperty(String key, String value);
  Completer<void> get videoControllerCompleter;
}

class MockNativePlayer extends Mock implements PlatformPlayer, MockPlayerInterface {}

class MockVideoController extends Mock implements VideoController {}

class FakePlayer extends Fake implements Player {
  final PlatformPlayer _platform;
  bool openCalled = false;
  String? openedUrl;

  FakePlayer(this._platform);

  @override
  PlatformPlayer get platform => _platform;

  @override
  Future<int> get handle async => 0;

  @override
  Future<void> open(Playable playable, {bool play = true}) async {
    print('FakePlayer: open called');
    openCalled = true;
    if (playable is Media) {
      openedUrl = playable.uri;
    }
  }

  @override
  Future<void> dispose() async {
    print('FakePlayer: dispose called');
  }
}

void main() {
  late FakePlayer fakePlayer;
  late MockNativePlayer mockPlatform;
  late MockVideoController mockVideoController;

  setUp(() {
    print('setUp: start');
    mockPlatform = MockNativePlayer();
    mockVideoController = MockVideoController();
    fakePlayer = FakePlayer(mockPlatform);

    when(() => mockPlatform.videoControllerCompleter)
        .thenReturn(Completer<void>()..complete());
    
    // Use explicit matchers if any() is problematic
    when(() => mockPlatform.setProperty(any(), any())).thenAnswer((_) async {
       print('mockPlatform.setProperty called via when');
    });
    print('setUp: end');
  });

  setUpAll(() {
    print('setUpAll: start');
    // registerFallbackValue(FakeMedia()); // Not needed if we don't use it in any()
    print('setUpAll: end');
  });

  Widget createWidgetUnderTest(GridWidget gridWidget) {
    print('createWidgetUnderTest: creating ObsVideo');
    return MaterialApp(
      home: Scaffold(
        body: ObsVideo(
          widget: gridWidget,
          player: fakePlayer,
          videoController: mockVideoController,
          videoBuilder: (context, controller) => Container(
            key: const Key('video_placeholder'),
            child: const Text('Video Placeholder'),
          ),
        ),
      ),
    );
  }

  testWidgets('ObsVideo shows error when RTSP URL is missing', (WidgetTester tester) async {
    print('Test: rtspUrl missing - start');
    final gridWidget = GridWidget(
      id: '1',
      x: 0,
      y: 0,
      width: 1,
      height: 1,
      type: WidgetType.video,
      data: {}, // No rtspUrl
    );

    await tester.pumpWidget(createWidgetUnderTest(gridWidget));
    await tester.pump();

    expect(find.text('No RTSP URL provided'), findsOneWidget);
    print('Test: rtspUrl missing - end');
  });

  testWidgets('ObsVideo shows loading indicator initially', (WidgetTester tester) async {
    print('Test: loading indicator - start');
    final gridWidget = GridWidget(
      id: '1',
      x: 0,
      y: 0,
      width: 1,
      height: 1,
      type: WidgetType.video,
      data: {'rtspUrl': 'rtsp://example.com/live'},
    );

    await tester.pumpWidget(createWidgetUnderTest(gridWidget));
    
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    print('Test: loading indicator - end');
  });

  testWidgets('ObsVideo initializes player with RTSP URL', (WidgetTester tester) async {
    print('Test: player initialization - start');
    final gridWidget = GridWidget(
      id: '1',
      x: 0,
      y: 0,
      width: 1,
      height: 1,
      type: WidgetType.video,
      data: {'rtspUrl': 'rtsp://example.com/live'},
    );

    await tester.pumpWidget(createWidgetUnderTest(gridWidget));
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    print('Test: checking fakePlayer state');
    expect(fakePlayer.openCalled, true);
    expect(fakePlayer.openedUrl, 'rtsp://example.com/live');
    verify(() => mockPlatform.setProperty('profile', 'low-latency')).called(1);
    print('Test: player initialization - end');
  });

  testWidgets('ObsVideo renders videoBuilder placeholder when initialized', (WidgetTester tester) async {
    print('Test: placeholder rendering - start');
    final gridWidget = GridWidget(
      id: '1',
      x: 0,
      y: 0,
      width: 1,
      height: 1,
      type: WidgetType.video,
      data: {'rtspUrl': 'rtsp://example.com/live'},
    );

    await tester.pumpWidget(createWidgetUnderTest(gridWidget));
    await tester.pump();

    expect(find.byKey(const Key('video_placeholder')), findsOneWidget);
    print('Test: placeholder rendering - end');
  });
}
