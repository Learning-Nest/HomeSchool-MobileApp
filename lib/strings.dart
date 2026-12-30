/// All user-facing copy in one place (English only for MVP). Nothing here should be interpolated with
/// personal data beyond simple placeholders the caller fills in with `.replaceFirst`/string interpolation
/// at the call site; this file only holds the literal templates and labels.
class Str {
  const Str._();

  // ---- Common ----
  static const String appName = 'LearnNest';
  static const String ok = 'OK';
  static const String cancel = 'Cancel';
  static const String save = 'Save';
  static const String done = 'Done';
  static const String skip = 'Skip';
  static const String next = 'Next';
  static const String back = 'Back';
  static const String retry = 'Try again';
  static const String delete = 'Delete';
  static const String edit = 'Edit';
  static const String add = 'Add';
  static const String close = 'Close';
  static const String confirm = 'Confirm';
  static const String loading = 'Loading…';
  static const String today = 'Today';
  static const String tomorrow = 'Tomorrow';
  static const List<String> weekdaysShort = <String>['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const List<String> monthsShort = <String>[
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec', //
  ];

  // ---- Errors (generic, shown when a request fails) ----
  static const String errorLessonIncomplete = 'The lessons unlocked so far are not finished yet.';
  static const String errorNetwork = "Can't reach the server. Check your connection and try again.";
  static const String errorGeneric = 'Something went wrong. Please try again.';
  static const String errorOtpInvalid = "That code is wrong or has expired. Check it and try again, or resend.";
  static const String errorBadResponse = 'The server sent something unexpected. Please try again.';
  static const String errorSessionExpired = 'Your session ended. Please sign in again.';
  static const String errorConflict = 'This was changed somewhere else. Reloading the latest version.';
  static const String errorEmailTaken = 'That email is already registered. Try signing in instead.';
  static const String errorValidation = 'Please check the highlighted fields.';
  static const String errorPinAlreadySet =
      'A parent PIN is already set for this account. Enter it, or choose “Forgot PIN?” to set a new one.';
  static const String errorInvalidCredentials = 'Email or password is incorrect.';
  static const String errorRateLimited = 'Too many attempts. Please wait a few minutes and try again.';
  static const String errorDeliveryFailed = "We couldn't send that message. Please try again in a moment.";
  static const String emptyGeneric = 'Nothing here yet.';

  // ---- Auth ----
  static const String signupTitle = 'Create your account';
  static const String loginTitle = 'Welcome back';
  static const String fullNameLabel = 'Your full name';
  static const String emailLabel = 'Email';
  static const String passwordLabel = 'Password';
  static const String currentPasswordLabel = 'Current password';
  static const String familyNameLabel = 'Family name (optional)';
  static const String passwordHint = 'At least 10 characters';
  static const String signupCta = 'Create account';
  static const String loginCta = 'Sign in';
  static const String needAccount = "Don't have an account? Create one";
  static const String haveAccount = 'Already have an account? Sign in';
  static const String invalidEmail = 'Enter a valid email address';
  static const String invalidPassword = 'Password must be 10-128 characters';
  static const String invalidFullName = 'Enter your name';
  static const String signupWelcome = 'A few details, then we will set up your family.';

