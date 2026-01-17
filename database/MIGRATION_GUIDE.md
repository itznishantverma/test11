# Migration Guide - Educational ERP Database

## Overview

This guide will walk you through deploying the Educational ERP database schema to your PostgreSQL/Supabase instance.

## Prerequisites

Before starting, ensure you have:

- [ ] PostgreSQL 15+ installed (or Supabase project created)
- [ ] Database connection credentials
- [ ] `psql` client installed (for PostgreSQL)
- [ ] Admin access to the database
- [ ] Backup of any existing data (if applicable)

## Migration Steps

### Option 1: Fresh Installation (Recommended)

#### Step 1: Create Database (PostgreSQL only)

```bash
# Connect to PostgreSQL
psql -U postgres

# Create database
CREATE DATABASE educational_erp;

# Connect to the database
\c educational_erp
```

For Supabase: Skip this step, use the provided database.

#### Step 2: Run Schema Migration

```bash
# Connect to your database
psql -U postgres -d educational_erp -f database/schema.sql

# Or for Supabase
psql "postgresql://postgres:[PASSWORD]@db.[PROJECT-REF].supabase.co:5432/postgres" -f database/schema.sql
```

**Expected Output:**
```
CREATE EXTENSION
CREATE TABLE
CREATE TABLE
... (27 tables total)
CREATE INDEX
CREATE INDEX
... (multiple indexes)
CREATE TRIGGER
CREATE TRIGGER
... (triggers for updated_at)
```

**Verify:**
```sql
-- Should return 27
SELECT COUNT(*) FROM information_schema.tables 
WHERE table_schema = 'public' AND table_type = 'BASE TABLE';
```

#### Step 3: Apply RLS Policies (Supabase only)

```bash
psql "postgresql://postgres:[PASSWORD]@db.[PROJECT-REF].supabase.co:5432/postgres" -f database/supabase_rls_policies.sql
```

**Expected Output:**
```
ALTER TABLE
CREATE FUNCTION
CREATE POLICY
... (multiple policies)
```

**Verify:**
```sql
-- Check RLS is enabled
SELECT schemaname, tablename, rowsecurity
FROM pg_tables
WHERE schemaname = 'public'
AND rowsecurity = true;

-- Should return all 27 tables
```

#### Step 4: Seed Initial Data

```bash
psql "postgresql://postgres:[PASSWORD]@db.[PROJECT-REF].supabase.co:5432/postgres" -f database/seed_data.sql
```

**Expected Output:**
```
INSERT 0 9  (roles)
INSERT 0 9  (modules)
INSERT 0 6  (actions)
INSERT 0 XX (module_fields)
INSERT 0 XXX (role_module_action_field)
... (more inserts)
```

**Verify:**
```sql
-- Check roles
SELECT COUNT(*) FROM roles; -- Should be 9

-- Check modules
SELECT COUNT(*) FROM modules; -- Should be 9

-- Check actions
SELECT COUNT(*) FROM actions; -- Should be 6

-- Check users
SELECT unique_id, first_name, last_name FROM users;
-- Should return 6 sample users
```

### Option 2: Using Supabase Dashboard

#### Step 1: Open SQL Editor

1. Go to your Supabase project
2. Click "SQL Editor" in the left sidebar
3. Click "New query"

#### Step 2: Run Schema

1. Open `database/schema.sql`
2. Copy entire contents
3. Paste into SQL Editor
4. Click "Run"
5. Wait for completion (may take 30-60 seconds)

#### Step 3: Run RLS Policies

1. Open `database/supabase_rls_policies.sql`
2. Copy entire contents
3. Paste into new SQL Editor query
4. Click "Run"

#### Step 4: Run Seed Data

1. Open `database/seed_data.sql`
2. Copy entire contents
3. Paste into new SQL Editor query
4. Click "Run"

### Option 3: Using Migration Tool

If you're using a migration tool like Flyway or Liquibase:

```bash
# Create migration files
database/migrations/V1__create_schema.sql          (schema.sql)
database/migrations/V2__create_rls_policies.sql    (supabase_rls_policies.sql)
database/migrations/V3__seed_data.sql              (seed_data.sql)

# Run migration tool
flyway migrate
# or
liquibase update
```

## Post-Migration Steps

### 1. Verify Table Creation

```sql
-- List all tables
\dt

-- Or
SELECT table_name 
FROM information_schema.tables 
WHERE table_schema = 'public' 
AND table_type = 'BASE TABLE'
ORDER BY table_name;
```

**Expected Tables (27):**
```
academic_years
actions
assignments
attendance
audit_logs
classes
enrollments
feature_flags
institute_settings
marks
module_fields
modules
parents
role_junction
role_module_action_field
role_scope_mapping
role_scopes
roles
sections
staff
students
subjects
teacher_assignments
teacher_attendance
teachers
terms
users
```

### 2. Verify Foreign Keys

