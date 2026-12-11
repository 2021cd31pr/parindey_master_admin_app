import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/accounting_summary.dart';
import '../models/hotel_orders_accounting_response.dart';
import '../models/hotel_payout.dart';

class PdfBillGenerator {
  static String _fmtDate(DateTime dt) {
    final local = dt.toLocal();
    final y = local.year.toString();
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$d-$m-$y $hh:$mm';
  }

  static String _fmtIsoShort(String? iso) {
    if (iso == null || iso.trim().isEmpty) return 'All Time';
    try {
      return _fmtDate(DateTime.parse(iso));
    } catch (_) {
      return iso;
    }
  }

  static String _rs(double amount) => 'Rs. ${amount.toStringAsFixed(2)}';

  static Future<Uint8List> buildGovtTaxBillPdf({
    required AdminAllHotelsAccountingResponse accounting,
    required String periodLabel,
    String scopeLabel = 'All Cities & Restaurants',
    String? statementId,
  }) async {
    final doc = pw.Document();
    final now = DateTime.now();
    final id = statementId ??
        'GST-PAR-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-${now.millisecondsSinceEpoch.toString().substring(7)}';
    final s = accounting.overallSummary;
    final totalGst = s.totalGstForGovt;
    final cgst = totalGst / 2.0;
    final sgst = totalGst / 2.0;
    final taxableBase = s.totalFoodSubtotal + s.totalPackagingCharge;

    final activeHotels = accounting.hotels.where((h) => h.totalOrders > 0).toList();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          // Top Header Banner
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey900,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'PARINDEY FOOD DELIVERY PLATFORM',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 15,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      'GOVERNMENT GST TAX & PROFIT STATEMENT BILL',
                      style: const pw.TextStyle(color: PdfColors.grey300, fontSize: 10),
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'BILL NO: $id',
                      style: pw.TextStyle(
                        color: PdfColors.amber300,
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Generated: ${_fmtDate(now)}',
                      style: const pw.TextStyle(color: PdfColors.grey300, fontSize: 9),
                    ),
                    pw.Text(
                      'Period: $periodLabel',
                      style: const pw.TextStyle(color: PdfColors.grey300, fontSize: 9),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 14),

          pw.Row(
            children: [
              pw.Expanded(
                child: _pdfHighlightBox('PAYABLE TO GOVT (5% GST)', _rs(totalGst), PdfColors.purple700),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: _pdfHighlightBox('NET PLATFORM PROFIT', _rs(s.totalPlatformProfit), PdfColors.green700),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: _pdfHighlightBox('CUSTOMER GROSS GMV', _rs(s.totalCustomerPaid), PdfColors.blue700),
              ),
            ],
          ),
          pw.SizedBox(height: 12),

          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey100,
              borderRadius: pw.BorderRadius.circular(6),
              border: pw.Border.all(color: PdfColors.grey300),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Scope: $scopeLabel', style: const pw.TextStyle(fontSize: 9.5)),
                pw.Text('Orders: ${s.deliveredOrders} Delivered / ${s.totalOrders} Total (${s.cancelledOrders} Cancelled)',
                    style: const pw.TextStyle(fontSize: 9.5)),
              ],
            ),
          ),
          pw.SizedBox(height: 16),

          pw.Text(
            'TAX & PLATFORM EARNINGS COMPUTATION',
            style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.6),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9.5),
            cellStyle: const pw.TextStyle(fontSize: 9.5),
            cellAlignments: {
              0: pw.Alignment.centerLeft,
              1: pw.Alignment.centerRight,
            },
            headers: ['Particulars', 'Amount (INR)'],
            data: [
              ['Gross Food Subtotal', _rs(s.totalFoodSubtotal)],
              ['Packaging Charges', _rs(s.totalPackagingCharge)],
              ['Taxable Value (Food + Packaging)', _rs(taxableBase)],
              ['Delivery Charges Collected', _rs(s.totalDeliveryFeeCollected)],
              ['Platform Fees Collected', _rs(s.totalPlatformFeeCollected)],
              ['Coupons / Discounts Applied', '- ${_rs(s.totalCouponDiscount)}'],
              ['Customer Gross Paid (GMV)', _rs(s.totalCustomerPaid)],
              ['Hotel Commission Earned', _rs(s.totalHotelCommissionEarned)],
              ['Total Payable to Hotels', _rs(s.totalPayableToHotel)],
              ['Total Payable to Delivery Partners', _rs(s.totalPayableToDeliveryBoy)],
              ['CGST @ 2.5% (Payable to Central Govt)', _rs(cgst)],
              ['SGST @ 2.5% (Payable to State Govt)', _rs(sgst)],
              ['TOTAL GOVT TAX PAYABLE (5% GST)', _rs(totalGst)],
              ['NET PLATFORM PROFIT (After Rider & Hotel Payouts)', _rs(s.totalPlatformProfit)],
            ],
          ),
          pw.SizedBox(height: 18),

          pw.Text(
            'RESTAURANT-WISE TAX & PROFIT CONTRIBUTION (${activeHotels.length} Active Hotels)',
            style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          if (activeHotels.isEmpty)
            pw.Text('No order transactions in selected scope.', style: const pw.TextStyle(fontSize: 9.5, color: PdfColors.grey700))
          else
            pw.TableHelper.fromTextArray(
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8.5),
              cellStyle: const pw.TextStyle(fontSize: 8.5),
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerLeft,
                2: pw.Alignment.centerRight,
                3: pw.Alignment.centerRight,
                4: pw.Alignment.centerRight,
                5: pw.Alignment.centerRight,
                6: pw.Alignment.centerRight,
                7: pw.Alignment.centerRight,
              },
              headers: ['Restaurant', 'City', 'Orders', 'GMV', 'CGST 2.5%', 'SGST 2.5%', 'Total GST', 'Our Profit'],
              data: [
                ...activeHotels.map((h) {
                  final hCgst = h.totalGstForGovt / 2.0;
                  final hSgst = h.totalGstForGovt / 2.0;
                  return [
                    h.restaurantName,
                    h.cityName,
                    '${h.totalOrders - h.cancelledOrders}',
                    h.totalCustomerPaid.toStringAsFixed(2),
                    hCgst.toStringAsFixed(2),
                    hSgst.toStringAsFixed(2),
                    h.totalGstForGovt.toStringAsFixed(2),
                    h.totalPlatformProfit.toStringAsFixed(2),
                  ];
                }),
                [
                  'TOTAL',
                  '',
                  '${s.totalOrders - s.cancelledOrders}',
                  s.totalCustomerPaid.toStringAsFixed(2),
                  cgst.toStringAsFixed(2),
                  sgst.toStringAsFixed(2),
                  totalGst.toStringAsFixed(2),
                  s.totalPlatformProfit.toStringAsFixed(2),
                ],
              ],
            ),
          pw.SizedBox(height: 18),
          pw.Divider(color: PdfColors.grey400),
          pw.Text(
            'Note: GST is computed per order on restaurant food + packaging taxable value as recorded by Parindey Pricing Engine. System-generated statement for tax filing & audit.',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
          ),
        ],
      ),
    );

    return doc.save();
  }

  static double _round2(double value) => (value * 100.0).roundToDouble() / 100.0;

  static List<double> allocateItemPayouts(HotelOrderItem order) {
    final items = order.items;
    if (items.isEmpty) return const [];
    final totalPayout = _round2(order.payableToHotel < 0 ? 0.0 : order.payableToHotel);
    final weights = items
        .map((item) => item.subtotal > 0 ? item.subtotal : (item.unitPrice * item.quantity))
        .toList();
    final totalWeight = weights.fold<double>(0.0, (sum, w) => sum + (w > 0 ? w : 0.0));

    final allocated = <double>[];
    double running = 0.0;
    for (int i = 0; i < items.length; i++) {
      if (i == items.length - 1) {
        final remainder = _round2(totalPayout - running);
        allocated.add(remainder < 0 ? 0.0 : remainder);
      } else {
        final share = totalWeight > 0
            ? ((weights[i] > 0 ? weights[i] : 0.0) / totalWeight)
            : (1.0 / items.length);
        final amt = _round2(totalPayout * share);
        running = _round2(running + amt);
        allocated.add(amt);
      }
    }
    return allocated;
  }

  static List<List<String>> buildHotelPayoutSummaryRows({
    required AdminHotelAccountingResponse accounting,
    required HotelPayoutDto payout,
    required List<HotelOrderItem> settledOrders,
  }) {
    final listedPayableTotal = _round2(
      settledOrders.fold<double>(0.0, (sum, o) => sum + o.payableToHotel),
    );
    final effectiveOrdersCount =
        payout.ordersCount > 0 ? payout.ordersCount : settledOrders.length;
    final effectivePeriodPayable =
        payout.netPayableAtBilling > 0 ? payout.netPayableAtBilling : listedPayableTotal;
    final remainingAfterAll = accounting.lifetimePendingAmountToGive;

    return [
      ['Orders Count in Settlement Scope', '$effectiveOrdersCount Orders'],
      ['Total Hotel Payable for Orders in Scope', _rs(effectivePeriodPayable)],
      ['AMOUNT PAID IN THIS BILL (${payout.paymentMode})', _rs(payout.amount)],
      ['Cumulative Payable Earned by Hotel', _rs(accounting.lifetimeEarnedPayable)],
      ['Cumulative Amount Paid to Hotel', _rs(accounting.lifetimePaidToHotel)],
      ['NET PENDING PAYABLE BALANCE', _rs(remainingAfterAll)],
    ];
  }

  static List<List<String>> buildHotelPayoutOrderRows(List<HotelOrderItem> orders) {
    final settledOrders = orders
        .where((o) => o.status.toUpperCase() != 'CANCELLED')
        .toList();
    final listedPayableTotal = _round2(
      settledOrders.fold<double>(0.0, (sum, o) => sum + o.payableToHotel),
    );

    return <List<String>>[
      ...settledOrders.map((o) {
        final shortId =
            o.orderId.length > 8 ? o.orderId.substring(0, 8).toUpperCase() : o.orderId;
        final dateStr = _fmtIsoShort(o.createdAt);
        final statusLabel = o.status.toUpperCase();
        String itemsBreakdown;
        if (o.items.isNotEmpty) {
          final itemAmounts = allocateItemPayouts(o);
          final lines = <String>[];
          for (int i = 0; i < o.items.length; i++) {
            final item = o.items[i];
            lines.add('${item.quantity}x ${item.dishName} - ${_rs(itemAmounts[i])}');
          }
          itemsBreakdown = lines.join('\n');
        } else {
          final fallbackName = o.itemsSummary.isNotEmpty ? o.itemsSummary : 'Order Items';
          itemsBreakdown = '$fallbackName - ${_rs(o.payableToHotel)}';
        }
        return [
          '#$shortId\n$dateStr\n[$statusLabel]',
          itemsBreakdown,
          _rs(o.payableToHotel),
        ];
      }),
      if (settledOrders.isNotEmpty)
        [
          'TOTAL (${settledOrders.length} Orders)',
          'Total Payable Amount for Listed Orders',
          _rs(listedPayableTotal),
        ],
    ];
  }

  static Future<Uint8List> buildHotelPayoutBillPdf({
    required AdminHotelAccountingResponse accounting,
    required HotelPayoutDto payout,
    List<HotelOrderItem> orders = const [],
    bool compress = true,
  }) async {
    final doc = pw.Document(compress: compress);
    final now = DateTime.now();

    final periodFromStr = _fmtIsoShort(payout.periodFrom);
    final periodToStr = payout.periodTo != null && payout.periodTo!.isNotEmpty
        ? _fmtIsoShort(payout.periodTo)
        : 'Present';
    final periodDisplay = (payout.periodFrom == null || payout.periodFrom!.isEmpty)
        ? 'All Settled Orders'
        : '$periodFromStr to $periodToStr';

    final remainingAfterAll = accounting.lifetimePendingAmountToGive;
    final settledOrders = orders
        .where((o) => o.status.toUpperCase() != 'CANCELLED')
        .toList();
    final summaryRows = buildHotelPayoutSummaryRows(
      accounting: accounting,
      payout: payout,
      settledOrders: settledOrders,
    );
    final orderRows = buildHotelPayoutOrderRows(settledOrders);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          // Banner
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey900,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'PARINDEY HOTEL SETTLEMENT STATEMENT',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      'RESTAURANT PAYOUT BILL & ITEMIZED ORDER RECEIPT',
                      style: const pw.TextStyle(color: PdfColors.grey300, fontSize: 10),
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      payout.billNumber,
                      style: pw.TextStyle(
                        color: PdfColors.amber300,
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Paid At: ${_fmtIsoShort(payout.paidAt.isNotEmpty ? payout.paidAt : now.toIso8601String())}',
                      style: const pw.TextStyle(color: PdfColors.grey300, fontSize: 9),
                    ),
                    pw.Text(
                      'Mode: ${payout.paymentMode}',
                      style: const pw.TextStyle(color: PdfColors.grey300, fontSize: 9),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 14),

          // Payee + Settlement Details (no commission / extra fee details)
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey100,
              borderRadius: pw.BorderRadius.circular(6),
              border: pw.Border.all(color: PdfColors.grey300),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'PAYEE HOTEL / RESTAURANT',
                        style: pw.TextStyle(
                          fontSize: 8.5,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.grey700,
                        ),
                      ),
                      pw.SizedBox(height: 3),
                      pw.Text(
                        accounting.restaurantName,
                        style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
                      ),
                      pw.Text(
                        '${accounting.cityName}${accounting.address.isNotEmpty ? ' - ${accounting.address}' : ''}',
                        style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey800),
                      ),
                    ],
                  ),
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'SETTLEMENT DETAILS',
                      style: pw.TextStyle(
                        fontSize: 8.5,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey700,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text('Period: $periodDisplay', style: const pw.TextStyle(fontSize: 9)),
                    if (payout.referenceNumber.isNotEmpty)
                      pw.Text(
                        'Ref / UTR: ${payout.referenceNumber}',
                        style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold),
                      ),
                    if (payout.notes.isNotEmpty)
                      pw.Text(
                        'Notes: ${payout.notes}',
                        style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey800),
                      ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 14),

          pw.Row(
            children: [
              pw.Expanded(
                child: _pdfHighlightBox('BILL PAID AMOUNT', _rs(payout.amount), PdfColors.green700),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: _pdfHighlightBox('TOTAL PAID (LIFETIME)', _rs(accounting.lifetimePaidToHotel), PdfColors.blue700),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: _pdfHighlightBox('REMAINING BALANCE', _rs(remainingAfterAll), PdfColors.orange700),
              ),
            ],
          ),
          pw.SizedBox(height: 16),

          pw.Text(
            'SETTLEMENT SUMMARY',
            style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.6),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9.5),
            cellStyle: const pw.TextStyle(fontSize: 9.5),
            cellAlignments: {
              0: pw.Alignment.centerLeft,
              1: pw.Alignment.centerRight,
            },
            headers: ['Description', 'Value / Amount (INR)'],
            data: summaryRows,
          ),

          pw.SizedBox(height: 18),
          pw.Text(
            'ORDER-BY-ORDER DELIVERED ITEMS & HOTEL PAYABLE (${settledOrders.length} Orders)',
            style: pw.TextStyle(fontSize: 10.5, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          if (settledOrders.isEmpty)
            pw.Text(
              'No delivered or active orders found in this settlement period.',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
            )
          else
            pw.TableHelper.fromTextArray(
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8.5),
              cellStyle: const pw.TextStyle(fontSize: 8.5),
              columnWidths: {
                0: const pw.FlexColumnWidth(1.35),
                1: const pw.FlexColumnWidth(3.35),
                2: const pw.FlexColumnWidth(1.15),
              },
              cellAlignments: {
                0: pw.Alignment.topLeft,
                1: pw.Alignment.topLeft,
                2: pw.Alignment.topRight,
              },
              headers: ['Order ID & Date', 'Delivered Items (Item Name & Payable)', 'Order Payable'],
              data: orderRows,
            ),

          pw.SizedBox(height: 20),
          pw.Divider(color: PdfColors.grey400),
          pw.Text(
            'Authorized Parindey Hotel Settlement Statement & Payment Receipt.',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
          ),
        ],
      ),
    );

    return doc.save();
  }

  static pw.Widget _pdfHighlightBox(String title, String value, PdfColor accent) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: accent, width: 1.1),
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold, color: PdfColors.grey700),
          ),
          pw.SizedBox(height: 3),
          pw.Text(
            value,
            style: pw.TextStyle(fontSize: 12.5, fontWeight: pw.FontWeight.bold, color: accent),
          ),
        ],
      ),
    );
  }
}
