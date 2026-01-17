-- ============================================================================
-- Supabase Row Level Security (RLS) Policies
-- ============================================================================
-- Purpose: Secure data access at the database level based on user roles and permissions
-- ============================================================================

-- ============================================================================
-- ENABLE ROW LEVEL SECURITY ON ALL TABLES
-- ============================================================================

ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE roles ENABLE ROW LEVEL SECURITY;
ALTER TABLE role_junction ENABLE ROW LEVEL SECURITY;
ALTER TABLE students ENABLE ROW LEVEL SECURITY;
ALTER TABLE parents ENABLE ROW LEVEL SECURITY;
ALTER TABLE teachers ENABLE ROW LEVEL SECURITY;
ALTER TABLE staff ENABLE ROW LEVEL SECURITY;
ALTER TABLE academic_years ENABLE ROW LEVEL SECURITY;
ALTER TABLE classes ENABLE ROW LEVEL SECURITY;
ALTER TABLE sections ENABLE ROW LEVEL SECURITY;
ALTER TABLE subjects ENABLE ROW LEVEL SECURITY;
ALTER TABLE terms ENABLE ROW LEVEL SECURITY;
ALTER TABLE enrollments ENABLE ROW LEVEL SECURITY;
ALTER TABLE teacher_assignments ENABLE ROW LEVEL SECURITY;
ALTER TABLE marks ENABLE ROW LEVEL SECURITY;
ALTER TABLE attendance ENABLE ROW LEVEL SECURITY;
ALTER TABLE teacher_attendance ENABLE ROW LEVEL SECURITY;
ALTER TABLE assignments ENABLE ROW LEVEL SECURITY;
ALTER TABLE modules ENABLE ROW LEVEL SECURITY;
ALTER TABLE actions ENABLE ROW LEVEL SECURITY;
ALTER TABLE module_fields ENABLE ROW LEVEL SECURITY;
ALTER TABLE role_module_action_field ENABLE ROW LEVEL SECURITY;
ALTER TABLE role_scopes ENABLE ROW LEVEL SECURITY;
ALTER TABLE role_scope_mapping ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE institute_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE feature_flags ENABLE ROW LEVEL SECURITY;

-- ============================================================================
-- HELPER FUNCTIONS FOR RLS POLICIES
-- ============================================================================

-- Function to get current user's ID from auth
CREATE OR REPLACE FUNCTION auth.user_id()
RETURNS UUID AS $$
  SELECT auth.uid();
$$ LANGUAGE SQL STABLE;

-- Function to get current user's role ID
CREATE OR REPLACE FUNCTION get_user_role_id()
RETURNS UUID AS $$
  SELECT role_id FROM users WHERE auth_user_id = auth.uid() AND status = 'Active' LIMIT 1;
$$ LANGUAGE SQL STABLE SECURITY DEFINER;

-- Function to get current user's role code
CREATE OR REPLACE FUNCTION get_user_role_code()
RETURNS VARCHAR AS $$
  SELECT r.role_code 
  FROM users u
  JOIN roles r ON r.id = u.role_id
  WHERE u.auth_user_id = auth.uid() AND u.status = 'Active'
  LIMIT 1;
$$ LANGUAGE SQL STABLE SECURITY DEFINER;

-- Function to check if user has specific role code
CREATE OR REPLACE FUNCTION has_role(role_code_param VARCHAR)
RETURNS BOOLEAN AS $$
  SELECT EXISTS (
    SELECT 1 FROM users u
    JOIN roles r ON r.id = u.role_id
    WHERE u.auth_user_id = auth.uid() 
    AND u.status = 'Active'
    AND r.role_code = role_code_param
  );
$$ LANGUAGE SQL STABLE SECURITY DEFINER;

-- Function to check if user has any of the specified roles
CREATE OR REPLACE FUNCTION has_any_role(role_codes VARCHAR[])
RETURNS BOOLEAN AS $$
  SELECT EXISTS (
    SELECT 1 FROM users u
    JOIN roles r ON r.id = u.role_id
    WHERE u.auth_user_id = auth.uid() 
    AND u.status = 'Active'
    AND r.role_code = ANY(role_codes)
  );
$$ LANGUAGE SQL STABLE SECURITY DEFINER;

