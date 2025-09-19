import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/services.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  // Open database
  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDB('hotel_bookings.db');
    return _database!;
  }

  // Initialize the database
  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    // Create the table if not exists
    return await openDatabase(path, version: 2, onCreate: _createDB, onUpgrade: _upgradeDB);
  }

  // Create the table
  Future _createDB(Database db, int version) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const textType = 'TEXT NOT NULL';
    const integerType = 'INTEGER';
    const boolType = 'INTEGER';
    const realType = 'REAL';

    await db.execute('''
    CREATE TABLE bookings (
      id $idType,
      name $textType,
      aadhar $textType,
      phone TEXT,
      checkInDate $textType,
      checkOutDate $textType,
      checkInTime $textType,
	  checkOutTime $textType,
      purpose $textType,
      roomCount $textType,
      roomType $textType,
      personImagePath $textType,
      aadharImagePath $textType,
      signatureImagePath $textType,
      isAdvancePaid $boolType,
      amount $realType,
	  totalAmount $realType,
      bookedDate $textType
    )
    ''');
  }

  // Upgrade the database (handle migrations)
  Future _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Add nullable phone column for backward compatibility
      await db.execute('ALTER TABLE bookings ADD COLUMN phone TEXT');
    }
  }

  // Insert a new booking
  Future<int> insertBooking(Booking booking) async {
    final db = await instance.database;

    // Insert the booking into the database
    return await db.insert('bookings', booking.toMap());
  }

  // Fetch all bookings
  Future<List<Booking>> fetchAllBookings() async {
    final db = await instance.database;

    final result = await db.query('bookings');
    return result.map((json) => Booking.fromMap(json)).toList();
  }
  
  // Fetch books by Booked date
	Future<List<Booking>> fetchBookingsForToday() async {
	  final db = await instance.database;

	  // Get the current date formatted as yyyy-MM-dd
	  final today = DateTime.now();
	  final formattedDate = "${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}";

	  // Query the database for bookings that match today's bookedDate
	  final result = await db.query(
		'bookings',
		where: 'bookedDate = ?', // Filter by bookedDate
		whereArgs: [formattedDate],
	  );

	  return result.map((json) => Booking.fromMap(json)).toList();
	}

// Sort bookings by advance payment (true or false)
Future<List<Booking>> fetchBookingsSortedByAdvancePaid() async {
  final db = await instance.database;

  // Query the database and order by isAdvancePaid column
  final result = await db.query(
    'bookings',
    where: 'amount IS NOT NULL', // Sorting by AdvancePaid
  );

  return result.map((json) => Booking.fromMap(json)).toList();
}

// Fetch bookings by Aadhaar number
Future<List<Booking>> fetchBookingsByAadhaar(String aadhar) async {
  final db = await instance.database;

  // Query the database where the Aadhaar number matches
  final result = await db.query(
    'bookings',
    where: 'aadhar = ?',
    whereArgs: [aadhar],
  );

  return result.map((json) => Booking.fromMap(json)).toList();
}


	// Add this function to DatabaseHelper
	Future<List<Booking>> fetchBookingsByDate(String date) async {
	  final db = await instance.database;

	  // Query the database for bookings that match the specified date
	  final result = await db.query(
		'bookings',
		where: 'bookedDate = ?', // Filter by bookedDate
		whereArgs: [date],
	  );

	  return result.map((json) => Booking.fromMap(json)).toList();
	}

  // Fetch a single booking by ID
  Future<Booking?> fetchBookingById(int id) async {
    final db = await instance.database;

    final result = await db.query(
      'bookings',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (result.isNotEmpty) {
      return Booking.fromMap(result.first);
    } else {
      return null;
    }
  }

  // Update a booking by ID
  Future<int> updateBookingFieldsOnly(Booking booking) async {
  final db = await instance.database;

  return await db.update(
    'bookings',
    {
      'name': booking.name,
      'phone': booking.phone,
      'checkInDate': booking.checkInDate,
      'checkOutDate': booking.checkOutDate,
      'checkInTime': booking.checkInTime,
      'checkOutTime': booking.checkOutTime,
      'purpose': booking.purpose,
      'roomCount': booking.roomCount,
      'roomType': booking.roomType,
      'totalAmount': booking.totalAmount,
    },
    where: 'id = ?',
    whereArgs: [booking.id],
  );
}


  // Delete a booking by ID
  Future<int> deleteBooking(int id) async {
    final db = await instance.database;

    return await db.delete(
      'bookings',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}

class Booking {
  final int? id;
  final String name;
  final String aadhar;
  final String? phone;
  final String checkInDate;
  final String checkOutDate;
  final String checkInTime;
  final String checkOutTime;
  final String purpose;
  final String roomCount;
  final String roomType;
  final String personImagePath;
  final String aadharImagePath;
  final String signatureImagePath;
  final bool isAdvancePaid;
  final double? amount;
  final double? totalAmount;
  final String bookedDate;

  Booking({
    this.id,
    required this.name,
    required this.aadhar,
    this.phone,
    required this.checkInDate,
    required this.checkOutDate,
    required this.checkInTime,
	required this.checkOutTime,
    required this.purpose,
    required this.roomCount,
    required this.roomType,
    required this.personImagePath,
    required this.aadharImagePath,
    required this.signatureImagePath,
    required this.isAdvancePaid,
    this.amount,
	this.totalAmount,
    required this.bookedDate,
  });

  // Convert a Booking into a Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'aadhar': aadhar,
      'phone': phone,
      'checkInDate': checkInDate,
      'checkOutDate': checkOutDate,
      'checkInTime': checkInTime,
	  'checkOutTime': checkOutTime,
      'purpose': purpose,
      'roomCount': roomCount,
      'roomType': roomType,
      'personImagePath': personImagePath,
      'aadharImagePath': aadharImagePath,
      'signatureImagePath': signatureImagePath,
      'isAdvancePaid': isAdvancePaid ? 1 : 0,
      'amount': amount,
	  'totalAmount': totalAmount,
      'bookedDate': bookedDate,
    };
  }

  // Convert a Map into a Booking
  static Booking fromMap(Map<String, dynamic> map) {
    return Booking(
      id: map['id'],
      name: map['name'],
      aadhar: map['aadhar'],
      phone: map['phone'],
      checkInDate: map['checkInDate'],
      checkOutDate: map['checkOutDate'],
      checkInTime: map['checkInTime'],
	  checkOutTime: map['checkOutTime'],
      purpose: map['purpose'],
      roomCount: map['roomCount'],
      roomType: map['roomType'],
      personImagePath: map['personImagePath'],
      aadharImagePath: map['aadharImagePath'],
      signatureImagePath: map['signatureImagePath'],
      isAdvancePaid: map['isAdvancePaid'] == 1,
      amount: map['amount'] != null ? (map['amount'] as num).toDouble() : null,
	  totalAmount: map['totalAmount'] != null ? (map['totalAmount'] as num).toDouble() : null,
      bookedDate: map['bookedDate'],
    );
  }
}
