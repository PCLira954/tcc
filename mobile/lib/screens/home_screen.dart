import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../models/posto_model.dart';
import '../services/posto_service.dart';
import '../services/auth_service.dart';
import '../services/google_route_service.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  GoogleMapController? _mapController;
  LatLng _userLocation = const LatLng(-5.0889, -42.8019); // Teresina
  List<Posto> _postos = [];
  bool _isLoading = true;
  bool _exibirLista = false;
  String _combustivelFiltro = 'Gasolina Comum';

  // Controle de Rota
  Set<Polyline> _polylines = {};
  String _infoRota = '';

  @override
  void initState() {
    super.initState();
    _carregarDadosIniciais();
  }

  Future<void> _carregarDadosIniciais() async {
    _carregarPostos();
    _obterLocalizacaoUsuario();
  }

  Future<void> _obterLocalizacaoUsuario() async {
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
        _mapController?.animateCamera(
          CameraUpdate.newLatLngZoom(_userLocation, 14.0),
        );
      }
    } catch (e) {
      print('Erro ao obter localização: $e');
    }
  }

  Future<void> _carregarPostos() async {
    try {
      final listaPostos = await PostoService.buscarPostos();
      setState(() {
        _postos = listaPostos;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _tracarRotaGoogle(Posto posto) async {
    final destino = LatLng(posto.latitude, posto.longitude);
    final res = await GoogleRouteService.obterRota(_userLocation, destino);

    if (res != null && res.points.isNotEmpty) {
      setState(() {
        _polylines = {
          Polyline(
            polylineId: const PolylineId('rota_posto'),
            points: res.points,
            color: Colors.blueAccent,
            width: 6,
          )
        };
        _infoRota = '${res.durationText} (${res.distanceText})';
      });

      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(_userLocation, 13.5),
      );
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível traçar a rota.')),
        );
      }
    }
  }

  void _limparRota() {
    setState(() {
      _polylines.clear();
      _infoRota = '';
    });
  }

  Set<Marker> _criarMarcadores() {
    Set<Marker> markers = {
      Marker(
        markerId: const MarkerId('usuario'),
        position: _userLocation,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        infoWindow: const InfoWindow(title: 'Sua Localização'),
      ),
    };

    for (var posto in _postos) {
      markers.add(
        Marker(
          markerId: MarkerId(posto.id),
          position: LatLng(posto.latitude, posto.longitude),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          infoWindow: InfoWindow(
            title: posto.nome,
            snippet: posto.endereco,
            onTap: () => _exibirDetalhesPosto(context, posto),
          ),
        ),
      );
    }

    return markers;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gasolina Fácil'),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(_exibirLista ? Icons.map : Icons.format_list_bulleted),
            onPressed: () => setState(() => _exibirLista = !_exibirLista),
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _carregarPostos),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await AuthService.logout();
              if (mounted) {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                );
              }
            },
          )
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: Colors.blue.shade50,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Filtrar por:', style: TextStyle(fontWeight: FontWeight.bold)),
                    DropdownButton<String>(
                      value: _combustivelFiltro,
                      items: ['Gasolina Comum', 'Gasolina Aditivada', 'Etanol', 'Diesel S10']
                          .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _combustivelFiltro = val);
                      },
                    )
                  ],
                ),
              ),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _exibirLista
                        ? _buildListView()
                        : GoogleMap(
                            initialCameraPosition: CameraPosition(
                              target: _userLocation,
                              zoom: 14.0,
                            ),
                            onMapCreated: (controller) => _mapController = controller,
                            markers: _criarMarcadores(),
                            polylines: _polylines,
                            myLocationEnabled: true,
                            myLocationButtonEnabled: false,
                          ),
              ),
            ],
          ),
          if (_infoRota.isNotEmpty)
            Positioned(
              top: 60,
              left: 16,
              right: 16,
              child: Card(
                color: Colors.blueAccent,
                elevation: 6,
                child: ListTile(
                  leading: const Icon(Icons.directions_car, color: Colors.white),
                  title: Text(
                    'Tempo estimado: $_infoRota',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: _limparRota,
                  ),
                ),
              ),
            )
        ],
      ),
      floatingActionButton: !_exibirLista
          ? FloatingActionButton(
              onPressed: _obterLocalizacaoUsuario,
              child: const Icon(Icons.gps_fixed),
            )
          : null,
    );
  }

  Widget _buildListView() {
    return ListView.builder(
      itemCount: _postos.length,
      itemBuilder: (context, index) {
        final posto = _postos[index];
        final comb = posto.combustiveis.firstWhere(
          (c) => c.nome == _combustivelFiltro,
          orElse: () => Combustivel(nome: _combustivelFiltro, preco: 0.0),
        );

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: Colors.blueAccent,
              child: Icon(Icons.local_gas_station, color: Colors.white),
            ),
            title: Text(posto.nome, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(posto.endereco),
            trailing: Text(
              comb.preco > 0 ? 'R\$ ${comb.preco.toStringAsFixed(2)}' : 'N/I',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green),
            ),
            onTap: () => _exibirDetalhesPosto(context, posto),
          ),
        );
      },
    );
  }

  void _exibirDetalhesPosto(BuildContext context, Posto posto) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20.0,
            right: 20.0,
            top: 20.0,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20.0,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(posto.nome, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 5),
              Text('${posto.endereco} - ${posto.bairro}'),
              const Divider(height: 25),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.directions, size: 18),
                      label: const Text('Traçar Rota'),
                      onPressed: () {
                        Navigator.pop(context);
                        _tracarRotaGoogle(posto);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.blue.shade100,
                    ),
                    icon: const Icon(Icons.navigation, color: Colors.blueAccent),
                    tooltip: 'Abrir no Google Maps',
                    onPressed: () {
                      Navigator.pop(context);
                      GoogleRouteService.abrirNavegacaoExterna(posto.latitude, posto.longitude);
                    },
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueAccent,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Atualizar'),
                    onPressed: () {
                      Navigator.pop(context);
                      _exibirFormularioAtualizacao(context, posto);
                    },
                  )
                ],
              ),
              const SizedBox(height: 15),
              posto.combustiveis.isEmpty
                  ? const Text('Nenhum preço informado ainda.')
                  : Column(
                      children: posto.combustiveis.map((c) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(c.nome, style: const TextStyle(fontSize: 15)),
                              Text(
                                'R\$ ${c.preco.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
            ],
          ),
        );
      },
    );
  }

  void _exibirFormularioAtualizacao(BuildContext context, Posto posto) {
    int combustivelSelecionado = 1;
    final TextEditingController precoController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20.0,
                right: 20.0,
                top: 20.0,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20.0,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Atualizar Preço - ${posto.nome}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 15),
                  DropdownButtonFormField<int>(
                    value: combustivelSelecionado,
                    decoration: const InputDecoration(labelText: 'Combustível', border: OutlineInputBorder()),
                    items: const [
                      DropdownMenuItem(value: 1, child: Text('Gasolina Comum')),
                      DropdownMenuItem(value: 2, child: Text('Gasolina Aditivada')),
                      DropdownMenuItem(value: 3, child: Text('Etanol')),
                      DropdownMenuItem(value: 4, child: Text('Diesel S10')),
                    ],
                    onChanged: (val) {
                      if (val != null) setModalState(() => combustivelSelecionado = val);
                    },
                  ),
                  const SizedBox(height: 15),
                  TextField(
                    controller: precoController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Novo Preço (R\$)', hintText: 'Ex: 5.89', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
                      onPressed: () async {
                        final String precoTexto = precoController.text.replaceAll(',', '.');
                        final double? preco = double.tryParse(precoTexto);

                        if (preco == null || preco <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Informe um preço válido.')));
                          return;
                        }

                        final sucesso = await PostoService.atualizarPreco(
                          postoId: posto.id,
                          combustivelId: combustivelSelecionado,
                          preco: preco,
                        );

                        if (context.mounted) {
                          Navigator.pop(context);
                          if (sucesso) {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Preço atualizado com sucesso!')));
                            _carregarPostos();
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Erro ao atualizar o preço.')));
                          }
                        }
                      },
                      child: const Text('Salvar Preço', style: TextStyle(fontSize: 16)),
                    ),
                  )
                ],
              ),
            );
          },
        );
      },
    );
  }
}