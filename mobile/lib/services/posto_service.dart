import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/posto_model.dart';

class PostoService {
  // ATENÇÃO: Substitua pelo IP da sua máquina no ipconfig (ex: 192.168.1.15)
  static const String baseUrl = 'http://192.168.0.115:3000/api';

  static Future<List<Posto>> buscarPostos() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/postos'))
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        List<dynamic> body = jsonDecode(response.body);
        print('Postos recebidos do backend: ${body.length}');
        return body.map((dynamic item) => Posto.fromJson(item)).toList();
      } else {
        print('Erro no servidor HTTP: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      print('Erro ao converter JSON ou conectar na API: $e');
      return [];
    }
  }

  static Future<bool> atualizarPreco({
    required String postoId,
    required int combustivelId,
    required double preco,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/postos/$postoId/precos'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'combustivel_id': combustivelId,
          'preco': preco,
        }),
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      print('Erro ao atualizar preço: $e');
      return false;
    }
  }
}