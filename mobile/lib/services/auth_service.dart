import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'posto_service.dart';

class AuthService {
  static const String baseUrl = PostoService.baseUrl;

  static Future<Map<String, dynamic>> login(String email, String senha) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'senha': senha}),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', data['token']);
        await prefs.setString('user_nome', data['user']['nome']);
        return {'sucesso': true, 'token': data['token'], 'user': data['user']};
      } else {
        return {'sucesso': false, 'mensagem': data['error'] ?? 'Erro no login'};
      }
    } catch (e) {
      return {'sucesso': false, 'mensagem': 'Erro de conexão com o servidor.'};
    }
  }

  static Future<Map<String, dynamic>> registrar(String nome, String email, String senha) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'nome': nome, 'email': email, 'senha': senha}),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 201) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', data['token']);
        await prefs.setString('user_nome', data['user']['nome']);
        return {'sucesso': true, 'token': data['token'], 'user': data['user']};
      } else {
        return {'sucesso': false, 'mensagem': data['error'] ?? 'Erro no cadastro'};
      }
    } catch (e) {
      return {'sucesso': false, 'mensagem': 'Erro de conexão com o servidor.'};
    }
  }

  static Future<bool> isLogado() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey('token');
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}