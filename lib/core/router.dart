import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/owner/view/customer_detail_page.dart';
import '../features/owner/view/owner_booking_page.dart';
import '../features/owner/view/owner_hours_page.dart';
import '../features/owner/view/owner_leaves_page.dart';
import '../features/owner/view/owner_service_form_page.dart';
import '../features/owner/view/owner_services_page.dart';
import '../features/owner/view/owner_appointment_page.dart';
import '../features/owner/view/owner_auto_documents_page.dart';
import '../features/owner/view/owner_invoice_form_page.dart';
import '../features/owner/view/owner_quotes_pages.dart';
import '../features/owner/model/quote_models.dart';
import '../features/owner/view/owner_inventory_pages.dart';
import '../features/owner/view/owner_marketing_pages.dart';
import '../features/owner/view/owner_extras_pages.dart';
import '../features/owner/view/owner_finance_pages.dart';
import '../features/owner/view/owner_misc_pages.dart';
import '../features/owner/view/owner_more_page.dart';
import '../features/owner/view/owner_qr_page.dart';
import '../features/owner/view/owner_settings_page.dart';
import '../features/owner/view/owner_operations_pages.dart';
import '../features/owner/view/owner_register_page.dart';
import '../features/owner/view/owner_staff_form_page.dart';
import '../features/owner/view/owner_tools_pages.dart';
import '../features/owner/view/owner_staff_page.dart';
import '../features/staff/view/staff_account_pages.dart';
import '../features/staff/view/staff_home_page.dart';
import 'push/push_service.dart';

/// Útvonalak. A gyökér a vállalkozói / munkatársi felület: belépés nélkül a belépő oldal, belépve a szerep szerinti kezdőlap.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, _) => const StaffHomePage()),
      GoRoute(path: '/staff/register', builder: (_, _) => const StaffRegisterPage()),
      GoRoute(path: '/owner/setup', builder: (_, _) => const OwnerSetupPage()),
      GoRoute(path: '/account/security', builder: (_, _) => const AccountSecurityPage()),
      GoRoute(path: '/owner/new-booking', builder: (_, _) => const OwnerBookingPage()),
      GoRoute(path: '/owner/services', builder: (_, _) => const OwnerServicesPage()),
      GoRoute(path: '/owner/services/new', builder: (_, _) => const OwnerServiceFormPage()),
      GoRoute(
        path: '/owner/services/:id',
        builder: (_, state) => OwnerServiceFormPage(serviceId: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(path: '/owner/staff/new', builder: (_, _) => const OwnerStaffFormPage()),
      GoRoute(path: '/owner/more', builder: (_, _) => const OwnerMorePage()),
      GoRoute(path: '/owner/qr', builder: (_, _) => const OwnerQrPage()),
      GoRoute(path: '/owner/time-off', builder: (_, _) => const OwnerTimeOffPage()),
      GoRoute(path: '/owner/notifications', builder: (_, _) => const OwnerNotificationsPage()),
      GoRoute(path: '/owner/payouts', builder: (_, _) => const OwnerPayoutsPage()),
      GoRoute(path: '/owner/missing-documents', builder: (_, _) => const OwnerMissingDocumentsPage()),
      GoRoute(path: '/owner/auto-documents', builder: (_, _) => const OwnerAutoDocumentsPage()),
      GoRoute(path: '/owner/addons', builder: (_, _) => const OwnerAddonsPage()),
      GoRoute(path: '/staff/timesheet', builder: (_, _) => const PortalTimesheetPage()),
      GoRoute(path: '/staff/profile', builder: (_, _) => const PortalProfilePage()),
      GoRoute(path: '/owner/settings', builder: (_, _) => const OwnerSettingsPage()),
      GoRoute(path: '/owner/group-sessions', builder: (_, _) => const OwnerGroupSessionsPage()),
      GoRoute(path: '/owner/breaks', builder: (_, _) => const OwnerBreaksPage()),
      GoRoute(path: '/owner/timesheet', builder: (_, _) => const OwnerTimesheetPage()),
      GoRoute(path: '/owner/pass-types', builder: (_, _) => const OwnerPassTypesPage()),
      GoRoute(path: '/owner/loyalty', builder: (_, _) => const OwnerLoyaltyPage()),
      GoRoute(path: '/owner/campaigns', builder: (_, _) => const OwnerCampaignsPage()),
      GoRoute(path: '/owner/products', builder: (_, _) => const OwnerProductsPage()),
      GoRoute(path: '/owner/suppliers', builder: (_, _) => const OwnerSuppliersPage()),
      GoRoute(path: '/owner/purchasing', builder: (_, _) => const OwnerPurchasingPage()),
      GoRoute(path: '/owner/register', builder: (_, _) => const OwnerRegisterPage()),
      GoRoute(path: '/owner/invoices/new', builder: (_, _) => const OwnerInvoiceFormPage()),
      GoRoute(path: '/owner/quotes', builder: (_, _) => const OwnerQuotesPage()),
      GoRoute(path: '/owner/quotes/new', builder: (_, _) => const OwnerQuoteFormPage()),
      GoRoute(
        path: '/owner/quotes/edit',
        builder: (_, state) => OwnerQuoteFormPage(quote: state.extra as Quote?),
      ),
      GoRoute(
        path: '/owner/appointments/:id',
        builder: (_, state) => OwnerAppointmentPage(appointmentId: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(path: '/owner/subscription', builder: (_, _) => const OwnerSubscriptionPage()),
      GoRoute(path: '/owner/expenses', builder: (_, _) => const OwnerExpensesPage()),
      GoRoute(path: '/owner/reviews', builder: (_, _) => const OwnerReviewsPage()),
      GoRoute(path: '/owner/passes', builder: (_, _) => const OwnerPassesPage()),
      GoRoute(path: '/owner/waitlist', builder: (_, _) => const OwnerWaitlistPage()),
      GoRoute(path: '/owner/activity', builder: (_, _) => const OwnerActivityLogPage()),
      GoRoute(
        path: '/owner/staff/:id',
        builder: (_, state) => OwnerStaffFormPage(staffId: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/owner/customers/:id',
        builder: (_, state) => CustomerDetailPage(customerId: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(path: '/owner/hours', builder: (_, _) => const OwnerHoursPage()),
      GoRoute(path: '/owner/leaves', builder: (_, _) => const OwnerLeavesPage()),
      GoRoute(path: '/owner/staff', builder: (_, _) => const OwnerStaffPage()),
    ],
    errorBuilder: (_, _) => const Scaffold(body: Center(child: Icon(Icons.error_outline))),
  );

  // Értesítésre koppintás: a foglalás megnyitása (Firebase nélkül nem csinál semmit).
  ref.read(pushServiceProvider).listenForTaps(router);
  return router;
});
