import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_vi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ja'),
    Locale('vi'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In vi, this message translates to:
  /// **'My Diary'**
  String get appTitle;

  /// No description provided for @widgetEntryCount.
  ///
  /// In vi, this message translates to:
  /// **'{count} nhật ký'**
  String widgetEntryCount(int count);

  /// No description provided for @widgetNewEntry.
  ///
  /// In vi, this message translates to:
  /// **'+ Viết mới'**
  String get widgetNewEntry;

  /// No description provided for @welcome.
  ///
  /// In vi, this message translates to:
  /// **'Chào mừng đến với My Diary'**
  String get welcome;

  /// No description provided for @welcomeSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Nhật ký offline, lấy cảm hứng từ Your Name.'**
  String get welcomeSubtitle;

  /// No description provided for @continueLabel.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục'**
  String get continueLabel;

  /// No description provided for @doneLabel.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn tất'**
  String get doneLabel;

  /// No description provided for @saveLabel.
  ///
  /// In vi, this message translates to:
  /// **'Lưu'**
  String get saveLabel;

  /// No description provided for @settings.
  ///
  /// In vi, this message translates to:
  /// **'Cài đặt'**
  String get settings;

  /// No description provided for @profile.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ'**
  String get profile;

  /// No description provided for @appearance.
  ///
  /// In vi, this message translates to:
  /// **'Giao diện'**
  String get appearance;

  /// No description provided for @themeTaki.
  ///
  /// In vi, this message translates to:
  /// **'Bầu trời'**
  String get themeTaki;

  /// No description provided for @themeMitsuha.
  ///
  /// In vi, this message translates to:
  /// **'San hô'**
  String get themeMitsuha;

  /// No description provided for @themeCustom.
  ///
  /// In vi, this message translates to:
  /// **'Tùy chọn'**
  String get themeCustom;

  /// No description provided for @background.
  ///
  /// In vi, this message translates to:
  /// **'Nền'**
  String get background;

  /// No description provided for @backgroundPreview.
  ///
  /// In vi, this message translates to:
  /// **'Xem trước'**
  String get backgroundPreview;

  /// No description provided for @backgroundDefault.
  ///
  /// In vi, this message translates to:
  /// **'Theo giao diện'**
  String get backgroundDefault;

  /// No description provided for @backgroundSolid.
  ///
  /// In vi, this message translates to:
  /// **'Màu dịu'**
  String get backgroundSolid;

  /// No description provided for @backgroundGradient.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển màu'**
  String get backgroundGradient;

  /// No description provided for @backgroundImage.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh thư viện'**
  String get backgroundImage;

  /// No description provided for @chooseBackgroundImage.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ảnh'**
  String get chooseBackgroundImage;

  /// No description provided for @backgroundOverlay.
  ///
  /// In vi, this message translates to:
  /// **'Độ mờ lớp phủ'**
  String get backgroundOverlay;

  /// No description provided for @resetBackground.
  ///
  /// In vi, this message translates to:
  /// **'Đặt lại nền'**
  String get resetBackground;

  /// No description provided for @gradientColorStart.
  ///
  /// In vi, this message translates to:
  /// **'Màu 1'**
  String get gradientColorStart;

  /// No description provided for @gradientColorEnd.
  ///
  /// In vi, this message translates to:
  /// **'Màu 2'**
  String get gradientColorEnd;

  /// No description provided for @gradientSwap.
  ///
  /// In vi, this message translates to:
  /// **'Đảo màu'**
  String get gradientSwap;

  /// No description provided for @backgroundImageError.
  ///
  /// In vi, this message translates to:
  /// **'Không thể chọn ảnh'**
  String get backgroundImageError;

  /// No description provided for @photoPickError.
  ///
  /// In vi, this message translates to:
  /// **'Không thể thêm ảnh'**
  String get photoPickError;

  /// No description provided for @storageQuotaError.
  ///
  /// In vi, this message translates to:
  /// **'Bộ nhớ trình duyệt đã đầy. Hãy chọn ảnh nhỏ hơn.'**
  String get storageQuotaError;

  /// No description provided for @weatherNone.
  ///
  /// In vi, this message translates to:
  /// **'Không chọn'**
  String get weatherNone;

  /// No description provided for @gpsFetching.
  ///
  /// In vi, this message translates to:
  /// **'Đang lấy vị trí…'**
  String get gpsFetching;

  /// No description provided for @gpsDisabled.
  ///
  /// In vi, this message translates to:
  /// **'Chưa bật GPS'**
  String get gpsDisabled;

  /// No description provided for @gpsPermissionDenied.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối quyền vị trí'**
  String get gpsPermissionDenied;

  /// No description provided for @gpsTimeout.
  ///
  /// In vi, this message translates to:
  /// **'Không lấy được GPS kịp thời'**
  String get gpsTimeout;

  /// No description provided for @gpsUnavailable.
  ///
  /// In vi, this message translates to:
  /// **'Không lấy được vị trí'**
  String get gpsUnavailable;

  /// No description provided for @weatherFetchFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không lấy được thời tiết'**
  String get weatherFetchFailed;

  /// No description provided for @refreshGps.
  ///
  /// In vi, this message translates to:
  /// **'Cập nhật GPS'**
  String get refreshGps;

  /// No description provided for @weatherLabel.
  ///
  /// In vi, this message translates to:
  /// **'Thời tiết'**
  String get weatherLabel;

  /// No description provided for @weatherPartlyCloudy.
  ///
  /// In vi, this message translates to:
  /// **'Nắng nhẹ (ít mây)'**
  String get weatherPartlyCloudy;

  /// No description provided for @weatherOvercast.
  ///
  /// In vi, this message translates to:
  /// **'Âm u'**
  String get weatherOvercast;

  /// No description provided for @weatherDrizzle.
  ///
  /// In vi, this message translates to:
  /// **'Mưa phùn'**
  String get weatherDrizzle;

  /// No description provided for @weatherHeavyRain.
  ///
  /// In vi, this message translates to:
  /// **'Mưa lớn'**
  String get weatherHeavyRain;

  /// No description provided for @weatherThunderstorm.
  ///
  /// In vi, this message translates to:
  /// **'Giông bão / Sấm sét'**
  String get weatherThunderstorm;

  /// No description provided for @weatherSleet.
  ///
  /// In vi, this message translates to:
  /// **'Mưa tuyết'**
  String get weatherSleet;

  /// No description provided for @weatherHot.
  ///
  /// In vi, this message translates to:
  /// **'Nắng nóng'**
  String get weatherHot;

  /// No description provided for @weatherCold.
  ///
  /// In vi, this message translates to:
  /// **'Lạnh / Rét'**
  String get weatherCold;

  /// No description provided for @weatherClearNight.
  ///
  /// In vi, this message translates to:
  /// **'Đêm quang đãng'**
  String get weatherClearNight;

  /// No description provided for @weatherCloudyNight.
  ///
  /// In vi, this message translates to:
  /// **'Đêm nhiều mây'**
  String get weatherCloudyNight;

  /// No description provided for @weatherSunny.
  ///
  /// In vi, this message translates to:
  /// **'Nắng / Quang đãng'**
  String get weatherSunny;

  /// No description provided for @weatherCloudy.
  ///
  /// In vi, this message translates to:
  /// **'Nhiều mây'**
  String get weatherCloudy;

  /// No description provided for @weatherWindy.
  ///
  /// In vi, this message translates to:
  /// **'Có gió'**
  String get weatherWindy;

  /// No description provided for @weatherRainy.
  ///
  /// In vi, this message translates to:
  /// **'Mưa'**
  String get weatherRainy;

  /// No description provided for @weatherSnowy.
  ///
  /// In vi, this message translates to:
  /// **'Tuyết'**
  String get weatherSnowy;

  /// No description provided for @weatherFoggy.
  ///
  /// In vi, this message translates to:
  /// **'Sương mù'**
  String get weatherFoggy;

  /// No description provided for @weatherFromGps.
  ///
  /// In vi, this message translates to:
  /// **'Theo vị trí GPS'**
  String get weatherFromGps;

  /// No description provided for @weatherEdit.
  ///
  /// In vi, this message translates to:
  /// **'Sửa thời tiết'**
  String get weatherEdit;

  /// No description provided for @darkMode.
  ///
  /// In vi, this message translates to:
  /// **'Chế độ tối'**
  String get darkMode;

  /// No description provided for @language.
  ///
  /// In vi, this message translates to:
  /// **'Ngôn ngữ'**
  String get language;

  /// No description provided for @nameLabel.
  ///
  /// In vi, this message translates to:
  /// **'Tên'**
  String get nameLabel;

  /// No description provided for @gallery.
  ///
  /// In vi, this message translates to:
  /// **'Thư viện'**
  String get gallery;

  /// No description provided for @camera.
  ///
  /// In vi, this message translates to:
  /// **'Camera'**
  String get camera;

  /// No description provided for @banner.
  ///
  /// In vi, this message translates to:
  /// **'Banner'**
  String get banner;

  /// No description provided for @bannerPicked.
  ///
  /// In vi, this message translates to:
  /// **'Đã chọn banner'**
  String get bannerPicked;

  /// No description provided for @weatherAuto.
  ///
  /// In vi, this message translates to:
  /// **'Thời tiết tự động'**
  String get weatherAuto;

  /// No description provided for @weatherAutoSub.
  ///
  /// In vi, this message translates to:
  /// **'Tự điền thời tiết từ GPS'**
  String get weatherAutoSub;

  /// No description provided for @locationDetailed.
  ///
  /// In vi, this message translates to:
  /// **'Địa chỉ chi tiết'**
  String get locationDetailed;

  /// No description provided for @pin.
  ///
  /// In vi, this message translates to:
  /// **'PIN'**
  String get pin;

  /// No description provided for @backup.
  ///
  /// In vi, this message translates to:
  /// **'Sao lưu'**
  String get backup;

  /// No description provided for @about.
  ///
  /// In vi, this message translates to:
  /// **'Về ứng dụng'**
  String get about;

  /// No description provided for @aboutSub.
  ///
  /// In vi, this message translates to:
  /// **'Phiên bản 1.0.0'**
  String get aboutSub;

  /// No description provided for @addTopic.
  ///
  /// In vi, this message translates to:
  /// **'Thêm sổ nhật ký'**
  String get addTopic;

  /// No description provided for @security.
  ///
  /// In vi, this message translates to:
  /// **'Bảo mật'**
  String get security;

  /// No description provided for @searchTopics.
  ///
  /// In vi, this message translates to:
  /// **'Tìm sổ nhật ký...'**
  String get searchTopics;

  /// No description provided for @noTopics.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có sổ nhật ký nào'**
  String get noTopics;

  /// No description provided for @langVi.
  ///
  /// In vi, this message translates to:
  /// **'Tiếng Việt'**
  String get langVi;

  /// No description provided for @langEn.
  ///
  /// In vi, this message translates to:
  /// **'English'**
  String get langEn;

  /// No description provided for @langJa.
  ///
  /// In vi, this message translates to:
  /// **'日本語'**
  String get langJa;

  /// No description provided for @tabEntries.
  ///
  /// In vi, this message translates to:
  /// **'Bài viết'**
  String get tabEntries;

  /// No description provided for @tabCalendar.
  ///
  /// In vi, this message translates to:
  /// **'Lịch'**
  String get tabCalendar;

  /// No description provided for @tabDiary.
  ///
  /// In vi, this message translates to:
  /// **'Nhật ký'**
  String get tabDiary;

  /// No description provided for @newDiary.
  ///
  /// In vi, this message translates to:
  /// **'Nhật ký mới'**
  String get newDiary;

  /// No description provided for @newMemory.
  ///
  /// In vi, this message translates to:
  /// **'Kỷ niệm mới'**
  String get newMemory;

  /// No description provided for @editDiary.
  ///
  /// In vi, this message translates to:
  /// **'Chỉnh sửa'**
  String get editDiary;

  /// No description provided for @untitled.
  ///
  /// In vi, this message translates to:
  /// **'(không có tiêu đề)'**
  String get untitled;

  /// No description provided for @closeLabel.
  ///
  /// In vi, this message translates to:
  /// **'Đóng'**
  String get closeLabel;

  /// No description provided for @moreLabel.
  ///
  /// In vi, this message translates to:
  /// **'Thêm'**
  String get moreLabel;

  /// No description provided for @editLabel.
  ///
  /// In vi, this message translates to:
  /// **'Sửa'**
  String get editLabel;

  /// No description provided for @deleteLabel.
  ///
  /// In vi, this message translates to:
  /// **'Xóa'**
  String get deleteLabel;

  /// No description provided for @cancelLabel.
  ///
  /// In vi, this message translates to:
  /// **'Hủy'**
  String get cancelLabel;

  /// No description provided for @bookmarkLabel.
  ///
  /// In vi, this message translates to:
  /// **'Đánh dấu'**
  String get bookmarkLabel;

  /// No description provided for @savedLabel.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu'**
  String get savedLabel;

  /// No description provided for @bookmarkSaved.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu kỷ niệm'**
  String get bookmarkSaved;

  /// No description provided for @bookmarkRemoved.
  ///
  /// In vi, this message translates to:
  /// **'Đã bỏ lưu'**
  String get bookmarkRemoved;

  /// No description provided for @noBookmarksYet.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có kỷ niệm nào được lưu'**
  String get noBookmarksYet;

  /// No description provided for @previousEntry.
  ///
  /// In vi, this message translates to:
  /// **'Bài trước'**
  String get previousEntry;

  /// No description provided for @nextEntry.
  ///
  /// In vi, this message translates to:
  /// **'Bài sau'**
  String get nextEntry;

  /// No description provided for @moodLabel.
  ///
  /// In vi, this message translates to:
  /// **'Tâm trạng'**
  String get moodLabel;

  /// No description provided for @locationLabel.
  ///
  /// In vi, this message translates to:
  /// **'Vị trí'**
  String get locationLabel;

  /// No description provided for @tagsLabel.
  ///
  /// In vi, this message translates to:
  /// **'Thẻ'**
  String get tagsLabel;

  /// No description provided for @tagMatchAll.
  ///
  /// In vi, this message translates to:
  /// **'Khớp tất cả'**
  String get tagMatchAll;

  /// No description provided for @tagMatchAny.
  ///
  /// In vi, this message translates to:
  /// **'Khớp bất kỳ'**
  String get tagMatchAny;

  /// No description provided for @titleHint.
  ///
  /// In vi, this message translates to:
  /// **'Tiêu đề'**
  String get titleHint;

  /// No description provided for @emptyContent.
  ///
  /// In vi, this message translates to:
  /// **'Nội dung trống'**
  String get emptyContent;

  /// No description provided for @deleteDiaryConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Xóa nhật ký này?'**
  String get deleteDiaryConfirm;

  /// No description provided for @searchLabel.
  ///
  /// In vi, this message translates to:
  /// **'Tìm kiếm'**
  String get searchLabel;

  /// No description provided for @searchHint.
  ///
  /// In vi, this message translates to:
  /// **'Tìm bài viết...'**
  String get searchHint;

  /// No description provided for @topicLabel.
  ///
  /// In vi, this message translates to:
  /// **'Sổ nhật ký'**
  String get topicLabel;

  /// No description provided for @favoriteLabel.
  ///
  /// In vi, this message translates to:
  /// **'Yêu thích'**
  String get favoriteLabel;

  /// No description provided for @textBlock.
  ///
  /// In vi, this message translates to:
  /// **'Văn bản'**
  String get textBlock;

  /// No description provided for @photoBlock.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh'**
  String get photoBlock;

  /// No description provided for @bodyHint.
  ///
  /// In vi, this message translates to:
  /// **'Nội dung...'**
  String get bodyHint;

  /// No description provided for @noDiaryYet.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có nhật ký nào'**
  String get noDiaryYet;

  /// No description provided for @diaryLoadError.
  ///
  /// In vi, this message translates to:
  /// **'Không thể tải nhật ký'**
  String get diaryLoadError;

  /// No description provided for @diaryTopicLoadError.
  ///
  /// In vi, this message translates to:
  /// **'Không thể tải chủ đề nhật ký'**
  String get diaryTopicLoadError;

  /// No description provided for @noDiaryOnDay.
  ///
  /// In vi, this message translates to:
  /// **'Không có nhật ký'**
  String get noDiaryOnDay;

  /// No description provided for @pickADay.
  ///
  /// In vi, this message translates to:
  /// **'Chọn một ngày'**
  String get pickADay;

  /// No description provided for @noContent.
  ///
  /// In vi, this message translates to:
  /// **'(không có nội dung)'**
  String get noContent;

  /// No description provided for @diarySection.
  ///
  /// In vi, this message translates to:
  /// **'Nhật ký'**
  String get diarySection;

  /// No description provided for @recentSearch.
  ///
  /// In vi, this message translates to:
  /// **'Tìm gần đây'**
  String get recentSearch;

  /// No description provided for @renameLabel.
  ///
  /// In vi, this message translates to:
  /// **'Đổi tên'**
  String get renameLabel;

  /// No description provided for @clearAllLabel.
  ///
  /// In vi, this message translates to:
  /// **'Xóa tất cả'**
  String get clearAllLabel;

  /// No description provided for @renameTagTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đổi tên thẻ'**
  String get renameTagTitle;

  /// No description provided for @deleteTagConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Xóa thẻ này khỏi tất cả bài viết?'**
  String get deleteTagConfirm;

  /// No description provided for @deleteNotebookConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Xóa sổ này cũng sẽ xóa tất cả bài viết bên trong.'**
  String get deleteNotebookConfirm;

  /// No description provided for @searchPrompt.
  ///
  /// In vi, this message translates to:
  /// **'Nhập từ khóa để tìm'**
  String get searchPrompt;

  /// No description provided for @noResults.
  ///
  /// In vi, this message translates to:
  /// **'Không có kết quả'**
  String get noResults;

  /// No description provided for @okLabel.
  ///
  /// In vi, this message translates to:
  /// **'OK'**
  String get okLabel;

  /// No description provided for @customMoodTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tâm trạng tùy chọn'**
  String get customMoodTitle;

  /// No description provided for @customMoodHint.
  ///
  /// In vi, this message translates to:
  /// **'Nhãn'**
  String get customMoodHint;

  /// No description provided for @editLocation.
  ///
  /// In vi, this message translates to:
  /// **'Sửa vị trí'**
  String get editLocation;

  /// No description provided for @locationOff.
  ///
  /// In vi, this message translates to:
  /// **'Tắt'**
  String get locationOff;

  /// No description provided for @locationOn.
  ///
  /// In vi, this message translates to:
  /// **'Bật'**
  String get locationOn;

  /// No description provided for @useCurrentLocation.
  ///
  /// In vi, this message translates to:
  /// **'Dùng vị trí hiện tại'**
  String get useCurrentLocation;

  /// No description provided for @moodVeryHappy.
  ///
  /// In vi, this message translates to:
  /// **'Rất vui'**
  String get moodVeryHappy;

  /// No description provided for @moodHappy.
  ///
  /// In vi, this message translates to:
  /// **'Vui'**
  String get moodHappy;

  /// No description provided for @moodNeutral.
  ///
  /// In vi, this message translates to:
  /// **'Bình thường'**
  String get moodNeutral;

  /// No description provided for @moodUnhappy.
  ///
  /// In vi, this message translates to:
  /// **'Buồn'**
  String get moodUnhappy;

  /// No description provided for @moodVeryUnhappy.
  ///
  /// In vi, this message translates to:
  /// **'Rất buồn'**
  String get moodVeryUnhappy;

  /// No description provided for @moodCustom.
  ///
  /// In vi, this message translates to:
  /// **'Tùy chọn'**
  String get moodCustom;

  /// No description provided for @topicDiary.
  ///
  /// In vi, this message translates to:
  /// **'Nhật ký'**
  String get topicDiary;

  /// No description provided for @reduceMotion.
  ///
  /// In vi, this message translates to:
  /// **'Giảm chuyển động'**
  String get reduceMotion;

  /// No description provided for @reduceMotionSub.
  ///
  /// In vi, this message translates to:
  /// **'Hỗ trợ tiếp cận · Lịch'**
  String get reduceMotionSub;

  /// No description provided for @exportLabel.
  ///
  /// In vi, this message translates to:
  /// **'Xuất'**
  String get exportLabel;

  /// No description provided for @importLabel.
  ///
  /// In vi, this message translates to:
  /// **'Nhập'**
  String get importLabel;

  /// No description provided for @importOriginal.
  ///
  /// In vi, this message translates to:
  /// **'Nhập từ MyDiary gốc'**
  String get importOriginal;

  /// No description provided for @warningLabel.
  ///
  /// In vi, this message translates to:
  /// **'Cảnh báo'**
  String get warningLabel;

  /// No description provided for @passkeyLabel.
  ///
  /// In vi, this message translates to:
  /// **'Passkey'**
  String get passkeyLabel;

  /// No description provided for @passkeyRegister.
  ///
  /// In vi, this message translates to:
  /// **'Đăng ký Passkey'**
  String get passkeyRegister;

  /// No description provided for @passkeyRemove.
  ///
  /// In vi, this message translates to:
  /// **'Gỡ Passkey khỏi ứng dụng'**
  String get passkeyRemove;

  /// No description provided for @registerLabel.
  ///
  /// In vi, this message translates to:
  /// **'Đăng ký'**
  String get registerLabel;

  /// No description provided for @installLabel.
  ///
  /// In vi, this message translates to:
  /// **'Cài đặt'**
  String get installLabel;

  /// No description provided for @photoOverview.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh'**
  String get photoOverview;

  /// No description provided for @pinTitle.
  ///
  /// In vi, this message translates to:
  /// **'PIN'**
  String get pinTitle;

  /// No description provided for @brandedTitleSpaced.
  ///
  /// In vi, this message translates to:
  /// **'M Y  D I A R Y'**
  String get brandedTitleSpaced;

  /// No description provided for @topicsMenu.
  ///
  /// In vi, this message translates to:
  /// **'Sổ nhật ký và menu'**
  String get topicsMenu;

  /// No description provided for @clearDayFilter.
  ///
  /// In vi, this message translates to:
  /// **'Xem toàn bộ dòng thời gian'**
  String get clearDayFilter;

  /// No description provided for @pickAnotherDay.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ngày khác'**
  String get pickAnotherDay;

  /// No description provided for @noPhotos.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có ảnh'**
  String get noPhotos;

  /// No description provided for @discardDraft.
  ///
  /// In vi, this message translates to:
  /// **'Xóa nháp'**
  String get discardDraft;

  /// No description provided for @securityAndData.
  ///
  /// In vi, this message translates to:
  /// **'Bảo mật & dữ liệu'**
  String get securityAndData;

  /// No description provided for @applyLabel.
  ///
  /// In vi, this message translates to:
  /// **'Áp dụng'**
  String get applyLabel;

  /// No description provided for @hueLabel.
  ///
  /// In vi, this message translates to:
  /// **'Tông màu'**
  String get hueLabel;

  /// No description provided for @saturationLabel.
  ///
  /// In vi, this message translates to:
  /// **'Độ bão hòa'**
  String get saturationLabel;

  /// No description provided for @lightnessLabel.
  ///
  /// In vi, this message translates to:
  /// **'Độ sáng'**
  String get lightnessLabel;

  /// No description provided for @screenshotProtect.
  ///
  /// In vi, this message translates to:
  /// **'Chống chụp màn hình'**
  String get screenshotProtect;

  /// No description provided for @discardChangesTitle.
  ///
  /// In vi, this message translates to:
  /// **'Hủy các thay đổi chưa lưu?'**
  String get discardChangesTitle;

  /// No description provided for @discardChangesMessage.
  ///
  /// In vi, this message translates to:
  /// **'Những thay đổi chưa lưu sẽ bị mất nếu bạn hủy.'**
  String get discardChangesMessage;

  /// No description provided for @discardChangesAction.
  ///
  /// In vi, this message translates to:
  /// **'Hủy thay đổi'**
  String get discardChangesAction;

  /// No description provided for @continueWriting.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục viết'**
  String get continueWriting;

  /// No description provided for @saveDraftTitle.
  ///
  /// In vi, this message translates to:
  /// **'Lưu bản nháp?'**
  String get saveDraftTitle;

  /// No description provided for @saveDraftMessage.
  ///
  /// In vi, this message translates to:
  /// **'Bạn có thể lưu lại để viết tiếp sau hoặc hủy bỏ thay đổi này.'**
  String get saveDraftMessage;

  /// No description provided for @saveDraftAction.
  ///
  /// In vi, this message translates to:
  /// **'Lưu bản nháp'**
  String get saveDraftAction;

  /// No description provided for @saveDraftSaved.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu bản nháp'**
  String get saveDraftSaved;

  /// No description provided for @unencryptedBackupWarning.
  ///
  /// In vi, this message translates to:
  /// **'Bản sao lưu không được mã hóa; bất kỳ ai có tệp đều có thể đọc dữ liệu.'**
  String get unencryptedBackupWarning;

  /// No description provided for @sensitiveLocationWarning.
  ///
  /// In vi, this message translates to:
  /// **' Dữ liệu chứa địa chỉ chi tiết hoặc tọa độ.'**
  String get sensitiveLocationWarning;

  /// No description provided for @incorrectPin.
  ///
  /// In vi, this message translates to:
  /// **'Sai PIN'**
  String get incorrectPin;

  /// No description provided for @createPin.
  ///
  /// In vi, this message translates to:
  /// **'Tạo mã PIN'**
  String get createPin;

  /// No description provided for @changePin.
  ///
  /// In vi, this message translates to:
  /// **'Thay đổi mã PIN'**
  String get changePin;

  /// No description provided for @removePin.
  ///
  /// In vi, this message translates to:
  /// **'Xóa mã PIN'**
  String get removePin;

  /// No description provided for @pinNotSet.
  ///
  /// In vi, this message translates to:
  /// **'Không có mã PIN'**
  String get pinNotSet;

  /// No description provided for @pinAlreadySet.
  ///
  /// In vi, this message translates to:
  /// **'Đã có mã PIN'**
  String get pinAlreadySet;

  /// No description provided for @confirmPin.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận mã PIN'**
  String get confirmPin;

  /// No description provided for @currentPin.
  ///
  /// In vi, this message translates to:
  /// **'Mã PIN hiện tại'**
  String get currentPin;

  /// No description provided for @newPin.
  ///
  /// In vi, this message translates to:
  /// **'Mã PIN mới'**
  String get newPin;

  /// No description provided for @pinLengthError.
  ///
  /// In vi, this message translates to:
  /// **'PIN phải gồm 4–6 chữ số'**
  String get pinLengthError;

  /// No description provided for @pinMismatch.
  ///
  /// In vi, this message translates to:
  /// **'Mã PIN không khớp'**
  String get pinMismatch;

  /// No description provided for @pinRemoved.
  ///
  /// In vi, this message translates to:
  /// **'Đã xóa mã PIN'**
  String get pinRemoved;

  /// No description provided for @lockoutTryAgain.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng thử lại sau {seconds} giây'**
  String lockoutTryAgain(int seconds);

  /// No description provided for @usePinInstead.
  ///
  /// In vi, this message translates to:
  /// **'Hãy đăng nhập bằng mã PIN'**
  String get usePinInstead;

  /// No description provided for @forgotPin.
  ///
  /// In vi, this message translates to:
  /// **'Quên mã PIN?'**
  String get forgotPin;

  /// No description provided for @noDeviceLockTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có khóa màn hình'**
  String get noDeviceLockTitle;

  /// No description provided for @noDeviceLockBody.
  ///
  /// In vi, this message translates to:
  /// **'Thiết bị chưa cài khóa màn hình nên không thể khôi phục PIN qua hệ thống. Bạn có thể đặt lại ứng dụng, thao tác này sẽ xóa toàn bộ dữ liệu nhật ký.'**
  String get noDeviceLockBody;

  /// No description provided for @resetAppDeleteAll.
  ///
  /// In vi, this message translates to:
  /// **'Đặt lại ứng dụng (Xóa toàn bộ dữ liệu)'**
  String get resetAppDeleteAll;

  /// No description provided for @resetAppConfirmHint.
  ///
  /// In vi, this message translates to:
  /// **'Gõ {word} để xác nhận'**
  String resetAppConfirmHint(String word);

  /// No description provided for @resetAppConfirmWord.
  ///
  /// In vi, this message translates to:
  /// **'XOA'**
  String get resetAppConfirmWord;

  /// No description provided for @deviceUnlockReason.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận bằng khóa màn hình để đặt lại mã PIN ứng dụng'**
  String get deviceUnlockReason;

  /// No description provided for @iosAddToHomeHint.
  ///
  /// In vi, this message translates to:
  /// **'Chia sẻ → Thêm vào Màn hình chính để cài My Diary'**
  String get iosAddToHomeHint;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ja', 'vi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ja':
      return AppLocalizationsJa();
    case 'vi':
      return AppLocalizationsVi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