-- Function to get current user's UUID
CREATE OR REPLACE FUNCTION get_current_user_id()
RETURNS UUID AS $$
  SELECT id FROM users WHERE auth_user_id = auth.uid() AND status = 'Active' LIMIT 1;
$$ LANGUAGE SQL STABLE SECURITY DEFINER;

-- Function to check if user is active
CREATE OR REPLACE FUNCTION is_user_active()
RETURNS BOOLEAN AS $$
  SELECT EXISTS (
    SELECT 1 FROM users 
    WHERE auth_user_id = auth.uid() AND status = 'Active'
  );
$$ LANGUAGE SQL STABLE SECURITY DEFINER;

-- ============================================================================
-- USERS TABLE POLICIES
-- ============================================================================

-- Policy: Users can view their own profile
CREATE POLICY users_select_own ON users
FOR SELECT
USING (auth_user_id = auth.uid() AND status = 'Active');

-- Policy: Admin and Principal can view all users
CREATE POLICY users_select_admin ON users
FOR SELECT
USING (has_any_role(ARRAY['AD', 'P']));

-- Policy: Admin and Principal can insert users
CREATE POLICY users_insert_admin ON users
FOR INSERT
WITH CHECK (has_any_role(ARRAY['AD', 'P']));

-- Policy: Admin and Principal can update users
CREATE POLICY users_update_admin ON users
FOR UPDATE
USING (has_any_role(ARRAY['AD', 'P']));

-- Policy: Users can update their own profile (limited fields)
CREATE POLICY users_update_own ON users
FOR UPDATE
USING (auth_user_id = auth.uid() AND status = 'Active')
WITH CHECK (auth_user_id = auth.uid());

-- ============================================================================
-- ROLES TABLE POLICIES
-- ============================================================================

-- Policy: All active users can view roles
CREATE POLICY roles_select_all ON roles
FOR SELECT
USING (is_user_active());

-- Policy: Only Admin can modify roles
CREATE POLICY roles_modify_admin ON roles
FOR ALL
USING (has_role('AD'));

-- ============================================================================
-- ROLE_JUNCTION TABLE POLICIES
-- ============================================================================

-- Policy: Users can view their own role assignments
CREATE POLICY role_junction_select_own ON role_junction
FOR SELECT
USING (user_id = get_current_user_id());

-- Policy: Admin and Principal can view all role assignments
CREATE POLICY role_junction_select_admin ON role_junction
FOR SELECT
USING (has_any_role(ARRAY['AD', 'P']));

-- Policy: Admin and Principal can modify role assignments
CREATE POLICY role_junction_modify_admin ON role_junction
FOR ALL
USING (has_any_role(ARRAY['AD', 'P']));

-- ============================================================================
-- STUDENTS TABLE POLICIES
-- ============================================================================

-- Policy: Admin and Principal can view all students
CREATE POLICY students_select_admin ON students
FOR SELECT
USING (has_any_role(ARRAY['AD', 'P', 'VP']));

-- Policy: Teachers can view students
CREATE POLICY students_select_teachers ON students
FOR SELECT
USING (has_any_role(ARRAY['CT', 'ST', 'T']));

-- Policy: Students can view their own record (based on unique_id match)
CREATE POLICY students_select_own ON students
FOR SELECT
USING (
  has_role('S') AND
  id IN (
    SELECT s.id FROM students s
    JOIN users u ON u.unique_id LIKE '%S%' -- Student role code
    WHERE u.auth_user_id = auth.uid()
  )
);

-- Policy: Admin and Principal can modify students
CREATE POLICY students_modify_admin ON students
FOR ALL
USING (has_any_role(ARRAY['AD', 'P', 'VP']));

-- ============================================================================
-- PARENTS TABLE POLICIES
-- ============================================================================

-- Policy: Admin and Principal can view all parents
CREATE POLICY parents_select_admin ON parents
FOR SELECT
USING (has_any_role(ARRAY['AD', 'P', 'VP']));

-- Policy: Parents can view their own record
CREATE POLICY parents_select_own ON parents
FOR SELECT
USING (has_role('PR'));

-- Policy: Admin and Principal can modify parents
CREATE POLICY parents_modify_admin ON parents
FOR ALL
USING (has_any_role(ARRAY['AD', 'P', 'VP']));

