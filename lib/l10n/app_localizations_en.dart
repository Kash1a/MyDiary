// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'My Diary';

  @override
  String widgetEntryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count diary entries',
      one: '1 diary entry',
    );
    return '$_temp0';
  }

  @override
  String get widgetNewEntry => '+ New entry';

  @override
  String get welcome => 'Welcome to My Diary';

  @override
  String get welcomeSubtitle => 'An offline diary inspired by Your Name.';

  @override
  String get continueLabel => 'Continue';

  @override
  String get doneLabel => 'Done';

  @override
  String get saveLabel => 'Save';

  @override
  String get settings => 'Settings';

  @override
  String get profile => 'Profile';

  @override
  String get appearance => 'Appearance';

  @override
  String get themeTaki => 'Sky';

  @override
  String get themeMitsuha => 'Coral';

  @override
  String get themeCustom => 'Custom';

  @override
  String get background => 'Background';

  @override
  String get backgroundPreview => 'Preview';

  @override
  String get backgroundDefault => 'Theme default';

  @override
  String get backgroundSolid => 'Soft color';

  @override
  String get backgroundGradient => 'Gradient';

  @override
  String get backgroundImage => 'Gallery image';

  @override
  String get chooseBackgroundImage => 'Choose image';

  @override
  String get backgroundOverlay => 'Overlay opacity';

  @override
  String get resetBackground => 'Reset background';

  @override
  String get gradientColorStart => 'Color 1';

  @override
  String get gradientColorEnd => 'Color 2';

  @override
  String get gradientSwap => 'Swap colors';

  @override
  String get backgroundImageError => 'Unable to select image';

  @override
  String get photoPickError => 'Could not add photo';

  @override
  String get storageQuotaError =>
      'Browser storage is full. Try a smaller photo.';

  @override
  String get weatherNone => 'None';

  @override
  String get gpsFetching => 'Getting location…';

  @override
  String get gpsDisabled => 'Location services are off';

  @override
  String get gpsPermissionDenied => 'Location permission denied';

  @override
  String get gpsTimeout => 'Could not get GPS in time';

  @override
  String get gpsUnavailable => 'Could not get location';

  @override
  String get weatherFetchFailed => 'Could not fetch weather';

  @override
  String get refreshGps => 'Update GPS';

  @override
  String get weatherLabel => 'Weather';

  @override
  String get weatherPartlyCloudy => 'Partly cloudy';

  @override
  String get weatherOvercast => 'Overcast';

  @override
  String get weatherDrizzle => 'Drizzle';

  @override
  String get weatherHeavyRain => 'Heavy rain';

  @override
  String get weatherThunderstorm => 'Thunderstorm';

  @override
  String get weatherSleet => 'Sleet';

  @override
  String get weatherHot => 'Hot';

  @override
  String get weatherCold => 'Cold';

  @override
  String get weatherClearNight => 'Clear night';

  @override
  String get weatherCloudyNight => 'Cloudy night';

  @override
  String get weatherSunny => 'Sunny / Clear';

  @override
  String get weatherCloudy => 'Cloudy';

  @override
  String get weatherWindy => 'Windy';

  @override
  String get weatherRainy => 'Rainy';

  @override
  String get weatherSnowy => 'Snowy';

  @override
  String get weatherFoggy => 'Foggy';

  @override
  String get weatherFromGps => 'From GPS';

  @override
  String get weatherEdit => 'Edit weather';

  @override
  String get darkMode => 'Dark mode';

  @override
  String get language => 'Language';

  @override
  String get nameLabel => 'Name';

  @override
  String get gallery => 'Gallery';

  @override
  String get camera => 'Camera';

  @override
  String get banner => 'Banner';

  @override
  String get bannerPicked => 'Banner selected';

  @override
  String get weatherAuto => 'Automatic weather';

  @override
  String get weatherAutoSub => 'Use GPS to fill weather automatically';

  @override
  String get locationDetailed => 'Detailed address';

  @override
  String get pin => 'PIN';

  @override
  String get backup => 'Backup';

  @override
  String get about => 'About';

  @override
  String get aboutSub => 'Version 1.0.0';

  @override
  String get addTopic => 'Add topic';

  @override
  String get security => 'Security';

  @override
  String get searchTopics => 'Search topics...';

  @override
  String get noTopics => 'No topics yet';

  @override
  String get langVi => 'Tiếng Việt';

  @override
  String get langEn => 'English';

  @override
  String get langJa => '日本語';

  @override
  String get tabEntries => 'Entries';

  @override
  String get tabCalendar => 'Calendar';

  @override
  String get tabDiary => 'Diary';

  @override
  String get newDiary => 'New diary';

  @override
  String get newMemory => 'New Memory';

  @override
  String get editDiary => 'Edit';

  @override
  String get untitled => '(no title)';

  @override
  String get closeLabel => 'Close';

  @override
  String get moreLabel => 'More';

  @override
  String get editLabel => 'Edit';

  @override
  String get deleteLabel => 'Delete';

  @override
  String get cancelLabel => 'Cancel';

  @override
  String get bookmarkLabel => 'Bookmark';

  @override
  String get savedLabel => 'Saved';

  @override
  String get bookmarkSaved => 'Memory saved';

  @override
  String get bookmarkRemoved => 'Removed from saved';

  @override
  String get noBookmarksYet => 'No saved memories yet';

  @override
  String get previousEntry => 'Previous';

  @override
  String get nextEntry => 'Next';

  @override
  String get moodLabel => 'Mood';

  @override
  String get locationLabel => 'Location';

  @override
  String get tagsLabel => 'Tags';

  @override
  String get tagMatchAll => 'Match all';

  @override
  String get tagMatchAny => 'Match any';

  @override
  String get titleHint => 'Title';

  @override
  String get emptyContent => 'Content is empty';

  @override
  String get deleteDiaryConfirm => 'Delete this diary?';

  @override
  String get searchLabel => 'Search';

  @override
  String get searchHint => 'Search entries...';

  @override
  String get topicLabel => 'Topic';

  @override
  String get favoriteLabel => 'Favorite';

  @override
  String get textBlock => 'Text';

  @override
  String get photoBlock => 'Photo';

  @override
  String get bodyHint => 'Write here...';

  @override
  String get noDiaryYet => 'No diary entries yet';

  @override
  String get diaryLoadError => 'Unable to load diary entries';

  @override
  String get diaryTopicLoadError => 'Unable to load a diary topic';

  @override
  String get noDiaryOnDay => 'No diary on this day';

  @override
  String get pickADay => 'Pick a day';

  @override
  String get noContent => '(no content)';

  @override
  String get diarySection => 'Diary';

  @override
  String get recentSearch => 'Recent searches';

  @override
  String get renameLabel => 'Rename';

  @override
  String get clearAllLabel => 'Clear all';

  @override
  String get renameTagTitle => 'Rename tag';

  @override
  String get deleteTagConfirm => 'Delete this tag from all entries?';

  @override
  String get deleteNotebookConfirm =>
      'Deleting this notebook also deletes all entries inside it.';

  @override
  String get searchPrompt => 'Type a keyword to search';

  @override
  String get noResults => 'No results';

  @override
  String get okLabel => 'OK';

  @override
  String get customMoodTitle => 'Custom mood';

  @override
  String get customMoodHint => 'Label';

  @override
  String get editLocation => 'Edit location';

  @override
  String get locationOff => 'Off';

  @override
  String get locationOn => 'On';

  @override
  String get useCurrentLocation => 'Use current location';

  @override
  String get moodVeryHappy => 'Very happy';

  @override
  String get moodHappy => 'Happy';

  @override
  String get moodNeutral => 'Neutral';

  @override
  String get moodUnhappy => 'Unhappy';

  @override
  String get moodVeryUnhappy => 'Very unhappy';

  @override
  String get moodCustom => 'Custom';

  @override
  String get topicDiary => 'Diary';

  @override
  String get reduceMotion => 'Reduce motion';

  @override
  String get reduceMotionSub => 'Accessibility · Calendar';

  @override
  String get exportLabel => 'Export';

  @override
  String get importLabel => 'Import';

  @override
  String get importOriginal => 'Import from original MyDiary';

  @override
  String get warningLabel => 'Warning';

  @override
  String get passkeyLabel => 'Passkey';

  @override
  String get passkeyRegister => 'Register a passkey';

  @override
  String get passkeyRemove => 'Remove passkey from the app';

  @override
  String get registerLabel => 'Register';

  @override
  String get installLabel => 'Install';

  @override
  String get photoOverview => 'Photos';

  @override
  String get pinTitle => 'PIN';

  @override
  String get brandedTitleSpaced => 'M Y  D I A R Y';

  @override
  String get topicsMenu => 'Topics and menu';

  @override
  String get clearDayFilter => 'Show all entries';

  @override
  String get pickAnotherDay => 'Pick another day';

  @override
  String get noPhotos => 'No photos yet';

  @override
  String get discardDraft => 'Discard draft';

  @override
  String get securityAndData => 'Security & data';

  @override
  String get applyLabel => 'Apply';

  @override
  String get hueLabel => 'Hue';

  @override
  String get saturationLabel => 'Saturation';

  @override
  String get lightnessLabel => 'Lightness';

  @override
  String get screenshotProtect => 'Block screenshots';

  @override
  String get discardChangesTitle => 'Discard unsaved changes?';

  @override
  String get discardChangesMessage =>
      'Unsaved changes will be lost if you discard them.';

  @override
  String get discardChangesAction => 'Discard changes';

  @override
  String get continueWriting => 'Continue writing';

  @override
  String get saveDraftTitle => 'Save draft?';

  @override
  String get saveDraftMessage =>
      'You can save it to continue later, or discard this change.';

  @override
  String get saveDraftAction => 'Save draft';

  @override
  String get saveDraftSaved => 'Draft saved';

  @override
  String get unencryptedBackupWarning =>
      'This backup is not encrypted; anyone with the file can read its data.';

  @override
  String get sensitiveLocationWarning =>
      ' The data includes a detailed address or coordinates.';

  @override
  String get incorrectPin => 'Incorrect PIN';

  @override
  String get createPin => 'Create PIN';

  @override
  String get changePin => 'Change PIN';

  @override
  String get removePin => 'Remove PIN';

  @override
  String get pinNotSet => 'No PIN is currently set';

  @override
  String get pinAlreadySet => 'A PIN is already set';

  @override
  String get confirmPin => 'Confirm PIN';

  @override
  String get currentPin => 'Current PIN';

  @override
  String get newPin => 'New PIN';

  @override
  String get pinLengthError => 'PIN must be 4–6 digits';

  @override
  String get pinMismatch => 'PINs do not match';

  @override
  String get pinRemoved => 'PIN removed';

  @override
  String lockoutTryAgain(int seconds) {
    return 'Try again in ${seconds}s';
  }

  @override
  String get usePinInstead => 'Use your PIN to unlock';

  @override
  String get forgotPin => 'Forgot PIN?';

  @override
  String get noDeviceLockTitle => 'No device lock';

  @override
  String get noDeviceLockBody =>
      'This device has no screen lock, so the PIN cannot be recovered through the system. You can reset the app, which deletes all diary data.';

  @override
  String get resetAppDeleteAll => 'Reset app (delete all data)';

  @override
  String resetAppConfirmHint(String word) {
    return 'Type $word to confirm';
  }

  @override
  String get resetAppConfirmWord => 'RESET';

  @override
  String get deviceUnlockReason =>
      'Confirm with your device lock to reset the app PIN';

  @override
  String get iosAddToHomeHint =>
      'Share → Add to Home Screen to install My Diary';
}
