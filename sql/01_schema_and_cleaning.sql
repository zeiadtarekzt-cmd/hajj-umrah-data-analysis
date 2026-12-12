-- =====================================================================
-- مشروع تحليل بيانات الحج والعمرة
-- 01_schema_and_cleaning.sql
-- إنشاء قاعدة البيانات (SQLite) وتوثيق منطق التنظيف بلغة SQL
-- الجداول تُبنى من البيانات المنظّفة؛ عبارات التنظيف أدناه آمنة عند
-- إعادة تشغيلها على قاعدة البيانات المسلّمة (لا تغيّر شيئًا).
-- =====================================================================

PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS countries (
    country_id   INTEGER PRIMARY KEY,
    country_name TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS seasons (
    season_id       INTEGER PRIMARY KEY,
    year            INTEGER NOT NULL,
    pilgrimage_type TEXT NOT NULL CHECK (pilgrimage_type IN ('Hajj','Umrah'))
);

CREATE TABLE IF NOT EXISTS sites (
    site_id INTEGER PRIMARY KEY,
    site_en TEXT NOT NULL,
    site_ar TEXT,
    scope   TEXT NOT NULL CHECK (scope IN ('Hajj','Both'))
);

CREATE TABLE IF NOT EXISTS pilgrims (
    pilgrim_id   INTEGER PRIMARY KEY,
    country_id   INTEGER NOT NULL REFERENCES countries(country_id),
    season_id    INTEGER NOT NULL REFERENCES seasons(season_id),
    age          REAL,
    gender       TEXT CHECK (gender IN ('Male','Female') OR gender IS NULL),
    arrival_mode TEXT CHECK (arrival_mode IN ('Air','Land','Sea') OR arrival_mode IS NULL),
    stay_days    INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS accommodation (
    booking_id         INTEGER PRIMARY KEY,
    pilgrim_id         INTEGER NOT NULL REFERENCES pilgrims(pilgrim_id),
    accommodation_type TEXT CHECK (accommodation_type IN ('Hotel','Apartment','Group Lodging')
                                   OR accommodation_type IS NULL),
    nights             INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS services (
    service_id   INTEGER PRIMARY KEY,
    pilgrim_id   INTEGER NOT NULL REFERENCES pilgrims(pilgrim_id),
    service_type TEXT CHECK (service_type IN ('Transport','Food','Information','Health Assistance')
                             OR service_type IS NULL),
    rating       REAL CHECK (rating BETWEEN 1 AND 5 OR rating IS NULL)
);

CREATE TABLE IF NOT EXISTS site_visits (
    visit_id        INTEGER PRIMARY KEY,
    pilgrim_id      INTEGER NOT NULL REFERENCES pilgrims(pilgrim_id),
    site_id         INTEGER NOT NULL REFERENCES sites(site_id),
    waiting_minutes REAL
);

-- ---------------------------------------------------------------------
-- منطق التنظيف في SQL (نفس القواعد المطبقة في بايثون):
-- 1) إزالة المسافات الزائدة وتوحيد حالة الأحرف للقيم الفئوية
-- 2) حذف الصفوف المكررة بالكامل مع الإبقاء على نسخة واحدة
-- 3) القيم المفقودة تبقى NULL دون اختلاق بدائل
-- ---------------------------------------------------------------------
UPDATE pilgrims SET gender = CASE LOWER(TRIM(gender))
    WHEN 'male' THEN 'Male' WHEN 'female' THEN 'Female' ELSE gender END
WHERE gender IS NOT NULL;

UPDATE pilgrims SET arrival_mode = CASE LOWER(TRIM(arrival_mode))
    WHEN 'air' THEN 'Air' WHEN 'land' THEN 'Land' WHEN 'sea' THEN 'Sea'
    ELSE arrival_mode END
WHERE arrival_mode IS NOT NULL;

UPDATE accommodation SET accommodation_type = CASE LOWER(TRIM(accommodation_type))
    WHEN 'hotel' THEN 'Hotel' WHEN 'apartment' THEN 'Apartment'
    WHEN 'group lodging' THEN 'Group Lodging' ELSE accommodation_type END
WHERE accommodation_type IS NOT NULL;

UPDATE services SET service_type = CASE LOWER(TRIM(service_type))
    WHEN 'transport' THEN 'Transport' WHEN 'food' THEN 'Food'
    WHEN 'information' THEN 'Information'
    WHEN 'health assistance' THEN 'Health Assistance' ELSE service_type END
WHERE service_type IS NOT NULL;

-- حذف التكرارات المطابقة (في البيانات الخام كانت 336/336/200/1004 صفًا)
DELETE FROM pilgrims WHERE rowid NOT IN
    (SELECT MIN(rowid) FROM pilgrims
     GROUP BY pilgrim_id, country_id, season_id, age, gender, arrival_mode, stay_days);
DELETE FROM accommodation WHERE rowid NOT IN
    (SELECT MIN(rowid) FROM accommodation
     GROUP BY booking_id, pilgrim_id, accommodation_type, nights);
DELETE FROM services WHERE rowid NOT IN
    (SELECT MIN(rowid) FROM services
     GROUP BY service_id, pilgrim_id, service_type, rating);
DELETE FROM site_visits WHERE rowid NOT IN
    (SELECT MIN(rowid) FROM site_visits
     GROUP BY visit_id, pilgrim_id, site_id, waiting_minutes);

CREATE INDEX IF NOT EXISTS idx_pilgrims_country ON pilgrims(country_id);
CREATE INDEX IF NOT EXISTS idx_pilgrims_season  ON pilgrims(season_id);
CREATE INDEX IF NOT EXISTS idx_acc_pilgrim      ON accommodation(pilgrim_id);
CREATE INDEX IF NOT EXISTS idx_svc_pilgrim      ON services(pilgrim_id);
CREATE INDEX IF NOT EXISTS idx_vis_pilgrim      ON site_visits(pilgrim_id);
CREATE INDEX IF NOT EXISTS idx_vis_site         ON site_visits(site_id);

-- عرض مُثرى يجمع الحاج مع دولته وموسمه لتسهيل التحليل
CREATE VIEW IF NOT EXISTS v_pilgrims AS
SELECT p.*, c.country_name, s.year, s.pilgrimage_type
FROM pilgrims p
JOIN countries c ON c.country_id = p.country_id
JOIN seasons   s ON s.season_id  = p.season_id;
