class User {
  final int? id;
  final String firstName;
  final String middleName;
  final String lastName;
  final String email;
  final String password;
  final String dateOfBirth;
  final String address;
  final String phone;

  User({
    this.id,
    required this.firstName,
    required this.middleName,
    required this.lastName,
    required this.email,
    required this.password,
    required this.dateOfBirth,
    required this.address,
    required this.phone,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'firstName': firstName,
      'middleName': middleName,
      'lastName': lastName,
      'email': email,
      'password': password,
      'dateOfBirth': dateOfBirth,
      'address': address,
      'phone': phone,
    };
  }

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'] as int?,
      firstName: map['firstName'] as String,
      middleName: map['middleName'] as String,
      lastName: map['lastName'] as String,
      email: map['email'] as String,
      password: map['password'] as String,
      dateOfBirth: map['dateOfBirth'] as String,
      address: map['address'] as String,
      phone: map['phone'] as String,
    );
  }
}
