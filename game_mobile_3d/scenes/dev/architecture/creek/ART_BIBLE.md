# The Creek • Art Bible

**CP10.5 · Nội thất và đạo cụ** — Dùng [Furniture Art Bible](CP048B.md) khi làm đồ rời, trang bị gắn tường hoặc vật trong cụm. Thử ẩn tên, kiểm lòng rỗng, vát cạnh chọn lọc, atlas theo mặt, tầm mắt và góc chơi trước khi chốt. Người chơi đã duyệt tổng thể CP10.5, giữ nguyên đánh giá riêng của từng vật.

**[CP10.6 · Bố trí, kết cấu và kiểm tra](CP106.md)** — Lấy mặt hoàn thiện làm chuẩn cho tiếp xúc và trục sử dụng làm chuẩn khi xếp đồ. Đo mút dầm sau vát, tách đợt kệ khỏi hàng, thử các lớp và mái với Jade. Khi vật đặt trên lô khác, chiếu các điểm đáy qua hệ tọa độ thế giới lên đúng tam giác chịu lực. Đối chiếu ở cùng máy, giờ và trạng thái. Chỉ thay nguồn sáng gây lỗi, giữ chuẩn màu và độ sáng chung. CP10.6 chờ người chơi xem.

ArchitectureLab → M → D · Sycamore Fork · bối cảnh Appalachia khoảng năm 1996

## Trật tự thiết kế

**Sân vườn.** Mọi vật đặt ngoài sân phải song song hoặc vuông góc với trục X/Z của thế giới. Chỉ dùng góc xoay quanh Y là 0°, 90°, 180° hoặc 270° sau khi tính cả hướng của lô. Áp dụng cho xe, cổng mở, bàn ghế, nhà chó, hàng rào, bồn cây, đá trang trí và lối lát. Căn cả cụm trước khi tạo hình, bóng tiếp xúc và va chạm. Thay đổi vị trí, khoảng cách và kích thước để tạo sự đa dạng. Giữ dáng lá 2D và độ nghiêng kết cấu bên trong từng mẫu. Kiểm tra từ trên cao và đi thử bằng Jade.

1. Đọc [tỷ lệ và bố cục CP02](README.md) và [thử nghiệm CP02.5](CP025.md). Đối chiếu trực tiếp nhà [Orchard](../orchard_house.gd), [nội thất](../furniture.gd), [Alder Foods](alder.gd). Một block phố bằng 1 m. Không nhân thêm tỷ lệ 0,896 của bộ cũ. Cao độ terrain theo nửa hoặc nguyên block. Đo ở mắt Jade và góc gameplay trước khi trang trí.
2. Xác định mặt tiền +Z, đường nhập hàng, cửa công cộng, lối cho nhân viên, khoảng xe xoay và nơi đặt máy móc. Dựng cửa hàng đang hoạt động trước. Tách hao mòn, cây xâm lấn và câu chuyện sau dịch. Tập trung vào vài dấu vết có nguyên nhân. Giữ mặt đứng đọc được trong bóng râm và nhìn được điểm đến từ phố.
3. **Khung C — Chunky Plus**. Mốc cột 310 mm, đố cửa 265 mm, dầm 305 mm. Tăng bề dày khung về phía tường, giữ lọt lòng. **Nội thất B — Chunky**. Mặt bàn dày 104 mm, chân 139 mm. Nắm kéo, viền và gối đủ lớn để đọc từ trên cao. Kiểm chiều cao sử dụng với Jade. Không phóng đồng loạt hay co nhân vật.
4. [Kit](kit.gd) dùng khối giữa tâm, hệ cục bộ at theo độ. Mesh cho hình bao, khoảng rỗng, khớp và phần đổ bóng. Dùng base/hit cho vật cản thật, box cho chi tiết, pane cho kính. Mặt phẳng lớn, vát hẹp ngoài mép, giới hạn 34% cạnh nhỏ nhất, vải mềm hơn. Thớ dọc theo gỗ, riêng đầu cắt. Atlas R8 nearest có mip, 16 px/m, ô gỗ ×1,22. Tránh kéo UV, tránh chồng hai bề mặt cùng hướng.
5. [Shader](creek_finish.gdshader) lấy tối tiếp xúc từ trường khối cục bộ R8 ở 6 mẫu/m. Vệt sáng ngắn chỉ ở cạnh lộ. E chọn A công thức gốc, B nửa, C theo vật liệu mặc định, D tắt. C giữ hệ số trong [bảng CP02.5](CP025.md), có phản chiếu lạnh trên kim loại, ấm trên gỗ, giảm đốm ở xa và trong khe. Kính thật, lá và vải tránh vệt trắng. P chọn lá thử nghiệm A cho nền, B mặc định, C cho điểm trang trí khi cần. Chưa áp dụng ngoài D.
6. [Ánh sáng](daylight.gd) riêng theo mặt bằng, dùng chung hệ tọa độ với shader và Jade. Giữ hướng nắng thật, tối dưới mái, hắt ở cửa và nền đêm lạnh. [Mái](cover.gd) có vùng trễ, giữ bóng trong lúc chuyển và khi đã ẩn. Tách các vùng che độc lập. Không chỉnh vật liệu gốc của Jade. N chuyển tình trạng, B kiểm tra bóng, O so cách cắt, L đổi giờ.
7. Chia MultiMesh theo công năng và vùng, dùng lại mesh, atlas, hình học cố định chỉ khi cùng mặt bằng và seed. Tách va chạm khỏi chi tiết. Rà chi phí cả phố cùng lúc, giữ căn cứ về phần cứng, renderer và số mẫu. Mốc PC không dự báo FPS điện thoại.

