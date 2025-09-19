import 'dart:io';
import 'package:flutter/material.dart';
import 'EditPage.dart';
import 'database_helper.dart';
import 'PrintBookingPage.dart';
import 'notification_helper.dart';

class BookingDetailPage extends StatefulWidget {
  final Booking booking;

  BookingDetailPage({required this.booking});

  @override
  _BookingDetailPageState createState() => _BookingDetailPageState();
}

class _BookingDetailPageState extends State<BookingDetailPage> {
  late Booking _currentBooking;

  @override
  void initState() {
    super.initState();
    _currentBooking = widget.booking;
  }

  Future<void> _refreshBooking() async {
    final updatedBooking = await DatabaseHelper.instance.fetchBookingById(_currentBooking.id!);
    setState(() {
      _currentBooking = updatedBooking!;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text('Booking Details', style: TextStyle(color: Colors.black)),
        actions: [
          IconButton(
            icon: Icon(Icons.print, color: Colors.black),
            onPressed: () async {
              await PrintHelper().printBookingReport(context, _currentBooking);
            },
          ),
          IconButton(
            icon: Icon(Icons.edit, color: Colors.blueAccent),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => EditBookingPage(booking: _currentBooking),
                ),
              );
              await _refreshBooking(); // Refresh after coming back
            },
          ),
          IconButton(
            icon: Icon(Icons.delete, color: Colors.redAccent),
            onPressed: () async {
              bool? confirmDelete = await _showDeleteDialog(context);
              if (confirmDelete == true) {
                await _deleteBookingAndImages(context);
              }
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetailCard('Name', _currentBooking.name),
              _buildDetailCard('Aadhar', _currentBooking.aadhar),
              _buildDetailCard('Phone', _currentBooking.phone ?? '-'),
              _buildDetailCard('Room Type', _currentBooking.roomType),
              _buildDetailCard('Number of Rooms', _currentBooking.roomCount.toString()),
              _buildDetailCard('Check-In Date', '${_currentBooking.checkInDate} ${_currentBooking.checkInTime}'),
              _buildDetailCard('Check-Out Date', '${_currentBooking.checkOutDate} ${_currentBooking.checkOutTime}'),
              _buildDetailCard('Advance Amount',  _currentBooking.amount != null ? '₹' + _currentBooking.amount!.toStringAsFixed(2) : 'Not Paid'),
              _buildDetailCard('Total Amount',  _currentBooking.totalAmount != null ? '₹' + _currentBooking.totalAmount!.toStringAsFixed(2) : '-'),
              _buildDetailCard('Purpose', _currentBooking.purpose),
              _buildDetailCard('Booked Date', _currentBooking.bookedDate),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailCard(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Card(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        elevation: 5,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 16,
                  fontWeight: FontWeight.w300,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<bool?> _showDeleteDialog(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Delete Booking'),
          content: Text('Are you sure you want to delete this booking?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text('Cancel', style: TextStyle(color: Colors.white)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text('Delete', style: TextStyle(color: Colors.redAccent)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _deleteBookingAndImages(BuildContext context) async {
    // Construct the folder path for this booking
    String folderPath = '/storage/emulated/0/Hotel Bookings/${_currentBooking.name} ${_currentBooking.bookedDate}';

    // Delete the image folder
    await _deleteImageFolder(folderPath);

    // Cancel any scheduled notification for this booking
    await NotificationHelper.cancelBookingNotification(_currentBooking.id!);

    // Then delete the booking from the database
    await DatabaseHelper.instance.deleteBooking(_currentBooking.id!);

    // Navigate back to the previous screen (Booking History page)
    Navigator.pop(context, true); // Now this context is valid
  }

  Future<void> _deleteImageFolder(String folderPath) async {
    if (folderPath != null && folderPath.isNotEmpty) {
      final directory = Directory(folderPath);

      // Check if the directory exists
      if (await directory.exists()) {
        try {
          // Delete all the files in the directory
          await directory.delete(recursive: true);
          print("Directory and all its contents deleted: $folderPath");
        } catch (e) {
          print("Error deleting folder: $e");
        }
      }
    }
  }
}
