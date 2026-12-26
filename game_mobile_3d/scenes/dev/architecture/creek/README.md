# The Creek · Alder Foods

[CP04.7 · Kiểm tra nội thất, phím tắt, registry và số đo](CP047.md) · Nhấn **I** trong ArchitectureLab.

**[CP02.5 · Ánh sáng, vật liệu và bộ phận dùng lại](CP025.md)** cập nhật các quy tắc dưới đây. Số đo và đánh giá CP02 ở cuối trang là mốc trước khi tinh chỉnh.

Bản chuẩn đề xuất cho công trình thương mại trong [ArchitectureLab](../ArchitectureLab.tscn). Mở lab, nhấn **M**, chọn **D**. Có thể vào thẳng bằng đối số người dùng `-- --alder`. A, B và C vẫn dựng từ các phương án ban đầu. D dùng ngã ba, hai cầu và xóm bên suối của C, sân thoáng và bãi xe của A, nhịp dãy phố và tháp nhà thờ của B. Các nhà khác là khối thử bố cục. Mốc trước CP02 trong lịch sử cục bộ là `4e029e2c`.

## Đi thử

| Thao tác | Kết quả |
| --- | --- |
| 1–4, V | Chọn A–D, đổi góc nhìn từ bản đồ, góc ¾, mặt phố tới gameplay. |
| F, WASD, kéo chuột phải, cuộn | Đi bằng mắt Jade ở D, xoay và zoom. F lần nữa trở về camera gameplay tại chỗ. Góc Mặt phố là camera khảo sát tự do, dùng F để kiểm tra va chạm. |
| J | Tám điểm theo vòng từ rau quả qua kệ, thu ngân, tủ đông, hành lang, kho, bến nhận hàng rồi về cửa chính. Nút hiện tên điểm sắp tới. |
| B, L | Ẩn mái thủ công và chuyển qua 07:00, 12:00, 16:30, 22:00. Khi theo chân Jade, mái tự mở gần nhà. Dùng F để nhìn trần hoặc V để khảo sát mái. |
| N | Chuyển toàn cảnh hoạt động và sau dịch. Tắt điện, cất thực phẩm tươi và một phần hàng dự trữ, bật ba lớp độc lập. |
| E, P, O | So cạnh A–D, lá A–C và cách mở mái trong D. Xem dây leo bằng N hoặc Cây dại. |
| Bụi & lá khô, Cây dại, Dấu vết | Bật từng nhóm riêng. N đặt lại ba nhóm theo trạng thái chung. |
| R, H, Z, Esc | Đặt lại camera, ẩn giao diện, đổi giới hạn FPS của lab, trở ra bộ sưu tập. |

Cửa trượt, cửa phòng và cửa kho đặt sẵn ở tư thế mở. Đây là lượt đi thử kiến trúc. Quầy, hàng, bảng giá và thiết bị là đạo cụ. Cơ chế mua bán, loot, tương tác cửa, AI và bản xuất điện thoại nằm ngoài lượt này.

## Tiêu chuẩn tạo hình

