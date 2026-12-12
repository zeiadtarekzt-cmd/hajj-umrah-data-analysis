-- =====================================================================
-- مشروع تحليل بيانات الحج والعمرة
-- 02_analysis_queries.sql — 20 سؤالًا تحليليًا بلغة SQL
-- يُشغَّل على قاعدة البيانات hajj_umrah.db
-- =====================================================================

-- Q01: إجمالي الحجاج والمعتمرين حسب نوع المناسك ونسبتهم
SELECT pilgrimage_type,
       COUNT(*) AS pilgrims,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS share_pct,
       ROUND(AVG(age), 2) AS avg_age,
       ROUND(AVG(stay_days), 2) AS avg_stay_days
FROM v_pilgrims
GROUP BY pilgrimage_type
ORDER BY pilgrims DESC;

-- Q02: عدد الحجاج والمعتمرين حسب الدولة مع الترتيب والنسبة التراكمية
SELECT c.country_name,
       COUNT(*) AS pilgrims,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS share_pct,
       RANK() OVER (ORDER BY COUNT(*) DESC) AS country_rank,
       ROUND(100.0 * SUM(COUNT(*)) OVER (ORDER BY COUNT(*) DESC)
             / SUM(COUNT(*)) OVER (), 2) AS cumulative_share_pct
FROM pilgrims p JOIN countries c ON c.country_id = p.country_id
GROUP BY c.country_name
ORDER BY pilgrims DESC;

-- Q03: أعداد الحج والعمرة حسب السنة من 2022 إلى 2026
SELECT year, pilgrimage_type, COUNT(*) AS pilgrims,
       ROUND(AVG(stay_days), 2) AS avg_stay_days
FROM v_pilgrims
GROUP BY year, pilgrimage_type
ORDER BY year, pilgrimage_type;

-- Q04: النمو السنوي في إجمالي الأعداد باستخدام دالة LAG
WITH yearly AS (
    SELECT year, COUNT(*) AS pilgrims FROM v_pilgrims GROUP BY year
)
SELECT year, pilgrims,
       pilgrims - LAG(pilgrims) OVER (ORDER BY year) AS change_vs_prev_year,
       ROUND(100.0 * (pilgrims - LAG(pilgrims) OVER (ORDER BY year))
             / LAG(pilgrims) OVER (ORDER BY year), 2) AS growth_pct
FROM yearly ORDER BY year;

-- Q05: التوزيع حسب النوع (مع إظهار القيم المفقودة)
SELECT COALESCE(gender, 'Missing') AS gender,
       COUNT(*) AS pilgrims,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS share_pct
FROM pilgrims GROUP BY gender ORDER BY pilgrims DESC;

-- Q06: التوزيع حسب الفئات العمرية
WITH bands AS (
    SELECT CASE WHEN age < 30 THEN '18-29' WHEN age < 40 THEN '30-39'
                WHEN age < 50 THEN '40-49' WHEN age < 60 THEN '50-59'
                WHEN age < 70 THEN '60-69' ELSE '70-80' END AS age_band
    FROM pilgrims WHERE age IS NOT NULL
)
SELECT age_band, COUNT(*) AS pilgrims,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS share_pct
FROM bands GROUP BY age_band ORDER BY age_band;

-- Q07: وسائل الوصول ونسبها
SELECT COALESCE(arrival_mode, 'Missing') AS arrival_mode,
       COUNT(*) AS pilgrims,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS share_pct
FROM pilgrims GROUP BY arrival_mode ORDER BY pilgrims DESC;

-- Q08: مدة الإقامة حسب نوع المناسك: المتوسط والأدنى والأقصى
SELECT pilgrimage_type, COUNT(*) AS pilgrims,
       ROUND(AVG(stay_days), 2) AS avg_stay_days,
       MIN(stay_days) AS min_stay, MAX(stay_days) AS max_stay
FROM v_pilgrims GROUP BY pilgrimage_type ORDER BY avg_stay_days DESC;

-- Q09: الدول التي يتجاوز عدد حجاجها متوسط الدول
SELECT c.country_name, COUNT(*) AS pilgrims
FROM pilgrims p JOIN countries c ON c.country_id = p.country_id
GROUP BY c.country_name
HAVING COUNT(*) > (SELECT AVG(cnt) FROM (
    SELECT COUNT(*) AS cnt FROM pilgrims GROUP BY country_id))
ORDER BY pilgrims DESC;

-- Q10: أنواع السكن: الحصة ومتوسط الليالي
SELECT COALESCE(accommodation_type, 'Missing') AS accommodation_type,
       COUNT(*) AS bookings,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS share_pct,
       ROUND(AVG(nights), 2) AS avg_nights,
       MIN(nights) AS min_nights, MAX(nights) AS max_nights
FROM accommodation GROUP BY accommodation_type ORDER BY bookings DESC;

-- Q11: أنواع السكن حسب الحج والعمرة
SELECT v.pilgrimage_type, a.accommodation_type,
       COUNT(*) AS bookings,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY v.pilgrimage_type), 2)
           AS share_within_type_pct,
       ROUND(AVG(a.nights), 2) AS avg_nights
FROM accommodation a JOIN v_pilgrims v ON v.pilgrim_id = a.pilgrim_id
WHERE a.accommodation_type IS NOT NULL
GROUP BY v.pilgrimage_type, a.accommodation_type
ORDER BY v.pilgrimage_type, bookings DESC;

