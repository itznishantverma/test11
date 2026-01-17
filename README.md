# Educational ERP System

A comprehensive single-institute Educational ERP system with **field-level RBAC**, **unique_id-based authentication**, and **scope-based access control**, built with Next.js 16 and PostgreSQL/Supabase.

## 🎯 Key Features

- ✅ **Field-Level Permissions**: Granular access control down to individual fields
- ✅ **Unique ID Authentication**: Custom login system using format `TIME26AD0842` (not email-based)
- ✅ **Scope-Based Access**: Institute-wide, class-wise, section-wise, subject-wise, or owned-data scopes
- ✅ **Dynamic RBAC**: Create and modify roles without code changes
- ✅ **Multi-Role Support**: Users can have multiple roles (primary + additional)
- ✅ **Complete Academic Management**: Students, teachers, classes, subjects, marks, attendance
- ✅ **Audit Logging**: Track all data changes with old/new values
- ✅ **Supabase Integration**: Built-in Row Level Security (RLS) policies
- ✅ **Feature Flags**: Enable/disable features dynamically

## 📋 Database Schema

The system includes **27 tables** covering:

- **Authentication**: Users, roles, multi-role junction
- **Entities**: Students, parents, teachers, staff
- **Academic**: Classes, sections, subjects, terms, enrollments
- **Features**: Marks, attendance, assignments
- **Permissions**: Modules, actions, fields, permission mappings
- **Audit**: Audit logs, settings, feature flags

### Quick Reference

| Component | Count | Examples |
|-----------|-------|----------|
| Tables | 27 | users, students, marks, attendance |
| Roles | 9 | Admin, Principal, Teacher, Student, Parent |
| Modules | 9 | Students, Marks, Attendance, Assignments |
| Actions | 6 | View, Add, Update, Delete, Export, Download |

## 🚀 Getting Started

### Prerequisites

- Node.js 18+
- PostgreSQL 15+ or Supabase account
- npm/yarn/pnpm

### 1. Clone and Install

```bash
# Install dependencies
npm install
```

### 2. Set Up Database

See **[Database Setup Guide](database/README.md)** for complete instructions.

Quick setup:

```bash
# Connect to your database
psql "postgresql://postgres:[PASSWORD]@[HOST]:5432/[DATABASE]"

# Run migrations
\i database/schema.sql
\i database/supabase_rls_policies.sql
\i database/seed_data.sql
```

Or use Supabase Dashboard SQL Editor:
1. Copy contents of `database/schema.sql` → Run
2. Copy contents of `database/supabase_rls_policies.sql` → Run
3. Copy contents of `database/seed_data.sql` → Run

### 3. Configure Environment

Create `.env.local`:

```bash
# Supabase
NEXT_PUBLIC_SUPABASE_URL=https://xxx.supabase.co
NEXT_PUBLIC_SUPABASE_ANON_KEY=your-anon-key
SUPABASE_SERVICE_ROLE_KEY=your-service-role-key

# Institute Configuration
INSTITUTE_CODE=TIME  # 4-character code for unique_id generation
INSTITUTE_NAME=The International Model School

# Auth
AUTH_EMAIL_DOMAIN=yourdomain.com
```

### 4. Run Development Server

```bash
npm run dev
```

