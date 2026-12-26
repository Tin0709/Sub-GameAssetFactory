# The Creek • Art Bible

ArchitectureLab → M → D · Sycamore Fork · bối cảnh Appalachia khoảng năm 1996

## Trật tự thiết kế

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