  // ---- Forgot password / temporary password ----
  static const String forgotPasswordCta = 'Forgot password?';
  static const String forgotPasswordTitle = 'Reset your password';
  static const String forgotPasswordIntro = "Enter your account email and we'll send you a temporary password.";
  static const String forgotPasswordSend = 'Email me a temporary password';
  static const String forgotPasswordSentTitle = 'Check your email';
  static const String forgotPasswordSentBody =
      'If that email has an account, a temporary password is on its way. It only works for a short time. '
      "Sign in with it and you'll be asked to choose a new password.";
  static const String backToSignIn = 'Back to sign in';
  static const String smsResetCta = 'Get a code by SMS instead';
  static const String smsResetIntro =
      'Enter your account email and the mobile number you verified for this account. We will text you a 6-digit code.';
  static const String smsResetSend = 'Text me a code';
  static const String smsResetCodeIntro =
      'If those details match an account, a code is on its way. No message? Check the number, or reset by email.';
  static const String smsResetConfirm = 'Set new password';
  static const String smsResetResend = 'Start again';
  static const String smsResetDoneTitle = 'Password changed';
  static const String smsResetDoneBody = 'Sign in with your new password. Your parent PIN has not changed.';
  static const String smsResetInvalidCode = 'Enter the 6-digit code';
  static const String changePasswordTitle = 'Choose a new password';
  static const String changePasswordIntro =
      'You signed in with a temporary password. Choose a new password to continue.';
  static const String temporaryPasswordLabel = 'Temporary password';
  static const String newPasswordLabel = 'New password';
  static const String confirmPasswordLabel = 'Confirm new password';
  static const String passwordsDoNotMatch = "The two passwords don't match";
  static const String passwordMustDiffer = 'Choose a password different from the temporary one';
  static const String changePasswordCta = 'Save new password';
  static const String errorTempPasswordWrong =
      'That temporary password is not correct or has expired. Go back to sign in and request a new one.';
  static const String signOut = 'Sign out';

  // ---- Guardian verification (DPDP) ----
  static const String guardianTitle = 'Verify you are a parent or guardian';
  static const String guardianIntro =
      'Indian law (the DPDP Act) requires us to verify a parent or guardian before we '
      'create a profile for a child under 18. This takes about a minute.';
  static const String guardianPhoneLabel = 'Mobile number';
  static const String guardianPhoneHint = 'We will text you a 6-digit code';
  static const String guardianSendCode = 'Send code';
  static const String guardianCodeLabel = 'Enter the 6-digit code';
  static const String guardianResend = 'Resend code';
  static const String guardianEmailCta = 'Email me a code instead';
  static const String guardianEmailHint = "We'll send the 6-digit code to the email address you signed up with.";
  static const String guardianCodeSentTo = 'Code sent to';
  static const String guardianInvalidPhone = 'Enter a valid mobile number';
  static const String guardianInvalidOtp = 'Enter the 6-digit code';
  static const String guardianDevCodeNotice = 'Dev/test build: the code was returned by the server, shown below.';

  /// DRAFT — placeholder guardian declaration text. NEEDS LEGAL REVIEW before this ships to production.
  /// It must match, word for word once approved, the notice whose version string comes from
  /// `GET /v1/config -> declaration_notice_version` (see RemoteConfig).
  static const String guardianDeclarationDraft =
      'DRAFT — pending legal review. I declare that I am the parent or lawful guardian of the child whose '
      'profile I am about to create, that I am at least 18 years old, and that I consent, on the child\'s '
      'behalf, to the collection and use of the child\'s personal data as described in our Privacy Notice, '
      'for the purpose of providing homeschooling activities, tracking learning progress, and related '
      'communications. I understand I can withdraw this consent at any time from Settings, which may limit '
      'or stop the service for this child.';
  static const String guardianDeclarationCheckbox = 'I have read and agree to the declaration above';
  static const String guardianDeclarationLegalNotice =
      '(placeholder copy — legal has not signed off on this text yet)';
  static const String guardianConfirmCta = 'Confirm and continue';
  static const String guardianSuccess = 'Thank you. You are verified as a guardian.';

  // ---- PIN ----
  static const String pinSetTitle = 'Set a parent PIN';
  static const String pinSetIntro = 'This PIN protects parent-only screens when your child is using the app.';
  static const String pinChangeTitle = 'Change parent PIN';
  static const String pinVerifyTitle = 'Enter your PIN';
  static const String pinLabel = 'PIN (4-6 digits)';
  static const String pinConfirmLabel = 'Confirm PIN';
  static const String pinMismatch = "PINs don't match";
  static const String pinInvalid = 'PIN must be 4 to 6 digits';
  static const String pinCurrentLabel = 'Current PIN';
  static const String pinWrong = 'Wrong PIN';
  static const String pinForgot = 'Forgot PIN?';
  static const String pinResetTitle = 'Reset your PIN';
  static const String pinResetIntro = 'Enter your account password and choose a new PIN.';
  static const String pinResetCta = 'Reset PIN';
  static const String pinSetCta = 'Set PIN';
  static const String pinLockedPrefix = 'Too many attempts. Try again in';

