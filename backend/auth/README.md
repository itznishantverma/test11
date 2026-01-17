# Authentication Module

This module handles all authentication-related functionality including JWT authentication, role-based access control, and permission-based access control.

## Overview

The authentication module provides:

- **JWT Authentication**: Secure token-based authentication using unique_id
- **Role-Based Guards**: Control access based on user roles
- **Permission Guards**: Granular field-level permission checking
- **Custom Decorators**: Easy-to-use decorators for common auth patterns
- **Status Checking**: Only active users can access protected routes

## Architecture

```
auth/
├── auth.module.ts           # Module definition
├── auth.service.ts          # Business logic for auth
├── auth.controller.ts       # HTTP endpoints
├── strategies/
│   └── jwt.strategy.ts      # Passport JWT strategy
├── guards/
│   ├── jwt-auth.guard.ts    # JWT authentication guard
│   ├── role.guard.ts        # Role-based guard
│   └── permission.guard.ts  # Permission-based guard
├── decorators/
│   ├── auth-user.decorator.ts    # Get current user
│   ├── require-role.decorator.ts  # Require specific role(s)
│   ├── require-permission.decorator.ts  # Require specific permission
│   └── public.decorator.ts        # Mark public routes
└── dto/
    └── login.dto.ts          # Login request DTO
```

## Usage

### 1. Login Flow

```typescript
// Request
POST /auth/login
{
  "unique_id": "TIME26AD0001",
  "password": "password123"
}

// Response
{
  "access_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "user": {
    "id": "123e4567-e89b-12d3-a456-426614174000",
    "unique_id": "TIME26AD0001",
    "name": "John Doe",
    "email": "john.doe@example.com",
    "roles": [{ "id": "...", "name": "Admin", "role_code": "AD" }],
    "status": "Active"
  }
}
```

### 2. Using JWT Authentication

```typescript
import { Controller, Get, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from './guards/jwt-auth.guard';
import { AuthUser } from './decorators/auth-user.decorator';
import { JwtPayload } from '../common/types/user.types';

@Controller('protected')
export class ProtectedController {
  @Get()
  @UseGuards(JwtAuthGuard)
  async getData(@AuthUser() user: JwtPayload) {
    return {
      message: 'Protected data',
      user: user.unique_id,
    };
  }
}
```

### 3. Role-Based Access Control

```typescript
import { Controller, Get, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RoleGuard } from '../auth/guards/role.guard';
import { RequireRole } from '../auth/decorators/require-role.decorator';

@Controller('admin')
@UseGuards(JwtAuthGuard, RoleGuard)
export class AdminController {
  @Get()
  @RequireRole('AD', 'P')  // Admin or Principal
  async getAdminData() {
    return { message: 'Admin data' };
  }
}
```

### 4. Permission-Based Access Control

```typescript
import { Controller, Post, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { PermissionGuard } from '../auth/guards/permission.guard';
import { RequirePermission } from '../auth/decorators/require-permission.decorator';

@Controller('students')
@UseGuards(JwtAuthGuard, PermissionGuard)
export class StudentsController {
  @Post()
  @RequirePermission({
    module: 'STU',        // Students module
    action: 'A',          // Add action
    fields: ['first_name', 'last_name', 'date_of_birth']
  })
  async createStudent() {
    return { message: 'Student created' };
  }
}
```

### 5. Public Routes

```typescript
import { Controller, Get } from '@nestjs/common';
import { Public } from '../auth/decorators/public.decorator';

@Controller('health')
export class HealthController {
  @Get()
  @Public()  // No authentication required
  async healthCheck() {
    return { status: 'healthy' };
  }
}
```

## Decorators

### @AuthUser()

Extract the authenticated user from the request.

```typescript
// Get full user object
@Get('me')
@UseGuards(JwtAuthGuard)
async getMe(@AuthUser() user: JwtPayload) {
  return user;
}

// Get specific property
@Get('role')
async getRole(@AuthUser('roles') roles: Role[]) {
  return roles;
}
```

### @RequireRole()

Require specific role codes to access the endpoint.

```typescript
@Get('admin-only')
@UseGuards(JwtAuthGuard, RoleGuard)
@RequireRole('AD')  // Admin only
async adminOnly() {
  return { message: 'Admin only' };
}

// Multiple roles (OR logic)
@Get('management')
@RequireRole('AD', 'P', 'CT')  // Admin OR Principal OR ClassTeacher
async management() {
  return { message: 'Management data' };
}
```

### @RequirePermission()

Require specific permissions to access the endpoint.

```typescript
// Check module + action
@Post('students')
@UseGuards(JwtAuthGuard, PermissionGuard)
@RequirePermission({
  module: 'STU',
  action: 'A'
})
async createStudent() {
  // User can Add in Students module
}

// Check module + action + specific fields
@Post('students')
@RequirePermission({
  module: 'STU',
  action: 'A',
  fields: ['first_name', 'last_name']
})
async createStudent() {
  // User can Add first_name and last_name fields in Students module
}
```

### @Public()

Mark an endpoint as public (no authentication required).

```typescript
@Get('health')
@Public()
async healthCheck() {
  return { status: 'healthy' };
}
```

## Guards

### JwtAuthGuard

Protects routes with JWT authentication. Extracts and validates JWT from `Authorization` header.

```typescript
@UseGuards(JwtAuthGuard)
async protectedRoute() {
  // User is authenticated
}
```

### RoleGuard

Checks if user has required roles. Works with `@RequireRole()` decorator.

