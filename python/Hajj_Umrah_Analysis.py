"""تحليل بيانات الحج والعمرة باستخدام بايثون — نسخة سكربت من الدفتر.
Hajj & Umrah analysis with Python (pandas/matplotlib/seaborn).
Run from the output folder:  python Hajj_Umrah_Analysis.py
"""
import matplotlib
matplotlib.use("Agg")

# # تحليل بيانات الحج والعمرة باستخدام بايثون
# ## Hajj and Umrah Data Analysis with Python (pandas / matplotlib / seaborn)
#
# يغطي هذا الدفتر: تحميل البيانات، وفحص جودتها (Profiling)، وخطوات التنظيف،
# والتحليل الاستكشافي (EDA) مع الرسوم، وأهم النتائج.
# البيانات: `Hajj_Umrah_Students.xlsx` — 7 جداول عن مواسم الحج والعمرة 2022-2026.

import warnings
warnings.filterwarnings("ignore")
from pathlib import Path
import numpy as np
import pandas as pd
import matplotlib.pyplot as plt
import seaborn as sns

sns.set_theme(style="whitegrid", palette=["#0E6B5C", "#C49A3C", "#3E92CC", "#B65D3A"])
plt.rcParams["figure.dpi"] = 120
pd.set_option("display.max_columns", 20)

# مسار البيانات: يعمل من مجلد output أو من مجلد المشروع
candidates = [Path("../data/Hajj_Umrah_Students.xlsx"),
              Path("data/Hajj_Umrah_Students.xlsx"),
              Path("Hajj_Umrah_Students.xlsx")]
SRC = next(p for p in candidates if p.exists())
print("Source:", SRC)

# ## 1) تحميل البيانات وفحصها الأولي

raw = {s: pd.read_excel(SRC, sheet_name=s) for s in pd.ExcelFile(SRC).sheet_names}
summary = pd.DataFrame({
    "rows": {s: len(d) for s, d in raw.items()},
    "cols": {s: d.shape[1] for s, d in raw.items()},
    "exact_duplicates": {s: int(d.duplicated().sum()) for s, d in raw.items()},
    "missing_cells": {s: int(d.isna().sum().sum()) for s, d in raw.items()},
})
summary

# القيم المفقودة لكل عمود
for name, df in raw.items():
    miss = df.isna().sum()
    if miss.sum():
        print(name, "->", miss[miss > 0].to_dict())

# صور كتابة القيم الفئوية قبل التوحيد (مسافات وحالة أحرف مختلفة)
for name, col in [("Pilgrims", "gender"), ("Pilgrims", "arrival_mode"),
                  ("Accommodation", "accommodation_type"), ("Services", "service_type")]:
    print(name, col, ":", sorted(raw[name][col].dropna().unique().tolist()))

# ## 2) التنظيف
# القواعد: (1) إزالة المسافات الزائدة وتوحيد حالة الأحرف إلى صيغة قياسية،
# (2) حذف الصفوف المكررة بالكامل، (3) إبقاء القيم المفقودة كما هي دون اختلاق
# بدائل (تُستبعد فقط من حسابات عمودها)، (4) فحص المدى والقيم الشاذة والعلاقات.

CANON = {
    "gender": {"male": "Male", "female": "Female"},
    "arrival_mode": {"air": "Air", "land": "Land", "sea": "Sea"},
    "accommodation_type": {"hotel": "Hotel", "apartment": "Apartment",
                           "group lodging": "Group Lodging"},
    "service_type": {"transport": "Transport", "food": "Food",
                     "information": "Information",
                     "health assistance": "Health Assistance"},
}

clean = {}
for name, df0 in raw.items():
    df = df0.copy()
    for col in df.select_dtypes(include="object").columns:
        s = df[col].astype("string").str.strip().str.replace(r"\s+", " ", regex=True)
        if col in CANON:
            s = s.str.lower().map(CANON[col]).astype("string").where(df[col].notna(), pd.NA)
        df[col] = s.astype(object).where(s.notna(), np.nan)
    before = len(df)
    df = df.drop_duplicates().reset_index(drop=True)
    clean[name] = df
    print(f"{name}: {before} -> {len(df)} rows (removed {before - len(df)} duplicates)")

p, acc, svc, vis = clean["Pilgrims"], clean["Accommodation"], clean["Services"], clean["Site_Visits"]
pp = p.merge(clean["Countries"], on="country_id").merge(clean["Seasons"], on="season_id")
print("Missing after cleaning:")
for name, df in clean.items():
    miss = df.isna().sum()
    if miss.sum():
        print(" ", name, miss[miss > 0].to_dict())

