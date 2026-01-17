# API Documentation

## Base URL

```
http://localhost:3000/api/v1
```

## Authentication

This API uses JWT (JSON Web Tokens) for authentication. Include the token in the Authorization header:

```
Authorization: Bearer {access_token}
```

## Endpoints

### Authentication

#### Login

Login with unique_id and password.

**Endpoint:** `POST /auth/login`

**Request Body:**
```json
{
  "unique_id": "TIME26AD0001",
  "password": "password123"
}
```

**Success Response (200 OK):**
```json
{
  "access_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "user": {
    "id": "123e4567-e89b-12d3-a456-426614174000",
    "unique_id": "TIME26AD0001",
    "name": "John Doe",
    "email": "john.doe@example.com",
    "roles": [
      {
        "id": "123e4567-e89b-12d3-a456-426614174002",
        "name": "Admin",
        "role_code": "AD"
      }
    ],
    "status": "Active"
  }
}
```

**Error Responses:**
- `400 Bad Request`: Invalid unique_id format
- `401 Unauthorized`: Invalid credentials
- `403 Forbidden`: Account is not active

---

#### Get Current User

Get information about the currently authenticated user.

**Endpoint:** `GET /auth/me`

**Headers:**
```
Authorization: Bearer {access_token}
```

**Success Response (200 OK):**
```json
{
  "success": true,
  "data": {
    "id": "123e4567-e89b-12d3-a456-426614174000",
    "unique_id": "TIME26AD0001",
    "name": "John Doe",
    "email": "john.doe@example.com",
    "roles": [
      {
        "id": "123e4567-e89b-12d3-a456-426614174002",
        "name": "Admin",
        "role_code": "AD"
      }
    ],
    "status": "Active"
  },
  "timestamp": "2024-01-17T08:00:00.000Z"
}
```

**Error Responses:**
- `401 Unauthorized`: Invalid or expired token
- `403 Forbidden`: Account is not active

---

#### Refresh Token

Refresh an expired JWT token.

**Endpoint:** `POST /auth/refresh`

**Headers:**
```
Authorization: Bearer {access_token}
```

**Success Response (200 OK):**
```json
{
  "success": true,
  "data": {
    "access_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9..."
  },
  "timestamp": "2024-01-17T08:00:00.000Z"
}
```

**Error Responses:**
- `401 Unauthorized`: Invalid or expired token

---

#### Logout

Logout the current user (optional token invalidation).

**Endpoint:** `POST /auth/logout`

**Headers:**
```
Authorization: Bearer {access_token}
```

**Success Response (200 OK):**
```json
{
  "success": true,
  "data": {
    "message": "Logged out successfully"
  },
  "timestamp": "2024-01-17T08:00:00.000Z"
}
```

---

### Health Check

#### Basic Health Check

Check if the API is running.

**Endpoint:** `GET /`

**Success Response (200 OK):**
```json
{
  "success": true,
  "message": "NestJS Backend API is running",
  "timestamp": "2024-01-17T08:00:00.000Z"
}
```

---

#### Detailed Health Check

Get detailed health information.

**Endpoint:** `GET /health`

**Success Response (200 OK):**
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

---

## Decorators

### @AuthUser()

Extract the authenticated user from the request.

```typescript
import { Controller, Get } from '@nestjs/common';
import { AuthUser } from './decorators/auth-user.decorator';
import { JwtPayload } from '../common/types/user.types';

@Controller('example')
export class ExampleController {
  @Get('me')
  @UseGuards(JwtAuthGuard)
  async getMe(@AuthUser() user: JwtPayload) {
    return {
      unique_id: user.unique_id,
      email: user.email,
      roles: user.roles,
      permissions: user.permissions,
      scopes: user.scopes,
    };
  }
}
```

**Properties available:**
- `sub`: User ID (UUID)
- `unique_id`: User's unique identifier
- `email`: User's email
- `roles`: Array of user roles
- `permissions`: Object with permission keys and values
- `scopes`: Array of data access scopes
- `iat`: Token issued at timestamp
- `exp`: Token expiration timestamp