  static String pinAttemptsRemaining(int n) => n == 1 ? '1 attempt left' : '$n attempts left';

  static String pinLockedFor(String duration) => '$pinLockedPrefix $duration';

  // ---- Profiles / who's learning ----
  static const String whoIsLearning = "Who's learning today?";
  static const String parentTile = 'Parent';
  static const String addChild = 'Add a child';
  static const String editChild = 'Edit profile';
  static const String childNameLabel = "Child's first name or nickname";
  static const String birthYearLabel = 'Birth year (optional)';
  static const String levelLabel = 'Starting level';
  static const String interestsLabel = 'Interests';
  static const String goalsLabel = 'Goals (optional)';
  static const String deleteChildTitle = 'Delete this profile?';
  static const String deleteChildBody =
      'This removes the child\'s profile, plan and progress. This cannot be undone. Enter your PIN to confirm.';
  static const String deleteChildCta = 'Delete profile';
  static const String saveChanges = 'Save changes';
  static const String createProfile = 'Create profile';
  static const String staleProfile = 'This profile changed elsewhere. We reloaded the latest version — please review and save again.';

  // ---- Child home ----
  static String greeting(int dayPart, String name) {
    final List<String> greetings = <String>['Good morning', 'Good afternoon', 'Good evening'];
    return '${greetings[dayPart]}, $name!';
  }

  static const String todaysPlan = "Today's activities";
  static const String noActivitiesToday = 'Nothing planned for today. Ask a grown-up to add something!';
  static const String startActivity = 'Start';
  static const String continueActivity = 'Continue';
  static const String activityDone = 'Well done!';
  static const String backToParent = 'Switch profile';
  static const String daysLearnedThisWeek = 'days you learned this week';

  // ---- Player ----
  static const String hintButton = 'Hint';
  static const String grownUpHelped = 'A grown-up helped me';
  static const String stepOfLabel = 'Step';
  static const String playerExitTitle = 'Leave this activity?';
  static const String playerExitBody = 'Your answers so far will be saved. You can continue later.';
  static const String playerExitCta = 'Leave';
  static const String playerSubmit = 'Finish';
  static const String playerSubmitting = 'Sending…';
  static const String playerOfflineQueued = "No internet right now. We'll send this as soon as you're back online.";
  static const String captureDoneWithGrownUp = 'Do this with a grown-up, then tap Done.';
  static const String reflectionPrompt = 'How did that feel?';
  static const String timerStart = 'Start timer';
  static const String timerPause = 'Pause';
  static const String timerResume = 'Resume';
  static const String matchLeftHint = 'Tap one on the left, then its match on the right';
  static const String matchUndoHint = 'Tap a matched card to undo it';
  static const String sequenceHint = 'Hold the handle and drag, or use the arrows, to put them in order';
  static const String sequenceMoveUp = 'Move up';
  static const String sequenceMoveDown = 'Move down';
  static const String multiChoiceHint = 'Pick all the right answers';
  static const String numericInputHint = 'Type a number';
  static const String numericPlaceholder = 'Tap the numbers';
  static const String numberPadBackspace = 'Delete last digit';
  static const String shortTextHint = 'Type your answer';
  static const String resultTitle = 'Great work!';
  static const String resultStarsSoon = 'Your stars will come soon.';
  static const String resultReviewPending = 'A grown-up will look at this with you soon.';

