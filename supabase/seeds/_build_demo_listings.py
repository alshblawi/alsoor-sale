#!/usr/bin/env python3
"""Writes supabase/seeds/demo_listings.sql. Not part of deployment."""

import json
from pathlib import Path

AREAS = [
    ("capital", "Sharq", "شرق", "Capital", "العاصمة"),
    ("hawalli", "Salmiya", "السالمية", "Hawalli", "حولي"),
    ("farwaniya", "Khaitan", "خيطان", "Farwaniya", "الفروانية"),
    ("ahmadi", "Fahaheel", "الفحيحيل", "Ahmadi", "الأحمدي"),
    ("jahra", "Jahra", "الجهراء", "Jahra", "الجهراء"),
    ("mubarak-al-kabeer", "Sabah Al Salem", "صباح السالم", "Mubarak Al-Kabeer", "مبارك الكبير"),
    ("capital", "Bneid Al Gar", "بنيد القار", "Capital", "العاصمة"),
    ("hawalli", "Bayan", "بيان", "Hawalli", "حولي"),
    ("farwaniya", "Jleeb Al-Shuyoukh", "جليب الشيوخ", "Farwaniya", "الفروانية"),
    ("ahmadi", "Mangaf", "المنقف", "Ahmadi", "الأحمدي"),
]

SLUGS = """
vehicles-cars vehicles-motorcycles vehicles-trucks vehicles-boats vehicles-parts
real-estate-apartments real-estate-villas real-estate-land real-estate-offices real-estate-chalets
electronics-phones electronics-computers electronics-tvs electronics-cameras electronics-gaming
contracting-construction contracting-finishing contracting-electrical contracting-plumbing contracting-materials
services-maintenance services-cleaning services-moving services-events services-other
camping-tents camping-grills camping-outdoor camping-gear
sports-fitness sports-bicycles sports-teams sports-water
animals-cats animals-dogs animals-birds animals-livestock animals-supplies
fashion-clothing fashion-shoes fashion-bags fashion-kids fashion-accessories
gifts-flowers gifts-occasions gifts-personalized gifts-sets
furniture-living furniture-bedroom furniture-dining furniture-office furniture-outdoor
jobs-full-time jobs-part-time jobs-freelance jobs-remote
education-tutoring education-courses education-books education-supplies
miscellaneous-collectibles miscellaneous-tools miscellaneous-free miscellaneous-other
""".split()


def q(value):
    return "'" + str(value).replace("'", "''") + "'"


def row(slug, n, en, ar, price, condition, spec_en, spec_ar, attrs, negotiable):
    city, area_en, area_ar, gov_en, gov_ar = AREAS[n - 1]
    title = f"DEMO | {en} | {ar}"
    if len(title) > 120:
        raise SystemExit(f"title too long ({len(title)}): {title}")
    return (
        f"({q(slug)}, {n}, {q(en)}, {q(ar)}, {q(spec_en)}, {q(spec_ar)}, "
        f"{price:.3f}, {q(condition)}, {q(city)}, {q(area_en)}, {q(area_ar)}, "
        f"{q(gov_en)}, {q(gov_ar)}, {q(json.dumps(attrs, ensure_ascii=False))}::jsonb, "
        f"{'true' if negotiable else 'false'})"
    )


def add(out, slug, items):
    if len(items) != 10:
        raise SystemExit(f"{slug} has {len(items)} items")
    for n, item in enumerate(items, 1):
        en, ar, price, condition, spec_en, spec_ar, attrs = item[:7]
        negotiable = item[7] if len(item) > 7 else condition not in ("not_applicable",) and price > 0
        if slug.startswith("jobs-") or slug == "miscellaneous-free":
            negotiable = False
        out.append(row(slug, n, en, ar, price, condition, spec_en, spec_ar, attrs, negotiable))


V = lambda make, model, year, km, fuel="petrol", gear="automatic": (
    {
        "make": make,
        "model": model,
        "year": year,
        "mileage_km": km,
        "transmission": gear,
        "fuel_type": fuel,
    }
)

RE = lambda purpose, kind, beds, baths, area, furnished: (
    {
        "listing_purpose": purpose,
        "property_type": kind,
        "bedrooms": beds,
        "bathrooms": baths,
        "area_sqm": area,
        "furnished": furnished,
    }
)

catalog = {}

catalog["vehicles-cars"] = [
    ("2019 Toyota Camry", "تويوتا كامري 2019", 4850, "used", "Automatic petrol sedan, 78,000 km, silver, Kuwait agency service.", "سيدان بنزين أوتوماتيك، 78000 كم، فضي، صيانة الوكالة.", V("Toyota", "Camry", 2019, 78000)),
    ("2016 Nissan Patrol", "نيسان باترول 2016", 8900, "used", "Platinum V8, 142,000 km, beige interior, full option.", "بلاتينوم 8 سلندر، 142000 كم، داخلي بيج، فل.", V("Nissan", "Patrol", 2016, 142000, "petrol")),
    ("2021 Hyundai Elantra", "هيونداي إلنترا 2021", 3650, "used", "1.6 petrol, 41,000 km, white, one owner.", "1.6 بنزين، 41000 كم، أبيض، مالك واحد.", V("Hyundai", "Elantra", 2021, 41000)),
    ("2020 Kia Sportage", "كيا سبورتاج 2020", 5200, "used", "2.0 crossover, 63,000 km, grey, panoramic roof.", "كروس 2.0، 63000 كم، رمادي، فتحة سقف.", V("Kia", "Sportage", 2020, 63000)),
    ("2018 Honda Accord", "هوندا أكورد 2018", 4100, "used", "Sport trim, 97,000 km, black, new tyres.", "فئة سبورت، 97000 كم، أسود، إطارات جديدة.", V("Honda", "Accord", 2018, 97000)),
    ("2017 Chevrolet Tahoe", "شيفروليه تاهو 2017", 7400, "used", "LT V8, 128,000 km, white, seven seats.", "فئة LT ثمانية سلندر، 128000 كم، أبيض، سبعة مقاعد.", V("Chevrolet", "Tahoe", 2017, 128000)),
    ("2019 Lexus ES 350", "لكزس ES 350 موديل 2019", 9100, "used", "Full option, 54,000 km, pearl white, agency maintained.", "فل أوبشن، 54000 كم، أبيض لؤلؤي، صيانة الوكالة.", V("Lexus", "ES 350", 2019, 54000)),
    ("2015 Mitsubishi Pajero", "ميتسوبيشي باجيرو 2015", 4300, "used", "3.8 petrol, 156,000 km, silver, clean interior.", "3.8 بنزين، 156000 كم، فضي، داخلية نظيفة.", V("Mitsubishi", "Pajero", 2015, 156000)),
    ("2014 Toyota Land Cruiser", "تويوتا لاند كروزر 2014", 12500, "used", "GXR V8, 188,000 km, white, recently serviced.", "GXR ثمانية سلندر، 188000 كم، أبيض، صيانة حديثة.", V("Toyota", "Land Cruiser", 2014, 188000)),
    ("2022 Mazda 6", "مازدا 6 موديل 2022", 5450, "used", "2.5 petrol, 29,000 km, red, still under dealer care.", "2.5 بنزين، 29000 كم، أحمر، متابعة الوكيل.", V("Mazda", "6", 2022, 29000)),
]

catalog["vehicles-motorcycles"] = [
    ("2020 Honda CB500F", "هوندا CB500F موديل 2020", 1450, "used", "Naked bike, 18,000 km, black, two keys.", "دراجة نيكد، 18000 كم، سوداء، مفتاحان.", V("Honda", "CB500F", 2020, 18000)),
    ("2019 Yamaha MT-07", "ياماها MT-07 موديل 2019", 1850, "used", "Parallel twin, 22,400 km, grey, slip-on exhaust.", "محرك ثنائي، 22400 كم، رمادي، شكمان رياضي.", V("Yamaha", "MT-07", 2019, 22400)),
    ("2018 Kawasaki Ninja 400", "كاواساكي نينجا 400 موديل 2018", 1600, "used", "Sport fairing, 15,200 km, green, fresh chain.", "رياضية، 15200 كم، خضراء، جنزير جديد.", V("Kawasaki", "Ninja 400", 2018, 15200)),
    ("2021 Suzuki GSX-S750", "سوزوكي GSX-S750 موديل 2021", 2400, "used", "Street bike, 9,800 km, blue, service book.", "دراجة شارع، 9800 كم، زرقاء، دفتر صيانة.", V("Suzuki", "GSX-S750", 2021, 9800)),
    ("2017 Harley-Davidson Iron 883", "هارلي ديفيدسون آيرون 883 موديل 2017", 3200, "used", "Cruiser, 28,000 km, black, stage 1 air filter.", "كروزر، 28000 كم، سوداء، فلتر هواء.", V("Harley-Davidson", "Iron 883", 2017, 28000)),
    ("2022 Royal Enfield Classic 350", "رويال إنفيلد كلاسيك 350 موديل 2022", 980, "used", "Retro single, 6,400 km, maroon, weekend use.", "كلاسيكية، 6400 كم، عنابي، استخدام خفيف.", V("Royal Enfield", "Classic 350", 2022, 6400)),
    ("2016 BMW G310R", "بي إم دبليو G310R موديل 2016", 1100, "used", "City bike, 31,000 km, white, new battery.", "دراجة مدينة، 31000 كم، بيضاء، بطارية جديدة.", V("BMW", "G310R", 2016, 31000)),
    ("2019 KTM Duke 390", "KTM ديوك 390 موديل 2019", 1550, "used", "Orange, 14,700 km, quickshifter, one owner.", "برتقالي، 14700 كم، كويك شيفتر، مالك واحد.", V("KTM", "Duke 390", 2019, 14700)),
    ("2015 Honda CRF250L", "هوندا CRF250L موديل 2015", 1350, "used", "Dual sport, 19,500 km, red, knobby tyres.", "طرق ووعر، 19500 كم، حمراء، إطارات وعر.", V("Honda", "CRF250L", 2015, 19500)),
    ("2023 Yamaha R3", "ياماها R3 موديل 2023", 2100, "like_new", "Supersport, 3,200 km, blue, still like new.", "رياضية، 3200 كم، زرقاء، حالتها شبه جديدة.", V("Yamaha", "R3", 2023, 3200)),
]

catalog["vehicles-trucks"] = [
    ("2018 Isuzu NPR box truck", "إيسوزو NPR صندوق 2018", 7200, "used", "Diesel, 210,000 km, closed box, Kuwait plates.", "ديزل، 210000 كم، صندوق مغلق، لوحات كويت.", V("Isuzu", "NPR", 2018, 210000, "diesel", "manual")),
    ("2016 Mitsubishi Canter", "ميتسوبيشي كانتر 2016", 6500, "used", "3 ton diesel, 240,000 km, dropside, working fridge unit removed.", "ديزل 3 طن، 240000 كم، جوانب، بدون ثلاجة.", V("Mitsubishi", "Canter", 2016, 240000, "diesel", "manual")),
    ("2019 Hino 300", "هينو 300 موديل 2019", 9800, "used", "Wide cab diesel, 160,000 km, curtain side.", "كابينة عريضة ديزل، 160000 كم، ستارة جانبية.", V("Hino", "300", 2019, 160000, "diesel", "manual")),
    ("2014 Toyota Dyna", "تويوتا دينا 2014", 5400, "used", "Light truck, 190,000 km, white, double rear wheels.", "نقل خفيف، 190000 كم، أبيض، دبل خلف.", V("Toyota", "Dyna", 2014, 190000, "diesel", "manual")),
    ("2020 Isuzu FVR", "إيسوزو FVR موديل 2020", 14500, "used", "9 ton diesel, 120,000 km, steel flatbed.", "9 طن ديزل، 120000 كم، سطح حديد.", V("Isuzu", "FVR", 2020, 120000, "diesel", "manual")),
    ("2017 Hyundai HD65", "هيونداي HD65 موديل 2017", 6100, "used", "Diesel, 175,000 km, dry box, new clutch.", "ديزل، 175000 كم، صندوق جاف، كلتش جديد.", V("Hyundai", "HD65", 2017, 175000, "diesel", "manual")),
    ("2015 Fuso Canter", "فوسو كانتر 2015", 5800, "used", "Diesel, 230,000 km, tipper bed for light loads.", "ديزل، 230000 كم، قلاب للأحمال الخفيفة.", V("Fuso", "Canter", 2015, 230000, "diesel", "manual")),
    ("2021 Isuzu NPR refrigerated", "إيسوزو NPR مبرد 2021", 11800, "used", "Diesel, 88,000 km, Carrier unit, minus 18 capable.", "ديزل، 88000 كم، وحدة كاريير، تبريد حتى 18 تحت.", V("Isuzu", "NPR Refrigerator", 2021, 88000, "diesel", "manual")),
    ("2013 Nissan Civilian truck", "نيسان مدني نقل 2013", 4900, "used", "Diesel goods truck, 260,000 km, high roof box.", "نقل ديزل، 260000 كم، صندوق سقف عال.", V("Nissan", "Civilian", 2013, 260000, "diesel", "manual")),
    ("2019 JAC N75", "جاك N75 موديل 2019", 6900, "used", "Diesel, 140,000 km, 4 ton payload, white.", "ديزل، 140000 كم، حمولة 4 طن، أبيض.", V("JAC", "N75", 2019, 140000, "diesel", "manual")),
]

catalog["vehicles-boats"] = [
    ("2018 Gulf craft 27 ft", "قارب خليجي 27 قدم 2018", 14500, "used", "Fibreglass, Yamaha 200 outboard, 420 hours, trailer included.", "فايبر، ياماها 200، 420 ساعة، مع مقطورة.", V("Gulf Craft", "27 Open", 2018, 420)),
    ("2016 Boston Whaler 210", "بوسطن ويلر 210 موديل 2016", 18500, "used", "Centre console, Mercury 150, 610 hours, bimini.", "كونسول وسطي، ميركوري 150، 610 ساعات، مظلة.", V("Boston Whaler", "210", 2016, 610)),
    ("2020 Quicksilver 555", "كويك سيلفر 555 موديل 2020", 9800, "used", "Open boat, Mercury 115, 180 hours, fish finder.", "قارب مفتوح، ميركوري 115، 180 ساعة، سونار.", V("Quicksilver", "555", 2020, 180)),
    ("2014 traditional wooden dhow", "سنبوك خشبي 2014", 22000, "used", "12 metre wooden hull, Yanmar diesel, 900 hours, recently varnished.", "هيكل خشب 12 متر، يانمار ديزل، 900 ساعة، دهن حديث.", V("Local yard", "Dhow 12m", 2014, 900, "diesel")),
    ("2019 Bayliner Element E18", "بايلنر إليمنت E18 موديل 2019", 11200, "used", "Bowrider, MerCruiser 4.5, 260 hours, swim ladder.", "باور رايدر، ميركروزر 4.5، 260 ساعة، سلم سباحة.", V("Bayliner", "Element E18", 2019, 260)),
    ("2017 Zodiac Cadet 360", "زودياك كاديت 360 موديل 2017", 3500, "used", "Inflatable, Tohatsu 25, 140 hours, repair kit included.", "مطاط، توهاتسو 25، 140 ساعة، مع عدة إصلاح.", V("Zodiac", "Cadet 360", 2017, 140)),
    ("2021 Sea Ray SPX 190", "سي راي SPX 190 موديل 2021", 19800, "used", "Sport boat, MerCruiser 200, 95 hours, cover included.", "قارب رياضي، ميركروزر 200، 95 ساعة، مع الغطاء.", V("Sea Ray", "SPX 190", 2021, 95)),
    ("2015 fishing skiff 21 ft", "طراد صيد 21 قدم 2015", 6200, "used", "Local fibreglass, Yamaha 115, 700 hours, live well.", "فايبر محلي، ياماها 115، 700 ساعة، حوض طعم.", V("Local yard", "Skiff 21", 2015, 700)),
    ("2013 jet ski Sea-Doo GTI", "جت سكي سي دو GTI 2013", 2800, "used", "3 seats, 160 hours, trailer, recently winterised.", "3 مقاعد، 160 ساعة، مع مقطورة، صيانة موسم.", V("Sea-Doo", "GTI", 2013, 160)),
    ("2022 Yamaha FX Cruiser", "ياماها FX كروزر 2022", 8900, "like_new", "Jet ski, 40 hours, blue, cover and trailer.", "جت سكي، 40 ساعة، أزرق، غطاء ومقطورة.", V("Yamaha", "FX Cruiser", 2022, 40)),
]

catalog["vehicles-parts"] = [
    ("Toyota Camry 2018 headlight pair", "زوج شمعات كامري 2018", 45, "used", "Left and right halogen lamps, clear lenses, no cracks.", "شمال ويمين هالوجين، عدسات سليمة.", V("Toyota", "Camry", 2018, 0)),
    ("Nissan Patrol front bumper", "صدام أمامي باترول", 85, "used", "2016 body style, pearl white, brackets included.", "شكل 2016، أبيض لؤلؤي، مع القواعد.", V("Nissan", "Patrol", 2016, 0)),
    ("Honda Accord alternator", "دينمو أكورد", 25, "refurbished", "Tested 2018 unit, 90 amp, warranty from the workshop.", "قطعة 2018 مفحوصة، 90 أمبير، ضمان الورشة.", V("Honda", "Accord", 2018, 0)),
    ("Kia Sportage alloy wheels", "جنوط سبورتاج", 120, "used", "18 inch set of four, 2020, tyres at 70 percent.", "طقم 18 إنش، 2020، الإطارات 70 بالمئة.", V("Kia", "Sportage", 2020, 0)),
    ("Hyundai Elantra radiator", "رديتر إلنترا", 35, "new", "New aftermarket radiator for 2021 petrol.", "رديتر جديد تجاري لموديل 2021 بنزين.", V("Hyundai", "Elantra", 2021, 0)),
    ("Chevrolet Tahoe brake pads", "فحمات فرامل تاهو", 18, "new", "Front ceramic set for 2017, unopened box.", "طقم أمامي سيراميك 2017، العلبة مقفلة.", V("Chevrolet", "Tahoe", 2017, 0)),
    ("Lexus ES 2019 side mirror", "مرايا ES 2019", 55, "used", "Right mirror with indicator, white, motor works.", "مرايا يمين مع إشارة، أبيض، الموتور يعمل.", V("Lexus", "ES", 2019, 0)),
    ("Pajero rear shock absorbers", "مساعدات خلفية باجيرو", 40, "new", "Pair for 2015, gas shocks, still boxed.", "زوج لموديل 2015، غاز، في الكرتون.", V("Mitsubishi", "Pajero", 2015, 0)),
    ("Land Cruiser 2014 starter", "سلف لاند كروزر 2014", 65, "refurbished", "Rebuilt starter, bench tested, core not required.", "سلف مجدد ومفحوص، بدون شرط إرجاع القديم.", V("Toyota", "Land Cruiser", 2014, 0)),
    ("Mazda 6 2022 cabin filter", "فلتر مكيف مازدا 6 2022", 8, "new", "Genuine carbon cabin filter, sealed.", "فلتر مكيف أصلي كربوني، مغلف.", V("Mazda", "6", 2022, 0)),
]

