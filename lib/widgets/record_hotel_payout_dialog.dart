import 'package:flutter/material.dart';
import '../models/hotel_orders_accounting_response.dart';
import '../services/api_service.dart';
import '../services/bill_exporter.dart';
import '../services/pdf_bill_generator.dart';
import '../theme/app_theme.dart';

class RecordHotelPayoutDialog extends StatefulWidget {
  final AdminHotelAccountingResponse accounting;
  final String? fromDate;
  final String? toDate;

  const RecordHotelPayoutDialog({
    super.key,
    required this.accounting,
    this.fromDate,
    this.toDate,
  });

  @override
  State<RecordHotelPayoutDialog> createState() => _RecordHotelPayoutDialogState();
}

class _RecordHotelPayoutDialogState extends State<RecordHotelPayoutDialog> {
  final _formKey = GlobalKey<FormState>();
  final _apiService = ApiService();

  late final TextEditingController _amountController;
  final _billNumberController = TextEditingController();
  final _refController = TextEditingController();
  final _notesController = TextEditingController();

  String _paymentMode = 'BANK_TRANSFER';
  bool _downloadPdfOnSave = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final pending = widget.accounting.lifetimePendingAmountToGive;
    final defaultAmt = pending > 0
        ? pending
        : widget.accounting.summary.totalPayableToHotel;
    _amountController = TextEditingController(
      text: defaultAmt > 0 ? defaultAmt.toStringAsFixed(2) : '',
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _billNumberController.dispose();
    _refController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String? _toIsoStart(String? yyyyMmDd) {
    if (yyyyMmDd == null || yyyyMmDd.isEmpty) return null;
    if (yyyyMmDd.contains('T')) return yyyyMmDd;
    return '${yyyyMmDd}T00:00:00+05:30';
  }

  String? _toIsoEnd(String? yyyyMmDd) {
    if (yyyyMmDd == null || yyyyMmDd.isEmpty) return null;
    if (yyyyMmDd.contains('T')) return yyyyMmDd;
    return '${yyyyMmDd}T23:59:59+05:30';
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      final amount = double.parse(_amountController.text.trim());
      final summary = widget.accounting.summary;
      final scopeOrdersCount =
          (summary.totalOrders - summary.cancelledOrders).clamp(0, 9999999);

      final result = await _apiService.recordHotelPayout(
        restaurantId: widget.accounting.restaurantId,
        amount: amount,
        billNumber: _billNumberController.text.trim().isNotEmpty
            ? _billNumberController.text.trim()
            : null,
        paymentMode: _paymentMode,
        referenceNumber: _refController.text.trim().isNotEmpty
            ? _refController.text.trim()
            : null,
        notes: _notesController.text.trim().isNotEmpty
            ? _notesController.text.trim()
            : null,
        periodFrom: _toIsoStart(widget.fromDate),
        periodTo: _toIsoEnd(widget.toDate),
        ordersCount: scopeOrdersCount,
        grossFoodSales: summary.totalFoodSubtotal,
        commissionDeducted: summary.totalHotelCommissionEarned,
        netPayableAtBilling: summary.totalPayableToHotel,
      );

      String? exportStatus;
      if (_downloadPdfOnSave) {
        final updatedAccounting = AdminHotelAccountingResponse(
          restaurantId: widget.accounting.restaurantId,
          restaurantName: widget.accounting.restaurantName,
          cityName: widget.accounting.cityName,
          address: widget.accounting.address,
          currentHotelCommissionPercent:
              widget.accounting.currentHotelCommissionPercent,
          effectiveCompetitorCommissionPercent:
              widget.accounting.effectiveCompetitorCommissionPercent,
          summary: widget.accounting.summary,
          orders: widget.accounting.orders,
          totalElements: widget.accounting.totalElements,
          totalPages: widget.accounting.totalPages,
          currentPage: widget.accounting.currentPage,
          pageSize: widget.accounting.pageSize,
          lifetimeEarnedPayable: result.lifetimeEarnedPayable,
          lifetimePaidToHotel: result.lifetimePaidToHotel,
          lifetimePendingAmountToGive: result.pendingAmountToGive,
          payouts: [result.payout, ...widget.accounting.payouts],
        );

        final allOrdersForBill = await _apiService.fetchAllHotelOrdersAccounting(
          restaurantId: widget.accounting.restaurantId,
          fromDate: result.payout.periodFrom ?? _toIsoStart(widget.fromDate),
          toDate: result.payout.periodTo ?? _toIsoEnd(widget.toDate),
        );
        final settledOrders = allOrdersForBill
            .where((o) => o.status.toUpperCase() != 'CANCELLED')
            .toList();

        final pdfBytes = await PdfBillGenerator.buildHotelPayoutBillPdf(
          accounting: updatedAccounting,
          payout: result.payout,
          orders: settledOrders,
        );
        final safeBill =
            result.payout.billNumber.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
        exportStatus = await exportPdfBytes(
          bytes: pdfBytes,
          fileName: '${safeBill}_payout_bill.pdf',
        );
      }

      if (mounted) {
        Navigator.of(context).pop(<String, dynamic>{
          'actionResponse': result,
          'exportStatus': exportStatus,
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: AppTheme.errorText,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.accounting;
    return Dialog(
      backgroundColor: AppTheme.surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppTheme.borderLight),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.receipt_long,
                          color: AppTheme.primaryAccent, size: 22),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Generate & Save Payout Bill',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close,
                            size: 18, color: AppTheme.textSecondary),
                        onPressed:
                            _isSubmitting ? null : () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const Divider(color: AppTheme.borderLight, height: 18),

                  // Restaurant & Balance Summary Box
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.borderLight),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          a.restaurantName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        if (a.cityName.isNotEmpty)
                          Text(
                            a.cityName,
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Earned: \u20B9${a.lifetimeEarnedPayable.toStringAsFixed(0)}',
                              style: const TextStyle(
                                  fontSize: 11, color: AppTheme.textSecondary),
                            ),
                            Text(
                              'Paid: \u20B9${a.lifetimePaidToHotel.toStringAsFixed(0)}',
                              style: const TextStyle(
                                  fontSize: 11, color: AppTheme.successText),
                            ),
                            Text(
                              'Pending: \u20B9${a.lifetimePendingAmountToGive.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.warningText,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  TextFormField(
                    controller: _amountController,
                    style: const TextStyle(color: AppTheme.textPrimary),
                    decoration: InputDecoration(
                      labelText: 'Settlement Bill Amount (\u20B9)*',
                      prefixIcon: const Icon(Icons.currency_rupee,
                          size: 18, color: AppTheme.primaryAccent),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    validator: (v) {
                      final val = double.tryParse(v ?? '');
                      if (val == null || val <= 0) {
                        return 'Enter valid payout amount (> 0)';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),

                  DropdownButtonFormField<String>(
                    initialValue: _paymentMode,
                    dropdownColor: AppTheme.surfaceElevated,
                    style: const TextStyle(color: AppTheme.textPrimary),
                    decoration: InputDecoration(
                      labelText: 'Payment Mode*',
                      prefixIcon: const Icon(Icons.account_balance,
                          size: 18, color: AppTheme.textSecondary),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'BANK_TRANSFER',
                        child: Text('Bank Transfer (NEFT / IMPS / RTGS)',
                            style: TextStyle(fontSize: 13)),
                      ),
                      DropdownMenuItem(
                        value: 'UPI',
                        child: Text('UPI / GPay / PhonePe',
                            style: TextStyle(fontSize: 13)),
                      ),
                      DropdownMenuItem(
                        value: 'CASH',
                        child: Text('Cash Settlement',
                            style: TextStyle(fontSize: 13)),
                      ),
                    ],
                    onChanged: (v) =>
                        setState(() => _paymentMode = v ?? 'BANK_TRANSFER'),
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _refController,
                    style: const TextStyle(color: AppTheme.textPrimary),
                    decoration: InputDecoration(
                      labelText: 'UTR / Bank Reference (Optional)',
                      hintText: 'e.g. NEFT20261211001',
                      prefixIcon: const Icon(Icons.tag,
                          size: 18, color: AppTheme.textSecondary),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _billNumberController,
                    style: const TextStyle(color: AppTheme.textPrimary),
                    decoration: InputDecoration(
                      labelText: 'Custom Bill No (Optional - Auto-generated)',
                      hintText: 'Leave blank for INV-HTL-...',
                      prefixIcon: const Icon(Icons.confirmation_number_outlined,
                          size: 18, color: AppTheme.textSecondary),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _notesController,
                    style: const TextStyle(color: AppTheme.textPrimary),
                    decoration: InputDecoration(
                      labelText: 'Notes / Cycle Remarks (Optional)',
                      hintText: 'e.g. Weekly hotel payout cycle',
                      prefixIcon: const Icon(Icons.note_alt_outlined,
                          size: 18, color: AppTheme.textSecondary),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                  const SizedBox(height: 8),

                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _downloadPdfOnSave,
                    activeThumbColor: AppTheme.successText,
                    title: const Text(
                      'Export & Download PDF Bill Now',
                      style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                      'Saves bill permanently to DB and downloads PDF receipt',
                      style:
                          TextStyle(color: AppTheme.textSecondary, fontSize: 10),
                    ),
                    onChanged: _isSubmitting
                        ? null
                        : (v) => setState(() => _downloadPdfOnSave = v),
                  ),
                  const SizedBox(height: 14),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.textSecondary,
                          side: const BorderSide(color: AppTheme.borderLight),
                        ),
                        onPressed:
                            _isSubmitting ? null : () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.successText,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _isSubmitting ? null : _submit,
                        icon: _isSubmitting
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.save_alt, size: 16),
                        label: const Text(
                          'Save & Generate Bill',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}