# NestJS Backend API

A production-ready NestJS backend with Supabase authentication, JWT strategy, unique_id-based login, and field-level RBAC.

## Features

- ✅ **Supabase Integration**: Direct database queries with Supabase client
- ✅ **JWT Authentication**: Secure token-based authentication
- ✅ **Unique ID Login**: Custom login system using institute-specific unique_id format
- ✅ **Field-Level Permissions**: Granular RBAC down to individual fields
- ✅ **Role-Based Guards**: Decorators for easy permission checking
- ✅ **Status Validation**: Only active users can access the system
- ✅ **Request Logging**: Comprehensive logging of all requests
- ✅ **Standardized Responses**: Consistent API response format
- ✅ **Global Error Handling**: Centralized exception handling
- ✅ **TypeScript**: Full type safety

## Tech Stack

- **Framework**: NestJS 11
- **Language**: TypeScript 5
- **Authentication**: JWT + Supabase Auth
- **Database**: PostgreSQL via Supabase
- **Validation**: class-validator + class-transformer
- **Testing**: Jest

## Prerequisites

- Node.js 18+
- Supabase account with PostgreSQL database
- Database schema installed (see `../database/` directory)

## Installation

```bash
# Install dependencies
npm install

# Copy environment variables
cp .env.example .env

# Edit .env with your Supabase credentials
```

## Environment Variables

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
INSTITUTE_NAME=Example School

# App
NODE_ENV=development
PORT=3000
API_PREFIX=api/v1
```

## Running the Application

```bash
# Development mode with hot reload
npm run start:dev

# Production build
npm run build

# Production server
npm run start:prod

# Debug mode
npm run start:debug
```

## Project Structure

```
src/
├── main.ts                          # App entry point
├── app.module.ts                    # Root module
├── app.controller.ts                # Root controller
├── config/
│   ├── supabase.config.ts          # Supabase client initialization
│   └── env.validation.ts            # Environment variable validation
├── auth/
│   ├── auth.module.ts               # Auth module
│   ├── auth.service.ts              # Auth business logic
│   ├── auth.controller.ts           # Auth endpoints
│   ├── strategies/
│   │   └── jwt.strategy.ts          # JWT strategy
│   ├── guards/
│   │   ├── jwt-auth.guard.ts        # JWT authentication guard
│   │   ├── role.guard.ts            # Role-based guard
│   │   └── permission.guard.ts      # Permission-based guard
│   ├── decorators/
│   │   ├── auth-user.decorator.ts   # @AuthUser() to get current user
│   │   ├── require-role.decorator.ts # @RequireRole('role_code') for roles
│   │   └── require-permission.decorator.ts # @RequirePermission() for granular perms
│   └── dto/
│       └── login.dto.ts             # Login DTO
├── permissions/
│   ├── permissions.module.ts        # Permissions module
│   ├── permissions.service.ts       # Permission checking logic
│   └── types/
│       └── permission.types.ts      # Permission-related types
├── common/
│   ├── filters/
│   │   └── http-exception.filter.ts # Global exception filter
│   ├── interceptors/
│   │   ├── logging.interceptor.ts   # Request logging
│   │   └── response.interceptor.ts  # Response formatting
│   ├── middleware/
│   │   └── status-check.middleware.ts # Check user status (Active only)
│   └── types/
│       ├── user.types.ts            # User type definitions
│       └── api-response.types.ts    # API response types
├── database/
│   ├── database.module.ts           # Database module
│   └── database.service.ts          # Database query service
└── utils/
    ├── unique-id.util.ts            # unique_id generation & parsing
    ├── jwt.util.ts                  # JWT token generation
    └── hash.util.ts                 # Password hashing utilities
```

## API Documentation

See [API.md](./API.md) for complete API documentation.

## Usage Examples

### 1. Login with unique_id

```typescript
POST /api/v1/auth/login

{
  "unique_id": "TIME26AD0001",
  "password": "password123"
}

Response:
{
  "access_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "user": {
    "id": "123e4567-e89b-12d3-a456-426614174000",
    "unique_id": "TIME26AD0001",
    "name": "John Doe",
    "email": "john.doe@example.com",
    "roles": [{"id": "...", "name": "Admin", "role_code": "AD"}],
    "status": "Active"
  }
}
```

### 2. Get Current User

```typescript
GET /api/v1/auth/me
Authorization: Bearer {access_token}

