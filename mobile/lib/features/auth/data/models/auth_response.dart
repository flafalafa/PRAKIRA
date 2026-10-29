import 'package:equatable/equatable.dart';

class AuthResponse extends Equatable {
  final String accessToken;
  final String refreshToken;
  final String tokenType;
  final int accessTokenExpiresIn;
  final String? fullName;
  final String? email;
  final String? provider;

  const AuthResponse({
    required this.accessToken,
    required this.refreshToken,
    required this.tokenType,
    required this.accessTokenExpiresIn,
    this.fullName,
    this.email,
    this.provider,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      accessToken: json['access_token'] as String,
      refreshToken: json['refresh_token'] as String,
      tokenType: json['token_type'] as String? ?? 'bearer',
      accessTokenExpiresIn: json['access_token_expires_in'] as int? ?? 3600,
      fullName: json['full_name'] as String?,
      email: json['email'] as String?,
      provider: json['provider'] as String?,
    );
  }

  @override
  List<Object?> get props =>
      [accessToken, refreshToken, tokenType, accessTokenExpiresIn];
}

class MessageResponse extends Equatable {
  final String message;

  const MessageResponse({required this.message});

  factory MessageResponse.fromJson(Map<String, dynamic> json) {
    return MessageResponse(message: json['message'] as String? ?? '');
  }

  @override
  List<Object?> get props => [message];
}