  // ---- Right or wrong ----
  static const String checkCta = 'Check';
  static const String checkRight = 'Well done! That is right.';
  static const String checkWrong = 'Not quite. Try again!';
  static const String checkRevealed = 'The answer is:';

  // ---- Interactive scenes ----
  static const String sceneCountHint = 'Tap each one to count it';
  static const String sceneLearnHint = 'Tap a picture to find out about it!';
  static const String sceneLearnAll = 'You found them all! Great job!';
  static const String sceneLearnEmpty = 'What you tap shows up here.';
  static String sceneLearnFound(int found, int total) => '$found of $total';
  static const String sceneHowMany = 'How many are there?';
  static const String sceneTapOneHint = 'Tap the right one';
  static const String sceneSortHint = 'Drag each one into a group, or tap it and then tap the group';
  static const String sceneMatchHint = 'Tap one, then tap its match.';
  static const String sceneWordSearchHint = 'Tap the first letter of a word, then its last letter';
  static const String sceneTryAgain = 'Not there. Try again!';
  static const String sceneAllFound = 'You found them all!';
  static const String sceneShowMe = 'Show me where one starts';
  static const String sceneFound = 'Found';
  static const String sceneNotFound = 'Not found yet';
  static const String sceneOrderHint = 'Tap the cards in order, or drag them into the boxes';
  static const String sceneStoryAddHint = 'Tap the pictures to put them all together';
  static const String sceneStoryGroupsHint = 'Tap each one to count all the groups';
  static String sceneStoryTakeHint(int take) => 'Tap $take to take away';
  static const String readAloud = 'Read it to me';

  // ---- Parent: dashboard ----
  static const String dashboardTitle = 'Dashboard';
  static const String dashboardWeekProgress = 'This week';
  static const String dashboardActivities = 'Activities';
  static const String dashboardMinutes = 'Minutes';
  static const String dashboardNewSkills = 'New skills';
  static const String dashboardStreak = 'Day streak';
  static const String recommendedForChild = 'Recommended';
  static const String planTomorrow = 'Plan tomorrow';
  static const String viewFullProgress = 'View full progress';

  // ---- Parent: planner ----
  static const String plannerTitle = 'Planner';
  static const String plannerAddActivity = 'Add activity';
  static const String plannerReschedule = 'Reschedule';
  static const String plannerSkip = 'Mark as skipped';
  static const String plannerRemove = 'Remove from plan';
  static const String plannerEmptyDay = 'Nothing planned this day.';
  static const String plannerPickDate = 'Move to';
  static const String plannerOpenLibrary = 'Open the Activity library';
  static const String plannerEmptyWeek = 'Nothing is planned yet. Open the Activity library to add activities.';
  static const String plannerRemoveConfirmTitle = 'Remove from plan?';
  static const String plannerRemoveConfirmBody = 'This activity will be taken off the plan. You can add it again from the Activity library.';
  static const String plannerPrevWeek = 'Previous week';
  static const String plannerNextWeek = 'Next week';
  static const String plannerThisWeek = 'This week';
  static const String plannerCannotRemove = 'Already started or finished';

  static String planStatus(String status) {
    switch (status) {
      case 'in_progress':
        return 'Started';
      case 'completed':
        return 'Done';
      case 'skipped':
        return 'Skipped';
      default:
        return 'Planned';
    }
  }

  // ---- Parent: catalogue ----
  static const String catalogueTitle = 'Activity library';
  static const String catalogueSearchHint = 'Search activities';
  static const String catalogueFilterSubject = 'Subject';
  static const String catalogueFilterLevel = 'Level';
  static const String catalogueFilterInterest = 'Interest';
  static const String catalogueAllSubjects = 'All subjects';
  static const String catalogueAllLevels = 'All levels';
  static const String catalogueAllInterests = 'All interests';
  static const String catalogueAddToPlan = 'Add to plan';
  static const String catalogueLoadMore = 'Load more';
  static const String catalogueNoResults = 'No activities match your filters.';
  static const String planAddSheetTitle = 'Add to plan';
  static const String planAddFor = 'Who is it for?';
  static const String planAddDay = 'Which day?';
  static const String planAddConfirm = 'Add to plan';
  static const String planViewPlanner = 'View planner';
  static const String libraryNew = 'New';
  static const String libraryNoResults = 'No activities found for this subject at this level yet.';
  static const String libraryLoadFailedSubjects = "Couldn't load the subjects. Pull down to try again.";

