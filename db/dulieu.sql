-- =====================================================================
-- RentFull - PostgreSQL schema
-- Chạy toàn bộ file này trong pgAdmin4 (Query Tool) trên một database
-- trống để khởi tạo lại từ đầu. Xem db/CLAUDE.md để biết quy ước và
-- ánh xạ bảng <-> màn hình (H1-H46) trong docs/montachitietcodau.txt.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 0. Dọn schema cũ (idempotent cho môi trường dev)
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS audit_logs CASCADE;
DROP TABLE IF EXISTS utility_bills CASCADE;
DROP TABLE IF EXISTS owner_settings CASCADE;
DROP TABLE IF EXISTS calls CASCADE;
DROP TABLE IF EXISTS messages CASCADE;
DROP TABLE IF EXISTS notifications CASCADE;
DROP TABLE IF EXISTS contracts_temp CASCADE;
DROP TABLE IF EXISTS contracts CASCADE;
DROP TABLE IF EXISTS room_appeals CASCADE;
DROP TABLE IF EXISTS room_reports CASCADE;
DROP TABLE IF EXISTS comment_reports CASCADE;
DROP TABLE IF EXISTS comments CASCADE;
DROP TABLE IF EXISTS ratings CASCADE;
DROP TABLE IF EXISTS favorites CASCADE;
DROP TABLE IF EXISTS room_images CASCADE;
DROP TABLE IF EXISTS rooms CASCADE;
DROP TABLE IF EXISTS addresses CASCADE;
DROP TABLE IF EXISTS owner_verifications CASCADE;
DROP TABLE IF EXISTS mock_bank_accounts CASCADE;
DROP TABLE IF EXISTS otp_codes CASCADE;
DROP TABLE IF EXISTS users CASCADE;

DROP TYPE IF EXISTS room_status;
DROP TYPE IF EXISTS contract_status;
DROP TYPE IF EXISTS contract_action_type;
DROP TYPE IF EXISTS notification_type;
DROP TYPE IF EXISTS report_status;
DROP TYPE IF EXISTS call_status;
DROP TYPE IF EXISTS owner_verification_status;

-- ---------------------------------------------------------------------
-- 1. ENUM types
-- ---------------------------------------------------------------------
-- room_status (yeu cau 1/2/3/6, 2026-07-15):
--   AVAILABLE            - trong, da duyet, hien tren ban do
--   PENDING_CONFIRMATION - dang cho khach xac nhan hop dong (khong doi)
--   RENTED                - dang cho thue (khong doi)
--   PENDING_REVIEW        - vua dang/vua sua sau khi AI tu choi anh, cho AI duyet lai (yeu cau 2)
--   HIDDEN_BY_ADMIN        - admin an tam vi bao cao hop ly (yeu cau 3, nut "an phong")
--   PENDING_ADMIN_REVIEW   - chu nha da sua sau khi bi an, cho admin duyet tay (yeu cau 3, trang xet duyet phong)
--   DISABLED               - bi vo hieu hoa vinh vien do bao cao nhieu, nut cho thue bien mat (yeu cau 6)
CREATE TYPE room_status AS ENUM ('AVAILABLE', 'PENDING_CONFIRMATION', 'RENTED',
    'PENDING_REVIEW', 'HIDDEN_BY_ADMIN', 'PENDING_ADMIN_REVIEW', 'DISABLED');
CREATE TYPE contract_status AS ENUM ('ACTIVE', 'ENDED');
CREATE TYPE contract_action_type AS ENUM ('CREATE', 'AMEND');
CREATE TYPE notification_type AS ENUM ('CONTRACT_NEW', 'CONTRACT_AMEND', 'CONTRACT_END');
CREATE TYPE report_status AS ENUM ('PENDING', 'RESOLVED', 'REJECTED');
CREATE TYPE call_status AS ENUM ('MISSED', 'ANSWERED');
-- yeu cau 1 (2026-07-15): trang thai ho so xac thuc chu nha (mock eKYC)
CREATE TYPE owner_verification_status AS ENUM ('PENDING', 'VERIFIED', 'REJECTED');

