# Alalmie Tablet | العالمي تابلت

حالة المستند: مسودة مواصفات مستقلة، ليست برنامجًا مبنيًا أو محركات جاهزة. الوجهة: ALALMIE4 / Alalmie-Tablet (Private). لا نشر، لا Release، لا Build، لا واجهة في هذه المرحلة. لا تعديل على Alalmie Tool Pro.

## المرجع وفحصه
- الأرشيف: `SK_Tablet_Setup NEW 6.zip`.
- الملف الوحيد في الأرشيف الخارجي: `SK_Tablet_Setup.exe` (210144768 بايت).
- SHA-256 للمثبت (بحسب مستند الفحص السابق): `c94fcd4c389d12cd67af63fdbf5748e201626774bb4468496eb1537f92cdd669`.
- ظهرت سلاسل نصية داخل المثبت تتضمن `adb.exe` و`UsbDk` و`libusb` و`Samsung` و`MTP` و`Odin` بحسب الفحص السابق. هذه إشارات نصية فقط؛ لا تثبت وجود ملف مستقل أو محرك عامل أو حق إعادة توزيع. لم يتم تشغيل المثبت أو التحقق من المحركات داخله في هذا الفحص.
- MediaTek وQualcomm وSPD وردت في النقاش السابق؛ لم يتم تأكيد ملفاتها أو وظائفها في الفحص الحالي. لا تُعتبر قائمة أقسام معتمدة.

## خطة المكونات
| المكون | الدور المقترح | الحالة والمتطلبات |
|---|---|---|
| ADB | اكتشاف جهاز مصرح به وقراءة بياناته وإعادة تشغيله | اعتماد Android SDK Platform-Tools من مصدره الرسمي وفق ترخيصه، واختبار جهاز متصل ومصرح به |
| MTP | اكتشاف جهاز ونقل الملفات المصرح بها | واجهات Windows Portable Devices؛ لا يُفترض أن MTP يسمح بضبط المصنع |
| USB/COM | اكتشاف المنافذ وحالة الاتصال | Windows Device APIs؛ اختبار التعريفات والأجهزة الفعلية |
| LibUSB / UsbDk | خيارات اتصال USB عند الحاجة | التحقق من الترخيص والتوقيع والتوافق قبل اعتماد أي ملفات |
| Samsung Download | دعم الصيانة والتفليش الرسمي المتوافق | تحديد الموديلات والأدوات المصرح بها والتحقق من الحزم والتوقيعات |
| MediaTek / Qualcomm / SPD | مكونات محتملة للتوافق مع أجهزة محددة | لم تثبت من المرجع؛ لا تضاف أقسام أو محركات قبل تأكيد الحاجة والمصدر المسموح |

## مصفوفة الأزرار (محدّثة 2026-12-02)

### MTP / ADB
| الزر | الوظيفة | المحرك | الحالة |
|---|---|---|---|
| Read Info MTP | قراءة بيانات الجهاز (USB + ADB getprop: موديل، أندرويد، IMEI، تخزين) | TabletConnectivity + ADB | منفّذ — يحتاج اختبار جهاز حقيقي |
| Enter Download Mode | إدخال الجهاز في Download Mode عبر ADB reboot | ADB | منفّذ |
| Reboot Device | إعادة تشغيل الجهاز | ADB | منفّذ |
| Repair Serial | قراءة والتحقق من السيريال | ADB shell | منفّذ |
| Change SN / Change CSC | تغيير السيريال أو CSC عبر ADB | ADB shell | منفّذ |
| Remove MDM (ADB) | حذف حزم MDM من الجهاز | ADB pm uninstall | منفّذ |
| Alliance Shield X QR | فتح رابط Alliance Shield X | ADB am start | منفّذ |
| Enable ADB QR | تفعيل خيارات المطور و USB Debugging | ADB shell | منفّذ |

### T505 (SM-T505) — Snapdragon 662
| الزر | الوظيفة | المحرك | الحالة |
|---|---|---|---|
| Flash Dump EDL | تفليش firmware عبر EDL 9008 | bkerler/edl 3.52.1 + firehose | منفّذ — يحتاج اختبار |
| Format From Download | مسح userdata/cache عبر Heimdall | Heimdall 1.4.0 erase | منفّذ — يحتاج اختبار |
| Format+FRP+MDM EDL | مسح FRP + MDM + factory reset عبر EDL | bkerler/edl partition erase | منفّذ — يحتاج اختبار |

