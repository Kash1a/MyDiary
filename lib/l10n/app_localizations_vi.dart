// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class AppLocalizationsVi extends AppLocalizations {
  AppLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get appTitle => 'My Diary';

  @override
  String widgetEntryCount(int count) {
    return '$count nhật ký';
  }

  @override
  String get widgetNewEntry => '+ Viết mới';

  @override
  String get welcome => 'Chào mừng đến với My Diary';

  @override
  String get welcomeSubtitle => 'Nhật ký offline, lấy cảm hứng từ Your Name.';

  @override
  String get continueLabel => 'Tiếp tục';

  @override
  String get doneLabel => 'Hoàn tất';

  @override
  String get saveLabel => 'Lưu';

  @override
  String get settings => 'Cài đặt';

  @override
  String get profile => 'Hồ sơ';

  @override
  String get appearance => 'Giao diện';

  @override
  String get themeTaki => 'Bầu trời';

  @override
  String get themeMitsuha => 'San hô';

  @override
  String get themeCustom => 'Tùy chọn';

  @override
  String get background => 'Nền';

  @override
  String get backgroundPreview => 'Xem trước';

  @override
  String get backgroundDefault => 'Theo giao diện';

  @override
  String get backgroundSolid => 'Màu dịu';

  @override
  String get backgroundGradient => 'Chuyển màu';

  @override
  String get backgroundImage => 'Ảnh thư viện';

  @override
  String get chooseBackgroundImage => 'Chọn ảnh';

  @override
  String get backgroundOverlay => 'Độ mờ lớp phủ';

  @override
  String get resetBackground => 'Đặt lại nền';

  @override
  String get gradientColorStart => 'Màu 1';

  @override
  String get gradientColorEnd => 'Màu 2';

  @override
  String get gradientSwap => 'Đảo màu';

  @override
  String get backgroundImageError => 'Không thể chọn ảnh';

  @override
  String get photoPickError => 'Không thể thêm ảnh';

  @override
  String get storageQuotaError =>
      'Bộ nhớ trình duyệt đã đầy. Hãy chọn ảnh nhỏ hơn.';

  @override
  String get weatherNone => 'Không chọn';

  @override
  String get gpsFetching => 'Đang lấy vị trí…';

  @override
  String get gpsDisabled => 'Chưa bật GPS';

  @override
  String get gpsPermissionDenied => 'Từ chối quyền vị trí';

  @override
  String get gpsTimeout => 'Không lấy được GPS kịp thời';

  @override
  String get gpsUnavailable => 'Không lấy được vị trí';

  @override
  String get weatherFetchFailed => 'Không lấy được thời tiết';

  @override
  String get refreshGps => 'Cập nhật GPS';

  @override
  String get weatherLabel => 'Thời tiết';

  @override
  String get weatherPartlyCloudy => 'Nắng nhẹ (ít mây)';

  @override
  String get weatherOvercast => 'Âm u';

  @override
  String get weatherDrizzle => 'Mưa phùn';

  @override
  String get weatherHeavyRain => 'Mưa lớn';

  @override
  String get weatherThunderstorm => 'Giông bão / Sấm sét';

  @override
  String get weatherSleet => 'Mưa tuyết';

  @override
  String get weatherHot => 'Nắng nóng';

  @override
  String get weatherCold => 'Lạnh / Rét';

  @override
  String get weatherClearNight => 'Đêm quang đãng';

  @override
  String get weatherCloudyNight => 'Đêm nhiều mây';

  @override
  String get weatherSunny => 'Nắng / Quang đãng';

  @override
  String get weatherCloudy => 'Nhiều mây';

  @override
  String get weatherWindy => 'Có gió';

  @override
  String get weatherRainy => 'Mưa';

  @override
  String get weatherSnowy => 'Tuyết';

  @override
  String get weatherFoggy => 'Sương mù';

  @override
  String get weatherFromGps => 'Theo vị trí GPS';

  @override
  String get weatherEdit => 'Sửa thời tiết';

  @override
  String get darkMode => 'Chế độ tối';

  @override
  String get language => 'Ngôn ngữ';

  @override
  String get nameLabel => 'Tên';

  @override
  String get gallery => 'Thư viện';

  @override
  String get camera => 'Camera';

  @override
  String get banner => 'Banner';

  @override
  String get bannerPicked => 'Đã chọn banner';

  @override
  String get weatherAuto => 'Thời tiết tự động';

  @override
  String get weatherAutoSub => 'Tự điền thời tiết từ GPS';

  @override
  String get locationDetailed => 'Địa chỉ chi tiết';

  @override
  String get pin => 'PIN';

  @override
  String get backup => 'Sao lưu';

  @override
  String get about => 'Về ứng dụng';

  @override
  String get aboutSub => 'Phiên bản 1.0.0';

  @override
  String get addTopic => 'Thêm sổ nhật ký';

  @override
  String get security => 'Bảo mật';

  @override
  String get searchTopics => 'Tìm sổ nhật ký...';

  @override
  String get noTopics => 'Chưa có sổ nhật ký nào';

  @override
  String get langVi => 'Tiếng Việt';

  @override
  String get langEn => 'English';

  @override
  String get langJa => '日本語';

  @override
  String get tabEntries => 'Bài viết';

  @override
  String get tabCalendar => 'Lịch';

  @override
  String get tabDiary => 'Nhật ký';

  @override
  String get newDiary => 'Nhật ký mới';

  @override
  String get newMemory => 'Kỷ niệm mới';

  @override
  String get editDiary => 'Chỉnh sửa';

  @override
  String get untitled => '(không có tiêu đề)';

  @override
  String get closeLabel => 'Đóng';

  @override
  String get moreLabel => 'Thêm';

  @override
  String get editLabel => 'Sửa';

  @override
  String get deleteLabel => 'Xóa';

  @override
  String get cancelLabel => 'Hủy';

  @override
  String get bookmarkLabel => 'Đánh dấu';

  @override
  String get savedLabel => 'Đã lưu';

  @override
  String get bookmarkSaved => 'Đã lưu kỷ niệm';

  @override
  String get bookmarkRemoved => 'Đã bỏ lưu';

  @override
  String get noBookmarksYet => 'Chưa có kỷ niệm nào được lưu';

  @override
  String get previousEntry => 'Bài trước';

  @override
  String get nextEntry => 'Bài sau';

  @override
  String get moodLabel => 'Tâm trạng';

  @override
  String get locationLabel => 'Vị trí';

  @override
  String get tagsLabel => 'Thẻ';

  @override
  String get tagMatchAll => 'Khớp tất cả';

  @override
  String get tagMatchAny => 'Khớp bất kỳ';

  @override
  String get titleHint => 'Tiêu đề';

  @override
  String get emptyContent => 'Nội dung trống';

  @override
  String get deleteDiaryConfirm => 'Xóa nhật ký này?';

  @override
  String get searchLabel => 'Tìm kiếm';

  @override
  String get searchHint => 'Tìm bài viết...';

  @override
  String get topicLabel => 'Sổ nhật ký';

  @override
  String get favoriteLabel => 'Yêu thích';

  @override
  String get textBlock => 'Văn bản';

  @override
  String get photoBlock => 'Ảnh';

  @override
  String get bodyHint => 'Nội dung...';

  @override
  String get noDiaryYet => 'Chưa có nhật ký nào';

  @override
  String get diaryLoadError => 'Không thể tải nhật ký';

  @override
  String get diaryTopicLoadError => 'Không thể tải chủ đề nhật ký';

  @override
  String get noDiaryOnDay => 'Không có nhật ký';

  @override
  String get pickADay => 'Chọn một ngày';

  @override
  String get noContent => '(không có nội dung)';

  @override
  String get diarySection => 'Nhật ký';

  @override
  String get recentSearch => 'Tìm gần đây';

  @override
  String get renameLabel => 'Đổi tên';

  @override
  String get clearAllLabel => 'Xóa tất cả';

  @override
  String get renameTagTitle => 'Đổi tên thẻ';

  @override
  String get deleteTagConfirm => 'Xóa thẻ này khỏi tất cả bài viết?';

  @override
  String get deleteNotebookConfirm =>
      'Xóa sổ này cũng sẽ xóa tất cả bài viết bên trong.';

  @override
  String get searchPrompt => 'Nhập từ khóa để tìm';

  @override
  String get noResults => 'Không có kết quả';

  @override
  String get okLabel => 'OK';

  @override
  String get customMoodTitle => 'Tâm trạng tùy chọn';

  @override
  String get customMoodHint => 'Nhãn';

  @override
  String get editLocation => 'Sửa vị trí';

  @override
  String get locationOff => 'Tắt';

  @override
  String get locationOn => 'Bật';

  @override
  String get useCurrentLocation => 'Dùng vị trí hiện tại';

  @override
  String get moodVeryHappy => 'Rất vui';

  @override
  String get moodHappy => 'Vui';

  @override
  String get moodNeutral => 'Bình thường';

  @override
  String get moodUnhappy => 'Buồn';

  @override
  String get moodVeryUnhappy => 'Rất buồn';

  @override
  String get moodCustom => 'Tùy chọn';

  @override
  String get topicDiary => 'Nhật ký';

  @override
  String get reduceMotion => 'Giảm chuyển động';

  @override
  String get reduceMotionSub => 'Hỗ trợ tiếp cận · Lịch';

  @override
  String get exportLabel => 'Xuất';

  @override
  String get importLabel => 'Nhập';

  @override
  String get importOriginal => 'Nhập từ MyDiary gốc';

  @override
  String get warningLabel => 'Cảnh báo';

  @override
  String get passkeyLabel => 'Passkey';

  @override
  String get passkeyRegister => 'Đăng ký Passkey';

  @override
  String get passkeyRemove => 'Gỡ Passkey khỏi ứng dụng';

  @override
  String get registerLabel => 'Đăng ký';

  @override
  String get installLabel => 'Cài đặt';

  @override
  String get photoOverview => 'Ảnh';

  @override
  String get pinTitle => 'PIN';

  @override
  String get brandedTitleSpaced => 'M Y  D I A R Y';

  @override
  String get topicsMenu => 'Sổ nhật ký và menu';

  @override
  String get clearDayFilter => 'Xem toàn bộ dòng thời gian';

  @override
  String get pickAnotherDay => 'Chọn ngày khác';

  @override
  String get noPhotos => 'Chưa có ảnh';

  @override
  String get discardDraft => 'Xóa nháp';

  @override
  String get securityAndData => 'Bảo mật & dữ liệu';

  @override
  String get applyLabel => 'Áp dụng';

  @override
  String get hueLabel => 'Tông màu';

  @override
  String get saturationLabel => 'Độ bão hòa';

  @override
  String get lightnessLabel => 'Độ sáng';

  @override
  String get screenshotProtect => 'Chống chụp màn hình';

  @override
  String get discardChangesTitle => 'Hủy các thay đổi chưa lưu?';

  @override
  String get discardChangesMessage =>
      'Những thay đổi chưa lưu sẽ bị mất nếu bạn hủy.';

  @override
  String get discardChangesAction => 'Hủy thay đổi';

  @override
  String get continueWriting => 'Tiếp tục viết';

  @override
  String get saveDraftTitle => 'Lưu bản nháp?';

  @override
  String get saveDraftMessage =>
      'Bạn có thể lưu lại để viết tiếp sau hoặc hủy bỏ thay đổi này.';

  @override
  String get saveDraftAction => 'Lưu bản nháp';

  @override
  String get saveDraftSaved => 'Đã lưu bản nháp';

  @override
  String get unencryptedBackupWarning =>
      'Bản sao lưu không được mã hóa; bất kỳ ai có tệp đều có thể đọc dữ liệu.';

  @override
  String get sensitiveLocationWarning =>
      ' Dữ liệu chứa địa chỉ chi tiết hoặc tọa độ.';

  @override
  String get incorrectPin => 'Sai PIN';

  @override
  String get createPin => 'Tạo mã PIN';

  @override
  String get changePin => 'Thay đổi mã PIN';

  @override
  String get removePin => 'Xóa mã PIN';

  @override
  String get pinNotSet => 'Không có mã PIN';

  @override
  String get pinAlreadySet => 'Đã có mã PIN';

  @override
  String get confirmPin => 'Xác nhận mã PIN';

  @override
  String get currentPin => 'Mã PIN hiện tại';

  @override
  String get newPin => 'Mã PIN mới';

  @override
  String get pinLengthError => 'PIN phải gồm 4–6 chữ số';

  @override
  String get pinMismatch => 'Mã PIN không khớp';

  @override
  String get pinRemoved => 'Đã xóa mã PIN';

  @override
  String lockoutTryAgain(int seconds) {
    return 'Vui lòng thử lại sau $seconds giây';
  }

  @override
  String get usePinInstead => 'Hãy đăng nhập bằng mã PIN';

  @override
  String get forgotPin => 'Quên mã PIN?';

  @override
  String get noDeviceLockTitle => 'Chưa có khóa màn hình';

  @override
  String get noDeviceLockBody =>
      'Thiết bị chưa cài khóa màn hình nên không thể khôi phục PIN qua hệ thống. Bạn có thể đặt lại ứng dụng, thao tác này sẽ xóa toàn bộ dữ liệu nhật ký.';

  @override
  String get resetAppDeleteAll => 'Đặt lại ứng dụng (Xóa toàn bộ dữ liệu)';

  @override
  String resetAppConfirmHint(String word) {
    return 'Gõ $word để xác nhận';
  }

  @override
  String get resetAppConfirmWord => 'XOA';

  @override
  String get deviceUnlockReason =>
      'Xác nhận bằng khóa màn hình để đặt lại mã PIN ứng dụng';

  @override
  String get iosAddToHomeHint =>
      'Chia sẻ → Thêm vào Màn hình chính để cài My Diary';
}
