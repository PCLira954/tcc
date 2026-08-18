import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/posto_model.dart';

class PostoService {
  // Use 10.0.2.2 para Emulador Android no Windows, ou 'localhost' se testar na Web/Windows Desktop
  static const String baseUrl = 'http://192.168.0.106:3000/api';

  static Future<List<Posto>> buscarPostos() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/postos'));

      if (response.statusCode == 200) {
        List<dynamic> body = jsonDecode(response.body);
        return body.map((dynamic item) => Posto.fromJson(item)).toList();
      } else {
        throw Exception('Falha ao carregar postos');
      }
    } catch (e) {
      print('Erro ao buscar postos: $e');
      rethrow;
    }
  }

  static Future<bool> atualizarPreco({
    required String postoId,
    required int combustivelId,
    required double preco,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/postos/preco'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'posto_id': postoId,
          'combustivel_id': combustivelId,
          'preco': preco,
        }),
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Erro ao enviar preço: $e');
      return false;
    }
  }
}