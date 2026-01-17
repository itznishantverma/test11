# Educational ERP Database Schema Documentation

## Table of Contents
1. [Overview](#overview)
2. [Architecture](#architecture)
3. [Unique ID System](#unique-id-system)
4. [Authentication Flow](#authentication-flow)
5. [Permission System](#permission-system)
6. [Scope System](#scope-system)
7. [Schema Relationships](#schema-relationships)
8. [Setup Instructions](#setup-instructions)
9. [Usage Examples](#usage-examples)
10. [Security Best Practices](#security-best-practices)
11. [Supabase Integration](#supabase-integration)

---

## Overview

This is a comprehensive PostgreSQL database schema for a single-institute Educational ERP system with:

- **Field-level RBAC**: Granular permissions down to individual fields
- **Scope-based Access**: Institute-wide, class-wise, section-wise, subject-wise, or owned-data access
- **Unique ID Login**: Custom unique_id format (not email-based) for authentication
- **Supabase Integration**: Built for Supabase with Row Level Security (RLS) policies
- **27 Tables**: Complete coverage of academic management, permissions, audit, and configuration

### Key Features

✅ **Dynamic Role Management**: Create and modify roles without code changes  
✅ **Granular Permissions**: Control access at field level (e.g., teacher can view student name but not phone)  
✅ **Multi-Role Support**: Users can have multiple roles (primary + additional)  
✅ **Status-Based Access**: Only "Active" users can login  
✅ **Audit Logging**: Track all data changes with old/new values  
✅ **Academic Structure**: Classes, sections, subjects, terms, enrollments  
✅ **Feature Flags**: Enable/disable features dynamically  

---

## Architecture

### Database Structure

```
┌─────────────────────────────────────────────────────────────┐
│                    AUTHENTICATION LAYER                      │
│  ┌──────────────┐  ┌──────────┐  ┌─────────────────┐      │
│  │ auth.users   │──│  users   │──│ role_junction   │      │
│  │ (Supabase)   │  │(unique_id)│  │ (multi-role)    │      │
│  └──────────────┘  └──────────┘  └─────────────────┘      │
└─────────────────────────────────────────────────────────────┘
                            │
        ┌───────────────────┼───────────────────┐
        ▼                   ▼                   ▼
┌──────────────┐   ┌──────────────┐   ┌──────────────┐
│   ENTITIES   │   │   ACADEMIC   │   │ PERMISSIONS  │
│              │   │   STRUCTURE  │   │              │
│ • students   │   │ • classes    │   │ • roles      │
│ • teachers   │   │ • sections   │   │ • modules    │
│ • parents    │   │ • subjects   │   │ • actions    │
│ • staff      │   │ • terms      │   │ • fields     │
│              │   │ • enrollments│   │ • RMAF table │
└──────────────┘   └──────────────┘   └──────────────┘
        │                   │                   │
        └───────────────────┼───────────────────┘
                            ▼
                  ┌──────────────────┐
                  │   FEATURES       │
                  │                  │
                  │ • marks          │
                  │ • attendance     │
                  │ • assignments    │
                  │ • audit_logs     │
                  └──────────────────┘
```

### Table Categories

1. **Authentication & Profile** (3 tables)
   - `users`, `roles`, `role_junction`

2. **Core Entities** (4 tables)
   - `students`, `parents`, `teachers`, `staff`

3. **Academic Structure** (5 tables)
   - `academic_years`, `classes`, `sections`, `subjects`, `terms`

4. **Enrollment & Assignments** (2 tables)
   - `enrollments`, `teacher_assignments`

5. **Features** (5 tables)
   - `marks`, `attendance`, `teacher_attendance`, `assignments`

6. **Permission System** (6 tables)
   - `modules`, `actions`, `module_fields`, `role_module_action_field`, `role_scopes`, `role_scope_mapping`

7. **Configuration & Audit** (3 tables)
   - `audit_logs`, `institute_settings`, `feature_flags`

---

## Unique ID System

### Format Specification

**Pattern**: `{INSTITUTE_CODE}{YEAR}{ROLE_CODE}{SERIAL}`

**Example**: `TIME26AD0842`

| Component | Description | Example |
|-----------|-------------|---------|
| `INSTITUTE_CODE` | 4-character institute identifier | `TIME` |
| `YEAR` | Last 2 digits of current year | `26` (2026) |
| `ROLE_CODE` | 2-3 character role identifier | `AD` (Admin) |
| `SERIAL` | 4-digit unique serial/random number | `0842` |

### Role Codes

| Role | Code | Example unique_id |
|------|------|-------------------|
| Admin | `AD` | `TIME26AD0001` |
| Principal | `P` | `TIME26P0002` |
| Vice Principal | `VP` | `TIME26VP0003` |
| Class Teacher | `CT` | `TIME26CT0004` |
| Subject Teacher | `ST` | `TIME26ST0005` |
| Teacher | `T` | `TIME26T0006` |
| Student | `S` | `TIME26S0007` |
| Parent | `PR` | `TIME26PR0008` |
| Staff | `SF` | `TIME26SF0009` |

### Generation Logic

#### Node.js/TypeScript Implementation

```typescript
/**
 * Generate unique_id for user
 * @param instituteCode - 4-character institute code (from env)
 * @param roleCode - Role code from roles table (AD, P, CT, etc.)
 * @returns unique_id string (e.g., "TIME26AD0842")
 */
export function generateUniqueId(
  instituteCode: string,
  roleCode: string
): string {
  // Validate inputs
  if (!instituteCode || instituteCode.length !== 4) {
    throw new Error('Institute code must be 4 characters');
  }
  
  if (!roleCode || roleCode.length < 1 || roleCode.length > 3) {
    throw new Error('Role code must be 1-3 characters');
  }

  // Get last 2 digits of current year
  const year = new Date().getFullYear().toString().slice(-2);

  // Generate 4-digit random number (1000-9999)
  const serial = Math.floor(1000 + Math.random() * 9000).toString();

  // Combine all parts
  return `${instituteCode.toUpperCase()}${year}${roleCode.toUpperCase()}${serial}`;
}

// Usage example
const uniqueId = generateUniqueId('TIME', 'AD');
console.log(uniqueId); // Output: "TIME26AD0842"
```

#### Supabase Edge Function Implementation

```typescript
// supabase/functions/generate-unique-id/index.ts

import { serve } from 'https://deno.land/std@0.168.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const INSTITUTE_CODE = Deno.env.get('INSTITUTE_CODE') || 'TIME';

serve(async (req) => {
  try {
    const { roleCode } = await req.json();

    // Validate role code
    if (!roleCode) {
      return new Response(
        JSON.stringify({ error: 'Role code is required' }),
        { status: 400 }
      );
    }

    // Generate unique_id
    const year = new Date().getFullYear().toString().slice(-2);
    const serial = Math.floor(1000 + Math.random() * 9000).toString();
    const uniqueId = `${INSTITUTE_CODE}${year}${roleCode.toUpperCase()}${serial}`;

    // Check if unique_id already exists (rare collision)
    const supabase = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? ''
    );

    const { data: existing } = await supabase
      .from('users')
      .select('id')
      .eq('unique_id', uniqueId)
      .single();

    // If collision, regenerate (recursive with max attempts)
    if (existing) {
      return serve(req); // Retry
    }

    return new Response(
      JSON.stringify({ uniqueId }),
      { headers: { 'Content-Type': 'application/json' } }
    );
  } catch (error) {
    return new Response(
      JSON.stringify({ error: error.message }),
      { status: 500 }
    );
  }
});
```

#### PostgreSQL Function (Alternative)

```sql
-- Function to generate unique_id directly in database
CREATE OR REPLACE FUNCTION generate_unique_id(
    institute_code VARCHAR(4),
    role_code VARCHAR(3)
)
RETURNS VARCHAR(50) AS $$
DECLARE
    year_part VARCHAR(2);
    serial_part VARCHAR(4);
    new_unique_id VARCHAR(50);
    max_attempts INT := 10;
    attempt INT := 0;
BEGIN
    -- Get last 2 digits of current year
    year_part := RIGHT(EXTRACT(YEAR FROM CURRENT_DATE)::TEXT, 2);
    
    -- Try to generate unique_id with collision detection
    LOOP
        -- Generate random 4-digit serial
        serial_part := LPAD(FLOOR(RANDOM() * 9000 + 1000)::TEXT, 4, '0');
        
        -- Combine parts
        new_unique_id := UPPER(institute_code) || year_part || UPPER(role_code) || serial_part;
        
        -- Check if exists
        IF NOT EXISTS (SELECT 1 FROM users WHERE unique_id = new_unique_id) THEN
            RETURN new_unique_id;
        END IF;
        
        -- Increment attempt counter
        attempt := attempt + 1;
        
        -- Exit if max attempts reached
        IF attempt >= max_attempts THEN
            RAISE EXCEPTION 'Failed to generate unique_id after % attempts', max_attempts;
        END IF;
    END LOOP;
END;
$$ LANGUAGE plpgsql;

-- Usage
SELECT generate_unique_id('TIME', 'AD'); -- Returns: "TIME26AD0842"
```

### Sequential Serial Number (Alternative)

```typescript
/**
 * Generate unique_id with sequential serial number
 */
export async function generateSequentialUniqueId(
  supabase: SupabaseClient,
  instituteCode: string,
  roleCode: string
): Promise<string> {
  const year = new Date().getFullYear().toString().slice(-2);
  const prefix = `${instituteCode.toUpperCase()}${year}${roleCode.toUpperCase()}`;

  // Get last used serial number for this prefix
  const { data, error } = await supabase
    .from('users')
    .select('unique_id')
    .like('unique_id', `${prefix}%`)
    .order('unique_id', { ascending: false })
    .limit(1);

  let nextSerial = 1;

  if (data && data.length > 0) {
    // Extract serial from last unique_id
    const lastSerial = parseInt(data[0].unique_id.slice(-4), 10);
    nextSerial = lastSerial + 1;
  }

  // Pad to 4 digits
  const serial = nextSerial.toString().padStart(4, '0');

  return `${prefix}${serial}`;
}

// Usage
const uniqueId = await generateSequentialUniqueId(supabase, 'TIME', 'AD');
// First: TIME26AD0001
// Second: TIME26AD0002
// Third: TIME26AD0003
```

---

## Authentication Flow

### 1. User Registration/Creation Flow

```mermaid
sequenceDiagram
    participant Admin
    participant Frontend
    participant EdgeFunction
    participant Supabase Auth
    participant Database

    Admin->>Frontend: Create new user
    Frontend->>EdgeFunction: POST /create-user {roleCode, name, email}
    EdgeFunction->>EdgeFunction: Generate unique_id
    EdgeFunction->>Supabase Auth: Create auth.users with unique_id as email
    Supabase Auth-->>EdgeFunction: Return auth_user_id
    EdgeFunction->>Database: Insert into users table
    Database-->>EdgeFunction: User created
    EdgeFunction-->>Frontend: Return {uniqueId, tempPassword}
    Frontend-->>Admin: Display credentials to share
```

### 2. Login Flow (unique_id + password)

```mermaid
sequenceDiagram
    participant User
    participant Frontend
    participant Supabase Auth
    participant Database

    User->>Frontend: Enter unique_id + password
    Frontend->>Frontend: Convert unique_id to email format
    Frontend->>Supabase Auth: signIn(unique_id@domain, password)
    Supabase Auth-->>Frontend: Return JWT with auth_user_id
    Frontend->>Database: Query users WHERE auth_user_id
    Database-->>Frontend: Return user data + role
    Frontend->>Database: Query permissions for role
    Database-->>Frontend: Return permissions + scopes
    Frontend-->>User: Redirect to dashboard with context
```

### 3. Supabase Auth Setup for unique_id Login

#### Option 1: Use unique_id as email (Simpler)

```typescript
// Sign up
const { data, error } = await supabase.auth.signUp({
  email: `${uniqueId}@yourdomain.com`, // Convert to email format
  password: temporaryPassword,
  options: {
    data: {
      unique_id: uniqueId,
      role_code: roleCode
    }
  }
});

// Sign in
const { data, error } = await supabase.auth.signInWithPassword({
  email: `${uniqueId}@yourdomain.com`,
  password: password
});
```

#### Option 2: Custom Authentication (Advanced)

Create a custom auth provider or use Supabase Edge Functions to handle unique_id authentication.

```typescript
// supabase/functions/auth-with-unique-id/index.ts

serve(async (req) => {
  const { uniqueId, password } = await req.json();

  // Look up user by unique_id
  const { data: user } = await supabase
    .from('users')
    .select('auth_user_id, email, status')
    .eq('unique_id', uniqueId)
    .eq('status', 'Active')
    .single();

  if (!user) {
    return new Response(
      JSON.stringify({ error: 'Invalid credentials or inactive user' }),
      { status: 401 }
    );
  }

  // Authenticate with Supabase
  const { data: authData, error } = await supabase.auth.signInWithPassword({
    email: user.email,
    password: password
  });

  if (error) {
    return new Response(
      JSON.stringify({ error: 'Invalid credentials' }),
      { status: 401 }
    );
  }

  return new Response(
    JSON.stringify({ 
      session: authData.session,
      user: authData.user 
    }),
    { headers: { 'Content-Type': 'application/json' } }
  );
});
```

### 4. Frontend Login Component Example

```typescript
// components/Login.tsx

import { useState } from 'react';
import { supabase } from '@/lib/supabase';

export default function Login() {
  const [uniqueId, setUniqueId] = useState('');
  const [password, setPassword] = useState('');

  const handleLogin = async (e: React.FormEvent) => {
    e.preventDefault();

    // Convert unique_id to email format
    const email = `${uniqueId.toLowerCase()}@yourdomain.com`;

    // Sign in with Supabase
    const { data: authData, error: authError } = await supabase.auth.signInWithPassword({
      email,
      password
    });

    if (authError) {
      alert('Invalid credentials');
      return;
    }

    // Fetch user data from users table
    const { data: userData, error: userError } = await supabase
      .from('users')
      .select(`
        *,
        role:roles(*)
      `)
      .eq('auth_user_id', authData.user.id)
      .eq('status', 'Active')
      .single();

    if (userError || !userData) {
      alert('User not found or inactive');
      await supabase.auth.signOut();
      return;
    }

    // Fetch permissions
    const { data: permissions } = await supabase
      .from('role_module_action_field')
      .select(`
        *,
        module:modules(*),
        action:actions(*),
        field:module_fields(*)
      `)
      .eq('role_id', userData.role_id)
      .eq('is_allowed', true);

    // Store in context/state
    // Navigate to dashboard
  };

  return (
    <form onSubmit={handleLogin}>
      <input
        type="text"
        placeholder="Unique ID (e.g., TIME26AD0001)"
        value={uniqueId}
        onChange={(e) => setUniqueId(e.target.value)}
      />
      <input
        type="password"
        placeholder="Password"
        value={password}
        onChange={(e) => setPassword(e.target.value)}
      />
      <button type="submit">Login</button>
    </form>
  );
}
```

---

## Permission System

### Core Concept: Field-Level RBAC

The permission system is built around the `role_module_action_field` table, which defines **exactly what fields** a role can perform **which actions** on within each module.

### Permission Components

1. **Role** - Who is performing the action (Admin, Teacher, Student, etc.)
2. **Module** - What feature/section (Students, Marks, Attendance, etc.)
3. **Action** - What operation (View, Add, Update, Delete, Export, Download)
4. **Field** - Which specific data field (first_name, marks_obtained, phone, etc.)

### Permission Table Structure

```sql
CREATE TABLE role_module_action_field (
    role_id UUID,        -- FK to roles
    module_id UUID,      -- FK to modules
    action_id UUID,      -- FK to actions
    field_id UUID,       -- FK to module_fields
    is_allowed BOOLEAN,  -- TRUE = permission granted
    PRIMARY KEY (role_id, module_id, action_id, field_id)
);
```

### Permission Examples

#### Example 1: Teacher Viewing Student Data

```
Role: Teacher (T)
Module: Students (STU)
Action: View (V)
Fields:
  ✅ first_name - ALLOWED
  ✅ last_name - ALLOWED
  ✅ date_of_birth - ALLOWED
  ❌ phone - DENIED (sensitive)
  ❌ address - DENIED (sensitive)
```

**Database Entries:**

```sql
-- Teacher CAN view first_name
INSERT INTO role_module_action_field VALUES 
(teacher_role_id, students_module_id, view_action_id, first_name_field_id, TRUE);

-- Teacher CAN view last_name
INSERT INTO role_module_action_field VALUES 
(teacher_role_id, students_module_id, view_action_id, last_name_field_id, TRUE);

-- Teacher CANNOT view phone (no entry or is_allowed = FALSE)
```

#### Example 2: Student Viewing Own Marks

```
Role: Student (S)
Module: Marks (MRK)
Action: View (V)
Fields:
  ✅ marks_obtained - ALLOWED
  ✅ total_marks - ALLOWED
  ✅ subject - ALLOWED
  ❌ created_by - DENIED
```

#### Example 3: Class Teacher Managing Attendance

```
Role: Class Teacher (CT)
Module: Attendance (ATT)
Action: Add (A), Update (U), View (V)
Fields:
  ✅ attendance_date - ALL ACTIONS
  ✅ status - ALL ACTIONS
```

### Checking Permissions in Application

#### Backend Query Example

```typescript
/**
 * Check if a role has permission for a specific field action
 */
export async function checkPermission(
  supabase: SupabaseClient,
  roleId: string,
  moduleCode: string,
  actionCode: string,
  fieldName: string
): Promise<boolean> {
  const { data, error } = await supabase
    .from('role_module_action_field')
    .select(`
      is_allowed,
      module:modules!inner(module_code),
      action:actions!inner(action_code),
      field:module_fields!inner(field_name)
    `)
    .eq('role_id', roleId)
    .eq('modules.module_code', moduleCode)
    .eq('actions.action_code', actionCode)
    .eq('module_fields.field_name', fieldName)
    .eq('is_allowed', true)
    .single();

  return !!data && !error;
}

// Usage
const canViewPhone = await checkPermission(
  supabase,
  userRoleId,
  'STU',      // Students module
  'V',        // View action
  'phone'     // Phone field
);

if (canViewPhone) {
  // Show phone field
} else {
  // Hide phone field
}
```

#### Get All Permissions for a Role

```typescript
/**
 * Get all permissions for a role
 */
export async function getRolePermissions(
  supabase: SupabaseClient,
  roleId: string
) {
  const { data, error } = await supabase
    .from('role_module_action_field')
    .select(`
      is_allowed,
      module:modules(module_code, name),
      action:actions(action_code, name),
      field:module_fields(field_name, field_type)
    `)
    .eq('role_id', roleId)
    .eq('is_allowed', true);

  if (error) throw error;

  // Transform to nested structure
  const permissions = {};
  
  data.forEach((perm) => {
    const moduleCode = perm.module.module_code;
    const actionCode = perm.action.action_code;
    const fieldName = perm.field.field_name;

    if (!permissions[moduleCode]) {
      permissions[moduleCode] = {};
    }
    if (!permissions[moduleCode][actionCode]) {
      permissions[moduleCode][actionCode] = [];
    }
    permissions[moduleCode][actionCode].push(fieldName);
  });

  return permissions;
}

// Result structure:
// {
//   "STU": {
//     "V": ["first_name", "last_name", "date_of_birth"],
//     "U": ["first_name", "last_name"]
//   },
//   "MRK": {
//     "V": ["marks_obtained", "total_marks"]
//   }
// }
```

#### Frontend Component with Dynamic Fields

```typescript
// components/StudentForm.tsx

export function StudentForm({ studentId, userRole }) {
  const [permissions, setPermissions] = useState({});
  const [formData, setFormData] = useState({});

  useEffect(() => {
    // Load permissions for user's role
    loadPermissions(userRole.id);
  }, [userRole]);

  const canView = (field: string) => {
    return permissions['STU']?.['V']?.includes(field);
  };

  const canUpdate = (field: string) => {
    return permissions['STU']?.['U']?.includes(field);
  };

  return (
    <form>
      {/* First Name */}
      {canView('first_name') && (
        <input
          value={formData.first_name}
          onChange={(e) => setFormData({ ...formData, first_name: e.target.value })}
          disabled={!canUpdate('first_name')}
        />
      )}

      {/* Phone - Only if permitted */}
      {canView('phone') && (
        <input
          value={formData.phone}
          onChange={(e) => setFormData({ ...formData, phone: e.target.value })}
          disabled={!canUpdate('phone')}
        />
      )}

      {/* Address - May not be visible to all roles */}
      {canView('address') && (
        <textarea
          value={formData.address}
          onChange={(e) => setFormData({ ...formData, address: e.target.value })}
          disabled={!canUpdate('address')}
        />
      )}
    </form>
  );
}
```

### Adding New Permissions

#### Step 1: Define Module Fields

```sql
-- Add new field to module
INSERT INTO module_fields (module_id, field_name, field_type, is_sensitive)
SELECT 
    id,
    'guardian_phone',
    'Phone',
    true
FROM modules WHERE module_code = 'STU';
```

#### Step 2: Grant Permissions to Roles

```sql
-- Grant permission to Admin role
INSERT INTO role_module_action_field (role_id, module_id, action_id, field_id, is_allowed)
SELECT 
    r.id,
    m.id,
    a.id,
    mf.id,
    true
FROM roles r
CROSS JOIN modules m
CROSS JOIN actions a
CROSS JOIN module_fields mf
WHERE r.role_code = 'AD'
AND m.module_code = 'STU'
AND a.action_code IN ('V', 'U', 'D')
AND mf.field_name = 'guardian_phone';
```

---

## Scope System

Scopes define **where** a role has access, while permissions define **what** they can do.

### Scope Types

| Scope Type | Description | Use Case |
|------------|-------------|----------|
| `InstituteWide` | Access to all data across the institute | Admin, Principal |
| `ClassWise` | Access to specific class(es) | Class coordinators |
| `SectionWise` | Access to specific section(s) | Class Teachers |
| `SubjectWise` | Access to specific subject(s) | Subject Teachers |
| `OwnedData` | Access to own data only | Students, Parents |

### Scope Examples

#### Example 1: Class Teacher Scope

```sql
-- Class Teacher has SectionWise scope
INSERT INTO role_scopes (role_id, scope_type, description)
SELECT id, 'SectionWise', 'Access to assigned section only'
FROM roles WHERE role_code = 'CT';

-- Map specific section to the teacher
INSERT INTO role_scope_mapping (role_id, scope_id, section_id, academic_year_id)
SELECT 
    r.id,
    rs.id,
    sec.id,
    ay.id
FROM roles r
JOIN role_scopes rs ON rs.role_id = r.id AND rs.scope_type = 'SectionWise'
CROSS JOIN (SELECT id FROM sections WHERE name = 'A' AND class_id = '...') sec
CROSS JOIN (SELECT id FROM academic_years WHERE is_active = true) ay
WHERE r.role_code = 'CT';
```

#### Example 2: Subject Teacher Scope

```sql
-- Subject Teacher has SubjectWise scope
INSERT INTO role_scopes (role_id, scope_type, description)
SELECT id, 'SubjectWise', 'Access to assigned subjects only'
FROM roles WHERE role_code = 'ST';

-- Map specific subject to the teacher
INSERT INTO role_scope_mapping (role_id, scope_id, subject_id, academic_year_id)
SELECT 
    r.id,
    rs.id,
    sub.id,
    ay.id
FROM roles r
JOIN role_scopes rs ON rs.role_id = r.id AND rs.scope_type = 'SubjectWise'
CROSS JOIN (SELECT id FROM subjects WHERE code = 'MATH') sub
CROSS JOIN (SELECT id FROM academic_years WHERE is_active = true) ay
WHERE r.role_code = 'ST';
```

### Applying Scopes in Queries

```typescript
/**
 * Get students accessible by a user based on their scope
 */
export async function getAccessibleStudents(
  supabase: SupabaseClient,
  userId: string
) {
  // Get user's role and scope
  const { data: user } = await supabase
    .from('users')
    .select(`
      *,
      role:roles(*),
      scopes:role_scopes(*)
    `)
    .eq('id', userId)
    .single();

  const scopeType = user.scopes[0]?.scope_type;

  if (scopeType === 'InstituteWide') {
    // Return all students
    return supabase.from('students').select('*');
  }

  if (scopeType === 'SectionWise') {
    // Get sections mapped to this user
    const { data: mappings } = await supabase
      .from('role_scope_mapping')
      .select('section_id')
      .eq('role_id', user.role_id);

    const sectionIds = mappings.map(m => m.section_id);

    // Return students enrolled in those sections
    return supabase
      .from('students')
      .select(`
        *,
        enrollments!inner(section_id)
      `)
      .in('enrollments.section_id', sectionIds);
  }

  if (scopeType === 'OwnedData') {
    // Return only the user's own student record
    // (requires linking user to student via unique_id or other means)
    return supabase
      .from('students')
      .select('*')
      .eq('id', user.student_id); // Assuming user has student_id
  }

  return { data: [], error: null };
}
```

---

## Schema Relationships

### Entity Relationship Diagram (Text Format)

```
users (Authentication)
├─ auth_user_id → auth.users
├─ role_id → roles (Primary Role)
├─ created_by → users
└─ role_junction (Many-to-Many with roles for additional roles)

students (Entity)
├─ enrollments (One student → Many enrollments)
│  ├─ section_id → sections
│  ├─ academic_year_id → academic_years
│  └─ marks, attendance (via enrollment_id)
└─ parents (One student → Many parents)

teachers (Entity)
├─ teacher_assignments (One teacher → Many assignments)
│  ├─ section_id → sections
│  ├─ subject_id → subjects
│  └─ academic_year_id → academic_years
├─ marks.created_by
├─ attendance.marked_by
└─ teacher_attendance

classes
└─ sections (One class → Many sections)
    ├─ enrollments
    └─ teacher_assignments

academic_years
├─ terms (One year → Many terms)
├─ enrollments
└─ teacher_assignments

Permission System:
roles
├─ role_scopes (One role → Many scope types)
│  └─ role_scope_mapping (Specific scope constraints)
└─ role_module_action_field (Granular permissions)
    ├─ module_id → modules
    ├─ action_id → actions
    └─ field_id → module_fields → modules
```

### Key Relationships

1. **Users ↔ Roles**
   - Primary: `users.role_id → roles.id`
   - Additional: `role_junction` (many-to-many)

2. **Students ↔ Enrollments**
   - One student can have multiple enrollments (different years)
   - One enrollment = one section + one academic year

3. **Teachers ↔ Assignments**
   - One teacher can be assigned to multiple sections
   - Can be ClassTeacher or SubjectTeacher

4. **Permissions**
   - Role → Module → Action → Field = Permission Entry

5. **Scopes**
   - Role → Scope Type → Specific Mapping (section/subject/user)

---

## Setup Instructions

### Prerequisites

- PostgreSQL 15+
- Supabase account (or self-hosted Supabase)
- Node.js 18+ (for Edge Functions)

### Step 1: Create Supabase Project

1. Go to [Supabase Dashboard](https://app.supabase.com/)
2. Create new project
3. Note down:
   - Project URL
   - Anon Key
   - Service Role Key
   - Database Password

### Step 2: Run Schema Migration

```bash
# Connect to your Supabase database
psql "postgresql://postgres:[PASSWORD]@db.[PROJECT-REF].supabase.co:5432/postgres"

# Run schema
\i database/schema.sql

# Run RLS policies
\i database/supabase_rls_policies.sql

# Run seed data
\i database/seed_data.sql
```

**Or via Supabase Dashboard:**

1. Go to SQL Editor
2. Copy contents of `schema.sql`
3. Execute
4. Repeat for `supabase_rls_policies.sql` and `seed_data.sql`

### Step 3: Configure Environment Variables

```bash
# .env.local

# Supabase
NEXT_PUBLIC_SUPABASE_URL=https://[PROJECT-REF].supabase.co
NEXT_PUBLIC_SUPABASE_ANON_KEY=your-anon-key
SUPABASE_SERVICE_ROLE_KEY=your-service-role-key

# Institute Configuration
INSTITUTE_CODE=TIME
INSTITUTE_NAME=The International Model School

# Email Configuration (for unique_id to email conversion)
AUTH_EMAIL_DOMAIN=yourdomain.com
```

### Step 4: Create User Registration Edge Function

```bash
# Initialize Supabase CLI
supabase init

# Create edge function
supabase functions new create-user

# Deploy function
supabase functions deploy create-user --project-ref [YOUR-PROJECT-REF]
```

### Step 5: Test Authentication

```typescript
// test-auth.ts

import { createClient } from '@supabase/supabase-js';

const supabase = createClient(
  process.env.NEXT_PUBLIC_SUPABASE_URL!,
  process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!
);

// Test login with sample user
const testLogin = async () => {
  const uniqueId = 'TIME26AD0001';
  const password = 'test-password';
  
  const email = `${uniqueId.toLowerCase()}@yourdomain.com`;
  
  const { data, error } = await supabase.auth.signInWithPassword({
    email,
    password
  });

  if (error) {
    console.error('Login failed:', error);
    return;
  }

  console.log('Login successful:', data.user);
  
  // Fetch user details
  const { data: userData } = await supabase
    .from('users')
    .select('*, role:roles(*)')
    .eq('unique_id', uniqueId)
    .single();

  console.log('User data:', userData);
};

testLogin();
```

### Step 6: Verify Setup

Run verification queries:

```sql
-- Check roles
SELECT * FROM roles;

-- Check modules
SELECT * FROM modules;

-- Check actions
SELECT * FROM actions;

-- Check permissions count
SELECT COUNT(*) FROM role_module_action_field WHERE is_allowed = true;

-- Check sample users
SELECT unique_id, first_name, last_name, email, r.name as role
FROM users u
JOIN roles r ON r.id = u.role_id;

-- Check RLS policies
SELECT schemaname, tablename, policyname
FROM pg_policies
WHERE schemaname = 'public'
ORDER BY tablename, policyname;
```

---

## Usage Examples

### Example 1: Create New Student User

```typescript
// Create student in auth
const { data: authUser, error: authError } = await supabase.auth.admin.createUser({
  email: `${uniqueId.toLowerCase()}@yourdomain.com`,
  password: temporaryPassword,
  email_confirm: true,
  user_metadata: {
    unique_id: uniqueId
  }
});

// Create student entity
const { data: student } = await supabase
  .from('students')
  .insert({
    first_name: 'Rahul',
    last_name: 'Sharma',
    date_of_birth: '2010-05-15',
    father_name: 'Mr. Sharma',
    mother_name: 'Mrs. Sharma'
  })
  .select()
  .single();

// Create user profile
const { data: user } = await supabase
  .from('users')
  .insert({
    auth_user_id: authUser.user.id,
    unique_id: uniqueId,
    first_name: 'Rahul',
    last_name: 'Sharma',
    email: `${uniqueId.toLowerCase()}@yourdomain.com`,
    role_id: studentRoleId,
    status: 'Active'
  })
  .select()
  .single();

console.log(`Student created with unique_id: ${uniqueId}`);
```

### Example 2: Enroll Student in Class

```typescript
const { data: enrollment } = await supabase
  .from('enrollments')
  .insert({
    student_id: student.id,
    section_id: sectionId, // Class 10-A
    academic_year_id: activeYearId,
    roll_number: 15,
    status: 'Active'
  })
  .select()
  .single();

console.log('Student enrolled:', enrollment);
```

### Example 3: Assign Class Teacher

```typescript
const { data: assignment } = await supabase
  .from('teacher_assignments')
  .insert({
    teacher_id: teacherId,
    section_id: sectionId,
    academic_year_id: activeYearId,
    assignment_type: 'ClassTeacher',
    subject_id: null // Class teacher, not subject-specific
  })
  .select()
  .single();

console.log('Teacher assigned:', assignment);
```

### Example 4: Mark Attendance

```typescript
const { data: attendance} = await supabase
  .from('attendance')
  .insert({
    enrollment_id: enrollmentId,
    attendance_date: '2026-01-15',
    status: 'Present',
    marked_by: teacherId
  })
  .select()
  .single();

console.log('Attendance marked:', attendance);
```

### Example 5: Add Marks

```typescript
const { data: marks } = await supabase
  .from('marks')
  .insert({
    enrollment_id: enrollmentId,
    subject_id: mathSubjectId,
    academic_year_id: activeYearId,
    term_id: term1Id,
    marks_obtained: 85,
    total_marks: 100,
    created_by: teacherId
  })
  .select()
  .single();

console.log('Marks added:', marks);
```

### Example 6: Query with Permissions

```typescript
/**
 * Get student list with only permitted fields
 */
async function getStudentsForRole(roleId: string) {
  // Get permitted fields
  const { data: permissions } = await supabase
    .from('role_module_action_field')
    .select(`
      field:module_fields(field_name)
    `)
    .eq('role_id', roleId)
    .eq('module.module_code', 'STU')
    .eq('action.action_code', 'V')
    .eq('is_allowed', true);

  const allowedFields = permissions.map(p => p.field.field_name);

  // Build select query with only allowed fields
  const selectClause = allowedFields.join(', ');
  
  const { data: students } = await supabase
    .from('students')
    .select(selectClause);

  return students;
}
```

---

## Security Best Practices

### 1. Never Store Passwords in Database

- Use Supabase `auth.users` for authentication
- Never store passwords in `users` table
- Use bcrypt/scrypt for any custom auth logic

### 2. Enforce Status Checks

```sql
-- Always check user status in queries
SELECT * FROM users WHERE status = 'Active';

-- In RLS policies
CREATE POLICY users_select_active ON users
FOR SELECT
USING (status = 'Active' AND auth_user_id = auth.uid());
```

### 3. Audit All Changes

```typescript
// Audit log helper
async function auditLog(
  supabase: SupabaseClient,
  userId: string,
  module: string,
  action: string,
  entityId: string,
  oldValues: any,
  newValues: any
) {
  await supabase.from('audit_logs').insert({
    user_id: userId,
    module,
    action,
    entity_id: entityId,
    entity_type: module,
    old_values: oldValues,
    new_values: newValues,
    ip_address: req.ip,
    user_agent: req.headers['user-agent']
  });
}
```

### 4. Use Row Level Security (RLS)

- Enable RLS on all tables
- Define policies for each role
- Test policies thoroughly

```sql
-- Test RLS policy
SET ROLE authenticated;
SET request.jwt.claim.sub = 'user-uuid';
SELECT * FROM students; -- Should only return permitted rows
```

### 5. Validate Scopes in Application

```typescript
// Always validate scope before data access
async function validateScope(userId: string, sectionId: string) {
  const { data: mapping } = await supabase
    .from('role_scope_mapping')
    .select('*')
    .eq('user_id', userId)
    .eq('section_id', sectionId)
    .single();

  if (!mapping) {
    throw new Error('Access denied: Out of scope');
  }
}
```

### 6. Sanitize Inputs

```typescript
// Always validate and sanitize inputs
function sanitizeUniqueId(input: string): string {
  // Remove any non-alphanumeric characters
  return input.replace(/[^A-Z0-9]/gi, '').toUpperCase();
}

const uniqueId = sanitizeUniqueId(userInput);
```

### 7. Rate Limiting

```typescript
// Implement rate limiting for authentication
import rateLimit from 'express-rate-limit';

const loginLimiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 minutes
  max: 5, // 5 requests per windowMs
  message: 'Too many login attempts, please try again later'
});

app.post('/api/login', loginLimiter, handleLogin);
```

### 8. Secure Environment Variables

```bash
# Never commit these to version control
# Use .env.local and add to .gitignore

# Production
SUPABASE_SERVICE_ROLE_KEY=*** # Keep secret!
DATABASE_URL=*** # Keep secret!
JWT_SECRET=*** # Keep secret!
```

---

## Supabase Integration

### Dashboard Setup

1. **Enable RLS**
   - Table Editor → Select table → Enable RLS

2. **Create RLS Policies**
   - Authentication → Policies → New Policy
   - Or run `supabase_rls_policies.sql`

3. **Set up Auth Providers**
   - Authentication → Providers
   - Configure email/password provider

4. **Configure Email Templates**
   - Authentication → Email Templates
   - Customize invitation and password reset emails

### Edge Functions

#### Deploy Edge Function

```bash
# Login to Supabase
supabase login

# Link project
supabase link --project-ref [YOUR-PROJECT-REF]

# Deploy function
supabase functions deploy create-user
supabase functions deploy generate-unique-id
```

#### Invoke Edge Function

```typescript
const { data, error } = await supabase.functions.invoke('generate-unique-id', {
  body: { roleCode: 'AD' }
});

console.log('Generated unique_id:', data.uniqueId);
```

### Realtime Subscriptions

```typescript
// Subscribe to marks updates
const subscription = supabase
  .channel('marks-changes')
  .on(
    'postgres_changes',
    {
      event: 'INSERT',
      schema: 'public',
      table: 'marks'
    },
    (payload) => {
      console.log('New marks added:', payload.new);
    }
  )
  .subscribe();
```

### Storage Integration

```typescript
// Upload assignment file
const { data, error } = await supabase.storage
  .from('assignments')
  .upload(`${assignmentId}/file.pdf`, file);

// Update assignment with file URL
await supabase
  .from('assignments')
  .update({ file_url: data.path })
  .eq('id', assignmentId);
```

---

## Maintenance & Operations

### Regular Maintenance Tasks

1. **Cleanup Old Audit Logs**
```sql
-- Delete audit logs older than 1 year
DELETE FROM audit_logs 
WHERE created_at < NOW() - INTERVAL '1 year';
```

2. **Deactivate Graduated Students**
```sql
-- Update student status at year end
UPDATE enrollments 
SET status = 'Graduated'
WHERE academic_year_id = (SELECT id FROM academic_years WHERE year = '2025-2026')
AND section_id IN (SELECT id FROM sections WHERE class_id = (SELECT id FROM classes WHERE grade_level = 12));
```

3. **Backup Database**
```bash
# Daily backup
pg_dump -h db.xxx.supabase.co -U postgres -d postgres > backup_$(date +%Y%m%d).sql
```

### Monitoring Queries

```sql
-- Active users count
SELECT COUNT(*) FROM users WHERE status = 'Active';

-- Today's attendance rate
SELECT 
  COUNT(CASE WHEN status = 'Present' THEN 1 END) * 100.0 / COUNT(*) as attendance_rate
FROM attendance 
WHERE attendance_date = CURRENT_DATE;

-- Permissions audit
SELECT r.name, COUNT(*) as permission_count
FROM role_module_action_field rmaf
JOIN roles r ON r.id = rmaf.role_id
WHERE rmaf.is_allowed = true
GROUP BY r.name;
```

---

## Troubleshooting

### Issue 1: User Cannot Login

**Check:**
1. User status is 'Active'
2. unique_id format is correct
3. Supabase auth.users entry exists
4. RLS policies allow access

```sql
-- Debug query
SELECT 
  u.unique_id,
  u.status,
  u.auth_user_id,
  r.name as role
FROM users u
JOIN roles r ON r.id = u.role_id
WHERE u.unique_id = 'TIME26AD0001';
```

### Issue 2: Permission Denied

**Check:**
1. Role has permission in `role_module_action_field`
2. Field is in `module_fields`
3. RLS policy allows operation

```sql
-- Check permissions
SELECT 
  r.name as role,
  m.name as module,
  a.name as action,
  mf.field_name,
  rmaf.is_allowed
FROM role_module_action_field rmaf
JOIN roles r ON r.id = rmaf.role_id
JOIN modules m ON m.id = rmaf.module_id
JOIN actions a ON a.id = rmaf.action_id
JOIN module_fields mf ON mf.id = rmaf.field_id
WHERE r.role_code = 'T'
AND m.module_code = 'STU';
```

### Issue 3: Scope Not Working

**Check:**
1. Role has scope defined in `role_scopes`
2. Scope mapping exists in `role_scope_mapping`
3. Academic year is active

```sql
-- Check scope mappings
SELECT 
  r.name as role,
  rs.scope_type,
  rsm.section_id,
  rsm.subject_id
FROM role_scope_mapping rsm
JOIN role_scopes rs ON rs.id = rsm.scope_id
JOIN roles r ON r.id = rsm.role_id
WHERE r.role_code = 'CT';
```

---

## Support & Resources

- **Supabase Docs**: https://supabase.com/docs
- **PostgreSQL Docs**: https://www.postgresql.org/docs/
- **RLS Guide**: https://supabase.com/docs/guides/auth/row-level-security

---

## License

This schema is provided as-is for educational purposes. Modify as needed for your use case.

---

## Changelog

### Version 1.0.0 (2026-01-15)
- Initial schema release
- 27 tables with full RBAC
- Unique ID authentication system
- Field-level permissions
- Scope-based access control
- Supabase RLS policies
- Complete seed data

---

**End of Documentation**
