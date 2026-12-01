import 'package:get/get.dart';

import '../../services/attendance_service.dart';
import '../../services/csv_export_service.dart';
import '../access/access_binding.dart';
import 'history_controller.dart';

class HistoryBinding extends Bindings {
  @override
  void dependencies() {
    AccessBinding().dependencies();
    Get.lazyPut<HistoryController>(
      () => HistoryController(
        service: Get.find<AttendanceService>(),
        csvExportService: Get.find<CsvExportService>(),
      ),
    );
  }
}