-- ---------------------------------------------------------------------
-- 2. users (H4-H9) - một user có thể vừa là chủ nhà vừa là khách thuê,
--    không có cột "role" cố định.
-- ---------------------------------------------------------------------
CREATE TABLE users (
    id             BIGSERIAL PRIMARY KEY,
    name           VARCHAR(100) NOT NULL,
    phone          VARCHAR(20)  NOT NULL UNIQUE,
    avatar_url     TEXT,
    is_admin       BOOLEAN      NOT NULL DEFAULT FALSE,
    is_locked      BOOLEAN      NOT NULL DEFAULT FALSE,
    -- yeu cau 1 (2026-07-15): true khi ho so xac thuc chu nha (owner_verifications)
    -- moi nhat co status=VERIFIED - cache o day de RoomService kiem tra nhanh
    -- "duoc phep dang phong" ma khong can join, cap nhat boi OwnerVerificationService.
    owner_verified BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at     TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at     TIMESTAMPTZ  NOT NULL DEFAULT now()
);

-- ---------------------------------------------------------------------
-- 2b. audit_logs (A9 - trang Admin web) - ghi lại mọi hành động ghi/sửa/xóa
--     mà admin thực hiện để truy vết trách nhiệm khi có tranh chấp.
-- ---------------------------------------------------------------------
CREATE TABLE audit_logs (
    id           BIGSERIAL PRIMARY KEY,
    admin_id     BIGINT      NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    action       VARCHAR(50) NOT NULL,
    target_type  VARCHAR(50) NOT NULL,
    target_id    BIGINT,
    detail       TEXT,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_audit_logs_admin_id ON audit_logs(admin_id);
CREATE INDEX idx_audit_logs_created_at ON audit_logs(created_at);

-- otp_codes (H5, H6) - mock OTP gắn với session đăng nhập/đăng ký của user
CREATE TABLE otp_codes (
    id           BIGSERIAL PRIMARY KEY,
    user_id      BIGINT      NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    code         VARCHAR(10) NOT NULL,
    attempts     INT         NOT NULL DEFAULT 0,
    verified     BOOLEAN     NOT NULL DEFAULT FALSE,
    expires_at   TIMESTAMPTZ NOT NULL,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_otp_codes_user_id ON otp_codes(user_id);

-- ---------------------------------------------------------------------
-- 2c. owner_verifications (yeu cau 1, 2026-07-15) - xac thuc danh tinh chu
--     nha lan dau (mock eKYC). 1 dong / user, duoc UPDATE tai cho khi gui
--     lai ho so sau REJECTED (khong tao dong moi) de luon co dung 1 lich su
--     "ho so hien tai" cho moi user. EkycService/BankVerificationService la
--     Mock Service (xem CLAUDE.md goc) - kien truc tach rieng de sau nay
--     thay bang API eKYC/ngan hang that ma khong doi luong nghiep vu.
-- ---------------------------------------------------------------------
CREATE TABLE owner_verifications (
    id                    BIGSERIAL PRIMARY KEY,
    user_id               BIGINT NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE,
    full_name             VARCHAR(100) NOT NULL,
    citizen_id            VARCHAR(20)  NOT NULL,
    citizen_address       VARCHAR(255) NOT NULL,
    bank_account_number   VARCHAR(30)  NOT NULL,
    id_front_url          TEXT NOT NULL,
    id_back_url           TEXT NOT NULL,
    status                owner_verification_status NOT NULL DEFAULT 'PENDING',
    -- Ket qua tu EKYCService (mock, dung Claude vision that - xem CLAUDE.md):
    document_valid        BOOLEAN,
    ocr_name               VARCHAR(100),
    ocr_citizen_id          VARCHAR(20),
    ocr_address            VARCHAR(255),
    -- sua 2026-07-16: bo anh chan dung + so khop khuon mat (Claude vision so
    -- khop khuon mat qua khong dang tin cay tren dien thoai that, luon bao
    -- "khong khop" du la 1 nguoi) - thay bang man hinh dong y dieu khoan hop
    -- dong (xem OwnerVerificationService, contract_terms_screen.dart).
    -- Ket qua tu BankVerificationService (mock, so khop mock_bank_accounts):
    bank_matched           BOOLEAN,
    reject_reason          TEXT,
    reviewed_at            TIMESTAMPTZ,
    created_at             TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at             TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_owner_verifications_user_id ON owner_verifications(user_id);
CREATE INDEX idx_owner_verifications_status ON owner_verifications(status);

-- mock_bank_accounts (yeu cau 1) - danh sach tai khoan ngan hang "mau" coi
-- la hop le, mo phong du lieu tu phia ngan hang that. BankVerificationService
-- chi can so khop so tai khoan + ten voi bang nay.
CREATE TABLE mock_bank_accounts (
    id               BIGSERIAL PRIMARY KEY,
    account_number   VARCHAR(30)  NOT NULL UNIQUE,
    account_name     VARCHAR(100) NOT NULL,
    bank_name        VARCHAR(100) NOT NULL DEFAULT 'Ngân hàng mô phỏng'
);

-- ---------------------------------------------------------------------
-- 3a. addresses (H28B) - dia chi vat ly cua 1 chu nha, co the co nhieu
--     phong cung dia chi (yeu cau 1+2, 2026-07-12). Toa do luon hop le -
--     duoc AddressService validate qua Nominatim truoc khi insert, khong
--     bao gio nhan lat/lng truc tiep tu client.
-- ---------------------------------------------------------------------
CREATE TABLE addresses (
    id           BIGSERIAL PRIMARY KEY,
    owner_id     BIGINT       NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    label        VARCHAR(100) NOT NULL,
    address      VARCHAR(255) NOT NULL,
    latitude     DOUBLE PRECISION NOT NULL,
    longitude    DOUBLE PRECISION NOT NULL,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_addresses_owner_id ON addresses(owner_id);
CREATE INDEX idx_addresses_lat_lng ON addresses(latitude, longitude);

-- ---------------------------------------------------------------------
-- 3b. rooms (H1, H10, H28-H30, H38) + room_images
--     1 dia chi (addresses) co the co nhieu phong (rooms) - 1 icon tren
--     ban do = 1 dia chi, xem H1G.
-- ---------------------------------------------------------------------
CREATE TABLE rooms (
    id           BIGSERIAL PRIMARY KEY,
    owner_id     BIGINT       NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    address_id   BIGINT       NOT NULL REFERENCES addresses(id) ON DELETE RESTRICT,
    title        VARCHAR(150) NOT NULL,
    description  TEXT,
    area         DOUBLE PRECISION,
    price        NUMERIC(14,0) NOT NULL,
    has_wifi     BOOLEAN NOT NULL DEFAULT FALSE,
    has_kitchen  BOOLEAN NOT NULL DEFAULT FALSE,
    has_balcony  BOOLEAN NOT NULL DEFAULT FALSE,
    status       room_status NOT NULL DEFAULT 'AVAILABLE',
    -- yeu cau 2 (2026-07-15): noi dung thong bao cua he thong AI (PENDING_REVIEW
    -- bi tu choi) hoac cua admin (HIDDEN_BY_ADMIN/PENDING_ADMIN_REVIEW) cho chu
    -- nha biet can sua gi - hien trong nut "Xem thong bao" cua the phong.
    review_message        TEXT,
    review_message_read   BOOLEAN NOT NULL DEFAULT TRUE, -- false = badge do "1" tren nut Xem thong bao
    -- yeu cau 3: anh chup mo ta/anh luc admin bam "an phong", de so sanh voi
    -- luc chu nha luu lai xem co sua anh/mo ta hay khong (hien trong popup
    -- xet duyet cua admin).
    hidden_snapshot_description  TEXT,
    hidden_snapshot_images       TEXT,
    photos_edited          BOOLEAN NOT NULL DEFAULT FALSE,
    description_edited     BOOLEAN NOT NULL DEFAULT FALSE,
    -- yeu cau 6: admin da bam "xoa vinh vien khoi ban do" nhung phong dang
    -- RENTED - cho den khi het hop dong moi thuc su chuyen sang DISABLED.
    pending_disable         BOOLEAN NOT NULL DEFAULT FALSE,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_rooms_owner_id ON rooms(owner_id);
CREATE INDEX idx_rooms_status ON rooms(status);
CREATE INDEX idx_rooms_address_id ON rooms(address_id);

CREATE TABLE room_images (
    id           BIGSERIAL PRIMARY KEY,
    room_id      BIGINT NOT NULL REFERENCES rooms(id) ON DELETE CASCADE,
    url          TEXT   NOT NULL,
    sort_order   INT    NOT NULL DEFAULT 0
);
CREATE INDEX idx_room_images_room_id ON room_images(room_id);

-- ---------------------------------------------------------------------
-- 4. favorites (H15, H23)
-- ---------------------------------------------------------------------
CREATE TABLE favorites (
    id           BIGSERIAL PRIMARY KEY,
    user_id      BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    room_id      BIGINT NOT NULL REFERENCES rooms(id) ON DELETE CASCADE,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (user_id, room_id)
);
CREATE INDEX idx_favorites_user_id ON favorites(user_id);

-- ---------------------------------------------------------------------
-- 5. ratings (H2, H22) - 1 user chỉ chấm 1 lần / phòng (có thể sửa)
-- ---------------------------------------------------------------------
CREATE TABLE ratings (
    id           BIGSERIAL PRIMARY KEY,
    room_id      BIGINT NOT NULL REFERENCES rooms(id) ON DELETE CASCADE,
    user_id      BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    stars        SMALLINT NOT NULL CHECK (stars BETWEEN 1 AND 5),
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (room_id, user_id)
);
CREATE INDEX idx_ratings_room_id ON ratings(room_id);

-- ---------------------------------------------------------------------
-- 6. comments (H3, H24, H24B, H24C, H24D) + report
--    Chỉ chủ nhà của phòng hoặc user có/đã có hợp đồng với phòng mới được
--    tạo comment - kiểm tra ở tầng service (be/rentbe/CLAUDE.md), không
--    ràng buộc ở schema.
-- ---------------------------------------------------------------------
CREATE TABLE comments (
    id                 BIGSERIAL PRIMARY KEY,
    room_id            BIGINT NOT NULL REFERENCES rooms(id) ON DELETE CASCADE,
    user_id            BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    parent_comment_id  BIGINT REFERENCES comments(id) ON DELETE CASCADE,
    content            TEXT NOT NULL,
    is_deleted         BOOLEAN NOT NULL DEFAULT FALSE,
    created_at         TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at         TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_comments_room_id ON comments(room_id);
CREATE INDEX idx_comments_parent_id ON comments(parent_comment_id);

CREATE TABLE comment_reports (
    id            BIGSERIAL PRIMARY KEY,
    comment_id    BIGINT NOT NULL REFERENCES comments(id) ON DELETE CASCADE,
    reporter_id   BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    reason        TEXT NOT NULL,
    status        report_status NOT NULL DEFAULT 'PENDING',
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_comment_reports_comment_id ON comment_reports(comment_id);

-- room_reports (H14B) - báo cáo vi phạm phòng, admin duyệt
CREATE TABLE room_reports (
    id            BIGSERIAL PRIMARY KEY,
    room_id       BIGINT NOT NULL REFERENCES rooms(id) ON DELETE CASCADE,
    reporter_id   BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    reason        TEXT NOT NULL,
    status        report_status NOT NULL DEFAULT 'PENDING',
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_room_reports_room_id ON room_reports(room_id);

-- room_appeals (2026-07-16) - chu nha "khieu nai" phan hoi lai 1 thong bao
-- cua admin ve phong cua minh (nut "Thong bao tu admin" tren the phong ->
-- popup -> "Khieu nai"). Chi la kenh 1 chieu chu nha -> admin (admin doc
-- trong trang rieng cua Admin Web), khong co workflow duyet/tu choi.
CREATE TABLE room_appeals (
    id            BIGSERIAL PRIMARY KEY,
    room_id       BIGINT NOT NULL REFERENCES rooms(id) ON DELETE CASCADE,
    owner_id      BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    content       TEXT NOT NULL,
    image_url     TEXT,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_room_appeals_room_id ON room_appeals(room_id);

-- ---------------------------------------------------------------------
-- 7. contracts + contracts_temp ("Table A", H33/H43 -> H27A/H27B)
--    Mọi lần tạo/sửa hợp đồng ghi vào contracts_temp trước; chỉ khi
--    khách thuê xác nhận mới copy sang contracts và xóa dòng tạm.
-- ---------------------------------------------------------------------
CREATE TABLE contracts (
    id                  BIGSERIAL PRIMARY KEY,
    room_id             BIGINT NOT NULL REFERENCES rooms(id) ON DELETE CASCADE,
    owner_id            BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    tenant_id           BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    price               NUMERIC(14,0) NOT NULL,
    deposit             NUMERIC(14,0),
    note                TEXT,
    electricity_price   NUMERIC(14,0), -- yeu cau 7: don gia rieng cho hop dong nay, null = dung gia mac dinh o owner_settings (H40)
    water_price         NUMERIC(14,0),
    -- yeu cau 8 (2026-07-15): so dien/nuoc hien tai nhap luc tao/gia han hop
    -- dong, dung lam "so cu" khi mo man hinh gui thong bao tinh tien (yeu cau
    -- 7) - duoc UtilityBillService cap nhat lai thanh so moi moi lan gui hoa
    -- don, de lan sau lai la "so cu" cua ky tiep theo.
    last_electricity_reading  NUMERIC(14,0) NOT NULL DEFAULT 0,
    last_water_reading        NUMERIC(14,0) NOT NULL DEFAULT 0,
    move_in_date        DATE NOT NULL,
    duration_months     SMALLINT, -- null = thue vo thoi han, khong tu dong gia han (xem ContractRenewalScheduler)
    status              contract_status NOT NULL DEFAULT 'ACTIVE',
    started_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    ended_at            TIMESTAMPTZ,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_contracts_room_id ON contracts(room_id);
CREATE INDEX idx_contracts_tenant_id ON contracts(tenant_id);
CREATE INDEX idx_contracts_owner_id ON contracts(owner_id);
CREATE INDEX idx_contracts_status_movein_duration ON contracts(status, move_in_date, duration_months);

CREATE TABLE contracts_temp (
    id                  BIGSERIAL PRIMARY KEY,
    room_id             BIGINT NOT NULL REFERENCES rooms(id) ON DELETE CASCADE,
    owner_id            BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    tenant_id           BIGINT REFERENCES users(id) ON DELETE SET NULL,
    tenant_name         VARCHAR(100) NOT NULL,
    tenant_phone        VARCHAR(20)  NOT NULL,
    price               NUMERIC(14,0) NOT NULL,
    deposit             NUMERIC(14,0),
    note                TEXT,
    electricity_price   NUMERIC(14,0),
    water_price         NUMERIC(14,0),
    last_electricity_reading  NUMERIC(14,0) NOT NULL DEFAULT 0, -- yeu cau 8
    last_water_reading        NUMERIC(14,0) NOT NULL DEFAULT 0,
    move_in_date        DATE NOT NULL,
    duration_months     SMALLINT,
    action_type         contract_action_type NOT NULL,
    target_contract_id  BIGINT REFERENCES contracts(id) ON DELETE CASCADE,
    -- yeu cau 11 (2026-07-13): true trong luc chu nha dang "Sua lai hop dong"
    -- (H33 mo lai voi du lieu cu) - khach thue khong duoc bam Xac nhan khi
    -- dang true, tranh xac nhan nham du lieu dang do dang sua.
    updating            BOOLEAN NOT NULL DEFAULT FALSE,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_contracts_temp_room_id ON contracts_temp(room_id);

-- ---------------------------------------------------------------------
-- 8. notifications (H27A: xanh=CONTRACT_NEW, vàng=CONTRACT_AMEND,
--    đỏ=CONTRACT_END) + messages (H17/H20/H26/H31/H34/H46, tin nhắn
--    thường và tin nhắn hệ thống tự động dùng chung bảng) + calls
-- ---------------------------------------------------------------------
CREATE TABLE notifications (
    id             BIGSERIAL PRIMARY KEY,
    user_id        BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    room_id        BIGINT REFERENCES rooms(id) ON DELETE CASCADE,
    contract_id    BIGINT REFERENCES contracts(id) ON DELETE CASCADE,
    related_temp_id BIGINT, -- id cua contracts_temp tai thoi diem tao thong bao (KHONG co FK vi dong tam se bi xoa
                             -- sau khi xac nhan/huy - con ton tai = con cho xu ly, da bi xoa = da resolve, xem H27A/H27B)
    type           notification_type NOT NULL,
    title          VARCHAR(150) NOT NULL,
    content        TEXT,
    is_read        BOOLEAN NOT NULL DEFAULT FALSE,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_notifications_user_id ON notifications(user_id, is_read);
CREATE INDEX idx_notifications_room_id ON notifications(room_id);

CREATE TABLE messages (
    id               BIGSERIAL PRIMARY KEY,
    sender_id        BIGINT REFERENCES users(id) ON DELETE SET NULL,
    receiver_id      BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    room_id          BIGINT REFERENCES rooms(id) ON DELETE SET NULL,
    notification_id  BIGINT REFERENCES notifications(id) ON DELETE SET NULL,
    content          TEXT NOT NULL,
    -- yeu cau 1 (2026-07-16): anh dinh kem (vd anh hoa don dien/nuoc H42) -
    -- truoc day tin nhan he thong chi co text, khach khong nhan duoc anh.
    image_url        TEXT,
    is_system        BOOLEAN NOT NULL DEFAULT FALSE,
    is_read          BOOLEAN NOT NULL DEFAULT FALSE,
    created_at       TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_messages_receiver_id ON messages(receiver_id, is_read);
CREATE INDEX idx_messages_sender_receiver ON messages(sender_id, receiver_id);

CREATE TABLE calls (
    id                BIGSERIAL PRIMARY KEY,
    caller_id         BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    receiver_id       BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    status            call_status NOT NULL DEFAULT 'MISSED',
    started_at        TIMESTAMPTZ NOT NULL DEFAULT now(),
    ended_at          TIMESTAMPTZ,
    duration_seconds  INT NOT NULL DEFAULT 0,
    seen              BOOLEAN NOT NULL DEFAULT FALSE,
    created_at        TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_calls_caller_id ON calls(caller_id);
CREATE INDEX idx_calls_receiver_id ON calls(receiver_id);

-- ---------------------------------------------------------------------
-- 9. owner_settings (H40) + utility_bills (H37, H42)
-- ---------------------------------------------------------------------
CREATE TABLE owner_settings (
    id                  BIGSERIAL PRIMARY KEY,
    owner_id            BIGINT NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE,
    electricity_price   NUMERIC(14,0) NOT NULL DEFAULT 0,
    water_price         NUMERIC(14,0) NOT NULL DEFAULT 0,
    billing_day         SMALLINT NOT NULL DEFAULT 1 CHECK (billing_day BETWEEN 1 AND 28),
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE utility_bills (
    id                   BIGSERIAL PRIMARY KEY,
    contract_id          BIGINT NOT NULL REFERENCES contracts(id) ON DELETE CASCADE,
    month                SMALLINT NOT NULL CHECK (month BETWEEN 1 AND 12),
    year                 SMALLINT NOT NULL,
    electricity_old      NUMERIC(14,0) NOT NULL DEFAULT 0,
    electricity_new      NUMERIC(14,0) NOT NULL DEFAULT 0,
    water_old            NUMERIC(14,0) NOT NULL DEFAULT 0,
    water_new            NUMERIC(14,0) NOT NULL DEFAULT 0,
    rent_price           NUMERIC(14,0) NOT NULL,
    electricity_price    NUMERIC(14,0) NOT NULL,
    water_price          NUMERIC(14,0) NOT NULL,
    total_amount         NUMERIC(14,0),
    receipt_image_url    TEXT, -- yeu cau 7 (2026-07-15): anh hoa don dien/nuoc chu nha gui kem de khach doi chieu
    sent_at              TIMESTAMPTZ,
    created_at           TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (contract_id, month, year)
);
CREATE INDEX idx_utility_bills_contract_id ON utility_bills(contract_id);

-- =====================================================================
-- 10. DU LIEU MAU (seed data) DE TEST
-- Dung id tuong minh cho de tra cuu khi test; cuoi phan nay co reset lai
-- sequence de cac ban ghi tao moi tu app khong bi trung id.
-- Anh phong dung placeholder tu picsum.photos (anh that qua internet, chi
-- de xem giao dien cho de) - khong lien quan gi toi /api/uploads that.
-- =====================================================================

-- --- users -------------------------------------------------------------
-- Chi 2 tai khoan chu nha (khong con admin/khach thue mau - dang ky moi qua
-- H4 khi can test vai tro khac). OTP mock se hien tren man hinh H5 khi dang
-- nhap, khong can nhap tay o day.
-- owner_verified=TRUE cho 2 tai khoan mau (yeu cau 1, 2026-07-15) - da co san
-- phong tu truoc, coi nhu da xac thuc de demo khong bi chan luc dang phong moi.
INSERT INTO users (id, name, phone, avatar_url, is_admin, owner_verified) VALUES
    (1, 'chu1',                '0704983686', NULL, FALSE, TRUE),
    (2, 'Tran Thi Chu (chu2)', '0911111111', NULL, FALSE, TRUE);

-- --- mock_bank_accounts (yeu cau 1) --------------------------------------
-- Tai khoan "hop le" mau de test BankVerificationService (mock) - nguoi
-- dung tu dang ky xac thuc chu nha se nhap 1 trong cac so tai khoan nay +
-- dung ho ten thi moi khop (matched=true), so khac se bi tu choi (REJECTED).
INSERT INTO mock_bank_accounts (account_number, account_name, bank_name) VALUES
    ('0704983686',    'chu1',                'Ngân hàng mô phỏng'),
    ('0911111111',    'Tran Thi Chu',        'Ngân hàng mô phỏng'),
    ('1903123456789', 'Nguyen Van A',        'Ngân hàng mô phỏng'),
    ('9704123456789', 'Tran Thi B',          'Ngân hàng mô phỏng');

-- --- addresses (yeu cau 1+2) -----------------------------------------------
-- Moi phong demo hien co 1 dia chi rieng (giu dung lat/lng/address cu) de
-- khong pha vo demo cu: 1 dia chi = 1 phong = icon co gia tren ban do.
INSERT INTO addresses (id, owner_id, label, address, latitude, longitude) VALUES
    (1, 1, 'Nha tro Le Loi Q1', '123 Le Loi, Quan 1, TP.HCM', 10.772218, 106.698056),
    (2, 1, 'Nha tro Vo Van Tan Q3', '45 Vo Van Tan, Quan 3, TP.HCM', 10.782900, 106.695200),
    (3, 1, 'Nha tro Nguyen Huu Canh BT', '56 Nguyen Huu Canh, Binh Thanh, TP.HCM', 10.789500, 106.712000),
    (4, 2, 'Can ho Ton Duc Thang Q1', '12 Ton Duc Thang, Quan 1, TP.HCM', 10.775600, 106.705000),
    (5, 2, 'Nha tro Nguyen Trai Q5', '78 Nguyen Trai, Quan 5, TP.HCM', 10.754500, 106.663200),
    (6, 2, 'Can ho Hoang Dieu Q4', '10 Hoang Dieu, Quan 4, TP.HCM', 10.759700, 106.704200);

-- --- rooms ---------------------------------------------------------------
-- Toa do quanh khu vuc Nha Tho Duc Ba (10.779783, 106.699019), trong ban kinh
-- ~5km. Moi chu nha 3 phong, tat ca deu AVAILABLE (chua cho thue).
INSERT INTO rooms (id, owner_id, address_id, title, description, area, price, has_wifi, has_kitchen, has_balcony, status) VALUES
    (1, 1, 1, 'Phong tro Quan 1 gan cho Ben Thanh', 'Phong sach se, an ninh, gan cho Ben Thanh.', 20, 3500000, TRUE, TRUE, FALSE, 'AVAILABLE'),
    (2, 1, 2, 'Phong tro Quan 3 gan Ho Con Rua', 'Phong rong rai, co ban cong thoang mat.', 25, 4200000, TRUE, FALSE, TRUE, 'AVAILABLE'),
    (3, 1, 3, 'Phong tro Binh Thanh gan cau Thi Nghe', 'Phong moi sua, gan trung tam, di lai thuan tien.', 18, 3000000, TRUE, FALSE, TRUE, 'AVAILABLE'),
    (4, 2, 4, 'Can ho mini Quan 1 view song', 'Can ho day du noi that, view song Sai Gon.', 30, 6000000, TRUE, TRUE, TRUE, 'AVAILABLE'),
    (5, 2, 5, 'Phong tro sinh vien Quan 5', 'Phu hop sinh vien, gan cac truong dai hoc.', 16, 2200000, FALSE, FALSE, FALSE, 'AVAILABLE'),
    (6, 2, 6, 'Can ho dich vu Quan 4 view Bitexco', 'Day du tien nghi, an ninh 24/7.', 22, 5000000, TRUE, TRUE, FALSE, 'AVAILABLE');

INSERT INTO room_images (id, room_id, url, sort_order) VALUES
    (1, 1, 'https://picsum.photos/seed/room1a/800/600', 0),
    (2, 1, 'https://picsum.photos/seed/room1b/800/600', 1),
    (3, 2, 'https://picsum.photos/seed/room2a/800/600', 0),
    (4, 2, 'https://picsum.photos/seed/room2b/800/600', 1),
    (5, 3, 'https://picsum.photos/seed/room3a/800/600', 0),
    (6, 4, 'https://picsum.photos/seed/room4a/800/600', 0),
    (7, 5, 'https://picsum.photos/seed/room5a/800/600', 0),
    (8, 6, 'https://picsum.photos/seed/room6a/800/600', 0);

-- --- owner_settings (H40) --------------------------------------------------
-- Ca 2 chu nha da cau hinh day du (khong de gia 0d - tranh no du lieu, xem
-- Loi 1/Loi 6: ContractService.createRent chan tao hop dong neu gia con 0).
INSERT INTO owner_settings (id, owner_id, electricity_price, water_price, billing_day) VALUES
    (1, 1, 3500, 20000, 5),
    (2, 2, 4000, 25000, 1);

-- --- reset sequence de insert tiep theo tu app khong bi trung id ----------
SELECT setval(pg_get_serial_sequence('users', 'id'), (SELECT MAX(id) FROM users));
SELECT setval(pg_get_serial_sequence('addresses', 'id'), (SELECT MAX(id) FROM addresses));
SELECT setval(pg_get_serial_sequence('rooms', 'id'), (SELECT MAX(id) FROM rooms));
SELECT setval(pg_get_serial_sequence('room_images', 'id'), (SELECT MAX(id) FROM room_images));
SELECT setval(pg_get_serial_sequence('owner_settings', 'id'), (SELECT MAX(id) FROM owner_settings));
SELECT setval(pg_get_serial_sequence('mock_bank_accounts', 'id'), (SELECT MAX(id) FROM mock_bank_accounts));