1. **Tỷ lệ.** 1 block = 1 m cho The Creek. Không nhân lại tỷ lệ của các mesh mill cũ. Gốc giữa công trình, Y lên, mặt tiền +Z. Dựng sân và mặt bằng ở tỷ lệ thực, thử Jade, sau đó mới tăng bề dày khung. Giữ khoảng thông thủy, đường đi và cao độ tay. Kiểm tra lại ở góc nhìn người chơi. Với địa hình dùng bước 0,5 m hoặc 1 m.
2. **Mẫu đã duyệt.** Mở lại nhà gỗ bằng 9 rồi F4. [CottageVisit](../cottage_visit.gd) dùng profile 3, khung 2 và nội thất 1. So Jade ở điểm 7 và 8. [Khung C](../orchard_house.gd) có trụ 310 mm, đố cửa 265 mm, đà trên 305 mm và dầm 325 mm. Giữ các mốc đầu cho mặt tiền. Khung nhôm, tay nắm và mép kệ có tiết diện nhỏ hơn. Đồ B giữ mặt bàn và chân chắc. Mặt quầy 104 mm là lựa chọn của Alder. Mặt băng chuyền cao khoảng 1,09 m.
3. **Ba cấp hình.** Nhận ra mái bằng, khối tường và khoảng sân ở góc bản đồ. Đọc được vòm che ngang, biển men, ba dải kính, cửa giao hàng, các cụm máy và đường đi khi nhìn ¾. Chỉ khi đến gần mới cần tem giá, lưới xe đẩy, khe thông gió và giấy trên bảng tin. Những phần đổi đường bao, tạo bóng, có khe hở hoặc cần đọc ở nhiều góc dùng mesh. Vân, vữa, mép gạch và đốm màu dùng texture. Chữ khối nổi gộp nét ngang.
4. **Màu và vật liệu.** Khối lớn dùng kem sa thạch #dbc398, gạch chân tường #aa5941 và mái xám. Xanh lá sẫm #236355 nối mái che với quầy thu ngân và phân khu. Giữ vàng #f5b544 và đỏ #b74630 cho chỉ hướng, giá, cảnh báo và logo. Kim loại bắt sáng hẹp, gạch và nhựa đường nhám, kính pha lam, giấy và gỗ ấm. Không phủ màu nhấn lên toàn bộ nền. Chừa khoảng nghỉ ở sân, mặt mái và lối đứng trước dãy kệ.
5. **UV và độ sâu.** Hai mesh hộp chung, một loại vát 1 segment. Cạnh vát bị giới hạn ở 34% cạnh ngắn nhất. Cỡ thường dùng 12–24 mm trên kệ và đố, 28–48 mm trên cột, bệ và máy. Mặt phẳng có pháp tuyến riêng. Lấy UV cục bộ theo mét trước khi xoay, 16 px/m với nearest + mip. Chọn hướng vân theo thanh gỗ, dùng END cho khối đầu thớ. Gỗ ván lớn dùng pixel ×1,22 như C. Dùng cạnh C theo vật liệu trên bevel và giảm sáng tại mối nối. Giữ A và B để đối chứng. Giữ độ mềm bằng khối, tương phản thấp và độ nhám khi làm vải.
6. **Tiếp xúc.** Nhà gỗ mẫu dùng 16 ô/m. Cho cả siêu thị dùng trường R8 thưa hơn, 6 ô/m, 288 × 72 × 288, khoảng 5,7 MiB. Lấy mẫu quanh pháp tuyến ở mối nối, mở rộng trên sàn. Đây là xấp xỉ tĩnh. Bỏ qua chi tiết xoay chéo, chữ, thực phẩm có thể cất và lớp sau dịch. Tránh tô viền đen lên mọi cạnh. Kiểm tra chân tủ, cột trên bệ và vùng quanh gầm bàn ở cả sáng và tối.
7. **Đời sống.** Nhịp cột thay đổi theo cửa, logo lệch về lối vào và đường ống gom về phía hậu cần. Một mảng vá trên mái, một giá đào cạnh đường, một bản tin địa phương và cốc trên bàn nghỉ kể về ngày thường. Hàng đổi loại theo cụm, độ đầy khác nhau, có chỗ trống. Khi đóng cửa, còn lại xe đẩy, thùng hàng, tờ rơi, ván và dây leo. Giữ đường thoát rõ và cấu trúc nguyên vẹn.

## Dữ liệu và mô-đun

