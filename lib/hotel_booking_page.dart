import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:signature/signature.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'database_helper.dart'; // Import your DatabaseHelper class
import 'HistoryPage.dart';
import 'notification_helper.dart';
import 'compress_image.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter/services.dart';

class HotelBookingPage extends StatefulWidget {
  @override
  _HotelBookingPageState createState() => _HotelBookingPageState();
}

class _HotelBookingPageState extends State<HotelBookingPage> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final TextEditingController nameController = TextEditingController();
  final TextEditingController aadharController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController checkInController = TextEditingController();
  final TextEditingController checkOutController = TextEditingController();
  final TextEditingController purposeController = TextEditingController();
  final TextEditingController checkInTimeController = TextEditingController();
  final TextEditingController checkOutTimeController = TextEditingController();
  final TextEditingController amountController = TextEditingController();
  final TextEditingController totalAmountController = TextEditingController();

  // Room type and number of rooms
  String? _selectedRoomType = 'Standard';
  List<String> _selectedRooms = [];

  // Room types and corresponding room numbers
  final Map<String, List<String>> roomOptions = {
    'Standard': ['101'],
    'Deluxe': ['102', '103', '104'],
    'Marriage Package': ['Full'],
  };

  // Images for Person, Aadhar, and Signature
  List<File?> _personImages = []; // Store multiple person images
  File? _aadharImage;
  File? _signatureImage;

  // Picker instance
  final ImagePicker _picker = ImagePicker();

  // Flags to check if photo has been taken
  bool _isPersonPhotoTaken = false;
  bool _isAadharPhotoTaken = false;
  bool _isSignatureTaken = false;
  bool _roomSelectionError = false;

  // Track if advance is paid
  bool _isAdvancePaid = false;

  // Signature Controller
  final SignatureController _signatureController = SignatureController(
    penStrokeWidth: 5,
    penColor: Colors.black, // Ensure pen color contrasts with the background
    exportBackgroundColor: Colors.white, // Adjust if background color isn't working
  );

  // Function to select date
  Future<void> _selectDate(TextEditingController controller) async {
    DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2023),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark(),
          child: child!,
        );
      },
    );

    if (pickedDate != null) {
      String formattedDate = DateFormat('yyyy-MM-dd').format(pickedDate);
      setState(() {
        controller.text = formattedDate;
      });
    }
  }

  Future<void> _selectTime(TextEditingController controller) async {
    TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark(),
          child: child!,
        );
      },
    );

    if (pickedTime != null) {
      final now = DateTime.now();
      final formattedTime = TimeOfDay(
        hour: pickedTime.hour,
        minute: pickedTime.minute,
      ).format(context);

      setState(() {
        controller.text = formattedTime;
      });
    }
  }

  // Function to pick an image
  Future<void> _pickImage(String type) async {
    PermissionStatus permissionStatus = await Permission.camera.request();

    if (permissionStatus.isGranted) {
      final XFile? pickedFile = await _picker.pickImage(source: ImageSource.camera);

      if (pickedFile != null) {
        // Compress image before adding it to the list
        File? compressedFile = await compressImage(pickedFile);

        setState(() {
          if (type == 'person') {
            String timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
            String fileName = 'person_$timestamp.jpg';
            _personImages.add(compressedFile); // Use the compressed image
            _isPersonPhotoTaken = true;
          } else if (type == 'aadhar') {
            _aadharImage = compressedFile; // Use the compressed image
            _isAadharPhotoTaken = true;
          }
        });
      } else {
        print("No image selected.");
      }
    } else {
      print("Camera permission denied.");
    }
  }

  Future<void> _saveImageToCustomDirectory(File imageFile, String fileName) async {
    final status = await Permission.manageExternalStorage.request();

    if (status.isGranted) {
      try {
        final directory = Directory('/storage/emulated/0/Hotel Bookings');
        if (!await directory.exists()) {
          await directory.create(recursive: true);
        }
        final targetPath = '${directory.path}/$fileName';
        await imageFile.copy(targetPath);
        print('Saved to $targetPath');
      } catch (e) {
        print('Error saving image: $e');
      }
    } else {
      print('Storage permission denied');
    }
  }

  Future<bool> _ensureStoragePermission() async {
    final status = await Permission.manageExternalStorage.request();
    return status.isGranted;
  }

  // Function to save the signature automatically when form is submitted
  Future<void> _saveSignature() async {
    if (_signatureController.isNotEmpty) {
      final signature = await _signatureController.toPngBytes();
      if (signature != null) {
        final personName = nameController.text;
        final bookedDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
        final folderPath = '/storage/emulated/0/Hotel Bookings/$personName $bookedDate';

        // Create folder if it doesn't exist
        final folder = Directory(folderPath);
        if (!await folder.exists()) {
          await folder.create(recursive: true); // Ensure the folder is created
          print("Folder created at: $folderPath");
        }

        final signaturePath = '$folderPath/signature.png';
        final file = File(signaturePath);
        await file.writeAsBytes(signature);

        setState(() {
          _signatureImage = file;
          _isSignatureTaken = true;
        });

        print("Signature saved to: $signaturePath");
      }
    }
  }

  void _submitForm() async {
    if (!await _ensureStoragePermission()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Storage permission is required to save images.")),
      );
      return;
    }

    if (_formKey.currentState!.validate()) {
      FocusScope.of(context).unfocus();
	  if (_selectedRooms.isEmpty) {
      setState(() {
        _roomSelectionError = true;
      });
      return;
    }

    setState(() {
      _roomSelectionError = false;
    });
	
      final personName = nameController.text;
      final aadharNumber = aadharController.text;
      final phoneNumber = phoneController.text;
      final checkIn = checkInController.text;
      final checkOut = checkOutController.text;
      final checkInTime = checkInTimeController.text;
      final checkOutTime = checkOutTimeController.text;
      final roomType = _selectedRoomType!;
      final purpose = purposeController.text;
      final roomCountDisplay = _selectedRooms.join(', ');
      final amountPaid = _isAdvancePaid ? "₹${amountController.text}" : "Not Paid";
      final totalAmountDisplay = totalAmountController.text;

      // Show detailed confirmation dialog
      final shouldSubmit = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text("Confirm Booking Details"),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildInfoRow("Name", personName),
                _buildInfoRow("Aadhar", aadharNumber),
                _buildInfoRow("Phone", phoneNumber),
                _buildInfoRow("Room Type", roomType),
                _buildInfoRow("Room Count", roomCountDisplay),
                _buildInfoRow("Purpose", purpose),
                _buildInfoRow("Check-in", "$checkIn at $checkInTime"),
                _buildInfoRow("Check-out", "$checkOut at $checkOutTime"),
                _buildInfoRow("Total Amount", "₹$totalAmountDisplay"),
                _buildInfoRow("Advance Paid", amountPaid),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text("Confirm"),
            ),
          ],
        ),
      );

      if (shouldSubmit != true) return;

      final bookedDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final directory = await getExternalStorageDirectory();
      final path = directory!.path;
      final folderPath = '/storage/emulated/0/Hotel Bookings/$personName $bookedDate';

      final folder = Directory(folderPath);
      if (!await folder.exists()) {
        await folder.create(recursive: true);
        print("Folder created at: $folderPath");
      }

      for (var i = 0; i < _personImages.length; i++) {
        String timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
        String personImagePath = '$folderPath/person_${timestamp}_$i.jpg';
        await _personImages[i]!.copy(personImagePath);
        print("Person image saved to: $personImagePath");
      }

      final aadharImagePath = '$folderPath/aadhar_image.jpg';
      if (_aadharImage != null) {
        await _aadharImage!.copy(aadharImagePath);
        print("Aadhar image saved to: $aadharImagePath");
      }

      await _saveSignature();

      final booking = Booking(
        name: personName,
        aadhar: aadharNumber,
        phone: phoneNumber,
        checkInDate: checkIn,
        checkOutDate: checkOut,
        checkInTime: checkInTime,
        checkOutTime: checkOutTime,
        roomCount: _selectedRooms.join(', '),
        purpose: purpose,
        roomType: roomType,
        personImagePath: folderPath,
        aadharImagePath: aadharImagePath,
        signatureImagePath: '$folderPath/signature.png',
        isAdvancePaid: _isAdvancePaid,
        amount: _isAdvancePaid ? double.parse(amountController.text) : null,
        totalAmount: double.tryParse(totalAmountDisplay),
        bookedDate: bookedDate,
      );

      final bookingId = await DatabaseHelper.instance.insertBooking(booking);

      if (_isAdvancePaid && checkIn.isNotEmpty) {
        DateTime checkInDate = DateFormat('yyyy-MM-dd').parse(checkIn);
        await NotificationHelper.showBookingNotification(
          bookingId,
          checkInDate,
          checkInTime: checkInTime,
        );
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Booking Submitted!", style: TextStyle(color: Colors.white))),
      );
    }
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("$label: ", style: TextStyle(fontWeight: FontWeight.bold)),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Widget buildTextField(String label, TextEditingController controller, {bool isNumeric = false, bool isDate = false, Widget? cameraIcon}) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: GestureDetector(
        onTap: isDate ? () => _selectDate(controller) : null,
        child: AbsorbPointer(
          absorbing: isDate,
          child: TextFormField(
            controller: controller,
            keyboardType: isNumeric ? TextInputType.number : TextInputType.text,
            style: TextStyle(color: Colors.black),
            decoration: InputDecoration(
              labelText: label,
              labelStyle: TextStyle(color: Colors.black),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              suffixIcon: isDate ? IconButton(
                icon: Icon(
                  Icons.calendar_today,
                  color: Colors.black, // Set the desired color here
                ),
                onPressed: () => _selectDate(controller),
              ) : cameraIcon,
            ),
            validator: (value) {
              if (_selectedRoomType == 'Marriage Package') {
                return null; // No validation for Marriage Package
              }
              if (value == null || value.isEmpty) {
                return 'Required';
              }
              if (label == "Aadhar" && value.length != 12) {
                return 'Aadhar must be 12 digits';
              }
              if (label == "Phone" && value.length != 10) {
                return 'Phone must be 10 digits';
              }
			  if ((label == 'Advance Paid Amount' || label == 'Total Amount') && double.tryParse(value) == null) {
				return 'Enter a valid amount';
			  }
			  if (label == "Choose Rooms" && _selectedRooms.isEmpty) {
              return 'Please select at least one room';
            }
              return null;
            },
          ),
        ),
      ),
    );
  }

  void _showMultiSelect() async {
    final List<String>? results = await showDialog(
      context: context,
      builder: (BuildContext context) {
        return MultiSelect(items: roomOptions[_selectedRoomType]!);
      },
    );

    // Update UI
    if (results != null) {
      setState(() {
        _selectedRooms = results;
      });
    }
  }

  Widget buildRoomSelectionCard() {
    return Card(
      color: Colors.white,
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Room Details", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black)),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: _selectedRoomType,
              items: roomOptions.keys.map((String roomType) {
                return DropdownMenuItem<String>(
                  value: roomType,
                  child: Text(roomType, style: TextStyle(color: Colors.black)),
                );
              }).toList(),
              onChanged: (newValue) {
                setState(() {
                  _selectedRoomType = newValue;
                  if (newValue == 'Marriage Package') {
                    _selectedRooms = ['Full'];
                  } else {
                    _selectedRooms = [];
                  }
                });
              },
              decoration: InputDecoration(
                labelText: 'Room Type',
                labelStyle: TextStyle(color: Colors.black),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              dropdownColor: Colors.white, // Change this to your desired color
              style: TextStyle(color: Colors.black), // Change text color if needed
            ),
            const SizedBox(height: 10),
			AbsorbPointer(
			  absorbing: _selectedRoomType == 'Marriage Package',
			  child: Opacity(
				opacity: _selectedRoomType == 'Marriage Package' ? 0.5 : 1,
				child: Column(
				  children: [
					ElevatedButton(
					  onPressed: _showMultiSelect,
					  style: ElevatedButton.styleFrom(
						backgroundColor: Colors.white, // Button background color
						foregroundColor: Colors.black, // Text/icon color
					  ),
					  child: const Text('Choose Rooms'),
					),
					Wrap(
					  children: _selectedRooms
						  .map((e) => Chip(
								label: Text(
								  e,
								  style: const TextStyle(color: Colors.black),
								),
								backgroundColor: Colors.white,
								shape: StadiumBorder(
								  side: BorderSide(color: Colors.grey.shade400),
								),
							  ))
						  .toList(),
						  ),
						  if (_roomSelectionError)
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Text(
                        "Please select at least one room.",
                        style: TextStyle(color: Colors.red, fontSize: 12),
                    ),
					),
				  ],
				),
			  ),
			),
          ],
        ),
      ),
    );
  }

  Widget buildSectionCard(String title, List<Widget> fields) {
    return Card(
      color: Colors.white,
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black)),
            const SizedBox(height: 10),
            ...fields,
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
        statusBarColor: Colors.transparent, // Set your preferred color here
        statusBarIconBrightness: Brightness.dark, // Set the icon brightness
    ));
   return GestureDetector(
    onTap: () {
      FocusScope.of(context).unfocus(); // Hide keyboard when tapping outside of a text field
    },
    child: Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              backgroundColor: Colors.white,
              pinned: false,  // Set this to false to make the AppBar scroll away
              // floating: true, // Optional: You can set this to true to make the AppBar reappear when you scroll up
              elevation: 0,
              expandedHeight: 60, // Optional: increase if needed
              flexibleSpace: FlexibleSpaceBar(
                background: Center(
                  child: Padding(
                    padding: EdgeInsets.only(top: 5.0),
                    child: Image.asset(
                      'assets/images/title_logo.png',
                      height: 45,
                    ),
                  ),
                ),
                //   centerTitle: true,
              ),
              actions: [
                IconButton(
                  icon: Icon(Icons.history, color: Colors.black),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => HistoryPage()),
                    );
                  },
                ),
              ],
            ),
            SliverList(
              delegate: SliverChildListDelegate(
                [
                  // The content of your form goes here
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          // Personal Details Section
                          buildSectionCard(
                            "Personal Details",
                            [
                              buildTextField("Name", nameController, cameraIcon: IconButton(
                                icon: Icon(
                                  _isPersonPhotoTaken ? Icons.camera_alt_outlined : Icons.camera_alt,
                                  color: _isPersonPhotoTaken ? Colors.green : Colors.black,
                                ),
                                onPressed: () => _pickImage('person'),
                              )),
                              buildTextField("Phone", phoneController, isNumeric: true),
                              if (_isPersonPhotoTaken)
                                Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Row(
                                    children: [
                                      for (int i = 0; i < _personImages.length; i++)
                                        Stack(
                                          children: [
                                            Image.file(_personImages[i]!, width: 100, height: 100),
                                            Positioned(
                                              top: 0,
                                              right: 0,
                                              child: IconButton(
                                                icon: Icon(Icons.clear, color: Colors.red),
                                                onPressed: () {
                                                  setState(() {
                                                    _personImages.removeAt(i); // Remove the image from the list
                                                    if (_personImages.isEmpty) {
                                                      _isPersonPhotoTaken = false; // Reset flag if no images are left
                                                    }
                                                  });
                                                },
                                              ),
                                            ),
                                          ],
                                        ),
                                    ],
                                  ),
                                ),
                              buildTextField("Aadhar", aadharController, isNumeric: true, cameraIcon: IconButton(
                                icon: Icon(
                                  _isAadharPhotoTaken ? Icons.camera_alt_outlined : Icons.camera_alt,
                                  color: _isAadharPhotoTaken ? Colors.green : Colors.black,
                                ),
                                onPressed: () => _pickImage('aadhar'),
                              )),
                              if (_isAadharPhotoTaken)
                                Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Row(
                                    children: [
                                      Stack(
                                        children: [
                                          Image.file(_aadharImage!, width: 100, height: 100),
                                          Positioned(
                                            top: 0,
                                            right: 0,
                                            child: IconButton(
                                              icon: Icon(Icons.clear, color: Colors.red),
                                              onPressed: () {
                                                setState(() {
                                                  _aadharImage = null; // Clear the Aadhar image
                                                  _isAadharPhotoTaken = false; // Reset flag
                                                });
                                              },
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          // Room Details Section
                          buildRoomSelectionCard(),
                          const SizedBox(height: 16),
                          // Booking Dates Section
                          buildSectionCard(
                            "Booking Dates",
                            [
                              Row(
                                children: [
                                  Expanded(child: buildTextField("Check-In Date", checkInController, isDate: true)),
                                  const SizedBox(width: 8),
                                  Expanded(child: buildTextField("Check-In Time", checkInTimeController, isDate: false, cameraIcon: IconButton(
                                    icon: Icon(Icons.access_time, color: Colors.black),
                                    onPressed: () => _selectTime(checkInTimeController),
                                  ))),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(child: buildTextField("Check-Out Date", checkOutController, isDate: true)),
                                  const SizedBox(width: 8),
                                  Expanded(child: buildTextField("Check-Out Time", checkOutTimeController, isDate: false, cameraIcon: IconButton(
                                    icon: Icon(Icons.access_time, color: Colors.black),
                                    onPressed: () => _selectTime(checkOutTimeController),
                                  ))),
                                ],
                              ),
                            ],
                          ),

                          const SizedBox(height: 16),
                          // Additional Details Section
                          buildSectionCard(
                            "Additional Details",
                            [
                              buildTextField("Purpose", purposeController),
                            ],
                          ),
                          const SizedBox(height: 16),
                          // Amount Details Section
                          buildSectionCard(
                            "Amount Details",
                            [
                              buildTextField('Total Amount', totalAmountController, isNumeric: true),
                              SwitchListTile(
                                title: Text('Pay in Advance', style: TextStyle(color: Colors.black)),
                                value: _isAdvancePaid,
                                onChanged: (bool value) {
                                  setState(() {
                                    _isAdvancePaid = value;
                                  });
                                },
                              ),
                              if (_isAdvancePaid)
                                buildTextField('Advance Paid Amount', amountController, isNumeric: true),
                            ],
                          ),

                          const SizedBox(height: 16),
                          // Signature Section
                          Card(
                            color: Colors.white,
                            elevation: 8,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                children: [
                                  Text(
                                    "Signature",
                                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black),
                                  ),
                                  const SizedBox(height: 10),
                                  // Wrap the Signature widget with a Container to add a border
                                  Container(
                                    decoration: BoxDecoration(
                                      border: Border.all(color: Colors.black, width: 1), // Add border
                                      //	borderRadius: BorderRadius.circular(8), // Optional: rounded corners for the border
                                    ),
                                    child: Signature(
                                      controller: _signatureController,
                                      height: 200,
                                      backgroundColor: Colors.white,
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(8.0),
                                    child: IconButton(
                                      icon: Icon(
                                        Icons.clear,
                                        color: Colors.red,
                                      ),
                                      tooltip: 'Clear Signature',
                                      onPressed: () {
                                        setState(() {
                                          _signatureController.clear();
                                        });
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 20),
                          ElevatedButton(
                            onPressed: _submitForm,
                            child: Text("Submit Booking"),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: Colors.black, // Change text color here
                              padding: EdgeInsets.symmetric(horizontal: 50, vertical: 15),
                              textStyle: TextStyle(fontSize: 18),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
	);
  }
}

// Multi Select widget
// This widget is reusable
class MultiSelect extends StatefulWidget {
  final List<String> items;
  const MultiSelect({Key? key, required this.items}) : super(key: key);

  @override
  State<StatefulWidget> createState() => _MultiSelectState();
}

class _MultiSelectState extends State<MultiSelect> {
  // this variable holds the selected items
  final List<String> _selectedItems = [];

  // This function is triggered when a checkbox is checked or unchecked
  void _itemChange(String itemValue, bool isSelected) {
    setState(() {
      if (isSelected) {
        _selectedItems.add(itemValue);
      } else {
        _selectedItems.remove(itemValue);
      }
    });
  }

  // this function is called when the Cancel button is pressed
  void _cancel() {
    Navigator.pop(context);
  }

  // this function is called when the Submit button is tapped
  void _submit() {
    Navigator.pop(context, _selectedItems);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
	  backgroundColor: Colors.white,
      title: const Text('Select Rooms'),
      content: SingleChildScrollView(
        child: ListBody(
          children: widget.items
              .map((item) => CheckboxListTile(
                    value: _selectedItems.contains(item),
                    title: Text(item),
                    controlAffinity: ListTileControlAffinity.leading,
                    onChanged: (isChecked) => _itemChange(item, isChecked!),
                  ))
              .toList(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _cancel,
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: const Text('Submit'),
        ),
      ],
    );
  }
}
