-- ============================================================================
-- Seed Data for Educational ERP System
-- ============================================================================
-- Purpose: Insert default roles, modules, actions, permissions, and sample data
-- ============================================================================

-- ============================================================================
-- PART 1: ROLES WITH ROLE_CODES
-- ============================================================================

INSERT INTO roles (name, role_code, description) VALUES
('Admin', 'AD', 'System administrator with full access'),
('Principal', 'P', 'School principal with institute-wide access'),
('Vice Principal', 'VP', 'Vice principal with broad administrative access'),
('Class Teacher', 'CT', 'Teacher assigned to a specific class/section'),
('Subject Teacher', 'ST', 'Teacher teaching specific subjects'),
('Teacher', 'T', 'General teaching staff'),
('Student', 'S', 'Student enrolled in the institute'),
('Parent', 'PR', 'Parent or guardian of a student'),
('Staff', 'SF', 'Non-teaching staff member');

-- ============================================================================
-- PART 2: MODULES WITH MODULE_CODES
-- ============================================================================

INSERT INTO modules (name, module_code, description) VALUES
('Students', 'STU', 'Student management module'),
('Marks', 'MRK', 'Marks and grades management'),
('Attendance', 'ATT', 'Attendance tracking module'),
('Assignments', 'ASS', 'Assignment management'),
('Teachers', 'TCH', 'Teacher management module'),
('Parents', 'PAR', 'Parent management module'),
('Academic', 'ACD', 'Academic structure (classes, sections, subjects)'),
('Users', 'USR', 'User management module'),
('Reports', 'RPT', 'Reports and analytics');

-- ============================================================================
-- PART 3: ACTIONS WITH ACTION_CODES
-- ============================================================================

INSERT INTO actions (name, action_code, description) VALUES
('View', 'V', 'View/Read data'),
('Add', 'A', 'Create new records'),
('Update', 'U', 'Edit existing records'),
('Delete', 'D', 'Delete records'),
('Export', 'E', 'Export data to files'),
('Download', 'DL', 'Download files and documents');

-- ============================================================================
-- PART 4: MODULE FIELDS (For Granular Permissions)
-- ============================================================================

-- Students Module Fields
INSERT INTO module_fields (module_id, field_name, field_type, is_sensitive) 
SELECT 
    m.id,
    field_name,
    field_type,
    is_sensitive
FROM modules m
CROSS JOIN (VALUES
    ('first_name', 'String', false),
    ('middle_name', 'String', false),
    ('last_name', 'String', false),
    ('date_of_birth', 'Date', true),
    ('phone', 'Phone', true),
    ('address', 'String', true),
    ('father_name', 'String', false),
    ('mother_name', 'String', false)
) AS fields(field_name, field_type, is_sensitive)
WHERE m.module_code = 'STU';

-- Marks Module Fields
INSERT INTO module_fields (module_id, field_name, field_type, is_sensitive)
SELECT 
    m.id,
    field_name,
    field_type,
    is_sensitive
FROM modules m
CROSS JOIN (VALUES
    ('marks_obtained', 'Number', false),
    ('total_marks', 'Number', false),
    ('subject', 'String', false),
    ('term', 'String', false)
) AS fields(field_name, field_type, is_sensitive)
WHERE m.module_code = 'MRK';

-- Attendance Module Fields
INSERT INTO module_fields (module_id, field_name, field_type, is_sensitive)
SELECT 
    m.id,
    field_name,
    field_type,
    is_sensitive
FROM modules m
CROSS JOIN (VALUES
    ('attendance_date', 'Date', false),
    ('status', 'String', false)
) AS fields(field_name, field_type, is_sensitive)
WHERE m.module_code = 'ATT';

-- Assignments Module Fields
INSERT INTO module_fields (module_id, field_name, field_type, is_sensitive)
SELECT 
    m.id,
    field_name,
    field_type,
    is_sensitive
