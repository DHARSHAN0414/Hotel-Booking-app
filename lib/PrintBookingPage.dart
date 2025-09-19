
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'dart:typed_data';
import 'dart:io';
import 'database_helper.dart';
import 'package:flutter/services.dart';

class PrintHelper {
  late final pw.Font customFont;
  late final pw.Font customFontBold;

  Future<void> printBookingReport(BuildContext context, Booking booking) async {
    final pdf = pw.Document();

    // Load fonts
    customFont = pw.Font.ttf(await rootBundle.load('assets/fonts/Poppins-Regular.ttf'));
    customFontBold = pw.Font.ttf(await rootBundle.load('assets/fonts/Poppins-Bold.ttf'));

    final logoImage = await _loadAssetImage('assets/images/print.png');
    bool showAmount = booking.isAdvancePaid == true && booking.amount != null && booking.amount! > 0;

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.all(24),
        build: (pw.Context context) {
          return pw.Container(
            decoration: pw.BoxDecoration(
              borderRadius: pw.BorderRadius.circular(12),
              color: PdfColors.white,
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // Header
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    if (logoImage != null)
                      pw.Image(logoImage, width: 60, height: 60),
                    pw.Text(
                      'Krish Residency',
                      style: pw.TextStyle(
                        font: customFontBold,
                        fontSize: 28,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColor.fromInt(0x0d2b37),
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 10),
                pw.Divider(thickness: 2),

                // Title
                pw.Center(
                  child: pw.Text(
                    'Booking Report',
                    style: pw.TextStyle(
                      font: customFontBold,
                      fontSize: 22,
                      color: PdfColors.black,
                    ),
                  ),
                ),
                pw.SizedBox(height: 20),

                // Booking Details Box
                pw.Container(
                  padding: pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.white,
                    border: pw.Border.all(color: PdfColors.grey600),
                    borderRadius: pw.BorderRadius.circular(8),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      _buildInfoRow('Name:', booking.name),
                      _buildInfoRow('Aadhar:', booking.aadhar),
                      _buildInfoRow('Phone:', booking.phone ?? '-'),
                      _buildInfoRow('Room Type:', booking.roomType),
                      _buildInfoRow('Room Number:', booking.roomCount.toString()),
                      _buildInfoRow('Check-In Date:', booking.checkInDate + ' ' + booking.checkInTime),
                      _buildInfoRow('Check-Out Date:', booking.checkOutDate + ' ' + booking.checkOutTime),
                      if (showAmount) _buildInfoRow('Advance Amount:', 'Rs. ' + booking.amount!.toStringAsFixed(2)),
                      _buildInfoRow('Total Amount:', booking.totalAmount != null ? 'Rs. ' + booking.totalAmount!.toStringAsFixed(2) : '-'),
                      _buildInfoRow('Purpose:', booking.purpose),
                      _buildInfoRow('Booked Date:', booking.bookedDate),
                    ],
                  ),
                ),

                pw.Spacer(),

                // Footer
                pw.Divider(),
                pw.Center(
                  child: pw.Text(
                    'Thank you for choosing Krish Residency!',
                    style: pw.TextStyle(
                      font: customFont,
                      fontSize: 16,
                      fontStyle: pw.FontStyle.italic,
                      color: PdfColors.blueGrey,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    Uint8List bytes = await pdf.save();
    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => bytes);
  }

  pw.Widget _buildInfoRow(String title, String value) {
    return pw.Padding(
      padding: pw.EdgeInsets.symmetric(vertical: 6),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            flex: 3,
            child: pw.Text(
              title,
              style: pw.TextStyle(
                font: customFontBold,
                fontSize: 18,
                color: PdfColors.black,
              ),
            ),
          ),
		  pw.SizedBox(width: 30),
          pw.Expanded(
            flex: 7,
            child: pw.Text(
              value,
              style: pw.TextStyle(
                font: customFont,
                fontSize: 18,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<pw.MemoryImage?> _loadAssetImage(String assetPath) async {
    try {
      final byteData = await rootBundle.load(assetPath);
      final imageBytes = byteData.buffer.asUint8List();
      return pw.MemoryImage(imageBytes);
    } catch (e) {
      print('Error loading logo from assets: $e');
      return null;
    }
  }
}