catalog["real-estate-apartments"] = [
    ("2 bedroom apartment for rent", "شقة غرفتين للإيجار", 280, "not_applicable", "110 sqm, first floor, balcony, one covered parking.", "110 متر، الدور الأول، بلكونة، موقف مظلل.", RE("rent", "apartment", 2, 2, 110, False)),
    ("3 bedroom sea-view flat", "شقة 3 غرف إطلالة بحر", 145000, "not_applicable", "For sale, 165 sqm, high floor, maid room.", "للبيع، 165 متر، دور مرتفع، غرفة خادمة.", RE("sale", "apartment", 3, 3, 165, False)),
    ("Furnished studio near the gulf", "استوديو مفروش قرب البحر", 220, "not_applicable", "Monthly rent, 48 sqm, AC, kitchen appliances.", "إيجار شهري، 48 متر، تكييف، أجهزة مطبخ.", RE("rent", "apartment", 0, 1, 48, True)),
    ("Family apartment with elevator", "شقة عائلية مع مصعد", 98000, "not_applicable", "For sale, 140 sqm, 3 beds, building has an elevator.", "للبيع، 140 متر، 3 غرف، العمارة فيها مصعد.", RE("sale", "apartment", 3, 2, 140, False)),
    ("Bright 1 bedroom rental", "إيجار غرفة وصالة مضيء", 240, "not_applicable", "72 sqm, second floor, split AC, quiet side street.", "72 متر، الدور الثاني، تكييف سبليت، شارع هادئ.", RE("rent", "apartment", 1, 1, 72, False)),
    ("Duplex apartment for sale", "دوبلكس للبيع", 189000, "not_applicable", "210 sqm, 4 bedrooms, internal stairs, two parking bays.", "210 متر، 4 غرف، درج داخلي، موقفان.", RE("sale", "apartment", 4, 3, 210, False)),
    ("Renovated 2 bedroom rental", "إيجار غرفتين مجدد", 320, "not_applicable", "125 sqm, new kitchen, central AC, available next month.", "125 متر، مطبخ جديد، تكييف مركزي، متاح الشهر القادم.", RE("rent", "apartment", 2, 2, 125, True)),
    ("Investment flat near shops", "شقة استثمار قرب الأسواق", 76000, "not_applicable", "For sale, 95 sqm, 2 beds, rented until spring.", "للبيع، 95 متر، غرفتان، مؤجرة حتى الربيع.", RE("sale", "apartment", 2, 1, 95, False)),
    ("Large corner apartment", "شقة زاوية واسعة", 168000, "not_applicable", "For sale, 180 sqm, 3 beds, two balconies.", "للبيع، 180 متر، 3 غرف، بلكونتان.", RE("sale", "apartment", 3, 3, 180, False)),
    ("Compact bachelor rental", "إيجار صغير للعزاب", 180, "not_applicable", "40 sqm studio, yearly contract, building has security.", "استوديو 40 متر، عقد سنوي، حارس للعمارة.", RE("rent", "apartment", 0, 1, 40, True)),
]

catalog["real-estate-villas"] = [
    ("4 bedroom family villa", "فيلا عائلية 4 غرف", 275000, "not_applicable", "For sale, 400 sqm built, maid room, small garden.", "للبيع، 400 متر بناء، غرفة خادمة، حديقة صغيرة.", RE("sale", "villa", 4, 4, 400, False)),
    ("Corner villa with diwaniya", "فيلا زاوية مع ديوانية", 340000, "not_applicable", "For sale, 520 sqm, separate diwaniya, two kitchens.", "للبيع، 520 متر، ديوانية منفصلة، مطبخان.", RE("sale", "villa", 5, 6, 520, False)),
    ("Furnished villa for rent", "فيلا مفروشة للإيجار", 1400, "not_applicable", "Monthly, 5 bedrooms, private pool, available furnished.", "شهري، 5 غرف، مسبح خاص، مفروشة.", RE("rent", "villa", 5, 5, 450, True)),
    ("New villa on a 750 sqm plot", "فيلا جديدة على أرض 750", 410000, "not_applicable", "For sale, never lived in, 6 bedrooms, elevator.", "للبيع، لم تسكن، 6 غرف، مصعد.", RE("sale", "villa", 6, 7, 750, False)),
    ("Three bedroom rental villa", "إيجار فيلا 3 غرف", 950, "not_applicable", "Monthly, 280 sqm, courtyard, one year contract.", "شهري، 280 متر، حوش، عقد سنة.", RE("rent", "villa", 3, 3, 280, False)),
    ("Sea-side villa for sale", "فيلا قريبة من الساحل", 455000, "not_applicable", "For sale, 600 sqm, 5 beds, driver room.", "للبيع، 600 متر، 5 غرف، غرفة سائق.", RE("sale", "villa", 5, 6, 600, False)),
    ("Renovated classic villa", "فيلا كلاسيكية مجددة", 230000, "not_applicable", "For sale, 360 sqm, new electrics, 4 bedrooms.", "للبيع، 360 متر، كهرباء جديدة، 4 غرف.", RE("sale", "villa", 4, 4, 360, False)),
    ("Villa with basement", "فيلا مع سرداب", 390000, "not_applicable", "For sale, basement diwaniya, 5 bedrooms, double garage.", "للبيع، سرداب ديوانية، 5 غرف، كراج مزدوج.", RE("sale", "villa", 5, 5, 500, False)),
    ("Spacious rental with garden", "إيجار واسع مع حديقة", 1200, "not_applicable", "Monthly, 4 bedrooms, garden, near a co-op.", "شهري، 4 غرف، حديقة، قرب جمعية.", RE("rent", "villa", 4, 4, 380, False)),
    ("Exchange villa for an apartment", "بدل فيلا مقابل شقة", 0, "not_applicable", "Owner will discuss an exchange for a large apartment plus cash.", "المالك يناقش البدل مقابل شقة كبيرة مع فرق.", RE("exchange", "villa", 4, 4, 340, False)),
]

catalog["real-estate-land"] = [
    ("400 sqm residential plot", "أرض سكنية 400 متر", 95000, "not_applicable", "For sale, street 12 metres, residential zoning.", "للبيع، شارع 12 متر، سكني.", RE("sale", "land", 0, 0, 400, False)),
    ("600 sqm corner land", "أرض زاوية 600 متر", 180000, "not_applicable", "For sale, two streets, flat and ready to build.", "للبيع، شارعين، مستوية وجاهزة للبناء.", RE("sale", "land", 0, 0, 600, False)),
    ("750 sqm investment plot", "أرض استثمار 750 متر", 260000, "not_applicable", "For sale, near a main road, survey available.", "للبيع، قرب شارع عام، مخطط مساحي متوفر.", RE("sale", "land", 0, 0, 750, False)),
    ("500 sqm inner plot", "أرض داخلية 500 متر", 120000, "not_applicable", "For sale, quiet block, water and power nearby.", "للبيع، قطعة هادئة، الماء والكهرباء قريبان.", RE("sale", "land", 0, 0, 500, False)),
    ("1000 sqm family land", "أرض عائلية 1000 متر", 320000, "not_applicable", "For sale, wide frontage, suitable for a large villa.", "للبيع، واجهة عريضة، تناسب فيلا كبيرة.", RE("sale", "land", 0, 0, 1000, False)),
    ("350 sqm compact plot", "أرض صغيرة 350 متر", 78000, "not_applicable", "For sale, residential, easy access from the block entrance.", "للبيع، سكني، دخول سهل من مدخل القطعة.", RE("sale", "land", 0, 0, 350, False)),
    ("450 sqm plot with survey", "أرض 450 متر مع رفع مساحي", 110000, "not_applicable", "For sale, recent survey, clear boundaries.", "للبيع، رفع حديث، حدود واضحة.", RE("sale", "land", 0, 0, 450, False)),
    ("800 sqm two-street land", "أرض شارعين 800 متر", 240000, "not_applicable", "For sale, corner-style frontage, residential.", "للبيع، واجهة على شارعين، سكني.", RE("sale", "land", 0, 0, 800, False)),
    ("Exchange land for a villa", "بدل أرض مقابل فيلا", 0, "not_applicable", "550 sqm plot offered for exchange against a finished villa.", "أرض 550 متر للبدل مقابل فيلا جاهزة.", RE("exchange", "land", 0, 0, 550, False)),
    ("300 sqm starter plot", "أرض بداية 300 متر", 62000, "not_applicable", "For sale, smaller residential piece, level ground.", "للبيع، قطعة سكنية أصغر، أرض مستوية.", RE("sale", "land", 0, 0, 300, False)),
]

catalog["real-estate-offices"] = [
    ("40 sqm street office", "مكتب 40 متر على الشارع", 250, "not_applicable", "Monthly rent, ground floor, glass front, one bathroom.", "إيجار شهري، أرضي، واجهة زجاج، حمام.", RE("rent", "office", 0, 1, 40, False)),
    ("Fitted office for sale", "مكتب مؤثث للبيع", 65000, "not_applicable", "85 sqm, partitioned rooms, reception, parking.", "85 متر، قواطع، استقبال، موقف.", RE("sale", "office", 0, 2, 85, True)),
    ("Open-plan floor plate", "مساحة مفتوحة للإيجار", 700, "not_applicable", "Monthly, 160 sqm, raised floor, two meeting rooms.", "شهري، 160 متر، أرضية مرتفعة، غرفتا اجتماع.", RE("rent", "office", 0, 2, 160, False)),
    ("Small clinic-ready office", "مكتب جاهز لعيادة صغيرة", 380, "not_applicable", "Monthly, 60 sqm, washbasin, waiting corner.", "شهري، 60 متر، مغسلة، زاوية انتظار.", RE("rent", "office", 0, 1, 60, False)),
    ("Mezzanine showroom office", "مكتب ميزانين مع معرض", 900, "not_applicable", "Monthly, 200 sqm, street display, storage room.", "شهري، 200 متر، واجهة عرض، مخزن.", RE("rent", "office", 0, 2, 200, False)),
    ("Quiet upper-floor office", "مكتب هادئ في دور علوي", 280, "not_applicable", "Monthly, 55 sqm, elevator, shared pantry.", "شهري، 55 متر، مصعد، بوفيه مشترك.", RE("rent", "office", 0, 1, 55, False)),
    ("Owner-occupied office for sale", "مكتب للبيع استخدام المالك", 82000, "not_applicable", "110 sqm, three rooms, documents ready to view.", "110 متر، ثلاث غرف، الأوراق جاهزة للعرض.", RE("sale", "office", 0, 2, 110, False)),
    ("Shared desk in a serviced office", "مكتب مشترك في مساحة مخدومة", 80, "not_applicable", "Monthly, one desk, meeting room by booking, internet.", "شهري، مكتب واحد، قاعة بالحجز، إنترنت.", RE("rent", "office", 0, 1, 8, True)),
    ("Corner commercial office", "مكتب تجاري على الزاوية", 540, "not_applicable", "Monthly, 95 sqm, two entrances, signage allowed.", "شهري، 95 متر، مدخلان، لوحة مسموحة.", RE("rent", "office", 0, 1, 95, False)),
    ("Warehouse office combo", "مكتب مع مستودع صغير", 450, "not_applicable", "Monthly, 70 sqm office plus 40 sqm store.", "شهري، 70 متر مكتب و40 متر مخزن.", RE("rent", "office", 0, 1, 110, False)),
]

catalog["real-estate-chalets"] = [
    ("Beach chalet for sale", "شاليه على البحر للبيع", 185000, "not_applicable", "3 bedrooms, 220 sqm, shared beach access.", "3 غرف، 220 متر، وصول مشترك للشاطئ.", RE("sale", "chalet", 3, 2, 220, True)),
    ("Weekend chalet rental", "إيجار شاليه لنهاية الأسبوع", 80, "not_applicable", "Two-night rent, 2 bedrooms, barbecue corner.", "إيجار ليلتين، غرفتان، ركن شواء.", RE("rent", "chalet", 2, 1, 120, True)),
    ("Family chalet with pool", "شاليه عائلي مع مسبح", 240000, "not_applicable", "For sale, private pool, 4 bedrooms, shaded yard.", "للبيع، مسبح خاص، 4 غرف، حوش مظلل.", RE("sale", "chalet", 4, 3, 300, False)),
    ("Compact chalet yearly rent", "شاليه صغير إيجار سنوي", 350, "not_applicable", "Monthly equivalent of a yearly contract, 2 beds.", "قيمة شهرية لعقد سنوي، غرفتان.", RE("rent", "chalet", 2, 2, 140, True)),
    ("New chalet near the marina", "شاليه جديد قرب المارينا", 210000, "not_applicable", "For sale, 3 beds, modern kitchen, parking.", "للبيع، 3 غرف، مطبخ حديث، موقف.", RE("sale", "chalet", 3, 2, 180, True)),
    ("Large gathering chalet", "شاليه للمناسبات", 150, "not_applicable", "Daily rent, majlis for 25, outdoor seating.", "إيجار يومي، ديوانية لـ 25، جلسة خارجية.", RE("rent", "chalet", 1, 2, 250, True)),
    ("Two-storey chalet", "شاليه دورين", 265000, "not_applicable", "For sale, 5 bedrooms, roof terrace.", "للبيع، 5 غرف، تراس على السطح.", RE("sale", "chalet", 5, 4, 340, False)),
    ("Quiet inland chalet", "شاليه داخلي هادئ", 420, "not_applicable", "Monthly rent, 3 bedrooms, no sea front.", "إيجار شهري، 3 غرف، بدون واجهة بحر.", RE("rent", "chalet", 3, 2, 200, False)),
    ("Renovated wooden chalet", "شاليه خشب مجدد", 155000, "not_applicable", "For sale, 2 bedrooms, new deck, storage.", "للبيع، غرفتان، سطح خشب جديد، مخزن.", RE("sale", "chalet", 2, 1, 110, True)),
    ("Exchange chalet for land", "بدل شاليه مقابل أرض", 0, "not_applicable", "Owner will discuss exchanging the chalet for residential land.", "المالك يناقش بدل الشاليه بأرض سكنية.", RE("exchange", "chalet", 3, 2, 190, False)),
]

# Electronics and the rest use a small helper to keep the file readable.
def goods(pairs, condition="used", extra=None):
    built = []
    for en, ar, price, spec_en, spec_ar, attrs in pairs:
        built.append((en, ar, price, condition, spec_en, spec_ar, attrs or {}))
    return built

catalog["electronics-phones"] = [
    ("iPhone 13 128GB", "آيفون 13 سعة 128", 95, "used", "Midnight, battery health 88 percent, with box.", "أسود، صحة البطارية 88 بالمئة، مع العلبة.", {"brand": "Apple"}),
    ("Samsung Galaxy S22", "سامسونج جالكسي S22", 80, "used", "128GB, phantom black, screen intact.", "128 جيجا، أسود، الشاشة سليمة.", {"brand": "Samsung"}),
    ("iPhone 14 Pro 256GB", "آيفون 14 برو 256", 210, "like_new", "Deep purple, battery 96 percent, AppleCare ended.", "بنفسجي، البطارية 96 بالمئة.", {"brand": "Apple"}),
    ("Google Pixel 7", "جوجل بيكسل 7", 70, "used", "128GB, unlocked, hazel colour.", "128 جيجا، مفتوح، لون بندقي.", {"brand": "Google"}),
    ("Xiaomi 13T", "شاومي 13T", 85, "used", "256GB, dual SIM, charger included.", "256 جيجا، شريحتان، مع الشاحن.", {"brand": "Xiaomi"}),
    ("Samsung Galaxy A54", "سامسونج جالكسي A54", 55, "used", "128GB, awesome lime, light scratches on the frame.", "128 جيجا، أخضر، خدوش خفيفة على الإطار.", {"brand": "Samsung"}),
    ("iPhone 12 64GB", "آيفون 12 سعة 64", 60, "used", "Blue, battery 84 percent, no face-id issues.", "أزرق، البطارية 84 بالمئة، بصمة الوجه تعمل.", {"brand": "Apple"}),
    ("OnePlus 11", "ون بلس 11", 110, "like_new", "256GB, titan black, used for three months.", "256 جيجا، أسود، استخدام ثلاثة أشهر.", {"brand": "OnePlus"}),
    ("Huawei P50 Pocket", "هواوي P50 بوكيت", 140, "used", "Foldable, white, hinge smooth, case included.", "قابل للطي، أبيض، المفصل سلس، مع كفر.", {"brand": "Huawei"}),
    ("iPhone SE 2022", "آيفون SE إصدار 2022", 45, "refurbished", "64GB, workshop battery replacement, red.", "64 جيجا، بطارية مبدلة في الورشة، أحمر.", {"brand": "Apple"}),
]

catalog["electronics-computers"] = [
    ("MacBook Air M1 2020", "ماك بوك إير M1 2020", 280, "used", "8GB RAM, 256GB SSD, battery cycle count 240.", "8 جيجا رام، 256 SSD، 240 دورة بطارية.", {"brand": "Apple"}),
    ("Dell XPS 13", "ديل XPS 13", 320, "used", "Intel i7, 16GB RAM, 512GB SSD.", "انتل i7، 16 جيجا، 512 SSD.", {"brand": "Dell"}),
    ("Lenovo ThinkPad T14", "لينوفو ثينك باد T14", 240, "used", "Ryzen 5, 16GB, 256GB, business laptop.", "رايزن 5، 16 جيجا، 256، لابتوب عمل.", {"brand": "Lenovo"}),
    ("iMac 24 inch M1", "آي ماك 24 إنش M1", 450, "used", "8GB unified memory, blue, keyboard included.", "ذاكرة 8، أزرق، مع الكيبورد.", {"brand": "Apple"}),
    ("HP Pavilion desktop", "كمبيوتر مكتبي HP بافيليون", 180, "used", "i5, 16GB, 1TB HDD plus 256 SSD, Windows installed.", "i5، 16 جيجا، هارد 1 تيرا و SSD 256.", {"brand": "HP"}),
    ("Asus ROG gaming laptop", "لابتوب أسوس ROG للألعاب", 520, "used", "RTX 3060, 16GB, 512GB, 144Hz screen.", "RTX 3060، 16 جيجا، شاشة 144 هرتز.", {"brand": "Asus"}),
    ("iPad Air 5 64GB", "آيباد إير 5 سعة 64", 160, "like_new", "Wi-Fi, space grey, with pencil-compatible screen.", "واي فاي، رمادي، الشاشة تدعم القلم.", {"brand": "Apple"}),
    ("Microsoft Surface Laptop 4", "مايكروسوفت سيرفس لابتوب 4", 300, "used", "Ryzen 5, 8GB, 256GB, sandstone.", "رايزن 5، 8 جيجا، 256، لون رملي.", {"brand": "Microsoft"}),
    ("Custom Ryzen desktop", "تجميعة رايزن مكتبية", 390, "used", "Ryzen 7, RTX 3070, 32GB RAM, 1TB SSD.", "رايزن 7، RTX 3070، 32 جيجا، SSD 1 تيرا.", {"brand": "Custom"}),
    ("Lenovo IdeaPad student laptop", "لينوفو آيديا باد للطلاب", 140, "refurbished", "i3, 8GB, 256GB SSD, new battery.", "i3، 8 جيجا، 256 SSD، بطارية جديدة.", {"brand": "Lenovo"}),
]

