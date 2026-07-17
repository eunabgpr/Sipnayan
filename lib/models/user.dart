import 'package:hive/hive.dart';

class User {
  User(
      {required this.id,
      required this.email,
      required this.password,
      required this.name,
      this.xp = 0});

  final int id;
  final String email;
  final String password;
  final String name;
  int xp;
}

class UserAdapter extends TypeAdapter<User> {
  @override
  final int typeId = 0;

  @override
  User read(BinaryReader reader) {
    final id = reader.readInt();
    final email = reader.readString();
    final password = reader.readString();
    final name = reader.readString();
    final xp = reader.readInt();
    return User(id: id, email: email, password: password, name: name, xp: xp);
  }

  @override
  void write(BinaryWriter writer, User obj) {
    writer.writeInt(obj.id);
    writer.writeString(obj.email);
    writer.writeString(obj.password);
    writer.writeString(obj.name);
    writer.writeInt(obj.xp);
  }
}