Response:
{
  "success": true,
  "data": {
    "id": "123e4567-e89b-12d3-a456-426614174000",
    "unique_id": "TIME26AD0001",
    "name": "John Doe",
    "email": "john.doe@example.com",
    "roles": [...],
    "status": "Active"
  },
  "timestamp": "2024-01-17T08:00:00.000Z"
}
```

### 3. Using @AuthUser() Decorator

```typescript
@Controller('students')
export class StudentsController {
  @Get()
  @UseGuards(JwtAuthGuard)
  async getStudents(@AuthUser() user: JwtPayload) {
    console.log(user.unique_id); // "TIME26AD0001"
    console.log(user.roles); // [{ id, name, role_code }]
    console.log(user.permissions); // { 'STU.V.first_name': true, ... }
  }
}
```

### 4. Using @RequireRole() Decorator

```typescript
@Get('students')
@UseGuards(JwtAuthGuard, RoleGuard)
@RequireRole('P', 'CT', 'T')  // Principal, ClassTeacher, Teacher
async getStudents() {
  // Only principals, class teachers, teachers can access
}
```

### 5. Using @RequirePermission() Decorator

```typescript
@Post('students')
@UseGuards(JwtAuthGuard, PermissionGuard)
@RequirePermission({
  module: 'STU',        // Students module
  action: 'A',          // Add action
  fields: ['first_name', 'last_name', 'date_of_birth']
})
async createStudent(@Body() body: CreateStudentDto) {
  // Only users with permission to Add in Students module
}
```

## Testing

```bash
# Run all tests
npm test

# Run tests in watch mode
npm run test:watch

# Run tests with coverage
npm run test:cov

# Run specific test file
npm test auth.service.spec.ts
```

## Scripts

| Command | Description |
|---------|-------------|
| `npm run start:dev` | Start development server with hot reload |
| `npm run start:debug` | Start server in debug mode |
| `npm run build` | Build the application |
| `npm run start:prod` | Start production server |
| `npm run lint` | Run ESLint |
| `npm run test` | Run unit tests |
| `npm run test:cov` | Run tests with coverage |
| `npm run format` | Format code with Prettier |

## Database Schema

The backend expects the database schema defined in `../database/schema.sql`. Key tables:

- `users` - User accounts with unique_id
- `roles` - Role definitions (Admin, Principal, Teacher, etc.)
- `role_junction` - Additional role assignments
- `role_module_action_field` - Field-level permissions
- `role_scope_mapping` - Data access scopes

## Security Features

1. **JWT Authentication**: Tokens contain user roles and permissions
2. **Status Checking**: Only active users can access the system
3. **Permission Guards**: Decorators for role and permission validation
4. **Input Validation**: DTO validation with class-validator
5. **Error Handling**: Sanitized error messages in production
6. **CORS**: Configurable CORS origins
7. **Request Logging**: All requests are logged for audit trails

## Error Response Format

All errors follow this format:

```json
{
  "success": false,
  "error": "Error message",
  "details": {},
  "timestamp": "2024-01-17T08:00:00.000Z"
}
```

## Common HTTP Status Codes

| Status | Description |
|--------|-------------|
| 200 OK | Successful request |
| 201 Created | Resource created |
| 400 Bad Request | Invalid input |
| 401 Unauthorized | Not authenticated |
| 403 Forbidden | Authenticated but lacks permission |
| 404 Not Found | Resource not found |
| 500 Internal Server Error | Server error |

## Development Tips

1. **Hot Reload**: Use `npm run start:dev` for development
2. **Type Checking**: Run `npm run type-check` before committing
3. **Linting**: Run `npm run lint` to fix code style issues
4. **Database Queries**: Use `DatabaseService` for all database operations
5. **Logging**: Use NestJS Logger for structured logging

## Troubleshooting

### JWT_SECRET not configured
Make sure to add `JWT_SECRET` to your `.env` file. It should be at least 32 characters long.

### Supabase connection failed
Check your `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY` in `.env`. Ensure your Supabase project is active.

### User login fails
- Verify user exists in `users` table
- Check user status is 'Active'
- Ensure Supabase Auth user exists with correct password

### Permissions not working
- Verify roles are assigned to user
- Check `role_module_action_field` has correct entries
- Ensure permissions are loaded correctly during login

## License

MIT

## Support

For issues or questions:
1. Check the API documentation (API.md)
2. Review the database schema (../database/README.md)
3. Open an issue on GitHub