catalog["electronics-tvs"] = [
    ("Samsung 55 inch QLED", "تلفزيون سامسونج 55 QLED", 180, "used", "2022 model, 4K, one HDMI port slightly loose.", "موديل 2022، 4K، منفذ HDMI فيه ليونة بسيطة.", {"brand": "Samsung"}),
    ("LG 65 inch OLED", "إل جي 65 أوليد", 420, "used", "C1 series, 4K, wall mount included.", "سلسلة C1، 4K، مع حامل الجدار.", {"brand": "LG"}),
    ("Sony 50 inch 4K", "سوني 50 إنش 4K", 150, "used", "Google TV, remote, stand included.", "جوجل تي في، ريموت، مع القاعدة.", {"brand": "Sony"}),
    ("TCL 43 inch smart TV", "تي سي إل 43 ذكي", 70, "used", "Full HD smart TV, two HDMI ports.", "ذكي فل HD، منفذا HDMI.", {"brand": "TCL"}),
    ("Samsung soundbar Q600", "ساوند بار سامسونج Q600", 60, "like_new", "With subwoofer, used for six months.", "مع صب ووفر، استخدام ستة أشهر.", {"brand": "Samsung"}),
    ("Bose Solo 5 soundbar", "ساوند بار بوز سولو 5", 45, "used", "Dialogue mode, optical cable included.", "وضع الحوار، مع كابل أوبتيكال.", {"brand": "Bose"}),
    ("LG 32 inch bedroom TV", "تلفزيون إل جي 32 للغرفة", 40, "used", "HD ready, table stand, no smart apps.", "HD، قاعدة طاولة، بدون تطبيقات.", {"brand": "LG"}),
    ("Sony HT-S350 home theatre", "مسرح منزلي سوني HT-S350", 55, "used", "Soundbar and wireless subwoofer.", "ساوند بار وصب لاسلكي.", {"brand": "Sony"}),
    ("Hisense 75 inch ULED", "هايسنس 75 ULED", 310, "used", "4K, 2023, original remote, no burn-in.", "4K، 2023، الريموت الأصلي.", {"brand": "Hisense"}),
    ("Apple TV 4K 64GB", "أبل تي في 4K سعة 64", 35, "like_new", "Latest remote, ethernet adapter not included.", "مع الريموت الجديد، بدون محول إيثرنت.", {"brand": "Apple"}),
]

catalog["electronics-cameras"] = [
    ("Canon EOS 90D body", "هيكل كانون EOS 90D", 320, "used", "Shutter count 18,000, two batteries, strap.", "عداد 18000، بطاريتان، حزام.", {"brand": "Canon"}),
    ("Sony A6400 with 16-50", "سوني A6400 مع عدسة 16-50", 410, "used", "Mirrorless, 9,200 shots, black.", "بدون مرآة، 9200 لقطة، أسود.", {"brand": "Sony"}),
    ("Nikon D7500 kit", "نيكون D7500 مع العدسة", 360, "used", "18-140mm lens, 22,000 shutter, bag included.", "عدسة 18-140، عداد 22000، مع الحقيبة.", {"brand": "Nikon"}),
    ("Fujifilm X-T30", "فوجي فيلم X-T30", 340, "used", "Silver, 15-45mm, film simulations loved.", "فضي، عدسة 15-45.", {"brand": "Fujifilm"}),
    ("GoPro Hero 11", "جو برو هيرو 11", 120, "like_new", "With two batteries and a chest mount.", "مع بطاريتين وحامل صدر.", {"brand": "GoPro"}),
    ("DJI Mini 3 drone", "طائرة DJI ميني 3", 280, "used", "Fly More kit, under 249 g, ND filters.", "طقم فلاي مور، أقل من 249 غرام، فلاتر.", {"brand": "DJI"}),
    ("Canon RF 50mm f1.8", "عدسة كانون RF 50", 70, "used", "STM lens, front and rear caps, no fungus.", "عدسة STM، أغطية، بدون فطر.", {"brand": "Canon"}),
    ("Sony ZV-1 vlogging camera", "سوني ZV-1 للتصوير", 190, "used", "Flip screen, grip, 4K video.", "شاشة متحركة، قبضة، فيديو 4K.", {"brand": "Sony"}),
    ("Godox TT685 flash", "فلاش جودوكس TT685", 40, "used", "Canon fit, with stand and pouch.", "مناسب لكانون، مع قاعدة وجراب.", {"brand": "Godox"}),
    ("Insta360 X3", "إنستا 360 إكس 3", 150, "like_new", "360 camera, invisible selfie stick, 64GB card.", "كاميرا 360، عصا سيلفي، كرت 64.", {"brand": "Insta360"}),
]

catalog["electronics-gaming"] = [
    ("PlayStation 5 disc edition", "بلايستيشن 5 نسخة الأقراص", 160, "used", "With one controller and an HDMI cable.", "مع يد وكابل HDMI.", {"brand": "Sony"}),
    ("Xbox Series X", "إكس بوكس سيريس X", 170, "used", "1TB, two controllers, no games.", "1 تيرا، يدان، بدون ألعاب.", {"brand": "Microsoft"}),
    ("Nintendo Switch OLED", "نينتندو سويتش أوليد", 110, "like_new", "White, dock, joy-cons tight.", "أبيض، القاعدة، الأذرع سليمة.", {"brand": "Nintendo"}),
    ("PlayStation 4 Pro 1TB", "بلايستيشن 4 برو 1 تيرا", 70, "used", "Two DualShock controllers, quiet fan.", "يدان، المروحة هادئة.", {"brand": "Sony"}),
    ("Steam Deck 256GB", "ستيم ديك 256", 180, "used", "With carry case and a 64GB card.", "مع الحقيبة وكرت 64.", {"brand": "Valve"}),
    ("Logitech G29 wheel", "دركسون لوجيتك G29", 85, "used", "Wheel and pedals, PlayStation and PC.", "دركسون ودواسات، بلايستيشن وكمبيوتر.", {"brand": "Logitech"}),
    ("Razer BlackWidow keyboard", "كيبورد ريزر بلاك ويدو", 35, "used", "Green switches, Arabic and English legends.", "سويتشات خضراء، حروف عربي وإنجليزي.", {"brand": "Razer"}),
    ("Meta Quest 2 128GB", "ميتا كويست 2 سعة 128", 90, "used", "With elite strap and link cable.", "مع حزام وكيبل وصل.", {"brand": "Meta"}),
    ("Nintendo Switch Lite coral", "سويتش لايت لون مرجاني", 65, "used", "Handheld only, screen protector fitted.", "محمول فقط، واقي شاشة مركب.", {"brand": "Nintendo"}),
    ("PS5 DualSense controller", "يد بلايستيشن 5", 18, "like_new", "White, no stick drift, charging cable.", "أبيض، بدون انحراف، مع الشاحن.", {"brand": "Sony"}),
]

catalog["contracting-construction"] = [
    ("Block and concrete villa shell", "هيكل فيلا طابوق وخرسانة", 18000, "not_applicable", "Labour and materials for a 400 sqm shell, site visit first.", "عمل ومواد لهيكل 400 متر، بعد معاينة.", {}),
    ("Foundation and columns package", "باكدج قواعد وأعمدة", 9500, "not_applicable", "Residential plot, engineering drawings required.", "أرض سكنية، يلزم مخطط هندسي.", {}),
    ("Boundary wall construction", "بناء سور خارجي", 2200, "not_applicable", "Block wall with paint, priced per a typical 40 metre run.", "سور طابوق مع صبغ، سعر لمسافة نحو 40 متر.", {}),
    ("Roof slab casting", "صب سقف خرساني", 4500, "not_applicable", "One residential floor, pump and crew included.", "دور سكني واحد، مع المضخة والعمالة.", {}),
    ("Demolition of an old extension", "هدم ملحق قديم", 800, "not_applicable", "Single-storey extension, debris removal included.", "ملحق دور واحد، مع رفع المخلفات.", {}),
    ("Steel staircase fabrication", "درج حديد", 1600, "not_applicable", "Indoor steel stair with primer, site measure needed.", "درج داخلي مع أساس دهان، بعد القياس.", {}),
    ("Interlock driveway", "أرضية انترلوك للموقف", 700, "not_applicable", "Supply and lay for about 80 sqm, grey pavers.", "توريد وتركيب لنحو 80 متر، لون رمادي.", {}),
    ("Room extension in the yard", "غرفة إضافية في الحوش", 3500, "not_applicable", "One room with roof and window, finishing extra.", "غرفة بسقف ونافذة، التشطيب منفصل.", {}),
    ("Retaining edge for a garden", "حافة حديقة خرسانية", 450, "not_applicable", "Low concrete edge, about 25 metres.", "حافة منخفضة لنحو 25 متر.", {}),
    ("Small shop mezzanine", "ميزانين لمحل صغير", 2800, "not_applicable", "Steel mezzanine about 20 sqm, handrail included.", "حديد نحو 20 متر، مع الدرابزين.", {}),
]

catalog["contracting-finishing"] = [
    ("Gypsum false ceiling", "سقف جبسوم بورد", 650, "not_applicable", "Living and dining, about 40 sqm, paint ready.", "صالة وسفرة نحو 40 متر، جاهز للصبغ.", {}),
    ("Interior paint for a flat", "صبغ شقة داخلي", 280, "not_applicable", "Three bedrooms, two coats, owner supplies the colour choice.", "ثلاث غرف، وجهان، اللون حسب الاختيار.", {}),
    ("Kitchen cabinet installation", "تركيب خزائن مطبخ", 900, "not_applicable", "Mid-range MDF, about 4 metres of run.", "MDF متوسط، بطول نحو 4 متر.", {}),
    ("Porcelain floor tiling", "بلاط بورسلان للأرض", 750, "not_applicable", "Supply and fix for about 60 sqm, 60 by 60 tiles.", "توريد وتركيب لنحو 60 متر، مقاس 60 في 60.", {}),
    ("Bathroom waterproofing and tile", "عزل وبلاط حمام", 420, "not_applicable", "One bathroom, membrane and wall tile.", "حمام واحد، عازل وبلاط جدران.", {}),
    ("Wallpaper hanging", "تركيب ورق جدران", 180, "not_applicable", "Two feature walls, paper supplied by the owner.", "جداران، الورق من المالك.", {}),
    ("Wooden door set", "طقم أبواب خشب", 1100, "not_applicable", "Six internal doors with frames and handles.", "ستة أبواب داخلية مع الحلق والمقابض.", {}),
    ("Marble window sills", "جلسات رخام للنوافذ", 240, "not_applicable", "Eight windows, polished edge.", "ثماني نوافذ، حافة ملمعة.", {}),
    ("Exterior texture paint", "صبغ خارجي بروفايل", 520, "not_applicable", "Front elevation of a two-storey house.", "واجهة بيت دورين.", {}),
    ("Built-in wardrobe", "خزانة حائط", 380, "not_applicable", "One bedroom wall, white MDF, soft-close hinges.", "جدار غرفة، MDF أبيض، مفصلات هادئة.", {}),
]

catalog["contracting-electrical"] = [
    ("Full house rewiring", "تأسيس كهرباء بيت", 1400, "not_applicable", "Three bedrooms, new cables and a distribution board.", "ثلاث غرف، كيابل ولوحة جديدة.", {}),
    ("Split AC electrical point", "نقطة كهرباء لمكيف سبليت", 25, "not_applicable", "One dedicated breaker and outdoor isolator.", "قاطع مستقل وفاصل خارجي.", {}),
    ("LED downlight package", "طقم إنارات سقف", 180, "not_applicable", "Twenty warm-white fittings, supply and install.", "عشرون وحدة أبيض دافئ، توريد وتركيب.", {}),
    ("Garden lighting", "إنارة حديقة", 220, "not_applicable", "Path lights and two wall uplights, low voltage.", "إنارة ممر وإضاءتان جدارية.", {}),
    ("Distribution board upgrade", "تحديث لوحة الكهرباء", 160, "not_applicable", "Replace an old board with labelled breakers.", "استبدال لوحة قديمة بقواطع معنونة.", {}),
    ("Chandelier installation", "تركيب نجفة", 30, "not_applicable", "One ceiling point, owner provides the fixture.", "نقطة سقف واحدة، النجفة من المالك.", {}),
    ("Shop sign power feed", "تغذية كهرباء لوحة محل", 75, "not_applicable", "Weatherproof feed to an existing sign.", "تغذية مقاومة للجو للوحة موجودة.", {}),
    ("EV-ready socket", "فيش جاهز لشاحن سيارة", 90, "not_applicable", "32 amp outdoor socket on its own breaker.", "فيش خارجي 32 أمبير على قاطع مستقل.", {}),
    ("Emergency light set", "طقم إنارة طوارئ", 45, "not_applicable", "Four battery units for a small office.", "أربع وحدات بطارية لمكتب صغير.", {}),
    ("Ceiling fan replacement", "تبديل مراوح سقف", 60, "not_applicable", "Three fans, supply of standard 56 inch models.", "ثلاث مراوح، مقاس 56 إنش.", {}),
]

catalog["contracting-plumbing"] = [
    ("Bathroom mixer replacement", "تبديل خلاط حمام", 18, "not_applicable", "One mixer, owner chooses the model.", "خلاط واحد، الموديل حسب الاختيار.", {}),
    ("Kitchen sink and trap", "مجلى مطبخ مع الجلبة", 45, "not_applicable", "Stainless single bowl, supply and fit.", "ستانلس حوض واحد، توريد وتركيب.", {}),
    ("Water heater 50 litre", "سخان 50 لتر", 35, "not_applicable", "Supply and install, including the safety valve.", "توريد وتركيب مع صمام الأمان.", {}),
    ("Blocked drain clearing", "تسليك مجرى", 15, "not_applicable", "One bathroom or kitchen line, same-day visit.", "خط حمام أو مطبخ، زيارة في اليوم.", {}),
    ("Concealed shower set", "خلاط شاور مخفي", 80, "not_applicable", "Wall-concealed set, tiling by others.", "طقم مخفي، البلاط من جهة ثانية.", {}),
    ("Roof water tank connection", "توصيل تانك السطح", 55, "not_applicable", "Float valve and feed line for one tank.", "عوامة وخط تغذية لتانك واحد.", {}),
    ("Washing machine point", "نقطة غسالة", 20, "not_applicable", "Cold feed and drain for one machine.", "ماء بارد وصرف لغسالة واحدة.", {}),
    ("Garden hose bib", "حنفية حديقة", 12, "not_applicable", "Outdoor bib with a shutoff inside.", "حنفية خارجية مع قفل داخلي.", {}),
    ("Toilet suite replacement", "تبديل كرسي الحمام", 40, "not_applicable", "Close-coupled suite, old one removed.", "طقم كامل، مع رفع القديم.", {}),
    ("Pump for weak pressure", "مضخة ضغط الماء", 70, "not_applicable", "Small booster pump for one flat.", "مضخة صغيرة لشقة واحدة.", {}),
]

catalog["contracting-materials"] = [
    ("White cement 20 bags", "أسمنت أبيض 20 كيس", 25, "new", "Local bags, pickup from the yard.", "أكياس محلية، الاستلام من الساحة.", {}),
    ("Ceramic tile pallet", "طبليات سيراميك", 180, "new", "60 by 60 beige, about 40 sqm, first grade.", "60 في 60 بيج، نحو 40 متر، درجة أولى.", {}),
    ("Steel rebar 12 mm", "حديد تسليح 12 ملم", 210, "new", "One ton, cut to site lengths on request.", "طن واحد، قص حسب الطلب.", {}),
    ("Hollow block bundle", "ربطة طابوق مفرغ", 40, "new", "20 cm blocks, one bundle, delivery inside Kuwait City extra.", "طابوق 20 سم، ربطة، التوصيل داخل العاصمة إضافة.", {}),
    ("Ready-mix concrete 6 m", "خرسانة جاهزة 6 متر", 160, "new", "25 mpa, pump not included.", "قوة 25، المضخة غير مشمولة.", {}),
    ("Exterior emulsion paint", "صبغ خارجي جالون", 18, "new", "Four gallons, white base, tint on request.", "أربعة جالون، أساس أبيض.", {}),
    ("PVC drainage pipes", "مواسير صرف PVC", 30, "new", "4 inch pipes and fittings for one bathroom.", "4 إنش مع الوصلات لحمام واحد.", {}),
    ("Waterproof membrane roll", "رول عازل مائي", 22, "new", "One roll for a bathroom floor.", "رول واحد لأرضية حمام.", {}),
    ("MDF sheet 18 mm", "لوح MDF سماكة 18", 14, "new", "White melamine, 122 by 244 cm.", "ميلامين أبيض، 122 في 244.", {}),
    ("Interlock pavers grey", "انترلوك رمادي", 90, "new", "About 20 sqm, 6 cm thick.", "نحو 20 متر، سماكة 6 سم.", {}),
]

catalog["services-maintenance"] = [
    ("Split AC service", "صيانة مكيف سبليت", 12, "not_applicable", "Filter wash, gas check, one indoor unit.", "غسل الفلتر وفحص الغاز لوحدة واحدة.", {}),
    ("Washing machine repair", "إصلاح غسالة", 15, "not_applicable", "Home visit, common drum and pump faults.", "زيارة منزل، أعطال الحوض والمضخة الشائعة.", {}),
    ("Fridge not cooling", "ثلاجة لا تبرد", 18, "not_applicable", "Diagnosis at home, parts quoted separately.", "فحص في البيت، القطع بسعر منفصل.", {}),
    ("Water heater element", "تبديل هيتر السخان", 10, "not_applicable", "Element replacement for a standard 50 litre tank.", "هيتر لسخان 50 لتر المعتاد.", {}),
    ("Door lock change", "تبديل قفل باب", 8, "not_applicable", "One cylinder, keys cut on site.", "سلندر واحد، قص المفاتيح في الموقع.", {}),
    ("Curtain rail fix", "إصلاح سكة ستارة", 7, "not_applicable", "Rehang a loose rail, up to 3 metres.", "إعادة تثبيت سكة حتى 3 متر.", {}),
    ("Satellite dish alignment", "ضبط طبق استقبال", 10, "not_applicable", "One dish, receiver settings included.", "طبق واحد مع ضبط الرسيفر.", {}),
    ("Wooden furniture tighten", "شد أثاث خشب", 20, "not_applicable", "Chairs and a table, glue and screws.", "كراسي وطاولة، غراء وبراغي.", {}),
    ("Generator checkup", "فحص مولد صغير", 25, "not_applicable", "Home generator, oil and filter extra.", "مولد منزلي، الزيت والفلتر إضافة.", {}),
    ("Glass window seal", "إحكام نافذة زجاج", 14, "not_applicable", "Reseal one leaking aluminium window.", "إعادة عزل نافذة ألمنيوم تسرب.", {}),
]

catalog["services-cleaning"] = [
    ("Apartment deep clean", "تنظيف عميق لشقة", 35, "not_applicable", "Two bedrooms, kitchen and bathrooms, about four hours.", "غرفتان ومطبخ وحمامات، نحو أربع ساعات.", {}),
    ("Villa move-out clean", "تنظيف فيلا بعد الإخلاء", 80, "not_applicable", "Four bedrooms, inside cabinets, windows extra.", "أربع غرف، داخل الخزائن، النوافذ إضافة.", {}),
    ("Sofa shampoo", "غسيل كنب", 25, "not_applicable", "One three-seat sofa, extraction machine.", "كنبة ثلاثية، مكينة شفط.", {}),
    ("Carpet wash per room", "غسيل سجاد للغرفة", 15, "not_applicable", "One room up to 16 sqm, on site.", "غرفة حتى 16 متر، في المكان.", {}),
    ("Office evening clean", "تنظيف مكتب مساءً", 30, "not_applicable", "Small office, desks, floors, and a pantry.", "مكتب صغير، مكاتب وأرضية وبوفيه.", {}),
    ("Window cleaning inside", "تنظيف زجاج من الداخل", 20, "not_applicable", "Apartment windows, no high-rise rope work.", "نوافذ شقة، بدون أعمال حبال للأبراج.", {}),
    ("Kitchen degrease", "إزالة دهون المطبخ", 18, "not_applicable", "Hob, hood filters, and cabinet fronts.", "البوتجاز وفلاتر الشفاط وواجهات الخزائن.", {}),
    ("Post-paint dust clean", "تنظيف غبار بعد الصبغ", 28, "not_applicable", "Floors and surfaces after painters leave.", "الأرض والأسطح بعد خروج الصباغين.", {}),
    ("Mattress sanitise", "تعقيم مرتبة", 12, "not_applicable", "One queen mattress, steam and vacuum.", "مرتبة كوين، بخار وشفط.", {}),
    ("Chalet turnover clean", "تنظيف شاليه بين الحجوزات", 40, "not_applicable", "Two bedrooms, kitchen, and outdoor seating.", "غرفتان ومطبخ والجلسة الخارجية.", {}),
]

