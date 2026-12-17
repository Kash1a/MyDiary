# My Diary

Ứng dụng nhật ký cá nhân đa nền tảng viết bằng Flutter, lưu trữ dữ liệu cục bộ trên thiết bị với SQLite (Drift).

## Tính năng chính

- **Dòng thời gian & Lịch:** Xem bài viết theo tháng/năm, lọc nhanh theo ngày trên lưới lịch và quản lý nhiều sổ nhật ký.
- **Trình soạn thảo:** Hỗ trợ tiêu đề, nội dung, ảnh đính kèm, tâm trạng, thời tiết và gắn vị trí GPS.
- **Tìm kiếm cục bộ:** Tra cứu nhanh nhật ký theo từ khóa trực tiếp trên thiết bị.
- **Giao diện & Ngôn ngữ:** Hỗ trợ đầy đủ chế độ Sáng/Tối (Light/Dark mode) cùng 3 ngôn ngữ: Tiếng Việt, Tiếng Anh và Tiếng Nhật.
- **Widget màn hình chính:** Hiển thị ngày hiện tại, số bài viết và phím tắt tạo nhanh bài mới trên Android.
- **Riêng tư & Sao lưu:** Bảo vệ bằng mã PIN / sinh trắc học; xuất và khôi phục tệp sao lưu ZIP kèm ảnh.

## Công nghệ sử dụng

- **Framework:** Flutter / Dart
- **Cơ sở dữ liệu:** Drift (SQLite)
- **Bản địa hóa:** `flutter_localizations`, `intl` (VI / EN / JA)

## Cài đặt và chạy

1. Cài đặt Flutter SDK.
2. Tải các gói phụ thuộc:
   ```bash
   flutter pub get
   ```
3. Sinh mã tự động (nếu chỉnh sửa database schema hoặc tệp `.arb`):
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   flutter gen-l10n
   ```
4. Chạy ứng dụng:
   ```bash
   flutter run
   ```

## Kiểm thử

```bash
flutter analyze
flutter test
```
