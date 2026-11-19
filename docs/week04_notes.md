# CourseHub - Buoi 4

## CourseHub

- Migration 001: `enrollment_events` (va bang `schema_migrations`, version `001`).
- Demo class: `RACE-01`, capacity = 1 (tao/reset bang `database/08_week04_demo_setup.sql`).
- POST /enrollments: lock dong `class_sections` bang `SELECT ... FOR UPDATE`, ghi `enrollments` va `enrollment_events` trong cung mot transaction.
- Race condition (khong khoa): `database/09_week04_race_condition_unsafe.sql`.
- Row lock demo: `database/10_week04_lock_demo.sql`.
- Concurrency test (`backend/tests/week04_concurrency_test.py`): PASS - 22000002 nhan 201, 22000004 nhan 409; RACE-01 enrolled = 1, remaining = 0.
- Performance data: 100000 rows, `dataset = 'performance'` (`database/11_generate_performance_events.sql`).
- Index: `idx_enrollment_events_dataset_student_time` tren `(dataset, student_id, occurred_at DESC)`.

### Ket qua EXPLAIN (ANALYZE, BUFFERS)

Truy van: 50 su kien gan nhat cua sinh vien `22000001`, `dataset = 'performance'`, `occurred_at >= '2025-12-20'`.
Moi phuong an chay 2 lan, ghi lan thu 2 (PostgreSQL 17, may ca nhan).

| Chi so                 | Truoc index                                                     | Sau index                                                                        |
| ---------------------- | --------------------------------------------------------------- | -------------------------------------------------------------------------------- |
| Scan type              | `Seq Scan` on enrollment_events + `Sort` (top-N heapsort, 31kB) | `Index Scan` using `idx_enrollment_events_dataset_student_time` (khong can Sort) |
| So dong khop dieu kien | 820                                                             | doc 50 dong roi dung (LIMIT)                                                     |
| Rows Removed by Filter | 99180                                                           | -                                                                                |
| Buffers                | shared hit = 1137                                               | shared hit = 53                                                                  |
| Planning Time          | 0.126 ms                                                        | 0.236 ms                                                                         |
| Execution Time         | 7.501 ms                                                        | 0.124 ms                                                                         |

Nhan xet: truoc index, PostgreSQL phai doc ca bang (~100000 dong) roi loai 99180 dong va sap xep.
Sau index, cac cot so sanh bang (`dataset`, `student_id`) dat truoc, cot thoi gian dat sau va da sap xep DESC,
nen planner tim dung vung du lieu va doc theo thu tu, dung ngay khi du 50 dong.
Execution Time giam tu 7.501 ms xuong 0.124 ms, so block doc giam tu 1137 xuong 53.
Planning Time tang nhe vi planner co them index de can nhac.

Khong commit backend/.env.

---

## Project nhom

- Migration 001: Tạo bảng `order_events` lưu lịch sử đặt vé.
- Demo class: Lấy hạng vé `VIP-01`, thiết lập `capacity` = 1 để thử nghiệm.
- POST /orders: Khóa dòng trong bảng `ticket_types` bằng `SELECT ... FOR UPDATE` trước khi chèn đơn hàng.
- Concurrency test: Hai luồng mua vé chạy đồng thời. Request thắng nhận mã `201 Created`, request chậm hơn nhận `409 Conflict`. Số lượng vé bán ra bảo đảm không bị âm kho.
- Performance data: Tạo tập dữ liệu hiệu năng 100,000 dòng sự kiện mua vé với `dataset=performance`.
- Index: Tạo chỉ mục gộp `idx_order_events_dataset_user_time` trên tập `(dataset, user_id, created_at DESC)`.

**Kết quả đo hiệu năng truy vấn (EXPLAIN ANALYZE):**

_Trước khi tạo Index (chưa tối ưu):_

- Scan type: `Seq Scan` trên bảng `order_events`
- Rows Removed by Filter: 99,145
- Planning Time: 0.812 ms
- Execution Time: 13.405 ms

_Sau khi tạo Index (đã tối ưu):_

- Scan type: `Index Scan` sử dụng `idx_order_events_dataset_user_time`
- Buffers: shared hit=38
- Planning Time: 2.704 ms
- Execution Time: 0.422 ms

Kết luận: Tốc độ truy vấn cải thiện rõ rệt. Trình phân tích của hệ quản trị đã chuyển sang đọc thẳng từ cây chỉ mục, bỏ qua bước quét toàn bộ dữ liệu lưu trữ.
