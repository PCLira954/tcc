import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../models/posto_model.dart';
import '../services/posto_service.dart';
import '../services/route_service.dart';
import 'detalhes_posto_screen.dart';
import 'comparar_screen.dart';
import 'perfil_screen.dart';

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
  List<Posto> _sugestoesBusca = [];
  Posto? _postoSelecionado;
  Set<Polyline> _polylines = {};
  bool _isLoading = true;
  bool _desenhandoRota = false;
  bool _mostrarSugestoes = false;

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  BitmapDescriptor _iconePosto = BitmapDescriptor.defaultMarker;

  // Estilo JSON para remover todos os Pontos de Interesse (POIs) nativos do Google Maps
  static const String _mapStyleSemPOIs = '''
  [
    {
      "featureType": "poi",
      "elementType": "labels",
      "stylers": [
        { "visibility": "off" }
      ]
    }
  ]
  ''';

  @override
  void initState() {
    super.initState();
    _carregarIconePersonalizado();
    _carregarDados();

    _searchFocusNode.addListener(() {
      if (!_searchFocusNode.hasFocus) {
        setState(() => _mostrarSugestoes = false);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _carregarIconePersonalizado() async {
    try {
      final BitmapDescriptor customIcon = await BitmapDescriptor.asset(
        const ImageConfiguration(size: Size(38, 38)),
        'assets/icons/posto_icon.png',
      );

      if (mounted) {
        setState(() {
          _iconePosto = customIcon;
        });
      }
    } catch (e) {
      print('Erro ao carregar ícone do posto: $e');
    }
  }

  Future<void> _carregarDados() async {
    // 1. Obtém o GPS antes para ter a localização atualizada
    await _obterGPS();

    try {
      final lista = await PostoService.buscarPostos();
      if (mounted) {
        setState(() {
          _postos = lista;

          if (_postos.isNotEmpty) {
            // 2. Ordena os postos pela distância real do GPS
            _postos.sort((a, b) {
              double distA = _calcularDistanciaReal(a.latitude, a.longitude);
              double distB = _calcularDistanciaReal(b.latitude, b.longitude);
              return distA.compareTo(distB);
            });

            // 3. Define o posto mais próximo real como selecionado
            _postoSelecionado = _postos.first;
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

  void _filtrarSugestoes(String query) {
    String q = query.trim().toLowerCase();
    setState(() {
      if (q.isEmpty) {
        _sugestoesBusca = [];
        _mostrarSugestoes = false;
      } else {
        _sugestoesBusca = _postos.where((p) {
          return p.nome.toLowerCase().contains(q) ||
              p.endereco.toLowerCase().contains(q) ||
              p.bairro.toLowerCase().contains(q);
        }).toList();
        _mostrarSugestoes = true;
      }
    });
  }

  void _selecionarPostoDaLista(Posto posto) {
    FocusScope.of(context).unfocus(); // Esconde o teclado
    setState(() {
      _postoSelecionado = posto;
      _searchController.text = posto.nome;
      _mostrarSugestoes = false;
    });

    _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(
        LatLng(posto.latitude, posto.longitude),
        16.0,
      ),
    );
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
      _searchController.clear();
      _mostrarSugestoes = false;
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
          icon: _iconePosto,
          onTap: () {
            setState(() {
              _postoSelecionado = p;
            });
          },
          infoWindow: InfoWindow(
            title: p.nome,
            snippet: p.endereco,
            onTap: () async {
              double distKm = _calcularDistanciaReal(p.latitude, p.longitude);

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

  Set<Circle> _criarCirculoSelecaoSutil() {
    if (_postoSelecionado == null) return {};

    return {
      Circle(
        circleId: const CircleId('foco_posto_selecionado'),
        center: LatLng(_postoSelecionado!.latitude, _postoSelecionado!.longitude),
        radius: 45,
        fillColor: const Color(0xFF0052FF).withOpacity(0.18),
        strokeColor: const Color(0xFF0052FF).withOpacity(0.4),
        strokeWidth: 1,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    List<Widget> telas = [
      _buildTelaInicio(),
      CompararScreen(postos: _postos),
      const PerfilScreen(),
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
                onMapCreated: (c) {
                  _mapController = c;
                  // Aplica o estilo para esconder os pontos de interesse de terceiros
                  _mapController?.setMapStyle(_mapStyleSemPOIs);
                },
                markers: _criarMarcadores(),
                circles: _criarCirculoSelecaoSutil(),
                polylines: _polylines,
                myLocationEnabled: true,
                myLocationButtonEnabled: true,
                padding: EdgeInsets.only(
                  top: 75.0,
                  bottom: _postoSelecionado != null ? 150.0 : 20.0,
                ),
              ),

              Positioned(
                top: 12,
                left: 16,
                right: 16,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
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
                              controller: _searchController,
                              focusNode: _searchFocusNode,
                              onChanged: _filtrarSugestoes,
                              decoration: InputDecoration(
                                hintText: 'Buscar postos ou endereço...',
                                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                                suffixIcon: _searchController.text.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(Icons.clear, color: Colors.grey),
                                        onPressed: () {
                                          _searchController.clear();
                                          _filtrarSugestoes('');
                                        },
                                      )
                                    : null,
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

                    if (_mostrarSugestoes)
                      Container(
                        margin: const EdgeInsets.only(top: 6),
                        constraints: const BoxConstraints(maxHeight: 250),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: const [
                            BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 4))
                          ],
                        ),
                        child: _sugestoesBusca.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.all(16.0),
                                child: Text(
                                  'Nenhum posto encontrado',
                                  style: TextStyle(color: Colors.grey),
                                ),
                              )
                            : ListView.separated(
                                shrinkWrap: true,
                                padding: EdgeInsets.zero,
                                itemCount: _sugestoesBusca.length,
                                separatorBuilder: (context, index) => const Divider(height: 1),
                                itemBuilder: (context, index) {
                                  final posto = _sugestoesBusca[index];
                                  double dist = _calcularDistanciaReal(posto.latitude, posto.longitude);

                                  return ListTile(
                                    leading: const Icon(Icons.local_gas_station, color: Color(0xFF0052FF)),
                                    title: Text(
                                      posto.nome,
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                    ),
                                    subtitle: Text(
                                      '${posto.endereco} - ${posto.bairro}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    trailing: Text(
                                      '${dist.toStringAsFixed(1)} km',
                                      style: const TextStyle(
                                        color: Colors.green,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                    onTap: () => _selecionarPostoDaLista(posto),
                                  );
                                },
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

              if (_postoSelecionado != null && !_mostrarSugestoes)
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
}