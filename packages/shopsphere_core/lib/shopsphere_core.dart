/// Shared foundation for the ShopSphere customer, seller and admin apps:
/// design system, domain models, repositories (Supabase + labelled preview) and shared screens.
library;

export 'src/config/bootstrap.dart';
export 'src/data/preview_backend.dart' show createPreviewBackend;
export 'src/data/repositories.dart';
export 'src/design/category_icons.dart';
export 'src/design/theme.dart';
export 'src/design/tokens.dart';
export 'src/design/widgets/common.dart';
export 'src/design/widgets/commerce.dart';
export 'src/design/widgets/dialogs.dart';
export 'src/design/widgets/payment_widgets.dart';
export 'src/design/widgets/location_fields.dart';
export 'src/design/widgets/sales_chart.dart';
export 'src/features/auth_screens.dart';
export 'src/features/categories.dart';
export 'src/features/notification_routes.dart';
export 'src/features/notifications.dart';
export 'src/features/shared_screens.dart';
export 'src/features/support_screens.dart';
export 'src/models/enums.dart';
export 'src/models/models.dart';
export 'src/models/payments.dart';
export 'src/models/pk_payments.dart';
export 'src/utils/format.dart';
export 'src/utils/pk_locations.dart';
export 'src/utils/smart_basket.dart';
export 'src/utils/validators.dart';