FROM modules m
CROSS JOIN (VALUES
    ('title', 'String', false),
    ('description', 'String', false),
    ('file_url', 'String', false),
    ('due_date', 'Date', false)
) AS fields(field_name, field_type, is_sensitive)
WHERE m.module_code = 'ASS';

-- Teachers Module Fields
INSERT INTO module_fields (module_id, field_name, field_type, is_sensitive)
SELECT 
    m.id,
    field_name,
    field_type,
    is_sensitive
FROM modules m
CROSS JOIN (VALUES
    ('first_name', 'String', false),
    ('middle_name', 'String', false),
    ('last_name', 'String', false),
    ('email', 'Email', true),
    ('phone', 'Phone', true),
    ('qualifications', 'String', false),
    ('specialization', 'String', false)
) AS fields(field_name, field_type, is_sensitive)
WHERE m.module_code = 'TCH';

-- Users Module Fields
INSERT INTO module_fields (module_id, field_name, field_type, is_sensitive)
SELECT 
    m.id,
    field_name,
    field_type,
    is_sensitive
FROM modules m
CROSS JOIN (VALUES
    ('unique_id', 'String', false),
    ('first_name', 'String', false),
    ('middle_name', 'String', false),
    ('last_name', 'String', false),
    ('email', 'Email', true),
    ('phone', 'Phone', true),
    ('status', 'String', false)
) AS fields(field_name, field_type, is_sensitive)
WHERE m.module_code = 'USR';

-- ============================================================================
-- PART 5: ROLE SCOPES
-- ============================================================================

-- Admin - Institute Wide
INSERT INTO role_scopes (role_id, scope_type, description)
SELECT id, 'InstituteWide', 'Full access to all data across the institute'
FROM roles WHERE role_code = 'AD';

-- Principal - Institute Wide
INSERT INTO role_scopes (role_id, scope_type, description)
SELECT id, 'InstituteWide', 'Full access to all academic and administrative data'
FROM roles WHERE role_code = 'P';

-- Vice Principal - Institute Wide
INSERT INTO role_scopes (role_id, scope_type, description)
SELECT id, 'InstituteWide', 'Broad access to academic and administrative data'
FROM roles WHERE role_code = 'VP';

-- Class Teacher - Class/Section Wise
INSERT INTO role_scopes (role_id, scope_type, description)
SELECT id, 'SectionWise', 'Access to data for assigned class/section'
FROM roles WHERE role_code = 'CT';

-- Subject Teacher - Subject Wise
INSERT INTO role_scopes (role_id, scope_type, description)
SELECT id, 'SubjectWise', 'Access to data for assigned subjects'
FROM roles WHERE role_code = 'ST';

-- Teacher - Subject Wise
INSERT INTO role_scopes (role_id, scope_type, description)
SELECT id, 'SubjectWise', 'Access to data for teaching subjects'
FROM roles WHERE role_code = 'T';

-- Student - Owned Data
INSERT INTO role_scopes (role_id, scope_type, description)
SELECT id, 'OwnedData', 'Access to own data only'
FROM roles WHERE role_code = 'S';

-- Parent - Owned Data
INSERT INTO role_scopes (role_id, scope_type, description)
SELECT id, 'OwnedData', 'Access to child data only'
FROM roles WHERE role_code = 'PR';

-- ============================================================================
-- PART 6: ROLE PERMISSIONS (role_module_action_field)
-- ============================================================================

-- Helper function to grant all permissions for a role on a module
CREATE OR REPLACE FUNCTION grant_full_module_access(
    p_role_code VARCHAR,
    p_module_code VARCHAR
) RETURNS void AS $$
BEGIN
    INSERT INTO role_module_action_field (role_id, module_id, action_id, field_id, is_allowed)
    SELECT 
        r.id AS role_id,
        m.id AS module_id,
        a.id AS action_id,
        mf.id AS field_id,
        true AS is_allowed
    FROM roles r
    CROSS JOIN modules m
    CROSS JOIN actions a
    CROSS JOIN module_fields mf
    WHERE r.role_code = p_role_code
    AND m.module_code = p_module_code
    AND mf.module_id = m.id
    ON CONFLICT (role_id, module_id, action_id, field_id) DO NOTHING;