catalog["services-moving"] = [
    ("Studio move inside Kuwait", "نقل استوديو داخل الكويت", 25, "not_applicable", "One pickup, stairs up to two floors included.", "نقلة واحدة، درج حتى دورين.", {}),
    ("Two bedroom home move", "نقل بيت غرفتين", 55, "not_applicable", "Boxes, sofa, and beds, one city to another.", "كراتين وكنب وأسرة بين منطقتين.", {}),
    ("Villa move with packing", "نقل فيلا مع التغليف", 120, "not_applicable", "Packing materials, four bedrooms, one day.", "مواد تغليف، أربع غرف، يوم واحد.", {}),
    ("Office desk relocation", "نقل مكاتب شركة", 70, "not_applicable", "Up to eight desks, evening slot.", "حتى ثمانية مكاتب، فترة مسائية.", {}),
    ("Single appliance delivery", "توصيل جهاز واحد", 8, "not_applicable", "Fridge or washer within the same governorate.", "ثلاجة أو غسالة داخل المحافظة.", {}),
    ("Piano move", "نقل بيانو", 40, "not_applicable", "Upright piano, two movers and blankets.", "بيانو قائم، عاملان وبطانيات.", {}),
    ("Storage pickup", "نقل لمستودع", 30, "not_applicable", "A few boxes and one wardrobe to a store.", "كراتين وخزانة إلى مخزن.", {}),
    ("Same-day small van", "فان صغير في نفس اليوم", 18, "not_applicable", "Two hours, city driving, driver helps load.", "ساعتان داخل المدينة، السائق يساعد بالتحميل.", {}),
    ("Building materials haul", "نقل مواد بناء خفيفة", 22, "not_applicable", "Tiles or bags, one pickup, open pickup truck.", "بلاط أو أكياس، نقلة واحدة، بيك أب.", {}),
    ("Student room move", "نقل غرفة طالب", 15, "not_applicable", "Bed, desk, and boxes, one trip.", "سرير ومكتب وكراتين، مشوار واحد.", {}),
]

catalog["services-events"] = [
    ("Majlis seating for 30", "جلسة ديوانية لثلاثين", 80, "not_applicable", "Floor sofas and cushions, one evening, pickup next day.", "كنب أرضي ومساند، مساء واحد، السحب في اليوم التالي.", {}),
    ("Birthday backdrop setup", "تجهيز خلفية عيد ميلاد", 45, "not_applicable", "Balloon arch and a name board, two hours on site.", "قوس بالون ولوحة اسم، ساعتان في الموقع.", {}),
    ("Coffee and dates station", "ركن قهوة وتمر", 60, "not_applicable", "For a small gathering, service for two hours.", "لمناسبة صغيرة، خدمة ساعتين.", {}),
    ("Sound system for a yard", "صوت لحوش البيت", 70, "not_applicable", "Two speakers and a microphone, evening hire.", "سماعتان ومايك، إيجار مسائي.", {}),
    ("Henna corner", "ركن نقش حناء", 50, "not_applicable", "One artist, three hours, designs discussed before.", "فنانة واحدة، ثلاث ساعات، النقش يتفق مسبقاً.", {}),
    ("Kids activity table", "طاولة أنشطة أطفال", 40, "not_applicable", "Colouring and simple games, two hours.", "تلوين وألعاب بسيطة، ساعتان.", {}),
    ("Floral entrance piece", "تنسيق مدخل زهور", 90, "not_applicable", "Fresh entrance arrangement for one event.", "تنسيق مدخل طازج لمناسبة واحدة.", {}),
    ("Outdoor lighting hire", "إيجار إنارة خارجية", 55, "not_applicable", "String lights for a yard, install and removal.", "إنارة حبال للحوش، تركيب ورفع.", {}),
    ("Buffet warmers hire", "إيجار سخانات بوفيه", 35, "not_applicable", "Four chafing dishes, one day, fuel included.", "أربع سخانات، يوم واحد، مع الوقود.", {}),
    ("Photography for two hours", "تصوير ساعتين", 120, "not_applicable", "One photographer, edited selection of 40 photos.", "مصور واحد، مجموعة معدلة من 40 صورة.", {}),
]

catalog["services-other"] = [
    ("Arabic document typing", "طباعة مستندات عربية", 5, "not_applicable", "Per visit, forms and a short letter.", "للزيارة، نماذج وخطاب قصير.", {}),
    ("Tailor home visit", "خياط زيارة منزلية", 8, "not_applicable", "Hemming and simple alterations, one basket of clothes.", "تطويل وتعديل بسيط لسلة ملابس.", {}),
    ("Car wash at home", "غسيل سيارة في البيت", 4, "not_applicable", "Exterior and vacuum, one sedan.", "خارجي ومكنسة، سيدان واحدة.", {}),
    ("Pet sitting one day", "رعاية حيوان ليوم", 10, "not_applicable", "Cat or small dog at the owner's home, one daytime visit.", "قطة أو كلب صغير في بيت المالك، زيارة نهارية.", {}),
    ("Plant watering while away", "سقاية نباتات أثناء السفر", 6, "not_applicable", "Three visits in one week for balcony plants.", "ثلاث زيارات في أسبوع لنباتات البلكونة.", {}),
    ("Queue and paperwork errand", "مراجعة معاملة بسيطة", 12, "not_applicable", "One government or co-op errand, papers prepared by the owner.", "مراجعة واحدة، الأوراق من صاحب الطلب.", {}),
    ("Furniture assembly", "تركيب أثاث جاهز", 15, "not_applicable", "One wardrobe or bed from a flat pack.", "خزانة أو سرير من كرتون جاهز.", {}),
    ("Curtain stitching measure", "قياس وستائر تفصيل", 25, "not_applicable", "Measure and sew for one room, fabric extra.", "قياس وخياطة لغرفة، القماش إضافة.", {}),
    ("Key cutting and tag", "نسخ مفاتيح", 2, "not_applicable", "Two ordinary house keys, while you wait.", "مفتاحان عاديان للبيت.", {}),
    ("Phone screen fitting", "تركيب شاشة جوال", 15, "not_applicable", "Common models, part price extra if not in stock.", "الموديلات الشائعة، سعر القطعة إضافة.", {}),
]

catalog["camping-tents"] = [
    ("4 person dome tent", "خيمة قبة لأربعة", 25, "used", "Polyester fly, used twice, carry bag included.", "قماش بوليستر، استخدام مرتين، مع الحقيبة.", {}),
    ("Family cabin tent 8 person", "خيمة عائلية لثمانية", 75, "used", "Tall cabin, two rooms, one seam repaired.", "كابينة عالية، غرفتان، خياطة مصلحة.", {}),
    ("Kuwaiti winter tent 5 by 5", "خيمة شتوية 5 في 5", 180, "used", "Cotton sides, metal frame, one season old.", "جوانب قطن، هيكل حديد، موسم واحد.", {}),
    ("Shade canopy 3 by 3", "مظلة 3 في 3", 20, "like_new", "Steel frame, beige canopy, pegs included.", "هيكل حديد، قماش بيج، مع الأوتاد.", {}),
    ("Rooftop tent for a pickup", "خيمة سقف لبيك أب", 220, "used", "Hard shell, fits a double cab, ladder included.", "قشرة صلبة، تناسب غمارة مزدوجة، مع السلم.", {}),
    ("Kids play tent", "خيمة لعب أطفال", 8, "used", "Indoor pop-up, washable floor.", "داخلية سريعة، أرضية قابلة للغسل.", {}),
    ("Toilet tent", "خيمة دورة مياه", 18, "used", "Privacy tent, no cassette toilet included.", "خيمة خصوصية، بدون كرسي.", {}),
    ("Beach sun shelter", "مظلة شاطئ", 12, "like_new", "UV fabric, sand pegs, carry sleeve.", "قماش حاجب، أوتاد رمل، جراب.", {}),
    ("Deluxe 6 person tent", "خيمة ستة أشخاص", 95, "used", "Aluminium poles, footprint sold with it.", "أعمدة ألمنيوم، مع فرشة الأرض.", {}),
    ("Majlis tent partition", "قاطع خيمة ديوانية", 40, "used", "Extra cotton wall for a 4 metre side.", "جدار قطن إضافي لضلع 4 متر.", {}),
]

catalog["camping-grills"] = [
    ("Round coal manqal", "منقل فحم دائري", 12, "used", "Steel, 45 cm, with a carry handle.", "حديد، 45 سم، مع مقبض.", {}),
    ("Rectangular family grill", "منقل عائلي مستطيل", 28, "used", "70 cm, adjustable grill height, lid included.", "70 سم، ارتفاع قابل للضبط، مع الغطاء.", {}),
    ("Gas camping stove two burner", "دفة غاز عينين", 22, "used", "Hose not included, burners tested.", "بدون لاي، العيون مفحوصة.", {}),
    ("Small tabletop manqal", "منقل طاولة صغير", 8, "like_new", "For kebabs, 30 cm, enamel coated.", "للأسياخ، 30 سم، مطلي.", {}),
    ("Offset smoker", "مدخن أوفست", 80, "used", "Home smoker, firebox and chamber, needs seasoning.", "صندوق نار وحجرة، يحتاج تتبيل.", {}),
    ("Foldable charcoal grill", "منقل فحم قابل للطي", 18, "used", "Suitable for a car boot, bag included.", "يناسب شنطة السيارة، مع الحقيبة.", {}),
    ("Skewer set stainless", "طقم أسياخ ستانلس", 6, "new", "Twelve flat skewers and a rest.", "اثنا عشر سيخاً مع الحامل.", {}),
    ("Cast iron griddle", "صاج حديد زهر", 15, "used", "For saj bread, 40 cm, seasoned.", "لخبز الصاج، 40 سم، مدهون.", {}),
    ("Electric indoor grill", "شواية كهرباء داخلية", 20, "used", "Table grill, drip tray, 1500 watt.", "شواية طاولة، صينية، 1500 واط.", {}),
    ("Fire pit bowl", "وعاء نار للجلسة", 35, "used", "Steel bowl, spark screen, 60 cm.", "وعاء حديد، غطاء شرر، 60 سم.", {}),
]

catalog["camping-outdoor"] = [
    ("Folding camping chairs pair", "كرسيان تخييم قابلان للطي", 14, "used", "Steel frame, cup holder, carry bag.", "هيكل حديد، حامل كوب، حقيبة.", {}),
    ("Aluminium camping table", "طاولة تخييم ألمنيوم", 18, "used", "120 by 60 cm, height adjustable.", "120 في 60، ارتفاع قابل للضبط.", {}),
    ("Plastic majlis floor sofas", "كنب أرضي بلاستيك", 70, "used", "Set of four with back cushions, beige.", "طقم أربعة مع مساند، بيج.", {}),
    ("Outdoor rug 3 by 4", "سجادة خارجية 3 في 4", 25, "used", "Polypropylene, sand colour, washable.", "بولي بروبلين، لون رملي، تغسل.", {}),
    ("Cooler box 45 litre", "صندوق ثلج 45 لتر", 16, "used", "Wheels and handle, latch works.", "عجلات ومقبض، القفل يعمل.", {}),
    ("Folding bench two seats", "دنكة مقعدين", "20", "used", "Wood slats, steel legs, for a tent side.", "خشب وأرجل حديد، لجانب الخيمة.", {}),
    ("Kids camping chairs", "كراسي أطفال للتخييم", 10, "like_new", "Pair, low height, bright fabric.", "زوج، ارتفاع منخفض، قماش ملون.", {}),
    ("Side awning poles", "أعمدة مظلة جانبية", 22, "used", "For a 2 metre extension, guy ropes included.", "لتمديد مترين، مع الحبال.", {}),
    ("Plastic storage crates", "صناديق تخزين بلاستيك", 12, "used", "Four stackable crates with lids.", "أربعة صناديق تتراص مع أغطية.", {}),
    ("Hammock with stand", "أرجوحة مع الحامل", 30, "used", "Cotton hammock, steel stand, for two.", "قطن، حامل حديد، لشخصين.", {}),
]
# fix the mistaken string price above - I'll correct after if the tuple has a string.
# Looking at the line: ("Folding bench two seats", "دنكة مقعدين", "20", "used" - price is string. Need to fix.

catalog["camping-gear"] = [
    ("LED camping lantern", "فانوس تخييم LED", 6, "used", "Rechargeable, warm and white modes.", "يشحن، ضوء دافئ وأبيض.", {}),
    ("Sleeping bag 5C", "كيس نوم لحرارة 5", 12, "used", "Synthetic fill, washed, stuff sack included.", "حشو صناعي، مغسول، مع الكيس.", {}),
    ("Self-inflating mattress", "مرتبة تنفخ نفسها", 18, "used", "Single, 5 cm, repair kit in the bag.", "مفرد، 5 سم، عدة إصلاح في الحقيبة.", {}),
    ("20 litre water jerry", "جركن ماء 20 لتر", 5, "used", "Food-grade plastic, tap cap.", "بلاستيك غذائي، غطاء بصنبور.", {}),
    ("Headlamp pair", "زوج كشافات رأس", 8, "like_new", "USB rechargeable, red mode for night.", "شحن USB، وضع أحمر.", {}),
    ("Camping cook set", "طقم قدور تخييم", 15, "used", "Two pots and a pan, folding handles.", "قدران ومقلاة، مقابض تطوى.", {}),
    ("Folding shovel", "مجرفة قابلة للطي", 7, "used", "Steel head, for sand pegs and fire pits.", "رأس حديد، للأوتاد وحفر النار.", {}),
    ("Power bank 20000 mAh", "بطارية متنقلة 20000", 9, "used", "Two USB ports, for lanterns and phones.", "منفذان USB، للفوانيس والجوال.", {}),
    ("Windshield for a stove", "صاد للريح للدفة", 4, "new", "Aluminium panels, packs flat.", "ألواح ألمنيوم، تطوى مسطحة.", {}),
    ("First aid pouch", "جراب إسعاف أولي", 6, "new", "Basic bandages and antiseptic, sealed.", "ضمادات ومعقم، مغلف.", {}),
]

catalog["sports-fitness"] = [
    ("Adjustable dumbbell pair", "دمبلز قابلة للتعديل", 45, "used", "Each handle up to 24 kg, stand included.", "كل مقبض حتى 24 كغ، مع الحامل.", {}),
    ("Treadmill foldable", "جهاز مشي قابل للطي", 180, "used", "1.5 hp, speed to 12 km/h, needs a wipe down.", "1.5 حصان، حتى 12 كم، يحتاج تنظيف.", {}),
    ("Olympic barbell 20 kg", "بار أولمبي 20 كغ", 40, "used", "Chrome, 2.2 m, clips included.", "كروم، 2.2 متر، مع القفلات.", {}),
    ("Spin bike", "دراجة سبين", 90, "used", "Magnetic resistance, screen works.", "مقاومة مغناطيس، الشاشة تعمل.", {}),
    ("Yoga mat and blocks", "سجادة يوغا وبلوكات", 8, "like_new", "6 mm mat, two blocks, strap.", "سماكة 6 ملم، بلوكان وحزام.", {}),
    ("Adjustable bench", "بنش قابل للتعديل", 35, "used", "Incline and flat, 150 kg rating.", "مائل ومسطح، تحمل 150 كغ.", {}),
    ("Kettlebell set", "طقم كيتل بيل", 30, "used", "8, 12, and 16 kg, cast iron.", "8 و12 و16 كغ، حديد زهر.", {}),
    ("Rowing machine", "جهاز تجديف", 150, "used", "Magnetic, rail is straight, monitor included.", "مغناطيسي، السكة مستقيمة، مع الشاشة.", {}),
    ("Resistance band kit", "طقم أحبال مقاومة", 6, "new", "Five bands, handles, door anchor.", "خمسة أحبال، مقابض وتثبيت باب.", {}),
    ("Punching bag 30 kg", "كيس ملاكمة 30 كغ", 25, "used", "Filled, chain and ceiling mount not included.", "معبأ، السلسلة والتثبيت غير مشمولين.", {}),
]

catalog["sports-bicycles"] = [
    ("Giant Escape hybrid", "جاينت إسكيب هجين", 80, "used", "Size M, 21 speed, city tyres.", "مقاس M، 21 سرعة، إطارات مدينة.", {}),
    ("Trek Marlin 5", "تريك مارلن 5", 140, "used", "Hardtail, 27.5 wheels, size M/L.", "هاردتيل، عجلات 27.5، مقاس متوسط.", {}),
    ("Specialized Sirrus", "سبيشلايزد سيرس", 160, "used", "Fitness bike, hydraulic brakes, size L.", "دراجة لياقة، فرامل زيت، مقاس L.", {}),
    ("Kids 20 inch bicycle", "دراجة أطفال 20 إنش", 25, "used", "Training wheels removed, bell included.", "بدون عجلات مساعدة، مع جرس.", {}),
    ("Folding bicycle 20 inch", "دراجة قابلة للطي 20", 70, "used", "Six speed, for a flat, carry bag.", "6 سرعات، للشقة، مع الحقيبة.", {}),
    ("Road bike aluminium", "دراجة طريق ألمنيوم", 220, "used", "Shimano Sora, size 54, recently serviced.", "شيمانو سورا، مقاس 54، صيانة حديثة.", {}),
    ("BMX street bike", "دراجة BMX", 55, "used", "20 inch, gyro brakes, black.", "20 إنش، فرامل جايرو، أسود.", {}),
    ("Electric commuter bike", "دراجة كهرباء للتنقل", 450, "used", "36 volt, about 40 km range, charger included.", "36 فولت، مدى نحو 40 كم، مع الشاحن.", {}),
    ("Mountain bike 26 inch", "دراجة جبلية 26", 60, "used", "Front suspension, 21 speed, size M.", "تعليق أمامي، 21 سرعة، مقاس M.", {}),
    ("Kids balance bike", "دراجة توازن للأطفال", 15, "like_new", "12 inch, no pedals, for ages about three to five.", "12 إنش، بدون دواسات.", {}),
]

