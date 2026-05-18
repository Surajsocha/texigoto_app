import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../screens/no_internet_screen.dart';

class ConnectivityWrapper extends StatefulWidget {
  final Widget child;

  const ConnectivityWrapper({Key? key, required this.child}) : super(key: key);

  @override
  _ConnectivityWrapperState createState() => _ConnectivityWrapperState();
}

class _ConnectivityWrapperState extends State<ConnectivityWrapper> {
  bool _hasInternet = true;
  late final Stream<List<ConnectivityResult>> _connectivityStream;

  @override
  void initState() {
    super.initState();
    _connectivityStream = Connectivity().onConnectivityChanged;
    _checkInitialConnectivity();
  }

  Future<void> _checkInitialConnectivity() async {
    final List<ConnectivityResult> result = await Connectivity().checkConnectivity();
    _updateConnectionState(result);
  }

  void _updateConnectionState(List<ConnectivityResult> result) {
    bool hasConnection = result.isNotEmpty && !result.contains(ConnectivityResult.none);
    // On some platforms 'none' could be in a list if it's the only result, or it might just be an empty list.
    // Safest check: if list contains only none, or is empty, or explicitly we consider hasConnection.
    if (result.contains(ConnectivityResult.none) && result.length == 1) {
      hasConnection = false;
    }
    
    if (_hasInternet != hasConnection) {
      setState(() {
        _hasInternet = hasConnection;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ConnectivityResult>>(
      stream: _connectivityStream,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _updateConnectionState(snapshot.data!);
          });
        }
        
        return _hasInternet ? widget.child : const NoInternetScreen();
      },
    );
  }
}
