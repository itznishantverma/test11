# Database Schema Diagram

## Visual Entity Relationship Diagram

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                         AUTHENTICATION & USERS                               │
└─────────────────────────────────────────────────────────────────────────────┘

    ┌────────────────┐
    │  auth.users    │  (Supabase Auth)
    │  (Supabase)    │
    └────────┬───────┘
             │
             │ auth_user_id
             ▼
    ┌────────────────┐         ┌────────────────┐
    │     users      │────────>│     roles      │
    │                │ role_id │                │
    │ • unique_id    │         │ • role_code    │
    │ • first_name   │         │ • name         │
    │ • last_name    │         │ • description  │
    │ • email        │         └────────────────┘
    │ • phone        │                 │
    │ • status       │                 │
    └────────┬───────┘                 │
             │                         │
             │                         │
             ▼                         ▼
    ┌────────────────┐         ┌────────────────┐
    │role_junction   │         │  role_scopes   │
    │                │         │                │
    │ • user_id      │         │ • scope_type   │
    │ • role_id      │         └───────┬────────┘
    │ • assigned_by  │                 │
    └────────────────┘                 │
                                       ▼
                              ┌────────────────────┐
                              │ role_scope_mapping │
                              │                    │
                              │ • section_id       │
                              │ • subject_id       │
                              │ • user_id          │
                              └────────────────────┘

┌─────────────────────────────────────────────────────────────────────────────┐
│                            CORE ENTITIES                                     │
└─────────────────────────────────────────────────────────────────────────────┘

    ┌────────────────┐          ┌────────────────┐
    │   students     │          │   teachers     │
    │                │          │                │
    │ • first_name   │          │ • first_name   │
    │ • last_name    │          │ • last_name    │
    │ • dob          │          │ • email        │
    │ • father_name  │          │ • phone        │
    │ • mother_name  │          │ • quals        │
    └────────┬───────┘          └────────┬───────┘
             │                           │
             │                           │
             ▼                           ▼
    ┌────────────────┐          ┌────────────────────┐
    │    parents     │          │teacher_assignments │
    │                │          │                    │
    │ • student_id   │          │ • teacher_id       │
    │ • relationship │          │ • section_id       │
    │ • phone        │          │ • assignment_type  │
    └────────────────┘          │ • subject_id       │
                                └────────────────────┘

    ┌────────────────┐
    │     staff      │
    │                │
    │ • first_name   │
    │ • position     │
    │ • department   │
    └────────────────┘

┌─────────────────────────────────────────────────────────────────────────────┐
│                        ACADEMIC STRUCTURE                                    │
└─────────────────────────────────────────────────────────────────────────────┘

    ┌────────────────┐
    │academic_years  │
    │                │
    │ • year         │
    │ • start_date   │
    │ • end_date     │
    │ • is_active    │
    └────────┬───────┘
             │
             │
             ▼
    ┌────────────────┐
    │     terms      │
    │                │
    │ • name         │
    │ • start_date   │
    │ • end_date     │
    └────────────────┘

    ┌────────────────┐         ┌────────────────┐
    │    classes     │────────>│   sections     │
    │                │         │                │
    │ • name         │         │ • class_id     │
    │ • grade_level  │         │ • name         │
    └────────────────┘         └────────┬───────┘
                                        │
                                        │
                                        ▼
                               ┌────────────────┐
                               │  enrollments   │
                               │                │
                               │ • student_id   │
                               │ • section_id   │
                               │ • academic_year│
                               │ • roll_number  │
                               │ • status       │
                               └────────┬───────┘
                                        │
                        ┌───────────────┼───────────────┐
                        ▼               ▼               ▼

    ┌────────────────┐
    │   subjects     │
    │                │
    │ • name         │
    │ • code         │
    └────────────────┘

┌─────────────────────────────────────────────────────────────────────────────┐
│                        FEATURES & TRACKING                                   │
└─────────────────────────────────────────────────────────────────────────────┘

    ┌────────────────┐          ┌────────────────┐          ┌────────────────┐
    │     marks      │          │  attendance    │          │  assignments   │
    │                │          │                │          │                │
    │ • enrollment_id│          │ • enrollment_id│          │ • teacher_id   │
    │ • subject_id   │          │ • date         │          │ • section_id   │
    │ • term_id      │          │ • status       │          │ • subject_id   │
    │ • marks_obt    │          │ • marked_by    │          │ • title        │
    │ • total_marks  │          └────────────────┘          │ • due_date     │
    │ • created_by   │                                      └────────────────┘
    └────────────────┘

    ┌────────────────┐
    │teacher_attnd   │
    │                │
    │ • teacher_id   │
    │ • date         │
    │ • status       │
    └────────────────┘

┌─────────────────────────────────────────────────────────────────────────────┐
│                    PERMISSION SYSTEM (RBAC)                                  │
└─────────────────────────────────────────────────────────────────────────────┘

    ┌────────────────┐
    │    modules     │
    │                │
    │ • module_code  │
    │ • name         │
    └────────┬───────┘
             │
             │
             ▼
    ┌────────────────┐
    │ module_fields  │
    │                │
    │ • module_id    │
    │ • field_name   │
    │ • field_type   │
    │ • is_sensitive │
    └────────┬───────┘
             │
             │
             ▼
    ┌──────────────────────────────┐
    │ role_module_action_field     │  ◄── CORE PERMISSION TABLE
    │                              │
    │ • role_id    ───────────────┐│
    │ • module_id                 ││
    │ • action_id  ───────────┐   ││
    │ • field_id              │   ││
    │ • is_allowed            │   ││
    └─────────────────────────┼───┼┘
                              │   │
                              │   │
    ┌────────────────┐        │   │
    │    actions     │◄───────┘   │
    │                │            │
    │ • action_code  │            │
    │ • name         │            │
    └────────────────┘            │
                                  │
    ┌────────────────┐            │
    │     roles      │◄───────────┘
    │                │
    │ • role_code    │
    │ • name         │
    └────────────────┘

