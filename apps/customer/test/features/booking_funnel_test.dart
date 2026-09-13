import 'package:customer/features/booking/booking_controller.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:flutter_test/flutter_test.dart';

import '../harness.dart';

void main() {
  late TestDeps deps;

  setUp(() => deps = TestDeps(profile: completeProfile()));
  tearDown(() => deps.dispose());

  Vehicle vehicle(String id, VehicleClass cls) => Vehicle(
    id: id,
    userId: 'p1',
    make: 'Honda',
    model: 'City',
    registrationNo: 'MH12AB1234',
    vehicleClass: cls,
  );

  Address address(String id) => Address(
    id: id,
    userId: 'p1',
    line1: '12 Hill Road',
    city: 'Mumbai',
    state: 'Maharashtra',
    pincode: '400050',
    location: const LatLng(latitude: 19.05, longitude: 72.83),
  );

  ServiceOffering service(String id) => ServiceOffering(
    id: id,
    name: 'Foam Wash',
    slug: 'foam-wash',
    durationMinutes: 45,
    basePrice: const Paise(49900),
  );

  BookingSlot slot(String id, String start) => BookingSlot(
    id: id,
    slotDate: DateTime.utc(2026, 10, 5),
    startTime: start,
    endTime: '11:00',
    capacity: 4,
    bookedCount: 0,
  );

  BookingController controller() =>
      deps.container.read(bookingControllerProvider.notifier);

  BookingDraft draft() => deps.container.read(bookingControllerProvider);

  group('the draft only advances when a step is answered', () {
    test('each step gates on its own choice', () {
      expect(draft().canLeave(BookingStep.vehicle), isFalse);
      controller().chooseVehicle(vehicle('v1', VehicleClass.sedan));
      expect(draft().canLeave(BookingStep.vehicle), isTrue);

      expect(draft().canLeave(BookingStep.service), isFalse);
      controller().chooseService(service('s1'));
      expect(draft().canLeave(BookingStep.service), isTrue);

      expect(draft().canLeave(BookingStep.address), isFalse);
      controller().chooseAddress(address('a1'));
      expect(draft().canLeave(BookingStep.address), isTrue);

      expect(draft().canLeave(BookingStep.slot), isFalse);
      controller().chooseSlot(slot('sl1', '10:00'));
      expect(draft().canLeave(BookingStep.slot), isTrue);
    });
  });

  group('changing an earlier choice invalidates what depended on it', () {
    test('a different vehicle drops the service and its add-ons', () {
      controller()
        ..chooseVehicle(vehicle('v1', VehicleClass.sedan))
        ..chooseService(service('s1'))
        ..toggleAddon('addon-1');
      expect(draft().addonIds, {'addon-1'});

      // A different class means different prices for everything downstream.
      controller().chooseVehicle(vehicle('v2', VehicleClass.suv));
      expect(draft().service, isNull);
      expect(draft().addonIds, isEmpty);
    });

    test('re-picking the SAME vehicle keeps the service', () {
      controller()
        ..chooseVehicle(vehicle('v1', VehicleClass.sedan))
        ..chooseService(service('s1'))
        ..chooseVehicle(vehicle('v1', VehicleClass.sedan));

      expect(draft().service, isNotNull);
    });

    test('a different service drops its add-ons', () {
      // Otherwise an interior vacuum follows the customer onto a bike wash.
      controller()
        ..chooseVehicle(vehicle('v1', VehicleClass.sedan))
        ..chooseService(service('s1'))
        ..toggleAddon('addon-1')
        ..chooseService(service('s2'));

      expect(draft().addonIds, isEmpty);
    });

    test('a different address drops the slot', () {
      // A different address can be a different zone, with different slots.
      controller()
        ..chooseAddress(address('a1'))
        ..chooseSlot(slot('sl1', '10:00'))
        ..chooseAddress(address('a2'));

      expect(draft().slot, isNull);
    });

    test('re-picking the same address keeps the slot', () {
      controller()
        ..chooseAddress(address('a1'))
        ..chooseSlot(slot('sl1', '10:00'))
        ..chooseAddress(address('a1'));

      expect(draft().slot, isNotNull);
    });
  });

  group('add-ons toggle', () {
    test('adds and removes', () {
      controller()
        ..chooseVehicle(vehicle('v1', VehicleClass.sedan))
        ..chooseService(service('s1'))
        ..toggleAddon('a')
        ..toggleAddon('b');
      expect(draft().addonIds, {'a', 'b'});

      controller().toggleAddon('a');
      expect(draft().addonIds, {'b'});
    });
  });

  group('coupons', () {
    test('are upper-cased and trimmed, because people type them', () {
      controller().applyCoupon('  first50  ');
      expect(draft().couponCode, 'FIRST50');
    });

    test('an empty code clears rather than applying a blank', () {
      controller()
        ..applyCoupon('FIRST50')
        ..applyCoupon('');
      expect(draft().couponCode, isNull);
    });
  });

  group('the quote', () {
    test('is null until every choice is made', () async {
      expect(
        await deps.container.read(currentQuoteProvider.future),
        isNull,
      );

      controller()
        ..chooseVehicle(vehicle('v1', VehicleClass.sedan))
        ..chooseService(service('s1'))
        ..chooseAddress(address('a1'));

      // Still no slot, so still nothing to price.
      expect(
        await deps.container.read(currentQuoteProvider.future),
        isNull,
      );
    });
  });

  group('Quote.reconciles', () {
    Quote quoteWith({
      required int base,
      required int addons,
      required int travel,
      required int surge,
      required int discount,
      required int gst,
      required int roundOff,
    }) {
      final subtotal = base + addons + travel + surge - discount;
      return Quote(
        serviceId: 's',
        serviceName: 'Foam Wash',
        durationMinutes: 45,
        vehicleId: 'v',
        addressId: 'a',
        zoneId: 'z',
        zoneName: 'Zone',
        basePricePaise: Paise(base),
        addonsPricePaise: Paise(addons),
        travelFeePaise: Paise(travel),
        surgeUpliftPaise: Paise(surge),
        discountPaise: Paise(discount),
        subtotalPaise: Paise(subtotal),
        gstPaise: Paise(gst),
        roundOffPaise: Paise(roundOff),
        totalPaise: Paise(subtotal + gst + roundOff),
        surgeMultiplierBps: 15000,
        gstRateBps: 1800,
      );
    }

    test('holds for the figures the server actually returned', () {
      // The exact breakdown verified on device: Rs 1,236.00.
      final quote = quoteWith(
        base: 59900,
        addons: 0,
        travel: 9900,
        surge: 34900,
        discount: 0,
        gst: 18846,
        roundOff: 54,
      );
      expect(quote.subtotalPaise, const Paise(104700));
      expect(quote.totalPaise, const Paise(123600));
      expect(quote.reconciles, isTrue);
    });

    test('fails loudly if a total ever stops matching its lines', () {
      final quote = quoteWith(
        base: 59900,
        addons: 0,
        travel: 9900,
        surge: 34900,
        discount: 0,
        gst: 18846,
        roundOff: 54,
      ).copyWith(totalPaise: const Paise(999999));
      expect(quote.reconciles, isFalse);
    });

    test('surge and GST rates carry no punctuation of their own', () {
      final quote = quoteWith(
        base: 59900,
        addons: 0,
        travel: 9900,
        surge: 34900,
        discount: 0,
        gst: 18846,
        roundOff: 54,
      );
      // Bare numbers. The "x" and the "%" belong to the catalogue, which is
      // the only place a translator can move them.
      expect(quote.surgeMultiplier, '1.5');
      expect(quote.gstRatePercent, '18');
      expect(quote.isSurging, isTrue);
    });
  });

  group('BookingSlot', () {
    test('reconstructs an IST instant from the naive stored time', () {
      final s = slot('sl1', '10:30');
      expect(s.startsAtIst.hour, 10);
      expect(s.startsAtIst.minute, 30);
    });

    test('reconstructs the end of the window too', () {
      // The screen that quotes the window used to print this one raw, so a
      // customer read "between 10:00 AM and 14:00". How it is *written* is
      // intl's job now, per locale; see the localisation tests.
      final s = slot('a', '08:00');
      expect(s.endsAtIst.hour, 11);
      expect(s.endsAtIst.minute, 0);
      expect(s.endsAtIst.day, s.startsAtIst.day);
    });

    test('reports remaining capacity and fullness', () {
      final full = BookingSlot(
        id: 'f',
        slotDate: DateTime.utc(2026, 10, 5),
        startTime: '10:00',
        endTime: '11:00',
        capacity: 4,
        bookedCount: 4,
      );
      expect(full.remaining, 0);
      expect(full.isFull, isTrue);
    });
  });
}
