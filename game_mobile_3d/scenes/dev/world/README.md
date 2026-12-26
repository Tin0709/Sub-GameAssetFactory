# The Creek · CP11 · World Exploration

Mở `res://scenes/dev/world/World.tscn` bằng Godot 4.7.2 Mobile. Trong Architecture Lab chọn **World · 3 km²** trên thanh chính hoặc **CP11** trong Mốc nội dung. Nút **‹ Architecture Lab** trở lại bàn xem. Hai chế độ chuyển cảnh trong cùng cửa sổ để tránh tải trùng thị trấn. F5 của dự án, ArchitectureLab, Building và dữ liệu phản hồi giữ nguyên ở mốc 601f7c45.

## Khám phá

- Jade bắt đầu ở sân Holloway Farm. WASD di chuyển, Shift đổi đi/chạy theo profile hiện có, Space nhảy. Giữ chuột phải kéo để xoay. Con lăn thay đổi khoảng nhìn hoặc tốc độ bay.
- Tab chuyển Jade, tầm mắt, bay, nhìn thẳng xuống và bản đồ. F bật camera bay hoặc quay về Jade. Khi bay dùng WASD, Ctrl tăng tốc 4×, Space lên, Shift xuống, Q/E vẫn xuống/lên. J đưa Jade đến điểm đứng hợp lệ gần mặt đất bên dưới.
- Minimap ở góc dưới phải, bắc ở trên. Mũi tên chỉ hướng nhìn. Khi bay, chấm vàng chỉ Jade, kể cả khi Jade xa ngoài khung. Cuộn trên minimap để đổi tỷ lệ, nhấp hoặc nhấn M để mở bản đồ. M lần nữa khôi phục góc camera. Nhấp vào đất trên bản đồ lớn để tới đó. Esc về Jade. B đổi mái tại nơi có hỗ trợ.
- Menu đầu tiên chọn mốc. Thanh kéo giờ địa phương, T tiến 90 phút. N đổi 1996 và hậu dịch. R đặt hoặc bỏ mốc đo khoảng cách 3D từ vị trí hiện tại. P hiện tọa độ, FPS, số ô gần, hàng chờ địa hình, draw calls và primitive. H ẩn giao diện.
- Menu bên phải nạp lại scene với World hoặc ô thử A/B/C. Chuyển mẫu đưa Jade về sân trại. Các mẫu thử có biên riêng, không phải ba world lớn. Vùng phía tây của ô thử là phông nền.
- Mở ArchitectureLab để dùng Furniture Inspector/Studio và ghi feedback theo ID gốc. Các lô thử không có kênh phản hồi riêng. Không đồng bộ trạng thái N từ World vào lab.

## Hệ trục và nguồn dữ liệu

X từ −900 đến 1.100 hướng đông, Z từ −750 đến 750 hướng nam, Y hướng lên. Đơn vị mét. Tâm hình học ở (100,0). Cụm phố cũ và nhà thờ giữ nguyên transform, bao gồm nhánh đường cũ chéo trước Alder và nền nhà thờ cao 0,5 m. Đường huyện mới đi vuông góc. Mill Pond phía nam phố giữ hai cầu của bản cũ, riêng biệt với dòng Sycamore Creek qua phía bắc và đông. Các cửa mở rộng là hai đầu Mill Road, đường huyện và đường mòn phía tây. Cao điểm North Knob, bờ suối, nhà thờ và trang trại vẫn để người chơi tự chọn cách sử dụng.

