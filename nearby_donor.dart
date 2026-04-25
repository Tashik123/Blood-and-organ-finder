import 'package:donor_finder/Dashboard/donor_profile_page.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class NearbyDonorPage extends StatefulWidget {
  const NearbyDonorPage({super.key});

  @override
  State<NearbyDonorPage> createState() => _NearbyDonorPageState();
}

class _NearbyDonorPageState extends State<NearbyDonorPage> {
  Position? currentPosition;
  List<Map<String, dynamic>> nearbyDonors = [];
  bool loading = true;
  late GoogleMapController mapController;
  Set<Marker> markers = {};

  @override
  void initState() {
    super.initState();
    getCurrentLocation();
  }

  //Get user's current location
  Future<void> getCurrentLocation() async {
    try {
      LocationPermission permission = await Geolocator.requestPermission();

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Location permission denied")),
        );
        setState(() => loading = false);
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);

      setState(() {
        currentPosition = position;
      });

      fetchNearbyDonors();
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
      setState(() => loading = false);
    }
  }

  Future<void> fetchNearbyDonors() async {
    if (currentPosition == null) return;

    try {
      final snapshot =
      await FirebaseFirestore.instance.collection('donors').get();

      List<Map<String, dynamic>> tempList = [];

      for (var doc in snapshot.docs) {
        Map<String, dynamic> data = doc.data();

        double? lat = (data['latitude'] as num?)?.toDouble();
        double? long = (data['longitude'] as num?)?.toDouble();

        if (lat == null || long == null) continue;

        double distanceInMeters = Geolocator.distanceBetween(
          currentPosition!.latitude,
          currentPosition!.longitude,
          lat,
          long,
        );

        double distanceInKm = distanceInMeters / 1000;

        if (distanceInKm <= 3) {
          data['distance_km'] = distanceInKm.toStringAsFixed(2);
          tempList.add(data);


          markers.add(Marker(
            markerId: MarkerId(data['name'] ?? lat.toString()),
            position: LatLng(lat, long),
            infoWindow: InfoWindow(
              title: data['name'] ?? 'Unknown',
              snippet:
              "Blood: ${data['blood_group'] ?? 'N/A'}\nDistance: ${distanceInKm.toStringAsFixed(2)} km",
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => DonorProfilePage(donor: data)),
                );
              },
            ),
          ));
        }
      }

      setState(() {
        nearbyDonors = tempList;
        loading = false;
      });
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: const Text("Nearby Donors"),
          backgroundColor: Colors.red),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : currentPosition == null
          ? const Center(child: Text("Could not get your location"))
          : GoogleMap(
        initialCameraPosition: CameraPosition(
          target: LatLng(
              currentPosition!.latitude, currentPosition!.longitude),
          zoom: 13,
        ),
        myLocationEnabled: true,
        markers: markers,
        onMapCreated: (GoogleMapController controller) {
          mapController = controller;
        },
      ),
    );
  }
}