```sql
SELECT
    tc.table_name, 
    kcu.column_name, 
    ccu.table_name AS foreign_table_name,
    ccu.column_name AS foreign_column_name 
FROM information_schema.table_constraints AS tc 
JOIN information_schema.key_column_usage AS kcu
    ON tc.constraint_name = kcu.constraint_name
JOIN information_schema.constraint_column_usage AS ccu
    ON ccu.constraint_name = tc.constraint_name
WHERE tc.constraint_type = 'FOREIGN KEY'
ORDER BY tc.table_name;
```

### 3. Verify Indexes

```sql
SELECT
    tablename,
    indexname,
    indexdef
FROM pg_indexes
WHERE schemaname = 'public'
ORDER BY tablename, indexname;
```

### 4. Verify RLS Policies (Supabase)

```sql
SELECT
    schemaname,
    tablename,
    policyname,
    permissive,
    roles,
    cmd
FROM pg_policies
WHERE schemaname = 'public'
ORDER BY tablename, policyname;
```

### 5. Test Sample Data

```sql
-- Check roles
SELECT name, role_code FROM roles ORDER BY name;

-- Check modules
SELECT name, module_code FROM modules ORDER BY name;

-- Check actions
SELECT name, action_code FROM actions ORDER BY name;

-- Check sample users
SELECT 
    unique_id,
    first_name || ' ' || last_name as name,
    email,
    r.name as role
FROM users u
JOIN roles r ON r.id = u.role_id
ORDER BY unique_id;

-- Check permissions count
SELECT 
    r.name as role,
    COUNT(*) as permission_count
FROM role_module_action_field rmaf
JOIN roles r ON r.id = rmaf.role_id
WHERE rmaf.is_allowed = true
GROUP BY r.name
ORDER BY permission_count DESC;
```

## Configuration

### 1. Update Institute Settings

```sql
-- Update institute code
UPDATE institute_settings 
SET value = '{"name": "Your School Name", "code": "ABCD"}'
WHERE key = 'institute_name';

-- Update contact info
UPDATE institute_settings
SET value = '{"phone": "+1-xxx-xxx-xxxx", "email": "info@yourschool.edu"}'
WHERE key = 'institute_contact';
```

### 2. Create Admin User (Production)

```sql
-- First, create user in Supabase Auth via Dashboard or API
-- Then insert into users table:

INSERT INTO users (
    auth_user_id,
    unique_id,
    first_name,
    last_name,
    email,
    role_id,
    status
) VALUES (
    'auth-user-uuid-from-supabase',
    'ABCD26AD0001',  -- Your institute code
    'Admin',
    'User',
    'admin@yourschool.edu',
    (SELECT id FROM roles WHERE role_code = 'AD'),
    'Active'
);
```

### 3. Configure Environment Variables

Create `.env.local` file:

```bash
# Supabase
NEXT_PUBLIC_SUPABASE_URL=https://xxx.supabase.co
NEXT_PUBLIC_SUPABASE_ANON_KEY=your-anon-key
SUPABASE_SERVICE_ROLE_KEY=your-service-role-key

# Institute
INSTITUTE_CODE=ABCD  # Change this!
INSTITUTE_NAME=Your School Name

# Auth
AUTH_EMAIL_DOMAIN=yourschool.edu
```

## Rollback Procedure

If you need to rollback the migration:

### Complete Rollback

```sql
-- Drop all tables (WARNING: This deletes ALL data!)
DROP TABLE IF EXISTS audit_logs CASCADE;
DROP TABLE IF EXISTS feature_flags CASCADE;
DROP TABLE IF EXISTS institute_settings CASCADE;
DROP TABLE IF EXISTS role_scope_mapping CASCADE;
DROP TABLE IF EXISTS role_scopes CASCADE;
DROP TABLE IF EXISTS role_module_action_field CASCADE;
DROP TABLE IF EXISTS module_fields CASCADE;
DROP TABLE IF EXISTS actions CASCADE;
DROP TABLE IF EXISTS modules CASCADE;
DROP TABLE IF EXISTS assignments CASCADE;
DROP TABLE IF EXISTS teacher_attendance CASCADE;
DROP TABLE IF EXISTS attendance CASCADE;
DROP TABLE IF EXISTS marks CASCADE;
DROP TABLE IF EXISTS terms CASCADE;
DROP TABLE IF EXISTS teacher_assignments CASCADE;
DROP TABLE IF EXISTS enrollments CASCADE;
DROP TABLE IF EXISTS subjects CASCADE;
DROP TABLE IF EXISTS sections CASCADE;
DROP TABLE IF EXISTS classes CASCADE;
DROP TABLE IF EXISTS academic_years CASCADE;
DROP TABLE IF EXISTS staff CASCADE;
DROP TABLE IF EXISTS teachers CASCADE;
DROP TABLE IF EXISTS parents CASCADE;
DROP TABLE IF EXISTS students CASCADE;
DROP TABLE IF EXISTS role_junction CASCADE;
DROP TABLE IF EXISTS users CASCADE;
DROP TABLE IF EXISTS roles CASCADE;

-- Drop functions
DROP FUNCTION IF EXISTS update_updated_at_column() CASCADE;
DROP FUNCTION IF EXISTS auth.user_id() CASCADE;
DROP FUNCTION IF EXISTS get_user_role_id() CASCADE;
DROP FUNCTION IF EXISTS get_user_role_code() CASCADE;
DROP FUNCTION IF EXISTS has_role(VARCHAR) CASCADE;
DROP FUNCTION IF EXISTS has_any_role(VARCHAR[]) CASCADE;
DROP FUNCTION IF EXISTS get_current_user_id() CASCADE;
DROP FUNCTION IF EXISTS is_user_active() CASCADE;
```