```typescript
@UseGuards(JwtAuthGuard, RoleGuard)
@RequireRole('AD')
async adminRoute() {
  // User is authenticated and has Admin role
}
```

### PermissionGuard

Checks if user has required permissions. Works with `@RequirePermission()` decorator.

```typescript
@UseGuards(JwtAuthGuard, PermissionGuard)
@RequirePermission({
  module: 'STU',
  action: 'A'
})
async createStudent() {
  // User is authenticated and can Add in Students module
}
```

## JWT Payload Structure

The JWT payload includes:

```typescript
{
  sub: string;              // User ID (UUID)
  unique_id: string;        // User's unique identifier
  email: string;            // User's email
  roles: Role[];            // Array of user roles
  permissions: {            // Permission map
    [key: string]: boolean  // 'STU.V.first_name': true
  };
  scopes: RoleScope[];      // Data access scopes
  iat: number;             // Issued at timestamp
  exp: number;             // Expiration timestamp
}
```

## Role Codes

| Code | Role | Description |
|------|------|-------------|
| AD | Admin | Full system access |
| P | Principal | Institute-wide access |
| CT | ClassTeacher | Class-wise access |
| T | Teacher | Subject-wise access |
| S | Student | Own data access |
| PR | Parent | Child's data access |
| ST | Staff | Limited access |

## Permission Keys

Permissions are stored as key-value pairs:

```
{MODULE_CODE}.{ACTION_CODE}.{FIELD_NAME}
```

**Examples:**
- `STU.V.first_name` - Can view student's first name
- `STU.A.first_name` - Can add student's first name
- `STU.U.first_name` - Can update student's first name
- `STU.D.first_name` - Can delete student's first name
- `STU.V.email` - Can view student's email (may be restricted)

## Action Codes

| Code | Action |
|------|--------|
| V | View |
| A | Add |
| U | Update |
| D | Delete |
| E | Export |
| DW | Download |

## Service Methods

### AuthService

```typescript
// Login with unique_id + password
login(loginDto: LoginDto): Promise<AuthResponseDto>

// Validate JWT token
validateToken(userId: UUID): Promise<UserInfo | null>

// Get current user
getCurrentUser(userId: UUID): Promise<UserInfo>

// Refresh token
refreshToken(token: string): Promise<{ access_token: string }>

// Logout
logout(token: string): Promise<{ message: string }>
```

## Error Handling

### Common Errors

| Error | Status | Cause |
|-------|--------|-------|
| `Invalid unique_id format` | 400 | unique_id doesn't match expected format |
| `Invalid credentials` | 401 | Wrong unique_id or password |
| `Account is not active` | 403 | User status is not 'Active' |
| `Invalid or expired token` | 401 | JWT is invalid or expired |
| `User not found` | 401 | User doesn't exist in database |

### Error Response Format

```json
{
  "success": false,
  "error": "Error message",
  "details": {},
  "timestamp": "2024-01-17T08:00:00.000Z"
}
```

## Testing

Run tests for the auth module:

```bash
npm test auth.service.spec.ts
npm test auth.controller.spec.ts
```

## Security Considerations

1. **JWT Secret**: Always use a strong, random JWT_SECRET (at least 32 characters)
2. **Token Expiration**: Set appropriate token expiration time
3. **HTTPS**: Always use HTTPS in production
4. **Password Storage**: Passwords are stored in Supabase Auth (not in application)
5. **Status Check**: User status is validated on every protected request
6. **Permission Loading**: Permissions are loaded at login and cached in JWT

## Best Practices

1. **Use decorators**: Use `@AuthUser()`, `@RequireRole()`, `@RequirePermission()` decorators instead of manual checks
2. **Combine guards**: Use `JwtAuthGuard` with other guards for layered security
3. **Public routes**: Use `@Public()` decorator for routes that don't need authentication
4. **Input validation**: Always validate input using DTOs with class-validator
5. **Error handling**: Let the global exception filter handle errors consistently

## Common Patterns

### 1. Get current user

```typescript
@Get('me')
@UseGuards(JwtAuthGuard)
async getMe(@AuthUser() user: JwtPayload) {
  return user;
}
```

### 2. Require specific role

```typescript
@Get('admin-only')
@UseGuards(JwtAuthGuard, RoleGuard)
@RequireRole('AD')
async adminOnly() {
  return { message: 'Admin only' };
}
```

### 3. Require permission for action

```typescript
@Post('students')
@UseGuards(JwtAuthGuard, PermissionGuard)
@RequirePermission({
  module: 'STU',
  action: 'A'
})
async createStudent() {
  return { message: 'Student created' };
}
```

### 4. Check specific field access

```typescript
@Put('students/:id')
@UseGuards(JwtAuthGuard, PermissionGuard)
@RequirePermission({
  module: 'STU',
  action: 'U',
  fields: ['first_name', 'last_name']
})
async updateStudent() {
  // User can update only first_name and last_name
}
```

## Migration Guide

If you're migrating from another auth system:

1. **Update login endpoint**: Change to use unique_id instead of email
2. **Add guards**: Apply `JwtAuthGuard` to all protected routes
3. **Add role checks**: Use `@RequireRole()` for role-based access
4. **Add permission checks**: Use `@RequirePermission()` for field-level access
5. **Update middleware**: Apply `StatusCheckMiddleware` for status validation

## Support

For issues or questions:
- Check the API documentation
- Review the test files for examples
- Open an issue on GitHub
