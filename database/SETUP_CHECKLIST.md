# Setup Checklist - Educational ERP Database

Use this checklist to ensure your database is properly configured.

## Pre-Deployment Checklist

### Environment Setup
- [ ] PostgreSQL 15+ installed OR Supabase project created
- [ ] Database credentials obtained
- [ ] `psql` client installed (for command-line setup)
- [ ] Node.js 18+ installed
- [ ] Git repository initialized

### Configuration Files
- [ ] `.env.local` created with all required variables
- [ ] `INSTITUTE_CODE` set (4 characters)
- [ ] `SUPABASE_URL` set
- [ ] `SUPABASE_ANON_KEY` set
- [ ] `SUPABASE_SERVICE_ROLE_KEY` set
- [ ] `AUTH_EMAIL_DOMAIN` set
- [ ] `.env.local` added to `.gitignore`

## Database Deployment Checklist

### Schema Deployment
- [ ] Connected to database successfully
- [ ] Ran `schema.sql` without errors
- [ ] Verified 27 tables created
- [ ] Verified all foreign keys created
- [ ] Verified all indexes created
- [ ] Verified triggers created

### RLS Policies (Supabase Only)
- [ ] Ran `supabase_rls_policies.sql` without errors
- [ ] Verified RLS enabled on all 27 tables
- [ ] Verified helper functions created
- [ ] Verified policies created for all tables

### Seed Data
- [ ] Ran `seed_data.sql` without errors
- [ ] Verified 9 roles inserted
- [ ] Verified 9 modules inserted
- [ ] Verified 6 actions inserted
- [ ] Verified module fields inserted
- [ ] Verified permissions inserted (role_module_action_field)
- [ ] Verified role scopes inserted
- [ ] Verified academic years inserted
- [ ] Verified classes inserted (12 classes)
- [ ] Verified sections inserted (36 sections)
- [ ] Verified subjects inserted (12 subjects)
- [ ] Verified sample teachers inserted (4 teachers)
- [ ] Verified sample students inserted (4 students)
- [ ] Verified sample users inserted (6 users)

## Verification Checklist

### Table Count Verification

```sql
SELECT COUNT(*) FROM information_schema.tables 
WHERE table_schema = 'public' AND table_type = 'BASE TABLE';
-- Expected: 27
```

- [ ] ✅ 27 tables exist

### Data Verification

```sql
-- Roles
SELECT COUNT(*) FROM roles; -- Expected: 9
SELECT name, role_code FROM roles ORDER BY name;

-- Modules
SELECT COUNT(*) FROM modules; -- Expected: 9
SELECT name, module_code FROM modules ORDER BY name;

-- Actions
SELECT COUNT(*) FROM actions; -- Expected: 6
SELECT name, action_code FROM actions ORDER BY name;

-- Users
SELECT COUNT(*) FROM users; -- Expected: 6 (sample users)
SELECT unique_id, first_name, last_name FROM users ORDER BY unique_id;

-- Permissions
SELECT COUNT(*) FROM role_module_action_field WHERE is_allowed = true;
-- Expected: Several hundred (varies by configuration)
```

- [ ] ✅ 9 roles exist
- [ ] ✅ 9 modules exist
- [ ] ✅ 6 actions exist
- [ ] ✅ 6 sample users exist
- [ ] ✅ Permissions exist

### Foreign Key Verification

```sql
SELECT
    COUNT(*)
FROM information_schema.table_constraints
WHERE constraint_type = 'FOREIGN KEY'
AND table_schema = 'public';
-- Expected: 40+ foreign keys
```

- [ ] ✅ Foreign keys created

### Index Verification

```sql
SELECT COUNT(*)
FROM pg_indexes
WHERE schemaname = 'public';
-- Expected: 50+ indexes (including PKs)
```

- [ ] ✅ Indexes created

### RLS Verification (Supabase)

```sql
-- Check RLS enabled
SELECT COUNT(*)
FROM pg_tables
WHERE schemaname = 'public'
AND rowsecurity = true;
-- Expected: 27

-- Check policies
SELECT COUNT(*)
FROM pg_policies
WHERE schemaname = 'public';
-- Expected: 80+ policies
```

- [ ] ✅ RLS enabled on all tables
- [ ] ✅ Policies created

## Application Setup Checklist

### Supabase Edge Functions
- [ ] Supabase CLI installed
- [ ] Logged into Supabase CLI
- [ ] Project linked
- [ ] `create-user` function deployed

### Environment Variables
- [ ] `.env.local` created in project root
- [ ] All variables set correctly
- [ ] Variables NOT committed to Git

### Dependencies
- [ ] `npm install` completed
- [ ] No dependency errors
- [ ] TypeScript types available

## Testing Checklist

### Database Tests

```sql
-- Test 1: Create a test user
INSERT INTO users (unique_id, first_name, last_name, email, role_id, status)
SELECT 'TEST26AD9999', 'Test', 'User', 'test@test.com', id, 'Active'
FROM roles WHERE role_code = 'AD';

-- Verify
SELECT * FROM users WHERE unique_id = 'TEST26AD9999';

-- Cleanup
DELETE FROM users WHERE unique_id = 'TEST26AD9999';
```

- [ ] ✅ Can insert user
- [ ] ✅ Can query user
- [ ] ✅ Can delete user