-- Q12: تقييم الخدمات حسب النوع مع نسبة تغطية التقييم
SELECT COALESCE(service_type, 'Missing') AS service_type,
       COUNT(*) AS records,
       COUNT(rating) AS rated_records,
       ROUND(100.0 * COUNT(rating) / COUNT(*), 2) AS rating_coverage_pct,
       ROUND(AVG(rating), 3) AS avg_rating
FROM services GROUP BY service_type ORDER BY avg_rating DESC;

-- Q13: توزيع درجات التقييم من 1 إلى 5
SELECT rating, COUNT(*) AS records,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS share_pct
FROM services WHERE rating IS NOT NULL
GROUP BY rating ORDER BY rating;

-- Q14: ترتيب الخدمات من الأعلى إلى الأقل تقييمًا
SELECT service_type, ROUND(AVG(rating), 3) AS avg_rating,
       RANK() OVER (ORDER BY AVG(rating) DESC) AS rating_rank,
       COUNT(*) AS records
FROM services WHERE service_type IS NOT NULL
GROUP BY service_type ORDER BY avg_rating DESC;

-- Q15: تغطية الخدمات: نسبة الحجاج الذين لديهم سجل خدمة حسب النوع
SELECT v.pilgrimage_type,
       COUNT(DISTINCT v.pilgrim_id) AS pilgrims,
       COUNT(DISTINCT s.pilgrim_id) AS pilgrims_with_service,
       ROUND(100.0 * COUNT(DISTINCT s.pilgrim_id)
             / COUNT(DISTINCT v.pilgrim_id), 2) AS coverage_pct
FROM v_pilgrims v LEFT JOIN services s ON s.pilgrim_id = v.pilgrim_id
GROUP BY v.pilgrimage_type ORDER BY coverage_pct DESC;

-- Q16: زيارات المواقع ومتوسط الانتظار (يشمل الكعبة بصفر زيارات)
SELECT st.site_en, st.site_ar, st.scope,
       COUNT(sv.visit_id) AS visits,
       ROUND(AVG(sv.waiting_minutes), 2) AS avg_waiting_minutes,
       MIN(sv.waiting_minutes) AS min_waiting,
       MAX(sv.waiting_minutes) AS max_waiting
FROM sites st LEFT JOIN site_visits sv ON sv.site_id = st.site_id
GROUP BY st.site_id, st.site_en, st.site_ar, st.scope
ORDER BY visits DESC;

-- Q17: نسبة الزيارات التي تجاوز انتظارها 3 ساعات حسب الموقع
SELECT st.site_en, COUNT(sv.waiting_minutes) AS measured_visits,
       SUM(CASE WHEN sv.waiting_minutes > 180 THEN 1 ELSE 0 END) AS over_3h_visits,
       ROUND(100.0 * SUM(CASE WHEN sv.waiting_minutes > 180 THEN 1 ELSE 0 END)
             / COUNT(sv.waiting_minutes), 2) AS over_3h_pct
FROM sites st JOIN site_visits sv ON sv.site_id = st.site_id
GROUP BY st.site_en ORDER BY over_3h_pct DESC;

-- Q18: زمن الانتظار حسب نوع المناسك
SELECT v.pilgrimage_type, COUNT(*) AS visits,
       ROUND(AVG(sv.waiting_minutes), 2) AS avg_waiting_minutes,
       COUNT(sv.waiting_minutes) AS measured_visits
FROM site_visits sv JOIN v_pilgrims v ON v.pilgrim_id = sv.pilgrim_id
GROUP BY v.pilgrimage_type ORDER BY avg_waiting_minutes DESC;

-- Q19: ملخص مقارن شامل: الحج مقابل العمرة
WITH base AS (
    SELECT pilgrimage_type, COUNT(*) AS pilgrims,
           AVG(age) AS avg_age, AVG(stay_days) AS avg_stay
    FROM v_pilgrims GROUP BY pilgrimage_type
),
vis AS (
    SELECT v.pilgrimage_type, COUNT(*) AS visits,
           AVG(sv.waiting_minutes) AS avg_wait
    FROM site_visits sv JOIN v_pilgrims v ON v.pilgrim_id = sv.pilgrim_id
    GROUP BY v.pilgrimage_type
)
SELECT b.pilgrimage_type, b.pilgrims,
       ROUND(b.avg_age, 2) AS avg_age,
       ROUND(b.avg_stay, 2) AS avg_stay_days,
       vis.visits,
       ROUND(1.0 * vis.visits / b.pilgrims, 2) AS visits_per_pilgrim,
       ROUND(vis.avg_wait, 2) AS avg_waiting_minutes
FROM base b JOIN vis ON vis.pilgrimage_type = b.pilgrimage_type
ORDER BY b.pilgrims DESC;

-- Q20: فحص جودة البيانات: القيم المفقودة في الأعمدة الأساسية
SELECT 'pilgrims.age' AS column_name, SUM(age IS NULL) AS missing_values FROM pilgrims
UNION ALL SELECT 'pilgrims.gender', SUM(gender IS NULL) FROM pilgrims
UNION ALL SELECT 'pilgrims.arrival_mode', SUM(arrival_mode IS NULL) FROM pilgrims
UNION ALL SELECT 'accommodation.accommodation_type',
       SUM(accommodation_type IS NULL) FROM accommodation
UNION ALL SELECT 'services.service_type', SUM(service_type IS NULL) FROM services
UNION ALL SELECT 'services.rating', SUM(rating IS NULL) FROM services
UNION ALL SELECT 'site_visits.waiting_minutes',
       SUM(waiting_minutes IS NULL) FROM site_visits
ORDER BY missing_values DESC;