catalog["sports-teams"] = [
    ("Football size 5", "كرة قدم مقاس 5", 6, "like_new", "Match ball, lightly used on artificial turf.", "كرة مباريات، استخدام خفيف على الثيل.", {}),
    ("Portable football goal", "مرمى كرة متنقل", 35, "used", "One goal, 3 by 2 metres, net included.", "مرمى واحد 3 في 2، مع الشبكة.", {}),
    ("Basketball size 7", "كرة سلة مقاس 7", 8, "used", "Indoor outdoor, grip still good.", "داخل وخارج، المسك جيد.", {}),
    ("Volleyball set", "طقم كرة طائرة", 20, "used", "Ball and a portable net for a yard.", "كرة وشبكة متنقلة للحوش.", {}),
    ("Table tennis table", "طاولة تنس طاولة", 70, "used", "Folds, net and four bats.", "تطوى، شبكة وأربع مضارب.", {}),
    ("Cricket bat Kashmir willow", "مضرب كريكيت", 18, "used", "Adult size, grip replaced, no cracks.", "مقاس كبار، قبضة جديدة، بدون شقوق.", {}),
    ("Team bibs set of 12", "صدريات فريق 12", 10, "new", "Six red and six blue, adult.", "ستة أحمر وستة أزرق، كبار.", {}),
    ("Badminton rackets pair", "مضربا بادمنتون", 12, "used", "With a tube of shuttlecocks.", "مع علبة كرات ريشة.", {}),
    ("Handball size 3", "كرة يد مقاس 3", 7, "used", "Official size for men, pumped.", "مقاس الرجال، منفوخة.", {}),
    ("Cones and ladder drill set", "أقماع وسلم تدريب", 9, "new", "Twenty cones and a 4 metre ladder.", "عشرون قمعاً وسلم 4 متر.", {}),
]

catalog["sports-water"] = [
    ("Adult life jacket", "سترة نجاة للكبار", 12, "used", "Buoyancy aid, size L, buckle works.", "مقاس L، الإبزيم يعمل.", {}),
    ("Snorkel mask and fins", "نظارة غطس وزعانف", 15, "used", "Tempered mask, fins size 42-44.", "نظارة مقواة، زعانف 42-44.", {}),
    ("Stand-up paddle board", "لوح تجديف واقف", 120, "used", "10 foot inflatable, pump and leash.", "10 قدم قابل للنفخ، منفاخ وحبل.", {}),
    ("Bodyboard 42 inch", "لوح بدن 42 إنش", 20, "used", "With a coiled leash, for beach days.", "مع حبل، لأيام الشاطئ.", {}),
    ("Kayak sit-on two person", "كاياك لشخصين", 180, "used", "Plastic, two paddles, no trailer.", "بلاستيك، مجدافان، بدون مقطورة.", {}),
    ("Kids swim vest", "سترة سباحة أطفال", 8, "like_new", "Size for about 4 to 6 years.", "مناسبة لنحو 4 إلى 6 سنوات.", {}),
    ("Fishing rod combo", "طقم صنارة صيد", 35, "used", "7 foot rod and a spinning reel, line spooled.", "صنارة 7 قدم وبكرة، الخيط مركّب.", {}),
    ("Dry bag 20 litre", "كيس ضد الماء 20 لتر", 6, "new", "Roll top, for a boat day.", "قفل لفة، ليوم القارب.", {}),
    ("Water shoes size 43", "حذاء ماء مقاس 43", 5, "used", "Quick dry, for rocky shores.", "يجف سريعاً، للشواطئ الصخرية.", {}),
    ("Inflatable ring for kids", "عجلة نفخ للأطفال", 4, "new", "Not a life jacket, pool use with an adult.", "ليست سترة نجاة، للمسبح مع بالغ.", {}),
]

catalog["animals-cats"] = [
    ("Adult local shorthair cat", "قطة محلية بالغة قصيرة الشعر", 0, "not_applicable", "Neutered male, about 2 years, litter trained, adoption.", "ذكر معقم، نحو سنتين، متعود الرمل، للتبني.", {"animal_type": "Domestic shorthair", "age_months": 24}),
    ("Female kitten 4 months", "قطة صغيرة 4 أشهر", 20, "not_applicable", "Local mix, vaccinated once, playful.", "خليط محلي، تطعيم واحد، مرحة.", {"animal_type": "Domestic kitten", "age_months": 4}),
    ("British shorthair male", "بريتيش شورت هير ذكر", 80, "not_applicable", "Blue colour, 8 months, papers from the breeder visit.", "لون أزرق، 8 أشهر، أوراق من زيارة المربي.", {"animal_type": "British shorthair", "age_months": 8}),
    ("Adult female for a quiet home", "قطة بالغة لبيت هادئ", 0, "not_applicable", "About 3 years, spayed, prefers indoors.", "نحو 3 سنوات، معقمة، تفضل الداخل.", {"animal_type": "Domestic shorthair", "age_months": 36}),
    ("Two bonded kittens", "قطتان مرتبطتان", 30, "not_applicable", "Siblings, 5 months, should stay together.", "أشقاء، 5 أشهر، يفضل بقاؤهما معاً.", {"animal_type": "Domestic kittens", "age_months": 5}),
    ("Persian mix adult", "خليط فارسي بالغ", 40, "not_applicable", "Long hair, 18 months, needs weekly brushing.", "شعر طويل، 18 شهراً، يحتاج تمشيطاً أسبوعياً.", {"animal_type": "Persian mix", "age_months": 18}),
    ("Ginger male kitten", "قط أشقر صغير", 15, "not_applicable", "6 months, healthy appetite, litter trained.", "6 أشهر، شهيته جيدة، متعود الرمل.", {"animal_type": "Domestic shorthair", "age_months": 6}),
    ("Senior cat companion", "قطة كبيرة للرفقة", 0, "not_applicable", "About 8 years, calm, indoor only.", "نحو 8 سنوات، هادئة، داخلية فقط.", {"animal_type": "Domestic shorthair", "age_months": 96}),
    ("Black female kitten", "قطة سوداء صغيرة", 15, "not_applicable", "3 months, first vaccine done.", "3 أشهر، التطعيم الأول تم.", {"animal_type": "Domestic kitten", "age_months": 3}),
    ("Tabby male 1 year", "قط مخطط سنة", 10, "not_applicable", "Neutered, good with a calm dog.", "معقم، ينسجم مع كلب هادئ.", {"animal_type": "Tabby", "age_months": 12}),
]

catalog["animals-dogs"] = [
    ("Local mix puppy", "جرو خليط محلي", 0, "not_applicable", "About 3 months, first vaccine, adoption to a home with a yard.", "نحو 3 أشهر، تطعيم أول، لبيت فيه حوش.", {"animal_type": "Local mix", "age_months": 3}),
    ("Labrador male 2 years", "لابرادور ذكر سنتان", 150, "not_applicable", "Yellow, basic sit and stay, needs daily walks.", "أصفر، يعرف الجلوس، يحتاج مشياً يومياً.", {"animal_type": "Labrador", "age_months": 24}),
    ("Pomeranian female", "بوميرانيا أنثى", 120, "not_applicable", "8 months, lives indoors, grooming needed.", "8 أشهر، داخلية، تحتاج عناية بالشعر.", {"animal_type": "Pomeranian", "age_months": 8}),
    ("German shepherd adolescent", "جيرمن شيبرد صغير", 200, "not_applicable", "10 months, family raised, not for guarding only.", "10 أشهر، تربي في بيت، ليس للحراسة فقط.", {"animal_type": "German shepherd", "age_months": 10}),
    ("Adult saluki mix", "خليط سلوقي بالغ", 0, "not_applicable", "About 4 years, lean, needs space to run.", "نحو 4 سنوات، يحتاج مساحة للجري.", {"animal_type": "Saluki mix", "age_months": 48}),
    ("Maltese male", "مالتيز ذكر", 180, "not_applicable", "1 year, apartment suitable, coat is white.", "سنة، مناسب للشقة، شعر أبيض.", {"animal_type": "Maltese", "age_months": 12}),
    ("Beagle female", "بيغل أنثى", 160, "not_applicable", "14 months, food motivated, leash trained.", "14 شهراً، تتجاوب مع الأكل، متعودة الحبل.", {"animal_type": "Beagle", "age_months": 14}),
    ("Small mixed terrier", "ترير خليط صغير", 40, "not_applicable", "2 years, 6 kg, good with children who are calm.", "سنتان، 6 كغ، مع أطفال هادئين.", {"animal_type": "Terrier mix", "age_months": 24}),
    ("Golden retriever puppy", "جرو جولدن ريتريفر", 250, "not_applicable", "4 months, second vaccine booked, parents seen.", "4 أشهر، التطعيم الثاني محجوز، الوالدان شوهدوا.", {"animal_type": "Golden retriever", "age_months": 4}),
    ("Senior small dog", "كلب صغير كبير السن", 0, "not_applicable", "About 9 years, teeth cleaned, quiet companion.", "نحو 9 سنوات، أسنانه نظفت، رفيق هادئ.", {"animal_type": "Small mix", "age_months": 108}),
]

catalog["animals-birds"] = [
    ("Pair of budgerigars", "زوج بادجي", 8, "not_applicable", "Blue and green, about 8 months, cage extra.", "أزرق وأخضر، نحو 8 أشهر، القفص منفصل.", {"animal_type": "Budgerigar", "age_months": 8}),
    ("Cockatiel male", "كوكتيل ذكر", 15, "not_applicable", "Lutino, 1 year, hand tame, whistles.", "لوتينو، سنة، أليف، يصفر.", {"animal_type": "Cockatiel", "age_months": 12}),
    ("Canary singer", "كناري مغرد", 12, "not_applicable", "Male, yellow, about 10 months.", "ذكر، أصفر، نحو 10 أشهر.", {"animal_type": "Canary", "age_months": 10}),
    ("Zebra finch pair", "زوج فينش", 6, "not_applicable", "Suitable for a flight cage, 6 months.", "لقفص طيران، 6 أشهر.", {"animal_type": "Zebra finch", "age_months": 6}),
    ("Lovebird peach faced", "طيور الحب", 18, "not_applicable", "Single bird, 14 months, needs company or time.", "طائر واحد، 14 شهراً، يحتاج رفقة أو وقت.", {"animal_type": "Lovebird", "age_months": 14}),
    ("Homming pigeon pair", "زوج حمام زاجل", 20, "not_applicable", "Racing loft birds, about 1 year, rings on.", "حمام سباق، نحو سنة، بحلقات.", {"animal_type": "Homing pigeon", "age_months": 12}),
    ("Java sparrow pair", "زوج عصفور جاوة", 25, "not_applicable", "Captive bred, 9 months, quiet.", "تربية أسر، 9 أشهر، هادئ.", {"animal_type": "Java sparrow", "age_months": 9}),
    ("Cockatiel grey female", "كوكتيل رمادية", 12, "not_applicable", "7 months, parent raised, healthy appetite.", "7 أشهر، تربية الأهل، شهيتها جيدة.", {"animal_type": "Cockatiel", "age_months": 7}),
    ("Budgie young male", "بادجي ذكر صغير", 4, "not_applicable", "3 months, green, learning to step up.", "3 أشهر، أخضر، يتعلم الصعود على الإصبع.", {"animal_type": "Budgerigar", "age_months": 3}),
    ("Diamond dove pair", "زوج يمام ماسي", 14, "not_applicable", "Small doves, 11 months, need a wide cage.", "يمام صغير، 11 شهراً، يحتاج قفصاً عريضاً.", {"animal_type": "Diamond dove", "age_months": 11}),
]

catalog["animals-livestock"] = [
    ("Najdi sheep ewe", "نعجة نجدية", 80, "not_applicable", "About 18 months, for a private yard, papers of origin with the seller visit.", "نحو 18 شهراً، لحوش خاص.", {"animal_type": "Najdi sheep", "age_months": 18}),
    ("Local goat doe", "عنزة محلية", 55, "not_applicable", "In milk, about 2 years, halter trained.", "حلوب، نحو سنتين، متعودة الرسن.", {"animal_type": "Local goat", "age_months": 24}),
    ("Awassi ram lamb", "خروف عواسي", 70, "not_applicable", "About 8 months, suitable for rearing.", "نحو 8 أشهر، للتربية.", {"animal_type": "Awassi sheep", "age_months": 8}),
    ("Pair of laying hens", "دجاجتان بياضتان", 8, "not_applicable", "About 7 months, brown eggs, coop not included.", "نحو 7 أشهر، بيض بني، القن غير مشمول.", {"animal_type": "Laying hen", "age_months": 7}),
    ("Young male goat", "تيس صغير", 40, "not_applicable", "About 6 months, disbudded, friendly.", "نحو 6 أشهر، أليف.", {"animal_type": "Goat", "age_months": 6}),
    ("Sheep with lamb", "نعجة مع حمل", 120, "not_applicable", "Ewe about 3 years and a 1 month lamb.", "نعجة نحو 3 سنوات وحمل شهر.", {"animal_type": "Sheep with lamb", "age_months": 36}),
    ("Dairy goat saanen mix", "ماعز حليب خليط سانين", 90, "not_applicable", "About 20 months, milking once a day.", "نحو 20 شهراً، حليب مرة في اليوم.", {"animal_type": "Saanen mix goat", "age_months": 20}),
    ("Rooster and two hens", "ديك ودجاجتان", 12, "not_applicable", "Local breed, about 1 year, for a farm yard.", "سلالة محلية، نحو سنة، لحوش مزرعة.", {"animal_type": "Local chicken", "age_months": 12}),
    ("Weaned lamb", "حمل مفطوم", 45, "not_applicable", "About 4 months, eating feed, male.", "نحو 4 أشهر، يأكل العلف، ذكر.", {"animal_type": "Lamb", "age_months": 4}),
    ("Pair of rabbits", "زوج أرانب", 10, "not_applicable", "About 5 months, hutch not included, for a shaded yard.", "نحو 5 أشهر، القفص غير مشمول، لحوش مظلل.", {"animal_type": "Rabbit", "age_months": 5}),
]

catalog["animals-supplies"] = [
    ("Cat tree 120 cm", "شجرة قطط 120 سم", 18, "used", "Sisal posts, one perch loose but usable.", "أعمدة خيش، ركن فيه ليونة بسيطة.", {}),
    ("Dog crate large", "قفص كلب كبير", 25, "used", "For a labrador size, tray included.", "يناسب اللابرادور، مع الصينية.", {}),
    ("Bird cage flight", "قفص طيور عريض", 30, "used", "90 cm wide, perches, no birds inside.", "عرض 90 سم، مجاثم، فارغ.", {}),
    ("Cat litter 20 kg", "رمل قطط 20 كغ", 4, "new", "Clumping bentonite, sealed bag.", "بنتونيت يتكتل، الكيس مقفل.", {}),
    ("Dog bed medium", "سرير كلب متوسط", 8, "used", "Washable cover, 70 cm.", "غطاء يغسل، 70 سم.", {}),
    ("Automatic feeder", "وعاء طعام تلقائي", 12, "used", "Two meals, for cats or small dogs.", "وجبتان، للقطط أو الكلاب الصغيرة.", {}),
    ("Hay bale for goats", "بالة تبن للماعز", 3, "new", "One small bale, pickup only.", "بالة صغيرة، استلام فقط.", {}),
    ("Leather dog leash", "حبل كلب جلد", 5, "like_new", "1.5 metre, brass clip.", "1.5 متر، مشبك نحاس.", {}),
    ("Seed mix for budgies", "خلطة بذور للبادجي", 2, "new", "2 kg bag, unopened.", "كيس 2 كغ، غير مفتوح.", {}),
    ("Stainless water bowl", "وعاء ماء ستانلس", 3, "new", "2 litre, non-slip base.", "2 لتر، قاعدة لا تنزلق.", {}),
]

F = lambda audience, size: {"audience": audience, "size": size}

catalog["fashion-clothing"] = [
    ("Men white thobe", "ثوب رجالي أبيض", 12, "like_new", "Kuwaiti cut, size 56, worn twice.", "قصة كويتية، مقاس 56، لبس مرتين.", F("men", "56")),
    ("Women black abaya", "عباية نسائية سوداء", 18, "like_new", "Nida fabric, plain, length 56.", "قماش ندا، سادة، طول 56.", F("women", "56")),
    ("Men winter bisht", "بشت شتوي رجالي", 45, "used", "Brown, size 58, light wear on the edge.", "بني، مقاس 58، استخدام خفيف على الطرف.", F("men", "58")),
    ("Cotton shirt slim", "قميص قطن ضيق", 6, "used", "Light blue, size M, no stains.", "أزرق فاتح، مقاس M، بدون بقع.", F("men", "M")),
    ("Linen dress", "فستان لنن", 15, "like_new", "Beige, size S, summer weight.", "بيج، مقاس S، خفيف للصيف.", F("women", "S")),
    ("Kids school trousers", "بنطلون مدرسي أطفال", 3, "new", "Navy, age 8, two pairs, tags on.", "كحلي، عمر 8، قطعتان، بالتيكت.", F("kids", "8 years")),
    ("Unisex hoodie", "هودي للجنسين", 8, "used", "Grey, size L, washed.", "رمادي، مقاس L، مغسول.", F("unisex", "L")),
    ("Men jeans dark", "جينز رجالي غامق", 7, "used", "Size 34, straight, no rips.", "مقاس 34، مستقيم، بدون تمزيق.", F("men", "34")),
    ("Women knit cardigan", "كارديغان نسائي", 9, "used", "Camel, size M, one button replaced.", "جملي، مقاس M، زر مبدل.", F("women", "M")),
    ("Kids cotton set", "طقم قطن أطفال", 5, "new", "Age 5, two colours, summer.", "عمر 5، لونان، صيفي.", F("kids", "5 years")),
]

catalog["fashion-shoes"] = [
    ("Men leather sandals", "نعال جلد رجالي", 8, "used", "Size 43, brown, soles even.", "مقاس 43، بني، النعل مستو.", F("men", "43")),
    ("Women block heels", "كعب نسائي عريض", 12, "like_new", "Black, size 38, worn to one event.", "أسود، مقاس 38، لمناسبة واحدة.", F("women", "38")),
    ("Running shoes men", "حذاء جري رجالي", 18, "used", "Size 44, grey, about 200 km.", "مقاس 44، رمادي، نحو 200 كم.", F("men", "44")),
    ("Kids school shoes", "حذاء مدرسة أطفال", 6, "new", "Black, size 32, boxed.", "أسود، مقاس 32، في العلبة.", F("kids", "32")),
    ("Women sneakers white", "سنيكرز نسائي أبيض", 14, "used", "Size 39, cleaned, light sole wear.", "مقاس 39، منظف، اهتراء خفيف.", F("women", "39")),
    ("Men formal oxford", "حذاء رسمي رجالي", 20, "used", "Black leather, size 42, polished.", "جلد أسود، مقاس 42، ملمع.", F("men", "42")),
    ("Unisex slides", "شباشب للجنسين", 5, "like_new", "Size 41, navy, indoor outdoor.", "مقاس 41، كحلي.", F("unisex", "41")),
    ("Women flats gold", "فلات ذهبي نسائي", 10, "used", "Size 37, for occasions, insoles intact.", "مقاس 37، للمناسبات.", F("women", "37")),
    ("Kids trainers", "حذاء رياضي أطفال", 7, "used", "Size 30, velcro, washed.", "مقاس 30، لاصق، مغسول.", F("kids", "30")),
    ("Men desert boots", "بوت رجالي", 22, "used", "Suede sand, size 43, resoled once.", "شمواه رملي، مقاس 43، نعل تبدل مرة.", F("men", "43")),
]