**Access specific property:**
```typescript
@Get('my-role')
async getMyRole(@AuthUser('roles') roles: Role[]) {
  return roles;
}
```

---

### @RequireRole()

Require specific roles to access an endpoint.

```typescript
import { Controller, Get } from '@nestjs/common';
import { UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from './guards/jwt-auth.guard';
import { RoleGuard } from './guards/role.guard';
import { RequireRole } from './decorators/require-role.decorator';

@Controller('students')
export class StudentsController {
  @Get()
  @UseGuards(JwtAuthGuard, RoleGuard)
  @RequireRole('AD', 'P', 'CT', 'T')  // Admin, Principal, ClassTeacher, Teacher
  async getStudents() {
    // Only users with one of these roles can access
    return { message: 'Students data' };
  }
}
```

**Usage:**
- Accepts multiple role codes as arguments
- User must have at least one of the specified roles
- Throws `403 Forbidden` if user lacks required role

---

### @RequirePermission()

Require specific permissions to access an endpoint.

```typescript
import { Controller, Post } from '@nestjs/common';
import { UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from './guards/jwt-auth.guard';
import { PermissionGuard } from './guards/permission.guard';
import { RequirePermission } from './decorators/require-permission.decorator';

@Controller('students')
export class StudentsController {
  @Post()
  @UseGuards(JwtAuthGuard, PermissionGuard)
  @RequirePermission({
    module: 'STU',        // Students module
    action: 'A',          // Add action
    fields: ['first_name', 'last_name', 'date_of_birth']
  })
  async createStudent(@Body() body: CreateStudentDto) {
    // Only users with permission to Add in Students module
    // with access to these fields can access
    return { message: 'Student created' };
  }
}
```

**Usage:**
- `module`: Module code (e.g., 'STU' for Students, 'MRK' for Marks)
- `action`: Action code (e.g., 'V' for View, 'A' for Add, 'U' for Update, 'D' for Delete)
- `fields`: (Optional) Array of field names to check access for
- Throws `403 Forbidden` if user lacks permission

---

### @Public()

Mark an endpoint as public (no authentication required).

```typescript
import { Controller, Get } from '@nestjs/common';
import { Public } from './decorators/public.decorator';

@Controller('health')
export class HealthController {
  @Get()
  @Public()  // No authentication required
  async healthCheck() {
    return { status: 'healthy' };
  }
}
```

---

## Guards

### JwtAuthGuard

Protect routes with JWT authentication.

```typescript
@Controller('protected')
@UseGuards(JwtAuthGuard)
export class ProtectedController {
  @Get()
  async getProtectedData() {
    return { message: 'This is protected' };
  }
}
```

### RoleGuard

Protect routes with role-based access control.

```typescript
@Get('admin-only')
@UseGuards(JwtAuthGuard, RoleGuard)
@RequireRole('AD')
async adminOnly() {
  return { message: 'Admin only' };
}
```

### PermissionGuard

Protect routes with permission-based access control.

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

---

## Permission Keys

Permissions are stored in the JWT payload as a key-value object:

```typescript
{
  "STU.V.first_name": true,     // Can view student's first name
  "STU.A.first_name": true,     // Can add student's first name
  "STU.U.first_name": true,     // Can update student's first name
  "STU.V.email": false,        // Cannot view student's email
  "STU.D.first_name": false,   // Cannot delete student's first name
  "MRK.A.marks_obtained": true // Can add marks
}
```

**Permission Key Format:** `{MODULE_CODE}.{ACTION_CODE}.{FIELD_NAME}`

**Action Codes:**
- `V` - View
- `A` - Add
- `U` - Update
- `D` - Delete
- `E` - Export
- `DW` - Download

---

## Standard Response Format

All endpoints return responses in a standardized format:

### Success Response
```json
{
  "success": true,
  "data": {
    // Response data here
  },
  "message": "Optional success message",
  "timestamp": "2024-01-17T08:00:00.000Z"
}
```

### Error Response
```json
{
  "success": false,
  "error": "Error message",
  "details": {
    // Additional error details (optional)
  },
  "timestamp": "2024-01-17T08:00:00.000Z"
}
```

---

