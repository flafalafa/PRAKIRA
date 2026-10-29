class SsoRequest {
  final String provider;
  final String idToken;
  final String email;
  final String fullName;

  const SsoRequest({
    required this.provider,
    required this.idToken,
    required this.email,
    required this.fullName,
  });

  Map<String, dynamic> toJson() {
    return {
      'provider': provider,
      'id_token': idToken,
      'email': email,
      'full_name': fullName,
    };
  }
}
