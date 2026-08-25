import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../models/posto_model.dart';
import '../services/posto_service.dart';
import '../services/google_route_service.dart';
import '../services/auth_service.dart';
import 'detalhes_posto_screen.dart';
import 'comparar_screen.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _abaAtual = 0;
  GoogleMapController? _mapController;
  LatLng _userLocation = const LatLng(-5.0889, -42.8019); // Teresina
  List<Posto> _postos = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _carregarDados();
  }

  Future<void> _carregarDados() async {
    _obterGPS();

    try {
      final lista = await PostoService.buscarPostos();
      if (mounted) {
        setState(() {
          _postos = lista;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Erro ao carregar postos: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _obterGPS() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }

      if (permission == LocationPermission.deniedForever) return;

      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 5),
        ),
      );

      if (mounted) {
        setState(() {
          _userLocation = LatLng(position.latitude, position.longitude);
        });
        _mapController?.animateCamera(CameraUpdate.newLatLngZoom(_userLocation, 14.0));
      }
    } catch (e) {
      print('Erro no GPS: $e');
    }
  }

  double _calcularDistanciaReal(double latDestino, double lngDestino) {
    double distanciaEmMetros = Geolocator.distanceBetween(
      _userLocation.latitude,
      _userLocation.longitude,
      latDestino,
      lngDestino,
    );
    return distanciaEmMetros / 1000.0;
  }

  Set<Marker> _criarMarcadores() {
    Set<Marker> marcadores = {};

    for (var p in _postos) {
      marcadores.add(
        Marker(
          markerId: MarkerId('posto_${p.id}'),
          position: LatLng(p.latitude, p.longitude),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          infoWindow: InfoWindow(
            title: p.nome,
            snippet: p.endereco,
            onTap: () {
              double distKm = _calcularDistanciaReal(p.latitude, p.longitude);

              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => DetalhesPostoScreen(
                    posto: p,
                    distanciaKm: distKm,
                  ),
                ),
              );
            },
          ),
        ),
      );
    }

    return marcadores;
  }

  @override
  Widget build(BuildContext context) {
    List<Widget> telas = [
      _buildTelaInicio(),
      CompararScreen(postos: _postos),
      _buildTelaPerfil(),
    ];

    return Scaffold(
      body: SafeArea(child: telas[_abaAtual]),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _abaAtual,
        onTap: (index) => setState(() => _abaAtual = index),
        selectedItemColor: const Color(0xFF0052FF),
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.location_on), label: 'Início'),
          BottomNavigationBarItem(icon: Icon(Icons.compare_arrows), label: 'Comparar'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'Perfil'),
        ],
      ),
    );
  }

  Widget _buildTelaInicio() {
    Posto? postoMaisProximo = _postos.isNotEmpty ? _postos.first : null;

    return Column(
      children: [
        // Topo da Tela
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.green.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.local_gas_station, color: Colors.green, size: 20),
                      ),
                      const SizedBox(width: 8),
                      const Text('Gasolina Fácil', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 2),
                  const Row(
                    children: [
                      Icon(Icons.location_on, size: 14, color: Colors.green),
                      SizedBox(width: 4),
                      Text('Teresina - PI', style: TextStyle(color: Colors.grey, fontSize: 12)),
                    ],
                  )
                ],
              ),
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: _carregarDados,
              )
            ],
          ),
        ),

        // Barra de Pesquisa
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Buscar postos ou endereço...',
              prefixIcon: const Icon(Icons.search, color: Colors.grey),
              suffixIcon: IconButton(icon: const Icon(Icons.tune, color: Color(0xFF0052FF)), onPressed: () {}),
              filled: true,
              fillColor: const Color(0xFFF1F3F5),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Cards de Estatísticas do Topo
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              _buildStatCard('Menor Preço', 'R\$ 5,55/L', 'Posto Maranhão', Colors.green),
              const SizedBox(width: 10),
              _buildStatCard('Média Local', 'R\$ 5,72/L', 'Gasolina', Colors.blue),
              const SizedBox(width: 10),
              _buildStatCard('Postos', '${_postos.length}', 'próximos', Colors.orange),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Mapa Principal
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : Stack(
                  children: [
                    GoogleMap(
                      key: ValueKey('mapa_postos_${_postos.length}'),
                      initialCameraPosition: CameraPosition(target: _userLocation, zoom: 14),
                      onMapCreated: (c) => _mapController = c,
                      markers: _criarMarcadores(),
                      myLocationEnabled: true,
                      myLocationButtonEnabled: true,
                    ),

                    if (postoMaisProximo != null)
                      Positioned(
                        bottom: 12,
                        left: 16,
                        right: 16,
                        child: Card(
                          shape: RoundedRectangleBorder(
                            side: const BorderSide(color: Colors.green, width: 1.5),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(12.0),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Icon(Icons.circle, size: 8, color: Colors.green),
                                    SizedBox(width: 6),
                                    Text('Posto mais próximo', style: TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(postoMaisProximo.nome, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                    const Text('R\$ 5,79/L', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 16)),
                                  ],
                                ),
                                Text('📍 ${postoMaisProximo.endereco}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0052FF)),
                                        icon: const Icon(Icons.navigation, size: 16, color: Colors.white),
                                        label: const Text('Como Chegar', style: TextStyle(color: Colors.white)),
                                        onPressed: () {
                                          GoogleRouteService.abrirNavegacaoExterna(postoMaisProximo.latitude, postoMaisProximo.longitude);
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    OutlinedButton.icon(
                                      icon: const Icon(Icons.tune, size: 16, color: Colors.black87),
                                      label: const Text('Comparar', style: TextStyle(color: Colors.black87)),
                                      onPressed: () => setState(() => _abaAtual = 1),
                                    ),
                                  ],
                                )
                              ],
                            ),
                          ),
                        ),
                      )
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildTelaPerfil() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircleAvatar(radius: 40, backgroundColor: Color(0xFF0052FF), child: Icon(Icons.person, size: 50, color: Colors.white)),
          const SizedBox(height: 16),
          const Text('Usuário Gasolina Fácil', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 30),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
              icon: const Icon(Icons.logout),
              label: const Text('Sair da Conta'),
              onPressed: () async {
                await AuthService.logout();
                if (mounted) {
                  Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => const LoginScreen()));
                }
              },
            ),
          )
        ],
      ),
    );
  }

  Widget _buildStatCard(String titulo, String valor, String sub, Color cor) {
    return Container(
      width: 110,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: cor.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: const TextStyle(fontSize: 10, color: Colors.grey)),
          const SizedBox(height: 2),
          Text(valor, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: cor)),
          Text(sub, style: const TextStyle(fontSize: 10, color: Colors.grey)),
        ],
      ),
    );
  }
}