## Nhật ký các hướng đã loại

- Phóng to toàn bộ nội thất làm sai chiều cao sử dụng. Chỉ làm dày những phần định hình. Mép trắng đều khiến sứ và nhựa giống kim loại. Tô cả mặt dưới làm mất khe tối.
- Nới chữ chồng nhau và lấy mẫu tràn ô atlas gây nhấp nháy. Dùng bước chữ khít, chặn nửa texel theo mip thô. Khi thay góc kiểm tra cả các mặt chéo mà bộ dò thẳng trục bỏ qua.
- Ẩn luôn node mái làm lọt nắng. Alpha toàn mái gây lỗi sắp lớp. Dither toàn mái lộ lưới. Dùng vùng chuyển hẹp và giữ caster. Lỗ tròn xuyên cây làm lộ đường cắt, CP03 giảm dần từng cụm tán cùng thân theo độ che trước Jade, vẫn còn hạt khi phóng lớn.
- Tắt bóng hoặc trường tiếp xúc giúp giảm thời gian GPU nhưng mất độ sâu. Trên PC thử bỏ bóng mặt trời ở kệ cho trung vị 2,21 ms, bỏ trường tiếp xúc 2,63 ms so với 3,33 ms đối chứng. Không cộng dồn các chênh lệch. Tắt hàng bằng cách ẩn nhóm cha trong khi camera tự bật lại là phép đo vô hiệu. Kiểm tra số draw thực.
- So sánh các mốc giờ và quay lại cùng điểm sau khi bật/tắt mái. Quan sát ảnh trong lab, ghi nhận phản biện độc lập rồi mới chốt. Giữ bản tốt trước đó và video cục bộ. Xem [quy trình CP03](CP03.md).

## CP04 · Nhà ở trên Sycamore Fork

Đọc [sổ nhà ở, tham chiếu và số đo](CP04.md). M dùng phố D. U xem khu dân cư, 5–7 chọn nhà, J đi cùng Jade, F xem hướng sử dụng của từng điểm dừng. Dùng thẻ Chi tiết để so sánh mặt tiền và từng phòng. Không thay đổi mốc 1 m hoặc hoạt ảnh để ép một phòng vừa nhân vật.

