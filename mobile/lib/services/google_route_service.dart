import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class GoogleRouteResult {
  final List<LatLng> points;
  final String durationText;
  final String distanceText;

  GoogleRouteResult({
    required this.points,
    required this.durationText,
    required this.distanceText,
  });
}

class GoogleRouteService {
  static const String _apiKey = 'AIzaSyB0EWbMqSOJzufWYeKbQT7SJatmUcYoiSo';

  static Future<GoogleRouteResult?> obterRota(LatLng origem, LatLng destino) async {
    // Tenta primeiro pela Directions API do Google
    final urlGoogle =
        'https://maps.googleapis.com/maps/api/directions/json?'
        'origin=${origem.latitude},${origem.longitude}'
        '&destination=${destino.latitude},${destino.longitude}'
        '&key=$_apiKey';

    try {
      final response = await http.get(Uri.parse(urlGoogle));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['status'] == 'OK') {
          final route = data['routes'][0];
          final leg = route['legs'][0];

          final String duration = leg['duration']['text'];
          final String distance = leg['distance']['text'];
          final String encodedPolyline = route['overview_polyline']['points'];

          return GoogleRouteResult(
            points: _decodePolyline(encodedPolyline),
            durationText: duration,
            distanceText: distance,
          );
        }
      }
    } catch (e) {
      print('Erro no Google Directions: $e');
    }

    // FALLBACK GRATUITO: Se o Google falhar/bloquear, usa o OSRM
    return _obterRotaOSRM(origem, destino);
  }

  static Future<GoogleRouteResult?> _obterRotaOSRM(LatLng origem, LatLng destino) async {
    final urlOsrm =
        'https://router.project-osrm.org/route/v1/driving/'
        '${origem.longitude},${origem.latitude};'
        '${destino.longitude},${destino.latitude}'
        '?overview=full&geometries=geojson';

    try {
      final response = await http.get(Uri.parse(urlOsrm));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final route = data['routes'][0];

        final List<dynamic> coordinates = route['geometry']['coordinates'];
        List<LatLng> points = coordinates
            .map((coord) => LatLng(coord[1].toDouble(), coord[0].toDouble()))
            .toList();

        double durationMin = (route['duration'] as num) / 60;
        double distanceKm = (route['distance'] as num) / 1000;

        return GoogleRouteResult(
          points: points,
          durationText: '${durationMin.toStringAsFixed(0)} min',
          distanceText: '${distanceKm.toStringAsFixed(1)} km',
        );
      }
    } catch (e) {
      print('Erro no OSRM: $e');
    }
    return null;
  }

  // Abrir navegação GPS no aplicativo do Google Maps nativo do celular
  static Future<void> abrirNavegacaoExterna(double lat, double lng) async {
    final uri = Uri.parse('google.navigation:q=$lat,$lng&mode=d');
    final uriWeb = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng');

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (await canLaunchUrl(uriWeb)) {
      await launchUrl(uriWeb, mode: LaunchMode.externalApplication);
    }
  }

  static List<LatLng> _decodePolyline(String encoded) {
    List<LatLng> poly = [];
    int index = 0, len = encoded.length;
    int lat = 0, lng = 0;

    while (index < len) {
      int b, shift = 0, result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;

      poly.add(LatLng(lat / 1E5, lng / 1E5));
    }
    return poly;
  }
}