Open [http://localhost:3000](http://localhost:3000)

## 📚 Documentation

### Database Documentation

- **[Complete Documentation](database/README.md)** - Full guide with examples
- **[Quick Reference](database/QUICK_REFERENCE.md)** - Quick lookup for codes, queries
- **[Migration Guide](database/MIGRATION_GUIDE.md)** - Step-by-step deployment
- **[Schema Diagram](database/SCHEMA_DIAGRAM.md)** - Visual relationships

### Key Concepts

#### Unique ID Format

`TIME26AD0842`

- `TIME` = Institute code (4 chars)
- `26` = Year (2026)
- `AD` = Role code (Admin)
- `0842` = Serial number (random/sequential)

#### Permission System

Permissions are defined at the **role → module → action → field** level:

```typescript
// Example: Can a Teacher view a Student's phone number?
Role: Teacher (T)
Module: Students (STU)
Action: View (V)
Field: phone
Result: ❌ DENIED (sensitive field)

// Example: Can a Teacher add marks?
Role: Teacher (T)
Module: Marks (MRK)
Action: Add (A)
Field: marks_obtained
Result: ✅ ALLOWED
```

#### Scope System

Scopes define **where** a role has access:

| Scope Type | Description | Example |
|------------|-------------|---------|
| InstituteWide | All data | Admin, Principal |
| SectionWise | Specific sections | Class Teacher |
| SubjectWise | Specific subjects | Subject Teacher |
| OwnedData | Own data only | Student, Parent |

## 🔐 Authentication Flow

1. User enters **unique_id** + password
2. System converts to email format: `uniqueid@domain.com`
3. Authenticate with Supabase Auth
4. Fetch user profile from `users` table
5. Load permissions from `role_module_action_field`
6. Load scopes from `role_scope_mapping`
7. Grant access based on permissions + scopes

## 📊 Sample Data

The seed data includes:

**Sample Users:**
- `TIME26AD0001` - Admin
- `TIME26P0002` - Principal
- `TIME26CT0003` - Class Teacher
- `TIME26ST0004` - Subject Teacher
- `TIME26S0005` - Student
- `TIME26PR0006` - Parent

**Academic Structure:**
- 12 Classes (Grade 1-12)
- 36 Sections (3 per class: A, B, C)
- 12 Subjects
- 2 Academic Years
- 2 Terms per year

## 🛠️ Tech Stack

- **Frontend**: Next.js 16, React 19, TypeScript
- **Styling**: Tailwind CSS 4
- **Database**: PostgreSQL 15+ / Supabase
- **Authentication**: Supabase Auth
- **ORM**: Direct SQL + Supabase JS Client

## 📦 Project Structure

```
.
├── app/                    # Next.js app directory
├── database/              # Database schema and documentation
│   ├── schema.sql         # Complete DDL (27 tables)
│   ├── supabase_rls_policies.sql  # Row Level Security
│   ├── seed_data.sql      # Default data + sample users
│   ├── README.md          # Complete documentation
│   ├── QUICK_REFERENCE.md # Quick lookup guide
│   ├── MIGRATION_GUIDE.md # Deployment guide
│   └── SCHEMA_DIAGRAM.md  # Visual relationships
├── supabase/
│   └── functions/         # Edge functions
│       └── create-user/   # User creation with unique_id
├── public/                # Static assets
└── README.md              # This file
```

## 🔍 Common Queries

### Get Students by Class

```sql
SELECT 
    s.first_name || ' ' || s.last_name as name,
    c.name as class,
    sec.name as section,
    e.roll_number
FROM students s
JOIN enrollments e ON e.student_id = s.id
JOIN sections sec ON sec.id = e.section_id
JOIN classes c ON c.id = sec.class_id
WHERE c.grade_level = 10 AND sec.name = 'A';
```

### Check User Permissions

```sql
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
WHERE r.role_code = 'T' -- Teacher
AND rmaf.is_allowed = true;
```

## 🧪 Testing

```bash
# Run linter
npm run lint

# Type check
npx tsc --noEmit

# Build
npm run build
```

## 🚢 Deployment

### Deploy to Vercel

```bash
# Install Vercel CLI
npm i -g vercel

# Deploy
vercel

# Or connect GitHub repo in Vercel Dashboard
```

### Deploy Edge Functions to Supabase

```bash
# Install Supabase CLI
npm i -g supabase

# Login
supabase login

# Link project
supabase link --project-ref [YOUR-PROJECT-REF]

# Deploy functions
supabase functions deploy create-user
```

## 📖 Learn More

- [Next.js Documentation](https://nextjs.org/docs)
- [Supabase Documentation](https://supabase.com/docs)
- [PostgreSQL Documentation](https://www.postgresql.org/docs/)
- [Database Schema Docs](database/README.md)

## 🤝 Contributing

1. Fork the repository
2. Create feature branch (`git checkout -b feature/amazing-feature`)
3. Commit changes (`git commit -m 'Add amazing feature'`)
4. Push to branch (`git push origin feature/amazing-feature`)
5. Open Pull Request

## 📝 License

This project is licensed under the MIT License.

## 🆘 Support

For issues and questions:

1. Check [Database README](database/README.md)
2. Check [Quick Reference](database/QUICK_REFERENCE.md)
3. Check [Migration Guide](database/MIGRATION_GUIDE.md)
4. Open an issue on GitHub

---

**Built with ❤️ for Educational Institutions**