## Error Codes

| HTTP Status | Error Type | Description |
|-------------|------------|-------------|
| 400 | Bad Request | Invalid input data |
| 401 | Unauthorized | Missing or invalid authentication |
| 403 | Forbidden | Authenticated but lacks permission |
| 404 | Not Found | Resource not found |
| 422 | Unprocessable Entity | Validation failed |
| 500 | Internal Server Error | Server error |

---

## Example Controllers

### Protected Controller with Role Check

```typescript
import { Controller, Get, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RoleGuard } from '../auth/guards/role.guard';
import { RequireRole } from '../auth/decorators/require-role.decorator';
import { AuthUser } from '../auth/decorators/auth-user.decorator';
import { JwtPayload } from '../common/types/user.types';

@Controller('admin')
@UseGuards(JwtAuthGuard, RoleGuard)
export class AdminController {
  @Get('users')
  @RequireRole('AD', 'P')
  async getUsers(@AuthUser() user: JwtPayload) {
    return {
      message: 'Users list',
      accessedBy: user.unique_id,
    };
  }
}
```

### Controller with Permission Check

```typescript
import { Controller, Post, Body, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { PermissionGuard } from '../auth/guards/permission.guard';
import { RequirePermission } from '../auth/decorators/require-permission.decorator';

@Controller('marks')
@UseGuards(JwtAuthGuard, PermissionGuard)
export class MarksController {
  @Post()
  @RequirePermission({
    module: 'MRK',
    action: 'A',
    fields: ['marks_obtained', 'remarks']
  })
  async createMark(@Body() body: CreateMarkDto) {
    return { message: 'Mark created' };
  }
}
```

---

## Module Codes

| Module | Code | Description |
|--------|------|-------------|
| Students | STU | Student management |
| Teachers | TCH | Teacher management |
| Classes | CLS | Class/Section management |
| Subjects | SUB | Subject management |
| Marks | MRK | Marks/Grades management |
| Attendance | ATT | Attendance tracking |
| Assignments | ASN | Assignment management |
| Exams | EXM | Exam management |
| Reports | RPT | Report generation |

---

## Best Practices

1. **Always use guards**: Protect all non-public endpoints with appropriate guards
2. **Check permissions**: Use `@RequirePermission()` for sensitive operations
3. **Validate input**: Always use DTOs with class-validator for request validation
4. **Use @AuthUser()**: Access user information from JWT payload
5. **Handle errors**: Use try-catch blocks and let global exception filter handle errors
6. **Log important actions**: Use NestJS Logger for audit trails
7. **Sanitize responses**: Don't leak sensitive information in error messages

---

## Testing Examples

### Using curl

```bash
# Login
curl -X POST http://localhost:3000/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{"unique_id": "TIME26AD0001", "password": "password123"}'

# Get current user
curl -X GET http://localhost:3000/api/v1/auth/me \
  -H "Authorization: Bearer YOUR_ACCESS_TOKEN"
```

### Using JavaScript

```javascript
// Login
const response = await fetch('http://localhost:3000/api/v1/auth/login', {
  method: 'POST',
  headers: {
    'Content-Type': 'application/json',
  },
  body: JSON.stringify({
    unique_id: 'TIME26AD0001',
    password: 'password123',
  }),
});

const { access_token } = await response.json();

// Use token
const userResponse = await fetch('http://localhost:3000/api/v1/auth/me', {
  headers: {
    'Authorization': `Bearer ${access_token}`,
  },
});

const user = await userResponse.json();
```

---

## Rate Limiting

By default, the API does not have rate limiting implemented. For production use, consider implementing:

- Token bucket or leaky bucket algorithm
- Per-user rate limits
- IP-based rate limiting
- Burst allowance

---

## WebSocket Support

This API does not currently support WebSocket connections. Future versions may include real-time features.

---

## Versioning

The API version is included in the URL path: `/api/v1/`. Future versions will use `/api/v2/`, etc.

---

## Support

For API issues:
1. Check error messages for details
2. Verify authentication token is valid
3. Check user has required roles/permissions
4. Review this documentation
5. Open an issue on GitHub