### T509 (SM-T509) — Unisoc T618
| الزر | الوظيفة | المحرك | الحالة |
|---|---|---|---|
| Convert To BROM MTP | تحويل الجهاز من MTP إلى BROM mode | ADB reboot bootloader | منفّذ — يحتاج اختبار |
| Fix+Handshake BROM | التحقق من اتصال BROM/SPD | Test-UnisocSpdMode + Get-UnisocSpdDevice | منفّذ |
| Format+FRP+MDM BROM | مسح FRP + MDM + factory reset عبر BROM | CmdDloader partition erase | منفّذ — يحتاج اختبار |
| Format+FRP Only | مسح FRP فقط عبر BROM | CmdDloader erase (frp, persist) | منفّذ — يحتاج اختبار |
| Flash Dump BROM | تفليش PAC firmware عبر SPD | CmdDloader -pac | منفّذ — يحتاج اختبار |

### X216 (SM-X216) — Snapdragon 695
| الزر | الوظيفة | المحرك | الحالة |
|---|---|---|---|
| Flash Dump EDL | تفليش firmware عبر EDL 9008 | bkerler/edl 3.52.1 + firehose | منفّذ — يحتاج اختبار |
| Format From Download | مسح userdata عبر Heimdall | Heimdall 1.4.0 erase | منفّذ — يحتاج اختبار |
| Format+FRP+MDM EDL | مسح FRP + MDM + factory reset عبر EDL | bkerler/edl partition erase | منفّذ — يحتاج اختبار |

### Fix Driver
| الزر | الوظيفة | الحالة |
|---|---|---|
| Samsung / Qualcomm 9008 / SPD / MediaTek VCOM / UsbDk | تثبيت تعريفات USB | منفّذ |
| Install All for T505 / T509 / X216 | تثبيت كل تعريفات الموديل | منفّذ |
| Check Installed Drivers | فحص التعريفات المثبتة | منفّذ |

### أزرار النظام
| الزر | الوظيفة | الحالة |
|---|---|---|
| STOP | إلغاء العملية الجارية وقتل الـ process الخارجي | منفّذ — يقتل العمليات الخارجية فعلياً |

## ميزات الحماية (محدّثة 2026-12-02)
- **التحقق من الموديل**: قبل أي عملية خطيرة (flash/format/erase)، يتم فحص الجهاز المتصل ومقارنته بالصفحة المفتوحة. تحذير واضح عند عدم التطابق.
- **منع العمليات المتزامنة**: لا يمكن تشغيل عمليتين في نفس الوقت.
- **تأكيد المستخدم**: كل عملية خطيرة تطلب تأكيد قبل البدء.
- **UI Events Processing**: استدعاء `Update-UIEvents` بين الخطوات الثقيلة لمنع تجمد الواجهة.
- **Assert-NotCancelled**: فحص الإلغاء بين كل خطوة في العمليات الطويلة.
- **تمييز حالات العملية**: 4 حالات واضحة بألوان مختلفة: Completed (أخضر) / Failed (أحمر) / Cancelled (أصفر) / Timeout (برتقالي).
- **Shared EngineState**: hashtable مشترك يحل مشكلة عزل `$script:` بين GUI والـ modules.
- **Async ReadToEnd**: قراءة stdout/stderr بـ `ReadToEndAsync()` لمنع deadlock مع مخرجات كبيرة.
- **Mock Test Suite**: 18 اختبار آلي يغطي كل السيناريوهات (نجاح/فشل/إلغاء/timeout/مخرجات كبيرة/تنظيف موارد).

## شروط الاعتماد
- مطابقة أسماء الأزرار والتبويبات والموديلات وترتيبها مع صور الواجهة الأصلية قبل اعتمادها.
- توثيق مصدر وترخيص وإصدار كل مكون قبل إدراجه. لا تُرفع ملفات SK التجارية أو محركات مجهولة الترخيص على أنها ملك المشروع.
- الاسترداد وإدارة الأجهزة عبر الطرق الرسمية المصرح بها فقط.
- لكل زر: المتطلبات، أسباب الفشل، اختبار نجاح وفشل، الجهاز والإصدار، سجل النتيجة. لا حالة «100% شغال» قبل اختبار حقيقي ناجح على الأجهزة المستهدفة.
- لا توجد محركات تنفيذية أو ملفات EXE مرفقة بهذا المستند؛ لا تمثل أسماء المكونات ضمانًا لتوافرها أو عملها.

## مصادر مرجعية للمكونات المستقلة
- Android SDK Platform-Tools: https://developer.android.com/tools/releases/platform-tools
- Windows Portable Devices: https://learn.microsoft.com/en-us/windows/win32/wpd_sdk/windows-portable-devices
- libusb: https://libusb.info/
- UsbDk: https://github.com/daynix/UsbDk
