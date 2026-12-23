# Hướng dẫn sử dụng Chớp

Ứng dụng chụp và chỉnh sửa ảnh chạy trên Mac Apple Silicon từ macOS 14. Mở Chop.app trong Finder. Sau khi đóng bảng điều khiển, dùng biểu tượng khung ngắm trên thanh menu để mở lại hoặc thoát. Bản này ký cục bộ, chưa được Apple công chứng.

## Ngôn ngữ / Language

Mở Cài đặt (⌘,) → Ngôn ngữ → English. Chớp đổi giao diện ngay và ghi nhớ lựa chọn.

Open Settings (⌘,) → Language to switch between English and Vietnamese. The change takes effect immediately and is saved for future launches.

## Lần đầu sử dụng

Lưu ảnh và thoát bản cũ. Mở Chop-1.2-macOS.pkg để cài, sau đó mở /Applications/Chop.app một lần để đăng ký khởi động cùng macOS. Không chạy đồng thời bản trên ổ ngoài. Bộ cài chưa ký Developer ID. macOS có thể yêu cầu cấp lại quyền ghi màn hình cho bản trong Applications.

Khi đăng nhập, Chớp chạy trên thanh menu. Bật hoặc tắt **Khởi động cùng macOS** trong Cài đặt của Chớp. Nếu cần phê duyệt, kiểm tra Cài đặt hệ thống → Cài đặt chung → Mục đăng nhập và tiện ích mở rộng.

Khi chụp lần đầu, cấp quyền cho Chớp hoặc Chop trong Cài đặt hệ thống → Quyền riêng tư & Bảo mật → Ghi màn hình và âm thanh hệ thống. Thoát và mở lại nếu macOS yêu cầu. Mở ảnh có sẵn không cần quyền này. Ảnh được xử lý trên máy. App dùng tệp tạm khi chụp và xoá sau khi đọc.

| Phím | Thao tác |
| --- | --- |
| ⇧⌘1 | Chụp màn hình chính |
| ⇧⌘2 | Kéo chọn vùng, Esc để huỷ |
| ⌃⌥⌘O | Chọn vùng rồi sao chép chữ hoặc nội dung QR |

Mở **Cài đặt** (⌘,) từ bảng điều khiển hoặc menu Chớp. Bấm ô bên cạnh thao tác rồi nhấn một chữ cái hoặc chữ số cùng ⌘, ⌥ hoặc ⌃, có thể kèm ⇧. Esc để huỷ, nút × để bỏ gán. Chớp tự lưu và áp dụng ngay. **Khôi phục mặc định** đưa toàn bộ về ba phím trong bảng và xoá các gán khác. Nếu thấy “trùng phím”, chọn tổ hợp khác hoặc thoát ứng dụng đang giữ phím rồi mở lại Chớp.

## Chụp cuộn

Chọn phần nội dung di chuyển, tránh thanh tiêu đề, video và quảng cáo động. Cuộn chậm xuống, mỗi lần khoảng một phần ba khung. Số cạnh biểu tượng menu là số khung đã ghép. Nếu hiện “Cuộn lại ↑”, quay lại gần vị trí trước. Chọn “Dừng và ghép ảnh” trên menu Chớp. Kiểm tra đường nối trước khi lưu, nhất là vùng nền trống hoặc nội dung lặp.

Tuỳ chọn tự cuộn cần quyền Trợ năng, mặc định tắt. Chế độ này gửi thao tác cuộn xuống giữa vùng chọn và dừng sau ba lần liên tiếp không thấy thay đổi. Không chuyển cửa sổ trong khi chụp. Giới hạn 180 lần lấy mẫu và 60 triệu điểm ảnh.

## Chỉnh sửa

Đưa chuột lên từng biểu tượng để xem tên và phím tắt. Chọn màu, độ dày nét và độ đậm ảnh chèn từ trái sang phải. Giữ Shift khi vẽ đường thẳng ngang hoặc dọc. Kéo bằng chuột phải để di chuyển khi phóng to.

- ⌘Z và ⇧⌘Z để hoàn tác và làm lại. Chú thích được gộp vào ảnh sau mỗi thao tác.
- ⌘C hoặc nút **Sao chép** tự đóng cửa sổ sau khi sao chép ảnh thành công. Để giữ cửa sổ, bỏ chọn **Đóng cửa sổ sau khi sao chép ảnh** trong **Cài đặt**. Dùng ⌘V rồi kéo để đặt ảnh từ bộ nhớ tạm.
- ⌘S lưu PNG. Menu Biến đổi có JPEG, PDF, ghép ảnh, xoay, đổi kích thước và thêm nền.
- Dùng Che kín cho dữ liệu nhạy cảm. Làm mờ hoặc chia ô có thể vẫn để lộ thông tin. Công cụ xoá lấy màu cạnh trái, phù hợp với nền đồng màu.
- Lưu trước khi đóng cửa sổ. Chớp không tự lưu bản nháp.

