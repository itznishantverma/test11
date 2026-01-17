# Quick Reference Guide - Educational ERP Database

## Table of Contents
- [Tables Summary](#tables-summary)
- [Role Codes](#role-codes)
- [Module Codes](#module-codes)
- [Action Codes](#action-codes)
- [Unique ID Format](#unique-id-format)
- [Common Queries](#common-queries)
- [Permission Checking](#permission-checking)

---

## Tables Summary

### Authentication (3 tables)
| Table | Purpose |
|-------|---------|
| `users` | User profiles with unique_id login |
| `roles` | Role definitions (Admin, Teacher, Student, etc.) |
| `role_junction` | Multi-role assignments to users |

### Entities (4 tables)
| Table | Purpose |
|-------|---------|
| `students` | Student personal data |
| `parents` | Parent/guardian information |
| `teachers` | Teacher profiles |
| `staff` | Non-teaching staff |

### Academic (5 tables)
| Table | Purpose |
|-------|---------|
| `academic_years` | Academic year periods |
| `classes` | Grade levels (1-12) |
| `sections` | Class sections (A, B, C) |
| `subjects` | Subjects/courses |
| `terms` | Terms/semesters |

### Enrollment (2 tables)
| Table | Purpose |
|-------|---------|
| `enrollments` | Student class enrollments |
| `teacher_assignments` | Teacher-section assignments |

### Features (4 tables)
| Table | Purpose |
|-------|---------|
| `marks` | Student grades |
| `attendance` | Student attendance |
| `teacher_attendance` | Teacher attendance |
| `assignments` | Homework/assignments |

### Permissions (6 tables)
| Table | Purpose |
|-------|---------|
| `modules` | System modules (Students, Marks, etc.) |
| `actions` | Action types (View, Add, Update, etc.) |
| `module_fields` | Fields within modules |
| `role_module_action_field` | **Core permission table** |
| `role_scopes` | Scope types per role |
| `role_scope_mapping` | Specific scope assignments |

### Config & Audit (3 tables)
| Table | Purpose |
|-------|---------|
| `audit_logs` | Change tracking |
| `institute_settings` | Configuration |
| `feature_flags` | Feature toggles |

---

## Role Codes

| Code | Role Name | Description |
|------|-----------|-------------|
| `AD` | Admin | System administrator |
| `P` | Principal | School principal |
| `VP` | Vice Principal | Vice principal |
| `CT` | Class Teacher | Homeroom teacher |
| `ST` | Subject Teacher | Subject specialist |
| `T` | Teacher | General teacher |
| `S` | Student | Enrolled student |
| `PR` | Parent | Parent/Guardian |
| `SF` | Staff | Non-teaching staff |

---

## Module Codes

| Code | Module Name | Description |
|------|-------------|-------------|
| `STU` | Students | Student management |
| `MRK` | Marks | Grades/marks management |
| `ATT` | Attendance | Attendance tracking |
| `ASS` | Assignments | Homework/assignments |
| `TCH` | Teachers | Teacher management |
| `PAR` | Parents | Parent management |
| `ACD` | Academic | Classes/sections/subjects |
| `USR` | Users | User management |
| `RPT` | Reports | Reports and analytics |

---

## Action Codes

| Code | Action Name | Description |
|------|-------------|-------------|
| `V` | View | Read/view data |
| `A` | Add | Create new records |
| `U` | Update | Edit existing records |
| `D` | Delete | Remove records |
| `E` | Export | Export data to files |
| `DL` | Download | Download files |

---

## Unique ID Format

**Pattern**: `INST` + `YY` + `ROLE` + `NNNN`

### Examples

```
TIME26AD0001  →  Institute=TIME, Year=2026, Role=Admin, Serial=0001
TIME26P0002   →  Institute=TIME, Year=2026, Role=Principal, Serial=0002
TIME26CT0123  →  Institute=TIME, Year=2026, Role=ClassTeacher, Serial=0123
TIME26S1234   →  Institute=TIME, Year=2026, Role=Student, Serial=1234
```

### Generation (TypeScript)

```typescript
function generateUniqueId(instituteCode: string, roleCode: string): string {
  const year = new Date().getFullYear().toString().slice(-2);
  const serial = Math.floor(1000 + Math.random() * 9000).toString();
  return `${instituteCode}${year}${roleCode}${serial}`;
}
```

---

## Common Queries

### Get Active Users by Role

```sql
SELECT 
    u.unique_id,
    u.first_name,
    u.last_name,
    r.name as role
FROM users u
JOIN roles r ON r.id = u.role_id
WHERE u.status = 'Active'
AND r.role_code = 'T'; -- Teachers
```

### Get Student Enrollment Details

```sql
SELECT 
    s.first_name || ' ' || s.last_name as student_name,
    c.name as class,
    sec.name as section,
    e.roll_number,
    ay.year as academic_year
FROM students s
JOIN enrollments e ON e.student_id = s.id
JOIN sections sec ON sec.id = e.section_id
JOIN classes c ON c.id = sec.class_id
JOIN academic_years ay ON ay.id = e.academic_year_id
WHERE e.status = 'Active';
```

### Get Teacher Assignments

```sql
SELECT 
    t.first_name || ' ' || t.last_name as teacher_name,
    c.name as class,
    sec.name as section,
    ta.assignment_type,
    sub.name as subject
FROM teachers t
JOIN teacher_assignments ta ON ta.teacher_id = t.id
JOIN sections sec ON sec.id = ta.section_id
JOIN classes c ON c.id = sec.class_id
LEFT JOIN subjects sub ON sub.id = ta.subject_id
JOIN academic_years ay ON ay.id = ta.academic_year_id
WHERE ay.is_active = true;
```

### Get Student Marks

```sql
SELECT 
    s.first_name || ' ' || s.last_name as student_name,
    sub.name as subject,
    t.name as term,
    m.marks_obtained,
    m.total_marks,
    (m.marks_obtained / m.total_marks * 100) as percentage
FROM marks m
JOIN enrollments e ON e.id = m.enrollment_id
JOIN students s ON s.id = e.student_id
JOIN subjects sub ON sub.id = m.subject_id
JOIN terms t ON t.id = m.term_id
WHERE e.student_id = 'student-uuid-here';
```

### Get Attendance Report

```sql
SELECT 
    s.first_name || ' ' || s.last_name as student_name,
    COUNT(*) as total_days,
    COUNT(CASE WHEN a.status = 'Present' THEN 1 END) as present_days,
    COUNT(CASE WHEN a.status = 'Absent' THEN 1 END) as absent_days,
    (COUNT(CASE WHEN a.status = 'Present' THEN 1 END) * 100.0 / COUNT(*)) as attendance_percentage
FROM attendance a
JOIN enrollments e ON e.id = a.enrollment_id
JOIN students s ON s.id = e.student_id
WHERE a.attendance_date BETWEEN '2026-01-01' AND '2026-01-31'
GROUP BY s.id, s.first_name, s.last_name;
```

### Get Audit Log

```sql
SELECT 
    al.created_at,
    u.unique_id,
    u.first_name || ' ' || u.last_name as user_name,
    al.module,
    al.action,
    al.entity_type,
    al.old_values,
    al.new_values
FROM audit_logs al
LEFT JOIN users u ON u.id = al.user_id
WHERE al.created_at >= NOW() - INTERVAL '24 hours'
ORDER BY al.created_at DESC;
```

---

## Permission Checking

### Check if Role Can View Field

```sql
SELECT EXISTS (
    SELECT 1 
    FROM role_module_action_field rmaf
    JOIN roles r ON r.id = rmaf.role_id
    JOIN modules m ON m.id = rmaf.module_id
    JOIN actions a ON a.id = rmaf.action_id
    JOIN module_fields mf ON mf.id = rmaf.field_id
    WHERE r.role_code = 'T'         -- Teacher
    AND m.module_code = 'STU'       -- Students module
    AND a.action_code = 'V'         -- View action
    AND mf.field_name = 'phone'     -- Phone field
    AND rmaf.is_allowed = true
) as can_view_phone;
```

### Get All Permissions for a Role

```sql
SELECT 
    m.module_code,
    m.name as module_name,
    a.action_code,
    a.name as action_name,
    mf.field_name,
    rmaf.is_allowed
FROM role_module_action_field rmaf
JOIN roles r ON r.id = rmaf.role_id
JOIN modules m ON m.id = rmaf.module_id
JOIN actions a ON a.id = rmaf.action_id
JOIN module_fields mf ON mf.id = rmaf.field_id
WHERE r.role_code = 'CT'
AND rmaf.is_allowed = true
ORDER BY m.module_code, a.action_code, mf.field_name;
```

### Check Role Scope

```sql
SELECT 
    r.name as role,
    rs.scope_type,
    rsm.section_id,
    rsm.subject_id,
    rsm.user_id
FROM role_scope_mapping rsm
JOIN role_scopes rs ON rs.id = rsm.scope_id
JOIN roles r ON r.id = rsm.role_id
WHERE r.role_code = 'CT'
AND rsm.academic_year_id = (SELECT id FROM academic_years WHERE is_active = true);
```

---

## Quick Setup Commands

### 1. Run Schema

```bash
psql -U postgres -d your_database -f database/schema.sql
```

### 2. Apply RLS Policies

```bash
psql -U postgres -d your_database -f database/supabase_rls_policies.sql
```

### 3. Seed Data

```bash
psql -U postgres -d your_database -f database/seed_data.sql
```

### 4. Verify Setup

```sql
-- Check table count (should be 27)
SELECT COUNT(*) FROM information_schema.tables 
WHERE table_schema = 'public' AND table_type = 'BASE TABLE';

-- Check roles
SELECT name, role_code FROM roles;

-- Check modules
SELECT name, module_code FROM modules;

-- Check sample users
SELECT unique_id, first_name, last_name FROM users;
```

---

## Environment Variables

```bash
# Required for unique_id generation
INSTITUTE_CODE=TIME

# Supabase
NEXT_PUBLIC_SUPABASE_URL=https://xxx.supabase.co
NEXT_PUBLIC_SUPABASE_ANON_KEY=xxx
SUPABASE_SERVICE_ROLE_KEY=xxx

# Auth email domain
AUTH_EMAIL_DOMAIN=yourdomain.com
```

---

## Login Flow

1. User enters `unique_id` + `password`
2. Convert to email: `unique_id@yourdomain.com`
3. Call `supabase.auth.signInWithPassword(email, password)`
4. Fetch user from `users` table via `auth_user_id`
5. Load permissions from `role_module_action_field`
6. Load scopes from `role_scope_mapping`
7. Store in session/context

---

## Sample Data

### Sample Users (from seed data)

| unique_id | Role | Name |
|-----------|------|------|
| TIME26AD0001 | Admin | System Administrator |
| TIME26P0002 | Principal | Dr. Ramesh Mehta |
| TIME26CT0003 | Class Teacher | Rajesh Sharma |
| TIME26ST0004 | Subject Teacher | Priya Patel |
| TIME26S0005 | Student | Aarav Kumar |
| TIME26PR0006 | Parent | Suresh Kumar |

### Test Login Credentials

For testing, you'll need to create auth.users entries with:
- Email: `unique_id@yourdomain.com`
- Password: Set via Supabase Admin API

---

## Troubleshooting Checklist

- [ ] All tables created (27 total)
- [ ] RLS enabled on all tables
- [ ] RLS policies applied
- [ ] Seed data inserted
- [ ] Roles table has 9 roles
- [ ] Modules table has 9 modules
- [ ] Actions table has 6 actions
- [ ] Permissions table has entries
- [ ] Sample users exist
- [ ] Active academic year exists
- [ ] Classes and sections created

---

## Support

For detailed documentation, see `database/README.md`

**Quick Links:**
- Schema: `database/schema.sql`
- RLS Policies: `database/supabase_rls_policies.sql`
- Seed Data: `database/seed_data.sql`
- Full Docs: `database/README.md`

---

**End of Quick Reference**