- [kit.gd](kit.gd) cung cấp `begin → at → box/base/hit/pane/word/light → finish`. Đặt node vào cây và đặt transform cuối cùng **trước** begin. Mỗi lần gọi at thay frame tuyệt đối trong hệ nhà. box chỉ vẽ, base thêm BoxShape, hit dành cho khối chặn gộp. Đổi layer ở ranh giới nhóm có cùng quy tắc ẩn và hiện.
- [creek_finish.gdshader](creek_finish.gdshader) dùng atlas R8 256² tạo tại chỗ, 16 ô 64². Instance color lưu màu tuyến tính, custom data lưu bevel, chỉ số mẫu, phát sáng, cờ đổi hướng vân. Hai mesh và atlas dùng chung, ma trận, ánh sáng và trường tiếp xúc theo từng nhà. Với công trình khác, chỉnh vùng chiếu sáng trong nhà và hiên, kích thước vùng lấy mẫu cùng offset ở cả shader và kit. Không nhân trường 3D nguyên cỡ cho mọi nhà.
- [storefront.gd](storefront.gd) tách ô kính theo hai biên, cửa mở, diềm mái, máy điều hòa, cọc và xe đẩy. [retail.gd](retail.gd) tách quầy, kệ, hàng, phòng phụ và lớp thời gian. [alder.gd](alder.gd) ghép khối 34 × 20 m, xoay 31° bằng [street_plans.gd](../street_plans.gd). [street_kit.gd](../street_kit.gd) quản lý đường, lô, bóng tiếp xúc mặt đất, cột và dây võng.
- Dùng Node3D kế thừa storefront cho nhà kế tiếp. Mẫu dưới đây lắp một mặt kính và hai cửa trong cùng hệ mét. Phần đóng khoảng trống, tường và mái do từng công trình xác định.

```gdscript
extends "res://scenes/dev/architecture/creek/storefront.gd"

func build():
    begin()
    at(0, 0, 4)
    store_window(-3.68, 3.68)
    sliding_entry(-5.)
    sliding_entry(5.)
    finish()
```

## Tư liệu và quyết định thiết kế