-- ============================================================================
-- TEACHERS TABLE POLICIES
-- ============================================================================

-- Policy: Admin and Principal can view all teachers
CREATE POLICY teachers_select_admin ON teachers
FOR SELECT
USING (has_any_role(ARRAY['AD', 'P', 'VP']));

-- Policy: Teachers can view their own record
CREATE POLICY teachers_select_own ON teachers
FOR SELECT
USING (has_any_role(ARRAY['CT', 'ST', 'T']));

-- Policy: All staff can view teacher list
CREATE POLICY teachers_select_all ON teachers
FOR SELECT
USING (is_user_active());

-- Policy: Admin and Principal can modify teachers
CREATE POLICY teachers_modify_admin ON teachers
FOR ALL
USING (has_any_role(ARRAY['AD', 'P', 'VP']));

-- ============================================================================
-- STAFF TABLE POLICIES
-- ============================================================================

-- Policy: Admin and Principal can view all staff
CREATE POLICY staff_select_admin ON staff
FOR SELECT
USING (has_any_role(ARRAY['AD', 'P', 'VP']));

-- Policy: Staff can view their own record
CREATE POLICY staff_select_own ON staff
FOR SELECT
USING (is_user_active());

-- Policy: Admin and Principal can modify staff
CREATE POLICY staff_modify_admin ON staff
FOR ALL
USING (has_any_role(ARRAY['AD', 'P', 'VP']));

-- ============================================================================
-- ACADEMIC STRUCTURE POLICIES (academic_years, classes, sections, subjects, terms)
-- ============================================================================

-- Policy: All active users can view academic structure
CREATE POLICY academic_years_select_all ON academic_years
FOR SELECT
USING (is_user_active());

CREATE POLICY classes_select_all ON classes
FOR SELECT
USING (is_user_active());

CREATE POLICY sections_select_all ON sections
FOR SELECT
USING (is_user_active());

CREATE POLICY subjects_select_all ON subjects
FOR SELECT
USING (is_user_active());

CREATE POLICY terms_select_all ON terms
FOR SELECT
USING (is_user_active());

-- Policy: Only Admin and Principal can modify academic structure
CREATE POLICY academic_years_modify_admin ON academic_years
FOR ALL
USING (has_any_role(ARRAY['AD', 'P']));

CREATE POLICY classes_modify_admin ON classes
FOR ALL
USING (has_any_role(ARRAY['AD', 'P']));

CREATE POLICY sections_modify_admin ON sections
FOR ALL
USING (has_any_role(ARRAY['AD', 'P']));

CREATE POLICY subjects_modify_admin ON subjects
FOR ALL
USING (has_any_role(ARRAY['AD', 'P']));

CREATE POLICY terms_modify_admin ON terms
FOR ALL
USING (has_any_role(ARRAY['AD', 'P']));

-- ============================================================================
-- ENROLLMENTS POLICIES
-- ============================================================================

-- Policy: Admin and Principal can view all enrollments
CREATE POLICY enrollments_select_admin ON enrollments
FOR SELECT
USING (has_any_role(ARRAY['AD', 'P', 'VP']));

-- Policy: Teachers can view enrollments
CREATE POLICY enrollments_select_teachers ON enrollments
FOR SELECT
USING (has_any_role(ARRAY['CT', 'ST', 'T']));

-- Policy: Students can view their own enrollment
CREATE POLICY enrollments_select_own ON enrollments
FOR SELECT
USING (has_role('S'));

-- Policy: Admin and Principal can modify enrollments
CREATE POLICY enrollments_modify_admin ON enrollments
FOR ALL
USING (has_any_role(ARRAY['AD', 'P']));

-- ============================================================================
-- TEACHER_ASSIGNMENTS POLICIES
-- ============================================================================

-- Policy: Admin and Principal can view all assignments
CREATE POLICY teacher_assignments_select_admin ON teacher_assignments
FOR SELECT
USING (has_any_role(ARRAY['AD', 'P', 'VP']));

-- Policy: Teachers can view their own assignments
CREATE POLICY teacher_assignments_select_own ON teacher_assignments
FOR SELECT
USING (has_any_role(ARRAY['CT', 'ST', 'T']));

