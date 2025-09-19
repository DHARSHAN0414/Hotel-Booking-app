import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'database_helper.dart';
import 'BookDetailPage.dart';
import 'main.dart'; // RouteObserver

class HistoryPage extends StatefulWidget {
  @override
  _HistoryPageState createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> with RouteAware {
  late Future<List<Booking>> _bookings;
  DateTime? selectedDate;
  bool _isSortedByAdvance = false;
  bool _isShowingAllBookings = false; // New flag to track all bookings state
  bool _isFilteredByAadhaar = false; // New flag to track Aadhaar filter state

  @override
  void initState() {
    super.initState();
    _refreshBookings();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    routeObserver.subscribe(this, ModalRoute.of(context)!);
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPush() {
    _refreshBookings();
  }

  Future<void> _refreshBookings() async {
    setState(() {
      selectedDate = null;
      _isSortedByAdvance = false;
      _isShowingAllBookings = false; // Reset the flag
      _isFilteredByAadhaar = false; // Reset the flag
      _bookings = DatabaseHelper.instance.fetchBookingsForToday();
    });
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime currentDate = DateTime.now();
    final DateTime initialDate = selectedDate ?? currentDate;

    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );

    if (pickedDate != null && pickedDate != selectedDate) {
      setState(() {
        selectedDate = pickedDate;
        _isSortedByAdvance = false;
        _isShowingAllBookings = false; // Reset the flag
        _isFilteredByAadhaar = false; // Reset the flag
        String formattedDate = DateFormat('yyyy-MM-dd').format(selectedDate!);
        _bookings = DatabaseHelper.instance.fetchBookingsByDate(formattedDate);
      });
    }
  }

  Future<void> _showFilterOptions(BuildContext context) async {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Container(
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text('Sort by Advance Paid', style: TextStyle(color: Colors.black)),
                onTap: () async {
                  Navigator.pop(context);
                  setState(() {
                    _isSortedByAdvance = true;
                    _isShowingAllBookings = false; // Reset the flag
                    _isFilteredByAadhaar = false; // Reset the flag
                    _bookings = DatabaseHelper.instance.fetchBookingsSortedByAdvancePaid();
                  });
                },
              ),
              ListTile(
                title: Text('Search by Aadhaar Number', style: TextStyle(color: Colors.black)),
                onTap: () async {
                  Navigator.pop(context);
                  String? aadhar = await _showAadharSearchDialog(context);
                  if (aadhar != null && aadhar.isNotEmpty) {
                    setState(() {
                      _isSortedByAdvance = false;
                      _isShowingAllBookings = false; // Reset the flag
                      _isFilteredByAadhaar = true; // Set the flag
                      _bookings = DatabaseHelper.instance.fetchBookingsByAadhaar(aadhar);
                    });
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<String?> _showAadharSearchDialog(BuildContext context) async {
    TextEditingController aadharController = TextEditingController();
    String? aadhar;

    return showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.grey[850],
          title: Text('Enter Aadhaar Card Number', style: TextStyle(color: Colors.white)),
          content: TextField(
            controller: aadharController,
            keyboardType: TextInputType.number,
            style: TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Aadhaar Number',
              hintStyle: TextStyle(color: Colors.grey),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: Colors.white),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: Text('Cancel', style: TextStyle(color: Colors.white)),
            ),
            TextButton(
              onPressed: () {
                aadhar = aadharController.text.trim();
                Navigator.pop(context, aadhar);
              },
              child: Text('Search', style: TextStyle(color: Colors.blue)),
            ),
          ],
        );
      },
    );
  }

@override
Widget build(BuildContext context) {
  return Scaffold(
    backgroundColor: Colors.white,
    appBar: AppBar(
      backgroundColor: Colors.white,
      title: Text('Booking History', style: TextStyle(color: Colors.black)),
      actions: [
        IconButton(
          icon: Icon(Icons.filter_alt, color: Colors.black),
          onPressed: () => _showFilterOptions(context),
        ),
        IconButton(
          icon: Icon(Icons.date_range, color: Colors.black),
          onPressed: () => _selectDate(context),
        ),
        PopupMenuButton<String>(
          icon: Icon(Icons.more_vert, color: Colors.black),
          onSelected: (value) {
            if (value == 'show_all') {
              setState(() {
                selectedDate = null;
                _isSortedByAdvance = false;
                _isShowingAllBookings = true; // Set the flag
                _bookings = DatabaseHelper.instance.fetchAllBookings();
              });
            }
          },
          itemBuilder: (BuildContext context) => [
            PopupMenuItem<String>(
              value: 'show_all',
              child: Container(
               // color: Colors.white,  // Set the background color of the item
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text(
                  'Show All Bookings',
                  // style: TextStyle(color: Colors.black),  // Text color black for visibility
                ),
              ),
            ),
          ],
          color: Colors.white,  // Popup menu background color (for the popup itself)
          elevation: 8,
        )
      ],
    ),
    body: Column(
      children: [
        if (selectedDate != null)
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'Bookings for ${DateFormat('MMM dd, yyyy').format(selectedDate!)}',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black),
            ),
          ),
        if (_isShowingAllBookings)
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'Total Bookings',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black),
            ),
          ),
        if (!_isSortedByAdvance && !_isFilteredByAadhaar && !_isShowingAllBookings && selectedDate == null)
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'Today\'s Bookings',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black),
            ),
          ),
        Expanded(
          child: FutureBuilder<List<Booking>>(
            future: _bookings,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Text('Error: ${snapshot.error}', style: TextStyle(color: Colors.black)),
                );
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return RefreshIndicator(
                  onRefresh: _refreshBookings,
                  child: ListView(
                    physics: AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(height: 100),
                      Center(child: Text('No bookings found.', style: TextStyle(color: Colors.black))),
                    ],
                  ),
                );
              }

              List<Booking> bookings = snapshot.data!.reversed.toList();

              if (_isSortedByAdvance) {
                // Group by bookingDate
                Map<String, List<Booking>> groupedBookings = {};
                for (var booking in bookings) {
                  String date = DateFormat('yyyy-MM-dd').format(DateTime.parse(booking.checkInDate));
                  if (!groupedBookings.containsKey(date)) {
                    groupedBookings[date] = [];
                  }
                  groupedBookings[date]!.add(booking);
                }

                return RefreshIndicator(
                  onRefresh: _refreshBookings,
                  child: ListView(
                    physics: AlwaysScrollableScrollPhysics(),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text(
                          'Advance to be paid on:',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black),
                        ),
                      ),
                      ...groupedBookings.entries.map((entry) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
                              child: Text(
                                DateFormat('MMM dd, yyyy').format(DateTime.parse(entry.key)),
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.grey[800]),
                              ),
                            ),
                            ...entry.value.reversed.map((booking) { // Reverse the order within each date group
                              return Card(
                                margin: EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                                color: Colors.white,
                                elevation: 8,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: ListTile(
                                  contentPadding: EdgeInsets.all(16),
                                  title: Text(
                                    booking.name,
                                    style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Text(
                                    'Room Type: ${booking.roomType}',
                                    style: TextStyle(color: Colors.black),
                                  ),
                                  trailing: Icon(Icons.arrow_forward, color: Colors.blueAccent),
                                  onTap: () async {
                                    final result = await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => BookingDetailPage(booking: booking),
                                      ),
                                    );
                                    if (result == true) {
                                      _refreshBookings(); // <--- refresh after deletion
                                    }
                                  },
                                ),
                              );
                            }).toList(),
                          ],
                        );
                      }).toList(),
                    ],
                  ),
                );
              }

              // Group by bookingDate for all bookings
              if (_isShowingAllBookings) {
                Map<String, List<Booking>> groupedBookings = {};
                for (var booking in bookings) {
                  String date = DateFormat('yyyy-MM-dd').format(DateTime.parse(booking.bookedDate));
                  if (!groupedBookings.containsKey(date)) {
                    groupedBookings[date] = [];
                  }
                  groupedBookings[date]!.add(booking);
                }

                return RefreshIndicator(
                  onRefresh: _refreshBookings,
                  child: ListView(
                    physics: AlwaysScrollableScrollPhysics(),
                    children: [
                      ...groupedBookings.entries.map((entry) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
                              child: Text(
                                DateFormat('MMM dd, yyyy').format(DateTime.parse(entry.key)),
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.grey[800]),
                              ),
                            ),
                            ...entry.value.reversed.map((booking) { // Reverse the order within each date group
                              return Card(
                                margin: EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                                color: Colors.white,
                                elevation: 8,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: ListTile(
                                  contentPadding: EdgeInsets.all(16),
                                  title: Text(
                                    booking.name,
                                    style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Text(
                                    'Room Type: ${booking.roomType}',
                                    style: TextStyle(color: Colors.black),
                                  ),
                                  trailing: Icon(Icons.arrow_forward, color: Colors.blueAccent),
                                  onTap: () async {
                                    final result = await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => BookingDetailPage(booking: booking),
                                      ),
                                    );
                                    if (result == true) {
                                      _refreshBookings(); // <--- refresh after deletion
                                    }
                                  },
                                ),
                              );
                            }).toList(),
                          ],
                        );
                      }).toList(),
                    ],
                  ),
                );
              }

              // Default booking list view
              return RefreshIndicator(
                onRefresh: _refreshBookings,
                child: ListView.builder(
                  physics: AlwaysScrollableScrollPhysics(),
                  itemCount: bookings.length,
                  itemBuilder: (context, index) {
                    return Card(
                      margin: EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                      color: Colors.white,
                      elevation: 8,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        contentPadding: EdgeInsets.all(16),
                        title: Text(
                          bookings[index].name,
                          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          'Room Type: ${bookings[index].roomType}',
                          style: TextStyle(color: Colors.black),
                        ),
                        trailing: Icon(Icons.arrow_forward, color: Colors.blueAccent),
                        onTap: () async {
                          final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => BookingDetailPage(booking: bookings[index]),
                            ),
                          );
                          if (result == true) {
                            _refreshBookings(); // <--- refresh if booking was deleted
                          }
                        },
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    ),
  );
}


}
