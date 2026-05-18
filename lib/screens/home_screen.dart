import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../providers/auth_provider.dart';
import 'login_screen.dart';
import 'profile_screen.dart';
import 'package:geolocator/geolocator.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final MapController _mapController = MapController();
  LatLng _currentLocation = LatLng(28.6139, 77.2090); // Default to New Delhi

  String _selectedVehicle = 'RICKSHAW';
  final List<Map<String, dynamic>> _vehicleTypes = [
    {'id': 'RICKSHAW', 'name': 'Auto', 'icon': Icons.electric_rickshaw},
    {'id': 'SEDAN', 'name': 'Cab', 'icon': Icons.local_taxi},
    {'id': 'SUV', 'name': 'SUV', 'icon': Icons.airport_shuttle},
    {'id': 'BIKE', 'name': 'Bike', 'icon': Icons.motorcycle},
  ];

  @override
  void initState() {
    super.initState();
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

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.user;

    return Scaffold(
      extendBodyBehindAppBar: true, // Make map go behind app bar
      appBar: AppBar(
        title: Text('Texigoto', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.5)),
        backgroundColor: Colors.white.withOpacity(0.9), // Glassmorphism-ish
        foregroundColor: Colors.black,
        elevation: 0,
        centerTitle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.logout, color: Colors.black87),
            onPressed: () async {
              await auth.logout();
              Navigator.pushReplacement(
                  context, MaterialPageRoute(builder: (_) => LoginScreen()));
            },
          )
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            GestureDetector(
              onTap: () {
                Navigator.pop(context); // Close drawer
                Navigator.push(context, MaterialPageRoute(builder: (_) => ProfileScreen()));
              },
              child: UserAccountsDrawerHeader(
                accountName: Text(user?['name'] ?? 'User', style: TextStyle(fontWeight: FontWeight.bold)),
                accountEmail: Text(user?['phone'] ?? ''),
                currentAccountPicture: CircleAvatar(
                  backgroundColor: Colors.white,
                  child: Text(
                    user?['name']?.substring(0, 1).toUpperCase() ?? 'U',
                    style: TextStyle(fontSize: 24.0, color: Colors.black, fontWeight: FontWeight.bold),
                  ),
                ),
                decoration: BoxDecoration(color: Colors.black),
              ),
            ),
            ListTile(
              leading: Icon(Icons.person, color: Colors.black87),
              title: Text('My Profile', style: TextStyle(fontWeight: FontWeight.w600)),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => ProfileScreen()));
              },
            ),
            ListTile(
              leading: Icon(Icons.history, color: Colors.black87),
              title: Text('Ride History', style: TextStyle(fontWeight: FontWeight.w600)),
              onTap: () {},
            ),
            ListTile(
              leading: Icon(Icons.payment, color: Colors.black87),
              title: Text('Payments', style: TextStyle(fontWeight: FontWeight.w600)),
              onTap: () {},
            ),
          ],
        ),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _currentLocation,
              initialZoom: 16.0,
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
                    width: 60,
                    height: 60,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.blue.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: Colors.blue,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: [
                              BoxShadow(color: Colors.black26, blurRadius: 4, spreadRadius: 1)
                            ]
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                boxShadow: [
                  BoxShadow(color: Colors.black12, blurRadius: 20, spreadRadius: 5, offset: Offset(0, -5))
                ]
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 36), // Extra bottom padding for modern phones
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Small grab handle pill
                    Container(
                      width: 40,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(10)
                      ),
                    ),
                    SizedBox(height: 24),
                    
                    // Search Field
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200)
                      ),
                      child: TextField(
                        decoration: InputDecoration(
                          hintText: 'Where to?',
                          hintStyle: TextStyle(fontWeight: FontWeight.w600, color: Colors.grey.shade600, fontSize: 18),
                          prefixIcon: Icon(Icons.search, color: Colors.black87, size: 28),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 18),
                        ),
                      ),
                    ),
                    SizedBox(height: 24),
                    
                    // Vehicle Selection
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: _vehicleTypes.map((vehicle) {
                          bool isSelected = _selectedVehicle == vehicle['id'];
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedVehicle = vehicle['id'];
                              });
                            },
                            child: AnimatedContainer(
                              duration: Duration(milliseconds: 200),
                              margin: EdgeInsets.only(right: 16),
                              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                              decoration: BoxDecoration(
                                color: isSelected ? Colors.black : Colors.white,
                                border: Border.all(
                                  color: isSelected ? Colors.black : Colors.grey.shade300, 
                                  width: 1.5
                                ),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: isSelected ? [
                                  BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 4))
                                ] : [],
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    vehicle['icon'], 
                                    color: isSelected ? Colors.white : Colors.black87, 
                                    size: 36
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    vehicle['name'],
                                    style: TextStyle(
                                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                                      color: isSelected ? Colors.white : Colors.black87,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    SizedBox(height: 28),
                    
                    // Main Action Button
                    ElevatedButton(
                      onPressed: () {
                        // Trigger ride estimate flow
                      },
                      style: ElevatedButton.styleFrom(
                        minimumSize: Size(double.infinity, 56),
                        backgroundColor: Colors.black,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: Text('Get Estimate', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                    )
                  ],
                ),
              ),
            ),
          )
        ],
      ),
    );
  }
}
