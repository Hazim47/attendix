import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';

class AdminSelectLocationPage extends StatefulWidget {
  const AdminSelectLocationPage({super.key});

  @override
  State<AdminSelectLocationPage> createState() =>
      _AdminSelectLocationPageState();
}

class _AdminSelectLocationPageState extends State<AdminSelectLocationPage> {
  final MapController mapController = MapController();

  LatLng selectedLocation = const LatLng(31.95, 35.91); // عمان
  int radius = 100;

  Future<void> getMyLocationAndSave() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Please enable GPS")));
        await Geolocator.openLocationSettings();
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Location permission denied")),
        );
        return;
      }

      if (permission == LocationPermission.deniedForever) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Allow permission from settings")),
        );
        await Geolocator.openAppSettings();
        return;
      }

      Position pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.best,
      );

      selectedLocation = LatLng(pos.latitude, pos.longitude);

      setState(() {});

      mapController.move(selectedLocation, 17);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  void saveManualLocation() {
    Navigator.pop(context, {
      'lat': selectedLocation.latitude,
      'lng': selectedLocation.longitude,
      'radius': radius,
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Choose Location"),
        actions: [
          IconButton(
            onPressed: getMyLocationAndSave,
            icon: const Icon(Icons.my_location),
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: saveManualLocation,
        child: const Icon(Icons.check),
      ),

      body: FlutterMap(
        mapController: mapController,
        options: MapOptions(
          initialCenter: selectedLocation,
          initialZoom: 14,
          onTap: (tapPosition, point) {
            setState(() {
              selectedLocation = point;
            });
          },
        ),

        children: [
          TileLayer(
            urlTemplate: "https://a.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png",
            userAgentPackageName: "com.example.attendix",
          ),

          MarkerLayer(
            markers: [
              Marker(
                point: selectedLocation,
                width: 50,
                height: 50,
                child: const Icon(
                  Icons.location_pin,
                  size: 45,
                  color: Colors.red,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
