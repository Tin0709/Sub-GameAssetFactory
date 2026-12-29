# Preset đồ họa cho bản đồ Litematica

**Mở để chơi thử.** Mở `scenes/maps/m2_v1/MeadowBiomeReview.tscn` trong Godot và bấm **F6**. **F5** mở WorldMap với preset Forest tham chiếu. Map thử mặc định dùng Rìa rừng ẩm. Mở **⚙ Cài đặt → Đồ họa bản đồ** để chọn **Biome** và **Chất lượng** bằng chuột. **Hoàn tác** khôi phục lựa chọn trước đó. **F8** đổi biome, **Shift+F7** đổi chất lượng và **L** ẩn hoặc hiện HUD, gồm nút Cài đặt. **J** so sánh volume với fog chuẩn trong cùng preset. **F7** so hậu kỳ khi rời buổi trưa. Trên cả hai map, **T** chọn giờ, **Shift+T** bật đồng hồ và **F6** trong cửa sổ game chuyển trời quang/nhiều mây. Forest cũng có nút **Trời nhiều mây** trong Cài đặt. **H** tắt/bật sương và **B** so đồ họa gốc. WASD, chuột cuộn và Space dùng chung với WorldMap.

## Họa tiết bãi cỏ cho map mới

- Với map Litematica dùng renderer Mobile, chọn preset Rìa rừng ẩm hoặc đặt `meadow_print_strength` trong biome riêng. Mức 0 giữ nền gốc, Rìa rừng ẩm dùng 0,85. Trong gameplay, tìm **Địa hình & cây cỏ → Họa tiết bãi cỏ**. Thanh 100% dùng đúng mức của biome. Thanh 0% tắt họa tiết. Hoàn tác và lưu preset dùng menu hiện có.
- Nền cỏ và gốc cỏ dùng chung mảng xanh mát xen ngọn vàng. Màu phụ thuộc độ khô và họa tiết theo vị trí, nên hướng bóng vẫn đi theo giờ. Hạ **Họa tiết bãi cỏ** khi nền đã có nhiều chi tiết.
- Đường đất dùng chung `materials/trail_pigment.gdshaderinc` với The Creek. Khi import, giữ vật liệu `DI_V3_dirt`, `DI_V3_grass_top_0` và thông tin `dirt_*` hoặc `grass_*` trong bảng terrain. Chỉ tô đất lộ trên mặt ngang và phần mép pha đất ở ô cỏ kề cùng cao độ (sai số 2 cm). Không suy ra hướng bánh xe từ ô đất. Map thiếu bảng màu hoặc chỉ có đất bị vùi sẽ bỏ qua bước này. Forest dùng atlas tham chiếu riêng.
- Map cần vật liệu mặt cỏ thuộc nhóm grass (ground_grade 1). Kiểm tra mặt trên, chân cỏ, hoa, bậc đất và mép đường ở camera gần và xa. Vùng phủ màu bám tọa độ XZ theo mét. Cỏ thấp và thân xanh ở cỏ cao lấy mẫu theo gốc khi có cả bảng màu cỏ và đất. Hoa, đầu hạt và mặt đứng trên map này giữ vật liệu riêng.
- The Creek có bảng điều khiển riêng trong game ở **F6 → Mặt đất → Họa tiết nền**. The Creek dùng màu theo vùng của bản đồ và còn điều khiển họa tiết trên đường đất, bờ cỏ và đá. Hai hệ thống dùng chung `scripts/meadow_motifs.gd` và `materials/meadow_paint.gdshaderinc`. Mỗi map tạo một tấm 128 × 128 trong bộ nhớ. Không cần xuất texture theo diện tích hay tính lại ánh sáng gián tiếp.
- Dùng `tests/validate_biome_render_reuse.gd` trên Mobile để kiểm tra đổi giữa Rìa rừng ẩm và Đồng cỏ, thanh chỉnh, hoàn tác, lưu và tải. Dùng `scenes/dev/world/check_meadow_shade.gd` để kiểm tra The Creek.

### Mép bậc cỏ ở góc rộng

Hai shader dùng `meadow_step_height` và `meadow_step_wrap` trong `materials/meadow_paint.gdshaderinc`. Camera trực giao lấy chiều cao chiếu của nửa mét theo tỉ lệ chiều cao khung hình. Hiệu ứng bắt đầu khi bậc nhỏ hơn 3,8% và đạt mức tối đa ở 1,2%. Cận cảnh giữ màu cũ. Ánh sáng, bóng và lớp đất dưới chân bậc tiếp tục hoạt động độc lập.

- The Creek lấy độ phủ từ `bank_finish` và thanh **F6 → Mặt đất → Họa tiết nền**. Cần mặt cỏ có độ sâu tính từ đỉnh bậc. Camera bay phối cảnh vẫn dùng quy luật khoảng cách cũ. Chạy `scenes/dev/world/check_meadow_zoom.gd` với Mobile ở 960 × 540 để kiểm tra cả khi tắt và bật lại.
- Với Litematica, dùng `meadow_print_strength` và **Họa tiết bãi cỏ**. Cần giữ tên vật liệu cỏ, đất và cao độ của từng ô trong bảng địa hình. Mặt đứng lấy màu cỏ từ ô phía trong mép. Thiếu bảng màu, dùng atlas Forest riêng hoặc đặt mức 0 thì bỏ qua. Không cần bake thêm. Thử ở bậc có cỏ cạnh vách đá, vì map MeadowBiomeReview gốc chỉ có bậc đá.

### Đất nện và đường xe

Trong The Creek, chọn Đường mòn phía tây, Oxbow Lane, Mercer Barn hoặc Rừng thông. Thanh **F6 → Mặt đất → Họa tiết nền** điều chỉnh chung. Để so riêng, dùng hai thông số trong `MeadowCoverProfile` rồi mở lại scene.

- `trail_print` phối đá và đất nện trên mặt ngang đường đất. The Creek dùng 0,82. Hàm `trail_paint` nhận màu nền trước ánh sáng, mẫu từ `turf_ink`, hai giá trị biến thiên theo vùng và độ mòn bánh xe. Lối đi bộ dùng độ mòn bằng 0. Không cần thêm atlas.
- `track_blend` liên kết các vệt bánh trên mặt đường, The Creek dùng 1. Khi có hai hướng ở một góc cua, tính khoảng cách của cùng một điểm đến từng tim đường rồi mới trộn. Cần survey có ô 1 m, mã 9 hoặc 10 ở R, góc pháp tuyến G từ 1 đến 255 trên khoảng −π đến π, khoảng cách có dấu (B − 128) / 32 m. Đặt G bằng 0 cho đường đi bộ. Tạo lại dữ liệu từ đường của map mới theo `scenes/dev/world/tiles.py`. Không sao chép tọa độ của The Creek.

Cả hai giá trị mặc định bằng 0 khi chưa khai báo. Các map chỉ nhập Litematica chưa có hướng bánh xe. Đừng bật hòa vệt khi chưa có survey tương thích. Chạy `scenes/dev/world/check_track_joins.gd` với Mobile trên GPU, `check_trail.gd -- footprint` và `check_meadow_shade.gd` để kiểm tra. Phép đo tại trung điểm cạnh kiểm tra tính liên tục của khoảng cách ở cự ly gần, không đo màu cuối của mọi texel.

### Vệt đất quanh gốc cây trên bãi cỏ cắt ngắn

Trong The Creek, thử Mill Green ở cự ly gần và toàn cảnh. Chỉ vùng có nét đường trong `lane_chart` dùng cách lấy mẫu của đường. Cỏ ngoài vùng đó dùng cùng họa tiết biến thiên với đồng cỏ. Mặt đường trong sân Holloway vẫn dùng dấu bánh xe riêng.

Với map dùng hệ thống survey của The Creek, gọi `lawn_tree_contacts.gd` sau khi đã ghi địa chỉ sân. Map chọn cây theo danh mục của mình. Chỉ chiếu lên cỏ cùng cao độ, giữ nguyên RGB, vật cản, bóng động và thông tin vật lý. Alpha 101–244 của ô cỏ chứa tâm cách nhau 20 cm. Alpha 245–253 trỏ tới tối đa 9 cặp vị trí tương đối của những ô có hai gốc. Khi đầy bảng, giữ tâm gần giữa ô hơn. Một ô chỉ hiển thị tối đa hai gốc. Đặt cùng `lawn_pairs` trên cả hai vật liệu. Dùng `lawn_roots` từ 0 đến 1 để so riêng hiệu ứng ở gốc cây ven đường. Chế độ thử `root_ring` giữ dữ liệu cũ. Map Litematica chỉ có họa tiết chung sẽ cần dữ liệu vị trí cây để dùng phần tiếp đất này.

Kiểm tra bằng `scenes/dev/world/check_lawn_tree_contacts.gd` ở mặc định và với đối số `clean_grove`. Chạy thêm `check_ground_lanes.gd` và `check_track_contacts.gd` cùng thư mục.

### Cụm lá trên nền và cỏ nhìn nghiêng

The Creek bật `broad_shoots` và `grass_grazing = 1.0` trong `creek_meadow.tres`. Preset mới mặc định tắt cả hai. Đổi preset trước khi dựng bản đồ. Trong game, dùng **F6 → Mặt đất → Họa tiết nền** để so mức in trên đất. Thanh này không điều khiển độ phủ cỏ khi nhìn nghiêng.

- Khi dùng lại họa tiết, tạo một lần bằng `meadow_motifs.gd` với `bake(true)`. Truyền cùng trang và uniform `broad_shoots` cho nền và chân cỏ. Ba trong bốn cụm có nét chính rộng gấp đôi. Chỉ kênh B thay đổi, kể cả nét rơm dùng kênh này trên ruộng. Kiểm tra bãi trống có bóng cây, rìa ruộng và bậc đất khi xoay máy.
- Với cỏ dùng mipmap độ phủ, thêm `GAF_GRASS_GRAZING` cho biến thể cỏ cần xử lý và truyền `grass_grazing` từ preset. Shader dùng lại đạo hàm UV của atlas để giảm độ phủ khi mặt cỏ vừa bị ép mỏng vừa thiếu pixel. Chỉ tác động camera trực giao trong lượt vẽ màu. Giữ cách xử lý cũ cho camera phối cảnh, bóng đổ và hoa.
- Chạy `tests/validate_meadow_pattern.gd` và `scenes/dev/world/check_meadow_shade.gd` để kiểm tra các kênh, góc máy, preset và liên kết vật liệu. Map nhập dùng WorldMap vẫn lấy trang nét nhỏ mặc định.

### Giảm lặp trên bãi cỏ rộng

Khi bật họa tiết bãi cỏ, cả hai hệ thống dùng `turf_ink` trong `materials/meadow_paint.gdshaderinc`. Các vùng lấy mẫu lệch nhau theo số nguyên texel và hòa dần ở biên. Dùng XZ của địa hình và gốc cây trước khi tính gió, tính mip theo tọa độ ban đầu. Mặt trên và mép bậc cỏ ở The Creek phải dùng cùng hàm. Phần lối đi và nhựa đường vẫn dùng địa chỉ riêng.

Không cần thêm bản đồ màu hay bake. Mức họa tiết vẫn theo preset biome và thanh điều chỉnh hiện có. Để so riêng cách phân bố trong lúc phát triển, đổi uniform `varied_turf` trên tất cả vật liệu cỏ và nền cùng lúc. Mặc định bật. Chạy `tests/validate_meadow_pattern.gd` với renderer Mobile có thiết bị đồ họa. Bài thử kiểm tra nền mặc định, các hướng lặp cách nhau một hoặc hai lần chiều rộng trang và độ khớp khi dời khung nhìn. Chạy thêm `tests/validate_biome_render_reuse.gd` để kiểm preset và đổi map.

### Mặt đường nhựa và cầu ở The Creek

Đặt `MeadowCoverProfile.asphalt_print` cho từng biome. The Creek dùng 0,90. Mức 0 giữ họa tiết cũ của phố và lớp nhựa gốc ở ngoài thị trấn. Thanh **F6 → Họa tiết nền** điều chỉnh chung với đường đất, bờ suối và bãi cỏ. Khi so riêng mặt nhựa, giữ thanh ở 100% và đổi `asphalt_print` trên preset trước khi mở map.

- Dùng lại `materials/asphalt_paint.gdshaderinc` và trang `ground_motifs` theo trục XZ thế giới. Màu trả về là hệ số tương đối. Terrain áp dụng trước khi đổi sang tuyến tính và trước khi sơn vạch. Street Kit dùng bình phương hệ số trên màu tuyến tính của vật liệu. Giữ riêng vệt lốp, chỗ vá và cốt đường do bản đồ cung cấp.
- Bộ dựng của The Creek đánh dấu vật liệu đục qua byte alpha của MultiMesh. Giá trị 231 dành cho đường nhựa, 232 cho tấm lát, 235 cho nền cát, 254 cho mặt cầu nhựa. Map khác chỉ cần phân loại vật liệu tương ứng, giữ nguyên tỉ lệ nét vẽ. Không tô vật liệu gỗ, lan can hoặc vạch kẻ đường. Bản dựng nền xa `foothills` vẫn giữ màu cũ, chi tiết giảm theo kích thước pixel khi thu nhỏ.
- Chạy `check_meadow_shade.gd` để kiểm tra nhãn sau khi ghép lô và mức preset trên terrain, công viên và phố. Xem đường vào cầu Mill, cầu County 6 và Maple Street ở cả trời quang và có mây.

### Bờ đất và lòng suối ở The Creek

Trong World, mở F6 và chỉnh **Họa tiết nền**. Đặt về 0% để so với nền gốc. `MeadowCoverProfile.shore_print` chỉnh riêng phần bờ và nước. Mức mặc định của The Creek là 0,88. Preset chưa khai báo giữ mức 0.

- Dùng lại `materials/shore_paint.gdshaderinc` với hai kênh R và A của cùng trang họa tiết 16 texel/m. Dùng tọa độ thế giới cho mặt bờ và đáy. Đưa độ ướt, lượng cát, độ nông, sóng và khoảng cách tới bờ vào từ bản đồ riêng. Màu nền thay đổi trước khi thêm bọt nước, gợn chân và ánh trời.
- Bộ đọc của The Creek nhận bờ loại 3 và 5, nước loại 4 hoặc mã ghép bọt từ 30. Kiểm tra hai cạnh gần nhất trong phạm vi 0,31 m. Không vẽ viền giữa các ô nước có hướng chảy khác nhau. Chỉ điều chỉnh pháp tuyến chiếu sáng của mặt nước đổ đứng có bọt. Giữ nguyên mặt dùng cho độ sâu, chuyển động và va chạm.
- Kiểm tra bằng `check_shore.gd` và `check_meadow_shade.gd` trong `scenes/dev/world`. Xem cả góc ngược nắng tại Twin Ledges và bờ thoải ở Bến Reed. Map Litematica dùng bộ đọc khác cần tự cung cấp dữ liệu bờ và độ sâu.

### Nền và cây trồng ở đồng ruộng

Chọn **Đồng lúa** hoặc đi tới ruộng cỏ khô Price tại X=255, Z=439 để so sánh. **Họa tiết nền** điều chỉnh cả bờ và đất ruộng. **Bóng mây trên phố và đồng** điều chỉnh mức nhận mây của cây, luống rơm và cuộn rơm. Vẫn dùng khóa `ground/paving_clouds` để tương thích với preset F6 cũ. Giá trị 0 trên thanh này không tắt bầu trời hay bóng trên địa hình.

`MeadowCoverProfile.field_print` và `field_clouds` mặc định 0, The Creek dùng 0,93 và 0,84. Shader `field_paint.gdshaderinc` nhận màu, độ khô, độ mọc lại, luống và đất lộ từ map. Nó dùng chung trang họa tiết 128 × 128 của bãi cỏ. Bộ chuyển của The Creek đọc loại ô 6–8 và 16–19 từ survey. Ô bờ 19 chỉ mượn sắc ở ô lúa, ngô hoặc cỏ khô kề bên. Khi dùng ở bản đồ khác, ánh xạ loại đất theo bản đồ đó, giữ công thức vẽ và hệ tọa độ thế giới. Không cần xuất texture mới theo diện tích.

`harvest_light.gdshaderinc` dùng đồng hồ và vùng mây của SkyDrift. Chỉ giảm phần nắng ước lượng trên vật liệu khuếch tán. Màu trời hắt lại và sương vẫn do hệ ánh sáng chung tính. Rơm xếp luống dùng UV.x 0,3125 và không chuyển động theo gió. Phải kiểm tra chiều tam giác ở cả hai mức chi tiết bằng `check_cereal.gd` nếu chỉnh mặt cắt hay thứ tự đỉnh trong `haymaking.gd`.

### Đường phố dùng Street Kit

Trong The Creek, đến Mill Green hoặc Maple Street. Trong lúc chơi, **F6 → Mặt đất → Họa tiết nền** thay đổi độ rõ của hạt đá và các mảng lát. **Bóng mây trên phố và đồng** chỉnh cả đường, sân, mái, mặt tường hướng nắng và cây trồng. Thử Red Finch và Alder Foods để thấy sự chuyển tiếp qua sân và vỉa hè. Hai thanh độc lập. Thử 16:30, sau đó 22:00 để kiểm tra đèn. Preset cũ lấy mức mây từ profile khi thiếu khóa này.

Với map khác dùng cùng bộ dựng đường, bật `street_daylight` trước khi gọi `patch`. Dùng trang `ground_motifs`, cấp `painted_ground` và hai hệ số `paving_print`, `paving_clouds` của MeadowCoverProfile cho vật liệu sau khi tạo. Đăng ký vật liệu với SkyDrift, đồng bộ `street_day` với mặt đất. Street Kit dùng alpha 0,91 cho nền lát trung tính và 0,922 cho đường cát. Kiểm tra phân loại màu nếu đổi bảng màu. Các tấm phẳng được lập chỉ mục lúc dựng. Dùng `paving_contact.height(xz, sole_y, ground)` cho bóng chân trên mặt lát xoay quanh trục Y. Dốc và cầu riêng cần dữ liệu đỡ chân phù hợp hình học. Không cần bake lại ánh sáng. Map Litematica không sử dụng Street Kit vẫn dùng hệ vật liệu WorldMap.

Với công trình dựng bằng Creek Kit, gọi `lots.collect(plan, valley.mat, valley.cover_profile)` sau khi dựng các căn và trước khi bật SkyDrift. Nếu thêm công trình sau lúc này, cần đăng ký lại khi đổi tập công trình. Vật liệu tầng trên và biến thể hiên vẫn có lưới chiếu sáng riêng. Họa tiết sân dùng chung trang và tọa độ thế giới với đường. Chỉ chọn mặt trên ROAD/STONE ở độ cao sân ngoài nhà, loại bề mặt có hình in. Kiểm tra cao độ cục bộ và hộp nội thất nếu dùng loại nền khác.

`exterior_clouds` trong profile là hệ số nắng ngoài nhà, mặc định 0 cho map mới và 0,78 ở The Creek. Bầu trời có một đồng hồ dùng chung cho các lô. Shader ước lượng phần sáng theo hướng pháp tuyến và cường độ ban ngày trên màu khuếch tán. Trong bóng hình học, một phần ánh sáng môi trường cũng có thể dịu đi. Bỏ qua nội thất, đèn phát sáng và giữ phần phản xạ cộng thêm. Dùng `plain_exteriors` để tách riêng bóng mây công trình, `clear_county` để tắt mây toàn cảnh.

Chạy `scenes/dev/world/check_meadow_shade.gd` và `scenes/dev/world/check_walking_light.gd` trên renderer Mobile. Thêm `-- plain_street` khi mở World để xem lại vật liệu phố cũ, hoặc `-- clear_county` để cô lập tác động của trường mây.

## Duyệt ánh sáng xuyên suốt ngày đêm

Trước khi đặt một thay đổi làm mặc định, so cả chuỗi 07:00, 12:00, 16:30, 19:30 và 22:00 từ cùng vị trí, một lượt toàn cảnh và một lượt cận nhân vật. Giữ ánh sáng trưa đã duyệt làm mốc. Mỗi buổi có sắc thái riêng, nhưng màu vật liệu, chi tiết trong bóng râm và độ dễ nhìn của nhân vật phải nhất quán.

Cho đồng hồ chạy qua hai đầu của pha vừa chỉnh, lúc lên đèn, qua nửa đêm và khi trời sáng lại. Thử khi đứng yên và di chuyển, trời quang và nhiều mây, trong Forest và trên một map nhập khác bố cục. Nếu một đoạn sáng đột ngột, đổi tông hoặc làm mất chi tiết ở buổi liền kề, chỉnh lại đoạn nối trước khi duyệt.

### So sánh sương trên nền trời

Ở góc chơi, **H** bật hoặc tắt sương. Trên map dùng preset biome, **J** chỉ bật hoặc tắt sương không gian, vẫn giữ sương theo độ sâu. Khi đối chiếu, giữ nguyên giờ, thời tiết và camera. Với nền màu đặc có `fog_sky_affect = 0` và hệ số năng lượng nền bằng 1, nền trời ở xa phải giữ màu khi bấm H. Màu trên vật thể vẫn thay đổi theo quãng đường nhìn xuyên qua sương.

Godot Mobile xử lý màu nền khác nhau khi bật và tắt sương. Dùng `RenderSettings.mobile_clear_color` trong `scripts/biome_render_settings.gd` sau bước pha màu trời và thời tiết. Luôn truyền màu vừa tính cho khung hiện tại để tránh làm tối lặp. Không cần bake hay chỉnh riêng từng layout.

Chạy `--rendering-method mobile --script res://tests/validate_biome_fog_isolation.gd` từ dự án Godot có Forest local. Bài kiểm tra tạm ẩn hình học để đo riêng màu nền tại khung đầu và sau khi ổn định, dùng hai preset trên map nhập cùng Forest. Khi tự động hóa, chặn phím thật ở node bản đồ trong phiên test và chỉ phát các lệnh mô phỏng cần đo. Ghi lại cả `env.fog_enabled`, trạng thái sương không gian và lỗi của hiệu ứng khi gặp sai lệch.

## Phần dùng chung và phần riêng của bản đồ

| Hệ thống | Chỉnh theo biome | Chỉnh theo map |
| --- | --- | --- |
| Lighting | Hướng, màu, cường độ nắng và ánh môi trường, độ mềm và độ đậm bóng nắng | Vị trí đèn cục bộ và dữ liệu ánh sáng tính từ hình học |
| Atmosphere / Fog | Màu trời, màu sương, dải độ sâu, đường cong sương, cường độ ánh sương, độ suy giảm theo cao độ và cường độ theo giờ | Tâm, kích thước, extinction và màu tán xạ của từng vùng sương |
| Bloom | Ngưỡng, cường độ, độ lan và mức thích ứng theo giờ | Chọn mức chất lượng phù hợp với cảnh và thiết bị |
| Color Grading | Tonemapper, exposure, độ tương phản, bão hòa và texture sửa màu tùy chọn | Gán hoặc duplicate preset để tinh chỉnh cục bộ |
| Day/Night | Giờ bắt đầu mặc định, độ dài chu kỳ, các track màu, góc và cường độ | Chọn giờ mở map hoặc kế thừa preset |
| Weather | Resource chuyển giữa trời quang và nhiều mây, ảnh hưởng lên nắng, sương và màu | Chọn preset hoặc đặt thời tiết lúc bắt đầu phiên chơi |

Map portable dùng chung các pass sương và bloom với WorldMap. Preset Forest tham chiếu còn nạp LUT riêng và các trường ánh sáng gắn với hình học, được xác minh theo map trước khi dùng.

**Terrain Irradiance Path** là tùy chọn riêng của scene. Gán dữ liệu ánh hắt đã bake cho đúng layout và công thức radiance dùng chung. Để trống trên map mới để dùng ánh môi trường của biome. Forest gán dữ liệu của riêng scene này. Mã nhận dạng bake theo thông số radiance và shader bầu trời, còn các kiểm tra layout, mesh và vật liệu tiếp tục chạy khi nạp.

`biome_render_settings.gd` áp cấu hình ánh sáng, depth fog, bloom và color grading trên cả hai map. `biome_day_night.gd` điều khiển đồng hồ và mốc giờ, `biome_weather.gd` điều khiển chuyển tiếp và phối hiệu ứng thời tiết lên pha ánh sáng hiện tại. `forest_overcast.tres`, `woodland_overcast.tres` và `meadow_overcast.tres` đặt độ dịu nắng, thay đổi ánh hắt, màu sương và mức bão hòa riêng. Forest mặc định trời quang. Ba preset mây là thiết kế của GameAssetFactory.

**Ánh sáng → Mặt trời và bầu trời → Giữ sắc nắng theo giờ khi nhiều mây** ở mức 100% mặc định sẽ dùng các tham số màu của preset Forest Overcast. Preset giữ 50% sắc nguồn theo giờ và dịu 35% sắc ánh trời ở đỉnh đường cong, giữ nguyên luma tuyến tính của hai nguồn. Chọn **Trời nhiều mây**, đến bậc đá lúc 07:00, 16:30 hoặc 18:30 rồi so 0% và 100%. Đường cong **Phase Color By Hour** trong resource Weather đưa hiệu ứng về 0 quanh buổi trưa và ban đêm. Biome khác có thể đặt đường cong và mức riêng. Preset ánh sáng trước v164 thiếu thanh này sẽ mở ở 0%.

Gameplay và công cụ chạy kịch bản dùng chung `world.showcase.set_hour(hour)` và `world.showcase.set_weather(overcast, seconds)` cho cả Forest và map import. `overcast` đi từ `0` (quang) đến `1` (nhiều mây). Dùng `seconds = 0` để đổi tức thì khi chụp ảnh đối chiếu. Đổi preset bằng **F8** giữ giờ, mức mây và tiến trình chuyển thời tiết. Preset chưa cấu hình Overcast hiển thị trạng thái quang. Khi đổi về preset có Overcast, trạng thái thời tiết của phiên tiếp tục được áp dụng.

Map portable dùng một compositor cho camera. Sương chạy trước khi vẽ vật thể và adaptive bloom chạy ở giai đoạn hậu kỳ. Các vật liệu hỗ trợ spatial mist nhận sương từ volume. Vật liệu thông thường tiếp tục nhận depth fog. Mức Nhẹ, chế độ toàn cảnh và chế độ so sánh có đường dự phòng riêng. Các cache ánh sáng kiểm tra hình học, đèn cục bộ và vùng sương đặt theo tọa độ của map.

Trong preset portable, mở **Atmosphere and fog → Spatial mist** để chỉnh **Mist Scatter Color By Hour** và **Mist Scatter Energy By Hour**. Track màu đổi sắc ánh sáng tán xạ ở cùng độ chói tuyến tính. Track cường độ nhân với **Mist Scatter**. Cả hai giữ nguyên độ truyền sáng của volume và màu depth fog. Trời nhiều mây vẫn chuyển sắc bằng resource Weather. Track trống kế thừa giá trị cũ. Dùng giờ chia cho 24 cho trục ngang và khớp giá trị ở 0 và 1 khi đi qua nửa đêm.

Preset **Rìa rừng ẩm** dùng hai track này mặc định trên map thử và khi import với `--biome humid_woodland`. Sắc tán xạ hơi lạnh hơn quanh cụm đá lúc 07:00, 16:30 và 18:30. Để so riêng hai track trong Inspector, duplicate preset rồi bỏ Gradient và Curve mới ở bản sao. Mức **Nhẹ** và renderer Compatibility tiếp tục dùng depth fog. Dữ liệu đối chiếu riêng của Forest vẫn do preset tham chiếu và map Forest quản lý.

**Mist Entry Scatter By Hour** điều khiển lượng ánh tán xạ thêm trong 11 m đầu dọc theo tia sau mốc bắt đầu của spatial mist. Phần ánh thêm đạt cực đại từ 1,5 đến 6 m, sau đó giảm mượt. Các tia đi qua đoạn này vẫn mang lượng ánh đã tích lũy về camera. Curve chỉnh theo giờ và để trống khi biome chưa cần dùng. Thông số giữ nguyên extinction, dùng cùng thể tích và bộ đệm hiện có. Preset Forest bật ở hai dải sáng sớm và chiều. Để so trực tiếp, dùng **Cài đặt → Sương & hiệu ứng → Sương theo khoảng cách → Ánh tán xạ đầu lớp sương** lúc 07:00 hoặc 16:30. 0% khôi phục nguồn cũ. Preset lưu trước phiên bản 169 mở ở 0% nếu thiếu trường này.

**Mist Front Scatter By Hour** chọn khoảng tiến của phép lấy mẫu ánh tán xạ theo cùng tia trong dải đầu của spatial mist. **Mist Front Transfer By Hour** điều chỉnh riêng vị trí lấy mẫu truyền sáng. Hai curve dùng đơn vị mét và giờ chia cho 24. Rìa rừng ẩm dùng tối đa 0,85 m cho tán xạ quanh 07:00, 09:00 và 16:30, với đường truyền sáng giữ nguyên. Vào **Đồ họa bản đồ → Sương nhẹ trung cảnh** để giảm mức ảnh hưởng hoặc so với 0%. Map dùng preset này không cần texture hay cache riêng cho tính năng. Curve trống giữ giá trị 0 và chất lượng Nhẹ dùng depth fog.

**Mist Midground Clearance By Hour** giảm phần che sáng tích lũy của lớp sương nền, giữ giá trị tán xạ trong thể tích. Ảnh hưởng giảm dần từ 3 đến 9 m sau mốc bắt đầu sương. **Rìa rừng ẩm** dùng mức 0,55 vào sáng và chiều. Vào **Đồ họa bản đồ → Độ trong sương trung cảnh** để điều chỉnh riêng. 0% và preset đồ họa lưu trước v233 dùng độ truyền sáng trước đây.

**Độ trong của sương xa** điều chỉnh ánh tán xạ nền theo **Mist Rear Ambient By Hour** trong preset và **Mist Rear Ambient Region** của map. Region lưu tâm XZ, bán kính trong và bán kính ngoài theo mét. Phần sáng giảm mượt từ 5 đến 10 m phía sau độ sâu nhân vật. Độ truyền sáng, ánh nắng có hướng và đèn cục bộ giữ nguyên. Forest mặc định 100% lúc 07:00 và 16:30, về 0% hiệu ứng ở 12:00, 19:30 và 22:00. Preset lưu trước v232 mở thanh chỉnh ở 0% khi thiếu mục này. Spatial mist của biome thiếu curve hoặc region dùng đường trung tính. Forward Mobile dùng cùng lượt tích phân sương và thêm 32 byte tham số.

Trong **Local Mist Region** và **Additional Mist Region** của map portable, **Overcast Center Offset M** dời tâm sương dần theo mức mây. Vector tính bằng mét theo trục thế giới và áp dụng toàn phần khi 100% mây. Để vector bằng 0 để dùng một vị trí cho mọi thời tiết. Dùng thuộc tính này khi hai túi sương cùng che một lối đi hoặc khi muốn giữ dải sương ở phía sau cụm địa hình. MeadowBiomeReview đặt hai độ dời riêng để mở khoảng nhìn quanh cụm đá lúc nhiều mây. Kích thước vùng, hệ số extinction, màu tán xạ và profile sương nền giữ theo preset đã chọn.

Đặt **Local Diffuse Region** trong Inspector của map để chọn tâm, hai bán kính và tọa độ khoảng mở. Trong **Biome Graphics → Lighting**, chỉnh **Local Diffuse Strength** và **Local Diffuse By Hour**. Resource thời tiết có **Local Diffuse Scale** để giảm chênh ánh hắt khi nhiều mây. Cả Forest và map portable dùng cùng hàm shader cho đá, địa hình, cỏ và vật liệu nhân vật hỗ trợ. Forest dùng dữ liệu ánh sáng đã dựng theo hình học. Map portable dùng màu và cường độ ambient của biome hiện tại. Cân bằng và Đầy đủ có hiệu ứng, mức Nhẹ tắt. Trên MeadowBiomeReview, đi tới cụm đá lúc 07:00 hoặc 16:30 rồi bấm **Alt+J** để so sánh.

Nếu map có hai khoảng mở, đặt thêm **Additional Local Diffuse Region** trong Inspector với tâm, bán kính và vị trí nguồn riêng. Hai vùng dùng chung shader. Tại chỗ chồng lấn, shader hòa trộn theo độ ảnh hưởng của từng vùng. Với map import, cả hai cùng dùng **Local Diffuse Strength**, đường cong giờ và thời tiết của preset. Trong WorldMap, **Địa hình & cây cỏ → Đá và mặt đất → Ánh hắt ở bậc đá** cho phép so sánh riêng vùng thứ hai. Điểm dễ quan sát nằm gần X = −22,5, Z = −40,5 lúc 07:00 hoặc 16:30.

