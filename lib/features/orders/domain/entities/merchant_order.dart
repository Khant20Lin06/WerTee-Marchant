// ── Detail-only types ─────────────────────────────────────────────────────────

class OrderDeliveryAddress {
  const OrderDeliveryAddress({
    required this.line1,
    this.line2,
    this.landmark,
    required this.township,
    required this.city,
    this.postalCode,
    this.instructions,
    this.latitude,
    this.longitude,
  });

  final String line1;
  final String? line2;
  final String? landmark;
  final String township;
  final String city;
  final String? postalCode;
  final String? instructions;
  final double? latitude;
  final double? longitude;

  String get formatted {
    final parts = [line1, if (line2 != null) line2!, township, city];
    return parts.join(', ');
  }

  static OrderDeliveryAddress fromJson(Map<String, dynamic> j) =>
      OrderDeliveryAddress(
        line1:        j['line1']                  as String? ?? '',
        line2:        j['line2']                  as String?,
        landmark:     j['landmark']               as String?,
        township:     j['township']               as String? ?? '',
        city:         j['city']                   as String? ?? '',
        postalCode:   j['postalCode']             as String?,
        instructions: j['deliveryInstructions']   as String?,
        latitude:     double.tryParse(j['latitude']?.toString() ?? ''),
        longitude:    double.tryParse(j['longitude']?.toString() ?? ''),
      );
}

class OrderSelectedOption {
  const OrderSelectedOption({
    required this.groupName,
    required this.optionName,
    required this.priceDelta,
  });

  final String groupName;
  final String optionName;
  final double priceDelta;

  static OrderSelectedOption fromJson(Map<String, dynamic> j) =>
      OrderSelectedOption(
        groupName:  j['optionGroupNameSnapshot'] as String? ?? '',
        optionName: j['nameSnapshot']            as String? ?? '',
        priceDelta: double.tryParse(
                j['priceDeltaSnapshot']?.toString() ?? '0') ??
            0,
      );
}

class OrderDetailItem {
  const OrderDetailItem({
    required this.name,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
    this.selectedOptions = const [],
  });

  final String name;
  final int quantity;
  final double unitPrice;
  final double lineTotal;
  final List<OrderSelectedOption> selectedOptions;

  static OrderDetailItem fromJson(Map<String, dynamic> j) {
    final opts = (j['selectedOptions'] as List<dynamic>?) ?? [];
    return OrderDetailItem(
      name:      j['nameSnapshot'] as String? ?? '',
      quantity:  (j['quantity']    as num?)?.toInt() ?? 1,
      unitPrice: double.tryParse(j['unitPriceSnapshot']?.toString() ?? '0') ?? 0,
      lineTotal: double.tryParse(j['lineTotal']?.toString() ?? '0') ?? 0,
      selectedOptions: opts
          .map((o) => OrderSelectedOption.fromJson(o as Map<String, dynamic>))
          .toList(),
    );
  }
}

class OrderTimelineEntry {
  const OrderTimelineEntry({
    required this.toStatus,
    this.fromStatus,
    this.reasonCode,
    this.note,
    required this.createdAt,
  });

  final String toStatus;
  final String? fromStatus;
  final String? reasonCode;
  final String? note;
  final DateTime createdAt;

  String get displayStatus {
    switch (toStatus.toUpperCase()) {
      case 'PLACED':            return 'Order placed';
      case 'MERCHANT_ACCEPTED': return 'Confirmed';
      case 'PREPARING':         return 'Preparing';
      case 'READY':             return 'Ready for pickup';
      case 'RIDER_ASSIGNED':    return 'Rider assigned';
      case 'RIDER_ACCEPTED':    return 'Rider accepted';
      case 'PICKED_UP':         return 'Picked up';
      case 'ON_THE_WAY':        return 'Out for delivery';
      case 'DELIVERED':         return 'Delivered';
      case 'CANCELLED':         return 'Cancelled';
      case 'MERCHANT_REJECTED': return 'Rejected';
      case 'FAILED_DELIVERY':   return 'Delivery failed';
      default:                  return toStatus;
    }
  }