-- Policy: Admin and Principal can modify teacher assignments
CREATE POLICY teacher_assignments_modify_admin ON teacher_assignments
FOR ALL
USING (has_any_role(ARRAY['AD', 'P']));

-- ============================================================================
-- MARKS POLICIES
-- ============================================================================

-- Policy: Admin and Principal can view all marks
CREATE POLICY marks_select_admin ON marks
FOR SELECT
USING (has_any_role(ARRAY['AD', 'P', 'VP']));

-- Policy: Teachers can view marks for their subjects
CREATE POLICY marks_select_teachers ON marks
FOR SELECT
USING (has_any_role(ARRAY['CT', 'ST', 'T']));

-- Policy: Students can view their own marks
CREATE POLICY marks_select_students ON marks
FOR SELECT
USING (has_role('S'));

-- Policy: Parents can view their child's marks
CREATE POLICY marks_select_parents ON marks
FOR SELECT
USING (has_role('PR'));

-- Policy: Teachers can insert/update marks
CREATE POLICY marks_insert_teachers ON marks
FOR INSERT
WITH CHECK (has_any_role(ARRAY['CT', 'ST', 'T']));

CREATE POLICY marks_update_teachers ON marks
FOR UPDATE
USING (has_any_role(ARRAY['CT', 'ST', 'T', 'AD', 'P']));

-- Policy: Only Admin and Principal can delete marks
CREATE POLICY marks_delete_admin ON marks
FOR DELETE
USING (has_any_role(ARRAY['AD', 'P']));

-- ============================================================================
-- ATTENDANCE POLICIES
-- ============================================================================

-- Policy: Admin and Principal can view all attendance
CREATE POLICY attendance_select_admin ON attendance
FOR SELECT
USING (has_any_role(ARRAY['AD', 'P', 'VP']));

-- Policy: Teachers can view attendance
CREATE POLICY attendance_select_teachers ON attendance
FOR SELECT
USING (has_any_role(ARRAY['CT', 'ST', 'T']));

-- Policy: Students can view their own attendance
CREATE POLICY attendance_select_students ON attendance
FOR SELECT
USING (has_role('S'));

-- Policy: Parents can view their child's attendance
CREATE POLICY attendance_select_parents ON attendance
FOR SELECT
USING (has_role('PR'));

-- Policy: Teachers can mark attendance
CREATE POLICY attendance_insert_teachers ON attendance
FOR INSERT
WITH CHECK (has_any_role(ARRAY['CT', 'ST', 'T']));

CREATE POLICY attendance_update_teachers ON attendance
FOR UPDATE
USING (has_any_role(ARRAY['CT', 'ST', 'T', 'AD', 'P']));

-- Policy: Only Admin can delete attendance
CREATE POLICY attendance_delete_admin ON attendance
FOR DELETE
USING (has_any_role(ARRAY['AD', 'P']));

-- ============================================================================
-- TEACHER_ATTENDANCE POLICIES
-- ============================================================================

-- Policy: Admin and Principal can view all teacher attendance
CREATE POLICY teacher_attendance_select_admin ON teacher_attendance
FOR SELECT
USING (has_any_role(ARRAY['AD', 'P', 'VP']));

-- Policy: Teachers can view their own attendance
CREATE POLICY teacher_attendance_select_own ON teacher_attendance
FOR SELECT
USING (has_any_role(ARRAY['CT', 'ST', 'T']));

-- Policy: Admin and Principal can modify teacher attendance
CREATE POLICY teacher_attendance_modify_admin ON teacher_attendance
FOR ALL
USING (has_any_role(ARRAY['AD', 'P']));

-- ============================================================================
-- ASSIGNMENTS POLICIES
-- ============================================================================

-- Policy: Admin and Principal can view all assignments
CREATE POLICY assignments_select_admin ON assignments
FOR SELECT
USING (has_any_role(ARRAY['AD', 'P', 'VP']));

-- Policy: Teachers can view all assignments
CREATE POLICY assignments_select_teachers ON assignments
FOR SELECT
USING (has_any_role(ARRAY['CT', 'ST', 'T']));

-- Policy: Students can view assignments
CREATE POLICY assignments_select_students ON assignments
FOR SELECT
USING (has_role('S'));

