// Form checks for the booking form.
// The API checks the same rules again: the server must never trust the app alone.
// Each function returns an error message, or null when the value is fine.

String? validateName(String? value) {
  final name = value?.trim() ?? '';
  if (name.isEmpty) return 'Please enter your name';
  if (name.length > 100) return 'Name must be 100 characters or fewer';
  return null;
}

String? validatePhone(String? value) {
  final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
  if (digits.length < 9 || digits.length > 15) return 'Please enter a valid phone number';
  return null;
}

String? validateEmailOrIc(String? value) {
  final text = value?.trim() ?? '';
  final isEmail = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text);
  final isIc = RegExp(r'^\d{12}$').hasMatch(text.replaceAll('-', ''));
  if (!isEmail && !isIc) return 'Please enter an email or a 12-digit IC number';
  return null;
}
