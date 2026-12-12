import 'package:equatable/equatable.dart';

class AppUser extends Equatable {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.bio = '',
  });

  final String id;
  final String name;
  final String email;
  final String bio;

  AppUser copyWith({String? name, String? bio}) => AppUser(
        id: id,
        name: name ?? this.name,
        email: email,
        bio: bio ?? this.bio,
      );

  @override
  List<Object?> get props => [id, name, email, bio];
}
