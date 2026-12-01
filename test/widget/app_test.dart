import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_town/app/app.dart';
import 'package:my_little_town/data/models/player_save.dart';
import 'package:my_little_town/data/repositories/player_save_repository.dart';
import 'package:my_little_town/presentation/screens/start_menu_screen.dart';

class _FakePlayerSaveRepository implements PlayerSaveRepository {
  PlayerSave? _save;

  @override
  Future<PlayerSave?> load() async => _save;

  @override
  Future<PlayerSave> loadOrCreate() async =>
      _save ?? PlayerSave.initial('local_player');

  @override
  Future<void> save(PlayerSave save) async {
    _save = save;
  }

  @override
  Future<void> delete() async {
    _save = null;
  }
}

void main() {
  testWidgets('MyLittleTownApp boots local save and shows start menu', (
    WidgetTester tester,
  ) async {
    final _FakePlayerSaveRepository saveRepository =
        _FakePlayerSaveRepository();

    await tester.pumpWidget(
      MyLittleTownApp(localSaveRepository: saveRepository),
    );
    await tester.pumpAndSettle();

    expect(find.byType(StartMenuScreen), findsOneWidget);
    expect(find.text('My Little Town: Pixel Days'), findsOneWidget);
  });
}
