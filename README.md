<img src="docs/icon.png" width="88" alt="Biểu tượng Chớp">

# Chớp cho macOS và Windows

**Tác giả · Lê Kim Phi** · [Giấy phép MIT](LICENSE)

[Windows 1.5.5](https://github.com/lekkmphi/Chop-macOS/releases/tag/v1.5.5) · [macOS 1.5.5](https://github.com/lekkmphi/Chop-macOS/releases/tag/v1.5.5) · [Hướng dẫn macOS](docs/HUONG-DAN.md) · [Hướng dẫn Windows](Windows/README.md) · [English](docs/ENGLISH.md) · [Xử lý sự cố trên Mac](docs/TRO-GIUP.md) · [Phát triển](docs/DEVELOPMENT.md)

Chớp giúp bạn chụp màn hình, chú thích ảnh, đọc văn bản và mã QR ngay trên máy. Giao diện hỗ trợ tiếng Việt và tiếng Anh.

## Tải Chớp

| Hệ điều hành | Bộ cài | Bản ZIP |
| --- | --- | --- |
| macOS 14 trở lên, Apple Silicon | [Cài đặt PKG](https://github.com/lekkmphi/Chop-macOS/releases/download/v1.5.5/Chop-1.5.5-macOS.pkg) | [Ứng dụng Mac](https://github.com/lekkmphi/Chop-macOS/releases/download/v1.5.5/Chop-macOS.zip) |
| Windows 10 hoặc 11 x64 · 1.5.5 | [Cài đặt EXE](https://github.com/lekkmphi/Chop-macOS/releases/download/v1.5.5/Chop-1.5.5-Windows-x64-Setup.exe) | [Bản chạy trực tiếp](https://github.com/lekkmphi/Chop-macOS/releases/download/v1.5.5/Chop-1.5.5-Windows-x64-Portable.zip) |

Chỉ cần chọn một tệp cho máy của bạn. Đối chiếu mã SHA-256 cho [macOS](https://github.com/lekkmphi/Chop-macOS/releases/download/v1.5.5/SHA256SUMS.txt) hoặc [Windows](https://github.com/lekkmphi/Chop-macOS/releases/download/v1.5.5/SHA256SUMS.txt). Bản Windows cần WebView2, chưa ký số và chưa được chạy thử trực tiếp trên Windows.

Trên Windows 1.5.5, chọn **Cài đặt → Ngôn ngữ đọc chữ → Tiếng Việt** để nhận dạng chữ có dấu ngay trên máy.

Mở **Giới thiệu Chớp** hoặc **About Us** trong bảng điều khiển để xem tác giả và số phiên bản. Chọn **Xem trên GitHub** để mở [kho mã nguồn Chớp](https://github.com/lekkmphi/Chop-macOS) trong trình duyệt mặc định.

## Sử dụng trên Mac

Dùng **⇧⌘2** để chọn vùng, **A** để vẽ mũi tên rồi **⌘C** để chép ảnh đã sửa. Cửa sổ tự đóng sau khi chép thành công. Nếu cần giữ bản lưu, nhấn **⌘S** trước khi chép.

| Yêu cầu | Bản 1.5.5 |
| --- | --- |
| Máy | Mac Apple Silicon (arm64), macOS 14 trở lên |
| Giao diện | Tiếng Việt mặc định, chuyển sang English trong Cài đặt |
| Đầu vào | Màn hình, vùng chọn, cửa sổ, tệp ảnh hoặc bộ nhớ tạm |
| Đầu ra | PNG, JPEG, PDF, ảnh hoặc văn bản trong bộ nhớ tạm |
| Xử lý | Trên máy với AppKit, Core Image và Vision |

## Trình chỉnh sửa

![Chớp và ảnh minh hoạ](docs/editor.png)

Nhấn **T**, bấm lên ảnh để gõ và chỉnh cỡ chữ trực tiếp. Nhấn **V** để chọn, kéo, đổi màu hoặc sửa kích thước chú thích. Nhấn **C** rồi kéo để xem trước vùng cắt. Xem [hướng dẫn chỉnh sửa](docs/HUONG-DAN.md) và [cách tự biên dịch](docs/DEVELOPMENT.md).

## Cài đặt trên Mac

1. Lưu ảnh đang sửa và thoát phiên bản cũ. Mở **Chop-1.5.5-macOS.pkg** để cài. Nếu chọn **Chop-macOS.zip**, giải nén rồi kéo **Chop.app** vào Applications.
2. Mở **Applications → Chop**. Chớp đăng ký khởi động khi đăng nhập vào lần mở đầu tiên. Có thể tắt trong **Cài đặt**.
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

- Dùng **V** để sửa từng chú thích trước khi cắt, biến đổi hoặc áp dụng hiệu ứng lên điểm ảnh. Dùng **⌘Z** để sửa trước khi đóng cửa sổ. Không có bản nháp tự lưu.
- Dùng **Che kín** cho thông tin riêng tư. Kiểm tra lại ảnh xuất ở độ phóng đại lớn trước khi chia sẻ.
- Chụp cuộn hoạt động tốt nhất khi vùng chọn chỉ chứa nội dung dịch chuyển. Ảnh động và thanh tiêu đề cố định có thể làm sai đường ghép.
- Xem [lịch sử phiên bản](CHANGELOG.md) để biết thay đổi giữa các bản.

## Giấy phép

Copyright © 2026 Lê Kim Phi. Mã nguồn và tài liệu do Chớp phát triển cho macOS và Windows được cấp phép theo [MIT](LICENSE).

Bạn có thể sử dụng, sửa đổi, phân phối và bán phần mềm. Khi sao chép toàn bộ hoặc một phần đáng kể của phần mềm, hãy giữ nguyên thông báo bản quyền và nội dung giấy phép MIT. Phần mềm được cung cấp nguyên trạng, không kèm bảo hành.

Các thành phần bên thứ ba giữ giấy phép riêng. Xem [thông tin giấy phép trên Windows](Windows/README.md#giấy-phép).
