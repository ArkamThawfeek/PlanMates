import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../widgets/gradient_button.dart';

// ---------------------------------------------------------------------------
// DETAILS TO BE CONFIRMED BY THE APP OWNER (ARKAM)
//
// Replace each value in [square brackets] with the real details before the
// app is released. They are used in the terms text below.
// ---------------------------------------------------------------------------
const String termsOwnerName = '[OWNER NAME – to be confirmed]';
const String termsContactEmail = '[CONTACT EMAIL – to be confirmed]';
const String termsLastUpdated = '[DATE – to be confirmed]';
const String termsGoverningLaw = '[COUNTRY / JURISDICTION – to be confirmed]';
const String termsPrivacyPolicy = '[PRIVACY POLICY LINK – to be provided]';

/// Shows the full Terms and Conditions in a bottom sheet.
///
/// Returns `true` when the user taps "I agree", otherwise `null`.
Future<bool?> showTermsSheet(BuildContext context) {
  return showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    builder: (sheet) => ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Text('Terms and Conditions', style: AppText.h2),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Text(
                'Please read these terms before creating your account.',
                style: AppText.body,
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Text(
                'Last updated: $termsLastUpdated',
                style: TextStyle(fontSize: 11, color: AppColors.muted),
              ),
            ),
            // Scrollable list of sections (with a scrollbar for long text).
            Flexible(
              child: Scrollbar(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    for (final section in termsSections)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(section.title, style: AppText.title),
                            const SizedBox(height: 4),
                            Text(
                              section.text,
                              style: AppText.body.copyWith(
                                fontSize: 12.5,
                                height: 1.5,
                                color: AppColors.label,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1, color: AppColors.divider),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              child: GradientButton(
                label: 'I agree',
                onPressed: () => Navigator.pop(sheet, true),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// One section of the terms: a heading and its text.
class TermsSection {
  const TermsSection(this.title, this.text);
  final String title;
  final String text;
}

/// All sections of the PlanMates Terms and Conditions.
///
/// Each section only describes what the app really does. Review the
/// final wording with the app owner (and a legal adviser) before release.
const List<TermsSection> termsSections = [
  TermsSection(
    '1. Acceptance of terms',
    'PlanMates is provided by $termsOwnerName. By creating a PlanMates '
        'account or using the app, you agree to these Terms and Conditions. '
        'If you do not agree, please do not create an account or use the app.',
  ),
  TermsSection(
    '2. Your account',
    'To register you give your full name, an email address and a password. '
        'Please give accurate information and keep your password secret. You '
        'are responsible for everything that is done with your account. If you '
        'forget your password, you can ask for a reset link to be sent to your '
        'email address. "Remember me" keeps you signed in on your device, so '
        'sign out when you use a shared device. You can change your name in '
        'Profile; your email address cannot be changed in the app.',
  ),
  TermsSection(
    '3. Using PlanMates',
    'PlanMates helps friends organise outings together. You can create a '
        'plan with a title, category, cover picture, description, date and '
        'time, location, estimated budget and maximum number of participants, '
        'and choose whether it is public or private. You can invite friends '
        'with an invite code, WhatsApp, email or your phone\'s share menu, '
        'offer up to three dates for the group to vote on, and add and vote '
        'on activity ideas.',
  ),
  TermsSection(
    '4. Organisers and members',
    'The person who creates a plan is its organiser. The organiser can edit, '
        'confirm, cancel, complete or delete the plan and can remove members. '
        'Members can vote, add ideas and leave a plan at any time. Voting '
        'results help the group choose a date, but the organiser makes the '
        'final decision and may change the plan. PlanMates does not organise, '
        'run or pay for any outing, and does not handle payments. The budget '
        'shown in a plan is only an estimate entered by the organiser.',
  ),
  TermsSection(
    '5. Your content',
    'You are responsible for the information you add to PlanMates, such as '
        'plan titles, descriptions, locations, ideas and your name. Do not add '
        'content that is illegal, offensive, threatening, misleading or that '
        'harms or harasses other people, or that you do not have the right to '
        'share. Only invite people by email if you have a good reason to '
        'contact them.',
  ),
  TermsSection(
    '6. Who can see your information',
    'Your name is shown to the other members of the plans you create or join. '
        'The details of a plan, including the names of its organiser and '
        'members and any email addresses added as invites, can be seen by its '
        'members and by any signed-in user who opens the plan, for example '
        'with its invite code. Public plans are listed on Explore, where any '
        'signed-in user can see and join them. Do not put private or sensitive '
        'information in a plan.',
  ),
  TermsSection(
    '7. Acceptable use',
    'Do not try to access another person\'s account, create fake accounts, '
        'send unwanted invites, interfere with the app or its services, or use '
        'PlanMates for anything illegal or for advertising and spam.',
  ),
  TermsSection(
    '8. Data storage',
    'PlanMates uses Google Firebase services. Firebase Authentication is '
        'used for your email and password sign-in. Cloud Firestore stores your '
        'profile (name, email address and the date you joined) and the plans '
        'you create or join. A copy of your plans and some settings, such as '
        'your remembered email address, are also saved on your device so the '
        'app can work offline. Signing out removes the saved plans and profile '
        'from the device. For more information about how your personal '
        'information is handled, please read the Privacy Policy: '
        '$termsPrivacyPolicy.',
  ),
  TermsSection(
    '9. Account access and termination',
    'You can stop using PlanMates and sign out at any time. The app does not '
        'currently have an option to delete your account; to ask for your '
        'account to be deleted, contact $termsContactEmail. Accounts or content '
        'that break these terms may be suspended or removed.',
  ),
  TermsSection(
    '10. Availability and limitations',
    'Creating an account, signing in and resetting your password need an '
        'internet connection. Changes you make while offline are saved on '
        'your device and sent when you are back online. Notifications are only '
        'shown inside the app (the bell on the Home screen); PlanMates does '
        'not send push notifications. The app depends on internet access and '
        'on third-party services such as Firebase, so it may sometimes be '
        'unavailable or not work as expected. PlanMates is provided "as is", '
        'without any promise that it will always be available or free of '
        'errors.',
  ),
  TermsSection(
    '11. Safety and responsibility',
    'You are responsible for your own safety and decisions when you take part '
        'in an outing or meet other people. Always check the plan details '
        'yourself. To the extent allowed by law, $termsOwnerName is not '
        'responsible for events, costs, losses or anything else that happens '
        'during an outing.',
  ),
  TermsSection(
    '12. Changes to these terms',
    'These terms may be updated from time to time. The latest version will be '
        'shown in the app, with the date it was last updated at the top. If '
        'you keep using PlanMates after a change, you accept the updated terms.',
  ),
  TermsSection(
    '13. Governing law',
    'These terms are governed by the laws of $termsGoverningLaw.',
  ),
  TermsSection(
    '14. Contact',
    'If you have any questions about these terms, contact $termsOwnerName at '
        '$termsContactEmail.',
  ),
];
