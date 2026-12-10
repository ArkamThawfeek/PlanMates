/// Form validators used by every input in the app.
class Validators {
  Validators._();

  static final _emailRegex = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');

  static String? name(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Please enter your name';
    if (v.length < 2) return 'Name must be at least 2 characters';
    if (v.length > 40) return 'Name must be 40 characters or less';
    return null;
  }

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Please enter your email address';
    if (!_emailRegex.hasMatch(v)) return 'Please enter a valid email address';
    return null;
  }

  static String? signInPassword(String? value) {
    if (value == null || value.isEmpty) return 'Please enter your password';
    return null;
  }

  static String? newPassword(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Please create a password';
    if (v.length < 8) return 'Use at least 8 characters';
    if (!RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'\d').hasMatch(v)) {
      return 'Use both letters and numbers';
    }
    return null;
  }

  static String? Function(String?) confirmPassword(String Function() original) {
    return (value) {
      if (value == null || value.isEmpty) return 'Please confirm your password';
      if (value != original()) return 'Passwords do not match';
      return null;
    };
  }

  static String? planTitle(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Give your plan a name';
    if (v.length < 3) return 'Plan name must be at least 3 characters';
    if (v.length > 50) return 'Plan name must be 50 characters or less';
    return null;
  }

  static String? description(String? value) {
    final v = value?.trim() ?? '';
    if (v.length > 300) return 'Description must be 300 characters or less';
    return null;
  }

  static String? location(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Add a location';
    if (v.length > 80) return 'Location must be 80 characters or less';
    return null;
  }

  static String? budget(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null; // optional
    final n = double.tryParse(v);
    if (n == null) return 'Enter a valid amount';
    if (n < 0) return 'Budget cannot be negative';
    if (n > 1000000) return 'That budget looks too high';
    return null;
  }

  static String? groupSize(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter a group size';
    final n = int.tryParse(v);
    if (n == null) return 'Enter a whole number';
    if (n < 2) return 'At least 2 people';
    if (n > 50) return 'Maximum 50 people';
    return null;
  }

  static String? inviteCode(String? value) {
    final v = value?.trim().toUpperCase() ?? '';
    if (v.isEmpty) return 'Enter an invite code';
    if (!RegExp(r'^[A-Z0-9]{6}$').hasMatch(v)) {
      return 'Codes are 6 letters or numbers';
    }
    return null;
  }

  static String? idea(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Describe your idea';
    if (v.length < 3) return 'Idea must be at least 3 characters';
    if (v.length > 40) return 'Idea must be 40 characters or less';
    return null;
  }
}