  static String libraryHeader(String childName, String? level) =>
      level == null ? 'For $childName · all levels' : 'For $childName · level $level';

  static String libraryNoLevel(String childName) =>
      "$childName has no level set yet, so activities from every level are shown. Set a level in $childName's profile to narrow them.";

  static const String librarySubjectLabel = 'Subject';
  static const String librarySubjectHint = 'Choose a subject';
  static String libraryPickSubject(String childName) => 'Pick a subject to see the activities for $childName.';

  static String libraryPlanned(String dayLabel) => 'Planned $dayLabel';

  static String planAddForChild(String childName) => 'For $childName';

  static const String planAddFailed = "Couldn't add that activity. Please try again.";
  static const String planNoChild = 'Add a child profile first, then you can plan activities.';

  static String planAdded(String title, String childName, String dayLabel) =>
      'Added "$title" for $childName on $dayLabel';

  // ---- Parent: progress / mastery ----
  static const String progressTitle = 'Progress';
  static const String masteryEmerging = 'Emerging';
  static const String masteryDeveloping = 'Developing';
  static const String masterySecure = 'Secure';
  static const String needsRevisit = 'Needs revisit';
  static const String addObservation = 'Add observation';
  static const String observationRatingLabel = 'How did they do?';
  static const String observationNoteLabel = 'Note (optional)';
  static const String ratingTrying = 'Trying';
  static const String ratingWithHelp = 'With help';
  static const String ratingIndependent = 'Independent';
  static const String baselineChecklistTitle = 'Starting checklist';
  static const String baselineChecklistIntro = 'Rate what your child can already do, so we start at the right level.';
  static const String addMoreSkills = 'Add more skills';
  static const String switchProfile = 'Switch profile';
  static const String noNewSkillsToAdd = "That's everything at this level for now \u2014 new skills will show up here after an app update.";

  // ---- Parent: reviews ----
  static const String reviewsTitle = 'Needs your review';
  static const String reviewsEmpty = "You're all caught up. Nothing needs review right now.";
  static const String reviewsIntro = 'Rate how your child did on the steps a grown-up needs to check.';
  static const String reviewSubmit = 'Save review';

  // ---- Parent: plan and billing ----
  static const String billingTitle = 'Plan and billing';
  static const String billingNoAutoRenew =
      'Plans are paid once and never renew by themselves. Buying early adds the time to what you have left.';
  static const String billingFooter =
      'Payments are handled by Google Play. One plan covers up to 4 children. If your plan ends, past work and '
      'results stay available.';
  static const String billingBuy = 'Buy';
  static const String billingStartTrial = 'Verify mobile number';
  static String billingTrialOffer(int days) => 'Verify your mobile number by text message to start a $days-day free trial.';
  static String billingEndsOn(String date) => 'Ends: $date';
  static String billingPlanName(int months) {
    if (months == 0) return 'Plan';
    return months == 1 ? '1 month' : '$months months';
  }

  static String billingSummary(String state, int? daysLeft) {
    final String left = daysLeft == null ? '' : (daysLeft == 1 ? '1 day left' : '$daysLeft days left');
    switch (state) {
      case 'trial':
        return 'Free trial: $left';
      case 'comp':
        return 'Free access: $left';
      case 'active':
        return 'Plan active: $left';
      case 'grace':
        return 'Your plan has ended. Renew within a few days to avoid a pause.';
      default:
        return 'New activities are paused. Choose a plan to continue.';
    }
  }

