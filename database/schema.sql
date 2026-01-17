-- ============================================================================
-- Educational ERP System - PostgreSQL Database Schema
-- ============================================================================
-- Version: 1.0.0
-- Database: PostgreSQL 15+ with Supabase
-- Description: Complete schema for single-institute Educational ERP with 
--              field-level, scope-based RBAC and unique_id-based authentication
-- ============================================================================

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ============================================================================
-- PART 1: AUTHENTICATION & BASIC PROFILE
-- ============================================================================

-- Table: roles (Role Definitions with Codes)
-- Purpose: Define all available roles in the system with unique codes
CREATE TABLE roles (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(100) NOT NULL,
    role_code VARCHAR(10) UNIQUE NOT NULL,
    description TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Create index on role_code for faster lookups
CREATE INDEX idx_roles_role_code ON roles(role_code);

-- Table: users (Login & Basic Profile)
-- Purpose: Central user authentication and profile table
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    auth_user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    unique_id VARCHAR(50) UNIQUE NOT NULL,
    first_name VARCHAR(100) NOT NULL,
    middle_name VARCHAR(100),
    last_name VARCHAR(100) NOT NULL,
    email VARCHAR(255) UNIQUE,
    phone VARCHAR(20),
    role_id UUID NOT NULL REFERENCES roles(id) ON DELETE RESTRICT,
    status VARCHAR(20) NOT NULL DEFAULT 'Active' CHECK (status IN ('Active', 'Inactive', 'Suspended', 'Deactivated')),
    created_by UUID REFERENCES users(id) ON DELETE SET NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Create indexes for users table
CREATE INDEX idx_users_unique_id ON users(unique_id);
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_role_id ON users(role_id);
CREATE INDEX idx_users_status ON users(status);
CREATE INDEX idx_users_auth_user_id ON users(auth_user_id);

-- Table: role_junction (Users to Additional Roles Mapping)
-- Purpose: Map users to multiple/additional roles
CREATE TABLE role_junction (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    role_id UUID NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
    assigned_by UUID REFERENCES users(id) ON DELETE SET NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(user_id, role_id)
);

-- Create indexes for role_junction
CREATE INDEX idx_role_junction_user_id ON role_junction(user_id);
CREATE INDEX idx_role_junction_role_id ON role_junction(role_id);

-- ============================================================================
-- PART 2: CORE ENTITIES (Separate from Users)
-- ============================================================================

-- Table: students
-- Purpose: Store student entity data (separate from user profile)
CREATE TABLE students (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    first_name VARCHAR(100) NOT NULL,
    middle_name VARCHAR(100),
    last_name VARCHAR(100) NOT NULL,
    date_of_birth DATE NOT NULL,
    phone VARCHAR(20),
    address TEXT,
    father_name VARCHAR(200) NOT NULL,
    mother_name VARCHAR(200) NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Create indexes for students
CREATE INDEX idx_students_date_of_birth ON students(date_of_birth);
CREATE INDEX idx_students_name ON students(first_name, last_name);

-- Table: parents
-- Purpose: Store parent/guardian information linked to students
CREATE TABLE parents (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    first_name VARCHAR(100) NOT NULL,
    middle_name VARCHAR(100),
    last_name VARCHAR(100) NOT NULL,
    relationship VARCHAR(20) NOT NULL CHECK (relationship IN ('Father', 'Mother', 'Guardian', 'Other')),
    phone VARCHAR(20) NOT NULL,
    email VARCHAR(255),
    address TEXT,
    student_id UUID NOT NULL REFERENCES students(id) ON DELETE CASCADE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Create indexes for parents
CREATE INDEX idx_parents_student_id ON parents(student_id);
CREATE INDEX idx_parents_phone ON parents(phone);

-- Table: teachers
-- Purpose: Store teacher entity data
CREATE TABLE teachers (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    first_name VARCHAR(100) NOT NULL,
    middle_name VARCHAR(100),
    last_name VARCHAR(100) NOT NULL,
    email VARCHAR(255) NOT NULL,
    phone VARCHAR(20) NOT NULL,
    qualifications TEXT NOT NULL,
    date_of_joining DATE NOT NULL,
    specialization VARCHAR(200),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Create indexes for teachers
CREATE INDEX idx_teachers_email ON teachers(email);
CREATE INDEX idx_teachers_date_of_joining ON teachers(date_of_joining);

-- Table: staff
-- Purpose: Store non-teaching staff data
CREATE TABLE staff (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    first_name VARCHAR(100) NOT NULL,
    middle_name VARCHAR(100),
    last_name VARCHAR(100) NOT NULL,
    email VARCHAR(255) NOT NULL,
    phone VARCHAR(20) NOT NULL,
    position VARCHAR(100) NOT NULL,
    department VARCHAR(100) NOT NULL,
    date_of_joining DATE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Create indexes for staff
CREATE INDEX idx_staff_email ON staff(email);
CREATE INDEX idx_staff_department ON staff(department);

-- ============================================================================
-- PART 3: ACADEMIC STRUCTURE
-- ============================================================================

-- Table: academic_years
-- Purpose: Define academic year periods
CREATE TABLE academic_years (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    year VARCHAR(20) NOT NULL UNIQUE,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    is_active BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CHECK (end_date > start_date)
);

-- Create index for active academic year
CREATE INDEX idx_academic_years_is_active ON academic_years(is_active);

-- Table: classes
-- Purpose: Define class/grade levels
CREATE TABLE classes (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(100) NOT NULL,
    grade_level INTEGER NOT NULL CHECK (grade_level BETWEEN 1 AND 12),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Create index on grade_level
CREATE INDEX idx_classes_grade_level ON classes(grade_level);

-- Table: sections
-- Purpose: Define sections within classes
CREATE TABLE sections (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    class_id UUID NOT NULL REFERENCES classes(id) ON DELETE CASCADE,
    name VARCHAR(10) NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(class_id, name)
);

-- Create index for sections
CREATE INDEX idx_sections_class_id ON sections(class_id);

-- Table: subjects
-- Purpose: Define subjects/courses
CREATE TABLE subjects (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(100) NOT NULL,
    code VARCHAR(20) NOT NULL UNIQUE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Create index on subject code
CREATE INDEX idx_subjects_code ON subjects(code);

-- Table: terms
-- Purpose: Define terms/semesters within academic years
CREATE TABLE terms (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    academic_year_id UUID NOT NULL REFERENCES academic_years(id) ON DELETE CASCADE,
    name VARCHAR(50) NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CHECK (end_date > start_date)
);

-- Create index for terms
CREATE INDEX idx_terms_academic_year_id ON terms(academic_year_id);

-- ============================================================================
-- PART 4: STUDENT ENROLLMENT & TRACKING
-- ============================================================================

-- Table: enrollments
-- Purpose: Track student enrollments in sections by academic year
CREATE TABLE enrollments (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    student_id UUID NOT NULL REFERENCES students(id) ON DELETE CASCADE,
    section_id UUID NOT NULL REFERENCES sections(id) ON DELETE RESTRICT,
    academic_year_id UUID NOT NULL REFERENCES academic_years(id) ON DELETE RESTRICT,
    roll_number INTEGER NOT NULL,
    enrollment_date DATE NOT NULL DEFAULT CURRENT_DATE,
    status VARCHAR(20) NOT NULL DEFAULT 'Active' CHECK (status IN ('Active', 'Inactive', 'Graduated', 'Dropped')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(student_id, academic_year_id)
);

-- Create indexes for enrollments
CREATE INDEX idx_enrollments_student_id ON enrollments(student_id);
CREATE INDEX idx_enrollments_section_id ON enrollments(section_id);
CREATE INDEX idx_enrollments_academic_year_id ON enrollments(academic_year_id);
CREATE INDEX idx_enrollments_status ON enrollments(status);

-- ============================================================================
-- PART 5: TEACHER ASSIGNMENTS
-- ============================================================================

-- Table: teacher_assignments
-- Purpose: Assign teachers to sections as class teacher or subject teacher
CREATE TABLE teacher_assignments (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    teacher_id UUID NOT NULL REFERENCES teachers(id) ON DELETE CASCADE,
    section_id UUID NOT NULL REFERENCES sections(id) ON DELETE CASCADE,
    academic_year_id UUID NOT NULL REFERENCES academic_years(id) ON DELETE CASCADE,
    assignment_type VARCHAR(20) NOT NULL CHECK (assignment_type IN ('ClassTeacher', 'SubjectTeacher')),
    subject_id UUID REFERENCES subjects(id) ON DELETE SET NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(teacher_id, section_id, assignment_type, academic_year_id)
);

-- Create indexes for teacher_assignments
CREATE INDEX idx_teacher_assignments_teacher_id ON teacher_assignments(teacher_id);
CREATE INDEX idx_teacher_assignments_section_id ON teacher_assignments(section_id);
CREATE INDEX idx_teacher_assignments_academic_year_id ON teacher_assignments(academic_year_id);
CREATE INDEX idx_teacher_assignments_subject_id ON teacher_assignments(subject_id);

-- ============================================================================
-- PART 6: FEATURES (Marks, Attendance, Assignments)
-- ============================================================================

-- Table: marks
-- Purpose: Store student marks/grades
CREATE TABLE marks (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    enrollment_id UUID NOT NULL REFERENCES enrollments(id) ON DELETE CASCADE,
    subject_id UUID NOT NULL REFERENCES subjects(id) ON DELETE RESTRICT,
    academic_year_id UUID NOT NULL REFERENCES academic_years(id) ON DELETE RESTRICT,
    term_id UUID NOT NULL REFERENCES terms(id) ON DELETE RESTRICT,
    marks_obtained DECIMAL(10, 2) NOT NULL,
    total_marks DECIMAL(10, 2) NOT NULL,
    created_by UUID NOT NULL REFERENCES teachers(id) ON DELETE RESTRICT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(enrollment_id, subject_id, term_id),
    CHECK (marks_obtained >= 0 AND marks_obtained <= total_marks)
);

-- Create indexes for marks
CREATE INDEX idx_marks_enrollment_id ON marks(enrollment_id);
CREATE INDEX idx_marks_subject_id ON marks(subject_id);
CREATE INDEX idx_marks_term_id ON marks(term_id);
CREATE INDEX idx_marks_created_by ON marks(created_by);

-- Table: attendance
-- Purpose: Track student daily attendance
CREATE TABLE attendance (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    enrollment_id UUID NOT NULL REFERENCES enrollments(id) ON DELETE CASCADE,
    attendance_date DATE NOT NULL,
    status VARCHAR(20) NOT NULL CHECK (status IN ('Present', 'Absent', 'Leave')),
    marked_by UUID NOT NULL REFERENCES teachers(id) ON DELETE RESTRICT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(enrollment_id, attendance_date)
);

-- Create indexes for attendance
CREATE INDEX idx_attendance_enrollment_id ON attendance(enrollment_id);
CREATE INDEX idx_attendance_date ON attendance(attendance_date);
CREATE INDEX idx_attendance_status ON attendance(status);

-- Table: teacher_attendance
-- Purpose: Track teacher attendance
CREATE TABLE teacher_attendance (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    teacher_id UUID NOT NULL REFERENCES teachers(id) ON DELETE CASCADE,
    date DATE NOT NULL,
    status VARCHAR(20) NOT NULL CHECK (status IN ('Present', 'Absent', 'Leave')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(teacher_id, date)
);

-- Create indexes for teacher_attendance
CREATE INDEX idx_teacher_attendance_teacher_id ON teacher_attendance(teacher_id);
CREATE INDEX idx_teacher_attendance_date ON teacher_attendance(date);

-- Table: assignments
-- Purpose: Store assignments created by teachers
CREATE TABLE assignments (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    teacher_id UUID NOT NULL REFERENCES teachers(id) ON DELETE CASCADE,
    section_id UUID NOT NULL REFERENCES sections(id) ON DELETE CASCADE,
    subject_id UUID NOT NULL REFERENCES subjects(id) ON DELETE RESTRICT,
    academic_year_id UUID NOT NULL REFERENCES academic_years(id) ON DELETE RESTRICT,
    title VARCHAR(255) NOT NULL,
    description TEXT,
    file_url VARCHAR(500),
    due_date DATE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Create indexes for assignments
CREATE INDEX idx_assignments_teacher_id ON assignments(teacher_id);
CREATE INDEX idx_assignments_section_id ON assignments(section_id);
CREATE INDEX idx_assignments_subject_id ON assignments(subject_id);
CREATE INDEX idx_assignments_due_date ON assignments(due_date);

-- ============================================================================
-- PART 7: DYNAMIC PERMISSION SYSTEM (Granular & Normalized)
-- ============================================================================

-- Table: modules (With Code)
-- Purpose: Define all system modules/features
CREATE TABLE modules (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(100) NOT NULL,
    module_code VARCHAR(10) UNIQUE NOT NULL,
    description TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Create index on module_code
CREATE INDEX idx_modules_module_code ON modules(module_code);

-- Table: actions (Not Enum - Separate Table)
-- Purpose: Define all possible actions in the system
CREATE TABLE actions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(50) NOT NULL,
    action_code VARCHAR(10) UNIQUE NOT NULL,
    description TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Create index on action_code
CREATE INDEX idx_actions_action_code ON actions(action_code);

-- Table: module_fields
-- Purpose: Define all fields within each module for granular permissions
CREATE TABLE module_fields (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    module_id UUID NOT NULL REFERENCES modules(id) ON DELETE CASCADE,
    field_name VARCHAR(100) NOT NULL,
    field_type VARCHAR(20) NOT NULL CHECK (field_type IN ('String', 'Number', 'Date', 'Boolean', 'Email', 'Phone', 'JSON')),
    is_sensitive BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(module_id, field_name)
);

-- Create index for module_fields
CREATE INDEX idx_module_fields_module_id ON module_fields(module_id);
CREATE INDEX idx_module_fields_is_sensitive ON module_fields(is_sensitive);

-- Table: role_module_action_field (THE Core Permission Table)
-- Purpose: Define field-level permissions for each role
CREATE TABLE role_module_action_field (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    role_id UUID NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
    module_id UUID NOT NULL REFERENCES modules(id) ON DELETE CASCADE,
    action_id UUID NOT NULL REFERENCES actions(id) ON DELETE CASCADE,
    field_id UUID NOT NULL REFERENCES module_fields(id) ON DELETE CASCADE,
    is_allowed BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(role_id, module_id, action_id, field_id)
);

-- Create indexes for role_module_action_field
CREATE INDEX idx_rmaf_role_id ON role_module_action_field(role_id);
CREATE INDEX idx_rmaf_module_id ON role_module_action_field(module_id);
CREATE INDEX idx_rmaf_action_id ON role_module_action_field(action_id);
CREATE INDEX idx_rmaf_field_id ON role_module_action_field(field_id);
CREATE INDEX idx_rmaf_is_allowed ON role_module_action_field(is_allowed);

-- Composite index for permission checking
CREATE INDEX idx_rmaf_lookup ON role_module_action_field(role_id, module_id, action_id, field_id, is_allowed);

-- Table: role_scopes
-- Purpose: Define scope types for roles
CREATE TABLE role_scopes (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    role_id UUID NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
    scope_type VARCHAR(30) NOT NULL CHECK (scope_type IN ('InstituteWide', 'ClassWise', 'SectionWise', 'SubjectWise', 'OwnedData')),
    description TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(role_id, scope_type)
);

-- Create index for role_scopes
CREATE INDEX idx_role_scopes_role_id ON role_scopes(role_id);
CREATE INDEX idx_role_scopes_scope_type ON role_scopes(scope_type);

-- Table: role_scope_mapping
-- Purpose: Map specific scope constraints to roles
CREATE TABLE role_scope_mapping (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    role_id UUID NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
    scope_id UUID NOT NULL REFERENCES role_scopes(id) ON DELETE CASCADE,
    section_id UUID REFERENCES sections(id) ON DELETE CASCADE,
    subject_id UUID REFERENCES subjects(id) ON DELETE CASCADE,
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    academic_year_id UUID REFERENCES academic_years(id) ON DELETE CASCADE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Create indexes for role_scope_mapping
CREATE INDEX idx_rsm_role_id ON role_scope_mapping(role_id);
CREATE INDEX idx_rsm_scope_id ON role_scope_mapping(scope_id);
CREATE INDEX idx_rsm_section_id ON role_scope_mapping(section_id);
CREATE INDEX idx_rsm_subject_id ON role_scope_mapping(subject_id);
CREATE INDEX idx_rsm_user_id ON role_scope_mapping(user_id);

-- ============================================================================
-- PART 8: AUDIT & CONFIGURATION
-- ============================================================================

-- Table: audit_logs
-- Purpose: Track all data changes for security and compliance
CREATE TABLE audit_logs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES users(id) ON DELETE SET NULL,
    module VARCHAR(100) NOT NULL,
    action VARCHAR(20) NOT NULL CHECK (action IN ('Create', 'Read', 'Update', 'Delete', 'Export')),
    entity_id VARCHAR(100),
    entity_type VARCHAR(100),
    old_values JSONB,
    new_values JSONB,
    ip_address VARCHAR(45),
    user_agent TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Create indexes for audit_logs
CREATE INDEX idx_audit_logs_user_id ON audit_logs(user_id);
CREATE INDEX idx_audit_logs_module ON audit_logs(module);
CREATE INDEX idx_audit_logs_action ON audit_logs(action);
CREATE INDEX idx_audit_logs_created_at ON audit_logs(created_at);
CREATE INDEX idx_audit_logs_entity ON audit_logs(entity_type, entity_id);

-- Table: institute_settings
-- Purpose: Store institute-level configuration
CREATE TABLE institute_settings (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    key VARCHAR(100) UNIQUE NOT NULL,
    value JSONB NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Create index on key
CREATE INDEX idx_institute_settings_key ON institute_settings(key);

-- Table: feature_flags
-- Purpose: Enable/disable features dynamically
CREATE TABLE feature_flags (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    feature_name VARCHAR(100) UNIQUE NOT NULL,
    is_enabled BOOLEAN DEFAULT FALSE,
    description TEXT,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Create index on feature_name
CREATE INDEX idx_feature_flags_feature_name ON feature_flags(feature_name);
CREATE INDEX idx_feature_flags_is_enabled ON feature_flags(is_enabled);

-- ============================================================================
-- TRIGGERS FOR UPDATED_AT TIMESTAMPS
-- ============================================================================

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Apply trigger to all tables with updated_at column
CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_role_junction_updated_at BEFORE UPDATE ON role_junction
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_students_updated_at BEFORE UPDATE ON students
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_parents_updated_at BEFORE UPDATE ON parents
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_teachers_updated_at BEFORE UPDATE ON teachers
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_staff_updated_at BEFORE UPDATE ON staff
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_academic_years_updated_at BEFORE UPDATE ON academic_years
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_enrollments_updated_at BEFORE UPDATE ON enrollments
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_teacher_assignments_updated_at BEFORE UPDATE ON teacher_assignments
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_marks_updated_at BEFORE UPDATE ON marks
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_attendance_updated_at BEFORE UPDATE ON attendance
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_assignments_updated_at BEFORE UPDATE ON assignments
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_modules_updated_at BEFORE UPDATE ON modules
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_roles_updated_at BEFORE UPDATE ON roles
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_institute_settings_updated_at BEFORE UPDATE ON institute_settings
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_feature_flags_updated_at BEFORE UPDATE ON feature_flags
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================================================
-- COMMENTS ON TABLES
-- ============================================================================

COMMENT ON TABLE roles IS 'Defines all available roles in the system with unique role codes';
COMMENT ON TABLE users IS 'Central user authentication and profile table with unique_id-based login';
COMMENT ON TABLE role_junction IS 'Maps users to multiple/additional roles';
COMMENT ON TABLE students IS 'Student entity data (separate from user profile)';
COMMENT ON TABLE parents IS 'Parent/guardian information linked to students';
COMMENT ON TABLE teachers IS 'Teacher entity data';
COMMENT ON TABLE staff IS 'Non-teaching staff data';
COMMENT ON TABLE academic_years IS 'Academic year periods';
COMMENT ON TABLE classes IS 'Class/grade levels';
COMMENT ON TABLE sections IS 'Sections within classes';
COMMENT ON TABLE subjects IS 'Subjects/courses offered';
COMMENT ON TABLE terms IS 'Terms/semesters within academic years';
COMMENT ON TABLE enrollments IS 'Student enrollments in sections by academic year';
COMMENT ON TABLE teacher_assignments IS 'Teacher assignments to sections as class teacher or subject teacher';
COMMENT ON TABLE marks IS 'Student marks/grades';
COMMENT ON TABLE attendance IS 'Student daily attendance';
COMMENT ON TABLE teacher_attendance IS 'Teacher attendance tracking';
COMMENT ON TABLE assignments IS 'Assignments created by teachers';
COMMENT ON TABLE modules IS 'System modules/features for permission control';
COMMENT ON TABLE actions IS 'All possible actions in the system';
COMMENT ON TABLE module_fields IS 'Fields within each module for granular permissions';
COMMENT ON TABLE role_module_action_field IS 'Core permission table - field-level permissions for each role';
COMMENT ON TABLE role_scopes IS 'Scope types for roles (InstituteWide, ClassWise, etc.)';
COMMENT ON TABLE role_scope_mapping IS 'Specific scope constraints mapped to roles';
COMMENT ON TABLE audit_logs IS 'Tracks all data changes for security and compliance';
COMMENT ON TABLE institute_settings IS 'Institute-level configuration';
COMMENT ON TABLE feature_flags IS 'Feature toggles for dynamic feature management';

-- ============================================================================
-- END OF SCHEMA
-- ============================================================================
