export const administrationWhatsAppPhone = "96569663320";

export type RegistrationKind = "dealership" | "agency" | "rental";

export const registrationPages = [
  {
    kind: "dealership" as const,
    href: "/business/dealership",
    icon: "dealership",
    ar: "إضافة مكتب سيارات",
    en: "Add a car dealership",
  },
  {
    kind: "agency" as const,
    href: "/business/agency",
    icon: "agency",
    ar: "إضافة وكالة سيارات",
    en: "Add an official car agency",
  },
  {
    kind: "rental" as const,
    href: "/business/rental",
    icon: "rental",
    ar: "إضافة مكتب تأجير سيارات",
    en: "Add a car rental office",
  },
];

export function registrationCopy(kind: RegistrationKind, locale: "ar" | "en") {
  const english = locale === "en";
  if (kind === "agency") {
    return {
      title: english ? "Add an official car agency" : "إضافة وكالة سيارات",
      description: english
        ? "Add your agency inside ALSOOR and publish an unlimited number of agency cars for free."
        : "أضف وكالتك داخل تطبيق السور، واعرض سيارات الوكالة بعدد غير محدود من الإعلانات مجاناً.",
      stepsTitle: english ? "How to register" : "طريقة التسجيل",
      steps: english
        ? [
            "Open your ALSOOR account.",
            "Copy the user number from your profile.",
            "Contact ALSOOR administration through live support or WhatsApp.",
            "Send the user number and ask to add an official car agency.",
            "After administration approves and activates the agency, Manage my agency appears and you can manage the agency and its cars yourself.",
          ]
        : [
            "افتح حسابك في تطبيق السور.",
            "انسخ رقم المستخدم من ملفك الشخصي.",
            "تواصل مع إدارة السور عبر الدعم المباشر أو واتساب.",
            "أرسل رقم المستخدم واطلب إضافة وكالة سيارات.",
            "بعد موافقة الإدارة وتفعيل الوكالة، راح يظهر لك خيار \"إدارة وكالتي\" وتقدر تدير بيانات الوكالة وسياراتها بنفسك.",
          ],
      request: english
        ? "Please add an official car agency for profile number"
        : "أطلب إضافة وكالة سيارات. رقم المستخدم",
    };
  }
  if (kind === "rental") {
    return {
      title: english ? "Add a car rental office" : "إضافة مكتب تأجير سيارات",
      description: english
        ? "Add your car rental office inside ALSOOR for free, and publish an unlimited number of rental advertisements."
        : "أضف مكتب تأجير السيارات الخاص فيك داخل تطبيق السور مجاناً، وانشر سيارات التأجير بعدد غير محدود من الإعلانات.",
      stepsTitle: english ? "How to register" : "طريقة التسجيل",
      steps: english
        ? [
            "Open your ALSOOR account.",
            "Copy the user number from your profile.",
            "Contact ALSOOR administration through live support or WhatsApp.",
            "Send the user number and ask to activate a car rental office.",
            "After activation, Manage my rental office appears and you can add the office details and rental cars yourself.",
          ]
        : [
            "افتح حسابك في تطبيق السور.",
            "انسخ رقم المستخدم من ملفك الشخصي.",
            "تواصل مع إدارة السور عبر الدعم المباشر أو واتساب.",
            "أرسل رقم المستخدم واطلب تفعيل مكتب تأجير سيارات.",
            "بعد التفعيل، راح يظهر لك خيار \"إدارة مكتب التأجير\" وتقدر تضيف بيانات المكتب وسيارات التأجير بنفسك.",
          ],
      request: english
        ? "Please activate a car rental office for profile number"
        : "أطلب تفعيل مكتب تأجير سيارات. رقم المستخدم",
    };
  }
  return {
    title: english ? "Add a car dealership" : "إضافة مكتب سيارات",
    description: english
      ? "Open your own car dealership inside ALSOOR for free, and publish an unlimited number of car advertisements."
      : "افتح مكتب سيارات خاص فيك داخل تطبيق السور مجاناً، واعرض سياراتك بعدد غير محدود من الإعلانات.",
    stepsTitle: english ? "How to register" : "طريقة التسجيل",
    steps: english
      ? [
          "Open your ALSOOR account.",
          "Copy the user number shown on your profile.",
          "Contact ALSOOR administration through live support or WhatsApp.",
          "Send the user number and ask to activate a car dealership.",
          "After activation, Manage my dealership appears on your account. You can add the logo and details and publish cars yourself.",
        ]
      : [
          "افتح حسابك في تطبيق السور.",
          "انسخ رقم المستخدم الظاهر في ملفك الشخصي.",
          "تواصل مع إدارة السور عبر الدعم المباشر أو واتساب.",
          "أرسل رقم المستخدم واطلب تفعيل مكتب سيارات.",
          "بعد التفعيل، راح يظهر لك خيار \"إدارة مكتبي\" في حسابك، وتقدر تضيف شعار المكتب وبياناته وتنشر سياراتك بنفسك.",
        ],
    request: english
      ? "Please activate a car dealership for profile number"
      : "أطلب تفعيل مكتب سيارات. رقم المستخدم",
  };
}

/** Visible profile number only. A UUID or any non-numeric id is omitted. */
export function registrationWhatsAppHref(request: string, userNumber: string | number | null) {
  const number = String(userNumber ?? "").trim();
  const base = `https://wa.me/${administrationWhatsAppPhone}`;
  if (!/^\d{1,12}$/.test(number)) return base;
  return `${base}?text=${encodeURIComponent(`${request} ${number}`)}`;
}