  static String billingNotice(String notice) {
    switch (notice) {
      case 'pending':
        return 'Your payment is pending. The plan starts once Google Play confirms it.';
      case 'done':
        return 'Thank you. Your plan is updated.';
      case 'failed':
        return 'The purchase did not go through. You have not been charged twice; please try again.';
      default:
        return 'Plans cannot be loaded from Google Play right now.';
    }
  }

  // ---- Parent: settings ----
  static const String settingsTitle = 'Settings';
  static const String settingsConsents = 'Privacy and consent';
  static const String settingsChangePin = 'Change PIN';
  static const String settingsSignOut = 'Sign out';
  static const String settingsAppVersion = 'App version';
  static const String settingsEnvironment = 'Environment';
  static const String settingsDeleteChild = 'Delete a child profile';
  static const String settingsAppearance = 'Appearance';
  static const String settingsTheme = 'App theme (parent screens)';
  static const String themeTitle = 'Choose a theme';
  static const String themeChooseKid = 'Pick your favourite look!';
  static const String themeChooseParent = 'Pick the look for parent screens';
  static const String themeButtonTooltip = 'Change theme';

  static String themeCurrent(String name) => 'Theme: $name';
  static const String consentMediaCapture = 'Photos and audio in activities';
  static const String consentAiPersonalization = 'Personalised recommendations';
  static const String consentProductAnalytics = 'Product analytics';
  static const String signOutConfirmTitle = 'Sign out?';
  static const String signOutConfirmBody = "You'll need your email and password to sign in again.";

  // ---- Textbooks ----
  static const String textbooksTitle = 'Textbooks';
  static const String textbooksIntro =
      'Choose the textbook your child follows. Activities then appear in the order of its lessons, and you open the next lesson when your child is ready.';
  static const String textbooksNone = 'No textbook chosen yet.';
  static const String textbooksAdd = 'Add a textbook';
  static const String textbooksBoard = 'Board';
  static const String textbooksPickBoard = 'Choose a board';
  static const String textbooksNoBooks = 'There are no textbooks for this board yet.';
  static const String textbooksOpen = 'See lessons';
  static const String textbooksLeave = 'Stop using this textbook';
  static const String textbooksLeaveTitle = 'Stop using this textbook?';
  static const String textbooksLeaveBody =
      'Your child will go back to seeing activities that are not tied to a textbook. Their finished activities are kept.';
  static const String textbooksAdded = 'Textbook added.';
  static const String lessonLocked = 'Not opened yet';
  static const String lessonOpen = 'In progress';
  static const String lessonComplete = 'Finished';
  static const String lessonNoActivities = 'No activities in this lesson yet.';
  static const String unlockNextCta = 'Add the next lesson';
  static const String unlockNextDone = 'All lessons are open.';
  static const String unlockEarlyTitle = 'Open the next lesson anyway?';
  static const String unlockEarlyBody =
      'Some activities in the open lessons are not finished yet. Open the next lesson anyway, for example because you taught it yourself?';
  static const String unlockEarlyCta = 'Open it anyway';
  static const String upNextTitle = 'Up next';
  static const String openBookTooltip = 'Textbooks';

  static String classLabel(String grade) => 'Class $grade';
  static String lessonsProgress(int done, int total) => '$done of $total lessons finished';
  static String lessonNumber(int position) => 'Lesson $position';
  static String scoreLabel(double score) => 'Best score ${(score * 100).round()}%';
  static String passScoreNote(double pass) => 'An activity counts as finished when it is done with a score of ${(pass * 100).round()}% or more.';