## Tự biên dịch

Sau khi biên dịch, chạy `bash package.sh` để tạo và kiểm tra bộ cài cùng bản ZIP.

Dùng Xcode Command Line Tools trên Apple Silicon. Chạy `bash build.sh` để biên dịch và ký lại. Chạy `bash test.sh` để kiểm thử bằng hình tổng hợp. Bộ thử mở bảng điều khiển và xuất hai ảnh giao diện mẫu vào thư mục tạm, không chụp màn hình thật.

## Tra cứu công cụ trong cửa sổ sửa ảnh

Bấm một chữ cái khi vùng ảnh đang nhận phím. Các phím này chỉ chọn công cụ trong cửa sổ hiện tại. Phím tắt toàn hệ thống ở trên hoạt động cả khi đang dùng ứng dụng khác.

| Phím | Công cụ | Cách dùng |
| --- | --- | --- |
| C | Cắt ảnh | Kéo vùng muốn giữ. Thả chuột để cắt ngay. |
| A / L | Mũi tên / Đường thẳng | Kéo từ điểm đầu đến đích. Giữ Shift để ép ngang hoặc dọc. |
| P | Bút | Giữ chuột để vẽ nét tự do. |
| R / O | Khung / Elip | Kéo theo đường chéo của vùng cần khoanh. |
| T | Chữ | Bấm vị trí, nhập nội dung rồi chọn Áp dụng. |
| N | Số thứ tự | Bấm lần lượt các vị trí để đánh số tăng dần. |
| H | Đánh dấu | Kéo để phủ màu bán trong suốt. |
| B / X | Làm mờ / Ô vuông | Kéo vùng để làm mờ hoặc chia ô. |
| E | Xoá bằng màu cạnh | Lấy màu ở giữa cạnh trái, ngoài vùng chọn. |
| Z | Che kín | Phủ màu đặc lên vùng chọn. |
| M | Đo khoảng cách | Kéo hai đầu thước để in số pixel lên ảnh. |
| I | Lấy màu HEX | Di chuột để xem mã màu, bấm để chép. |
| U | Chèn ảnh | Chọn tệp rồi kéo để đặt kích thước ảnh chèn. |

## Ba quy trình thường dùng

### Chụp tài liệu dài

1. Đưa tài liệu về đầu trang và đóng các bảng nổi.
2. Chọn **Chụp cuộn** rồi kéo vùng tối thiểu 80 × 80 điểm màn hình. Giữ một phần nội dung của khung trước trong khung tiếp theo.
3. Dừng từ thanh menu. Nếu đã gán phím cho Chụp cuộn, nhấn lại phím đó để dừng.
4. Phóng to bằng ⌘+ và thu nhỏ bằng ⌘−. Kiểm tra chữ ở các đoạn nối rồi dùng ⌘0 để xem vừa khung.
5. Chọn **Biến đổi → Xuất PDF…** nếu cần một trang dài. Chớp không tự chia trang in.

### Gửi ảnh có chú thích mà vẫn giữ bản gốc

1. Nhấn ⌘S lưu bản gốc trước khi sửa. Chọn tên tệp dễ nhận biết.
2. Dùng N để đánh số và A để chỉ vị trí. Chọn Z để che thông tin không nên gửi.
3. Chọn **Biến đổi** để thêm nền hoặc thay đổi chiều rộng mà vẫn giữ tỉ lệ.
4. Lưu ảnh đã sửa với tên khác, sau đó nhấn ⌘C và dán vào ứng dụng đích.

### So sánh hai ảnh

- Để đặt hai ảnh cạnh nhau, mở ảnh thứ nhất rồi chọn **Biến đổi → Ghép ngang…** và chọn ảnh thứ hai.
- Để so sánh vị trí, dùng **U** rồi chỉnh thanh độ đậm trước khi kéo ảnh lên nền.
- Dùng **Ghim** để giữ một bản ảnh nổi khi chuyển sang cửa sổ khác. Đóng cửa sổ ghim khi không cần nữa.

## Phân biệt các lệnh sao chép

| Lệnh | Kết quả |
| --- | --- |
| ⌘C hoặc Sao chép trong trình sửa | Chép toàn bộ ảnh hiện tại. Tuỳ chọn tự đóng áp dụng cho lệnh này. |
| Chữ / QR trong trình sửa | Nhận dạng trên ảnh hiện tại rồi chép văn bản. |
| I rồi bấm ảnh | Chép mã màu dạng HEX. |
| Ảnh từ bộ nhớ tạm trên bảng điều khiển | Mở ảnh trong cửa sổ sửa mới. |
| ⌘V trong trình sửa | Chuẩn bị chèn ảnh vào ảnh đang mở. Kéo để đặt ảnh. |

[Quay lại trang chính](../README.md) · [Các lỗi thường gặp](TRO-GIUP.md)