- Chọn hộ gia đình, nghề, kỷ vật và đường đi trước khi đặt đồ. Đặt đồ theo hướng mắt nhìn từ ghế và cửa. Kiểm tra cả hướng nhìn ra ngoài cửa sổ. Chỉ gợi một mối liên kết qua đường, như cúp cá nhà Miller và áp phích Trout Derby ở Red Finch.
- [living.gd](living.gd) bổ sung đồ B vào kit có sẵn. Giữ bề dày khung, chân giường, nẹp, cánh tủ, phần lõm và mép vải. Tách bóng khối và nét vải màu. Dùng cùng mặt cắt, thay cách sắp xếp theo căn. [residential.gd](residential.gd) chứa ba mặt bằng thủ công, các đoạn mặt đứng, mái, sân, vùng phòng, cầu thang và điểm kiểm tra. Dựng nhà nguyên vẹn trước. Tách lớp wear, greenery và story khỏi nội thất sinh hoạt.
- Sàn trên dùng chung transform và trường tiếp xúc của nhà. Tách vật liệu tầng, nguồn sáng, kính và nhóm đồ theo sàn. Kiểm tra bóng sau khi ẩn mái, lúc đảo chiều trên thang và sau khi rời chế độ xem mặt bằng. Chỉ giản lược vát khi nhà ở xa và nội thất đã khuất. Không chia sẻ MultiMesh đang đổi LOD giữa những nhà ở khoảng cách khác nhau.
- Bài học loại bỏ. Đứng lọt một điểm không đảm bảo đi tới đó được. Phòng ngủ Miller từng kẹt ở tủ, nhà giặt Laurel ép sát lối sau, Hawkins thiếu đường vòng giếng thang. Kiểm tra đường liên tục, rồi replay với nhân vật thật. Chỉ ẩn sàn để lại đồ lơ lửng. Tắt toàn bộ node làm mất bóng. Đổi riêng mesh sang khối phẳng mà vẫn thu đỉnh theo bevel gây hở cạnh. Luôn đổi mesh và cờ shader cùng lúc.
- So cả phố, cả dãy và điểm ở trong nhà trước khi suy ra tác động hiệu năng. Một lượt đo P99 dao động chưa đủ quy nguyên nhân cho đèn đêm. Giữ tệp đo thô cùng ảnh ở local.

### 04.5 · Cấu kiện, nguồn sáng và đường đi

Xem [nhật ký và kiểm chứng](CP045.md). Kế tiếp trong cùng Goal là [04.6 · giao diện review](CP046.md). Hai bản đều chờ người dùng duyệt.

- Dùng trim_loop cho viền kín, wall_run cho vách nhiều cửa. Trụ góc giữ 376 mm, tấm ốp chạy giữa hai mặt trụ. Đồng bộ pha UV theo tọa độ nhà, giữ hướng thớ theo thanh. Khoét cửa và kiểm tra đường đi trước khi đặt thiết bị.
- Dùng mô-đun prints cho hình phẳng. Mặt tranh và màn hình dùng một quad. Họa tiết trên chăn, thảm, sách, bao bì lấy theo tọa độ trên cùng mesh. Giữ hình khối B và C, điểm tiếp xúc và cạnh hắt sáng theo vật liệu.
- Chụp cùng camera khi bật và tắt đèn, đo cả mặt nhận sáng. Đăng ký emitter theo tầng và nhóm, giới hạn nguồn gần bằng practicals. Tách trường sáng nền khỏi mặt ngoài. Giữ bóng vật cản khi cắt mái.
- Trước khi đề nghị duyệt, thêm tuyến qua từng cửa vào creek_travel.gd. Đi xuyên cửa, quay, dùng thiết bị rồi về, cả hai trạng thái. Kiểm tra thêm bằng creek_precision.py và creek_light_check.py. Giữ ảnh, bảng số và video ở local.

### 04.8B · Nội thất và đạo cụ

