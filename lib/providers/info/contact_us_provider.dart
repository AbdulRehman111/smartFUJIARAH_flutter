import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/models/contact_us_model.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/services/info/contact_us_service.dart';

// ─── Locations Provider ─────────────────────────────────────
class ContactUsState {
  final bool isLoading;
  final List<ContactUsLocation> locations;
  final String? error;

  const ContactUsState({
    this.isLoading = false,
    this.locations = const [],
    this.error,
  });

  ContactUsState copyWith({
    bool? isLoading,
    List<ContactUsLocation>? locations,
    String? error,
  }) {
    return ContactUsState(
      isLoading: isLoading ?? this.isLoading,
      locations: locations ?? this.locations,
      error: error,
    );
  }
}

class ContactUsNotifier extends StateNotifier<ContactUsState> {
  ContactUsNotifier() : super(const ContactUsState());

  Future<void> loadLocations() async {
    if (state.isLoading) return;

    state = state.copyWith(isLoading: true, error: null);

    final locations = await ContactUsService.fetchLocations();

    if (locations.isEmpty && state.locations.isEmpty) {
      state = state.copyWith(isLoading: false, error: 'no_data');
    } else {
      state = state.copyWith(
        isLoading: false,
        locations: locations.isNotEmpty ? locations : state.locations,
      );
    }
  }
}

final contactUsProvider =
    StateNotifierProvider.autoDispose<ContactUsNotifier, ContactUsState>(
      (ref) => ContactUsNotifier(),
    );

// ─── Contact Form Submission Provider ───────────────────────
class ContactFormState {
  final bool isSubmitting;
  final String? error;
  final String? successMessage;

  const ContactFormState({
    this.isSubmitting = false,
    this.error,
    this.successMessage,
  });

  ContactFormState copyWith({
    bool? isSubmitting,
    String? error,
    String? successMessage,
  }) {
    return ContactFormState(
      isSubmitting: isSubmitting ?? this.isSubmitting,
      error: error,
      successMessage: successMessage,
    );
  }
}

class ContactFormNotifier extends StateNotifier<ContactFormState> {
  ContactFormNotifier() : super(const ContactFormState());

  void reset() => state = const ContactFormState();

  Future<bool> submit(ContactUsRequest request) async {
    state = state.copyWith(
      isSubmitting: true,
      error: null,
      successMessage: null,
    );

    final response = await Apis.submitContactForm(request);

    if (response.success) {
      state = state.copyWith(
        isSubmitting: false,
        successMessage: response.message,
      );
      return true;
    }

    state = state.copyWith(
      isSubmitting: false,
      error: response.message.isNotEmpty ? response.message : 'unknown_error',
    );
    return false;
  }
}

final contactFormProvider =
    StateNotifierProvider.autoDispose<ContactFormNotifier, ContactFormState>(
      (ref) => ContactFormNotifier(),
    );