  // ---- Daily activities chosen by LearnNest ----
  static const String childBoardLabel = 'Board';
  static const String childGradeLabel = 'Class';
  static const String childBoardAndClass = 'Choose both the board and the class, or neither.';
  static const String childStandardHelp =
      'LearnNest picks your child\'s daily activities from the textbooks of this board and class.';
  static const String managedByLearnNest = 'LearnNest chooses your child\'s activities every day.';
  static const String managedByLearnNestBody =
      'You can see what was released, skip an activity when needed, and grade the ones that need a grown-up.';
  // Shown in parent and child mode alike, so no prices and no buy wording.
  static const String errorSubscriptionRequired = 'New activities are paused. A parent can check the plan in Settings.';
  static const String errorChildLimit = 'Your plan covers up to 4 children.';
  static const String errorPurchaseInvalid = 'This purchase could not be verified for this account.';
  static const String errorBillingUnavailable = 'Payments cannot be checked right now. Please try again later.';
  static const String errorPlanManaged = 'LearnNest chooses the daily activities, so they cannot be planned by hand.';
  static const String fromEarlier = 'From earlier';
  static const String practiceTag = 'Practice';
  static const String setStandardFirst = 'Choose the board and class in the child\'s profile so LearnNest can pick activities.';
  static const String dailyPauseTitle = 'Pause new activities';
  static const String dailyPauseBody = 'No new activities are released until the date you choose. What is already planned stays.';
  static const String releaseMoreTitle = 'Give new activities now';
  static String releaseMoreBody(String name) => 'One more set for $name today. The switch turns off by itself.';
  static String releaseMoreDone(int n, String name) =>
      n == 1 ? '1 new activity is ready for $name.' : '$n new activities are ready for $name.';
  static const String releaseMoreFailed = 'Could not confirm it. Check the plan before trying again.';

  /// Why the switch gave nothing, worded for the parent.
  static String releaseMoreRefused(String? reason, String name) {
    switch (reason) {
      case 'paused':
        return 'New activities are paused for $name. Resume them first.';
      case 'too_many_open':
        return '$name has too many unfinished activities. Finish or skip some first.';
      case 'no_content':
        return 'There are no new activities left for $name yet.';
      case 'no_books':
        return 'Choose the class in the profile of $name first.';
      case 'subscription_required':
        return 'New activities need an active subscription.';
      default:
        return errorGeneric;
    }
  }

  static const String dailyPauseUntil = 'Pause until';
  static const String dailyResume = 'Resume now';
  static String dailyPausedUntil(String date) => 'Paused until $date';
  static String dailyProgress(int done, int total) => 'Today: $done of $total done';
  static String dailyMoreNeeded(int n) =>
      n == 1 ? 'Finish 1 more to unlock new activities.' : 'Finish $n more to unlock new activities.';
  static const String dailyUnlocked = 'Well done! New activities arrive with the next release.';
  static const String dailyAllDone = 'Well done! You finished today\'s activities.';
  static const String dailyAllDoneMore = 'Well done! You finished today\'s activities. You can try more below.';
  static String dailyUnlockedLeft(int n) => n == 1 ? 'Well done! 1 still to finish.' : 'Well done! $n still to finish.';
  static const String allDoneToday = 'All done for today! Come back tomorrow for more.';
  static const String moreToTryTitle = 'More to try';
  static const String moreBelow = 'More below';

  static String dailyReason(String reason) {
    switch (reason) {
      case 'subscription_required':
        return 'New activities are paused. Ask a parent.';
      case 'below_threshold':
        return 'Finish the activities you have to unlock new ones.';
      case 'too_many_open':
        return 'You have lots waiting. Finish a few, then new ones will come.';
      case 'no_content':
        return 'There is nothing new right now. Check back soon!';
      case 'paused':
        return 'New activities are paused for now. Enjoy your break!';
      case 'not_a_school_day':
        return 'No new activities today. See you on the next school day!';
      case 'no_books':
        return 'Ask a grown-up to choose your class so we can find your activities.';
      default:
        return noActivitiesToday;
    }
  }