catalog["fashion-bags"] = [
    ("Women tote leather", "حقيبة توت جلد", 25, "used", "Tan, fits a laptop 13 inch, lining clean.", "بني، تناسب لابتوب 13، البطانة نظيفة.", F("women", "one size")),
    ("Men messenger bag", "حقيبة كتف رجالية", 18, "used", "Canvas, brown, laptop sleeve.", "قماش، بني، جيب لابتوب.", F("men", "one size")),
    ("Kids backpack school", "شنطة مدرسة أطفال", 6, "like_new", "Navy, one main pocket, name tag empty.", "كحلي، جيب رئيسي.", F("kids", "one size")),
    ("Evening clutch", "كلاتش سهرة", 12, "used", "Black, chain strap, for small occasions.", "أسود، سلسلة، للمناسبات الصغيرة.", F("women", "one size")),
    ("Travel duffel", "حقيبة سفر", 20, "used", "40 litre, black, one wheel scuff.", "40 لتراً، أسود، خدش بسيط على العجلة.", F("unisex", "40L")),
    ("Crossbody small", "حقيبة كروس صغيرة", 9, "like_new", "Olive, adjustable strap.", "زيتي، حزام قابل للضبط.", F("women", "one size")),
    ("Diaper backpack", "شنطة حفاضات", 15, "used", "Grey, insulated pocket, wiped clean.", "رمادي، جيب عازل، منظفة.", F("unisex", "one size")),
    ("Laptop sleeve 15 inch", "جراب لابتوب 15", 5, "new", "Neoprene, black, tags on.", "نيوبرين، أسود.", F("unisex", "15 inch")),
    ("Woven straw bag", "حقيبة قش", 8, "used", "Summer tote, natural colour.", "صيفي، لون طبيعي.", F("women", "one size")),
    ("Gym duffel small", "شنطة رياضة صغيرة", 7, "used", "Shoe compartment, black.", "جيب حذاء، أسود.", F("unisex", "one size")),
]

catalog["fashion-kids"] = [
    ("Boys thobe age 8", "ثوب أولاد عمر 8", 8, "like_new", "White, Eid wear, one outing.", "أبيض، لبس عيد مرة.", F("kids", "8 years")),
    ("Girls dress age 6", "فستان بنت عمر 6", 7, "used", "Pink cotton, washed, no stains.", "قطن وردي، مغسول.", F("kids", "6 years")),
    ("Baby romper set", "طقم رومبر للرضيع", 5, "new", "0 to 3 months, three pieces, cotton.", "0 إلى 3 أشهر، ثلاث قطع.", F("kids", "0-3 months")),
    ("Kids winter jacket", "جاكيت شتوي أطفال", 10, "used", "Age 7, navy, hood, zipper works.", "عمر 7، كحلي، سحاب سليم.", F("kids", "7 years")),
    ("School polo shirts", "قمصان بولو مدرسية", 4, "new", "Age 9, white, pack of three.", "عمر 9، أبيض، ثلاث قطع.", F("kids", "9 years")),
    ("Girls abaya age 10", "عباية بنت عمر 10", 9, "like_new", "Black, simple trim.", "سوداء، حافة بسيطة.", F("kids", "10 years")),
    ("Boys shorts set", "طقم شورت أولاد", 6, "used", "Age 5, two colours, summer.", "عمر 5، لونان.", F("kids", "5 years")),
    ("Soft baby blanket", "بطانية رضيع ناعمة", 4, "like_new", "Cotton, cream, washed once.", "قطن، كريمي.", F("kids", "baby")),
    ("Kids raincoat", "معطف مطر أطفال", 5, "used", "Age 6, yellow, reflective strip.", "عمر 6، أصفر، شريط عاكس.", F("kids", "6 years")),
    ("Pyjama set age 4", "بيجامة عمر 4", 3, "new", "Cotton, two pairs, tags on.", "قطن، قطعتان.", F("kids", "4 years")),
]

catalog["fashion-accessories"] = [
    ("Men silver ring", "خاتم فضة رجالي", 8, "used", "Size 20 mm, simple band, hallmarked.", "مقاس 20 ملم، سادة.", F("men", "20mm")),
    ("Women pearl earrings", "أقراط لؤلؤ", 15, "like_new", "Studs, gift box, worn once.", "دبوس، علبة، لبس مرة.", F("women", "one size")),
    ("Leather belt brown", "حزام جلد بني", 6, "used", "Size 34, brass buckle.", "مقاس 34، إبزيم نحاس.", F("men", "34")),
    ("Silk scarf", "وشاح حرير", 10, "used", "90 cm, cream and gold.", "90 سم، كريمي وذهبي.", F("women", "90cm")),
    ("Kids hair clips set", "طقم مشابك شعر", 2, "new", "Twelve pieces, mixed colours.", "اثنتا عشرة قطعة.", F("kids", "one size")),
    ("Sunglasses unisex", "نظارة شمس", 12, "used", "UV lens, black frame, case included.", "عدسة حاجبة، إطار أسود.", F("unisex", "one size")),
    ("Wristwatch steel", "ساعة يد ستانلس", 25, "used", "Quartz, 40 mm, new battery.", "كوارتز، 40 ملم، بطارية جديدة.", F("men", "40mm")),
    ("Beaded bracelet", "سوار خرز", 4, "new", "Handmade, adjustable cord.", "يدوي، حبل قابل للضبط.", F("women", "adjustable")),
    ("Cap cotton navy", "قبعة قطن كحلي", 3, "used", "Adjustable, washed.", "قابلة للضبط، مغسولة.", F("unisex", "one size")),
    ("Wallet bifold", "محفظة طيتين", 7, "used", "Brown leather, card slots intact.", "جلد بني، جيوب البطاقات سليمة.", F("men", "one size")),
]

catalog["gifts-flowers"] = [
    ("Rose bouquet 20 stems", "باقة ورد 20 غصناً", 12, "new", "Red roses, wrapped, same-day if ordered early.", "ورد أحمر، تغليف، في نفس اليوم إذا طلب مبكراً.", {}),
    ("White lily vase", "فاز زنبق أبيض", 18, "new", "Six stems in a glass vase.", "ستة أغصان في فاز زجاج.", {}),
    ("Mixed seasonal bouquet", "باقة موسمية مشكلة", 15, "new", "Roses and greens, about 15 stems.", "ورد وخضار، نحو 15 غصناً.", {}),
    ("Baby breath bunch", "حزمة جبسيوفيلا", 6, "new", "White, loose wrap, for a table.", "أبيض، تغليف بسيط، للطاولة.", {}),
    ("Sunflower wrap", "لفة دوار الشمس", 10, "new", "Five blooms, kraft paper.", "خمس زهرات، ورق كرافت.", {}),
    ("Orchid plant", "نبتة أوركيد", 14, "new", "One spike, ceramic pot.", "سنبلة واحدة، حوض سيراميك.", {}),
    ("Tulip bunch", "حزمة توليب", 16, "new", "Ten stems, mixed pink and white, in season.", "عشرة أغصان، وردي وأبيض.", {}),
    ("Desk succulent", "نبتة مكتبية صغيرة", 5, "new", "Small pot, easy care.", "حوض صغير، عناية سهلة.", {}),
    ("Flower box square", "علبة ورد مربعة", 22, "new", "Roses in a box, card included.", "ورد في علبة، مع بطاقة.", {}),
    ("Greenery garland", "إكليل أخضر", 8, "new", "One metre, for a doorway.", "متر واحد، لمدخل.", {}),
]

catalog["gifts-occasions"] = [
    ("Eid sweet tray", "صينية حلويات عيد", 18, "new", "Assorted baklava and maamoul, serves about ten.", "بقلاوة ومعمول مشكل، تكفي نحو عشرة.", {}),
    ("New baby gift set", "طقم هدية مولود", 25, "new", "Blanket, bib, and a small toy, neutral colours.", "بطانية ومريلة ولعبة، ألوان محايدة.", {}),
    ("Graduation frame", "برواز تخرج", 8, "new", "A4 frame, navy mat, no photo.", "برواز A4، حافة كحلي.", {}),
    ("Wedding favour boxes", "علب توزيعات زواج", 30, "new", "Twenty small boxes, almonds extra.", "عشرون علبة صغيرة، اللوز إضافة.", {}),
    ("Ramadan lantern décor", "فانوس رمضان للديكور", 7, "new", "Metal, 30 cm, battery candle not included.", "معدن، 30 سم.", {}),
    ("Birthday cupcake box", "علبة كب كيك", 10, "new", "Six vanilla cupcakes, name on a topper.", "ستة فانيلا، اسم على الزينة.", {}),
    ("Housewarming basket", "سلة بيت جديد", 28, "new", "Coffee, dates, and two mugs.", "قهوة وتمر وكوبان.", {}),
    ("Teacher appreciation set", "طقم شكر للمعلمة", 12, "new", "Notebook, pen, and a small plant.", "دفتر وقلم ونبتة صغيرة.", {}),
    ("Condolence dates box", "علبة تمر للمواساة", 9, "new", "Premium dates, plain wrap, card optional.", "تمر فاخر، تغليف بسيط.", {}),
    ("National day mini flags", "أعلام صغيرة لليوم الوطني", 4, "new", "Pack of twelve hand flags.", "اثنا عشر علماً يدوياً.", {}),
]

catalog["gifts-personalized"] = [
    ("Engraved pen", "قلم محفور", 8, "new", "Metal pen, one line of a name.", "قلم معدن، سطر اسم واحد.", {}),
    ("Name necklace", "سلسلة باسم", 20, "new", "Silver colour, one first name, Latin or Arabic.", "لون فضة، اسم أول، لاتيني أو عربي.", {}),
    ("Printed mug", "كوب مطبوع", 4, "new", "Ceramic, one photo or a short phrase.", "سيراميك، صورة أو عبارة قصيرة.", {}),
    ("Wooden name sign", "لوحة اسم خشب", 15, "new", "Nursery size, painted, one name.", "مقاس غرفة طفل، اسم واحد.", {}),
    ("Embroidered towel", "منشفة مطرزة", 6, "new", "Initials, cotton, one piece.", "أحرف أولى، قطن.", {}),
    ("Custom phone case", "كفر جوال حسب الطلب", 5, "new", "Common phone models, one image.", "موديلات شائعة، صورة واحدة.", {}),
    ("Leather key fob", "حلقة مفاتيح جلد", 7, "new", "Stamped initials, brown.", "أحرف مختومة، بني.", {}),
    ("Star map print", "طباعة خريطة نجوم", 12, "new", "A date and a city, A4 unframed.", "تاريخ ومدينة، A4 بدون برواز.", {}),
    ("Kids name puzzle", "بازل اسم الطفل", 9, "new", "Wood, up to eight letters.", "خشب، حتى ثمانية حروف.", {}),
    ("Calligraphy card", "بطاقة خط", 3, "new", "One Arabic phrase, hand lettered.", "عبارة عربية، خط يد.", {}),
]

catalog["gifts-sets"] = [
    ("Coffee gift set", "طقم هدية قهوة", 16, "new", "Dallah-style cups, cardamom, and dates.", "فناجيل، هيل، وتمر.", {}),
    ("Skincare mini set", "طقم عناية صغير", 22, "new", "Cleanser, cream, and a balm, sealed.", "غسول وكريم وبلسم، مغلف.", {}),
    ("Tea sampler box", "علبة عينات شاي", 11, "new", "Six tins, black and herbal.", "ستة علب، أسود وأعشاب.", {}),
    ("Bakhoor and burner", "بخور ومبخرة", 14, "new", "Small electric burner and two packets.", "مبخرة كهرباء صغيرة وكيسين.", {}),
    ("Stationery gift box", "علبة قرطاسية هدية", 9, "new", "Notebook, pens, and clips.", "دفتر وأقلام ومشابك.", {}),
    ("Chocolate tower", "برج شوكولاتة", 18, "new", "Assorted boxed chocolates, about 400 g.", "مشكل، نحو 400 غرام.", {}),
    ("Baby care hamper", "سلة عناية بالمولود", 24, "new", "Lotion, towel, and a soft toy.", "لوشن ومنشفة ولعبة طرية.", {}),
    ("Men grooming set", "طقم عناية رجالي", 19, "new", "Beard oil, comb, and a soap.", "زيت لحية ومشط وصابون.", {}),
    ("Spice gift tins", "علب بهارات هدية", 10, "new", "Four Kuwait pantry spices.", "أربع بهارات للمطبخ.", {}),
    ("Candle trio", "ثلاث شموع", 13, "new", "Oud, cotton, and citrus, soy wax.", "عود وقطن وحمضيات، شمع صويا.", {}),
]

M = lambda material: {"material": material}

catalog["furniture-living"] = [
    ("Three seat fabric sofa", "كنبة قماش ثلاثية", 80, "used", "Beige, no tears, cushions included.", "بيج، بدون تمزق، مع الوسائد.", M("fabric")),
    ("Marble coffee table", "طاولة رخام للقهوة", 60, "used", "120 cm, white top, gold legs.", "120 سم، سطح أبيض، أرجل ذهبية.", M("marble")),
    ("TV unit 180 cm", "مكتبة تلفزيون 180", 45, "used", "White MDF, cable holes, one shelf scuffed.", "MDF أبيض، فتحات كيابل.", M("MDF")),
    ("Accent armchair", "كرسي مميز", 35, "like_new", "Velvet green, one chair.", "مخمل أخضر، كرسي واحد.", M("velvet")),
    ("Side table pair", "طاولتان جانبيتان", 20, "used", "Oak finish, round, 45 cm.", "لون سنديان، دائريتان.", M("wood")),
    ("Floor lamp arc", "لامبة أرضية قوس", 25, "used", "Metal, bulb not included.", "معدن، اللمبة غير مشمولة.", M("metal")),
    ("Rug 200 by 300", "سجادة 200 في 300", 40, "used", "Wool blend, cream, professionally cleaned.", "خليط صوف، كريمي، غسيل متخصص.", M("wool")),
    ("Display cabinet", "خزانة عرض", 70, "used", "Glass doors, wood frame, three shelves.", "أبواب زجاج، إطار خشب.", M("wood")),
    ("L-shape sectional", "كنب زاوية", 180, "used", "Grey fabric, chaise on the right.", "قماش رمادي، الشيز على اليمين.", M("fabric")),
    ("Wall mirror 90 cm", "مرآة جدار 90", 15, "like_new", "Round, thin gold frame.", "دائرية، إطار ذهبي رفيع.", M("glass")),
]

catalog["furniture-bedroom"] = [
    ("Queen bed with storage", "سرير كوين مع تخزين", 120, "used", "White, hydraulic lift, mattress extra.", "أبيض، رفع هيدروليك، المرتبة منفصلة.", M("MDF")),
    ("Six drawer dresser", "تسريحة ستة أدراج", 55, "used", "Oak, mirror not included.", "سنديان، بدون مرآة.", M("wood")),
    ("Wardrobe 200 cm", "خزانة 200 سم", 150, "used", "Sliding doors, white, hanging rail.", "أبواب سحاب، أبيض، علاق.", M("MDF")),
    ("Pair of bedside tables", "كومودينو زوج", 30, "used", "One drawer each, grey.", "درج لكل واحد، رمادي.", M("MDF")),
    ("King mattress medium", "مرتبة كينج متوسطة", 70, "used", "About two years, cover washed, no stains.", "نحو سنتين، الغطاء مغسول.", M("foam")),
    ("Vanity desk with mirror", "تسريحة مع مرآة", 40, "used", "White, one stool, lights work.", "أبيض، كرسي، الإضاءة تعمل.", M("MDF")),
    ("Single bed for a child", "سرير مفرد لطفل", 45, "used", "Pine, 90 by 190, slats included.", "صنوبر، 90 في 190.", M("wood")),
    ("Blackout curtains pair", "ستائر عازلة زوج", 18, "used", "Width for a 150 cm window, grey.", "لعرض نافذة 150، رمادي.", M("fabric")),
    ("Blanket storage bench", "صندوق تخزين عند السرير", 25, "used", "Upholstered lid, beige.", "غطاء منجد، بيج.", M("fabric")),
    ("Reading wall lamp", "إضاءة قراءة جدارية", 8, "like_new", "Brass colour, swing arm.", "لون نحاس، ذراع متحرك.", M("metal")),
]

catalog["furniture-dining"] = [
    ("Six seat dining table", "سفرة ستة أشخاص", 140, "used", "Wood top, 160 cm, chairs included.", "سطح خشب، 160 سم، مع الكراسي.", M("wood")),
    ("Marble dining table", "سفرة رخام", 220, "used", "Four chairs, 140 cm, white top.", "أربعة كراسي، 140 سم.", M("marble")),
    ("Buffet sideboard", "بوفيه جانبي", 80, "used", "160 cm, oak, two cabinets.", "160 سم، سنديان، خزانتاان.", M("wood")),
    ("Glass dining table", "سفرة زجاج", 60, "used", "Round 110 cm, four metal chairs.", "دائرية 110، أربعة كراسي معدن.", M("glass")),
    ("Bar stools pair", "كرسيا بار", 30, "used", "Counter height, black, footrest.", "ارتفاع كاونتر، أسود.", M("metal")),
    ("Extendable table", "سفرة قابلة للتمديد", 160, "used", "Seats six to eight, oak, leaves stored inside.", "من ستة إلى ثمانية، سنديان.", M("wood")),
    ("Upholstered dining chairs", "كراسي سفرة منجدة", 50, "used", "Set of four, beige fabric.", "طقم أربعة، قماش بيج.", M("fabric")),
    ("Serving cart", "عربة تقديم", 25, "used", "Two tiers, wood and metal.", "دوران، خشب ومعدن.", M("wood")),
    ("Kids table and two chairs", "طاولة أطفال وكرسيان", 20, "used", "White, plastic, for ages about 3 to 7.", "أبيض، بلاستيك.", M("plastic")),
    ("Pendant light for a table", "تعليقة إنارة للسفرة", 18, "like_new", "Three glass shades, bulbs extra.", "ثلاث زجاجات، اللمبات منفصلة.", M("glass")),
]

catalog["furniture-office"] = [
    ("Executive desk 160 cm", "مكتب إداري 160", 90, "used", "Walnut finish, cable tray, no chair.", "لون جوز، مجرى كيابل.", M("wood")),
    ("Ergonomic office chair", "كرسي مكتب مريح", 55, "used", "Mesh back, lumbar, gas lift works.", "ظهر شبك، دعم أسفل الظهر.", M("mesh")),
    ("Two drawer filing cabinet", "خزانة ملفات درجين", 20, "used", "Lock and key, grey metal.", "قفل ومفتاح، معدن رمادي.", M("metal")),
    ("Bookshelf 180 cm", "مكتبة 180 سم", 40, "used", "Five shelves, white, one back panel taped.", "خمسة أرفف، أبيض.", M("MDF")),
    ("Meeting table 200 cm", "طاولة اجتماع 200", 150, "used", "Seats eight, wood top, no chairs.", "لثمانية، سطح خشب.", M("wood")),
    ("Monitor arm", "حامل شاشة", 12, "like_new", "Single arm, clamp, up to 32 inch.", "ذراع واحدة، حتى 32 إنش.", M("metal")),
    ("Visitor chairs pair", "كرسيا زوار", 30, "used", "Black fabric, stackable.", "قماش أسود، تتراص.", M("fabric")),
    ("Standing desk converter", "محول مكتب واقف", 35, "used", "Sits on a desk, keyboard tray.", "يوضع فوق المكتب، درج كيبورد.", M("metal")),
    ("Whiteboard 120 by 90", "سبورة 120 في 90", 15, "used", "Magnetic, wall fixings included.", "مغناطيس، مع التثبيت.", M("metal")),
    ("Desk lamp LED", "مصباح مكتب LED", 6, "new", "Dimmable, USB port.", "شدة قابلة للضبط، منفذ USB.", M("plastic")),
]

