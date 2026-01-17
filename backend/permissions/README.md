# Permissions Module

This module handles permission checking, role management, and scope-based access control for the application.

## Overview

The permissions module provides:

- **Permission Loading**: Load user permissions at login time
- **Permission Checking**: Verify user can perform actions on specific modules
- **Field-Level Access**: Check access to specific fields within modules
- **Scope-Based Access**: Control data access based on scope (InstituteWide, ClassWise, etc.)
- **Status Validation**: Ensure only active users can access resources

## Architecture

```
permissions/
├── permissions.module.ts    # Module definition
├── permissions.service.ts   # Permission checking logic
└── types/
    └── permission.types.ts  # Permission-related types
```

## Service Methods

### loadUserPermissions(userId: UUID)

Load all permissions, roles, and scopes for a user.

```typescript
const permissions = await permissionsService.loadUserPermissions(userId);

// Returns:
{
  roles: [
    { id: '...', name: 'Admin', role_code: 'AD' }
  ],
  permissions: {
    'STU.V.first_name': true,
    'STU.A.first_name': true,
    'STU.V.email': false
  },
  scopes: [
    { id: '...', role_id: '...', scope_type: 'InstituteWide' }
  ]
}
```

**Usage:** Called during login to load all user permissions into JWT payload.

---

### canUserPerformAction(userId: UUID, moduleCode: string, actionCode: string)

Check if user can perform a specific action on a module.

```typescript
const canView = await permissionsService.canUserPerformAction(
  userId,
  'STU',  // Students module
  'V'     // View action
);

if (canView) {
  // User can view students
}
```

**Parameters:**
- `userId`: User's UUID
- `moduleCode`: Module code (e.g., 'STU', 'MRK')
- `actionCode`: Action code (V, A, U, D, E, DW)

**Returns:** `true` if user can perform action, `false` otherwise

---

### getAllowedFields(userId: UUID, moduleCode: string, actionCode: string)

Get list of fields user can access for a given module and action.

```typescript
const allowedFields = await permissionsService.getAllowedFields(
  userId,
  'STU',  // Students module
  'V'     // View action
);

// Returns: ['first_name', 'last_name', 'date_of_birth']
// Email, phone, etc. are not included if user lacks permission
```

**Usage:** Filter fields in API responses based on user permissions.

**Example:**

```typescript
@Get('students/:id')
async getStudent(@Param('id') id: string, @AuthUser() user: JwtPayload) {
  const student = await this.studentsService.findById(id);
  const allowedFields = await this.permissionsService.getAllowedFields(
    user.sub,
    'STU',
    'V'
  );

  // Filter student data to only include allowed fields
  const filteredData = allowedFields.reduce((acc, field) => {
    acc[field] = student[field];
    return acc;
  }, {});

  return filteredData;
}
```

---

### canUserAccessData(userId: UUID, targetData: ScopeAccessTarget)

Check if user can access specific data based on their scope.

```typescript
const canAccess = await permissionsService.canUserAccessData(
  userId,
  {
    section_id: '123e4567-e89b-12d3-a456-426614174000',
    student_id: '123e4567-e89b-12d3-a456-426614174001'
  }
);
```

**Parameters:**
- `userId`: User's UUID
- `targetData`: Object containing data identifiers

**Scope Access Target:**
```typescript
{
  section_id?: UUID;    // Section to check access for
  subject_id?: UUID;    // Subject to check access for
  student_id?: UUID;    // Student to check access for
  teacher_id?: UUID;    // Teacher to check access for
}
```

**Scope Types:**

| Scope Type | Description | Access Logic |
|------------|-------------|--------------|
| InstituteWide | Access to all data | Always returns true |
| ClassWise | Access to specific class | Matches class_id |
| SectionWise | Access to specific section | Matches section_id |
| SubjectWise | Access to specific subject | Matches subject_id |
| OwnedData | Access to own data only | Matches student_id or teacher_id |

**Examples:**