### Chiều sâu bóng trên bậc đá

Trong **WorldMap**, vào **L → Cài đặt → Địa hình & cây cỏ → Đá và mặt đất → Chiều sâu bóng trên bậc đá**. So 0% và 100% ở bậc bắc gần X = −24,5, Z = −40,5 hoặc thềm đông gần X = 42,5, Z = 33,5 lúc 07:00 hay 16:30. Phần ánh bù dùng bốn hệ số góc của mặt đá và hòa trộn trong cùng lượt nắng. Hai ô đá liền kề cùng cao độ dùng chung giá trị trên cạnh.

Scene cung cấp **Stone Shelf Corners** cùng **Stone Shelf Layout Sha256**. Mỗi texel RGBA8 giữ bốn góc theo thứ tự XZ 00, 10, 01, 11. Mã 128 là trung tính. Kích thước và gốc tọa độ khớp bản đồ địa hình XZ. **Stone Shelf Redistribution** trong preset quy định biên độ, mặc định Forest là 0,78. Cả hai đường vật liệu kiểm kích thước texture và SHA-256 của layout trước khi dùng.

Map import dùng **Đồ họa bản đồ → Chiều sâu bóng trên bậc đá**. **Rìa rừng ẩm** dùng mức 0,60 theo curve **Stone Shelf Redistribution By Hour**, rõ nhất lúc 07:00 và 16:30. Bậc đá nhận hệ số vào ánh sáng môi trường. Mức Nhẹ, góc toàn cảnh, Compatibility và preset thiếu curve dùng ánh sáng nền của biome. Khi đổi bố cục, cần tính lại trường góc cho layout mới.

Thêm `--stone-shelf` vào lệnh import có `--scene` để sinh và gán trường góc. Baker dùng NumPy, SciPy và Pillow. Texture **ImageTexture** RGBA8 giữ nguyên bốn mã góc, gồm cả kênh alpha. Biên nhận `stone_shelf/stone_shelf.json` lưu kích thước, gốc tọa độ và SHA-256 của layout và dữ liệu texel. Lệnh `python scripts/graphics/stone_shelf.py runtime.json thu_muc_moi` xuất bản PNG kèm biên nhận để khảo sát độc lập.

### Ánh trời trong sương rìa tán

Forest bật mặc định mức 100% trong **L → Cài đặt → Sương & hiệu ứng → Sương theo khoảng cách → Ánh trời trong sương rìa tán**. Đứng ở lối rừng lúc 07:00 hoặc 16:30 và so 0% với 100%. Nguồn này lấy ánh môi trường đang chạy nên hoạt động khi trời nhiều mây. Độ truyền sáng giữ nguyên, giữa trưa và ban đêm giữ cấu hình đã duyệt. Preset lưu trước v176 dùng 0% khi thiếu mục này.

Với map import có spatial mist, đặt **Mist Sky Scatter By Hour** và **Mist Sky Scatter Tint** trong preset. Trục Curve dùng giờ chia cho 24, nên đặt cùng giá trị tại 0 và 1. Gán **Mist Sky Field** trên node map. Resource dùng một Texture3D có kênh đỏ biểu thị độ che bán cầu của từng điểm, Origin là tâm texel đầu tiên bằng tọa độ thế giới và Spacing là bước theo mét giữa hai tâm. Bản đồ dùng lại cùng pass sương. Nếu map thiếu field, preset thiếu curve hoặc dùng mức Nhẹ hay Compatibility, đường render tương ứng tiếp tục theo cấu hình sương hiện có.

Forest lấy field che trời đã kiểm theo hình học spruce. Texture đó nằm ngoài Git. Map Meadow kiểm chứng đường gán field với dữ liệu kiểm thử. Scene Meadow chơi thông thường vẫn dùng preset đã có.

**Mist Dusk Sky Scatter By Hour** điều khiển riêng ánh trời trong sương khi chuyển tối. Forest mặc định đạt 1,8 lúc 19:30–20:00 và giảm dần về 0 lúc 21:00. Trong **Sương & hiệu ứng → Sương theo khoảng cách → Ánh trời trong sương chạng vạng**, kéo 0% để so ở lối rừng. Curve dùng cùng trường che trời và màu tán xạ với **Mist Sky Scatter By Hour**. Khi hai curve chồng nhau, hệ thống lấy mức lớn hơn. Preset trước v180 giữ mức 0% ở thanh mới. Biome import muốn dùng có thể đặt curve riêng và gán field che trời của map.

## Import map tiếp theo

1. Từ thư mục `GameAssetFactory`, chạy lệnh dưới đây để tạo dữ liệu map và scene chơi thử. Với `bounds`, cạnh ngoài lấy từ vùng chọn của schematic và giữ cả vùng đệm rỗng. Chế độ `markers` dùng vòng Red Wool 100 × 100 của WorldMap. Cả hai kiểm tra slab, tall grass, vùng chồng lấn và block chưa hỗ trợ.

   ```powershell
   python scripts/import_world_map.py "C:/Maps/MapMoi.litematic" --border bounds --output game_mobile_3d/assets/maps/map_moi --scene game_mobile_3d/scenes/maps/MapMoi.tscn --biome humid_woodland
   ```

   Ví dụ, để map mở ở chạng vạng với 35% mây, dùng mức Cân bằng và lấy Y = −2,25 m làm mốc sương của lòng trũng, thêm `--quality balanced --start-hour 19.5 --start-overcast 0.35 --atmosphere-base-y -2.25` vào lệnh trên. `--quality` nhận `essential`, `balanced` hoặc `full`. Các tùy chọn này cần `--scene` và chỉ ghi vào scene mới. Khi bỏ qua `--atmosphere-base-y`, importer lấy trung vị của cao độ mặt địa hình trên cùng ở mỗi cột trong ranh giới chơi, rồi lưu mốc này trong scene. Mốc Y tính theo hệ tọa độ Godot sau import. Chiếu sáng theo bố cục, vị trí đèn và vùng sương cục bộ vẫn chỉnh trên node map.

2. Trong Godot, mở `scenes/maps/MapMoi.tscn` và bấm **F6**. Chọn `--biome meadow` cho Đồng cỏ ven rừng hoặc `--biome humid_woodland` cho Rìa rừng ẩm. Muốn thêm biome, lưu một bản sao của preset portable dưới `assets/graphics/biomes/ten_biome.tres`, rồi truyền `--biome ten_biome`. Thêm `--compare-biome ten_biome_khac` để đặt preset thứ hai trong menu **Biome** và phím **F8**. Khi để importer tự chọn, Đồng cỏ ven rừng có preset đối chiếu là Rìa rừng ẩm. Các biome khác có preset đối chiếu là Đồng cỏ ven rừng. Importer kiểm tra cả hai resource `BiomeGraphicsProfile` và các dependency trước khi ghi map. Nếu bỏ `--biome`, scene dùng Đồng cỏ ven rừng. Cả thư mục đầu ra và file scene phải là đường dẫn mới khi dùng `--scene` để giữ các chỉnh sửa trên map đã có. Để chỉ xuất dữ liệu, chạy lệnh với `--output` và kiểu ranh giới phù hợp.
3. Dùng **Cài đặt → Biome** hoặc **F8** để so các preset ngay trên scene vừa tạo. Lựa chọn trong game áp dụng cho phiên hiện tại. Để lưu mặc định, đặt **Biome Graphics** và **Biome Quality** trong Inspector rồi lưu scene. Thêm preset đối chiếu vào **Comparison Biomes**. Mục **Biome Map Overrides** ở node gốc cho phép đặt **Start Hour** (giờ thập phân, ví dụ `19.5` là 19:30), **Start Overcast** (`0` quang đến `1` nhiều mây) và **Atmosphere Base Y** (cao độ mốc theo hệ tọa độ Godot, tính bằng mét). `-1` kế thừa giờ hoặc mây từ preset. `inf` lấy cao độ điểm xuất phát.

   Khi **Comparison Biomes** trống hoặc preset vừa chọn trong Inspector trùng với lựa chọn đối chiếu duy nhất, menu tự thêm một preset để so ngay. Rìa rừng ẩm làm đối chứng cho Đồng cỏ ven rừng. Đồng cỏ ven rừng làm đối chứng cho các biome khác. Nếu danh sách đã có preset đối chiếu dùng được, menu giữ danh sách đó.
4. Giữ nguyên asset registry và kiểm tra các block mới, mép map, chỗ spawn và đường đi sau import. Trong cửa sổ game, **V** mở góc nhìn từ trên xuống và tự căn theo ranh giới của map import. Bấm **V** lần nữa để về góc chơi và mức zoom trước đó.

Trên map import, **Save mix** lưu các thanh chỉnh, biome và mức chất lượng của phiên hiện tại. **Load mix** khôi phục cả ba nếu preset biome có trong **Biome Graphics** hoặc **Comparison Biomes** của map đang mở. Khi chuyển bộ chỉnh sang map thiếu biome đó hoặc mở file lưu cũ, game áp dụng các thanh chỉnh với biome và chất lượng đang chọn. Đồng hồ và thời tiết tiếp tục chạy theo map. **Hoàn tác** khôi phục bộ chỉnh trước lần nạp.

Quy trình trên đã chạy với `Testing.litematic` (50 × 50 m, 5.632 cell) trên Godot Forward Mobile/D3D12. Cùng scene chạy Rìa rừng ẩm và Đồng cỏ với cùng shader. Đã kiểm tra năm mốc giờ, trời quang/nhiều mây, đi lại, mức Nhẹ và góc toàn cảnh. OpenGL Compatibility đã qua bài kiểm tra depth fog dự phòng. Kiểm thử điện thoại và các kiểu thời tiết ngoài quang/nhiều mây còn mở.

Khi chuyển sang preset không dùng spatial mist hoặc bloom thích ứng, renderer giải phóng bộ đệm riêng của hiệu ứng đó và dùng fog/glow tích hợp theo preset mới. Chuyển lại dựng lại hiệu ứng trên cùng camera. Với `Testing.litematic` ở 19:30 trên Forward Mobile/D3D12 (640 × 360), đổi sang Đồng cỏ giải phóng 2.017.840 byte bộ đệm do hai hiệu ứng quản lý. Quay lại Rìa rừng ẩm giữ giờ và khôi phục ảnh trùng từng pixel trong bài đo camera cố định.

### Tạo bake ánh trời cho layout mới

Với map đã import và dùng preset portable, bake tính phần ánh trời tới từng góc mặt khối dựa trên đá, đất và bậc địa hình xung quanh. Shader nhận màu và cường độ ánh môi trường của biome theo giờ và thời tiết khi chơi. Biome đặt mức ảnh hưởng trong **Biome Graphics → Lighting → Terrain Irradiance By Hour**. Shader dùng ánh môi trường thông thường nếu thiếu bake, bake sai layout hoặc vật liệu đã đổi, preset thiếu curve, hoặc chạy mức Nhẹ hay Compatibility.

Từ thư mục `GameAssetFactory`, chạy với Python có NumPy. `$godot` trỏ tới tệp thực thi Godot.

```powershell
python scripts/graphics/bake_map_irradiance.py --godot-bin $godot --scene res://scenes/maps/MapMoi.tscn --output res://assets/maps/map_moi/terrain_irradiance-v1.local.res
```

Gán đường dẫn đầu ra vào **Terrain Irradiance Path** của node gốc. Chọn tên mới để bake lại sau khi sửa layout. Tệp đầu ra được giữ local. Lệnh tự dọn các buffer trung gian và từ chối ghi đè gói đã có. Gói mới tự tính độ che do vách và mái cho cỏ thấp và cỏ cao. Thêm `--cutout-canopy` nếu map cần tính thêm độ che từ các khối lá.

### Tạo gói ánh sáng và sương cho cùng layout

`--bundle-dir` thay `--output` khi muốn bake cả ánh trời đến bề mặt và ánh trời chiếu vào sương. Lệnh đọc layout từ scene và dùng chung bản export địa hình, gồm độ phủ alpha nếu có khối lá import.

```powershell
python scripts/graphics/bake_map_irradiance.py --godot-bin $godot --scene res://scenes/maps/MapMoi.tscn --bundle-dir res://assets/maps/map_moi/lighting-v1
```

Thêm `--sunlit-mist` khi map dùng preset có **Sunlit Mist By Hour**, chẳng hạn Rìa rừng ẩm. Vách đá, bậc và công trình đều có thể tạo mép nắng trong sương. Khi layout có khối lá, gói dùng thêm độ phủ alpha của tán. Bước này cần SciPy và dùng hướng nắng của biome đang gán cho scene. Godot Mobile mở cửa sổ ngắn để lưu texture 3D. Có thể thêm `--rendering-driver d3d12`, `vulkan` hoặc `metal` theo máy dùng để bake.

Khi muốn có nắng trong sương vào giờ khác, chỉnh **Sunlit Mist By Hour** của biome trong Inspector rồi lưu scene và chạy lại bake vào thư mục mới. Trục giờ của curve đi từ 0 ở 00:00 đến 1 ở 24:00. Công cụ lấy mẫu những đoạn curve dương. Khoảng cách giữa các mẫu là 15 phút nếu vừa atlas, và có thể tăng lên 30 hoặc 45 phút với đường cong dài. Atlas giữ tối đa 32 mẫu. Dùng `--bundle-dir` mà bỏ `--sunlit-mist` nếu preset chưa cần lớp nắng này. Khi đổi preset hoặc chỉnh hướng nắng, trường cũ chỉ đóng góp ở những giờ có mẫu và khớp hướng. Chạy lại bake nếu muốn áp dụng các giờ hoặc hướng mới.

Lệnh in đường dẫn để gán vào **Terrain Irradiance Path**, **Terrain Mist Visibility Path** và **Terrain Sunlit Mist Path** nếu có. Chọn một thư mục mới cho mỗi lần bake. Chỉ thư mục gói thành phẩm được giữ lại. Khi map chưa gán gói, layout đổi hoặc preset thiếu đường cong tương ứng, shader dùng đường ánh sáng và sương dự phòng hiện có. Giữ gói `.local.res` trên máy.

### Bake từng trường để phân tích

Khi cần giữ riêng dữ liệu export để bake sương theo tán, dùng ba bước dưới đây với `$bakeWork` trỏ đến một thư mục mới ngoài repo.

```powershell
$bakeWork = 'C:/Research/MapMoi-irradiance-v1'
& $godot --headless --path game_mobile_3d --script res://tools/export_world_map_terrain_light.gd -- "$bakeWork/layout" res://scenes/maps/MapMoi.tscn
python scripts/graphics/terrain_irradiance.py --source "$bakeWork/layout" --output "$bakeWork/bake"
& $godot --headless --path game_mobile_3d --script res://tools/pack_world_map_terrain_light.gd -- "$bakeWork/bake" res://assets/maps/map_moi/terrain_irradiance-v1.local.res
```

Bộ export lấy tọa độ các cụm cỏ của map portable. Bộ bake lấy hai mẫu ánh trời, gần gốc và cao hơn trên lá, rồi tính độ che và phản xạ từ địa hình. Map có khối lá import có thể thêm `--cutout-canopy` **sau đường dẫn scene** ở lệnh export để đưa độ phủ alpha của vật liệu lá vào phép tính. Lệnh Python và lệnh pack giữ nguyên. **Ánh trời theo địa hình** điều chỉnh cả hai mẫu theo mức của biome và giờ hiện tại. Chỉ các nhóm cỏ chứa mẫu bake dùng biến thể vật liệu ánh trời. Các nhóm còn lại dùng shader cỏ cơ sở. Map chưa có gói dùng ánh sáng mặc định của biome. Gói cũ vẫn dùng được và có thể bake lại để thêm độ che của địa hình lên cỏ.

Để phần **Ánh sương theo địa hình** cùng tính độ che của tán, chạy `python scripts/bake_terrain_mist_visibility.py <runtime.json> <duong-dan-moi/sky> --cutout-export <layout/metadata.json>`. Tham số cuối trỏ đến JSON của bước export `--cutout-canopy` ở trên. Pack `sky.json` bằng `res://tools/pack_terrain_mist_visibility.gd` trong một phiên Godot có renderer, rồi gán `.res` vào **Terrain Mist Visibility Path**. Bản bake dùng cùng lưới và texture R8, chỉ điều chỉnh ánh trời chiếu vào sương. Thanh chỉnh hiện có và curve của biome áp dụng cho gói này.

Khi một cột địa hình có khoảng rỗng giữa hai lớp khối, trường ánh trời kiểm lại các tia có thể đi qua phần rỗng đó. Tia gặp đá thật vẫn bị chặn, tia gặp lá giữ độ truyền qua tán. Cột đặc liên tục dùng đường tính cao độ hiện có. Bake lại bằng `--bundle-dir` vào thư mục mới nếu muốn áp dụng cho map có lối dưới cầu hoặc dưới mái.

Bake có tán lá mới lưu chữ ký của hình học, UV và phần alpha dùng để che ánh trời. Đổi riêng màu RGB vẫn dùng được bake. Nếu nguồn che sáng thay đổi, map dùng ánh môi trường của biome cho đến khi bake lại. Gói bake cũ vẫn mở được. Bake lại gói cũ nếu muốn xác minh nguồn lá khi mở map.

Khi tạo gói mới, bộ truy tia phân biệt mặt trên và mặt bên ngay cả khi tia bắt đầu trên đường chia voxel. Chọn đầu ra `.local.res` mới để giữ gói cũ làm đối chứng.

### Nắng trong sương theo tán và địa hình

Dùng bản export địa hình của chính map để bake ánh nắng trong sương. Với map có khối lá, tạo bản export bằng `--cutout-canopy` để đưa độ phủ lá vào phép tính. Làm trong thư mục làm việc mới. Ví dụ dưới đây dùng `$mapScene` và `$runtime` của cùng layout đã import.

```powershell
& $godot --headless --path game_mobile_3d --script res://tools/export_portable_sun_directions.gd -- $mapScene "$bakeWork/sun-directions.json"
python scripts/bake_terrain_mist_sunlight.py $runtime "$bakeWork/layout/metadata.json" "$bakeWork/sun-directions.json" "$bakeWork/sunlit"
& $godot --path game_mobile_3d --rendering-method mobile --script res://tools/pack_terrain_sunlit_mist.gd -- "$bakeWork/sunlit.json" "$bakeWork/sunlit.local.res"
```

Gán gói đầu ra vào **Terrain Sunlit Mist Path**. Preset **Rìa rừng ẩm** đặt **Sunlit Mist By Hour** vào sáng sớm và chiều, với giới hạn sáng tương đối 0,60. Trong **Cài đặt → Đồ họa bản đồ → Nắng trong sương**, so 0% và 100% tại 07:00 hoặc 16:30. Preset lưu trong gameplay giữ mức thanh chỉnh. Map thiếu gói, layout hoặc alpha lá đã đổi, giờ thiếu mẫu hướng nắng, chất lượng Nhẹ và Compatibility dùng ánh sáng sương hiện có. File bake nhị phân được lưu local.

Gói chỉ có địa hình kiểm SHA-256 của layout và xác nhận map đang mở không có khối lá import. Nếu thêm khối lá sau khi bake, tạo gói mới để sương dùng đúng bóng tán.

Bản bake nắng mới truy tia qua các nửa khối đặc. Ánh sáng có thể đi dưới cầu, mái nhô và slab đúng theo khoảng trống của layout. Định dạng texture và shader lúc chơi giữ nguyên. Gói cũ vẫn mở được. Chạy lại `--bundle-dir ... --sunlit-mist` vào thư mục mới nếu muốn cập nhật một layout có lối chui hoặc nhiều tầng.

Forest F5 dùng **Sunlit Mist Response By Hour** với atlas hướng nắng đã có. **Cài đặt → Sương & hiệu ứng → Sương cục bộ → Cân nắng trong sương** cho phép so mức cân mặc định với 0%. Phần nắng tán xạ ở sáng sớm và chiều giảm dần theo độ sáng của nguồn sương tại mỗi điểm. Thử ở lối tây hoặc bậc bắc. Preset trước v255 thiếu thanh cân mở ở 0%. Preset mới lưu mức đã chọn.

### Texture mặt trên khối cỏ

Biome dùng atlas địa hình đã xác minh có thể đặt **Source Grass Top Atlas Scale** để tăng tỷ lệ dùng tile thay thế trên mặt cỏ hướng lên. Mặt bên dùng curve phối atlas hiện có. Forest F5 dùng tile mặt trên đã đối chiếu PIX ở mức 100% lúc 07:00 và 16:30. Giờ trưa và tối tiếp tục dùng bảng màu đã duyệt. Xem riêng hiệu ứng qua **Cài đặt → Địa hình & cây cỏ → Đá và mặt đất → Texture mặt trên khối cỏ**. Thanh **Phối texture khối cỏ** vẫn điều khiển mức chung. Preset trước v256 thiếu thanh mới mở ở 0%.

**Chân cỏ theo mặt nền** trong **Địa hình & cây cỏ → Cỏ, hoa và tương tác** dùng chung atlas và đường cong phối mặt trên của biome. Trong resource, đặt **Source Grass Root Contact Ev** để chọn mức tối ở chỗ chân lá chạm đất. Forest dùng 0,31 EV ở mức tối đa rồi giảm dần từ gốc lên ngọn. Mức 0% trên thanh chỉnh giữ màu gốc cũ. Map cần adapter vật liệu cỏ và tile mặt trên thay thế hợp lệ để bật. Map thiếu atlas, preset không khai báo hiệu ứng và recipe trước v257 thiếu thanh này dùng màu gốc cũ.

Map Litematica chọn **Rìa rừng ẩm** cũng có **Chân cỏ theo mặt nền** trong **Cài đặt → Đồ họa bản đồ**. Trong resource biome, đặt **Grass Root Contact By Hour** theo trục giờ chuẩn hóa và nhập độ tối ở chân lá bằng EV. Rìa rừng ẩm đạt 0,31 EV lúc 07:00 và 16:30. Các mốc 12:00, 19:30 và 22:00 có giá trị 0. Trên Godot Mobile, cỏ thấp và thân lá xanh của cỏ cao dùng màu lấy từ atlas địa hình mà map đã chọn và cùng công thức giảm sáng với Forest. Cả ba mức chất lượng đều dùng được. Map mới giữ pipeline hiện có khi chưa có đường cong, atlas đủ cặp cỏ/đất hoặc chạy Compatibility. Preset gameplay lưu trước v258 tiếp tục mở ở mức trung tính trên map import.

**Ánh sáng lúc chạng vạng** · Trong Forest, quan sát cỏ và mặt khuất trên bậc đá khi đồng hồ đi từ 18:30 đến 19:30. Mở **Ánh sáng → Mặt trời và bầu trời**. Thử riêng **Sắc ánh trời theo giờ** vào 19:05 và **Tắt nắng dần lúc chạng vạng** vào 19:12. Mặc định cả hai ở 100%. Đặt một thanh về 0% sẽ tắt cả thành phần đó, kể cả các điều chỉnh trước đây của nó.

- Forest dùng **Ambient Tint By Hour** với giờ chia 24. Trọng số đi từ 0 lúc 18:30 xuống −0,24 lúc 19:05 rồi về 0 lúc 19:30. Độ dốc bằng 0 ở ba mốc. Nhánh âm dùng **Ambient Tint Negative Ratio** để làm ấm màu ánh hắt trong khi giữ độ sáng tuyến tính. Cùng nhánh này còn dùng cho 09:00 nên hãy kiểm lại buổi sáng nếu thay tỷ lệ RGB.
- Với map nhập, chọn preset trong Inspector và đặt đường cong riêng quanh thời điểm chuyển màu của biome. **Rìa rừng ẩm** có màu đích riêng lúc 19:30. Không cần bake để dùng đường cong màu. Khi dùng nguồn nắng đã hiệu chuẩn của Forest, **Dusk Key Fade Hours** tính bằng giờ thực trên đồng hồ trong game, từ 18,65 đến 19,5 (18:39–19:30). Map dùng **Day Night** riêng điều khiển năng lượng nắng bằng đường cong của preset.
- Forest giảm dần phần nắng còn lại trên mặt đứng của bậc đá từ 18:39. **Dusk Key Departure Shape** là 0,62. Hai mốc xoay bóng vẫn là 19,392 và 19,412 giờ. Giữ nguyên giờ xoay khi chỉ muốn đổi độ dịu của nắng.
- Trên map dùng **Day Night** riêng, mặc định giữ nguyên đường cong nắng. Nếu nắng tắt quá muộn, thử trên bản sao của preset với **Dusk Key Fade Hours** = (18, 19.5), **Dusk Shadow Handoff Hours** = (18, 18.75, 18.85) và **Dusk Key Departure Shape** = 0,18. Khi thanh ở 100%, nắng giảm dần tới 82% mức gốc lúc 18:45, giữ tỷ lệ đó đến 18:51 rồi trở về đúng đường cong lúc 19:30. Ba mốc này chỉ điều khiển độ sáng trên map nhập. Không cần bake hoặc đổi hướng bóng. Đặt Shape về 0 để bỏ hiệu ứng. Khi tùy chỉnh, giữ 12 ≤ giờ đầu ≤ X < Y ≤ Z < giờ cuối ≤ 24 và kiểm tra nắng không tăng sáng trở lại lúc gần tối.
- Chạy thử trời quang và 75% mây. Kiểm cả vùng tán cây, bậc đá đón nắng, vòng sáng quanh người và hai đầu đoạn chuyển. Chạy thêm bài kiểm tra `tests/test_world_map_ambient_tint.gd` để kiểm màu, độ sáng, thanh chỉnh, lưu nạp và khả năng chuyển sang map khác.

**Nhân vật sau tán cây** · Mở **Nhân vật → Ánh sáng trên nhân vật → Ánh sáng trên phần bị cây che**. So 0% với 100% lúc 09:00 và 16:30 khi đầu, vai đi qua vùng lá có nắng. Phần bị che có mặt trên và cạnh sáng nhẹ, còn phần lộ giữ vật liệu gốc. Hai skin dùng chung thanh này. Preset đã lưu từ v264 trở về trước thiếu trường mới sẽ dùng 0%.

Khi thử **Dáng nhân vật sau tán**, đi từ sau tán ra trước rồi nhảy sát mép lá. Dáng phải còn hiện ở phần bị che cho đến khi nhân vật ra khỏi tán. Lượt vẽ phần nhìn thấy đánh dấu stencil 121 trước khi tô phần bị cây che ở 122. Shader chỉ dịch độ sâu 2,5 cm để tránh các bề mặt gần trùng nhau. Màu và độ đậm vẫn theo giờ và zoom. Đúng 12:00 Forest giữ cách mở tán sẵn có. Dùng `test_world_map_skin.gd` với Mobile D3D12 hoặc Vulkan để kiểm tra cả ba vị trí. Map dùng cùng cơ chế stencil không cần dữ liệu bake mới. Map nhập chỉ có block lá dùng **Mở tán lá trước nhân vật** của biome.

**Giảm đốm màu qua kẽ lá** trong **Nhân vật → Ánh sáng trên nhân vật** giảm các điểm màu áo và mặt hiện qua tán trước người chơi. Thử Rex tại X −3,07 và Z −2,45, quay lưng rồi chạy qua mép tán. So 0% và 100% khi chuyển từ 11:30 qua 12:00 đến 12:30. Kiểm tra cả ngoài tán, đầu và tay khi nhân vật nhảy. Còn vài khe thật ở rìa và gần vũ khí.

Biome dùng cây sồi hoặc thông của WorldMapGrove và stencil nhân vật có thể đặt **Cue Leaf Fill** từ 0 đến 1. Forest dùng 1. Preset trước v289 thiếu thanh này giữ mức 0. Shader lấy màu và mật độ từ mipmap nửa atlas lá, chỉ bù gần trục thân người và trên mặt lá ở trước điểm ngắm. Hạt ở biên đi theo UV. Bóng dùng mặt nạ cũ, không đổi va chạm hoặc thời gian vén tán. Không cần bake.

Để đánh dấu tán cây không đều, chọn một block lá ở đáy tán trong schematic rồi thêm `--canopy-seed X Y Z` vào lệnh import có `--scene`. Ví dụ `--canopy-seed 1 4 2 --canopy-seed -3 4 3` đánh dấu hai cụm lá. Trình nhập chỉ đi qua các mặt lá tiếp xúc từ cao độ ô đã chọn trở lên, có xét nửa block và giữ khoảng trống. Các ô cùng hàng được gộp thành vùng trong Inspector. Khi dùng `--house`, vùng mái và hiên đã nhận diện chặn việc chọn lan từ tán sang mái. Đặt điểm chọn ngoài vùng này. Tán nối nhau hoặc chạm mái lá chưa khai báo vẫn có thể được chọn chung. Khi đó dùng khung giới hạn bên dưới thay cho điểm chọn ở vị trí đó. Các cách chọn được gộp với nhau.

Khi chạy `scripts/import_world_map.py` với `--scene`, thêm `--canopy X Y Z WIDTH HEIGHT DEPTH` cho mỗi tán. Dùng tọa độ góc nhỏ nhất trong schematic trước khi cộng offset và kích thước nguyên dương theo block. Ví dụ `--canopy 1 4 2 6 2 6` chọn X từ 1 đến 6, Y từ 4 đến 5 và Z từ 2 đến 7. Chỉ các block thuộc nhóm lá trong khung được đánh dấu. Vùng cây được ưu tiên hơn vùng mái, vì vậy tránh khoanh cả mái lá hoặc bụi dưới gốc.

Khi có nhiều cây, dùng `--canopy-file grove.json` với nội dung như `[[1,4,2,6,2,6],[-3,4,3,3,1,5]]`. Có thể kết hợp hai cách. Trình nhập gộp các khung giống hệt nhau và từ chối khung ngoài schematic hoặc không chứa lá. Kiểm tra mảng **Tree Canopy Regions** trong Inspector sau khi nhập. Chạy thử với cả hai biome rồi di chuyển qua rìa tán. Bỏ qua các tùy chọn tán cây nếu muốn giữ cách phân loại cũ.

Trên map Litematica, khai báo **tree_canopy_regions** cho tán cây dùng leaf_a.glb. Từ 32 vùng, lúc dựng map hệ thống tự chia theo ô 16 m trên mặt phẳng XZ để tìm tán gần người và đánh dấu block lá. Thay phạm vi tán thì dựng lại map để cập nhật cả hình học và danh sách vùng. Không cần bake. Humid Woodland và Meadow mặc định dùng mức 1 ở Full và Balanced. Chỉnh **Giảm đốm màu qua kẽ lá** trong phần ánh sáng nhân vật. Thử đứng ở mép tán rồi bước ra ngoài để so sánh mức 0 và 1. Bộ lọc dùng lại mipmap lá đã có, bỏ qua bụi thấp, mái lá và atlas chưa xác minh. Essential dùng cách mở tán.

**Độ sáng dáng người sau tán sáng và chiều** nằm trong **Nhân vật → Ánh sáng trên nhân vật**. Thử ở 07:00 và 16:30 với nhân vật đi qua mép tán. Mức 0% giữ diện mạo cũ. Forest dùng 100% và hệ số RGB tuyến tính `canopy_day_gain = Vector3(1.9, 1.93, 2.2)` trên phần bị cây che. Hệ số trộn tăng từ 05:30 đến 07:00, giảm về 0 lúc 12:00, lên lại đến 16:30 rồi về 0 lúc 18:30. Giữ độ mở tán và độ trong suốt hiện có. Preset trước v288 thiếu thanh này sẽ nạp 0%.

Map nhập có cây đã đánh dấu và bật Tree Silhouette Strength có thể chọn **Canopy Day Gain** khác (1, 1, 1) trên tài nguyên biome để hiện thanh chỉnh. Hệ số nhân tiếp vào Tree Silhouette Gain sẵn có. Bắt đầu gần 1 nếu nền đã sáng. Kiểm tra đối chứng 0% và 100% trên từng biome, đổi sang biome trung tính và thử nạp preset. Không cần bake thêm.

