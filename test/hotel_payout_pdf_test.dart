import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:parindey_admin/models/accounting_summary.dart';
import 'package:parindey_admin/models/hotel_orders_accounting_response.dart';
import 'package:parindey_admin/models/hotel_payout.dart';
import 'package:parindey_admin/services/pdf_bill_generator.dart';

void main() {
  test('allocateItemPayouts distributes payableToHotel cleanly without customer markup', () {
    final order = HotelOrderItem(
      orderId: '12345678-aaaa-bbbb-cccc-1234567890ab',
      restaurantId: 'rest-1',
      restaurantName: 'Shree Ganga Sweets',
      createdAt: '2026-12-11T10:15:00Z',
      status: 'DELIVERED',
      paymentMethod: 'ONLINE',
      paymentStatus: 'PAID',
      customerName: 'Test Customer',
      customerPhone: '9999999999',
      deliveryAddress: 'Indore',
      itemsSummary: '2x Paneer Tikka, 1x Butter Naan',
      items: [
        OrderItemDetail(id: 'i1', dishName: 'Paneer Tikka', quantity: 2, unitPrice: 150, subtotal: 300),
        OrderItemDetail(id: 'i2', dishName: 'Butter Naan', quantity: 1, unitPrice: 60, subtotal: 60),
      ],
      foodSubtotal: 360,
      gstForGovt: 18,
      deliveryFee: 25,
      couponDiscount: 40,
      hotelCommissionPercent: 18,
      hotelCommissionEarned: 64.8,
      payableToHotel: 280.00,
    );

    final allocated = PdfBillGenerator.allocateItemPayouts(order);
    expect(allocated.length, 2);
    expect(allocated[0] + allocated[1], closeTo(280.00, 0.001));
    expect(allocated[0], 233.33);
    expect(allocated[1], 46.67);
  });

  test('hotel payout PDF rows and bytes include delivered items + hotel payable and omit charges/GST/coupon/commission', () async {
    final accounting = AdminHotelAccountingResponse(
      restaurantId: 'rest-1',
      restaurantName: 'Royal Kitchen',
      cityName: 'Indore',
      address: 'Vijay Nagar',
      currentHotelCommissionPercent: 18.0,
      summary: AccountingSummary(
        totalOrders: 2,
        deliveredOrders: 1,
        cancelledOrders: 1,
        totalFoodSubtotal: 200.0,
        totalHotelCommissionEarned: 36.0,
        totalPayableToHotel: 140.0,
      ),
      orders: const [],
      lifetimeEarnedPayable: 140.0,
      lifetimePaidToHotel: 140.0,
      lifetimePendingAmountToGive: 0.0,
    );

    final payout = HotelPayoutDto(
      id: 'pay-1',
      billNumber: 'INV-HTL-20261211-ABC123',
      restaurantId: 'rest-1',
      restaurantName: 'Royal Kitchen',
      ordersCount: 1,
      grossFoodSales: 200.0,
      commissionDeducted: 36.0,
      netPayableAtBilling: 140.0,
      amount: 140.0,
      paymentMode: 'UPI',
      paidAt: '2026-12-11T12:00:00Z',
    );

    final orders = [
      HotelOrderItem(
        orderId: 'order-delivered-1',
        restaurantId: 'rest-1',
        restaurantName: 'Royal Kitchen',
        createdAt: '2026-12-11T10:00:00Z',
        status: 'DELIVERED',
        paymentMethod: 'ONLINE',
        paymentStatus: 'PAID',
        customerName: 'C1',
        customerPhone: '9000000000',
        deliveryAddress: 'Indore',
        itemsSummary: '1x Mud Pastry',
        items: [
          OrderItemDetail(id: 'd1', dishName: 'Mud Pastry', quantity: 1, unitPrice: 179.20, subtotal: 179.20),
        ],
        foodSubtotal: 179.20,
        gstForGovt: 9.0,
        deliveryFee: 25.0,
        couponDiscount: 20.0,
        hotelCommissionPercent: 18.0,
        hotelCommissionEarned: 32.26,
        payableToHotel: 140.00,
      ),
      HotelOrderItem(
        orderId: 'order-cancelled-2',
        restaurantId: 'rest-1',
        restaurantName: 'Royal Kitchen',
        createdAt: '2026-12-11T09:00:00Z',
        status: 'CANCELLED',
        paymentMethod: 'ONLINE',
        paymentStatus: 'REFUNDED',
        customerName: 'C2',
        customerPhone: '9000000001',
        deliveryAddress: 'Indore',
        itemsSummary: '1x Cancelled Burger',
        items: [
          OrderItemDetail(id: 'd2', dishName: 'Cancelled Burger', quantity: 1, unitPrice: 150.0, subtotal: 150.0),
        ],
        payableToHotel: 120.00,
      ),
    ];

    final settled = orders.where((o) => o.status.toUpperCase() != 'CANCELLED').toList();
    final summaryRows = PdfBillGenerator.buildHotelPayoutSummaryRows(
      accounting: accounting,
      payout: payout,
      settledOrders: settled,
    );
    final orderRows = PdfBillGenerator.buildHotelPayoutOrderRows(orders);

    final allStrings = [
      ...summaryRows.expand((r) => r),
      ...orderRows.expand((r) => r),
    ].join('\n');

    expect(allStrings, contains('1x Mud Pastry - Rs. 140.00'));
    expect(allStrings, contains('Rs. 140.00'));
    expect(allStrings, isNot(contains('179.20')));
    expect(allStrings, isNot(contains('Cancelled Burger')));
    expect(allStrings, isNot(contains('Commission')));
    expect(allStrings, isNot(contains('Gross Food')));
    expect(allStrings, isNot(contains('GST')));
    expect(allStrings, isNot(contains('Coupon')));
    expect(allStrings, isNot(contains('Delivery Fee')));
    expect(allStrings, isNot(contains('Platform Fee')));
    expect(allStrings, isNot(contains('Packaging')));

    final bytes = await PdfBillGenerator.buildHotelPayoutBillPdf(
      accounting: accounting,
      payout: payout,
      orders: orders,
    );

    expect(bytes.length, greaterThan(500));
    expect(latin1.decode(bytes.sublist(0, 5)), '%PDF-');
  });
}