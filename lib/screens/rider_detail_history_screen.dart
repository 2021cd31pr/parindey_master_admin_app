import 'package:flutter/material.dart';

import '../models/delivery_partner.dart';
import '../models/hotel_orders_accounting_response.dart';
import '../models/rider_accounting.dart';
import '../models/rider_detail_accounting_response.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_kpi_graphs.dart';
import '../widgets/dark_loading_widgets.dart';
import '../widgets/glass_container.dart';
import '../widgets/record_rider_payout_dialog.dart';
import '../widgets/web_responsive_layout.dart';

class RiderDetailHistoryScreen extends StatefulWidget {
  final String partnerId;
  final String? phone;
  final DeliveryPartner? initialPartner;

  const RiderDetailHistoryScreen({
    super.key,
    required this.partnerId,
    this.phone,
    this.initialPartner,
  });

  @override
  State<RiderDetailHistoryScreen> createState() =>
      _RiderDetailHistoryScreenState();
}

class _RiderDetailHistoryScreenState extends State<RiderDetailHistoryScreen>
    with SingleTickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  late TabController _tabController;

  AdminRiderAccountingResponse? _accountingData;
  DeliveryPartner? _collectionPartner;
  List<Map<String, dynamic>> _walletTransactions = [];
  List<HotelOrderItem> _orders = [];
  List<RiderPayoutDto> _payouts = [];
  bool _isLoading = true;
  bool _isRefreshing = false;
  bool _isMutating = false;
  bool _isLoadingMore = false;
  String? _loadError;
  int _animSeed = 0;

  String _dateRangeFilter = 'ALL';
  String? _fromDate;
  String? _toDate;
  String? _selectedStatus;

  int _currentPage = 0;
  int _totalPages = 1;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _collectionPartner = widget.initialPartner;
    _loadRiderAccounting(page: 0);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadRiderAccounting({
    int page = 0,
    bool isLoadMore = false,
  }) async {
    if (isLoadMore) {
      setState(() => _isLoadingMore = true);
    } else if (_accountingData == null) {
      setState(() {
        _isLoading = true;
        _loadError = null;
        _currentPage = 0;
      });
    } else {
      setState(() {
        _isRefreshing = true;
        _loadError = null;
        _currentPage = 0;
      });
    }

    try {
      final fetched = await _apiService.fetchRiderDetailAccounting(
        partnerId: widget.partnerId,
        phone: widget.phone ?? widget.initialPartner?.phone,
        status: _selectedStatus,
        fromDate: _fromDate,
        toDate: _toDate,
        page: page,
        size: 20,
      );

      final partner = isLoadMore
          ? _collectionPartner
          : await _apiService.fetchCollectionPartner(widget.partnerId);
      final walletTransactions = isLoadMore
          ? _walletTransactions
          : await _apiService.fetchRiderWalletHistory(widget.partnerId);
      if (mounted) {
        setState(() {
          if (partner != null) _collectionPartner = partner;
          _walletTransactions = walletTransactions;
          _accountingData = fetched;
          if (isLoadMore) {
            _orders.addAll(fetched.orders);
          } else {
            _orders = fetched.orders;
            _payouts = fetched.payouts;
            _animSeed++;
          }
          _currentPage = fetched.currentPage;
          _totalPages = fetched.totalPages;
          _isLoading = false;
          _isRefreshing = false;
          _isLoadingMore = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadError = e.toString().replaceFirst('Exception: ', '');
          _isLoading = false;
          _isRefreshing = false;
          _isLoadingMore = false;
        });
      }
    }
  }

  void _setDateFilter(String filterKey) async {
    final now = DateTime.now();
    String? fDate;
    String? tDate;

    if (filterKey == 'TODAY') {
      fDate =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      tDate = fDate;
    } else if (filterKey == 'WEEK') {
      final weekAgo = now.subtract(const Duration(days: 7));
      fDate =
          '${weekAgo.year}-${weekAgo.month.toString().padLeft(2, '0')}-${weekAgo.day.toString().padLeft(2, '0')}';
      tDate =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    } else if (filterKey == 'MONTH') {
      final monthAgo = DateTime(now.year, now.month - 1, now.day);
      fDate =
          '${monthAgo.year}-${monthAgo.month.toString().padLeft(2, '0')}-${monthAgo.day.toString().padLeft(2, '0')}';
      tDate =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    } else if (filterKey == 'CUSTOM') {
      final pickedRange = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2023),
        lastDate: DateTime.now().add(const Duration(days: 1)),
      );
      if (pickedRange != null) {
        fDate =
            '${pickedRange.start.year}-${pickedRange.start.month.toString().padLeft(2, '0')}-${pickedRange.start.day.toString().padLeft(2, '0')}';
        tDate =
            '${pickedRange.end.year}-${pickedRange.end.month.toString().padLeft(2, '0')}-${pickedRange.end.day.toString().padLeft(2, '0')}';
      } else {
        return;
      }
    }

    setState(() {
      _dateRangeFilter = filterKey;
      _fromDate = fDate;
      _toDate = tDate;
    });
    _collectionPartner = widget.initialPartner;
    _loadRiderAccounting(page: 0);
  }

  void _openRecordPayoutDialog() async {
    final initP = widget.initialPartner;
    final summary =
        _accountingData?.summary ??
        RiderAccountingItem(
          deliveryPartnerId: widget.partnerId,
          name: _accountingData?.name ?? initP?.name ?? 'Rider',
          phone: widget.phone ?? initP?.phone ?? '',
          cityId: initP?.cityId ?? '',
          cityName: _accountingData?.cityName ?? initP?.cityName ?? '',
          vehicleNumber:
              _accountingData?.vehicleNumber ?? initP?.vehicleNumber ?? '',
          active: initP?.active ?? true,
          available: initP?.available ?? true,
          rating: _accountingData?.rating ?? initP?.rating ?? 5.0,
        );

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) =>
          RecordRiderPayoutDialog(rider: summary, onPayoutRecorded: () {}),
    );

    if (result == true) {
      await _loadRiderAccounting(page: 0);
    }
  }

  Future<void> _deletePayout(RiderPayoutDto payout) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        title: const Text('Delete Payout Record?'),
        content: Text(
          'Delete payout of \u20B9${payout.amount.toStringAsFixed(2)} (${payout.paymentMode})? Rider balance will increase accordingly.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorText,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isMutating = true);
      try {
        await _apiService.deleteRiderPayout(
          partnerId: widget.partnerId,
          payoutId: payout.id,
        );
        await _loadRiderAccounting(page: 0);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Payout entry deleted & rider balance refreshed.'),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to delete payout: $e'),
              backgroundColor: AppTheme.errorText,
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isMutating = false);
      }
    }
  }

  Future<void> _collectCashAndEnable() async {
    final riderName =
        _accountingData?.name ??
        _collectionPartner?.name ??
        widget.initialPartner?.name ??
        'this rider';
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        title: const Text('Collect Cash & Enable Rider?'),
        content: Text(
          'Confirm you have physically collected the floating cash from $riderName and want to clear their wallet and enable their account?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.successText,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.check_circle_outline, size: 16),
            label: const Text('Confirm & Enable'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isMutating = true);
      try {
        final updated = await _apiService.enableFloatingWallet(
          widget.partnerId,
        );
        if (updated != null && mounted) {
          setState(() => _collectionPartner = updated);
        }
        await _loadRiderAccounting(page: 0);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Floating cash collected & $riderName enabled.'),
              backgroundColor: AppTheme.successText,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to enable rider wallet: $e'),
              backgroundColor: AppTheme.errorText,
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isMutating = false);
      }
    }
  }

  Future<void> _togglePartnerActive(bool newActive) async {
    final p = _collectionPartner ?? widget.initialPartner;
    if (p == null) return;
    setState(() => _isMutating = true);
    try {
      final updated = await _apiService.updateDeliveryPartner(
        partnerId: p.id,
        name: p.name,
        phone: p.phone,
        vehicleNumber: p.vehicleNumber,
        active: newActive,
        available: newActive ? p.available : false,
      );
      if (mounted) {
        setState(() => _collectionPartner = updated);
      }
      await _loadRiderAccounting(page: 0);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              newActive
                  ? 'Rider "${p.name}" enabled & floating wallet cleared.'
                  : 'Rider "${p.name}" disabled.',
            ),
            backgroundColor: newActive ? AppTheme.successText : null,
          ),
        );
      }
    } catch (e) {
      await _loadRiderAccounting(page: 0);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update rider status: $e'),
            backgroundColor: AppTheme.errorText,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isMutating = false);
    }
  }

  String _formatShortTimestamp(String isoStr) {
    try {
      final dt = DateTime.parse(isoStr).toLocal();
      final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
      final ampm = dt.hour >= 12 ? 'PM' : 'AM';
      final minute = dt.minute.toString().padLeft(2, '0');
      return '${dt.day}/${dt.month} $hour:$minute $ampm';
    } catch (_) {
      return isoStr.length > 10 ? isoStr.substring(0, 10) : isoStr;
    }
  }

  @override
  Widget build(BuildContext context) {
    final initP = widget.initialPartner;
    final riderName =
        _accountingData?.name ?? initP?.name ?? 'Rider KPIs & Hisab';
    final riderPhone =
        _accountingData?.phone ?? widget.phone ?? initP?.phone ?? '';
    final vehicleNo =
        _accountingData?.vehicleNumber ?? initP?.vehicleNumber ?? '';
    final dlNo =
        _accountingData?.drivingLicenseNumber ??
        initP?.drivingLicenseNumber ??
        '';
    final cityName = _accountingData?.cityName ?? initP?.cityName ?? '';
    final rating = _accountingData?.rating ?? initP?.rating ?? 5.0;
    final isAvailable = _accountingData?.available ?? initP?.available ?? true;

    final summary =
        _accountingData?.summary ??
        RiderAccountingItem(
          deliveryPartnerId: widget.partnerId,
          name: riderName,
          phone: riderPhone,
          cityId: initP?.cityId ?? '',
          cityName: cityName,
          vehicleNumber: vehicleNo,
          active: initP?.active ?? true,
          available: isAvailable,
          rating: rating,
          totalOrders: initP?.totalDeliveries ?? 0,
          deliveredOrders: initP?.totalDeliveries ?? 0,
          activeOrders: initP?.activeOrderCount ?? 0,
        );

    final activePartner = _collectionPartner ?? initP;
    final isActive = activePartner?.active ?? true;
    final isSettlementRequired = activePartner?.settlementRequired ?? false;
    final isWalletBlocked = isSettlementRequired || !isActive;

    final double unsettledPaise =
        (_collectionPartner?.unsettledCollectionPaise ??
                initP?.unsettledCollectionPaise ??
                0)
            .toDouble();
    final double floatingWalletInr = unsettledPaise / 100.0;
    final double remainingLimitInr =
        (100000.0 - unsettledPaise).clamp(0.0, 100000.0) / 100.0;
    final double netPayable = summary.netPayableAfterCod;
    final double finalAmountToCollect = netPayable < 0 ? -netPayable : 0.0;
    final double finalAmountToPay = netPayable > 0 ? netPayable : 0.0;
    final bool owesRider = finalAmountToPay > 0.01;
    final bool canCollectCashAndEnable =
        isWalletBlocked ||
        unsettledPaise > 0 ||
        finalAmountToCollect > 0.01;
    final isWide = MediaQuery.sizeOf(context).width >= 960;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text(
          '${riderName.toUpperCase()} - KPIs & PAYOUT',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppTheme.surfaceColor,
        foregroundColor: AppTheme.textPrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.textPrimary),
            onPressed: () => _loadRiderAccounting(page: 0),
            tooltip: 'Refresh Rider Data',
          ),
        ],
      ),
      body: MutationLoadingOverlay(
        isLoading: _isMutating,
        message: 'Updating payout & refreshing KPIs...',
        child: Column(
          children: [
            TopSyncProgressBar(
              active: _isRefreshing,
              label: 'Refreshing rider KPIs & ledger...',
            ),
            Expanded(
              child: _isLoading && _accountingData == null
                  ? const DarkPulseLoader(
                      message: 'Loading rider delivery KPIs & payout ledger...',
                      subMessage:
                          'Syncing orders, COD balance, and historical payouts',
                    )
                  : RefreshIndicator(
                      color: AppTheme.secondaryAccent,
                      backgroundColor: AppTheme.surfaceColor,
                      onRefresh: () => _loadRiderAccounting(page: 0),
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: WebPageBody(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (_loadError != null)
                                GlassContainer(
                                  borderRadius: 12,
                                  color: AppTheme.errorBg,
                                  borderColor: AppTheme.errorText.withValues(
                                    alpha: 0.45,
                                  ),
                                  margin: const EdgeInsets.only(bottom: 14),
                                  padding: const EdgeInsets.all(12),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.warning_amber_rounded,
                                        color: AppTheme.errorText,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Could not sync full rider ledger: $_loadError',
                                          style: const TextStyle(
                                            color: AppTheme.errorText,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () =>
                                            _loadRiderAccounting(page: 0),
                                        child: const Text('Retry'),
                                      ),
                                    ],
                                  ),
                                ),

                              // TOP SPLIT: LEFT (Rider + Payout Due) | RIGHT (Animated KPI Graphs)
                              ResponsiveSplitRow(
                                leftFlex: 5,
                                rightFlex: 7,
                                breakpoint: 920,
                                left: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    // RIDER PROFILE HEADER
                                    GlassContainer(
                                      borderRadius: 16,
                                      padding: const EdgeInsets.all(14),
                                      borderColor: isWalletBlocked
                                          ? AppTheme.errorText.withValues(alpha: 0.6)
                                          : AppTheme.borderLight,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              CircleAvatar(
                                                backgroundColor: isWalletBlocked
                                                    ? AppTheme.errorBg
                                                    : (owesRider
                                                          ? AppTheme.errorBg
                                                          : AppTheme.successBg),
                                                radius: 24,
                                                child: Icon(
                                                  Icons.two_wheeler,
                                                  color: isWalletBlocked
                                                      ? AppTheme.errorText
                                                      : (owesRider
                                                            ? AppTheme.errorText
                                                            : AppTheme
                                                                  .successText),
                                                  size: 24,
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Row(
                                                      children: [
                                                        Expanded(
                                                          child: Text(
                                                            riderName,
                                                            style:
                                                                const TextStyle(
                                                                  fontSize: 16,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold,
                                                                  color: AppTheme
                                                                      .textPrimary,
                                                                ),
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          width: 6,
                                                        ),
                                                        Container(
                                                          padding:
                                                              const EdgeInsets.symmetric(
                                                                horizontal: 8,
                                                                vertical: 3,
                                                              ),
                                                          decoration: BoxDecoration(
                                                            color:
                                                                isWalletBlocked
                                                                ? AppTheme
                                                                      .errorBg
                                                                : (isAvailable
                                                                      ? AppTheme
                                                                            .successBg
                                                                      : AppTheme
                                                                            .surfaceElevated),
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  8,
                                                                ),
                                                          ),
                                                          child: Text(
                                                            isSettlementRequired
                                                                ? 'WALLET FULL'
                                                                : !isActive
                                                                ? 'DISABLED'
                                                                : (isAvailable
                                                                      ? 'ONLINE'
                                                                      : 'OFFLINE'),
                                                            style: TextStyle(
                                                              color:
                                                                  isWalletBlocked
                                                                  ? AppTheme
                                                                        .errorText
                                                                  : (isAvailable
                                                                        ? AppTheme
                                                                              .successText
                                                                        : AppTheme
                                                                              .textSecondary),
                                                              fontSize: 9,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      '$riderPhone \u2022 $cityName',
                                                      style: const TextStyle(
                                                        color: AppTheme
                                                            .textSecondary,
                                                        fontSize: 12,
                                                      ),
                                                    ),
                                                    if (vehicleNo.isNotEmpty ||
                                                        dlNo.isNotEmpty) ...[
                                                      const SizedBox(height: 2),
                                                      Text(
                                                        'Vehicle: ${vehicleNo.isNotEmpty ? vehicleNo : "N/A"} | DL: ${dlNo.isNotEmpty ? dlNo : "N/A"}',
                                                        style: const TextStyle(
                                                          color: AppTheme
                                                              .textSecondary,
                                                          fontSize: 11,
                                                        ),
                                                      ),
                                                    ],
                                                    if (activePartner !=
                                                        null) ...[
                                                      const SizedBox(height: 4),
                                                      Text(
                                                        'Floating Wallet: ₹${activePartner.floatingWalletInr.toStringAsFixed(0)} / ₹1,000 (Remaining: ₹${activePartner.remainingCodLimitInr.toStringAsFixed(0)})',
                                                        style: TextStyle(
                                                          color: isWalletBlocked
                                                              ? AppTheme
                                                                    .errorText
                                                              : AppTheme
                                                                    .secondaryAccent,
                                                          fontSize: 11.5,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                          if (activePartner != null) ...[
                                            const SizedBox(height: 8),
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.end,
                                              children: [
                                                const Text(
                                                  'Account Active',
                                                  style: TextStyle(
                                                    color:
                                                        AppTheme.textSecondary,
                                                    fontSize: 11,
                                                  ),
                                                ),
                                                const SizedBox(width: 4),
                                                Switch(
                                                  value: isActive,
                                                  activeThumbColor:
                                                      AppTheme.primaryAccent,
                                                  onChanged:
                                                      _togglePartnerActive,
                                                ),
                                              ],
                                            ),
                                          ],
                                          if (isWalletBlocked) ...[
                                            const SizedBox(height: 8),
                                            Container(
                                              width: double.infinity,
                                              padding: const EdgeInsets.all(10),
                                              decoration: BoxDecoration(
                                                color: AppTheme.errorBg,
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                border: Border.all(
                                                  color: AppTheme.errorText
                                                      .withValues(alpha: 0.45),
                                                ),
                                              ),
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  const Row(
                                                    children: [
                                                      Icon(
                                                        Icons
                                                            .warning_amber_rounded,
                                                        color:
                                                            AppTheme.errorText,
                                                        size: 16,
                                                      ),
                                                      SizedBox(width: 6),
                                                      Expanded(
                                                        child: Text(
                                                          'Wallet Full / Disabled — Collect Cash & Enable',
                                                          style: TextStyle(
                                                            color: AppTheme
                                                                .errorText,
                                                            fontSize: 11.5,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 8),
                                                  SizedBox(
                                                    width: double.infinity,
                                                    child: ElevatedButton.icon(
                                                      style:
                                                          ElevatedButton.styleFrom(
                                                            backgroundColor:
                                                                AppTheme
                                                                    .successText,
                                                            foregroundColor:
                                                                Colors.white,
                                                          ),
                                                      onPressed:
                                                          _collectCashAndEnable,
                                                      icon: const Icon(
                                                        Icons.payments_outlined,
                                                        size: 16,
                                                      ),
                                                      label: const Text(
                                                        'Collect Cash & Enable',
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 12),

                                    // WHAT YOU NEED TO PAY THIS RIDER
                                    GlassContainer(
                                      borderRadius: 16,
                                      padding: const EdgeInsets.all(16),
                                      color: owesRider
                                          ? const Color(0xFF28121B)
                                          : const Color(0xFF0B2922),
                                      borderColor: owesRider
                                          ? AppTheme.errorText.withValues(
                                              alpha: 0.45,
                                            )
                                          : AppTheme.successText.withValues(
                                              alpha: 0.45,
                                            ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    finalAmountToCollect > 0.01
                                                        ? 'NET TO COLLECT FROM RIDER'
                                                        : finalAmountToPay > 0.01
                                                        ? 'NET PAYABLE TO RIDER'
                                                        : 'SETTLED',
                                                    style: TextStyle(
                                                      color: finalAmountToCollect > 0.01
                                                          ? AppTheme.warningText
                                                          : finalAmountToPay > 0.01
                                                              ? AppTheme.errorText
                                                              : AppTheme.successText,
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      letterSpacing: 0.6,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    '\u20B9${(finalAmountToCollect > 0.01 ? finalAmountToCollect : finalAmountToPay).toStringAsFixed(2)}',
                                                    style: TextStyle(
                                                      color: finalAmountToCollect > 0.01
                                                          ? AppTheme.warningText
                                                          : finalAmountToPay > 0.01
                                                              ? AppTheme.errorText
                                                              : AppTheme.successText,
                                                      fontSize: 28,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              if (finalAmountToPay > 0.01)
                                                ElevatedButton.icon(
                                                  style: ElevatedButton.styleFrom(
                                                    backgroundColor:
                                                        AppTheme.successText,
                                                    foregroundColor:
                                                        Colors.white,
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 14,
                                                          vertical: 12,
                                                        ),
                                                  ),
                                                  onPressed:
                                                      _openRecordPayoutDialog,
                                                  icon: const Icon(
                                                    Icons.payments,
                                                    size: 17,
                                                  ),
                                                  label: const Text(
                                                    'Pay Rider',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          if (_collectionPartner
                                              case final partner?) ...[
                                            const SizedBox(height: 12),
                                            ListTile(
                                              contentPadding: EdgeInsets.zero,
                                              leading: Icon(
                                                partner.settlementRequired ||
                                                        !partner.active
                                                    ? Icons.lock_outline
                                                    : Icons
                                                          .account_balance_wallet_outlined,
                                                color:
                                                    partner.settlementRequired ||
                                                        !partner.active
                                                    ? AppTheme.errorText
                                                    : AppTheme.secondaryAccent,
                                              ),
                                              title: Text(
                                                partner.settlementRequired ||
                                                        !partner.active
                                                    ? 'Wallet Full / Disabled — Collect Cash & Enable'
                                                    : 'Rider Floating Wallet',
                                              ),
                                              subtitle: Text(
                                                'Floating Wallet: ₹${floatingWalletInr.toStringAsFixed(2)} / ₹1,000.00 (Remaining: ₹${remainingLimitInr.toStringAsFixed(2)})',
                                              ),
                                            ),
                                            if (canCollectCashAndEnable)
                                              SizedBox(
                                                width: double.infinity,
                                                child: ElevatedButton.icon(
                                                  style: ElevatedButton.styleFrom(
                                                    backgroundColor:
                                                        AppTheme.successText,
                                                    foregroundColor:
                                                        Colors.white,
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 14,
                                                          vertical: 12,
                                                        ),
                                                  ),
                                                  onPressed: _isMutating
                                                      ? null
                                                      : _collectCashAndEnable,
                                                  icon: const Icon(
                                                    Icons.payments_outlined,
                                                    size: 17,
                                                  ),
                                                  label: const Text(
                                                    'Collect Cash & Enable',
                                                    style: TextStyle(
                                                      fontSize: 12.5,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                          ],
                                          const SizedBox(height: 12),

                                          const Divider(
                                            color: AppTheme.borderLight,
                                            height: 1,
                                          ),
                                          const SizedBox(height: 10),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: _buildLedgerMetric(
                                                  'Total Earned (All Time)',
                                                  '\u20B9${summary.lifetimeEarnedPayout.toStringAsFixed(2)}',
                                                ),
                                              ),
                                              Expanded(
                                                child: _buildLedgerMetric(
                                                  'Already Paid',
                                                  '\u20B9${summary.lifetimePaidToRider.toStringAsFixed(2)}',
                                                  valueColor:
                                                      AppTheme.successText,
                                                ),
                                              ),
                                              Expanded(
                                                child: _buildLedgerMetric(
                                                  'COD Cash Collected',
                                                  '\u20B9${summary.codCashCollectedByRider.toStringAsFixed(2)}',
                                                  valueColor:
                                                      AppTheme.warningText,
                                                ),
                                              ),
                                            ],
                                          ),
                                          if (summary.codCashCollectedByRider >
                                                  0 ||
                                              unsettledPaise > 0) ...[
                                            const SizedBox(height: 10),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                    vertical: 8,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: AppTheme.warningBg,
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                border: Border.all(
                                                  color: AppTheme.warningText
                                                      .withValues(alpha: 0.35),
                                                ),
                                              ),
                                              child: Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                children: [
                                                  Text(
                                                    'Floating Wallet: \u20B9${floatingWalletInr.toStringAsFixed(2)} / \u20B91,000',
                                                    style: const TextStyle(
                                                      color:
                                                          AppTheme.warningText,
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                  Text(
                                                    finalAmountToCollect > 0.01
                                                        ? 'Final amount to collect: \u20B9${finalAmountToCollect.toStringAsFixed(2)}'
                                                        : 'Final amount to collect: \u20B90.00',
                                                    style: const TextStyle(
                                                      color:
                                                          AppTheme.textPrimary,
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                          const SizedBox(height: 12),
                                          const Divider(
                                            color: AppTheme.borderLight,
                                            height: 1,
                                          ),
                                          const SizedBox(height: 10),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              const Text(
                                                'Collection & Settlement History',
                                                style: TextStyle(
                                                  color: AppTheme.textPrimary,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              Text(
                                                '${_walletTransactions.length} entries',
                                                style: const TextStyle(
                                                  color: AppTheme.textSecondary,
                                                  fontSize: 11,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          if (_walletTransactions.isEmpty)
                                            const Text(
                                              'No collection or settlement entries yet.',
                                              style: TextStyle(
                                                color: AppTheme.textSecondary,
                                                fontSize: 11.5,
                                              ),
                                            )
                                          else
                                            ConstrainedBox(
                                              constraints: const BoxConstraints(
                                                maxHeight: 220,
                                              ),
                                              child: ListView.separated(
                                                shrinkWrap: true,
                                                itemCount:
                                                    _walletTransactions.length,
                                                separatorBuilder: (_, _) =>
                                                    const Divider(
                                                      color:
                                                          AppTheme.borderLight,
                                                      height: 10,
                                                    ),
                                                itemBuilder: (context, index) {
                                                  final tx =
                                                      _walletTransactions[index];
                                                  final type =
                                                      tx['type']
                                                          ?.toString()
                                                          .toUpperCase() ??
                                                      '';
                                                  final amountPaise =
                                                      (tx['amountPaise']
                                                              as num? ??
                                                          0)
                                                      .toInt();
                                                  final isCodCollection =
                                                      type == 'COD_COLLECTION';
                                                  final occurredAt =
                                                      tx['occurredAt']
                                                          ?.toString() ??
                                                      tx['createdAt']
                                                          ?.toString() ??
                                                      '';
                                                  final orderRef =
                                                      tx['orderNumber']
                                                          ?.toString() ??
                                                      tx['orderId']
                                                          ?.toString() ??
                                                      tx['reference']
                                                          ?.toString() ??
                                                      '';
                                                  final title = isCodCollection
                                                      ? 'COD Collection'
                                                      : 'Cash Collected / Settled by Admin';
                                                  final amountStr = isCodCollection
                                                      ? '+₹${(amountPaise.abs() / 100).toStringAsFixed(2)}'
                                                      : '-₹${(amountPaise.abs() / 100).toStringAsFixed(2)}';
                                                  final subtitleParts =
                                                      <String>[
                                                        if (occurredAt
                                                            .isNotEmpty)
                                                          _formatShortTimestamp(
                                                            occurredAt,
                                                          ),
                                                        if (isCodCollection &&
                                                            orderRef.isNotEmpty)
                                                          'Order #$orderRef',
                                                      ];
                                                  return Row(
                                                    children: [
                                                      Icon(
                                                        isCodCollection
                                                            ? Icons
                                                                  .arrow_downward_rounded
                                                            : Icons
                                                                  .check_circle_outline,
                                                        size: 15,
                                                        color: isCodCollection
                                                            ? AppTheme
                                                                  .warningText
                                                            : AppTheme
                                                                  .successText,
                                                      ),
                                                      const SizedBox(width: 8),
                                                      Expanded(
                                                        child: Column(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          children: [
                                                            Text(
                                                              title,
                                                              style: const TextStyle(
                                                                color: AppTheme
                                                                    .textPrimary,
                                                                fontSize: 11.5,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                              ),
                                                            ),
                                                            if (subtitleParts
                                                                .isNotEmpty)
                                                              Text(
                                                                subtitleParts
                                                                    .join(
                                                                      ' · ',
                                                                    ),
                                                                style: const TextStyle(
                                                                  color: AppTheme
                                                                      .textSecondary,
                                                                  fontSize:
                                                                      10.5,
                                                                ),
                                                              ),
                                                          ],
                                                        ),
                                                      ),
                                                      Text(
                                                        amountStr,
                                                        style: TextStyle(
                                                          color: isCodCollection
                                                              ? AppTheme
                                                                    .warningText
                                                              : AppTheme
                                                                    .successText,
                                                          fontSize: 12,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                      ),
                                                    ],
                                                  );
                                                },
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 12),

                                    // DATE & STATUS FILTER BAR
                                    GlassContainer(
                                      borderRadius: 14,
                                      padding: const EdgeInsets.all(12),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              const Icon(
                                                Icons.date_range,
                                                size: 15,
                                                color: AppTheme.secondaryAccent,
                                              ),
                                              const SizedBox(width: 6),
                                              const Text(
                                                'Filter Delivery & Payout Window',
                                                style: TextStyle(
                                                  color: AppTheme.textPrimary,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              const Spacer(),
                                              DropdownButton<String?>(
                                                value: _selectedStatus,
                                                dropdownColor:
                                                    AppTheme.surfaceElevated,
                                                underline:
                                                    const SizedBox.shrink(),
                                                hint: const Text(
                                                  'All Statuses',
                                                  style: TextStyle(
                                                    color:
                                                        AppTheme.textSecondary,
                                                    fontSize: 11,
                                                  ),
                                                ),
                                                style: const TextStyle(
                                                  color: AppTheme.textPrimary,
                                                  fontSize: 11,
                                                ),
                                                items: const [
                                                  DropdownMenuItem(
                                                    value: null,
                                                    child: Text('All Statuses'),
                                                  ),
                                                  DropdownMenuItem(
                                                    value: 'DELIVERED',
                                                    child: Text('Delivered'),
                                                  ),
                                                  DropdownMenuItem(
                                                    value: 'CANCELLED',
                                                    child: Text('Cancelled'),
                                                  ),
                                                  DropdownMenuItem(
                                                    value: 'OUT_FOR_DELIVERY',
                                                    child: Text('In Transit'),
                                                  ),
                                                ],
                                                onChanged: (v) {
                                                  setState(
                                                    () => _selectedStatus = v,
                                                  );
                                                  _loadRiderAccounting(page: 0);
                                                },
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          SingleChildScrollView(
                                            scrollDirection: Axis.horizontal,
                                            child: Row(
                                              children: [
                                                _buildDateChip(
                                                  'ALL',
                                                  'All Time',
                                                ),
                                                _buildDateChip(
                                                  'TODAY',
                                                  'Today',
                                                ),
                                                _buildDateChip(
                                                  'WEEK',
                                                  '7 Days',
                                                ),
                                                _buildDateChip(
                                                  'MONTH',
                                                  'This Month',
                                                ),
                                                _buildDateChip(
                                                  'CUSTOM',
                                                  'Custom',
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                right: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    // ANIMATED DELIVERY KPI GRAPHS (NO KPI CARDS)
                                    ResponsiveSplitRow(
                                      breakpoint: 580,
                                      left: AnimatedDonutKpiGraph(
                                        title: 'Order Execution Graph',
                                        subtitle:
                                            'Delivered vs Active vs Cancelled',
                                        animationSeed: _animSeed,
                                        centerTitle: 'Total Orders',
                                        centerValue: '${summary.totalOrders}',
                                        segments: [
                                          DonutSegment(
                                            label: 'Delivered',
                                            value: summary.deliveredOrders
                                                .toDouble(),
                                            displayValue:
                                                '${summary.deliveredOrders}',
                                            color: AppTheme.successText,
                                          ),
                                          DonutSegment(
                                            label: 'Active In-Transit',
                                            value: summary.activeOrders
                                                .toDouble(),
                                            displayValue:
                                                '${summary.activeOrders}',
                                            color: AppTheme.warningText,
                                          ),
                                          DonutSegment(
                                            label: 'Cancelled',
                                            value: summary.cancelledOrders
                                                .toDouble(),
                                            displayValue:
                                                '${summary.cancelledOrders}',
                                            color: AppTheme.errorText,
                                          ),
                                        ],
                                      ),
                                      right: AnimatedBarKpiGraph(
                                        title: 'Earnings & Payout Comparison',
                                        subtitle: 'Lifetime vs Selected Period (\u20B9)',
                                        animationSeed: _animSeed,
                                        chartHeight: 148,
                                        badgeText:
                                            '${summary.payoutCount} Payouts',
                                        items: [
                                          GraphBarItem(
                                            label: 'Earned (All)',
                                            value: summary.lifetimeEarnedPayout,
                                            displayValue:
                                                '\u20B9${summary.lifetimeEarnedPayout.toStringAsFixed(0)}',
                                            color: AppTheme.primaryAccent,
                                          ),
                                          GraphBarItem(
                                            label: 'Paid (All)',
                                            value: summary.lifetimePaidToRider,
                                            displayValue:
                                                '\u20B9${summary.lifetimePaidToRider.toStringAsFixed(0)}',
                                            color: AppTheme.successText,
                                          ),
                                          GraphBarItem(
                                            label: 'Net Payable',
                                            value: netPayable.abs(),
                                            displayValue:
                                                '${netPayable < 0 ? '-' : ''}\u20B9${netPayable.abs().toStringAsFixed(0)}',
                                            color: owesRider
                                                ? AppTheme.errorText
                                                : AppTheme.secondaryAccent,
                                          ),
                                          GraphBarItem(
                                            label: 'Period Earned',
                                            value:
                                                summary.deliveredEarnedPayout,
                                            displayValue:
                                                '\u20B9${summary.deliveredEarnedPayout.toStringAsFixed(0)}',
                                            color: AppTheme.infoText,
                                          ),
                                          GraphBarItem(
                                            label: 'Period Paid',
                                            value: summary.totalPaidToRider,
                                            displayValue:
                                                '\u20B9${summary.totalPaidToRider.toStringAsFixed(0)}',
                                            color: AppTheme.purpleText,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    AnimatedProgressGraph(
                                      title: 'Rider Delivery Performance & Distance Telemetry',
                                      subtitle: 'Completion efficiency, total distance covered, and rating',
                                      animationSeed: _animSeed,
                                      items: [
                                        ProgressMetricItem(
                                          label: 'Order Completion Rate',
                                          value: summary.totalOrders > 0
                                              ? (summary.deliveredOrders /
                                                        summary.totalOrders) *
                                                    100
                                              : 0,
                                          maxValue: 100,
                                          displayValue: summary.totalOrders > 0
                                              ? '${((summary.deliveredOrders / summary.totalOrders) * 100).toStringAsFixed(0)}% (${summary.deliveredOrders}/${summary.totalOrders})'
                                              : '0%',
                                          color: AppTheme.successText,
                                        ),
                                        ProgressMetricItem(
                                          label: 'Total Distance Covered',
                                          value: summary.totalDistanceKm,
                                          maxValue: summary.totalDistanceKm > 0
                                              ? summary.totalDistanceKm * 1.2
                                              : 10,
                                          displayValue:
                                              '${summary.totalDistanceKm.toStringAsFixed(1)} km',
                                          color: AppTheme.secondaryAccent,
                                        ),
                                        ProgressMetricItem(
                                          label: 'Rider Rating Score',
                                          value: rating,
                                          maxValue: 5.0,
                                          displayValue:
                                              '${rating.toStringAsFixed(1)} / 5.0 \u2605',
                                          color: AppTheme.warningText,
                                          badge:
                                              '${_accountingData?.totalDeliveries ?? initP?.totalDeliveries ?? summary.deliveredOrders} total deliv',
                                        ),
                                        ProgressMetricItem(
                                          label: 'Lifetime Payout Settled %',
                                          value:
                                              summary.lifetimeEarnedPayout > 0
                                              ? (summary.lifetimePaidToRider /
                                                        summary
                                                            .lifetimeEarnedPayout) *
                                                    100
                                              : 100,
                                          maxValue: 100,
                                          displayValue:
                                              summary.lifetimeEarnedPayout > 0
                                              ? '${((summary.lifetimePaidToRider / summary.lifetimeEarnedPayout) * 100).clamp(0, 100).toStringAsFixed(0)}%'
                                              : '100%',
                                          color: AppTheme.primaryAccent,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 18),

                              // BOTTOM LEDGER SECTION: SIDE-BY-SIDE ON WIDE WEB, TABBED ON MOBILE
                              if (isWide)
                                ResponsiveSplitRow(
                                  breakpoint: 960,
                                  leftFlex: 6,
                                  rightFlex: 4,
                                  left: _buildSectionCard(
                                    title:
                                        'Delivery History (${_orders.length})',
                                    subtitle:
                                        'Orders delivered & earned payouts',
                                    child: _buildDeliveryHistoryList(),
                                  ),
                                  right: _buildSectionCard(
                                    title:
                                        'Payment History (${_payouts.length})',
                                    subtitle:
                                        'Recorded admin-to-rider settlements',
                                    child: _buildPaymentHistoryList(),
                                  ),
                                )
                              else
                                GlassContainer(
                                  borderRadius: 16,
                                  padding: EdgeInsets.zero,
                                  child: Column(
                                    children: [
                                      TabBar(
                                        controller: _tabController,
                                        tabs: [
                                          Tab(
                                            text:
                                                'Delivery History (${_orders.length})',
                                          ),
                                          Tab(
                                            text:
                                                'Payment History (${_payouts.length})',
                                          ),
                                        ],
                                      ),
                                      SizedBox(
                                        height: 440,
                                        child: TabBarView(
                                          controller: _tabController,
                                          children: [
                                            SingleChildScrollView(
                                              padding: const EdgeInsets.all(12),
                                              child:
                                                  _buildDeliveryHistoryList(),
                                            ),
                                            SingleChildScrollView(
                                              padding: const EdgeInsets.all(12),
                                              child: _buildPaymentHistoryList(),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return GlassContainer(
      borderRadius: 16,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
          ),
          const Divider(height: 18),
          child,
        ],
      ),
    );
  }

  Widget _buildLedgerMetric(String label, String value, {Color? valueColor}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: valueColor ?? AppTheme.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildDateChip(String key, String label) {
    final isSelected = _dateRangeFilter == key;
    return GestureDetector(
      onTap: () => _setDateFilter(key),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryAccent : AppTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppTheme.primaryAccent : AppTheme.borderLight,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppTheme.textPrimary,
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildDeliveryHistoryList() {
    if (_orders.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(
          child: Text(
            'No delivery orders recorded in selected period.',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
          ),
        ),
      );
    }

    return Column(
      children: [
        ..._orders.map((order) {
          final isCancelled = order.status == 'CANCELLED';
          final isDelivered = order.status == 'DELIVERED';
          final formattedId = order.orderId.length > 8
              ? order.orderId.substring(0, 8).toUpperCase()
              : order.orderId;

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.borderLight),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '#$formattedId \u2022 ${_formatShortTimestamp(order.createdAt)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: AppTheme.textPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: isCancelled
                            ? AppTheme.errorBg
                            : (isDelivered
                                  ? AppTheme.successBg
                                  : AppTheme.warningBg),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        order.status,
                        style: TextStyle(
                          color: isCancelled
                              ? AppTheme.errorText
                              : (isDelivered
                                    ? AppTheme.successText
                                    : AppTheme.warningText),
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      Icons.store,
                      size: 13,
                      color: AppTheme.secondaryAccent,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        order.restaurantName,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      'Payout: \u20B9${order.payableToDeliveryBoy.toStringAsFixed(0)}',
                      style: const TextStyle(
                        color: AppTheme.successText,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  'To: ${order.customerName} (${order.deliveryAddress})',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 11,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 5),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Distance: ${order.distanceKm.toStringAsFixed(1)} km \u2022 ${order.itemsSummary}',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 10,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: order.paymentMethod == 'COD'
                            ? AppTheme.warningBg
                            : AppTheme.infoBg,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '${order.paymentMethod}: \u20B9${order.customerPaid.toStringAsFixed(0)}',
                        style: TextStyle(
                          color: order.paymentMethod == 'COD'
                              ? AppTheme.warningText
                              : AppTheme.infoText,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
        if (_currentPage < _totalPages - 1) ...[
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: _isLoadingMore
                  ? null
                  : () => _loadRiderAccounting(
                      page: _currentPage + 1,
                      isLoadMore: true,
                    ),
              child: _isLoadingMore
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppTheme.secondaryAccent,
                      ),
                    )
                  : Text(
                      'Load More Orders (Page ${_currentPage + 2} of $_totalPages)',
                      style: const TextStyle(fontSize: 12),
                    ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPaymentHistoryList() {
    if (_payouts.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(
          child: Text(
            'No payouts recorded to this rider yet.',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
          ),
        ),
      );
    }

    return Column(
      children: _payouts.map((p) {
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppTheme.surfaceElevated,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.borderLight),
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: AppTheme.successBg,
                radius: 18,
                child: const Icon(
                  Icons.payments,
                  color: AppTheme.successText,
                  size: 17,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '\u20B9${p.amount.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: AppTheme.successText,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.infoBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            p.paymentMode,
                            style: const TextStyle(
                              color: AppTheme.infoText,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Paid at ${_formatShortTimestamp(p.paidAt)}',
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 10,
                      ),
                    ),
                    if (p.referenceNumber != null &&
                        p.referenceNumber!.isNotEmpty)
                      Text(
                        'Ref: ${p.referenceNumber}',
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 10,
                        ),
                      ),
                    if (p.notes != null && p.notes!.isNotEmpty)
                      Text(
                        'Note: ${p.notes}',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 10,
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.delete_outline,
                  color: AppTheme.errorText,
                  size: 18,
                ),
                onPressed: () => _deletePayout(p),
                tooltip: 'Delete Payout Entry',
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