# فحص العلاقات بين الجداول والقيم الرقمية
print("FK pilgrims->countries :", p.country_id.isin(clean["Countries"].country_id).all())
print("FK pilgrims->seasons   :", p.season_id.isin(clean["Seasons"].season_id).all())
print("FK services->pilgrims  :", svc.pilgrim_id.isin(p.pilgrim_id).all())
print("FK visits->sites       :", vis.site_id.isin(clean["Sites"].site_id).all())
print("Sites with zero visits :",
      clean["Sites"].loc[~clean["Sites"].site_id.isin(vis.site_id), "site_en"].tolist())
clean["Pilgrims"][["age", "stay_days"]].describe().round(2)

# ## 3) التحليل الاستكشافي — الحجاج والمعتمرون

by_country = (pp.groupby("country_name").size().rename("pilgrims")
                .sort_values(ascending=False).to_frame())
by_country["share_%"] = (100 * by_country.pilgrims / len(pp)).round(2)
by_country

fig, axes = plt.subplots(1, 2, figsize=(13, 5))
by_country.pilgrims.iloc[::-1].plot.barh(ax=axes[0], color="#0E6B5C")
axes[0].set_title("Pilgrims by country"); axes[0].set_xlabel("Pilgrims")
pivot = pp.pivot_table(index="year", columns="pilgrimage_type",
                       values="pilgrim_id", aggfunc="count")
pivot.plot.bar(ax=axes[1], color=["#0E6B5C", "#C49A3C"])
axes[1].set_title("Hajj vs Umrah by year"); axes[1].set_ylabel("Pilgrims")
plt.tight_layout(); plt.show()
pivot

fig, axes = plt.subplots(1, 3, figsize=(14, 4.2))
sns.histplot(p.age.dropna(), bins=16, ax=axes[0], color="#0E6B5C")
axes[0].set_title("Age distribution")
p.gender.value_counts().plot.pie(ax=axes[1], autopct="%1.1f%%",
                                 colors=["#0E6B5C", "#C49A3C"], ylabel="")
axes[1].set_title("Gender")
p.arrival_mode.value_counts().plot.bar(ax=axes[2], color="#3E92CC")
axes[2].set_title("Arrival mode"); axes[2].tick_params(axis="x", rotation=0)
plt.tight_layout(); plt.show()
print("Avg age:", round(p.age.mean(), 2), "| 60+ share:",
      round(100 * (p.age >= 60).mean(), 2), "%")

# مدة الإقامة: الحج مقابل العمرة
fig, ax = plt.subplots(figsize=(10, 4.5))
for t, color in [("Hajj", "#0E6B5C"), ("Umrah", "#C49A3C")]:
    sns.histplot(pp.loc[pp.pilgrimage_type == t, "stay_days"], bins=14,
                 ax=ax, color=color, alpha=0.75, label=t)
ax.legend(); ax.set_title("Stay days: Hajj vs Umrah"); ax.set_xlabel("Stay days")
plt.tight_layout(); plt.show()
pp.groupby("pilgrimage_type").stay_days.agg(["count", "mean", "median", "min", "max"]).round(2)

# ## 4) السكن والخدمات

acc_summary = (acc.groupby("accommodation_type")
                 .agg(bookings=("booking_id", "count"), avg_nights=("nights", "mean"))
                 .sort_values("bookings", ascending=False))
acc_summary["share_%"] = (100 * acc_summary.bookings / acc_summary.bookings.sum()).round(2)
fig, axes = plt.subplots(1, 2, figsize=(12, 4.5))
acc_summary.bookings.plot.barh(ax=axes[0], color="#0E6B5C")
axes[0].set_title("Bookings by accommodation type")
acc_summary.avg_nights.plot.bar(ax=axes[1], color="#C49A3C")
axes[1].set_title("Average nights"); axes[1].tick_params(axis="x", rotation=0)
plt.tight_layout(); plt.show()
acc_summary.round(2)

# السكن الجماعي يظهر في الحج فقط
pa = pp.merge(acc, on="pilgrim_id")
pd.crosstab(pa.pilgrimage_type, pa.accommodation_type, normalize="index").round(3) * 100

svc_summary = (svc.groupby("service_type")
                 .agg(records=("service_id", "count"), rated=("rating", "count"),
                      avg_rating=("rating", "mean"))
                 .sort_values("avg_rating", ascending=False))