END;
$$ LANGUAGE plpgsql;

-- Helper function to grant specific action permissions for a role on a module
CREATE OR REPLACE FUNCTION grant_module_action_access(
    p_role_code VARCHAR,
    p_module_code VARCHAR,
    p_action_codes VARCHAR[]
) RETURNS void AS $$
BEGIN
    INSERT INTO role_module_action_field (role_id, module_id, action_id, field_id, is_allowed)
    SELECT 
        r.id AS role_id,
        m.id AS module_id,
        a.id AS action_id,
        mf.id AS field_id,
        true AS is_allowed
    FROM roles r
    CROSS JOIN modules m
    CROSS JOIN actions a
    CROSS JOIN module_fields mf
    WHERE r.role_code = p_role_code
    AND m.module_code = p_module_code
    AND a.action_code = ANY(p_action_codes)
    AND mf.module_id = m.id
    ON CONFLICT (role_id, module_id, action_id, field_id) DO NOTHING;
END;
$$ LANGUAGE plpgsql;

-- ============================================================================
-- ADMIN PERMISSIONS (Full Access to Everything)
-- ============================================================================

SELECT grant_full_module_access('AD', 'STU');
SELECT grant_full_module_access('AD', 'MRK');
SELECT grant_full_module_access('AD', 'ATT');
SELECT grant_full_module_access('AD', 'ASS');
SELECT grant_full_module_access('AD', 'TCH');
SELECT grant_full_module_access('AD', 'PAR');
SELECT grant_full_module_access('AD', 'ACD');
SELECT grant_full_module_access('AD', 'USR');
SELECT grant_full_module_access('AD', 'RPT');

-- ============================================================================
-- PRINCIPAL PERMISSIONS (Full Access to Academic Data)
-- ============================================================================

SELECT grant_full_module_access('P', 'STU');
SELECT grant_full_module_access('P', 'MRK');
SELECT grant_full_module_access('P', 'ATT');
SELECT grant_full_module_access('P', 'ASS');
SELECT grant_full_module_access('P', 'TCH');
SELECT grant_full_module_access('P', 'PAR');
SELECT grant_full_module_access('P', 'ACD');
SELECT grant_module_action_access('P', 'USR', ARRAY['V', 'A', 'U']);
SELECT grant_full_module_access('P', 'RPT');

-- ============================================================================
-- VICE PRINCIPAL PERMISSIONS
-- ============================================================================

SELECT grant_full_module_access('VP', 'STU');
SELECT grant_full_module_access('VP', 'MRK');
SELECT grant_full_module_access('VP', 'ATT');
SELECT grant_full_module_access('VP', 'ASS');
SELECT grant_module_action_access('VP', 'TCH', ARRAY['V']);
SELECT grant_module_action_access('VP', 'PAR', ARRAY['V']);
SELECT grant_module_action_access('VP', 'ACD', ARRAY['V']);
SELECT grant_module_action_access('VP', 'USR', ARRAY['V']);
SELECT grant_full_module_access('VP', 'RPT');

-- ============================================================================
-- CLASS TEACHER PERMISSIONS
-- ============================================================================

-- Students: View all fields, Update non-sensitive
SELECT grant_module_action_access('CT', 'STU', ARRAY['V', 'E']);

-- Marks: View and Update
SELECT grant_module_action_access('CT', 'MRK', ARRAY['V', 'A', 'U', 'E']);

-- Attendance: Full access
SELECT grant_module_action_access('CT', 'ATT', ARRAY['V', 'A', 'U', 'E']);

-- Assignments: Full access
SELECT grant_module_action_access('CT', 'ASS', ARRAY['V', 'A', 'U', 'D']);

