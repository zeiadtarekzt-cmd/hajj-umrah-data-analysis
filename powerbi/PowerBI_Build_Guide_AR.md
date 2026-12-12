# دليل بناء لوحة Power BI — الحج والعمرة

# دليل بناء لوحة Power BI

**لوحة متابعة الحج والعمرة — خطوات عملية في Power BI Desktop**

الملف الجاهز موجود في هذا المجلد باسم Hajj_Umrah_Dashboard.pbix — افتحه مباشرة في Power BI Desktop. وهذا الدليل مرجع إضافي يشرح كيف تعيد بناء اللوحة في دقائق من الملفات الجاهزة في مجلد PowerBI: جداول النموذج بصيغة CSV، ومقاييس DAX، وخطوات Power Query، وصور تصميم الصفحات الأربع بالأرقام الحقيقية.


## 1) استيراد الجداول

- افتح Power BI Desktop واختر Get Data ثم Text/CSV.
- استورد الملفات السبعة: DimCountry وDimSeason وDimSite وFactPilgrims وFactAccommodation وFactServices وFactSiteVisits.
- في نافذة المعاينة تأكد أن الترميز UTF-8 وأن أسماء الأعمدة ظهرت في الصف الأول، ثم اختر Load.
- من Data view تأكد من الأنواع: المعرفات والسنة ومدة الإقامة والليالي أرقام صحيحة، والعمر والتقييم وزمن الانتظار أرقام عشرية.

## 2) العلاقات بين الجداول

من Model view أنشئ العلاقات التالية، وكلها من نوع واحد إلى كثير وباتجاه ترشيح واحد من البعد إلى الحقيقة:

| من | إلى | مفتاح الربط |
|---|---|---|
| DimCountry | FactPilgrims | CountryID |
| DimSeason | FactPilgrims | SeasonID |
| FactPilgrims | FactAccommodation | PilgrimID |
| FactPilgrims | FactServices | PilgrimID |
| FactPilgrims | FactSiteVisits | PilgrimID |
| DimSite | FactSiteVisits | SiteID |

![نموذج البيانات والعلاقات](model_diagram.png)


## 3) مقاييس DAX

افتح ملف DAX_Measures.dax وانسخ كل مقياس على حدة من Modeling ثم New Measure. أهم المقاييس: Total Pilgrims وHajj Pilgrims وUmrah Pilgrims وAvg Age وAvg Stay Days وAvg Rating وRating Coverage % وAvg Waiting Minutes وVisits Over 3h Share %. اضبط تنسيق مقاييس النسب على Percentage ومقاييس المتوسطات على رقمين عشريين.


## 4) صفحات اللوحة


### الصفحة الأولى: نظرة عامة

- بطاقات KPI: Total Pilgrims وHajj Pilgrims وUmrah Pilgrims وAvg Rating.
- رسم أعمدة أفقية: DimCountry[Country] مع Total Pilgrims مرتبًا تنازليًا.
- رسم أعمدة مجمعة: DimSeason[Year] مع Total Pilgrims وLegend هو PilgrimageType.
- مرشحات Slicers: السنة ونوع المناسك والدولة.
![تصميم صفحة النظرة العامة](dashboard_1_overview.png)


### الصفحة الثانية: الحجاج والمعتمرون

- بطاقات: Avg Age وPilgrims 60+ Share % وAvg Stay Days.
- رسم توزيع الأعمار من FactPilgrims[Age]، ورسم دائري للنوع Gender، وأعمدة لوسيلة الوصول ArrivalMode.
- مقارنة مدة الإقامة بين الحج والعمرة بمقياسي Avg Stay Hajj وAvg Stay Umrah.
![تصميم صفحة الحجاج والمعتمرين](dashboard_2_pilgrims.png)


### الصفحة الثالثة: السكن والخدمات

- أعمدة أفقية لأنواع السكن AccommodationType مع Total Bookings، وبطاقة Avg Nights.
- أعمدة لمتوسط التقييم Avg Rating حسب ServiceType مع خط هدف عند 4.
- بطاقات: Service Coverage % وLow Ratings (1-2) Share %.
![تصميم صفحة السكن والخدمات](dashboard_3_accommodation_services.png)


### الصفحة الرابعة: المواقع والانتظار

- أعمدة أفقية لزيارات المواقع DimSite[SiteAR] مع Total Site Visits.
- أعمدة لمتوسط الانتظار Avg Waiting Minutes حسب الموقع.
- بطاقات: Median Waiting Minutes وVisits Over 3h Share %.
![تصميم صفحة المواقع والانتظار](dashboard_4_sites_waiting.png)


## 5) التنسيق

- الألوان: أخضر مزرق أساسي 0E6B5C وذهبي C49A3C وخلفية فاتحة F4F1E9.
- عناوين عربية واضحة لكل رسم، وتسميات بيانات ظاهرة، وترتيب تنازلي في رسوم الأعمدة.
- ثبّت المرشحات أعلى كل صفحة، وفعّل التفاعل بين الرسوم من Format ثم Edit interactions.

## 6) التحقق من الأرقام

بعد البناء قارن البطاقات بهذه القيم المرجعية من البيانات المنظّفة: إجمالي الحجاج والمعتمرين 42,000، الحج 20,894، العمرة 21,106، متوسط العمر 48.96، متوسط الإقامة 14.46 يوم، متوسط التقييم 3.006، زيارات المواقع 125,576، متوسط الانتظار 127.16 دقيقة. أي اختلاف يعني غالبًا علاقة مفقودة أو مرشحًا نشطًا.

ملحوظة صريحة: ملف Hajj_Umrah_Dashboard.pbix الجاهز مُسلَّم في هذا المجلد (7 جداول، 6 علاقات، 29 مقياس DAX، 4 صفحات). تم التحقق منه بإعادة فتحه وفحص جداوله وعلاقاته ومقاييسه وصفحاته، لكنه لم يُفتح داخل Power BI Desktop نفسه في بيئة إعداد المشروع؛ فإذا ظهرت أي رسالة عند فتحه، صوّرها وأرسلها ليتم إصلاحها. وجداول النموذج والمقاييس وخطوات الاستيراد وصور التصميم وهذا الدليل موجودة أيضًا لمن أراد إعادة البناء يدويًا.