### Partial Rollback (Keep Schema, Remove Data)

```sql
-- Disable triggers temporarily
SET session_replication_role = 'replica';

-- Delete all data (keeps schema)
TRUNCATE TABLE audit_logs CASCADE;
TRUNCATE TABLE role_scope_mapping CASCADE;
TRUNCATE TABLE role_module_action_field CASCADE;
TRUNCATE TABLE module_fields CASCADE;
TRUNCATE TABLE assignments CASCADE;
TRUNCATE TABLE teacher_attendance CASCADE;
TRUNCATE TABLE attendance CASCADE;
TRUNCATE TABLE marks CASCADE;
TRUNCATE TABLE teacher_assignments CASCADE;
TRUNCATE TABLE enrollments CASCADE;
TRUNCATE TABLE parents CASCADE;
TRUNCATE TABLE role_junction CASCADE;
TRUNCATE TABLE users CASCADE;
TRUNCATE TABLE students CASCADE;
TRUNCATE TABLE teachers CASCADE;
TRUNCATE TABLE staff CASCADE;
TRUNCATE TABLE terms CASCADE;
TRUNCATE TABLE subjects CASCADE;
TRUNCATE TABLE sections CASCADE;
TRUNCATE TABLE classes CASCADE;
TRUNCATE TABLE academic_years CASCADE;
TRUNCATE TABLE role_scopes CASCADE;
TRUNCATE TABLE actions CASCADE;
TRUNCATE TABLE modules CASCADE;
TRUNCATE TABLE roles CASCADE;

-- Re-enable triggers
SET session_replication_role = 'origin';

-- Re-run seed data
\i database/seed_data.sql
```

## Troubleshooting

### Issue: "relation already exists"

**Solution:**
```sql
-- Check if tables exist
SELECT table_name FROM information_schema.tables 
WHERE table_schema = 'public';

-- Drop existing tables (see Rollback section)
-- Then re-run migration
```

### Issue: "permission denied"

**Solution:**
```bash
# Ensure you're using the correct user with sufficient privileges
psql -U postgres  # Use superuser

# Or grant permissions
GRANT ALL PRIVILEGES ON DATABASE educational_erp TO your_user;
```

### Issue: Foreign key constraint violations

**Solution:**
```sql
-- Run tables in correct order (schema.sql already handles this)
-- Or disable foreign key checks temporarily (NOT recommended)
SET session_replication_role = 'replica';
-- ... run queries ...
SET session_replication_role = 'origin';
```

### Issue: RLS policies not working

**Solution:**
```sql
-- Verify RLS is enabled
SELECT tablename, rowsecurity FROM pg_tables 
WHERE schemaname = 'public';

-- Enable RLS if needed
ALTER TABLE table_name ENABLE ROW LEVEL SECURITY;

-- Check if policies exist
SELECT * FROM pg_policies WHERE schemaname = 'public';
```

## Performance Optimization

After migration, consider these optimizations:

### 1. Analyze Tables

```sql
-- Update table statistics
ANALYZE;

-- Or analyze specific table
ANALYZE users;
```

### 2. Create Additional Indexes (if needed)

```sql
-- Example: If you frequently query by student name
CREATE INDEX idx_students_full_name ON students((first_name || ' ' || last_name));

-- Example: If you frequently query marks by date
CREATE INDEX idx_marks_created_at ON marks(created_at);
```

### 3. Set up Automatic Vacuum (PostgreSQL)

```sql
-- Configure autovacuum settings in postgresql.conf
-- Or manually vacuum
VACUUM ANALYZE;
```

## Next Steps

After successful migration:

1. ✅ Deploy Supabase Edge Functions (see `supabase/functions/`)
2. ✅ Set up authentication flow in your application
3. ✅ Configure email templates in Supabase
4. ✅ Test login with sample users
5. ✅ Create your first real users
6. ✅ Set up backup schedule
7. ✅ Configure monitoring and alerts

## Support

If you encounter issues:

1. Check `database/README.md` for detailed documentation
2. Verify all prerequisites are met
3. Check PostgreSQL/Supabase logs for errors
4. Ensure all environment variables are set correctly

---

**Migration Complete!** 🎉

Your Educational ERP database is now ready to use.
