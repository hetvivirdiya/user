import 'dart:io';
import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/cart_item_model.dart';
import '../models/user_model.dart';

class PdfService {
  /// Generate Invoice PDF Document as bytes
  static Future<Uint8List> generateBillPdf({
    required UserModel user,
    required List<CartItem> items,
    required String invoiceNo,
    required DateTime date,
  }) async {
    final pdf = pw.Document();

    final fontBold = await PdfGoogleFonts.poppinsBold();
    final fontRegular = await PdfGoogleFonts.poppinsRegular();

    double totalOriginal = 0;
    double totalFinal = 0;

    for (var item in items) {
      totalOriginal += item.totalDisplayPrice;
      totalFinal += item.totalFinalPrice;
    }

    final double totalSavings = totalOriginal > totalFinal ? (totalOriginal - totalFinal) : 0;

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header Banner
              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#1E3A8A'),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'INVENTORY BILL / INVOICE',
                          style: pw.TextStyle(
                            font: fontBold,
                            fontSize: 20,
                            color: PdfColors.white,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Shivaay Inventory Management System',
                          style: pw.TextStyle(
                            font: fontRegular,
                            fontSize: 10,
                            color: PdfColors.grey200,
                          ),
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text(
                          'Invoice #: $invoiceNo',
                          style: pw.TextStyle(
                            font: fontBold,
                            fontSize: 11,
                            color: PdfColors.white,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Date: ${date.day}/${date.month}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}',
                          style: pw.TextStyle(
                            font: fontRegular,
                            fontSize: 10,
                            color: PdfColors.grey200,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 20),

              // Customer Details Card
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#F8FAFC'),
                  borderRadius: pw.BorderRadius.circular(6),
                  border: pw.Border.all(color: PdfColor.fromHex('#E2E8F0')),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('CUSTOMER DETAILS',
                            style: pw.TextStyle(font: fontBold, fontSize: 10, color: PdfColor.fromHex('#64748B'))),
                        pw.SizedBox(height: 4),
                        pw.Text('Name: ${user.name.isNotEmpty ? user.name : "Valued Customer"}',
                            style: pw.TextStyle(font: fontBold, fontSize: 11, color: PdfColors.black)),
                        pw.Text('Email: ${user.email.isNotEmpty ? user.email : "N/A"}',
                            style: pw.TextStyle(font: fontRegular, fontSize: 10, color: PdfColors.grey800)),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text('CONTACT INFO',
                            style: pw.TextStyle(font: fontBold, fontSize: 10, color: PdfColor.fromHex('#64748B'))),
                        pw.SizedBox(height: 4),
                        pw.Text('Mobile: ${user.mobileno.isNotEmpty ? user.mobileno : "N/A"}',
                            style: pw.TextStyle(font: fontBold, fontSize: 11, color: PdfColors.black)),
                        pw.Text('Status: Paid / Complete',
                            style: pw.TextStyle(font: fontRegular, fontSize: 10, color: PdfColor.fromHex('#10B981'))),
                      ],
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 20),

              // Table Title
              pw.Text('PURCHASED ITEMS', style: pw.TextStyle(font: fontBold, fontSize: 12, color: PdfColors.black)),
              pw.SizedBox(height: 8),

              // Products Table
              pw.Table(
                border: pw.TableBorder.all(color: PdfColor.fromHex('#CBD5E1'), width: 0.8),
                columnWidths: {
                  0: const pw.FixedColumnWidth(25),
                  1: const pw.FlexColumnWidth(3),
                  2: const pw.FlexColumnWidth(1.5),
                  3: const pw.FlexColumnWidth(1.5),
                  4: const pw.FixedColumnWidth(40),
                  5: const pw.FlexColumnWidth(1.8),
                },
                children: [
                  // Header Row
                  pw.TableRow(
                    decoration: pw.BoxDecoration(color: PdfColor.fromHex('#F1F5F9')),
                    children: [
                      _tableHeader('#', fontBold),
                      _tableHeader('Product Name', fontBold),
                      _tableHeader('Disp Price', fontBold, align: pw.TextAlign.right),
                      _tableHeader('Final Price', fontBold, align: pw.TextAlign.right),
                      _tableHeader('Qty', fontBold, align: pw.TextAlign.center),
                      _tableHeader('Total', fontBold, align: pw.TextAlign.right),
                    ],
                  ),
                  // Item Rows
                  for (int i = 0; i < items.length; i++)
                    pw.TableRow(
                      decoration: pw.BoxDecoration(
                        color: i % 2 == 0 ? PdfColors.white : PdfColor.fromHex('#F8FAFC'),
                      ),
                      children: [
                        _tableCell('${i + 1}', fontRegular, align: pw.TextAlign.center),
                        _tableCell(items[i].product.pname, fontRegular),
                        _tableCell('Rs. ${items[i].unitDisplayPrice.toStringAsFixed(2)}', fontRegular, align: pw.TextAlign.right),
                        _tableCell('Rs. ${items[i].unitFinalPrice.toStringAsFixed(2)}', fontBold, align: pw.TextAlign.right),
                        _tableCell('${items[i].quantity}', fontRegular, align: pw.TextAlign.center),
                        _tableCell('Rs. ${items[i].totalFinalPrice.toStringAsFixed(2)}', fontBold, align: pw.TextAlign.right),
                      ],
                    ),
                ],
              ),

              pw.SizedBox(height: 20),

              // Summary Box
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Container(
                    width: 240,
                    padding: const pw.EdgeInsets.all(12),
                    decoration: pw.BoxDecoration(
                      color: PdfColor.fromHex('#F8FAFC'),
                      borderRadius: pw.BorderRadius.circular(6),
                      border: pw.Border.all(color: PdfColor.fromHex('#CBD5E1')),
                    ),
                    child: pw.Column(
                      children: [
                        _summaryRow('Total Items:', '${items.fold(0, (sum, item) => sum + item.quantity)}', fontRegular, fontRegular),
                        pw.SizedBox(height: 4),
                        _summaryRow('Original Total:', 'Rs. ${totalOriginal.toStringAsFixed(2)}', fontRegular, fontRegular),
                        if (totalSavings > 0) ...[
                          pw.SizedBox(height: 4),
                          _summaryRow('Total Savings:', '- Rs. ${totalSavings.toStringAsFixed(2)}', fontRegular, fontBold, textColor: PdfColor.fromHex('#10B981')),
                        ],
                        pw.Divider(color: PdfColor.fromHex('#CBD5E1')),
                        _summaryRow('GRAND TOTAL:', 'Rs. ${totalFinal.toStringAsFixed(2)}', fontBold, fontBold, fontSize: 13, textColor: PdfColor.fromHex('#1E3A8A')),
                      ],
                    ),
                  ),
                ],
              ),

              pw.Spacer(),

              // Footer
              pw.Divider(color: PdfColor.fromHex('#E2E8F0')),
              pw.SizedBox(height: 4),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Thank you for your business!', style: pw.TextStyle(font: fontRegular, fontSize: 9, color: PdfColors.grey700)),
                  pw.Text('Shivaay Inventory App', style: pw.TextStyle(font: fontBold, fontSize: 9, color: PdfColors.grey700)),
                ],
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  static pw.Widget _tableHeader(String text, pw.Font font, {pw.TextAlign align = pw.TextAlign.left}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(font: font, fontSize: 9, color: PdfColor.fromHex('#1E293B')),
      ),
    );
  }

  static pw.Widget _tableCell(String text, pw.Font font, {pw.TextAlign align = pw.TextAlign.left}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(font: font, fontSize: 9, color: PdfColors.black),
      ),
    );
  }

  static pw.Widget _summaryRow(String label, String value, pw.Font labelFont, pw.Font valueFont, {double fontSize = 10, PdfColor? textColor}) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: pw.TextStyle(font: labelFont, fontSize: fontSize, color: textColor ?? PdfColors.black)),
        pw.Text(value, style: pw.TextStyle(font: valueFont, fontSize: fontSize, color: textColor ?? PdfColors.black)),
      ],
    );
  }

  /// Print or preview PDF directly inside the app
  static Future<void> printOrPreviewPdf({
    required UserModel user,
    required List<CartItem> items,
    required String invoiceNo,
  }) async {
    final pdfBytes = await generateBillPdf(
      user: user,
      items: items,
      invoiceNo: invoiceNo,
      date: DateTime.now(),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdfBytes,
      name: 'Invoice_$invoiceNo.pdf',
    );
  }

  /// Share PDF to WhatsApp or any external app
  static Future<void> shareBillPdf({
    required UserModel user,
    required List<CartItem> items,
    required String invoiceNo,
  }) async {
    final pdfBytes = await generateBillPdf(
      user: user,
      items: items,
      invoiceNo: invoiceNo,
      date: DateTime.now(),
    );

    final output = await getTemporaryDirectory();
    final filePath = "${output.path}/Invoice_$invoiceNo.pdf";
    final file = File(filePath);
    await file.writeAsBytes(pdfBytes);

    final xFile = XFile(filePath);
    await Share.shareXFiles(
      [xFile],
      text: 'Here is your Inventory Invoice #$invoiceNo from Shivaay Inventory App.',
      subject: 'Invoice #$invoiceNo',
    );
  }
}