catalog["furniture-outdoor"] = [
    ("Plastic garden set", "طقم حديقة بلاستيك", 45, "used", "Table and four chairs, white, for a yard.", "طاولة وأربعة كراسي، أبيض.", M("plastic")),
    ("Teak bench", "دنكة تيك", 70, "used", "120 cm, oil finished, no cushions.", "120 سم، مدهون زيت.", M("wood")),
    ("Sun lounger pair", "كرسيا استلقاء", 40, "used", "Aluminium, adjustable back.", "ألمنيوم، ظهر قابل للضبط.", M("metal")),
    ("Outdoor sofa three seat", "كنبة خارجية ثلاثية", 110, "used", "Synthetic rattan, beige cushions.", "راتان صناعي، وسائد بيج.", M("rattan")),
    ("Folding bistro set", "طقم بيسترو يطوى", 25, "used", "Two chairs and a small table, balcony size.", "كرسيان وطاولة صغيرة للبلكونة.", M("metal")),
    ("Shade sail 3 by 3", "شراع تظليل 3 في 3", 20, "like_new", "Sand colour, fixings included.", "لون رملي، مع التثبيت.", M("fabric")),
    ("Planter boxes pair", "صندوقا زراعة", 18, "used", "Wood, 60 cm, liner included.", "خشب، 60 سم، مع العازل.", M("wood")),
    ("Hammock chair", "كرسي أرجوحة", 22, "used", "With a stand, cotton rope.", "مع الحامل، حبل قطن.", M("rope")),
    ("Side table concrete", "طاولة جانبية خرسانية", 15, "used", "Round, 40 cm, for outdoors.", "دائرية، 40 سم.", M("concrete")),
    ("Outdoor rug 160 by 230", "سجادة خارجية 160 في 230", 28, "used", "Flatweave, sand and blue.", "نسيج مسطح، رملي وأزرق.", M("polypropylene")),
]

catalog["jobs-full-time"] = [
    ("Accountant full time", "محاسب دوام كامل", 450, "not_applicable", "Sunday to Thursday office role, two years of experience preferred. Monthly salary shown.", "من الأحد إلى الخميس. الراتب الشهري ظاهر في السعر.", {}),
    ("Retail supervisor", "مشرف مبيعات", 380, "not_applicable", "Mall shop, six days, Arabic and English with customers.", "محل في مجمع، ستة أيام، عربي وإنجليزي مع الزبائن.", {}),
    ("Site civil engineer", "مهندس مدني موقع", 700, "not_applicable", "Residential projects, site visits across Kuwait. Monthly salary shown.", "مشاريع سكنية، زيارات مواقع. الراتب شهري.", {}),
    ("Receptionist", "موظف استقبال", 280, "not_applicable", "Clinic front desk, Sunday to Thursday, 8 to 4.", "استقبال عيادة، من 8 إلى 4.", {}),
    ("Heavy truck driver", "سائق شاحنة", 320, "not_applicable", "Valid heavy licence, local deliveries, monthly salary shown.", "رخصة ثقيل سارية، توصيل داخلي.", {}),
    ("Graphic designer", "مصمم جرافيك", 400, "not_applicable", "In-house brand work, Sunday to Thursday.", "عمل هوية داخلي، من الأحد إلى الخميس.", {}),
    ("Nursery teacher", "معلمة حضانة", 300, "not_applicable", "Ages 3 to 5, Arabic and English songs and play.", "أعمار 3 إلى 5، لعب وأناشيد.", {}),
    ("Warehouse storekeeper", "أمين مستودع", 260, "not_applicable", "Stock counts, forklift licence is an advantage.", "جرد، رخصة رافعة ميزة.", {}),
    ("Chef for a small kitchen", "طباخ لمطبخ صغير", 350, "not_applicable", "Arabic and grill menu, six days. Monthly salary shown.", "قائمة عربية ومشاوي. الراتب شهري.", {}),
    ("Customer support officer", "موظف دعم عملاء", 330, "not_applicable", "Phone and chat, Arabic required, English useful.", "هاتف ومحادثة، العربية مطلوبة.", {}),
]

catalog["jobs-part-time"] = [
    ("Evening shop cashier", "كاشير محل مسائي", 180, "not_applicable", "4 pm to 10 pm, four days. Monthly amount shown.", "من 4 إلى 10، أربعة أيام. المبلغ شهري.", {}),
    ("Weekend tutor assistant", "مساعد مدرس نهاية الأسبوع", 120, "not_applicable", "Saturday classes, maths for intermediate students.", "حصص السبت، رياضيات للمتوسط.", {}),
    ("Cafe barista mornings", "باريستا صباحي", 160, "not_applicable", "Three mornings a week, training given.", "ثلاثة صباحات، مع تدريب.", {}),
    ("Delivery rider evenings", "موصل طلبات مساءً", 200, "not_applicable", "Own motorcycle, Kuwait areas, fuel discussed.", "دراجة خاصة، المناطق داخل الكويت.", {}),
    ("Clinic receptionist afternoons", "استقبال عيادة بعد الظهر", 150, "not_applicable", "Sunday, Tuesday, Thursday.", "الأحد والثلاثاء والخميس.", {}),
    ("Event usher", "منظم مناسبات", 8, "not_applicable", "Per event, about five hours, smart clothes.", "لكل مناسبة، نحو خمس ساعات.", {}),
    ("Gym floor assistant", "مساعد صالة رياضة", 140, "not_applicable", "Evenings, cleaning equipment and welcoming members.", "مساءً، تنظيف الأجهزة واستقبال.", {}),
    ("Arabic calligrapher stalls", "خطاط لأركان", 15, "not_applicable", "Per event, names and short phrases.", "لكل ركن، أسماء وعبارات قصيرة.", {}),
    ("Warehouse picker weekends", "تجهيز طلبات نهاية الأسبوع", 130, "not_applicable", "Friday and Saturday, standing work.", "الجمعة والسبت، عمل وقوف.", {}),
    ("Kids party helper", "مساعدة حفلات أطفال", 10, "not_applicable", "Per party, two to three hours.", "لكل حفلة، ساعتان إلى ثلاث.", {}),
]

catalog["jobs-freelance"] = [
    ("Freelance social media", "إدارة حسابات حرة", 150, "not_applicable", "Per month for one small shop, three posts a week.", "شهرياً لمحل صغير، ثلاث منشورات.", {}),
    ("Wedding film editor", "مونتير أفراح", 80, "not_applicable", "Per film, highlights of about three minutes.", "لكل فيلم، ملخص نحو ثلاث دقائق.", {}),
    ("Logo design", "تصميم شعار", 40, "not_applicable", "Two concepts and one revision.", "فكرتان وتعديل واحد.", {}),
    ("Arabic translator", "مترجم عربي", 10, "not_applicable", "Per page, general documents, not legal stamps.", "للصفحة، مستندات عامة.", {}),
    ("Home cook for a diwaniya", "طباخ منزلي لديوانية", 60, "not_applicable", "One dinner for about twenty, menu agreed first.", "عشاء لنحو عشرين، القائمة تتفق أولاً.", {}),
    ("Photographer half day", "مصور نصف يوم", 70, "not_applicable", "Up to four hours, edited set.", "حتى أربع ساعات، صور معدلة.", {}),
    ("Excel bookkeeping", "تنظيم دفاتر إكسل", 50, "not_applicable", "One month of a small shop's sales sheet.", "شهر لمبيعات محل صغير.", {}),
    ("Voice over Arabic", "تعليق صوتي عربي", 25, "not_applicable", "Up to two minutes, one revision.", "حتى دقيقتين، تعديل واحد.", {}),
    ("Furniture assembly visits", "زيارات تركيب أثاث", 15, "not_applicable", "Per visit, one or two flat-pack items.", "للزيارة، قطعة أو قطعتان.", {}),
    ("Private driver by the hour", "سائق خاص بالساعة", 5, "not_applicable", "Own car or the client's, inside Kuwait.", "سيارته أو سيارة العميل، داخل الكويت.", {}),
]

catalog["jobs-remote"] = [
    ("Remote customer chat", "دعم محادثة عن بعد", 300, "not_applicable", "Arabic shifts from home, monthly salary shown.", "ورديات عربية من البيت. الراتب شهري.", {}),
    ("Bilingual content writer", "كاتب محتوى ثنائي اللغة", 250, "not_applicable", "Eight articles a month, Arabic and English.", "ثماني مقالات شهرياً.", {}),
    ("Data entry from home", "إدخال بيانات من البيت", 180, "not_applicable", "Spreadsheets, Sunday to Thursday mornings.", "جداول، صباح الأحد إلى الخميس.", {}),
    ("Online maths tutor", "مدرس رياضيات أونلاين", 8, "not_applicable", "Per hour, secondary school, Zoom.", "للساعة، ثانوي.", {}),
    ("Remote bookkeeper", "محاسب عن بعد", 350, "not_applicable", "Monthly close for a small trading company.", "إقفال شهري لشركة تجارية صغيرة.", {}),
    ("UI designer contract", "مصمم واجهات بعقد", 400, "not_applicable", "One product screen set per month.", "مجموعة شاشات شهرياً.", {}),
    ("Arabic proofreader", "مدقق لغوي عربي", 200, "not_applicable", "About twenty pages a week from home.", "نحو عشرين صفحة أسبوعياً.", {}),
    ("Social ads operator", "مشغل إعلانات", 280, "not_applicable", "One ad account, weekly report.", "حساب إعلانات واحد وتقرير أسبوعي.", {}),
    ("Transcription Arabic", "تفريغ صوتي عربي", 6, "not_applicable", "Per audio hour, clear speech.", "لكل ساعة صوت واضحة.", {}),
    ("Virtual assistant", "مساعد افتراضي", 220, "not_applicable", "Email and calendar, twenty hours a week.", "بريد وجدول، عشرون ساعة أسبوعياً.", {}),
]

catalog["education-tutoring"] = [
    ("Maths tutoring grade 10", "رياضيات صف عاشر", 8, "not_applicable", "Per hour at the student's home in Kuwait.", "للساعة في بيت الطالب داخل الكويت.", {}),
    ("English conversation", "محادثة إنجليزية", 6, "not_applicable", "Per hour, adults, focus on speaking.", "للساعة، كبار، تركيز على الحديث.", {}),
    ("Arabic for non-native children", "عربي لأطفال غير ناطقين", 7, "not_applicable", "Per hour, reading and writing basics.", "للساعة، قراءة وكتابة أساسية.", {}),
    ("Physics grade 12", "فيزياء صف ثاني عشر", 10, "not_applicable", "Per hour, school curriculum, problem practice.", "للساعة، منهج المدرسة وحل مسائل.", {}),
    ("Quran reading for children", "تلاوة قرآن للأطفال", 5, "not_applicable", "Per hour, tajweed basics, at home.", "للساعة، تجويد مبسط، في البيت.", {}),
    ("French beginner", "فرنسي للمبتدئين", 8, "not_applicable", "Per hour, adults, alphabet to simple dialogue.", "للساعة، كبار، من الحروف إلى حوار بسيط.", {}),
    ("Primary science", "علوم ابتدائي", 6, "not_applicable", "Per hour, grades 4 to 6.", "للساعة، صفوف 4 إلى 6.", {}),
    ("IELTS writing", "كتابة آيلتس", 12, "not_applicable", "Per hour, task 1 and task 2 feedback.", "للساعة، مراجعة المهمتين.", {}),
    ("Accounting basics", "مبادئ محاسبة", 9, "not_applicable", "Per hour, college introductory course.", "للساعة، مقرر جامعي تمهيدي.", {}),
    ("Piano for beginners", "بيانو للمبتدئين", 10, "not_applicable", "Per hour, keyboard required at the home.", "للساعة، يلزم أورغ في البيت.", {}),
]

catalog["education-courses"] = [
    ("Excel for office staff", "إكسل لموظفي المكاتب", 40, "not_applicable", "Four evenings, formulas and pivot tables.", "أربع أمسيات، معادلات وجداول محورية.", {}),
    ("Beginner photography", "تصوير للمبتدئين", 60, "not_applicable", "Three sessions, bring any camera or phone.", "ثلاث جلسات، أي كاميرا أو جوال.", {}),
    ("Arabic calligraphy course", "دورة خط عربي", 45, "not_applicable", "Ruqaa basics, six hours, tools list sent first.", "رقعة، ست ساعات.", {}),
    ("Home baking weekend", "خبز منزلي في عطلة", 35, "not_applicable", "One Saturday, bread and a simple cake.", "سبت واحد، خبز وكيك بسيط.", {}),
    ("Spoken English intensive", "إنجليزي مكثف للمحادثة", 80, "not_applicable", "Ten hours over two weeks, small group.", "عشر ساعات في أسبوعين، مجموعة صغيرة.", {}),
    ("Intro to Python", "مقدمة بايثون", 90, "not_applicable", "Five sessions, laptop required.", "خمس جلسات، يلزم لابتوب.", {}),
    ("First aid awareness", "توعية إسعاف أولي", 30, "not_applicable", "One day, adult learners, certificate of attendance only.", "يوم واحد، شهادة حضور فقط.", {}),
    ("Social media for shops", "سوشال ميديا للمحلات", 50, "not_applicable", "Two evenings, posting and simple ads.", "أمسيتان، نشر وإعلانات بسيطة.", {}),
    ("Kids robotics club", "نادي روبوت للأطفال", 70, "not_applicable", "Four Saturdays, ages 9 to 12, kit used in class.", "أربعة سبتات، أعمار 9 إلى 12.", {}),
    ("Watercolour afternoon", "ألوان مائية بعد الظهر", 25, "not_applicable", "One session, paper included, brushes extra.", "جلسة واحدة، الورق مشمول.", {}),
]

catalog["education-books"] = [
    ("Grade 11 maths textbook", "كتاب رياضيات صف 11", 3, "used", "School edition, light highlighting.", "طبعة مدرسية، تظليل خفيف.", {}),
    ("Arabic stories for children", "قصص عربية للأطفال", 2, "like_new", "Set of five picture books.", "خمس قصص مصورة.", {}),
    ("IELTS practice book", "كتاب تدريب آيلتس", 4, "used", "Cambridge style practice, answers written in pencil.", "تدريبات، إجابات بقلم رصاص.", {}),
    ("University physics volume", "مجلد فيزياء جامعي", 8, "used", "Introductory mechanics, cover intact.", "ميكانيكا تمهيدية.", {}),
    ("Cookbook Kuwaiti dishes", "كتاب أكلات كويتية", 5, "like_new", "Home recipes, colour photos.", "وصفات بيتية، صور ملونة.", {}),
    ("English graded readers", "قصص إنجليزية متدرجة", 3, "used", "Pack of eight, intermediate level.", "ثماني قصص، مستوى متوسط.", {}),
    ("Quran with colour tajweed", "مصحف تجويد ملون", 4, "like_new", "Medium size, hardcover.", "مقاس متوسط، غلاف صلب.", {}),
    ("Accounting principles", "مبادئ المحاسبة", 6, "used", "University text, some notes in the margins.", "كتاب جامعي، ملاحظات على الهامش.", {}),
    ("Atlas for school", "أطلس مدرسي", 2, "used", "Arabic labels, maps complete.", "عناوين عربية، الخرائط كاملة.", {}),
    ("Dictionary Arabic English", "قاموس عربي إنجليزي", 3, "used", "Pocket size, cover worn, pages complete.", "مقاس جيب، الغلاف مستعمل.", {}),
]

catalog["education-supplies"] = [
    ("A4 copy paper box", "كرتون ورق A4", 4, "new", "Five reams, 80 gsm.", "خمس رزم، 80 غرام.", {}),
    ("Geometry set", "طقم هندسة", 1.500, "new", "Compass, ruler, protractor, in a tin.", "فرجار ومسطرة ومنقلة.", {}),
    ("Coloured pencils 24", "أقلام ملونة 24", 2, "new", "For school, sharpened.", "للمدرسة، مبرية.", {}),
    ("Scientific calculator", "آلة حاسبة علمية", 6, "used", "School approved style, battery new.", "مناسبة للمدرسة، بطارية جديدة.", {}),
    ("Whiteboard markers pack", "أقلام سبورة", 1, "new", "Eight colours, dry erase.", "ثمانية ألوان.", {}),
    ("Binder and dividers", "ملف وفواصل", 1.500, "new", "A4 ring binder, five dividers.", "ملف حلقات وخمسة فواصل.", {}),
    ("School backpack navy", "شنطة مدرسية كحلي", 5, "new", "Padded laptop sleeve, for intermediate students.", "جيب لابتوب مبطن.", {}),
    ("Art sketch pad", "كراسة رسم", 1, "new", "A3, 20 sheets, 160 gsm.", "A3، 20 ورقة.", {}),
    ("Sticky notes tower", "برج ملاحظات لاصقة", 0.750, "new", "Twelve pads, mixed colours.", "اثنتا عشرة نوتة.", {}),
    ("Pencil case filled", "مقلمة معبأة", 2.500, "new", "Pens, pencils, eraser, sharpener.", "أقلام وممحاة وبراية.", {}),
]

catalog["miscellaneous-collectibles"] = [
    ("Kuwait postage set 1960s", "طوابع كويت الستينات", 25, "used", "Twelve used stamps in a stock card, not graded.", "اثنا عشر طابعاً مستعملاً، غير مصنفة.", {}),
    ("Old pearl diving photo", "صورة غوص قديمة", 15, "used", "Reprint of a harbour scene, framed.", "إعادة طباعة لمشهد الميناء، مؤطرة.", {}),
    ("Silver coin one dinar", "عملة فضية دينار", 40, "used", "Commemorative, capsule, circulation wear.", "تذكارية، في كبسولة.", {}),
    ("Vintage radio transistor", "راديو ترانزيستور قديم", 20, "used", "Works on batteries, dial lights.", "يعمل بالبطاريات.", {}),
    ("Football scarf 1990s", "وشاح كرة من التسعينات", 8, "used", "Local club colours, no modern tags.", "ألوان ناد محلي.", {}),
    ("Brass dallah", "دلة نحاس", 30, "used", "Traditional coffee pot, polished, 25 cm.", "دلة تقليدية، 25 سم.", {}),
    ("Map of old Kuwait", "خريطة الكويت القديمة", 12, "used", "Paper print, 1970s roads, framed.", "طباعة ورق، طرق السبعينات.", {}),
    ("Film camera point and shoot", "كاميرا فيلم صغيرة", 18, "used", "35 mm, untested with a roll, cosmetically good.", "35 ملم، لم تجرب بفيلم.", {}),
    ("Enamel tray floral", "صينية مينا مزهرة", 10, "used", "Round, 30 cm, small chip on the rim.", "دائرية 30 سم، شظية صغيرة على الحافة.", {}),
    ("Matchbox car set", "طقم سيارات صغيرة", 14, "used", "Eight die-cast cars from the 1980s, played with.", "ثماني سيارات من الثمانينات.", {}),
]