- `survey.py` là nguồn quy hoạch. Sửa đường tâm và mặt bằng trước, sau đó thửa đất và vùng loại trừ. Tọa độ được lấy tại tâm ô 1 m. Lô thay thế có khóa cố định, vị trí, hướng và mã mẫu. Đổi mẫu theo từng lô, kiểm tra lại lối đi với hướng cửa. Không đổi thứ tự danh mục nguồn trong street_plans. JSON là kết quả sinh, không sửa trực tiếp.
- `tiles.py` biên dịch lưới một lần. A bậc 1 m, B bậc 0,5 m, C nội suy ở sườn thoải. Khối chỉ lưu mặt lộ, gộp các dải đồng phẳng theo hàng. Mặt nước thành từng bể dài có bậc ở ghềnh, sắc độ dựa trên khoảng cách tới đáy. Đây là vật liệu đục, không mô phỏng dòng chảy. Chiều dài suối đo theo spline trong biên. Lưới đi bộ dùng trung bình các ô kề để chuyển bậc, có thể lệch mép nhìn thấy.
- `*.cells` là cache local được Git bỏ qua. Mỗi record có hai uint32 little endian cho kích thước giải nén và nén, sau đó dữ liệu zlib. Hai record đầu là RGB8 chỉ mục đất/tiếp xúc/độ sâu và cao độ float32. Theo thứ tự Z rồi X, mỗi ô có ba record cho lưới xa, lưới gần và chiều cao va chạm 51 × 51. Không lưu đường dẫn tuyệt đối trong dữ liệu sinh.
- `valley.gd` giữ 1.200 ô xa lấy mẫu 5 m, thay từng ô 50 m trong bán kính 139 m và giải phóng ở 164 m. Collider dùng một HeightMapShape3D mỗi ô gần. `grove.gd` tạo cỏ theo dải 10 hàng. Thân cây va chạm trong ô gần, tán chi tiết tải trước mốc 366 m và thải sau 500 m. Bản đồ dùng tán rút gọn. Seed phụ thuộc tọa độ ô. Đổi luật rải có thể làm thay đổi cây trong ô đó.
- `district.gd` mở rộng street_plans, không gọi start hoặc woodland vốn có tường biên. Dùng trực tiếp 15 module CP10.6, 17 ngoại thất nền, kịch bản Holloway và Fieldmaster. Các module gốc vẫn khởi tạo chung lúc vào, dùng culling đồ đạc của mỗi nhà. `county.gd` dùng lại MultiMesh ngoại thất và bộ ba nhà chi tiết để phục vụ 28 lô. Mỗi kiểu có một nhà gần, chuyển ở khoảng cách 26 m. Không gắn save game vào đối tượng trong pool. Gắn theo ID lô. Clinic dùng GLB local qua loader của Building, khi thiếu sẽ báo và giữ đất. Không đưa GLB vào kho.
- `explore.gd` và `world.gd` dùng lại actor, skin, trình bày, bóng mái và giờ của ArchitectureLab. Trời và địa hình có shader riêng. `atlas.gd` chiếu tọa độ bản đồ bằng camera. Mọi thay đổi chỉ ở scene CP11.

## Tái tạo và kiểm tra

Trong thư mục này chạy các lệnh sau khi sửa dữ liệu. Sử dụng môi trường Python hiện có gồm numpy, scipy, opencv-python.

```powershell
py -3 tiles.py --trial
py -3 tiles.py
py -3 check_survey.py
```

Trên máy Windows chạy bản editor, World tự gọi trình biên dịch nếu thiếu cache. Cần tạo cache trước khi export và đưa JSON, cells vào bộ lọc non-resource. Các nguồn Jade và Clinic riêng của máy dev cần quy trình đóng gói hợp lệ trước khi phát hành. Chưa kiểm tra export hay điện thoại.

Dùng Godot trong thư mục game_mobile_3d, thay GODOT bằng executable. Thư mục đích phải có sẵn. Mọi phép thử dùng âm thanh Dummy. Chỉ cho chạy một bài perf cùng lúc.

```text
GODOT --audio-driver Dummy --rendering-method mobile --rendering-driver d3d12 --windowed --resolution 1280x720 --disable-vsync --path . res://scenes/dev/world/World.tscn -- terrain=World review=C:/review perf
```

Thay perf bằng gallery, gallery maponly, audit, walk hay postcard. Khi chạy walk film tạo thư mục con film rồi thêm --fixed-fps 60 trước --path. Với terrain=A, B hoặc C bỏ từ khóa perf để xuất 12 góc × 3 giờ. Dùng quick để xem riêng buổi trưa. `proof.gd` lưu cùng vị trí camera cho ba mẫu. `inspection.gd` kiểm tra các mốc, lô nhà, điều khiển và ghi số đo thô. Cột perf lần lượt là ms khung hình, ms CPU render, ms GPU render, draw và primitive nhìn thấy, draw và primitive bóng, MiB static, video, texture, ms hàng chờ gần. Hàng chờ không bao gồm toàn bộ chi phí render hay thời gian tải khi teleport.

## Tài liệu địa lý

- [Rock Creek nhìn từ trên cao, West Virginia năm 1995](https://www.loc.gov/item/cmns000138/) và [Lynch, Kentucky](https://www.achp.gov/preserve-america/community/lynch-kentucky) gợi ý cách cụm dân cư bám thung lũng. Chọn lõi lệch tây, chừa đất cho đồng ruộng và đường thẳng thay vì nhân ô phố đều khắp.
- [Mabry Mill tại Virginia](https://www.nps.gov/places/mabry-mill.htm) và [tư liệu nông nghiệp Pennsylvania](https://www.pa.gov/agencies/phmc/historic-preservation/education-outreach/pennsylvania-agricultural-history-project/context-guidance-and-worksheets) dùng để tham khảo quan hệ sân vận hành, kho phụ và thửa đất.
- [USGS topoView](https://www.usgs.gov/tools/topoview) và [tài liệu thoát nước đường bộ FHWA](https://highways.dot.gov/safety/local-rural/maintenance-drainage-features-safety/ii-how-storm-run-affects-roadway-safety) dùng để tham khảo địa hình và rìa đường. Không nhập DEM, ảnh hay texture từ các nguồn này.
