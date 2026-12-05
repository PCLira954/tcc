import 'package:http/http.dart' as http;

class ApiService {
  // Se estiver testando no emulador Android, use 10.0.2.2 ao invés de localhost
  static const String baseUrl = 'https://gasolina-facil-api.onrender.com/api';

  static Future<void> getStatus() async {
    final response = await http.get(Uri.parse('$baseUrl/status'));
    if (response.statusCode == 200) {
      print('Conectado ao Backend: ${response.body}');
    }
  }
}

// 'http://192.168.0.106:3000/api' 'http://10.0.2.2:3000/api'