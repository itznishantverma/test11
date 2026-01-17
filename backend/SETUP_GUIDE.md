# NestJS Backend Setup Guide

This guide will help you set up and run the NestJS backend API for the Educational ERP system.

## Prerequisites

- Node.js 18+ installed
- Supabase account with PostgreSQL database
- Database schema installed (see `../database/` directory)

## Installation Steps

### 1. Install Dependencies

```bash
cd backend
npm install
```

### 2. Configure Environment Variables

Copy the example environment file:

```bash
cp .env.example .env
```

Edit `.env` with your Supabase credentials:

```env
# Supabase
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_ANON_KEY=your-anon-key
SUPABASE_SERVICE_ROLE_KEY=your-service-role-key

# JWT
JWT_SECRET=your-super-secret-jwt-key-min-32-chars
JWT_EXPIRATION=24h

# Institute Configuration
INSTITUTE_CODE=TIME
INSTITUTE_NAME=The International Model School

# App
NODE_ENV=development
PORT=3000
API_PREFIX=api/v1
```

**Important:**
- Replace `your-project.supabase.co` with your actual Supabase URL
- Replace `your-anon-key` and `your-service-role-key` with your actual Supabase keys
- `JWT_SECRET` must be at least 32 characters long - use a strong random string
- `INSTITUTE_CODE` should match your 4-character institute code

### 3. Create Supabase RPC Function for Raw SQL Queries

The backend uses Supabase RPC (Remote Procedure Call) to execute raw SQL queries. You need to create a function in Supabase:

```sql
-- Run this in Supabase SQL Editor
CREATE OR REPLACE FUNCTION execute_raw_sql(sql_query text, sql_params text[] DEFAULT '{}')
RETURNS TABLE(result json)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY EXECUTE format(sql_query, sql_params);
END;
$$;
```

### 4. Verify Database Setup

Ensure the following tables exist in your Supabase database:

- `users` - User accounts with unique_id
- `roles` - Role definitions
- `role_junction` - Additional role assignments
- `role_module_action_field` - Permission definitions
- `role_scope_mapping` - Scope definitions
- `modules` - Module definitions
- `actions` - Action definitions
- `module_fields` - Field definitions

Run the schema files if needed:

```bash
# From the project root
cd database
psql "postgresql://postgres:[PASSWORD]@[HOST]:5432/[DATABASE]" < schema.sql
psql "postgresql://postgres:[PASSWORD]@[HOST]:5432/[DATABASE]" < seed_data.sql
```

## Running the Application

### Development Mode

```bash
npm run start:dev
```

This will:
- Start the server with hot reload
- Watch for file changes
- Restart automatically on changes

### Production Mode

```bash
# Build the application
npm run build

# Start the production server
npm run start:prod
```

### Debug Mode

```bash
npm run start:debug
```

## Verification

### 1. Health Check

```bash
curl http://localhost:3000/api/v1
```

Expected response:
```json
{
  "success": true,
  "message": "NestJS Backend API is running",
  "timestamp": "2024-01-17T08:00:00.000Z"
}
```

### 2. Detailed Health Check

```bash
curl http://localhost:3000/api/v1/health
```

Expected response:
```json
{
  "success": true,
  "data": {
    "status": "healthy",
    "uptime": 1234.567,
    "timestamp": "2024-01-17T08:00:00.000Z",
    "environment": "development"
  }
}
```

### 3. Login Test

```bash
curl -X POST http://localhost:3000/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{"unique_id": "TIME26AD0001", "password": "password123"}'
```

Expected response (if user exists):
```json
{
  "access_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "user": {
    "id": "123e4567-e89b-12d3-a456-426614174000",
    "unique_id": "TIME26AD0001",
    "name": "John Doe",
    "email": "john.doe@example.com",
    "roles": [...],
    "status": "Active"
  }
}
```