catalog["miscellaneous-tools"] = [
    ("Cordless drill 18V", "دريل لاسلكي 18 فولت", 25, "used", "Two batteries, charger, chuck works.", "بطاريتان وشاحن.", {}),
    ("Socket set 40 piece", "طقم بكس 40 قطعة", 15, "used", "Metric, case cracked but complete.", "متري، العلبة مشققة والطقم كامل.", {}),
    ("Circular saw", "منشار دائري", 30, "used", "Corded, 7 inch, blade is new.", "بسلك، 7 إنش، شفرة جديدة.", {}),
    ("Ladder aluminium 6 step", "سلم ألمنيوم 6 درجات", 18, "used", "Folds, locks hold.", "يطوى، الأقفال تمسك.", {}),
    ("Measuring laser", "مقياس ليزر", 12, "used", "20 metre range, battery included.", "مدى 20 متر.", {}),
    ("Angle grinder", "صاروخ جلخ", 16, "used", "4.5 inch, guard included, disc extra.", "4.5 إنش، مع الواقي.", {}),
    ("Tool box steel", "صندوق عدة حديد", 10, "used", "Three trays, some hand tools inside.", "ثلاث صواني، مع عدة يدوية.", {}),
    ("Pipe wrench 18 inch", "مفتاح مواسير 18", 8, "used", "Steel, jaws align.", "حديد، الفكان ينطبقان.", {}),
    ("Heat gun", "مسطرة هواء ساخن", 9, "used", "Two speeds, for paint and shrink.", "سرعتان.", {}),
    ("Work gloves and glasses", "قفازات ونظارة عمل", 4, "new", "Three pairs of gloves and one clear glasses.", "ثلاثة قفازات ونظارة.", {}),
]

catalog["miscellaneous-free"] = [
    ("Moving boxes giveaway", "كراتين نقل مجاناً", 0, "used", "About fifteen flattened boxes, pickup this week.", "نحو خمس عشرة كرتونة، استلام هذا الأسبوع.", {}),
    ("Children books free", "كتب أطفال مجاناً", 0, "used", "Arabic picture books, ages about 4 to 8.", "قصص مصورة، أعمار نحو 4 إلى 8.", {}),
    ("Plastic chairs free", "كراسي بلاستيك مجاناً", 0, "used", "Four white chairs, one leg scuffed.", "أربعة بيضاء، رجل فيها خدش.", {}),
    ("Curtain rods free", "قضبان ستائر مجاناً", 0, "used", "Two extendable rods, finials included.", "قضيبان قابلان للتمديد.", {}),
    ("Flower pots free", "أحواض زرع مجاناً", 0, "used", "Six ceramic pots, plants not included.", "ستة أحواض، بدون نباتات.", {}),
    ("DVD films free", "أفلام دي في دي مجاناً", 0, "used", "A small box of family films, discs only.", "علبة صغيرة، الأقراص فقط.", {}),
    ("Office binders free", "ملفات مكتب مجاناً", 0, "used", "Ten empty ring binders.", "عشرة ملفات فارغة.", {}),
    ("Baby clothes bundle", "ملابس رضيع مجاناً", 0, "used", "Washed, 0 to 6 months, about twenty pieces.", "مغسولة، 0 إلى 6 أشهر.", {}),
    ("Magazines stack free", "مجلات مجاناً", 0, "used", "Design magazines, last three years.", "مجلات تصميم، ثلاث سنوات.", {}),
    ("Wooden pallet free", "طبلي خشب مجاناً", 0, "used", "One clean pallet, pickup from a yard.", "طبلي واحد نظيف، استلام من الحوش.", {}),
]

catalog["miscellaneous-other"] = [
    ("Pressure washer", "مضخة غسيل ضغط", 35, "used", "Electric, hose and gun, for a yard.", "كهرباء، لاي ومسدس.", {}),
    ("Sewing machine domestic", "ماكينة خياطة منزلية", 40, "used", "Straight and zigzag, pedal included.", "غرزة مستقيمة وزجزاج.", {}),
    ("Vacuum cleaner bagless", "مكنسة بدون أكياس", 22, "used", "1600 watt, tools for sofa and floor.", "1600 واط، ملحقات كنب وأرض.", {}),
    ("Iron and board", "مكواة وطاولة كوي", 8, "used", "Steam iron works, board cover faded.", "المكواة تعمل، غطاء الطاولة باهت.", {}),
    ("Dehumidifier small", "مزيل رطوبة صغير", 28, "used", "For one room, tank 2 litres.", "لغرفة، خزان 2 لتر.", {}),
    ("Safe box digital", "خزنة رقمية صغيرة", 30, "used", "For documents, reset instructions included.", "للأوراق، مع طريقة التصفير.", {}),
    ("Luggage set three", "طقم حقائب ثلاث", 25, "used", "Hard shell, one wheel replaced.", "قشرة صلبة، عجلة مبدلة.", {}),
    ("Blender 1.5 litre", "خلاط 1.5 لتر", 10, "used", "Two speeds, jar has no cracks.", "سرعتان، الكوب سليم.", {}),
    ("Air purifier", "منقي هواء", 32, "used", "For a bedroom, filter has a few months left.", "لغرفة نوم، الفلتر فيه أشهر.", {}),
    ("Extension lead 5 metre", "توصيلة 5 متر", 4, "new", "Four sockets, surge light, unused.", "أربع فيش، لم تستخدم.", {}),
]

# Fix the camping outdoor bench price that was stored as a string by rewriting that entry.
catalog["camping-outdoor"][5] = (
    "Folding bench two seats",
    "دنكة مقعدين",
    20,
    "used",
    "Wood slats, steel legs, for a tent side.",
    "خشب وأرجل حديد، لجانب الخيمة.",
    {},
)

missing = [slug for slug in SLUGS if slug not in catalog]
extra = [slug for slug in catalog if slug not in SLUGS]
if missing or extra:
    raise SystemExit(f"missing {missing} extra {extra}")

values = []
for slug in SLUGS:
    add(values, slug, catalog[slug])

root = Path(__file__).resolve().parents[2]
target = root / "supabase" / "seeds" / "demo_listings.sql"
header = r'''-- ALSOOR demo listings.
-- Sample data only. Run by hand in the Supabase SQL editor as the database
-- owner (postgres). Do not run as anon or authenticated.
--
-- The hosted database read on 4 Nov 2026 had 14 main categories and 64 leaf
-- subcategories, so this file expects 640 listings. When you run it, it
-- counts the active leaves again and fills any new leaf with clearly marked
-- sample copy.
--
-- It inserts only for the ALSOOR Demo account. It does not update or delete
-- customer listings. Running it again skips slots that already exist.
-- Listings are inserted already active, so the draft-to-active notification
-- is not queued. The demo account has every notification channel off, and
-- any notice or outbox row created during this transaction is removed
-- before commit.
-- No photos are attached, because a wrong picture would be misleading.
-- No reviews, ratings, messages, or payments are created.

begin;

do $seed$
declare
  v_owner uuid;
  v_country uuid;
  v_limit integer;
  v_live integer;
  v_leaves integer;
  v_company uuid;
  v_existing_company uuid;
  v_duration integer;
  v_expected integer;
  v_ready integer;
  v_bad integer;
begin
  if current_user in ('anon', 'authenticated', 'authenticator') then
    raise exception 'demo_seed_requires_database_owner'
      using errcode = '42501',
            detail = 'Run this script in the SQL editor as the database owner.';
  end if;

  select id into v_country from public.countries where code = 'KW';
  if v_country is null then
    raise exception 'kuwait_missing' using errcode = 'P0002';
  end if;

  select id into v_owner from auth.users where lower(email) = 'alsoor.demo@example.com';
  if v_owner is null then
    insert into auth.users (
      id, email, email_confirmed_at, aud, role, raw_user_meta_data, raw_app_meta_data
    ) values (
      gen_random_uuid(),
      'alsoor.demo@example.com',
      now(),
      'authenticated',
      'authenticated',
      '{"display_name":"ALSOOR Demo","preferred_language":"en"}'::jsonb,
      '{"provider":"email","providers":["email"]}'::jsonb
    )
    returning id into v_owner;
  end if;

  if not exists (select 1 from public.profiles where id = v_owner) then
    raise exception 'demo_profile_missing' using errcode = 'P0002',
      detail = 'The auth user exists but no profile was created.';
  end if;

  if (select display_name from public.profiles where id = v_owner) is distinct from 'ALSOOR Demo'
     and (select username from public.profiles where id = v_owner) is distinct from 'alsoor_demo' then
    raise exception 'demo_email_belongs_to_another_account' using errcode = '23505',
      detail = 'alsoor.demo@example.com is already used by another account.';
  end if;

  if exists (
    select 1 from public.profiles
    where lower(username) = 'alsoor_demo' and id <> v_owner
  ) then
    raise exception 'demo_username_taken' using errcode = '23505';
  end if;

  update public.profiles
  set display_name = 'ALSOOR Demo',
      username = 'alsoor_demo',
      bio = 'Demo account for ALSOOR sample listings. Not a seller.',
      account_type = 'personal',
      country_id = v_country,
      city_id = (select id from public.cities where country_id = v_country and slug = 'capital'),
      preferred_language = 'en'
  where id = v_owner;

  insert into public.notification_preferences (
    user_id, notification_type, in_app_enabled, push_enabled, email_enabled
  )
  select v_owner, kind, false, false, false
  from unnest(enum_range(null::public.notification_type)) as kind
  on conflict (user_id, notification_type) do update
  set in_app_enabled = false, push_enabled = false, email_enabled = false;

  select count(*) into v_leaves
  from public.categories c
  where c.is_active
    and not exists (select 1 from public.categories child where child.parent_id = c.id);

  select count(*) into v_live
  from public.listings l
  where l.owner_id = v_owner
    and l.company_id is null
    and l.status in ('active', 'reserved')
    and l.expires_at > now();

  v_limit := private.individual_active_listing_limit();
  v_company := null;
  if v_limit > 0 and v_live + (v_leaves * 10) > v_limit then
    select id into v_existing_company
    from public.companies
    where lower(slug) = 'alsoor-demo';
    if v_existing_company is not null
       and (select owner_id from public.companies where id = v_existing_company) <> v_owner then
      raise exception 'demo_company_slug_taken' using errcode = '23505';
    end if;
    if v_existing_company is null then
      insert into public.companies (
        slug, name_en, name_ar, description, country_id, city_id, phone, email,
        status, approved_at, license_expires_at, owner_id, created_by
      ) values (
        'alsoor-demo',
        'ALSOOR Demo',
        'السور تجريبي',
        'Demo company for sample listings. Not a real business.',
        v_country,
        (select id from public.cities where country_id = v_country and slug = 'capital'),
        '+96500000000',
        'alsoor.demo@example.com',
        'approved',
        now(),
        now() + interval '2 years',
        v_owner,
        v_owner
      )
      returning id into v_company;
    else
      v_company := v_existing_company;
    end if;
    if not private.company_can_publish(v_company) then
      raise exception 'demo_company_cannot_publish' using errcode = '23514',
        detail = 'The ALSOOR Demo company must stay approved with a future licence date.';
    end if;
  end if;

  select coalesce((select value from public.app_settings where key = 'listing_duration_days'), 7)
  into v_duration;

  create temp table demo_ctx on commit drop as
  select v_owner as owner_id, v_company as company_id, v_country as country_id, v_duration as duration_days;

  create temp table demo_catalog (
    slug text not null,
    n integer not null,
    title_en text not null,
    title_ar text not null,
    spec_en text not null,
    spec_ar text not null,
    price numeric(12, 3) not null,
    condition text not null,
    city_slug text not null,
    area_en text not null,
    area_ar text not null,
    gov_en text not null,
    gov_ar text not null,
    attributes jsonb not null,
    negotiable boolean not null,
    primary key (slug, n)
  ) on commit drop;
end
$seed$;

insert into demo_catalog (
  slug, n, title_en, title_ar, spec_en, spec_ar, price, condition,
  city_slug, area_en, area_ar, gov_en, gov_ar, attributes, negotiable
) values
'''

footer = r'''
;

insert into demo_catalog (
  slug, n, title_en, title_ar, spec_en, spec_ar, price, condition,
  city_slug, area_en, area_ar, gov_en, gov_ar, attributes, negotiable
)
select c.slug,
       n,
       c.name_en || ' sample ' || n,
       c.name_ar || ' نموذج ' || n,
       'Sample ' || c.name_en || ' listing for browsing ALSOOR. Not a real offer.',
       'إعلان تجريبي ضمن ' || c.name_ar || ' لتصفح السور. ليس عرضاً حقيقياً.',
       (10 + n)::numeric(12, 3),
       'not_applicable',
       (array['capital','hawalli','farwaniya','ahmadi','jahra','mubarak-al-kabeer'])[((n - 1) % 6) + 1],
       (array['Sharq','Salmiya','Khaitan','Fahaheel','Jahra','Sabah Al Salem'])[((n - 1) % 6) + 1],
       (array['شرق','السالمية','خيطان','الفحيحيل','الجهراء','صباح السالم'])[((n - 1) % 6) + 1],
       (array['Capital','Hawalli','Farwaniya','Ahmadi','Jahra','Mubarak Al-Kabeer'])[((n - 1) % 6) + 1],
       (array['العاصمة','حولي','الفروانية','الأحمدي','الجهراء','مبارك الكبير'])[((n - 1) % 6) + 1],
       '{}'::jsonb,
       true
from public.categories c
cross join generate_series(1, 10) as n
where c.is_active
  and not exists (select 1 from public.categories child where child.parent_id = c.id)
  and not exists (select 1 from demo_catalog d where d.slug = c.slug);

insert into public.listings (
  owner_id, company_id, category_id, country_id, city_id,
  title, description, price_kwd, is_negotiable, condition, attributes,
  status, published_at, ranked_at, expires_at, created_at,
  contact_phone, contact_phone_published
)
select ctx.owner_id,
       ctx.company_id,
       cat.id,
       ctx.country_id,
       city.id,
       'DEMO | ' || row.title_en || ' | ' || row.title_ar,
       format(
         E'DEMO LISTING for ALSOOR. Sample data only. Not a real offer. The phone number is not monitored.\n\n%s. %s Located in %s, %s.\n\n%s. %s الموقع: %s، %s.\n\n[ALSOOR-DEMO:%s:%s]',
         row.title_en, row.spec_en, row.area_en, row.gov_en,
         row.title_ar, row.spec_ar, row.area_ar, row.gov_ar,
         cat.slug, lpad(row.n::text, 2, '0')
       ),
       row.price,
       row.negotiable,
       row.condition::public.listing_condition,
       case
         when row.attributes = '{}'::jsonb then private.demo_listing_attributes(cat.id, row.n)
         else row.attributes || private.demo_listing_attributes(cat.id, row.n)
       end,
       'active',
       now() - make_interval(mins => row.n),
       now() - make_interval(mins => row.n),
       now() + make_interval(days => ctx.duration_days),
       now() - interval '3 hours',
       '+96500000000',
       true
from demo_catalog row
join demo_ctx ctx on true
join public.categories cat on cat.slug = row.slug and cat.is_active
join public.cities city on city.country_id = ctx.country_id and city.slug = row.city_slug
where not exists (
  select 1 from public.listings existing
  where existing.owner_id = ctx.owner_id
    and existing.description like ('%[ALSOOR-DEMO:' || cat.slug || ':' || lpad(row.n::text, 2, '0') || ']%')
)
  and not exists (
    select 1 from public.categories child where child.parent_id = cat.id
  );

do $check$
declare
  v_owner uuid;
  v_bad integer;
  v_ready integer;
  v_leaves integer;
begin
  select owner_id into v_owner from demo_ctx;

  delete from private.event_outbox e
  where e.created_at >= transaction_timestamp()
    and e.aggregate_id in (
      select l.id from public.listings l
      where l.owner_id = v_owner
        and l.description like '%[ALSOOR-DEMO:%'
    );

  delete from public.notifications n
  where n.created_at >= transaction_timestamp()
    and (
      n.user_id = v_owner
      or n.entity_id in (
        select l.id from public.listings l
        where l.owner_id = v_owner
          and l.description like '%[ALSOOR-DEMO:%'
      )
      or n.entity_id in (
        select c.id from public.companies c
        where c.owner_id = v_owner and lower(c.slug) = 'alsoor-demo'
      )
    );

  select count(*) into v_leaves
  from public.categories c
  where c.is_active
    and not exists (select 1 from public.categories child where child.parent_id = c.id);

  select count(*) into v_ready
  from public.categories c
  join lateral (
    select count(*) as n
    from public.listings l
    join demo_ctx ctx on l.owner_id = ctx.owner_id
    where l.category_id = c.id
      and l.status = 'active'
      and l.country_id = ctx.country_id
      and l.ranked_at is not null
      and l.expires_at > now()
      and l.description like ('%[ALSOOR-DEMO:' || c.slug || ':%')
  ) counts on true
  where c.is_active
    and not exists (select 1 from public.categories child where child.parent_id = c.id)
    and counts.n = 10;

  if v_ready is distinct from v_leaves then
    raise exception 'demo_seed_incomplete'
      using errcode = '23514',
            detail = format('%s of %s leaf categories have 10 active Kuwait demo listings.', v_ready, v_leaves);
  end if;

  select count(*) into v_bad
  from public.notifications n
  where n.created_at >= transaction_timestamp()
    and n.entity_id in (
      select l.id from public.listings l
      where l.owner_id = v_owner and l.description like '%[ALSOOR-DEMO:%'
    );
  if v_bad <> 0 then
    raise exception 'demo_seed_sent_notifications' using errcode = '23514';
  end if;

  raise notice 'ALSOOR demo listings ready: % leaves, % listings.', v_leaves, v_leaves * 10;
end
$check$;

commit;
'''

# The attribute helper must exist before the insert. Inject it before the catalog insert.
helper = r'''
drop function if exists pg_temp.demo_listing_attributes(uuid, integer, jsonb);
create function pg_temp.demo_listing_attributes(p_category uuid, p_n integer, p_existing jsonb)
returns jsonb
language sql
stable
set search_path = ''
as $$
  select coalesce(p_existing, '{}'::jsonb) || coalesce((
    select jsonb_object_agg(a.key, chosen.value)
    from public.category_attributes a
    cross join lateral (
      select case a.data_type
        when 'text' then to_jsonb(left(a.label_en, 40))
        when 'integer' then to_jsonb((
          greatest(coalesce(a.min_value, 0), least(coalesce(a.max_value, 100), coalesce(a.min_value, 0) + p_n))
        )::integer)
        when 'number' then to_jsonb(
          greatest(coalesce(a.min_value, 1), least(coalesce(a.max_value, 1000), coalesce(a.min_value, 1) + p_n))
        )
        when 'boolean' then to_jsonb((p_n % 2) = 0)
        when 'select' then to_jsonb(a.options -> ((p_n - 1) % jsonb_array_length(a.options)) ->> 'value')
        when 'multi_select' then jsonb_build_array(a.options -> 0 ->> 'value')
        when 'date' then to_jsonb('2024-06-01')
        else 'null'::jsonb
      end as value
    ) chosen
    where a.category_id = p_category
      and a.is_active
      and a.is_required
      and not (coalesce(p_existing, '{}'::jsonb) ? a.key)
  ), '{}'::jsonb)
$$;

'''
footer = footer.replace(
    """       case
         when row.attributes = '{}'::jsonb then private.demo_listing_attributes(cat.id, row.n)
         else row.attributes || private.demo_listing_attributes(cat.id, row.n)
       end,""",
    "       pg_temp.demo_listing_attributes(cat.id, row.n, row.attributes),",
)

sql = header + ",\n".join(values) + footer
# helper must be created before the insert that calls it. Place it after catalog insert's begin... 
# The catalog insert is in the middle. Put helper just before "insert into public.listings".
sql = sql.replace(
    "insert into public.listings (",
    helper + "insert into public.listings (",
    1,
)

# Drop the helper at the end of the transaction so it is not left around.
sql = sql.replace(
    "commit;\n",
    "drop function if exists pg_temp.demo_listing_attributes(uuid, integer, jsonb);\n\ncommit;\n",
)

target.write_text(sql)
print(f"wrote {target} ({len(values)} catalog rows, {target.stat().st_size} bytes)")