  static OrderTimelineEntry fromJson(Map<String, dynamic> j) =>
      OrderTimelineEntry(
        toStatus:   j['toStatus']   as String? ?? '',
        fromStatus: j['fromStatus'] as String?,
        reasonCode: j['reasonCode'] as String?,
        note:       j['note']       as String?,
        createdAt:  DateTime.tryParse(j['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

class MerchantOrderDetail {
  const MerchantOrderDetail({
    required this.orderId,
    required this.orderCode,
    required this.status,
    required this.totalAmount,
    required this.createdAt,
    required this.customer,
    required this.items,
    this.branchName = '',
    this.deliveryType,
    this.specialNote,
    this.deliveryAddress,
    this.timeline = const [],
  });

  final String orderId;
  final String orderCode;
  final String status;
  final double totalAmount;
  final DateTime createdAt;
  final MerchantOrderCustomer customer;
  final List<OrderDetailItem> items;
  final String branchName;
  final String? deliveryType;
  final String? specialNote;
  final OrderDeliveryAddress? deliveryAddress;
  final List<OrderTimelineEntry> timeline;

  bool get isPickup => deliveryType?.toUpperCase() == 'PICKUP';

  String get displayStatus {
    switch (status.toUpperCase()) {
      case 'PLACED':            return 'Pending';
      case 'MERCHANT_ACCEPTED': return 'Confirmed';
      case 'PREPARING':         return 'Preparing';
      case 'READY':             return 'Ready';
      case 'RIDER_ASSIGNED':    return 'Rider assigned';
      case 'RIDER_ACCEPTED':    return 'Rider accepted';
      case 'PICKED_UP':         return 'Picked up';
      case 'ON_THE_WAY':        return 'Delivering';
      case 'DELIVERED':         return 'Delivered';
      case 'CANCELLED':         return 'Cancelled';
      case 'MERCHANT_REJECTED': return 'Rejected';
      case 'FAILED_DELIVERY':   return 'Delivery failed';
      default:                  return status;
    }
  }

  static MerchantOrderDetail fromJson(Map<String, dynamic> j) {
    final customer = j['customer'] as Map<String, dynamic>? ?? {};
    final rawAddr  = j['deliveryAddress'] as Map<String, dynamic>?;
    final rawItems = (j['items']    as List<dynamic>?) ?? [];
    final rawTl    = (j['timeline'] as List<dynamic>?) ?? [];
    return MerchantOrderDetail(
      orderId:     j['id']         as String? ?? j['orderId']    as String? ?? '',
      orderCode:   j['orderCode']  as String? ?? '',
      status:      j['status']     as String? ?? '',
      totalAmount: double.tryParse(j['totalAmount']?.toString() ?? '0') ?? 0,
      createdAt:   DateTime.tryParse(j['createdAt'] as String? ?? '') ??
          DateTime.now(),
      branchName:  ((j['branch'] as Map<String, dynamic>?)?['branchName'])
              as String? ?? '',
      deliveryType: j['deliveryType'] as String?,
      specialNote: j['specialNote'] as String?,
      customer: MerchantOrderCustomer(
        fullName: customer['fullName'] as String? ?? 'Customer',
        phone:    customer['phone']   as String? ?? '',
      ),
      deliveryAddress: rawAddr != null
          ? OrderDeliveryAddress.fromJson(rawAddr)
          : null,
      items: rawItems
          .map((e) => OrderDetailItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      timeline: rawTl
          .map((e) => OrderTimelineEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

// ── Summary types ─────────────────────────────────────────────────────────────

class MerchantOrderCustomer {
  const MerchantOrderCustomer({
    required this.fullName,
    required this.phone,
    this.addressLine,
  });
  final String fullName;
  final String phone;
  final String? addressLine;
}

class MerchantOrderItem {
  const MerchantOrderItem({
    required this.name,
    required this.quantity,
    required this.unitPrice,
  });
  final String name;
  final int quantity;
  final double unitPrice;
}

class MerchantOrder {
  const MerchantOrder({
    required this.orderId,
    required this.orderCode,
    required this.status,
    required this.totalAmount,
    required this.createdAt,
    required this.customer,
    required this.items,
    this.branchName = '',
    this.deliveryType,
    this.specialNote,
  });

  final String orderId;
  final String orderCode;
  final String status;
  final double totalAmount;
  final DateTime createdAt;
  final MerchantOrderCustomer customer;
  final List<MerchantOrderItem> items;
  final String branchName;
  final String? deliveryType;
  final String? specialNote;

  bool get isPickup => deliveryType?.toUpperCase() == 'PICKUP';

  String get displayStatus {
    switch (status.toUpperCase()) {
      case 'PLACED':            return 'Pending';
      case 'MERCHANT_ACCEPTED': return 'Confirmed';
      case 'PREPARING':         return 'Preparing';
      case 'READY':             return 'Ready';
      case 'RIDER_ASSIGNED':    return 'Rider assigned';
      case 'RIDER_ACCEPTED':    return 'Rider accepted';
      case 'PICKED_UP':         return 'Picked up';
      case 'ON_THE_WAY':        return 'Delivering';
      case 'DELIVERED':         return 'Delivered';
      case 'CANCELLED':         return 'Cancelled';
      case 'MERCHANT_REJECTED': return 'Rejected';
      case 'FAILED_DELIVERY':   return 'Delivery failed';
      default:                  return status;
    }
  }
}
