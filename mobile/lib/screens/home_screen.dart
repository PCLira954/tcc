import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../models/posto_model.dart';
import '../services/posto_service.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final MapController _mapController = MapController();
  LatLng _userLocation = const LatLng(-5.0889, -42.8019); // Teresina
  List<Posto> _postos = [];
  bool _isLoading = true;
  bool _exibirLista = false;
  String _combustivelFiltro = 'Gasolina Comum';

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
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 5),
        ),
      );

      if (mounted) {
        setState(() {
          _userLocation = LatLng(position.latitude, position.longitude);
        });
        _mapController.move(_userLocation, 14.0);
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

  // Calcula a distância em km do usuário até o posto
  double _calcularDistanciaKm(double lat, double lng) {
    double metros = Geolocator.distanceBetween(
      _userLocation.latitude,
      _userLocation.longitude,
      lat,
      lng,
    );
    return metros / 1000;
  }

  List<Posto> get _postosOrdenados {
    List<Posto> filtrados = List.from(_postos);
    filtrados.sort((a, b) {
      double precoA = a.combustiveis
          .firstWhere((c) => c.nome == _combustivelFiltro, orElse: () => Combustivel(nome: '', preco: 999.0))
          .preco;
      double precoB = b.combustiveis
          .firstWhere((c) => c.nome == _combustivelFiltro, orElse: () => Combustivel(nome: '', preco: 999.0))
          .preco;
      return precoA.compareTo(precoB);
    });
    return filtrados;
  }

  void _deslogar() async {
    await AuthService.logout();
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
    }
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
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _carregarPostos,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _deslogar,
          )
        ],
      ),
      body: Column(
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
                    : _buildMapView(),
          ),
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

  Widget _buildMapView() {
    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(initialCenter: _userLocation, initialZoom: 14.0),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.gasolina_facil',
        ),
        MarkerLayer(
          markers: [
            Marker(
              point: _userLocation,
              width: 40,
              height: 40,
              child: const Icon(Icons.my_location, color: Colors.blue, size: 35),
            ),
            ..._postos.map(
              (posto) => Marker(
                point: LatLng(posto.latitude, posto.longitude),
                width: 50,
                height: 50,
                child: GestureDetector(
                  onTap: () => _exibirDetalhesPosto(context, posto),
                  child: const Icon(Icons.local_gas_station, color: Colors.red, size: 40),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildListView() {
    final lista = _postosOrdenados;

    return ListView.builder(
      itemCount: lista.length,
      itemBuilder: (context, index) {
        final posto = lista[index];
        final comb = posto.combustiveis.firstWhere(
          (c) => c.nome == _combustivelFiltro,
          orElse: () => Combustivel(nome: _combustivelFiltro, preco: 0.0),
        );
        final distKm = _calcularDistanciaKm(posto.latitude, posto.longitude);

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: Colors.blueAccent,
              child: Icon(Icons.local_gas_station, color: Colors.white),
            ),
            title: Text(posto.nome, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('${posto.endereco}\n📍 ${distKm.toStringAsFixed(1)} km de você'),
            isThreeLine: true,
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
    final distKm = _calcularDistanciaKm(posto.latitude, posto.longitude);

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
              Text('📍 Distância: ${distKm.toStringAsFixed(1)} km', style: const TextStyle(color: Colors.grey)),
              const Divider(height: 25),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Preços Atualizados:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent, foregroundColor: Colors.white),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Atualizar Preço'),
                    onPressed: () {
                      Navigator.pop(context);
                      _exibirFormularioAtualizacao(context, posto);
                    },
                  )
                ],
              ),
              const SizedBox(height: 10),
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
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.green),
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