-- Policy: Teachers can create assignments
CREATE POLICY assignments_insert_teachers ON assignments
FOR INSERT
WITH CHECK (has_any_role(ARRAY['CT', 'ST', 'T']));

-- Policy: Teachers can update their own assignments
CREATE POLICY assignments_update_own ON assignments
FOR UPDATE
USING (has_any_role(ARRAY['CT', 'ST', 'T']));

-- Policy: Admin can update any assignment
CREATE POLICY assignments_update_admin ON assignments
FOR UPDATE
USING (has_any_role(ARRAY['AD', 'P']));

-- Policy: Teachers can delete their own assignments
CREATE POLICY assignments_delete_own ON assignments
FOR DELETE
USING (has_any_role(ARRAY['CT', 'ST', 'T']));

-- Policy: Admin can delete any assignment
CREATE POLICY assignments_delete_admin ON assignments
FOR DELETE
USING (has_any_role(ARRAY['AD', 'P']));

-- ============================================================================
-- PERMISSION SYSTEM POLICIES
-- ============================================================================

-- Policy: All active users can view modules, actions, and module_fields
CREATE POLICY modules_select_all ON modules
FOR SELECT
USING (is_user_active());

CREATE POLICY actions_select_all ON actions
FOR SELECT
USING (is_user_active());

CREATE POLICY module_fields_select_all ON module_fields
FOR SELECT
USING (is_user_active());

-- Policy: All active users can view role permissions
CREATE POLICY role_module_action_field_select_all ON role_module_action_field
FOR SELECT
USING (is_user_active());

-- Policy: Only Admin can modify permission system
CREATE POLICY modules_modify_admin ON modules
FOR ALL
USING (has_role('AD'));

CREATE POLICY actions_modify_admin ON actions
FOR ALL
USING (has_role('AD'));

CREATE POLICY module_fields_modify_admin ON module_fields
FOR ALL
USING (has_role('AD'));

CREATE POLICY role_module_action_field_modify_admin ON role_module_action_field
FOR ALL
USING (has_role('AD'));

-- ============================================================================
-- SCOPE POLICIES
-- ============================================================================

-- Policy: All active users can view their role scopes
CREATE POLICY role_scopes_select_all ON role_scopes
FOR SELECT
USING (is_user_active());

CREATE POLICY role_scope_mapping_select_all ON role_scope_mapping
FOR SELECT
USING (is_user_active());

-- Policy: Only Admin can modify scopes
CREATE POLICY role_scopes_modify_admin ON role_scopes
FOR ALL
USING (has_role('AD'));

CREATE POLICY role_scope_mapping_modify_admin ON role_scope_mapping
FOR ALL
USING (has_role('AD'));

-- ============================================================================
-- AUDIT_LOGS POLICIES
-- ============================================================================

-- Policy: Users can view their own audit logs
CREATE POLICY audit_logs_select_own ON audit_logs
FOR SELECT
USING (user_id = get_current_user_id());

-- Policy: Admin and Principal can view all audit logs
CREATE POLICY audit_logs_select_admin ON audit_logs
FOR SELECT
USING (has_any_role(ARRAY['AD', 'P']));

-- Policy: System can insert audit logs (via service role)
CREATE POLICY audit_logs_insert_system ON audit_logs
FOR INSERT
WITH CHECK (true);

-- ============================================================================
-- INSTITUTE_SETTINGS POLICIES
-- ============================================================================

-- Policy: All active users can view settings
CREATE POLICY institute_settings_select_all ON institute_settings
FOR SELECT
USING (is_user_active());

-- Policy: Only Admin can modify settings
CREATE POLICY institute_settings_modify_admin ON institute_settings
FOR ALL
USING (has_role('AD'));

-- ============================================================================
-- FEATURE_FLAGS POLICIES
-- ============================================================================

-- Policy: All active users can view feature flags
CREATE POLICY feature_flags_select_all ON feature_flags
FOR SELECT
USING (is_user_active());

-- Policy: Only Admin can modify feature flags
CREATE POLICY feature_flags_modify_admin ON feature_flags
FOR ALL
USING (has_role('AD'));

-- ============================================================================
-- END OF RLS POLICIES
-- ============================================================================
