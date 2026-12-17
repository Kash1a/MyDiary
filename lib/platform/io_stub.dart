import 'dart:typed_data';

class File {
  File(this.path);
  final String path;

  File get absolute => this;
  Directory get parent => Directory('');

  Future<bool> exists() async => false;
  bool existsSync() => false;
  int lengthSync() => 0;
  Future<Uint8List> readAsBytes() async => Uint8List(0);
  Future<File> writeAsBytes(List<int> bytes, {bool flush = false}) async => this;
  Future<File> delete({bool recursive = false}) async => this;
}

class Directory {
  Directory(this.path);
  final String path;

  Future<bool> exists() async => false;
  Future<Directory> create({bool recursive = false}) async => this;
}

class FileSystemEntity {
  const FileSystemEntity();
}
