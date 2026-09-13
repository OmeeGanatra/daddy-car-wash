-- Hindi for the catalogue.
--
-- A separate file rather than more columns in 01, for the reason 05 gives for
-- notifications: the English catalogue stays readable, and a translator can
-- work on this file alone.
--
-- Matched on slug, so a service added to 01 without a line here is simply not
-- updated — and shows in English, which is visible, rather than blank.

update zones as z set name_hi = v.name_hi
from (values
  ('Mulund & Thane',  'मुलुंड और ठाणे'),
  ('Andheri & Powai', 'अंधेरी और पवई'),
  ('South Bombay',    'दक्षिण मुंबई')
) as v(name, name_hi)
where z.name = v.name;

update service_categories as c set name_hi = v.name_hi
from (values
  ('exterior',    'बाहर की सफ़ाई'),
  ('interior',    'अंदर की सफ़ाई'),
  ('detailing',   'डिटेलिंग'),
  ('two-wheeler', 'दोपहिया')
) as v(slug, name_hi)
where c.slug = v.slug;

update services as s set name_hi = v.name_hi, description_hi = v.description_hi
from (values
  ('express-wash',    'एक्सप्रेस वॉश',
   'बाहर से जल्दी धुलाई, फ़ोम और सुखाई।'),
  ('foam-wash',       'फ़ोम वॉश',
   'स्नो फ़ोम, हाथ से धुलाई, टायर ड्रेसिंग और सुखाई।'),
  ('interior-detail', 'अंदर की डिटेलिंग',
   'वैक्यूम, डैशबोर्ड, सीट कवर और शीशे।'),
  ('full-detail',     'पूरी डिटेलिंग',
   'अंदर और बाहर दोनों, क्ले बार और वैक्स।'),
  ('ceramic-topup',   'सेरामिक टॉप-अप',
   'मौजूदा सेरामिक कोट पर दोबारा परत।'),
  ('bike-wash',       'बाइक वॉश',
   'पूरी दोपहिया धुलाई, चेन सफ़ाई और पॉलिश।')
) as v(slug, name_hi, description_hi)
where s.slug = v.slug;

update addons as a set name_hi = v.name_hi, description_hi = v.description_hi
from (values
  ('interior-vacuum',     'अंदर वैक्यूम',        'सीटें, मैट और डिक्की।'),
  ('tyre-polish',         'टायर पॉलिश',          'चारों टायरों पर ड्रेसिंग।'),
  ('dashboard-polish',    'डैशबोर्ड पॉलिश',      'यूवी से बचाने वाली फ़िनिश।'),
  ('engine-bay',          'इंजन बे सफ़ाई',       'ग्रीस हटाकर ड्रेसिंग।'),
  ('headlight-restore',   'हेडलाइट रिस्टोर',     'धुँधले लेंस को दोबारा साफ़ करना।'),
  ('pet-hair',            'पालतू बाल सफ़ाई',     'गहरे बैठे बालों के लिए ख़ास औज़ार।'),
  ('windshield-coating',  'विंडशील्ड कोटिंग',    'शीशे पर पानी रोकने वाली परत।'),
  ('chain-lube',          'चेन लुब्रिकेशन',      'चेन साफ़ करके दोबारा लुब्रिकेट।')
) as v(slug, name_hi, description_hi)
where a.slug = v.slug;
