import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/posto_model.dart';

class PostoService {
  static const String baseUrl = 'https://gasolina-facil-api.onrender.com/api';

  static Future<List<Posto>> buscarPostos() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/postos'))
          .timeout(const Duration(seconds: 60));

      if (response.statusCode == 200) {
        List<dynamic> body = jsonDecode(response.body);
        return body.map((dynamic item) => Posto.fromJson(item)).toList();
      } else {
        return [];
      }
    } catch (e) {
      print('Erro ao buscar postos: $e');
      return [];
    }
  }

  static Future<bool> atualizarPreco({
    required String postoId, // Alterado para String (suporta UUID)
    required int combustivelId,
    required double preco,
    String? caminhoImagem,
  }) async {
    if (preco <= 0) return false;

    try {
      var request = http.MultipartRequest('POST', Uri.parse('$baseUrl/postos/preco'));

      request.fields['posto_id'] = postoId;
      request.fields['combustivel_id'] = combustivelId.toString();
      request.fields['preco'] = preco.toString();

      if (caminhoImagem != null && caminhoImagem.isNotEmpty) {
        request.files.add(
          await http.MultipartFile.fromPath('comprovante', caminhoImagem),
        );
      }

      var streamedResponse = await request.send().timeout(const Duration(seconds: 10));
      var response = await http.Response.fromStream(streamedResponse);

      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      print('Erro de conexão ao atualizar preço: $e');
      return false;
    }
  }
}