import 'package:mobile_app/features/auth/models/auth_tokens.dart';
import 'package:mobile_app/features/auth/services/token_storage.dart';

class InMemoryTokenStorage implements TokenStorage {
  AuthTokens? tokens;

  InMemoryTokenStorage([this.tokens]);

  @override
  Future<AuthTokens?> read() async => tokens;

  @override
  Future<void> save(AuthTokens tokens) async => this.tokens = tokens;

  @override
  Future<void> clear() async => tokens = null;
}