```typescript
// Class Teacher can only access data for their class sections
if (await permissionsService.canUserAccessData(userId, {
  section_id: studentSectionId
})) {
  return studentData;
} else {
  throw new ForbiddenException('Access denied');
}

// Subject Teacher can only access data for their subjects
if (await permissionsService.canUserAccessData(userId, {
  subject_id: classSubjectId
})) {
  return marksData;
}
```

---

### checkUserStatus(userId: UUID)

Check if user's account is active.

```typescript
const isActive = await permissionsService.checkUserStatus(userId);

if (!isActive) {
  throw new ForbiddenException('Account is not active');
}
```

**Returns:** `true` if status is 'Active', `false` otherwise

**Throws:** `NotFoundException` if user doesn't exist

---

## Permission Keys

Permissions are stored as key-value pairs in the JWT payload:

```typescript
{
  permissions: {
    'STU.V.first_name': true,
    'STU.A.first_name': true,
    'STU.U.first_name': true,
    'STU.D.first_name': false,
    'STU.V.email': false,
    'MRK.A.marks_obtained': true
  }
}
```

**Key Format:** `{MODULE_CODE}.{ACTION_CODE}.{FIELD_NAME}`

---

## Module Codes

| Code | Module | Description |
|------|--------|-------------|
| STU | Students | Student management |
| TCH | Teachers | Teacher management |
| CLS | Classes | Class/Section management |
| SUB | Subjects | Subject management |
| MRK | Marks | Marks/Grades management |
| ATT | Attendance | Attendance tracking |
| ASN | Assignments | Assignment management |
| EXM | Exams | Exam management |
| RPT | Reports | Report generation |

---

## Action Codes

| Code | Action | Description |
|------|--------|-------------|
| V | View | View data |
| A | Add | Create new data |
| U | Update | Modify existing data |
| D | Delete | Remove data |
| E | Export | Export to external format |
| DW | Download | Download files |

---

## Common Field Names

Common fields for student module:
- `first_name`, `middle_name`, `last_name`
- `date_of_birth`, `gender`
- `email`, `phone`
- `address`, `city`, `state`
- `roll_number`

Common fields for marks module:
- `marks_obtained`, `total_marks`
- `percentage`, `grade`
- `remarks`, `term_id`

---

## Integration with Auth Module

The permissions module integrates with the auth module to load permissions during login:

```typescript
// In AuthService.login
const userPermissions = await this.permissionsService.loadUserPermissions(user.id);

const payload: JwtPayload = {
  sub: user.id,
  unique_id: user.unique_id,
  email: user.email,
  roles: userPermissions.roles,
  permissions: userPermissions.permissions,
  scopes: userPermissions.scopes,
};

const token = JwtUtil.generateToken(payload, secret, expiration);
```

---

## Using Permission Guard

The `PermissionGuard` uses the permissions service to check permissions:

```typescript
import { Controller, Post, UseGuards } from '@nestjs/common';
import { PermissionGuard } from '../auth/guards/permission.guard';
import { RequirePermission } from '../auth/decorators/require-permission.decorator';

@Controller('students')
export class StudentsController {
  @Post()
  @UseGuards(JwtAuthGuard, PermissionGuard)
  @RequirePermission({
    module: 'STU',
    action: 'A',
    fields: ['first_name', 'last_name', 'date_of_birth']
  })
  async createStudent(@Body() body: CreateStudentDto) {
    // Permission guard checks if user can add these fields
  }
}
```

---

## Advanced Examples

### 1. Filter Response Based on Permissions

```typescript
@Get('students/:id')
@UseGuards(JwtAuthGuard)
async getStudent(@Param('id') id: string, @AuthUser() user: JwtPayload) {
  const student = await this.studentsService.findById(id);

  // Get allowed fields for viewing students
  const allowedFields = await this.permissionsService.getAllowedFields(
    user.sub,
    'STU',
    'V'
  );

  // Filter student data
  const filteredStudent = allowedFields.reduce((acc, field) => {
    if (student.hasOwnProperty(field)) {
      acc[field] = student[field];
    }
    return acc;
  }, {});

  return filteredStudent;
}
```

### 2. Check Data Access Before Query

