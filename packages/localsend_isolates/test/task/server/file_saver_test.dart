import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_isolates/rust/frb_generated.dart';
import 'package:localsend_isolates/src/task/server/file_saver.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tempDir;

  setUpAll(() {
    RustLib.initMock(api: _MockRustLibApi());
  });

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('file_saver_test');
  });

  tearDown(() {
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  Future<String> digest(String parentDirectory, String fileName) async {
    final (path, _, _) = await digestFilePathAndPrepareDirectory(
      parentDirectory: parentDirectory,
      fileName: fileName,
      createdDirectories: {},
    );
    return path;
  }

  test('creates the destination directory when it does not exist', () async {
    final destination = p.join(tempDir.path, 'gone');
    final path = await digest(destination, 'file.txt');

    expect(Directory(destination).existsSync(), isTrue);
    expect(path, p.join(destination, 'file.txt'));
  });

  test('creates the sub-directories of a folder transfer', () async {
    final path = await digest(tempDir.path, p.join('outer', 'inner', 'file.txt'));

    expect(Directory(p.join(tempDir.path, 'outer', 'inner')).existsSync(), isTrue);
    expect(path, p.join(tempDir.path, 'outer', 'inner', 'file.txt'));
  });

  test('keeps an existing directory and its content', () async {
    File(p.join(tempDir.path, 'file.txt')).writeAsStringSync('hello');

    final path = await digest(tempDir.path, 'file.txt');

    expect(path, p.join(tempDir.path, 'file (2).txt'));
    expect(File(p.join(tempDir.path, 'file.txt')).readAsStringSync(), 'hello');
  });

  test('still rejects path traversal', () async {
    await expectLater(
      digest(tempDir.path, p.join('..', 'escaped', 'file.txt')),
      throwsA('Path traversal detected'),
    );
  });

  test('saves under an alternative name when a directory occupies the incoming name', () async {
    final existingDirectory = Directory(p.join(tempDir.path, 'file.txt'))..createSync();
    final existingContent = File(p.join(existingDirectory.path, 'keep.txt'))..writeAsStringSync('keep');
    final existingFile = File(p.join(tempDir.path, 'file (2).txt'))..writeAsStringSync('existing');

    final path = await digest(tempDir.path, 'file.txt');
    await File(path).writeAsString('received');

    expect(path, p.join(tempDir.path, 'file (3).txt'));
    expect(File(path).readAsStringSync(), 'received');
    expect(existingContent.readAsStringSync(), 'keep');
    expect(existingFile.readAsStringSync(), 'existing');
  });

  group('CBZ auto-folder routing', () {
    test('detects .cbz extensions case-insensitively', () {
      expect(isCbzFileName('One Piece 01.cbz'), isTrue);
      expect(isCbzFileName('Manga/Ch02.CBZ'), isTrue);
      expect(isCbzFileName('notes.txt'), isFalse);
      expect(isCbzFileName('archive.cbz.zip'), isFalse);
    });

    test('resolves stem subfolder and strips incoming folder prefixes', () {
      expect(resolveCbzRelativePath('One Piece 01.cbz'), 'One Piece 01/One Piece 01.cbz');
      expect(resolveCbzRelativePath(p.join('outer', 'series', 'Ch.02.CBZ')), 'Ch.02/Ch.02.CBZ');
      expect(resolveCbzRelativePath('.cbz'), 'cbz/.cbz');
      expect(resolveCbzRelativePath('plain.pdf'), 'plain.pdf');
      expect(() => resolveCbzRelativePath(p.join('..', 'evil.cbz')), throwsA('Path traversal detected'));
    });

    test('routes .cbz files into cbzDestinationDirectory/<stem>/<file.cbz> and keeps others in destinationDirectory', () async {
      final cbzDest = p.join(tempDir.path, 'manga');
      final cacheDest = p.join(tempDir.path, 'cache');

      final cbzTarget = await prepareFileSaveTarget(
        destinationDirectory: tempDir.path,
        cacheDirectory: cacheDest,
        fileName: p.join('incoming', 'Dandadan 01.cbz'),
        saveToGallery: true,
        createdDirectories: {},
        cbzDestinationDirectory: cbzDest,
        cbzCreatedDirectories: {},
      );
      expect(cbzTarget.path, p.join(cbzDest, 'Dandadan 01', 'Dandadan 01.cbz'));
      expect(Directory(p.join(cbzDest, 'Dandadan 01')).existsSync(), isTrue);

      File(cbzTarget.path!).writeAsStringSync('first');
      final dupTarget = await prepareFileSaveTarget(
        destinationDirectory: tempDir.path,
        cacheDirectory: cacheDest,
        fileName: 'Dandadan 01.cbz',
        saveToGallery: false,
        createdDirectories: {},
        cbzDestinationDirectory: cbzDest,
        cbzCreatedDirectories: {},
      );
      expect(dupTarget.path, p.join(cbzDest, 'Dandadan 01', 'Dandadan 01 (2).cbz'));

      final normalTarget = await prepareFileSaveTarget(
        destinationDirectory: tempDir.path,
        cacheDirectory: cacheDest,
        fileName: 'readme.txt',
        saveToGallery: false,
        createdDirectories: {},
        cbzDestinationDirectory: cbzDest,
        cbzCreatedDirectories: {},
      );
      expect(normalTarget.path, p.join(tempDir.path, 'readme.txt'));
    });
  });
}

/// The sanitizer lives in the Rust library, which is not loaded in unit tests.
class _MockRustLibApi implements RustLibApi {
  @override
  String crateApiFilenameSanitizeFileName({required String name}) => name;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnsupportedError('Not mocked: ${invocation.memberName}');
}