- Mặt kính dài đối diện sân đỗ lấy cảm hứng từ [ảnh Winn-Dixie năm 1975, trang 27](https://upload.wikimedia.org/wikipedia/commons/7/72/The_Rhododendron_%28serial%29_%28IA_rhododendronseri1975appa%29.pdf#page=27). Biển chữ nổi và màu nhận diện được đối chiếu với [tư liệu Winn-Dixie](https://pleasantfamilyshopping.blogspot.com/2009/06/lifestyles-of-winn-dixie.html). Dùng [Isom, Kentucky](https://spectrumnews1.com/ky/louisville/news/2023/07/27/family-run-grocery-store-survives-flood--reopens-) làm tham chiếu hiện đại cho khoảng trống giữa chân đồi và cửa hàng.
- Xem [ảnh nội thất siêu thị Mỹ](https://rarehistoricalphotos.com/vintage-supermarket-photos/) để lựa chọn quầy thu ngân, số dãy kệ và nhịp đèn. Tham khảo [sơ đồ kho và khu chuẩn bị của USDA](https://ageconsearch.umn.edu/record/313294/files/mrr590.pdf#page=55) cho tuyến cửa nhận hàng → kho, đóng gói → lối tiếp hàng. Khách đi cửa trái tới rau quả, hàng khô, hàng lạnh và thu ngân rồi ra cửa phải. Không sử dụng ảnh làm texture. Alder Foods là thương hiệu hư cấu.
- Tham khảo [quy trình environment art](https://80.lv/articles/the-stages-of-environment-art-in-gamedev). Duyệt khối từ xa rồi mặt tiền, mái và bốn mặt. Đi thử với Jade, so ảnh cùng camera, kiểm tra mối nối và lối đi. Xong cửa hàng bình thường mới bật lớp sau dịch. Chỉ chuyển sang nhà khác sau khi duyệt.

## Kiểm tra lại

Chạy từ thư mục game_mobile_3d trong bản local có đủ thư viện tham chiếu ArchitectureLab và Jade. Đặt thư mục ghi ảnh ở ngoài repo. Tham số base ghi bộ gốc và mẫu nhà gỗ, all chạy thêm C và D liền nhau. Nếu thư mục cùng cấp có approved/lot.webp và approved/walk.webp thì công cụ cũng xuất bảng so sánh.

```text
godot --path . --audio-driver Dummy --rendering-method mobile --rendering-driver d3d12 --windowed --resolution 1440x810 --fixed-fps 60 --script res://tests/review_alder.gd --quit-after 1800 -- <folder>/approved base
godot --path . --audio-driver Dummy --rendering-method mobile --rendering-driver d3d12 --windowed --resolution 1440x810 --fixed-fps 60 --script res://tests/review_alder.gd --quit-after 1800 -- <folder>/release all --alder
```

Kiểm tra cờ REVIEW DONE true cùng exit code. [Bài kiểm tra](../../../../tests/review_alder.gd) khởi tạo đúng scene của lab, lấy ảnh viewport sau draw, đi thật từ vạch vào kho và từ bến vào kho. Chín tuyến bổ sung đo tia ở hai bên thân và hai độ cao. Tia chỉ kiểm tra khoảng hở. Các bài headless test_architecture, test_cottage_visit, review_architecture_street kiểm tra hồi quy riêng. Giữ nguyên ngân sách FPS của lab trong bản chơi.

## Đo tại CP02

Godot 4.7.2, Windows D3D12, Forward Mobile, RTX 4070 Ti SUPER, cửa sổ 1440 × 810, MSAA 4×. Chạy cùng lệnh review với `--quit-after 2400 -- <folder>/bench perf --alder`. Không chụp ảnh khi đo. Bỏ 45 khung hình đầu rồi giữ 240 khung hình cho mỗi vị trí. So C → D trong cùng tiến trình, cùng camera thế giới, 13:30, HUD tắt. Mẫu nhân vật đứng yên. Số liệu viewport chỉ bao gồm thời gian render. D là cả điều chỉnh bố cục lẫn chi tiết cửa hàng.

| Cảnh | GPU trung vị (ms) | GPU P95 (ms) | CPU render trung vị (ms) | Lệnh vẽ hiện | Primitive hiện |
| --- | ---: | ---: | ---: | ---: | ---: |
| C mặt tiền | 1,97 | 3,17 | 0,167 | 29 | 46.550 |
| D mặt tiền | 3,49 | 4,22 | 0,181 | 77 | 119.614 |
| C Jade ngoài sân | 3,19 | 4,08 | 0,165 | 15 | 15.170 |
| D Jade ngoài sân | 3,07 | 4,68 | 0,162 | 45 | 82.434 |
| D giữa hai kệ | 3,13 | 4,67 | 0,168 | 64 | 140.854 |
| D mắt Jade | 3,18 | 4,69 | 0,173 | 105 | 256.520 |

Lượt chụp 60 mẫu trước đó ghi nhận P95 giữa kệ 13,38 ms. Kết quả thay đổi theo lượt, đặc biệt với xung GPU và tải chụp ảnh. Không diễn giải chênh lệch nhỏ ngoài sân thành tăng FPS. Chưa đo trên điện thoại thật và chưa đo chi phí nhiều cửa hàng đầy đủ cùng lúc.

- Từ lượt 3 đến bản giao, thu gọn 168 nhóm MultiMesh xuống 56, tắt bóng chi tiết hàng hóa, gom theo khu, giới hạn nhóm sản phẩm ở xa, bỏ qua nội thất bị mái che ở góc cao. Lệnh vẽ mặt tiền 155 → 77. Va chạm gồm 119 khối đơn giản riêng cửa hàng. Cắt theo camera có thể lộ chuyển tiếp khi qua ngưỡng mái.
- Đánh giá độc lập đã phát hiện các vách thừa ở bến hàng, bao bì đồng dạng và trùng chỉ dẫn. Đã sửa hệ tọa độ vách, tách nhóm hàng và chân đế, thêm bảng tin, đảo cây và đèn, căn vạch đường theo cửa. Kiểm lại bóng và góc cắt mái sau khi đi thử. Điều kiện duyệt tiếp theo là cảm giác của người chơi khi đi xuyên cửa hàng và khi quan sát từ góc gameplay.