-- Teachers: View only
SELECT grant_module_action_access('CT', 'TCH', ARRAY['V']);

-- Reports: View and Export
SELECT grant_module_action_access('CT', 'RPT', ARRAY['V', 'E']);

-- ============================================================================
-- SUBJECT TEACHER PERMISSIONS
-- ============================================================================

-- Students: View basic info
SELECT grant_module_action_access('ST', 'STU', ARRAY['V']);

-- Marks: Full access for their subject
SELECT grant_module_action_access('ST', 'MRK', ARRAY['V', 'A', 'U', 'E']);

-- Attendance: View only
SELECT grant_module_action_access('ST', 'ATT', ARRAY['V']);

-- Assignments: Full access
SELECT grant_module_action_access('ST', 'ASS', ARRAY['V', 'A', 'U', 'D']);

-- Reports: View and Export
SELECT grant_module_action_access('ST', 'RPT', ARRAY['V', 'E']);

-- ============================================================================
-- TEACHER PERMISSIONS (General)
-- ============================================================================

-- Students: View basic info
SELECT grant_module_action_access('T', 'STU', ARRAY['V']);

-- Marks: View only
SELECT grant_module_action_access('T', 'MRK', ARRAY['V']);

-- Attendance: View only
SELECT grant_module_action_access('T', 'ATT', ARRAY['V']);

-- Assignments: View and Create
SELECT grant_module_action_access('T', 'ASS', ARRAY['V', 'A', 'U']);

-- ============================================================================
-- STUDENT PERMISSIONS (Own Data Only)
-- ============================================================================

-- Students: View own data (non-sensitive fields only)
INSERT INTO role_module_action_field (role_id, module_id, action_id, field_id, is_allowed)
SELECT 
    r.id AS role_id,
    m.id AS module_id,
    a.id AS action_id,
    mf.id AS field_id,
    true AS is_allowed
FROM roles r
CROSS JOIN modules m
CROSS JOIN actions a
CROSS JOIN module_fields mf
WHERE r.role_code = 'S'
AND m.module_code = 'STU'
AND a.action_code = 'V'
AND mf.is_sensitive = false
AND mf.module_id = m.id
ON CONFLICT (role_id, module_id, action_id, field_id) DO NOTHING;

-- Marks: View own marks
SELECT grant_module_action_access('S', 'MRK', ARRAY['V']);

-- Attendance: View own attendance
SELECT grant_module_action_access('S', 'ATT', ARRAY['V']);

-- Assignments: View and Download
SELECT grant_module_action_access('S', 'ASS', ARRAY['V', 'DL']);

