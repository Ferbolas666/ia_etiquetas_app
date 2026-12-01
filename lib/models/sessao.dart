import 'usuario.dart';
import 'empresa.dart';

class Sessao {
  final String token;
  final Usuario usuario;
  final Empresa empresa; // Sem a interrogação. O erro de null some.

  Sessao({
    required this.token,
    required this.usuario,
    required this.empresa,
  });
}