**Dịu sắc xanh sau tán ban đêm** nằm trong **Nhân vật → Ánh sáng trên nhân vật**. Trong Forest, thử 0% và 100% sau tán lá ở 22:00 rồi đi ra khỏi tán. Thanh này bù màu trước hậu kỳ trên phần bị cây che của cả chín skin. Giữ nguyên độ mở tán, đèn hông và ánh sáng trên phần nhìn thấy. Preset cũ trước v274 thiếu thanh này sẽ dùng 0%.

Với biome có cùng cơ chế ghi và đọc stencil của cây, dùng **Canopy Cue Tint** cho hệ số RGB tuyến tính và **Canopy Cue Tint By Hour** cho mức trộn theo giờ chia 24. Giữ hai đầu đường cong bằng nhau qua nửa đêm. Forest giảm mức bù từ 04:30 đến 07:00, giữ nguyên màu ban ngày đến 16:30 rồi tăng dần đến 21:00. Lúc 19:30 mức trộn màu đạt 0,95 để bớt xanh đậm khi lá tối nhanh. Đường cong này chỉ chỉnh sắc độ. Khi thử trên biome khác, kiểm tra cả nền lá và quầng sáng vào 18:30, 19:30 và 21:00 trước khi thay cường độ. Không cần bake. Biome thiếu đường cong giữ màu cũ. Hiệu ứng hiện dùng D3D12 hoặc Vulkan qua Forward Mobile. Map chỉ dùng block lá và đường hiển thị khác vẫn giữ cơ chế riêng.

- **Canopy Cue Response** điều chỉnh dáng người bị lá che. X nhân độ sáng tuyến tính. Y giữ lại một phần chênh sáng giữa đầu và chân khi có chuyển sắc dọc ban đêm. Đặt **Canopy Cue Lift By Hour** theo giờ chia 24, với hai đầu bằng nhau. Để trống đường cong hoặc dùng (1, 1) để giữ nguyên. Không cần bake thêm. Với map nhập có block lá và **Tree Silhouette Strength** dương, thử trước ở Full. Essential tắt dáng người. Kiểm tra cả nhân vật lộ một phần và trường hợp thân cây đã được vén.

  Forest dùng (3.4, 0) và màu tuyến tính (1.83, 1.16, 0.75) lúc 22:00. Dáng người chuyển sang xanh bạc, giảm chênh sáng từ đầu đến chân. Đường cong giữ hệ số sáng gần 1.79 lúc 19:30 và 1.98 lúc 20:20 để hạn chế quầng lúc chạng vạng. Mức sáng tối đa kéo dài từ 22:00 tới 03:00, rồi giảm về 1 lúc 06:30 và giữ đến 16:30.

  Map có **Tree Silhouette Gain** cao nên bắt đầu với (1, 1). Trong **Nhân vật → Ánh sáng trên nhân vật**, thử **Độ sáng dáng người sau tán ban đêm** từ 0% đến 100% lúc 19:30, 20:20 và 22:00. Giá trị 0% bỏ phần tăng sáng và trả lại độ dốc gốc, giữ nguyên độ mở tán và alpha. Màu có thanh chỉnh riêng. Kiểm phần lá sát viền nhân vật sau bloom ở cả hai mức zoom. Preset lưu từ phiên bản 286 trở về trước dùng 0% khi thiếu mục này.

- **Trunk Reveal** đặt mức vén cây khi thân chắn nhân vật. Forest đặt 1, biome không khai báo giữ 0. Trong **Nhân vật → Ánh sáng trên nhân vật**, bật **Dáng nhân vật sau tán** và so **Vén cây trước nhân vật** ở 0% và 100%. Mốc thử là X −27,32 và Z 17,24 lúc 07:00 hoặc 22:00. Thử đi sang hai phía và đổi zoom. Ở giữa vùng mở, thân và tán của cùng cây mờ từ trên xuống, gốc còn lại giúp nhận biết vật cản. Nếu chỉ gặp tán của một cây ở bên cạnh, dáng nhân vật có thể vẫn hiện qua lá. Mẫu phủ ở mép có thể còn thấy rõ trên gỗ tối. Không đổi bóng hoặc va chạm. Trọng số giảm theo dáng sau tán lúc gần trưa và bằng 0 đúng 12:00. Bản lưu trước v286 thiếu thanh này giữ cách cũ.
- Áp dụng cho cây của hệ Grove có lượt vẽ dáng người trong Godot Mobile D3D12 và Vulkan. Cần khai báo chiều rộng thân theo đơn vị mesh bằng `trunk_width` trên mesh hiển thị, với gốc thân chiếm khoảng từ −width tới 0 trên hai trục X và Z cục bộ. Để lượt đổ bóng riêng không nhận thao tác vén. Không cần bake. Cây dựng trực tiếp từ block Litematica tiếp tục dùng **Tree Canopy Regions**. Không gán độ rộng thân cho cả cụm địa hình.
- **Canopy Cue Transition** điều khiển cách tán cây mở từ phía đầu lúc 11:30–12:00 rồi khép lại đến 12:30. Forest đặt 1. Biome mới mặc định 0. Trong gameplay, thử **Mở tán dần khi gần trưa** ở 11:40 và 12:20, giữ **Dáng nhân vật sau tán** ở 100%. Giá trị 0% giữ cách mờ đồng đều, 100% dùng mức của biome. Bản lưu trước v283 thiếu thanh này giữ 0%. Phần mở bám theo nhân vật trong không gian camera. Với chế độ phủ hai mẫu MSAA, từng mẫu mở lần lượt. Các chế độ còn lại dùng một lượt. Mép chuyển vẫn có thể có chấm nhỏ, nhất là khi kéo thanh về mức trung gian. Đúng 12:00 giữ cách mở đã duyệt.
- Trong preset biome, **Canopy Cue Shape By Hour** nhận giờ chia 24 và trọng số từ 0 đến 1. Không có đường cong thì giữ hình bóng cũ. Forest đạt mức cao nhất từ 09:00 đến 16:30. Cơ chế mở tán vẫn giảm hình bóng dần quanh trưa và tắt hẳn lúc 12:00. Từ 19:30 đến 03:45, phần ánh sáng ban ngày về 0. Ban ngày, điểm sáng dịu nằm ở đầu và vai, hạn chế màu lá xuyên qua phần đầu. Các bề mặt trùng điểm ảnh dùng chung độ cao chiếu lên camera để tránh vệt sáng ở đường nối tóc và áo.
- **Canopy Cue Night By Hour** đặt độ chuyển sáng từ chân lên đầu trên phần bị cây che. Hai đầu đường cong phải khớp qua nửa đêm. Forest tăng dần từ 16:30 tới 19:30, giữ đến 03:45 rồi giảm về 0 lúc 05:30. Để trống để giữ dáng đêm phẳng. Hai đường cong cùng dùng thanh **Ánh sáng trên phần bị cây che**. Các preset đã lưu có thanh này cũng áp dụng giá trị đã lưu vào ban đêm. Thanh **Dịu sắc xanh sau tán ban đêm** vẫn điều khiển màu độc lập.
- Dáng ngày và đêm dùng chung điểm giữa thân ở một mét trên gốc nhân vật cho rig cao khoảng hai mét. Độ cao tính theo camera ở tư thế hiển thị để bóng của tóc, trang bị và thân liền mạch khi nhảy. Giữ phần nhìn thấy qua kẽ lá ở ánh sáng thật. Khi dùng rig khác tỉ lệ, cần kiểm tra lại khoảng sáng trên đầu và chân.
- Cần chế độ tổng hợp với cơ chế đánh dấu cây và phần người bị che đã hoạt động trên Godot Mobile D3D12 hoặc Vulkan. Không cần bake hoặc tọa độ map. Chỉ gán đường cong sẽ không tự tạo cơ chế này cho map Litematica chỉ có block lá. Trên map chưa hỗ trợ, giữ cách hiển thị cũ.
- Kiểm thử bằng test_world_map_skin.gd, đối chiếu MD2, Kai và bảy skin mới sau thân cây, sau lá và khi ra ngoài tán. Thử thêm trời nhiều mây, zoom xa, 12:00 và 22:00.

**Giữ bệ đá khi tắt đèn** · Bật sẵn ở Forest và Rìa rừng ẩm. Thân bệ vẫn hiện và đổ bóng theo ánh sáng của cảnh khi nguồn sáng tắt. Ở bậc đá Forest, kiểm tra ngay hai phía của 05:00 và 18:15 trong **Ánh sáng → Đèn và vật phát sáng**. Lúc trưa, bệ không phát sáng và không hắt sáng lên nền. Tắt tùy chọn để so với cách hiện bệ theo giờ của bản cũ. Các preset người chơi lưu trước v273 thiếu tùy chọn này sẽ dùng chế độ cũ khi nạp.

Trên map nhập, đặt **Biome Path Fixture Xz** tại điểm có mặt đất hợp lệ. Trong **Local path fixture** của biome, chọn **Keep Unlit Fixtures**, gán đường cong **Path Fixture By Hour** và đặt năng lượng lớn hơn 0. Có thể so sánh trong **Đồ họa bản đồ**. Cột đèn ở **Biome Path Lamp Xz** được ưu tiên nếu tải thành công. Dùng bản Godot Mobile trên máy phát triển có nguồn vật liệu và mesh riêng. Không cần bake mới. Bản xem thử trên thiết bị bỏ qua các vật thể riêng này.

**Dịu lõi đèn** · Mở **Ánh sáng → Đèn và vật phát sáng** trong Forest. So 0% và 100% ở bậc đá lúc 19:30 và 22:00. Quan sát các ô trên bệ đá, kính đèn của cả hai skin và vùng nền cạnh chân nhân vật. Thanh này làm dịu các vật liệu phát sáng trước bloom. Đèn chiếu lên nền, ánh hắt, mật độ sương và độ lan bloom toàn cảnh giữ nguyên. **Giảm chói đèn đêm** vẫn là điều chỉnh riêng cho quầng và độ lan theo giờ.

**Sắc trời dưới trăng** · Trong Forest, bật ánh trăng ở chế độ **Kết hợp** rồi mở **Ánh sáng → Mặt trời và bầu trời**. So 0% và 100% lúc 22:00 rồi thử ở 04:30. Nhìn từ quầng đèn ra thân cây, đá và cỏ ở rìa đường. Màu ánh trời thay đổi dần từ 20:45 đến 22:00, giữ qua nửa đêm rồi giảm dần từ 02:30. Từ 04:00 đến 05:00, preset giữ 62% mức chỉnh màu để bóng trên cỏ và đá chuyển êm khi nắng lên. Từ 05:00 đến 06:36, mức chỉnh giảm dần về 0%. Thanh này có hoàn tác và lưu cùng preset. Bản lưu trước v280 thiếu giá trị sẽ giữ mức 0%.

Map Litematica dùng chung `moon_balance_by_hour` và `moon_sky_rgb` qua **Tương phản trăng và đèn** của biome. Đặt trục X bằng giờ chia 24, trục Y trong khoảng 0–1 và giữ hai đầu ngày bằng nhau. Hệ số RGB nhân vào ánh trời trong không gian tuyến tính sau khi tính thời tiết. Muốn chỉ đổi màu ánh trời, giữ `moon_key_rgb` ở (1, 1, 1) và `moon_saturation_scale` ở 1. Không cần tạo dữ liệu theo địa hình. Kiểm tra cả khi trời quang và nhiều mây.

Trong Inspector, **Player Light → Lamp Highlight Compression** dùng hệ số 0,30 ở Forest và Rìa rừng ẩm. Mức 0 giữ nguyên vật liệu. Trên map nhập có cột đèn hỗ trợ, dùng thanh cùng tên trong **Đồ họa bản đồ**. Map chỉ có vùng sáng trên nền vẫn dùng đường cong cũ. Không cần bake. Preset lưu trước phiên bản 272 thiếu thanh này sẽ tải ở 0% để giữ hình ảnh cũ.

**Đèn hông khi đổi buổi** · Trong preset biome, **Player Light → Lantern Glass Fade Below** đặt ngưỡng giảm sáng kính đèn theo công suất tương đối của pha, trước các thanh chỉnh ánh chiếu, sương và kính. Với 0,10, kính nhận một nửa hệ số phát sáng khi pha còn 5% và đủ hệ số khi pha đạt 10%. Đặt 0 để giữ cách phát sáng cũ. Cả hai skin dùng cùng đường chuyển và giữ vật liệu riêng. Tham số chỉ tác động khi dùng nguồn chiếu sáng tham chiếu cùng đèn hiển thị trong chế độ tổng hợp. Map chỉ dùng vùng sáng **Player Pool By Hour** vẫn do đường cong đó điều khiển. Không cần bake.

- Khi có dữ liệu bình minh, giữ mẫu cuối (đèn tắt) đến khi đường cong gốc về 0. Tắt tùy chọn bình minh hoặc thiếu dữ liệu thì dùng đường cong gốc. 06:30 là giờ quy ước trong Forest.
- Kiểm cả lúc tua và khi đồng hồ chạy qua 06:29 → 06:31, 18:30 → 18:38. Đứng quay lưng về camera để thấy cả kính và mặt đất. Đèn cần tắt một lần, không phát sáng trở lại trước chiều tối.

**Cân bằng ánh sáng khi trăng lên** · Trong **Ánh sáng → Mặt trời và bầu trời**, so 0% và 100% ở bậc đá và dưới tán cây lúc 20:10. Mục đích là giữ ánh đèn nổi bật khi nền chuyển từ tím sang xanh. Thanh này không chỉnh công suất đèn. Các preset đã lưu trước v264 thiếu trường này dùng 0%.

- **Evening Balance Hours** gồm bốn giờ trên đồng hồ, lần lượt bắt đầu giảm, đạt mức giảm tối đa, bắt đầu hồi và kết thúc. Cần 12 ≤ X < Y ≤ Z < W ≤ 24. Forest dùng (19.5, 20, 20.3, 21), tức đạt mức tối đa từ 20:00 đến 20:18.
- **Evening Balance Reduction** gồm hai tỷ lệ giảm từ 0 đến 1. Forest dùng (0.80, 0.39) cho phần nắng còn lại trước khi trộn ánh trăng và ánh hắt từ trời. Hướng bóng và phần ánh trăng giữ nguyên. Tắt ánh trăng trong Forest cũng tắt bước cân bằng này.
- **Evening Sky Transmission** quyết định phần ánh trời còn lại theo kênh RGB tuyến tính sau khi áp dụng thời tiết và màu theo giờ. Mỗi kênh từ 0 đến 1. Forest dùng (1, 0.47, 0.70) để giữ sắc ấm quanh đèn khi xanh lá ngoài vùng sáng giảm dần. Dùng chung khung giờ và thanh cân bằng ở trên. Giá trị (1, 1, 1) giữ nguyên màu. Cần bật **Evening Balance Reduction** với ít nhất một thành phần khác 0. Không thay đổi màu vật liệu.
- Map nhập dùng nguồn định hướng chung cho cả ngày lẫn đêm. Bắt đầu với (0, 0) để giữ nguyên biome. Nếu nền sáng lên quá nhiều khi đèn vừa nổi, thử (0.13, 0.09) trên bản sao preset. Xem tại **Đồ họa bản đồ**. Nếu muốn giữ nguyên nguồn định hướng, đặt X bằng 0. Không cần bake. So lúc trời quang và nhiều mây ở cả hai đầu khoảng chỉnh, rồi kiểm lại khi di chuyển và khi nạp preset.

**Sắc ánh sáng hắt chạng vạng** chuyển dần ánh trời trên mặt khuất về một màu đích trước khi tính thời tiết. Độ sáng được giữ theo RGB tuyến tính. Forest dùng màu từ dữ liệu tham chiếu đã xác minh, bắt đầu chuyển từ 18:15, đạt đỉnh lúc 19:30 và trở về màu nền lúc 20:00. Trong **Ánh sáng → Mặt trời và bầu trời**, so mức 50% mặc định với 0% lúc 19:00.

- Trên map nhập, đặt **Twilight Sky Hours** trong preset biome theo thứ tự bắt đầu, đỉnh và kết thúc. Dùng giờ thập phân cùng ngày. **Twilight Sky Ratio** là tỉ lệ RGB tuyến tính của màu đích. Ví dụ thử `(18.25, 19.5, 20)` và `(1.42, 1, 1.9)`. Map dùng ngay cấu hình này mà không cần bake hay dữ liệu riêng của Forest.
- Để tỉ lệ bằng 0 để giữ nguyên màu của biome. Khoảng giờ sai thứ tự hoặc tỉ lệ âm cũng tắt hiệu ứng. Khi có preset hỗ trợ, thanh chỉnh xuất hiện trong **Đồ họa bản đồ**. Thử lưu rồi nạp lại, đổi preset và kiểm dưới tán, trên cỏ và trên vách đá. Nếu đã dùng **Ambient Tint By Hour** sau thời tiết thì kiểm cả hai thanh ở 0% và ở mức mong muốn để tránh đổi màu quá mạnh.

**Chuyển sắc ánh trời** trong nhóm ánh sáng của Forest và **Đồ họa bản đồ** của map nhập điều chỉnh cách màu ánh hắt chuyển theo giờ. So mức 0% và 100% khi đồng hồ chạy qua 05:30–06:30 trên Forest hoặc 05:00 trên Rìa rừng ẩm. Có thể hoàn tác và lưu vào preset. Bản lưu trước v263 thiếu thanh này sẽ nạp ở 0%.

- Trong preset biome, đặt **Sky Blend By Hour** theo trục giờ chia 24. Giá trị 0 giữ mẫu gốc. Giá trị 1 lấy trung bình RGB tuyến tính ở giờ hiện tại và hai giờ lân cận cách đều theo **Sky Blend Minutes** (mặc định 30 phút). Để trống đường cong hoặc đặt khoảng cách bằng 0 để tắt. Dùng đoạn chuyển có độ dốc bằng 0 ở hai đầu. Chọn cùng trọng số ở đầu và cuối ngày nếu hiệu ứng chạy qua nửa đêm.
- Forest lấy mẫu nguồn sáng bầu trời từ 05:00 đến 07:00. Map nhập dùng gradient **Ambient Color** của **Day Night**. Rìa rừng ẩm chuyển trong khoảng 04:30–06:00. Không cần bake mới. Đường cong chỉ điều khiển ánh hắt. Nắng, sương và đèn giữ đồng hồ riêng.
- Khi thêm biome, đặt khoảng chuyển quanh đoạn đổi màu nhanh và giữ trọng số 0 ở những mốc đã duyệt. Kiểm hai phía của khoảng chuyển, trời quang và nhiều mây, cả lúc đứng và di chuyển. Kiểm lại các mốc 07:00, 12:00, 16:30, 19:30, 22:00 và qua nửa đêm. Xem thử cả preset **Đồng cỏ** để kiểm tra đường dẫn khi chưa có cấu hình.

**Cân nắng giữa nền và lá cỏ** ở cùng nhóm với **Sắc lá cỏ theo giờ**. So 0% với 100% ở rìa bóng cây lúc 07:00 và 16:30. Khi đồng hồ chạy, kiểm thêm lúc sương sáng tan, lúc giao sang ánh đèn và khi qua nửa đêm. Thử trời quang rồi tăng mây lên 75%. Giữ 12:00 làm mốc. Thanh chỉnh hỗ trợ lưu, nạp và hoàn tác. Bản lưu cũ thiếu mục này giữ mức 0% khi nạp, preset mới dùng 100%.

- **Turf Sun Lift** có hai giá trị cho sáng và chiều. Cả hai dùng đường cong **Grass Blade By Hour**. Khi mây che kín, biên độ còn 65%. Để trống đường cong hoặc đặt cả hai giá trị bằng 0 để tắt. Không cần bake mới.
- Trên Forest, bật **Sắc nắng trên cỏ và mặt cỏ**. **Turf Morning Chroma Offset** và **Turf Afternoon Chroma Offset** là các mức bù đỏ và xanh lam của nền, sau đó của lá, trước khi chuẩn hóa độ sáng. Độ nâng nền còn phụ thuộc vào độ rọi trực tiếp, bóng và độ che của mây.
- Map nhập dùng **Rìa rừng ẩm** và bảng màu nền cỏ, đất. Vật liệu chuẩn chỉ tăng đáp ứng sáng trên mặt cỏ xanh hướng lên. Phần bù AO giữ tích màu khuếch tán với AO của bầu trời. Đèn cục bộ chiếu vào vùng này cùng giờ cũng có thể chịu ảnh hưởng. Hai giá trị nâng mặc định là 0,12 và 0,09. Preset **Đồng cỏ** giữ nguyên nền.

**Sắc lá cỏ theo giờ** điều chỉnh riêng thân và ngọn lá xanh. Trong Forest, mở **Địa hình & cây cỏ → Cỏ, hoa và tương tác**. Trên map nhập, mở **Đồ họa bản đồ**. Thử 0% và 100% ở rìa bóng cây lúc 07:00 hoặc 16:30. Thanh chỉnh này giữ nguyên mức **Chân cỏ theo mặt nền**, màu cánh hoa và bông vàng. Tùy chỉnh hỗ trợ Hoàn tác, lưu và nạp. Bản lưu trước v261 thiếu mục này sẽ mở ở 0%.

Trong preset biome, **Grass Blade RGB** nhân màu vật liệu trong không gian tuyến tính. **Grass Blade By Hour** lấy trọng số 0–1 theo giờ chia 24. Có thể chọn `res://assets/graphics/biomes/grass_blade_daylight.tres` hoặc tạo bản riêng của biome. Đường cong dùng chung tăng từ 05:30 đến 07:00, giảm từ 08:15 đến 10:30, tăng từ 13:30 đến 16:30 và giảm từ 17:30 đến 18:45. Forest dùng (0,93 · 0,77 · 0,85), Rìa rừng ẩm dùng (0,98 · 0,86 · 0,93). Màu trắng hoặc đường cong trống giữ nguyên màu lá. Không cần bake thêm. Trên map Litematica, vật liệu cỏ cần có bảng màu nền cỏ và đất. Thử đổi biome sang Đồng cỏ rồi quay lại, kiểm tra 12:00, 19:30 và 22:00 vẫn giữ diện mạo cũ.

Thanh **Ánh trời theo địa hình** điều khiển cả nền và cỏ khi gói bake có dữ liệu cho hai loại mặt nhận. Mức 0% và curve vùng trưa đều trả về vật liệu gốc. Cỏ vẫn nhận bóng nắng động riêng. Bake lại sau khi thay bố cục hoặc đổi mesh và texture cắt alpha của lá. Map dùng gói cũ tiếp tục nhận ánh trời theo terrain.

Trong **MeadowBiomeReview**, mở **Cài đặt → Đồ họa bản đồ → Ánh trời theo địa hình**. So 0% và 100% gần X = 4,5, Z = −9,5 lúc 07:00 hoặc 16:30. Mức 100% dùng curve của preset Rìa rừng ẩm, giữ 0 quanh 12:00. Mức Cân bằng và Đầy đủ trên Mobile sử dụng bake. Khi so preset, Đồng cỏ dùng đường ánh môi trường thông thường vì chưa đặt curve.

**Sắc ánh trời trên vách đá** làm ấm nhẹ thành phần ánh gián tiếp của các mặt đá đứng hướng về phía nắng, ở cùng độ chói tuyến tính của thành phần đó. So 0% và 100% trong **Đồ họa bản đồ** trên map có gói ánh trời hợp lệ. **Stone Wall Sky Tint By Hour** trong preset đặt mức theo giờ. Rìa rừng ẩm đạt 0,60 lúc 07:00 và 16:30, giảm theo lượng mây và về 0 quanh buổi trưa và ban đêm. Hiệu ứng đọc cùng dữ liệu đỉnh, nên các gói ánh trời hợp lệ đã có dùng được ngay. Chất lượng Nhẹ, Compatibility và map chưa có bake dùng đường ánh môi trường hiện có. Lần chơi mới bật mặc định, preset đã lưu trước v260 mở thanh ở 0% khi thiếu khóa.

### Kiểm tra map mới trước khi chỉnh riêng

- Chạy scene vừa sinh và kiểm tra map với preset đã chọn, trước khi thêm đèn hoặc vùng sương. Rìa rừng ẩm có thể chạy spatial mist và adaptive bloom ngay từ scene do importer tạo. Dữ liệu bake của Forest thuộc bố cục Forest. Nếu map mới cần bake, dựng dữ liệu từ hình học của map đó.
- Đứng yên ở một góc nhìn có cả đất, cỏ, đá và nhân vật. So hai preset bằng **F8** ở sáng, trưa, chiều và tối. Dùng **F6** trong cửa sổ game để thử nhiều mây tại cùng một giờ. **Shift+F7** kiểm tra đường dự phòng cho máy yếu. Khi chốt, lưu **Biome Graphics** và **Biome Quality** trong Inspector của scene.

Đã chạy lại luồng import sạch từ `Testing.litematic` vào thư mục thử riêng. Scene sinh tự động nạp đủ 5.632 cell và chạy chung shader với map review, kể cả khi chưa đặt vùng sương hay đèn. Trên Windows, 65 kiểm tra Forward Mobile/D3D12, 28 kiểm tra Compatibility và 15 kiểm tra importer đều qua. Bộ 12 ảnh của `MeadowBiomeReview` dùng cùng camera để so hai preset ở năm mốc giờ và một lượt trời nhiều mây.

Lượt kiểm tra bổ sung sau khi tách track tán xạ có 71 kiểm tra Forward Mobile/D3D12 và 28 kiểm tra Compatibility qua trên Windows. So cùng camera tại năm giờ và thêm một lượt nhiều mây trên `MeadowBiomeReview`, số draw call và dung lượng đệm mist/bloom giữ nguyên giữa hai cấu hình. Ảnh trời quang tại 12:00 và 22:00 trùng từng pixel. Kết quả này kiểm chứng đường render trên PC.

Kiểm tra lại sau bản Forest v222 bằng một scene sinh mới từ `Testing.litematic` và bản sao preset Rìa rừng ẩm có giờ mở, cường độ nắng và độ tương phản riêng. Scene nạp đủ 5.632 cell, dùng cùng shader và chuyển được sang preset Đồng cỏ giữa lúc chơi mà giữ nguyên địa hình, nhân vật, giờ và thời tiết. Kiểm tra scene sinh mới đạt 50/50 trên Forward Mobile/D3D12 và 36/36 trên Compatibility. Bộ hồi quy WorldMap và MeadowBiomeReview đạt lần lượt 97/97 và 28/28. Các kết quả này đo trên Windows. Thời tiết hiện hỗ trợ trời quang và nhiều mây.

Lượt kiểm tra với một bố cục Litematica bậc đá khác (42 × 34 m, 5.289 cell) đạt 54/54 trên Forward Mobile/D3D12 và 38/38 trên Compatibility. Scene sinh tự động mở lúc 19:30 với 35% mây và mốc sương Y = −7 m. Có thể đi trên địa hình và đổi giữa hai preset trong cùng scene. 12 ảnh cùng camera bao phủ năm mốc giờ và một lượt nhiều mây. Mức Đầy đủ dùng spatial mist và adaptive bloom theo preset. Mức Cân bằng dùng spatial mist với glow tích hợp. Mức Nhẹ giải phóng bộ đệm của hai pass và dùng depth fog với glow tích hợp. Bố cục QA và ảnh lưu trong MD2 Research, thư mục `graphics_vfx/acquisition_20261114/analysis/biome_litematica_terrace_1794746530847`.

### Thêm và kiểm tra một preset mới

- Duplicate `humid_woodland.tres` nếu biome cần spatial mist, local exposure và adaptive bloom. Duplicate `meadow.tres` nếu biome dùng depth fog và glow tích hợp. Đặt tên file riêng và đổi **Display Name** để dễ chọn. Duplicate cả resource Day/Night hoặc Weather nếu chỉ muốn thay đổi cho biome mới.
- Giữ LUT, track thời gian và cấu hình thời tiết có thể đi cùng project. `--biome` kiểm tra các file tham chiếu trực tiếp và các file tham chiếu lồng trong `.tres` hoặc `.tscn` trước khi ghi map. Đường dẫn riêng của một máy hoặc dependency bị thiếu sẽ báo tên preset và đường dẫn lỗi.
- Thêm tính năng mới vào controller hoặc shader dùng chung, với thông số trong preset. Đặt vị trí đèn, vùng sương và dữ liệu bake theo hình học trong scene tương ứng. Kiểm tra preset mới mở cùng map import ở ít nhất hai giờ, chuyển quang/nhiều mây, rồi đổi mức **Nhẹ**. Khi thay shader hoặc hệ thống dùng chung, chạy cả bài `validate_biome_render_reuse.gd` và `validate_biome_day_weather.gd`.

Một preset thử tạo từ Rìa rừng ẩm đã mở scene mới mặc định lúc 19:30 và dùng giá trị nắng/contrast riêng. Scene do importer tạo qua 50 kiểm tra Forward Mobile và 36 kiểm tra Compatibility. Đổi sang Đồng cỏ giữ giờ, mức mây, vị trí nhân vật và địa hình. Ảnh đối chiếu lấy trực tiếp từ scene vừa import.

## Địa hình trang trí ở rìa map

Trong WorldMap, vào **L → Cài đặt → Sương & hiệu ứng → Sương theo khoảng cách → Địa hình xa sau bậc đá** để so bật/tắt. Lớp địa hình này nhận sắc ánh môi trường của biome và sương tại độ sâu của chính nó. Nó bật mặc định trong Kết hợp. Preset lưu trước phiên bản 158 tắt lớp này khi thiếu tùy chọn để tái hiện hình đã lưu.

**Dịu mép địa hình khi zoom xa** chuyển dần màu mép ngoài về màu nền của Environment ở góc rộng. Hiệu ứng lên dần khi size camera từ 27 đến 34 m và dùng fog của biome trên Forward Mobile. Lớp địa hình vẫn ghi depth. 0% giữ mép gốc. Preset trước phiên bản 159 mở ở 0% nếu thiếu trường này.

**Sương & hiệu ứng → Exposure và màu cuối → Ổn định sáng tối khi zoom xa** điều chỉnh phần local exposure tham chiếu của Forest. Ở size 29–40 m, nó giảm dần trọng số mẫu rộng về 30% giá trị gốc, giữ lưới sáng cục bộ và cùng chế độ bloom. Buổi trưa và góc chơi gần giữ công thức cũ. Preset trước phiên bản 160 mở ở 0% nếu thiếu trường.

**Giữ ánh sáng ổn định khi cuộn zoom** dùng `Zoom Exposure Blur Strength` của preset Forest. Ở sáng sớm và chiều, trong dải camera 18–26 m, nó giữ bán kính lấy mẫu theo mét cho lớp làm mượt của local exposure. Từ 26 m trở lên, mức hiệu chỉnh dừng ở giá trị đã kiểm chứng. Phần histogram của local exposure vẫn dùng các ô gốc. Vào **Sương & hiệu ứng → Exposure và màu cuối** để so 0% và 100% lúc 07:00 hoặc 16:30. Preset lưu trước v174 mở ở 0% nếu thiếu mục này. Bản mặc định Forest dùng 100%. Các biome dùng đường hậu kỳ portable và renderer Compatibility giữ cấu hình riêng.

Để dùng cùng pipeline trên một map import, đặt **Cliff Vista Origin**, **Cliff Vista Scale**, **Cliff Vista Mesh Anchor** và **Cliff Vista Sections** trong Inspector, rồi gán **Distant Terrain Layout Sha** bằng SHA-256 của JSON layout hiện tại. Các section phải nằm trong gói mesh MD2 cục bộ đã được loader kiểm chứng. Đặt chúng ngoài phần chơi và kiểm từ các góc zoom mà map cho phép. Cấu hình map chọn hình học và vị trí. Preset biome tiếp tục quyết định ánh sáng, sương và thời tiết. Chế độ Nhẹ của map portable, Compatibility và bản xuất dùng nền thông thường.

## Phạm vi tích hợp hiện tại

