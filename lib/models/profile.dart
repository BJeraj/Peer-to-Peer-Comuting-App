/// A row of the `profiles` table. There is deliberately no role field:
/// a user can be a driver on one trip and a passenger on the next.
class Profile {
  const Profile({
    required this.id,
    required this.fullName,
    required this.phone,
  });

  final String id;
  final String fullName;
  final String phone;

  factory Profile.fromMap(Map<String, dynamic> map) {
    return Profile(
      id: map['id'] as String,
      fullName: (map['full_name'] as String?) ?? '',
      phone: (map['phone'] as String?) ?? '',
    );
  }
}
