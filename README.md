<img src="docs/icon.png" width="88" alt="Biểu tượng Chớp">

# Chớp cho macOS

[English](docs/ENGLISH.md) · [Tải bản 1.2](https://github.com/lekkmphi/Chop-macOS/releases/tag/v1.2) · [Hướng dẫn](docs/HUONG-DAN.md) · [Xử lý sự cố](docs/TRO-GIUP.md) · [Phát triển](docs/DEVELOPMENT.md)

Chớp là ứng dụng trên thanh menu để chụp ảnh, chú thích và sao chép kết quả ngay trên Mac. Dùng **⇧⌘2** để chọn vùng, **A** để vẽ mũi tên rồi **⌘C** để chép ảnh đã sửa. Cửa sổ tự đóng sau khi chép thành công. Nếu cần giữ bản lưu, nhấn **⌘S** trước khi chép.

| Yêu cầu | Bản 1.2 |
| --- | --- |
| Máy | Mac Apple Silicon (arm64), macOS 14 trở lên |
| Giao diện | Tiếng Việt mặc định, chuyển sang English trong Cài đặt |
| Đầu vào | Màn hình, vùng chọn, cửa sổ, tệp ảnh hoặc bộ nhớ tạm |
| Đầu ra | PNG, JPEG, PDF, ảnh hoặc văn bản trong bộ nhớ tạm |
| Xử lý | Trên máy với AppKit, Core Image và Vision |

## Cài đặt trong ba bước

1. Tải **Chop-1.2-macOS.pkg** từ [Releases](https://github.com/lekkmphi/Chop-macOS/releases/tag/v1.2). Nếu chọn **Chop-macOS.zip**, giải nén rồi kéo **Chop.app** vào Applications. Chỉ cần một trong hai tệp.
2. Lưu ảnh đang sửa, thoát phiên bản cũ và mở **Applications → Chop**. Chớp đăng ký khởi động khi đăng nhập vào lần mở đầu tiên. Có thể tắt trong **Cài đặt**.
3. Nhấn **⇧⌘2** và cho phép ghi màn hình nếu macOS yêu cầu. Nếu chưa muốn cấp quyền, chọn **Mở ảnh…** để thử chỉnh sửa trên một ảnh có sẵn.

Bộ cài chưa ký Developer ID và ứng dụng chưa được Apple công chứng. macOS có thể chặn khi tải về. Xem [kiểm tra tệp và quyền](docs/TRO-GIUP.md) hoặc [tự biên dịch](docs/DEVELOPMENT.md).

## Chọn thao tác

| Muốn làm gì? | Cách thực hiện |
| --- | --- |
| Chụp toàn màn hình chính | ⇧⌘1 |
| Chụp vùng | ⇧⌘2, kéo chọn, Esc để huỷ |
| Lấy chữ hoặc đọc QR | ⌃⌥⌘O, kéo chọn rồi dán kết quả bằng ⌘V |
| Chụp trang dài | Chọn **Chụp cuộn**, cuộn chậm, chọn **Dừng và ghép ảnh** |
| Hẹn giờ, chụp cửa sổ hoặc lặp lại vùng trước | Mở menu Chớp và chọn lệnh tương ứng |
| Đổi phím, ngôn ngữ hoặc hành vi sau khi chép | Mở **Cài đặt** bằng ⌘, khi Chớp đang được chọn |

## Lưu ý khi dùng

- Chú thích được gộp vào ảnh sau mỗi thao tác. Dùng **⌘Z** để sửa trước khi đóng cửa sổ. Không có bản nháp tự lưu.
- Dùng **Che kín** cho thông tin riêng tư. Kiểm tra lại ảnh xuất ở độ phóng đại lớn trước khi chia sẻ.
- Chụp cuộn hoạt động tốt nhất khi vùng chọn chỉ chứa nội dung dịch chuyển. Ảnh động và thanh tiêu đề cố định có thể làm sai đường ghép.
- Xem [lịch sử phiên bản](CHANGELOG.md) để biết thay đổi giữa các bản.
