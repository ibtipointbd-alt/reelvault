import 'package:flutter_test/flutter_test.dart';
import 'package:reelvault/data/local_store.dart';
import 'package:reelvault/data/vault_storage.dart';
import 'package:reelvault/main.dart';
import 'package:reelvault/models/file_item.dart';
import 'package:reelvault/theme/app_theme.dart';

void main() {
  testWidgets('Starts clean with zero demo files and switches tabs', (tester) async {
    final store = LocalStore(storage: MemoryVaultStorage());
    await store.load();

    await tester.pumpWidget(ReelVaultApp(store: store));
    await tester.pumpAndSettle();

    expect(find.text('ReelVault'), findsOneWidget);
    expect(find.text('Offline • 0 MB'), findsOneWidget);
    expect(find.text('Clean offline library'), findsOneWidget);

    await tester.tap(find.byTooltip('Categories'));
    await tester.pumpAndSettle();
    expect(find.text('Storage Categories'), findsOneWidget);
    expect(find.text('ZIP & Archives'), findsOneWidget);

    await tester.tap(find.byTooltip('Queue'));
    await tester.pumpAndSettle();
    expect(find.text('Queue is empty'), findsOneWidget);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Theme & Appearance'), findsOneWidget);
    expect(find.text('Wine Maroon'), findsOneWidget);
  });

  test('Categorizes imported files, manages queue, notes, and JSON backup', () async {
    final storage = MemoryVaultStorage();
    final store = LocalStore(storage: storage);
    await store.load();

    final added = store.importFiles(const [
      ImportedFileData(
        name: 'clip.mp4',
        path: '/storage/DCIM/clip.mp4',
        extension: 'mp4',
        sizeBytes: 12 * 1024 * 1024,
      ),
      ImportedFileData(
        name: 'archive.zip',
        path: '/storage/Downloads/archive.zip',
        extension: 'zip',
        sizeBytes: 3 * 1024 * 1024,
      ),
      ImportedFileData(
        name: 'clip.mp4',
        path: '/storage/DCIM/clip.mp4',
        extension: 'mp4',
        sizeBytes: 12 * 1024 * 1024,
      ),
    ]);

    expect(added, 2);
    expect(store.countByKind(MediaKind.videos), 1);
    expect(store.countByKind(MediaKind.archives), 1);

    final video = store.allFiles.firstWhere((f) => f.kind == MediaKind.videos);
    store.toggleQueue(video.id);
    store.addNote(video.id, '01:15', 'Key highlight');
    store.setPreset(BrandPreset.wineMaroon);

    expect(store.queue.length, 1);
    expect(store.allFiles.firstWhere((f) => f.id == video.id).notes.length, 1);

    final backupJson = store.exportJson();
    store.clearAllData(resetAppearance: true);
    expect(store.allFiles, isEmpty);
    expect(store.preset, BrandPreset.forestGreen);

    final error = store.importJson(backupJson);
    expect(error, isNull);
    expect(store.allFiles.length, 2);
    expect(store.queue.length, 1);
    expect(store.preset, BrandPreset.wineMaroon);
  });
}