```sql
-- Test 2: Query permissions for a role
SELECT 
    m.module_code,
    a.action_code,
    mf.field_name,
    rmaf.is_allowed
FROM role_module_action_field rmaf
JOIN roles r ON r.id = rmaf.role_id
JOIN modules m ON m.id = rmaf.module_id
JOIN actions a ON a.id = rmaf.action_id
JOIN module_fields mf ON mf.id = rmaf.field_id
WHERE r.role_code = 'AD'
AND rmaf.is_allowed = true
LIMIT 10;
```

- [ ] ✅ Permissions query works

```sql
-- Test 3: Check scope mappings
SELECT 
    r.name as role,
    rs.scope_type
FROM role_scopes rs
JOIN roles r ON r.id = rs.role_id
ORDER BY r.name;
```

- [ ] ✅ Scopes query works

### Authentication Tests

- [ ] Can generate unique_id via Edge Function
- [ ] Can create user in Supabase Auth
- [ ] Can insert user in users table
- [ ] Can login with unique_id (converted to email)
- [ ] Can fetch user data after login
- [ ] Can load permissions after login

### Application Tests

- [ ] `npm run dev` starts without errors
- [ ] Can access [http://localhost:3000](http://localhost:3000)
- [ ] No console errors
- [ ] Database connection works
- [ ] Can query data from frontend

## Security Checklist

### Database Security
- [ ] RLS enabled on all tables
- [ ] Service role key kept secret
- [ ] Database password is strong
- [ ] Connection uses SSL/TLS
- [ ] No sensitive data in version control
- [ ] Audit logging enabled

### Application Security
- [ ] Environment variables in `.env.local`
- [ ] `.env.local` in `.gitignore`
- [ ] No hardcoded credentials
- [ ] API keys not exposed to client
- [ ] CORS configured properly
- [ ] Rate limiting considered

### Access Control
- [ ] Only Active users can login
- [ ] Permissions enforced in queries
- [ ] Scopes enforced in queries
- [ ] Field-level access checked
- [ ] Admin functions protected

## Production Checklist

### Before Going Live
- [ ] All sample users reviewed/removed
- [ ] Real admin user created
- [ ] Institute settings updated
- [ ] Contact information updated
- [ ] Feature flags configured
- [ ] Backup strategy in place
- [ ] Monitoring set up
- [ ] Error logging configured
- [ ] Performance tested
- [ ] Security audit completed

### Backup & Recovery
- [ ] Database backup scheduled
- [ ] Backup restoration tested
- [ ] Recovery procedure documented
- [ ] Backup storage secure

### Documentation
- [ ] Admin documentation prepared
- [ ] User documentation prepared
- [ ] API documentation prepared (if applicable)
- [ ] Deployment runbook created

## Post-Deployment Checklist

### Day 1
- [ ] Monitor database performance
- [ ] Check for errors in logs
- [ ] Verify all features working
- [ ] Test user creation
- [ ] Test login/logout
- [ ] Test permissions
- [ ] Test scopes

### Week 1
- [ ] Monitor query performance
- [ ] Check slow query log
- [ ] Review audit logs
- [ ] Check disk usage
- [ ] Verify backups running
- [ ] User feedback collected
- [ ] Bug fixes deployed

### Month 1
- [ ] Performance optimization applied
- [ ] User training completed
- [ ] Feature requests collected
- [ ] Security review completed
- [ ] Documentation updated

## Troubleshooting Reference

### Issue: Tables not created
- [ ] Check schema.sql syntax
- [ ] Check database permissions
- [ ] Check PostgreSQL version (15+)
- [ ] Review error messages

### Issue: RLS not working
- [ ] Verify RLS enabled: `ALTER TABLE x ENABLE ROW LEVEL SECURITY;`
- [ ] Check policies exist
- [ ] Verify helper functions created
- [ ] Test with correct user context

### Issue: Login fails
- [ ] Verify user exists in auth.users
- [ ] Verify user exists in users table
- [ ] Check user status is 'Active'
- [ ] Verify unique_id format correct
- [ ] Check password correct

### Issue: Permission denied
- [ ] Check role_module_action_field entries
- [ ] Verify role_id matches
- [ ] Check is_allowed = true
- [ ] Verify module/action/field IDs correct

### Issue: Scope not working
- [ ] Check role_scopes exist
- [ ] Verify role_scope_mapping entries
- [ ] Check academic_year is active
- [ ] Verify section/subject IDs correct

## Support Resources

- [ ] [Complete Documentation](README.md)
- [ ] [Quick Reference](QUICK_REFERENCE.md)
- [ ] [Migration Guide](MIGRATION_GUIDE.md)
- [ ] [Schema Diagram](SCHEMA_DIAGRAM.md)
- [ ] [Supabase Docs](https://supabase.com/docs)
- [ ] [PostgreSQL Docs](https://www.postgresql.org/docs/)

## Sign-off

### Database Administrator
- [ ] Schema deployed successfully
- [ ] Data verified
- [ ] Backups configured
- Name: _________________ Date: _______

### Developer
- [ ] Application deployed
- [ ] Tests passing
- [ ] Documentation complete
- Name: _________________ Date: _______

### Project Manager
- [ ] All requirements met
- [ ] Stakeholders informed
- [ ] Go-live approved
- Name: _________________ Date: _______

---

**Setup Complete!** ✅

Your Educational ERP database is ready for use.
