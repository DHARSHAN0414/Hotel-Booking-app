import 'dart:io';
import 'package:flutter/material.dart';
import 'database_helper.dart';
import 'notification_helper.dart';

class EditBookingPage extends StatefulWidget {
  final Booking booking;

  EditBookingPage({required this.booking});

  @override
  _EditBookingPageState createState() => _EditBookingPageState();
}

class _EditBookingPageState extends State<EditBookingPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _roomTypeController = TextEditingController();
  final TextEditingController _totalAmountController = TextEditingController();
  final TextEditingController _checkInDateController = TextEditingController();
  final TextEditingController _checkOutDateController = TextEditingController();
  final TextEditingController _checkInTimeController = TextEditingController(); 
  final TextEditingController _checkOutTimeController = TextEditingController(); 
  final TextEditingController _purposeController = TextEditingController();
  final TextEditingController _roomCountController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Initializing controllers with current booking values
    _nameController.text = widget.booking.name;
    _phoneController.text = widget.booking.phone ?? '';
    _roomTypeController.text = widget.booking.roomType;
    _totalAmountController.text = widget.booking.totalAmount?.toString() ?? '0';
    _checkInDateController.text = widget.booking.checkInDate;
    _checkOutDateController.text = widget.booking.checkOutDate;
    _checkInTimeController.text = widget.booking.checkInTime;
    _checkOutTimeController.text = widget.booking.checkOutTime;
    _purposeController.text = widget.booking.purpose;
    _roomCountController.text = widget.booking.roomCount.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text('Edit Booking', style: TextStyle(color: Colors.black)),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                _buildTextField(_nameController, 'Name'),
                _buildTextField(_phoneController, 'Phone', keyboardType: TextInputType.number),
                _buildTextField(_roomTypeController, 'Room Type'),
                _buildTextField(_totalAmountController, 'Total Amount', keyboardType: TextInputType.number),
                _buildTextField(_checkInDateController, 'Check-In Date', isDateField: true),
                _buildTextField(_checkInTimeController, 'Check-In Time', isTimeField: true),
                _buildTextField(_checkOutDateController, 'Check-Out Date', isDateField: true),
                _buildTextField(_checkOutTimeController, 'Check-Out Time', isTimeField: true),
                _buildTextField(_purposeController, 'Purpose'),
                _buildTextField(_roomCountController, 'Room Count', keyboardType: TextInputType.number),
                SizedBox(height: 20),
                ElevatedButton(
				  style: ElevatedButton.styleFrom(
					backgroundColor: Colors.white,
					foregroundColor: Colors.black, // Change text color here
					padding: EdgeInsets.symmetric(horizontal: 50, vertical: 15),
					textStyle: TextStyle(fontSize: 18),
				  ),

                  onPressed: () async {
                    if (_formKey.currentState!.validate()) {
                      await DatabaseHelper.instance.updateBookingFieldsOnly(Booking(
						  id: widget.booking.id,
						  name: _nameController.text,
						  aadhar: widget.booking.aadhar,
                          phone: _phoneController.text,
						  checkInDate: _checkInDateController.text,
						  checkOutDate: _checkOutDateController.text,
						  checkInTime: _checkInTimeController.text,
						  checkOutTime: _checkOutTimeController.text,
						  purpose: _purposeController.text,
						  roomCount: _roomCountController.text,
						  roomType: _roomTypeController.text,
						  personImagePath: widget.booking.personImagePath,
						  aadharImagePath: widget.booking.aadharImagePath,
						  signatureImagePath: widget.booking.signatureImagePath,
						  isAdvancePaid: widget.booking.isAdvancePaid, // required for constructor, but ignored
						  amount: widget.booking.amount,
						  totalAmount: double.tryParse(_totalAmountController.text),
						  bookedDate: widget.booking.bookedDate,
						));

                      // Cancel existing notification and reschedule at updated time if advance is paid
                      if (widget.booking.id != null) {
                        await NotificationHelper.cancelBookingNotification(widget.booking.id!);
                        if (widget.booking.isAdvancePaid && _checkInDateController.text.isNotEmpty) {
                          final newCheckInDate = DateTime.parse(_checkInDateController.text);
                          await NotificationHelper.showBookingNotification(
                            widget.booking.id!,
                            newCheckInDate,
                            checkInTime: _checkInTimeController.text,
                          );
                        }
                      }
                      Navigator.pop(context); 
                    }
                  },
                  child: Text('Save Changes', style: TextStyle(fontSize: 14)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, {TextInputType? keyboardType, bool isDateField = false, bool isTimeField = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: Colors.black),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide(color: Colors.black),
          ),
          contentPadding: EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        ),
        style: TextStyle(color: Colors.black),
        validator: (value) {
          if (value == null || value.isEmpty) {
            return '$label is required';
          }
          if (label == 'Phone' && value.length != 10) {
            return 'Phone must be 10 digits';
          }
          return null;
        },
        onTap: () {
          if (isDateField) {
            _selectDate(controller, label);
          } else if (isTimeField) {
            _selectTime(controller, label);
          }
        },
      ),
    );
  }

  Future<void> _selectDate(TextEditingController controller, String label) async {
    DateTime currentDate = DateTime.now();
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: currentDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (pickedDate != null) {
      setState(() {
        controller.text = '${pickedDate.toLocal()}'.split(' ')[0];
      });
    }
  }

  Future<void> _selectTime(TextEditingController controller, String label) async {
    TimeOfDay currentTime = TimeOfDay.now();
    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: currentTime,
    );
    if (pickedTime != null) {
      setState(() {
        controller.text = pickedTime.format(context);
      });
    }
  }
}
