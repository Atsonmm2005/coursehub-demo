-- Buoi 4 - Quan sat mot transaction phai cho row lock (FOR UPDATE)
-- Thi nghiem nay khong tao du lieu. Mo hai Query Tool: Tab A va Tab B.

-- ===== Tab A: khoa dong RACE-01 va giu 8 giay =====
BEGIN;
SELECT id, capacity
FROM class_sections
WHERE id = 'RACE-01'
FOR UPDATE;
SELECT pg_sleep(8);
COMMIT;

-- ===== Tab B: chay khi Tab A dang cho =====
-- Tab B khong bao loi, chi chua tra ket qua ngay.
-- Khi Tab A COMMIT, Tab B moi lay duoc lock.
BEGIN;
SELECT id, capacity
FROM class_sections
WHERE id = 'RACE-01'
FOR UPDATE;
ROLLBACK;