Error response (if user doesn't exist):
```json
{
  "success": false,
  "error": "Invalid credentials",
  "timestamp": "2024-01-17T08:00:00.000Z"
}
```

### 4. Get Current User Test

```bash
# Get access_token from login response
TOKEN="your_access_token_here"

curl -X GET http://localhost:3000/api/v1/auth/me \
  -H "Authorization: Bearer $TOKEN"
```

## Common Issues

### Issue: "Supabase client not initialized"

**Solution:** Check that `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY` are set correctly in `.env`.

### Issue: "JWT_SECRET not configured"

**Solution:** Ensure `JWT_SECRET` is set in `.env` and is at least 32 characters long.

### Issue: "Invalid unique_id format"

**Solution:** Ensure the unique_id follows the format: `XXXXYYZZZNNNN` where:
- `XXXX` = 4-char institute code
- `YY` = 2-digit year
- `ZZZ` = 1-3 char role code
- `NNNN` = 4-digit serial

Example: `TIME26AD0001`

### Issue: "Account is not active"

**Solution:** Check the user's status in the `users` table. It must be 'Active' to login.

### Issue: Database query fails

**Solution:** 
1. Ensure the `execute_raw_sql` function exists in Supabase
2. Check database tables exist
3. Verify Supabase credentials are correct

## Development Workflow

### 1. Make Changes

Edit TypeScript files in `src/` directory. Changes will be automatically reloaded in development mode.

### 2. Type Checking

```bash
npm run type-check
```

### 3. Linting

```bash
npm run lint
```

### 4. Running Tests

```bash
# Run all tests
npm test

# Run tests in watch mode
npm run test:watch

# Run tests with coverage
npm run test:cov
```

## Project Structure

```
src/
├── main.ts                    # Application entry point
├── app.module.ts              # Root module
├── app.controller.ts          # Root controller
├── config/                   # Configuration
│   ├── supabase.config.ts    # Supabase client
│   └── env.validation.ts      # Environment validation
├── auth/                     # Authentication
│   ├── auth.module.ts
│   ├── auth.service.ts
│   ├── auth.controller.ts
│   ├── strategies/
│   │   └── jwt.strategy.ts
│   ├── guards/
│   │   ├── jwt-auth.guard.ts
│   │   ├── role.guard.ts
│   │   └── permission.guard.ts
│   ├── decorators/
│   │   ├── auth-user.decorator.ts
│   │   ├── require-role.decorator.ts
│   │   ├── require-permission.decorator.ts
│   │   └── public.decorator.ts
│   └── dto/
│       └── login.dto.ts
├── permissions/              # Permissions
│   ├── permissions.module.ts
│   ├── permissions.service.ts
│   └── types/
│       └── permission.types.ts
├── common/                  # Shared utilities
│   ├── filters/
│   │   └── http-exception.filter.ts
│   ├── interceptors/
│   │   ├── logging.interceptor.ts
│   │   └── response.interceptor.ts
│   ├── middleware/
│   │   └── status-check.middleware.ts
│   └── types/
│       ├── user.types.ts
│       └── api-response.types.ts
├── database/               # Database
│   ├── database.module.ts
│   └── database.service.ts
├── modules/                # Feature modules
│   └── students/
│       ├── students.module.ts
│       └── students.controller.ts
└── utils/                 # Utilities
    ├── unique-id.util.ts
    ├── jwt.util.ts
    └── hash.util.ts
```

## Adding New Endpoints

### 1. Create a Controller

```bash
# Create new module directory
mkdir -p src/modules/your-module

# Create controller file
touch src/modules/your-module/your-module.controller.ts
```

### 2. Implement the Controller

```typescript
import { Controller, Get, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../../auth/guards/jwt-auth.guard';
import { AuthUser } from '../../auth/decorators/auth-user.decorator';
import { RequirePermission } from '../../auth/decorators/require-permission.decorator';
import { PermissionGuard } from '../../auth/guards/permission.guard';
import { JwtPayload } from '../../common/types/user.types';

@Controller('your-module')
@UseGuards(JwtAuthGuard)
export class YourModuleController {
  @Get()
  @UseGuards(PermissionGuard)
  @RequirePermission({
    module: 'YOUR',
    action: 'V'
  })
  async getData(@AuthUser() user: JwtPayload) {
    return { message: 'Your data', user: user.unique_id };
  }
}
```

### 3. Create Module

```typescript
import { Module } from '@nestjs/common';
import { YourModuleController } from './your-module.controller';

@Module({
  controllers: [YourModuleController],
})
export class YourModuleModule {}
```

### 4. Import in App Module

```typescript
import { YourModuleModule } from './modules/your-module/your-module.module';

@Module({
  imports: [
    // ... other imports
    YourModuleModule,
  ],
})
export class AppModule {}
```

## API Documentation

- **Complete API Documentation**: See [API.md](./API.md)
- **Auth Module Documentation**: See [auth/README.md](./auth/README.md)
- **Permissions Module Documentation**: See [permissions/README.md](./permissions/README.md)

## Support

For issues:
1. Check the logs in the terminal
2. Review error messages
3. Consult API documentation
4. Open an issue on GitHub

## Next Steps

After setup is complete:

1. Create test users in the database with status = 'Active'
2. Assign roles and permissions to users
3. Test authentication flow
4. Add additional modules and endpoints
5. Implement business logic for your specific needs

Happy coding! 🚀
