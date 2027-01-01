import 'package:flutter_test/flutter_test.dart';
import 'package:memento/core/storage/native_storage.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('NativeStorageAdapter exposes transaction() without NoSuchMethodError', () async {
    final adapter = NativeStorageAdapter();
    // Verify the method signature exists and is callable on NativeStorageAdapter.
    expect(adapter.transaction, isA<Function>());
  });
}