```typescript
@Get('students')
@UseGuards(JwtAuthGuard)
async getStudents(@AuthUser() user: JwtPayload, @Query() query: any) {
  // Check if user can access this section
  if (query.section_id) {
    const canAccess = await this.permissionsService.canUserAccessData(
      user.sub,
      { section_id: query.section_id }
    );

    if (!canAccess) {
      throw new ForbiddenException('Access denied');
    }
  }

  return await this.studentsService.find(query);
}
```

### 3. Combine with Scope Checks

```typescript
@Get('students/:id')
@UseGuards(JwtAuthGuard, PermissionGuard)
@RequirePermission({
  module: 'STU',
  action: 'V'
})
async getStudent(
  @Param('id') id: string,
  @AuthUser() user: JwtPayload
) {
  const student = await this.studentsService.findById(id);

  // Additional scope check for class teachers
  if (user.scopes.some(s => s.scope_type === 'SectionWise')) {
    const canAccess = await this.permissionsService.canUserAccessData(
      user.sub,
      { section_id: student.section_id }
    );

    if (!canAccess) {
      throw new ForbiddenException('Access denied');
    }
  }

  return student;
}
```

### 4. Batch Permission Check

```typescript
async checkBatchPermissions(
  userId: UUID,
  checks: Array<{ module: string, action: string }>
) {
  const results = await Promise.all(
    checks.map(check =>
      this.permissionsService.canUserPerformAction(userId, check.module, check.action)
    )
  );

  return checks.reduce((acc, check, index) => {
    acc[`${check.module}.${check.action}`] = results[index];
    return acc;
  }, {});
}

// Usage:
const permissions = await this.checkBatchPermissions(userId, [
  { module: 'STU', action: 'V' },
  { module: 'STU', action: 'A' },
  { module: 'MRK', action: 'A' }
]);

// Returns:
{
  'STU.V': true,
  'STU.A': false,
  'MRK.A': true
}
```

---

## Testing

Run tests for the permissions module:

```bash
npm test permissions.service.spec.ts
```

---

## Database Tables Used

The permissions service queries these tables:

- `users` - User information and status
- `roles` - Role definitions
- `role_junction` - Additional role assignments
- `role_module_action_field` - Permission definitions
- `role_scope_mapping` - Scope definitions

---

## Performance Considerations

1. **Permission Caching**: Permissions are loaded at login and cached in JWT
2. **Database Queries**: Efficient SQL with joins and indexes
3. **Scope Matching**: Optimized scope check logic
4. **Batch Operations**: Use batch checks for multiple permissions

---

## Security Considerations

1. **Status Validation**: Always check user status before granting access
2. **Scope Enforcement**: Scope checks prevent unauthorized data access
3. **Field-Level Security**: Sensitive fields can be restricted
4. **Audit Logging**: Consider logging permission checks for audit trails

---

## Common Issues

### Issue: User can't access data they should

**Solution:** Check:
1. User has correct role assigned
2. Role has permission in `role_module_action_field`
3. User status is 'Active'
4. Scope mapping is correct

### Issue: Permission check returning false

**Solution:** Verify:
1. Permission key format is correct: `MODULE.ACTION.FIELD`
2. Module and action codes match database
3. Field name exists in `module_fields` table

### Issue: Scope check not working

**Solution:** Ensure:
1. User has scope mapping in `role_scope_mapping`
2. Scope type matches expected logic
3. Target data IDs match scope mapping IDs

---

## Best Practices

1. **Load permissions at login**: Don't query database for every request
2. **Use decorators**: Use `@RequirePermission()` for consistent checking
3. **Validate scopes**: Always check scope when accessing data
4. **Filter responses**: Remove unauthorized fields from responses
5. **Log permission checks**: Audit important permission decisions

---

## Future Enhancements

Potential features to add:

- Permission caching with TTL
- Dynamic permission updates (without re-login)
- Permission inheritance (parent roles)
- Time-based permissions
- Temporary permission grants
- Permission templates

---

## Support

For issues or questions:
- Check the API documentation
- Review the test files for examples
- Open an issue on GitHub
