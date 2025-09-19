import 'package:flutter/material.dart';
import 'hotel_booking_page.dart'; // Make sure this file exists in lib/
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'notification_helper.dart';

final RouteObserver<ModalRoute<void>> routeObserver = RouteObserver<ModalRoute<void>>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationHelper.initialize();
  runApp(HotelBookingApp());
}

class HotelBookingApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hotel Booking App',
	  navigatorObservers: [routeObserver],
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.teal,
        fontFamily: 'Roboto',
        inputDecorationTheme: InputDecorationTheme(
          labelStyle: TextStyle(color: Colors.teal[800]),
        ),
      ),
      home: HotelBookingPage(),
    );
  }
}