- `biome_graphics_profile.gd` lưu cấu hình ánh sáng, bầu trời, sương, hậu kỳ và chu kỳ thời gian. `biome_weather_profile.gd` lưu phản ứng với trời nhiều mây. `biome_graphics.gd` áp dụng dữ liệu lên Environment của từng scene. Shader nền, cỏ, mesh và controller được dùng lại. Hai profile mẫu là thiết kế của GameAssetFactory.
- Forest dùng preset riêng với đường dẫn và hash của dữ liệu khí quyển/hậu kỳ riêng tư. Day/Night, các hàm áp nguồn sáng, fog dự phòng và glow/grade dùng chung. Field ánh sáng, ánh hắt từ geometry, volume sương, LUT PIX và các hiệu ứng chuyên biệt của Forest vẫn có điều kiện riêng. Cache theo hình học kiểm hash runtime trước khi kích hoạt. Rìa rừng ẩm dùng volume chung trên Forward Mobile. Đồng cỏ dùng fog tích hợp. Đồng cỏ dùng glow chuẩn Mobile. Rìa rừng ẩm có adaptive bloom và local exposure vào các giờ ngoài giữa trưa. Đặt hiệu ứng này trong nhóm Bloom của profile và dùng Curve để chỉnh tỉ lệ theo giờ. [Hỗ trợ Godot Mobile](https://docs.godotengine.org/en/4.7/tutorials/3d/environment_and_post_processing.html).
- Spatial Mist nằm trong nhóm Atmosphere and Fog của preset. Local Mist Region và Additional Mist Region trên node map đặt tâm, bán kính, extinction và màu của từng vùng. Tắt Spatial Mist trong preset để dùng fog chuẩn. Vật liệu ngoài hợp đồng shader chung vẫn nhận fog chuẩn. LUT theo dữ liệu PIX vẫn riêng cho Forest. Preset portable giữ tone curve và grade do biome chọn. Trạng thái nhiều mây của map thử là thiết kế GAF. Bằng chứng MD2 hiện chưa đủ để đặt lịch riêng cho mưa Forest.

## Độ mềm của bóng và chiều sâu không khí

**Vệt sáng trên bậc thang dưới đèn hông** · Khi bật bóng địa hình cho đèn, hai nửa bản đồ bóng có thể tạo vệt sáng mảnh trên nền bị che. Trên node gốc của map, thử **Biome Lantern Shadow Yaw Degrees** ở 0° và 90° trước khi chạy. Tham số này chỉ xoay cách chiếu bóng của đèn đa hướng. Hướng chiếu sáng, vị trí treo và độ sáng không đổi. WorldMap dùng 90°. Map nhập mặc định 0°. Hãy so ở nhiều cao độ, dọc và ngang bậc, dưới cầu và cạnh vách lúc 22:00 rồi lưu góc phù hợp trong scene. Cách này không cần bake. Khi bóng đèn tắt, góc này không có tác dụng.

**Cài đặt → Đồ họa bản đồ → Nắng và trăng trên bề mặt** dùng đường cong **Surface Sun Gain By Hour** trong preset. **Rìa rừng ẩm** tăng cường độ nắng trực tiếp trên bề mặt 10% lúc 07:00 và 16:30. Trời nhiều mây vẫn giảm nắng theo preset thời tiết. Đường cong của biome này về 0 từ 10:30 đến 14:00 và từ 18:15 đến 05:45 hôm sau. Sương đọc cường độ theo giờ và thời tiết trước khi nhân hệ số bề mặt.

Trong **Forest**, đường cong giảm ánh chiếu trực tiếp sau khi pha nắng và trăng. Hiệu chỉnh bắt đầu lúc 19:30, đạt −53% từ 20:10 đến 20:40 rồi về 0 lúc 21:54. Thanh này giữ nguyên công suất đèn hông, hướng bóng, ánh trời hắt và nguồn tán xạ trong sương. Để chỉ so phần buổi tối, thử 0% và 100% lúc 20:10 tại bậc đá. Khi lưu preset, mức thanh áp dụng cho cả ngày.

Để thử trên map mới, chỉnh bản sao preset biome. Trục X là giờ chia 24. Đặt Min Value của đường cong xuống −0,75 để dùng được cả giá trị âm. Trục Y là phần thay đổi so với nguồn gốc, giới hạn hiệu dụng từ −0,75 đến +0,30. Đặt điểm 0 ở cả hai đầu đoạn muốn chỉnh với tiếp tuyến ngang. Thử khi trời quang và nhiều mây, kéo thanh qua lại, Hoàn tác và nạp lại preset. Map chưa bake sương vẫn nhận hiệu chỉnh ánh sáng trên bề mặt. Preset không có đường cong giữ cường độ gốc.

Preset **Rìa rừng ẩm** mở rộng vùng chuyển ở mép bóng nắng bằng bộ lọc đang có của Godot. Mở **Cài đặt → Đồ họa bản đồ → Độ mềm mép bóng theo giờ** và so 0% với 100% ở bậc đá lúc 07:00 hoặc 16:30. Mức mặc định nhân bán kính lọc với 1,32 ở buổi sáng và 1,16 ở buổi chiều, giữ độ đậm bóng theo biome. Hiệu ứng về trung tính ở 12:00, 19:30 và 22:00.

**Shadow Zoom Stability By Hour** giữ bề rộng mép bóng gần như ổn định theo mét khi cuộn zoom, tính từ góc chơi mặc định 14,5 m. Dùng cùng thanh **Độ mềm mép bóng theo giờ** để điều chỉnh. Rìa rừng ẩm bật ở các pha nắng sáng và chiều. Có thể dùng curve này trên mọi map chạy Forward Mobile với camera trực giao và một cascade bóng định hướng. Khi thiếu curve, map dùng bán kính lọc đã đặt theo giờ.

**Ổn định bóng khi nắng di chuyển** nằm trong **Cài đặt → Đồ họa bản đồ** ở map nhập và **Ánh sáng → Bóng và tương phản** ở Forest. Cho đồng hồ chạy rồi so sánh 0% và 100% trên cùng đoạn thời gian. Ở Rìa rừng ẩm, đứng ở mép bóng của mái nhà lúc 16:00 và quan sát lúc bóng lướt qua mặt nhân vật. Ảnh tĩnh ở hai mức trông rất gần nhau.

Ở Forest, thử trên bậc đá lúc 04:38 rồi nhìn dọc các cạnh dài dưới tán. Góc xoay lưới tăng dần từ 0° lúc 03:30 đến 1,5° lúc 04:25, giữ đến 04:33 rồi giảm về 0° lúc 05:50. Đây là độ lệch so với hướng lưới ban đầu của từng thời điểm. Bản Forest và map nhập dùng chung thanh điều chỉnh và cách lấy mẫu, mỗi biome có đường cong riêng.

Với map nhập, chọn **Rìa rừng ẩm** hoặc đặt **Shadow Grid Roll By Hour** trong biome. Trục X là giờ chia 24, trục Y là góc xoay lưới bóng theo độ quanh hướng chiếu sáng. Rìa rừng ẩm tăng dần từ 0° lúc 05:00 lên 7° lúc 07:00, giữ đến 08:15 và về 0° lúc 10:00. Chiều tăng từ 13:00 đến 14:45, giữ 7° đến 16:50 rồi về 0° lúc 18:15. Khi tinh chỉnh, kiểm cả hai đoạn chuyển và tránh góc thay đổi nhanh khi bóng gần đứng yên.

Hiệu ứng dùng lại shadow map trực giao của đèn chính trên Godot Mobile, thứ tự xoay YXZ. Giữ hướng nắng, bán kính lọc, độ đậm và độ phân giải bóng. Map mới không cần bake. Biome thiếu đường cong giữ góc gốc. Bản lưu trước v271 thiếu thanh này dùng 0%. Hỗ trợ Undo và lưu preset.

Map Litematica áp dụng khi chọn **Rìa rừng ẩm** hoặc preset riêng có **Shadow Edge Blur By Hour**. Đường cong dùng giờ chia cho 24 trên trục ngang và phần tăng bán kính trên trục dọc. Hiệu chỉnh dùng trực tiếp shadow map của layout đang mở, kể cả map chưa có bake ánh sáng. Map có bake mép bóng phù hợp tiếp tục dùng được thanh **Mép bóng đá buổi chiều** để điều chỉnh riêng phần bù cục bộ. Preset đã lưu trước v259 thiếu thanh mới mở ở 0% để giữ diện mạo đã lưu.

Ở mức **Đầy đủ**, map có bake mép bóng hợp lệ sẽ chuẩn bị shader đá lúc nạp map. Nếu có thêm bake ánh trời địa hình, bước chuẩn bị bao gồm biến thể nhận ánh trời đó. Điều này giảm độ khựng khi đến giờ hiệu ứng hoặc bật thanh **Mép bóng đá buổi chiều** lần đầu.

Trong **Biome Graphics → Lighting**, **Shadow Blur** và **Shadow Opacity** chỉnh bán kính lọc và độ đậm bóng nắng. Trong **Atmosphere and fog**, **Fog Depth Curve** chỉnh phân bố sương giữa hai mốc khoảng cách, **Fog Light Energy** chỉnh độ sáng của sương tích hợp. Spatial Mist vẫn dùng các tham số truyền sáng và tán xạ của vùng sương. Mức Nhẹ giữ đường cong và độ sáng của sương tích hợp.

Map thử dùng cặp **1,55 / 0,74** cho bóng và **1,45 / 0,78** cho sương. Preset Đồng cỏ lưu hành vi cũ (**1,25 / 0,782** và **1,70 / 0,75**). Các giá trị của Rìa rừng ẩm là hiệu chỉnh GAF cho map thử. B và F8 có thể dùng để kiểm tra chính xác lúc nào preset đang điều khiển hình ảnh. Các phím thử nghiệm U/P của WorldMap thuộc chế độ tham chiếu Forest. [Thuộc tính sương Godot](https://docs.godotengine.org/en/stable/classes/class_environment.html#class-environment-property-fog-depth-curve) · [Thuộc tính bóng Godot](https://docs.godotengine.org/en/stable/classes/class_light3d.html#class-light3d-property-shadow-blur).

Trong Forest, **Ánh sáng → Bóng và tương phản → Dịu sắc xanh trong bóng ban ngày** mặc định 50%. Lớp này phục hồi một phần màu trung tính trong bóng khi phần chỉnh màu tham chiếu làm nó quá xanh. Độ sáng tuyến tính của bóng được giữ. So 0% và 50% ở bậc đá gần X = −22,5, Z = −40,5 lúc 07:00 hoặc 16:30. **Shadow Grade Recovery By Hour** trong nhóm Color Grading của preset đặt cửa sổ hiệu lực, với hai đỉnh lúc 07:00 và 16:30. Preset biome dùng hậu kỳ portable tiếp tục áp chỉnh màu trong Environment. Preset lưu trước v162 thiếu thanh mới sẽ mở ở 0%.

**Địa hình & cây cỏ → Đá và mặt đất → Ánh phản xạ trên vách đá trong bóng** mặc định 50% trong Forest. Thanh này dùng trường ánh nắng hắt có sẵn của map để tăng độ đọc trên mặt đá đứng bị che. Hiệu ứng lên rõ nhất ở 07:00 và 16:30, yếu đi khi trời nhiều mây. Thông số **Shadowed Wall Return Scale** trong preset điều khiển biên độ. Map cần trường ánh sáng đã tính theo hình học và hướng nắng hợp lệ. Preset lưu trước v163 thiếu thanh này sẽ mở ở 0%.

**Ánh trời trong bóng sâu của đá** mặc định 50% trong cùng nhóm. So 0% và 50% tại bậc đá X = −22,5, Z = −40,5 lúc 07:00 hoặc 16:30. Hiệu ứng dùng sắc trời tại mặt đứng để nâng phần bóng sâu khi ánh hắt đã tính theo pha còn thấp. Khi bật trời nhiều mây, nhiều mặt đá đủ điều kiện hơn. Buổi trưa và ban đêm dùng đường chiếu sáng của các pha đó. **Sheltered Stone Return Scale** điều khiển biên độ trong preset. Shader dùng chung lấy dữ liệu từ trường ánh sáng khớp hình học và hướng nắng của scene. Hiện WorldMap Forest có đường cấp dữ liệu này. Các preset của map Litematica dùng depth fog, spatial mist và lighting chung như trước. Preset lưu trước v165 thiếu thanh này sẽ mở ở 0%.

**Ánh khuếch tán trên mặt đứng đá** dùng ánh trời khuếch tán đã tính tại mỗi mặt. Các mặt đứng nhận ít ánh trời được thêm một phần ánh có sắc dịu hơn. Phần thêm đi về 0 khi mặt hướng lên hoặc đã nhận đủ ánh trời. Thanh này mặc định 100% ở Forest và rõ nhất tại 07:00, 16:30, kể cả khi nhiều mây. Dùng 0% để so trước thay đổi. **Stone Wall Sky By Hour** trong preset đặt biên độ theo giờ. Map cần trường ánh sáng địa hình khớp hình học. Curve trống và preset lưu trước v170 thiếu khóa đều dùng 0%.

**Nhân vật → Ánh sáng trên nhân vật → Dịu dáng xanh khi nhìn gần** mặc định 100% trong Forest. So 0% và 100% khi đi sau thân cây ở lối rừng lúc 07:00 hoặc 16:30. Thiết lập chỉ giảm opacity của dáng đánh dấu phần bị che. Preset đặt mức gần bằng 75% của độ đậm cũ, rồi Camera Size từ 22–36 m tăng dần về mức cũ. **Daylight Canopy Cue Opacity** và **Canopy Cue Zoom Fade** lưu thông số trong biome. Preset ánh sáng trước v168 thiếu thanh này sẽ mở ở 0%.

Lượt vẽ dáng xanh dùng stencil để tô mỗi mẫu MSAA một lần. Mẫu có cây che mang giá trị 122. Phần mesh nhân vật đầu tiên tô mẫu đó đổi stencil về 121, cùng giá trị với phần nhân vật đang nhìn thấy. Các mặt mesh còn lại không tô lại mẫu đó. Độ đậm và phạm vi hoạt động tiếp tục đi theo các thanh hiện có.

**Ánh trời dịu trên Valorie dưới tán** mặc định 100% trong cùng nhóm. So 0% và 100% dưới tán lúc 07:00 hoặc 16:30, rồi đi ra mép bóng. Hiệu ứng dùng trường ánh trời và độ che tán của map, ưu tiên mặt và vai. **Actor Shade Sky By Hour** điều khiển biên độ theo giờ. Ngoài vùng che, buổi trưa và ban đêm dùng ánh sáng hiện có. Shader cần vật liệu nhân vật và trường ánh sáng hợp lệ. Preset không có đường cong hoặc preset lưu trước v171 thiếu khóa dùng 0%.

**Ánh sáng → Mặt trời và bầu trời → Ánh trời theo giờ** mặc định 100% trong Forest. **Ambient Energy By Hour** giảm ánh hắt từ 03:30, còn 90% lúc 04:05 rồi trở về 100% lúc 04:30 khi nắng lên. Từ 18:45, ánh hắt giảm dần còn 89,5% lúc 19:04 rồi tăng lên 105,5% lúc 19:22 để dịu bước đổi màu khi đèn sáng dần. Hệ số về 1 lúc 19:30. Các tỷ lệ này nhân với nguồn sáng đang thay đổi theo giờ. Trưa giữ nguyên mức cũ. Đỉnh sáng 135% lúc 08:30 và 16:30.

Đặt thanh ở 0% để bỏ ảnh hưởng của cả đường cong. Preset trước v167 thiếu thanh này sẽ mở ở 0%. Map Litematica dùng đường cong của biome đã chọn. Khi chỉnh giờ chuyển buổi, dùng giờ chia cho 24 làm trục ngang, đặt hệ số 1 ở hai đầu đoạn cần chỉnh, xem liên tục khi quang và nhiều mây ở cùng góc máy. Thay cường độ ánh trời không cần bake lại hướng nắng.

**Ánh sáng → Bóng và tương phản → Dịu màu cỏ và lá trong bóng** mặc định 65% trong Forest. So 0% và 65% ở lối rừng X = −23,5, Z = 17,5 lúc 07:00 hoặc 16:30. Lượt chỉnh màu tham chiếu phục hồi nhẹ sắc đỏ và độ sáng ở vùng xanh tối. Hiệu ứng phân loại theo màu và độ sáng của từng pixel, nên áp dụng được trên cỏ và lá cùng màu mà không cần mask riêng cho map. **Daylight Green Grade Scale** đặt biên độ trong preset, còn **Shadow Grade Recovery By Hour** đặt cửa sổ giờ dùng chung. Hiệu ứng cần Reference finish. Preset Litematica tiếp tục dùng grade của biome. Preset lưu trước v166 thiếu thanh mới sẽ mở ở 0%.

## Chỉnh chu kỳ theo biome

Khi muốn đổi đặc tính ánh sáng, sương, hậu kỳ hoặc vòng ngày đêm cho riêng một map, duplicate preset thành file `.tres` mới rồi gán cho map đó. Duplicate cả resource con Day/Night hoặc Overcast nếu cần sửa các track riêng. Nhiều biome có thể dùng chung một Weather resource.

Tại **Biome Graphics → Day and night**, mở **Day Night**. Preset Rìa rừng ẩm đã có resource riêng. Duplicate resource này trước khi chỉnh màu nắng, ánh trời, bầu trời hoặc sương cho biome khác. Có thể để trống từng track để dùng đường màu chung. Các màu là giá trị tuyệt đối. Track góc pitch/yaw tính bằng độ và track Exposure dùng giá trị exposure của môi trường. Các curve cường độ nắng, ánh môi trường và mật độ sương ở profile là hệ số nhân. **Ambient Energy By Hour** được áp dụng trước mức mây, với hệ số 1 nếu để trống. Preset Rìa rừng ẩm giữ 87% ánh môi trường từ 19:15 đến 20:15 để chi tiết trên lối đất và bậc đá còn rõ. Đường cong trở về hệ số 1 lúc 21:15. Map có đèn cục bộ vẫn dùng đường đèn riêng.

WorldMap Forest dùng **Afternoon Key By Hour** trên preset tham chiếu để phối dần màu và cường độ nắng từ các khung PIX cuối ngày. Trong **L → Cài đặt → Ánh sáng → Mặt trời và bầu trời**, kéo **Nắng cuối chiều** về 0% để so. Mức 100% dùng toàn bộ đường cong của preset, đạt tối đa 65% độ pha với chuỗi đo. Giờ xem được gán cho WorldMap và ảnh hưởng nằm trong 14:00–19:30. Giờ trưa và chạng vạng đã lưu giữ mốc cũ. Bản portable tiếp tục chỉnh màu nắng và cường độ qua **Day Night** và **Key Energy By Hour**.

Trong preset **Rìa rừng ẩm**, **Day Night → Sun Pitch Offset Degrees** giữ nguồn sáng ở 5° trên đường chân trời lúc 05:00 và 18:30 để bóng từ mái và bậc đá bớt kéo dài. Đoạn bù lúc bình minh bắt đầu lúc 02:30 và nối lại quỹ đạo cũ lúc 06:30, ngay mẫu nắng đầu tiên của atlas sương. Map đang dùng bộ mẫu mặc định giữ nguyên dữ liệu bake. Nếu tự chỉnh quỹ đạo trong khoảng có nắng trong sương, hãy tạo lại atlas cho map.

Chọn preset này trên map mới rồi thử **Đồ họa bản đồ → Hướng nắng sáng và chiều** ở 0% và 100% lúc 05:00. Quan sát bóng cột cầu hoặc bậc đá khi đồng hồ chạy qua bình minh. Kiểm lại lúc 07:00, 12:00 và 18:30 vì thanh này điều chỉnh toàn bộ quỹ đạo. Preset Forest tham chiếu có đường chuyển riêng.

Điểm 0,5 là 12:00. Giữ điểm 0/1 bằng nhau cho các track vòng lặp và chọn nội suy tuyến tính hoặc cubic để màu chuyển dần giữa các mốc. Với yaw qua ±180°, nhập các giá trị liên tục như 170° → 190° để hướng nắng đi qua góc ngắn. Curve cường độ nắng hay mật độ sương vừa tạo mà chưa đặt điểm giữ hệ số 1. **Weather → Start Overcast** đặt mức mây lúc mở map. F8 giữ giờ và mức mây hiện tại khi hai preset đều có cấu hình Overcast. Không cần đổi shader để đổi những thông số này.

Trong **Atmosphere and fog → Spatial mist**, **Local Mist By Hour** và **Additional Mist By Hour** điều khiển hai vùng sương độc lập. Curve dùng cùng trục 0–1 theo giờ và nhân với cường độ đã chọn trong preset và mức mây. Curve để trống giữ hệ số 1. Đặt **Local Mist Region** và **Additional Mist Region** ở node map theo địa hình thực tế. Trong scene Đồng cỏ, đi tới cụm đá gần X = 4,5, Z = −11,5, bấm **T** đến 07:00 hoặc 16:30 và **J** để đối chiếu. Túi sương ở cụm đá bật theo preset Rìa rừng ẩm, về 0 trong khung quanh 12:00.

Vùng sương cục bộ được tính theo tâm và bán kính trong không gian thế giới. Nếu một tia nhìn đi qua vùng đó ở cả hai phía của mốc bắt đầu lớp sương xa, cả hai đoạn đều đóng góp vào độ truyền sáng và màu tán xạ. Bạn có thể đặt vùng sương phía sau bậc đá hoặc qua một lòng trũng, rồi đổi `Fog Depth M` theo biome.

**Alternate Mist Region** cho phép chuyển giữa hai vùng sương theo giờ. Đặt tâm và bán kính trong node map rồi thêm **Alternate Mist By Hour** trong preset. Có thể cho đường cong vùng mới tăng dần khi **Local Mist By Hour** đang giảm. Trong khoảng chồng giờ, mỗi vùng giữ vị trí, màu tán xạ và mật độ riêng. **Additional Mist Region** vẫn hoạt động độc lập. Cả ba vùng nhận **Overcast Center Offset M** và đi qua cùng lượt tích phân sương trên Mobile. Trên WorldMap, chọn **Dùng nhanh → Sương chân cây · 20:15** rồi thử **Sương & hiệu ứng → Sương cục bộ → Sương chân cây sau chạng vạng** ở 42% và 0%.

Các vị trí vùng sương và đèn, cùng dữ liệu ánh sáng đã bake theo hình học, thuộc về map. Cần đặt hoặc dựng lại khi đổi layout. Các tính năng cần texture/LUT PIX và cache chiếu sáng riêng của Forest vẫn chạy qua preset tham chiếu trên WorldMap. Map Litematica mới dùng cấu hình portable.

Ở bậc đá WorldMap, vị trí vân sam và hai trường ánh trời, tán xạ định hướng nằm cùng hồ sơ private. **Forest Basin Layout Profile** nạp bố cục hiện tại dựa trên hash của map, nguồn cây và bộ bake. Khi thiếu hoặc không khớp, **Forest Basin Fallback Profile** nạp bố cục đã kiểm chứng trước đó. Khi cả hai hồ sơ đều thiếu, grove giữ 12 cây gốc. Trên máy có bộ nghiên cứu mới, xem lối lên bậc gần X = −22,5, Z = −40,5 lúc **07:00** hoặc **16:30** để thấy vệt nắng đi qua Valorie và các mặt đá sát đó.

**Hai cụm đá ở chân bậc** trong Cài đặt bật/tắt hai tảng ở phía trước bậc đá, khoảng X = −28, Z = −33,75 và X = −20,55, Z = −37,5. F5 Forest nạp sẵn khi scene và asset riêng khớp. Trường **Basin Boulder Placements** nhận các hàng X, Z, góc quay theo độ và mã mesh đã xác minh. Đá cùng dùng atlas đã kiểm, va chạm theo mesh và sương của map. Bố trí yêu cầu nền phẳng và khoảng trống giữa các cụm. Compatibility dùng địa hình gốc.

**Địa hình & cây cỏ → Đá và mặt đất → Nắng ấm trên mặt đá** cho phép so mức 0% và 100% tại mép bậc lúc 07:00 hoặc 16:30. Preset Forest để 100%. Phản ứng dùng cùng ánh nắng, độ che và mây của shader mặt đá đang chạy. Map khác có thể đặt *Stone Sun Warmth* và đường cong *Shadow Grade Recovery by Hour* trong profile biome. Giá trị 0 giữ cách chiếu sáng trước đây. Preset lưu trước v185 thiếu thanh này tải ở 0%. Compatibility dùng cấu hình đá hiện có.

**Local Actor Bounce Profile** là trường tùy chọn do map gán. Bộ nạp kiểm hash của profile, bố cục cây và atlas tán xạ đang dùng. Forest mở rộng ánh nắng hắt lên Valorie tới bậc đá. Điều chỉnh bằng **Nhân vật → Ánh sáng trên nhân vật → Ánh nắng hắt lên nhân vật**. Mức mặc định là 50%. Độ mạnh giảm về 0 ở biên vùng, còn ở lối rừng vẫn dùng trường gốc. Buổi trưa ưu tiên đường nắng đã duyệt. Các map portable tiếp tục dùng cấu hình biome của chúng.

**Ground Haze** và **Twilight Ground Haze** nằm trong **Biome Graphics → Atmosphere and fog → Spatial mist**. Cả hai dùng cùng tài nguyên để đặt dải khoảng cách tính sau nhân vật, cao độ tính từ **Atmosphere Base Y** của map và cửa sổ giờ. Sương thấp dùng cùng mốc cao độ, hữu ích khi spawn trên sườn đồi nhưng sương cần nằm dưới thung lũng. **Local Mist Region** và **Additional Mist Region** vẫn dùng tâm và bán kính theo tọa độ tuyệt đối. Bốn mốc giờ là bắt đầu, đạt mức cao nhất, bắt đầu giảm và hết. Cửa sổ có bốn số 0 được bỏ qua. Khi Ground Haze đang hoạt động, nó được ưu tiên. Khi lớp này hết giờ hoặc có cường độ 0, hệ thống lấy Twilight Ground Haze. Hai lớp điều chỉnh ánh sáng tán xạ trong sương và giữ nguyên extinction.

Forest lưu thông số hai lớp sương thấp trong preset tham chiếu. **Sương & hiệu ứng → Sương theo khoảng cách** vẫn có các slider riêng của Forest. Rìa rừng ẩm mặc định có lớp tán xạ thấp từ 18:45 đến 21:09, mạnh nhất từ 19:30 đến 20:00. Đồng cỏ dùng cấu hình sương nhẹ hơn. Mở **MeadowBiomeReview**, đi tới cụm đá rồi bấm **T** để tới 18:30 hoặc dùng **Shift+T** cho thời gian chạy qua 19:30. **J** bật/tắt spatial mist và **F8** đổi biome. Mức Đầy đủ và Cân bằng chạy lớp tán xạ này. Mức Nhẹ và Compatibility dùng depth fog tích hợp. [Hỗ trợ renderer trong Godot](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html)

Map import nạp khí quyển từ preset portable. Dữ liệu khí quyển Forest theo hash chỉ được đọc trên đường chạy tham chiếu. Quy trình dựng map mới dùng cùng controller và shader. Vùng sương cục bộ, vị trí đèn và các trường ánh sáng theo hình học vẫn thuộc từng scene.

**Stone Ledge Occlusion By Hour** điều chỉnh suy giảm ánh sáng môi trường ở chân mặt đá đứng có bậc đỡ. Bộ nhận dùng bản đồ độ cao terrain sẵn có và chia sẻ cách tính với vật liệu mặt cắt camera. **Rìa rừng ẩm** đạt mức 0,16 lúc 07:00 và 0,20 lúc 16:30, lùi về 0 quanh trưa và từ 19:00. Vào **Đồ họa bản đồ → Chiều sâu chân bậc đá** để so 0% và 100%. Mức Cân bằng và Đầy đủ trên Mobile dùng đường cong khi biome khai báo. Preset Meadow, mức Nhẹ và Compatibility dùng giá trị 0.

**Stone Tread Contact Transport** điều chỉnh phần bóng tiếp xúc của mặt đá ngang được chuyển sang ambient occlusion. Nắng vẫn chiếu lên phần mặt đá này theo độ che hình học. **Rìa rừng ẩm** chuyển tối đa 60% vào buổi chiều. Đường cong **Stone Ledge Occlusion By Hour** và thanh **Chiều sâu chân bậc đá** chỉnh mức áp dụng trong gameplay. Map import dùng lại trường độ cao hiện có. Mục này mặc định bằng 0 ở profile chưa khai báo.

**Terrain Mist Visibility By Hour** đặt phần ánh tán xạ của sương chịu che khuất bởi địa hình. **Rìa rừng ẩm** dùng 0,32 lúc 07:00 và 16:30. Vào **Đồ họa bản đồ → Ánh sương theo địa hình** để điều chỉnh hoặc so với 0%. Mỗi scene có thể trỏ `terrain_mist_visibility_path` tới trường R8 riêng. Bộ nạp kiểm SHA của layout trước khi dùng. Mật độ, truyền sáng, đèn cục bộ và hai túi sương theo map giữ công thức hiện hành.

Tạo trường mới với `py -3 scripts/bake_terrain_mist_visibility.py <runtime.json> <output-stem>` có NumPy. Chạy Godot từ thư mục `game_mobile_3d` với `--script res://tools/pack_terrain_mist_visibility.gd -- <output-stem.json> res://<map-folder>/mist_visibility.res` để đóng resource. Bước đóng gói cần renderer cho texture 3D. Gán resource vào trường đường dẫn của scene. Sau khi đổi layout cần bake lại trường để hash khớp.

**Grove Mist By Hour** đặt độ nhận sương của thân và tán cho những map dùng hệ thống cây Grove. Forest chuyển mượt về cách đã duyệt quanh 12:00 và dùng độ nhận sương đầy đủ như terrain ở 09:30 và 14:15. Curve trống giữ cách cũ. Trong WorldMap, **Sương & hiệu ứng → Sương cục bộ → Sương đồng nhất trên cây** điều chỉnh mức pha trộn với curve. Map Meadow hiện dùng hệ cây khác.

**Ánh trời dịu trên mặt bên của Valorie** nằm ở **Nhân vật → Ánh sáng trên nhân vật**. Preset Forest bật 100%, rõ nhất khi Valorie đứng trong râm ở 07:00 hoặc 16:30. **Actor Side Sky By Hour** điều khiển thời gian tác động. Material phải nhận trường ánh trời nhân vật đã xác minh và dùng đường diffuse trong Forward Mobile. Mặt hướng lên, kiếm, ánh nắng trực tiếp và đèn hông dùng cấu hình riêng. Curve trống hoặc preset lưu trước v178 thiếu mục này cho gain bằng 0.

**Bark Irradiance By Hour** và **Bark Irradiance Tint** chỉnh sắc ánh trời nhận trên vỏ cây của Grove. Forest dùng mức rõ nhất lúc 16:30, giữa các mốc 14:00 và 18:40. Trong **Địa hình & cây cỏ → Cây và tán rừng → Sắc ánh trời trên vỏ cây**, so 0% và 100% ở lối rừng. Hiệu chỉnh chạy trước sương và hậu kỳ, dùng ánh trời do map sở hữu và giữ độ chói phản xạ gần mức gốc. Nó áp dụng cho vật liệu Grove có vùng atlas vỏ cây trên Forward Mobile. Curve trống đưa cường độ về 0. Preset lưu trước v175 dùng 0% nếu thiếu mục này.

**Ánh hắt dịu trên vỏ cây** trong cùng mục chỉnh lượng ánh khuếch tán lên phần vỏ, giảm dần trong đoạn 0,12–0,92 m tính từ gốc. Forest mặc định 100%, với đỉnh ở 07:00 và 16:30, kể cả trời nhiều mây. Giữa trưa và đêm giữ mức cũ. Preset dùng **Bark Diffuse Return By Hour** và **Bark Diffuse Return Tint**. Vật liệu Grove phải có atlas tách vỏ và chạy đường ánh trời trên Forward Mobile. Preset v176 thiếu mục này mở ở 0% để giữ hình trước đó.

**Projected Opening Recovery By Hour** đặt mức phục hồi vệt nắng qua khe trong preset Forest tham chiếu. Forest dùng mạnh nhất lúc 09:30 và 14:15 trời quang, rồi giảm qua các mốc lân cận. **Ánh sáng → Mặt trời và bầu trời → Nắng qua khe tán** điều chỉnh cường độ trong game. Mẫu chiếu Forest thuộc WorldMap. Các scene import dùng ánh nắng, bóng hình học và phản ứng thời tiết của preset portable.

**Day Grass Shadow Compactness** đặt mặc định cho map dùng adapter vật liệu cỏ. Trên Forest, **Địa hình & cây cỏ → Cỏ và tương tác → Bóng cỏ sáng / chiều** mặc định 200%, so với mức trước là 100%. Lúc 07:00 và 16:30, đỉnh bụi cỏ trong lượt vẽ bóng nắng dùng 70% chiều cao hiển thị. Mức rút giảm mượt về 0 tại 12:00 và 19:00. Các preset cũ giữ giá trị đã lưu. Phần cỏ hiển thị, bóng cây và cấu hình Meadow giữ nguyên.

**Ổn định vệt nắng trên cỏ** nằm trong **Địa hình & cây cỏ → Cỏ và tương tác**. Forest mặc định lấy mẫu giữa vị trí nghỉ và vị trí lá đã uốn, mạnh nhất lúc 07:00 và 16:30. Tính năng chỉ điều chỉnh nơi lấy mẫu ánh nắng có họa tiết trên lá. Mức 0% khôi phục cách lấy mẫu cũ. Recipe v212 lưu mức đã chọn và recipe cũ thiếu khóa mở ở 0%. Biome mới mặc định dùng 0; map dùng adapter vật liệu cỏ có thể đặt **Day Grass Sunlight Stability** trong profile.

**Shadow Diffuse By Hour** đặt lượng ánh bù khuếch tán cho các vật liệu có đường chiếu nắng riêng của WorldMap. Ở Forest, mặc định đạt đỉnh 0,06 lúc 07:00 và 16:30, giảm về 0 quanh trưa và ban đêm. Vào **L → Cài đặt → Địa hình & cây cỏ → Đá và mặt đất → Ánh dịu trong bóng trên đất và cỏ** và so 0% với 100% ở lối vào bậc đá. Hiệu ứng đi theo độ che hiện tại của nguồn nắng và màu ánh môi trường, dùng cùng lượt chiếu sáng. Preset đã lưu trước v173 dùng 0% nếu thiếu mục này. Mục này thuộc đường vật liệu nâng cao của WorldMap; biome import tiếp tục dùng ánh môi trường và fog theo preset của map.

**Daylight Shadow Luminance Scale** đặt mức nâng chi tiết ở vùng râm trong bước Reference finish. WorldMap Forest mặc định dùng 0,30 và đường giờ **Shadow Grade Recovery By Hour**. Vào **L → Cài đặt → Ánh sáng → Bóng và tương phản → Chi tiết vùng râm sáng và chiều** để so 0% và 100% ở lối rừng lúc 07:00 hoặc bậc đá lúc 16:30. Hiệu ứng giữ sắc của bóng, dùng chung pass phối màu hiện có và về 0 quanh trưa và ban đêm. Giá trị khởi tạo của profile mới là 0. Preset người chơi trước v172 dùng 0% khi chưa lưu mục này. Map portable vẫn dùng Color Grading và adaptive bloom của biome; thanh này thuộc Reference finish của Forest.

**Daylight Shade Retention** giữ lại độ tương phản nơi sương che bóng ở xa. Forest đặt 0,55 trong profile, với thanh **L → Cài đặt → Ánh sáng → Bóng và tương phản → Chiều sâu bóng râm qua sương** ở 100% theo mặc định. Kéo về 0% để đối chiếu tại bậc đá lúc 16:30. Bước phối màu dùng lại mẫu độ sâu và độ truyền sáng của lượt sương hiện có. Profile mới khởi tạo 0. Công thức lưu trước v182 cũng dùng 0% khi thiếu mục này. Trưa, đêm và renderer không hỗ trợ lấy mẫu depth MSAA tiếp tục dùng thiết lập cũ.

**Twilight Ground Shade Strength** đặt mức hạ ánh hắt trên đá, đất và cỏ có bộ nhận ánh hắt chạng vạng. Forest mặc định 0,35. Thử ở 19:30 bằng **Địa hình & cây cỏ → Đá và mặt đất → Ánh hắt mặt đất lúc chạng vạng**. Mức 35% giữ thêm chi tiết trên lối đi, 100% cho kết quả cũ. Giá trị đã lưu trong công thức tiếp tục được ưu tiên. Biome portable dùng đường ánh sáng theo giờ của preset.

**Twilight Leaf Lamp Shoulder Strength** đặt độ dịu của phản sáng mạnh trên lá có atlas Grove hỗ trợ. Forest dùng 0,40 trong cửa sổ chạng vạng, có thanh **Địa hình & cây cỏ → Cây và tán rừng → Dịu ánh đèn hông trên lá**. 0% đối chiếu ở 19:30. Hiệu chỉnh chỉ tác động lên vật liệu lá có đường nhận đèn hông trên Forward Mobile. Preset v180 trở về trước dùng 0% khi thiếu trường này. Profile portable không có hiệu ứng mặc định.

**Night Leaf Lamp Shoulder Strength** làm dịu phần ánh đèn mạnh trước khi nhân màu texture để giữ tương phản giữa các vân lá. Forest chuyển từ hệ số chạng vạng sang 0,30 ban đêm. Trên map nhập, chọn **Rìa rừng ẩm** và đặt khối lá trong layout. Khi **Player Pool By Hour** cấp ánh sáng, profile này dùng 0,30 cho lá. Có thể dùng ngay với preset, kể cả khi chưa tính dữ liệu ánh sáng riêng cho map. Profile đặt hệ số 0 hoặc thiếu đường cong đèn sẽ bỏ qua hiệu ứng.

Trong **Đồ họa bản đồ**, chọn **Dịu ánh đèn hông trên lá ban đêm**. Thanh này chỉ xuất hiện nếu layout có lá và có biome hỗ trợ. Dùng mức Cân bằng hoặc Đầy đủ. Đứng sát lá, so 0% và 100% ở 19:30 và 22:00 rồi thử lưu, nạp và hoàn tác. Kiểm cả đoạn đèn mờ dần trước bình minh, lúc qua nửa đêm và khi sang chiều. Ở 07:00, 12:00 và 16:30, thay đổi thanh này trên preset mặc định phải giữ nguyên ánh sáng ban ngày. Đèn trên map được phân biệt với đèn nhân vật bằng hướng tới nguồn sáng, nên hai đèn gần như trùng hướng từ một điểm trên lá có thể bị nhận nhầm.

## Mức chất lượng theo map và thiết bị

Chọn **Biome Quality** trong Inspector của map. **Đầy đủ** là mặc định. **Cân bằng** giữ spatial mist với lưới thưa hơn và dùng glow tích hợp. **Nhẹ** dùng depth fog và glow tích hợp. Tất cả dùng chung giờ, mây, màu, ánh sáng và tonemapping của biome. Với preset bật spatial mist, **Essential Fog Scale** chỉnh lượng depth fog dự phòng ở mức Nhẹ. So ba mức ngay trong map bằng **Shift+F7**. Phím này chỉ đổi mức của phiên đang chơi. Biome Quality áp dụng cho map portable. Forest vẫn đi qua cấu hình tham chiếu riêng.

Khi hạ chất lượng hoặc chuyển sang biome dùng depth fog, hệ thống giải phóng texture và bộ đệm của các lượt sương và hậu kỳ đã tắt. Chương trình GPU được giữ trong phiên của map để lần bật lại nhanh hơn. Thoát map giải phóng các chương trình này.

Preset **Rìa rừng ẩm** đặt **Làm mượt mép hình** ở 60% khi dùng mức **Đầy đủ**. Mở mục **Đồ họa bản đồ** trong cài đặt để so với 0%, hoặc đặt mặc định qua **Display Edge Strength** trong resource biome. Bộ lọc dùng chung texture trung gian với adaptive bloom và local exposure. Nó đo tương phản từ ảnh HDR, hòa màu trong không gian cảnh trước khi Godot tonemap và áp dụng grade. Lịch của adaptive bloom cũng điều tiết cường độ lọc, đưa hiệu ứng về 0 quanh trưa. Mức **Cân bằng** và **Nhẹ** dùng cấu hình khử răng cưa sẵn có của cảnh. Thiết lập này cũng dùng được trên đường Device Review, nơi phase finish riêng của Forest không được nạp.

Bộ lọc chung cho Device Review và Forest F5 nội suy vị trí kết thúc dò khi chênh sáng sát ngưỡng. Khi hai hướng mép gần như ngang nhau, nó pha màu đối xứng từ bốn điểm lân cận. Vùng tương phản thấp giữ màu gốc. Cách này giảm điểm nhấp nháy ở cỏ khi đổi chiếu sáng hoặc di chuyển camera và dùng cùng số lượt xử lý hậu kỳ.

**Adaptive Bloom Shadow Support By Hour** đặt tỷ lệ giữ lại ánh sáng từ các tông tối vừa trong bước lọc nguồn bloom. Mức **Đầy đủ** của preset **Rìa rừng ẩm** tăng từ 0 lúc 19:30 lên 0,54 lúc 22:00 và lùi về 0 lúc 05:15. Vào **Đồ họa bản đồ → Ánh tán mềm ban đêm** để so 0% và 100%. Lõi phát sáng mạnh và vùng gần đen giữ đường lọc gốc. Hiệu ứng dùng buffer bloom hiện hành. Profile không khai báo curve có giá trị 0.

### Đèn quanh nhân vật trên map nhập

Chọn preset **Rìa rừng ẩm** trong Inspector của map Litematica và chạy ở chế độ gameplay trên Godot Mobile. Đèn sáng dần từ 18:00 đến 21:00, giữ qua nửa đêm rồi tắt dần từ 03:00 đến 06:00. Đường **Player Pool By Hour** giữ 50% lúc 03:45, 25% lúc 04:30 và 13,25% lúc 05:15 để dễ thấy đường dưới mái hoặc tán cây. Đèn của nhân vật và phần tán xạ trong sương giảm cùng nhau. Đèn cố định có đường riêng. Ngoài trời, nguồn sáng mặc định ở độ cao 2,71 m so với chân nhân vật như trong Forest. Hệ thống bám tư thế hiển thị sau nội suy. Ánh sáng này hoạt động cả trên nhân vật portable chưa có mô hình đèn đeo hông.

Khi nhân vật đi sát mái đá hoặc nhảy dưới cầu, nguồn sáng trên đầu tự hạ dần trong phạm vi 0,75 m từ mép mái và cách mặt dưới ít nhất 0,17 m khi ở ngay bên dưới. Mô hình đèn vẫn đeo ở hông. Map mới dùng luôn lưới khối và nửa khối đặc của địa hình đã nhập. Không cần bake thêm. Mái trang trí bằng mesh rời ngoài lưới này không tham gia phép dò.

- Trong **Đồ họa bản đồ**, chỉnh **Ánh đèn quanh nhân vật** để thay cường độ hoặc kéo về 0 để xem cảnh trước khi thêm đèn. Dùng **Địa hình chắn đèn hông** để so bóng sau cột hoặc mép đá. Cả hai thanh dùng chung khóa lưu preset với Forest và hỗ trợ Hoàn tác.
- **Đầy đủ** dùng bóng địa hình và thêm ánh đèn vào hai mẫu phản xạ nền sẵn có khi **Ánh hắt từ nền** hoạt động. Cỏ, đất và đá hắt màu riêng lên người. Nếu nguồn sáng cục bộ khác đang đổ bóng, hệ thống giữ atlas cho nguồn đó và tạm bỏ bóng của đèn người chơi.
- **Cân bằng** giữ nguồn sáng trực tiếp, bỏ bóng đèn và phần dò tia bổ sung. **Nhẹ** và chế độ xem toàn map tắt nguồn sáng này.
- Trong preset mới, đặt **Player Pool By Hour** theo giờ chia 24, hai đầu đường cong cùng giá trị. Chỉnh **Player Pool Energy**, **Player Pool Radius**, **Player Pool Color**, **Lantern Terrain Shadow** và **Actor Player Pool Return**. Để trống đường cong để tắt như Meadow. Phần hắt cần **Actor Ground Light By Hour**. Đèn dùng geometry và collision hiện tại, không cần tọa độ đặt đèn hoặc bake mới.

Kiểm tra lúc 19:30 và 22:00, đi quanh vật cản, đổi thời tiết và chuyển sang Meadow rồi quay lại. Thử nhảy dưới cầu rồi đi ra ngoài trời. Vệt sáng trên nền phải chuyển mềm qua mép cầu và không bị cắt thành hình bầu dục ở đỉnh cú nhảy. So 07:00, 12:00, 16:30 với thanh cường độ ở 0 và 100%. Kiểm thêm lúc qua nửa đêm và bình minh bằng đồng hồ liên tục.

**Ánh hắt từ nền** trong preset Rìa rừng ẩm dùng hai nguồn khuếch tán dành cho nhân vật portable. Khi mẫu ở xa rơi xuống một tầng thấp, hệ thống tìm mặt ngang gần cao độ chân hơn. Nếu phía đó thiếu điểm nền và có vách gần, hệ thống lấy nguồn nhẹ từ vách, giảm cường độ ở khoảng cách gần và chuyển dần khi nhân vật đi qua bậc. Mức Nhẹ và mốc trưa của preset giữ đường xử lý trước đó. Dùng thanh ở mục **Đồ họa bản đồ** để điều chỉnh.

**Ánh đèn hắt lên người** trong **Đồ họa bản đồ** giúp mặt và áo nhận thêm màu từ vùng nền được đèn người chơi chiếu sáng. Thử trên MeadowBiomeReview lúc 19:30 và 22:00, chọn **Rìa rừng ẩm → Đầy đủ**, giữ **Ánh hắt từ nền** ở 100%, rồi so mức 0% và 100% khi đi từ vùng cỏ tới sát cột. Thanh này có hoàn tác và lưu cùng preset. Bản lưu trước v279 thiếu thiết lập sẽ giữ mức 0%.

**Bóng tiếp xúc dưới chân** trong **Đồ họa bản đồ** làm tối nhẹ mặt nền ngay dưới từng đế giày. Chọn **Đầy đủ**, so 0% và 45% ở 07:00 hoặc 22:00 trên nền đá, rồi nhảy và đi dưới cầu. Bóng nhạt khi chân rời đất và tắt lúc 12:00. Thanh này hỗ trợ hoàn tác và lưu cùng preset.

Trên map nhập, chỉnh **Lighting → Sole Contact Strength** của biome. Đồng cỏ ven rừng và Rìa rừng ẩm dùng 0,60. Biome chưa cấu hình dùng 0. Từng chân dò mặt đỡ theo cao độ trong dữ liệu địa hình sẵn có, không cần bake thêm. Bóng chỉ tác động lên mặt trên của địa hình, kể cả khi mở mặt cắt. Lá cỏ, nội thất và mesh rời không nhận bóng này. Forest tham chiếu giữ cách giảm ánh sáng gián tiếp riêng. Chạy `godot --rendering-method mobile --script res://tests/test_portable_sole.gd` từ thư mục `game_mobile_3d` để kiểm tra.

Để dùng cho map nhập khác, cấu hình **Actor Ground Light By Hour**, **Player Pool By Hour**, **Actor Player Pool Return** và **Actor Lamp Spread** trên preset biome. Rìa rừng ẩm dùng 0,85 cho độ lan, biome chưa cấu hình dùng 0. Hai đèn khuếch tán sẵn có giảm độ suy hao theo phần ánh đèn người chơi phản xạ từ nền. Mẫu vách và bậc gần giữ cách suy hao cũ. Dùng collision hiện tại, không cần bake. Cân bằng và Nhẹ bỏ phần ánh hắt đèn này. Forest tham chiếu có vật liệu nhân vật riêng.

**Actor Lamp Side Return** bổ sung hai mẫu vuông góc với cặp ban đầu để má và vai vẫn nhận ánh hắt khi nhân vật quay nghiêng. Rìa rừng ẩm dùng 0,95, các biome chưa đặt giá trị dùng 0. Đặt về 0 trong Inspector để cô lập riêng phần hắt hai bên. Thanh **Ánh đèn hắt lên người** điều chỉnh cả độ lan và phần hắt hai bên. Khi nhân vật đứng sát cột, kiểm tra bên bị cột che và bên hở riêng ở góc quay 30–60°. Nền cần có va chạm và dữ liệu địa hình của chính map đó.

Trên map nhập, tâm các nguồn hắt bám theo vị trí ngang của nhân vật ở từng khung hình. Độ cao vẫn theo mặt đất khi nhảy. Hệ thống làm mượt màu, công suất và thay đổi điểm tựa khi qua bậc hoặc sát vách. Khi tính đường từ đèn tới nền, hệ thống lấy vị trí chân và độ cao đèn trong cùng nhịp vật lý. Quy tắc này tự áp dụng cho các biome có **Ánh hắt từ nền**. Không cần tạo lại dữ liệu map.

Ở mức Đầy đủ, hệ thống dùng thêm tối đa hai OmniLight3D chỉ chiếu lên nhân vật, không tạo bóng hoặc phản xạ gương. Hai cặp dò nền luân phiên theo nhịp vật lý. Mỗi mẫu bên kiểm cả đường từ đèn đến nền và từ nền về thân người. Khi thử map có nhiều nguồn sáng cục bộ cạnh nhau, kiểm tra giới hạn số đèn trên mỗi mesh của thiết bị. Mức Cân bằng và Nhẹ không dùng cặp bổ sung.

Trong Inspector của preset, **Actor Ground Light By Hour** tăng nhẹ ánh hắt lúc 19:30 và 22:00 để mặt và thân còn chi tiết trong vùng tối. Hiệu ứng lấy mẫu địa hình trực tiếp nên map Litematica mới dùng được ngay khi chọn Rìa rừng ẩm.

### Nắng hắt vào vùng râm

Với map Litematica, chọn **Rìa rừng ẩm** và mức **Đầy đủ** trên Godot Mobile. Đứng dưới mái, gần khoảng đất có nắng lúc 07:00 hoặc 16:30. Trong **Cài đặt → Đồ họa bản đồ**, giữ **Ánh hắt từ nền** ở 100% và thử kéo **Nắng hắt vào vùng râm** từ 0% đến 100%. So sánh mặt và thân nhân vật ở cùng góc máy khi trời quang và khi mây 75%. Đi ra nắng hoặc vào sâu dưới mái để kiểm tra ánh hắt giảm đi. Mốc 12:00 và ánh đèn ban đêm giữ nguyên. Thanh này hỗ trợ hoàn tác và lưu preset. Bản lưu trước v270 thiếu trường mới sẽ dùng 0%.

Để dùng trên biome khác, thêm hai đường cong **Actor Ground Light By Hour** và **Actor Sun Return By Hour** với trục thời gian bằng giờ chia 24. Đặt đường thứ hai về 0 khi nguồn chính là ánh trăng. Nếu thiếu đường thứ hai, biome chỉ dùng ánh hắt sẵn có. Forest có nhánh vật liệu nhân vật riêng. Mức Cân bằng giữ ánh hắt nền và bỏ phép thử nắng. Mức Nhẹ bỏ cả hai.

Hai nguồn khuếch tán hiện có lấy màu từ đất, cỏ hoặc đá gần chân khi đầu hoặc ngực bị che nắng. Hệ thống kiểm tra đường tới mặt trời trong phạm vi 24 m và đường từ nền về ngực trên lưới nửa khối của layout. Không cần bake riêng. Lưới chỉ xét địa hình đặc, nên tán lá, vật thể động và bóng xa có thể khác bóng hiển thị. Khi đứng yên, độ che thay đổi dần theo giờ để giảm nhảy sáng ở mép cột.

## Nhịp lên đèn khi trời tối

Trong Forest, đèn hông sáng dần từ 18:30 đến 19:00. Phần đầu tăng nhẹ hơn để màu cỏ, đá, sương và ánh hắt lên người chuyển êm khi trời còn sáng. Giờ của mặt trời, thời tiết và các mốc sáng từ 19:00 được giữ nguyên. Mở **Cài đặt → Ánh sáng → Đèn và vật phát sáng → Đèn hông sáng dần** ở 18:40. So mức 0% (nhịp cũ) với 100% (mặc định). Công thức từ v268 trở về trước thiếu thanh này sẽ dùng 0% khi tải lại.

Trên map nhập, đặt **Lantern Rise Hours** trong preset biome vào đoạn tăng đầu tiên của **Player Pool By Hour**. Dùng giờ thập phân trong cùng ngày, ví dụ (18, 19.5) cho 18:00 đến 19:30. Hai đầu giữ nguyên giá trị. Để (0, 0) nếu đường cong đã đủ dịu. Tính năng dùng chung cấu hình đèn của biome, không cần bake hay sửa layout. Kiểm tra ở mức Cân bằng hoặc Đầy đủ khi bật đèn nhân vật.

Khi duyệt một biome, đối chiếu cả cảnh rộng và cận với góc cố định cho từng chuỗi ở 07:00, 12:00, 16:30, 19:30 và 22:00. Xem thêm hai đầu khoảng lên đèn, giữa khoảng và hai đoạn liền kề khi đồng hồ chạy, cả lúc quang lẫn nhiều mây. Kiểm tra lại khi đi qua rìa bóng cây. Giữ màu vật liệu, mặt và thân nhân vật dễ nhận ra khi ánh trời nhường chỗ cho đèn.

## Giảm chớp sáng trên trang phục Kai

Chọn **Kai Survival 3D** lúc 22:00. Mở **Nhân vật → Ánh sáng trên nhân vật → Dịu viền trang phục Kai**. Phóng gần, đi vài bước rồi so 0% với 100% trên cổ tay, thắt lưng và dây đeo. Thanh này giảm ánh đèn hông phản lại từ các gờ nhỏ trên trang phục. Để chỉnh độ chói của kính và bệ đá, dùng **Ánh sáng → Đèn và vật phát sáng → Dịu lõi đèn**.

Biome có hỗ trợ Kai và ánh sáng trực tiếp của đèn hông dùng **Kai Gear Lamp Compression**. Forest đặt 4, mặc định của biome mới là 0. Không cần bake. Shader chỉ điều chỉnh ánh sáng từ nguồn khớp với đèn của nhân vật trên vật liệu trang phục đã xác nhận. Ánh mặt trời, mặt, kính đèn và vùng sáng trên nền giữ cách chiếu cũ. Preset trước phiên bản 278 thiếu thanh này sẽ giữ 0%. Chọn 100% rồi lưu lại nếu muốn dùng mức mới.

## Ánh hắt từ đèn cố định lên nhân vật

Trong Forest, dùng **Ánh sáng → Đèn và vật phát sáng → Ánh hắt quanh bệ đá**. Đứng cạnh bệ lúc 19:30 hoặc 22:00, xoay người rồi so 0% với 100%. Thanh này điều chỉnh cả nền và người. **Dịu lõi đèn** điều chỉnh phần phát sáng của vật liệu. Thử đổi skin, hoàn tác và chuyển về 12:00 để kiểm tra bệ đã tắt.

Hệ số `actor_fixture_return` trong preset biome điều chỉnh ánh hắt nhận bởi nhân vật. Forest dùng 0,46 cho hai skin PBR. Màu và bán kính đến từ cùng hàm chiếu sáng với terrain. Vị trí và thời điểm sáng do bệ đang hiện trong map cung cấp. Nhân vật chuyển động dùng ba mức che khuất ở chân, thân và đầu, độc lập với dữ liệu bake của mặt đá.

Trên map Litematica, chọn preset **Rìa rừng ẩm**, mức **Đầy đủ**, đặt điểm đèn theo layout và kiểm tra **Ánh hắt từ nền**. Đèn cố định có sẵn chiếu lên các điểm lấy mẫu đất. Hệ thống dùng ba mức che khuất đó để tính lượng ánh sáng từ đất tới nhân vật, ưu tiên thân. Hệ số trên có thang đo riêng theo cách tính của mỗi nhánh. Chỉ các khối địa hình đặc trong lưới của map tham gia phép thử, kể cả nửa khối. Không cần tạo dữ liệu bake mới. Đối chiếu chỗ trống với phía sau cột và mép bậc. Đổi sang preset không có đèn để kiểm tra hiệu ứng tắt.

## Ánh nền lúc đèn bắt đầu sáng

Trong **Ánh sáng → Mặt trời và bầu trời**, chọn **Hạ ánh nền chạng vạng**. Ở Forest, đứng trên lối mòn lúc 19:30, nhìn từ cỏ dưới chân ra các bụi cây trong bóng râm. Khi tăng từ 0% lên 100%, nền xa sẫm hơn và vẫn giữ sắc tím chiều. Đèn hông giữ nguyên công suất. Thanh này điều chỉnh cả mức giảm năng lượng trời có sẵn của Forest lẫn màu ánh nền. Để so riêng thay đổi màu, đặt `twilight_ambient_transmission` về `Vector3.ONE` trên bản sao preset.

Trong `BiomeGraphicsProfile`, đặt `twilight_ambient_hours` theo giờ bắt đầu, cực đại và kết thúc trong cùng ngày. Mỗi kênh của `twilight_ambient_transmission` là phần ánh trời còn lại trong RGB tuyến tính ở cực đại, từ 0 đến 1. Forest dùng 18:45, khoảng 19:35 và 20:21 với (0.69, 0.59, 0.72). Map mới có thể dùng các giờ riêng theo lúc đèn bật và trăng lên. Không cần bake. Để nguyên mặc định nếu tán cây đã đủ tối.

Trên map nhập, cấu hình preset trong danh sách biome rồi dùng **Đồ họa bản đồ → Hạ ánh nền chạng vạng**. Thử kéo, hoàn tác, lưu và tải lại. Đổi sang preset không cấu hình để kiểm tra hiệu ứng tắt. So cùng camera trước và sau giờ cực đại khi trời quang và mây 75%, đặc biệt màu tán cây, mặt nhân vật và đường đi. Kiểm tra bằng `res://tests/test_world_map_ambient_tint.gd`.

## Thử nhân vật Overworld trên map nhập

Mở `res://scenes/dev/OverworldSkinReview.tscn` bằng Godot Mobile rồi nhấn F6. Scene kế thừa MeadowBiomeReview, dùng Humid Woodland và bật **Preview Overworld Player**. Mở Cài đặt bản đồ → Đồ họa bản đồ → Skin. Bảy skin Jade, Rex, Jake, Rowan, Finn, Ivy và Reid dùng chung lựa chọn với MD2 và Kai. Dùng T đổi buổi, Shift+T chạy đồng hồ, F6 trong gameplay để đổi mây, F8 đổi biome, B so với vật liệu gốc.

Trên map Litematica khác dùng `world_map.gd`, bật **Preview Overworld Player** trên node gốc trước khi chạy. Tùy chọn này chọn cả bộ điều khiển và bộ xương Overworld trong editor. Map cũ mặc định giữ nhân vật portable. Bản export, chế độ `--gaf-device-review` và `GAF_SHOWCASE_PLAYER=original` vẫn dùng nhân vật portable. Bộ xương cùng các GLB của skin nằm trong thư mục nghiên cứu local. Không đưa các file đó vào Git. Khi thiếu nguồn chính, kiểm tra lại nhân vật đang dùng trước khi so ảnh.

Ở chế độ **Nhẹ** của **Rìa rừng ẩm**, dùng **Ánh hắt từ nền** để kiểm tra độ rõ của mặt và áo dưới mái lúc 19:30 và 22:00. Mức 0% trả về màu cũ. Ở mức 100%, shader bù một phần sắc đỏ và xanh lục bị hụt khi ánh trời thiên xanh lam. Các mặt hướng lên nhận ít hơn mặt đứng và lượng bù giảm theo độ kim loại. Nguồn sáng, bóng, sương và màu nền giữ nguyên. Đây là xấp xỉ theo ánh trời của biome, không lấy mẫu từng ô mặt đất. Cả nhân vật portable và các skin trong editor dùng chung phép tính.

Map mới cần có hai đường cong `actor_ground_light_by_hour`, `player_pool_by_hour` và đặt `essential_actor_return` trong preset biome. Mặc định 0, giá trị đã thử cho Rìa rừng ẩm là 0,4. Dùng preset .tres đã lưu để lưu và tải lại được cả biome lẫn mức chất lượng. Không cần bake. So sánh khi đổi giờ, quay lưng, đi qua cửa và chuyển lên Balanced. Chỉ mức Nhẹ dùng phần bù này. Phần đèn chiếu xuống đất vẫn tắt ở mức Nhẹ.

Để bật ánh đèn hắt lên da và mắt, dùng chất lượng **Full** và preset Humid Woodland hoặc cấu hình tương đương có `actor_ground_light_by_hour`, `player_pool_by_hour`, `actor_player_pool_return` và `survivor_lamp_wrap` lớn hơn 0 ở pha đèn. Bật `cuboid_lantern` để thấy đèn hông. Ánh sáng lấy từ hai điểm phản xạ nền của layout và màu đèn đang chạy. Bản đồ không cần bake mới để dùng phần bù này. Mức 0%, Balanced, Essential và biome Meadow trung tính bỏ phần bù. Lưu preset giữ giá trị thanh kéo, biome và chất lượng. Skin được chọn riêng trong phiên.

Chạy `--rendering-method mobile --script res://tests/test_portable_skin.gd` trong editor với nguồn local để kiểm đổi skin, đèn, điều khiển, lưu, tải, hoàn tác và chuyển biome. Thêm `-- --gaf-device-review` để kiểm đường chạy dành cho bản export trên PC. Kết quả đó chưa đo được chi phí trên điện thoại.

## Ánh đèn hắt lên da và mắt

Trong **Nhân vật → Ánh sáng trên nhân vật**, kéo **Ánh đèn hắt lên da và mắt** từ 0% đến 100% khi đứng trên cỏ lúc 22:00. Thử lại cạnh đá, trong râm, lúc chạy, chạng vạng và giữa trưa. Quan sát mắt dưới mái tóc, sắc da và màu áo. Có thể hoàn tác, lưu và tải lại. Preset trước v284 thiếu mục này giữ mức 0%.

**Survivor Lamp Wrap** (`survivor_lamp_wrap`) trong biome Forest bằng 1. Biome mới mặc định 0. Muốn dùng trên layout khác, chọn biome có giá trị lớn hơn 0 và dùng bộ nhân vật Overworld có ánh hắt từ đèn hông, bản đồ đường và thông tin phản xạ mặt đất. Không cần bake thêm. Khi thiếu ánh hắt, dùng rig tiêu chuẩn của map nhập hoặc tắt đèn, hiệu ứng không cộng sáng.

Jade, Rex, Jake, Rowan, Finn, Ivy và Reid dùng chung shader. Mỗi skin có hệ số riêng trong `world_map_survivor_material.gd`. Phần bù lấy màu đèn, giới hạn theo độ sáng hắt từ nền và tập trung vào vùng da, mắt theo độ cao. Vải, tóc, đồ da và kim loại giữ cách phản xạ riêng. Dùng các bản GLB cục bộ đã kiểm tra trong môi trường phát triển. Giữ `Skin.blend` và tài nguyên nhị phân ngoài Git.

## Sắc trời trong ánh hắt lên Kai

Trong **Nhân vật → Ánh sáng trên nhân vật**, chọn **Sắc trời trong ánh hắt lên Kai**. Lúc 22:00, so 0% và 100% khi đi từ cỏ lên đá. Nhìn màu má và vai áo, rồi nhìn màu nền còn hắt lên giày. Mức 100% dùng tỉ lệ của biome. Mức 0% giữ nguyên màu hắt từ nền. Kéo thanh có thể hoàn tác và lưu vào preset. Bản lưu trước v281 thiếu giá trị này giữ 0%.

**Actor Return Sky Mix** trong preset Forest là 0,33. Biome mới mặc định 0. Hiệu ứng cần vật liệu Kai, ánh hắt nền đèn và trường ánh trời của layout đang chạy. Không cần bake bổ sung. Nếu thiếu dữ liệu hoặc dùng nhân vật chuẩn trên map nhập, hệ thống giữ ánh hắt hiện có. Khi có dữ liệu, hệ thống dùng màu trời ở thân và đầu, giữ độ chói tuyến tính của ánh hắt trước khi nhân màu vật liệu. Mức pha tăng dần theo pha đêm và độ cao trên mặt đất. Thử thêm lúc chạng vạng, gần sáng và giữa trưa khi chỉnh preset.

## Ánh bù cho Kai trong bóng râm

Trong WorldMap, chọn **Kai Survival 3D** rồi vào **Nhân vật → Ánh sáng trên nhân vật → Ánh bù trên Kai lúc chạng vạng**. Ở bãi hoa hoặc mép tán cây, thử 0% và 100% lúc 18:30 và 19:30. Quan sát cả hướng chính diện và nghiêng. Kiểm lại lúc 05:30, 12:00 và 22:00. Bản lưu trước phiên bản 277 thiếu thiết lập này sẽ giữ 0%. Có thể kéo thanh và lưu lại preset.

Với biome có bộ lấy mẫu ánh sáng gián tiếp của nhân vật và vật liệu Kai, gán **Kai View Fill By Hour** cho preset. Trục X là giờ chia 24, trục Y là phần ánh sáng tuyến tính bổ sung tối đa từ 0 đến 0,12. Giữ hai đầu ngày bằng nhau. Forest đạt 0,05 lúc 05:30 và 0,065 lúc 18:30, về 0 từ 10:00 đến 14:30 và từ 21:30 đến 04:00. Hướng bề mặt và màu ánh sáng gián tiếp tại chỗ quyết định phần nhận thực tế. Chỉ áp dụng cho vải và da mờ, không thay đổi vật liệu phát sáng, kim loại hay Valorie.

Để trống đường cong hoặc thiếu dữ liệu ánh sáng phù hợp với bố cục hiện tại thì hiệu ứng tắt. Map Litematica dùng nhân vật thông thường vẫn dùng **Ánh hắt từ nền** của biome. Không cần chép dữ liệu ánh sáng của Forest sang map mới.

## Ánh đèn hắt từ nền lên nhân vật lúc chạng vạng

Trên Forest, chọn 19:30 và mở **Cài đặt → Nhân vật → Ánh sáng trên nhân vật**. Hai thanh **Ánh hắt từ nền lên Valorie lúc lên đèn** và **Ánh hắt từ nền lên Kai lúc lên đèn** cùng dùng đường cong `lantern_ground_return_by_hour` của biome. 100% áp dụng mức của preset. Kéo về 0% để so sánh, ánh đèn chiếu xuống nền vẫn giữ nguyên. Preset đã lưu từ phiên bản 267 trở về trước giữ mức 0% cho Valorie nếu thiếu trường mới. Khi trăng lên đủ sáng, hai skin trở về thiết lập đêm riêng.

Trên map Litematica, chọn chất lượng **Full** và dùng một bản sao của **Rìa rừng ẩm**. Giữ `actor_ground_light_by_hour`, `player_pool_by_hour` và `actor_player_pool_return` dương lúc thử. Đặt `lantern_ground_return_by_hour` nếu muốn tăng riêng ánh hắt lúc trời nhá nhem. Trục X là giờ chia 24, trục Y là phần bù trong khoảng 0–1. Thử Y bằng 0 ở 18:30, 0,75 ở 19:30 và 0 ở 21:30. Đặt hai đầu ngày bằng 0. Mức bù giảm theo ánh trăng của biome. Để trống đường cong sẽ giữ ánh hắt sẵn có của map.

Map nhập lấy mẫu bề mặt có va chạm bên cạnh nhân vật. Forest dùng màu phản xạ và cao độ ô đất của map. Không cần bake thêm. Khi kiểm thử, giữ cùng góc máy tại bãi cỏ và bậc đá, đi từ vùng trống vào bóng cây lúc lên đèn rồi kiểm tra lại trưa và đêm. Tắt đèn để xác nhận phần ánh hắt của đèn cũng biến mất.

### Ánh đèn hông khi đi sát vách

Trên map Litematica dùng **Rìa rừng ẩm**, vào **Đồ họa bản đồ → Dịu ánh đèn sát vách**. So 0% và 100% lúc 22:00 khi đi từ bãi cỏ đến sát tường hoặc cột cao. Kiểm thêm màu mặt nhân vật, vân đá và độ sáng quanh chân. Chế độ **Cân bằng** và **Đầy đủ** dùng cùng thiết lập. Ở **Nhẹ**, đèn di động của biome tắt.

Để dùng trên biome khác có `player_pool_by_hour`, đặt **Player Pool Softness** trong preset từ 0 đến 1. Mặc định của tài nguyên mới là 0, Rìa rừng ẩm dùng 1. Preset lưu trước phiên bản 276 thiếu giá trị này sẽ giữ 0% khi nạp. Kéo thanh lên và lưu lại để chọn cách chiếu mới. Có thể Undo sau khi kéo.

Ở mức tối đa, đèn chiếu từ trên dùng suy giảm theo bán kính với độ sáng hữu hạn ngay sát nguồn. Năng lượng bề mặt được cân theo một khoảng cách cố định cho từng bán kính, tránh thay đổi khi bước qua bậc hoặc dưới mái. Với bán kính 8 m, khoảng cách cân là 3,15 m và phạm vi chiếu trên bề mặt còn 6,8 m. Sương giữ bán kính và năng lượng gốc của biome. Ánh hắt lên người dùng khoảng cách và cường độ thực của đèn đã điều chỉnh. Không cần dữ liệu bake hoặc tọa độ riêng. Forest đã có cách chiếu riêng cho vùng gần và tiếp tục dùng thiết lập đó.

## Đèn môi trường trên map import

Điền **Biome Path Fixture Xz** ở node map bằng tọa độ X/Z trong Godot. Đèn sẽ lấy cao độ từ địa hình ở điểm này. Trong preset, chọn **Path Fixture By Hour** để đặt giờ, **Path Fixture Energy** để chỉnh sáng bề mặt, và **Path Fixture Scatter** để chỉnh ánh sáng trong sương. Preset Rìa rừng ẩm có đèn từ chạng tối đến rạng sáng nếu map đặt tọa độ. Map thử dùng nguồn bếp lửa MD2 đã xác minh, đọc từ MD2 Research trong Godot chạy ở chế độ editor với Mobile. Thiếu nguồn hoặc sai hash thì scene bỏ qua fixture. Tài nguyên riêng không nằm trong bản phân phối.

Trong MeadowBiomeReview, bấm **T** tới 22:00 rồi đi về X = 4,5, Z = −4,5. **Shift+J** chỉ bật/tắt tán xạ của đèn, **J** so hai đường sương; **Shift+F7** thử mức Nhẹ vẫn có đèn bề mặt. Giờ và vị trí đèn tách khỏi thời tiết và mức chất lượng. Khi muốn đèn lên sớm ở chạng vạng, chỉnh **Path Fixture By Hour** của biome. Forest dùng điều khiển riêng trong **Ánh sáng → Đèn và vật phát sáng → Đèn lối rừng lúc chạng vạng** để so với bản tham chiếu cũ.

Để dùng cột đèn ForestA1 trên một map khác, đặt **Biome Path Lamp Xz** và **Biome Path Lamp Yaw Degrees** trên node map. Chân cột cần một mặt bằng ngang. Mesh và collider thân cột hiện cả ban ngày. Biome dùng **Path Fixture By Hour**, **Energy** và **Scatter** để điều khiển phát sáng, đèn điểm và tán xạ. Khi có cả hai vị trí, cột đèn được ưu tiên và bếp lửa là fallback. Trên WorldMap, mục **Cột đèn lối rừng** ở **Ánh sáng → Đèn và vật phát sáng** chuyển giữa hai bố trí. Cột cũng cần các file riêng tư đã xác minh và chạy trong editor Mobile.

### Đèn dưới cầu, mái hoặc sàn nhiều tầng

Đặt tọa độ ở node map sau khi import Litematica, rồi chạy lại scene. Mỗi điểm có độ cao dò riêng trong Inspector. Để mặc định `inf` nếu muốn dùng mặt trên cùng như các map cũ.

| Vật thể | Vị trí ngang | Độ cao dò theo trục Y của Godot |
|---|---|---|
| Cột đèn | Biome Path Lamp Xz | Biome Path Lamp Probe Y |
| Bệ thấp trên map nhập | Biome Path Fixture Xz | Biome Path Fixture Probe Y |

1. Chọn một điểm trống giữa nền và trần. Với nền Y = −4 m và mặt dưới cầu Y = −0,5 m, đặt Probe Y = −3 m. Chân đèn tự bám nền Y = −4 m. Đặt điểm trong khối đặc hoặc dưới mọi mặt nền sẽ bỏ qua vị trí đó.
2. Cột cao 4 m cần đủ chỗ cho cả phần nhô ra khi xoay. Khi chỉ có 3,5 m dưới cầu, cấu hình thêm bệ thấp và đặt Probe Y riêng cho bệ. Game kiểm tra cả thân, nguồn sáng và các cột địa hình lân cận trong hộp bao. Nếu cột không vừa, bệ có thể hoạt động mà không sinh collider của cột. Bộ kiểm tra dùng địa hình khối, không tính các vật trang trí rời.
3. Khi dùng Probe Y hữu hạn với điểm đèn, sương dùng một lưới địa hình tĩnh quanh nguồn sáng, tách khỏi đèn người chơi. Lưới tạo khi có ánh sáng, cập nhật khi đổi vị trí nguồn, không cần bake. Phép dò giới hạn ở 5,4 m đầu từ đèn và chỉ điều chỉnh ánh sáng trong sương.
4. Kiểm tra cả trên và dưới cầu, so riêng phần sương bằng **Shift+J**. Với preset Rìa rừng ẩm, đèn bắt đầu lên sau 19:30 và đạt mức tối đa lúc 21:00. Đổi sang preset không có đường cong đèn để kiểm tra bệ, collider và ánh sáng đều được tắt. Giữ phần chọn tầng ở map, còn giờ bật, cường độ và màu không khí ở biome.

### Bóng đèn cố định trên bề mặt

Đặt **Path Fixture Shadow** trong preset để chọn độ đậm tối đa. Rìa rừng ẩm và Forest dùng 0,94 khi đèn đang sáng có **Probe Y** hữu hạn. Các map giữ `inf` vẫn dùng đèn cũ. Trên map nhập, chọn chất lượng **Đầy đủ** rồi vào **Đồ họa bản đồ → Địa hình chắn đèn cố định**. Trên Forest có cấu hình dò tầng cho cột đèn, mở **Ánh sáng → Đèn và vật phát sáng**. Kéo thanh về 0% để so sánh và 100% để dùng giá trị của biome. Preset lưu trước v275 thiếu khóa này sẽ dùng 0% khi nạp lại.

Đèn hông và tối đa một đèn cố định dùng chung atlas bóng tối đa 1024 px. Chỉ khối địa hình đổ bóng, các bề mặt nhận ánh sáng vẫn gồm cả nhân vật. Nguồn sáng cục bộ khác cần bóng được ưu tiên và cả hai bóng đèn tạm tắt. Mức Cân bằng và Nhẹ trên map nhập bỏ bóng đèn cố định. Tán xạ trong sương độc lập với thanh này. Để kiểm tra, đặt bệ trên cầu, đứng bên dưới rồi so hai đầu thanh ở 22:00. Tạm giảm đèn nhân vật để dễ thấy ánh xuyên sàn.

## Vệt nắng cạnh cột đèn Forest

Bản F5 trên Forward Mobile dùng vị trí mới cho cây vân sam cạnh lối rừng. Đoạn đường tại X = −22,5, Z = 17–20 nhận thêm một vệt nắng lúc sáng và đầu chiều. Hãy bấm **Shift+G** rồi đi về phía cột đèn. Có thể xem dưới ánh chiều bằng nút **Golden**. Ảnh so sánh dùng thêm 09:30 và 14:15 để thấy rõ khe nắng.

WorldMap xác minh hồ sơ bố trí, ánh trời và atlas sương cùng lúc rồi mới dịch cây và collider. Nếu bộ mới thiếu hoặc sai hash, scene dùng bộ bố trí Forest trước đó. Map import dùng preset riêng. Tài nguyên dựng lại nằm trong MD2 Research.

## Bậc thấp cạnh đường rừng

**F5** mở WorldMap với bậc thấp mặc định trong bản chơi thử private dùng Forward Mobile. Bấm **L**, mở **Cài đặt** và dùng **Bậc thấp cạnh đường rừng** để so riêng bậc, vị trí chân cỏ và va chạm. **B** so toàn bộ đồ họa với bản gốc. Nếu nhân vật ở trong phần sẽ xuất hiện, bước ra ngoài mép để bậc được bật lại.

Vị trí, collider, cao độ chân cỏ và mẫu che ánh trời thuộc bản đồ. Node WorldMap gán **Playable Terrace Profile** và SHA-256 của file đặt bậc. Trình nạp kiểm tra hash của cả profile và dữ liệu map, rồi dùng chung mesh package, atlas đã xác minh và shader sương hiện có. Map import dùng preset biome bình thường. Bản dựng phân phối và renderer Compatibility dùng mặt bằng gốc. Muốn đặt bậc ở vị trí mới, dựng và kiểm lại dữ liệu hỗ trợ theo layout mới trước khi gán profile.

Cột đèn cạnh bậc dùng **Biome Path Lamp Xz** tại X = −29,5, Z = 17,5. Bán kính 3,5 m, màu và chu kỳ lên đèn đi theo cấu hình Forest hiện có. Có thể xem vị trí trước bằng cách đặt X = −27,5, Z = 21,5 trong Inspector rồi chạy lại scene. Kiểm tra bốn điểm chân, khoảng cách tới thân cây và tuyến đi bộ trước khi đổi vị trí trên map khác.

WorldMap private Forward Mobile đặt cụm đá ForestA1 ở X = −19, Z = 24. Trong **L → Cài đặt**, **Cụm đá ven đường rừng** so riêng đá, va chạm và những cụm cỏ dưới đá. **B** chuyển toàn bộ đồ họa về bản gốc. Nếu nhân vật đang đứng trong vị trí đặt đá, bật lại sẽ đợi nhân vật bước ra. Shader đá lấy ánh sáng từ cảnh và dùng chung sương terrain. Mesh và atlas được đọc từ MD2 Research theo hash.

Vị trí, hướng và hash của layout nằm ở các thuộc tính **Playable Boulder** trên node WorldMap. Khi dời đá, kiểm tra nền dưới cả footprint, tuyến chạy, cỏ và hướng đáp. Bộ nạp hiện nằm trong adapter Forest private. Các map portable dùng chuẩn Lighting và Fog chung. Bản phân phối và Compatibility bỏ qua cụm đá.

## Bóng tiếp xúc trên bậc đá ngoài mép map

Map có **Exterior Ground Reach** dương có thể dùng **Exterior Tread Contact By Hour** trong biome preset. Trục ngang của curve chạy từ 0 ở 00:00 đến 1 ở 24:00. Giá trị dương giảm ánh trời trên mặt đá thấp sát bậc cao hơn. Engine tạo dữ liệu từ cao độ của sườn đá khi dựng map, nên preset dùng được với cả lưới Forest 1 m và lưới map import 3 m.

WorldMap F5 dùng mức đỉnh 0,42 vào buổi sáng, chiều và tối, với một đoạn bằng 0 từ 11:00 đến 13:00. Map import có thể dùng mức vừa phải tương tự và kiểm lại ở góc rộng lúc 19:30. Preset thiếu curve dùng vật liệu hiện có.

## Chuyển tiếp sương ở sườn xa

Biome có lớp sườn xa dùng **Cliff Air Crest Join By Hour** để giảm phần sương bổ sung sát mép chơi. Giá trị của curve là mức giảm tại mép. Trục giờ chạy từ 0 ở 00:00 đến 1 ở 24:00. **Cliff Air Crest Join Metres** là chiều rộng dải chuyển trên mặt phẳng XZ. Lớp sương chung vẫn áp dụng theo vị trí và độ sâu. Tọa độ mép lấy từ dữ liệu map khi dựng sườn đá.

Forest F5 đặt dải chuyển 23 m, mức 0,72 vào 07:00 và 16:30, mức 0,36 vào 19:30 và 22:00. Curve có một đoạn bằng 0 từ 11:00 tới 13:00. Trong gameplay, slider **Dịu mép địa hình khi zoom xa** chỉnh đồng thời dải chuyển này và độ dịu theo chiều sâu. Preset bỏ trống curve dùng cách tính sương cũ.

## Ánh hắt trên tán lúc chạng vạng

**Twilight Crown Occlusion** đặt mức giảm ánh môi trường trên toàn tán cho đường vật liệu tham chiếu Forest. Forest F5 dùng 0,688 trong khoảng 19:00–21:00 để các lớp lá còn thấy rõ lúc lên đèn. Độ che theo hướng mặt lá dùng riêng thanh **Chiều sâu bóng trên tán**. Trong gameplay, mở **Cài đặt → Địa hình & cây cỏ → Cây và tán rừng → Ánh hắt trên tán lúc chạng vạng** để chỉnh lượng ánh hắt bị giảm. Giá trị 0% bỏ giảm ánh hắt toàn tán.

## Sculk phát sáng ở lối tây

Trong Forest F5, **Cài đặt → Ánh sáng → Đèn và vật phát sáng → Sculk phát sáng** mặc định ở 68%. Quan sát dọc lối tây lúc 22:00. Giá trị 0% ẩn các mảng. **Sculk Surface Strength** đặt mặc định của biome. **Sculk Surface Night Only** dùng đường pha trăng cho Sculk. Preset chưa đặt hai trường giữ mặc định tắt và cho phép xem bằng slider theo đường pha cũ.

Các vị trí **Sculk Surface Sites** thuộc map và cần mặt đất phẳng dưới toàn bộ diện tích đặt. Mesh, mặt nạ và atlas được kiểm hash từ MD2 Research và chỉ nạp trong editor có renderer Mobile. Shader pha riêng giá trị phát sáng giữa hai ô animation. Màu nền, normal, alpha và kích cỡ pixel tiếp tục đọc từ ô nguồn hiện tại.

### Kiểm tra đèn khi đổi map và thu phóng

- Trên Forest, so **Dịu lõi đèn** ở 0% và 100% lúc 22:00. Di chuyển ngang ở kích thước camera 14,5 rồi thu xa đến 28 và 42. So cả hai skin. Theo dõi kính đèn và độ ổn định của các điểm sáng riêng với vùng sáng trên đất.
- Với map nhập dùng Humid Woodland, thử Full ở chỗ trống và dưới mái. Khi có dữ liệu đèn riêng trên máy phát triển, dùng cuboid_lantern để xem đèn gắn trên người. Vẫn kiểm tra nguồn sáng gameplay khi thiếu dữ liệu riêng.
- Để kiểm tra actor_pool_chroma, bật ánh hắt nền và **Ánh đèn hắt lên người**, rồi thay đổi **Màu ánh đèn hắt lên người**. So màu mặt lúc 22:00 và kiểm tra lại trưa. Preset cũ thiếu tham số này giữ mức 0. Đối chiếu thêm 07:00, 16:30 và 19:30 ở trời quang và mây 75%.

### Nhịp sáng của kính đèn hông

Với biome dùng Cuboid Lantern, đặt Lantern Glass Fade Below trong Inspector. Rìa rừng ẩm dùng 0,24. Kính đạt mức phát sáng đầy đủ khi công suất đèn chiếu xuống nền đạt 24% công suất tham chiếu. Giá trị này giữ nguyên cường độ chiếu xuống nền. Cấu hình Cuboid cũ có giá trị 0 vẫn dùng ngưỡng 16%. Forest dùng pha ánh sáng riêng và giữ ngưỡng 10%.

Kiểm tra ở 05:15, 05:30, 05:45 và 18:15, 18:30, 18:45. Đối chiếu 12:00 và 22:00. Thử đổi Full → Balanced → Essential rồi trở lại Full. Khi thiếu cột đèn, thanh Dịu lõi đèn vẫn dùng được nếu có đèn hông khả dụng. Có thể đặt trước mức giảm chói vào ban ngày.

### Bán kính ánh đèn trên mặt đất

Trong Inspector của biome, **Player Pool Range Trim** điều chỉnh phần bán kính bị thu lại khi dùng **Dịu ánh đèn sát vách**. Rìa rừng ẩm dùng 0 để giữ bán kính 8 m và làm mềm mép sáng trên cỏ. Đặt 0,15 để trở lại 6,8 m khi thanh ở 100%. Preset cũ thiếu trường này vẫn dùng 0,15. Mức thu không đẩy bán kính xuống dưới 5,5 m nếu ban đầu lớn hơn mốc đó. Vùng sương giữ bán kính gốc. Không cần bake lại.

Kiểm tra ở 19:30 và 22:00 tại nền trống, dưới mái và cạnh cột. So mặt trên mái và mặt khuất của bậc với vùng sáng trên nền. Đổi về 12:00 và kiểm tra đèn tắt. Cấu hình này dành cho map dùng hệ thống biome nhập, Forest có cách điều chỉnh riêng.

### Cân bằng bloom đêm theo biome

**Night Bloom Balance** trong Inspector dùng X cho cường độ, Y cho độ lan và Z cho độ dốc đầu thanh phản hồi cục bộ. Vector (1, 1, 1) là trung tính. Forest chọn (0,93 / 1,04 / 1,98) khi Giảm chói đèn đêm đạt 100%. Mức áp dụng tăng từ 19:30 đến 21:00 và giảm từ 03:30 đến 04:30. Thanh Bloom theo sáng tối từng vùng vẫn điều chỉnh được suốt khoảng 0–100%.

Map nhập dùng cùng phép cân bằng khi bật Adaptive Bloom ở Full, theo trọng số ánh trăng. Giữ giá trị trung tính trước khi thử. Kiểm tra lại hoa, vùng râm, bệ đá và mặt người ở camera gần lẫn xa. Không cần bake hay thêm lượt vẽ. Để cô lập riêng cân bằng bloom trong Forest, so với vector trung tính trên bản sao preset vì Giảm chói đèn đêm còn điều khiển kính và bệ.

### Chạng vạng khi nhiều mây

Trong Inspector, **Twilight Cloud Release** đặt tỷ lệ rút ngắn đoạn phục hồi sau đỉnh của **Twilight Ambient Hours** khi mây phủ kín. Forest dùng 0,46. Với 75% mây, ánh nền phục hồi xong lúc khoảng 20:03 thay vì 20:21. Trời quang giữ nhịp cũ. Thanh **Hạ ánh nền chạng vạng** vẫn điều chỉnh cường độ. Map nhập cần cấu hình Overcast và khoảng chạng vạng hợp lệ. Mặc định 0 cho các biome khác. Không cần tạo thêm dữ liệu theo map.

Thử ở bãi cỏ, góc khuất và bậc đá từ 19:30 đến 20:21. Kiểm tra độ phủ mây 0%, 75%, 100% rồi chuyển mây khi đang đi.

### Sắc đèn hông trên cỏ

Chọn Humid Woodland hoặc đặt `night_turf_lamp_chroma` từ 1 (trung tính) tới 1.8 trong preset có `player_pool_by_hour`. Dùng chế độ gameplay Mobile với chất lượng Balanced hoặc Full. Thử cùng góc lúc 12:00 và 22:00, kéo **Sắc đèn hông trên cỏ** giữa 0 và 100%, rồi tắt đèn để kiểm tra màu nền. Không cần bake thêm.

Forest điều chỉnh riêng ánh sáng trực tiếp của đèn. Map nhập dùng vật liệu chuẩn v5 nên chỉ điều chỉnh màu cỏ xanh theo vị trí, bán kính và cường độ đèn. Bóng vẫn do renderer xử lý. Ở Full, sắc đèn giảm sau vật cản theo thanh bóng địa hình của đèn. Shader lấy 8 mẫu trên tối đa 5,4 đơn vị từ đèn, dùng lại lưới địa hình của sương. Vật mỏng hoặc nằm xa hơn có thể bị bỏ sót. Balanced, bản đồ thiếu lưới hoặc tắt bóng đèn dùng lại cách tính theo khoảng cách. Kiểm tra sát chân tường và dưới mái khi duyệt map mới.

### Ánh nắng hắt lên nhân vật dưới mái

Trong Humid Woodland ở Full, `actor_sun_return_lift` nâng điểm sáng mô phỏng tối đa 0,48 m khi nhân vật ở trong bóng và nền bên cạnh có nắng. Hai tia kiểm tra vẫn xuất phát từ mặt nền thực. Map mới có thể dùng lại preset này mà không cần bake. Giá trị 0 giữ cách chiếu sát nền. Tác dụng phụ thuộc đường cong `actor_sun_return_by_hour` và thanh ánh nắng hắt. Kiểm tra cùng góc lúc 16:30 ở rìa bóng mái, rồi bước ra ngoài nắng. Mốc trưa, ban đêm và Balanced của preset này không nâng điểm sáng.

### Ánh hắt khi trời nhiều mây

Ở Full, chọn preset Humid Woodland hoặc đặt `actor_cloud_floor_by_hour` trên biome đã có `actor_ground_light_by_hour`. Giá trị đường cong nhân với độ phủ mây là mức tối thiểu trước khi áp dụng thanh ánh hắt nền của nhân vật. Bỏ trống đường cong để tắt. Humid Woodland dùng 0,33 lúc trưa nên ở 75% mây mức tối thiểu là 0,2475. Kiểm tra lúc 12:00 khi tăng mây từ 0 lên 75% rồi về 0. Balanced và Essential giữ cách xử lý cũ. Không cần bake bổ sung.

### Khung đầu khi đổi biome

Với map import dùng sương theo chiều sâu, có thể gán đường cong `mist_startup_clear_retention` trên preset như Humid Woodland. Khi lưới sương chưa sẵn sàng, giá trị 0 dùng mật độ dự phòng của Essential, giá trị 1 giữ mật độ đầy đủ lúc quang. Tác động giảm theo độ che mây. Để trống nếu muốn giữ cách khởi động cũ. Không cần bake thêm. Thử chuyển Meadow → Woodland rồi đổi thời tiết ngay. Sau khung đầu, kiểm tra mật độ theo lựa chọn mới nhất. Hai trường hợp đổi biome và đổi thời tiết có trong `res://tests/validate_biome_render_reuse.gd`.

Trên Mobile với camera trực giao, nền màu đặc và sương bật, khi màu nền đổi đột ngột hệ thống vẽ bù nền ở độ sâu xa nhất trong một khung. Kiểm thử ở mép map khi đổi preset và nhảy giờ. Không cần đặt thêm node trong scene.

### Phản nắng trên kiếm

Trong preset biome, `sabre_sun_spread` đặt mức làm dịu tối đa cho lưỡi Sabre đã xác minh bằng bản đồ vật liệu. Forest dùng 0,18 và Humid Woodland dùng 0,38. Để 0 nếu map mới cần giữ nguyên phản xạ gốc. Không cần bake. Thanh **Dịu phản nắng trên kiếm** điều chỉnh từ 0 đến 100% mức này. Preset lưu trước phiên bản 285 giữ mức 0 khi tải lại.

Thử xoay nhân vật lúc 7 giờ và 15 giờ. Shader tăng độ nhám ở vùng kim loại gần hướng phản chiếu nắng trên camera trực giao. Độ nhám đó cũng ảnh hưởng phản xạ từ các nguồn sáng khác trên cùng điểm ảnh. Giữa trưa và ban đêm giữ nguyên. Kiểm tra Undo, đổi biome và lưu tải bằng `res://tests/test_portable_skin.gd`.

### Ánh trời trên tóc, da và mắt khi ngược nắng

Map nhập có rig Overworld dùng `survivor_sky_wrap` của biome. Humid Woodland dùng 0,72. Meadow mặc định 0. Trong chế độ Đầy đủ, ánh bù dùng thanh **Nắng hắt vào vùng râm**. Có thể đặt `survivor_sky_by_hour` để giữ ánh trời trên mặt và tóc khi không có đèn hắt từ nền. Trục X là giờ chia 24. Cộng hệ số này với mức nắng hắt hiện có, giới hạn tổng ở 1,5 rồi áp dụng độ sáng và độ che trời. Trên biome mới, cho đường cong này tăng dần khi `actor_sun_return_by_hour` giảm dần và ngược lại. Kiểm tra cả đoạn giao để tránh hụt sáng hoặc quá sáng. Để trống để giữ cách cũ. Tắt **Ánh hắt từ nền** cũng tắt phần bù này. Hướng nắng và độ sáng môi trường được lấy sau khi áp dụng giờ và thời tiết. Không cần thêm dữ liệu bake.

Thử Jade đến Reid lúc 7 giờ, xoay từ ngược nắng sang thuận nắng. So ở 16 giờ 30 rồi nhảy sang giữa trưa và ban đêm. Chỉ mặt da và mắt nghiêng khỏi nắng được bù theo độ sáng của trời. Tóc nhận thêm phản sáng mềm theo góc nhìn, màu ánh trời và độ phản xạ riêng của từng bộ. Phần này dùng cùng mức che trời và thanh **Nắng hắt vào vùng râm** với da. Giữ nguyên khung giờ đã chọn trong biome. Với Humid Woodland, thử Rex ở cửa vào lúc 7 giờ, kiểm tra phản sáng giảm khi bước sâu vào nhà dù đã ẩn vỏ nhà. Lúc 12 giờ trời quang, Humid Woodland dùng hệ số 0,42 trước khi nhân độ sáng trời, không bật đèn nền. Hệ số này giữ từ 09:45 đến 14:15, chuyển mềm về 0 lúc 08:15 và 16:30. Kiểm tra ở 22 giờ khi phản sáng trời bổ sung bằng 0. Forest tiếp tục dùng trường ánh sáng theo vị trí của Forest.

Trên map nhập, `survivor_sky_cover` giới hạn mức giảm của riêng ánh bù này dưới mái. Humid Woodland giảm tối đa 80%, Meadow để 0. Năm tia từ độ cao 1,65 m ước lượng phần trời bị địa hình đặc che trên lưới nửa khối. Tán lá và vật thể ngoài lưới chưa được xét. Game lấy mẫu lại sau mỗi 0,2 m và nội suy khi chạy qua mép mái. Dịch chuyển xa lấy mẫu lại ngay. Không cần bake riêng.

### Giữ nhân vật dễ nhìn khi đi dưới mái

Camera trực giao kiểm tra cả vai và tầm mắt. Khi di chuyển, game kiểm tra thêm điểm mà mắt sắp đến trong thời gian làm mờ vật cản, tối đa một mét. Chỉ vùng hiển thị trước nhân vật mờ đi. Mái vẫn chắn ánh trời và đổ bóng. Mỗi lần dựng map, hệ thống xác định độ cao lớn nhất của địa hình đặc để kết thúc sớm các tia đi lên.

Chạy `res://tests/validate_world_map_terrain_reveal.gd` rồi kiểm tra trên map có cầu. Chạy tới mép cầu, quay lại và dừng sát mép. Mái cần mờ trước khi che mắt, hiện lại sau khi đầu đã ra ngoài và không làm sáng mặt đột ngột. Thử góc gần và góc gameplay lúc 07:00, 12:00, 16:30, 19:30 và 22:00.

Khi đứng sát vách, shader trực giao đo khoảng cách từ điểm tương ứng trên thân người đến vật cản dọc theo tia nhìn. Khoảng cách tính bằng mét giúp mặt và vai vẫn rõ khi đổi zoom. Vùng mờ thu dần về mép, giữ mặt đất bên dưới. Camera phối cảnh tiếp tục dùng cách tính cũ.

Map Litematica dùng chung cơ chế này cho các khối thuộc nhóm `terrain`, gồm cả sàn lửng và mái dựng từ block. Khi dựng từng cụm, hệ thống lưu độ cao lớn nhất của các khối đóng góp vào mỗi bề mặt theo đơn vị nửa block. Bề mặt nằm hoàn toàn dưới chân giữ vật liệu đục để vách mờ phía trước có nền thật. Khi sàn và vách cùng một bề mặt, vách mờ có thể ghi chiều sâu trước sàn và để lộ nền trời. Với shader v5, các bề mặt mờ có hộp giới hạn giao tia nhìn kéo dài ra sau người được vẽ thêm một lượt trong vùng mở. Lượt này dùng cùng ánh sáng và thời tiết, bỏ qua phần vách đang mờ và ưu tiên vẽ phần đặc phía sau trước. Không cần bake thêm dữ liệu hoặc đặt tọa độ theo map. Phép kiểm này không bao gồm cây hoặc mái dựng bằng mesh rời.

Với cây bám vách, đăng ký vật liệu riêng của map bằng `geometry.register_cliff_foliage(material)` khi tạo cảnh. Shader dùng `GAF_CLIFF_FOLIAGE` trong `world_map_player_opening.gdshaderinc`. Chỉ loại điểm ảnh ở phía trước nhân vật trong lượt vẽ màu trực giao. Giữ bóng, sàn và lá phía sau. Dây leo, rêu mép vách và nhóm thực vật thấp trong Forest đã dùng cơ chế này. Cỏ phủ toàn map và tán cây cao có cơ chế riêng. Không dùng chung một ShaderMaterial giữa hai camera có tâm vùng mở khác nhau.

Chạy `res://tests/validate_world_map_cutaway_gpu.gd` bằng Mobile có GPU để kiểm tra độ rõ ở mặt, mép, nền, phía sau người và lúc chuyển tiếp. Thử thêm mặt sàn thấp bên cạnh tường cao cùng cụm, vừa đi vừa zoom rồi quay lại. Theo dõi vệt màu nền lọt qua cạnh vai và cỏ hoặc dây leo còn che đầu.

### Mái che theo tầng

Trên scene nhập từ Litematica, chọn node bản đồ dùng `world_map.gd`. Trong Inspector thêm một Resource dùng `scripts/roof_reveal_region.gd` vào **Roof Reveal Regions** cho từng tầng. Lưu cấu hình ở scene bản đồ, giữ nguyên preset biome. Tọa độ là mét trong thế giới Godot sau khi dịch layout. Kiểm tra cả hai hộp trong scene mới nếu đổi offset.

- Đặt **Interior** từ cao độ mặt sàn đến dưới sàn kế tiếp. Theo phương ngang, lấy phần nhân vật có thể bước vào, kể cả hiên nếu muốn mở sớm. Vị trí kiểm tra là chân nhân vật. Tránh chồng vùng. Khi hai vùng cùng khớp, vùng đầu danh sách được chọn.
- Đặt **Cover** bao mái cần mở và các tầng bên trên. Cạnh đáy đặt tại đường tiếp giáp cột và trần, đúng lưới nửa block. Có thể nới xuống tối đa 0,1 m để tránh sai số. Đặt các biên khác xa phần nhà bên cạnh. Cho tầng trên, nâng đáy hộp lên dưới mái tiếp theo.
- Với hai phòng nối nhau cùng cao độ, để hai vùng **Interior** gặp nhau tại cửa. Hai hộp **Cover** có thể chồng ở phần trần chung. Nhìn theo hướng từ nhân vật về camera, kiểm tra cả lớp mái cao nhất khi đi qua cửa từ hai phía. Nếu vẫn thấy một dải mái chắn lối đi, nới phần trần chung theo hướng đó trong phạm vi công trình. Mỗi sàn xác định độ mở theo cao độ riêng. Phần mái chung nhận tổng độ mở của các vùng cùng phủ lên nó.
- Ở ngã ba hoặc ngã tư, chia **Interior** theo vị trí chân và đặt **Cover** của các phòng sao cho cả phần trần trên lối rẽ được phủ chung. Trong khoảng chuyển 0,2 giây, hệ thống giữ tối đa bốn nhóm mái, gồm phòng hiện tại và tối đa ba phòng vừa rời. Đổi hướng sẽ tiếp tục từ độ mở hiện có. Nếu đi qua nhóm thứ năm trước khi nhóm đầu khép hết, phần chuyển còn lại của nhóm yếu nhất được chuyển sang nhóm mới. Với bố cục quá dày, nên gộp các vùng chung trần ở chỗ rẽ. Kiểm tra bằng cách chạy vòng nhỏ quanh giao điểm, dừng sát rìa, quay lại rồi lên mái. Mái chung phải mở liên tục ở cả chế độ Nhẹ và Full. Các tán đã đánh dấu riêng vẫn giữ cách hiển thị của biome. Không cần bake lại map cũ để nhận thay đổi này.
- Với cầu thang, cho hai **Interior** cùng bao phần thang trên mặt bằng. Khoảng cách từ đỉnh vùng dưới tới đáy vùng trên có thể từ 0 đến 1 block (dung sai 0,05 m). Cho hai **Cover** giao nhau ở mái chung. Bậc nằm trong khoảng trống sẽ dùng nhóm trên và giữ mái chung mở khi quay đầu. Nửa bậc ngay dưới chân được bảo vệ trong lúc chuyển. Đây là quy ước hình học, không phát hiện mesh cầu thang. Nếu hai khu vực độc lập, tách vùng mái hoặc mặt bằng để tránh nối nhầm. Khi dịch chuyển quá 1 m trong một lần cập nhật sang tầng khác hoặc bật toàn cảnh, nhóm cũ được gỡ ngay.
- **Sát ngưỡng cửa**. Sau khi vào phòng, **Exit Margin** cho phép bước lệch ra ngoài tối đa 8 cm theo phương ngang để tránh chớp mái khi đổi hướng. Đặt 0 để bám đúng biên. Khi bước vào phòng khác, phòng mới được ưu tiên ngay.
- **Mái hiên bằng lá**. Đặt tâm các block mái trong **Cover**, tránh gom cả bụi cây bên cạnh. Lúc dựng map, những block này được đánh dấu riêng để giữ một vùng nhìn mềm quanh nhân vật khi vừa ra cửa, kể cả ở biome không làm mờ bụi thấp. Các block thuộc nhóm tán cây vẫn dùng hiệu ứng của cây. Nạp lại map sau khi sửa vùng mái.
- **Cửa giữa hai phòng lệch sàn**. Với bậc nửa block hoặc một block, đặt đáy từng **Interior** trên sàn riêng. Cho hai hộp gặp nhau dọc một cạnh cửa, có khoảng cao giao nhau. Hai **Cover** cần giao nhau tại phần mái chung. Khi người chơi bước xuống hoặc nhảy lên qua cửa, phần mái chung giữ độ mở trong khi phần riêng từng phòng chuyển dần. Hai vùng chỉ chạm góc, có khe hở ngang hoặc có mái tách biệt sẽ không nối theo quy tắc này. Các vùng xếp chồng theo tầng vẫn dùng quy tắc cầu thang.
- Khi dựng map, hệ thống gom riêng các mặt đỉnh cột ở đáy Cover đã bị tối ưu khỏi mesh. Chúng chỉ phục vụ hiển thị và không có dữ liệu chiếu sáng bake riêng. Sau khi đổi hộp, nạp lại scene để tạo các mặt này. Không cần bake lại hình học va chạm.
- Thử từ sân đi sâu vào nhà, dừng ở rìa, quay lại, đổi zoom, lên tầng kế tiếp và chuyển sang toàn cảnh. Mỗi lần vào hoặc ra hết vùng cần khoảng 0,2 giây ở tốc độ thường. Shader chỉ mở phần mái trước camera trong bán kính chiếu 3,3 m quanh người, giữ lại sàn và phần mái còn lại. Bóng vẫn dùng mesh gốc.
- **Mái lá trên map nhập** dùng chung hộp Cover với mái đá. Chọn Godot Mobile, camera gameplay trực giao và chế độ kết hợp. Với preset Rìa rừng ẩm, để thanh **Mở tán lá trước nhân vật** lớn hơn 0. Thanh này chỉnh bán kính quanh người và tắt cả phần mở lá trên mái khi về 0. Chiều rộng vùng mở mái đi theo nhóm mái. Khi preset đặt **leaf_opening_radius** bằng 0 (ví dụ Đồng cỏ), bụi cây giữ nguyên và chỉ phần mái lá được đánh dấu mới mở. Thuộc tính này khác với việc chủ động kéo thanh vén lá của Rìa rừng ẩm về 0%. Sang chế độ toàn cảnh sẽ đóng cả hai.
- Viền mái lá mở dần từ tâm theo tiến độ của phòng. Biên ngoài nằm trong 3,3 m chiếu lên mặt phẳng camera. Tại mép, shader trộn màu liên tục với sàn phía sau. Vân lá vẫn có lỗ và bóng đổ được giữ lại. Khi dựng cảnh, chỉ các cụm lá có hộp bao chạm **Cover** và không mang nhãn tán cây mới dùng vật liệu này. Với nhiều mái sát nhau, giới hạn **Cover** đúng công trình để giảm lượng lá cần trộn. Đổi hộp trong Inspector xong, nạp lại map để cập nhật phân nhóm. Không cần bake lại vì thay đổi mép mở.
- Bao đủ các lớp lá thuộc mái kể cả ở góc nhìn chéo. Nếu cành cây bên cạnh lọt vào Cover, đánh dấu riêng phần tán theo hướng dẫn bên dưới. Hệ thống xét tọa độ trước gió để xác định lá thuộc hộp, rồi chiếu theo vị trí sau gió. Lá dưới mái và lá ngoài hộp dùng cách vén lá thông thường. Kiểm phần dưới chân trong phòng, lối đi, đổi zoom và trở về toàn cảnh khi gốc tọa độ nằm dưới mái.
- Mặc định danh sách rỗng dùng cơ chế che khuất thông thường. Mesh tòa nhà rời, cửa động và cây của hệ Forest riêng chưa tham gia nhóm mái.

### Khi cành cây phủ lên mái

1. Trên node bản đồ, thêm các hộp **Tree Canopy Regions** trong Inspector. Dùng tọa độ thế giới tính bằng mét. Chỉ bao phần lá thực sự thuộc cây. Hệ thống xét tâm từng khối lá hoặc nửa khối trước khi gió làm lá lay động, lúc dựng map. Chạy lại scene sau khi chỉnh hộp.
2. Mái vẫn dùng **Roof Reveal Regions**. Khối lá được đánh dấu là tán sẽ đứng ngoài nhóm mái ngay cả khi hai hộp chồng nhau. Tường, sàn, thân cây, bụi thấp ngoài hộp và va chạm giữ nguyên cách xử lý cũ. Để danh sách tán rỗng nếu chỉ cần vén lá hoặc mở mái.
3. Chọn **Rìa rừng ẩm** hoặc **Đồng cỏ ven rừng**, chế độ gameplay và chất lượng Balanced hoặc Full. Ở mục đồ họa bản đồ, so **Dáng nhân vật sau tán** tại 0% và 100%. Mức 0% dùng bán kính vén lá của biome, vẫn giữ việc tách cành khỏi mái. Mức 100% giữ tán và hiện dáng xanh bạc ở phần bị lá che. Lưu và tải lại như các thanh chỉnh ánh sáng khác.
4. Với biome khác, đặt `tree_silhouette_strength` từ 0 đến 1 và chỉnh `tree_silhouette_gain` theo độ phơi sáng. Preset không khai báo dùng 0 cho cường độ. Hiệu ứng chỉ bật trên Godot Mobile với Vulkan hoặc D3D12. Ở Essential và các trình điều khiển khác, dùng cách vén lá của preset. Forest giữ đường chuyển buổi trưa riêng.
5. Thử sát mép mái, qua hai phòng, trên mái và ngoài sân. Xoay camera để lá lần lượt ở trước và sau người. Đối chiếu các giờ, cả trời quang và nhiều mây. Tránh dùng một hộp trùm cả map vì hộp càng rộng càng dễ phải vẽ thêm dáng người ở nơi trống.

Khi vén tán cây trên map nhập, phần mở rộng nhất ngang vai, thu lại ở đầu và chân. Dải chuyển tiếp theo góc nhìn gameplay giới hạn trong khoảng 4 pixel của ảnh render để tránh lộ hạt khi zoom gần. Các lớp lá trước nhân vật dùng chung mẫu trên màn hình. Để kiểm tra, chọn chất lượng Nhẹ, chạy dưới hai tầng lá rồi nhảy, đảo hướng và zoom. Kiểm tra riêng đỉnh đầu và gót chân ở đỉnh cú nhảy. Đoạn trục dùng để mở tán chạy từ 0,24 đến 1,82 m tính từ chân, sau đó bo tròn hai đầu theo bán kính của preset. Bụi thấp và mái dùng giới hạn riêng. Đối chiếu với chất lượng Đầy đủ khi bật **Dáng nhân vật sau tán**. Kiểm cả mái và bụi bên cạnh. Không cần bake thêm.

Với map nhập đã đánh dấu tán, bạn có thể đổi biome mà không cần dựng lại map. Khi preset có `leaf_opening_radius = 0` như Đồng cỏ ven rừng, `tree_opening_radius` (mặc định 0.64) chỉ vén tán đã đánh dấu khi tắt dáng người, ở chế độ Nhẹ hoặc khi driver thiếu hỗ trợ. Bụi cây thấp vẫn nguyên vẹn và mái lá dùng vùng mở riêng. Đặt bán kính riêng về 0 để tắt cách vén tán dự phòng. Nếu preset có thanh vén lá như Rìa rừng ẩm, tán dùng giá trị trên thanh đó, kể cả khi người chơi kéo về 0.

Khi tán nằm giữa nhân vật và mái, phần mái chưa mở vẫn phải che dáng nhân vật. Trên map nhập, cặp lượt vẽ đánh dấu và tô dáng đứng trước lớp lót và mặt trước của mái đá. Vẽ phần lá của mái sau mặt đá để sàn sau lá còn hiện ở mép mờ. Khi thử, nhìn kỹ ở phía có vách hoặc bậc đá nằm sau lớp lá. Với cây Forest, giữ cặp lượt vẽ sau lớp tán. Khi tạo mái từ khối kín, kiểm tra ở mức mở 25%, 50% và 75% để phát hiện trường hợp cả mặt trên và mặt dưới cùng làm tối vùng nhìn. Thử lại khi đóng mái và khi đổi hướng giữa chừng.

Chạy `res://tests/validate_world_map_terrain_reveal.gd` để kiểm sàn, mặt đỉnh cột, chuyển tầng, va chạm và phục hồi. Chạy `res://tests/validate_world_map_cutaway_gpu.gd` bằng Godot Mobile có GPU để kiểm riêng chiều sâu và mép vùng che.

Ở từng **Roof Reveal Region**, chỉnh **Exterior Fade Seconds** để chọn thời gian mở hoặc khép hết mái khi qua cửa ngoài. Mặc định 0,35 giây, điều chỉnh từ 0,20 đến 0,40 giây. Bước giữa phòng hoặc giữa hai tầng vẫn dùng 0,20 giây để không che cầu thang. Lúc lùi lại giữa chừng, mái đổi hướng từ mức đang thấy. Chạy ra khỏi cửa ít nhất ba mét, dừng, quay lại và đổi zoom. Kiểm riêng khi đứng ở rìa, đi qua phòng kế bên và nhảy lên tầng. Giữ bóng dưới mái và kiểm tra lối đi sau lưng nhân vật. Thời gian này không áp dụng cho cây, vách tự nhiên hoặc map chưa khai báo vùng mái. Không cần bake lại.

### Mở theo từng nhịp vòm

Với vòm đá hoặc mái hiên tách rời, tạo một **Roof Reveal Region** cho từng nhịp. Đặt **Interior** trên đoạn đường người chơi đi qua. Chỉnh **Cover** ôm sát phần dầm trên cao và các khối lá gắn trên đó rồi bật **Reveal Whole Section**. Mép dưới Cover trùng cao độ mặt trên của trụ. Chừa trụ, sàn, tán độc lập và nhà bên cạnh ngoài hộp. Dùng **Exterior Fade Seconds** để chỉnh thời gian. Đổi góc và chạy qua lại để kiểm mặt cắt, bóng dưới chân và hai đầu vòm, kể cả khi một đầu nằm ở chunk khác.

Chế độ này ẩn toàn phần đã đánh dấu kể cả khi một đầu nằm xa tâm nhìn. Với trần liền giữa nhiều phòng hoặc chưa xác định được ranh giới, giữ tùy chọn tắt để chỉ mở gần người. Không dùng một hộp trùm cả khu nhà. Chi phí phụ thuộc số chunk giao với hộp. Vùng mái lớn cần đo lại trên máy đích. Khi sửa Cover, nạp lại map để tính lại mặt trên của trụ và cờ lá. Không cần bake ánh sáng mới khi chỉ bật tùy chọn. Kiểm riêng các mesh tùy biến nếu UV mặt bên khác quy ước V tăng từ đỉnh xuống chân hoặc gốc lá lệch tâm đáy.


### Ẩn vỏ nhà theo từng tầng

Với một căn nhà hình chữ nhật đứng riêng, ưu tiên mở cả nhà khi nhân vật bước vào. Đặt **Interior** vừa tới ngưỡng cửa. Đặt **Cover** theo đúng chu vi ngoài của mái, từ đáy trần của tầng đang xét tới trên đỉnh mái, bao gồm cả tầng phía trên. Bật **Reveal Whole Section** và đặt **Exterior Wall Width** bằng chiều dày tường đo từ bốn cạnh vào trong, ví dụ 1 m cho tường dày một block. Phần viền từ mặt sàn tới trần sẽ ẩn cùng mái. Giá trị 0 giữ nguyên trụ và tường. Bề rộng chiếm hết lòng nhà sẽ bị bỏ qua.

Nếu mái đua ra hiên, đặt **Exterior Wall XZ** theo mép ngoài của tường thật. Nhập X, Z của góc nhỏ nhất rồi chiều dài theo X và Z, tính theo mét trong thế giới Godot. Chẳng hạn mái trải từ (−11, −6) tới (10, 7), tường trải từ (−9, −5) tới (9, 5), dùng **Exterior Wall XZ** bằng `Rect2(-9, -5, 18, 10)`. Với tường dày một mét, bàn ghế và bụi cây dưới mái nằm ngoài dải tường vẫn hiện. **Interior** tiếp tục xác định lúc qua cửa. Hình chữ nhật tường phải nằm trọn trong **Cover**. Để trống nếu tường sát mép mái. Nếu khai báo hình sai hoặc vượt mép mái, chỉ phần mái được mở.

Khi mái chạm một nhà khác, dừng **Cover** ở ranh giới giữa hai nhà. Chạy lại cảnh sau khi sửa để dựng các mặt từng bị che ở phần tiếp giáp. Kiểm tra từ bên hông, cả lúc chuyển tầng và quay đầu giữa chừng. Một khối dùng chung làm tường cho cả hai nhà vẫn cần được người dựng map xác định thuộc bên nào.

**Cột hiên và đèn rời.** Trong mỗi vùng có dải tường, thêm tối đa bốn hình chữ nhật vào **Exterior Pieces XZ**. Mỗi ô dùng tọa độ X, Z và kích thước X, Z trên lưới block, chẳng hạn `Rect2(-8, 6, 1, 1)` cho một cột. Chỉ bốn mục đầu được đọc. Ô vượt mép mái hoặc lấn vào lòng nhà bị bỏ qua. Chừa khoảng trống giữa các cột để giữ ghế, cây và lối đi. Đặt chân cột đèn hoặc tâm nguồn sáng của đèn thấp trong ô. Phần nhìn thấy của đèn sẽ ẩn theo cột, nguồn sáng và va chạm vẫn hoạt động. Một ô cũng ẩn các block trong cột đó nên tránh khoanh cả hiên.

Nếu một cột chạy qua nhiều tầng, dùng lại cùng ô ở từng tầng. Đặt **Exterior Piece Drop** bằng khoảng cách từ sàn tầng đó xuống chân cột. Với chân cột ở Y = 0 và sàn trên ở Y = 4, nhập 0 ở tầng trệt và 4 ở tầng trên. Chỉ các ô đã đánh dấu được kéo xuống. Để danh sách trống trên bản đồ không dùng cột rời. Nạp lại cảnh sau khi sửa, đi lên rồi quay lại giữa cầu thang và kiểm tra mặt đất dưới chân cột ở cả hai tầng.

Ví dụ với sàn ở Y = 0 và Y = 4, trần ở Y = 3 và Y = 7, đỉnh mái ở Y = 10, tạo hai vùng dùng cùng chu vi. Tầng dưới dùng Interior từ 0 tới 3 và Cover từ 3 tới 10. Tầng trên dùng Interior từ 4 tới 7 và Cover từ 7 tới 10. Nếu bậc cuối xuyên sàn, trên vùng dưới đặt **Stair Opening XZ** theo hình chữ nhật của thang, bằng tọa độ X, Z và kích thước X, Z sau khi import. Tính cả bậc cuối, chừa phần sàn bên cạnh ngoài ô này. Thang được giữ trong mét đầu tiên của Cover và mái cao hơn vẫn ẩn. Mỗi lần đổi hình hộp, độ dày hay ô thang, nạp lại bản đồ để dựng mặt sàn và hông bậc bị khuất. Không cần bake lại ánh sáng khi chỉ đổi cấu hình mở nhà.

Kiểm lúc đi vào, quay đầu ở cửa, nhảy trên bậc, đổi tầng, zoom và thoát ra. Theo dõi chân, cạnh bậc cuối, bóng đổ và các công trình bên cạnh. Dùng góc rộng để kiểm tra cả tường khuất sau nhân vật. Nếu nhà có mái đua lớn, tường không đều, đồ đạc lấn vào vành ngoài hoặc chung vách, kiểm tra phạm vi từng vùng trước khi bật. Tránh mở rộng hộp sang nhà bên cạnh.

### Nhà chữ L có hai cánh

Chia mặt bằng thành hai hình chữ nhật theo mép block. Dùng hai **Roof Reveal Regions** riêng cho mỗi tầng. Trên từng vùng, đặt **Interior**, **Cover**, bật **Reveal Whole Section**, đặt **Exterior Wall Width** và nhập cùng tên **Wing Pair** cho hai cánh, ví dụ `east_house`. Chọn tên khác cho nhà bên cạnh. Hệ thống ghép theo tên và cao độ đáy Interior nên có thể dùng lại tên đó ở tầng trên.

- Nhìn từ trên xuống, hai hình **Cover** phải chạm dọc một đoạn cạnh và không chồng diện tích. Đặt hai vùng **Interior** giáp nhau ở lối thông, tránh để khoảng trống khiến nhân vật bị coi là ra ngoài. Không dùng hộp lớn trùm lên sân. Giữ ghế và đồ đạc ở lối thông ngoài dải tường của mỗi cánh.
- Ví dụ tầng trệt gồm cánh chính có **Cover** từ (−9, 3, −5) với kích thước (18, 7, 10) và cánh phụ từ (1, 3, 5) với kích thước (8, 7, 7). Hai cánh gặp nhau ở Z = 5. Đặt đáy **Interior** ở Y = 0 trên cả hai. Ở tầng trên dùng đáy **Interior** tại Y = 4 và **Cover** từ Y = 7 đến 10. Chỉ khai báo **Stair Opening XZ** trên cánh có thang.
- Khi vào từ bất kỳ cánh nào, cả hai mở theo **Exterior Fade Seconds** của vùng đứng trước trong danh sách. Khi đi ngang lối thông, độ mở được giữ liên tục. Khi lên tầng, cả hai phần sàn của tầng đến hiện cùng nhau. Mỗi cánh vẫn nhận diện cửa, cột, đèn và lối ra của riêng nó.
- Chỉ ghép đúng hai vùng mỗi tên trên một cao độ. Nếu thiếu cánh, có hơn hai vùng, hình hộp chồng nhau, chỉ chạm góc hoặc không có dải tường hợp lệ, hai vùng hoạt động riêng và Godot ghi cảnh báo. Mỗi cánh chiếm một trong bốn vùng shader. Khi chuyển qua nhiều công trình rất nhanh, hệ thống ưu tiên tầng vừa vào và giữ đồng bộ cả cặp.
- Nạp lại scene sau khi cấu hình để dựng các mặt tiếp giáp. Không cần bake ánh sáng hoặc thay shader. Thử vào từ hai phía, chạy qua lối thông, quay đầu giữa thang và đứng ngoài sân. Kiểm tra nhà cạnh sân, bóng, đèn và mặt bậc từ cả hai hướng.


### Nhà có sảnh nhô ra hoặc sân lõm

Với một vỏ nhà chung, đặt **Interior** theo phòng chính rồi thêm các phần sàn còn lại vào **Interior Extensions XZ**. Mỗi ô là một `Rect2(x, z, rộng, sâu)` theo mét trong thế giới Godot, dùng chung cao độ và chiều cao với **Interior**. Ví dụ, sảnh rộng 6 m từ X = −0,5 tới 5,5, bắt đầu ở mặt trong cửa Z = 3 và kết thúc tại Z = 9, dùng `Rect2(-0.5, 3, 6, 6)`. Chừa hẳn lối đi ngoài cửa. Ô có kích thước âm, bằng 0, tọa độ không hữu hạn hoặc vượt **Cover** sẽ bị bỏ qua.

Các ô chỉ xác định vị trí kích hoạt, giữ ngưỡng khi bước ra, khoảng cách tiếp cận và chuyển tầng. Chúng dùng cùng một hiệu ứng ẩn hiện, không tốn thêm vùng trên shader. **Cover** vẫn quyết định phần hình học có thể bị ẩn. Nếu một khối nhà bên cạnh nằm trong hộp bao, chia vùng theo từng cánh hoặc gán riêng các mesh. Khi thử, đi qua sân lõm, dừng trước cửa đóng, đi qua cửa, quay đầu và thử ở tầng trên.

Với công trình dùng atlas có màu đỉnh, phân nhóm khi import theo tầng, loại bề mặt và các tầng cần ẩn nhóm đó. Giữ mesh nội thất và va chạm riêng. Đăng ký từng nhóm vỏ nhà vào **Exterior Mesh Paths** của các tầng tương ứng. Tách cửa có bản lề để giữ chuyển động.

- Với nhà có mặt tường lớn, ưu tiên `res://materials/world_map_shell_fade.gdshader` để mái, tường và chi tiết có ngưỡng alpha tan liên tục. Gán `source_atlas`, `roughness`, `cutout` và `glow` theo vật liệu nguồn. Tách kính trong suốt sang `res://materials/world_map_shell_glass.gdshader` và đặt **Render Priority** của kính cao hơn vỏ nhà một đơn vị. Giữ nguyên vật liệu của đồ đạc.
- Giữ **Overlap Relief** ở 0 với tường đơn. Khi nhiều lớp mái chồng nhau khiến nhà vẫn quá đặc lúc mở được một nửa, tăng dần hệ số này trên vật liệu mái. Mốc 0,66 phù hợp với nhà hai tầng đã thử. Tránh áp chung cho mọi map. Hệ số chỉ tác động lúc chuyển tiếp, giữ nguyên hai đầu và bóng đổ. Kiểm tra cạnh cửa kính khi camera nhìn từ cả hai phía và khi quay đầu.
- Nếu quá trình import đã bỏ các mặt sàn bị tường che, dựng lại đúng các mặt thiếu từ dữ liệu block và UV sàn. Dùng `res://materials/world_map_shell_atlas.gdshader` riêng cho mặt bù, bật `interior_cap` và `solid_backing`, tắt đổ bóng trên mesh bù và đăng ký cùng tầng với tường. Khi tường bắt đầu mờ, sàn đặc bên dưới sẽ đỡ toàn bộ vùng vừa lộ. Shader điều khiển độ hiện của mặt bù, tác giả map vẫn phải cung cấp hình học.
- Với nhóm vỏ nhà cần giữ trong lượt vẽ vật thể đặc, có thể tiếp tục dùng `world_map_shell_atlas.gdshader` cho cả tường và sàn bù. Trường hợp này chỉ bật `interior_cap` trên sàn bù, giữ `solid_backing` tắt để từng điểm ảnh trên tường và sàn thay thế nhau. So sánh độ hạt và thứ tự hiển thị ở 0%, 25%, 50%, 75% và 100%. Map đang dùng cách này giữ nguyên thiết lập.

### Loại chấm sáng ở mép mái dùng atlas

Khi bật MSAA, tâm pixel có thể nằm ngoài mặt khối dù một phần pixel vẫn được mặt đó che. Với các ô texture ghép sát nhau, shader có thể lấy màu của ô kế bên. Khi tạo mesh tĩnh từ Litematica, dùng `res://scripts/building_atlas.gd` để giới hạn mẫu theo từng mặt. Dùng được với `world_map_shell_fade`, `world_map_shell_atlas` và `world_map_shell_glass`.

```gdscript
const Atlas = preload("res://scripts/building_atlas.gd")

# Tạo một surface riêng cho mỗi atlas. Dành CUSTOM0 cho giới hạn UV.
var st := SurfaceTool.new()
st.begin(Mesh.PRIMITIVE_TRIANGLES)
var size := atlas_texture.get_size()
var guarded := Atlas.begin_surface(st, size)
material.set_shader_parameter("source_atlas", atlas_texture)
material.set_shader_parameter("guard_atlas", guarded)
st.set_material(material)
for i in range(0, indices.size(), 3):
    if guarded:
        Atlas.set_face(st, uv[indices[i]], uv[indices[i + 1]], uv[indices[i + 2]], size)
    for j in 3:
        var v := indices[i + j]
        st.set_uv(uv[v])
        st.set_normal(normals[v])
        st.set_color(colors[v])
        st.add_vertex(vertices[v])
st.index()
st.commit(output_mesh)
```

Tạo dữ liệu một lần trước khi gộp đỉnh, sau đó dùng chung mesh cho các bản sao. Giữ nguyên màu đỉnh và UV gốc. Chi phí thêm 8 byte mỗi đỉnh với atlas tối đa 2048 × 2048, hoặc 16 byte khi một chiều lớn hơn, chưa tính đỉnh có thể phải tách. Tạo lại nếu đổi kích thước atlas hoặc sửa UV. Dùng riêng vật liệu cho mesh đã chuẩn bị. Để **Guard Atlas** tắt trên mesh cũ hoặc mesh dùng CUSTOM0 cho mục đích khác.

Áp dụng cho từng mặt có UV trong một ô chữ nhật, lấy mẫu nearest. Nếu mipmap đã trộn màu giữa các ô, cần chừa đệm khi tạo atlas. Chạy `res://tests/test_building_atlas.gd` trên Mobile để kiểm MSAA 2× và 4×, lúc nhà đóng, đang tan và đã khuất. Khi review map thật, so sánh cùng camera ở nhiều mức zoom và trượt ngang một đoạn ngắn.

### Ánh hắt lên nhân vật khi vỏ nhà mờ đi

Trong gameplay, preset Meadow dùng `interior_actor_return_by_hour` để làm rõ mặt và thân nhân vật trong nhà ở cả ba mức chất lượng. Hệ số tăng từ 0 lúc 16:30 lên 0,60 lúc 20:00, giữ đến 05:00 rồi giảm về 0 lúc 07:00. Các biome để trống đường cong này giữ cách chiếu sáng cũ.

Preset **Humid Woodland** dùng cùng đường cong với hai khoảng sáng xiên, từ 05:30 đến 09:45 và từ 14:15 đến 18:45. Ánh hắt tăng dần đến hệ số 0,36 vào 07:00 và 16:30. Ngoài hai khoảng này, hệ số bằng 0 để giữ ánh trưa và đèn buổi tối. Cả chín skin nhận ánh hắt theo màu sàn.

Ở mức Full, bảy skin từ Jade đến Reid còn có ánh trời bổ sung trên mặt và tóc khi ngược sáng. Với nhà đặt bằng `building_reveal.gd`, chỉnh **Interior Sky Cover** từng tầng từ 0 (hở trời) đến 1 (mái kín). Đây là ước lượng theo vùng phòng. Giảm giá trị cho giếng trời lớn hoặc tách riêng vùng hở. Mức che đi theo độ mở của vỏ nhà và lấy giá trị lớn hơn giữa phòng và địa hình để tránh tính trùng. Mái kín vẫn chắn phần ánh trời bổ sung kể cả khi **Interior Reflectance** là màu đen hoặc biome không có đường cong ánh hắt trong nhà. Hiên bên ngoài vùng kích hoạt vẫn dùng phép đo địa hình. Không cần thêm collider hay bake cho phần này.

- Trên mỗi **Roof Reveal Region**, bật **Reveal Whole Section** và dùng **Building ID** khác 0 hoặc **Exterior Wall Width** dương. Chọn **Interior Reflectance** theo màu phản xạ của phòng. Dùng màu đen để tắt riêng cho tầng đó.
- Màu hắt lấy từ ánh sáng môi trường sau khi áp dụng thời tiết. Độ mạnh đi theo độ mở của vỏ nhà, kể cả khi quay đầu ở cửa hoặc đổi tầng. Hệ thống dùng lại kênh chiếu sáng nhân vật hiện có, không cần thêm đèn hoặc bake dữ liệu phòng.
- Để so sánh, chỉnh **Ánh hắt từ nền** trong menu rồi hoàn tác hoặc lưu preset. Thanh này cũng điều khiển ánh hắt từ mặt đất nếu biome có bật. Kiểm tra ở cửa, trong nhà và ngoài sân lúc 19:30 và 22:00, đối chiếu lại lúc 12:00. Chạy `res://tests/test_biome_interior.gd` trên renderer Mobile để kiểm chuyển tầng, đổi chế độ xem và mức chất lượng.

### Đèn nhân vật hắt từ sàn của công trình nhập riêng

Ở mức Full của **Rìa rừng ẩm**, ánh đèn hông có thể hắt từ các mặt sàn có va chạm trong một scene nhà. Giữ **Reflect Player Lamp** bật trên node dùng `building_reveal.gd` và đặt **StaticBody3D** của sàn bên dưới node đó, trên lớp va chạm 1. Cần khai báo ít nhất một tầng. Vị trí hắt nằm trong vùng nào thì dùng **Interior Reflectance** của vùng đó, kể cả phần mở rộng ở cửa. Mặt ngoài vùng như sân hoặc hiên dùng **Exterior Lamp Reflectance**. Đặt màu đen để tắt ở từng phần. Tắt **Reflect Player Lamp** nếu nhà chỉ có khối va chạm đại diện.

Hệ thống dùng lại các điểm lấy mẫu nền của nhân vật và kiểm tra vật cản từ đèn tới sàn, rồi từ sàn tới thân người. Giữ collider hoạt động cả khi mái và tường biến mất. Màu là ước lượng theo phòng, chưa lấy từ từng texel. Tùy chọn này không thay đổi loại mặt đất dùng cho gameplay, không tạo thêm đèn và không tự bật đèn ở biome thiếu nguồn sáng. Đèn hông và **Ánh hắt từ nền** vẫn điều khiển được trong menu. Với biome mới, dùng preset có đèn và các đường cong hắt nền như Rìa rừng ẩm. Phần ánh hắt môi trường của Meadow ở trên hoạt động riêng.

Chạy `res://tests/test_building_lamp.gd` để kiểm tầng, xoay nhà, hiên, vách và lúc tắt nguồn. Xem thêm lúc 19:30 và 22:00 khi đi qua cửa. Dùng cùng vị trí lúc 12:00 để kiểm tra ánh nắng.

### Tự mở nhịp cầu và mái phẳng trên bốn trụ

**Auto Reveal Open Spans** bật sẵn trên map nhập chạy bằng Mobile. Khi tải map, game dò lưới va chạm có sẵn trước khi tạo mặt bịt đầu trụ. Không cần bake thêm, sửa shader hay thêm tọa độ vào biome. Tắt thuộc tính ở node map và chạy lại để so sánh với cách mở quanh người. Vùng **Roof Reveal Regions** đã khai báo có ưu tiên nếu trùng không gian.

Dùng cho một nhịp chữ nhật độc lập, mỗi cạnh 3–24 ô, trụ đặc ở bốn góc, mặt phẳng bằng khối đầy hoặc nửa khối phía trên, khoảng trống đều 2,5–8 m và sàn phẳng kín bên dưới. Giữ trục gốc khi import. Với cầu nối sườn núi, lan can, tầng chồng, mái nhiều mảnh hay sàn lệch cao độ, hãy dùng vùng khai báo thủ công. Dựng nhà nhiều tầng theo hướng dẫn phía dưới.

Khi nhân vật vào dưới nhịp hoặc nhịp chắn tầm nhìn, toàn mặt trên mờ trong 0,35 giây. Trụ, bóng và va chạm còn nguyên. Kiểm cả hai đầu cầu, nhìn từ phía sau, quay camera, đổi hướng giữa chừng và đứng trên cầu. Chạy `godot --headless --script res://tests/test_world_map_open_spans.gd` từ `game_mobile_3d` để kiểm điều kiện nhận dạng, đổi vị trí và phục hồi.

### Tạo vùng ẩn nhà ngay khi nhập Litematica

Với nhà block chữ nhật có tường dày một ô, thêm `--house X Y Z WIDTH HEIGHT DEPTH` khi tạo scene mới. Dùng tọa độ **trong schematic trước khi bù offset**. X và Z là góc nhỏ nhất của khung ngoài tính cả mái hiên. Y là cao độ chân khi đứng trên sàn tầng trệt. Kích thước tính bằng số ô. Tính cả đỉnh mái và hàng đá chắn trên sân thượng. Không gộp hai nhà trong một khung.

Ví dụ cho mẫu hai nhà liền kề, chạy từ thư mục gốc của dự án và thay nguồn, đường dẫn đích mới và khung theo map của bạn.

```powershell
python scripts/import_world_map.py "C:/Maps/Eaves.litematic" --border bounds --output game_mobile_3d/assets/maps/two_houses --scene game_mobile_3d/scenes/maps/TwoHouses.tscn --biome humid_woodland --house -11 0 -6 21 10 13 --house 10 0 -4 4 10 8
```

- Mỗi tầng được ghi thành một **Roof Reveal Region** chỉnh được trong Inspector. **Reveal Whole Section** bật sẵn. Kiểm tra **Interior**, **Cover**, **Exterior Wall XZ**, **Exterior Pieces XZ** và **Stair Opening XZ**. Đối chiếu góc nhìn từ sân, trong từng tầng và trong nhà kế bên. Chạy qua cửa theo hai chiều.
- Map có khai báo nhà ưu tiên điểm xuất hiện hợp lệ ở ngoài các khung nhà. Khi không tìm thấy, game dùng điểm gốc. Tắt **Prefer Exterior Spawn** để so sánh. Khâu tính cao độ sương lấy mặt đất dưới nhà, bỏ các khối cao hơn sàn trong từng khung. `--atmosphere-base-y` vẫn có ưu tiên cao hơn.
- Xem **house_warnings** trong JSON của lệnh import. **world_xz** liệt kê các ô mở thấp theo lưới Godot. Cửa cao đúng hai block có thể cản nhân vật. Thử cửa cao ba block nếu phù hợp. Trình nhập không sửa va chạm hoặc tự gắn mesh cửa.
- Chọn khung rộng và sâu 4–128 ô, cao 3–64 ô, các khung không chồng nhau. Dùng sàn và mái phẳng liền khối, tối đa bốn ô trụ rời dưới hiên, một lối thang thẳng mỗi tầng. Bộ dò dựa trên hình học, không kiểm chứng khả năng đi lại. Nếu báo lỗi, kiểm lại tọa độ hoặc bỏ khung đó rồi khai báo thủ công theo hướng dẫn dưới đây. Nhà chữ L, tường hở, thang xoắn, sàn lệch và nhà ghép mesh cần kiểm riêng. Không dùng lại đường dẫn đã chứa map.
- Mái phẳng kín trên cùng có thể dùng block lá nguyên khối hoặc xen lá với block địa hình. Lá nửa khối không lấp được lỗ mái. Quy tắc sàn, tường và thang vẫn giữ nguyên. Khung `--canopy` và `--canopy-file` do bạn đặt thủ công nên cần tránh chồng lên phần mái muốn ẩn cùng nhà.
- Không cần bake mới để ẩn nhà. Vùng đã sinh không tự thay đổi khi sửa layout. Bản import không có `--house` giữ cách chọn điểm xuất hiện và mốc sương cũ.

### Dùng lại một căn nhà trên nhiều map

1. Trong scene của công trình, tạo một Node3D gốc và gắn `res://scripts/building_reveal.gd`. Đặt mesh, cửa và phụ kiện bên dưới node này. Với công trình đã có script riêng, thêm node mới làm cha.
2. Trong **Floors**, tạo một `roof_reveal_region.gd` cho mỗi tầng. Các hộp, hình chữ nhật XZ và đường dẫn mesh ở đây tính từ node gốc của căn nhà. Ví dụ, dùng `Home/Layer3` cho mái thuộc node con Home. Khai báo cửa và vách như ở mục dưới. Mỗi cặp cánh cùng tên được ghép riêng theo nhà và cao độ.
3. Lưu scene rồi đặt các bản sao vào map đã nhập từ Litematica. Dùng tỉ lệ 1 và xoay quanh Y theo bội số 90°. Đặt đúng độ cao của sàn. Nếu dùng với khối terrain, canh biên theo lưới block. Với công trình chỉ gồm các khối trong layout, có thể dùng node này để đặt các hộp mà không cần đường dẫn mesh.
4. Chạy lại map. GameplayMap đổi vùng cục bộ sang tọa độ thế giới trước khi dựng hình học, kể cả phần sàn bù và lá trên mái. Không khai báo lại cùng nhà trong **Roof Reveal Regions** trên map. Danh sách đó vẫn dùng tọa độ thế giới và được xét trước khi có chồng lấn. Không để hộp mái bao sang các block của nhà khác.

Với nhà nhiều tầng, hai tùy chọn trên node gốc giúp giảm số đường dẫn phải nhập. Cả hai mặc định tắt để giữ nguyên các scene đã có.

- Bật **Include Mesh Children** để chọn nút bản lề hoặc cả nhánh thay vì liệt kê từng mesh. Game lấy các `MeshInstance3D` trong nhánh một lần lúc nạp, bỏ đường dẫn trùng và dừng trước công trình con. Chỉ chọn nhánh có cùng vai trò hiển thị và vật liệu tương thích.
- Bật **Hide Upper Storeys** và **Reveal Whole Section** trên các tầng liên quan. Khi vào tầng dưới, game gom cả mesh ngoài và trong của các tầng có đáy **Interior** từ đỉnh **Interior** tầng dưới trở lên. Thứ tự trong **Floors** không quan trọng. Đặt mỗi căn hoặc mỗi cánh cần ẩn độc lập dưới một node gốc riêng.
- Khai báo thang cần giữ ở **Interior Mesh Paths** của tầng dưới. Nếu cũng chỉ định trực tiếp nó trong **Exterior Mesh Paths** của tầng đó thì lệnh ẩn được ưu tiên. Tách mặt sàn bù dùng `interior_cap` thành mesh riêng, khai báo đúng tầng. Game bỏ qua cả mesh có mặt sàn bù khi gom từ tầng trên.

Ví dụ với nhà hai tầng, chỉ cần chọn mái và bản lề cửa gác trên gác. Ở tầng trệt vẫn khai báo tường ngoài, cửa, thang và sàn bù theo bố cục. Các vùng block **Cover**, ô thang và ranh giới trong nhà vẫn cần đặt theo map. Không cần bake lại ánh sáng khi chỉ đổi nhóm mesh.

Chỉ áp dụng cho nhà đặt sẵn lúc nạp cảnh. Nếu góc xoay hoặc tỉ lệ không phù hợp, game cảnh báo và bỏ qua cấu hình ẩn của nhà đó. Thử bằng `res://tests/validate_building_reveal.gd` trên Mobile để kiểm bốn góc, cao độ, sảnh, cột, cầu thang, cửa, vật liệu dùng chung và nhóm ba tầng sau khi đóng gói scene. Bản headless chỉ kiểm phần bố trí, không đo kết quả trên GPU.

### Ẩn cả vỏ nhà và giữ tầm nhìn qua vách bên trong

Khi người chơi qua ngưỡng cửa, cho mái, mái hiên, tường ngoài, phụ kiện và các tầng che phía trên cùng mờ đi. Giữ sàn đang đứng, bậc thang và đồ đạc để người chơi định hướng. Mỗi tầng có một **Roof Reveal Region** riêng, bật **Reveal Whole Section**. Dùng **Interior Extensions XZ** cho sảnh thụt vào. Kiểm tra góc sân nằm ngoài sảnh để tránh mở nhà quá sớm.

Ví dụ với cửa ngăn phòng trên gác, khai báo cùng đường dẫn tương đối đến mesh ở hai vị trí sau.

- Tại tầng trệt, thêm vào **Exterior Mesh Paths** để cửa biến mất cùng tầng trên.
- Tại tầng gác, thêm vào **Interior Mesh Paths** để chỉ phần chắn trước nhân vật mờ đi theo góc camera trực giao. Phần cửa bên cạnh và phía sau còn nguyên. Vách, chậu cây hoặc tủ cao cũng dùng được cách này. Để trống danh sách khi không cần. Tránh chọn cùng mesh ở cả hai danh sách của cùng một tầng vì độ mở toàn phần sẽ lấn át vùng mờ cục bộ.

Để cửa phòng khi đóng vẫn phân biệt được với lối đi trống, dùng vật liệu riêng cho cánh cửa với `world_map_shell_fade.gdshader`. Trong Inspector, đặt **Interior Panel Y** bằng cặp cao độ đáy và đỉnh trong hệ tọa độ của mesh. Cửa cao 2 m có gốc ở chân dùng (0, 2), gốc ở giữa dùng (-1, 1). Khi nhập tự động, lấy hai giá trị từ `mesh.get_aabb().position.y` và `mesh.get_aabb().end.y`. Tách vật liệu nếu hai cánh có gốc khác nhau. Không dùng chiều cao của cả tầng.

**Interior Panel Trace** mặc định 0.52 giúp thấy vân gỗ rõ hơn ở mép trên khi cửa chắn tầm nhìn. Khi mép đi ngang vùng mặt, phần này dịu lại theo vị trí người chơi. Vùng mặt ước lượng cho nhân vật cao khoảng 2 m. Đặt Trace bằng 0 để so sánh, hoặc để **Interior Panel Y** ở (0, 0) cho vách và những vật liệu cũ. Kiểm cửa đóng, đang xoay và mở hẳn từ hai phía. Khi xuống tầng dưới, cả cánh phải ẩn theo vỏ nhà, kể cả mép trên. Cấu hình này không đổi va chạm, bóng đổ hay thời gian mở cửa.

Dùng shader cửa hoặc atlas có sẵn của dự án. Với shader tùy chỉnh, xem `world_map_shell_view.gdshaderinc` và cách gọi `gaf_shell_view` trong `world_map_shell_mesh.gdshader`. Giữ nguyên mặt cắt alpha và bóng. Tách sàn và thảm thành nhóm riêng ngay khi nhập map. Nếu sàn cũng phải mờ khi đứng ở tầng dưới, thử đặt **Render Priority** của sàn là `-2`, vách là `0`, cánh cửa là `1`. Vẽ sàn trước giúp tránh thấy nền bên dưới qua cánh cửa ghi độ sâu. Kiểm cả hai hướng nhìn và các phần kính chồng nhau.

Thử đi vào, quay đầu khi vỏ nhà mới mờ một phần, đứng sau cửa đóng và đi qua cửa mở. Đổi tầng rồi đi ra ngoài. Vỏ nhà phải khôi phục, cửa vẫn chặn đúng lúc đóng và các nhà bên cạnh giữ nguyên. Không cần chỉnh ánh sáng biome hay bake lại để bật tính năng này.

### Tầm nhìn khi rơi qua ô thang

Khai báo hai tầng cùng công trình, hai vùng **Cover** giao nhau và hai vùng **Interior** cùng bao phủ ô thang theo XZ. Khoảng cách từ trần vùng dưới đến đáy vùng trên tối đa 1,05 m. Dùng một node `building_reveal.gd` riêng cho mỗi nhà để tránh ghép tầng của nhà khác. Khi chân đã hạ hơn 0,55 m dưới cả cao độ xuất phát và đáy vùng trên, camera bắt đầu theo người xuống nếu tìm thấy tầng dưới nối liền. Khi nhảy lên hoặc bước xuống nửa khối, vẫn giữ tầng lúc xuất phát đến khi chạm đất.

- Với sàn gác có mặt bù dưới chân tường, dùng `world_map_shell_fade.gdshader` và bật **Interior Cap** cho riêng mặt bù. Đăng ký mặt này vào **Exterior Mesh Paths** của tầng gác, không thêm vào tầng dưới. Đặt cùng **Overlap Relief** và **Render Priority** với sàn gác, tắt bóng của mặt bù. Giữ **Solid Backing** trên vật liệu atlas đục cho sàn trệt không cần mờ.
- Đưa thang cần giữ lại vào **Interior Mesh Paths** tầng dưới để chỉ làm mờ phần chắn người. Nếu thang nằm hoàn toàn dưới sàn gác, có thể đưa thêm vào **Exterior Mesh Paths** tầng trên. Giữ riêng phần trang trí ngoài nhà. Đây là nhóm hiển thị, không thêm cơ chế leo thang.
- Với thang cao mất điểm tựa khi tường tan, dùng một vật liệu riêng `world_map_shell_fade.gdshader` cho thang. Đặt **Interior Trim Y** bằng hai cao độ cục bộ bắt đầu mờ và khuất hẳn. Ví dụ thang cao 6 block có chân ở Y = 2 thì dùng (3.55, 4.65) để giữ khoảng một thân người. Khi nhân bản nhà ở cao độ khác, giữ nguyên cặp này. Tách riêng thang có chân ở độ cao khác hoặc bám ngoài nhà. Để (0, 0) nếu cần thấy đủ chiều cao. Khoảng tăng dần được ưu tiên hơn **Interior Panel Y** trên cùng vật liệu. Khi chuyển tầng, độ mờ phối hợp với nhóm vỏ nhà để tránh chớp ở đầu thang. Bóng và va chạm vẫn theo thang gốc.
- Thử bước vào, ra, đứng sát chân thang và đi qua ô thang từ hai phía. Chạy `res://tests/validate_world_map_cutaway_gpu.gd` trên Mobile có GPU để kiểm chân, đỉnh, vùng chuyển, bóng đổ và lúc đổi tầng.
- Thử đi qua ô mở thật ở mức zoom gần nhất, nhìn từ hai phía. Kiểm độ rõ của nhân vật và mép sàn khi rơi, bóng, đèn và nhà lân cận. Dùng `validate_world_map_terrain_reveal.gd` để kiểm đổi tầng và `validate_world_map_cutaway_gpu.gd` để kiểm mặt bù.

### Cửa chuyển động và phụ kiện rời

Khi nhập map, giữ cánh cửa trong rig có sẵn. Trong **Roof Reveal Regions**, bật **Reveal Whole Section** và thêm đường dẫn tương đối từ node bản đồ đến từng **MeshInstance3D** vào **Exterior Mesh Paths**. Ví dụ với một cửa hai cánh dùng chung khung xương, chọn `Gates/Front/Skeleton3D/Door`. Với hai mesh riêng, thêm cả hai. Khai báo trên mọi tầng mà cửa cần ẩn. Không chọn cả rig, đèn chiếu, collider hay nền nhà. Cửa xoay ra ngoài phạm vi tường vẫn thuộc căn nhà đã chọn.

- Với cửa dùng atlas, tạo ShaderMaterial dùng `res://materials/world_map_shell_mesh.gdshader`. Gán **Source Atlas**, màu, độ nhám, độ kim loại và ngưỡng cắt alpha theo vật liệu. Các cửa có thể dùng chung material trong một map. Nên để material cục bộ theo scene nếu có nhiều map cùng tồn tại và dùng sương khác nhau.
- Shader cửa mặc định làm mờ liên tục khi vỏ nhà ẩn hoặc khi cửa che nhân vật. Lỗ có sẵn trên texture vẫn xuyên sáng. Cánh cửa tiếp tục đổ bóng khi ẩn và chỉ giải phóng hoàn toàn độ sâu tại các điểm đã biến mất. Khi có nhiều lớp cửa, kính hoặc nẹp chồng lên nhau, kiểm tra thứ tự hiển thị từ cả hai phía.
- Với shader riêng, thêm `#include "res://materials/world_map_shell_mesh.gdshaderinc"` ở phạm vi toàn cục. Dùng `render_mode depth_prepass_alpha, depth_draw_always` và tham khảo fragment trong shader cửa. Cắt alpha gốc trước, giữ độ mở bằng 0 trong `IN_SHADOW_PASS`, bỏ điểm ảnh khi `opening >= 0.9999`, rồi gán `ALPHA = 1.0 - opening`. Shader cũ gọi `gaf_hide_exterior` vẫn chuyển theo điểm ảnh cho tới khi thay cách trộn. Mọi bề mặt của cùng mesh phải dùng chung shader và dành cùng vị trí cho tham số instance `building_opening`. Không dùng overlay hoặc next pass trên mesh đó.
- Hệ thống đọc các đường dẫn khi bản đồ dựng xong hình học. Tạo rig trước khi map vào cây scene. Sau khi sửa cấu hình, nạp lại map. Cấu hình sai sẽ có cảnh báo và được bỏ qua. Cơ chế chỉ thay đổi hình ảnh theo từng instance. Hoạt ảnh, logic mở cửa, tương tác và va chạm do scene sở hữu. Không cần sửa preset biome hay bake lại.
- Kiểm tra lúc cửa đang xoay, vừa qua ngưỡng thì quay lại, đứng giữa hai tầng và trở ra ngoài. Kiểm thêm cửa dùng chung vật liệu ở nhà sát bên, bóng của cánh cửa, lỗ trên texture và chuyển preset khi ở trong nhà. Dùng `tests/validate_world_map_cutaway_gpu.gd` trên renderer Mobile để kiểm phép chuyển, bóng và khôi phục khi đặt lại vật liệu.

### Tầm nhìn khi tiến đến cửa

Với nhà đã bật **Reveal Whole Section** và có **Exterior Wall Width** hợp lệ, **Exterior Sightline** mặc định là 1. Khi mái hiên che nhân vật, camera trực giao mở thêm tầm nhìn quanh vai và lối đi. Phạm vi tăng dần từ cách vùng Interior 5 m đến 2,5 m. Vẫn phải qua ngưỡng Interior mới bắt đầu ẩn cả nhà. Khi vỏ nhà đã ẩn, phần mở rộng tự thu lại để giữ bậc thang và nội thất. Đặt 0 để dùng cửa sổ hẹp như trước. Không cần bake lại.

- Trong ngõ hẹp và ở ngã ba, camera mở tầm nhìn cục bộ qua những mặt nhà cùng chắn đường nhìn. Chỉ nhà mà người chơi vượt qua ngưỡng **Interior** mới ẩn cả vỏ. Đặt **Cover** vừa khít mái và tách vùng của nhà bên cạnh. Với nhiều tầng, chỉnh cùng mức trên các tầng có lối vào từ bên ngoài. Đánh dấu cành cây phủ lên mái bằng **Tree Canopy Regions** để giữ tán cây và hiện dáng người ở phần bị lá che.
- Shader địa hình xét tối đa tám vùng đủ điều kiện cùng lúc. Nếu vượt mức này, ưu tiên vùng cắt đoạn thẳng từ ngực nhân vật đến camera rồi tới vùng có độ mở cao hơn. Những vùng còn lại giữ cửa sổ hẹp của địa hình. Cửa rời có tham số riêng, nhận độ mở lớn nhất trong các vùng đã gán cho cửa, kể cả khi vượt giới hạn tám vùng của địa hình. Map đã cấu hình không cần bake lại.
- Cửa đã đăng ký trong **Exterior Mesh Paths** dùng shader `world_map_shell_mesh.gdshader` sẽ mở tầm nhìn theo vị trí hiện tại của cánh cửa, kể cả khi tia nhìn đi qua ô cửa trống giữa các block. Shader tùy chỉnh chỉ khai báo `building_opening` vẫn nhận hiệu ứng ẩn cả nhà. Muốn thêm phần tiếp cận, tham khảo cách dùng `building_sightline` trong shader cửa và giữ nhánh bóng độc lập.
- So sánh mức 0 và 1 khi đứng ngoài hiên, nhìn từ sau nhà và quay về phía cửa. Kiểm lại lúc đứng sát bản lề, lên tầng và đi ra. Giảm mức nếu mái đua che cả đồ trang trí cần giữ rõ. Đi ngang ngõ theo cả hai chiều, đảo hướng khi vừa vào cửa và kiểm tra góc nhìn dọc lẫn ngang ngõ. Ở ngã ba, đi từng bước ngắn qua chỗ đổi thứ tự khoảng cách giữa các cửa. Kiểm tra dáng nhân vật, cánh cửa đang xoay, tán cây và việc khôi phục đủ mặt nhà khi chuyển sang chế độ toàn cảnh.

## The Creek · Thực vật theo ô và sương theo tầm nhìn

Trong `scenes/dev/world/World.tscn`, `creek_meadow.tres` bật `block_planting`, `mixed_understory`, `shrub_block = 0.85` và `blade_match = 0.86`. Map mới dùng bản sao preset riêng. Bộ đọc cây bổ sung chỉ dùng nguồn cục bộ đã xác minh. Thiếu nguồn thì giữ lớp cây dự phòng.

- Mỗi ô 1 m trên địa hình khảo sát có một gốc. Thân cây, gỗ đổ, đá và gốc cây đường phố dành chỗ trước. Hai kiểu bụi và dương xỉ rộng cần 3 × 3 ô bên trong cùng một vùng tải 50 m. Bụi cần nền cỏ cùng cao độ. Tại chỗ hẹp có thể dùng dương xỉ. Tán và ngọn cỏ có thể giao nhau tự nhiên theo gió. Cây gắn với công trình giữ vị trí do công trình quản lý.
- Thanh **Độ thưa của cỏ** thay đổi số khóm hiện. Đỉnh và dấu tiếp xúc dùng cùng ô, cùng mức độ phủ 2 bit và cùng ngưỡng. Không co khóm ở bãi thưa. Sáu dạng cỏ có chiều cao gốc khác nhau, hệ số riêng mỗi khóm nằm trong 0,96–1,04. Họ nền cỏ nằm ở phần nguyên kênh B của dữ liệu instance, phần lẻ dùng chọn hàng atlas. Map mới cần ánh xạ loại đất trước khi chọn cây. Giá trị 0 tắt phối màu theo nền.
- Với cây tự tạo, dùng đầu lá phẳng, bậc màu rõ, thân và phiến cùng trọng số gió tại khớp. Lúa mì và ngô lần lượt có 26 và 38 tam giác khi nhìn gần. Khi sửa mesh, kiểm tra lại thứ tự tam giác của bản nhìn xa. Lá khối của tán tự tạo dùng bước 1/8 m trong hệ tọa độ của cây. Quy tắc này không đổi bước cao độ địa hình.
- **Mist Lift** trên nút TheCreek mặc định 0,46. Đặt về 0 để so với khí quyển cũ. Camera chơi điều chỉnh lớp gần và mật độ theo mẫu giờ. Camera phối cảnh rút ngắn dải sương ở xa. Hai chế độ bản đồ giữ tầm nhìn riêng.
- Kiểm tra bằng Godot Mobile chạy `--script res://scenes/dev/world/check_ground_cover.gd` với bộ cây cục bộ. Sau đó chạy `check_understory.gd -- study imprints oak hills ranges`, `check_blooms.gd -- petal_hours`, `check_cereal.gd`, `check_shore.gd`, `check_meadow_shade.gd` và `check_meadow_zoom.gd`. Đối chiếu màu ở Mercer, bờ suối và sườn rừng lúc 07h, 12h, 16h30, 19h30 và 22h.

### Ánh sáng bụi lá theo block

- Preset The Creek dùng `shrub_wrap = 0.74` để mặt đứng nhận một phần ánh sáng từ trên cao. Ánh sáng vẫn theo độ cao nguồn sáng, bóng che, mây và khoảng cách tới đèn. Chỉ vật liệu mang nhãn `plains_shrub` trong bộ hiển thị thảm cỏ mới nhận biến thể này.
- `shrub_contact = 0.72` đặt bóng mềm dưới cụm lá. Cần `block_planting`, `shrub_block > 0`, hai mẫu bụi có chân hình dấu cộng và chữ L, cùng trang gốc cỏ. Hướng trồng là bội số 90°. Mỗi bụi dành trọn chín ô cùng cao độ trên một trang. Chín mã xanh lá 50–58 đánh dấu các ô đó, kênh đỏ chứa mã trang 1–49 cộng 50 lần mã hình và hướng. Bóng giảm dần ở khoảng cách 34–50 m. Bóng tiếp xúc không thay thế bóng đổ dài khi mặt trời thấp.
- Khi dùng bộ dựng đồng cỏ này cho map mới, chọn hai thông số trên trong preset và sinh lại các trang lúc tải địa hình. Không cần bake thủ công. Đặt cả hai về 0 và mở lại scene để so sánh. Với bụi có mặt chân khác, giữ `shrub_contact = 0` cho đến khi có mẫu chân tương ứng. Kiểm tra `check_understory.gd -- study imprints oak hills ranges` trên renderer Mobile với nguồn cây cục bộ.

### Tán cây tự tạo theo phong cách khối vuông

- Dùng World Map làm mốc cho hình dáng, tỉ lệ với nhân vật, lớp màu và chuyển động. Bật `block_planting` để giữ tán ở lưới 1/8 m trong hệ tọa độ cây khi đứng gió. Bộ dựng xử lý những mặt lá trùng nhau một lần trên mỗi mẫu, trước khi dùng chung hình học cho các cây gần và xa. Cành mang quả và khối lá cần chạm nhau ở cả hai mức chi tiết. Phần quả chỉ xuất hiện ở mức gần.
- `crown_wrap = 0.74` cho mặt bên của khối lá nhận thêm sáng từ phía trên. `crown_wind = 0.095` là biên độ tối đa theo mét ở ngọn cây cao. Cành, quả và khối lá cùng lay theo gió. Các phiến mỏng vẫn rung riêng. Đặt cả hai về 0 để tắt hiệu ứng tương ứng.
- `crown_clouds = true` cho tán và thân dùng chung thời gian, vùng mây và hướng nắng với cây trồng khi `field_clouds > 0` và mây đang hoạt động. Ban đêm giữ ánh đèn riêng. Ba thông số này bật theo preset The Creek. Với map mới dùng cùng bộ dựng cây, chọn chúng trong preset thảm thực vật và tải lại scene.
- Chạy `check_canopy.gd` ở cả chế độ mặc định, `-- spiral_boughs` và `-- bare_kit`. Dùng `check_meadow_shade.gd` cùng `check_orchards.gd` để kiểm tra ánh sáng, lối đi và vị trí thân cây trên renderer Mobile.

### Cây trang trí theo cụm pixel

- Lấy World Map và ảnh MD2 làm mốc cho cả cây ở xa nhân vật. Cỏ, cây ven nước, rau, bụi và cây lớn tự tạo đều cần có dáng vuông, thân và lá phân bậc, mảng màu rõ ở cỡ chơi. Đánh giá gần và xa cùng nhân vật, đủ năm mốc giờ, khi xoay máy và qua ranh giới vùng tải.
- Với bộ dựng hộp của The Creek, dùng `scenes/dev/world/garden_foliage.gd` cho lá thấp, giỏ treo, cà chua, rau và cây ươm. Chi tiết chính theo bước 1/16 m. Các lớp lá chạm nhau và tránh mặt trùng. Giữ gốc trong đất, giữ màu sáng ở ngọn và tối ở chân. Map sở hữu vị trí, góc, nhóm ẩn hiện và va chạm. Các hàm dựng dùng tọa độ cục bộ, không cần texture mới hay bake riêng.
- Bồn hẹp có lớp cây theo địa hình cần bật `block_planting` và `planted_beds` trong preset và khai báo vị trí qua `yard_borders.add_bed`. Mỗi ô mét nhận tối đa một gốc. Tâm gốc nằm giữa texel tiếp xúc 1/16 m trên đất bồn. Khoảng cách tối thiểu giữa hai gốc là 0,56 m và giữa hai bụi là 0,74 m. Bộ chọn giải quyết ứng viên trước khi tải từng vùng. Các mảng lá thấp gắn với bồn thuộc hình học trang trí của nhà.
- Với hoa trắng cao 0,59 m ở bồn cửa sổ, `front_garden.fit_daisy` thử góc theo bội số 90° và tính phần chân xòe sau khi căn lưới. Khi đổi mẫu hoa, tỉ lệ hoặc thành bồn, đo lại giới hạn gốc. Dùng `check_ground_cover.gd` với bộ cây cục bộ trên renderer Mobile để kiểm tra đỉnh chân ở vị trí game thực sự vẽ. Dùng `check_lawns.gd` để kiểm tra sân và đường đi. Chạy `check_garden_foliage.gd` ở chế độ headless để phát hiện chi tiết rời và mặt trùng trong từng mẫu hộp.

### Cỏ nến và cỏ lác ven nước

Trong preset thảm thực vật, dùng `cattail_height` để chọn chiều cao trung bình của bông cỏ nến tính từ mặt nước khi bật `block_planting`. The Creek dùng 1,49 m với biến thiên ±7 cm. `rush_tilt` điều chỉnh hướng nhận sáng theo hướng xòe của lá khi dựng mẫu. The Creek dùng 0,34. Đặt 0 để dùng hướng sáng cũ. Tải lại cảnh sau khi chỉnh. Bông và cuống giữ cách nhận sáng cũ. Kiểm tra bằng `check_shore.gd` và `check_cereal.gd`, rồi so ảnh hai mức zoom khi nắng xiên, trời nhiều mây và lúc đèn bật.

Với nguồn địa hình khác, truyền độ sâu từ đáy đến mặt nước theo mét, chiều cao lộ trên nước và mã ngẫu nhiên ổn định của ô vào `Cereal.cattail_scale`. Đặt gốc ở đáy. Chạy `--headless --script res://scenes/dev/world/check_rush_profile.gd` để kiểm tra vùng 50 × 50 m ở tọa độ âm, nước sâu 0,45 m, 0,5 m và 1 m. Bài thử thay đổi preset và số hàng tải mỗi lượt trên dữ liệu tổng hợp. Map nhập từ Litematica cần được kiểm tra độc lập.
