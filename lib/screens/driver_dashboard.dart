import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import 'login_screen.dart';
import 'profile_screen.dart';
import 'dart:convert';
import 'package:geolocator/geolocator.dart';

class DriverDashboard extends StatefulWidget {
  @override
  _DriverDashboardState createState() => _DriverDashboardState();
}

class _DriverDashboardState extends State<DriverDashboard> {
  final MapController _mapController = MapController();
  LatLng _currentLocation = LatLng(28.6139, 77.2090);
  bool _isOnline = false;
  List<dynamic> _rideRequests = [];

  @override
  void initState() {
    super.initState();
    _fetchStatus();
    _determinePosition();
  }

  Future<void> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }
    
    if (permission == LocationPermission.deniedForever) return;

    Position position = await Geolocator.getCurrentPosition();
    setState(() {
      _currentLocation = LatLng(position.latitude, position.longitude);
    });
    _mapController.move(_currentLocation, 15.0);
  }

  Future<void> _fetchStatus() async {
    try {
      final response = await ApiService.get('/api/drivers/me/');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _isOnline = data['is_online'] ?? false;
        });
        if (_isOnline) {
          _fetchRequests();
        }
      }
    } catch (e) {
      // Ignore
    }
  }

  Future<void> _toggleStatus(bool value) async {
    try {
      final response = await ApiService.post('/api/drivers/status/', {'is_online': value});
      if (response.statusCode == 200) {
        setState(() {
          _isOnline = value;
          if (!value) _rideRequests.clear();
        });
        if (value) {
          _fetchRequests();
        }
      }
    } catch (e) {
      // Ignore
    }
  }

  Future<void> _fetchRequests() async {
    if (!_isOnline) return;
    try {
      final response = await ApiService.get('/api/rides/driver/requests/');
      if (response.statusCode == 200) {
        setState(() {
          _rideRequests = jsonDecode(response.body);
        });
      }
    } catch (e) {
      // Ignore
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    
    return Scaffold(
      appBar: AppBar(
        title: Text('Driver Dashboard'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
        actions: [
          IconButton(
            icon: Icon(Icons.person),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => ProfileScreen()));
            },
          ),
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _fetchRequests,
          ),
          IconButton(
            icon: Icon(Icons.logout),
            onPressed: () async {
              await auth.logout();
              Navigator.pushReplacement(
                  context, MaterialPageRoute(builder: (_) => LoginScreen()));
            },
          )
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: EdgeInsets.all(16),
            color: Colors.white,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _isOnline ? 'You are ONLINE' : 'You are OFFLINE',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _isOnline ? Colors.green : Colors.grey,
                  ),
                ),
                Switch(
                  value: _isOnline,
                  onChanged: _toggleStatus,
                  activeColor: Colors.green,
                ),
              ],
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _currentLocation,
                    initialZoom: 15.0,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}@2x.png',
                      subdomains: const ['a', 'b', 'c', 'd'],
                      userAgentPackageName: 'com.texigoto.app',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: _currentLocation,
                          width: 40,
                          height: 40,
                          child: Icon(Icons.directions_car, color: Colors.black, size: 40),
                        ),
                      ],
                    ),
                  ],
                ),
                if (_isOnline && _rideRequests.isNotEmpty)
                  Positioned(
                    bottom: 20,
                    left: 20,
                    right: 20,
                    child: Container(
                      height: 200,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: _rideRequests.length,
                        itemBuilder: (context, index) {
                          final request = _rideRequests[index];
                          return Card(
                            margin: EdgeInsets.only(right: 16),
                            elevation: 8,
                            child: Container(
                              width: 300,
                              padding: EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('New Ride Request', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                  SizedBox(height: 8),
                                  Text("From: ${request['pickup_address']}"),
                                  Text("To: ${request['dropoff_address']}"),
                                  Spacer(),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text("\$${request['estimated_fare']}", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.green)),
                                      ElevatedButton(
                                        onPressed: () {
                                          // Accept ride
                                        },
                                        style: ElevatedButton.styleFrom(backgroundColor: Colors.black, foregroundColor: Colors.white),
                                        child: Text('Accept'),
                                      )
                                    ],
                                  )
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
