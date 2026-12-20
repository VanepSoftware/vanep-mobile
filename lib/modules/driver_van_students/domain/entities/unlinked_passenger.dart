import 'package:vanep_mobile/core/domain/postal_address.dart';
import 'package:vanep_mobile/core/domain/schedule/schedule_slot.dart';

abstract class UnlinkedPassenger {
  String get token;

  String get name;

  String get schoolName;

  PostalAddress? get schoolAddress;

  PostalAddress? get address;

  List<ScheduleSlot> get slots;
}
