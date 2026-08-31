import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../models/posto_model.dart';
import '../services/posto_service.dart';
import '../services/route_service.dart';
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
  Posto? _postoSelecionado; // Guarda o posto clicado pelo usuário
  Set<Polyline> _polylines = {};
  bool _isLoading = true;
  bool _desenhandoRota = false;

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
          if (_postos.isNotEmpty) {
            _postoSelecionado = _postos.first; // Padrão: primeiro posto da lista
          }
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

  Future<void> _tracarRotaInterna(Posto posto) async {
    setState(() {
      _postoSelecionado = posto;
      _desenhandoRota = true;
    });

    LatLng destino = LatLng(posto.latitude, posto.longitude);
    List<LatLng> pontos = await RouteService.obterPontosDaRota(_userLocation, destino);

    if (pontos.isNotEmpty && mounted) {
      setState(() {
        _polylines = {
          Polyline(
            polylineId: const PolylineId('rota_posto'),
            points: pontos,
            color: const Color(0xFF0052FF),
            width: 5,
          )
        };
        _desenhandoRota = false;
      });

      // Centraliza a câmera enquadrando a localização do usuário e o posto
      double minLat = _userLocation.latitude < destino.latitude ? _userLocation.latitude : destino.latitude;
      double maxLat = _userLocation.latitude > destino.latitude ? _userLocation.latitude : destino.latitude;
      double minLng = _userLocation.longitude < destino.longitude ? _userLocation.longitude : destino.longitude;
      double maxLng = _userLocation.longitude > destino.longitude ? _userLocation.longitude : destino.longitude;

      LatLngBounds bounds = LatLngBounds(
        southwest: LatLng(minLat, minLng),
        northeast: LatLng(maxLat, maxLng),
      );

      _mapController?.animateCamera(CameraUpdate.newLatLngBounds(bounds, 70));
    } else {
      if (mounted) setState(() => _desenhandoRota = false);
    }
  }

  void _limparRota() {
    setState(() {
      _polylines.clear();
    });
    _mapController?.animateCamera(CameraUpdate.newLatLngZoom(_userLocation, 14.0));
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
          icon: BitmapDescriptor.defaultMarkerWithHue(
            _postoSelecionado?.id == p.id ? BitmapDescriptor.hueBlue : BitmapDescriptor.hueRed,
          ),
          onTap: () {
            // Quando clica no marcador, seleciona este posto específico
            setState(() {
              _postoSelecionado = p;
            });
          },
          infoWindow: InfoWindow(
            title: p.nome,
            snippet: p.endereco,
            onTap: () async {
              double distKm = _calcularDistanciaReal(p.latitude, p.longitude);

              // Abre tela de detalhes e aguarda se o usuário pediu navegação
              final postoParaNavegar = await Navigator.push<Posto>(
                context,
                MaterialPageRoute(
                  builder: (context) => DetalhesPostoScreen(
                    posto: p,
                    distanciaKm: distKm,
                  ),
                ),
              );

              if (postoParaNavegar != null) {
                _tracarRotaInterna(postoParaNavegar);
              }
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
    return _isLoading
        ? const Center(child: CircularProgressIndicator())
        : Stack(
            children: [
              GoogleMap(
                key: ValueKey('mapa_postos_${_postos.length}'),
                initialCameraPosition: CameraPosition(target: _userLocation, zoom: 14),
                onMapCreated: (c) => _mapController = c,
                markers: _criarMarcadores(),
                polylines: _polylines,
                myLocationEnabled: true,
                myLocationButtonEnabled: true,
              ),

              // Barra Superior
              Positioned(
                top: 12,
                left: 16,
                right: 16,
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: const [
                            BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 2))
                          ],
                        ),
                        child: TextField(
                          decoration: InputDecoration(
                            hintText: 'Buscar postos ou endereço...',
                            prefixIcon: const Icon(Icons.search, color: Colors.grey),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (_polylines.isNotEmpty)
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.redAccent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.close, color: Colors.white),
                          onPressed: _limparRota,
                        ),
                      )
                    else
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: const [
                            BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 2))
                          ],
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.refresh, color: Color(0xFF0052FF)),
                          onPressed: _carregarDados,
                        ),
                      ),
                  ],
                ),
              ),

              if (_desenhandoRota)
                const Positioned(
                  top: 80,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Chip(
                      avatar: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      label: Text('Calculando rota...'),
                    ),
                  ),
                ),

              // Card Dinâmico do Posto Selecionado
              if (_postoSelecionado != null)
                Positioned(
                  bottom: 12,
                  left: 16,
                  right: 16,
                  child: Card(
                    elevation: 6,
                    shape: RoundedRectangleBorder(
                      side: const BorderSide(color: Color(0xFF0052FF), width: 1.5),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.circle, size: 8, color: Color(0xFF0052FF)),
                              const SizedBox(width: 6),
                              Text(
                                _postoSelecionado == _postos.first ? 'Posto Mais Próximo' : 'Posto Selecionado',
                                style: const TextStyle(color: Color(0xFF0052FF), fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  _postoSelecionado!.nome,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Text(
                                _postoSelecionado!.combustiveis.isNotEmpty
                                    ? 'R\$ ${_postoSelecionado!.combustiveis.first.preco.toStringAsFixed(2)}'
                                    : '',
                                style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                            ],
                          ),
                          Text('📍 ${_postoSelecionado!.endereco}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0052FF)),
                                  icon: const Icon(Icons.navigation, size: 16, color: Colors.white),
                                  label: const Text('Como Chegar', style: TextStyle(color: Colors.white)),
                                  onPressed: () {
                                    // Traça a rota exatamente para o posto selecionado no card
                                    _tracarRotaInterna(_postoSelecionado!);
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
}