svc_summary["coverage_%"] = (100 * svc_summary.rated / svc_summary.records).round(2)
fig, axes = plt.subplots(1, 2, figsize=(12, 4.5))
svc_summary.avg_rating.plot.barh(ax=axes[0], color="#0E6B5C", xlim=(0, 5))
axes[0].set_title("Average rating by service (out of 5)")
svc.rating.value_counts().sort_index().plot.bar(ax=axes[1], color="#C49A3C")
axes[1].set_title("Rating distribution"); axes[1].tick_params(axis="x", rotation=0)
plt.tight_layout(); plt.show()
svc_summary.round(3)

# ## 5) زيارات المواقع وأزمنة الانتظار

pv = vis.merge(clean["Sites"], on="site_id")
site_summary = (pv.groupby(["site_en", "site_ar"])
                  .agg(visits=("visit_id", "count"),
                       avg_wait=("waiting_minutes", "mean"),
                       median_wait=("waiting_minutes", "median"))
                  .sort_values("visits", ascending=False))
fig, axes = plt.subplots(1, 2, figsize=(13, 4.8))
site_summary.reset_index().set_index("site_en").visits.plot.barh(ax=axes[0], color="#0E6B5C")
axes[0].set_title("Visits by site")
sns.histplot(vis.waiting_minutes.dropna(), bins=16, ax=axes[1], color="#3E92CC")
axes[1].axvline(vis.waiting_minutes.mean(), color="#B65D3A", ls="--",
                label=f"Mean {vis.waiting_minutes.mean():.0f} min")
axes[1].legend(); axes[1].set_title("Waiting minutes distribution")
plt.tight_layout(); plt.show()
site_summary.round(2)

print(f"Total pilgrims : {len(p):,}")
print(f"Hajj / Umrah   : {(pp.pilgrimage_type=='Hajj').sum():,} / {(pp.pilgrimage_type=='Umrah').sum():,}")
print(f"Avg age        : {p.age.mean():.2f}")
print(f"Avg stay days  : {p.stay_days.mean():.2f}")
print(f"Avg rating     : {svc.rating.mean():.3f} / 5")
print(f"Avg waiting    : {vis.waiting_minutes.mean():.2f} minutes")
print(f"Visits > 3h    : {100 * (vis.waiting_minutes > 180).mean():.2f}% of measured visits")

# ## أهم النتائج
#
# - إجمالي الحجاج والمعتمرين بعد التنظيف **42,000**: الحج 20,894 (49.7%) والعمرة 21,106 (50.3%).
# - أكبر ثلاث دول: إندونيسيا (6,194، 14.7%)، السعودية (5,926، 14.1%)، باكستان (5,171، 12.3%).
# - متوسط العمر 49.0 سنة، ونسبة من هم 60 سنة فأكثر 32.7%.
# - الوصول الجوي هو الغالب (86.0% ممن عُرفت وسيلة وصولهم).
# - مدة إقامة الحج أطول بكثير: متوسط 20.5 يوم مقابل 8.5 يوم للعمرة.
# - السكن الجماعي يظهر في الحج فقط، ومتوسط لياليه الأعلى لأنه مرتبط بإقامة الحج الطويلة.
# - متوسط تقييم الخدمات 3.01 من 5 فقط، والفروق بين أنواع الخدمات ضئيلة جدًا؛ المشكلة عامة لا تخص خدمة بعينها.
# - متوسط زمن الانتظار في المواقع 127 دقيقة (أكثر من ساعتين)، و26.1% من الزيارات المقاسة تجاوزت 3 ساعات.
# - موقع الكعبة موجود في جدول المواقع لكن بلا زيارات مسجلة؛ يجب التحقق من تسجيل بياناته قبل أي قرار تشغيلي.

# ## حدود التحليل
# - البيانات تبدو تدريبية/محاكاة: تقييمات الخدمات وأزمنة الانتظار شبه ثابتة عبر
#   الفئات والسنوات، فلا يصح تعميمها على الواقع دون مصدر رسمي.
# - القيم المفقودة قليلة (أقل من 1% في كل عمود) وتُركت دون تعويض.
# - لا توجد زيارات مسجلة للكعبة رغم وجودها في جدول المواقع.
# - لا توجد بيانات عن التكلفة أو الجنسية التفصيلية أو حالة الصحة، فالتوصيات
#   التشغيلية محدودة بما هو متاح.
