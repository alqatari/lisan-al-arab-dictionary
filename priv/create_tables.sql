-- Create letter_meanings table
CREATE TABLE IF NOT EXISTS letter_meanings (
    letter TEXT PRIMARY KEY,
    meanings TEXT,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_by TEXT
);

-- Create admin_audit_log table
CREATE TABLE IF NOT EXISTS admin_audit_log (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    action TEXT NOT NULL,
    letter TEXT,
    old_meanings TEXT,
    new_meanings TEXT,
    admin_username TEXT NOT NULL,
    admin_ip TEXT,
    timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Insert initial letter meanings (if table is empty)
INSERT OR IGNORE INTO letter_meanings (letter, meanings, updated_by) VALUES
('ا', '["الألف", "البداية", "الأصل"]', 'system'),
('ب', '["الباء", "البيت", "البناء"]', 'system'),
('ت', '["التاء", "التمام", "التكميل"]', 'system'),
('ث', '["الثاء", "الثبات", "الثقل"]', 'system'),
('ج', '["الجيم", "الجمع", "الجمال"]', 'system'),
('ح', '["الحاء", "الحياة", "الحرارة"]', 'system'),
('خ', '["الخاء", "الخير", "الخروج"]', 'system'),
('د', '["الدال", "الدلالة", "الدوام"]', 'system'),
('ذ', '["الذال", "الذكر", "الذهاب"]', 'system'),
('ر', '["الراء", "الرجوع", "الرحمة"]', 'system'),
('ز', '["الزاي", "الزيادة", "الزينة"]', 'system'),
('س', '["السين", "السير", "السلام"]', 'system'),
('ش', '["الشين", "الشمول", "الشدة"]', 'system'),
('ص', '["الصاد", "الصدق", "الصبر"]', 'system'),
('ض', '["الضاد", "الضوء", "الضرورة"]', 'system'),
('ط', '["الطاء", "الطهارة", "الطيب"]', 'system'),
('ظ', '["الظاء", "الظهور", "الظل"]', 'system'),
('ع', '["العين", "العلم", "العمل"]', 'system'),
('غ', '["الغين", "الغيب", "الغنى"]', 'system'),
('ف', '["الفاء", "الفتح", "الفضل"]', 'system'),
('ق', '["القاف", "القوة", "القدر"]', 'system'),
('ك', '["الكاف", "الكمال", "الكرم"]', 'system'),
('ل', '["اللام", "اللطف", "اللقاء"]', 'system'),
('م', '["الميم", "المعنى", "الملك"]', 'system'),
('ن', '["النون", "النور", "النصر"]', 'system'),
('ه', '["الهاء", "الهداية", "الهيبة"]', 'system'),
('و', '["الواو", "الوصل", "الوفاء"]', 'system'),
('ي', '["الياء", "اليقين", "اليسر"]', 'system');