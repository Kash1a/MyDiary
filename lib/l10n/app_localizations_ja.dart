// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get appTitle => 'My Diary';

  @override
  String widgetEntryCount(int count) {
    return '日記 $count 件';
  }

  @override
  String get widgetNewEntry => '+ 新規作成';

  @override
  String get welcome => 'My Diaryへようこそ';

  @override
  String get welcomeSubtitle => '君の名は。に着想を得たオフライン日記。';

  @override
  String get continueLabel => '続ける';

  @override
  String get doneLabel => '完了';

  @override
  String get saveLabel => '保存';

  @override
  String get settings => '設定';

  @override
  String get profile => 'プロフィール';

  @override
  String get appearance => '外観';

  @override
  String get themeTaki => '空色';

  @override
  String get themeMitsuha => 'サンゴ';

  @override
  String get themeCustom => 'カスタム';

  @override
  String get background => '背景';

  @override
  String get backgroundPreview => 'プレビュー';

  @override
  String get backgroundDefault => 'テーマの既定';

  @override
  String get backgroundSolid => '単色';

  @override
  String get backgroundGradient => 'グラデーション';

  @override
  String get backgroundImage => '写真';

  @override
  String get chooseBackgroundImage => '画像を選択';

  @override
  String get backgroundOverlay => 'オーバーレイの濃さ';

  @override
  String get resetBackground => '背景をリセット';

  @override
  String get gradientColorStart => '色 1';

  @override
  String get gradientColorEnd => '色 2';

  @override
  String get gradientSwap => '色を入れ替え';

  @override
  String get backgroundImageError => '画像を選択できません';

  @override
  String get photoPickError => '写真を追加できません';

  @override
  String get storageQuotaError => 'ブラウザの保存容量がいっぱいです。小さい写真を選んでください。';

  @override
  String get weatherNone => '選択しない';

  @override
  String get gpsFetching => '位置情報を取得中…';

  @override
  String get gpsDisabled => 'GPSがオフです';

  @override
  String get gpsPermissionDenied => '位置情報の権限が拒否されました';

  @override
  String get gpsTimeout => 'GPSを取得できませんでした';

  @override
  String get gpsUnavailable => '位置情報を取得できません';

  @override
  String get weatherFetchFailed => '天気を取得できません';

  @override
  String get refreshGps => 'GPSを更新';

  @override
  String get weatherLabel => '天気';

  @override
  String get weatherPartlyCloudy => '晴れ時々曇り';

  @override
  String get weatherOvercast => 'どんより曇り';

  @override
  String get weatherDrizzle => '霧雨';

  @override
  String get weatherHeavyRain => '大雨';

  @override
  String get weatherThunderstorm => '雷雨';

  @override
  String get weatherSleet => 'みぞれ';

  @override
  String get weatherHot => '猛暑';

  @override
  String get weatherCold => '寒い';

  @override
  String get weatherClearNight => '晴れた夜';

  @override
  String get weatherCloudyNight => '曇りの夜';

  @override
  String get weatherSunny => '晴れ';

  @override
  String get weatherCloudy => '曇り';

  @override
  String get weatherWindy => '風';

  @override
  String get weatherRainy => '雨';

  @override
  String get weatherSnowy => '雪';

  @override
  String get weatherFoggy => '霧';

  @override
  String get weatherFromGps => 'GPSによる天気';

  @override
  String get weatherEdit => '天気を変更';

  @override
  String get darkMode => 'ダークモード';

  @override
  String get language => '言語';

  @override
  String get nameLabel => '名前';

  @override
  String get gallery => 'ギャラリー';

  @override
  String get camera => 'カメラ';

  @override
  String get banner => 'バナー';

  @override
  String get bannerPicked => 'バナー選択済み';

  @override
  String get weatherAuto => '天気の自動取得';

  @override
  String get weatherAutoSub => 'GPSから天気を自動入力';

  @override
  String get locationDetailed => '詳細な住所';

  @override
  String get pin => 'PIN';

  @override
  String get backup => 'バックアップ';

  @override
  String get about => 'このアプリについて';

  @override
  String get aboutSub => 'バージョン 1.0.0';

  @override
  String get addTopic => 'トピックを追加';

  @override
  String get security => 'セキュリティ';

  @override
  String get searchTopics => 'トピックを検索...';

  @override
  String get noTopics => 'トピックがありません';

  @override
  String get langVi => 'Tiếng Việt';

  @override
  String get langEn => 'English';

  @override
  String get langJa => '日本語';

  @override
  String get tabEntries => '一覧';

  @override
  String get tabCalendar => 'カレンダー';

  @override
  String get tabDiary => '日記';

  @override
  String get newDiary => '新しい日記';

  @override
  String get newMemory => '新しい思い出';

  @override
  String get editDiary => '編集';

  @override
  String get untitled => '(無題)';

  @override
  String get closeLabel => '閉じる';

  @override
  String get moreLabel => 'その他';

  @override
  String get editLabel => '編集';

  @override
  String get deleteLabel => '削除';

  @override
  String get cancelLabel => 'キャンセル';

  @override
  String get bookmarkLabel => 'ブックマーク';

  @override
  String get savedLabel => '保存済み';

  @override
  String get bookmarkSaved => '思い出を保存しました';

  @override
  String get bookmarkRemoved => '保存を解除しました';

  @override
  String get noBookmarksYet => '保存した思い出はまだありません';

  @override
  String get previousEntry => '前の記事';

  @override
  String get nextEntry => '次の記事';

  @override
  String get moodLabel => '気分';

  @override
  String get locationLabel => '場所';

  @override
  String get tagsLabel => 'タグ';

  @override
  String get tagMatchAll => 'すべて一致';

  @override
  String get tagMatchAny => 'いずれか一致';

  @override
  String get titleHint => 'タイトル';

  @override
  String get emptyContent => '本文が空です';

  @override
  String get deleteDiaryConfirm => 'この日記を削除しますか？';

  @override
  String get searchLabel => '検索';

  @override
  String get searchHint => '記事を検索...';

  @override
  String get topicLabel => 'トピック';

  @override
  String get favoriteLabel => 'お気に入り';

  @override
  String get textBlock => 'テキスト';

  @override
  String get photoBlock => '写真';

  @override
  String get bodyHint => '本文...';

  @override
  String get noDiaryYet => 'まだ日記がありません';

  @override
  String get diaryLoadError => '日記を読み込めません';

  @override
  String get diaryTopicLoadError => '日記のトピックを読み込めません';

  @override
  String get noDiaryOnDay => 'この日の日記はありません';

  @override
  String get pickADay => '日付を選んでください';

  @override
  String get noContent => '(本文なし)';

  @override
  String get diarySection => '日記';

  @override
  String get recentSearch => '最近の検索';

  @override
  String get renameLabel => '名前を変更';

  @override
  String get clearAllLabel => 'すべて削除';

  @override
  String get renameTagTitle => 'タグの名前を変更';

  @override
  String get deleteTagConfirm => 'すべての記事からこのタグを削除しますか？';

  @override
  String get deleteNotebookConfirm => 'この日記帳を削除すると、中のすべての記事も削除されます。';

  @override
  String get searchPrompt => 'キーワードを入力';

  @override
  String get noResults => '結果なし';

  @override
  String get okLabel => 'OK';

  @override
  String get customMoodTitle => 'カスタムの気分';

  @override
  String get customMoodHint => 'ラベル';

  @override
  String get editLocation => '場所を編集';

  @override
  String get locationOff => 'オフ';

  @override
  String get locationOn => 'オン';

  @override
  String get useCurrentLocation => '現在地を使う';

  @override
  String get moodVeryHappy => 'とても嬉しい';

  @override
  String get moodHappy => '嬉しい';

  @override
  String get moodNeutral => '普通';

  @override
  String get moodUnhappy => '悲しい';

  @override
  String get moodVeryUnhappy => 'とても悲しい';

  @override
  String get moodCustom => 'カスタム';

  @override
  String get topicDiary => '日記';

  @override
  String get reduceMotion => '動きを減らす';

  @override
  String get reduceMotionSub => 'アクセシビリティ · カレンダー';

  @override
  String get exportLabel => '書き出し';

  @override
  String get importLabel => '読み込み';

  @override
  String get importOriginal => '元の MyDiary から読み込む';

  @override
  String get warningLabel => '警告';

  @override
  String get passkeyLabel => 'パスキー';

  @override
  String get passkeyRegister => 'パスキーを登録';

  @override
  String get passkeyRemove => 'アプリからパスキーを削除';

  @override
  String get registerLabel => '登録';

  @override
  String get installLabel => 'インストール';

  @override
  String get photoOverview => '写真';

  @override
  String get pinTitle => 'PIN';

  @override
  String get brandedTitleSpaced => 'M Y  D I A R Y';

  @override
  String get topicsMenu => 'トピックとメニュー';

  @override
  String get clearDayFilter => 'すべての日記を表示';

  @override
  String get pickAnotherDay => '別の日を選ぶ';

  @override
  String get noPhotos => '写真はまだありません';

  @override
  String get discardDraft => '下書きを削除';

  @override
  String get securityAndData => 'セキュリティとデータ';

  @override
  String get applyLabel => '適用';

  @override
  String get hueLabel => '色相';

  @override
  String get saturationLabel => '彩度';

  @override
  String get lightnessLabel => '明度';

  @override
  String get screenshotProtect => 'スクリーンショットを防ぐ';

  @override
  String get discardChangesTitle => '保存していない変更を破棄しますか？';

  @override
  String get discardChangesMessage => '破棄すると、保存していない変更は失われます。';

  @override
  String get discardChangesAction => '変更を破棄';

  @override
  String get continueWriting => '編集を続ける';

  @override
  String get saveDraftTitle => '下書きを保存しますか？';

  @override
  String get saveDraftMessage => 'あとで続きを書くために保存するか、この変更を破棄できます。';

  @override
  String get saveDraftAction => '下書きを保存';

  @override
  String get saveDraftSaved => '下書きを保存しました';

  @override
  String get unencryptedBackupWarning =>
      'バックアップは暗号化されていません。ファイルを持つ人は誰でもデータを読むことができます。';

  @override
  String get sensitiveLocationWarning => ' 詳細な住所または座標が含まれています。';

  @override
  String get incorrectPin => 'PINが正しくありません';

  @override
  String get createPin => 'PINを作成';

  @override
  String get changePin => 'PINを変更';

  @override
  String get removePin => 'PINを削除';

  @override
  String get pinNotSet => 'PINは設定されていません';

  @override
  String get pinAlreadySet => 'PINはすでに設定されています';

  @override
  String get confirmPin => 'PINの確認';

  @override
  String get currentPin => '現在のPIN';

  @override
  String get newPin => '新しいPIN';

  @override
  String get pinLengthError => 'PINは4〜6桁の数字です';

  @override
  String get pinMismatch => 'PINが一致しません';

  @override
  String get pinRemoved => 'PINを削除しました';

  @override
  String lockoutTryAgain(int seconds) {
    return '$seconds秒後に再試行してください';
  }

  @override
  String get usePinInstead => 'PINでロックを解除してください';

  @override
  String get forgotPin => 'PINを忘れましたか？';

  @override
  String get noDeviceLockTitle => '端末ロックがありません';

  @override
  String get noDeviceLockBody =>
      '端末に画面ロックがないため、システム経由でPINを復元できません。アプリを初期化するとすべての日記データが削除されます。';

  @override
  String get resetAppDeleteAll => 'アプリを初期化（全データを削除）';

  @override
  String resetAppConfirmHint(String word) {
    return '確認のため $word と入力';
  }

  @override
  String get resetAppConfirmWord => 'RESET';

  @override
  String get deviceUnlockReason => '端末ロックでアプリのPINをリセットします';

  @override
  String get iosAddToHomeHint => '共有 → ホーム画面に追加 で My Diary をインストール';
}