-- ============================================================================
-- PARENT PERMISSIONS (Child's Data Only)
-- ============================================================================

-- Students: View child's data (non-sensitive fields)
INSERT INTO role_module_action_field (role_id, module_id, action_id, field_id, is_allowed)
SELECT 
    r.id AS role_id,
    m.id AS module_id,
    a.id AS action_id,
    mf.id AS field_id,
    true AS is_allowed
FROM roles r
CROSS JOIN modules m
CROSS JOIN actions a
CROSS JOIN module_fields mf
WHERE r.role_code = 'PR'
AND m.module_code = 'STU'
AND a.action_code = 'V'
AND mf.is_sensitive = false
AND mf.module_id = m.id
ON CONFLICT (role_id, module_id, action_id, field_id) DO NOTHING;

-- Marks: View child's marks
SELECT grant_module_action_access('PR', 'MRK', ARRAY['V']);

-- Attendance: View child's attendance
SELECT grant_module_action_access('PR', 'ATT', ARRAY['V']);

-- Assignments: View child's assignments
SELECT grant_module_action_access('PR', 'ASS', ARRAY['V', 'DL']);

-- ============================================================================
-- PART 7: ACADEMIC STRUCTURE SEED DATA
-- ============================================================================

-- Academic Year
INSERT INTO academic_years (year, start_date, end_date, is_active) VALUES
('2025-2026', '2025-04-01', '2026-03-31', true),
('2024-2025', '2024-04-01', '2025-03-31', false);

-- Classes (1-12)
INSERT INTO classes (name, grade_level) VALUES
('Class 1', 1),
('Class 2', 2),
('Class 3', 3),
('Class 4', 4),
('Class 5', 5),
('Class 6', 6),
('Class 7', 7),
('Class 8', 8),
('Class 9', 9),
('Class 10', 10),
('Class 11', 11),
('Class 12', 12);

-- Sections for each class (A, B, C)
INSERT INTO sections (class_id, name)
SELECT c.id, s.name
FROM classes c
CROSS JOIN (VALUES ('A'), ('B'), ('C')) AS s(name);

-- Subjects
INSERT INTO subjects (name, code) VALUES
('Mathematics', 'MATH'),
('Science', 'SCI'),
('English', 'ENG'),
('Social Studies', 'SST'),
('Hindi', 'HIN'),
('Computer Science', 'CS'),
('Physics', 'PHY'),
('Chemistry', 'CHEM'),
('Biology', 'BIO'),
('History', 'HIST'),
('Geography', 'GEO'),
('Physical Education', 'PE');

-- Terms for active academic year
INSERT INTO terms (academic_year_id, name, start_date, end_date)
SELECT 
    ay.id,
    term.name,
    term.start_date,
    term.end_date
FROM academic_years ay
CROSS JOIN (VALUES
    ('Term 1', '2025-04-01'::DATE, '2025-09-30'::DATE),
    ('Term 2', '2025-10-01'::DATE, '2026-03-31'::DATE)
) AS term(name, start_date, end_date)
WHERE ay.is_active = true;

-- ============================================================================
-- PART 8: SAMPLE DATA (Teachers, Students, Users)
-- ============================================================================

-- Sample Teachers
INSERT INTO teachers (first_name, middle_name, last_name, email, phone, qualifications, date_of_joining, specialization) VALUES
('Rajesh', 'Kumar', 'Sharma', 'rajesh.sharma@school.edu', '+91-9876543210', 'M.Sc. Mathematics, B.Ed.', '2020-06-15', 'Mathematics'),
('Priya', NULL, 'Patel', 'priya.patel@school.edu', '+91-9876543211', 'M.A. English, B.Ed.', '2019-07-01', 'English'),
('Amit', 'Singh', 'Verma', 'amit.verma@school.edu', '+91-9876543212', 'M.Sc. Physics, B.Ed.', '2021-04-10', 'Physics'),
('Sneha', NULL, 'Gupta', 'sneha.gupta@school.edu', '+91-9876543213', 'M.Sc. Chemistry, B.Ed.', '2020-08-20', 'Chemistry');

-- Sample Students
INSERT INTO students (first_name, middle_name, last_name, date_of_birth, phone, address, father_name, mother_name) VALUES
('Aarav', NULL, 'Kumar', '2010-05-15', '+91-9876543220', '123 MG Road, Delhi', 'Suresh Kumar', 'Anjali Kumar'),
('Diya', 'Rani', 'Singh', '2010-08-22', '+91-9876543221', '456 Park Street, Delhi', 'Vikram Singh', 'Kavita Singh'),
('Arjun', NULL, 'Patel', '2011-03-10', '+91-9876543222', '789 Lake View, Delhi', 'Mahesh Patel', 'Neha Patel'),
('Ananya', NULL, 'Sharma', '2010-12-05', '+91-9876543223', '321 Garden Lane, Delhi', 'Rakesh Sharma', 'Pooja Sharma');

-- ============================================================================
-- PART 9: SAMPLE USERS WITH UNIQUE_IDs
-- ============================================================================
-- Note: In production, these would be created via Supabase Auth + Edge Function
-- Format: TIME26{ROLE_CODE}{RANDOM}
-- TIME = Institute code (hardcoded), 26 = Year 2026

-- Create sample users (assuming auth.users entries exist)
-- In production, you'd first create users in Supabase Auth, then insert here

-- Admin User
INSERT INTO users (unique_id, first_name, middle_name, last_name, email, phone, role_id, status)
SELECT 
    'TIME26AD0001',
    'System',
    NULL,
    'Administrator',
    'admin@school.edu',
    '+91-9876540001',
    r.id,
    'Active'
FROM roles r WHERE r.role_code = 'AD';

-- Principal User
INSERT INTO users (unique_id, first_name, middle_name, last_name, email, phone, role_id, status)
SELECT 
    'TIME26P0002',
    'Dr. Ramesh',
    'Chandra',
    'Mehta',
    'principal@school.edu',
    '+91-9876540002',
    r.id,
    'Active'
FROM roles r WHERE r.role_code = 'P';

-- Class Teacher User (linked to teacher Rajesh Sharma)
INSERT INTO users (unique_id, first_name, middle_name, last_name, email, phone, role_id, status)
SELECT 
    'TIME26CT0003',
    'Rajesh',
    'Kumar',
    'Sharma',
    'rajesh.sharma@school.edu',
    '+91-9876543210',
    r.id,
    'Active'
FROM roles r WHERE r.role_code = 'CT';

-- Subject Teacher User (linked to teacher Priya Patel)
INSERT INTO users (unique_id, first_name, middle_name, last_name, email, phone, role_id, status)
SELECT 
    'TIME26ST0004',
    'Priya',
    NULL,
    'Patel',
    'priya.patel@school.edu',
    '+91-9876543211',
    r.id,
    'Active'
FROM roles r WHERE r.role_code = 'ST';

-- Student User (linked to student Aarav Kumar)
INSERT INTO users (unique_id, first_name, middle_name, last_name, email, phone, role_id, status)
SELECT 
    'TIME26S0005',
    'Aarav',
    NULL,
    'Kumar',
    'aarav.kumar@school.edu',
    '+91-9876543220',
    r.id,
    'Active'
FROM roles r WHERE r.role_code = 'S';

-- Parent User (linked to student Aarav Kumar's father)
INSERT INTO users (unique_id, first_name, middle_name, last_name, email, phone, role_id, status)
SELECT 
    'TIME26PR0006',
    'Suresh',
    NULL,
    'Kumar',
    'suresh.kumar@parent.edu',
    '+91-9876543230',
    r.id,
    'Active'
FROM roles r WHERE r.role_code = 'PR';

-- ============================================================================
-- PART 10: SAMPLE ENROLLMENTS
-- ============================================================================

-- Enroll sample students in sections
INSERT INTO enrollments (student_id, section_id, academic_year_id, roll_number, status)
SELECT 
    s.id AS student_id,
    sec.id AS section_id,
    ay.id AS academic_year_id,
    ROW_NUMBER() OVER (PARTITION BY sec.id ORDER BY s.id) AS roll_number,
    'Active' AS status
FROM students s
CROSS JOIN (
    SELECT sec.id 
    FROM sections sec
    JOIN classes c ON c.id = sec.class_id
    WHERE c.grade_level = 10 AND sec.name = 'A'
    LIMIT 1
) AS sec
CROSS JOIN (
    SELECT id FROM academic_years WHERE is_active = true LIMIT 1
) AS ay
LIMIT 4;

-- ============================================================================
-- PART 11: SAMPLE TEACHER ASSIGNMENTS
-- ============================================================================

-- Assign Rajesh Sharma as Class Teacher to Class 10-A
INSERT INTO teacher_assignments (teacher_id, section_id, academic_year_id, assignment_type, subject_id)
SELECT 
    t.id AS teacher_id,
    sec.id AS section_id,
    ay.id AS academic_year_id,
    'ClassTeacher' AS assignment_type,
    NULL AS subject_id
FROM teachers t
CROSS JOIN (
    SELECT sec.id 
    FROM sections sec
    JOIN classes c ON c.id = sec.class_id
    WHERE c.grade_level = 10 AND sec.name = 'A'
    LIMIT 1
) AS sec
CROSS JOIN (
    SELECT id FROM academic_years WHERE is_active = true LIMIT 1
) AS ay
WHERE t.email = 'rajesh.sharma@school.edu';

-- Assign Priya Patel as Subject Teacher for English to Class 10-A
INSERT INTO teacher_assignments (teacher_id, section_id, academic_year_id, assignment_type, subject_id)
SELECT 
    t.id AS teacher_id,
    sec.id AS section_id,
    ay.id AS academic_year_id,
    'SubjectTeacher' AS assignment_type,
    sub.id AS subject_id
FROM teachers t
CROSS JOIN (
    SELECT sec.id 
    FROM sections sec
    JOIN classes c ON c.id = sec.class_id
    WHERE c.grade_level = 10 AND sec.name = 'A'
    LIMIT 1
) AS sec
CROSS JOIN (
    SELECT id FROM academic_years WHERE is_active = true LIMIT 1
) AS ay
CROSS JOIN (
    SELECT id FROM subjects WHERE code = 'ENG' LIMIT 1
) AS sub
WHERE t.email = 'priya.patel@school.edu';

-- ============================================================================
-- PART 12: INSTITUTE SETTINGS
-- ============================================================================

INSERT INTO institute_settings (key, value) VALUES
('institute_name', '{"name": "The International Model School", "code": "TIME"}'),
('institute_address', '{"address": "123 Education Avenue, New Delhi, India", "pincode": "110001"}'),
('institute_contact', '{"phone": "+91-11-12345678", "email": "info@school.edu", "website": "https://www.school.edu"}'),
('academic_settings', '{"passing_marks": 33, "max_marks": 100, "grading_system": "percentage"}'),
('attendance_settings', '{"minimum_required": 75, "track_teacher_attendance": true}');

-- ============================================================================
-- PART 13: FEATURE FLAGS
-- ============================================================================

INSERT INTO feature_flags (feature_name, is_enabled, description) VALUES
('student_portal', true, 'Enable student self-service portal'),
('parent_portal', true, 'Enable parent portal access'),
('online_assignments', true, 'Enable online assignment submission'),
('mobile_app', false, 'Enable mobile app access'),
('sms_notifications', true, 'Enable SMS notifications for parents'),
('email_notifications', true, 'Enable email notifications'),
('biometric_attendance', false, 'Enable biometric attendance system'),
('fee_management', true, 'Enable fee management module');

-- ============================================================================
-- CLEANUP: Drop helper functions
-- ============================================================================

DROP FUNCTION IF EXISTS grant_full_module_access(VARCHAR, VARCHAR);
DROP FUNCTION IF EXISTS grant_module_action_access(VARCHAR, VARCHAR, VARCHAR[]);

-- ============================================================================
-- VERIFICATION QUERIES
-- ============================================================================

-- Uncomment to verify data insertion

-- SELECT 'Roles Count:' AS info, COUNT(*) AS count FROM roles;
-- SELECT 'Modules Count:' AS info, COUNT(*) AS count FROM modules;
-- SELECT 'Actions Count:' AS info, COUNT(*) AS count FROM actions;
-- SELECT 'Module Fields Count:' AS info, COUNT(*) AS count FROM module_fields;
-- SELECT 'Permissions Count:' AS info, COUNT(*) AS count FROM role_module_action_field;
-- SELECT 'Users Count:' AS info, COUNT(*) AS count FROM users;
-- SELECT 'Teachers Count:' AS info, COUNT(*) AS count FROM teachers;
-- SELECT 'Students Count:' AS info, COUNT(*) AS count FROM students;
-- SELECT 'Enrollments Count:' AS info, COUNT(*) AS count FROM enrollments;

-- ============================================================================
-- END OF SEED DATA
-- ============================================================================
