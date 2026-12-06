/// ViewModel 生命周期、响应式数据及 Obx 组件。
///
/// 同时导出供页面层使用的多状态类型。
library;

export 'src/obx.dart';
export 'src/rx.dart';
export 'src/rx_tracker.dart';
export 'src/view_model.dart';
export 'src/view_model_store.dart';

export 'package:brick_foundation/brick_foundation.dart'
    show Empty, Error, Loading, Success, ViewState;