Đọc [Furniture Art Bible](CP048B.md) cho mọi nội thất và đạo cụ mới. Phương pháp CP04.8A đã được duyệt. [Bốn mẫu thử](CP048A.md) còn dùng để kiểm mối nối và so sánh ngay trong [Inspector](CP047.md). CP04.8B là chuẩn sản xuất đã duyệt.

### 05 · [Pine Hollow Motel](CP05.md)

Mốc CP05 đã được duyệt tại Sycamore Fork. Dùng chung bộ nội thất, atlas, bóng mái và Inspector. Kiểm tra khóa cũ, lối đi và ngân sách trước khi mở rộng sang công trình tiếp theo.

### 06 · [Sycamore Fork Volunteer Fire Department](CP06.md)

Đã duyệt · 5f9b6fe3. Kiến trúc công cộng một tầng, hai chiều cao trần. Dùng [Engine 1](pumper.gd) cho quy ước trục, bánh và phân cụm xe môi trường. Atlas stitch 512 × 640 nối vùng mới sau CP05. Luôn kiểm tra tường biên khu đất, thể tích quay xe, va chạm đạo cụ khi đổi lớp và mái ở trạng thái ổn định.

### 07 · [Ba cửa hiệu Main Street](CP07.md)

Đã duyệt tại f6bb37dc. Khi dùng lại dãy cửa hiệu, mỗi gian sở hữu tường biên trái, gian cuối khép đầu hồi. Mỗi mái có vùng cắt riêng. Duy trì chi tiết lớn ở tầm mắt Jade, các dãy hàng nhỏ dùng họa tiết liền khối. Vùng in mới ở cuối atlas 512 × 928, mã trên 287 tách khỏi chữ. Mã định danh 447 vị trí cũ đứng trước 105 vị trí mới. Đo lại ở cùng giới hạn khi camera tự động di chuyển vì lab có thể hạ về 30 FPS khi thiếu input.

### 08 · [Sycamore Fork Community Church](CP08.md)

Đã duyệt tại 8b0a3754. Kiểm tra cả thân tháp trên đường ngắm từ Jade đến camera. Khối cao có thể che lối đi trước khi Jade bước vào footprint. Khi đổi hàng ghế lấy giường tạm, đổi cả collider. Thử một tuyến đi xuyên suốt sau mỗi lần di chuyển cây. Kính dùng tranh pixel đục với vệt sáng theo hướng nắng riêng cho nhà thờ. Không dùng tọa độ cửa của nhà thờ cho công trình khác. Đo cả hai thứ tự bật và tắt trước khi kết luận về chi phí. Mở rộng cuối atlas và cuối danh mục để giữ nguyên dữ liệu đã duyệt.

### 09 · [Holloway Farm](CP09.md)

Đã duyệt tại baca2d6c. Dành lối chạy xe và vòng quay trước khi chia lô. Kiểm tra cây lớn ở cả tầm mắt và góc nhìn xa. Giằng cao đi với mái để bỏ che nhân vật nhưng giữ bóng. Phần gãy có nhóm đổ bóng riêng, tắt ngay khi đổi thời kỳ. Chiếu dải nắng cục bộ theo tim nan của từng khoang, thử cùng giờ bật và tắt. Đánh nhãn riêng hai bên máy kéo để các khoảng instance không chồng nhau. Khi thêm house10 trở lên, đọc cả hậu tố số và xếp khu mới sau danh mục đã duyệt. Xem tiêu chuẩn và giới hạn trong CP09.

### 10 · [Holloway Dale và địa hình đồng quê](CP10.md)

Chờ duyệt. Giữ móng phẳng và kiểm tra bằng Jade cả hai chiều. Dùng cùng mẫu cao độ cho đất, lá và va chạm. Địa hình C nối mặt tam giác giữa các đỉnh nửa mét. Ưu tiên lối đi, dáng cây trồng và đường bờ nhìn được ở nhiều cỡ. Thử gió, tầm nhìn và phân cấp ở cùng vị trí. Không coi cảnh thử nghiệm là bố cục chính thức.
