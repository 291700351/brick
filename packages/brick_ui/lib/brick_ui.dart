/// 提供基于 ViewModel 状态的页面布局和默认状态组件。
library;

export 'src/default_state_widgets.dart';
export 'src/async_context.dart';
export 'src/simple_state_page.dart';
export 'src/state_page.dart';
export 'src/state_page_state.dart';
export 'src/stateless_layout.dart';

export 'package:brick_foundation/brick_foundation.dart'
    show
        AppException,
        BrickLocalizations,
        BrickMessage,
        Empty,
        Error,
        Loading,
        Success,
        ViewState;
export 'package:brick_viewmodel/brick_viewmodel.dart'
    show ViewModel, ViewModelStore;

export 'src/window_size_class/window_height_class.dart';
export 'src/window_size_class/window_width_class.dart';
export 'src/window_size_class/window_size_info.dart';