┌─────────────────────────────────────────────────────────────────────────────┐
│                     AUDIT & CONFIGURATION                                    │
└─────────────────────────────────────────────────────────────────────────────┘

    ┌────────────────┐          ┌────────────────┐          ┌────────────────┐
    │  audit_logs    │          │institute_sett  │          │ feature_flags  │
    │                │          │                │          │                │
    │ • user_id      │          │ • key          │          │ • feature_name │
    │ • module       │          │ • value (JSON) │          │ • is_enabled   │
    │ • action       │          └────────────────┘          │ • description  │
    │ • old_values   │                                      └────────────────┘
    │ • new_values   │
    │ • ip_address   │
    └────────────────┘
```

## Detailed Table Relationships

### 1. Authentication Flow
```
auth.users (Supabase)
    ↓ (auth_user_id)
users
    ├→ roles (role_id) - Primary role
    ├→ users (created_by) - Who created this user
    └→ role_junction - Additional roles
```

### 2. Student Data Flow
```
students
    ├→ parents (student_id)
    └→ enrollments (student_id)
            ├→ sections (section_id)
            ├→ academic_years (academic_year_id)
            ├→ marks (enrollment_id)
            └→ attendance (enrollment_id)
```

### 3. Teacher Data Flow
```
teachers
    ├→ teacher_assignments (teacher_id)
    │       ├→ sections (section_id)
    │       ├→ subjects (subject_id)
    │       └→ academic_years (academic_year_id)
    ├→ marks (created_by)
    ├→ attendance (marked_by)
    ├→ assignments (teacher_id)
    └→ teacher_attendance (teacher_id)
```

### 4. Academic Structure
```
academic_years
    ├→ terms (academic_year_id)
    ├→ enrollments (academic_year_id)
    └→ teacher_assignments (academic_year_id)

classes
    └→ sections (class_id)
            ├→ enrollments (section_id)
            ├→ teacher_assignments (section_id)
            └→ assignments (section_id)

subjects
    ├→ teacher_assignments (subject_id)
    ├→ marks (subject_id)
    └→ assignments (subject_id)
```

### 5. Permission System
```
roles
    ├→ users (role_id)
    ├→ role_junction (role_id)
    ├→ role_scopes (role_id)
    ├→ role_scope_mapping (role_id)
    └→ role_module_action_field (role_id)
            ├→ modules (module_id)
            │       └→ module_fields (module_id)
            ├→ actions (action_id)
            └→ module_fields (field_id)
```

## Permission Check Flow

```
User Login
    ↓
Get user.role_id
    ↓
Query role_module_action_field
    WHERE role_id = user.role_id
    AND module_id = target_module
    AND action_id = target_action
    AND field_id = target_field
    AND is_allowed = true
    ↓
Grant/Deny Access
```

## Scope Check Flow

```
User Request
    ↓
Get user.role_id
    ↓
Query role_scopes
    WHERE role_id = user.role_id
    ↓
Get scope_type
    ↓
Query role_scope_mapping
    WHERE role_id = user.role_id
    AND scope_id = scope.id
    ↓
Check if requested resource is in scope
    ↓
Grant/Deny Access
```

## Field-Level Permission Example

```
Teacher wants to VIEW student PHONE number:

1. Get teacher's role_id
2. Find module_id for "Students" (STU)
3. Find action_id for "View" (V)
4. Find field_id for "phone"
5. Query: SELECT is_allowed FROM role_module_action_field
   WHERE role_id = teacher_role
   AND module_id = students_module
   AND action_id = view_action
   AND field_id = phone_field
6. If is_allowed = true → Show phone
   If is_allowed = false or no record → Hide phone
```

## Indexes Summary

### Primary Indexes (Auto-created)
- All `id` columns (UUID PKs)
- All UNIQUE constraints

### Custom Indexes for Performance
- `users.unique_id` - Login lookups
- `users.email` - Email lookups
- `users.role_id` - Role filtering
- `users.status` - Active user queries
- `students` name fields - Search
- `enrollments` foreign keys - Joins
- `marks` foreign keys - Reporting
- `attendance` date fields - Date range queries
- `role_module_action_field` composite - Permission checks
- `audit_logs` timestamp - Log queries

## Cascade Rules

### ON DELETE CASCADE
- Used when child data should be deleted with parent
- Examples:
  - `sections` → `enrollments`
  - `students` → `parents`
  - `teachers` → `teacher_assignments`

### ON DELETE RESTRICT
- Prevents deletion if child records exist
- Examples:
  - `roles` → `users` (can't delete role if users have it)
  - `subjects` → `marks` (can't delete subject if marks exist)

### ON DELETE SET NULL
- Sets FK to NULL when parent is deleted
- Examples:
  - `users` → `users.created_by` (creator can be deleted)
  - `teachers` → `teacher_assignments.subject_id` (subject can be unassigned)

---

**End of Schema Diagram**
