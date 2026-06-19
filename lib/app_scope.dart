import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import 'viewmodels/app_view_model.dart';

class AppScope {
  static AppViewModel read(BuildContext context) => context.read<AppViewModel>();
  static AppViewModel watch(BuildContext context) => context.watch<AppViewModel>();
}