  // ---- Results and practice ----
  static const String resultsTitle = 'Results';
  static const String resultsSkillsTab = 'Skills';
  static const String resultsResultsTab = 'Results';
  static const String myResults = 'My results';
  static const String resultsViewBy = 'View by';
  static const String resultsBySubject = 'Subject';
  static const String resultsBySubjectWeek = 'Subject + week';
  static const String resultsByWeek = 'Week';
  static const String resultsByMonth = 'Month';
  static const String resultsByLesson = 'Lesson';
  static const String resultsBySkill = 'Skill';
  static const String resultsEmpty = 'No finished activities yet. Results show up here after the first one.';
  static const String resultsEmptyKid = 'Finish an activity and your stars will show up here!';
  static const String resultsLast8Weeks = 'Last 8 weeks';
  static const String resultsNoScore = 'Not scored';
  static const String resultsOther = 'Other';
  static const String resultsAttempts = 'Attempts';
  static const String resultsFirst = 'First';
  static const String resultsLatest = 'Latest';
  static const String resultsBest = 'Best';
  static const String resultsNeedsAttention = 'Needs practice';
  static const String resultsWaitingReview = 'Waiting for review';
  static const String resultsPassed = 'Done well';
  static const String resultsAttempted = 'Keep practising';
  static const String resultsUnscored = 'Done';
  static const String resultsNoActivities = 'No activities here.';
  static const String resultsAttemptsTitle = 'Attempts';
  static const String resultsAttemptTitle = 'How it went';
  static const String resultsYourAnswer = 'Your answer';
  static const String resultsChildAnswer = 'Answer';
  static const String resultsCorrectAnswer = 'Correct answer';
  static const String resultsRight = 'Right';
  static const String resultsWrong = 'Not yet';
  static const String resultsGradeThis = 'Waiting for a grown-up to grade';
  static const String resultsReviewedScore = 'With the grown-up\'s grading';
  static const String resultsAutoScore = 'Scored by the app';
  static const String resultsOnlyAttention = 'Show only what needs practice';
  static const String practiceAgain = 'Practise again';
  static const String practiceSelected = 'Practise selected';
  static const String practiceNeedsAttention = 'Practise what needs work';
  static const String practiceTitle = 'Add to the plan for practice';
  static const String practiceWhen = 'Which day?';
  static const String practiceAddCta = 'Add to the plan';
  static const String practiceNothingToAdd = 'Nothing was added.';
  static const String practiceSuggestions = 'Worth practising';
  static String practiceAdded(int n) => n == 1 ? 'Added 1 activity to the plan.' : 'Added $n activities to the plan.';
  static const String practiceViewToday = 'See today';

  static String practiceSkipReason(String reason) {
    switch (reason) {
      case 'cooldown':
        return 'finished too recently, try again tomorrow';
      case 'already_open':
        return 'already in the plan';
      case 'cap_reached':
        return 'too much practice waiting already';
      case 'daily_limit':
        return 'enough practice for today';
      case 'not_published':
        return 'no longer available';
      default:
        return 'cannot be practised';
    }
  }

  static String suggestionReason(String reason) {
    switch (reason) {
      case 'weak_skill':
        return 'Builds a skill that needs work';
      case 'same_lesson':
        return 'Same lesson';
      default:
        return 'Scored below the pass mark';
    }
  }

  static String scorePercent(double score) => '${(score * 100).round()}%';
  static String weekOf(String range) => 'Week of $range';
  static String activitiesCount(int n) => n == 1 ? '1 activity' : '$n activities';
  static String attemptsCount(int n) => n == 1 ? '1 try' : '$n tries';
  static String minutesLabel(int n) => '$n min';
  static String starsLabel(int n) => n == 1 ? '1 star' : '$n stars';
  static String trendLabel(String? trend) {
    switch (trend) {
      case 'up':
        return 'Better than before';
      case 'down':
        return 'Lower than before';
      case 'flat':
        return 'About the same';
      default:
        return '';
    }
  }

  // ---- Update gate ----
  static const String updateRequiredTitle = 'Update required';
  static const String updateRequiredBody =
      'A new version of LearnNest is required to continue. Please update from the Play Store.';
}
